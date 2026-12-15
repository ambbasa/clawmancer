#!/usr/bin/env python3
"""
Build the D1 Fantasy Guild 5x4 Battle Table Console GLB
(godot/assets/stage_modular/battle_board_artisan.glb) matching BattleStage.gd
and our locked 5-view blueprint (watermarked_img_17924019844899883229.png):
  - Playfield: COLS=5, ROWS=4, TILE_SIZE=1.08 => 5.40 W x 4.32 D at Y = 0.0
  - Sculpted Royal-Blue & Antique-Gold arcade pedestal console resting on Y = -2.28 floor
  - 4 glowing faceted cyan-gold arcane crystal beacons mounted at the 4 corners
  - Hand-painted 2D UV textures + Sobel normal maps on:
      1. Top 5x4 inlaid ivory-marble & slate checkerboard arena (5.40 x 4.32)
      2. Front & Back royal-blue guild crest panels (5.50 x 1.85)
      3. Left & Right royal-blue brass mana-vent panels (4.42 x 1.85)
  - 7 merged material groups (7 draw calls), clean low-poly silhouette.
"""
import math
import os
import numpy as np
import trimesh
from PIL import Image

BASE_DIR = os.path.dirname(__file__)
TEX_DIR = os.path.join(BASE_DIR, "textures")
OUT_DIR = os.path.join(BASE_DIR, "..", "godot", "assets", "stage_modular")
OUT_GLB = os.path.join(OUT_DIR, "battle_board_artisan.glb")


def lin(r: float, g: float, b: float, a: float = 1.0) -> list[float]:
    return [r ** 2.2, g ** 2.2, b ** 2.2, a]


def box_at(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float) -> trimesh.Trimesh:
    m = trimesh.creation.box(extents=[sx, sy, sz])
    m.apply_translation([cx, cy, cz])
    return m


def cyl_at(cx: float, cy: float, cz: float, r: float, h: float, axis: str = "y", sections: int = 12) -> trimesh.Trimesh:
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sections)
    if axis == "x":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [0, 1, 0]))
    elif axis == "z":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [1, 0, 0]))
    m.apply_translation([cx, cy, cz])
    return m


def crystal_at(cx: float, cy: float, cz: float, r: float = 0.15, h: float = 0.48) -> trimesh.Trimesh:
    """Upright faceted 6-sided double-pointed arcane crystal beacon along +Y."""
    top = trimesh.creation.cone(radius=r, height=h * 0.68, sections=6)
    top.apply_transform(trimesh.transformations.rotation_matrix(-math.pi / 2.0, [1, 0, 0]))
    bot = trimesh.creation.cone(radius=r, height=h * 0.32, sections=6)
    bot.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [1, 0, 0]))
    m = trimesh.util.concatenate([top, bot])
    m.apply_translation([cx, cy, cz])
    return m


def uv_quad(center, size, normal="+z") -> trimesh.Trimesh:
    w, h = size
    cx, cy, cz = center
    if normal == "+z":
        verts = np.array([
            [cx - w / 2, cy - h / 2, cz],
            [cx + w / 2, cy - h / 2, cz],
            [cx + w / 2, cy + h / 2, cz],
            [cx - w / 2, cy + h / 2, cz],
        ], dtype=np.float64)
    elif normal == "-z":
        verts = np.array([
            [cx + w / 2, cy - h / 2, cz],
            [cx - w / 2, cy - h / 2, cz],
            [cx - w / 2, cy + h / 2, cz],
            [cx + w / 2, cy + h / 2, cz],
        ], dtype=np.float64)
    elif normal == "+y":
        verts = np.array([
            [cx - w / 2, cy, cz + h / 2],
            [cx + w / 2, cy, cz + h / 2],
            [cx + w / 2, cy, cz - h / 2],
            [cx - w / 2, cy, cz - h / 2],
        ], dtype=np.float64)
    elif normal == "-x":
        verts = np.array([
            [cx, cy - h / 2, cz - w / 2],
            [cx, cy - h / 2, cz + w / 2],
            [cx, cy + h / 2, cz + w / 2],
            [cx, cy + h / 2, cz - w / 2],
        ], dtype=np.float64)
    elif normal == "+x":
        verts = np.array([
            [cx, cy - h / 2, cz + w / 2],
            [cx, cy - h / 2, cz - w / 2],
            [cx, cy + h / 2, cz - w / 2],
            [cx, cy + h / 2, cz + w / 2],
        ], dtype=np.float64)
    else:
        raise ValueError(normal)
    faces = np.array([[0, 1, 2], [0, 2, 3]], dtype=np.int64)
    uv = np.array([[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]], dtype=np.float64)
    m = trimesh.Trimesh(vertices=verts, faces=faces, process=False)
    m.visual = trimesh.visual.TextureVisuals(uv=uv)
    return m


