#!/usr/bin/env python3
"""
Build the D1 Fantasy Guild 6x4 Symmetric Battle Table GLB (battle_board_artisan.glb)
matching 1,280 x 1,055 x 740 mm @ MM=0.003 AND the locked final battle concept sheet:
  - Overhanging dark walnut tabletop deck (3.840 x 3.165) with stepped molding
  - Recessed pedestal body with protruding corner pillars & stepped plinth base
  - Painterly ornate D1 shield side panels (d1_battle_side_panel.png + Sobel normal)
  - Luminous antique-gold tabletop brass card slots, arcade buttons, coins & joysticks
  - 4 sculpted octagonal brass lotus sockets + faceted hexagonal mana crystal obelisks
  - Exact 6x4 symmetric veined marble checkerboard (BW=3.300, BD=2.400; 3 Ally vs 3 Enemy cols)
    with crisp vertical antique-gold midline strip at X=0.
  - 6 draw calls total (saves 1 draw for unit diorama plinth MultiMesh).
"""
import math
import os
import sys
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from d1_dimensions import BATTLE_W, BATTLE_D, BATTLE_H, Y_FLOOR, BATTLE_TOP_Y

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(REPO_ROOT, "godot", "assets", "stage_modular")
TEX_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")
OUT_GLB = os.path.join(OUT_DIR, "battle_board_artisan.glb")


def box_at(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float) -> trimesh.Trimesh:
    m = trimesh.creation.box(extents=[sx, sy, sz])
    m.apply_translation([cx, cy, cz])
    return m


def cyl_at(cx: float, cy: float, cz: float, r: float, h: float, axis: str = "y", sections: int = 12) -> trimesh.Trimesh:
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sections)
    if axis == "y":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi * 0.5, [1.0, 0.0, 0.0]))
    elif axis == "x":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi * 0.5, [0.0, 1.0, 0.0]))
    m.apply_translation([cx, cy, cz])
    return m


def sphere_at(cx: float, cy: float, cz: float, r: float, subs: int = 1) -> trimesh.Trimesh:
    m = trimesh.creation.icosphere(subdivisions=subs, radius=r)
    m.apply_translation([cx, cy, cz])
    return m


def crystal_at(cx: float, cy: float, cz: float, r: float = 0.11, h: float = 0.36) -> trimesh.Trimesh:
    """Clean faceted 6-sided mana crystal obelisk (hex prism body + sharp pyramidal crown)."""
    body_h = h * 0.56
    tip_h = h * 0.44
    body = trimesh.creation.cylinder(radius=r, height=body_h, sections=6)
    body.apply_transform(trimesh.transformations.rotation_matrix(math.pi * 0.5, [1.0, 0.0, 0.0]))
    body.apply_translation([0.0, -h * 0.14, 0.0])

    crown = trimesh.creation.cone(radius=r, height=tip_h, sections=6)
    crown.apply_transform(trimesh.transformations.rotation_matrix(-math.pi * 0.5, [1.0, 0.0, 0.0]))
    crown.apply_translation([0.0, -h * 0.14 + body_h * 0.5, 0.0])

    c = trimesh.util.concatenate([body, crown])
    c.apply_translation([cx, cy, cz])
    return c


def crystal_cluster_at(cx: float, cy_base: float, cz: float, sx: float, sz: float) -> trimesh.Trimesh:
    """Sculpted 3-spire arcane mana crystal cluster matching D1 Concept Art (main obelisk + 2 flanking shards)."""
    parts = []
    # Main tall slender hexagonal crystal obelisk matching D1 Concept Art silhouette
    main_c = crystal_at(0.0, 0.24, 0.0, r=0.102, h=0.49)
    parts.append(main_c)
    # Flanking secondary spire tilted outward-diagonally
    sh1 = crystal_at(0.0, 0.135, 0.0, r=0.056, h=0.28)
    sh1.apply_transform(trimesh.transformations.rotation_matrix(0.26, [0.0, 0.0, -sx]))
    sh1.apply_transform(trimesh.transformations.rotation_matrix(0.20, [sz, 0.0, 0.0]))
    sh1.apply_translation([sx * 0.076, 0.0, sz * 0.042])
    parts.append(sh1)
    # Flanking tertiary spire on opposite side
    sh2 = crystal_at(0.0, 0.108, 0.0, r=0.046, h=0.22)
    sh2.apply_transform(trimesh.transformations.rotation_matrix(-0.22, [0.0, 0.0, -sx]))
    sh2.apply_transform(trimesh.transformations.rotation_matrix(-0.28, [sz, 0.0, 0.0]))
    sh2.apply_translation([-sx * 0.064, 0.0, -sz * 0.062])
    parts.append(sh2)
    cl = trimesh.util.concatenate(parts)
    cl.apply_translation([cx, cy_base, cz])
    return cl


