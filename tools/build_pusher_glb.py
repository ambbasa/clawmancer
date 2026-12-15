#!/usr/bin/env python3
"""
Build the Upgraded Crimson & Brushed Brass 2-Tier Coin Pusher Cabinet GLB
(godot/assets/stage_modular/pusher_cabinet_blueprint.glb) matching the
CLAWMANCER blueprint aesthetic & exact PusherStage.gd physics bounds:
  - Playfield width: X in [-1.10, +1.10], bed top at Y = 0.0, scoring lip at Z = +0.94
  - Upper back ledge: Y in [0.0, 0.40], Z in [-0.96, -0.28]
  - Rich lower front detail: recessed brass COLLECT payout hopper, cream pinstripes,
    chrome 25c coin slot, brass corner brackets, front nameplate, top coin-drop chutes,
    and rich crimson-gold COIN PUSHER marquee.
  - 7 merged material groups (7 draw calls), ~1,350 tris, < 65 KiB.
"""
import math
import os
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFont

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "stage_modular")
OUT_GLB = os.path.join(OUT_DIR, "pusher_cabinet_blueprint.glb")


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
    elif normal == "+y":
        verts = np.array([
            [cx - w / 2, cy, cz + h / 2],
            [cx + w / 2, cy, cz + h / 2],
            [cx + w / 2, cy, cz - h / 2],
            [cx - w / 2, cy, cz - h / 2],
        ], dtype=np.float64)
    else:
        raise ValueError(normal)
    faces = np.array([[0, 1, 2], [0, 2, 3]], dtype=np.int64)
    uv = np.array([[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]], dtype=np.float64)
    m = trimesh.Trimesh(vertices=verts, faces=faces, process=False)
    m.visual = trimesh.visual.TextureVisuals(uv=uv)
    return m


def pbr_color_mat(name: str, rgba: list[float], metallic: float, roughness: float, emissive=None):
    kw = dict(name=name, baseColorFactor=rgba, metallicFactor=metallic, roughnessFactor=roughness)
    if emissive is not None:
        kw["emissiveFactor"] = emissive
    return trimesh.visual.material.PBRMaterial(**kw)


def pbr_tex_mat(name: str, img: Image.Image, metallic: float, roughness: float, emissive=None):
    kw = dict(name=name, baseColorTexture=img, metallicFactor=metallic, roughnessFactor=roughness)
    if emissive is not None:
        kw["emissiveFactor"] = emissive
    return trimesh.visual.material.PBRMaterial(**kw)


def concat_with_mat(meshes: list[trimesh.Trimesh], mat) -> trimesh.Trimesh:
    m = trimesh.util.concatenate(meshes)
    m.visual = trimesh.visual.TextureVisuals(material=mat)
    return m


