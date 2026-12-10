"""Generate Paper Trails-authentic layered paper-collage 2D textures & cutout props
for Clawmancer (no harsh black outlines; uses soft drop shadows, cream cut-lips,
laid paper grain, and watercolor mottle).
"""
import math
import random
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
PC_DIR = ROOT / "godot" / "assets" / "pc_v2"
PROPS_DIR = PC_DIR / "props"
PROPS_DIR.mkdir(parents=True, exist_ok=True)

UMBER = (72, 48, 30)       # soft warm shadow tint (never black outline)
CREAM_LIP = (252, 245, 229)  # lit-side die-cut paper bevel


def make_paper_sheet(w: int, h: int, base_rgb: tuple[int, int, int], seed: int,
                     mottle: int = 10, fibres: int = 120, laid: bool = True) -> Image.Image:
    rng = random.Random(seed)
    img = Image.new("RGB", (w, h), base_rgb)

    # Watercolor cloud mottle
    cw, ch = max(8, w // 14), max(8, h // 14)
    cloud = Image.new("RGB", (cw, ch), base_rgb)
    cd = ImageDraw.Draw(cloud)
    for _ in range(48):
        cx = rng.randint(0, cw - 1)
        cy = rng.randint(0, ch - 1)
        r = rng.randint(2, max(3, cw // 3))
        d = rng.randint(-mottle, mottle)
        col = tuple(max(16, min(246, c + d)) for c in base_rgb)
        cd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col)
    cloud = cloud.filter(ImageFilter.GaussianBlur(radius=2.4)).resize((w, h), Image.Resampling.BILINEAR)
    img = Image.blend(img, cloud, 0.50)

    d = ImageDraw.Draw(img)
    if laid:
        for y in range(0, h, 4):
            sh = -3 if (y // 4) % 2 == 0 else 3
            col = tuple(max(16, min(246, c + sh)) for c in base_rgb)
            d.line([(0, y), (w, y)], fill=col, width=1)
        for x in range(16, w, 48):
            col = tuple(max(16, min(246, c - 4)) for c in base_rgb)
            d.line([(x, 0), (x, h)], fill=col, width=1)

    for _ in range(fibres):
        x0 = rng.randint(0, w - 1)
        y0 = rng.randint(0, h - 1)
        ang = rng.uniform(0, math.tau)
        ln = rng.uniform(4.0, 14.0)
        x1 = x0 + math.cos(ang) * ln
        y1 = y0 + math.sin(ang) * ln
        sh = rng.choice([-10, -6, 6, 9])
        col = tuple(max(16, min(246, c + sh)) for c in base_rgb)
        d.line([(x0, y0), (x1, y1)], fill=col, width=1)

    for _ in range((w * h) // 520):
        px = rng.randint(0, w - 1)
        py = rng.randint(0, h - 1)
        sh = rng.choice([-10, 8])
        col = tuple(max(16, min(246, c + sh)) for c in base_rgb)
        d.point((px, py), fill=col)
    return img


def _add_drop_shadow(canvas: Image.Image, mask: Image.Image, dx: int = 5, dy: int = 6,
                     blur: float = 3.2, alpha: int = 76) -> Image.Image:
    sh = Image.new("RGBA", canvas.size, (*UMBER, 0))
    sh.putalpha(mask.point(lambda a: int(a * (alpha / 255.0))))
    sh_off = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    sh_off.paste(sh, (dx, dy))
    sh_off = sh_off.filter(ImageFilter.GaussianBlur(radius=blur))
    return Image.alpha_composite(canvas, sh_off)


def _paste_paper_mask(canvas: Image.Image, mask: Image.Image, fill_rgb: tuple[int, int, int],
                      seed: int, lip: bool = True, shadow: bool = True,
                      dx: int = 4, dy: int = 5, lip_alpha: float = 0.65) -> Image.Image:
    w, h = canvas.size
    if shadow:
        canvas = _add_drop_shadow(canvas, mask, dx=dx, dy=dy, blur=3.0, alpha=72)

    tex = make_paper_sheet(w, h, fill_rgb, seed, mottle=10, fibres=90, laid=True).convert("RGBA")
    if lip:
        lip_layer = Image.new("RGBA", (w, h), (*CREAM_LIP, 0))
        lip_mask = ImageChops.subtract(mask, ImageChops.offset(mask, 2, 3))
        lip_layer.putalpha(lip_mask.point(lambda a: int(a * lip_alpha)))
        tex = Image.alpha_composite(tex, lip_layer)
        # Very subtle warm edge shade on bottom-right so layered paper reads crisp without black lines
        shade_layer = Image.new("RGBA", (w, h), (*UMBER, 0))
        shade_mask = ImageChops.subtract(mask, ImageChops.offset(mask, -2, -2))
        shade_layer.putalpha(shade_mask.point(lambda a: int(a * 0.24)))
        tex = Image.alpha_composite(tex, shade_layer)

    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    layer.paste(tex, (0, 0), mask)
    return Image.alpha_composite(canvas, layer)


def draw_paper_poly(canvas: Image.Image, pts: list[tuple[float, float]], fill_rgb: tuple[int, int, int],
                    seed: int, lip: bool = True, shadow: bool = True, dx: int = 4, dy: int = 5) -> Image.Image:
    mask = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    return _paste_paper_mask(canvas, mask, fill_rgb, seed, lip=lip, shadow=shadow, dx=dx, dy=dy)


def draw_paper_ellipse(canvas: Image.Image, bbox: list[float], fill_rgb: tuple[int, int, int],
                       seed: int, lip: bool = True, shadow: bool = True, dx: int = 4, dy: int = 5) -> Image.Image:
    mask = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(mask).ellipse(bbox, fill=255)
    return _paste_paper_mask(canvas, mask, fill_rgb, seed, lip=lip, shadow=shadow, dx=dx, dy=dy)


def draw_paper_rounded_rect(canvas: Image.Image, bbox: list[float], radius: int,
                            fill_rgb: tuple[int, int, int], seed: int,
                            lip: bool = True, shadow: bool = True) -> Image.Image:
    mask = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(bbox, radius=radius, fill=255)
    return _paste_paper_mask(canvas, mask, fill_rgb, seed, lip=lip, shadow=shadow)


def add_cream_cutout_border(img: Image.Image, pad_px: int = 3) -> Image.Image:
    """Paper Trails die-cut cream paper margin around non-transparent silhouette."""
    alpha = img.split()[3]
    expanded = alpha.filter(ImageFilter.MaxFilter(pad_px * 2 + 1))
    border = Image.new("RGBA", img.size, (248, 240, 222, 0))
    border.putalpha(expanded.point(lambda a: 235 if a > 120 else 0))
    return Image.alpha_composite(border, img)


# ==============================================================================
# 1. WORLD & SURFACE TEXTURES (pc_v2/)
# ==============================================================================
def build_surface_textures() -> None:
    # A. workshop_floor_tile.png — Warm Paper Trails Sage Meadow with tiny paper grass & clover
    meadow = make_paper_sheet(512, 512, (148, 165, 118), seed=101, mottle=11, fibres=280)
    rng = random.Random(102)
    md = ImageDraw.Draw(meadow)
    for _ in range(32):
        cx, cy = rng.randint(0, 511), rng.randint(0, 511)
        rx, ry = rng.randint(24, 72), rng.randint(18, 56)
        col = rng.choice([(138, 155, 108), (158, 174, 128), (144, 162, 114)])
        md.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=col)
    meadow = meadow.filter(ImageFilter.GaussianBlur(radius=6.0))
    tooth = make_paper_sheet(512, 512, (148, 165, 118), seed=103, mottle=6, fibres=240)
    meadow = Image.blend(meadow, tooth, 0.45)
    md = ImageDraw.Draw(meadow)
    for _ in range(130):
        gx, gy = rng.randint(10, 502), rng.randint(10, 502)
        col = rng.choice([(120, 140, 92), (170, 184, 138)])
        md.line([(gx, gy), (gx - 2, gy - 6)], fill=col, width=1)
        md.line([(gx, gy), (gx + 2, gy - 5)], fill=col, width=1)
    for _ in range(28):
        fx, fy = rng.randint(14, 498), rng.randint(14, 498)
        fcol = rng.choice([(242, 232, 206), (232, 194, 108), (218, 152, 138)])
        md.ellipse([fx - 2, fy - 2, fx + 2, fy + 2], fill=fcol)
    meadow.save(PC_DIR / "workshop_floor_tile.png")

    # B. arena_blueprint_mat.png — Oatmeal Linen Drafting Mat with Kraft Border & Paper Tape Corners
    W, H = 1024, 640
    mat = make_paper_sheet(W, H, (226, 216, 194), seed=201, mottle=8, fibres=420)
    ad = ImageDraw.Draw(mat)
    ad.rectangle([14, 14, W - 15, H - 15], outline=(172, 144, 108), width=5)
    ad.rectangle([28, 28, W - 29, H - 29], outline=(144, 118, 86), width=2)
    grid_col = (200, 188, 164)
    for gx in range(64, W - 32, 64):
        ad.line([(gx, 30), (gx, H - 30)], fill=grid_col, width=1)
    for gy in range(64, H - 32, 64):
        ad.line([(30, gy), (W - 30, gy)], fill=grid_col, width=1)
    # Center fold crease
    ad.line([(W // 2, 28), (W // 2, H - 28)], fill=(180, 158, 128), width=2)
    ad.line([(W // 2 + 2, 28), (W // 2 + 2, H - 28)], fill=(238, 230, 212), width=1)
    # Minimalist drafting ruler ticks
    tick_col = (134, 110, 84)
    for tx in range(48, W - 32, 32):
        tl = 14 if tx % 128 == 0 else 7
        ad.line([(tx, 28), (tx, 28 + tl)], fill=tick_col, width=2 if tl > 10 else 1)
        ad.line([(tx, H - 28), (tx, H - 28 - tl)], fill=tick_col, width=2 if tl > 10 else 1)
    # Center compass rose
    cx, cy = W // 2, H // 2
    ad.ellipse([cx - 88, cy - 88, cx + 88, cy + 88], outline=(176, 122, 88), width=3)
    ad.ellipse([cx - 74, cy - 74, cx + 74, cy + 74], outline=(156, 136, 108), width=1)
    pts = []
    for i in range(8):
        ang = i * math.pi / 4.0 - math.pi / 2.0
        r = 72 if i % 2 == 0 else 18
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    ad.polygon(pts, fill=(216, 200, 174), outline=(158, 116, 86))
    for (x0, y0, dx, dy) in [(28, 28, 30, 30), (W - 28, 28, -30, 30), (28, H - 28, 30, -30), (W - 28, H - 28, -30, -30)]:
        ad.polygon([(x0, y0), (x0 + dx, y0), (x0, y0 + dy)], fill=(196, 168, 128), outline=(146, 118, 86))
    mat.save(PC_DIR / "arena_blueprint_mat.png")

    # C. card_timber_bridge.png
    timber = make_paper_sheet(256, 256, (174, 138, 100), seed=301, mottle=10, fibres=150)
    td = ImageDraw.Draw(timber)
    for y in range(0, 256, 32):
        td.line([(0, y), (255, y)], fill=(134, 102, 70), width=2)
        td.line([(0, y + 2), (255, y + 2)], fill=(194, 160, 122), width=1)
        for nx in [24, 112, 200]:
            td.ellipse([nx - 2, y + 14, nx + 2, y + 18], fill=(116, 86, 58))
    timber.save(PC_DIR / "card_timber_bridge.png")

    # D. card_cottage_wall.png — Warm Cotton Plaster
    wall = make_paper_sheet(256, 256, (236, 226, 206), seed=302, mottle=8, fibres=140)
    wall.save(PC_DIR / "card_cottage_wall.png")

    # E. card_cottage_roof.png — Scalloped Terracotta Paper Shingles
    roof = Image.new("RGBA", (256, 256), (168, 88, 62, 255))
    shingle_cols = [(186, 102, 74), (196, 112, 82), (176, 94, 66)]
    for row in range(6):
        y0 = row * 44 - 8
        off = 24 if row % 2 == 1 else 0
        for col_i in range(-1, 7):
            x0 = col_i * 44 + off
            roof = draw_paper_rounded_rect(
                roof, [x0, y0, x0 + 42, y0 + 48], 14,
                shingle_cols[(row + col_i) % len(shingle_cols)],
                seed=310 + row * 11 + col_i, lip=True, shadow=True
            )
    roof.convert("RGB").save(PC_DIR / "card_cottage_roof.png")

    # F. Crates & Containers
    kraft = make_paper_sheet(256, 256, (192, 158, 114), seed=304, mottle=9, fibres=150)
    kraft.save(PC_DIR / "card_cargo_crate.png")

    orange = make_paper_sheet(256, 256, (196, 114, 78), seed=305, mottle=8, fibres=120)
    od = ImageDraw.Draw(orange)
    for x in range(0, 256, 18):
        od.line([(x, 0), (x, 255)], fill=(164, 88, 56), width=2)
        od.line([(x + 3, 0), (x + 3, 255)], fill=(214, 134, 98), width=1)
    orange.save(PC_DIR / "card_container_orange.png")

    teal = make_paper_sheet(256, 256, (104, 148, 142), seed=306, mottle=8, fibres=120)
    td2 = ImageDraw.Draw(teal)
    for x in range(0, 256, 18):
        td2.line([(x, 0), (x, 255)], fill=(80, 120, 116), width=2)
        td2.line([(x + 3, 0), (x + 3, 255)], fill=(126, 170, 164), width=1)
    teal.save(PC_DIR / "card_container_teal.png")

    river = make_paper_sheet(512, 128, (96, 156, 152), seed=307, mottle=10, fibres=160, laid=False)
    river.save(PC_DIR / "paper_river_strip.png")


# ==============================================================================
# 2. CUTOUT PROPS (pc_v2/props/) — Paper Trails Layered Collage Style
# ==============================================================================
def build_tree_autumn() -> None:
    W, H = 384, 480
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Trunk & branches
    c = draw_paper_poly(c, [(172, 468), (212, 468), (202, 248), (182, 248)], (126, 86, 56), 401)
    c = draw_paper_poly(c, [(188, 315), (126, 232), (140, 222), (194, 294)], (118, 78, 50), 402)
    c = draw_paper_poly(c, [(196, 296), (258, 224), (246, 212), (190, 276)], (118, 78, 50), 403)
    # Layered autumn foliage clusters (warm terracotta, ochre, amber, russet)
    clusters = [
        ([88, 126, 296, 304], (182, 86, 54), 404),
        ([48, 146, 210, 292], (204, 108, 62), 405),
        ([172, 142, 336, 292], (192, 96, 58), 406),
        ([102, 58, 282, 222], (218, 146, 66), 407),
        ([64, 102, 206, 230], (224, 168, 78), 408),
        ([178, 96, 318, 226], (212, 128, 64), 409),
        ([132, 32, 252, 146], (228, 178, 86), 410),
        ([124, 122, 260, 242], (214, 134, 68), 411),
    ]
    for bbox, col, sd in clusters:
        c = draw_paper_ellipse(c, bbox, col, sd)
    # Delicate leaf vein/speck highlights
    rng = random.Random(412)
    d = ImageDraw.Draw(c)
    for _ in range(28):
        lx, ly = rng.randint(92, 292), rng.randint(68, 256)
        if c.getpixel((lx, ly))[3] > 200:
            col = rng.choice([(242, 214, 142, 220), (168, 74, 46, 190)])
            d.ellipse([lx - 4, ly - 2, lx + 4, ly + 2], fill=col)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "tree_autumn.png")


def build_tree_blossom() -> None:
    W, H = 384, 480
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    c = draw_paper_poly(c, [(174, 468), (210, 468), (200, 248), (184, 248)], (134, 96, 72), 421)
    c = draw_paper_poly(c, [(188, 312), (128, 232), (140, 222), (194, 294)], (124, 88, 66), 422)
    c = draw_paper_poly(c, [(196, 298), (254, 226), (242, 214), (190, 278)], (124, 88, 66), 423)
    clusters = [
        ([84, 128, 300, 304], (212, 138, 142), 424),
        ([46, 148, 206, 290], (224, 156, 156), 425),
        ([178, 144, 338, 290], (218, 148, 150), 426),
        ([100, 60, 284, 224], (234, 182, 178), 427),
        ([66, 102, 206, 226], (240, 198, 192), 428),
        ([178, 98, 318, 224], (230, 172, 170), 429),
        ([130, 34, 254, 148], (244, 216, 206), 430),
    ]
    for bbox, col, sd in clusters:
        c = draw_paper_ellipse(c, bbox, col, sd)
    rng = random.Random(431)
    d = ImageDraw.Draw(c)
    for _ in range(36):
        lx, ly = rng.randint(86, 298), rng.randint(64, 260)
        if c.getpixel((lx, ly))[3] > 200:
            col = rng.choice([(252, 240, 232, 235), (214, 126, 132, 210)])
            d.ellipse([lx - 4, ly - 4, lx + 4, ly + 4], fill=col)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "tree_blossom.png")


def build_tree_pine() -> None:
    W, H = 360, 480
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    c = draw_paper_poly(c, [(160, 468), (200, 468), (194, 320), (166, 320)], (118, 82, 56), 441)
    tiers = [
        ([(48, 384), (312, 384), (180, 214)], (68, 102, 74), 442),
        ([(66, 306), (294, 306), (180, 148)], (84, 120, 86), 443),
        ([(86, 230), (274, 230), (180, 90)], (100, 138, 98), 444),
        ([(110, 152), (250, 152), (180, 36)], (118, 156, 110), 445),
    ]
    for pts, col, sd in tiers:
        c = draw_paper_poly(c, pts, col, sd)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "tree_pine.png")


def build_bush_flowers() -> None:
    W, H = 384, 240
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    puffs = [
        ([24, 88, 176, 224], (92, 126, 82), 451),
        ([208, 88, 360, 224], (98, 132, 86), 452),
        ([94, 38, 290, 218], (116, 148, 98), 453),
        ([64, 72, 214, 216], (126, 158, 106), 454),
        ([170, 72, 320, 216], (122, 154, 102), 455),
    ]
    for bbox, col, sd in puffs:
        c = draw_paper_ellipse(c, bbox, col, sd)
    # Paper cutout blossoms on top
    flowers = [
        (110, 124, (242, 230, 198)),
        (188, 92, (226, 132, 106)),
        (256, 128, (236, 186, 86)),
        (146, 162, (232, 148, 126)),
        (224, 164, (242, 230, 198)),
        (292, 152, (226, 132, 106)),
    ]
    for i, (fx, fy, fcol) in enumerate(flowers):
        c = draw_paper_ellipse(c, [fx - 13, fy - 13, fx + 13, fy + 13], fcol, 460 + i, dx=2, dy=3)
        c = draw_paper_ellipse(c, [fx - 5, fy - 5, fx + 5, fy + 5], (216, 156, 64), 470 + i, lip=False, shadow=False)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "bush_flowers.png")


def build_flower_patch() -> None:
    W, H = 320, 220
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Leaf rosette base
    leaves = [
        ([34, 118, 148, 196], (102, 136, 86), 481),
        ([172, 118, 286, 196], (108, 142, 90), 482),
        ([92, 98, 228, 194], (122, 156, 100), 483),
    ]
    for bbox, col, sd in leaves:
        c = draw_paper_ellipse(c, bbox, col, sd)
    # Stems + colorful paper blooms
    d = ImageDraw.Draw(c)
    stems = [(96, 152, 82, 74), (160, 148, 160, 56), (224, 152, 238, 78)]
    for x0, y0, x1, y1 in stems:
        d.line([(x0, y0), (x1, y1)], fill=(96, 128, 78, 255), width=6)
    blooms = [
        (82, 74, 24, (230, 136, 114)),
        (160, 56, 28, (244, 224, 164)),
        (238, 78, 24, (226, 174, 178)),
    ]
    for i, (bx, by, r, col) in enumerate(blooms):
        c = draw_paper_ellipse(c, [bx - r, by - r, bx + r, by + r], col, 485 + i, dx=3, dy=4)
        c = draw_paper_ellipse(c, [bx - 8, by - 8, bx + 8, by + 8], (212, 144, 58), 490 + i, lip=False, shadow=False)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "flower_patch.png")


def build_mushroom_cluster() -> None:
    W, H = 280, 240
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Moss base
    c = draw_paper_ellipse(c, [36, 166, 244, 224], (112, 146, 94), 501)
    # Small left mushroom
    c = draw_paper_rounded_rect(c, [68, 128, 96, 190], 8, (236, 224, 198), 502)
    c = draw_paper_ellipse(c, [44, 96, 120, 146], (204, 94, 72), 503)
    # Main tall mushroom
    c = draw_paper_rounded_rect(c, [132, 92, 172, 194], 12, (242, 232, 208), 504)
    c = draw_paper_ellipse(c, [94, 42, 210, 116], (212, 102, 76), 505)
    # Right mini mushroom
    c = draw_paper_rounded_rect(c, [196, 144, 218, 192], 6, (236, 224, 198), 506)
    c = draw_paper_ellipse(c, [178, 122, 236, 158], (218, 152, 78), 507)
    # Cream spots
    spots = [(126, 68, 8), (156, 56, 10), (182, 76, 7), (76, 114, 6), (206, 136, 5)]
    for i, (sx, sy, sr) in enumerate(spots):
        c = draw_paper_ellipse(c, [sx - sr, sy - sr, sx + sr, sy + sr], (248, 240, 222), 510 + i, lip=False, shadow=False)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "mushroom_cluster.png")


def build_rock_cluster() -> None:
    W, H = 320, 220
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    c = draw_paper_poly(c, [(26, 188), (74, 104), (168, 92), (208, 188)], (152, 144, 130), 521)
    c = draw_paper_poly(c, [(136, 192), (182, 66), (264, 86), (296, 192)], (170, 162, 148), 522)
    c = draw_paper_poly(c, [(82, 196), (118, 134), (196, 138), (222, 196)], (184, 176, 162), 523)
    # Moss patch on rock
    c = draw_paper_ellipse(c, [154, 118, 224, 160], (116, 146, 94), 524, dx=2, dy=3)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "rock_cluster.png")


def build_fence_picket() -> None:
    W, H = 384, 220
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Horizontal rails
    c = draw_paper_rounded_rect(c, [16, 72, 368, 96], 4, (166, 128, 86), 531)
    c = draw_paper_rounded_rect(c, [16, 146, 368, 170], 4, (158, 120, 80), 532)
    # 5 pointed paper pickets
    for i in range(5):
        px = 36 + i * 74
        pts = [(px, 206), (px + 40, 206), (px + 40, 52), (px + 20, 24), (px, 52)]
        c = draw_paper_poly(c, pts, (194, 158, 112), 535 + i)
    # Vine leaf detail
    c = draw_paper_ellipse(c, [18, 136, 92, 192], (112, 144, 92), 541)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "fence_picket.png")


def build_signpost() -> None:
    W, H = 260, 320
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    c = draw_paper_rounded_rect(c, [114, 44, 146, 304], 6, (132, 92, 60), 551)
    c = draw_paper_poly(c, [(46, 62), (206, 62), (234, 88), (206, 114), (46, 114)], (216, 166, 76), 552)
    c = draw_paper_poly(c, [(214, 132), (56, 132), (28, 158), (56, 184), (214, 184)], (200, 108, 76), 553)
    c = draw_paper_ellipse(c, [76, 266, 184, 308], (114, 146, 92), 554)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "signpost.png")


