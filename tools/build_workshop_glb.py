#!/usr/bin/env python3
"""
Build the Cozy Wooden Artisan Workshop Room GLB (workshop_room.glb)
matching the CLAWMANCER final Steam concept art:
  - Warm planked walnut wood floor (at Y = -2.28, directly under cabinet casters)
  - Warm plaster back/side walls with dark oak timber framing posts & ceiling beams
  - Left & right artisan wooden workbenches + shelving rack
  - Framed blue arcade cabinet blueprint poster on the back wall
  - Two hanging glowing Edison pendant lamps (left & right of the claw cabinet)
Ultra-lightweight: 8 meshes (draw calls), ~2,200 tris, < 140 KiB.
"""
import math
import os
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFont

OUT_DIR = "/working_dir/c_2b94d5cf110b86e6/clawmancer/godot/assets/stage_modular"
OUT_GLB = os.path.join(OUT_DIR, "workshop_room.glb")

Y_FLOOR = -2.280  # Exact cabinet caster ground plane


def lin(r: float, g: float, b: float, a: float = 1.0):
    return [r ** 2.2, g ** 2.2, b ** 2.2, a]


def make_wood_floor_tex() -> Image.Image:
    W, H = 512, 512
    img = Image.new("RGBA", (W, H), (110, 72, 44, 255))
    d = ImageDraw.Draw(img)
    rng = np.random.default_rng(42)
    plank_w = 64
    for col in range(W // plank_w):
        x0 = col * plank_w
        tone = int(rng.integers(-14, 15))
        base = (max(40, 108 + tone), max(28, 70 + tone), max(18, 42 + tone), 255)
        d.rectangle([x0, 0, x0 + plank_w - 2, H], fill=base)
        # Wood grain streaks
        for _ in range(18):
            gx = x0 + int(rng.integers(3, plank_w - 4))
            shade = int(rng.integers(-12, 10))
            d.line([(gx, 0), (gx, H)], fill=(max(30, base[0] + shade), max(20, base[1] + shade), max(14, base[2] + shade), 255), width=1)
        # Plank seam
        d.line([(x0 + plank_w - 1, 0), (x0 + plank_w - 1, H)], fill=(48, 30, 18, 255), width=2)
        # Staggered horizontal plank joints
        jy = ((col * 173) % 420) + 40
        d.line([(x0, jy), (x0 + plank_w, jy)], fill=(48, 30, 18, 255), width=2)
    return img


def make_plaster_wall_tex() -> Image.Image:
    W, H = 512, 512
    rng = np.random.default_rng(7)
    noise = rng.integers(-8, 9, size=(H, W, 1))
    base = np.array([152, 134, 112], dtype=np.int16)
    rgb = np.clip(base + noise, 0, 255).astype(np.uint8)
    # Subtle warm vignette toward bottom & top
    y_grad = np.linspace(0.84, 1.0, H).reshape(H, 1, 1)
    rgb = np.clip(rgb * y_grad, 0, 255).astype(np.uint8)
    alpha = np.full((H, W, 1), 255, dtype=np.uint8)
    return Image.fromarray(np.concatenate([rgb, alpha], axis=2), mode="RGBA")


def make_blueprint_poster_tex() -> Image.Image:
    W, H = 512, 384
    img = Image.new("RGBA", (W, H), (32, 62, 104, 255))
    d = ImageDraw.Draw(img)
    # Blueprint grid
    for x in range(0, W, 24):
        d.line([(x, 0), (x, H)], fill=(44, 82, 132, 255), width=1)
    for y in range(0, H, 24):
        d.line([(0, y), (W, y)], fill=(44, 82, 132, 255), width=1)
    # Outer white technical border
    d.rectangle([16, 16, W - 16, H - 16], outline=(196, 224, 255, 255), width=3)
    # Drawn arcade cabinet schematic (front & side wireframe)
    line_c = (205, 232, 255, 255)
    # Front cabinet outline
    d.rectangle([76, 56, 212, 326], outline=line_c, width=3)
    d.rectangle([76, 56, 212, 92], outline=line_c, width=2)    # marquee
    d.rectangle([90, 104, 198, 226], outline=line_c, width=2)  # glass
    d.rectangle([108, 232, 180, 258], outline=line_c, width=2) # console
    d.rectangle([88, 272, 136, 314], outline=line_c, width=2)  # push
    d.rectangle([146, 266, 200, 316], outline=line_c, width=2) # door
    # Claw schematic inside
    d.line([(144, 106), (144, 152)], fill=line_c, width=2)
    d.arc([124, 146, 164, 186], 180, 360, fill=line_c, width=2)
    # Side cabinet outline
    d.rectangle([286, 56, 404, 326], outline=line_c, width=3)
    d.polygon([(286, 224), (254, 242), (254, 260), (286, 260)], outline=line_c, width=2)
    # Yellow sticky note corner
    d.rectangle([26, 28, 66, 68], fill=(238, 206, 84, 255))
    return img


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


def sphere_at(cx, cy, cz, r, subs=2):
    m = trimesh.creation.icosphere(subdivisions=subs, radius=r)
    m.apply_translation([cx, cy, cz])
    return m


def uv_quad(center, size, normal_axis="+z", uv_scale=(1.0, 1.0)):
    w, h = size
    hw, hh = w * 0.5, h * 0.5
    if normal_axis == "+z":
        verts = np.array([[-hw, -hh, 0], [hw, -hh, 0], [hw, hh, 0], [-hw, hh, 0]], dtype=float)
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


def pbr_tex_mat(name, img, metallic, roughness):
    return trimesh.visual.material.PBRMaterial(
        name=name, baseColorTexture=img, metallicFactor=metallic, roughnessFactor=roughness
    )


def concat_with_mat(meshes, mat):
    c = trimesh.util.concatenate(meshes)
    c.visual = trimesh.visual.TextureVisuals(material=mat)
    return c


def build_workshop():
    # Centered around X = 0 (mounted at ClawStage X = -4.2 in WorkshopStage.gd!)
    dark_oak = []
    warm_oak = []
    brass_hw = []
    bulb_glow = []
    cardboard = []

    z_wall = -3.35
    y_ceil = 5.45

    # 1. TIMBER WALL POSTS, HORIZONTAL RAILS & CEILING BEAMS (continuous across CLAW, PUSHER & BATTLE!)
    for px in (-6.8, -4.4, -2.0, 2.0, 4.4, 6.8, 9.2, 11.8, 14.4, 17.0, 19.8, 22.6, 25.4):
        dark_oak.append(box_at(px, 1.58, z_wall + 0.14, 0.28, 7.75, 0.28))
    # Horizontal top header beam & wainscot rail across entire workshop
    dark_oak.append(box_at(9.0, y_ceil - 0.18, z_wall + 0.18, 38.0, 0.34, 0.34))
    dark_oak.append(box_at(9.0, 0.42, z_wall + 0.08, 38.0, 0.18, 0.16))
    # Ceiling rafters extending forward over all 3 stations
    for bx in (-4.4, -2.0, 0.0, 2.0, 4.4, 7.6, 10.4, 13.6, 16.8, 20.0, 23.2):
        dark_oak.append(box_at(bx, y_ceil, 0.5, 0.26, 0.30, 9.2))
    # Wooden ceiling planking slab
    dark_oak.append(box_at(9.0, y_ceil + 0.20, 0.5, 38.0, 0.12, 9.6))

    # 2. LEFT & RIGHT ARTISAN WORKBENCHES (flanking the claw cabinet!)
    for side in (-1.0, 1.0):
        bx = side * 3.85
        bz = z_wall + 1.15
        # Heavy oak workbench top
        warm_oak.append(box_at(bx, -0.45, bz, 3.60, 0.14, 1.55))
        # Lower shelf
        warm_oak.append(box_at(bx, -1.65, bz, 3.30, 0.08, 1.25))
        # 4 sturdy legs resting on Y_FLOOR (-2.28)
        for lx in (-1.62, 1.62):
            for lz in (-0.62, 0.62):
                dark_oak.append(box_at(bx + lx, -1.36, bz + lz, 0.14, 1.84, 0.14))
        # Cardboard storage boxes under workbench
        cardboard.append(box_at(bx - side * 0.65, -1.96, bz + 0.10, 0.82, 0.64, 0.72))
        cardboard.append(box_at(bx + side * 0.75, -1.28, bz - 0.10, 0.64, 0.52, 0.58))

    # 3. WALL SHELVES (Left & Right flanking cabinet)
    for sy in (1.55, 2.85):
        warm_oak.append(box_at(-3.95, sy, z_wall + 0.45, 3.10, 0.10, 0.68))
        warm_oak.append(box_at(3.95, sy, z_wall + 0.45, 3.10, 0.10, 0.68))
        for sx in (-5.1, -2.8, 2.8, 5.1):
            brass_hw.append(box_at(sx, sy - 0.14, z_wall + 0.24, 0.06, 0.24, 0.36))

    # 4. FRAMED BLUEPRINT POSTER ON BACK-LEFT WALL (unobstructed between workbench & lower shelf)
    bp_x, bp_y, bp_z = -3.95, 0.56, z_wall + 0.10
    dark_oak.append(box_at(bp_x, bp_y, bp_z, 2.24, 1.56, 0.08))
    q_bp = uv_quad((bp_x, bp_y, bp_z + 0.048), (2.06, 1.38), "+z")
    q_bp.visual = trimesh.visual.TextureVisuals(
        uv=q_bp.visual.uv,
        material=pbr_tex_mat("BlueprintPosterMat", make_blueprint_poster_tex(), 0.02, 0.55),
    )

    # 5. HANGING EDISON PENDANT LAMPS (flanking Claw, Pusher & Battle stations!)
    for lx in (-2.55, 2.55, 8.2, 12.6, 15.8, 21.0):
        lz = z_wall + 1.25
        dark_oak.append(cyl_at(lx, 4.38, lz, 0.018, 2.10, axis="y", sections=8))
        brass_hw.append(cyl_at(lx, 3.28, lz, 0.055, 0.14, axis="y", sections=12))
        bulb_glow.append(sphere_at(lx, 3.10, lz, 0.115, subs=2))

    # Wall shelves & storage boxes behind Pusher (local X=10.4) & Battle (local X=18.4)
    for sx_shelf in (10.4, 18.4):
        for sy in (1.55, 2.85):
            warm_oak.append(box_at(sx_shelf, sy, z_wall + 0.45, 3.20, 0.10, 0.68))
            for bx_b in (sx_shelf - 1.15, sx_shelf + 1.15):
                brass_hw.append(box_at(bx_b, sy - 0.14, z_wall + 0.24, 0.06, 0.24, 0.36))
            cardboard.append(box_at(sx_shelf - 0.75, sy + 0.26, z_wall + 0.42, 0.56, 0.42, 0.42))
            cardboard.append(box_at(sx_shelf + 0.65, sy + 0.22, z_wall + 0.42, 0.48, 0.36, 0.40))

    # 6. CONTINUOUS WALNUT PLANK FLOOR & PLASTER BACK WALL across all 3 stations
    q_floor = uv_quad((9.0, Y_FLOOR + 0.002, 1.2), (38.0, 14.0), "+y", uv_scale=(10.5, 4.0))
    q_floor.visual = trimesh.visual.TextureVisuals(
        uv=q_floor.visual.uv,
        material=pbr_tex_mat("WalnutPlankFloorMat", make_wood_floor_tex(), 0.04, 0.62),
    )
    q_wall = uv_quad((9.0, 1.60, z_wall), (38.0, 8.0), "+z", uv_scale=(6.5, 1.5))
    q_wall.visual = trimesh.visual.TextureVisuals(
        uv=q_wall.visual.uv,
        material=pbr_tex_mat("PlasterWallMat", make_plaster_wall_tex(), 0.02, 0.85),
    )

    # 7. MERGE BY MATERIAL (8 draw calls total!)
    scene = trimesh.Scene()
    scene.add_geometry(concat_with_mat(dark_oak, pbr_color_mat("DarkOakTimber", lin(0.32, 0.20, 0.12), 0.04, 0.68)), node_name="WorkshopTimber")
    scene.add_geometry(concat_with_mat(warm_oak, pbr_color_mat("WarmOakBench", lin(0.50, 0.33, 0.19), 0.04, 0.56)), node_name="WorkshopBenches")
    scene.add_geometry(concat_with_mat(brass_hw, pbr_color_mat("WorkshopBrass", lin(0.76, 0.58, 0.26), 0.82, 0.34)), node_name="WorkshopBrass")
    scene.add_geometry(concat_with_mat(bulb_glow, pbr_color_mat("EdisonBulbGlow", lin(1.0, 0.88, 0.62), 0.0, 0.15, emissive=[1.0, 0.78, 0.36])), node_name="EdisonBulbs")
    scene.add_geometry(concat_with_mat(cardboard, pbr_color_mat("CardboardBoxes", lin(0.56, 0.42, 0.27), 0.0, 0.86)), node_name="WorkshopBoxes")
    scene.add_geometry(q_floor, node_name="WalnutPlankFloor")
    scene.add_geometry(q_wall, node_name="WorkshopPlasterWall")
    scene.add_geometry(q_bp, node_name="BlueprintPoster")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_workshop()