def make_sobel_normal(img: Image.Image, strength: float = 2.0, max_w: int = 512) -> Image.Image:
    w, h = img.size
    if w > max_w:
        nh = max(16, int(round(h * (max_w / float(w)))))
        img = img.resize((max_w, nh), Image.LANCZOS)
    gray = np.asarray(img.convert("L"), dtype=np.float32) / 255.0
    gp = np.pad(gray, 1, mode="edge")
    gx = (gp[:-2, 2:] + 2.0 * gp[1:-1, 2:] + gp[2:, 2:]) - (gp[:-2, :-2] + 2.0 * gp[1:-1, :-2] + gp[2:, :-2])
    gy = (gp[2:, :-2] + 2.0 * gp[2:, 1:-1] + gp[2:, 2:]) - (gp[:-2, :-2] + 2.0 * gp[:-2, 1:-1] + gp[:-2, 2:])
    nx = -gx * strength
    ny = -gy * strength
    nz = np.ones_like(nx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    rgb = np.stack([(nx * inv * 0.5 + 0.5), (ny * inv * 0.5 + 0.5), (nz * inv * 0.5 + 0.5)], axis=-1)
    return Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), mode="RGB")


def pbr_color_mat(name: str, rgba: list[float], metallic: float, roughness: float, emissive=None):
    kw = dict(name=name, baseColorFactor=rgba, metallicFactor=metallic, roughnessFactor=roughness)
    if emissive is not None:
        kw["emissiveFactor"] = emissive
    return trimesh.visual.material.PBRMaterial(**kw)


def pbr_tex_mat(name: str, img: Image.Image, metallic: float, roughness: float, normal_img=None, emissive_img=None, emissive_factor=None):
    kw = dict(name=name, baseColorTexture=img, metallicFactor=metallic, roughnessFactor=roughness)
    if normal_img is not None:
        kw["normalTexture"] = normal_img
    if emissive_img is not None:
        kw["emissiveTexture"] = emissive_img
        kw["emissiveFactor"] = emissive_factor if emissive_factor is not None else [0.55, 0.90, 1.0]
    return trimesh.visual.material.PBRMaterial(**kw)


def concat_with_mat(meshes: list[trimesh.Trimesh], mat, tile_m: float | None = None) -> trimesh.Trimesh:
    m = trimesh.util.concatenate(meshes)
    if tile_m is not None and tile_m > 0.0:
        scale = 1.0 / tile_m
        v = m.vertices[m.faces].reshape(-1, 3)
        f = np.arange(len(v), dtype=np.int64).reshape(-1, 3)
        n = np.abs(np.repeat(m.face_normals, 3, axis=0))
        uv = np.zeros((len(v), 2), dtype=np.float64)
        mx = (n[:, 0] >= n[:, 1]) & (n[:, 0] >= n[:, 2])
        my = (n[:, 1] > n[:, 0]) & (n[:, 1] >= n[:, 2])
        mz = ~(mx | my)
        uv[mx, 0] = v[mx, 2] * scale; uv[mx, 1] = v[mx, 1] * scale
        uv[my, 0] = v[my, 0] * scale; uv[my, 1] = v[my, 2] * scale
        uv[mz, 0] = v[mz, 0] * scale; uv[mz, 1] = v[mz, 1] * scale
        out = trimesh.Trimesh(vertices=v, faces=f, process=False)
        out.visual = trimesh.visual.TextureVisuals(uv=uv, material=mat)
        return out
    m.visual = trimesh.visual.TextureVisuals(material=mat)
    return m


