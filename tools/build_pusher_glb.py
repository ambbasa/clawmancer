#!/usr/bin/env python3
"""
Build the D1 Fantasy Guild 2-Tier Coin Pusher Cabinet GLB
(godot/assets/stage_modular/pusher_cabinet_blueprint.glb) matching our locked
real-world arcade coin pusher blueprint (watermarked_img_2428781826088493606.png):
  - Floor contact: Y = -2.28 (matching PusherStage world Y = +0.07 -> floor -2.21)
  - Interior playfield width: X in [-1.10, +1.10], ZERO raised side coin shelves
  - Inner vertical backwall at Z = -0.68 with tight slot Y in [0.00, 0.245]
    so the long 1.10m moving upper pusher slides flush with ZERO air gap and
    NEVER opens a hole behind it (rear retraction chamber Z in [-1.24, -0.68]).
  - Fixed lower deck: Y = 0.00, Z in [-0.68, +0.98]
  - Wide open visible front drop chasm: Z in [+0.98, +1.40], Y in [-0.68, 0.00]
    with visible angled brushed-brass win-funnel sloping into centered COLLECT tray.
  - Tall frameless front glass extends down to Y = -0.68 (below the deck!).
  - Small brass coin-insert slot mounted cleanly on upper-right glass frame.
  - D1 Fantasy Guild styling: hand-painted d1_crimson_enamel.png, royal-blue &
    antique-gold scrollwork lower panels, brass sword-and-shield guild crest
    backwall, arched illuminated COIN PUSHER bulb marquee.
"""
import math
import os
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFont

BASE_DIR = os.path.dirname(__file__)
TEX_DIR = os.path.join(BASE_DIR, "textures")
OUT_DIR = os.path.join(BASE_DIR, "..", "godot", "assets", "stage_modular")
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
    elif axis == "y":
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2.0, [1, 0, 0]))
    # trimesh.creation.cylinder is natively aligned along Z, so axis == "z" needs no rotation
    m.apply_translation([cx, cy, cz])
    return m


def tilted_plate(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, rx_deg: float) -> trimesh.Trimesh:
    m = trimesh.creation.box(extents=[sx, sy, sz])
    m.apply_transform(trimesh.transformations.rotation_matrix(math.radians(rx_deg), [1, 0, 0]))
    m.apply_translation([cx, cy, cz])
    return m


def arch_seg(x0: float, y0: float, x1: float, y1: float, cz: float, thickness: float, depth: float) -> trimesh.Trimesh:
    cx, cy = 0.5 * (x0 + x1), 0.5 * (y0 + y1)
    length = math.hypot(x1 - x0, y1 - y0) + 0.045
    rz = math.atan2(y1 - y0, x1 - x0)
    m = trimesh.creation.box(extents=[length, thickness, depth])
    m.apply_transform(trimesh.transformations.rotation_matrix(rz, [0, 0, 1]))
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


def apply_box_uv(mesh: trimesh.Trimesh, scale: float = 0.35) -> np.ndarray:
    """Clean triplanar-style box UV projection per face normal."""
    verts = mesh.vertices
    norms = mesh.vertex_normals
    uv = np.zeros((len(verts), 2), dtype=np.float64)
    ax = np.abs(norms)
    for i in range(len(verts)):
        x, y, z = verts[i]
        if ax[i, 0] >= ax[i, 1] and ax[i, 0] >= ax[i, 2]:
            uv[i] = [z * scale, y * scale]
        elif ax[i, 1] >= ax[i, 0] and ax[i, 1] >= ax[i, 2]:
            uv[i] = [x * scale, z * scale]
        else:
            uv[i] = [x * scale, y * scale]
    return uv


def pbr_color_mat(name: str, rgba: list[float], metallic: float, roughness: float, emissive=None):
    kw = dict(name=name, baseColorFactor=rgba, metallicFactor=metallic, roughnessFactor=roughness)
    if emissive is not None:
        kw["emissiveFactor"] = emissive
    return trimesh.visual.material.PBRMaterial(**kw)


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
    gold_score = np.clip((r - b * 0.72) / 135.0, 0.0, 1.0) * np.clip((g - 65.0) / 145.0, 0.0, 1.0)
    mask = gold_score[:, :, None]
    em = np.clip(arr * mask, 0, 255).astype(np.uint8)
    return Image.fromarray(em, mode="RGB")


