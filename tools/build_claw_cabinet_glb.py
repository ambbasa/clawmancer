#!/usr/bin/env python3
"""
Build the exact millimeter-accurate CLAWMANCER arcade cabinet GLB
from the 4-view orthographic blueprint (950 x 900 x 1920 mm),
scaled to ClawStage.gd's proven Jolt physics space (BIN_W=2.45, BIN_D=2.20, BIN_H=3.35, Y=0 at prize bed).

Outputs:
  godot/assets/stage_modular/claw_cabinet_blueprint.glb
"""
import math
import os
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFont

OUT_DIR = "/working_dir/c_2b94d5cf110b86e6/clawmancer/godot/assets/stage_modular"
OUT_GLB = os.path.join(OUT_DIR, "claw_cabinet_blueprint.glb")

# Exact ClawStage.gd coordinate anchor:
# Y = 0.00 is the showcase prize bed floor.
# Inner glass opening: W = 2.45, D = 2.20, H = 3.35 (Y: 0.00 -> 3.35)
# Blueprint ratios (950 W x 900 D x 1920 H mm; scale ~2.973 from 824 mm inner glass -> 2.45):
OUT_W = 2.825       # X: -1.4125 .. +1.4125
OUT_D = 2.675       # Z: -1.3375 .. +1.3375
IN_W = 2.450        # X: -1.225  .. +1.225
IN_D = 2.200        # Z: -1.100  .. +1.100
PILLAR_W = (OUT_W - IN_W) * 0.5   # 0.1875
PILLAR_D = (OUT_D - IN_D) * 0.5   # 0.2375

Y_FLOOR = -2.280    # Ground floor (casters touch here)
Y_BASE_BOT = -2.020 # Bottom of cabinet body (brass kick trim)
Y_TRIM_BOT = -1.890 # Top of bottom brass trim
Y_SPLIT = -0.580    # Crimson lower body meets cream upper fascia
Y_SILL_BOT = -0.110 # Bottom of showcase brass sill
Y_BED = 0.000       # Showcase floor
Y_GLASS_TOP = 3.350 # Top of glass showcase
Y_MARQUEE_TOP = 3.900
Y_CROWN_TOP = 4.030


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
    img = Image.new("RGBA", (W, H), (154, 34, 30, 255))
    d = ImageDraw.Draw(img)
    # Subtle warm radial center glow
    for i in range(40):
        t = i / 40.0
        pad_x = int(t * 220)
        pad_y = int(t * 48)
        col = (int(154 + 38 * t), int(34 + 18 * t), int(30 + 10 * t), 255)
        d.rectangle([pad_x, pad_y, W - pad_x, H - pad_y], fill=col)
    # Ornate gold double frame
    gold = (224, 184, 96, 255)
    dark_red = (108, 22, 20, 255)
    d.rectangle([14, 14, W - 14, H - 14], outline=gold, width=6)
    d.rectangle([28, 28, W - 28, H - 28], outline=dark_red, width=4)
    # 4 corner stars + side stars
    for sx, sy in [(62, 128), (W - 62, 128)]:
        draw_4pt_star(d, sx, sy, 26, 9, (246, 222, 148, 255))
    for sx, sy in [(44, 44), (W - 44, 44), (44, H - 44), (W - 44, H - 44)]:
        d.ellipse([sx - 7, sy - 7, sx + 7, sy + 7], fill=gold)
    # Bold CLAWMANCER text with dark drop shadow
    font = load_font(112, bold=True)
    text = "CLAWMANCER"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (W - tw) // 2 - bbox[0]
    ty = (H - th) // 2 - bbox[1] - 4
    d.text((tx + 5, ty + 6), text, font=font, fill=(72, 14, 12, 255))
    d.text((tx, ty), text, font=font, fill=(255, 240, 196, 255))
    return img