def build_battle_board():
    royal_blue = []
    crimson = []
    brass = []
    crystals = []

    BW = 5.40  # 5 * 1.08 exact BattleStage playfield width
    BD = 4.32  # 4 * 1.08 exact BattleStage playfield depth
    rim = 0.36
    OUT_W = BW + rim * 2.0  # 6.12
    OUT_D = BD + rim * 2.0  # 5.04
    hx = OUT_W * 0.5        # 3.06
    hz = OUT_D * 0.5        # 2.52

    # 1. ROYAL-BLUE SCULPTED CONSOLE BODY & UNDER-BED
    # Solid sculpted royal-blue pedestal body (Y in [-2.10, -0.06])
    royal_blue.append(box_at(0.0, -1.08, 0.0, OUT_W - 0.18, 2.04, OUT_D - 0.18))
    # Raised outer beveled rails framing the recessed 5x4 marble arena
    royal_blue.append(box_at(0.0, 0.04, -(BD * 0.5 + rim * 0.5), OUT_W, 0.16, rim))
    royal_blue.append(box_at(0.0, 0.04, +(BD * 0.5 + rim * 0.5), OUT_W, 0.16, rim))
    royal_blue.append(box_at(-(BW * 0.5 + rim * 0.5), 0.04, 0.0, rim, 0.16, BD))
    royal_blue.append(box_at(+(BW * 0.5 + rim * 0.5), 0.04, 0.0, rim, 0.16, BD))

    # 2. CRIMSON ENAMEL ACCENT BEVELS (tying visually to Claw & Coin Pusher!)
    crimson.append(box_at(0.0, -0.10, 0.0, OUT_W + 0.04, 0.12, OUT_D + 0.04))
    crimson.append(box_at(0.0, -2.06, 0.0, OUT_W + 0.04, 0.12, OUT_D + 0.04))

    # 3. BRUSHED ANTIQUE-GOLD TRIM, SCULPTED CORNER PILLARS, CRYSTAL SOCKETS & PEDESTAL FEET
    # Upper lip & lower plinth gold moldings
    brass.append(box_at(0.0, 0.135, -(BD * 0.5 + rim * 0.5), OUT_W + 0.06, 0.045, rim + 0.04))
    brass.append(box_at(0.0, 0.135, +(BD * 0.5 + rim * 0.5), OUT_W + 0.06, 0.045, rim + 0.04))
    brass.append(box_at(-(BW * 0.5 + rim * 0.5), 0.135, 0.0, rim + 0.04, 0.045, BD))
    brass.append(box_at(+(BW * 0.5 + rim * 0.5), 0.135, 0.0, rim + 0.04, 0.045, BD))
    brass.append(box_at(0.0, -2.18, 0.0, OUT_W + 0.14, 0.12, OUT_D + 0.14))

    # 4 corner pillars + flared pedestal feet (floor Y = -2.28) + arcane crystal sockets + 4 glowing crystals!
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            cx_p = sx * (hx - 0.16)
            cz_p = sz * (hz - 0.16)
            # Corner brass pillar
            brass.append(box_at(cx_p, -1.04, cz_p, 0.40, 2.34, 0.40))
            # Flared pedestal foot resting flush on Y = -2.28 floor
            brass.append(box_at(cx_p, -2.22, cz_p, 0.54, 0.12, 0.54))
            # Sculpted crystal lotus socket on top of corner pillar
            brass.append(cyl_at(cx_p, 0.22, cz_p, 0.22, 0.12, axis="y", sections=8))
            brass.append(cyl_at(cx_p, 0.30, cz_p, 0.16, 0.06, axis="y", sections=8))
            # Glowing faceted cyan-gold arcane crystal beacon
            crystals.append(crystal_at(cx_p, 0.52, cz_p, r=0.16, h=0.46))

    # 4. HAND-PAINTED 2D UV TEXTURED SURFACES + SOBEL NORMAL MAPS
    top_img = Image.open(os.path.join(TEX_DIR, "d1_battle_board_top.png")).convert("RGBA")
    fb_img = Image.open(os.path.join(TEX_DIR, "d1_battle_front_back.png")).convert("RGBA")
    side_img = Image.open(os.path.join(TEX_DIR, "d1_battle_sides.png")).convert("RGBA")

    # Top 5x4 marble arena board (Y = +0.008, exact 5.40 x 4.32)
    q_top = uv_quad((0.0, 0.008, 0.0), (BW, BD), "+y")
    q_top.visual = trimesh.visual.TextureVisuals(
        uv=q_top.visual.uv,
        material=pbr_tex_mat("ArenaTopBoardMat", top_img, 0.16, 0.36, normal_img=make_sobel_normal(top_img, 1.8)),
    )

    # Front (+Z) & Back (-Z) console skirt panels (5.46 x 1.84)
    fb_mat = pbr_tex_mat("ArenaFrontBackMat", fb_img, 0.22, 0.30, normal_img=make_sobel_normal(fb_img, 2.4))
    q_front = uv_quad((0.0, -1.08, hz - 0.08), (5.46, 1.84), "+z")
    q_back = uv_quad((0.0, -1.08, -(hz - 0.08)), (5.46, 1.84), "-z")
    q_fb = trimesh.util.concatenate([q_front, q_back])
    q_fb.visual = trimesh.visual.TextureVisuals(uv=np.vstack([q_front.visual.uv, q_back.visual.uv]), material=fb_mat)

    # Left (-X) & Right (+X) console side skirt panels (4.38 x 1.84)
    side_mat = pbr_tex_mat("ArenaSidesMat", side_img, 0.22, 0.30, normal_img=make_sobel_normal(side_img, 2.4))
    q_left = uv_quad((-(hx - 0.08), -1.08, 0.0), (4.38, 1.84), "-x")
    q_right = uv_quad((+(hx - 0.08), -1.08, 0.0), (4.38, 1.84), "+x")
    q_sides = trimesh.util.concatenate([q_left, q_right])
    q_sides.visual = trimesh.visual.TextureVisuals(uv=np.vstack([q_left.visual.uv, q_right.visual.uv]), material=side_mat)

    rb_img = Image.open(os.path.join(TEX_DIR, "d1_royal_blue_enamel_tile.png")).convert("RGB")
    cr_img = Image.open(os.path.join(TEX_DIR, "d1_crimson_enamel.png")).convert("RGB").resize((512, 512), Image.LANCZOS)
    br_img = Image.open(os.path.join(TEX_DIR, "d1_brushed_brass_tile.png")).convert("RGB")
    cy_img = Image.open(os.path.join(TEX_DIR, "d1_arcane_crystal_tile.png")).convert("RGB")

    scene = trimesh.Scene()
    scene.add_geometry(concat_with_mat(royal_blue, pbr_tex_mat("ArenaRoyalBlue", rb_img, 0.16, 0.28, normal_img=make_sobel_normal(rb_img, 1.4, max_w=256)), tile_m=1.2), node_name="ArenaRoyalBlue")
    scene.add_geometry(concat_with_mat(crimson, pbr_tex_mat("ArenaCrimson", cr_img, 0.14, 0.28, normal_img=make_sobel_normal(cr_img, 1.4, max_w=256)), tile_m=1.0), node_name="ArenaCrimson")
    scene.add_geometry(concat_with_mat(brass, pbr_tex_mat("ArenaBrass", br_img, 0.86, 0.24, normal_img=make_sobel_normal(br_img, 1.8, max_w=256)), tile_m=0.8), node_name="ArenaBrass")
    scene.add_geometry(concat_with_mat(crystals, pbr_tex_mat("ArenaCrystals", cy_img, 0.12, 0.12, normal_img=make_sobel_normal(cy_img, 2.2, max_w=256), emissive_img=cy_img, emissive_factor=[0.55, 0.92, 1.0]), tile_m=0.45), node_name="ArenaCrystals")
    scene.add_geometry(q_top, node_name="ArenaTopBoard")
    scene.add_geometry(q_fb, node_name="ArenaFrontBack")
    scene.add_geometry(q_sides, node_name="ArenaSides")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_battle_board()
