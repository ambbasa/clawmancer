#!/usr/bin/env python3
"""
Build the D1 Fantasy Guild 5x4 Battle Table GLB (battle_board_artisan.glb)
strictly matching 1,280 x 1,055 x 740 mm @ MM=0.003:
  - Outer: 3.840 x 3.165 x 2.220 u (Y_FLOOR=-2.280 -> tabletop Y=-0.060)
  - Exact 5x4 square tile grid: TILE_SIZE = 0.630 (BW=3.150, BD=2.520)
  - Dark walnut rim with arcade buttons & mini-joysticks
  - Deep navy & burgundy side panels with D1 shield emblem
  - 4 corner brass lotus sockets + glowing cyan arcane crystals
"""
import math
import os
import sys
import numpy as np
import trimesh
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from d1_dimensions import BATTLE_W, BATTLE_D, BATTLE_H, Y_FLOOR, BATTLE_TOP_Y

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(REPO_ROOT, "godot", "assets", "stage_modular")
TEX_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")
OUT_GLB = os.path.join(OUT_DIR, "battle_board_artisan.glb")


def lin(r: float, g: float, b: float, a: float = 1.0) -> list[float]:
    return [r ** 2.2, g ** 2.2, b ** 2.2, a]


def box_at(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float) -> trimesh.Trimesh:
    m = trimesh.creation.box(extents=[sx, sy, sz])
    m.apply_translation([cx, cy, cz])
    return m


def cyl_at(cx: float, cy: float, cz: float, r: float, h: float, axis: str = "y", sections: int = 10) -> trimesh.Trimesh:
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sections)
    if axis == "y":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi * 0.5, [1.0, 0.0, 0.0]))
    elif axis == "x":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi * 0.5, [0.0, 1.0, 0.0]))
    m.apply_translation([cx, cy, cz])
    return m


