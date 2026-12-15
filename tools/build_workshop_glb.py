#!/usr/bin/env python3
"""
Build the D1 Fantasy Guild Arcade 90-Degree L-Corner Room GLB (workshop_room.glb)
matching Panel D1 of watermarked_img_14359377685636578816.png:
  - 9.60 x 9.60 x 7.66 compact 90-deg L-corner cutaway (Wall A Z=-4.80, Wall B X=+4.80)
  - Real hand-painted 2D PBR textures + Sobel normal maps:
      * d1_wall_panel.png (cream molded panels + royal-blue wainscoting + coral-gold trim)
      * d1_carpet.png (royal-blue & antique-gold diamond-star velvet arcade carpet)
  - Royal-blue architectural cutaway shell, gold crown cornice & corner pilaster,
    and warm brass wall sconces with glowing warm lantern globes (NO wooden workshop beams!)
  - 5 merged draw calls total!
"""
import math
import os
import numpy as np
import trimesh
from PIL import Image

OUT_DIR = "/working_dir/c_2b94d5cf110b86e6/clawmancer/godot/assets/stage_modular"
TEX_DIR = os.path.join(os.path.dirname(__file__), "textures")
OUT_GLB = os.path.join(OUT_DIR, "workshop_room.glb")

Y_FLOOR = -2.280
Y_CEIL = 5.380
ROOM_HALF = 4.800


def lin(r: float, g: float, b: float, a: float = 1.0):
    return [r ** 2.2, g ** 2.2, b ** 2.2, a]


def make_normal_from_albedo(img: Image.Image, strength: float = 2.4) -> Image.Image:
    gray = np.asarray(img.convert("L"), dtype=np.float32) / 255.0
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


def cyl_at(cx, cy, cz, r, h, axis="y", sections=16):
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sections)
    if axis == "y":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [1, 0, 0]))
    elif axis == "x":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [0, 1, 0]))
    m.apply_translation([cx, cy, cz])
    return m


def sphere_at(cx, cy, cz, r, subs=2):
    m = trimesh.creation.icosphere(subdivisions=subs, radius=r)
    m.apply_translation([cx, cy, cz])
    return m


def uv_quad(center, size, normal_axis="+z", uv_scale=(1.0, 1.0)):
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
    su, sv = uv_scale
    uv = np.array([[0.0, 0.0], [su, 0.0], [su, sv], [0.0, sv]], dtype=float)
    m = trimesh.Trimesh(vertices=verts, faces=faces, process=False)
    m.apply_translation(list(center))
    m.visual = trimesh.visual.TextureVisuals(uv=uv)
    return m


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


def concat_with_mat(meshes, mat):
    c = trimesh.util.concatenate(meshes)
    if hasattr(c.visual, "uv") and c.visual.uv is not None and len(c.visual.uv) == len(c.vertices):
        c.visual = trimesh.visual.TextureVisuals(uv=c.visual.uv, material=mat)
    else:
        c.visual = trimesh.visual.TextureVisuals(material=mat)
    return c


