import os, math
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT_DIR = "godot/assets/pc_v2/stage_3d"
os.makedirs(OUT_DIR, exist_ok=True)

def paint(mesh, rgba):
    mesh.visual.vertex_colors = np.tile(np.array(rgba, dtype=np.uint8), (len(mesh.vertices), 1))
    return mesh

def rounded_rect_2d(w, d, r, segs=10):
    """Returns CCW 2D polygon points for a rounded rectangle centered at (0,0)."""
    r = min(r, w * 0.48, d * 0.48)
    hx, hz = w * 0.5 - r, d * 0.5 - r
    corners = [(hx, hz, 0.0), (-hx, hz, math.pi * 0.5), (-hx, -hz, math.pi), (hx, -hz, math.pi * 1.5)]
    pts = []
    for cx, cz, a0 in corners:
        for i in range(segs + 1):
            a = a0 + (math.pi * 0.5) * (i / segs)
            pts.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    return pts

def extrude_beveled_rounded_box(w, h, d, corner_r=0.18, bevel=0.04, segs=10, rgba=(200, 35, 51, 255)):
    """Creates a smooth-beveled rounded-corner 3D slab centered at X=0, Z=0, Y in [0, h]."""
    bevel = min(bevel, h * 0.42, corner_r * 0.6)
    rings_spec = [
        (0.0,           w - 2*bevel, d - 2*bevel, max(0.02, corner_r - bevel)),
        (bevel * 0.45,  w - 0.6*bevel, d - 0.6*bevel, max(0.02, corner_r - 0.3*bevel)),
        (bevel,         w,           d,           corner_r),
        (h - bevel,     w,           d,           corner_r),
        (h - bevel*0.45,w - 0.6*bevel, d - 0.6*bevel, max(0.02, corner_r - 0.3*bevel)),
        (h,             w - 2*bevel, d - 2*bevel, max(0.02, corner_r - bevel)),
    ]
    rings = []
    for y, rw, rd, rr in rings_spec:
        pts2 = rounded_rect_2d(rw, rd, rr, segs=segs)
        rings.append(np.array([[p[0], y, p[1]] for p in pts2], dtype=float))
    n_ring = len(rings[0])
    verts = []
    faces = []
    for r_arr in rings:
        verts.append(r_arr)
    # Bottom center & top center
    verts.append(np.array([[0.0, 0.0, 0.0], [0.0, h, 0.0]], dtype=float))
    verts = np.vstack(verts)
    bot_c = len(rings) * n_ring
    top_c = bot_c + 1
    # Side quads
    for ri in range(len(rings) - 1):
        o0 = ri * n_ring
        o1 = (ri + 1) * n_ring
        for i in range(n_ring):
            j = (i + 1) % n_ring
            faces.append([o0 + i, o0 + j, o1 + j])
            faces.append([o0 + i, o1 + j, o1 + i])
    # Bottom cap (normal -Y)
    for i in range(n_ring):
        j = (i + 1) % n_ring
        faces.append([bot_c, j, i])
    # Top cap (normal +Y)
    o_top = (len(rings) - 1) * n_ring
    for i in range(n_ring):
        j = (i + 1) % n_ring
        faces.append([top_c, o_top + i, o_top + j])
    m = trimesh.Trimesh(vertices=verts, faces=np.array(faces), process=True)
    m.fix_normals()
    return paint(m, rgba)