def make_backwall_texture() -> Image.Image:
    W, H = 1024, 1024
    img = Image.new("RGBA", (W, H), (35, 48, 77, 255))
    d = ImageDraw.Draw(img)
    # Exact blueprint vertical vintage stripes: dark navy + crimson + fine gold pinstripes
    stripe_spec = [
        (0, 96, (35, 48, 77, 255)),
        (96, 152, (152, 42, 38, 255)),
        (152, 248, (35, 48, 77, 255)),
        (248, 304, (152, 42, 38, 255)),
        (304, 720, (32, 45, 74, 255)),
        (720, 776, (152, 42, 38, 255)),
        (776, 872, (35, 48, 77, 255)),
        (872, 928, (152, 42, 38, 255)),
        (928, 1024, (35, 48, 77, 255)),
    ]
    for x0, x1, col in stripe_spec:
        d.rectangle([x0, 0, x1, H], fill=col)
    gold_line = (212, 168, 86, 255)
    for x in [96, 152, 248, 304, 720, 776, 872, 928]:
        d.rectangle([x - 4, 0, x + 4, H], fill=gold_line)
    # Scattered subtle 4-point vintage gold stars
    stars = [
        (512, 180, 26), (390, 280, 18), (635, 250, 20), (455, 440, 16),
        (580, 490, 22), (370, 620, 15), (650, 660, 18), (200, 320, 16),
        (824, 360, 18), (200, 640, 14), (824, 620, 16), (512, 740, 18),
    ]
    for sx, sy, sr in stars:
        draw_4pt_star(d, sx, sy, sr, sr * 0.34, (226, 192, 112, 235))
    # Subtle warm spotlight gradient from top
    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for y in range(0, H, 8):
        alpha = int(max(0, 58 * (1.0 - y / (H * 0.65))))
        if alpha > 0:
            od.rectangle([0, y, W, y + 8], fill=(255, 230, 175, alpha))
    img = Image.alpha_composite(img, overlay)
    return img


def make_push_flap_texture() -> Image.Image:
    W, H = 512, 512
    img = Image.new("RGBA", (W, H), (44, 46, 52, 255))
    d = ImageDraw.Draw(img)
    # Subtle vertical smoked glass reflection
    for y in range(0, H, 4):
        t = y / float(H)
        v = int(56 - 20 * t)
        d.rectangle([0, y, W, y + 4], fill=(v, v + 2, v + 5, 255))
    # Inner bevel border
    d.rounded_rectangle([18, 18, W - 18, H - 18], radius=24, outline=(196, 158, 84, 255), width=10)
    d.rounded_rectangle([34, 34, W - 34, H - 34], radius=16, outline=(85, 88, 96, 255), width=4)
    # Embossed "PUSH" text
    font = load_font(104, bold=True)
    text = "PUSH"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (W - tw) // 2 - bbox[0]
    ty = (H - th) // 2 - bbox[1]
    d.text((tx + 3, ty + 3), text, font=font, fill=(22, 24, 28, 255))
    d.text((tx, ty), text, font=font, fill=(168, 172, 178, 255))
    return img


def make_service_door_texture() -> Image.Image:
    W, H = 512, 512
    img = Image.new("RGBA", (W, H), (146, 36, 32, 255))
    d = ImageDraw.Draw(img)
    # Brass perimeter frame + dark shadow recess
    d.rectangle([10, 10, W - 10, H - 10], outline=(198, 158, 82, 255), width=12)
    d.rectangle([22, 22, W - 22, H - 22], outline=(92, 20, 18, 255), width=6)

    # Dual circular speaker grilles (left & right upper)
    for cx in [122, 390]:
        cy = 148
        r = 66
        d.ellipse([cx - r - 8, cy - r - 8, cx + r + 8, cy + r + 8], fill=(198, 158, 82, 255))
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(38, 32, 28, 255))
        # Perforated mesh dots
        for gx in range(cx - r + 12, cx + r - 8, 12):
            for gy in range(cy - r + 12, cy + r - 8, 12):
                if (gx - cx) ** 2 + (gy - cy) ** 2 <= (r - 8) ** 2:
                    d.ellipse([gx - 3, gy - 3, gx + 3, gy + 3], fill=(95, 78, 56, 255))

    # Center brushed-steel coin acceptor plate
    d.rounded_rectangle([216, 72, 296, 244], radius=8, fill=(184, 188, 194, 255), outline=(92, 96, 102, 255), width=4)
    # Coin slot
    d.rectangle([250, 96, 262, 162], fill=(28, 30, 34, 255))
    # 25c coin reject button
    d.rectangle([234, 182, 278, 222], fill=(138, 142, 148, 255), outline=(66, 70, 76, 255), width=3)
    f_small = load_font(18, bold=True)
    d.text((238, 190), "25c", font=f_small, fill=(40, 42, 46, 255))

    # Bottom-left coin return pocket
    d.rounded_rectangle([70, 328, 174, 434], radius=10, fill=(188, 190, 196, 255), outline=(96, 100, 106, 255), width=4)
    d.rounded_rectangle([88, 346, 156, 416], radius=6, fill=(26, 28, 32, 255))

    # Right side brass lock cylinder
    d.ellipse([416, 278, 456, 318], fill=(208, 170, 92, 255), outline=(98, 74, 34, 255), width=3)
    d.ellipse([426, 288, 446, 308], fill=(162, 166, 172, 255))
    d.rectangle([433, 292, 439, 305], fill=(32, 34, 38, 255))
    return img


