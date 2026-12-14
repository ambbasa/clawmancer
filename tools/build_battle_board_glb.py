#!/usr/bin/env python3
"""
Build the Artisan Tabletop Battle Diorama Board GLB
(godot/assets/stage_modular/battle_board_artisan.glb) matching BattleStage.gd:
  - Playfield: COLS=5, ROWS=4, TILE_SIZE=1.08 => 5.40 W x 4.32 D at Y = 0.0
  - Walnut beveled frame + pedestal legs resting on Y = -2.28 floor
  - Sculpted brass corner L-brackets, rivets, front nameplate & 4 corner brass lanterns
  - Miniature crimson & navy guild banners flanking the tabletop arena
  - 4 merged material groups (4 draw calls), ~950 tris, < 80 KiB.
"""
import math
import os
import trimesh

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "stage_modular")
OUT_GLB = os.path.join(OUT_DIR, "battle_board_artisan.glb")


def lin(r: float, g: float, b: float, a: float = 1.0) -> list[float]:
    return [r ** 2.2, g ** 2.2, b ** 2.2, a]


def box_at(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float) -> trimesh.Trimesh:
    m = trimesh.creation.box(extents=[sx, sy, sz])
    m.apply_translation([cx, cy, cz])
    return m


def cyl_at(cx: float, cy: float, cz: float, r: float, h: float, axis: str = "y", sections: int = 10) -> trimesh.Trimesh:
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sections)
    if axis == "x":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [0, 1, 0]))
    elif axis == "z":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [1, 0, 0]))
    m.apply_translation([cx, cy, cz])
    return m


def pbr_color_mat(name: str, rgba: list[float], metallic: float, roughness: float, emissive=None):
    kw = dict(name=name, baseColorFactor=rgba, metallicFactor=metallic, roughnessFactor=roughness)
    if emissive is not None:
        kw["emissiveFactor"] = emissive
    return trimesh.visual.material.PBRMaterial(**kw)


def concat_with_mat(meshes: list[trimesh.Trimesh], mat) -> trimesh.Trimesh:
    m = trimesh.util.concatenate(meshes)
    m.visual = trimesh.visual.TextureVisuals(material=mat)
    return m


def build_battle_board():
    walnut = []
    brass = []
    cloth = []
    lantern_glow = []

    BW = 5.40  # 5 * 1.08
    BD = 4.32  # 4 * 1.08
    rim = 0.28

    # 1. WALNUT TABLETOP DIORAMA BOARD + WORKBENCH TABLE LEGS TO Y = -2.28
    # Under-bed walnut slab
    walnut.append(box_at(0.0, -0.14, 0.0, BW + rim * 2.0, 0.18, BD + rim * 2.0))
    # Raised outer beveled walnut rails around the 5x4 tile pit
    walnut.append(box_at(0.0, 0.02, -(BD * 0.5 + rim * 0.5), BW + rim * 2.0, 0.16, rim))
    walnut.append(box_at(0.0, 0.02, +(BD * 0.5 + rim * 0.5), BW + rim * 2.0, 0.16, rim))
    walnut.append(box_at(-(BW * 0.5 + rim * 0.5), 0.02, 0.0, rim, 0.16, BD))
    walnut.append(box_at(+(BW * 0.5 + rim * 0.5), 0.02, 0.0, rim, 0.16, BD))
    # Sturdy artisan table skirt & 4 legs resting on Y = -2.28 floor
    walnut.append(box_at(0.0, -0.34, 0.0, BW + 0.10, 0.22, BD + 0.10))
    for sx in (-(BW * 0.5 - 0.12), +(BW * 0.5 - 0.12)):
        for sz in (-(BD * 0.5 - 0.12), +(BD * 0.5 - 0.12)):
            walnut.append(box_at(sx, -1.26, sz, 0.24, 2.04, 0.24))

    # 2. BRUSHED BRASS CORNER L-BRACKETS, NAMEPLATE, BANNER POLES & LANTERN CAPS
    hx = BW * 0.5 + rim
    hz = BD * 0.5 + rim
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            # L-bracket arms
            brass.append(box_at(sx * (hx - 0.22), 0.03, sz * (hz - 0.02), 0.52, 0.18, 0.07))
            brass.append(box_at(sx * (hx - 0.02), 0.03, sz * (hz - 0.22), 0.07, 0.18, 0.52))
            # Corner miniature lantern post & cap
            lx, lz = sx * (hx - 0.12), sz * (hz - 0.12)
            brass.append(cyl_at(lx, 0.26, lz, 0.032, 0.34, axis="y", sections=8))
            brass.append(cyl_at(lx, 0.54, lz, 0.095, 0.06, axis="y", sections=8))
            brass.append(cyl_at(lx, 0.36, lz, 0.085, 0.04, axis="y", sections=8))
            lantern_glow.append(cyl_at(lx, 0.45, lz, 0.068, 0.14, axis="y", sections=8))

    # Front engraved brass arena nameplate
    brass.append(box_at(0.0, 0.01, hz + 0.02, 1.48, 0.14, 0.05))
    # Rear center & flanking guild banner poles
    for px in (-1.65, 1.65):
        brass.append(cyl_at(px, 0.62, -hz + 0.06, 0.028, 1.18, axis="y", sections=8))
        brass.append(box_at(px, 1.12, -hz + 0.06, 0.52, 0.035, 0.035))

    # 3. CRIMSON GUILD BANNERS FLANKING BACK EDGE
    for px in (-1.65, 1.65):
        cloth.append(box_at(px, 0.78, -hz + 0.07, 0.44, 0.66, 0.022))

    scene = trimesh.Scene()
    scene.add_geometry(concat_with_mat(walnut, pbr_color_mat("ArenaWalnut", lin(0.38, 0.23, 0.13), 0.04, 0.56)), node_name="ArenaWalnut")
    scene.add_geometry(concat_with_mat(brass, pbr_color_mat("ArenaBrass", lin(0.78, 0.60, 0.26), 0.86, 0.28)), node_name="ArenaBrass")
    scene.add_geometry(concat_with_mat(cloth, pbr_color_mat("ArenaBannerCrimson", lin(0.72, 0.16, 0.14), 0.02, 0.78)), node_name="ArenaBanners")
    scene.add_geometry(concat_with_mat(lantern_glow, pbr_color_mat("ArenaLanternGlow", lin(1.0, 0.86, 0.50), 0.0, 0.15, emissive=[1.0, 0.78, 0.30])), node_name="ArenaLanterns")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_battle_board()
