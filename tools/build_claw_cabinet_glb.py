#!/usr/bin/env python3
"""
Build the v2 Blueprint-Accurate CLAWMANCER Arcade Cabinet & Mechanism GLBs
matching the 4-view orthographic turnaround sheet (950 x 900 x 1920 mm):
  1. godot/assets/stage_modular/claw_cabinet_blueprint.glb
     - Chamfered pillars & brass crowns, true 28-deg sloped wedge control deck,
       emissive 7-segment "01 / 1 CREDIT" display, deep 3D recessed PUSH door,
       3D sculpted dual speaker bezels, 3D protruding 25c coin acceptor,
       3D recessed coin return pocket, 3D rear louvers & service hatch,
       4 caster wheels + 4 leveling feet, subtle brushed PBR textures.
  2. godot/assets/stage_modular/claw_trolley_brass.glb
     - Brushed brass motor carriage with 4 chrome gantry roller wheels & cable nozzle.
  3. godot/assets/stage_modular/claw_prong_arch.glb
     - Smooth swept curved chrome arcade claw prong matching ClawStage HingeJoint3D coords.
"""
import math
import os
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFilter, ImageFont

import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from d1_dimensions import CLAW_W, CLAW_D, CLAW_TOP_Y, Y_FLOOR as D1_Y_FLOOR

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_DIR = os.path.join(REPO_ROOT, "godot", "assets", "stage_modular")
OUT_CABINET_GLB = os.path.join(OUT_DIR, "claw_cabinet_blueprint.glb")
OUT_TROLLEY_GLB = os.path.join(OUT_DIR, "claw_trolley_brass.glb")
OUT_PRONG_GLB = os.path.join(OUT_DIR, "claw_prong_arch.glb")

# Exact ClawStage.gd + D1 measured 950x900x1920mm @ MM=0.003:
OUT_W = CLAW_W      # 2.850
OUT_D = CLAW_D      # 2.700
IN_W = 2.450        # X: -1.225  .. +1.225
IN_D = 2.200        # Z: -1.100  .. +1.100
PILLAR_W = (OUT_W - IN_W) * 0.5   # 0.200
PILLAR_D = (OUT_D - IN_D) * 0.5   # 0.250

Y_FLOOR = D1_Y_FLOOR # -2.280
Y_BASE_BOT = -2.020
Y_TRIM_BOT = -1.890
Y_SPLIT = -0.580
Y_SILL_BOT = -0.110
Y_BED = 0.000
Y_GLASS_TOP = 2.820
Y_MARQUEE_TOP = 3.360
Y_CROWN_TOP = CLAW_TOP_Y  # 3.480


def lin(r: float, g: float, b: float, a: float = 1.0):
    return [r ** 2.2, g ** 2.2, b ** 2.2, a]


def load_font(size: int, bold: bool = True):
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf",
        "/usr/share/fonts/truetype/freefont/FreeSerifBold.ttf",
    ]
    for p in candidates:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def draw_4pt_star(draw: ImageDraw.ImageDraw, cx: float, cy: float, r_out: float, r_in: float, fill):
    pts = []
    for i in range(8):
        ang = i * math.pi / 4.0
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    draw.polygon(pts, fill=fill)


def make_marquee_texture() -> Image.Image:
    W, H = 1024, 256
    img = Image.new("RGBA", (W, H), (144, 30, 26, 255))
    d = ImageDraw.Draw(img)
    for i in range(40):
        t = i / 40.0
        pad_x = int(t * 220)
        pad_y = int(t * 48)
        col = (int(144 + 40 * t), int(30 + 18 * t), int(26 + 10 * t), 255)
        d.rectangle([pad_x, pad_y, W - pad_x, H - pad_y], fill=col)
    gold = (224, 184, 96, 255)
    dark_red = (96, 18, 16, 255)
    d.rectangle([14, 14, W - 14, H - 14], outline=gold, width=6)
    d.rectangle([28, 28, W - 28, H - 28], outline=dark_red, width=4)
    for sx, sy in [(62, 128), (W - 62, 128)]:
        draw_4pt_star(d, sx, sy, 26, 9, (246, 222, 148, 255))
    for sx, sy in [(44, 44), (W - 44, 44), (44, H - 44), (W - 44, H - 44)]:
        d.ellipse([sx - 7, sy - 7, sx + 7, sy + 7], fill=gold)
    font = load_font(112, bold=True)
    text = "CLAWMANCER"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (W - tw) // 2 - bbox[0]
    ty = (H - th) // 2 - bbox[1] - 4
    d.text((tx + 5, ty + 6), text, font=font, fill=(64, 12, 10, 255))
    d.text((tx, ty), text, font=font, fill=(255, 240, 196, 255))
    return img


def make_backwall_texture() -> Image.Image:
    W, H = 1024, 1024
    img = Image.new("RGBA", (W, H), (35, 48, 77, 255))
    d = ImageDraw.Draw(img)
    stripe_spec = [
        (0, 96, (35, 48, 77, 255)),
        (96, 152, (150, 40, 36, 255)),
        (152, 248, (35, 48, 77, 255)),
        (248, 304, (150, 40, 36, 255)),
        (304, 720, (30, 42, 70, 255)),
        (720, 776, (150, 40, 36, 255)),
        (776, 872, (35, 48, 77, 255)),
        (872, 928, (150, 40, 36, 255)),
        (928, 1024, (35, 48, 77, 255)),
    ]
    for x0, x1, col in stripe_spec:
        d.rectangle([x0, 0, x1, H], fill=col)
    gold_line = (212, 168, 86, 255)
    for x in [96, 152, 248, 304, 720, 776, 872, 928]:
        d.rectangle([x - 4, 0, x + 4, H], fill=gold_line)
    stars = [
        (512, 180, 26), (390, 280, 18), (635, 250, 20), (455, 440, 16),
        (580, 490, 22), (370, 620, 15), (650, 660, 18), (200, 320, 16),
        (824, 360, 18), (200, 640, 14), (824, 620, 16), (512, 740, 18),
    ]
    for sx, sy, sr in stars:
        draw_4pt_star(d, sx, sy, sr, sr * 0.34, (226, 192, 112, 235))
    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for y in range(0, H, 8):
        alpha = int(max(0, 64 * (1.0 - y / (H * 0.65))))
        if alpha > 0:
            od.rectangle([0, y, W, y + 8], fill=(255, 230, 175, alpha))
    return Image.alpha_composite(img, overlay)


def make_push_flap_texture() -> Image.Image:
    W, H = 512, 512
    img = Image.new("RGBA", (W, H), (36, 38, 44, 255))
    d = ImageDraw.Draw(img)
    for y in range(0, H, 4):
        t = y / float(H)
        v = int(52 - 22 * t)
        d.rectangle([0, y, W, y + 4], fill=(v, v + 2, v + 5, 255))
    # Subtle smoked-acrylic upper highlight band
    d.polygon([(18, 18), (W - 18, 18), (W - 18, 74), (18, 132)], fill=(78, 84, 96, 120))
    d.rounded_rectangle([16, 16, W - 16, H - 16], radius=18, outline=(108, 112, 122, 255), width=6)
    font = load_font(112, bold=True)
    text = "PUSH"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (W - tw) // 2 - bbox[0]
    ty = (H - th) // 2 - bbox[1]
    d.text((tx + 4, ty + 4), text, font=font, fill=(16, 18, 22, 255))
    d.text((tx, ty), text, font=font, fill=(176, 180, 188, 255))
    return img


def make_speaker_grille_texture() -> Image.Image:
    W, H = 256, 256
    img = Image.new("RGBA", (W, H), (28, 24, 22, 255))
    d = ImageDraw.Draw(img)
    cx, cy, r = 128, 128, 122
    for gx in range(16, W - 12, 14):
        for gy in range(16, H - 12, 14):
            if (gx - cx) ** 2 + (gy - cy) ** 2 <= (r - 6) ** 2:
                d.ellipse([gx - 4, gy - 4, gx + 4, gy + 4], fill=(92, 74, 52, 255))
    return img


