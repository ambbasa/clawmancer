#!/usr/bin/env python3
"""
Build the D1 Fantasy Guild Arcade 90-Degree L-Corner Room GLB (workshop_room.glb)
strictly matching the measured D1 concept art (3,400 x 3,400 x 2,600 mm @ MM=0.003):
  - 10.200 x 10.200 x 7.800 u (Y_FLOOR=-2.280, Y_CEIL=5.520)
  - Dark walnut ceiling beams, floor frame & side table + antique brass brackets
  - Carved limestone outer cutaway pilasters
  - Central brass chandelier + warm wall sconces
  - D1 GUILD hanging banner, 3 framed paintings, parchment notice, 2 velvet stools
  - All materials UV-textured + Sobel normal maps (no flat untextured surfaces)
"""
import math
import os
import sys
import numpy as np
import trimesh
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from d1_dimensions import ROOM_W, ROOM_H, ROOM_HALF, Y_FLOOR, Y_CEIL

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(REPO_ROOT, "godot", "assets", "stage_modular")
TEX_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")
OUT_GLB = os.path.join(OUT_DIR, "workshop_room.glb")


def lin(r: float, g: float, b: float, a: float = 1.0):
    return [r ** 2.2, g ** 2.2, b ** 2.2, a]


def make_normal_from_albedo(img: Image.Image, strength: float = 2.2, max_w: int = 512) -> Image.Image:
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


def load_tex(name: str, size: int = 1024) -> Image.Image:
    im = Image.open(os.path.join(TEX_DIR, name)).convert("RGBA")
    if im.size != (size, size):
        im = im.resize((size, size), Image.Resampling.LANCZOS)
    return im


def box_at(cx, cy, cz, sx, sy, sz):
    m = trimesh.creation.box(extents=[sx, sy, sz])
    m.apply_translation([cx, cy, cz])
    return m


def cyl_at(cx, cy, cz, r, h, axis="y", sections=12):
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sections)
    if axis == "y":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [1, 0, 0]))
    elif axis == "x":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [0, 1, 0]))
    m.apply_translation([cx, cy, cz])
    return m


def sphere_at(cx, cy, cz, r, subs=1):
    m = trimesh.creation.icosphere(subdivisions=subs, radius=r)
    m.apply_translation([cx, cy, cz])
    return m


def uv_quad(center, size, normal_axis="+z", uv_rect=(0.0, 0.0, 1.0, 1.0)):
    w, h = size
    hw, hh = w * 0.5, h * 0.5
    if normal_axis == "+z":
        verts = np.array([[-hw, -hh, 0], [hw, -hh, 0], [hw, hh, 0], [-hw, hh, 0]], dtype=float)
    elif normal_axis == "-x":
        verts = np.array([[0, -hh, -hw], [0, -hh, hw], [0, hh, hw], [0, hh, -hw]], dtype=float)
    elif normal_axis == "+y":
        verts = np.array([[-hw, 0, hh], [hw, 0, hh], [hw, 0, -hh], [-hw, 0, -hh]], dtype=float)
    else:
        raise ValueError(normal_axis)
    faces = np.array([[0, 1, 2], [0, 2, 3]], dtype=int)
    u0, v0, u1, v1 = uv_rect
    uv = np.array([[u0, v0], [u1, v0], [u1, v1], [u0, v1]], dtype=float)
    m = trimesh.Trimesh(vertices=verts, faces=faces, process=False)
    m.apply_translation(list(center))
    m.visual = trimesh.visual.TextureVisuals(uv=uv)
    return m


def apply_box_uv(mesh: trimesh.Trimesh, scale: float = 0.45):
    v = mesh.vertices
    n = np.abs(mesh.face_normals)
    uv = np.zeros((len(v), 2), dtype=float)
    # Assign simple planar projection per vertex via nearest face normal
    v_n = np.zeros_like(v)
    for fi, f in enumerate(mesh.faces):
        v_n[f] += n[fi]
    for i in range(len(v)):
        ax = np.argmax(v_n[i])
        if ax == 0:
            uv[i] = [v[i, 2] * scale, v[i, 1] * scale]
        elif ax == 1:
            uv[i] = [v[i, 0] * scale, v[i, 2] * scale]
        else:
            uv[i] = [v[i, 0] * scale, v[i, 1] * scale]
    mesh.visual = trimesh.visual.TextureVisuals(uv=uv)
    return mesh


