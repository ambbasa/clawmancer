#!/usr/bin/env python3
"""
Build the v3.0 D1 Fantasy Guild S-Curve Arcade 2-Tier Coin Pusher Cabinet GLB
(godot/assets/stage_modular/pusher_cabinet_blueprint.glb) with 100% Concept Art parity
(1797317160211.png: 920 x 780 x 1,710 mm D1 Guild Master Blueprint):
  - Floor contact: Y = -2.28 (matching PusherStage world Y = 0.0 -> floor -2.28)
  - Closed S-curve burgundy crimson arcade side cheeks with swept antique-brass
    bevel trim, ornate side sword-and-filigree panels, and right wall scroll bracket
  - Flat-topped double-molded COIN PUSHER backlit marquee (ZERO low-poly hex bulbs!)
  - Recessed twin warm-amber downlight lenses in dark mahogany ceiling soffit
  - Dark antique-bronze playfield deck for crisp gold coin & crystal orb contrast
  - Slimmed antique-brass pachinko pegs preserving full winged-sword damask backwall
  - Burgundy crimson front bumper apron with central brass medallion & scroll trim
  - Royal-blue baroque scrollwork lower front panel with protruding open brass
    COLLECT coin drawer filled with gleaming stacked gold coins
"""
import math
import os
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFilter, ImageFont

BASE_DIR = os.path.dirname(__file__)
TEX_DIR = os.path.join(BASE_DIR, "textures")
OUT_DIR = os.path.join(BASE_DIR, "..", "godot", "assets", "stage_modular")
OUT_GLB = os.path.join(OUT_DIR, "pusher_cabinet_blueprint.glb")


def lin(r: float, g: float, b: float, a: float = 1.0) -> list[float]:
    return [r ** 2.2, g ** 2.2, b ** 2.2, a]


def clamp(v: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, v))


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
    m.apply_translation([cx, cy, cz])
    return m


def tilted_plate(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, rx_deg: float) -> trimesh.Trimesh:
    m = trimesh.creation.box(extents=[sx, sy, sz])
    m.apply_transform(trimesh.transformations.rotation_matrix(math.radians(rx_deg), [1, 0, 0]))
    m.apply_translation([cx, cy, cz])
    return m