def make_console_plate_textures():
    W, H = 512, 256
    albedo = Image.new("RGBA", (W, H), (186, 190, 196, 255))
    emissive = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(albedo)
    de = ImageDraw.Draw(emissive)
    for y in range(0, H, 3):
        v = 184 + (y % 9) - 4
        d.line([(0, y), (W, y)], fill=(v, v + 2, v + 5, 255))
    d.rounded_rectangle([10, 10, W - 10, H - 10], radius=16, outline=(108, 112, 120, 255), width=6)
    for sx, sy in [(30, 30), (W - 30, 30), (30, H - 30), (W - 30, H - 30)]:
        d.ellipse([sx - 8, sy - 8, sx + 8, sy + 8], fill=(116, 120, 126, 255), outline=(62, 66, 72, 255), width=2)
    # Left joystick arrows
    jx, jy = 114, 128
    d.ellipse([jx - 44, jy - 44, jx + 44, jy + 44], fill=(46, 50, 56, 255), outline=(218, 222, 228, 255), width=3)
    for pts in [
        [(jx, jy - 70), (jx - 11, jy - 52), (jx + 11, jy - 52)],
        [(jx, jy + 70), (jx - 11, jy + 52), (jx + 11, jy + 52)],
        [(jx - 70, jy), (jx - 52, jy - 11), (jx - 52, jy + 11)],
        [(jx + 70, jy), (jx + 52, jy - 11), (jx + 52, jy + 11)],
    ]:
        d.polygon(pts, fill=(154, 36, 32, 255))
    # Center glowing 7-segment LED display ("01 / 1 CREDIT")
    d.rounded_rectangle([196, 62, 316, 192], radius=10, fill=(20, 14, 16, 255), outline=(88, 92, 100, 255), width=5)
    f_led = load_font(62, bold=True)
    f_sub = load_font(16, bold=True)
    d.text((216, 72), "01", font=f_led, fill=(255, 72, 56, 255))
    de.text((216, 72), "01", font=f_led, fill=(255, 64, 48, 255))
    d.text((212, 152), "1 CREDIT", font=f_sub, fill=(242, 206, 152, 255))
    de.text((212, 152), "1 CREDIT", font=f_sub, fill=(220, 172, 98, 255))
    # Right DROP bezel ring
    bx, by = 398, 128
    d.ellipse([bx - 52, by - 52, bx + 52, by + 52], fill=(64, 52, 34, 255), outline=(218, 178, 86, 255), width=4)
    return albedo, emissive


def make_rear_decals_texture() -> Image.Image:
    W, H = 512, 512
    img = Image.new("RGBA", (W, H), (224, 220, 208, 255))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([12, 12, W - 12, H - 12], radius=14, outline=(68, 70, 74, 255), width=8)
    d.polygon([(140, 88), (54, 256), (226, 256)], fill=(238, 186, 44, 255), outline=(32, 32, 32, 255))
    f_big = load_font(56, bold=True)
    f_sm = load_font(34, bold=True)
    d.text((126, 154), "!", font=f_big, fill=(30, 30, 30, 255))
    d.text((254, 110), "WARNING", font=f_sm, fill=(160, 32, 28, 255))
    d.text((54, 310), "CLAWMANCER 120V", font=f_sm, fill=(44, 46, 52, 255))
    return img


def box_at(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float) -> trimesh.Trimesh:
    m = trimesh.creation.box(extents=[sx, sy, sz])
    m.apply_translation([cx, cy, cz])
    return m


def _extrude_convex(pts_2d: list, height: float) -> trimesh.Trimesh:
    """Zero-dependency convex 2D CCW polygon prism extrusion along Z in [-h/2, +h/2]."""
    n = len(pts_2d)
    hz = height * 0.5
    bot = np.array([[x, y, -hz] for x, y in pts_2d], dtype=float)
    top = np.array([[x, y, +hz] for x, y in pts_2d], dtype=float)
    verts = np.vstack([bot, top])
    faces = []
    # Top & bottom caps (fan from vertex 0)
    for i in range(1, n - 1):
        faces.append([0, i + 1, i])           # bottom (-Z)
        faces.append([n, n + i, n + i + 1])   # top (+Z)
    # Side quads
    for i in range(n):
        j = (i + 1) % n
        faces.append([i, j, n + j])
        faces.append([i, n + j, n + i])
    m = trimesh.Trimesh(vertices=verts, faces=np.array(faces, dtype=int), process=True)
    m.fix_normals()
    return m


def chamfer_pillar(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, bevel: float = 0.018) -> trimesh.Trimesh:
    """Extruded octagonal chamfered vertical pillar catching crisp specular edge highlights."""
    hx, hz = sx * 0.5, sz * 0.5
    b = min(bevel, hx * 0.4, hz * 0.4)
    poly_2d = [
        (-hx + b, -hz), (hx - b, -hz), (hx, -hz + b), (hx, hz - b),
        (hx - b, hz), (-hx + b, hz), (-hx, hz - b), (-hx, -hz + b),
    ]
    m = _extrude_convex(poly_2d, sy)
    m.apply_transform(trimesh.transformations.rotation_matrix(-math.pi / 2.0, [1, 0, 0]))
    m.apply_translation([cx, cy, cz])
    return m


def sloped_wedge_x(cx: float, width: float, yz_profile: list) -> trimesh.Trimesh:
    """Extrude a 2D (z, y) side-profile along X to create an exact sloped control deck wedge."""
    m = _extrude_convex(yz_profile, width)
    verts = m.vertices.copy()
    new_verts = np.zeros_like(verts)
    new_verts[:, 0] = verts[:, 2] + cx
    new_verts[:, 1] = verts[:, 1]
    new_verts[:, 2] = verts[:, 0]
    m.vertices = new_verts
    m.fix_normals()
    return m


def cyl_at(cx: float, cy: float, cz: float, r: float, h: float, axis: str = "y", sections: int = 16) -> trimesh.Trimesh:
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sections)
    if axis == "y":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [1, 0, 0]))
    elif axis == "x":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [0, 1, 0]))
    m.apply_translation([cx, cy, cz])
    return m


def ring_at(cx: float, cy: float, cz: float, r_major: float, r_minor: float, axis: str = "z", sections: int = 24) -> trimesh.Trimesh:
    """3D torus bezel ring (used for speaker bezels, joystick collar, DROP button ring)."""
    m = trimesh.creation.torus(major_radius=r_major, minor_radius=r_minor, major_sections=sections, minor_sections=6)
    if axis == "y":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [1, 0, 0]))
    elif axis == "x":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [0, 1, 0]))
    m.apply_translation([cx, cy, cz])
    return m


def sphere_at(cx: float, cy: float, cz: float, r: float, subs: int = 1) -> trimesh.Trimesh:
    m = trimesh.creation.icosphere(subdivisions=subs, radius=r)
    m.apply_translation([cx, cy, cz])
    return m


def uv_quad(center: tuple, size: tuple, normal_axis: str = "+z", tilt_x_rad: float = 0.0) -> trimesh.Trimesh:
    w, h = size
    hw, hh = w * 0.5, h * 0.5
    if normal_axis == "+z":
        verts = np.array([[-hw, -hh, 0], [hw, -hh, 0], [hw, hh, 0], [-hw, hh, 0]], dtype=float)
    elif normal_axis == "-z":
        verts = np.array([[hw, -hh, 0], [-hw, -hh, 0], [-hw, hh, 0], [hw, hh, 0]], dtype=float)
    elif normal_axis == "+y":
        verts = np.array([[-hw, 0, hh], [hw, 0, hh], [hw, 0, -hh], [-hw, 0, -hh]], dtype=float)
    else:
        raise ValueError(normal_axis)
    faces = np.array([[0, 1, 2], [0, 2, 3]], dtype=int)
    uv = np.array([[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]], dtype=float)
    mesh = trimesh.Trimesh(vertices=verts, faces=faces, process=False)
    if abs(tilt_x_rad) > 1e-6:
        mesh.apply_transform(trimesh.transformations.rotation_matrix(tilt_x_rad, [1, 0, 0]))
    mesh.apply_translation(list(center))
    mesh.visual = trimesh.visual.TextureVisuals(uv=uv)
    return mesh