def pbr_tex_mat(name: str, img: Image.Image, metallic: float, roughness: float, emissive=None, normal_img=None, emissive_img=None):
    kw = dict(name=name, baseColorTexture=img, metallicFactor=metallic, roughnessFactor=roughness)
    if emissive is not None:
        kw["emissiveFactor"] = emissive
    if emissive_img is not None:
        kw["emissiveTexture"] = emissive_img
    if normal_img is not None:
        kw["normalTexture"] = normal_img
    return trimesh.visual.material.PBRMaterial(**kw)


def concat_with_mat(meshes: list[trimesh.Trimesh], mat, box_uv_scale: float | None = None) -> trimesh.Trimesh:
    m = trimesh.util.concatenate(meshes)
    if box_uv_scale is not None:
        v = m.vertices[m.faces].reshape(-1, 3)
        f = np.arange(len(v), dtype=np.int64).reshape(-1, 3)
        n = np.abs(np.repeat(m.face_normals, 3, axis=0))
        uv = np.zeros((len(v), 2), dtype=np.float64)
        mx = (n[:, 0] >= n[:, 1]) & (n[:, 0] >= n[:, 2])
        my = (n[:, 1] > n[:, 0]) & (n[:, 1] >= n[:, 2])
        mz = ~(mx | my)
        uv[mx, 0] = v[mx, 2] * box_uv_scale; uv[mx, 1] = v[mx, 1] * box_uv_scale
        uv[my, 0] = v[my, 0] * box_uv_scale; uv[my, 1] = v[my, 2] * box_uv_scale
        uv[mz, 0] = v[mz, 0] * box_uv_scale; uv[mz, 1] = v[mz, 1] * box_uv_scale
        out = trimesh.Trimesh(vertices=v, faces=f, process=False)
        out.visual = trimesh.visual.TextureVisuals(uv=uv, material=mat)
        return out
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
    W, H = 768, 224
    img = Image.new("RGBA", (W, H), (144, 24, 20, 255))
    d = ImageDraw.Draw(img)
    for r in range(16):
        pad = r * 3
        c = min(198, 138 + r * 3)
        d.rounded_rectangle([pad, pad // 2, W - pad, H - pad // 2], radius=16, outline=(c, 36 + r * 2, 24, 255), width=4)
    d.rounded_rectangle([10, 10, W - 10, H - 10], radius=16, outline=(228, 186, 94, 255), width=8)
    d.rounded_rectangle([24, 24, W - 24, H - 24], radius=10, outline=(250, 230, 174, 255), width=3)
    font = load_font(74, bold=True)
    text = "COIN PUSHER"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (W - tw) // 2 - bbox[0]
    ty = (H - th) // 2 - bbox[1] - 2
    d.text((tx + 5, ty + 5), text, font=font, fill=(58, 10, 8, 255))
    d.text((tx, ty), text, font=font, fill=(255, 240, 198, 255))
    return img


def make_guild_backwall_tex() -> Image.Image:
    """D1 Fantasy Guild warm crimson backwall with embossed brass sword-and-shield crest."""
    W, H = 512, 512
    img = Image.new("RGBA", (W, H), (156, 38, 30, 255))
    d = ImageDraw.Draw(img)
    # Warm radial glow behind guild crest
    cx, cy = W // 2, H // 2 + 8
    for r in range(210, 10, -6):
        t = 1.0 - r / 210.0
        col = (
            int(154 + 58 * t),
            int(44 + 72 * t),
            int(32 + 44 * t),
            255,
        )
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)
    # Outer antique-gold ornamental frame
    d.rectangle([16, 16, W - 16, H - 16], outline=(222, 182, 98, 255), width=8)
    d.rectangle([28, 28, W - 28, H - 28], outline=(244, 214, 142, 255), width=3)
    # Corner filigree arcs
    for ox, oy in ((34, 34), (W - 34, 34), (34, H - 34), (W - 34, H - 34)):
        d.ellipse([ox - 26, oy - 26, ox + 26, oy + 26], outline=(232, 194, 112, 255), width=4)
        d.ellipse([ox - 12, oy - 12, ox + 12, oy + 12], fill=(212, 168, 84, 255))
    # Crossed golden wings behind shield
    for sgn in (-1, 1):
        pts = [
            (cx, cy - 10),
            (cx + sgn * 150, cy - 68),
            (cx + sgn * 134, cy - 16),
            (cx + sgn * 116, cy + 16),
            (cx + sgn * 84, cy + 44),
            (cx, cy + 32),
        ]
        d.polygon(pts, fill=(214, 174, 92, 255), outline=(120, 82, 28, 255))
    # Embossed heraldic brass shield
    shield_outer = [
        (cx - 88, cy - 92),
        (cx + 88, cy - 92),
        (cx + 84, cy + 14),
        (cx, cy + 116),
        (cx - 84, cy + 14),
    ]
    shield_inner = [
        (cx - 72, cy - 76),
        (cx + 72, cy - 76),
        (cx + 68, cy + 10),
        (cx, cy + 94),
        (cx - 68, cy + 10),
    ]
    d.polygon(shield_outer, fill=(236, 198, 112, 255), outline=(112, 74, 24, 255))
    d.polygon(shield_inner, fill=(198, 152, 72, 255), outline=(248, 224, 154, 255))
    # Vertical guild sword in center of shield
    d.polygon([(cx - 10, cy - 118), (cx + 10, cy - 118), (cx + 12, cy + 54), (cx, cy + 78), (cx - 12, cy + 54)],
              fill=(248, 228, 168, 255), outline=(110, 74, 24, 255))
    d.line([(cx, cy - 112), (cx, cy + 70)], fill=(154, 112, 42, 255), width=3)
    # Sword crossguard & pommel
    d.rounded_rectangle([cx - 42, cy - 82, cx + 42, cy - 66], radius=6, fill=(236, 196, 108, 255), outline=(104, 68, 22, 255), width=3)
    d.ellipse([cx - 16, cy - 138, cx + 16, cy - 108], fill=(242, 204, 118, 255), outline=(104, 68, 22, 255), width=3)
    return img


def make_royal_blue_scroll_tex() -> Image.Image:
    """D1 royal-blue enamel panel with antique-gold baroque border and scrollwork."""
    W, H = 512, 512
    img = Image.new("RGBA", (W, H), (34, 68, 128, 255))
    d = ImageDraw.Draw(img)
    # Subtle vertical enamel sheen
    for y in range(H):
        t = abs(y / H - 0.35)
        r = int(clamp(32 + (1.0 - t) * 18, 20, 62))
        g = int(clamp(64 + (1.0 - t) * 28, 44, 108))
        b = int(clamp(124 + (1.0 - t) * 38, 90, 176))
        d.line([(0, y), (W, y)], fill=(r, g, b, 255))
    # Double antique-gold trim frame
    d.rectangle([16, 16, W - 16, H - 16], outline=(228, 188, 98, 255), width=10)
    d.rectangle([34, 34, W - 34, H - 34], outline=(246, 218, 146, 255), width=3)
    # Ornate corner scrollwork spirals
    for ox, oy, sx, sy in ((56, 56, 1, 1), (W - 56, 56, -1, 1), (56, H - 56, 1, -1), (W - 56, H - 56, -1, -1)):
        d.arc([ox - 28, oy - 28, ox + 28, oy + 28], 0, 360, fill=(232, 192, 102, 255), width=5)
        d.arc([ox + sx * 14 - 22, oy - 22, ox + sx * 14 + 22, oy + 22], 0, 270, fill=(242, 208, 124, 255), width=4)
        d.arc([ox - 22, oy + sy * 14 - 22, ox + 22, oy + sy * 14 + 22], 90, 360, fill=(242, 208, 124, 255), width=4)
        d.ellipse([ox - 8, oy - 8, ox + 8, oy + 8], fill=(248, 224, 154, 255))
    return img


def make_playfield_tex() -> Image.Image:
    W, H = 512, 384
    img = Image.new("RGBA", (W, H), (222, 194, 140, 255))
    d = ImageDraw.Draw(img)
    for i in range(8):
        col = (228, 202, 148, 255) if i % 2 == 0 else (210, 182, 126, 255)
        d.rectangle([i * 64, 0, (i + 1) * 64, H - 40], fill=col)
    for x in range(64, W, 64):
        d.line([(x, 8), (x, H - 40)], fill=(178, 140, 74, 255), width=3)
    d.rectangle([8, 8, W - 8, H - 8], outline=(168, 126, 56, 255), width=8)
    # Brushed antique-gold front drop lip stripe
    d.rectangle([10, H - 40, W - 10, H - 10], fill=(198, 156, 74, 255))
    d.line([(10, H - 40), (W - 10, H - 40)], fill=(246, 218, 142, 255), width=4)
    return img


def make_collect_plaque_tex() -> Image.Image:
    W, H = 384, 96
    img = Image.new("RGBA", (W, H), (214, 174, 92, 255))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([6, 6, W - 6, H - 6], radius=10, outline=(120, 84, 30, 255), width=5)
    font = load_font(44, bold=True)
    text = "COLLECT"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (W - tw) // 2 - bbox[0]
    ty = (H - th) // 2 - bbox[1] - 2
    d.text((tx, ty), text, font=font, fill=(58, 34, 12, 255))
    return img


def clamp(v: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, v))