def build_paper_roll_stack() -> None:
    W, H = 320, 220
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rolls = [
        ([32, 118, 162, 202], (224, 212, 186), (176, 158, 128), 561),
        ([156, 118, 286, 202], (118, 158, 150), (88, 124, 118), 562),
        ([94, 48, 224, 132], (208, 152, 112), (168, 112, 78), 563),
    ]
    for bbox, body_col, ring_col, sd in rolls:
        c = draw_paper_rounded_rect(c, bbox, 26, body_col, sd)
        x0, y0, x1, y1 = bbox
        c = draw_paper_ellipse(c, [x1 - 44, y0 + 8, x1 - 8, y1 - 8], ring_col, sd + 10, lip=False, shadow=False)
        c = draw_paper_ellipse(c, [x1 - 32, y0 + 20, x1 - 20, y1 - 20], (78, 56, 40), sd + 20, lip=False, shadow=False)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "paper_roll_stack.png")


def build_wooden_barrel() -> None:
    W, H = 240, 260
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    c = draw_paper_ellipse(c, [46, 36, 194, 240], (164, 114, 74), 571)
    c = draw_paper_rounded_rect(c, [44, 78, 196, 102], 6, (108, 112, 118), 572)
    c = draw_paper_rounded_rect(c, [44, 174, 196, 198], 6, (108, 112, 118), 573)
    c = draw_paper_ellipse(c, [60, 28, 180, 68], (196, 154, 108), 574)
    # Little sprout on top
    c = draw_paper_ellipse(c, [104, 18, 138, 46], (116, 152, 92), 575, dx=2, dy=2)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "wooden_barrel.png")