def pbr_color_mat(name: str, rgba: list, metallic: float, roughness: float):
    return trimesh.visual.material.PBRMaterial(
        name=name, baseColorFactor=rgba, metallicFactor=metallic, roughnessFactor=roughness
    )


def make_sobel_normal(img: Image.Image, strength: float = 2.2, max_w: int = 512) -> Image.Image:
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


def make_antique_brass_tex(img: Image.Image) -> Image.Image:
    # 3d-metal-material compliant antique olive-gold cast brass (zero neon yellow, zero wood-grain blotch)
    rgb = img.convert("RGB")
    soft = rgb.filter(ImageFilter.GaussianBlur(radius=1.8))
    arr = np.asarray(rgb, dtype=np.float32) * 0.35 + np.asarray(soft, dtype=np.float32) * 0.65
    # Normalize luminance variance and tint to aged museum olive-gold (#b69148)
    lum = (arr[:, :, 0] * 0.299 + arr[:, :, 1] * 0.587 + arr[:, :, 2] * 0.114) / 255.0
    lum = np.clip(0.84 + (lum - float(np.mean(lum))) * 0.55, 0.58, 1.06)
    out = np.stack([lum * 214.0, lum * 172.0, lum * 88.0], axis=-1)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGB")


def make_warm_crimson_tex(img: Image.Image) -> Image.Image:
    # Rich cherry-mahogany lacquered cabinet wood matching concept art
    arr = np.asarray(img.convert("RGB"), dtype=np.float32)
    arr[:, :, 0] = np.clip(arr[:, :, 0] * 1.26 + 10.0, 0, 255)
    arr[:, :, 1] = np.clip(arr[:, :, 1] * 1.08 + 2.0, 0, 255)
    arr[:, :, 2] = np.clip(arr[:, :, 2] * 1.02 + 1.0, 0, 255)
    return Image.fromarray(arr.astype(np.uint8), mode="RGB")


def clean_console_plate_tex(img: Image.Image) -> Image.Image:
    # Warm dark-bronze console plate + clean pure-obsidian 7-seg window so live Label3D has zero baked double-digits!
    arr = np.asarray(img.convert("RGBA"), dtype=np.float32)
    h, w = arr.shape[:2]
    # Slightly warm dark metal surround toward antique bronze while preserving gold filigree
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    is_gold = np.clip((r - b * 0.85) / 80.0, 0.0, 1.0)
    arr[:, :, 0] = np.clip(r * (1.0 + 0.10 * (1.0 - is_gold)) + 6.0 * (1.0 - is_gold), 0, 255)
    arr[:, :, 1] = np.clip(g * (1.0 + 0.04 * (1.0 - is_gold)) + 3.0 * (1.0 - is_gold), 0, 255)
    arr[:, :, 2] = np.clip(b * (0.90 + 0.10 * is_gold), 0, 255)
    # Blank out baked "08 / 1 CREDIT" glass interior cleanly (inside ornate brass frame)
    x0, x1 = int(w * 0.410), int(w * 0.590)
    y0, y1 = int(h * 0.320), int(h * 0.690)
    yy, xx = np.mgrid[y0:y1, x0:x1]
    u = (xx - x0) / float(max(1, x1 - x0))
    v = (yy - y0) / float(max(1, y1 - y0))
    # Subtle dark crimson-obsidian glass sheen inside recessed LED window
    sheen = np.clip(1.0 - (u * 0.7 + v * 0.8), 0.0, 1.0) * 10.0
    arr[y0:y1, x0:x1, 0] = 14.0 + sheen * 0.8
    arr[y0:y1, x0:x1, 1] = 8.0 + sheen * 0.5
    arr[y0:y1, x0:x1, 2] = 9.0 + sheen * 0.6
    arr[y0:y1, x0:x1, 3] = 255.0
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")