def build_pusher():
    crimson = []
    brass = []
    dark_interior = []
    amber_led = []

    # 1. D1 CRIMSON ENAMEL CABINET BODY (real hand-painted texture!)
    # Lower cabinet base strictly below the extended front glass (Y in [-2.20, -0.72])
    crimson.append(box_at(0.0, -1.46, 0.09, 2.68, 1.48, 2.62))
    # Rear retraction chamber housing (Z in [-1.24, -0.68], Y in [-0.72, +1.34])
    crimson.append(box_at(0.0, 0.60, -0.96, 2.68, 2.64, 0.56))
    # Left & right side glass-window framing columns (clean vertical walls, ZERO raised side shelves!)
    for sx in (-1.28, 1.28):
        # Front vertical corner frame post (tall, flanking extended glass)
        crimson.append(box_at(sx, 0.58, 1.36, 0.16, 2.60, 0.12))
        # Side glass bottom sill bar (at Y = -0.68)
        crimson.append(box_at(sx, -0.66, 0.34, 0.16, 0.12, 2.08))
        # Side glass top rail (at Y = +1.26)
        crimson.append(box_at(sx, 1.82, 0.34, 0.16, 0.14, 2.08))
    # Top marquee crown box (Y in [+1.28, +1.88], Z in [-1.24, +1.06] -> fits 2.10x0.50m 4:1 marquee!)
    crimson.append(box_at(0.0, 2.18, 0.09, 2.68, 0.64, 2.62))
    # Smooth curved-arch crimson crest canopy above marquee (matches D1 concept sheet!)
    arch_xs = np.linspace(-1.32, 1.32, 7)
    arch_ys = [2.49 + 0.36 * math.cos((float(x) / 1.32) * (math.pi * 0.5)) for x in arch_xs]
    for i in range(len(arch_xs) - 1):
        crimson.append(arch_seg(float(arch_xs[i]), arch_ys[i], float(arch_xs[i + 1]), arch_ys[i + 1], 0.09, 0.14, 2.60))
    # Clean interior tympanum infill tucked strictly inside the curved arch
    crimson.append(box_at(0.0, 2.58, 0.09, 2.18, 0.20, 2.54))
    crimson.append(box_at(0.0, 2.73, 0.09, 1.36, 0.14, 2.54))

    # 2. SOLID UNDER-DECK BASE & DARK DROP-PIT BACKING + RECESSED COLLECT BASIN
    # Solid under-deck enclosure supporting the extended lower deck (Z in [-0.68, +1.16])
    crimson.append(box_at(0.0, -0.36, 0.24, 2.24, 0.68, 1.84))
    # Dark interior backing face right under the front deck lip (Z = +1.17)
    dark_interior.append(box_at(0.0, -0.36, 1.17, 2.16, 0.68, 0.04))
    # Deep recessed COLLECT coin basin cavity centered on lower front
    dark_interior.append(box_at(0.0, -1.48, 1.39, 0.96, 0.62, 0.12))

    # 3. BRUSHED ANTIQUE-GOLD TRIM, CORNERS, VISIBLE ANGLED WIN-FUNNEL & UPPER-RIGHT COIN SLOT
    # Top curved-arch crown brass moldings + apex guild crest medallion
    brass.append(box_at(0.0, 2.50, 0.09, 2.76, 0.065, 2.70))
    brass.append(box_at(0.0, 1.86, 0.09, 2.74, 0.06, 2.68))
    for i in range(len(arch_xs) - 1):
        brass.append(arch_seg(float(arch_xs[i]), arch_ys[i] + 0.065, float(arch_xs[i + 1]), arch_ys[i + 1] + 0.065, 1.39, 0.065, 0.12))
    brass.append(cyl_at(0.0, 2.94, 1.40, 0.13, 0.085, axis="z", sections=10))
    # Sculpted arcade brass corner gussets framing the side glass showcases
    for sx in (-1.28, 1.28):
        brass.append(tilted_plate(sx, 1.66, 1.20, 0.18, 0.055, 0.34, rx_deg=45.0))
        brass.append(tilted_plate(sx, -0.50, 1.20, 0.18, 0.055, 0.34, rx_deg=-45.0))
    # Mid divider brass sill right below extended front glass (Y = -0.71)
    brass.append(box_at(0.0, -0.71, 0.09, 2.74, 0.08, 2.68))
    # Base plinth brass trim (Y = -2.20)
    brass.append(box_at(0.0, -2.20, 0.09, 2.76, 0.10, 2.68))
    # 4 vertical antique-gold corner edge moldings
    for sx in (-1.34, 1.34):
        for sz in (-1.22, 1.40):
            brass.append(box_at(sx, 0.12, sz, 0.08, 4.64, 0.08))
    # Extended lower playfield front brass lip bar at Z = +1.20 (sleek 0.20m front drop slot!)
    brass.append(box_at(0.0, -0.04, 1.20, 2.20, 0.08, 0.05))
    # Inner backwall bottom brass trim bar right above the pusher slot (Y = +0.255, Z = -0.66)
    brass.append(box_at(0.0, 0.255, -0.66, 2.20, 0.035, 0.04))

    # 22 STAGGERED ANTIQUE-BRASS PACHINKO PEGS (4 ROWS) + RAISED TOP DISPENSER RAIL (0 extra draws!)
    brass.append(box_at(0.0, 1.78, -0.630, 2.22, 0.044, 0.058))
    for sx in (-1.08, 1.08):
        brass.append(box_at(sx, 1.78, -0.650, 0.055, 0.070, 0.090))
    peg_rows = [
        (1.42, [-0.660, -0.330,  0.000, 0.330, 0.660]),
        (1.14, [-0.825, -0.495, -0.165, 0.165, 0.495, 0.825]),
        (0.86, [-0.660, -0.330,  0.000, 0.330, 0.660]),
        (0.58, [-0.825, -0.495, -0.165, 0.165, 0.495, 0.825]),
    ]
    for py, pxs in peg_rows:
        for px in pxs:
            brass.append(cyl_at(px, py, -0.665, 0.036, 0.014, axis="z", sections=8))
            brass.append(cyl_at(px, py, -0.617, 0.022, 0.110, axis="z", sections=8))
            brass.append(cyl_at(px, py, -0.560, 0.032, 0.018, axis="z", sections=8))

    # COMPACT ANGLED BRUSHED-BRASS WIN-FUNNEL INSIDE THE SLEEK 0.20m FRONT DROP SLOT!
    brass.append(tilted_plate(0.0, -0.46, 1.29, 2.12, 0.035, 0.34, rx_deg=-52.0))
    for sx in (-1.05, 1.05):
        brass.append(box_at(sx, -0.52, 1.29, 0.05, 0.30, 0.22))

    # Centered recessed COLLECT brass frame & slanted scoop on royal-blue front panel
    brass.append(box_at(0.0, -1.14, 1.44, 1.08, 0.06, 0.07))
    brass.append(box_at(0.0, -1.82, 1.44, 1.08, 0.06, 0.07))
    brass.append(box_at(-0.51, -1.48, 1.44, 0.06, 0.74, 0.07))
    brass.append(box_at(0.51, -1.48, 1.44, 0.06, 0.74, 0.07))
    brass.append(tilted_plate(0.0, -1.72, 1.42, 0.94, 0.04, 0.22, rx_deg=24.0))

    # Sleek brass coin-insert bezel mounted FLUSH on the right crimson pillar (zero glass obstruction!)
    brass.append(box_at(1.28, 0.26, 1.432, 0.14, 0.28, 0.045))
    dark_interior.append(box_at(1.28, 0.28, 1.456, 0.028, 0.13, 0.018))

    # 4 sturdy brass cabinet feet contacting floor at Y = -2.28
    for sx in (-1.04, 1.04):
        for sz in (-1.04, 1.24):
            brass.append(cyl_at(sx, -2.24, sz, 0.12, 0.08, axis="y", sections=12))

    # 4. WARM AMBER MARQUEE BULBS (curved arch halo + lower rail, sections=6 for lean tri budget)
    for bx in np.linspace(-1.16, 1.16, 11):
        arch_y = 2.49 + 0.34 * math.cos((float(bx) / 1.28) * (math.pi * 0.5))
        amber_led.append(cyl_at(float(bx), arch_y, 1.445, 0.031, 0.035, axis="z", sections=6))
        amber_led.append(cyl_at(float(bx), 1.90, 1.425, 0.028, 0.032, axis="z", sections=6))
    for by in (2.04, 2.18, 2.32):
        amber_led.append(cyl_at(-1.21, by, 1.425, 0.028, 0.032, axis="z", sections=6))
        amber_led.append(cyl_at(1.21, by, 1.425, 0.028, 0.032, axis="z", sections=6))
    # Interior warm-amber showcase strip bars flanking the guild crest & pegboard
    for sx in (-1.12, 1.12):
        amber_led.append(box_at(sx, 1.04, -0.635, 0.028, 1.50, 0.028))

    # 5. HAND-PAINTED 2D UV TEXTURED HERO SURFACES + SOBEL NORMAL MAPS
    def load_or_fallback(filename: str, fallback_fn):
        p = os.path.join(TEX_DIR, filename)
        if os.path.exists(p):
            return Image.open(p).convert("RGBA")
        return fallback_fn()

    playfield_img = load_or_fallback("d1_pusher_playfield.png", make_playfield_tex)
    marquee_img = load_or_fallback("d1_pusher_marquee.png", make_pusher_marquee_tex)
    backwall_img = load_or_fallback("d1_pusher_backwall.png", make_guild_backwall_tex)
    blue_tex = load_or_fallback("d1_pusher_royal_blue.png", make_royal_blue_scroll_tex)

    # Extended lower playfield deck (Y = 0.002, Z in [-0.68, +1.20] -> 2.20 x 1.88m)
    playfield_lum = make_luminous_brass_tex(playfield_img)
    q_bed = uv_quad((0.0, 0.002, 0.26), (2.20, 1.88), "+y")
    q_bed.visual = trimesh.visual.TextureVisuals(
        uv=q_bed.visual.uv,
        material=pbr_tex_mat("PusherPlayfieldMat", playfield_lum, 0.38, 0.28, emissive=[0.045, 0.032, 0.010], emissive_img=playfield_lum, normal_img=make_sobel_normal(playfield_img, 1.8)),
    )

    # Backlit arched COIN PUSHER marquee face
    q_marquee = uv_quad((0.0, 2.18, 1.415), (2.26, 0.54), "+z")
    q_marquee.visual = trimesh.visual.TextureVisuals(
        uv=q_marquee.visual.uv,
        material=pbr_tex_mat("PusherMarqueeMat", marquee_img, 0.06, 0.22, emissive=[0.34, 0.14, 0.05], emissive_img=marquee_img),
    )

    # D1 Guild Crest Backwall with warm glowing gold sword-and-wings relief behind brass pegboard
    backwall_em = make_gold_emissive_mask(backwall_img)
    q_backwall = uv_quad((0.0, 1.03, -0.672), (2.36, 1.54), "+z")
    q_backwall.visual = trimesh.visual.TextureVisuals(
        uv=q_backwall.visual.uv,
        material=pbr_tex_mat("PusherGuildCrestMat", backwall_img, 0.28, 0.30, emissive=[0.20, 0.14, 0.05], emissive_img=backwall_em, normal_img=make_sobel_normal(backwall_img, 2.4)),
    )

    # D1 Royal-Blue & Antique-Gold Scrollwork Lower Panels (front + both sides)
    blue_mat = pbr_tex_mat("PusherRoyalBlueMat", blue_tex, 0.18, 0.30, normal_img=make_sobel_normal(blue_tex, 2.4))
    blue_quads = [
        uv_quad((0.0, -1.46, 1.405), (2.42, 1.34), "+z"),
        uv_quad((-1.346, -1.46, 0.09), (2.42, 1.34), "-x"),
        uv_quad((1.346, -1.46, 0.09), (2.42, 1.34), "+x"),
    ]
    q_blue = trimesh.util.concatenate(blue_quads)
    q_blue.visual = trimesh.visual.TextureVisuals(uv=q_blue.visual.uv, material=blue_mat)

    # COLLECT brass header plaque above recessed tray
    q_collect = uv_quad((0.0, -1.04, 1.448), (0.94, 0.20), "+z")
    q_collect.visual = trimesh.visual.TextureVisuals(
        uv=q_collect.visual.uv,
        material=pbr_tex_mat("PusherCollectMat", make_collect_plaque_tex(), 0.65, 0.30),
    )

    # Load hand-painted D1 crimson enamel texture if available
    crimson_tex_path = os.path.join(TEX_DIR, "d1_crimson_enamel.png")
    if os.path.exists(crimson_tex_path):
        c_img = Image.open(crimson_tex_path).convert("RGBA").resize((512, 512), Image.LANCZOS)
        crimson_mat = pbr_tex_mat("PusherCrimson", c_img, 0.16, 0.26)
        crimson_mesh = concat_with_mat(crimson, crimson_mat, box_uv_scale=0.35)
    else:
        crimson_mat = pbr_color_mat("PusherCrimson", lin(0.74, 0.14, 0.11), 0.14, 0.28)
        crimson_mesh = concat_with_mat(crimson, crimson_mat)

    p_brass_img = make_luminous_brass_tex(Image.open(os.path.join(TEX_DIR, "d1_brushed_brass_tile.png")).convert("RGB"))
    p_dark_img = Image.open(os.path.join(TEX_DIR, "d1_dark_forged_metal_tile.png")).convert("RGB")
    p_brass_mat = pbr_tex_mat("PusherBrass", p_brass_img, 0.64, 0.24, emissive=[0.075, 0.052, 0.015], emissive_img=p_brass_img, normal_img=make_sobel_normal(p_brass_img, 1.8, max_w=256))
    p_dark_mat = pbr_tex_mat("PusherDarkInterior", p_dark_img, 0.32, 0.62, normal_img=make_sobel_normal(p_dark_img, 1.8, max_w=256))

    scene = trimesh.Scene()
    scene.add_geometry(crimson_mesh, node_name="PusherCrimson")
    scene.add_geometry(concat_with_mat(brass, p_brass_mat, box_uv_scale=1.0 / 0.8), node_name="PusherBrass")
    scene.add_geometry(concat_with_mat(dark_interior, p_dark_mat, box_uv_scale=1.0 / 0.8), node_name="PusherDarkInterior")
    scene.add_geometry(concat_with_mat(amber_led, pbr_color_mat("PusherAmberLED", lin(1.0, 0.86, 0.44), 0.0, 0.14, emissive=[1.0, 0.76, 0.24])), node_name="PusherLEDs")
    scene.add_geometry(q_bed, node_name="PusherPlayfield")
    scene.add_geometry(q_marquee, node_name="PusherMarquee")
    scene.add_geometry(q_backwall, node_name="PusherGuildCrest")
    scene.add_geometry(q_blue, node_name="PusherRoyalBluePanels")
    scene.add_geometry(q_collect, node_name="PusherCollectPlaque")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_pusher()