def crystal_at(cx: float, cy: float, cz: float, r: float = 0.11, h: float = 0.34) -> trimesh.Trimesh:
    top = trimesh.creation.cone(radius=r, height=h * 0.65, sections=6)
    top.apply_transform(trimesh.transformations.rotation_matrix(-math.pi * 0.5, [1.0, 0.0, 0.0]))
    top.apply_translation([0.0, h * 0.15, 0.0])
    bot = trimesh.creation.cone(radius=r, height=h * 0.35, sections=6)
    bot.apply_transform(trimesh.transformations.rotation_matrix(math.pi * 0.5, [1.0, 0.0, 0.0]))
    bot.apply_translation([0.0, -h * 0.02, 0.0])
    c = trimesh.util.concatenate([top, bot])
    c.apply_translation([cx, cy, cz])
    return c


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
    royal_blue = []
    crimson = []
    brass = []
    crystals = []
    d1_emblems = []

    OUT_W = BATTLE_W     # 3.840
    OUT_D = BATTLE_D     # 3.165
    BW = 3.150           # 5 * 0.630
    BD = 2.520           # 4 * 0.630
    rim_x = (OUT_W - BW) * 0.5  # 0.345
    rim_z = (OUT_D - BD) * 0.5  # 0.3225
    hx = OUT_W * 0.5     # 1.920
    hz = OUT_D * 0.5     # 1.5825
    y_top = BATTLE_TOP_Y # -0.060

    # 1. PEDESTAL BODY (Y_FLOOR=-2.280 -> y_top=-0.060)
    royal_blue.append(box_at(0.0, (Y_FLOOR + y_top) * 0.5, 0.0, OUT_W - 0.16, BATTLE_H - 0.24, OUT_D - 0.16))

    # 2. DARK WALNUT TABLETOP RIM & ARCADE DECK
    walnut.append(box_at(0.0, y_top - 0.04, -(BD * 0.5 + rim_z * 0.5), OUT_W, 0.18, rim_z))
    walnut.append(box_at(0.0, y_top - 0.04, +(BD * 0.5 + rim_z * 0.5), OUT_W, 0.18, rim_z))
    walnut.append(box_at(-(BW * 0.5 + rim_x * 0.5), y_top - 0.04, 0.0, rim_x, 0.18, BD))
    walnut.append(box_at(+(BW * 0.5 + rim_x * 0.5), y_top - 0.04, 0.0, rim_x, 0.18, BD))
    # Walnut base plinth
    walnut.append(box_at(0.0, Y_FLOOR + 0.08, 0.0, OUT_W + 0.08, 0.16, OUT_D + 0.08))

    # Arcade buttons & mini joysticks on the walnut rim (concept art detail!)
    for side_z in (-1.0, 1.0):
        rz = side_z * (BD * 0.5 + rim_z * 0.5)
        for bx in (-0.85, -0.55, 0.55, 0.85):
            brass.append(cyl_at(bx, y_top + 0.055, rz, 0.065, 0.04, axis="y", sections=10))
        # Mini joystick
        jx = 1.25 if side_z > 0 else -1.25
        brass.append(cyl_at(jx, y_top + 0.06, rz, 0.05, 0.04, axis="y", sections=8))
        brass.append(cyl_at(jx, y_top + 0.12, rz, 0.018, 0.10, axis="y", sections=8))
        crimson.append(trimesh.creation.icosphere(subdivisions=1, radius=0.045).apply_translation([jx, y_top + 0.18, rz]))
    for side_x in (-1.0, 1.0):
        rx = side_x * (BW * 0.5 + rim_x * 0.5)
        for bz in (-0.50, 0.50):
            brass.append(cyl_at(rx, y_top + 0.055, bz, 0.065, 0.04, axis="y", sections=10))

    # 3. BURGUNDY CRIMSON ACCENT BEVELS
    crimson.append(box_at(0.0, y_top - 0.18, 0.0, OUT_W + 0.02, 0.10, OUT_D + 0.02))
    crimson.append(box_at(0.0, Y_FLOOR + 0.22, 0.0, OUT_W + 0.02, 0.10, OUT_D + 0.02))

    # 4. ANTIQUE BRASS TRIM, CORNER PILLARS & 4 ARCANE CRYSTALS
    brass.append(box_at(0.0, y_top + 0.05, -(BD * 0.5 + 0.03), BW + 0.08, 0.035, 0.05))
    brass.append(box_at(0.0, y_top + 0.05, +(BD * 0.5 + 0.03), BW + 0.08, 0.035, 0.05))
    brass.append(box_at(-(BW * 0.5 + 0.03), y_top + 0.05, 0.0, 0.05, 0.035, BD))
    brass.append(box_at(+(BW * 0.5 + 0.03), y_top + 0.05, 0.0, 0.05, 0.035, BD))
    # Central 5x4 brass divider strip between Ally (2 rows) and Enemy (2 rows)
    brass.append(box_at(0.0, y_top + 0.012, 0.0, BW, 0.02, 0.032))

    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            cx_p = sx * (hx - 0.14)
            cz_p = sz * (hz - 0.14)
            walnut.append(box_at(cx_p, (Y_FLOOR + y_top) * 0.5, cz_p, 0.30, BATTLE_H, 0.30))
            brass.append(box_at(cx_p, Y_FLOOR + 0.06, cz_p, 0.38, 0.12, 0.38))
            brass.append(cyl_at(cx_p, y_top + 0.09, cz_p, 0.15, 0.08, axis="y", sections=8))
            crystals.append(crystal_at(cx_p, y_top + 0.27, cz_p, r=0.11, h=0.34))

    # 5. UV-MAPPED TOP 5x4 BOARD & D1 SIDE SHIELD EMBLEMS
    top_img = Image.open(os.path.join(TEX_DIR, "d1_battle_board_top.png")).convert("RGBA")
    atlas_img = Image.open(os.path.join(TEX_DIR, "d1_guild_props_atlas.png")).convert("RGBA")

    q_top = uv_quad((0.0, y_top + 0.005, 0.0), (BW, BD), "+y")
    q_top.visual = trimesh.visual.TextureVisuals(
        uv=q_top.visual.uv,
        material=pbr_tex_mat("ArenaTopBoardMat", top_img, 0.12, 0.38, normal_img=make_sobel_normal(top_img, 1.6)),
    )

    # BR quadrant of atlas (u=[0.51..0.99], v=[0.01..0.49]) is the D1 Shield Emblem!
    emblem_uv = (0.51, 0.01, 0.99, 0.49)
    y_emb = (Y_FLOOR + y_top) * 0.5
    d1_emblems.append(uv_quad((0.0, y_emb, hz - 0.06), (1.35, 1.35), "+z", uv_rect=emblem_uv))
    d1_emblems.append(uv_quad((0.0, y_emb, -(hz - 0.06)), (1.35, 1.35), "-z", uv_rect=emblem_uv))
    d1_emblems.append(uv_quad((-(hx - 0.06), y_emb, 0.0), (1.25, 1.35), "-x", uv_rect=emblem_uv))
    d1_emblems.append(uv_quad((+(hx - 0.06), y_emb, 0.0), (1.25, 1.35), "+x", uv_rect=emblem_uv))

    rb_img = Image.open(os.path.join(TEX_DIR, "d1_royal_blue_enamel_tile.png")).convert("RGB")
    cr_img = Image.open(os.path.join(TEX_DIR, "d1_crimson_enamel.png")).convert("RGB")
    br_img = Image.open(os.path.join(TEX_DIR, "d1_brushed_brass_tile.png")).convert("RGB")
    wn_img = Image.open(os.path.join(TEX_DIR, "dark_oak_timber.png")).convert("RGB")
    cy_img = Image.open(os.path.join(TEX_DIR, "d1_arcane_crystal_tile.png")).convert("RGB")

    scene = trimesh.Scene()
    scene.add_geometry(concat_with_mat(walnut, pbr_tex_mat("ArenaWalnut", wn_img, 0.04, 0.55, normal_img=make_sobel_normal(wn_img, 1.8, max_w=256)), tile_m=0.8), node_name="ArenaWalnut")
    scene.add_geometry(concat_with_mat(royal_blue, pbr_tex_mat("ArenaRoyalBlue", rb_img, 0.14, 0.32, normal_img=make_sobel_normal(rb_img, 1.2, max_w=256)), tile_m=1.0), node_name="ArenaRoyalBlue")
    scene.add_geometry(concat_with_mat(crimson, pbr_tex_mat("ArenaCrimson", cr_img, 0.14, 0.30, normal_img=make_sobel_normal(cr_img, 1.2, max_w=256)), tile_m=1.0), node_name="ArenaCrimson")
    scene.add_geometry(concat_with_mat(brass, pbr_tex_mat("ArenaBrass", br_img, 0.85, 0.25, normal_img=make_sobel_normal(br_img, 1.6, max_w=256)), tile_m=0.6), node_name="ArenaBrass")
    scene.add_geometry(concat_with_mat(crystals, pbr_tex_mat("ArenaCrystals", cy_img, 0.10, 0.12, normal_img=make_sobel_normal(cy_img, 2.0, max_w=256), emissive_img=cy_img, emissive_factor=[0.50, 0.90, 1.0]), tile_m=0.45), node_name="ArenaCrystals")
    scene.add_geometry(q_top, node_name="ArenaTopBoard")
    scene.add_geometry(concat_with_mat(d1_emblems, pbr_tex_mat("ArenaD1EmblemsMat", atlas_img, 0.18, 0.34)), node_name="ArenaD1Emblems")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_battle_board()
