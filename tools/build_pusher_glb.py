#!/usr/bin/env python3
"""
Build the Crimson & Brushed Brass 2-Tier Coin Pusher Cabinet GLB
(godot/assets/stage_modular/pusher_cabinet_blueprint.glb) matching the
CLAWMANCER artisan workshop aesthetic & exact PusherStage.gd physics bounds:
  - Playfield width: X in [-1.10, +1.10], bed top at Y = 0.0, scoring lip at Z = +0.94
  - Upper back ledge: Y in [0.0, 0.40], Z in [-0.96, -0.28]
  - 6 merged material groups (6 draw calls), ~1,500 tris, < 180 KiB.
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
    if rgba[3] < 0.99:
        kw["alphaMode"] = "BLEND"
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
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def make_pusher_marquee_tex() -> Image.Image:
    W, H = 768, 192
    img = Image.new("RGBA", (W, H), (168, 36, 28, 255))
    d = ImageDraw.Draw(img)
    # Warm center backlight glow
    for r in range(18):
        pad = r * 4
        c = min(230, 168 + r * 3)
        d.rounded_rectangle([pad, pad // 2, W - pad, H - pad // 2], radius=16, outline=(c, 52 + r * 2, 34, 255), width=4)
    # Double gold border
    d.rounded_rectangle([10, 10, W - 10, H - 10], radius=14, outline=(228, 188, 96, 255), width=6)
    d.rounded_rectangle([22, 22, W - 22, H - 22], radius=8, outline=(246, 226, 170, 255), width=2)
    font = load_font(68, bold=True)
    text = "COIN PUSHER"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (W - tw) // 2 - bbox[0]
    ty = (H - th) // 2 - bbox[1] - 2
    d.text((tx + 4, ty + 4), text, font=font, fill=(68, 14, 10, 255))
    d.text((tx, ty), text, font=font, fill=(255, 242, 210, 255))
    return img


def make_playfield_tex() -> Image.Image:
    W, H = 512, 384
    img = Image.new("RGBA", (W, H), (232, 220, 194, 255))
    d = ImageDraw.Draw(img)
    # Subtle inlaid brass guide lanes & checker border
    for x in range(32, W, 64):
        d.line([(x, 12), (x, H - 12)], fill=(196, 164, 102, 255), width=3)
    d.rectangle([12, 12, W - 12, H - 12], outline=(182, 140, 68, 255), width=8)
    # Scoring drop zone stripe near front edge (bottom of texture)
    d.rectangle([16, H - 56, W - 16, H - 16], fill=(178, 42, 32, 255))
    d.line([(16, H - 56), (W - 16, H - 56)], fill=(228, 188, 96, 255), width=4)
    return img


def build_pusher():
    crimson = []
    brass = []
    chrome = []
    amber_led = []
    walnut = []

    # 1. CRIMSON ENAMEL CABINET BODY (exact PusherStage physics bounds)
    # Lower pedestal base (extends down to Y = -2.28 floor!)
    crimson.append(box_at(0.0, -1.24, 0.02, 2.42, 2.08, 2.02))
    # Left & right showcase side walls (aligned with X = ±1.14)
    crimson.append(box_at(-1.16, 0.52, -0.02, 0.14, 1.48, 2.02))
    crimson.append(box_at(1.16, 0.52, -0.02, 0.14, 1.48, 2.02))
    # Back cabinet wall (aligned with Z = -0.96)
    crimson.append(box_at(0.0, 0.62, -0.98, 2.46, 1.72, 0.14))
    # Arched / stepped marquee header box
    crimson.append(box_at(0.0, 1.44, -0.24, 2.46, 0.42, 1.62))
    # Front coin catch basin surround
    crimson.append(box_at(0.0, -0.34, 1.12, 2.38, 0.36, 0.34))

    # 2. BRUSHED BRASS TRIM, CORNERS, RAILS & COIN CATCH TRAY
    # Top & sill brass crowns
    brass.append(box_at(0.0, 1.68, -0.24, 2.54, 0.08, 1.70))
    brass.append(box_at(0.0, 1.21, -0.24, 2.50, 0.06, 1.66))
    brass.append(box_at(0.0, -0.18, 0.02, 2.50, 0.07, 2.12))
    brass.append(box_at(0.0, -2.20, 0.02, 2.52, 0.10, 2.12))
    # 4 vertical brass corner pillars
    for sx in (-1.20, 1.20):
        for sz in (-0.98, 0.94):
            brass.append(box_at(sx, 0.10, sz, 0.09, 3.04, 0.09))
    # Scoring lip brass bar at Z = +0.94 (visual highlight of drop edge)
    brass.append(box_at(0.0, -0.04, 0.94, 2.24, 0.05, 0.06))
    # Recessed brass coin payout basin floor & front rim
    brass.append(box_at(0.0, -0.48, 1.14, 2.12, 0.05, 0.28))
    brass.append(box_at(0.0, -0.38, 1.28, 2.16, 0.20, 0.05))
    # 4 sturdy feet on floor Y = -2.28
    for sx in (-1.02, 1.02):
        for sz in (-0.82, 0.82):
            brass.append(cyl_at(sx, -2.24, sz, 0.10, 0.08, axis="y", sections=10))

    # 3. CHROME HARDWARE (upper back ledge cap, drop slots, decorative peg pins)
    chrome.append(box_at(0.0, 0.20, -0.62, 2.18, 0.38, 0.66))
    # 3 top coin-drop guide chutes along the back-top bar
    for cx in (-0.65, 0.0, 0.65):
        chrome.append(box_at(cx, 1.08, -0.78, 0.18, 0.24, 0.14))
    # Side brass/chrome bumper pins
    for sx in (-1.06, 1.06):
        for pz in (-0.15, 0.25, 0.62):
            chrome.append(cyl_at(sx, 0.10, pz, 0.032, 0.06, axis="x", sections=10))

    # 4. WALNUT LOWER PEDESTAL ACCENT PANEL (matches workshop wood)
    walnut.append(box_at(0.0, -1.28, 1.04, 2.02, 1.32, 0.04))

    # 5. AMBER LED CHASER STRIPS (left & right inside glass frame)
    for sx in (-1.07, 1.07):
        amber_led.append(box_at(sx, 0.56, 0.88, 0.035, 1.18, 0.035))
        amber_led.append(box_at(sx, 0.56, -0.88, 0.035, 1.18, 0.035))

    # 6. TEXTURED PLAYFIELD BED & BACKLIT MARQUEE FACE
    q_bed = uv_quad((0.0, 0.004, 0.12), (2.18, 1.62), "+y")
    q_bed.visual = trimesh.visual.TextureVisuals(
        uv=q_bed.visual.uv,
        material=pbr_tex_mat("PusherPlayfieldMat", make_playfield_tex(), 0.08, 0.42),
    )

    q_marquee = uv_quad((0.0, 1.44, 0.58), (2.22, 0.34), "+z")
    q_marquee.visual = trimesh.visual.TextureVisuals(
        uv=q_marquee.visual.uv,
        material=pbr_tex_mat("PusherMarqueeMat", make_pusher_marquee_tex(), 0.04, 0.25, emissive=[0.18, 0.05, 0.02]),
    )

    scene = trimesh.Scene()
    scene.add_geometry(concat_with_mat(crimson, pbr_color_mat("PusherCrimson", lin(0.76, 0.16, 0.13), 0.12, 0.34)), node_name="PusherCrimson")
    scene.add_geometry(concat_with_mat(brass, pbr_color_mat("PusherBrass", lin(0.78, 0.60, 0.26), 0.86, 0.28)), node_name="PusherBrass")
    scene.add_geometry(concat_with_mat(chrome, pbr_color_mat("PusherChrome", lin(0.84, 0.86, 0.88), 0.90, 0.20)), node_name="PusherChrome")
    scene.add_geometry(concat_with_mat(walnut, pbr_color_mat("PusherWalnut", lin(0.36, 0.22, 0.13), 0.04, 0.58)), node_name="PusherWalnut")
    scene.add_geometry(concat_with_mat(amber_led, pbr_color_mat("PusherAmberLED", lin(1.0, 0.82, 0.38), 0.0, 0.15, emissive=[1.0, 0.72, 0.22])), node_name="PusherLEDs")
    scene.add_geometry(q_bed, node_name="PusherPlayfield")
    scene.add_geometry(q_marquee, node_name="PusherMarquee")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_pusher()