def uv_quad(center, size, normal="+z", uv_rect=(0.0, 0.0, 1.0, 1.0)) -> trimesh.Trimesh:
    w, h = size
    hw, hh = w * 0.5, h * 0.5
    if normal == "+z":
        verts = np.array([[-hw, -hh, 0.0], [hw, -hh, 0.0], [hw, hh, 0.0], [-hw, hh, 0.0]], dtype=float)
    elif normal == "-z":
        verts = np.array([[hw, -hh, 0.0], [-hw, -hh, 0.0], [-hw, hh, 0.0], [hw, hh, 0.0]], dtype=float)
    elif normal == "+x":
        verts = np.array([[0.0, -hh, hw], [0.0, -hh, -hw], [0.0, hh, -hw], [0.0, hh, hw]], dtype=float)
    elif normal == "-x":
        verts = np.array([[0.0, -hh, -hw], [0.0, -hh, hw], [0.0, hh, hw], [0.0, hh, -hw]], dtype=float)
    elif normal == "+y":
        verts = np.array([[-hw, 0.0, hh], [hw, 0.0, hh], [hw, 0.0, -hh], [-hw, 0.0, -hh]], dtype=float)
    else:
        raise ValueError(normal)
    faces = np.array([[0, 1, 2], [0, 2, 3]], dtype=int)
    u0, v0, u1, v1 = uv_rect
    uv = np.array([[u0, v0], [u1, v0], [u1, v1], [u0, v1]], dtype=float)
    m = trimesh.Trimesh(vertices=verts, faces=faces, process=False)
    m.apply_translation(list(center))
    m.visual = trimesh.visual.TextureVisuals(uv=uv)
    return m


def make_sobel_normal(img: Image.Image, strength: float = 2.0, max_w: int = 512) -> Image.Image:
    im = img.convert("L")
    if im.width > max_w:
        im = im.resize((max_w, max(64, int(im.height * max_w / im.width))), Image.Resampling.BILINEAR)
    gray = np.asarray(im, dtype=np.float32) / 255.0
    gx = np.gradient(gray, axis=1) * strength
    gy = np.gradient(gray, axis=0) * strength
    nz = np.ones_like(gx)
    norm = np.sqrt(gx * gx + gy * gy + nz * nz)
    nrgb = np.stack([(-gx / norm) * 0.5 + 0.5, (-gy / norm) * 0.5 + 0.5, (nz / norm) * 0.5 + 0.5], axis=2)
    return Image.fromarray(np.clip(nrgb * 255.0, 0, 255).astype(np.uint8), mode="RGB")


