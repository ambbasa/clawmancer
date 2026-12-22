#!/usr/bin/env python3
"""
Selective Front-View 2D Face UV Projection for the 16 visible-face 2*/3* rigged heroes
in godot/assets/battle_rigged/*.glb.

Upsamples the embedded WebP atlas 512 -> 1024, aligns the 2D turnaround front panel
against the 3D rest-pose upper-body silhouette via coarse-to-fine IoU registration,
projects only unoccluded front-facing face texels with soft feathering via a front
Z-buffer, dilates gutter seams, and surgically repacks the GLB BIN chunk while
preserving 100% of geometry, skin weights, UVs, and all 6 AnimationPlayer clips.
"""

from __future__ import annotations

import argparse
import io
import json
import math
import struct
from collections import deque
from pathlib import Path

import numpy as np
import trimesh
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, map_coordinates

REPO_ROOT = Path(__file__).resolve().parents[2]
RIGGED_DIR = REPO_ROOT / "godot" / "assets" / "battle_rigged"
TURNAROUND_DIR = REPO_ROOT / "docs" / "concept_art" / "turnarounds_4view"

# 16 visible-face heroes (8 closed-helmet paladin/berserker/lancer_knight/clockwork_rider skipped)
FACE_MANIFEST: list[tuple[str, str]] = [
    # 2★ (8)
    ("hero_dragoon_2star", "2star/03_spearman_2star_dragoon_pikeman.png"),
    ("hero_sentinel_2star", "2star/04_spearman_2star_sentinel_phalanx.png"),
    ("hero_assassin_2star", "2star/07_duelist_2star_assassin.png"),
    ("hero_blademaster_2star", "2star/08_duelist_2star_blademaster.png"),
    ("hero_marksman_2star", "2star/09_archer_2star_marksman.png"),
    ("hero_storm_ranger_2star", "2star/10_archer_2star_rapid_archer.png"),
    ("hero_pyromancer_2star", "2star/11_mage_2star_archmage.png"),
    ("hero_tesla_archmage_2star", "2star/12_mage_2star_arcane_mage.png"),
    # 3★ (8)
    ("hero_dragoon_3star", "3star/03_spearman_3star_piercing_lance.png"),
    ("hero_sentinel_3star", "3star/04_spearman_3star_iron_citadel.png"),
    ("hero_assassin_3star", "3star/07_duelist_3star_shadow_lord.png"),
    ("hero_blademaster_3star", "3star/08_duelist_3star_peerless_blademaster.png"),
    ("hero_marksman_3star", "3star/09_archer_3star_divine_archer.png"),
    ("hero_storm_ranger_3star", "3star/10_archer_3star_starfall_archer.png"),
    ("hero_pyromancer_3star", "3star/11_mage_3star_grand_sage.png"),
    ("hero_tesla_archmage_3star", "3star/12_mage_3star_supreme_archmage.png"),
]


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / max(1e-6, e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def read_glb(path: Path) -> tuple[dict, bytearray]:
    raw = path.read_bytes()
    magic, version, _ = struct.unpack_from("<4sII", raw, 0)
    if magic != b"glTF" or version != 2:
        raise ValueError(f"Unsupported GLB: {path}")
    j_len, j_type = struct.unpack_from("<I4s", raw, 12)
    if j_type != b"JSON":
        raise ValueError(f"Expected JSON chunk in {path}")
    gltf = json.loads(raw[20 : 20 + j_len].decode("utf-8"))
    b_off = 20 + j_len
    b_len, b_type = struct.unpack_from("<I4s", raw, b_off)
    if b_type != b"BIN\x00":
        raise ValueError(f"Expected BIN chunk in {path}")
    bin_data = bytearray(raw[b_off + 8 : b_off + 8 + b_len])
    return gltf, bin_data


def write_glb_with_new_image(path: Path, gltf: dict, bin_data: bytearray, img_idx: int, webp_bytes: bytes) -> None:
    bvs = gltf["bufferViews"]
    target_bv = gltf["images"][img_idx]["bufferView"]
    new_bin = bytearray()
    for i, bv in enumerate(bvs):
        off = bv.get("byteOffset", 0)
        ln = bv["byteLength"]
        chunk = webp_bytes if i == target_bv else bytes(bin_data[off : off + ln])
        while len(new_bin) % 4 != 0:
            new_bin.append(0)
        bv["byteOffset"] = len(new_bin)
        bv["byteLength"] = len(chunk)
        new_bin.extend(chunk)
    while len(new_bin) % 4 != 0:
        new_bin.append(0)
    gltf["images"][img_idx]["mimeType"] = "image/webp"
    gltf["buffers"][0]["byteLength"] = len(new_bin)

    j_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(j_bytes) % 4 != 0:
        j_bytes += b" "
    total_len = 12 + 8 + len(j_bytes) + 8 + len(new_bin)
    out = (
        struct.pack("<4sII", b"glTF", 2, total_len)
        + struct.pack("<I4s", len(j_bytes), b"JSON")
        + j_bytes
        + struct.pack("<I4s", len(new_bin), b"BIN\x00")
        + bytes(new_bin)
    )
    path.write_bytes(out)


def read_acc(gltf: dict, bin_data: bytearray, idx: int) -> np.ndarray:
    acc = gltf["accessors"][idx]
    bv = gltf["bufferViews"][acc["bufferView"]]
    off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    ct_map = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    cnt_map = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
    dt = ct_map[acc["componentType"]]
    nc = cnt_map[acc["type"]]
    arr = np.frombuffer(bin_data, dtype=dt, count=acc["count"] * nc, offset=off).copy()
    return arr.reshape(acc["count"], nc) if nc > 1 else arr


def extract_front_panel_rgba(sheet_path: Path, bg_tol: int = 22) -> tuple[np.ndarray, tuple[int, int, int, int]]:
    im = Image.open(sheet_path).convert("RGB")
    arr = np.array(im, dtype=np.int16)
    h, w = arr.shape[:2]
    corners = np.vstack([
        arr[0:10, 0:10].reshape(-1, 3),
        arr[0:10, w - 10 : w].reshape(-1, 3),
        arr[h - 10 : h, 0:10].reshape(-1, 3),
        arr[h - 10 : h, w - 10 : w].reshape(-1, 3),
    ])
    bg_rgb = np.median(corners, axis=0)
    is_fg_raw = np.linalg.norm(arr - bg_rgb[None, None, :], axis=2) > bg_tol
    # Find clean whitespace valley separating Front (panel 1) from Back (panel 2) around 22%..34% of sheet width
    col_sum = is_fg_raw.sum(axis=0)
    s_l, s_r = int(w * 0.22), int(w * 0.34)
    split_x = s_l + int(np.argmin(col_sum[s_l:s_r]))
    front = arr[:, :split_x]
    fh, fw = front.shape[:2]
    is_bg = np.linalg.norm(front - bg_rgb[None, None, :], axis=2) <= bg_tol

    visited = np.zeros((fh, fw), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    for x in range(fw):
        if is_bg[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if is_bg[fh - 1, x] and not visited[fh - 1, x]:
            visited[fh - 1, x] = True
            q.append((fh - 1, x))
    for y in range(fh):
        if is_bg[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if is_bg[y, fw - 1] and not visited[y, fw - 1]:
            visited[y, fw - 1] = True
            q.append((y, fw - 1))
    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < fh and 0 <= nx < fw and not visited[ny, nx] and is_bg[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))

    fg = ~visited
    ys, xs = np.where(fg)
    if len(xs) == 0:
        raise RuntimeError(f"Empty foreground in {sheet_path}")
    bbox = (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()))
    alpha = (fg.astype(np.uint8) * 255)
    rgba = np.dstack([front.astype(np.uint8), alpha])
    return rgba, bbox


def rasterize_front_mask(pos: np.ndarray, faces: np.ndarray, x_mid: float, y_min: float, y_max: float, x0: int, y0: int, x1: int, y1: int, scale: float, dx: float, dy: float, fw: int, fh: int, g_res: int = 128, y_cut: float = 0.0) -> np.ndarray:
    cx = 0.5 * (x0 + x1)
    # Upper-body region bbox inside front panel
    v_top = max(0, int(y0 - 20))
    v_bot = min(fh, int(y1 - (y1 - y0) * 0.42))
    u_left = max(0, int(cx - (y1 - y0) * 0.28))
    u_right = min(fw, int(cx + (y1 - y0) * 0.28))

    p = pos[pos[:, 1] >= y_cut]
    u = cx + (p[:, 0] - x_mid) * scale + dx
    v = y1 - (p[:, 1] - y_min) * scale + dy

    gx = np.round((u - u_left) / max(1.0, u_right - u_left) * (g_res - 1)).astype(np.int32)
    gy = np.round((v - v_top) / max(1.0, v_bot - v_top) * (g_res - 1)).astype(np.int32)
    ok = (gx >= 0) & (gx < g_res) & (gy >= 0) & (gy < g_res)
    mask = np.zeros((g_res, g_res), dtype=bool)
    mask[gy[ok], gx[ok]] = True
    return mask


def align_front_silhouette(pos: np.ndarray, faces: np.ndarray, fg_2d: np.ndarray, bbox_2d: tuple[int, int, int, int], y_cut: float) -> tuple[float, float, float, float, float, float]:
    fh, fw = fg_2d.shape
    x0, y0, x1, y1 = bbox_2d
    ymin, ymax = float(pos[:, 1].min()), float(pos[:, 1].max())
    x_mid = 0.5 * float(pos[:, 0].min() + pos[:, 0].max())
    base_scale = float(y1 - y0) / max(1e-5, ymax - ymin)
    cx = 0.5 * (x0 + x1)

    # Crop 2D upper-body silhouette onto 128x128 grid
    g_res = 128
    v_top = max(0, int(y0 - 20))
    v_bot = min(fh, int(y1 - (y1 - y0) * 0.42))
    u_left = max(0, int(cx - (y1 - y0) * 0.28))
    u_right = min(fw, int(cx + (y1 - y0) * 0.28))
    crop_2d = Image.fromarray((fg_2d[v_top:v_bot, u_left:u_right].astype(np.uint8) * 255))
    mask_2d = np.array(crop_2d.resize((g_res, g_res), Image.Resampling.NEAREST)) > 127

    # Rasterize solid filled 3D silhouette across full upper-body crop to match mask_2d 1:1
    tri_mask = (pos[faces[:, 0], 1] >= ymin + 0.35 * (ymax - ymin)) | (pos[faces[:, 1], 1] >= ymin + 0.35 * (ymax - ymin)) | (pos[faces[:, 2], 1] >= ymin + 0.35 * (ymax - ymin))
    f_sub = faces[tri_mask]
    inv_u = 1.0 / max(1.0, u_right - u_left) * (g_res - 1)
    inv_v = 1.0 / max(1.0, v_bot - v_top) * (g_res - 1)

    def eval_iou(s_mult: float, dx: float, dy: float) -> float:
        sc = base_scale * s_mult
        gx = (cx + (pos[:, 0] - x_mid) * sc + dx - u_left) * inv_u
        gy = (y1 - (pos[:, 1] - ymin) * sc + dy - v_top) * inv_v
        im3 = Image.new("L", (g_res, g_res), 0)
        dr = ImageDraw.Draw(im3)
        for i0, i1, i2 in f_sub:
            dr.polygon([(float(gx[i0]), float(gy[i0])), (float(gx[i1]), float(gy[i1])), (float(gx[i2]), float(gy[i2]))], fill=255)
        m3 = np.array(im3) > 127
        inter = (m3 & mask_2d).sum()
        union = (m3 | mask_2d).sum()
        return float(inter) / float(max(1, union))

    best = (eval_iou(1.0, 0.0, 0.0), 1.0, 0.0, 0.0)
    # Coarse search around exact bbox fit
    for s_m in np.linspace(0.96, 1.04, 5):
        for dx in range(-6, 7, 2):
            for dy in range(-6, 7, 2):
                iou = eval_iou(float(s_m), float(dx), float(dy))
                if iou > best[0]:
                    best = (iou, float(s_m), float(dx), float(dy))
    # Fine search around best
    _, bs, bdx, bdy = best
    for s_m in np.linspace(bs - 0.015, bs + 0.015, 3):
        for dx in np.arange(bdx - 2, bdx + 2.5, 1.0):
            for dy in np.arange(bdy - 2, bdy + 2.5, 1.0):
                iou = eval_iou(float(s_m), float(dx), float(dy))
                if iou > best[0]:
                    best = (iou, float(s_m), float(dx), float(dy))

    iou, s_m, dx, dy = best
    return x_mid, ymin, cx, float(y1), base_scale * s_m, iou, dx, dy


def rasterize_front_zbuf(pos: np.ndarray, faces: np.ndarray, x_mid: float, ymin: float, cx: float, y1: float, scale: float, dx: float, dy: float, fw: int, fh: int, z_res: int = 512) -> np.ndarray:
    zbuf = np.full((z_res, z_res), -1e9, dtype=np.float32)
    u = (cx + (pos[:, 0] - x_mid) * scale + dx) / float(fw - 1) * (z_res - 1)
    v = (y1 - (pos[:, 1] - ymin) * scale + dy) / float(fh - 1) * (z_res - 1)
    z = pos[:, 2]
    for i0, i1, i2 in faces:
        u0, u1, u2 = float(u[i0]), float(u[i1]), float(u[i2])
        v0, v1, v2 = float(v[i0]), float(v[i1]), float(v[i2])
        x0 = max(0, int(math.floor(min(u0, u1, u2))))
        x1 = min(z_res - 1, int(math.ceil(max(u0, u1, u2))))
        y0 = max(0, int(math.floor(min(v0, v1, v2))))
        y1_b = min(z_res - 1, int(math.ceil(max(v0, v1, v2))))
        if x1 < x0 or y1_b < y0:
            continue
        denom = (v1 - v2) * (u0 - u2) + (u2 - u1) * (v0 - v2)
        if abs(denom) < 1e-6:
            continue
        gx, gy = np.meshgrid(
            np.arange(x0, x1 + 1, dtype=np.float32),
            np.arange(y0, y1_b + 1, dtype=np.float32),
        )
        w0 = ((v1 - v2) * (gx - u2) + (u2 - u1) * (gy - v2)) / denom
        w1 = ((v2 - v0) * (gx - u2) + (u0 - u2) * (gy - v2)) / denom
        w2 = 1.0 - w0 - w1
        inside = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
        if not inside.any():
            continue
        zp = w0 * z[i0] + w1 * z[i1] + w2 * z[i2]
        sl = zbuf[y0 : y1_b + 1, x0 : x1 + 1]
        sl[inside] = np.maximum(sl[inside], zp[inside])
    return zbuf


def process_hero(hero_id: str, rel_png: str, tex_size: int = 1024, dry_run: bool = False) -> dict:
    glb_path = RIGGED_DIR / f"{hero_id}.glb"
    png_path = TURNAROUND_DIR / rel_png
    if not glb_path.exists():
        raise FileNotFoundError(glb_path)
    if not png_path.exists():
        raise FileNotFoundError(png_path)

    gltf, bin_data = read_glb(glb_path)
    img_idx = 0
    im_bv = gltf["bufferViews"][gltf["images"][img_idx]["bufferView"]]
    off = im_bv.get("byteOffset", 0)
    orig_bytes = bytes(bin_data[off : off + im_bv["byteLength"]])
    orig_im = Image.open(io.BytesIO(orig_bytes)).convert("RGB")
    orig_size = glb_path.stat().st_size

    # Skeleton joint positions
    nodes = gltf["nodes"]
    skin = gltf["skins"][0]
    jnames = [nodes[j].get("name", "") for j in skin["joints"]]
    ibm = read_acc(gltf, bin_data, skin["inverseBindMatrices"]).reshape(-1, 4, 4)
    jpos = {nm: np.linalg.inv(ibm[i].T)[:3, 3] for i, nm in enumerate(jnames)}
    ny = float(jpos["neck"][1])
    hy = float(jpos["head"][1])
    uax = 0.5 * (abs(float(jpos["upper_arm.L"][0])) + abs(float(jpos["upper_arm.R"][0])))

    prim = gltf["meshes"][0]["primitives"][0]
    pos = read_acc(gltf, bin_data, prim["attributes"]["POSITION"]).astype(np.float32)
    uvs = read_acc(gltf, bin_data, prim["attributes"]["TEXCOORD_0"]).astype(np.float32)
    faces = read_acc(gltf, bin_data, prim["indices"]).reshape(-1, 3).astype(np.int32)
    v_nrm = np.asarray(trimesh.Trimesh(vertices=pos, faces=faces, process=False).vertex_normals, dtype=np.float32)

    front_rgba, bbox_2d = extract_front_panel_rgba(png_path)
    fh, fw = front_rgba.shape[:2]
    fg_2d = front_rgba[:, :, 3] > 200

    x_mid, ymin, cx, y1, scale, iou, dx, dy = align_front_silhouette(pos, faces, fg_2d, bbox_2d, y_cut=ny - 0.05)

    # Upsample existing atlas to tex_size x tex_size
    atlas_arr = np.array(orig_im.resize((tex_size, tex_size), Image.Resampling.LANCZOS), dtype=np.float32)

    # Rasterize UV-space buffers only for head-region triangles
    pos_buf = np.zeros((tex_size, tex_size, 3), dtype=np.float32)
    nrm_buf = np.zeros((tex_size, tex_size, 3), dtype=np.float32)
    cov_buf = np.zeros((tex_size, tex_size), dtype=bool)
    uv_px = np.empty_like(uvs)
    uv_px[:, 0] = uvs[:, 0] * (tex_size - 1)
    uv_px[:, 1] = uvs[:, 1] * (tex_size - 1)  # glTF image origin is top-left (V=0 is top row)

    head_tri_mask = (pos[faces[:, 0], 1] >= ny) | (pos[faces[:, 1], 1] >= ny) | (pos[faces[:, 2], 1] >= ny)
    for i0, i1, i2 in faces[head_tri_mask]:
        p0, p1, p2 = uv_px[i0], uv_px[i1], uv_px[i2]
        x0_b = max(0, int(math.floor(min(p0[0], p1[0], p2[0]))))
        x1_b = min(tex_size - 1, int(math.ceil(max(p0[0], p1[0], p2[0]))))
        y0_b = max(0, int(math.floor(min(p0[1], p1[1], p2[1]))))
        y1_b = min(tex_size - 1, int(math.ceil(max(p0[1], p1[1], p2[1]))))
        if x1_b < x0_b or y1_b < y0_b:
            continue
        denom = (p1[1] - p2[1]) * (p0[0] - p2[0]) + (p2[0] - p1[0]) * (p0[1] - p2[1])
        if abs(denom) < 1e-8:
            continue
        gx, gy = np.meshgrid(
            np.arange(x0_b, x1_b + 1, dtype=np.float32),
            np.arange(y0_b, y1_b + 1, dtype=np.float32),
        )
        w0 = ((p1[1] - p2[1]) * (gx - p2[0]) + (p2[0] - p1[0]) * (gy - p2[1])) / denom
        w1 = ((p2[1] - p0[1]) * (gx - p2[0]) + (p0[0] - p2[0]) * (gy - p2[1])) / denom
        w2 = 1.0 - w0 - w1
        inside = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
        if not inside.any():
            continue
        yy, xx = np.where(inside)
        ty, tx = y0_b + yy, x0_b + xx
        bw0, bw1, bw2 = w0[yy, xx][:, None], w1[yy, xx][:, None], w2[yy, xx][:, None]
        pos_buf[ty, tx] = bw0 * pos[i0] + bw1 * pos[i1] + bw2 * pos[i2]
        n = bw0 * v_nrm[i0] + bw1 * v_nrm[i1] + bw2 * v_nrm[i2]
        nrm_buf[ty, tx] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
        cov_buf[ty, tx] = True

    # Front Z-buffer visibility
    z_res = 512
    zbuf = rasterize_front_zbuf(pos, faces, x_mid, ymin, cx, y1, scale, dx, dy, fw, fh, z_res=z_res)

    vy, vx = np.where(cov_buf)
    P = pos_buf[vy, vx]
    N = nrm_buf[vy, vx]

    u_2d = cx + (P[:, 0] - x_mid) * scale + dx
    v_2d = y1 - (P[:, 1] - ymin) * scale + dy

    zx = np.clip(np.round(u_2d / float(fw - 1) * (z_res - 1)).astype(np.int32), 0, z_res - 1)
    zy = np.clip(np.round(v_2d / float(fh - 1) * (z_res - 1)).astype(np.int32), 0, z_res - 1)
    in_2d = (u_2d >= 0.0) & (u_2d <= fw - 1.0) & (v_2d >= 0.0) & (v_2d <= fh - 1.0)
    vis = ((zbuf[zy, zx] - P[:, 2]) <= 0.015) & in_2d

    # Sample 2D RGB + alpha bilinearly
    u_c = np.clip(u_2d, 0.0, fw - 1.0)
    v_c = np.clip(v_2d, 0.0, fh - 1.0)
    proj_rgb = np.stack([
        map_coordinates(front_rgba[:, :, ch].astype(np.float32), [v_c, u_c], order=1, mode="nearest")
        for ch in range(3)
    ], axis=1)
    proj_a = map_coordinates(front_rgba[:, :, 3].astype(np.float32), [v_c, u_c], order=1, mode="nearest")
    vis &= proj_a > 200.0

    # Soft feather mask strictly on front-facing face region
    a_n = smoothstep(0.32, 0.68, N[:, 2])
    a_y = smoothstep(ny + 0.005, ny + 0.025, P[:, 1]) * (1.0 - smoothstep(hy + 0.105, hy + 0.135, P[:, 1]))
    a_x = 1.0 - smoothstep(uax * 0.46, uax * 0.68, np.abs(P[:, 0]))
    alpha = (vis.astype(np.float32) * a_n * a_y * a_x)

    orig_rgb = atlas_arr[vy, vx]
    atlas_arr[vy, vx] = orig_rgb * (1.0 - alpha[:, None]) + proj_rgb * alpha[:, None]
    n_proj = int((alpha > 0.05).sum())

    # 2px gutter dilation around modified pixels so mipmaps never bleed dark borders
    mod_mask = np.zeros((tex_size, tex_size), dtype=bool)
    mod_mask[vy, vx] = alpha > 0.05
    if mod_mask.any():
        dist, (iy, ix) = distance_transform_edt(~mod_mask, return_indices=True)
        gutter = (~cov_buf) & (dist <= 2.5)
        atlas_arr[gutter] = atlas_arr[iy[gutter], ix[gutter]]

    out_im = Image.fromarray(np.clip(atlas_arr, 0, 255).astype(np.uint8), mode="RGB")
    buf = io.BytesIO()
    out_im.save(buf, format="WEBP", quality=84, method=4)
    webp_bytes = buf.getvalue()

    if not dry_run:
        write_glb_with_new_image(glb_path, gltf, bin_data, img_idx, webp_bytes)
    new_size = orig_size + (len(webp_bytes) - len(orig_bytes))

    return {
        "hero": hero_id,
        "iou": iou,
        "scale": scale,
        "dx": dx,
        "dy": dy,
        "n_proj": n_proj,
        "kb_before": orig_size / 1024.0,
        "kb_after": (glb_path.stat().st_size if not dry_run else new_size) / 1024.0,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Project 2D turnaround front faces onto visible-face rigged GLBs")
    parser.add_argument("--only", type=str, default="", help="Comma-separated hero IDs (e.g. hero_marksman_2star)")
    parser.add_argument("--tex-size", type=int, default=1024, help="Upsampled atlas size (default: 1024)")
    parser.add_argument("--dry-run", action="store_true", help="Compute registration/projection stats without writing")
    args = parser.parse_args()

    selected = FACE_MANIFEST
    if args.only:
        allow = {x.strip() for x in args.only.split(",") if x.strip()}
        selected = [(h, p) for h, p in FACE_MANIFEST if h in allow]
        if not selected:
            raise SystemExit(f"No matching heroes for --only={args.only}")

    mode = "DRY-RUN" if args.dry_run else "PROJECT"
    print(f"[{mode}] Processing {len(selected)} visible-face heroes (tex={args.tex_size}px)")
    ious = []
    for hid, rpng in selected:
        r = process_hero(hid, rpng, tex_size=args.tex_size, dry_run=args.dry_run)
        ious.append(r["iou"])
        print(
            f"  {r['hero']:28s} IoU={r['iou']:.3f} dx={r['dx']:+4.1f} dy={r['dy']:+4.1f} "
            f"proj_px={r['n_proj']:5d} {r['kb_before']:5.1f}KB->{r['kb_after']:5.1f}KB"
        )
    print(f"SUMMARY: {len(selected)} heroes | avg_IoU={np.mean(ious):.3f} | min_IoU={np.min(ious):.3f}")


if __name__ == "__main__":
    main()