def build_workshop():
    royal_trim = []
    gold_trim = []
    sconce_glow = []
    wall_quads = []

    H = Y_CEIL - Y_FLOOR  # 7.66
    W = ROOM_HALF * 2.0   # 9.60
    y_mid = (Y_FLOOR + Y_CEIL) * 0.5

    # 1. TWO D1 MOLDED CREAM & ROYAL-BLUE WALLS (90° L-Corner Cutaway)
    wall_quads.append(uv_quad((0.0, y_mid, -ROOM_HALF), (W, H), "+z", uv_scale=(2.0, 1.0)))
    wall_quads.append(uv_quad((ROOM_HALF, y_mid, 0.0), (W, H), "-x", uv_scale=(2.0, 1.0)))

    # 2. ROYAL-BLUE ARCHITECTURAL CUTAWAY SHELL & BASE PLINTH
    royal_trim.append(box_at(0.0, Y_FLOOR - 0.18, 0.0, W + 0.56, 0.36, W + 0.56))
    royal_trim.append(box_at(0.14, y_mid, -ROOM_HALF - 0.16, W + 0.56, H + 0.30, 0.28))
    royal_trim.append(box_at(ROOM_HALF + 0.16, y_mid, -0.14, 0.28, H + 0.30, W + 0.56))

    # Corner pilaster & outer frame posts in deep royal-blue with sculpted gold capitals
    post_w = 0.28
    inset = ROOM_HALF - post_w * 0.5
    for (px, pz) in [(inset, -inset), (-inset, -inset), (inset, inset)]:
        royal_trim.append(box_at(px, y_mid, pz, post_w, H, post_w))
        gold_trim.append(box_at(px, Y_CEIL - 0.22, pz, post_w + 0.08, 0.26, post_w + 0.08))
        gold_trim.append(box_at(px, Y_FLOOR + 0.18, pz, post_w + 0.06, 0.22, post_w + 0.06))

    # 3. SCULPTED ANTIQUE-GOLD CROWN CORNICE, FLOOR BORDER TRIM & BASEBOARD
    gold_trim.append(box_at(0.0, Y_CEIL - 0.14, -ROOM_HALF + 0.12, W + 0.18, 0.26, 0.26))
    gold_trim.append(box_at(ROOM_HALF - 0.12, Y_CEIL - 0.14, 0.0, 0.26, 0.26, W + 0.18))
    # Gold carpet perimeter molding on open front cutaway edges
    gold_trim.append(box_at(0.0, Y_FLOOR + 0.02, ROOM_HALF + 0.16, W + 0.52, 0.08, 0.14))
    gold_trim.append(box_at(-ROOM_HALF - 0.16, Y_FLOOR + 0.02, 0.0, 0.14, 0.08, W + 0.52))

    # 4. WARM BRASS WALL SCONCES ON BOTH WALLS (matching Panel D1!)
    # Wall A sconces (near back corner & left side, facing +Z)
    for sx in (2.35, 3.85):
        sy = 2.95
        sz = -ROOM_HALF + 0.06
        gold_trim.append(box_at(sx, sy, sz, 0.24, 0.42, 0.08))
        gold_trim.append(cyl_at(sx, sy - 0.08, sz + 0.14, 0.05, 0.20, axis="z", sections=10))
        gold_trim.append(cyl_at(sx, sy + 0.04, sz + 0.22, 0.14, 0.08, axis="y", sections=14))
        sconce_glow.append(sphere_at(sx, sy + 0.22, sz + 0.22, 0.13, subs=2))
    # Wall B sconce (near back corner, facing -X)
    for sz_s in (-2.35, -3.75):
        sy = 2.95
        sx = ROOM_HALF - 0.06
        gold_trim.append(box_at(sx, sy, sz_s, 0.08, 0.42, 0.24))
        gold_trim.append(cyl_at(sx - 0.14, sy - 0.08, sz_s, 0.05, 0.20, axis="x", sections=10))
        gold_trim.append(cyl_at(sx - 0.22, sy + 0.04, sz_s, 0.14, 0.08, axis="y", sections=14))
        sconce_glow.append(sphere_at(sx - 0.22, sy + 0.22, sz_s, 0.13, subs=2))

    # 5. HAND-PAINTED 2D PBR TEXTURES + SOBEL NORMAL MAPS
    wall_alb = load_tex("d1_wall_panel.png", 1024)
    wall_nrm = make_normal_from_albedo(wall_alb, strength=2.2)

    carpet_alb = load_tex("d1_carpet.png", 1024)
    carpet_nrm = make_normal_from_albedo(carpet_alb, strength=2.0)

    q_floor = uv_quad((0.0, Y_FLOOR + 0.002, 0.0), (W, W), "+y", uv_scale=(2.2, 2.2))
    q_floor.visual = trimesh.visual.TextureVisuals(
        uv=q_floor.visual.uv,
        material=pbr_tex_mat("D1RoyalCarpetMat", carpet_alb, 0.02, 0.86, normal_img=carpet_nrm),
    )

    # 6. MERGE BY MATERIAL (5 draw calls total!)
    scene = trimesh.Scene()
    scene.add_geometry(concat_with_mat(royal_trim, pbr_color_mat("D1RoyalTrim", lin(0.14, 0.22, 0.36), 0.08, 0.48)), node_name="D1RoyalTrim")
    scene.add_geometry(concat_with_mat(gold_trim, pbr_color_mat("D1AntiqueGold", lin(0.86, 0.68, 0.30), 0.84, 0.28)), node_name="D1AntiqueGold")
    scene.add_geometry(concat_with_mat(sconce_glow, pbr_color_mat("D1SconceGlow", lin(1.0, 0.90, 0.65), 0.0, 0.15, emissive=[1.0, 0.82, 0.42])), node_name="D1SconceGlow")
    scene.add_geometry(q_floor, node_name="D1RoyalCarpet")
    scene.add_geometry(concat_with_mat(wall_quads, pbr_tex_mat("D1WallPanelMat", wall_alb, 0.02, 0.72, normal_img=wall_nrm)), node_name="D1WallPanels")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_workshop()