def make_6x4_marble_board_tex() -> Image.Image:
    """High-res 1024x768 hand-crafted 6x4 veined cream & slate-blue marble arena board with gold filigree."""
    W, H = 1024, 768
    pad = 24
    cols, rows = 6, 4
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    u = xx / float(W)
    v = yy / float(H)

    # Organic marble veining field (multi-octave domain-warped sine turbulence)
    warp1 = np.sin(u * 14.0 + v * 9.0) * 0.45 + np.cos(u * 23.0 - v * 17.0) * 0.25
    warp2 = np.sin(u * 37.0 + v * 29.0 + warp1 * 3.2) * 0.35 + np.cos(u * 53.0 - v * 41.0) * 0.15
    vein = np.abs(np.sin((u * 9.5 + v * 7.2 + warp1 * 0.85 + warp2 * 0.35) * math.pi))
    fine_vein = np.power(1.0 - vein, 7.0)
    cloud = 0.5 + 0.5 * np.sin(u * 11.0 - v * 8.0 + warp1 * 1.6) * np.cos(u * 19.0 + v * 15.0)

    # Compute exact 6x4 tile coordinates inside the gold border frame
    in_x = (xx - pad) / float(W - 2 * pad)
    in_y = (yy - pad) / float(H - 2 * pad)
    c_idx = np.floor(np.clip(in_x, 0.0, 0.9999) * cols).astype(np.int32)
    r_idx = np.floor(np.clip(in_y, 0.0, 0.9999) * rows).astype(np.int32)
    is_light = ((c_idx + r_idx) % 2) == 0

    # Local tile UV for subtle beveled stone seams & tile-by-tile variation
    tx = (in_x * cols) - c_idx
    ty = (in_y * rows) - r_idx
    tile_seed = ((c_idx * 37 + r_idx * 17) % 7) / 6.0 - 0.5

    # Warm ivory-cream marble vs rich guild slate-blue marble
    light_base = np.stack([
        236.0 + tile_seed * 8.0 + cloud * 11.0 - fine_vein * 34.0,
        226.0 + tile_seed * 7.0 + cloud * 10.0 - fine_vein * 36.0,
        204.0 + tile_seed * 6.0 + cloud * 8.0 - fine_vein * 42.0,
    ], axis=2)

    dark_base = np.stack([
        74.0 + tile_seed * 6.0 + cloud * 14.0 + fine_vein * 28.0,
        92.0 + tile_seed * 7.0 + cloud * 16.0 + fine_vein * 32.0,
        108.0 + tile_seed * 8.0 + cloud * 18.0 + fine_vein * 38.0,
    ], axis=2)

    rgb = np.where(is_light[:, :, None], light_base, dark_base)

    # Crisp stone grout & directional bevel along every tile edge
    edge_d = np.minimum(np.minimum(tx, 1.0 - tx), np.minimum(ty, 1.0 - ty))
    grout_mask = edge_d < 0.018
    bevel_hi = (edge_d >= 0.018) & (edge_d < 0.042) & ((tx < 0.042) | (ty < 0.042))
    bevel_lo = (edge_d >= 0.018) & (edge_d < 0.042) & ((tx > 0.958) | (ty > 0.958))
    rgb[grout_mask] = rgb[grout_mask] * 0.58 + np.array([34.0, 28.0, 18.0]) * 0.42
    rgb[bevel_hi] = np.clip(rgb[bevel_hi] * 1.07 + 6.0, 0.0, 255.0)
    rgb[bevel_lo] = rgb[bevel_lo] * 0.90

    # Subtle warm gold edge vignette on the stone surface
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")
    d = ImageDraw.Draw(img)

    # Inlaid antique-gold outer frame & inner filigree border (matching final battle concept!)
    gold_dark = (142, 102, 42, 255)
    gold_mid = (214, 174, 88, 255)
    gold_hi = (246, 220, 146, 255)
    d.rectangle([0, 0, W - 1, H - 1], outline=gold_dark, width=pad)
    d.rectangle([5, 5, W - 6, H - 6], outline=gold_mid, width=10)
    d.rectangle([12, 12, W - 13, H - 13], outline=gold_hi, width=3)
    d.rectangle([pad - 3, pad - 3, W - pad + 2, H - pad + 2], outline=gold_dark, width=4)

    # Ornate antique-gold corner scroll flourishes inside the 4 arena corners
    for cx, cy, sx, sy in ((pad + 18, pad + 18, 1, 1), (W - pad - 18, pad + 18, -1, 1),
                           (pad + 18, H - pad - 18, 1, -1), (W - pad - 18, H - pad - 18, -1, -1)):
        d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=gold_mid, outline=gold_dark, width=2)
        d.line([(cx, cy), (cx + sx * 34, cy)], fill=gold_hi, width=3)
        d.line([(cx, cy), (cx, cy + sy * 34)], fill=gold_hi, width=3)

    # Subtle antique-gold center midline accent along X = W/2 separating Ally 3 cols & Enemy 3 cols
    mx = W // 2
    d.rectangle([mx - 4, pad, mx + 4, H - pad], fill=gold_dark)
    d.rectangle([mx - 2, pad, mx + 2, H - pad], fill=gold_mid)
    return img