def extrude_zy_profile(profile_zy: list[tuple[float, float]], x_center: float, thickness: float) -> trimesh.Trimesh:
    """Extrude a 2D polygon defined in (z, y) coordinates along X with clean outward normals."""
    pts = np.asarray(profile_zy, dtype=np.float64)
    n = len(pts)
    # Ensure counter-clockwise orientation in (z, y)
    area2 = sum(pts[i, 0] * pts[(i + 1) % n, 1] - pts[(i + 1) % n, 0] * pts[i, 1] for i in range(n))
    if area2 < 0:
        pts = pts[::-1].copy()

    # Ear-clipping triangulation for simple (including concave S-curve!) 2D polygon
    idxs = list(range(n))
    tris_2d = []
    guard = 0
    while len(idxs) > 3 and guard < n * n * 2:
        guard += 1
        clipped = False
        m = len(idxs)
        for k in range(m):
            i0, i1, i2 = idxs[(k - 1) % m], idxs[k], idxs[(k + 1) % m]
            a, b, c = pts[i0], pts[i1], pts[i2]
            cross = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if cross <= 1e-9:
                continue
            # Check no other vertex lies inside triangle (a, b, c)
            inside = False
            for j in idxs:
                if j in (i0, i1, i2):
                    continue
                p = pts[j]
                c1 = (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
                c2 = (c[0] - b[0]) * (p[1] - b[1]) - (c[1] - b[1]) * (p[0] - b[0])
                c3 = (a[0] - c[0]) * (p[1] - c[1]) - (a[1] - c[1]) * (p[0] - c[0])
                if c1 >= -1e-9 and c2 >= -1e-9 and c3 >= -1e-9:
                    inside = True
                    break
            if not inside:
                tris_2d.append((i0, i1, i2))
                idxs.pop(k)
                clipped = True
                break
        if not clipped:
            break
    if len(idxs) == 3:
        tris_2d.append((idxs[0], idxs[1], idxs[2]))

    x_lo = x_center - thickness * 0.5
    x_hi = x_center + thickness * 0.5
    verts = []
    faces = []
    # Side +X cap (normal +X: in (z,y), +Z x +Y = -X, so reverse winding for +X normal!)
    for z, y in pts:
        verts.append([x_hi, y, z])
    for i0, i1, i2 in tris_2d:
        faces.append([i0, i2, i1])
    # Side -X cap (normal -X: keep CCW winding)
    off = n
    for z, y in pts:
        verts.append([x_lo, y, z])
    for i0, i1, i2 in tris_2d:
        faces.append([off + i0, off + i1, off + i2])
    # Perimeter edge quads
    for i in range(n):
        j = (i + 1) % n
        a0, b0 = i, j
        a1, b1 = off + i, off + j
        faces.append([a0, b0, b1])
        faces.append([a0, b1, a1])

    mesh = trimesh.Trimesh(vertices=np.asarray(verts, dtype=np.float64), faces=np.asarray(faces, dtype=np.int64), process=True)
    mesh.fix_normals()
    return mesh


def sweep_zy_rib(curve_zy: list[tuple[float, float]], x_center: float, width_x: float, depth_zy: float) -> list[trimesh.Trimesh]:
    """Sweep a beveled brass molding rib cleanly along a 2D (z, y) polyline."""
    segs = []
    for i in range(len(curve_zy) - 1):
        z0, y0 = curve_zy[i]
        z1, y1 = curve_zy[i + 1]
        cz, cy = 0.5 * (z0 + z1), 0.5 * (y0 + y1)
        length = math.hypot(z1 - z0, y1 - y0) + depth_zy * 0.55
        angle = math.atan2(y1 - y0, z1 - z0)
        # Box length along Z, thickness along Y, rotate around X by -angle
        m = trimesh.creation.box(extents=[width_x, depth_zy, length])
        m.apply_transform(trimesh.transformations.rotation_matrix(-angle, [1, 0, 0]))
        m.apply_translation([x_center, cy, cz])
        segs.append(m)
    return segs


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


def pbr_color_mat(name: str, rgba: list[float], metallic: float, roughness: float, emissive=None):
    kw = dict(name=name, baseColorFactor=rgba, metallicFactor=metallic, roughnessFactor=roughness)
    if emissive is not None:
        kw["emissiveFactor"] = emissive
    return trimesh.visual.material.PBRMaterial(**kw)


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


def make_satin_brass_tex(img: Image.Image) -> Image.Image:
    """Smooth brushed museum antique-brass (matches Claw Cabinet v2.9 — zero rough stripes!)."""
    raw = img.convert("RGB")
    soft = raw.filter(ImageFilter.GaussianBlur(radius=1.8))
    arr = np.asarray(raw, dtype=np.float32) * 0.34 + np.asarray(soft, dtype=np.float32) * 0.66
    lum = (arr[:, :, 0] * 0.299 + arr[:, :, 1] * 0.587 + arr[:, :, 2] * 0.114) / 255.0
    lum = np.clip(0.88 + (lum - float(np.mean(lum))) * 0.56, 0.64, 1.12)
    out = np.clip(np.stack([lum * 228.0, lum * 184.0, lum * 94.0], axis=-1), 0, 255).astype(np.uint8)
    return Image.fromarray(out, mode="RGB")


def make_royal_blue_tex(img: Image.Image) -> Image.Image:
    """Muted deep antique slate-navy matching D1 concept art & workshop wainscoting, with crisp gilded scrollwork."""
    arr = np.asarray(img.convert("RGB"), dtype=np.float32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    gold_m = np.clip((r - b * 0.55) / 85.0, 0.0, 1.0) * np.clip((g - 65.0) / 110.0, 0.0, 1.0)
    # Non-gold area -> calm deep antique slate-navy (~[48, 54, 66]) matching d1_wall_panel wainscoting
    nr = np.clip(r * 1.14 + 4.0, 0, 255)
    ng = np.clip(g * 1.15 + 5.0, 0, 255)
    nb = np.clip(b * 1.18 + 8.0, 0, 255)
    # Gold scrollwork -> crisp antique brass-gold
    gr = np.clip(r * 1.22 + 16.0, 0, 255)
    gg = np.clip(g * 1.16 + 12.0, 0, 255)
    gb = np.clip(b * 1.02 + 4.0, 0, 255)
    out = np.stack([
        nr * (1.0 - gold_m) + gr * gold_m,
        ng * (1.0 - gold_m) + gg * gold_m,
        nb * (1.0 - gold_m) + gb * gold_m,
    ], axis=-1)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGB")


def make_dark_bronze_playfield_tex(img: Image.Image) -> Image.Image:
    """Calm warm dark antique-bronze deck so gleaming gold coins & crystal orbs pop dramatically!"""
    arr = np.asarray(img.convert("RGB"), dtype=np.float32)
    h, w = arr.shape[:2]
    # Darken center deck into rich antique walnut-bronze while keeping front drop lip luminous gold
    out = arr.copy()
    out[:, :, 0] = np.clip(arr[:, :, 0] * 0.52 + 8.0, 0, 255)
    out[:, :, 1] = np.clip(arr[:, :, 1] * 0.45 + 6.0, 0, 255)
    out[:, :, 2] = np.clip(arr[:, :, 2] * 0.36 + 4.0, 0, 255)
    # Subtle warm spotlight vignette toward center & gold front drop lip accent
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    yn = yy / float(h)
    xn = (xx / float(w) - 0.5) * 2.0
    center_lift = 1.0 + 0.16 * np.exp(-(xn * xn * 1.4 + (yn - 0.55) ** 2 * 2.2))
    front_lip = np.clip((yn - 0.88) / 0.12, 0.0, 1.0)
    for c, boost in enumerate((1.55, 1.42, 1.08)):
        out[:, :, c] = np.clip(out[:, :, c] * center_lift * (1.0 + (boost - 1.0) * front_lip), 0, 255)
    return Image.fromarray(out.astype(np.uint8), mode="RGB")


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
        uv[mx, 0] = v[mx, 2] * box_uv_scale
        uv[mx, 1] = v[mx, 1] * box_uv_scale
        uv[my, 0] = v[my, 0] * box_uv_scale
        uv[my, 1] = v[my, 2] * box_uv_scale
        uv[mz, 0] = v[mz, 0] * box_uv_scale
        uv[mz, 1] = v[mz, 1] * box_uv_scale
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


def make_collect_drawer_face_tex() -> Image.Image:
    """Engraved antique-brass COLLECT drawer front faceplate (mounted on the protruding tray)."""
    W, H = 512, 160
    img = Image.new("RGBA", (W, H), (186, 144, 72, 255))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / float(H)
        shade = 1.06 - 0.22 * t
        d.line([(0, y), (W, y)], fill=(int(196 * shade), int(152 * shade), int(76 * shade), 255))
    d.rounded_rectangle([8, 8, W - 8, H - 8], radius=10, outline=(104, 70, 24, 255), width=6)
    d.rounded_rectangle([18, 18, W - 18, H - 18], radius=6, outline=(232, 198, 124, 255), width=3)
    font = load_font(62, bold=True)
    text = "COLLECT"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (W - tw) // 2 - bbox[0]
    ty = (H - th) // 2 - bbox[1] - 2
    d.text((tx + 2, ty + 2), text, font=font, fill=(238, 206, 134, 255))
    d.text((tx, ty), text, font=font, fill=(56, 32, 12, 255))
    return img


def make_crimson_side_crest_tex() -> Image.Image:
    """Hand-painted burgundy damask side panel using authentic winged sword & baroque frame from d1_pusher_backwall.png."""
    W, H = 512, 512
    bw_path = os.path.join(TEX_DIR, "d1_pusher_backwall.png")
    if os.path.exists(bw_path):
        bw = Image.open(bw_path).convert("RGBA")
        # Crop & fit the ornate crimson-and-gold damask artwork cleanly into a square side panel
        # Blend deep burgundy side tone with the authentic painted winged-sword crest & gold corner scrolls!
        bw_w, bw_h = bw.size
        # Keep the rich gold outer baroque frame + central winged-sword medallion in balanced portrait-square crop
        crop_w = int(bw_h * 1.02)
        x0 = max(0, (bw_w - crop_w) // 2)
        cropped = bw.crop((x0, 0, x0 + crop_w, bw_h)).resize((W, H), Image.LANCZOS)
        arr = np.asarray(cropped, dtype=np.float32)
        # Deepen burgundy slightly to match the dark crimson cabinet sides while keeping gold filigree bright!
        r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
        gold_m = np.clip((g - 75.0) / 110.0, 0.0, 1.0) * np.clip((r - b * 0.7) / 100.0, 0.0, 1.0)
        darken = 0.62 + 0.36 * gold_m
        arr[:, :, 0] = np.clip(r * darken, 0, 255)
        arr[:, :, 1] = np.clip(g * (0.52 + 0.46 * gold_m), 0, 255)
        arr[:, :, 2] = np.clip(b * (0.56 + 0.40 * gold_m), 0, 255)
        img = Image.fromarray(arr.astype(np.uint8), mode="RGBA")
        d = ImageDraw.Draw(img)
        d.rectangle([10, 10, W - 10, H - 10], outline=(196, 154, 76, 255), width=6)
        d.rectangle([22, 22, W - 22, H - 22], outline=(232, 198, 120, 255), width=2)
        return img
    return Image.new("RGBA", (W, H), (104, 20, 26, 255))


def build_pusher():
    crimson = []
    brass = []
    dark_interior = []
    downlight_led = []

    # ------------------------------------------------------------------
    # 1. CLOSED S-CURVE ARCADE SIDE CHEEKS (1797317160211.png signature silhouette!)
    # ------------------------------------------------------------------
    # Exact (z, y) side-wall contour: flat top marquee -> concave S-curve waist ->
    # forward playfield bulge -> vertical lower apron & royal-blue base!
    s_curve_front = [
        ( 1.18,  2.44),  # top-front marquee corner
        ( 1.18,  1.84),  # bottom of marquee overhang
        ( 1.00,  1.68),  # gentle inner transition
        ( 0.78,  1.42),  # upper concave sweep
        ( 0.68,  1.10),  # narrowest waist near mid-backwall
        ( 0.76,  0.76),  # graceful arc trough
        ( 0.98,  0.46),  # swelling forward toward playfield
        ( 1.32,  0.22),  # upper playfield lip flare (full clearance over front orbs)
        ( 1.44,  0.00),  # playfield front corner
        ( 1.44, -0.46),  # crimson front bumper apron edge
        ( 1.42, -2.22),  # lower cabinet base corner
    ]
    cheek_profile = [(-1.24, -2.22), (-1.24, 2.44)] + s_curve_front

    for sx in (-1.22, 1.22):
        crimson.append(extrude_zy_profile(cheek_profile, x_center=sx, thickness=0.145))
        # Sleek continuous gilded S-curve front molding rib framing the cheek silhouette (matches Concept Art!)
        brass.extend(sweep_zy_rib(s_curve_front, x_center=sx, width_x=0.118, depth_zy=0.048))
        # Top roof side brass cornice & rear vertical brass trim
        brass.append(box_at(sx, 2.455, -0.03, 0.145, 0.048, 2.46))
        brass.append(box_at(sx, 0.11, -1.245, 0.145, 4.70, 0.048))
        brass.append(box_at(sx, -2.21, 0.09, 0.165, 0.088, 2.70))

    # ------------------------------------------------------------------
    # 2. MAIN CABINET BODY, FLAT-TOP MARQUEE BOX & DARK MAHOGANY SOFFIT
    # ------------------------------------------------------------------
    # Lower solid cabinet base below playfield (Y in [-2.22, -0.14])
    crimson.append(box_at(0.0, -1.18, 0.09, 2.34, 2.08, 2.66))
    # Rear retraction chamber housing behind inner backwall (Z in [-1.24, -0.68])
    crimson.append(box_at(0.0, 0.62, -0.96, 2.34, 2.68, 0.56))
    # Flat-topped marquee housing (Y in [+1.86, +2.44], Z in [-1.24, +1.20]) — NO pointed arch!
    crimson.append(box_at(0.0, 2.15, -0.03, 2.34, 0.58, 2.42))

    # Dark mahogany ceiling soffit underside (prevents harsh yellow ceiling wash!)
    dark_interior.append(box_at(0.0, 1.855, 0.16, 2.30, 0.03, 1.98))
    # Recessed under-deck drop pit dark interior (between lower deck lip Z=+1.02 and front apron Z=+1.42)
    dark_interior.append(box_at(0.0, -0.30, 1.00, 2.16, 0.56, 0.04))
    # Deep dark recessed COLLECT coin basin cavity centered on lower royal-blue panel
    dark_interior.append(box_at(0.0, -1.42, 1.38, 0.94, 0.54, 0.16))

    # ------------------------------------------------------------------
    # 3. BURGUNDY CRIMSON FRONT BUMPER APRON + CENTRAL MEDALLION (Concept Art!)
    # ------------------------------------------------------------------
    # Slightly protruding burgundy apron bar directly below front drop slot (Y in [-0.46, -0.14])
    crimson.append(box_at(0.0, -0.30, 1.415, 2.36, 0.30, 0.10))
    # Top & bottom gilded brass trim rails framing the front bumper apron
    brass.append(box_at(0.0, -0.14, 1.445, 2.46, 0.055, 0.10))
    brass.append(box_at(0.0, -0.46, 1.445, 2.46, 0.055, 0.10))
    # Central embossed brass oval medallion + symmetrical side scroll studs on bumper apron
    brass.append(cyl_at(0.0, -0.30, 1.472, 0.095, 0.032, axis="z", sections=12))
    for sx in (-0.34, 0.34, -0.78, 0.78):
        brass.append(cyl_at(sx, -0.30, 1.468, 0.036, 0.024, axis="z", sections=10))
    brass.append(box_at(0.0, -0.30, 1.466, 1.66, 0.022, 0.018))

    # ------------------------------------------------------------------
    # 4. MARQUEE CORNICE, PLAYFIELD TRIM, ANGLED WIN-FUNNEL & WALL BRACKET
    # ------------------------------------------------------------------
    # Double-beveled brass cornice above & below flat-top COIN PUSHER marquee
    brass.append(box_at(0.0, 2.448, -0.03, 2.62, 0.042, 2.50))
    brass.append(box_at(0.0, 2.478, -0.03, 2.52, 0.028, 2.40))
    brass.append(box_at(0.0, 1.85, 1.185, 2.56, 0.050, 0.085))
    # Base plinth front & rear brass trim
    brass.append(box_at(0.0, -2.21, 0.09, 2.62, 0.088, 2.70))
    # Extended lower playfield front brass lip bar (Z = +1.02)
    brass.append(box_at(0.0, -0.04, 1.02, 2.20, 0.075, 0.05))
    # Inner backwall bottom brass trim right above the pusher slot (Y = +0.255, Z = -0.66)
    brass.append(box_at(0.0, 0.255, -0.66, 2.20, 0.032, 0.038))
    # Recessed brass trim framing the guild crest backwall
    brass.append(box_at(0.0, 1.80, -0.65, 2.34, 0.042, 0.05))
    for sx in (-1.15, 1.15):
        brass.append(box_at(sx, 1.03, -0.65, 0.042, 1.56, 0.05))

    # Compact angled brushed-brass win-funnel inside front drop chasm (Z in [+1.02, +1.42])
    brass.append(tilted_plate(0.0, -0.36, 1.21, 2.14, 0.03, 0.44, rx_deg=-42.0))

    # Substantial ornate baroque S-scroll brass wall bracket seated cleanly against rear cheek & wall!
    bx_side = 1.29
    bx_mid = 1.315
    # Flush rear wall plate & side cheek flange (wide solid mount — zero floating strip look!)
    brass.append(box_at(bx_side + 0.012, 1.68, -0.88, 0.036, 0.56, 0.088))
    brass.append(box_at(bx_mid, 1.68, -1.245, 0.082, 0.64, 0.042))
    # Sculpted curved top arm
    arm_top = [(-0.88, 1.93), (-0.98, 1.94), (-1.12, 1.94), (-1.24, 1.93)]
    brass.extend(sweep_zy_rib(arm_top, x_center=bx_mid, width_x=0.048, depth_zy=0.042))
    # Flowing sweeping main S-scroll & nested inner volute curls
    scroll_main = [
        (-0.89, 1.91), (-0.95, 1.80), (-1.03, 1.66), (-1.12, 1.54), (-1.23, 1.44)
    ]
    scroll_inner = [
        (-0.98, 1.91), (-1.08, 1.84), (-1.12, 1.72), (-1.04, 1.66), (-0.99, 1.71)
    ]
    scroll_lower = [
        (-1.22, 1.58), (-1.14, 1.60), (-1.12, 1.50), (-1.19, 1.42)
    ]
    brass.extend(sweep_zy_rib(scroll_main, x_center=bx_mid, width_x=0.044, depth_zy=0.038))
    brass.extend(sweep_zy_rib(scroll_inner, x_center=bx_mid, width_x=0.036, depth_zy=0.030))
    brass.extend(sweep_zy_rib(scroll_lower, x_center=bx_mid, width_x=0.034, depth_zy=0.028))
    # Decorative rosette bosses at top & bottom wall anchor points
    brass.append(cyl_at(bx_mid, 1.96, -1.245, 0.040, 0.048, axis="z", sections=12))
    brass.append(cyl_at(bx_mid, 1.40, -1.245, 0.040, 0.048, axis="z", sections=12))

    # ------------------------------------------------------------------
    # 5. PROTRUDING OPEN BRASS COLLECT COIN TRAY DRAWER WITH GOLD COIN PILE!
    # ------------------------------------------------------------------
    # Outer ornate brass surround on lower royal-blue panel
    brass.append(box_at(0.0, -1.14, 1.435, 1.04, 0.055, 0.065))
    brass.append(box_at(0.0, -1.72, 1.435, 1.04, 0.055, 0.065))
    brass.append(box_at(-0.49, -1.43, 1.435, 0.055, 0.64, 0.065))
    brass.append(box_at( 0.49, -1.43, 1.435, 0.055, 0.64, 0.065))
    # Protruding open brass drawer box (sticks out cleanly to Z = +1.67!)
    brass.append(box_at(0.0, -1.68, 1.54, 0.88, 0.04, 0.28))    # drawer bottom
    brass.append(box_at(-0.42, -1.55, 1.54, 0.04, 0.28, 0.28))  # left cheek
    brass.append(box_at( 0.42, -1.55, 1.54, 0.04, 0.28, 0.28))  # right cheek
    brass.append(box_at(0.0, -1.56, 1.66, 0.88, 0.26, 0.038))   # front faceplate backing
    # Gleaming raised heap of 22 gold coins visibly overflowing inside the open COLLECT tray (0 extra draws!)
    coin_offsets = [
        (-0.30, -1.49, 1.48, 8.0),  (-0.14, -1.49, 1.51, -6.0), ( 0.02, -1.48, 1.48, 10.0), ( 0.18, -1.49, 1.51, -8.0), ( 0.31, -1.50, 1.49, 6.0),
        (-0.26, -1.44, 1.55, 14.0), (-0.10, -1.43, 1.56, -10.0),( 0.08, -1.43, 1.55, 12.0), ( 0.24, -1.44, 1.56, -12.0),
        (-0.30, -1.40, 1.47, 10.0), (-0.16, -1.39, 1.48, -8.0), ( 0.00, -1.38, 1.50, 14.0), ( 0.15, -1.39, 1.47, -10.0),( 0.28, -1.41, 1.51, 8.0),
        (-0.22, -1.35, 1.52, 16.0), (-0.06, -1.34, 1.53, -12.0),( 0.10, -1.34, 1.52, 10.0), ( 0.22, -1.36, 1.49, -14.0),
        (-0.14, -1.31, 1.49, 18.0), ( 0.02, -1.30, 1.50, -10.0),( 0.14, -1.31, 1.48, 15.0), (-0.02, -1.28, 1.47, 20.0),
    ]
    for cx_c, cy_c, cz_c, tilt_deg in coin_offsets:
        cm = cyl_at(0.0, 0.0, 0.0, 0.092, 0.032, axis="y", sections=12)
        cm.apply_transform(trimesh.transformations.rotation_matrix(math.radians(tilt_deg), [1, 0, 0]))
        cm.apply_translation([cx_c, cy_c, cz_c])
        brass.append(cm)

    # 4 sturdy brass cabinet feet contacting floor at Y = -2.28
    for sx in (-1.04, 1.04):
        for sz in (-1.04, 1.24):
            brass.append(cyl_at(sx, -2.24, sz, 0.11, 0.08, axis="y", sections=10))

    # ------------------------------------------------------------------
    # 6. SLIMMED ANTIQUE-BRASS PACHINKO PEGS (22 PEGS, ZERO CLUTTER OVER CREST!)
    # ------------------------------------------------------------------
    # Sleek top dispenser rail tucked cleanly under ceiling soffit
    brass.append(box_at(0.0, 1.78, -0.635, 2.20, 0.036, 0.048))
    peg_rows = [
        (1.42, [-0.660, -0.330,  0.000, 0.330, 0.660]),
        (1.14, [-0.825, -0.495, -0.165, 0.165, 0.495, 0.825]),
        (0.86, [-0.660, -0.330,  0.000, 0.330, 0.660]),
        (0.58, [-0.825, -0.495, -0.165, 0.165, 0.495, 0.825]),
    ]
    for py, pxs in peg_rows:
        for px in pxs:
            # Dark bronze back-collar & slim shaft + refined small gold rivet tip
            dark_interior.append(cyl_at(px, py, -0.630, 0.015, 0.092, axis="z", sections=8))
            brass.append(cyl_at(px, py, -0.576, 0.020, 0.018, axis="z", sections=8))

    # ------------------------------------------------------------------
    # 7. TWIN RECESSED WARM CEILING DOWNLIGHTS (replaces ugly hex bulbs & white bars!)
    # ------------------------------------------------------------------
    for lx in (-0.54, 0.54):
        brass.append(cyl_at(lx, 1.838, 0.12, 0.19, 0.022, axis="y", sections=16))
        downlight_led.append(cyl_at(lx, 1.828, 0.12, 0.155, 0.018, axis="y", sections=16))

    # ------------------------------------------------------------------
    # 8. HAND-PAINTED HERO SURFACES + REFINED PBR MATERIALS
    # ------------------------------------------------------------------
    playfield_img = Image.open(os.path.join(TEX_DIR, "d1_pusher_playfield.png")).convert("RGBA")
    marquee_img = Image.open(os.path.join(TEX_DIR, "d1_pusher_marquee.png")).convert("RGBA")
    backwall_img = Image.open(os.path.join(TEX_DIR, "d1_pusher_backwall.png")).convert("RGBA")
    blue_tex = Image.open(os.path.join(TEX_DIR, "d1_pusher_royal_blue.png")).convert("RGBA")

    # Dark antique-bronze playfield deck (high contrast against bright gold coins & glowing orbs!)
    playfield_dark = make_dark_bronze_playfield_tex(playfield_img)
    q_bed = uv_quad((0.0, 0.002, 0.17), (2.20, 1.70), "+y")
    q_bed.visual = trimesh.visual.TextureVisuals(
        uv=q_bed.visual.uv,
        material=pbr_tex_mat("PusherPlayfieldMat", playfield_dark, 0.28, 0.36, normal_img=make_sobel_normal(playfield_img, 1.6)),
    )

    # Clean flat-framed backlit COIN PUSHER marquee face (zero hex bulbs!)
    q_marquee = uv_quad((0.0, 2.15, 1.192), (2.28, 0.52), "+z")
    q_marquee.visual = trimesh.visual.TextureVisuals(
        uv=q_marquee.visual.uv,
        material=pbr_tex_mat("PusherMarqueeMat", marquee_img, 0.06, 0.24, emissive=[0.26, 0.12, 0.04], emissive_img=marquee_img),
    )

    # Winged Guild Sword Damask Backwall
    backwall_em = make_gold_emissive_mask(backwall_img)
    q_backwall = uv_quad((0.0, 1.03, -0.672), (2.30, 1.54), "+z")
    q_backwall.visual = trimesh.visual.TextureVisuals(
        uv=q_backwall.visual.uv,
        material=pbr_tex_mat("PusherGuildCrestMat", backwall_img, 0.26, 0.32, emissive=[0.22, 0.15, 0.05], emissive_img=backwall_em, normal_img=make_sobel_normal(backwall_img, 2.2)),
    )

    # Royal-Blue Baroque Scrollwork Lower Front Panel (lifted indigo-blue so it never crushes black!)
    blue_lifted = make_royal_blue_tex(blue_tex)
    blue_em = make_gold_emissive_mask(blue_lifted)
    blue_mat = pbr_tex_mat("PusherRoyalBlueMat", blue_lifted, 0.10, 0.42, emissive=[0.08, 0.06, 0.02], emissive_img=blue_em, normal_img=make_sobel_normal(blue_lifted, 2.2))
    q_blue = uv_quad((0.0, -1.33, 1.425), (2.30, 1.66), "+z")
    q_blue.visual = trimesh.visual.TextureVisuals(uv=q_blue.visual.uv, material=blue_mat)

    # Burgundy Crimson Side Sword-and-Filigree Panels on outer lower S-curve cheeks (Concept Art!)
    side_crest_img = make_crimson_side_crest_tex()
    side_crest_mat = pbr_tex_mat("PusherSideCrestMat", side_crest_img, 0.18, 0.34, normal_img=make_sobel_normal(side_crest_img, 2.0))
    side_quads = [
        uv_quad((-1.298, -1.16, 0.08), (2.24, 1.80), "-x"),
        uv_quad(( 1.298, -1.16, 0.08), (2.24, 1.80), "+x"),
    ]
    q_sides = trimesh.util.concatenate(side_quads)
    q_sides.visual = trimesh.visual.TextureVisuals(uv=q_sides.visual.uv, material=side_crest_mat)

    # Engraved COLLECT brass faceplate mounted directly on the protruding drawer front!
    collect_img = make_collect_drawer_face_tex()
    q_collect = uv_quad((0.0, -1.56, 1.682), (0.84, 0.24), "+z")
    q_collect.visual = trimesh.visual.TextureVisuals(
        uv=q_collect.visual.uv,
        material=pbr_tex_mat("PusherCollectMat", collect_img, 0.68, 0.28, normal_img=make_sobel_normal(collect_img, 1.4, max_w=256)),
    )

    # Deep rich burgundy crimson enamel cabinet body
    c_raw = np.asarray(Image.open(os.path.join(TEX_DIR, "d1_crimson_enamel.png")).convert("RGBA").resize((512, 512), Image.LANCZOS), dtype=np.float32)
    c_raw[:, :, 0] = np.clip(c_raw[:, :, 0] * 0.78, 0, 255)
    c_raw[:, :, 1] = np.clip(c_raw[:, :, 1] * 0.62, 0, 255)
    c_raw[:, :, 2] = np.clip(c_raw[:, :, 2] * 0.68, 0, 255)
    c_img = Image.fromarray(c_raw.astype(np.uint8), mode="RGBA")
    crimson_mat = pbr_tex_mat("PusherCrimson", c_img, 0.14, 0.30, normal_img=make_sobel_normal(c_img, 0.8, max_w=256))
    crimson_mesh = concat_with_mat(crimson, crimson_mat, box_uv_scale=0.35)

    # Smooth satin museum brass (eliminates striped plank look!)
    p_brass_img = make_satin_brass_tex(Image.open(os.path.join(TEX_DIR, "d1_brushed_brass_tile.png")))
    p_dark_img = Image.open(os.path.join(TEX_DIR, "d1_dark_forged_metal_tile.png")).convert("RGB")
    p_brass_mat = pbr_tex_mat("PusherBrass", p_brass_img, 0.82, 0.21, normal_img=make_sobel_normal(p_brass_img, 0.42, max_w=256))
    p_dark_mat = pbr_tex_mat("PusherDarkInterior", p_dark_img, 0.22, 0.66, normal_img=make_sobel_normal(p_dark_img, 1.2, max_w=256))

    scene = trimesh.Scene()
    scene.add_geometry(crimson_mesh, node_name="PusherCrimson")
    scene.add_geometry(concat_with_mat(brass, p_brass_mat, box_uv_scale=0.45), node_name="PusherBrass")
    scene.add_geometry(concat_with_mat(dark_interior, p_dark_mat, box_uv_scale=0.50), node_name="PusherDarkInterior")
    scene.add_geometry(concat_with_mat(downlight_led, pbr_color_mat("PusherAmberLED", lin(1.0, 0.90, 0.62), 0.0, 0.18, emissive=[1.0, 0.80, 0.38])), node_name="PusherLEDs")
    scene.add_geometry(q_bed, node_name="PusherPlayfield")
    scene.add_geometry(q_marquee, node_name="PusherMarquee")
    scene.add_geometry(q_backwall, node_name="PusherGuildCrest")
    scene.add_geometry(q_blue, node_name="PusherRoyalBluePanels")
    scene.add_geometry(q_sides, node_name="PusherSideCrests")
    scene.add_geometry(q_collect, node_name="PusherCollectPlaque")

    os.makedirs(OUT_DIR, exist_ok=True)
    scene.export(OUT_GLB)
    tris = sum(len(g.faces) for g in scene.geometry.values())
    print(f"BUILT {OUT_GLB}: {len(scene.geometry)} draws, {tris} tris, {os.path.getsize(OUT_GLB)/1024:.1f} KiB")


if __name__ == "__main__":
    build_pusher()
