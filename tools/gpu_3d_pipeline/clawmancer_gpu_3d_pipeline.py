#!/usr/bin/env python3
"""
Clawmancer GPU 2D-to-3D Pipeline (Hunyuan3D-2mv + Z-Buffer 4-View Albedo Baker)
===============================================================================
Reproduces the exact Seraph Guard gold-standard 3D pipeline on your own PC.

Supported Backends:
  1) --backend local     : Local NVIDIA GPU (CUDA) using official `tencent/Hunyuan3D-2mv` (hy3dgen).
                           Unlimited, offline, ~10-20s/part on RTX 3060/4070/4090 (8GB+ VRAM).
  2) --backend hf        : Hugging Face Space `tencent/Hunyuan3D-2mv` with your own HF_TOKEN.
                           Works on any PC without a local NVIDIA GPU.
  3) --backend bake-only : Skip shape generation; bake existing `*_shape.glb` meshes with
                           4-view Z-Buffer occlusion-aware albedo + Godot normalization + QA sheet.

Input Sheet Layout (6 rows x 4 columns on pure white background):
  Rows : head, torso, arm, leg, weapon, shield
  Cols : FRONT (0 deg) | FRONT-45 (45 deg) | RIGHT (90 deg) | BACK (180 deg)

Examples:
  # Single unit on local NVIDIA GPU:
  python clawmancer_gpu_3d_pipeline.py --sheet warrior.png --unit warrior --out ./out --backend local

  # Single unit via Hugging Face Space (set HF_TOKEN env var or pass --hf-token):
  python clawmancer_gpu_3d_pipeline.py --sheet warrior.png --unit warrior --out ./out --backend hf --hf-token hf_xxx

  # Batch all 42 sheets in a folder (filename stem = unit_id, auto-resumes if interrupted):
  python clawmancer_gpu_3d_pipeline.py --batch-dir ./sheets_42 --out ./out --backend local

  # Re-bake existing *_shape.glb files only (e.g. after tweaking 2D art or tri counts):
  python clawmancer_gpu_3d_pipeline.py --sheet warrior.png --unit warrior --out ./out --backend bake-only
"""
import argparse
import io
import json
import math
import os
import shutil
import struct
import time
from collections import deque
from pathlib import Path

import fast_simplification
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import binary_erosion, distance_transform_edt, label
import trimesh
import xatlas

PARTS = ["head", "torso", "arm", "leg", "weapon", "shield"]

DEFAULT_TRI_BUDGET = {
    "head": 8000,
    "torso": 7000,
    "arm": 4500,
    "leg": 4500,
    "weapon": 3500,
    "shield": 4000,
}

DEFAULT_TEX_SIZE = {
    "head": 768,
    "torso": 768,
    "arm": 512,
    "leg": 512,
    "weapon": 512,
    "shield": 512,
}

DEFAULT_OCTREE_RES = {
    "head": 320,
    "torso": 320,
    "arm": 256,
    "leg": 256,
    "weapon": 256,
    "shield": 256,
}

WEB_LITE_TRI_BUDGET = {
    "head": 3000,
    "torso": 2500,
    "arm": 1500,
    "leg": 1500,
    "weapon": 1500,
    "shield": 1500,
}

WEB_LITE_TEX_SIZE = {
    "head": 512,
    "torso": 512,
    "arm": 384,
    "leg": 384,
    "weapon": 384,
    "shield": 384,
}


# =============================================================================
# 1. 2D Sheet Slicing & Background Removal
# =============================================================================
def remove_white_bg_floodfill(
    im_rgb: Image.Image,
    thresh: int = 238,
    hole_thresh: int = 254,
    min_hole_area: int = 80,
) -> Image.Image:
    """Flood-fill near-white background from borders so light cardstock interior is preserved.

    Enclosed pure-white cutouts (armholes, bowstrings, shield handles) are punched out ONLY
    when a connected >=hole_thresh component is at least min_hole_area pixels, preventing
    small bright white-armor facets from getting alpha=0 holes and dark erosion smears.
    """
    arr = np.asarray(im_rgb.convert("RGB"))
    is_white = (arr[:, :, 0] >= thresh) & (arr[:, :, 1] >= thresh) & (arr[:, :, 2] >= thresh)
    labeled_bg, _ = label(is_white)
    border_labels = np.unique(
        np.concatenate(
            [labeled_bg[0, :], labeled_bg[-1, :], labeled_bg[:, 0], labeled_bg[:, -1]]
        )
    )
    border_labels = border_labels[border_labels != 0]
    bg = np.isin(labeled_bg, border_labels)

    # Knock out only genuine enclosed pure-white cutouts (armholes, handles, bowstrings)
    pure_white_interior = (
        (~bg)
        & (arr[:, :, 0] >= hole_thresh)
        & (arr[:, :, 1] >= hole_thresh)
        & (arr[:, :, 2] >= hole_thresh)
    )
    bright_hole = np.zeros(bg.shape, dtype=bool)
    if pure_white_interior.any():
        labeled_holes, num_holes = label(pure_white_interior)
        if num_holes > 0:
            counts = np.bincount(labeled_holes.ravel())
            keep_ids = np.flatnonzero(counts[1:] >= min_hole_area) + 1
            if keep_ids.size > 0:
                bright_hole = np.isin(labeled_holes, keep_ids)

    alpha = np.where(bg | bright_hole, 0, 255).astype(np.uint8)
    return Image.fromarray(np.dstack([arr, alpha]), mode="RGBA")