def make_gold_emissive_mask(img: Image.Image) -> Image.Image:
    arr = np.asarray(img.convert("RGB"), dtype=np.float32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    # Highlight warm gold filigree, astrolabe rings & bright stars
    gold_score = np.clip((r - b * 0.72) / 140.0, 0.0, 1.0) * np.clip((g - 60.0) / 150.0, 0.0, 1.0)
    star_score = np.clip((np.minimum(r, g) - 185.0) / 70.0, 0.0, 1.0)
    mask = np.clip(np.maximum(gold_score, star_score), 0.0, 1.0)[:, :, None]
    em = np.clip(arr * mask, 0, 255).astype(np.uint8)
    return Image.fromarray(em, mode="RGB")


def pbr_tex_mat(name: str, img: Image.Image, metallic: float, roughness: float, emissive_img=None, emissive_factor=None, normal_img=None):
    mat = trimesh.visual.material.PBRMaterial(
        name=name, baseColorTexture=img, metallicFactor=metallic, roughnessFactor=roughness
    )
    if emissive_img is not None:
        mat.emissiveTexture = emissive_img
        mat.emissiveFactor = emissive_factor if emissive_factor is not None else [0.32, 0.24, 0.16]
    if normal_img is not None:
        mat.normalTexture = normal_img
    return mat


def concat_with_mat(meshes: list, mat, tile_m: float | None = None, uv_offset: float = 0.0) -> trimesh.Trimesh:
    combined = trimesh.util.concatenate(meshes)
    if tile_m is not None and tile_m > 0.0:
        scale = 1.0 / tile_m
        v = combined.vertices[combined.faces].reshape(-1, 3)
        f = np.arange(len(v), dtype=np.int64).reshape(-1, 3)
        n = np.abs(np.repeat(combined.face_normals, 3, axis=0))
        uv = np.zeros((len(v), 2), dtype=np.float64)
        mx = (n[:, 0] >= n[:, 1]) & (n[:, 0] >= n[:, 2])
        my = (n[:, 1] > n[:, 0]) & (n[:, 1] >= n[:, 2])
        mz = ~(mx | my)
        uv[mx, 0] = v[mx, 2] * scale; uv[mx, 1] = v[mx, 1] * scale
        uv[my, 0] = v[my, 0] * scale; uv[my, 1] = v[my, 2] * scale
        uv[mz, 0] = v[mz, 0] * scale + uv_offset; uv[mz, 1] = v[mz, 1] * scale
        out = trimesh.Trimesh(vertices=v, faces=f, process=False)
        out.visual = trimesh.visual.TextureVisuals(uv=uv, material=mat)
        return out
    combined.visual = trimesh.visual.TextureVisuals(material=mat)
    return combined


def build_cabinet():
    crimson_parts = []
    brass_parts = []
    chrome_parts = []
    dark_steel_parts = []
    rubber_parts = []
    warm_glow_parts = []

    # 1. FOUR CORNER PILLARS (Rear solid + ultra-slim antique brass front showcase posts)
    pillar_h = Y_GLASS_TOP - Y_SILL_BOT
    pillar_cy = (Y_GLASS_TOP + Y_SILL_BOT) * 0.5
    px = OUT_W * 0.5 - PILLAR_W * 0.5
    pz = OUT_D * 0.5 - PILLAR_D * 0.5
    for sx in (-1.0, 1.0):
        crimson_parts.append(chamfer_pillar(sx * px, pillar_cy, -pz, PILLAR_W, pillar_h, PILLAR_D, bevel=0.020))
        brass_parts.append(chamfer_pillar(sx * (OUT_W * 0.5 + 0.005), pillar_cy, -(OUT_D * 0.5 + 0.005), 0.032, pillar_h, 0.032, bevel=0.006))
        # Ultra-slim antique-brass front showcase corner rails (matches concept art sleek panoramic glass)
        fx_edge = sx * (OUT_W * 0.5 - 0.014)
        fz_edge = OUT_D * 0.5 - 0.014
        brass_parts.append(box_at(fx_edge, pillar_cy, fz_edge, 0.034, pillar_h, 0.034))
        # Subtle inner rear brass trim along backwall left/right borders
        brass_parts.append(box_at(sx * (IN_W * 0.5 + 0.015), pillar_cy, -IN_D * 0.5 + 0.015, 0.032, pillar_h, 0.032))

    # 2. UPPER MARQUEE CROWN & STEPPED MITERED CORNICE (Concept Art Zone 1)
    marq_h = Y_MARQUEE_TOP - Y_GLASS_TOP
    marq_cy = (Y_MARQUEE_TOP + Y_GLASS_TOP) * 0.5
    crimson_parts.append(chamfer_pillar(0.0, marq_cy, 0.0, OUT_W, marq_h, OUT_D, bevel=0.018))
    # Stepped 2-tier upper antique-brass crown cornice (clean mitered overhang, no blocky corner cubes)
    brass_parts.append(chamfer_pillar(0.0, Y_MARQUEE_TOP + 0.026, 0.0, OUT_W + 0.04, 0.052, OUT_D + 0.04, bevel=0.012))
    brass_parts.append(chamfer_pillar(0.0, Y_CROWN_TOP - 0.034, 0.0, OUT_W + 0.11, 0.068, OUT_D + 0.11, bevel=0.016))
    crimson_parts.append(box_at(0.0, Y_CROWN_TOP + 0.004, 0.0, OUT_W - 0.14, 0.012, OUT_D - 0.14))
    # Stepped 2-tier lower antique-brass marquee ledge above showcase glass
    brass_parts.append(chamfer_pillar(0.0, Y_GLASS_TOP + 0.058, 0.0, OUT_W + 0.095, 0.050, OUT_D + 0.095, bevel=0.012))
    brass_parts.append(chamfer_pillar(0.0, Y_GLASS_TOP + 0.016, 0.0, OUT_W + 0.042, 0.042, OUT_D + 0.042, bevel=0.010))
    # Slim vertical brass framing posts flanking marquee front left/right
    for sx in (-1.0, 1.0):
        brass_parts.append(box_at(sx * (OUT_W * 0.5 - 0.022), marq_cy, OUT_D * 0.5 + 0.006, 0.044, marq_h, 0.034))

    # 2B. RECESSED DARK BRONZE COFFERED SHOWCASE CEILING + TWIN RECESSED BRASS DOWNLIGHTS (Concept Art Zone 2)
    # Dark bronze-walnut recessed ceiling plate hides the brass underside cleanly
    dark_steel_parts.append(box_at(0.0, Y_GLASS_TOP + 0.004, 0.0, IN_W + 0.24, 0.036, IN_D + 0.24))
    # Recessed gilded brass inner ceiling coffer perimeter molding
    ceil_y = Y_GLASS_TOP - 0.016
    brass_parts.append(box_at(0.0, ceil_y,  (IN_D * 0.5 - 0.10), IN_W - 0.16, 0.016, 0.024))
    brass_parts.append(box_at(0.0, ceil_y, -(IN_D * 0.5 - 0.10), IN_W - 0.16, 0.016, 0.024))
    brass_parts.append(box_at( (IN_W * 0.5 - 0.08), ceil_y, 0.0, 0.024, 0.016, IN_D - 0.18))
    brass_parts.append(box_at(-(IN_W * 0.5 - 0.08), ceil_y, 0.0, 0.024, 0.016, IN_D - 0.18))
    # Twin recessed circular antique-brass downlight bezels + warm glowing lenses
    for dlx in (-0.56, 0.56):
        brass_parts.append(ring_at(dlx, Y_GLASS_TOP - 0.016, 0.10, 0.165, 0.022, axis="y", sections=22))
        warm_glow_parts.append(cyl_at(dlx, Y_GLASS_TOP - 0.015, 0.10, 0.152, 0.012, axis="y", sections=20))

    # 3. SHOWCASE LOWER BRASS SILL & PEDESTAL BODY (Y = -2.02 .. 0.00)
    sill_h = Y_BED - Y_SILL_BOT
    brass_parts.append(chamfer_pillar(0.0, (Y_BED + Y_SILL_BOT) * 0.5 + 0.018, 0.0, OUT_W + 0.085, sill_h * 0.58, OUT_D + 0.085, bevel=0.014))
    brass_parts.append(chamfer_pillar(0.0, Y_SILL_BOT + 0.024, 0.0, OUT_W + 0.040, sill_h * 0.48, OUT_D + 0.040, bevel=0.010))

    # Sleek beveled antique-brass corner moldings below front sill (paired with baroque scroll filigree quad below!)
    for sx in (-1.0, 1.0):
        bz_f = OUT_D * 0.5 + 0.004
        brass_parts.append(box_at(sx * (OUT_W * 0.5 - 0.175), Y_SILL_BOT - 0.018, bz_f, 0.34, 0.026, 0.018))
        brass_parts.append(box_at(sx * (OUT_W * 0.5 - 0.018), Y_SILL_BOT - 0.175, bz_f, 0.026, 0.34, 0.018))

    # Seamless upper crimson fascia (eliminates horizontal Z-fighting seam above PUSH / coin door!)
    fascia_h = Y_SILL_BOT - (Y_SPLIT - 0.12)
    crimson_parts.append(chamfer_pillar(0.0, (Y_SILL_BOT + (Y_SPLIT - 0.12)) * 0.5, 0.0, OUT_W - 0.01, fascia_h, OUT_D - 0.01, bevel=0.018))

    # Lower crimson pedestal body with REAL 3D RECESSED PUSH CAVITY on front-left
    lower_top = Y_SPLIT - 0.11
    lower_h = lower_top - Y_TRIM_BOT
    lower_cy = (lower_top + Y_TRIM_BOT) * 0.5
    crimson_parts.append(box_at(0.0, lower_cy, -0.14, OUT_W - 0.01, lower_h, OUT_D - 0.29))
    crimson_parts.append(box_at(0.614, lower_cy, OUT_D * 0.5 - 0.14, 1.588, lower_h, 0.28))

    # Front-left crimson surround framing the PUSH prize recess (X: -1.18 .. -0.30, Y: -1.70 .. -0.92)
    zf = OUT_D * 0.5 - 0.11
    crimson_parts.append(box_at(-1.292, lower_cy, zf, 0.230, lower_h, 0.22))   # left jamb
    crimson_parts.append(box_at(-0.242, lower_cy, zf, 0.128, lower_h, 0.22))   # right jamb
    crimson_parts.append(box_at(-0.740, -0.805, zf, 0.92, 0.23, 0.22))         # top header
    crimson_parts.append(box_at(-0.740, -1.795, zf, 0.92, 0.20, 0.22))         # bottom sill
    # Razor-slim dark bronze recessed shadow liner (NO duplicate bright outer yellow frame — d1_claw_push_flap.png owns the sculpted frame!)
    zb = OUT_D * 0.5 + 0.006
    dark_steel_parts.append(box_at(-0.740, -0.916, zb - 0.010, 0.90, 0.020, 0.032))
    dark_steel_parts.append(box_at(-0.740, -1.704, zb - 0.010, 0.90, 0.020, 0.032))
    dark_steel_parts.append(box_at(-1.182, -1.310, zb - 0.010, 0.020, 0.808, 0.032))
    dark_steel_parts.append(box_at(-0.298, -1.310, zb - 0.010, 0.020, 0.808, 0.032))
    dark_steel_parts.append(box_at(-0.740, -1.310, OUT_D * 0.5 - 0.20, 0.86, 0.74, 0.03))

    # 3D SCULPTED LOWER-RIGHT SERVICE & COIN DOOR (X: -0.06 .. +1.22, Y: -1.84 .. -0.74)
    dx0, dx1 = -0.06, 1.22
    dy0, dy1 = -1.84, -0.74
    dcx, dcy = (dx0 + dx1) * 0.5, (dy0 + dy1) * 0.5
    dw, dh = dx1 - dx0, dy1 - dy0
    # Slim antique-brass door perimeter frame (refined 0.024m bar, matching concept art!)
    brass_parts.append(box_at(dcx, dy1, zb, dw + 0.024, 0.024, 0.022))
    brass_parts.append(box_at(dcx, dy0, zb, dw + 0.024, 0.024, 0.022))
    brass_parts.append(box_at(dx0, dcy, zb, 0.024, dh + 0.024, 0.022))
    brass_parts.append(box_at(dx1, dcy, zb, 0.024, dh + 0.024, 0.022))
    # Subtle dark recessed shadow groove inside door frame
    dark_steel_parts.append(box_at(dcx, dy1 - 0.016, zb - 0.004, dw - 0.012, 0.010, 0.014))
    dark_steel_parts.append(box_at(dx0 + 0.016, dcy, zb - 0.004, 0.010, dh - 0.012, 0.014))

    # Dual 24-seg smooth antique-brass speaker bezels + dark backing discs
    spk_y = -1.03
    for spk_x in (0.24, 0.92):
        brass_parts.append(ring_at(spk_x, spk_y, OUT_D * 0.5 + 0.012, 0.142, 0.018, axis="z", sections=24))
        dark_steel_parts.append(cyl_at(spk_x, spk_y, OUT_D * 0.5 + 0.006, 0.138, 0.014, axis="z", sections=24))

    # Dark forged-steel COIN ACCEPTOR housing with slim brass trim + crimson reject button (Concept Art!)
    coin_x, coin_y = 0.58, -1.03
    brass_parts.append(box_at(coin_x, coin_y, OUT_D * 0.5 + 0.012, 0.228, 0.388, 0.024))
    dark_steel_parts.append(box_at(coin_x, coin_y, OUT_D * 0.5 + 0.022, 0.194, 0.348, 0.034))
    # Crisp brushed-brass slot escutcheon + deep-black vertical coin slit + framed crimson reject button
    brass_parts.append(box_at(coin_x, coin_y + 0.068, OUT_D * 0.5 + 0.040, 0.062, 0.148, 0.012))
    rubber_parts.append(box_at(coin_x, coin_y + 0.068, OUT_D * 0.5 + 0.048, 0.018, 0.108, 0.008))
    brass_parts.append(box_at(coin_x, coin_y - 0.082, OUT_D * 0.5 + 0.040, 0.116, 0.102, 0.014))
    crimson_parts.append(box_at(coin_x, coin_y - 0.082, OUT_D * 0.5 + 0.047, 0.094, 0.082, 0.018))
    for rx in (-0.078, 0.078):
        for ry in (-0.150, 0.150):
            brass_parts.append(cyl_at(coin_x + rx, coin_y + ry, OUT_D * 0.5 + 0.040, 0.010, 0.010, axis="z", sections=8))

    # Warm AMBER GLOWING COIN RETURN POCKET (lower-left of coin door — iconic warm glow in Concept Art!)
    ret_x, ret_y = 0.24, -1.56
    brass_parts.append(box_at(ret_x, ret_y + 0.112, OUT_D * 0.5 + 0.014, 0.244, 0.024, 0.028))
    brass_parts.append(box_at(ret_x, ret_y - 0.112, OUT_D * 0.5 + 0.014, 0.244, 0.024, 0.028))
    brass_parts.append(box_at(ret_x - 0.110, ret_y, OUT_D * 0.5 + 0.014, 0.024, 0.224, 0.028))
    brass_parts.append(box_at(ret_x + 0.110, ret_y, OUT_D * 0.5 + 0.014, 0.024, 0.224, 0.028))
    dark_steel_parts.append(box_at(ret_x, ret_y + 0.055, OUT_D * 0.5 + 0.008, 0.194, 0.095, 0.014))
    # Glowing amber backlit interior tray at bottom-center of coin return recess
    warm_glow_parts.append(box_at(ret_x, ret_y - 0.032, OUT_D * 0.5 + 0.011, 0.172, 0.125, 0.010))

    # Antique brass lock cylinder with dark vertical keyhole slit (right of coin door)
    brass_parts.append(cyl_at(1.06, -1.36, OUT_D * 0.5 + 0.016, 0.040, 0.024, axis="z", sections=18))
    dark_steel_parts.append(box_at(1.06, -1.36, OUT_D * 0.5 + 0.030, 0.011, 0.036, 0.008))

    # Clean bottom antique-brass kick-plate skirt (no oversized corner blocks)
    trim_h = Y_TRIM_BOT - Y_BASE_BOT
    brass_parts.append(chamfer_pillar(0.0, (Y_BASE_BOT + Y_TRIM_BOT) * 0.5, 0.0, OUT_W + 0.05, trim_h, OUT_D + 0.05, bevel=0.016))

    # 4. TRUE 28-DEG SLOPED WEDGE CONTROL DECK (Matches Concept Art Zone 6)
    deck_w = 1.66
    z_back = OUT_D * 0.5 - 0.02
    z_front = OUT_D * 0.5 + 0.48
    wedge_prof = [
        (z_back, -0.52),
        (z_front, -0.52),
        (z_front, -0.31),
        (z_back, -0.05),
    ]
    crimson_parts.append(sloped_wedge_x(0.0, deck_w, wedge_prof))
    # Slim brass bottom lip & front horizontal pinstripe on control deck
    brass_parts.append(box_at(0.0, -0.524, (z_back + z_front) * 0.5 + 0.006, deck_w + 0.024, 0.034, (z_front - z_back) + 0.018))
    brass_parts.append(box_at(0.0, -0.314, z_front + 0.005, deck_w + 0.016, 0.022, 0.018))
    # 3D joystick brass collar + dark dust washer & stepped brass DROP dome bezel seated on 27.5-deg slope
    slope_ang = math.atan2(0.26, 0.50)  # ~27.47 deg
    deck_mid_z = (z_back + z_front) * 0.5 + 0.015
    deck_mid_y = (-0.05 + -0.31) * 0.5 + 0.012
    # Left joystick antique brass ring + dark rubber dust washer
    j_ring = ring_at(-0.425, deck_mid_y + 0.012, deck_mid_z, 0.094, 0.016, axis="y", sections=22)
    j_ring.apply_transform(trimesh.transformations.rotation_matrix(slope_ang, [1, 0, 0], [-0.425, deck_mid_y, deck_mid_z]))
    brass_parts.append(j_ring)
    j_dust = cyl_at(-0.425, deck_mid_y + 0.011, deck_mid_z, 0.080, 0.012, axis="y", sections=20)
    j_dust.apply_transform(trimesh.transformations.rotation_matrix(slope_ang, [1, 0, 0], [-0.425, deck_mid_y, deck_mid_z]))
    dark_steel_parts.append(j_dust)
    # Right DROP button stepped antique-brass bezel ring cradling glowing amber dome
    bezel = ring_at(0.425, deck_mid_y + 0.014, deck_mid_z, 0.118, 0.020, axis="y", sections=24)
    bezel.apply_transform(trimesh.transformations.rotation_matrix(slope_ang, [1, 0, 0], [0.425, deck_mid_y, deck_mid_z]))
    brass_parts.append(bezel)

    # 5. TRUE 3D REAR PANEL: LOUVERS, BRASS SERVICE HATCH, POWER SWITCH
    z_rear = -OUT_D * 0.5 - 0.012
    for ci in range(5):
        lx = -0.96 + ci * 0.48
        for ri in range(6):
            ly = 2.28 - ri * 0.14
            slat = box_at(lx, ly, z_rear - 0.012, 0.34, 0.042, 0.036)
            slat.apply_transform(trimesh.transformations.rotation_matrix(math.radians(-20.0), [1, 0, 0], [lx, ly, z_rear]))
            crimson_parts.append(slat)
    hx0, hx1, hy0, hy1 = -0.52, 0.68, -1.82, -0.62
    hcx, hcy = (hx0 + hx1) * 0.5, (hy0 + hy1) * 0.5
    brass_parts.append(box_at(hcx, hy1, z_rear - 0.015, (hx1 - hx0) + 0.04, 0.036, 0.032))
    brass_parts.append(box_at(hcx, hy0, z_rear - 0.015, (hx1 - hx0) + 0.04, 0.036, 0.032))
    brass_parts.append(box_at(hx0, hcy, z_rear - 0.015, 0.036, (hy1 - hy0) + 0.04, 0.032))
    brass_parts.append(box_at(hx1, hcy, z_rear - 0.015, 0.036, (hy1 - hy0) + 0.04, 0.032))
    chrome_parts.append(cyl_at(0.54, -1.22, z_rear - 0.025, 0.034, 0.028, axis="z", sections=12))
    dark_steel_parts.append(box_at(-0.96, -1.45, z_rear - 0.02, 0.14, 0.20, 0.04))
    dark_steel_parts.append(cyl_at(-0.96, -1.72, z_rear - 0.02, 0.085, 0.045, axis="z", sections=14))

    # 6. BOTTOM 4 CASTER WHEELS & 4 LEVELING FEET (Y = -2.28 .. -2.02)
    wheel_r = 0.085
    wheel_cy = Y_FLOOR + wheel_r
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            wx, wz = sx * 0.96, sz * 0.90
            dark_steel_parts.append(box_at(wx, Y_BASE_BOT - 0.05, wz, 0.11, 0.10, 0.11))
            rubber_parts.append(cyl_at(wx, wheel_cy, wz, wheel_r, 0.068, axis="x", sections=16))
            chrome_parts.append(cyl_at(wx, wheel_cy, wz, 0.036, 0.080, axis="x", sections=12))
            fx, fz = sx * 1.24, sz * 1.16
            dark_steel_parts.append(cyl_at(fx, (Y_FLOOR + Y_BASE_BOT) * 0.5, fz, 0.024, Y_BASE_BOT - Y_FLOOR, axis="y", sections=10))
            rubber_parts.append(cyl_at(fx, Y_FLOOR + 0.022, fz, 0.060, 0.044, axis="y", sections=14))

    # 7. HAND-PAINTED 2D UV ARTWORK PANELS + REFINED NORMAL MAPS
    _tex_dir = os.path.join(os.path.dirname(__file__), "textures")
    def _load_tex(fname: str, fallback_fn):
        p = os.path.join(_tex_dir, fname)
        return Image.open(p).convert("RGBA") if os.path.exists(p) else fallback_fn()

    marq_img = _load_tex("d1_claw_marquee.png", make_marquee_texture)
    back_img = _load_tex("d1_claw_backwall.png", make_backwall_texture)
    push_img = _load_tex("d1_claw_push_flap.png", make_push_flap_texture)
    spk_img = make_speaker_grille_texture()
    cons_path = os.path.join(_tex_dir, "d1_claw_console.png")
    if os.path.exists(cons_path):
        cons_albedo = clean_console_plate_tex(Image.open(cons_path).convert("RGBA"))
    else:
        cons_albedo, _ = make_console_plate_textures()
    rear_decal_img = make_rear_decals_texture()

    q_marq = uv_quad((0.0, marq_cy, OUT_D * 0.5 + 0.008), (OUT_W - 0.10, marq_h - 0.03), "+z")
    q_marq.visual = trimesh.visual.TextureVisuals(
        uv=q_marq.visual.uv,
        material=pbr_tex_mat("MarqueeFrontMat", marq_img, 0.06, 0.22, emissive_img=marq_img, emissive_factor=[0.44, 0.31, 0.18]),
    )

    back_em = make_gold_emissive_mask(back_img)
    q_back = uv_quad((0.0, Y_GLASS_TOP * 0.5, -IN_D * 0.5 + 0.012), (IN_W + 0.04, Y_GLASS_TOP - 0.04), "+z")
    q_back.visual = trimesh.visual.TextureVisuals(
        uv=q_back.visual.uv,
        material=pbr_tex_mat("BackwallMat", back_img, 0.12, 0.40, emissive_img=back_em, emissive_factor=[0.42, 0.33, 0.16], normal_img=make_sobel_normal(back_img, 1.3)),
    )

    # Single-framed embossed PUSH flap seated cleanly in recessed front-left pocket (no duplicate yellow frame!)
    q_push = uv_quad((-0.740, -1.310, OUT_D * 0.5 - 0.010), (0.86, 0.77), "+z")
    q_push.visual = trimesh.visual.TextureVisuals(
        uv=q_push.visual.uv,
        material=pbr_tex_mat("PushFlapMat", push_img, 0.62, 0.34, normal_img=make_sobel_normal(push_img, 1.5)),
    )

    # Dual circular 24-seg perforated speaker grille discs (zero protruding square black corners!)
    def uv_disc(center, radius, segs=24):
        cx, cy, cz = center
        verts = [[cx, cy, cz]]
        uvs = [[0.5, 0.5]]
        faces = []
        for i in range(segs):
            a = (i / float(segs)) * 2.0 * math.pi
            ca, sa = math.cos(a), math.sin(a)
            verts.append([cx + ca * radius, cy + sa * radius, cz])
            uvs.append([0.5 + ca * 0.48, 0.5 + sa * 0.48])
            faces.append([0, 1 + i, 1 + ((i + 1) % segs)])
        m = trimesh.Trimesh(vertices=np.array(verts, dtype=float), faces=np.array(faces, dtype=int), process=False)
        m.visual = trimesh.visual.TextureVisuals(uv=np.array(uvs, dtype=float))
        return m

    spk_mat = pbr_tex_mat("SpeakerGrilleMat", spk_img, 0.40, 0.58)
    q_spk_l = uv_disc((0.24, spk_y, OUT_D * 0.5 + 0.015), 0.136, segs=24)
    q_spk_r = uv_disc((0.92, spk_y, OUT_D * 0.5 + 0.015), 0.136, segs=24)
    q_spk = trimesh.util.concatenate([q_spk_l, q_spk_r])
    q_spk.visual = trimesh.visual.TextureVisuals(uv=np.vstack([q_spk_l.visual.uv, q_spk_r.visual.uv]), material=spk_mat)

    # Sloped antique-bronze engraved control deck faceplate (clean dark LED recess, ZERO static baked digits)
    face_len = math.hypot(0.50, 0.26) - 0.04
    q_console = uv_quad((0.0, deck_mid_y + 0.008, deck_mid_z), (deck_w - 0.10, face_len), "+y", tilt_x_rad=slope_ang)
    q_console.visual = trimesh.visual.TextureVisuals(
        uv=q_console.visual.uv,
        material=pbr_tex_mat("ConsolePlateMat", cons_albedo, 0.52, 0.32, normal_img=make_sobel_normal(cons_albedo, 1.4)),
    )

    # Rear warning/spec decal plate
    q_rear_decal = uv_quad((0.0, 1.45, z_rear - 0.006), (0.52, 0.36), "-z")
    q_rear_decal.visual = trimesh.visual.TextureVisuals(
        uv=q_rear_decal.visual.uv,
        material=pbr_tex_mat("RearDecalMat", rear_decal_img, 0.10, 0.42),
    )

    # 8. MERGE BY MATERIAL (12 draw calls total, replacing separate CeilingSpotlightsMM!)
    _crim_tex = make_warm_crimson_tex(Image.open(os.path.join(_tex_dir, "d1_crimson_enamel.png")))
    _brass_tex = make_antique_brass_tex(Image.open(os.path.join(_tex_dir, "d1_brushed_brass_tile.png")))
    _chrome_tex = Image.open(os.path.join(_tex_dir, "d1_brushed_chrome_tile.png")).convert("RGB")
    _dark_tex = Image.open(os.path.join(_tex_dir, "d1_dark_forged_metal_tile.png")).convert("RGB")

    m_crimson = concat_with_mat(crimson_parts, pbr_tex_mat("CrimsonEnamel", _crim_tex, 0.06, 0.25, normal_img=make_sobel_normal(_crim_tex, 0.55, max_w=256)), tile_m=3.6, uv_offset=0.5)
    # True 3d-metal-material Antique Brass: metallic=0.84, roughness=0.28, ZERO yellow emission, fine satin normal
    m_brass = concat_with_mat(brass_parts, pbr_tex_mat("AntiqueBrass", _brass_tex, 0.72, 0.26, normal_img=make_sobel_normal(_brass_tex, 0.38, max_w=256)), tile_m=1.1)
    m_chrome = concat_with_mat(chrome_parts, pbr_tex_mat("BrushedChrome", _chrome_tex, 0.88, 0.22, normal_img=make_sobel_normal(_chrome_tex, 0.8, max_w=256)), tile_m=0.6)
    m_steel = concat_with_mat(dark_steel_parts, pbr_tex_mat("DarkForgedBronze", _dark_tex, 0.58, 0.42, normal_img=make_sobel_normal(_dark_tex, 0.9, max_w=256)), tile_m=0.8)
    m_rubber = concat_with_mat(rubber_parts, pbr_tex_mat("CasterRubber", _dark_tex, 0.04, 0.85, normal_img=make_sobel_normal(_dark_tex, 0.8, max_w=256)), tile_m=0.4)
    warm_glow_mat = trimesh.visual.material.PBRMaterial(
        name="CabinetWarmGlow",
        baseColorFactor=lin(0.98, 0.78, 0.38),
        metallicFactor=0.0,
        roughnessFactor=0.18,
        emissiveFactor=[0.76, 0.44, 0.12],
    )
    m_glow = concat_with_mat(warm_glow_parts, warm_glow_mat)

    # Ornate baroque gold filigree corner brackets below front brass sill (matching Concept Art!)
    def make_corner_filigree_tex() -> Image.Image:
        sz = 256
        im = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        gold_dark = (140, 102, 42, 255)
        gold_mid = (204, 162, 78, 255)
        gold_hi = (238, 202, 118, 255)
        # Outer baroque corner frame & curved diagonal scalloped edge (top-left triangle)
        poly = [(6, 6), (246, 6), (220, 42), (168, 56), (138, 96), (96, 138), (56, 168), (42, 220), (6, 246)]
        d.polygon(poly, fill=gold_dark)
        poly2 = [(14, 14), (232, 14), (206, 40), (156, 54), (128, 92), (92, 128), (54, 156), (40, 206), (14, 232)]
        d.polygon(poly2, fill=gold_mid)
        # Recessed dark crimson inner filigree cutout for delicate scroll look
        inner_cut = [(34, 34), (170, 34), (118, 72), (72, 118), (34, 170)]
        d.polygon(inner_cut, fill=(92, 20, 22, 255))
        # Gold scroll curls & central diamond rosette inside
        d.ellipse([44, 44, 104, 104], outline=gold_hi, width=6)
        d.ellipse([60, 60, 88, 88], fill=gold_hi)
        d.arc([96, 26, 168, 88], 10, 220, fill=gold_hi, width=5)
        d.arc([26, 96, 88, 168], 250, 90, fill=gold_hi, width=5)
        d.line([(16, 16), (232, 16)], fill=gold_hi, width=4)
        d.line([(16, 16), (16, 232)], fill=gold_hi, width=4)
        return im

    fil_img = make_corner_filigree_tex()
    fil_mat = pbr_tex_mat("SillFiligreeMat", fil_img, 0.70, 0.28, normal_img=make_sobel_normal(fil_img, 1.4, max_w=256))
    fil_mat.alphaMode = "MASK"
    fil_mat.alphaCutoff = 0.45
    q_fil_l = uv_quad((-OUT_W * 0.5 + 0.20, Y_SILL_BOT - 0.20, OUT_D * 0.5 + 0.012), (0.36, 0.36), "+z")
    q_fil_r = uv_quad(( OUT_W * 0.5 - 0.20, Y_SILL_BOT - 0.20, OUT_D * 0.5 + 0.012), (0.36, 0.36), "+z")
    # Mirror UV.x on right corner bracket so it wraps symmetrically into the right corner!
    r_uv = q_fil_r.visual.uv.copy()
    r_uv[:, 0] = 1.0 - r_uv[:, 0]
    q_fil = trimesh.util.concatenate([q_fil_l, q_fil_r])
    q_fil.visual = trimesh.visual.TextureVisuals(uv=np.vstack([q_fil_l.visual.uv, r_uv]), material=fil_mat)
    q_filigree = q_fil

    scene = trimesh.Scene()
    for node_name, geom in [
        ("CabinetCrimsonBody", m_crimson),
        ("CabinetBrassTrim", m_brass),
        ("CabinetChromeHardware", m_chrome),
        ("CabinetDarkSteel", m_steel),
        ("CabinetCasters", m_rubber),
        ("CabinetWarmGlow", m_glow),
        ("MarqueeFrontFace", q_marq),
        ("BackwallStripes", q_back),
        ("PushPrizeFlap", q_push),
        ("SpeakerGrilles", q_spk),
        ("ControlDeckFaceplate", q_console),
        ("RearDecalPlate", q_rear_decal),
        ("SillCornerFiligree", q_filigree),
    ]:
        scene.add_geometry(geom, node_name=node_name)

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_CABINET_GLB)
    total_tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_CABINET_GLB}: {len(scene.geometry)} draws, {total_tris} tris, {os.path.getsize(OUT_CABINET_GLB)/1024:.1f} KiB")