def make_console_plate_texture() -> Image.Image:
    W, H = 512, 256
    img = Image.new("RGBA", (W, H), (188, 192, 198, 255))
    d = ImageDraw.Draw(img)
    # Subtle brushed steel horizontal lines
    for y in range(0, H, 3):
        v = 186 + (y % 9) - 4
        d.line([(0, y), (W, y)], fill=(v, v + 2, v + 5, 255))
    d.rounded_rectangle([10, 10, W - 10, H - 10], radius=18, outline=(112, 116, 124, 255), width=6)
    # Corner screws
    for sx, sy in [(32, 32), (W - 32, 32), (32, H - 32), (W - 32, H - 32)]:
        d.ellipse([sx - 8, sy - 8, sx + 8, sy + 8], fill=(120, 124, 130, 255), outline=(66, 70, 76, 255), width=2)
    # Left joystick base ring + 4 directional arrows
    jx, jy = 112, 128
    d.ellipse([jx - 44, jy - 44, jx + 44, jy + 44], fill=(52, 56, 62, 255), outline=(220, 224, 230, 255), width=3)
    d.polygon([(jx, jy - 68), (jx - 11, jy - 52), (jx + 11, jy - 52)], fill=(154, 36, 32, 255))
    d.polygon([(jx, jy + 68), (jx - 11, jy + 52), (jx + 11, jy + 52)], fill=(154, 36, 32, 255))
    d.polygon([(jx - 68, jy), (jx - 52, jy - 11), (jx - 52, jy + 11)], fill=(154, 36, 32, 255))
    d.polygon([(jx + 68, jy), (jx + 52, jy - 11), (jx + 52, jy + 11)], fill=(154, 36, 32, 255))
    # Center glowing 7-segment LED display "01 / 1 CREDIT"
    d.rounded_rectangle([206, 74, 306, 174], radius=8, fill=(24, 18, 20, 255), outline=(92, 96, 104, 255), width=4)
    f_led = load_font(48, bold=True)
    d.text((224, 82), "01", font=f_led, fill=(255, 76, 64, 255))
    f_sub = load_font(14, bold=True)
    d.text((220, 144), "1 CREDIT", font=f_sub, fill=(235, 196, 142, 255))
    # Right DROP button bezel ring
    bx, by = 400, 128
    d.ellipse([bx - 52, by - 52, bx + 52, by + 52], fill=(64, 52, 34, 255), outline=(218, 178, 86, 255), width=4)
    return img


