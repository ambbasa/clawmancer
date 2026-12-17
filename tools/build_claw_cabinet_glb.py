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
from PIL import Image, ImageDraw, ImageFont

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


def make_luminous_brass_tex(img: Image.Image) -> Image.Image:
    arr = np.asarray(img.convert("RGB"), dtype=np.float32)
    arr[:, :, 0] = np.clip(arr[:, :, 0] * 1.18 + 20.0, 0, 255)
    arr[:, :, 1] = np.clip(arr[:, :, 1] * 1.14 + 14.0, 0, 255)
    arr[:, :, 2] = np.clip(arr[:, :, 2] * 0.98 + 4.0, 0, 255)
    return Image.fromarray(arr.astype(np.uint8), mode="RGB")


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


def concat_with_mat(meshes: list, mat, tile_m: float | None = None) -> trimesh.Trimesh:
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
        uv[mz, 0] = v[mz, 0] * scale; uv[mz, 1] = v[mz, 1] * scale
        out = trimesh.Trimesh(vertices=v, faces=f, process=False)
        out.visual = trimesh.visual.TextureVisuals(uv=uv, material=mat)
        return out
    combined.visual = trimesh.visual.TextureVisuals(material=mat)
    return combined


def build_cabinet():
    crimson_parts = []
    cream_parts = []
    brass_parts = []
    chrome_parts = []
    dark_steel_parts = []
    rubber_parts = []

    # 1. FOUR CHAMFERED CORNER PILLARS (Y = -0.11 .. 3.35)
    pillar_h = Y_GLASS_TOP - Y_SILL_BOT
    pillar_cy = (Y_GLASS_TOP + Y_SILL_BOT) * 0.5
    px = OUT_W * 0.5 - PILLAR_W * 0.5
    pz = OUT_D * 0.5 - PILLAR_D * 0.5
    # Rear corner pillars + ultra-slim gilded antique-brass front showcase corner frames (matches D1 concept art!)
    for sx in (-1.0, 1.0):
        crimson_parts.append(chamfer_pillar(sx * px, pillar_cy, -pz, PILLAR_W, pillar_h, PILLAR_D, bevel=0.022))
        brass_parts.append(chamfer_pillar(sx * (OUT_W * 0.5 + 0.008), pillar_cy, -(OUT_D * 0.5 + 0.008), 0.038, pillar_h, 0.038, bevel=0.008))
        # Ultra-slim front corner gilded glass frame edge (0.042m wide — frames panoramic glass without blocking view)
        fx_edge = sx * (OUT_W * 0.5 - 0.012)
        fz_edge = OUT_D * 0.5 - 0.012
        brass_parts.append(box_at(fx_edge, pillar_cy, fz_edge, 0.042, pillar_h, 0.042))
        # Small sculpted corner bracket accents at top & bottom of front showcase glass
        brass_parts.append(box_at(sx * (OUT_W * 0.5 - 0.08), Y_GLASS_TOP - 0.04, fz_edge + 0.006, 0.14, 0.045, 0.048))
        brass_parts.append(box_at(sx * (OUT_W * 0.5 - 0.08), Y_BED + 0.025, fz_edge + 0.006, 0.14, 0.045, 0.048))

    # 2. UPPER MARQUEE CROWN (Y = 3.35 .. 4.03)
    marq_h = Y_MARQUEE_TOP - Y_GLASS_TOP
    marq_cy = (Y_MARQUEE_TOP + Y_GLASS_TOP) * 0.5
    crimson_parts.append(chamfer_pillar(0.0, marq_cy, 0.0, OUT_W, marq_h, OUT_D, bevel=0.024))
    cap_h = Y_CROWN_TOP - Y_MARQUEE_TOP
    cap_cy = (Y_CROWN_TOP + Y_MARQUEE_TOP) * 0.5
    brass_parts.append(chamfer_pillar(0.0, cap_cy, 0.0, OUT_W + 0.06, cap_h, OUT_D + 0.06, bevel=0.025))
    crimson_parts.append(box_at(0.0, Y_CROWN_TOP + 0.005, 0.0, OUT_W - 0.18, 0.014, OUT_D - 0.18))
    brass_parts.append(chamfer_pillar(0.0, Y_GLASS_TOP + 0.01, 0.0, OUT_W + 0.05, 0.095, OUT_D + 0.05, bevel=0.020))

    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            brass_parts.append(box_at(sx * (OUT_W * 0.5 + 0.025), Y_CROWN_TOP - 0.07, sz * (OUT_D * 0.5 + 0.025), 0.145, 0.16, 0.145))
            brass_parts.append(box_at(sx * (OUT_W * 0.5 + 0.025), Y_GLASS_TOP + 0.02, sz * (OUT_D * 0.5 + 0.025), 0.145, 0.13, 0.145))
    for rx in np.linspace(-1.22, 1.22, 7):
        brass_parts.append(cyl_at(rx, Y_CROWN_TOP - 0.065, OUT_D * 0.5 + 0.036, 0.020, 0.018, axis="z", sections=6))
        brass_parts.append(cyl_at(rx, Y_GLASS_TOP + 0.01, OUT_D * 0.5 + 0.032, 0.018, 0.016, axis="z", sections=6))
        brass_parts.append(cyl_at(rx, Y_SILL_BOT + 0.055, OUT_D * 0.5 + 0.032, 0.018, 0.016, axis="z", sections=6))
        brass_parts.append(cyl_at(rx, (Y_BASE_BOT + Y_TRIM_BOT) * 0.5, OUT_D * 0.5 + 0.034, 0.020, 0.018, axis="z", sections=6))

    # 3. SHOWCASE LOWER BRASS SILL & PEDESTAL BODY (Y = -2.02 .. 0.00)
    sill_h = Y_BED - Y_SILL_BOT
    brass_parts.append(chamfer_pillar(0.0, (Y_BED + Y_SILL_BOT) * 0.5, 0.0, OUT_W + 0.05, sill_h, OUT_D + 0.05, bevel=0.020))

    # Cream upper fascia + double crimson/cream horizontal pinstripes
    fascia_h = Y_SILL_BOT - Y_SPLIT
    crimson_parts.append(chamfer_pillar(0.0, (Y_SILL_BOT + Y_SPLIT) * 0.5, 0.0, OUT_W - 0.01, fascia_h, OUT_D - 0.01, bevel=0.020))
    crimson_parts.append(box_at(0.0, Y_SPLIT - 0.035, 0.0, OUT_W + 0.004, 0.07, OUT_D + 0.004))
    crimson_parts.append(box_at(0.0, Y_SPLIT - 0.095, 0.0, OUT_W + 0.006, 0.032, OUT_D + 0.006))

    # Lower crimson pedestal body with REAL 3D RECESSED PUSH CAVITY on front-left!
    lower_top = Y_SPLIT - 0.11
    lower_h = lower_top - Y_TRIM_BOT
    lower_cy = (lower_top + Y_TRIM_BOT) * 0.5
    # Back/right solid core (recessed front-left pocket leaves room for real 3D PUSH cavity)
    crimson_parts.append(box_at(0.0, lower_cy, -0.14, OUT_W - 0.01, lower_h, OUT_D - 0.29))
    # Front-right crimson pedestal section (X: -0.18 .. +1.407)
    crimson_parts.append(box_at(0.614, lower_cy, OUT_D * 0.5 - 0.14, 1.588, lower_h, 0.28))

    # Front-left CREAM surround framing a REAL 0.22m deep PUSH cavity (X: -1.407 .. -0.18)
    # 4 framing bars around PUSH opening (opening: X = -1.16 .. -0.32, Y = -1.68 .. -0.94)
    zf = OUT_D * 0.5 - 0.11
    crimson_parts.append(box_at(-1.285, lower_cy, zf, 0.245, lower_h, 0.22))   # left jamb
    crimson_parts.append(box_at(-0.250, lower_cy, zf, 0.140, lower_h, 0.22))   # right jamb
    crimson_parts.append(box_at(-0.740, -0.815, zf, 0.90, 0.25, 0.22))         # top header
    crimson_parts.append(box_at(-0.740, -1.785, zf, 0.90, 0.21, 0.22))         # bottom sill
    # 4-sided raised BRASS bezel frame around PUSH recess
    zb = OUT_D * 0.5 + 0.012
    brass_parts.append(box_at(-0.740, -0.925, zb, 0.94, 0.045, 0.045))       # top bar
    brass_parts.append(box_at(-0.740, -1.695, zb, 0.94, 0.045, 0.045))       # bottom bar
    brass_parts.append(box_at(-1.188, -1.310, zb, 0.045, 0.815, 0.045))      # left bar
    brass_parts.append(box_at(-0.292, -1.310, zb, 0.045, 0.815, 0.045))      # right bar
    # Dark recessed interior box lining the PUSH prize bin
    dark_steel_parts.append(box_at(-0.740, -1.310, OUT_D * 0.5 - 0.22, 0.86, 0.74, 0.03))

    # 3D SCULPTED LOWER-RIGHT SERVICE & COIN DOOR (X: -0.08 .. +1.24, Y: -1.84 .. -0.74)
    dx0, dx1 = -0.08, 1.24
    dy0, dy1 = -1.84, -0.74
    dcx, dcy = (dx0 + dx1) * 0.5, (dy0 + dy1) * 0.5
    dw, dh = dx1 - dx0, dy1 - dy0
    # 4-sided raised brass door perimeter frame
    brass_parts.append(box_at(dcx, dy1, zb, dw + 0.04, 0.042, 0.038))
    brass_parts.append(box_at(dcx, dy0, zb, dw + 0.04, 0.042, 0.038))
    brass_parts.append(box_at(dx0, dcy, zb, 0.042, dh + 0.04, 0.038))
    brass_parts.append(box_at(dx1, dcy, zb, 0.042, dh + 0.04, 0.038))

    # Dual 3D raised brass speaker bezels (torus rings) + dark backing discs
    spk_y = -1.03
    for spk_x in (0.24, 0.92):
        brass_parts.append(ring_at(spk_x, spk_y, OUT_D * 0.5 + 0.018, 0.145, 0.022, axis="z", sections=16))
        dark_steel_parts.append(cyl_at(spk_x, spk_y, OUT_D * 0.5 + 0.008, 0.142, 0.016, axis="z", sections=20))

    # 3D protruding brushed-chrome COIN ACCEPTOR housing + brass collar + crimson 25c reject button
    coin_x, coin_y = 0.58, -1.03
    brass_parts.append(box_at(coin_x, coin_y, OUT_D * 0.5 + 0.016, 0.245, 0.405, 0.032))
    chrome_parts.append(box_at(coin_x, coin_y, OUT_D * 0.5 + 0.028, 0.20, 0.36, 0.05))
    # Dark vertical coin slot + crimson translucent 25c coin reject button + 4 brass corner rivets
    dark_steel_parts.append(box_at(coin_x, coin_y + 0.065, OUT_D * 0.5 + 0.055, 0.028, 0.125, 0.014))
    crimson_parts.append(box_at(coin_x, coin_y - 0.085, OUT_D * 0.5 + 0.058, 0.11, 0.095, 0.028))
    for rx in (-0.082, 0.082):
        for ry in (-0.155, 0.155):
            brass_parts.append(cyl_at(coin_x + rx, coin_y + ry, OUT_D * 0.5 + 0.054, 0.012, 0.012, axis="z", sections=8))

    # 3D recessed COIN RETURN POCKET (lower-left of service door)
    ret_x, ret_y = 0.24, -1.56
    chrome_parts.append(box_at(ret_x, ret_y + 0.115, OUT_D * 0.5 + 0.020, 0.25, 0.036, 0.042))
    chrome_parts.append(box_at(ret_x, ret_y - 0.115, OUT_D * 0.5 + 0.020, 0.25, 0.036, 0.042))
    chrome_parts.append(box_at(ret_x - 0.110, ret_y, OUT_D * 0.5 + 0.020, 0.036, 0.23, 0.042))
    chrome_parts.append(box_at(ret_x + 0.110, ret_y, OUT_D * 0.5 + 0.020, 0.036, 0.23, 0.042))
    dark_steel_parts.append(box_at(ret_x, ret_y, OUT_D * 0.5 + 0.004, 0.19, 0.19, 0.016))

    # 3D brass lock cylinder on right of service door
    brass_parts.append(cyl_at(1.06, -1.36, OUT_D * 0.5 + 0.022, 0.042, 0.036, axis="z", sections=16))
    chrome_parts.append(cyl_at(1.06, -1.36, OUT_D * 0.5 + 0.042, 0.024, 0.012, axis="z", sections=12))

    # Bottom brass kick-plate frame + 4 corner brackets
    trim_h = Y_TRIM_BOT - Y_BASE_BOT
    brass_parts.append(chamfer_pillar(0.0, (Y_BASE_BOT + Y_TRIM_BOT) * 0.5, 0.0, OUT_W + 0.05, trim_h, OUT_D + 0.05, bevel=0.020))
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            brass_parts.append(box_at(sx * (OUT_W * 0.5 + 0.025), Y_BASE_BOT + 0.08, sz * (OUT_D * 0.5 + 0.025), 0.15, 0.18, 0.15))

    # 4. TRUE 28-DEG SLOPED WEDGE CONTROL DECK (Matches Blueprint View 2 Side Profile!)
    deck_w = 1.65
    z_back = OUT_D * 0.5 - 0.02
    z_front = OUT_D * 0.5 + 0.48
    # Exact side-view trapezoid/wedge profile in (Z, Y):
    # back-top=(z_back, -0.06), front-top=(z_front, -0.32), front-bot=(z_front, -0.52), back-bot=(z_back, -0.52)
    wedge_prof = [
        (z_back, -0.52),
        (z_front, -0.52),
        (z_front, -0.31),
        (z_back, -0.05),
    ]
    crimson_parts.append(sloped_wedge_x(0.0, deck_w, wedge_prof))
    # Brass bottom lip & front bumper trim on control deck
    brass_parts.append(box_at(0.0, -0.525, (z_back + z_front) * 0.5 + 0.01, deck_w + 0.03, 0.045, (z_front - z_back) + 0.02))
    # 3D joystick dust-cover collar & 3D brass DROP button bezel seated on the 28-deg sloped face!
    slope_ang = math.atan2(0.26, 0.50)  # ~27.47 deg
    deck_mid_z = (z_back + z_front) * 0.5 + 0.015
    deck_mid_y = (-0.05 + -0.31) * 0.5 + 0.012
    # Dust cover collar (left stick)
    collar = ring_at(-0.425, deck_mid_y + 0.012, deck_mid_z, 0.085, 0.016, axis="y", sections=18)
    collar.apply_transform(trimesh.transformations.rotation_matrix(slope_ang, [1, 0, 0], [-0.425, deck_mid_y, deck_mid_z]))
    dark_steel_parts.append(collar)
    # Brass DROP button bezel (right button)
    bezel = ring_at(0.425, deck_mid_y + 0.012, deck_mid_z, 0.115, 0.018, axis="y", sections=20)
    bezel.apply_transform(trimesh.transformations.rotation_matrix(slope_ang, [1, 0, 0], [0.425, deck_mid_y, deck_mid_z]))
    brass_parts.append(bezel)

    # 5. TRUE 3D REAR PANEL: LOUVERS, BRASS SERVICE HATCH, POWER SWITCH (Blueprint View 3)
    z_rear = -OUT_D * 0.5 - 0.012
    # 5 cols x 6 rows of 3D horizontal ventilation louver slats
    for ci in range(5):
        lx = -0.96 + ci * 0.48
        for ri in range(6):
            ly = 2.28 - ri * 0.14
            slat = box_at(lx, ly, z_rear - 0.012, 0.34, 0.042, 0.036)
            slat.apply_transform(trimesh.transformations.rotation_matrix(math.radians(-20.0), [1, 0, 0], [lx, ly, z_rear]))
            crimson_parts.append(slat)
    # Raised brass-framed rear service hatch
    hx0, hx1, hy0, hy1 = -0.52, 0.68, -1.82, -0.62
    hcx, hcy = (hx0 + hx1) * 0.5, (hy0 + hy1) * 0.5
    brass_parts.append(box_at(hcx, hy1, z_rear - 0.015, (hx1 - hx0) + 0.04, 0.045, 0.04))
    brass_parts.append(box_at(hcx, hy0, z_rear - 0.015, (hx1 - hx0) + 0.04, 0.045, 0.04))
    brass_parts.append(box_at(hx0, hcy, z_rear - 0.015, 0.045, (hy1 - hy0) + 0.04, 0.04))
    brass_parts.append(box_at(hx1, hcy, z_rear - 0.015, 0.045, (hy1 - hy0) + 0.04, 0.04))
    chrome_parts.append(cyl_at(0.54, -1.22, z_rear - 0.025, 0.036, 0.03, axis="z", sections=12))
    # Rear power toggle switch + AC cord socket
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

    # 7. HAND-PAINTED 2D UV ARTWORK PANELS + SOBEL NORMAL MAPS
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
        cons_albedo = Image.open(cons_path).convert("RGBA")
        # Extract warm glowing LED digits in center window for subtle emissive glow
        arr = np.asarray(cons_albedo, dtype=np.float32)
        h_c, w_c = arr.shape[:2]
        em = np.zeros_like(arr[:, :, :3])
        x0, x1 = int(w_c * 0.40), int(w_c * 0.60)
        y0, y1 = int(h_c * 0.26), int(h_c * 0.72)
        sub = arr[y0:y1, x0:x1, :3]
        bright = (sub[:, :, 0] > 180) & (sub[:, :, 1] > 110)
        em[y0:y1, x0:x1][bright] = sub[bright]
        cons_emissive = Image.fromarray(np.clip(em, 0, 255).astype(np.uint8), mode="RGB")
    else:
        cons_albedo, cons_emissive = make_console_plate_textures()
    rear_decal_img = make_rear_decals_texture()

    q_marq = uv_quad((0.0, marq_cy, OUT_D * 0.5 + 0.008), (OUT_W - 0.12, marq_h - 0.06), "+z")
    q_marq.visual = trimesh.visual.TextureVisuals(
        uv=q_marq.visual.uv,
        material=pbr_tex_mat("MarqueeFrontMat", marq_img, 0.06, 0.22, emissive_img=marq_img, emissive_factor=[0.36, 0.25, 0.14]),
    )

    back_em = make_gold_emissive_mask(back_img)
    q_back = uv_quad((0.0, Y_GLASS_TOP * 0.5, -IN_D * 0.5 + 0.012), (IN_W + 0.04, Y_GLASS_TOP - 0.04), "+z")
    q_back.visual = trimesh.visual.TextureVisuals(
        uv=q_back.visual.uv,
        material=pbr_tex_mat("BackwallMat", back_img, 0.16, 0.36, emissive_img=back_em, emissive_factor=[0.26, 0.20, 0.09], normal_img=make_sobel_normal(back_img, 2.2)),
    )

    # Recessed embossed PUSH flap seated 0.06m INSIDE the 3D brass frame!
    q_push = uv_quad((-0.740, -1.310, OUT_D * 0.5 - 0.06), (0.86, 0.74), "+z")
    q_push.visual = trimesh.visual.TextureVisuals(
        uv=q_push.visual.uv,
        material=pbr_tex_mat("PushFlapMat", push_img, 0.34, 0.28, normal_img=make_sobel_normal(push_img, 2.4)),
    )

    # Dual perforated speaker grille discs inside the 3D brass torus bezels
    spk_mat = pbr_tex_mat("SpeakerGrilleMat", spk_img, 0.45, 0.55)
    q_spk_l = uv_quad((0.24, spk_y, OUT_D * 0.5 + 0.019), (0.265, 0.265), "+z")
    q_spk_r = uv_quad((0.92, spk_y, OUT_D * 0.5 + 0.019), (0.265, 0.265), "+z")
    q_spk = trimesh.util.concatenate([q_spk_l, q_spk_r])
    q_spk.visual = trimesh.visual.TextureVisuals(uv=np.vstack([q_spk_l.visual.uv, q_spk_r.visual.uv]), material=spk_mat)

    # Sloped brushed-steel control deck faceplate seated flush on the 27.5-deg wedge!
    face_len = math.hypot(0.50, 0.26) - 0.04
    q_console = uv_quad((0.0, deck_mid_y + 0.008, deck_mid_z), (deck_w - 0.10, face_len), "+y", tilt_x_rad=slope_ang)
    q_console.visual = trimesh.visual.TextureVisuals(
        uv=q_console.visual.uv,
        material=pbr_tex_mat("ConsolePlateMat", cons_albedo, 0.48, 0.32, emissive_img=cons_emissive, emissive_factor=[1.2, 0.95, 0.75], normal_img=make_sobel_normal(cons_albedo, 2.2)),
    )

    # Rear warning/spec decal plate
    q_rear_decal = uv_quad((0.0, 1.45, z_rear - 0.006), (0.52, 0.36), "-z")
    q_rear_decal.visual = trimesh.visual.TextureVisuals(
        uv=q_rear_decal.visual.uv,
        material=pbr_tex_mat("RearDecalMat", rear_decal_img, 0.10, 0.42),
    )

    # 8. MERGE BY MATERIAL (12 draw calls total for entire 3D sculpted cabinet!)
    _crim_tex = Image.open(os.path.join(os.path.dirname(__file__), "textures", "d1_crimson_enamel.png")).convert("RGBA")
    _crim_mesh = trimesh.util.concatenate(crimson_parts)
    _cv = _crim_mesh.vertices[_crim_mesh.faces].reshape(-1, 3)
    _cf = np.arange(len(_cv), dtype=np.int64).reshape(-1, 3)
    _cn = np.abs(np.repeat(_crim_mesh.face_normals, 3, axis=0))
    _cuv = np.zeros((len(_cv), 2), dtype=np.float64)
    _mx = (_cn[:, 0] >= _cn[:, 1]) & (_cn[:, 0] >= _cn[:, 2])
    _my = (_cn[:, 1] > _cn[:, 0]) & (_cn[:, 1] >= _cn[:, 2])
    _mz = ~(_mx | _my)
    _cuv[_mx, 0] = _cv[_mx, 2] * 0.45; _cuv[_mx, 1] = _cv[_mx, 1] * 0.45
    _cuv[_my, 0] = _cv[_my, 0] * 0.45; _cuv[_my, 1] = _cv[_my, 2] * 0.45
    _cuv[_mz, 0] = _cv[_mz, 0] * 0.45; _cuv[_mz, 1] = _cv[_mz, 1] * 0.45
    m_crimson = trimesh.Trimesh(vertices=_cv, faces=_cf, process=False)
    m_crimson.visual = trimesh.visual.TextureVisuals(uv=_cuv, material=pbr_tex_mat("CrimsonEnamel", _crim_tex, 0.10, 0.28))
    _cream_tex = Image.open(os.path.join(_tex_dir, "d1_cream_enamel_tile.png")).convert("RGB")
    _brass_tex = Image.open(os.path.join(_tex_dir, "d1_brushed_brass_tile.png")).convert("RGB")
    _chrome_tex = Image.open(os.path.join(_tex_dir, "d1_brushed_chrome_tile.png")).convert("RGB")
    _dark_tex = Image.open(os.path.join(_tex_dir, "d1_dark_forged_metal_tile.png")).convert("RGB")

    
    _brass_lum = make_luminous_brass_tex(_brass_tex)
    m_brass = concat_with_mat(brass_parts, pbr_tex_mat("BrushedBrass", _brass_lum, 0.64, 0.24, emissive_img=_brass_lum, emissive_factor=[0.075, 0.052, 0.015], normal_img=make_sobel_normal(_brass_tex, 1.8, max_w=256)), tile_m=0.8)
    m_chrome = concat_with_mat(chrome_parts, pbr_tex_mat("BrushedChrome", _chrome_tex, 0.88, 0.22, normal_img=make_sobel_normal(_chrome_tex, 1.5, max_w=256)), tile_m=0.6)
    m_steel = concat_with_mat(dark_steel_parts, pbr_tex_mat("DarkSteel", _dark_tex, 0.68, 0.40, normal_img=make_sobel_normal(_dark_tex, 2.0, max_w=256)), tile_m=0.8)
    m_rubber = concat_with_mat(rubber_parts, pbr_tex_mat("CasterRubber", _dark_tex, 0.04, 0.85, normal_img=make_sobel_normal(_dark_tex, 1.6, max_w=256)), tile_m=0.4)

    scene = trimesh.Scene()
    for node_name, geom in [
        ("CabinetCrimsonBody", m_crimson),
        
        ("CabinetBrassTrim", m_brass),
        ("CabinetChromeHardware", m_chrome),
        ("CabinetDarkSteel", m_steel),
        ("CabinetCasters", m_rubber),
        ("MarqueeFrontFace", q_marq),
        ("BackwallStripes", q_back),
        ("PushPrizeFlap", q_push),
        ("SpeakerGrilles", q_spk),
        ("ControlDeckFaceplate", q_console),
        ("RearDecalPlate", q_rear_decal),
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
    scene = trimesh.Scene()
    scene.add_geometry(combined, node_name="CurvedChromeProng")
    scene.export(OUT_PRONG_GLB)
    print(f"BUILT {OUT_PRONG_GLB}: {len(combined.faces)} tris")


if __name__ == "__main__":
    build_cabinet()
    build_trolley_glb()
    build_curved_prong_glb()
