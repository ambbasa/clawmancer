"""Generate Papertrails-grade warm matte cardstock world textures and
layered-collage cutout props for Clawmancer (pure Pillow, deterministic RNG).
"""
import math
import random
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
PC_DIR = ROOT / "godot" / "assets" / "pc_v2"
PROPS_DIR = PC_DIR / "props"

UMBER = (61, 36, 21)       # #3d2415 dark umber ink (never pure black)
INK = (90, 58, 40)         # #5a3a28 warm brown ink
CREAM = (247, 238, 220)    # #f7eedc warm paper stock (never pure white)
LIP = (251, 243, 226)      # #fbf3e2 lit-side cut lip
KRAFT = (201, 165, 116)    # #c9a574 craft kraft
OCHRE = (217, 164, 65)     # #d9a441 ochre/mustard
RUST = (185, 96, 63)       # #b9603f terracotta/rust
ROSE = (206, 134, 120)     # #ce8678 muted rose
SAGE = (142, 154, 91)      # #8e9a5b sage
PINE = (79, 107, 74)       # #4f6b4a pine
TEAL = (92, 146, 143)      # #5c928f dusty teal


def _make_fibre_sheet(w: int, h: int, base_rgb: tuple[int, int, int], seed: int,
                      mottle: int = 12, strands: int = 90) -> Image.Image:
    rng = random.Random(seed)
    img = Image.new("RGB", (w, h), base_rgb)
    # Soft watercolor mottle cloud layer
    cloud = Image.new("RGB", (max(8, w // 16), max(8, h // 16)), base_rgb)
    cd = ImageDraw.Draw(cloud)
    for _ in range(42):
        cx = rng.randint(0, cloud.width - 1)
        cy = rng.randint(0, cloud.height - 1)
        r = rng.randint(2, max(3, cloud.width // 4))
        delta = rng.randint(-mottle, mottle)
        col = tuple(max(12, min(246, c + delta)) for c in base_rgb)
        cd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)
    cloud = cloud.filter(ImageFilter.GaussianBlur(radius=2.2)).resize((w, h), Image.Resampling.BILINEAR)
    img = Image.blend(img, cloud, 0.55)

    # Fine paper tooth + short straight-ish strands
    d = ImageDraw.Draw(img)
    for _ in range(strands):
        x0 = rng.randint(0, w - 1)
        y0 = rng.randint(0, h - 1)
        ang = rng.uniform(0, math.tau)
        ln = rng.uniform(4.0, 12.0)
        x1 = x0 + math.cos(ang) * ln
        y1 = y0 + math.sin(ang) * ln
        sh = rng.choice([-10, -6, 7])
        col = tuple(max(15, min(246, c + sh)) for c in base_rgb)
        d.line([x0, y0, x1, y1], fill=col, width=1)
    for _ in range((w * h) // 550):
        px = rng.randint(0, w - 1)
        py = rng.randint(0, h - 1)
        sh = rng.choice([-9, 8])
        col = tuple(max(15, min(246, c + sh)) for c in base_rgb)
        d.point((px, py), fill=col)
    return img


def _add_layer_shadow(canvas: Image.Image, mask: Image.Image, dx: int = 4, dy: int = 5,
                      alpha: int = 85) -> Image.Image:
    sh = Image.new("RGBA", canvas.size, (*UMBER, 0))
    sh_alpha = mask.point(lambda a: int(a * (alpha / 255.0)))
    sh.putalpha(sh_alpha)
    sh_off = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    sh_off.paste(sh, (dx, dy))
    sh_off = sh_off.filter(ImageFilter.GaussianBlur(radius=2.4))
    return Image.alpha_composite(canvas, sh_off)


def _draw_layered_poly(canvas: Image.Image, pts: list[tuple[float, float]], fill_rgb: tuple[int, int, int],
                       seed: int, outline_w: int = 4, lip: bool = True, shadow: bool = True) -> Image.Image:
    w, h = canvas.size
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    md.polygon(pts, fill=255)
    if shadow:
        canvas = _add_layer_shadow(canvas, mask, dx=5, dy=6, alpha=78)

    tex = _make_fibre_sheet(w, h, fill_rgb, seed, mottle=10, strands=70).convert("RGBA")
    if lip:
        # Subtle lit-side cream lip along top-left only
        lip_layer = Image.new("RGBA", (w, h), (*LIP, 0))
        lip_mask = ImageChops.subtract(mask, ImageChops.offset(mask, 3, 4))
        lip_layer.putalpha(lip_mask.point(lambda a: int(a * 0.62)))
        tex = Image.alpha_composite(tex, lip_layer)

    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    layer.paste(tex, (0, 0), mask)
    if outline_w > 0:
        ld = ImageDraw.Draw(layer)
        ld.polygon(pts, outline=(*UMBER, 240), width=outline_w)
    return Image.alpha_composite(canvas, layer)


def _draw_layered_ellipse(canvas: Image.Image, bbox: list[float], fill_rgb: tuple[int, int, int],
                          seed: int, outline_w: int = 3, lip: bool = True, shadow: bool = True) -> Image.Image:
    w, h = canvas.size
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse(bbox, fill=255)
    if shadow:
        canvas = _add_layer_shadow(canvas, mask, dx=4, dy=5, alpha=72)

    tex = _make_fibre_sheet(w, h, fill_rgb, seed, mottle=9, strands=40).convert("RGBA")
    if lip:
        lip_layer = Image.new("RGBA", (w, h), (*LIP, 0))
        lip_mask = ImageChops.subtract(mask, ImageChops.offset(mask, 3, 3))
        lip_layer.putalpha(lip_mask.point(lambda a: int(a * 0.58)))
        tex = Image.alpha_composite(tex, lip_layer)

    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    layer.paste(tex, (0, 0), mask)
    if outline_w > 0:
        ld = ImageDraw.Draw(layer)
        ld.ellipse(bbox, outline=(*UMBER, 235), width=outline_w)
    return Image.alpha_composite(canvas, layer)


def _finish_cutout(canvas_2x: Image.Image, out_size: tuple[int, int]) -> Image.Image:
    return canvas_2x.resize(out_size, Image.Resampling.LANCZOS)


def gen_ground_and_structures() -> None:
    # 1. Workshop seamless sunlit sage-parchment floor (512x512)
    floor = _make_fibre_sheet(512, 512, (199, 190, 150), seed=101, mottle=9, strands=220)
    fd = ImageDraw.Draw(floor)
    rng = random.Random(102)
    for _ in range(95):
        x = rng.randint(6, 505)
        y = rng.randint(6, 505)
        fd.ellipse([x - 1, y - 1, x + 1, y + 1], fill=(235, 224, 198))
    floor.save(PC_DIR / "workshop_floor_tile.png")

    # 2. Arena Blueprint Mat (1024x640) - printed into storybook paper page
    mat = _make_fibre_sheet(1024, 640, (207, 199, 159), seed=201, mottle=10, strands=360).convert("RGBA")
    md = ImageDraw.Draw(mat)
    # 3 hand-painted cream paper lane washes
    for lz in (128, 320, 512):
        lane = Image.new("RGBA", (1024, 640), (0, 0, 0, 0))
        ld = ImageDraw.Draw(lane)
        pts = []
        for x in range(0, 1025, 32):
            wob = math.sin(x * 0.015 + lz) * 9.0
            pts.append((x, lz - 52 + wob))
        for x in range(1024, -1, -32):
            wob = math.cos(x * 0.017 + lz) * 9.0
            pts.append((x, lz + 52 + wob))
        ld.polygon(pts, fill=(239, 225, 196, 175))
        lane = lane.filter(ImageFilter.GaussianBlur(radius=3.5))
        mat = Image.alpha_composite(mat, lane)

    md = ImageDraw.Draw(mat)
    # Subtle cream paper border + thin umber rule
    md.rectangle([6, 6, 1017, 633], outline=(*INK, 155), width=3)
    md.rectangle([12, 12, 1011, 627], outline=(*LIP, 165), width=2)
    # Ruler ticks along top and bottom edges
    for x in range(32, 1000, 32):
        th = 14 if (x // 32) % 4 == 0 else 8
        md.line([x, 12, x, 12 + th], fill=(*INK, 140), width=2)
        md.line([x, 627, x, 627 - th], fill=(*INK, 140), width=2)
    # Center origami fold crease & delicate printed compass ring
    cx, cy = 530, 320
    md.ellipse([cx - 108, cy - 108, cx + 108, cy + 108], outline=(*RUST, 120), width=4)
    md.ellipse([cx - 88, cy - 88, cx + 88, cy + 88], outline=(*INK, 110), width=2)
    md.polygon([(cx, cy - 96), (cx + 18, cy), (cx, cy + 96), (cx - 18, cy)], outline=(*INK, 95), width=2)
    md.polygon([(cx - 96, cy), (cx, cy + 18), (cx + 96, cy), (cx, cy - 18)], outline=(*INK, 95), width=2)
    # Subtle dashed deploy boundary at ~54% X
    for y in range(28, 612, 26):
        md.line([558, y, 558, y + 14], fill=(*INK, 120), width=3)
    mat.convert("RGB").save(PC_DIR / "arena_blueprint_mat.png")

    # 3. Printed Paper River Strip (512x128)
    riv = _make_fibre_sheet(512, 128, (200, 192, 152), seed=301, mottle=6, strands=80).convert("RGBA")
    rd = ImageDraw.Draw(riv)
    # Outer cream shoreline rim
    rd.rectangle([0, 18, 512, 110], fill=(*CREAM, 255))
    rd.rectangle([0, 24, 512, 104], fill=(79, 154, 148, 255))
    rd.rectangle([0, 40, 512, 88], fill=(60, 129, 126, 255))
    rd.line([0, 24, 512, 24], fill=(*INK, 175), width=2)
    rd.line([0, 104, 512, 104], fill=(*INK, 175), width=2)
    # Cream cut-paper ripple dashes
    rng = random.Random(302)
    for _ in range(28):
        rx = rng.randint(8, 480)
        ry = rng.randint(34, 94)
        rw = rng.randint(14, 34)
        rd.line([rx, ry, rx + rw, ry], fill=(242, 234, 212, 200), width=3)
    riv.save(PC_DIR / "paper_river_strip.png")

    # 4. Cottage Wall (512x512)
    cw = _make_fibre_sheet(512, 512, (238, 224, 196), seed=401, mottle=10, strands=180)
    cwd = ImageDraw.Draw(cw)
    # Timber framing & stone base
    cwd.rectangle([0, 420, 512, 512], fill=(166, 144, 114), outline=INK, width=4)
    for bx in (0, 240, 484):
        cwd.rectangle([bx, 0, bx + 28, 430], fill=(154, 110, 72), outline=INK, width=4)
    cwd.rectangle([0, 0, 512, 30], fill=(154, 110, 72), outline=INK, width=4)
    cwd.rectangle([0, 230, 512, 256], fill=(154, 110, 72), outline=INK, width=4)
    # Warm glowing paper windows
    for wx, wy in [(84, 88), (324, 88), (84, 290), (324, 290)]:
        cwd.rectangle([wx - 8, wy - 8, wx + 104, wy + 104], fill=(138, 92, 58), outline=INK, width=4)
        cwd.rectangle([wx, wy, wx + 96, wy + 96], fill=(255, 198, 92), outline=INK, width=3)
        cwd.line([wx + 48, wy, wx + 48, wy + 96], fill=INK, width=5)
        cwd.line([wx, wy + 48, wx + 96, wy + 48], fill=INK, width=5)
    cw.save(PC_DIR / "card_cottage_wall.png")

    # 5. Cottage Scalloped Roof (512x512)
    rf = Image.new("RGBA", (512, 512), (*RUST, 255))
    shingle_cols = [(185, 96, 63), (201, 112, 74), (214, 152, 68), (176, 86, 56)]
    for row_i, ry in enumerate(range(-16, 512, 56)):
        row_img = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
        rmask = Image.new("L", (512, 512), 0)
        rmd = ImageDraw.Draw(rmask)
        off = 28 if row_i % 2 else 0
        for sx in range(-32 + off, 544, 56):
            rmd.chord([sx, ry, sx + 58, ry + 64], 0, 180, fill=255)
            rmd.rectangle([sx, ry, sx + 58, ry + 32], fill=255)
        rf = _add_layer_shadow(rf, rmask, dx=2, dy=5, alpha=82)
        col = shingle_cols[row_i % len(shingle_cols)]
        ftex = _make_fibre_sheet(512, 512, col, seed=500 + row_i, mottle=8, strands=50).convert("RGBA")
        row_img.paste(ftex, (0, 0), rmask)
        rd2 = ImageDraw.Draw(row_img)
        for sx in range(-32 + off, 544, 56):
            rd2.arc([sx, ry, sx + 58, ry + 64], 0, 180, fill=(*UMBER, 220), width=3)
            rd2.arc([sx + 2, ry - 2, sx + 56, ry + 60], 15, 165, fill=(*LIP, 110), width=2)
        rf = Image.alpha_composite(rf, row_img)
    rf.convert("RGB").save(PC_DIR / "card_cottage_roof.png")

    # 6. Timber Bridge Planks (512x512)
    tb = _make_fibre_sheet(512, 512, (202, 158, 108), seed=601, mottle=10, strands=180)
    tbd = ImageDraw.Draw(tb)
    for py in range(0, 512, 64):
        tbd.rectangle([0, py, 512, py + 62], outline=INK, width=4)
        tbd.line([4, py + 4, 508, py + 4], fill=LIP, width=2)
        for rx in (24, 488):
            tbd.ellipse([rx - 4, py + 27, rx + 4, py + 35], fill=UMBER)
    tb.save(PC_DIR / "card_timber_bridge.png")

    # 7. Harmonized Crates, Containers & Hab Wall
    crate = _make_fibre_sheet(512, 512, KRAFT, seed=701, mottle=10, strands=160)
    cd = ImageDraw.Draw(crate)
    cd.rectangle([10, 10, 502, 502], outline=INK, width=8)
    cd.rectangle([38, 38, 474, 474], fill=(214, 182, 134), outline=INK, width=6)
    cd.line([38, 38, 474, 474], fill=INK, width=14)
    cd.line([474, 38, 38, 474], fill=INK, width=14)
    cd.line([42, 34, 470, 462], fill=LIP, width=3)
    crate.save(PC_DIR / "card_cargo_crate.png")

    for fname, base, accent in [
        ("card_container_teal.png", TEAL, OCHRE),
        ("card_container_orange.png", RUST, CREAM),
        ("card_hab_wall.png", CREAM, TEAL),
    ]:
        im = _make_fibre_sheet(512, 512, base, seed=710 + len(fname), mottle=10, strands=160)
        imd = ImageDraw.Draw(im)
        imd.rectangle([8, 8, 504, 504], outline=INK, width=8)
        imd.rectangle([28, 28, 484, 72], fill=accent, outline=INK, width=4)
        imd.rectangle([28, 440, 484, 484], fill=accent, outline=INK, width=4)
        for vx in range(64, 460, 48):
            imd.line([vx, 92, vx, 420], fill=INK, width=5)
            imd.line([vx + 3, 92, vx + 3, 420], fill=LIP, width=2)
        im.save(PC_DIR / fname)


def gen_props() -> None:
    PROPS_DIR.mkdir(parents=True, exist_ok=True)
    S = 2  # 2x supersample for smooth die-cut alpha edges

    # 1. Autumn Tree (256x320)
    w, h = 256 * S, 320 * S
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    c = _draw_layered_poly(c, [(216, 632), (296, 632), (278, 320), (234, 320)], (126, 78, 52), 801, outline_w=5)
    c = _draw_layered_poly(c, [(246, 440), (165, 310), (185, 295), (255, 415)], (126, 78, 52), 802, outline_w=4, shadow=False)
    c = _draw_layered_poly(c, [(266, 420), (350, 300), (332, 285), (256, 395)], (126, 78, 52), 803, outline_w=4, shadow=False)
    lobes = [
        ([76, 130, 290, 355], (196, 108, 60)),
        ([220, 125, 438, 350], (217, 152, 62)),
        ([120, 42, 392, 295], (217, 164, 65)),
    ]
    for idx, (bb, col) in enumerate(lobes):
        c = _draw_layered_ellipse(c, bb, col, 810 + idx, outline_w=5)
    # 18 countable contrasting terracotta & ochre leaves
    rng = random.Random(820)
    for li in range(18):
        lx = rng.randint(120, 385)
        ly = rng.randint(75, 310)
        ang = rng.uniform(0, math.tau)
        p = [
            (lx + math.cos(ang) * 20, ly + math.sin(ang) * 20),
            (lx + math.cos(ang + 1.8) * 11, ly + math.sin(ang + 1.8) * 11),
            (lx - math.cos(ang) * 20, ly - math.sin(ang) * 20),
            (lx + math.cos(ang - 1.8) * 11, ly + math.sin(ang - 1.8) * 11),
        ]
        lcol = RUST if li % 3 != 0 else SAGE
        c = _draw_layered_poly(c, p, lcol, 830 + li, outline_w=2, lip=True, shadow=True)
    _finish_cutout(c, (256, 320)).save(PROPS_DIR / "tree_autumn.png")

    # 2. Pine Tree (256x320)
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    c = _draw_layered_poly(c, [(222, 632), (290, 632), (274, 460), (238, 460)], (108, 68, 46), 850, outline_w=5)
    tiers = [
        (490, 320, 185, PINE),
        (375, 200, 148, (96, 124, 82)),
        (255, 95, 110, (118, 144, 92)),
        (145, 22, 68, SAGE),
    ]
    for idx, (yb, yt, hw, col) in enumerate(tiers):
        pts = [(256, yt), (256 + hw, yb - 16), (256 + hw * 0.55, yb + 8),
               (256, yb - 6), (256 - hw * 0.55, yb + 8), (256 - hw, yb - 16)]
        c = _draw_layered_poly(c, pts, col, 860 + idx, outline_w=5)
    _finish_cutout(c, (256, 320)).save(PROPS_DIR / "tree_pine.png")

    # 3. Blossom Tree (256x320)
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    c = _draw_layered_poly(c, [(220, 632), (292, 632), (274, 330), (238, 330)], (126, 78, 52), 870, outline_w=5)
    for idx, (bb, col) in enumerate([
        ([80, 140, 295, 360], ROSE),
        ([215, 135, 435, 355], (232, 198, 178)),
        ([125, 48, 388, 298], (218, 146, 132)),
    ]):
        c = _draw_layered_ellipse(c, bb, col, 875 + idx, outline_w=5)
    rng = random.Random(880)
    for fi in range(16):
        fx = rng.randint(120, 390)
        fy = rng.randint(75, 310)
        c = _draw_layered_ellipse(c, [fx - 13, fy - 13, fx + 13, fy + 13], CREAM, 890 + fi, outline_w=2)
    _finish_cutout(c, (256, 320)).save(PROPS_DIR / "tree_blossom.png")

    # 4. Flowering Bush (256x160)
    w, h = 256 * S, 160 * S
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for idx, (bb, col) in enumerate([
        ([34, 110, 230, 312], PINE),
        ([282, 110, 478, 312], SAGE),
        ([125, 58, 385, 312], TEAL),
    ]):
        c = _draw_layered_ellipse(c, bb, col, 900 + idx, outline_w=5)
    for fi, (fx, fy, col) in enumerate([(140, 190, OCHRE), (245, 145, CREAM), (350, 195, RUST), (205, 225, CREAM), (305, 230, OCHRE)]):
        c = _draw_layered_ellipse(c, [fx - 22, fy - 22, fx + 22, fy + 22], col, 910 + fi, outline_w=3)
    _finish_cutout(c, (256, 160)).save(PROPS_DIR / "bush_flowers.png")

    # 5. Rock Cluster (256x160)
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    c = _draw_layered_poly(c, [(42, 312), (96, 150), (218, 108), (318, 168), (344, 312)], (146, 128, 106), 920, outline_w=5)
    c = _draw_layered_poly(c, [(260, 312), (312, 165), (412, 150), (470, 312)], (124, 106, 86), 921, outline_w=5)
    _finish_cutout(c, (256, 160)).save(PROPS_DIR / "rock_cluster.png")

    # 6. Picket Fence (256x140)
    w, h = 256 * S, 140 * S
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    c = _draw_layered_poly(c, [(20, 120), (492, 120), (492, 155), (20, 155)], KRAFT, 930, outline_w=4, shadow=False)
    c = _draw_layered_poly(c, [(20, 210), (492, 210), (492, 245), (20, 245)], KRAFT, 931, outline_w=4, shadow=False)
    for pi, px in enumerate(range(36, 480, 74)):
        pts = [(px, 276), (px, 78), (px + 24, 34), (px + 48, 78), (px + 48, 276)]
        c = _draw_layered_poly(c, pts, CREAM, 932 + pi, outline_w=4)
    _finish_cutout(c, (256, 140)).save(PROPS_DIR / "fence_picket.png")

    # 7. Signpost (192x224)
    w, h = 192 * S, 224 * S
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    c = _draw_layered_poly(c, [(172, 440), (212, 440), (208, 36), (176, 36)], (138, 92, 58), 940, outline_w=5)
    c = _draw_layered_poly(c, [(68, 72), (308, 72), (350, 108), (308, 144), (68, 144)], OCHRE, 941, outline_w=5)
    c = _draw_layered_poly(c, [(320, 166), (82, 166), (40, 202), (82, 238), (320, 238)], RUST, 942, outline_w=5)
    _finish_cutout(c, (192, 224)).save(PROPS_DIR / "signpost.png")

    # 8. Paper Roll Stack (256x160)
    w, h = 256 * S, 160 * S
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for idx, (bb, col) in enumerate([
        ([48, 180, 228, 312], CREAM),
        ([232, 175, 456, 312], TEAL),
        ([128, 78, 358, 212], OCHRE),
    ]):
        c = _draw_layered_poly(c, [(bb[0], bb[3]), (bb[0], bb[1]), (bb[2], bb[1]), (bb[2], bb[3])], col, 950 + idx, outline_w=5)
    _finish_cutout(c, (256, 160)).save(PROPS_DIR / "paper_roll_stack.png")

    # 9. Nested Curved Hill Sails (320x180)
    w, h = 320 * S, 180 * S
    for name, col, seed in [
        ("hill_sail_front.png", OCHRE, 960),
        ("hill_sail_mid.png", SAGE, 961),
        ("hill_sail_back.png", PINE, 962),
    ]:
        c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        pts = [(24, h - 6)]
        for x in range(24, w - 23, 24):
            t = (x - 24) / float(w - 48)
            y = h - 6 - math.sin(t * math.pi) * (h * 0.78)
            pts.append((x, y))
        pts.append((w - 24, h - 6))
        c = _draw_layered_poly(c, pts, col, seed, outline_w=5, shadow=False)
        _finish_cutout(c, (320, 180)).save(PROPS_DIR / name)

    # 10. Soft Contact Shadow (128x128)
    sh = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    for r in range(52, 4, -2):
        a = int(145 * ((1.0 - (r / 52.0)) ** 1.6))
        sd.ellipse([64 - r, 64 - r, 64 + r, 64 + r], fill=(74, 40, 16, a))
    sh = sh.filter(ImageFilter.GaussianBlur(radius=5.0))
    sh.save(PROPS_DIR / "soft_contact_shadow.png")

    # 11. Printed Terrain Emblems (256x256)
    for fname, base_col, ring_col, motif in [
        ("terrain_glue_pad.png", (236, 206, 132), OCHRE, "glue"),
        ("terrain_magnet_pad.png", (164, 208, 204), RUST, "magnet"),
    ]:
        c = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        c = _draw_layered_ellipse(c, [18, 18, 238, 238], base_col, 970, outline_w=4, lip=True, shadow=False)
        d = ImageDraw.Draw(c)
        d.ellipse([34, 34, 222, 222], outline=(*ring_col, 220), width=5)
        if motif == "glue":
            d.ellipse([86, 86, 170, 170], fill=(*CREAM, 230), outline=(*INK, 210), width=3)
            d.ellipse([104, 104, 152, 152], fill=(*OCHRE, 230), outline=(*INK, 180), width=2)
        else:
            d.arc([76, 76, 180, 180], 180, 360, fill=(*RUST, 245), width=18)
            d.rectangle([76, 128, 94, 170], fill=(*CREAM, 245), outline=(*INK, 210), width=2)
            d.rectangle([162, 128, 180, 170], fill=(*CREAM, 245), outline=(*INK, 210), width=2)
        c.save(PROPS_DIR / fname)


def main() -> None:
    PC_DIR.mkdir(parents=True, exist_ok=True)
    PROPS_DIR.mkdir(parents=True, exist_ok=True)
    gen_ground_and_structures()
    gen_props()
    print(f"GENERATED_WORLD_ASSETS props={len(list(PROPS_DIR.glob('*.png')))}")


if __name__ == "__main__":
    main()