def make_rear_panel_texture() -> Image.Image:
    W, H = 512, 1024
    img = Image.new("RGBA", (W, H), (150, 36, 32, 255))
    d = ImageDraw.Draw(img)
    # Spec plate at top-left
    d.rounded_rectangle([44, 48, 176, 134], radius=6, fill=(192, 196, 202, 255), outline=(88, 92, 98, 255), width=4)
    f_tiny = load_font(14, bold=True)
    d.text((58, 58), "SPECIFICATIONS", font=f_tiny, fill=(38, 40, 44, 255))
    for ly in [82, 94, 106, 118]:
        d.line([(58, ly), (158, ly)], fill=(96, 100, 106, 255), width=3)
    # Upper ventilation louver rows (5 columns x 6 slits)
    for col in range(5):
        cx = 64 + col * 82
        for row in range(6):
            ry = 200 + row * 28
            d.rounded_rectangle([cx, ry, cx + 64, ry + 12], radius=5, fill=(76, 16, 14, 255), outline=(188, 66, 58, 255), width=2)
    # Yellow warning decal
    d.rounded_rectangle([204, 404, 312, 470], radius=6, fill=(224, 220, 208, 255), outline=(72, 74, 78, 255), width=3)
    d.polygon([(232, 418), (214, 456), (250, 456)], fill=(238, 186, 44, 255), outline=(36, 36, 36, 255))
    d.text((258, 420), "WARN", font=f_tiny, fill=(156, 32, 28, 255))
    # Cream band + pinstripes around lower-mid back
    d.rectangle([0, 620, W, 724], fill=(236, 224, 198, 255))
    d.rectangle([0, 724, W, 738], fill=(150, 36, 32, 255))
    d.rectangle([0, 742, W, 750], fill=(236, 224, 198, 255))
    # Brass-trimmed rear service hatch
    d.rectangle([156, 688, 380, 964], fill=(142, 34, 30, 255), outline=(198, 158, 82, 255), width=12)
    d.ellipse([340, 804, 362, 826], fill=(196, 198, 204, 255), outline=(88, 90, 96, 255), width=3)
    # Power switch & AC inlet bottom-left
    d.rectangle([68, 846, 108, 898], fill=(32, 34, 38, 255), outline=(92, 96, 102, 255), width=3)
    d.ellipse([66, 916, 114, 964], fill=(32, 34, 38, 255), outline=(92, 96, 102, 255), width=3)
    return img


def box_at(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float) -> trimesh.Trimesh:
    m = trimesh.creation.box(extents=[sx, sy, sz])
    m.apply_translation([cx, cy, cz])
    return m


def cyl_at(cx: float, cy: float, cz: float, r: float, h: float, axis: str = "y", sections: int = 16) -> trimesh.Trimesh:
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sections)
    # trimesh cylinder defaults along Z axis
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
    elif normal_axis == "+x":
        verts = np.array([[0, -hh, hw], [0, -hh, -hw], [0, hh, -hw], [0, hh, hw]], dtype=float)
    elif normal_axis == "-x":
        verts = np.array([[0, -hh, -hw], [0, -hh, hw], [0, hh, hw], [0, hh, -hw]], dtype=float)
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


def pbr_color_mat(name: str, rgba: tuple, metallic: float, roughness: float, emissive=None):
    mat = trimesh.visual.material.PBRMaterial(
        name=name,
        baseColorFactor=rgba,
        metallicFactor=metallic,
        roughnessFactor=roughness,
    )
    if emissive is not None:
        mat.emissiveFactor = emissive
    return mat


def pbr_tex_mat(name: str, img: Image.Image, metallic: float, roughness: float, emissive_img: Image.Image = None):
    mat = trimesh.visual.material.PBRMaterial(
        name=name,
        baseColorTexture=img,
        metallicFactor=metallic,
        roughnessFactor=roughness,
    )
    if emissive_img is not None:
        mat.emissiveTexture = emissive_img
        mat.emissiveFactor = [0.32, 0.24, 0.16]
    return mat


def concat_with_mat(meshes: list, mat) -> trimesh.Trimesh:
    combined = trimesh.util.concatenate(meshes)
    combined.visual = trimesh.visual.TextureVisuals(material=mat)
    return combined