def build_trolley_glb():
    """Brushed brass motor carriage with 4 chrome gantry roller wheels & bottom cable guide."""
    brass = [
        box_at(0.0, 0.0, 0.0, 0.34, 0.22, 0.28),
        box_at(0.0, 0.12, 0.0, 0.38, 0.04, 0.32),
        cyl_at(0.0, -0.14, 0.0, 0.048, 0.08, axis="y", sections=14),
    ]
    chrome = []
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            chrome.append(cyl_at(sx * 0.14, 0.15, sz * 0.11, 0.046, 0.04, axis="z", sections=14))
            brass.append(sphere_at(sx * 0.14, 0.0, sz * 0.145, 0.016, subs=1))
    # Ornate baroque gold filigree corner brackets below front brass sill (matching Concept Art!)
    def make_corner_filigree_tex() -> Image.Image:
        sz = 256
        im = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        gold_dark = (140, 102, 42, 255)
        gold_mid = (204, 162, 78, 255)
        gold_hi = (238, 202, 118, 255)
        # Outer baroque corner frame & curved diagonal scalloped edge (top-left triangle)
        poly = [(6, 6), (246, 6), (220, 42), (168, 56), (138, 96), (96, 138), (56, 168), (42, 220), (6, 246)]
        d.polygon(poly, fill=gold_dark)
        poly2 = [(14, 14), (232, 14), (206, 40), (156, 54), (128, 92), (92, 128), (54, 156), (40, 206), (14, 232)]
        d.polygon(poly2, fill=gold_mid)
        # Recessed dark crimson inner filigree cutout for delicate scroll look
        inner_cut = [(34, 34), (170, 34), (118, 72), (72, 118), (34, 170)]
        d.polygon(inner_cut, fill=(92, 20, 22, 255))
        # Gold scroll curls & central diamond rosette inside
        d.ellipse([44, 44, 104, 104], outline=gold_hi, width=6)
        d.ellipse([60, 60, 88, 88], fill=gold_hi)
        d.arc([96, 26, 168, 88], 10, 220, fill=gold_hi, width=5)
        d.arc([26, 96, 88, 168], 250, 90, fill=gold_hi, width=5)
        d.line([(16, 16), (232, 16)], fill=gold_hi, width=4)
        d.line([(16, 16), (16, 232)], fill=gold_hi, width=4)
        return im

    fil_img = make_corner_filigree_tex()
    fil_mat = pbr_tex_mat("SillFiligreeMat", fil_img, 0.70, 0.28, normal_img=make_sobel_normal(fil_img, 1.4, max_w=256))
    fil_mat.alphaMode = "MASK"
    fil_mat.alphaCutoff = 0.45
    q_fil_l = uv_quad((-OUT_W * 0.5 + 0.20, Y_SILL_BOT - 0.20, OUT_D * 0.5 + 0.012), (0.36, 0.36), "+z")
    q_fil_r = uv_quad(( OUT_W * 0.5 - 0.20, Y_SILL_BOT - 0.20, OUT_D * 0.5 + 0.012), (0.36, 0.36), "+z")
    # Mirror UV.x on right corner bracket so it wraps symmetrically into the right corner!
    r_uv = q_fil_r.visual.uv.copy()
    r_uv[:, 0] = 1.0 - r_uv[:, 0]
    q_fil = trimesh.util.concatenate([q_fil_l, q_fil_r])
    q_fil.visual = trimesh.visual.TextureVisuals(uv=np.vstack([q_fil_l.visual.uv, r_uv]), material=fil_mat)
    q_filigree = q_fil

    scene = trimesh.Scene()
    _td = os.path.join(os.path.dirname(__file__), "textures")
    _bt = Image.open(os.path.join(_td, "d1_brushed_brass_tile.png")).convert("RGB")
    _ct = Image.open(os.path.join(_td, "d1_brushed_chrome_tile.png")).convert("RGB")
    scene.add_geometry(concat_with_mat(brass, pbr_tex_mat("TrolleyBrass", _bt, 0.84, 0.28, normal_img=make_sobel_normal(_bt, 1.6, max_w=256)), tile_m=0.5), node_name="TrolleyBrassBody")
    scene.add_geometry(concat_with_mat(chrome, pbr_tex_mat("TrolleyChrome", _ct, 0.92, 0.18, normal_img=make_sobel_normal(_ct, 1.4, max_w=256)), tile_m=0.4), node_name="TrolleyRollers")
    scene.export(OUT_TROLLEY_GLB)
    print(f"BUILT {OUT_TROLLEY_GLB}: {sum(len(g.faces) for g in scene.geometry.values())} tris")