def make_luminous_brass_tex(src: Image.Image) -> Image.Image:
    """Smooth brushed museum antique-brass matching Pusher v3.2 & Claw Cabinet."""
    raw = src.convert("RGB")
    soft = raw.filter(ImageFilter.GaussianBlur(radius=1.4))
    arr = np.asarray(raw, dtype=np.float32) * 0.38 + np.asarray(soft, dtype=np.float32) * 0.62
    lum = (arr[:, :, 0] * 0.299 + arr[:, :, 1] * 0.587 + arr[:, :, 2] * 0.114) / 255.0
    lum = np.clip(0.86 + (lum - float(np.mean(lum))) * 0.54, 0.62, 1.10)
    out = np.clip(np.stack([lum * 224.0, lum * 180.0, lum * 92.0], axis=-1), 0, 255).astype(np.uint8)
    return Image.fromarray(out, mode="RGB")


def make_dark_walnut_tex(src: Image.Image) -> Image.Image:
    """Deep carved espresso-walnut timber matching D1 Concept Art & Workshop ceiling rafters (zero orange oak!)."""
    arr = np.asarray(src.convert("RGB"), dtype=np.float32)
    mean = np.mean(arr, axis=(0, 1), keepdims=True)
    # Increase grain contrast, shift hue away from orange toward rich deep antique walnut (#4b2f1c)
    c = np.clip(mean + (arr - mean) * 1.48, 0, 255)
    out = np.stack([
        np.clip(c[:, :, 0] * 0.68, 0, 255),
        np.clip(c[:, :, 1] * 0.66, 0, 255),
        np.clip(c[:, :, 2] * 0.68, 0, 255),
    ], axis=-1)
    return Image.fromarray(out.astype(np.uint8), mode="RGB")