def build_cabinet():
    crimson_parts = []
    cream_parts = []
    brass_parts = []
    dark_steel_parts = []
    rubber_parts = []

    # =========================================================
    # 1. FOUR CORNER VERTICAL PILLARS (Y = -0.11 .. 3.35)
    # =========================================================
    pillar_h = Y_GLASS_TOP - Y_SILL_BOT
    pillar_cy = (Y_GLASS_TOP + Y_SILL_BOT) * 0.5
    px = OUT_W * 0.5 - PILLAR_W * 0.5
    pz = OUT_D * 0.5 - PILLAR_D * 0.5
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            crimson_parts.append(box_at(sx * px, pillar_cy, sz * pz, PILLAR_W, pillar_h, PILLAR_D))
            # Subtle brass vertical inner corner trim along each pillar
            brass_parts.append(box_at(
                sx * (OUT_W * 0.5 + 0.008), pillar_cy, sz * (OUT_D * 0.5 + 0.008),
                0.036, pillar_h, 0.036
            ))
    # Right-front glass door brass lock cylinder
    brass_parts.append(box_at(px, 1.48, OUT_D * 0.5 + 0.018, 0.075, 0.14, 0.035))
    dark_steel_parts.append(cyl_at(px, 1.48, OUT_D * 0.5 + 0.036, 0.022, 0.02, axis="z", sections=12))

    # =========================================================
    # 2. UPPER MARQUEE CROWN (Y = 3.35 .. 4.03)
    # =========================================================
    marq_h = Y_MARQUEE_TOP - Y_GLASS_TOP
    marq_cy = (Y_MARQUEE_TOP + Y_GLASS_TOP) * 0.5
    crimson_parts.append(box_at(0.0, marq_cy, 0.0, OUT_W, marq_h, OUT_D))

    # Top brass cap molding + bottom marquee brass divider bar
    cap_h = Y_CROWN_TOP - Y_MARQUEE_TOP
    cap_cy = (Y_CROWN_TOP + Y_MARQUEE_TOP) * 0.5
    brass_parts.append(box_at(0.0, cap_cy, 0.0, OUT_W + 0.06, cap_h, OUT_D + 0.06))
    # Crimson roof insert panel on top of marquee
    crimson_parts.append(box_at(0.0, Y_CROWN_TOP + 0.004, 0.0, OUT_W - 0.18, 0.012, OUT_D - 0.18))
    # Divider brass band below marquee
    brass_parts.append(box_at(0.0, Y_GLASS_TOP + 0.01, 0.0, OUT_W + 0.05, 0.095, OUT_D + 0.05))

    # 4 upper corner brass brackets + rivets
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            brass_parts.append(box_at(sx * (OUT_W * 0.5 + 0.025), Y_CROWN_TOP - 0.07, sz * (OUT_D * 0.5 + 0.025), 0.14, 0.16, 0.14))
            brass_parts.append(box_at(sx * (OUT_W * 0.5 + 0.025), Y_GLASS_TOP + 0.02, sz * (OUT_D * 0.5 + 0.025), 0.14, 0.13, 0.14))
    # Front/side decorative brass rivets along top & mid bars
    for rx in np.linspace(-1.22, 1.22, 7):
        brass_parts.append(sphere_at(rx, Y_CROWN_TOP - 0.065, OUT_D * 0.5 + 0.036, 0.018, subs=1))
        brass_parts.append(sphere_at(rx, Y_GLASS_TOP + 0.01, OUT_D * 0.5 + 0.032, 0.016, subs=1))
        brass_parts.append(sphere_at(rx, Y_SILL_BOT + 0.055, OUT_D * 0.5 + 0.032, 0.016, subs=1))
        brass_parts.append(sphere_at(rx, (Y_BASE_BOT + Y_TRIM_BOT) * 0.5, OUT_D * 0.5 + 0.034, 0.018, subs=1))

    # =========================================================
    # 3. SHOWCASE LOWER BRASS SILL & PEDESTAL BODY (Y = -2.02 .. 0.00)
    # =========================================================
    sill_h = Y_BED - Y_SILL_BOT
    brass_parts.append(box_at(0.0, (Y_BED + Y_SILL_BOT) * 0.5, 0.0, OUT_W + 0.05, sill_h, OUT_D + 0.05))

    # Cream upper pedestal fascia (Y = -0.58 .. -0.11)
    fascia_h = Y_SILL_BOT - Y_SPLIT
    cream_parts.append(box_at(0.0, (Y_SILL_BOT + Y_SPLIT) * 0.5, 0.0, OUT_W - 0.01, fascia_h, OUT_D - 0.01))
    # Double crimson/cream horizontal pinstripes right under the fascia
    crimson_parts.append(box_at(0.0, Y_SPLIT - 0.035, 0.0, OUT_W + 0.004, 0.07, OUT_D + 0.004))
    cream_parts.append(box_at(0.0, Y_SPLIT - 0.095, 0.0, OUT_W + 0.006, 0.032, OUT_D + 0.006))

    # Lower crimson pedestal body (Y = -1.89 .. -0.68)
    lower_h = (Y_SPLIT - 0.11) - Y_TRIM_BOT
    lower_cy = ((Y_SPLIT - 0.11) + Y_TRIM_BOT) * 0.5
    crimson_parts.append(box_at(0.0, lower_cy, 0.0, OUT_W - 0.01, lower_h, OUT_D - 0.01))

    # Lower-left cream surround frame around PUSH prize door (exact blueprint detail!)
    cream_parts.append(box_at(-0.74, -1.31, OUT_D * 0.5 + 0.006, 1.12, 1.14, 0.02))
    # Brass border trim around PUSH door
    brass_parts.append(box_at(-0.74, -1.31, OUT_D * 0.5 + 0.014, 0.98, 0.86, 0.025))

    # Bottom brass kick-plate frame + 4 corner brackets (Y = -2.02 .. -1.89)
    trim_h = Y_TRIM_BOT - Y_BASE_BOT
    brass_parts.append(box_at(0.0, (Y_BASE_BOT + Y_TRIM_BOT) * 0.5, 0.0, OUT_W + 0.05, trim_h, OUT_D + 0.05))
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            brass_parts.append(box_at(sx * (OUT_W * 0.5 + 0.025), Y_BASE_BOT + 0.08, sz * (OUT_D * 0.5 + 0.025), 0.15, 0.18, 0.15))

    # =========================================================
    # 4. PROTRUDING FRONT CONTROL DECK (W=1.65, D=0.48, H=0.48)
    # =========================================================
    deck_w = 1.65
    deck_d = 0.48
    deck_z = OUT_D * 0.5 + deck_d * 0.5 - 0.02
    # Main crimson deck box (slightly below showcase sill)
    crimson_parts.append(box_at(0.0, -0.36, deck_z, deck_w, 0.34, deck_d))
    # Brass lower lip trim on front of control deck
    brass_parts.append(box_at(0.0, -0.52, deck_z + 0.01, deck_w + 0.03, 0.045, deck_d + 0.02))
    # Slight sloped top bezel housing
    crimson_parts.append(box_at(0.0, -0.17, OUT_D * 0.5 + 0.12, deck_w - 0.04, 0.12, 0.24))

    # =========================================================
    # 5. BOTTOM 4 CASTER WHEELS & 4 LEVELING FEET (Y = -2.28 .. -2.02)
    # =========================================================
    wheel_r = 0.085
    wheel_cy = Y_FLOOR + wheel_r
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            wx = sx * 0.96
            wz = sz * 0.90
            # Swivel fork bracket
            dark_steel_parts.append(box_at(wx, Y_BASE_BOT - 0.05, wz, 0.11, 0.10, 0.11))
            # Rubber wheel
            rubber_parts.append(cyl_at(wx, wheel_cy, wz, wheel_r, 0.065, axis="x", sections=16))
            # Hub cap
            dark_steel_parts.append(cyl_at(wx, wheel_cy, wz, 0.035, 0.078, axis="x", sections=12))
            # Outer corner leveling foot
            fx = sx * 1.24
            fz = sz * 1.16
            dark_steel_parts.append(cyl_at(fx, (Y_FLOOR + Y_BASE_BOT) * 0.5, fz, 0.022, Y_BASE_BOT - Y_FLOOR, axis="y", sections=10))
            rubber_parts.append(cyl_at(fx, Y_FLOOR + 0.022, fz, 0.058, 0.044, axis="y", sections=14))

    # =========================================================
    # 6. TEXTURED ARTWORK PANELS (Marquee, Backwall, PUSH, Service Door, Console, Rear)
    # =========================================================
    marq_img = make_marquee_texture()
    back_img = make_backwall_texture()
    push_img = make_push_flap_texture()
    door_img = make_service_door_texture()
    cons_img = make_console_plate_texture()
    rear_img = make_rear_panel_texture()

    # Front marquee graphic + glowing emissive
    q_marq_front = uv_quad((0.0, marq_cy, OUT_D * 0.5 + 0.008), (OUT_W - 0.12, marq_h - 0.06), "+z")
    q_marq_front.visual = trimesh.visual.TextureVisuals(
        uv=q_marq_front.visual.uv,
        material=pbr_tex_mat("MarqueeFrontMat", marq_img, 0.05, 0.25, emissive_img=marq_img),
    )

    # Interior retro striped star backwall (visible from front inside showcase)
    q_backwall = uv_quad((0.0, Y_GLASS_TOP * 0.5, -IN_D * 0.5 + 0.012), (IN_W + 0.04, Y_GLASS_TOP - 0.04), "+z")
    q_backwall.visual = trimesh.visual.TextureVisuals(
        uv=q_backwall.visual.uv,
        material=pbr_tex_mat("BackwallMat", back_img, 0.04, 0.58),
    )

    # Lower-left PUSH prize flap
    q_push = uv_quad((-0.74, -1.31, OUT_D * 0.5 + 0.032), (0.90, 0.78), "+z")
    q_push.visual = trimesh.visual.TextureVisuals(
        uv=q_push.visual.uv,
        material=pbr_tex_mat("PushFlapMat", push_img, 0.15, 0.22),
    )

    # Lower-right service & coin door
    q_door = uv_quad((0.58, -1.29, OUT_D * 0.5 + 0.018), (1.36, 1.18), "+z")
    q_door.visual = trimesh.visual.TextureVisuals(
        uv=q_door.visual.uv,
        material=pbr_tex_mat("ServiceDoorMat", door_img, 0.22, 0.36),
    )

    # Control deck brushed steel faceplate (tilted slightly toward player, 18 deg)
    q_console = uv_quad((0.0, -0.165, OUT_D * 0.5 + 0.265), (deck_w - 0.12, 0.44), "+y", tilt_x_rad=math.radians(28.0))
    q_console.visual = trimesh.visual.TextureVisuals(
        uv=q_console.visual.uv,
        material=pbr_tex_mat("ConsolePlateMat", cons_img, 0.55, 0.34),
    )

    # Rear service panel & louvers (Blueprint View 3)
    q_rear = uv_quad((0.0, (Y_TRIM_BOT + Y_GLASS_TOP) * 0.5, -OUT_D * 0.5 - 0.008), (OUT_W - 0.10, Y_GLASS_TOP - Y_TRIM_BOT - 0.08), "-z")
    q_rear.visual = trimesh.visual.TextureVisuals(
        uv=q_rear.visual.uv,
        material=pbr_tex_mat("RearPanelMat", rear_img, 0.12, 0.42),
    )

    # =========================================================
    # 7. MERGE BY MATERIAL -> ULTRA-LOW DRAW CALLS (~11 DRAW CALLS TOTAL!)
    # =========================================================
    def lin(r, g, b, a=1.0):
        return [r ** 2.2, g ** 2.2, b ** 2.2, a]

    m_crimson = concat_with_mat(crimson_parts, pbr_color_mat("CrimsonEnamel", lin(0.64, 0.15, 0.13), 0.10, 0.28))
    m_cream = concat_with_mat(cream_parts, pbr_color_mat("CreamEnamel", lin(0.92, 0.86, 0.74), 0.02, 0.38))
    m_brass = concat_with_mat(brass_parts, pbr_color_mat("BrushedBrass", lin(0.80, 0.63, 0.28), 0.82, 0.32))
    m_steel = concat_with_mat(dark_steel_parts, pbr_color_mat("DarkSteel", lin(0.20, 0.21, 0.24), 0.72, 0.38))
    m_rubber = concat_with_mat(rubber_parts, pbr_color_mat("CasterRubber", lin(0.12, 0.12, 0.13), 0.02, 0.82))

    scene = trimesh.Scene()
    scene.add_geometry(m_crimson, node_name="CabinetCrimsonBody")
    scene.add_geometry(m_cream, node_name="CabinetCreamFascia")
    scene.add_geometry(m_brass, node_name="CabinetBrassTrim")
    scene.add_geometry(m_steel, node_name="CabinetSteelHardware")
    scene.add_geometry(m_rubber, node_name="CabinetCasters")
    scene.add_geometry(q_marq_front, node_name="MarqueeFrontFace")
    scene.add_geometry(q_backwall, node_name="BackwallStripes")
    scene.add_geometry(q_push, node_name="PushPrizeFlap")
    scene.add_geometry(q_door, node_name="ServiceCoinDoor")
    scene.add_geometry(q_console, node_name="ControlDeckFaceplate")
    scene.add_geometry(q_rear, node_name="RearServicePanel")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    total_tris = sum(len(g.faces) for g in scene.geometry.values())
    size_kb = os.path.getsize(OUT_GLB) / 1024.0
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} meshes (draw calls), {total_tris} tris, {size_kb:.1f} KiB")


if __name__ == "__main__":
    build_cabinet()