def load_font(size: int, bold: bool = True):
    for path in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def make_pusher_marquee_tex() -> Image.Image:
    W, H = 768, 192
    img = Image.new("RGBA", (W, H), (156, 28, 22, 255))
    d = ImageDraw.Draw(img)
    for r in range(14):
        pad = r * 4
        c = min(210, 156 + r * 3)
        d.rounded_rectangle([pad, pad // 2, W - pad, H - pad // 2], radius=14, outline=(c, 42 + r * 2, 28, 255), width=4)
    d.rounded_rectangle([10, 10, W - 10, H - 10], radius=14, outline=(228, 186, 92, 255), width=7)
    d.rounded_rectangle([22, 22, W - 22, H - 22], radius=8, outline=(248, 226, 170, 255), width=2)
    font = load_font(68, bold=True)
    text = "COIN PUSHER"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (W - tw) // 2 - bbox[0]
    ty = (H - th) // 2 - bbox[1] - 2
    d.text((tx + 4, ty + 4), text, font=font, fill=(60, 12, 8, 255))
    d.text((tx, ty), text, font=font, fill=(255, 242, 206, 255))
    return img


def make_playfield_tex() -> Image.Image:
    W, H = 512, 384
    img = Image.new("RGBA", (W, H), (228, 214, 186, 255))
    d = ImageDraw.Draw(img)
    # Checkerboard inlaid wood/cream lanes + brass guide rails
    for i in range(8):
        col = (234, 222, 196, 255) if i % 2 == 0 else (218, 202, 172, 255)
        d.rectangle([i * 64, 0, (i + 1) * 64, H - 56], fill=col)
    for x in range(64, W, 64):
        d.line([(x, 12), (x, H - 56)], fill=(186, 148, 78, 255), width=3)
    d.rectangle([10, 10, W - 10, H - 10], outline=(176, 134, 62, 255), width=8)
    # Crimson & gold scoring drop lip stripe
    d.rectangle([14, H - 58, W - 14, H - 14], fill=(168, 34, 26, 255))
    d.line([(14, H - 58), (W - 14, H - 58)], fill=(232, 190, 96, 255), width=5)
    return img


def build_pusher():
    crimson = []
    brass = []
    chrome = []
    amber_led = []
    cream_dark = []

    # 1. CRIMSON ENAMEL CABINET BODY
    crimson.append(box_at(0.0, -1.24, 0.02, 2.42, 2.08, 2.02))
    crimson.append(box_at(-1.16, 0.56, -0.02, 0.14, 1.56, 2.02))
    crimson.append(box_at(1.16, 0.56, -0.02, 0.14, 1.56, 2.02))
    crimson.append(box_at(0.0, 0.66, -0.98, 2.46, 1.80, 0.14))
    crimson.append(box_at(0.0, 1.50, -0.24, 2.46, 0.42, 1.62))
    # Upper back ledge housing (rich crimson & brass instead of plain grey!)
    crimson.append(box_at(0.0, 0.19, -0.62, 2.18, 0.38, 0.66))
    # Front coin payout apron & red 25c reject button
    crimson.append(box_at(0.0, -0.34, 1.12, 2.38, 0.34, 0.34))
    crimson.append(box_at(0.76, -1.06, 1.075, 0.09, 0.08, 0.03))

    # 2. CREAM / IVORY ENAMEL ACCENT FASCIA + DARK COLLECT CAVITY
    # Upper cream pinstripe band matching CLAWMANCER cabinet!
    cream_dark.append(box_at(0.0, -0.62, 1.035, 2.34, 0.14, 0.03))
    cream_dark.append(box_at(0.0, -1.86, 1.035, 2.34, 0.07, 0.03))
    # Deep recessed COLLECT coin basin cavity on lower-left front
    cream_dark.append(box_at(-0.36, -1.28, 1.01, 1.18, 0.72, 0.08))

    # 3. BRUSHED BRASS TRIM, CORNERS, PAYOUT TRAY, RAILS & RIVETS
    brass.append(box_at(0.0, 1.74, -0.24, 2.54, 0.08, 1.70))
    brass.append(box_at(0.0, 1.27, -0.24, 2.50, 0.06, 1.66))
    brass.append(box_at(0.0, -0.18, 0.02, 2.50, 0.07, 2.12))
    brass.append(box_at(0.0, -2.20, 0.02, 2.52, 0.10, 2.12))
    # 4 vertical brass corner pillars
    for sx in (-1.20, 1.20):
        for sz in (-0.98, 0.94):
            brass.append(box_at(sx, 0.12, sz, 0.09, 3.12, 0.09))
    # Upper back ledge top brass trim rail
    brass.append(box_at(0.0, 0.39, -0.31, 2.20, 0.04, 0.05))
    # Scoring lip brass bar at Z = +0.94
    brass.append(box_at(0.0, -0.04, 0.94, 2.24, 0.05, 0.06))
    # Payout hopper upper lip + sculpted lower COLLECT brass frame
    brass.append(box_at(0.0, -0.46, 1.14, 2.12, 0.05, 0.28))
    brass.append(box_at(0.0, -0.36, 1.28, 2.16, 0.20, 0.05))
    # Lower-left COLLECT brass frame (4 bars around recessed basin)
    brass.append(box_at(-0.36, -0.90, 1.045, 1.26, 0.06, 0.06))
    brass.append(box_at(-0.36, -1.66, 1.045, 1.26, 0.06, 0.06))
    brass.append(box_at(-0.96, -1.28, 1.045, 0.06, 0.80, 0.06))
    brass.append(box_at(0.24, -1.28, 1.045, 0.06, 0.80, 0.06))
    # Lower-right service/coin door brass perimeter & coin collar
    brass.append(box_at(0.76, -0.90, 1.04, 0.72, 0.04, 0.04))
    brass.append(box_at(0.76, -1.66, 1.04, 0.72, 0.04, 0.04))
    brass.append(box_at(0.42, -1.28, 1.04, 0.04, 0.78, 0.04))
    brass.append(box_at(1.10, -1.28, 1.04, 0.04, 0.78, 0.04))
    brass.append(box_at(0.76, -1.16, 1.045, 0.28, 0.42, 0.03))
    # 4 sturdy brass caster feet on floor Y = -2.28
    for sx in (-1.02, 1.02):
        for sz in (-0.82, 0.82):
            brass.append(cyl_at(sx, -2.24, sz, 0.11, 0.08, axis="y", sections=12))

    # 4. CHROME HARDWARE (top coin drop chutes, peg pins, 25c coin acceptor, payout scoop)
    for cx in (-0.68, 0.0, 0.68):
        chrome.append(box_at(cx, 1.06, -0.78, 0.22, 0.34, 0.14))
        chrome.append(cyl_at(cx, 0.86, -0.74, 0.055, 0.08, axis="z", sections=10))
    # 2 rows of chrome pachinko/coin bumper pegs on back wall
    for px in (-0.75, -0.38, 0.0, 0.38, 0.75):
        chrome.append(cyl_at(px, 0.64, -0.88, 0.028, 0.08, axis="z", sections=10))
    for sx in (-1.06, 1.06):
        for pz in (-0.15, 0.25, 0.62):
            chrome.append(cyl_at(sx, 0.10, pz, 0.032, 0.06, axis="x", sections=10))
    # Front-right chrome 25c coin acceptor plate
    chrome.append(box_at(0.76, -1.16, 1.06, 0.22, 0.36, 0.035))
    # Lower-left slanted chrome coin scoop inside COLLECT basin
    chrome.append(box_at(-0.36, -1.56, 1.05, 1.12, 0.12, 0.14))

    # 5. AMBER LED CHASER STRIPS (left & right inside glass + front fever bar)
    for sx in (-1.07, 1.07):
        amber_led.append(box_at(sx, 0.58, 0.88, 0.038, 1.24, 0.038))
        amber_led.append(box_at(sx, 0.58, -0.88, 0.038, 1.24, 0.038))
    amber_led.append(box_at(0.0, -0.24, 1.295, 1.60, 0.045, 0.025))

    # 6. TEXTURED PLAYFIELD BED & BACKLIT MARQUEE FACE
    q_bed = uv_quad((0.0, 0.004, 0.12), (2.18, 1.62), "+y")
    q_bed.visual = trimesh.visual.TextureVisuals(
        uv=q_bed.visual.uv,
        material=pbr_tex_mat("PusherPlayfieldMat", make_playfield_tex(), 0.08, 0.38),
    )

    q_marquee = uv_quad((0.0, 1.50, 0.58), (2.22, 0.34), "+z")
    q_marquee.visual = trimesh.visual.TextureVisuals(
        uv=q_marquee.visual.uv,
        material=pbr_tex_mat("PusherMarqueeMat", make_pusher_marquee_tex(), 0.04, 0.22, emissive=[0.16, 0.04, 0.02]),
    )

    scene = trimesh.Scene()
    scene.add_geometry(concat_with_mat(crimson, pbr_color_mat("PusherCrimson", lin(0.74, 0.14, 0.11), 0.14, 0.30)), node_name="PusherCrimson")
    scene.add_geometry(concat_with_mat(brass, pbr_color_mat("PusherBrass", lin(0.80, 0.62, 0.28), 0.88, 0.24)), node_name="PusherBrass")
    scene.add_geometry(concat_with_mat(chrome, pbr_color_mat("PusherChrome", lin(0.86, 0.88, 0.90), 0.92, 0.18)), node_name="PusherChrome")
    scene.add_geometry(concat_with_mat(cream_dark, pbr_color_mat("PusherCreamTrim", lin(0.92, 0.88, 0.78), 0.04, 0.42)), node_name="PusherCreamTrim")
    scene.add_geometry(concat_with_mat(amber_led, pbr_color_mat("PusherAmberLED", lin(1.0, 0.82, 0.38), 0.0, 0.15, emissive=[1.0, 0.72, 0.22])), node_name="PusherLEDs")
    scene.add_geometry(q_bed, node_name="PusherPlayfield")
    scene.add_geometry(q_marquee, node_name="PusherMarquee")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_pusher()