def make_curved_tube(pts, radius, rgba, sections=16, cap_ends=True):
    pts = np.asarray(pts, dtype=float)
    n = len(pts)
    verts, faces = [], []
    for i in range(n):
        t = pts[1] - pts[0] if i == 0 else (pts[-1] - pts[-2] if i == n - 1 else pts[i+1] - pts[i-1])
        t /= (np.linalg.norm(t) + 1e-9)
        up = np.array([0.0, 1.0, 0.0]) if abs(t[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
        u = np.cross(t, up); u /= np.linalg.norm(u)
        v = np.cross(t, u); v /= np.linalg.norm(v)
        for s in range(sections):
            a = 2.0 * math.pi * s / sections
            verts.append(pts[i] + radius * (math.cos(a) * u + math.sin(a) * v))
    for i in range(n - 1):
        for s in range(sections):
            s2 = (s + 1) % sections
            a, b, c, d = i*sections+s, i*sections+s2, (i+1)*sections+s2, (i+1)*sections+s
            faces.append([a, b, c]); faces.append([a, c, d])
    m = trimesh.Trimesh(vertices=np.array(verts), faces=np.array(faces), process=True)
    if cap_ends:
        cap0 = trimesh.creation.icosphere(subdivisions=2, radius=radius)
        cap0.apply_translation(pts[0])
        cap1 = trimesh.creation.icosphere(subdivisions=2, radius=radius)
        cap1.apply_translation(pts[-1])
        m = trimesh.util.concatenate([m, cap0, cap1])
    m.fix_normals()
    return paint(m, rgba)

# Palette matching image_71ebec.jpg
RED_CANDY   = [206, 36, 48, 255]
RED_DEEP    = [168, 24, 34, 255]
GOLD_BRIGHT = [240, 196, 82, 255]
GOLD_WARM   = [216, 168, 56, 255]
CREAM_TRIM  = [246, 236, 214, 255]
WALNUT_DARK = [132, 78, 42, 255]
WALNUT_RAIL = [152, 92, 48, 255]
SILVER_BRUSH= [206, 214, 224, 255]
DARK_METAL  = [56, 66, 80, 255]

# ==============================================================================
# 1. CLAW CABINET CANOPY + GOLD MARQUEE + CORNER COLUMNS (claw_canopy_marquee.glb)
#    Exact fit to BIN_W = 2.45, BIN_D = 2.20, BIN_H = 3.35
# ==============================================================================
BIN_W, BIN_D, BIN_H = 2.45, 2.20, 3.35
c_parts = []
# Cream lower molding lip right at Y = BIN_H
c_parts.append(extrude_beveled_rounded_box(BIN_W + 0.34, 0.08, BIN_D + 0.34, 0.24, 0.025, 10, CREAM_TRIM))
# Main chunky rounded candy-red roof canopy
roof_main = extrude_beveled_rounded_box(BIN_W + 0.30, 0.28, BIN_D + 0.30, 0.28, 0.08, 10, RED_CANDY)
roof_main.apply_translation([0, 0.07, 0])
c_parts.append(roof_main)
# Upper dome crown step
roof_top = extrude_beveled_rounded_box(BIN_W - 0.14, 0.10, BIN_D - 0.14, 0.22, 0.04, 10, RED_DEEP)
roof_top.apply_translation([0, 0.33, 0])
c_parts.append(roof_top)

# Tilted 3D Gold-Beveled Marquee Housing on Top Front (no z-fighting!)
marq_outer = extrude_beveled_rounded_box(2.14, 0.18, 0.50, 0.14, 0.04, 10, GOLD_BRIGHT)
marq_outer.apply_transform(trimesh.transformations.rotation_matrix(math.radians(78), [1, 0, 0]))
marq_outer.apply_translation([0, 0.54, BIN_D * 0.36])
c_parts.append(marq_outer)

marq_inner = extrude_beveled_rounded_box(1.98, 0.14, 0.38, 0.10, 0.02, 10, CREAM_TRIM)
marq_inner.apply_transform(trimesh.transformations.rotation_matrix(math.radians(78), [1, 0, 0]))
marq_inner.apply_translation([0, 0.545, BIN_D * 0.36 + 0.04])
c_parts.append(marq_inner)

# 4 Sleek Rounded Corner Columns descending from Y=0 down to Y=-BIN_H (local origin is Y=BIN_H!)
for sx in [-1.0, 1.0]:
    for sz in [-1.0, 1.0]:
        col_x = sx * (BIN_W * 0.5 + 0.028)
        col_z = sz * (BIN_D * 0.5 + 0.028)
        col = trimesh.creation.cylinder(radius=0.052, height=BIN_H + 0.06, sections=16)
        col.apply_translation([col_x, -BIN_H * 0.5, col_z])
        c_parts.append(paint(col, RED_CANDY))
        # Thin brushed-silver inner corner bead
        c_in = trimesh.creation.cylinder(radius=0.022, height=BIN_H + 0.03, sections=12)
        c_in.apply_translation([sx * (BIN_W * 0.5 - 0.008), -BIN_H * 0.5, sz * (BIN_D * 0.5 - 0.008)])
        c_parts.append(paint(c_in, SILVER_BRUSH))

canopy_all = trimesh.util.concatenate(c_parts)
canopy_all.export(f"{OUT_DIR}/claw_canopy_marquee.glb")
print(f"[GLB] claw_canopy_marquee.glb ({os.path.getsize(f'{OUT_DIR}/claw_canopy_marquee.glb'):,} B)")

# Baked crisp 1024x256 CLAWMANCER Marquee Sign Texture (Power-of-Two!)
mq_img = Image.new("RGB", (1024, 256), (255, 245, 222))
md = ImageDraw.Draw(mq_img)
# Warm radial cream glow & gold inner border
md.rounded_rectangle([12, 12, 1012, 244], radius=48, fill=(255, 246, 224), outline=(232, 184, 62), width=14)
md.rounded_rectangle([28, 28, 996, 228], radius=36, fill=(255, 248, 232), outline=(214, 152, 40), width=5)
font = None
for fp in [
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    "godot/fonts/Galmuri11.ttf",
]:
    if os.path.exists(fp):
        font = ImageFont.truetype(fp, 114)
        break
text = "CLAWMANCER"
bbox = md.textbbox((0, 0), text, font=font)
tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
tx = (1024 - tw) // 2 - bbox[0]
ty = (256 - th) // 2 - bbox[1] - 4
# 3D drop shadow + deep outline + glossy candy-red fill
md.text((tx + 5, ty + 7), text, font=font, fill=(110, 20, 26))
md.text((tx, ty), text, font=font, fill=(214, 34, 46), stroke_width=8, stroke_fill=(136, 18, 28))
mq_img.save(f"{OUT_DIR}/marquee_clawmancer.png")
print(f"[PNG] marquee_clawmancer.png ({os.path.getsize(f'{OUT_DIR}/marquee_clawmancer.png'):,} B)")

# ==============================================================================
# 2. COIN PUSHER HOUSING SHELL (pusher_housing.glb)
#    Exact fit to DECK_W = 2.45, DECK_D = 2.72, FLOOR_Y = 0.34 (Zero cardboard!)
# ==============================================================================
DECK_W, DECK_D, FLOOR_Y = 2.45, 2.72, 0.34
p_parts = []
# Gold bottom trim skirt around entire pusher base
p_gold = extrude_beveled_rounded_box(DECK_W + 0.32, 0.08, DECK_D + 1.04, 0.22, 0.025, 10, GOLD_BRIGHT)
p_gold.apply_translation([0, 0.0, -0.36])
p_parts.append(p_gold)
# Candy-red enamel outer chassis base
p_red = extrude_beveled_rounded_box(DECK_W + 0.24, 0.30, DECK_D + 0.96, 0.20, 0.04, 10, RED_CANDY)
p_red.apply_translation([0, 0.06, -0.36])
p_parts.append(p_red)
# Left & Right sculpted candy-red + brushed-silver side cheeks (flush to ClawRig!)
wall_full_d = DECK_D + 0.96
for sx in [-1.0, 1.0]:
    wx = sx * (DECK_W * 0.5 + 0.04)
    # Outer candy-red rounded cheek
    cheek = extrude_beveled_rounded_box(0.16, 0.54, wall_full_d, 0.07, 0.03, 8, RED_CANDY)
    cheek.apply_translation([wx, 0.32, -0.38])
    p_parts.append(cheek)
    # Brushed-silver inner guard rail strip
    rail = extrude_beveled_rounded_box(0.06, 0.14, wall_full_d - 0.14, 0.025, 0.015, 6, SILVER_BRUSH)
    rail.apply_translation([sx * (DECK_W * 0.5 - 0.03), 0.78, -0.38])
    p_parts.append(rail)
    # Gold top accent bar
    gbar = extrude_beveled_rounded_box(0.10, 0.04, wall_full_d - 0.08, 0.03, 0.012, 6, GOLD_BRIGHT)
    gbar.apply_translation([wx, 0.85, -0.38])
    p_parts.append(gbar)

# Front coin trough lip (rounded candy-red + gold emblem bar)
front_z = DECK_D * 0.5 + 0.12
lip_red = extrude_beveled_rounded_box(DECK_W + 0.22, 0.36, 0.18, 0.08, 0.035, 8, RED_CANDY)
lip_red.apply_translation([0, 0.06, front_z])
p_parts.append(lip_red)
lip_gold = extrude_beveled_rounded_box(DECK_W + 0.16, 0.06, 0.14, 0.05, 0.015, 8, GOLD_BRIGHT)
lip_gold.apply_translation([0, 0.40, front_z])
p_parts.append(lip_gold)
# Center front coin-slot badge medallion
badge = trimesh.creation.cylinder(radius=0.14, height=0.05, sections=24)
badge.apply_transform(trimesh.transformations.rotation_matrix(math.pi * 0.5, [1, 0, 0]))
badge.apply_translation([0, 0.24, front_z + 0.09])
p_parts.append(paint(badge, GOLD_BRIGHT))

pusher_all = trimesh.util.concatenate(p_parts)
pusher_all.export(f"{OUT_DIR}/pusher_housing.glb")
print(f"[GLB] pusher_housing.glb ({os.path.getsize(f'{OUT_DIR}/pusher_housing.glb'):,} B)")

# ==============================================================================
# 3. EMBOSSED 3D GOLD COIN (coin_gold_3d.glb) — unit radius=0.5, height=0.14
# ==============================================================================
coin_parts = []
core = trimesh.creation.cylinder(radius=0.47, height=0.10, sections=28)
coin_parts.append(paint(core, GOLD_WARM))
# Raised outer rims top & bottom
for sy in [-0.045, 0.045]:
    rim = trimesh.creation.torus(major_radius=0.455, minor_radius=0.032, major_sections=28, minor_sections=10)
    rim.apply_transform(trimesh.transformations.rotation_matrix(math.pi * 0.5, [1, 0, 0]))
    rim.apply_translation([0, sy, 0])
    coin_parts.append(paint(rim, GOLD_BRIGHT))
# Embossed center medallion & star bar on both faces
for sy in [-0.055, 0.055]:
    inner_r = trimesh.creation.torus(major_radius=0.22, minor_radius=0.018, major_sections=20, minor_sections=8)
    inner_r.apply_transform(trimesh.transformations.rotation_matrix(math.pi * 0.5, [1, 0, 0]))
    inner_r.apply_translation([0, sy, 0])
    coin_parts.append(paint(inner_r, GOLD_BRIGHT))
    bar = trimesh.creation.box([0.08, 0.028, 0.28])
    bar.apply_translation([0, sy, 0])
    coin_parts.append(paint(bar, GOLD_BRIGHT))
coin_all = trimesh.util.concatenate(coin_parts)
coin_all.export(f"{OUT_DIR}/coin_gold_3d.glb")
print(f"[GLB] coin_gold_3d.glb ({os.path.getsize(f'{OUT_DIR}/coin_gold_3d.glb'):,} B)")

# ==============================================================================
# 4. FACETED CRYSTAL ELEMENTAL ORB (orb_crystal_3d.glb) — unit radius=0.5
# ==============================================================================
orb_outer = trimesh.creation.icosphere(subdivisions=2, radius=0.50)
paint(orb_outer, [255, 255, 255, 255])
orb_outer.export(f"{OUT_DIR}/orb_crystal_3d.glb")
print(f"[GLB] orb_crystal_3d.glb ({os.path.getsize(f'{OUT_DIR}/orb_crystal_3d.glb'):,} B)")

# ==============================================================================
# 5. ROUNDED-CORNER BOARD-GAME BATTLE TRAY (battle_tray_frame.glb)
#    Exact footprint: W=10.86, D=7.46, centered at local (0, 0, 0) (placed at cx=5.72)
#    + 4 chunky rounded-corner walnut L-handrails on turned brass posts!
# ==============================================================================
b_parts = []
# Gold lower trim lip
b_parts.append(extrude_beveled_rounded_box(10.92, 0.08, 7.52, 0.52, 0.025, 14, GOLD_BRIGHT))
# Candy-red enamel outer skirt
b_red = extrude_beveled_rounded_box(10.80, 0.22, 7.40, 0.48, 0.04, 14, RED_CANDY)
b_red.apply_translation([0, 0.06, 0])
b_parts.append(b_red)
# Brass rivets along front & right candy-red skirt (matching image_71ebec.jpg!)
for rx in np.linspace(-4.4, 4.4, 7):
    riv = trimesh.creation.icosphere(subdivisions=1, radius=0.042)
    riv.apply_translation([rx, 0.17, 3.70])
    b_parts.append(paint(riv, GOLD_BRIGHT))
for rz in np.linspace(-2.6, 2.6, 5):
    riv = trimesh.creation.icosphere(subdivisions=1, radius=0.042)
    riv.apply_translation([5.40, 0.17, rz])
    b_parts.append(paint(riv, GOLD_BRIGHT))

# Warm oiled walnut tabletop board rim (sits at Y=0.26..0.34, checkerboard sits at Y=0.315 inside!)
b_wal = extrude_beveled_rounded_box(10.68, 0.10, 7.28, 0.44, 0.03, 14, WALNUT_DARK)
b_wal.apply_translation([0, 0.24, 0])
b_parts.append(b_wal)

# 4 Chunky Rounded-Corner Walnut L-Handrails on Turned Brass Posts!
# Leaves wide open sightlines in the middle of South (front) and West (pusher side)
rail_y = 0.62
post_h = 0.30
post_y = 0.46
hx, hz = 5.12, 3.44
cr = 0.42

def add_corner_handrail(pts_2d, post_locs):
    pts_3d = [[p[0], rail_y, p[1]] for p in pts_2d]
    b_parts.append(make_curved_tube(pts_3d, 0.082, WALNUT_RAIL, sections=14, cap_ends=True))
    for px, pz in post_locs:
        post = trimesh.creation.cylinder(radius=0.055, height=post_h, sections=14)
        post.apply_translation([px, post_y, pz])
        b_parts.append(paint(post, GOLD_BRIGHT))
        collar = trimesh.creation.cylinder(radius=0.078, height=0.045, sections=14)
        collar.apply_translation([px, 0.35, pz])
        b_parts.append(paint(collar, GOLD_WARM))

def arc_pts(cx, cz, r, a0, a1, n=9):
    return [(cx + r * math.cos(a), cz + r * math.sin(a)) for a in np.linspace(a0, a1, n)]

# North-West corner rail (runs along North-left + curves down West-top)
nw_pts = [(-hx, -1.65)] + arc_pts(-hx + cr, -hz + cr, cr, math.pi, math.pi * 1.5) + [(-0.85, -hz)]
add_corner_handrail(nw_pts, [(-hx, -1.85), (-hx + 0.12, -hz + 0.12), (-1.15, -hz)])

# North-East corner rail (runs along North-right + curves down East-top)
ne_pts = [(0.85, -hz)] + arc_pts(hx - cr, -hz + cr, cr, -math.pi * 0.5, 0.0) + [(hx, -1.35)]
add_corner_handrail(ne_pts, [(1.15, -hz), (hx - 0.12, -hz + 0.12), (hx, -1.55)])

# South-East corner rail (curves around SE corner, prominent in hero view!)
se_pts = [(hx, 1.15)] + arc_pts(hx - cr, hz - cr, cr, 0.0, math.pi * 0.5) + [(1.35, hz)]
add_corner_handrail(se_pts, [(hx, 1.35), (hx - 0.12, hz - 0.12), (1.65, hz)])

# South-West corner rail (curves around SW corner, open center gap for camera sightline)
sw_pts = [(-1.35, hz)] + arc_pts(-hx + cr, hz - cr, cr, math.pi * 0.5, math.pi) + [(-hx, 1.55)]
add_corner_handrail(sw_pts, [(-1.65, hz), (-hx + 0.12, hz - 0.12), (-hx, 1.75)])

tray_all = trimesh.util.concatenate(b_parts)
tray_all.export(f"{OUT_DIR}/battle_tray_frame.glb")
print(f"[GLB] battle_tray_frame.glb ({os.path.getsize(f'{OUT_DIR}/battle_tray_frame.glb'):,} B)")

# Baked Power-of-Two 1024x512 Pastel Mint x Warm Cream Checkerboard PNG!
# Guaranteed WebGL2 mipmap-complete (zero whiteout!)
cw, ch = 1024, 512
cols, rows = 10, 6
c_img = Image.new("RGB", (cw, ch), (242, 232, 208))
cd = ImageDraw.Draw(c_img)
c_mint = (182, 218, 190)   # Rich pastel mint (reads clearly under ACES!)
c_cream = (244, 234, 210)  # Warm tabletop cream
c_grout = (146, 174, 154)
for r in range(rows):
    y0 = int(round(r * ch / rows))
    y1 = int(round((r + 1) * ch / rows))
    for c in range(cols):
        x0 = int(round(c * cw / cols))
        x1 = int(round((c + 1) * cw / cols))
        col = c_mint if ((r + c) % 2 == 0) else c_cream
        cd.rectangle([x0, y0, x1, y1], fill=col, outline=c_grout, width=3)
c_img.save(f"{OUT_DIR}/board_checker_mint_cream.png")
print(f"[PNG] board_checker_mint_cream.png ({os.path.getsize(f'{OUT_DIR}/board_checker_mint_cream.png'):,} B)")

# ==============================================================================
# 6. ORGANIC GREEN SLIME PUDDLE (prop_slime_puddle.glb) — radius ~0.5
# ==============================================================================
sl_parts = []
SLIME_GREEN = [96, 214, 72, 255]
SLIME_LIGHT = [152, 242, 118, 255]
lobes = [
    (0.0, 0.0, 0.38, 0.08), (0.24, 0.14, 0.22, 0.065), (-0.25, 0.12, 0.24, 0.07),
    (0.16, -0.22, 0.20, 0.06), (-0.18, -0.20, 0.21, 0.065), (0.36, -0.05, 0.13, 0.05),
    (-0.34, -0.06, 0.12, 0.048), (0.04, 0.30, 0.15, 0.055),
]
for lx, lz, lr, lh in lobes:
    sp = trimesh.creation.icosphere(subdivisions=2, radius=1.0)
    sp.vertices[:, 0] *= lr
    sp.vertices[:, 1] = np.maximum(0.0, sp.vertices[:, 1]) * lh
    sp.vertices[:, 2] *= lr
    sp.apply_translation([lx, 0.0, lz])
    sl_parts.append(paint(sp, SLIME_GREEN))
# Glossy slime bubbles
for bx, bz, br in [(0.10, 0.06, 0.065), (-0.14, -0.05, 0.05), (0.02, -0.14, 0.042)]:
    bb = trimesh.creation.icosphere(subdivisions=2, radius=br)
    bb.apply_translation([bx, 0.055, bz])
    sl_parts.append(paint(bb, SLIME_LIGHT))
slime_all = trimesh.util.concatenate(sl_parts)
slime_all.export(f"{OUT_DIR}/prop_slime_puddle.glb")
print(f"[GLB] prop_slime_puddle.glb ({os.path.getsize(f'{OUT_DIR}/prop_slime_puddle.glb'):,} B)")

# ==============================================================================
# 7. GLOWING CYAN ARROW TILE (prop_arrow_tile.glb) — 1.0 x 1.0 pad
# ==============================================================================
ar_parts = []
CYAN_GLOW = [72, 224, 255, 255]
CYAN_CORE = [210, 250, 255, 255]
pad = extrude_beveled_rounded_box(0.96, 0.07, 0.96, 0.14, 0.025, 8, DARK_METAL)
ar_parts.append(pad)
inner_pad = extrude_beveled_rounded_box(0.82, 0.02, 0.82, 0.10, 0.008, 8, [34, 86, 118, 255])
inner_pad.apply_translation([0, 0.062, 0])
ar_parts.append(inner_pad)
# Glowing arrow shaft + arrowhead pointing +X (toward enemies!)
shaft = trimesh.creation.box([0.36, 0.024, 0.22])
shaft.apply_translation([-0.12, 0.082, 0])
ar_parts.append(paint(shaft, CYAN_CORE))
# Arrowhead prism
ah_verts = np.array([
    [0.04, 0.070, -0.26], [0.04, 0.070, 0.26], [0.36, 0.070, 0.0],
    [0.04, 0.098, -0.26], [0.04, 0.098, 0.26], [0.36, 0.098, 0.0],
])
ah_faces = np.array([
    [3, 5, 4], [0, 1, 2],
    [0, 3, 4], [0, 4, 1], [1, 4, 5], [1, 5, 2], [2, 5, 3], [2, 3, 0],
])
ah = trimesh.Trimesh(vertices=ah_verts, faces=ah_faces, process=True)
ah.fix_normals()
ar_parts.append(paint(ah, CYAN_GLOW))
arrow_all = trimesh.util.concatenate(ar_parts)
arrow_all.export(f"{OUT_DIR}/prop_arrow_tile.glb")
print(f"[GLB] prop_arrow_tile.glb ({os.path.getsize(f'{OUT_DIR}/prop_arrow_tile.glb'):,} B)")