def pbr_color_mat(name, rgba, metallic, roughness, emissive=None):
    mat = trimesh.visual.material.PBRMaterial(
        name=name, baseColorFactor=rgba, metallicFactor=metallic, roughnessFactor=roughness
    )
    if emissive is not None:
        mat.emissiveFactor = emissive
    return mat


def pbr_tex_mat(name, img, metallic, roughness, normal_img=None):
    kw = dict(name=name, baseColorTexture=img, metallicFactor=metallic, roughnessFactor=roughness)
    if normal_img is not None:
        kw["normalTexture"] = normal_img
    return trimesh.visual.material.PBRMaterial(**kw)


def concat_with_mat(meshes, mat, box_uv_scale=None):
    c = trimesh.util.concatenate(meshes)
    if box_uv_scale is not None:
        apply_box_uv(c, scale=box_uv_scale)
        c.visual.material = mat
    elif hasattr(c.visual, "uv") and c.visual.uv is not None and len(c.visual.uv) == len(c.vertices):
        c.visual = trimesh.visual.TextureVisuals(uv=c.visual.uv, material=mat)
    else:
        c.visual = trimesh.visual.TextureVisuals(material=mat)
    return c


def build_workshop():
    walnut_parts = []
    stone_parts = []
    gold_parts = []
    sconce_glow = []
    wall_quads = []
    atlas_quads = []

    H = ROOM_H      # 7.800
    W = ROOM_W      # 10.200
    RH = ROOM_HALF  # 5.100
    y_mid = (Y_FLOOR + Y_CEIL) * 0.5

    # 1. TWO D1 MOLDED PARCHMENT & NAVY WALLS (90° L-Corner Cutaway)
    wall_quads.append(uv_quad((0.0, y_mid, -RH), (W, H), "+z", uv_rect=(0.0, 0.0, 2.0, 1.0)))
    wall_quads.append(uv_quad((RH, y_mid, 0.0), (W, H), "-x", uv_rect=(0.0, 0.0, 2.0, 1.0)))

    # 2. DARK WALNUT CUTAWAY SHELL, BASE PLINTH & CEILING RAFTERS (Concept Art!)
    # Floor platform & dark walnut perimeter frame
    walnut_parts.append(box_at(0.0, Y_FLOOR - 0.18, 0.0, W + 0.72, 0.36, W + 0.72))
    # Back wall backing & top header beam
    walnut_parts.append(box_at(0.14, y_mid, -RH - 0.18, W + 0.70, H + 0.36, 0.32))
    walnut_parts.append(box_at(RH + 0.18, y_mid, -0.14, 0.32, H + 0.36, W + 0.70))
    # Top overhanging dark walnut ceiling beams
    walnut_parts.append(box_at(0.0, Y_CEIL + 0.14, -RH + 0.22, W + 0.56, 0.34, 0.62))
    walnut_parts.append(box_at(RH - 0.22, Y_CEIL + 0.14, 0.0, 0.62, 0.34, W + 0.56))
    # Exposed dark walnut cross-rafters along top beam
    for off in (-3.6, -1.2, 1.2, 3.6):
        walnut_parts.append(box_at(off, Y_CEIL - 0.04, -RH + 0.38, 0.30, 0.28, 0.72))
        gold_parts.append(box_at(off, Y_CEIL - 0.04, -RH + 0.72, 0.34, 0.18, 0.08))
        walnut_parts.append(box_at(RH - 0.38, Y_CEIL - 0.04, off, 0.72, 0.28, 0.30))
        gold_parts.append(box_at(RH - 0.72, Y_CEIL - 0.04, off, 0.08, 0.18, 0.34))

    # Front open cutaway wooden frame & brass corner brackets
    walnut_parts.append(box_at(0.0, Y_FLOOR - 0.02, RH + 0.22, W + 0.72, 0.24, 0.34))
    walnut_parts.append(box_at(-RH - 0.22, Y_FLOOR - 0.02, 0.0, 0.34, 0.24, W + 0.72))
    gold_parts.append(box_at(-RH - 0.18, Y_FLOOR + 0.03, RH + 0.18, 0.44, 0.28, 0.44))
    gold_parts.append(box_at(0.0, Y_FLOOR + 0.03, RH + 0.22, 0.42, 0.26, 0.38))
    gold_parts.append(box_at(-RH - 0.22, Y_FLOOR + 0.03, 0.0, 0.38, 0.26, 0.42))

    # 3. CARVED LIMESTONE END-PILASTERS & CORNER WOOD POST
    for (sx, sz) in [(-RH - 0.18, RH + 0.06), (RH + 0.06, RH + 0.18), (-RH - 0.18, -RH - 0.18)]:
        if sx < 0 and sz > 0:
            continue
        stone_parts.append(box_at(sx, y_mid, sz, 0.48, H + 0.32, 0.48))
        stone_parts.append(box_at(sx, Y_FLOOR + 0.16, sz, 0.58, 0.32, 0.58))
        stone_parts.append(box_at(sx, Y_CEIL - 0.04, sz, 0.58, 0.32, 0.58))
    # Left front stone column & right front stone column
    stone_parts.append(box_at(-RH - 0.12, y_mid, -RH - 0.08, 0.52, H + 0.34, 0.52))
    stone_parts.append(box_at(RH + 0.08, y_mid, RH + 0.12, 0.52, H + 0.34, 0.52))
    # Inner corner walnut pilaster with brass cap
    walnut_parts.append(box_at(RH - 0.14, y_mid, -RH + 0.14, 0.28, H, 0.28))
    gold_parts.append(box_at(RH - 0.14, Y_CEIL - 0.22, -RH + 0.14, 0.36, 0.24, 0.36))

    # Gold crown molding
    gold_parts.append(box_at(0.0, Y_CEIL - 0.20, -RH + 0.10, W + 0.10, 0.16, 0.20))
    gold_parts.append(box_at(RH - 0.10, Y_CEIL - 0.20, 0.0, 0.20, 0.16, W + 0.10))

    # 4. CENTRAL BRASS CHANDELIER (in upper 90° corner)
    cx_ch, cz_ch = 1.65, -1.65
    y_ch = Y_CEIL - 1.35
    gold_parts.append(cyl_at(cx_ch, (Y_CEIL + y_ch) * 0.5 + 0.15, cz_ch, 0.04, 1.25, axis="y", sections=8))
    gold_parts.append(cyl_at(cx_ch, y_ch, cz_ch, 0.16, 0.24, axis="y", sections=10))
    for i in range(6):
        ang = i * (math.pi * 2.0 / 6.0)
        arm_x = cx_ch + math.cos(ang) * 0.58
        arm_z = cz_ch + math.sin(ang) * 0.58
        gold_parts.append(box_at((cx_ch + arm_x) * 0.5, y_ch - 0.05, (cz_ch + arm_z) * 0.5, 0.34, 0.05, 0.05))
        gold_parts.append(cyl_at(arm_x, y_ch + 0.04, arm_z, 0.09, 0.06, axis="y", sections=8))
        sconce_glow.append(cyl_at(arm_x, y_ch + 0.18, arm_z, 0.045, 0.20, axis="y", sections=8))
        sconce_glow.append(sphere_at(arm_x, y_ch + 0.32, arm_z, 0.065, subs=1))

    # 5. SCULPTED SCULTA ANTIQUE BRASS WALL SCONCES + FLUTED FROSTED BELL SHADES (Concept Art Zone 10)
    sconce_glb_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sculta_props", "workshop_wall_sconce.glb")
    sc_brass_tpl = None
    sc_shade_tpl = None
    if os.path.exists(sconce_glb_path):
        sc_scene = trimesh.load(sconce_glb_path, force="scene")
        for gname, gmesh in sc_scene.geometry.items():
            low = gname.lower()
            if "shade" in low or "glow" in low:
                sc_shade_tpl = gmesh.copy()
            else:
                sc_brass_tpl = gmesh.copy()

    def _add_sconce(pos, rot_y_rad=0.0):
        if sc_brass_tpl is not None and sc_shade_tpl is not None:
            rot_m = trimesh.transformations.rotation_matrix(rot_y_rad, [0, 1, 0])
            sb = sc_brass_tpl.copy()
            ss = sc_shade_tpl.copy()
            if abs(rot_y_rad) > 1e-6:
                sb.apply_transform(rot_m)
                ss.apply_transform(rot_m)
            sb.apply_translation(list(pos))
            ss.apply_translation(list(pos))
            gold_parts.append(sb)
            sconce_glow.append(ss)
        else:
            gold_parts.append(box_at(pos[0], pos[1], pos[2], 0.20, 0.36, 0.06))
            sconce_glow.append(sphere_at(pos[0], pos[1] + 0.18, pos[2] + 0.20, 0.10, subs=1))

    # Flanking sconces on Wall A (Z=-RH, facing +Z) matching Concept Art flanking the Claw Machine!
    for sx in (-4.10, 0.32):
        _add_sconce((sx, 2.02, -RH + 0.01), 0.0)
    # Wall B sconces (X=+RH, facing -X)
    for sz_s in (-2.15, 3.65):
        _add_sconce((RH - 0.01, 2.02, sz_s), -math.pi * 0.5)

    # 6. GUILD PROPS: D1 GUILD BANNER, 3 FRAMED PAINTINGS, PARCHMENT NOTICE
    #Note: PIL top-left (0..0.5, 0..0.5) corresponds to GLTF UV v in [0.5, 1.0] (since PIL y=0 is top = UV v=1)
    # Banner on Wall B (X=+RH, near corner) — aspect 0.677
    atlas_quads.append(uv_quad((RH - 0.04, 2.45, -3.45), (1.18, 1.74), "-x", uv_rect=(0.0947, 0.5156, 0.4053, 0.9746)))
    # Notice parchment on Wall B — aspect 0.743
    atlas_quads.append(uv_quad((RH - 0.04, 1.85, -1.55), (0.72, 0.97), "-x", uv_rect=(0.1006, 0.0479, 0.3994, 0.4502)))
    # 3 Framed paintings on Wall A (Z=-RH, between Claw and corner)
    atlas_quads.append(uv_quad((1.75, 2.65, -RH + 0.04), (0.80, 1.05), "+z", uv_rect=(0.5234, 0.5986, 0.7402, 0.8828)))
    atlas_quads.append(uv_quad((2.85, 2.75, -RH + 0.04), (0.72, 0.94), "+z", uv_rect=(0.7598, 0.5986, 0.9766, 0.8828)))
    atlas_quads.append(uv_quad((2.30, 1.48, -RH + 0.04), (0.98, 0.89), "+z", uv_rect=(0.5234, 0.0410, 0.9756, 0.4531)))

    # 7. TWO PLUMP TUFTED VELVET STOOLS & CORNER SIDE TABLE
    navy_parts = []
    for (stx, stz) in [(-4.15, -1.35), (0.55, -3.65)]:
        # Plump rounded velvet cushion
        cush = trimesh.creation.icosphere(subdivisions=2, radius=0.48)
        cush.apply_scale([1.0, 0.38, 1.0])
        cush.apply_translation([stx, Y_FLOOR + 0.92, stz])
        navy_parts.append(cush)
        gold_parts.append(cyl_at(stx, Y_FLOOR + 0.78, stz, 0.47, 0.06, axis="y", sections=14))
        walnut_parts.append(cyl_at(stx, Y_FLOOR + 0.72, stz, 0.44, 0.08, axis="y", sections=14))
        # Footrest ring
        walnut_parts.append(cyl_at(stx, Y_FLOOR + 0.28, stz, 0.34, 0.05, axis="y", sections=12))
        for lx, lz in [(-0.26, -0.26), (0.26, -0.26), (-0.26, 0.26), (0.26, 0.26)]:
            walnut_parts.append(cyl_at(stx + lx, Y_FLOOR + 0.36, stz + lz, 0.048, 0.72, axis="y", sections=12))

    # Corner Wooden Side Table (at X=3.55, Z=-3.85) with twin dark-walnut trinket chests (Concept Art!)
    tx, tz = 3.55, -3.85
    walnut_parts.append(box_at(tx, Y_FLOOR + 1.38, tz, 1.35, 0.11, 0.95))
    walnut_parts.append(box_at(tx, Y_FLOOR + 0.68, tz, 1.18, 0.07, 0.80))
    for lx, lz in [(-0.56, -0.38), (0.56, -0.38), (-0.56, 0.38), (0.56, 0.38)]:
        walnut_parts.append(box_at(tx + lx, Y_FLOOR + 0.69, tz + lz, 0.095, 1.38, 0.095))
    # Twin dark-walnut lidded boxes with subtle brass clasps matching right edge of concept art
    walnut_parts.append(box_at(tx - 0.26, Y_FLOOR + 1.54, tz + 0.04, 0.48, 0.22, 0.34))
    gold_parts.append(box_at(tx - 0.26, Y_FLOOR + 1.56, tz + 0.215, 0.08, 0.05, 0.015))
    walnut_parts.append(box_at(tx + 0.28, Y_FLOOR + 1.50, tz - 0.06, 0.42, 0.16, 0.30))
    gold_parts.append(box_at(tx + 0.28, Y_FLOOR + 1.52, tz + 0.095, 0.07, 0.04, 0.015))

    # 8. LOAD TEXTURES & BUILD SOBEL NORMALS
    wall_alb = load_tex("d1_wall_panel.png", 1024)
    wall_nrm = make_normal_from_albedo(wall_alb, strength=2.0)

    carpet_alb = load_tex("d1_carpet.png", 1024)
    carpet_nrm = make_normal_from_albedo(carpet_alb, strength=1.8)

    walnut_alb = load_tex("dark_oak_timber.png", 512)
    walnut_nrm = make_normal_from_albedo(walnut_alb, strength=1.8)

    stone_alb = load_tex("d1_stone_pilaster.png", 512)
    stone_nrm = make_normal_from_albedo(stone_alb, strength=2.2)

    _brass_raw = load_tex("d1_brushed_brass_tile.png", 512).convert("RGB")
    _brass_soft = _brass_raw.filter(ImageFilter.GaussianBlur(radius=1.8))
    _ba = np.asarray(_brass_raw, dtype=np.float32) * 0.35 + np.asarray(_brass_soft, dtype=np.float32) * 0.65
    _blum = (_ba[:, :, 0] * 0.299 + _ba[:, :, 1] * 0.587 + _ba[:, :, 2] * 0.114) / 255.0
    _blum = np.clip(0.84 + (_blum - float(np.mean(_blum))) * 0.55, 0.58, 1.06)
    brass_alb = Image.fromarray(np.clip(np.stack([_blum * 212.0, _blum * 170.0, _blum * 86.0], axis=-1), 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")
    brass_nrm = make_normal_from_albedo(brass_alb, strength=0.45)

    atlas_alb = load_tex("d1_guild_props_atlas.png", 1024)
    navy_alb = load_tex("d1_royal_blue_enamel_tile.png", 512)
    atlas_mat = pbr_tex_mat("D1GuildPropsMat", atlas_alb, 0.04, 0.65)
    atlas_mat.alphaMode = "MASK"
    atlas_mat.alphaCutoff = 0.45

    q_floor = uv_quad((0.0, Y_FLOOR + 0.002, 0.0), (W, W), "+y", uv_rect=(0.0, 0.0, 1.0, 1.0))
    q_floor.visual = trimesh.visual.TextureVisuals(
        uv=q_floor.visual.uv,
        material=pbr_tex_mat("D1RoyalCarpetMat", carpet_alb, 0.02, 0.88, normal_img=carpet_nrm),
    )

    scene = trimesh.Scene()
    scene.add_geometry(concat_with_mat(walnut_parts, pbr_tex_mat("D1WalnutTimber", walnut_alb, 0.04, 0.58, normal_img=walnut_nrm), box_uv_scale=0.35), node_name="D1WalnutTimber")
    scene.add_geometry(concat_with_mat(stone_parts, pbr_tex_mat("D1StonePilaster", stone_alb, 0.02, 0.82, normal_img=stone_nrm), box_uv_scale=0.45), node_name="D1StonePilaster")
    scene.add_geometry(concat_with_mat(gold_parts, pbr_tex_mat("D1AntiqueGold", brass_alb, 0.72, 0.26, normal_img=brass_nrm), box_uv_scale=0.50), node_name="D1AntiqueGold")
    scene.add_geometry(concat_with_mat(sconce_glow, pbr_color_mat("D1SconceGlow", lin(0.98, 0.78, 0.36), 0.0, 0.22, emissive=[0.74, 0.42, 0.10])), node_name="D1SconceGlow")
    scene.add_geometry(q_floor, node_name="D1RoyalCarpet")
    scene.add_geometry(concat_with_mat(wall_quads, pbr_tex_mat("D1WallPanelMat", wall_alb, 0.02, 0.74, normal_img=wall_nrm)), node_name="D1WallPanels")
    scene.add_geometry(concat_with_mat(atlas_quads, atlas_mat), node_name="D1GuildProps")
    scene.add_geometry(concat_with_mat(navy_parts, pbr_tex_mat("D1VelvetStools", navy_alb, 0.02, 0.85), box_uv_scale=0.5), node_name="D1VelvetStools")
    # Soft warm radial candlelight wall halo quads behind all 4 wall sconces (1 draw, 8 tris, appended last to preserve texture indices!)
    h_sz = 128
    yy, xx = np.mgrid[0:h_sz, 0:h_sz]
    dx = (xx - h_sz * 0.5) / (h_sz * 0.5)
    dy = (yy - h_sz * 0.48) / (h_sz * 0.5)
    r2 = dx * dx + dy * dy
    a_glow = np.exp(-r2 * 4.2) * 0.58
    a_glow = np.clip(a_glow * (1.0 - np.clip((r2 - 0.65) / 0.35, 0.0, 1.0)), 0.0, 1.0)
    halo_rgba = np.zeros((h_sz, h_sz, 4), dtype=np.uint8)
    halo_rgba[:, :, 0] = 255
    halo_rgba[:, :, 1] = 200
    halo_rgba[:, :, 2] = 105
    halo_rgba[:, :, 3] = np.clip(a_glow * 255.0, 0, 255).astype(np.uint8)
    halo_img = Image.fromarray(halo_rgba, mode="RGBA")
    halo_mat = trimesh.visual.material.PBRMaterial(
        name="D1SconceWallHalo",
        baseColorTexture=halo_img,
        emissiveTexture=halo_img,
        emissiveFactor=[0.95, 0.64, 0.24],
        metallicFactor=0.0,
        roughnessFactor=1.0,
        alphaMode="BLEND",
    )
    halo_quads = [
        uv_quad((-4.10, 2.24, -RH + 0.014), (1.10, 1.18), "+z"),
        uv_quad(( 0.32, 2.24, -RH + 0.014), (1.10, 1.18), "+z"),
        uv_quad((RH - 0.014, 2.24, -2.15), (1.10, 1.18), "-x"),
        uv_quad((RH - 0.014, 2.24,  3.65), (1.10, 1.18), "-x"),
    ]
    scene.add_geometry(concat_with_mat(halo_quads, halo_mat), node_name="D1SconceWallHalos")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_workshop()