def fill_nearest_fg(rgba: np.ndarray, alpha_thresh: int = 150, erode_px: int = 0) -> np.ndarray:
    """Fill transparent pixels (and optional eroded anti-aliased halo) with nearest clean interior color."""
    out = rgba.copy()
    fg = out[:, :, 3] >= alpha_thresh
    if erode_px > 0 and fg.any():
        eroded = binary_erosion(fg, iterations=erode_px)
        # Keep eroded core if non-empty (protects ultra-thin details like bowstrings)
        src_mask = eroded if eroded.sum() > 64 else fg
    else:
        src_mask = fg
    if src_mask.any() and (~src_mask).any():
        _, (iy, ix) = distance_transform_edt(~src_mask, return_indices=True)
        out[~src_mask, :3] = out[iy[~src_mask], ix[~src_mask], :3]
    out[:, :, 3] = np.where(fg, 255, 0).astype(np.uint8)
    return out


def slice_6x4_sheet(sheet_path: Path, views_dir: Path, white_thresh: int = 238, parts=None):
    """Slice a 6-row x 4-col (0 / 45 / 90 / 180 deg) sheet into normalized 1024x1024 views."""
    parts = parts or PARTS
    im = Image.open(sheet_path).convert("RGB")
    W, H = im.size
    row_h = H / 6.0
    col_w = W / 4.0
    col_names = ["front", "front_45", "right", "back"]
    print(f"[SLICE] {sheet_path.name} ({W}x{H}) -> {views_dir}", flush=True)

    for ri, part in enumerate(PARTS):
        if part not in parts:
            continue
        pdir = views_dir / part
        pdir.mkdir(parents=True, exist_ok=True)
        y0 = int(round(ri * row_h))
        y1 = int(round((ri + 1) * row_h))

        raw_cells = {}
        bboxes = {}
        max_dim = 1
        for ci, vn in enumerate(col_names):
            x0 = int(round(ci * col_w))
            x1 = int(round((ci + 1) * col_w))
            cell = im.crop((x0, y0, x1, y1))
            rgba = remove_white_bg_floodfill(cell, thresh=white_thresh)
            arr = np.asarray(rgba)
            ys, xs = np.where(arr[:, :, 3] > 128)
            if len(xs) == 0:
                raise RuntimeError(f"Empty foreground in {sheet_path.name} row={part} col={vn}")
            bx0, bx1, by0, by1 = int(xs.min()), int(xs.max()) + 1, int(ys.min()), int(ys.max()) + 1
            raw_cells[vn] = rgba
            bboxes[vn] = (bx0, bx1, by0, by1)
            # Exclude 45-deg view from orthogonal scale calc in case of slight angle variance
            if vn != "front_45":
                max_dim = max(max_dim, bx1 - bx0, by1 - by0)

        scale = int(round(1024 * 0.82)) / float(max_dim)
        for vn in col_names:
            bx0, bx1, by0, by1 = bboxes[vn]
            crop = raw_cells[vn].crop((bx0, by0, bx1, by1))
            nw = max(1, int(round(crop.width * scale)))
            nh = max(1, int(round(crop.height * scale)))
            crop_r = crop.resize((nw, nh), Image.Resampling.LANCZOS)
            canvas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
            canvas.paste(crop_r, ((1024 - nw) // 2, (1024 - nh) // 2))
            canvas.save(pdir / f"{vn}_rgba.png")

            bg_im = Image.new("RGB", (1024, 1024), (255, 255, 255))
            bg_im.paste(canvas, (0, 0), canvas)
            bg_im.save(pdir / f"{vn}.png")

        # Mirror right -> left for clean symmetric 4-view Hunyuan3D-2mv input
        r_rgba = Image.open(pdir / "right_rgba.png")
        l_rgba = r_rgba.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        l_rgba.save(pdir / "left_rgba.png")
        bg_l = Image.new("RGB", (1024, 1024), (255, 255, 255))
        bg_l.paste(l_rgba, (0, 0), l_rgba)
        bg_l.save(pdir / "left.png")


# =============================================================================
# 2. GPU Shape Generation Backends (Local CUDA Hunyuan3D-2mv or HF Space)
# =============================================================================
class LocalHunyuan2MVBackend:
    """Runs tencent/Hunyuan3D-2mv locally on your NVIDIA CUDA GPU via hy3dgen."""

    def __init__(self, device: str = "cuda", turbo: bool = False, flashvdm: bool = True):
        import torch
        from hy3dgen.shapegen import Hunyuan3DDiTFlowMatchingPipeline

        subfolder = "hunyuan3d-dit-v2-mv-turbo" if turbo else "hunyuan3d-dit-v2-mv"
        print(f"[LOCAL-GPU] Loading tencent/Hunyuan3D-2mv ({subfolder}) on {device}...", flush=True)
        self.pipe = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained(
            "tencent/Hunyuan3D-2mv",
            subfolder=subfolder,
            variant="fp16",
            use_safetensors=True,
        )
        self.pipe.to(device)
        if flashvdm and hasattr(self.pipe, "enable_flashvdm"):
            try:
                self.pipe.enable_flashvdm(mc_algo="mc")
                print("[LOCAL-GPU] FlashVDM enabled (mc_algo=mc)", flush=True)
            except TypeError:
                self.pipe.enable_flashvdm()
                print("[LOCAL-GPU] FlashVDM enabled", flush=True)
            except Exception as exc:
                print(f"[LOCAL-GPU] FlashVDM unavailable ({exc}); using standard VAE", flush=True)
        self.turbo = turbo
        self.device = device
        self.torch = torch

    def generate(self, pdir: Path, out_shape_glb: Path, steps: int = 30, octree_res: int = 320, seed: int = 1234):
        images = {
            "front": Image.open(pdir / "front_rgba.png").convert("RGBA"),
            "back": Image.open(pdir / "back_rgba.png").convert("RGBA"),
            "left": Image.open(pdir / "left_rgba.png").convert("RGBA"),
            "right": Image.open(pdir / "right_rgba.png").convert("RGBA"),
        }
        gen = self.torch.Generator(device=self.device).manual_seed(seed)
        num_steps = 5 if self.turbo else steps
        mesh = self.pipe(
            image=images,
            num_inference_steps=num_steps,
            octree_resolution=octree_res,
            num_chunks=20000,
            generator=gen,
            output_type="trimesh",
        )[0]
        mesh.export(str(out_shape_glb))


class HuggingFaceHunyuan2MVBackend:
    """Runs tencent/Hunyuan3D-2mv via Hugging Face Space using your HF_TOKEN."""

    def __init__(self, hf_token: str | None = None):
        from gradio_client import Client

        token = hf_token or os.environ.get("HF_TOKEN")
        print(f"[HF-SPACE] Connecting to tencent/Hunyuan3D-2mv (token={'set' if token else 'anon'})...", flush=True)
        self.client = Client("tencent/Hunyuan3D-2mv", token=token, verbose=False)

    def generate(self, pdir: Path, out_shape_glb: Path, steps: int = 30, octree_res: int = 320, seed: int = 1234):
        from gradio_client import handle_file

        res = self.client.predict(
            caption=None,
            image=None,
            mv_image_front=handle_file(str(pdir / "front.png")),
            mv_image_back=handle_file(str(pdir / "back.png")),
            mv_image_left=handle_file(str(pdir / "left.png")),
            mv_image_right=handle_file(str(pdir / "right.png")),
            steps=steps,
            guidance_scale=5.5,
            seed=seed,
            octree_resolution=octree_res,
            check_box_rembg=True,
            num_chunks=8000,
            randomize_seed=False,
            api_name="/shape_generation",
        )
        shutil.copy2(Path(res[0]), out_shape_glb)


# =============================================================================
# 3. Auto-Yaw, Z-Buffer 4-View Occlusion-Aware Albedo Baking & GLB Export
# =============================================================================
def rotate_y(verts: np.ndarray, deg: float) -> np.ndarray:
    if deg == 0:
        return verts
    rad = math.radians(deg)
    c, s = math.cos(rad), math.sin(rad)
    out = verts.copy()
    out[:, 0] = verts[:, 0] * c + verts[:, 2] * s
    out[:, 2] = -verts[:, 0] * s + verts[:, 2] * c
    return out


def detect_best_yaw(verts: np.ndarray, front_rgba: np.ndarray, right_rgba: np.ndarray) -> float:
    """Test 0/90/180/270 deg around Y to align shape with +Z front and right side view."""
    def mask_128(rgba):
        m = np.asarray(Image.fromarray(rgba[:, :, 3]).resize((128, 128), Image.Resampling.NEAREST)) > 128
        ys, xs = np.where(m)
        return m, (xs.min(), xs.max(), ys.min(), ys.max()), (xs.max() - xs.min() + 1) / max(1.0, ys.max() - ys.min() + 1)

    mf, bf, af = mask_128(front_rgba)
    mr, br, ar = mask_128(right_rgba)
    step = max(1, len(verts) // 12000)
    vsub = verts[::step]

    best_deg, best_score = 0.0, -1e9
    for deg in (0, 90, 180, 270):
        vr = rotate_y(vsub, deg)

        def iou_proj(u, v, mref, bref, aref):
            umin, umax = u.min(), u.max()
            vmin, vmax = v.min(), v.max()
            g = np.zeros((128, 128), dtype=bool)
            gx = np.clip(((u - umin) / max(1e-6, umax - umin) * (bref[1] - bref[0]) + bref[0]).astype(int), 0, 127)
            gy = np.clip(((vmax - v) / max(1e-6, vmax - vmin) * (bref[3] - bref[2]) + bref[2]).astype(int), 0, 127)
            g[gy, gx] = True
            inter = (g & mref).sum()
            union = (g | mref).sum()
            asp = (umax - umin) / max(1e-6, vmax - vmin)
            return (inter / max(1, union)) - 0.5 * abs(asp - aref)

        sc = iou_proj(vr[:, 0], vr[:, 1], mf, bf, af) + iou_proj(vr[:, 2], vr[:, 1], mr, br, ar)
        if sc > best_score:
            best_score = sc
            best_deg = deg
    return best_deg


def rasterize_camera_zbuf(verts_canvas: np.ndarray, faces: np.ndarray, u_fn, v_fn, z_fn, res: int = 256) -> np.ndarray:
    """Fast orthographic Z-buffer for occlusion visibility testing."""
    u = u_fn(verts_canvas) * (res - 1)
    v = v_fn(verts_canvas) * (res - 1)
    z = z_fn(verts_canvas)
    zbuf = np.full((res, res), -1e9, dtype=np.float32)

    for fi in range(len(faces)):
        i0, i1, i2 = faces[fi]
        x0, y0, z0 = u[i0], v[i0], z[i0]
        x1, y1, z1 = u[i1], v[i1], z[i1]
        x2, y2, z2 = u[i2], v[i2], z[i2]
        minx = max(0, int(math.floor(min(x0, x1, x2))))
        maxx = min(res - 1, int(math.ceil(max(x0, x1, x2))))
        miny = max(0, int(math.floor(min(y0, y1, y2))))
        maxy = min(res - 1, int(math.ceil(max(y0, y1, y2))))
        if maxx < minx or maxy < miny:
            continue
        denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(denom) < 1e-6:
            continue
        gx, gy = np.meshgrid(
            np.arange(minx, maxx + 1, dtype=np.float32),
            np.arange(miny, maxy + 1, dtype=np.float32),
        )
        w0 = ((y1 - y2) * (gx - x2) + (x2 - x1) * (gy - y2)) / denom
        w1 = ((y2 - y0) * (gx - x2) + (x0 - x2) * (gy - y2)) / denom
        w2 = 1.0 - w0 - w1
        ins = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
        if not ins.any():
            continue
        yy, xx = np.where(ins)
        py, px = miny + yy, minx + xx
        zv = w0[yy, xx] * z0 + w1[yy, xx] * z1 + w2[yy, xx] * z2
        zbuf[py, px] = np.maximum(zbuf[py, px], zv)
    return zbuf


def recompress_glb_images_jpeg(glb_path: Path, quality: int = 88) -> None:
    """Re-encode embedded PNG textures inside a GLB as optimized JPEG for compact WebGL2 size."""
    raw = glb_path.read_bytes()
    magic, version, length = struct.unpack_from("<III", raw, 0)
    if magic != 0x46546C67:
        return
    json_len, _ = struct.unpack_from("<II", raw, 12)
    gltf = json.loads(raw[20 : 20 + json_len].decode("utf-8"))
    bin_off = 20 + json_len
    bin_len, _ = struct.unpack_from("<II", raw, bin_off)
    bin_data = bytearray(raw[bin_off + 8 : bin_off + 8 + bin_len])

    images = gltf.get("images", [])
    if not images:
        return
    bvs = gltf.get("bufferViews", [])
    new_bin = bytearray()
    img_bv_indices = {img["bufferView"] for img in images if "bufferView" in img}
    for idx, bv in enumerate(bvs):
        start = bv.get("byteOffset", 0)
        blen = bv["byteLength"]
        chunk = bytes(bin_data[start : start + blen])
        if idx in img_bv_indices:
            im = Image.open(io.BytesIO(chunk)).convert("RGB")
            buf = io.BytesIO()
            im.save(buf, format="JPEG", quality=quality, optimize=True)
            chunk = buf.getvalue()
        while len(new_bin) % 4 != 0:
            new_bin.append(0)
        bv["byteOffset"] = len(new_bin)
        bv["byteLength"] = len(chunk)
        new_bin.extend(chunk)
    while len(new_bin) % 4 != 0:
        new_bin.append(0)

    for img in images:
        if "bufferView" in img:
            img["mimeType"] = "image/jpeg"
    gltf["buffers"][0]["byteLength"] = len(new_bin)

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(new_bin)
    out = bytearray()
    out.extend(struct.pack("<III", 0x46546C67, 2, total_len))
    out.extend(struct.pack("<II", len(json_bytes), 0x4E4F534A))
    out.extend(json_bytes)
    out.extend(struct.pack("<II", len(new_bin), 0x004E4942))
    out.extend(new_bin)
    glb_path.write_bytes(bytes(out))


def bake_part_glb(
    unit_id: str,
    part: str,
    shape_glb: Path,
    pdir: Path,
    out_glb: Path,
    target_tris: int | None = None,
    tex_size: int | None = None,
    jpeg_quality: int = 88,
):
    """Decimate, UV unwrap, Z-buffer 4-view bake, normalize for Godot, and export compressed GLB."""
    t0 = time.time()
    target_tris = target_tris or DEFAULT_TRI_BUDGET.get(part, 5000)
    tex_size = tex_size or DEFAULT_TEX_SIZE.get(part, 512)

    raw = trimesh.load(str(shape_glb), force="mesh")
    parts_m = raw.split(only_watertight=False)
    if len(parts_m) > 1:
        parts_m.sort(key=lambda m: len(m.faces), reverse=True)
        raw = parts_m[0]

    v_raw = np.asarray(raw.vertices, dtype=np.float32)
    f_raw = np.asarray(raw.faces, dtype=np.int32)

    front_rgba = np.asarray(Image.open(pdir / "front_rgba.png").convert("RGBA"))
    right_rgba = np.asarray(Image.open(pdir / "right_rgba.png").convert("RGBA"))
    yaw = detect_best_yaw(v_raw, front_rgba, right_rgba)
    v_rot = rotate_y(v_raw, yaw)

    v_dec, f_dec = fast_simplification.simplify(v_rot, f_raw, target_count=target_tris)
    vmapping, indices, uvs = xatlas.parametrize(v_dec, f_dec)
    v_uv = v_dec[vmapping]
    f_uv = indices.astype(np.int32)

    def span_of(vn):
        arr = np.asarray(Image.open(pdir / f"{vn}_rgba.png").convert("RGBA"))
        ys, xs = np.where(arr[:, :, 3] > 128)
        sz = arr.shape[0]
        return xs.min() / sz - 0.5, xs.max() / sz - 0.5, 0.5 - ys.max() / sz, 0.5 - ys.min() / sz

    fx0, fx1, fy0, fy1 = span_of("front")
    rz0, rz1, ry0, ry1 = span_of("right")
    y0_t, y1_t = min(fy0, ry0), max(fy1, ry1)

    v_canvas = v_uv.copy()
    mn, mx = v_canvas.min(axis=0), v_canvas.max(axis=0)
    v_canvas[:, 0] = fx0 + (v_canvas[:, 0] - mn[0]) / max(1e-5, mx[0] - mn[0]) * (fx1 - fx0)
    v_canvas[:, 1] = y0_t + (v_canvas[:, 1] - mn[1]) / max(1e-5, mx[1] - mn[1]) * (y1_t - y0_t)
    v_canvas[:, 2] = rz0 + (v_canvas[:, 2] - mn[2]) / max(1e-5, mx[2] - mn[2]) * (rz1 - rz0)

    v_nrm = np.asarray(trimesh.Trimesh(vertices=v_canvas, faces=f_uv, process=False).vertex_normals, dtype=np.float32)

    img_res = 1024
    z_res = 256
    views = {}
    for vn in ("front", "right", "back", "left"):
        im = Image.open(pdir / f"{vn}_rgba.png").convert("RGBA").resize((img_res, img_res), Image.Resampling.LANCZOS)
        # Erode 4px at 1024px resolution to strip white anti-aliased edge halo before filling outward
        views[vn] = fill_nearest_fg(np.asarray(im), alpha_thresh=180, erode_px=4)

    pos_buf = np.zeros((tex_size, tex_size, 3), dtype=np.float32)
    nrm_buf = np.zeros((tex_size, tex_size, 3), dtype=np.float32)
    cov_buf = np.zeros((tex_size, tex_size), dtype=bool)
    uv_px = np.empty_like(uvs)
    uv_px[:, 0] = uvs[:, 0] * (tex_size - 1)
    uv_px[:, 1] = (1.0 - uvs[:, 1]) * (tex_size - 1)

    for tri in f_uv:
        i0, i1, i2 = tri
        p0, p1, p2 = uv_px[i0], uv_px[i1], uv_px[i2]
        x0 = max(0, int(math.floor(min(p0[0], p1[0], p2[0]))))
        x1 = min(tex_size - 1, int(math.ceil(max(p0[0], p1[0], p2[0]))))
        y0 = max(0, int(math.floor(min(p0[1], p1[1], p2[1]))))
        y1 = min(tex_size - 1, int(math.ceil(max(p0[1], p1[1], p2[1]))))
        if x1 < x0 or y1 < y0:
            continue
        denom = (p1[1] - p2[1]) * (p0[0] - p2[0]) + (p2[0] - p1[0]) * (p0[1] - p2[1])
        if abs(denom) < 1e-8:
            continue
        gx, gy = np.meshgrid(
            np.arange(x0, x1 + 1, dtype=np.float32),
            np.arange(y0, y1 + 1, dtype=np.float32),
        )
        w0 = ((p1[1] - p2[1]) * (gx - p2[0]) + (p2[0] - p1[0]) * (gy - p2[1])) / denom
        w1 = ((p2[1] - p0[1]) * (gx - p2[0]) + (p0[0] - p2[0]) * (gy - p2[1])) / denom
        w2 = 1.0 - w0 - w1
        inside = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
        if not inside.any():
            continue
        yy, xx = np.where(inside)
        ty, tx = y0 + yy, x0 + xx
        bw0, bw1, bw2 = w0[yy, xx][:, None], w1[yy, xx][:, None], w2[yy, xx][:, None]
        pos_buf[ty, tx] = bw0 * v_canvas[i0] + bw1 * v_canvas[i1] + bw2 * v_canvas[i2]
        n = bw0 * v_nrm[i0] + bw1 * v_nrm[i1] + bw2 * v_nrm[i2]
        nrm_buf[ty, tx] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
        cov_buf[ty, tx] = True

    cam_specs = [
        ("front", np.array([0.0, 0.0, 1.0], np.float32),  lambda P: P[:, 0] + 0.5, lambda P: 0.5 - P[:, 1], lambda P: P[:, 2], 1.15),
        ("back",  np.array([0.0, 0.0, -1.0], np.float32), lambda P: 0.5 - P[:, 0], lambda P: 0.5 - P[:, 1], lambda P: -P[:, 2], 1.15),
        ("right", np.array([-1.0, 0.0, 0.0], np.float32), lambda P: P[:, 2] + 0.5, lambda P: 0.5 - P[:, 1], lambda P: -P[:, 0], 1.0),
        ("left",  np.array([1.0, 0.0, 0.0], np.float32),  lambda P: 0.5 - P[:, 2], lambda P: 0.5 - P[:, 1], lambda P: P[:, 0], 1.0),
    ]

    valid_y, valid_x = np.where(cov_buf)
    P = pos_buf[valid_y, valid_x]
    N = nrm_buf[valid_y, valid_x]
    acc_rgb = np.zeros((tex_size, tex_size, 3), dtype=np.float32)
    acc_w = np.zeros((tex_size, tex_size), dtype=np.float32)

    for vn, cam_dir, u_fn, v_fn, z_fn, gain in cam_specs:
        zbuf = rasterize_camera_zbuf(v_canvas, f_uv, u_fn, v_fn, z_fn, res=z_res)
        u_n, v_n, z_p = u_fn(P), v_fn(P), z_fn(P)
        zx = np.clip(np.round(u_n * (z_res - 1)).astype(np.int32), 0, z_res - 1)
        zy = np.clip(np.round(v_n * (z_res - 1)).astype(np.int32), 0, z_res - 1)
        vis = np.where((zbuf[zy, zx] - z_p) <= 0.03, 1.0, 0.02)

        px_x = np.clip(np.round(u_n * (img_res - 1)).astype(np.int32), 0, img_res - 1)
        px_y = np.clip(np.round(v_n * (img_res - 1)).astype(np.int32), 0, img_res - 1)
        sampled = views[vn][px_y, px_x]
        dot = np.clip(N @ cam_dir, 0.0, 1.0)
        # For steep upward/downward caps (boot soles, skirt rims), blend gently from visible horizontal views
        cap_boost = np.where(np.abs(N[:, 1]) > 0.65, 0.08, 1e-4)
        w = gain * vis * (dot ** 6 + cap_boost) * np.where(sampled[:, 3] > 128, 1.0, 0.25)
        acc_rgb[valid_y, valid_x] += sampled[:, :3].astype(np.float32) * w[:, None]
        acc_w[valid_y, valid_x] += w

    out_rgba = np.zeros((tex_size, tex_size, 4), dtype=np.uint8)
    has_w = cov_buf & (acc_w > 1e-6)
    out_rgba[has_w, :3] = np.clip(acc_rgb[has_w] / acc_w[has_w, None], 0, 255).astype(np.uint8)
    out_rgba[has_w, 3] = 255
    out_rgba = fill_nearest_fg(out_rgba, alpha_thresh=128)
    tex_im = Image.fromarray(out_rgba[:, :, :3], mode="RGB")

    # Normalize to Godot PapercraftActor.gd unit height=1.0, Y=[0,1], centered XZ
    v_out = v_canvas.copy()
    vmin, vmax = v_out.min(axis=0), v_out.max(axis=0)
    h = max(1e-5, float(vmax[1] - vmin[1]))
    v_out[:, 0] -= (vmin[0] + vmax[0]) * 0.5
    v_out[:, 2] -= (vmin[2] + vmax[2]) * 0.5
    v_out[:, 1] -= vmin[1]
    v_out /= h

    mat = trimesh.visual.material.PBRMaterial(
        name=f"{unit_id}_{part}_mat",
        baseColorTexture=tex_im,
        metallicFactor=0.04,
        roughnessFactor=0.88,
    )
    m_out = trimesh.Trimesh(
        vertices=v_out,
        faces=f_uv,
        visual=trimesh.visual.TextureVisuals(uv=uvs, material=mat),
        process=False,
    )
    out_glb.parent.mkdir(parents=True, exist_ok=True)
    m_out.export(str(out_glb))
    recompress_glb_images_jpeg(out_glb, quality=jpeg_quality)
    print(
        f"[BAKE] {unit_id}/{part}.glb (yaw={yaw:.0f} deg): "
        f"{len(f_uv):,} tris | {out_glb.stat().st_size // 1024} KB ({time.time() - t0:.1f}s)",
        flush=True,
    )


# =============================================================================
# 4. 6-Angle QA Contact Sheet Renderer & Sword-45 Sheet Patcher
# =============================================================================
def render_glb_angle(glb_path: Path, yaw_deg: float, pitch_deg: float = -8.0, size: int = 220, bg: int = 245) -> Image.Image:
    mesh = trimesh.load(str(glb_path), force="mesh")
    v = np.asarray(mesh.vertices, dtype=np.float32).copy()
    f = np.asarray(mesh.faces, dtype=np.int32)
    uv = np.asarray(mesh.visual.uv, dtype=np.float32)
    tex = np.array(mesh.visual.material.baseColorTexture.convert("RGB"), dtype=np.float32)
    th, tw, _ = tex.shape

    c_mid = (v.min(axis=0) + v.max(axis=0)) * 0.5
    v -= c_mid
    max_ext = float(np.abs(v).max()) * 2.25
    v /= max(1e-6, max_ext)

    v = rotate_y(v, yaw_deg)
    pr = math.radians(pitch_deg)
    cp, sp = math.cos(pr), math.sin(pr)
    vy = v[:, 1] * cp - v[:, 2] * sp
    vz = v[:, 1] * sp + v[:, 2] * cp
    v[:, 1], v[:, 2] = vy, vz

    v0, v1, v2 = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    fn = np.cross(v1 - v0, v2 - v0)
    fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-8)
    light_dir = np.array([0.35, 0.55, 0.76], dtype=np.float32)
    light_dir /= np.linalg.norm(light_dir)
    shade = 0.72 + 0.30 * np.clip(np.abs(fn @ light_dir), 0.0, 1.0)

    sx = (v[:, 0] + 0.5) * (size - 1)
    sy = (0.5 - v[:, 1]) * (size - 1)
    sz = v[:, 2]

    img = np.full((size, size, 3), bg, dtype=np.uint8)
    zbuf = np.full((size, size), -1e9, dtype=np.float32)

    for fi in range(len(f)):
        i0, i1, i2 = f[fi]
        x0, y0, z0 = sx[i0], sy[i0], sz[i0]
        x1, y1, z1 = sx[i1], sy[i1], sz[i1]
        x2, y2, z2 = sx[i2], sy[i2], sz[i2]
        minx = max(0, int(math.floor(min(x0, x1, x2))))
        maxx = min(size - 1, int(math.ceil(max(x0, x1, x2))))
        miny = max(0, int(math.floor(min(y0, y1, y2))))
        maxy = min(size - 1, int(math.ceil(max(y0, y1, y2))))
        if maxx < minx or maxy < miny:
            continue
        denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(denom) < 1e-6:
            continue
        gx, gy = np.meshgrid(
            np.arange(minx, maxx + 1, dtype=np.float32),
            np.arange(miny, maxy + 1, dtype=np.float32),
        )
        w0 = ((y1 - y2) * (gx - x2) + (x2 - x1) * (gy - y2)) / denom
        w1 = ((y2 - y0) * (gx - x2) + (x0 - x2) * (gy - y2)) / denom
        w2 = 1.0 - w0 - w1
        ins = (w0 >= 0) & (w1 >= 0) & (w2 >= 0)
        if not ins.any():
            continue
        yy, xx = np.where(ins)
        py, px = miny + yy, minx + xx
        bw0, bw1, bw2 = w0[yy, xx], w1[yy, xx], w2[yy, xx]
        zval = bw0 * z0 + bw1 * z1 + bw2 * z2
        closer = zval > zbuf[py, px]
        if not closer.any():
            continue
        py, px = py[closer], px[closer]
        bw0, bw1, bw2 = bw0[closer], bw1[closer], bw2[closer]
        zbuf[py, px] = zval[closer]
        u = bw0 * uv[i0, 0] + bw1 * uv[i1, 0] + bw2 * uv[i2, 0]
        vv = bw0 * uv[i0, 1] + bw1 * uv[i1, 1] + bw2 * uv[i2, 1]
        tx = np.clip((u * (tw - 1)).astype(np.int32), 0, tw - 1)
        ty = np.clip(((1.0 - vv) * (th - 1)).astype(np.int32), 0, th - 1)
        img[py, px] = np.clip(tex[ty, tx] * shade[fi], 0, 255).astype(np.uint8)

    return Image.fromarray(img, mode="RGB")


def render_unit_qa_sheet(unit_id: str, glb_dir: Path, qa_out: Path, parts=None):
    parts = [p for p in (parts or PARTS) if (glb_dir / f"{p}.glb").exists()]
    if not parts:
        return
    angles = [0, 30, 45, 90, 135, 180]
    cell = 220
    left_w = 210
    header_h = 44
    W = left_w + cell * len(angles)
    H = header_h + cell * len(parts)
    sheet = Image.new("RGB", (W, H), (244, 246, 250))
    draw = ImageDraw.Draw(sheet)
    draw.rectangle([0, 0, W, header_h], fill=(28, 34, 46))
    draw.text((14, 14), f"{unit_id.upper()} GPU 3D QA", fill=(255, 255, 255))
    for ci, ang in enumerate(angles):
        lbl = {0: "FRONT 0", 30: "3/4 (30)", 45: "45 deg", 90: "SIDE 90", 135: "BACK-3/4", 180: "BACK 180"}[ang]
        draw.text((left_w + ci * cell + 60, 14), lbl, fill=(220, 230, 245))

    for ri, part in enumerate(parts):
        y = header_h + ri * cell
        draw.rectangle([0, y, left_w, y + cell], fill=(248, 244, 236))
        draw.line([0, y + cell - 1, W, y + cell - 1], fill=(205, 200, 192), width=2)
        gpath = glb_dir / f"{part}.glb"
        m = trimesh.load(str(gpath), force="mesh")
        draw.text((16, y + cell // 2 - 20), f"{ri + 1}. {part.upper()}", fill=(120, 70, 25))
        draw.text((16, y + cell // 2 + 4), f"{len(m.faces):,} tris | {gpath.stat().st_size // 1024} KB", fill=(70, 75, 85))
        for ci, ang in enumerate(angles):
            im = render_glb_angle(gpath, ang, pitch_deg=-8.0, size=cell)
            sheet.paste(im, (left_w + ci * cell, y))

    qa_out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(qa_out)
    print(f"[QA] Saved 6-angle contact sheet: {qa_out}", flush=True)


def patch_sword_45_in_sheet(sheet_path: Path, weapon_glb: Path, out_sheet_path: Path):
    """Render weapon.glb rotated 45 deg around vertical Y-axis and patch Row 5 Col 2."""
    orig = Image.open(sheet_path).convert("RGB")
    OW, OH = orig.size
    rw, rh = OW // 4, OH // 6
    sword_45 = render_glb_angle(weapon_glb, 45.0, pitch_deg=0.0, size=rh, bg=255)

    s_front = orig.crop((0, rh * 4, rw, rh * 5))
    sf_arr = np.asarray(s_front)
    sf_fg = (sf_arr[:, :, 0] < 245) | (sf_arr[:, :, 1] < 245) | (sf_arr[:, :, 2] < 245)
    sf_ys, _ = np.where(sf_fg)
    sf_y0, sf_y1 = int(sf_ys.min()), int(sf_ys.max()) + 1
    sf_h = sf_y1 - sf_y0

    s45_arr = np.asarray(sword_45)
    s45_fg = (s45_arr[:, :, 0] < 250) | (s45_arr[:, :, 1] < 250) | (s45_arr[:, :, 2] < 250)
    y45, x45 = np.where(s45_fg)
    crop45 = sword_45.crop((int(x45.min()), int(y45.min()), int(x45.max()) + 1, int(y45.max()) + 1))
    sc = sf_h / float(crop45.height)
    crop45_r = crop45.resize((max(1, int(round(crop45.width * sc))), sf_h), Image.Resampling.LANCZOS)
    cell_fixed = Image.new("RGB", (rw, rh), (255, 255, 255))
    cell_fixed.paste(crop45_r, ((rw - crop45_r.width) // 2, sf_y0))
    orig.paste(cell_fixed, (rw, rh * 4))
    orig.save(out_sheet_path)
    print(f"[PATCH] Saved upright Y-45 sword 2D sheet: {out_sheet_path}", flush=True)


# =============================================================================
# 5. Main Orchestrator
# =============================================================================
def process_unit(
    unit_id: str,
    sheet_path: Path | None,
    views_dir: Path,
    shapes_dir: Path,
    out_glb_dir: Path,
    qa_out: Path,
    backend,
    parts: list[str],
    steps: int,
    octree_res: int | None,
    seed: int,
    force: bool,
    patch_sword_45: bool,
    web_lite: bool = False,
):
    if sheet_path is not None:
        slice_6x4_sheet(sheet_path, views_dir, parts=parts)

    shapes_dir.mkdir(parents=True, exist_ok=True)
    out_glb_dir.mkdir(parents=True, exist_ok=True)

    for part in parts:
        pdir = views_dir / part
        shape_glb = shapes_dir / f"{part}_shape.glb"
        final_glb = out_glb_dir / f"{part}.glb"

        if backend is not None:
            if force or not (shape_glb.exists() and shape_glb.stat().st_size > 10000):
                t0 = time.time()
                part_octree = octree_res if octree_res is not None else DEFAULT_OCTREE_RES.get(part, 256)
                eff_steps = 5 if getattr(backend, "turbo", False) else steps
                print(f"[GPU] Generating {unit_id}/{part} (steps={eff_steps}, octree={part_octree})...", flush=True)
                backend.generate(pdir, shape_glb, steps=steps, octree_res=part_octree, seed=seed)
                print(f"[GPU] {unit_id}/{part} shape done in {time.time() - t0:.1f}s", flush=True)
            else:
                print(f"[GPU] Reusing cached {shape_glb.name}", flush=True)

        if not shape_glb.exists():
            raise FileNotFoundError(f"Missing shape mesh: {shape_glb}")

        if force or not final_glb.exists():
            if web_lite:
                bake_part_glb(
                    unit_id,
                    part,
                    shape_glb,
                    pdir,
                    final_glb,
                    target_tris=WEB_LITE_TRI_BUDGET.get(part, 1500),
                    tex_size=WEB_LITE_TEX_SIZE.get(part, 384),
                    jpeg_quality=78,
                )
            else:
                bake_part_glb(unit_id, part, shape_glb, pdir, final_glb)
        else:
            print(f"[BAKE] Skipping existing {final_glb} (use --force to overwrite)", flush=True)

    render_unit_qa_sheet(unit_id, out_glb_dir, qa_out, parts=parts)
    if patch_sword_45 and sheet_path is not None and (out_glb_dir / "weapon.glb").exists():
        patch_sword_45_in_sheet(sheet_path, out_glb_dir / "weapon.glb", qa_out.with_name(f"{unit_id}_sheet_fixed.png"))


def main():
    ap = argparse.ArgumentParser(description="Clawmancer GPU 2D-to-3D Pipeline (Hunyuan3D-2mv + Z-Buffer Baker)")
    ap.add_argument("--sheet", type=Path, help="Path to a single 6x4 unit sheet PNG")
    ap.add_argument("--unit", type=str, help="Unit ID (e.g. warrior, seraph_guard); defaults to sheet stem")
    ap.add_argument("--views-dir", type=Path, help="Optional pre-sliced 4-view folder (skips slicing)")
    ap.add_argument("--shapes-dir", type=Path, help="Optional folder containing *_shape.glb (for bake-only)")
    ap.add_argument("--batch-dir", type=Path, help="Folder of multiple 6x4 PNG sheets for batch processing")
    ap.add_argument("--out", type=Path, required=True, help="Output root directory")
    ap.add_argument("--backend", choices=["local", "hf", "bake-only"], default="local")
    ap.add_argument("--turbo", action="store_true", help="Use hunyuan3d-dit-v2-mv-turbo (5 steps, ~3x faster)")
    ap.add_argument("--no-flashvdm", action="store_true", help="Disable FlashVDM VAE acceleration")
    ap.add_argument("--hf-token", type=str, default=None, help="Hugging Face token for --backend hf")
    ap.add_argument("--parts", nargs="+", default=PARTS, choices=PARTS, help="Subset of parts to process")
    ap.add_argument("--steps", type=int, default=30, help="Diffusion steps (default: 30; 5 if --turbo)")
    ap.add_argument("--octree-res", type=int, default=None, help="Override octree resolution (default: head/torso=320, others=256)")
    ap.add_argument("--seed", type=int, default=1234)
    ap.add_argument("--force", action="store_true", help="Regenerate/re-bake even if output files exist")
    ap.add_argument("--patch-sword-45", action="store_true", help="Patch Row 5 Col 2 sword with upright Y-45 render")
    ap.add_argument("--web-lite", action="store_true", help="Bake WebGL2-optimized GLBs (14.5k tris/unit, 512/384px JPEG-78, <40MB for 42 units)")
    args = ap.parse_args()

    backend = None
    if args.backend == "local":
        backend = LocalHunyuan2MVBackend(turbo=args.turbo, flashvdm=not args.no_flashvdm)
    elif args.backend == "hf":
        backend = HuggingFaceHunyuan2MVBackend(hf_token=args.hf_token)

    if args.batch_dir:
        sheets = sorted([p for p in args.batch_dir.iterdir() if p.suffix.lower() in (".png", ".jpg", ".jpeg")])
        print(f"[BATCH] Found {len(sheets)} sheets in {args.batch_dir}", flush=True)
        for sp in sheets:
            uid = sp.stem.replace("_sheet", "")
            process_unit(
                unit_id=uid,
                sheet_path=sp,
                views_dir=args.out / "views" / uid,
                shapes_dir=args.out / "shapes" / uid,
                out_glb_dir=args.out / "parts3d" / uid,
                qa_out=args.out / "qa" / f"{uid}_qa_6angles.png",
                backend=backend,
                parts=args.parts,
                steps=args.steps,
                octree_res=args.octree_res,
                seed=args.seed,
                force=args.force,
                patch_sword_45=args.patch_sword_45,
                web_lite=args.web_lite,
            )
    else:
        if not args.sheet and not args.views_dir:
            ap.error("Provide --sheet, --views-dir, or --batch-dir")
        uid = args.unit or (args.sheet.stem.replace("_sheet", "") if args.sheet else "unit")
        process_unit(
            unit_id=uid,
            sheet_path=args.sheet,
            views_dir=args.views_dir or (args.out / "views" / uid),
            shapes_dir=args.shapes_dir or (args.out / "shapes" / uid),
            out_glb_dir=args.out / "parts3d" / uid,
            qa_out=args.out / "qa" / f"{uid}_qa_6angles.png",
            backend=backend,
            parts=args.parts,
            steps=args.steps,
            octree_res=args.octree_res,
            seed=args.seed,
            force=args.force,
            patch_sword_45=args.patch_sword_45,
            web_lite=args.web_lite,
        )


if __name__ == "__main__":
    main()