def build_paper_tent_stall() -> None:
    W, H = 384, 300
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Wooden poles & counter
    c = draw_paper_rounded_rect(c, [42, 86, 64, 282], 4, (132, 92, 60), 581)
    c = draw_paper_rounded_rect(c, [320, 86, 342, 282], 4, (132, 92, 60), 582)
    c = draw_paper_rounded_rect(c, [36, 196, 348, 282], 8, (186, 148, 104), 583)
    # Striped paper canopy
    stripes = [(204, 102, 74), (242, 232, 208), (204, 102, 74), (242, 232, 208), (204, 102, 74), (242, 232, 208)]
    sw = 320 // len(stripes)
    for i, col in enumerate(stripes):
        x0 = 32 + i * sw
        pts = [(x0, 96), (x0 + sw + 2, 96), (x0 + sw - 6, 36), (x0 + 8, 36)]
        c = draw_paper_poly(c, pts, col, 585 + i)
        c = draw_paper_ellipse(c, [x0, 84, x0 + sw + 2, 118], col, 595 + i)
    add_cream_cutout_border(c, 3).save(PROPS_DIR / "paper_tent_stall.png")


def build_hills() -> None:
    specs = [
        ("hill_sail_back.png", 512, 280, (124, 146, 108), 601),
        ("hill_sail_mid.png", 512, 240, (142, 162, 114), 602),
        ("hill_sail_front.png", 512, 200, (164, 178, 124), 603),
    ]
    for fname, W, H, col, sd in specs:
        c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        pts = []
        steps = 28
        for i in range(steps + 1):
            t = i / steps
            x = t * W
            # Organic rolling hill silhouette
            y = H - (math.sin(t * math.pi) ** 0.78) * (H * 0.84) - math.sin(t * math.pi * 3.0 + sd) * 8.0
            pts.append((x, y))
        pts.append((W, H))
        pts.append((0, H))
        c = draw_paper_poly(c, pts, col, sd, dx=3, dy=4)
        add_cream_cutout_border(c, 3).save(PROPS_DIR / fname)


if __name__ == "__main__":
    build_surface_textures()
    build_tree_autumn()
    build_tree_blossom()
    build_tree_pine()
    build_bush_flowers()
    build_flower_patch()
    build_mushroom_cluster()
    build_rock_cluster()
    build_fence_picket()
    build_signpost()
    build_paper_roll_stack()
    build_wooden_barrel()
    build_paper_tent_stall()
    build_hills()
    print("All Paper Trails-grade 2D cardstock assets generated successfully.")