def build_curved_prong_glb():
    """Smooth swept curved chrome arch claw prong matching ClawStage HingeJoint3D coordinates."""
    # Spine passing smoothly from hinge (0,0,0) -> outward arch (0.24,-0.27,0) -> inward claw tip (0.10,-0.56,0)
    ctrl = np.array([
        [0.00,  0.00, 0.0],
        [0.10, -0.06, 0.0],
        [0.19, -0.16, 0.0],
        [0.24, -0.28, 0.0],
        [0.22, -0.41, 0.0],
        [0.16, -0.50, 0.0],
        [0.10, -0.56, 0.0],
    ])
    radii = [0.026, 0.025, 0.024, 0.025, 0.023, 0.020, 0.017]
    segs = 10
    ring_verts = []
    for idx, pt in enumerate(ctrl):
        if idx == 0:
            tang = ctrl[1] - ctrl[0]
        elif idx == len(ctrl) - 1:
            tang = ctrl[-1] - ctrl[-2]
        else:
            tang = ctrl[idx + 1] - ctrl[idx - 1]
        tang = tang / (np.linalg.norm(tang) + 1e-8)
        # Normal in XY plane perpendicular to tangent; binormal along Z
        norm = np.array([-tang[1], tang[0], 0.0])
        binorm = np.array([0.0, 0.0, 1.0])
        r = radii[idx]
        for s in range(segs):
            ang = (s / float(segs)) * 2.0 * math.pi
            # Slightly flattened oval cross-section like real stamped steel arcade claw fingers!
            v = pt + norm * (math.cos(ang) * r * 1.15) + binorm * (math.sin(ang) * r * 0.78)
            ring_verts.append(v)
    verts = np.array(ring_verts)
    faces = []
    for i in range(len(ctrl) - 1):
        for s in range(segs):
            s2 = (s + 1) % segs
            a = i * segs + s
            b = i * segs + s2
            c = (i + 1) * segs + s2
            d = (i + 1) * segs + s
            faces.append([a, b, c])
            faces.append([a, c, d])
    # Add hinge knuckle cylinder at (0,0,0)
    arch = trimesh.Trimesh(vertices=verts, faces=np.array(faces), process=True)
    arch.fix_normals()
    knuckle = cyl_at(0.0, 0.0, 0.0, 0.036, 0.055, axis="z", sections=12)
    _ct = Image.open(os.path.join(os.path.dirname(__file__), "textures", "d1_brushed_chrome_tile.png")).convert("RGB")
    combined = concat_with_mat([arch, knuckle], pbr_tex_mat("ClawChrome", _ct, 0.92, 0.18, normal_img=make_sobel_normal(_ct, 1.4, max_w=256)), tile_m=0.5)
    # Ornate baroque gold filigree corner brackets below front brass sill (matching Concept Art!)
    def make_corner_filigree_tex() -> Image.Image:
        sz = 256
        im = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        gold_dark = (140, 102, 42, 255)
        gold_mid = (204, 162, 78, 255)
        gold_hi = (238, 202, 118, 255)
        # Outer baroque corner frame & curved diagonal scalloped edge (top-left triangle)
        poly = [(6, 6), (246, 6), (220, 42), (168, 56), (138, 96), (96, 138), (56, 168), (42, 220), (6, 246)]
        d.polygon(poly, fill=gold_dark)
        poly2 = [(14, 14), (232, 14), (206, 40), (156, 54), (128, 92), (92, 128), (54, 156), (40, 206), (14, 232)]
        d.polygon(poly2, fill=gold_mid)
        # Recessed dark crimson inner filigree cutout for delicate scroll look
        inner_cut = [(34, 34), (170, 34), (118, 72), (72, 118), (34, 170)]
        d.polygon(inner_cut, fill=(92, 20, 22, 255))
        # Gold scroll curls & central diamond rosette inside
        d.ellipse([44, 44, 104, 104], outline=gold_hi, width=6)
        d.ellipse([60, 60, 88, 88], fill=gold_hi)
        d.arc([96, 26, 168, 88], 10, 220, fill=gold_hi, width=5)
        d.arc([26, 96, 88, 168], 250, 90, fill=gold_hi, width=5)
        d.line([(16, 16), (232, 16)], fill=gold_hi, width=4)
        d.line([(16, 16), (16, 232)], fill=gold_hi, width=4)
        return im

    fil_img = make_corner_filigree_tex()
    fil_mat = pbr_tex_mat("SillFiligreeMat", fil_img, 0.70, 0.28, normal_img=make_sobel_normal(fil_img, 1.4, max_w=256))
    fil_mat.alphaMode = "MASK"
    fil_mat.alphaCutoff = 0.45
    q_fil_l = uv_quad((-OUT_W * 0.5 + 0.20, Y_SILL_BOT - 0.20, OUT_D * 0.5 + 0.012), (0.36, 0.36), "+z")
    q_fil_r = uv_quad(( OUT_W * 0.5 - 0.20, Y_SILL_BOT - 0.20, OUT_D * 0.5 + 0.012), (0.36, 0.36), "+z")
    # Mirror UV.x on right corner bracket so it wraps symmetrically into the right corner!
    r_uv = q_fil_r.visual.uv.copy()
    r_uv[:, 0] = 1.0 - r_uv[:, 0]
    q_fil = trimesh.util.concatenate([q_fil_l, q_fil_r])
    q_fil.visual = trimesh.visual.TextureVisuals(uv=np.vstack([q_fil_l.visual.uv, r_uv]), material=fil_mat)
    q_filigree = q_fil

    scene = trimesh.Scene()
    scene.add_geometry(combined, node_name="CurvedChromeProng")
    scene.export(OUT_PRONG_GLB)
    print(f"BUILT {OUT_PRONG_GLB}: {len(combined.faces)} tris")


if __name__ == "__main__":
    build_cabinet()
    # claw_trolley_brass.glb is now built via Sculta (tools/sculta_props/claw_trolley_carriage.sculta)
    build_curved_prong_glb()