def make_d1_pedestal_tex(src: Image.Image) -> Image.Image:
    """Lift antique gold D1 shield & scrollwork clarity while preserving deep slate-navy & crimson pedestal."""
    arr = np.asarray(src.convert("RGB"), dtype=np.float32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    gold_m = np.clip((r - b * 0.58) / 75.0, 0.0, 1.0) * np.clip((g - 55.0) / 95.0, 0.0, 1.0)
    nr = np.clip(r * 1.08 + 4.0, 0, 255)
    ng = np.clip(g * 1.08 + 4.0, 0, 255)
    nb = np.clip(b * 1.12 + 6.0, 0, 255)
    gr = np.clip(r * 1.28 + 18.0, 0, 255)
    gg = np.clip(g * 1.22 + 14.0, 0, 255)
    gb = np.clip(b * 1.05 + 4.0, 0, 255)
    out = np.stack([
        nr * (1.0 - gold_m) + gr * gold_m,
        ng * (1.0 - gold_m) + gg * gold_m,
        nb * (1.0 - gold_m) + gb * gold_m,
    ], axis=-1)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGB")


def pbr_tex_mat(name: str, img: Image.Image, metallic: float, roughness: float, normal_img=None, emissive_img=None, emissive_factor=None):
    kw = dict(name=name, baseColorTexture=img, metallicFactor=metallic, roughnessFactor=roughness)
    if normal_img is not None:
        kw["normalTexture"] = normal_img
    if emissive_img is not None:
        kw["emissiveTexture"] = emissive_img
    if emissive_factor is not None:
        kw["emissiveFactor"] = emissive_factor
    return trimesh.visual.material.PBRMaterial(**kw)


def concat_with_mat(meshes: list[trimesh.Trimesh], mat, tile_m: float | None = None) -> trimesh.Trimesh:
    m = trimesh.util.concatenate(meshes)
    if tile_m is not None:
        v = m.vertices
        n = m.face_normals
        v_n = np.zeros_like(v)
        for fi, f in enumerate(m.faces):
            v_n[f] += np.abs(n[fi])
        uv = np.zeros((len(v), 2), dtype=float)
        for i in range(len(v)):
            ax = int(np.argmax(v_n[i]))
            if ax == 0:
                uv[i] = [v[i, 2] / tile_m, v[i, 1] / tile_m]
            elif ax == 1:
                uv[i] = [v[i, 0] / tile_m, v[i, 2] / tile_m]
            else:
                uv[i] = [v[i, 0] / tile_m, v[i, 1] / tile_m]
        m.visual = trimesh.visual.TextureVisuals(uv=uv, material=mat)
        return m
    uvs = [g.visual.uv for g in meshes if hasattr(g.visual, "uv") and g.visual.uv is not None]
    if len(uvs) == len(meshes):
        m.visual = trimesh.visual.TextureVisuals(uv=np.vstack(uvs), material=mat)
    else:
        m.visual = trimesh.visual.TextureVisuals(material=mat)
    return m


def build_battle_board():
    walnut = []
    crimson = []
    brass = []
    crystals = []
    d1_emblems = []

    OUT_W = BATTLE_W     # 3.840
    OUT_D = BATTLE_D     # 3.165
    BW = 3.300           # 6 * 0.550 (3 Ally cols + 3 Enemy cols!)
    BD = 2.400           # 4 * 0.600
    rim_x = (OUT_W - BW) * 0.5  # 0.270
    rim_z = (OUT_D - BD) * 0.5  # 0.3825
    hx = OUT_W * 0.5     # 1.920
    hz = OUT_D * 0.5     # 1.5825
    y_top = BATTLE_TOP_Y # -0.060

    PED_W = OUT_W - 0.56  # 3.280
    PED_D = OUT_D - 0.56  # 2.605
    phx = PED_W * 0.5     # 1.640
    phz = PED_D * 0.5     # 1.3025

    # 1. RECESSED PEDESTAL BODY (dark walnut backing behind ornate D1 shield panels — saves 1 draw!)
    ped_h = BATTLE_H - 0.58
    ped_cy = Y_FLOOR + 0.26 + ped_h * 0.5
    walnut.append(box_at(0.0, ped_cy, 0.0, PED_W - 0.14, ped_h, PED_D - 0.14))

    # Stepped carved dark walnut plinth base
    walnut.append(box_at(0.0, Y_FLOOR + 0.07, 0.0, PED_W + 0.24, 0.14, PED_D + 0.24))
    walnut.append(box_at(0.0, Y_FLOOR + 0.19, 0.0, PED_W + 0.06, 0.10, PED_D + 0.06))
    crimson.append(box_at(0.0, Y_FLOOR + 0.25, 0.0, PED_W + 0.02, 0.06, PED_D + 0.02))

    # 2. OVERHANGING DARK WALNUT TABLETOP DECK & STEPPED UNDER-MOLDING
    walnut.append(box_at(0.0, y_top - 0.06, -(BD * 0.5 + rim_z * 0.5), OUT_W, 0.16, rim_z))
    walnut.append(box_at(0.0, y_top - 0.06, +(BD * 0.5 + rim_z * 0.5), OUT_W, 0.16, rim_z))
    walnut.append(box_at(-(BW * 0.5 + rim_x * 0.5), y_top - 0.06, 0.0, rim_x, 0.16, BD))
    walnut.append(box_at(+(BW * 0.5 + rim_x * 0.5), y_top - 0.06, 0.0, rim_x, 0.16, BD))
    walnut.append(box_at(0.0, y_top - 0.19, 0.0, OUT_W - 0.14, 0.10, OUT_D - 0.14))
    crimson.append(box_at(0.0, y_top - 0.27, 0.0, PED_W + 0.10, 0.08, PED_D + 0.10))
    # Outer antique-gold tabletop edge trim beading
    brass.append(box_at(0.0, y_top + 0.015, -(hz - 0.025), OUT_W - 0.52, 0.022, 0.04))
    brass.append(box_at(0.0, y_top + 0.015, +(hz - 0.025), OUT_W - 0.52, 0.022, 0.04))
    brass.append(box_at(-(hx - 0.025), y_top + 0.015, 0.0, 0.04, 0.022, OUT_D - 0.52))
    brass.append(box_at(+(hx - 0.025), y_top + 0.015, 0.0, 0.04, 0.022, OUT_D - 0.52))

    # 2B. CARVED BRASS APRON RELIEF & STUD TRIM ALONG ALL 4 TABLETOP SIDES (Concept Art!)
    for side_z in (-1.0, 1.0):
        az = side_z * (hz + 0.008)
        brass.append(box_at(0.0, y_top - 0.055, az, OUT_W - 0.64, 0.026, 0.024))
        brass.append(box_at(0.0, y_top - 0.115, az, OUT_W - 0.72, 0.018, 0.020))
        for rx_s in (-1.15, -0.58, 0.0, 0.58, 1.15):
            brass.append(box_at(rx_s, y_top - 0.085, az, 0.056, 0.056, 0.026))
    for side_x in (-1.0, 1.0):
        ax = side_x * (hx + 0.008)
        brass.append(box_at(ax, y_top - 0.055, 0.0, 0.024, 0.026, OUT_D - 0.64))
        brass.append(box_at(ax, y_top - 0.115, 0.0, 0.020, 0.018, OUT_D - 0.72))
        for rz_s in (-0.75, 0.0, 0.75):
            brass.append(box_at(ax, y_top - 0.085, rz_s, 0.026, 0.056, 0.056))

    # 3. SCULPTED 3D TABLETOP ARCADE CONTROLS ON ALL 4 WALNUT LEDGES (Concept Art!)
    for side_z in (-1.0, 1.0):
        rz = side_z * (BD * 0.5 + rim_z * 0.5)
        # Raised brass coin-slot escutcheon plate + crisp dark recessed slot
        brass.append(box_at(-0.36 * side_z, y_top + 0.028, rz, 0.34, 0.028, 0.15))
        walnut.append(box_at(-0.36 * side_z, y_top + 0.040, rz, 0.20, 0.014, 0.042))
        # Large stepped gold arcade pushbuttons + inlaid guild coins
        for bx, rad, h_cap in [(-1.02 * side_z, 0.095, 0.038), (-0.74 * side_z, 0.072, 0.024), (0.34 * side_z, 0.074, 0.024), (0.68 * side_z, 0.095, 0.038)]:
            brass.append(cyl_at(bx, y_top + 0.028, rz, rad, 0.030, axis="y", sections=6))
            brass.append(cyl_at(bx, y_top + 0.046, rz, rad * 0.72, h_cap, axis="y", sections=6))
        # Prominent 3D brass-and-walnut tabletop joystick
        jx = 1.18 * side_z
        brass.append(cyl_at(jx, y_top + 0.032, rz, 0.092, 0.036, axis="y", sections=6))
        brass.append(cyl_at(jx, y_top + 0.056, rz, 0.056, 0.022, axis="y", sections=10))
        brass.append(cyl_at(jx, y_top + 0.132, rz, 0.022, 0.155, axis="y", sections=6))
        brass.append(sphere_at(jx, y_top + 0.224, rz, 0.064, subs=1))
        walnut.append(cyl_at(jx, y_top + 0.174, rz, 0.034, 0.020, axis="y", sections=6))

    for side_x in (-1.0, 1.0):
        rx = side_x * (BW * 0.5 + rim_x * 0.5)
        # Coin slot plate + raised gold buttons + matching 3D joystick on both side ledges!
        brass.append(box_at(rx, y_top + 0.028, -0.20 * side_x, 0.14, 0.026, 0.34))
        walnut.append(box_at(rx, y_top + 0.040, -0.20 * side_x, 0.042, 0.014, 0.20))
        for bz in (-0.64 * side_x, 0.26 * side_x):
            brass.append(cyl_at(rx, y_top + 0.028, bz, 0.078, 0.032, axis="y", sections=6))
            brass.append(cyl_at(rx, y_top + 0.046, bz, 0.056, 0.024, axis="y", sections=6))
        jz = 0.78 * side_x
        brass.append(cyl_at(rx, y_top + 0.032, jz, 0.084, 0.034, axis="y", sections=6))
        brass.append(cyl_at(rx, y_top + 0.125, jz, 0.020, 0.145, axis="y", sections=6))
        brass.append(sphere_at(rx, y_top + 0.212, jz, 0.060, subs=1))
        walnut.append(cyl_at(rx, y_top + 0.166, jz, 0.032, 0.018, axis="y", sections=6))

    # 3B. SCULPTED DARK WALNUT & BRASS SIDE BENCH TRAY (left side: x=-1.95..-3.03, seats all 6 bench minis dead-center!)
    bx_mid = -2.49
    bw_tray = 1.08
    bd_tray = 1.82
    by_top = y_top - 0.018
    walnut.append(box_at(bx_mid, by_top - 0.055, 0.0, bw_tray, 0.11, bd_tray))
    walnut.append(box_at(bx_mid + 0.14, by_top - 0.16, -0.68, bw_tray * 0.72, 0.12, 0.12))
    walnut.append(box_at(bx_mid + 0.14, by_top - 0.16, +0.68, bw_tray * 0.72, 0.12, 0.12))
    # Antique brass border frame around bench tray
    brass.append(box_at(bx_mid, by_top + 0.008, -(bd_tray * 0.5 - 0.02), bw_tray + 0.02, 0.020, 0.036))
    brass.append(box_at(bx_mid, by_top + 0.008, +(bd_tray * 0.5 - 0.02), bw_tray + 0.02, 0.020, 0.036))
    brass.append(box_at(bx_mid - bw_tray * 0.5 + 0.02, by_top + 0.008, 0.0, 0.036, 0.020, bd_tray))
    # 6 inlaid circular brass miniature slot coasters matching exact BattleStage bench_pos (-2.91 / -3.55 ÷ 1.30)
    for b_col_x in (-2.238, -2.731):
        for b_row_z in (-0.520, 0.0, 0.520):
            brass.append(cyl_at(b_col_x, by_top + 0.008, b_row_z, 0.200, 0.016, axis="y", sections=10))
            walnut.append(cyl_at(b_col_x, by_top + 0.013, b_row_z, 0.168, 0.012, axis="y", sections=10))

    # 4. BRASS INNER BORDER, TRUE VERTICAL CENTRAL 3v3 MIDLINE & 4 CORNER CRYSTAL SOCKETS
    brass.append(box_at(0.0, y_top + 0.024, -(BD * 0.5 + 0.024), BW + 0.07, 0.030, 0.048))
    brass.append(box_at(0.0, y_top + 0.024, +(BD * 0.5 + 0.024), BW + 0.07, 0.030, 0.048))
    brass.append(box_at(-(BW * 0.5 + 0.024), y_top + 0.024, 0.0, 0.048, 0.030, BD))
    brass.append(box_at(+(BW * 0.5 + 0.024), y_top + 0.024, 0.0, 0.048, 0.030, BD))
    # TRUE vertical brass midline at X = 0 separating Ally 3 columns (left) and Enemy 3 columns (right)!
    brass.append(box_at(0.0, y_top + 0.006, 0.0, 0.024, 0.012, BD))

    # 4 protruding corner pillars with stepped walnut + sculpted octagonal brass lotus sockets & cyan crystals
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            px_c = sx * (phx - 0.12)
            pz_c = sz * (phz - 0.12)
            walnut.append(box_at(px_c, ped_cy, pz_c, 0.34, ped_h + 0.08, 0.34))
            brass.append(box_at(px_c, Y_FLOOR + 0.08, pz_c, 0.42, 0.16, 0.42))
            cx_t = sx * (hx - 0.16)
            cz_t = sz * (hz - 0.16)
            walnut.append(box_at(cx_t, y_top - 0.06, cz_t, 0.38, 0.22, 0.38))
            brass.append(box_at(cx_t, y_top + 0.055, cz_t, 0.40, 0.042, 0.40))
            brass.append(cyl_at(cx_t, y_top + 0.095, cz_t, 0.175, 0.055, axis="y", sections=6))
            brass.append(cyl_at(cx_t, y_top + 0.130, cz_t, 0.140, 0.045, axis="y", sections=6))
            crystals.append(crystal_cluster_at(cx_t, y_top + 0.145, cz_t, sx, sz))

    # 5. CRISP 6x4 VEINED MARBLE BOARD TOP + ORNATE PAINTERLY D1 SHIELD SIDE PANELS
    top_img = make_6x4_marble_board_tex()
    side_panel_img = make_d1_pedestal_tex(Image.open(os.path.join(TEX_DIR, "d1_battle_side_panel.png")))

    q_top = uv_quad((0.0, y_top + 0.002, 0.0), (BW, BD), "+y")
    q_top.visual = trimesh.visual.TextureVisuals(
        uv=q_top.visual.uv,
        material=pbr_tex_mat("ArenaTopBoardMat", top_img, 0.08, 0.30, normal_img=make_sobel_normal(top_img, 1.5)),
    )

    y_emb = ped_cy
    fb_w, fb_h = PED_W - 0.44, ped_h - 0.08
    lr_w, lr_h = PED_D - 0.44, ped_h - 0.08
    d1_emblems.append(uv_quad((0.0, y_emb, phz - 0.05), (fb_w, fb_h), "+z"))
    d1_emblems.append(uv_quad((0.0, y_emb, -(phz - 0.05)), (fb_w, fb_h), "-z"))
    d1_emblems.append(uv_quad((-(phx - 0.05), y_emb, 0.0), (lr_w, lr_h), "-x"))
    d1_emblems.append(uv_quad((+(phx - 0.05), y_emb, 0.0), (lr_w, lr_h), "+x"))

    cr_img = Image.open(os.path.join(TEX_DIR, "d1_crimson_enamel.png")).convert("RGB")
    br_img = make_luminous_brass_tex(Image.open(os.path.join(TEX_DIR, "d1_brushed_brass_tile.png")))
    wn_img = make_dark_walnut_tex(Image.open(os.path.join(TEX_DIR, "dark_oak_timber.png")))
    cy_img = Image.open(os.path.join(TEX_DIR, "d1_arcane_crystal_tile.png")).convert("RGB")

    scene = trimesh.Scene()
    scene.add_geometry(concat_with_mat(walnut, pbr_tex_mat("ArenaWalnut", wn_img, 0.04, 0.44, normal_img=make_sobel_normal(wn_img, 2.3, max_w=256)), tile_m=0.8), node_name="ArenaWalnut")
    scene.add_geometry(concat_with_mat(crimson, pbr_tex_mat("ArenaCrimson", cr_img, 0.12, 0.30, normal_img=make_sobel_normal(cr_img, 1.2, max_w=256)), tile_m=1.0), node_name="ArenaCrimson")
    scene.add_geometry(concat_with_mat(brass, pbr_tex_mat("ArenaBrass", br_img, 0.80, 0.22, normal_img=make_sobel_normal(br_img, 1.6, max_w=256), emissive_img=br_img, emissive_factor=[0.05, 0.036, 0.010]), tile_m=0.6), node_name="ArenaBrass")
    scene.add_geometry(concat_with_mat(crystals, pbr_tex_mat("ArenaCrystals", cy_img, 0.10, 0.10, emissive_img=cy_img, emissive_factor=[0.42, 0.90, 1.0]), tile_m=0.45), node_name="ArenaCrystals")
    scene.add_geometry(q_top, node_name="ArenaTopBoard")
    scene.add_geometry(concat_with_mat(d1_emblems, pbr_tex_mat("ArenaD1EmblemsMat", side_panel_img, 0.22, 0.34, normal_img=make_sobel_normal(side_panel_img, 2.2))), node_name="ArenaD1Emblems")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_battle_board()
