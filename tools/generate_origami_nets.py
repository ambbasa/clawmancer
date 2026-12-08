"""Generate 384x256 3x2 hand-inked papercraft unfold nets for all Clawmancer
3D volumetric origami heroes, 2-star evolutions, Shredder Corp enemies, bosses, and stationery props.
"""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
NETS_DIR = ROOT / "godot" / "assets" / "pc_v2" / "nets"
PAPER_SRC = ROOT / "godot" / "assets" / "pc_v2" / "card_hab_wall.png"
QA_OUT = Path(
    r"C:\Users\cheon\.gemini\antigravity\brain\d766ea46-475b-43da-a60d-c1d3273824e9\scratch\origami_nets_qa.png"
)

CELL = 128
W = CELL * 3
H = CELL * 2
INK = (36, 28, 24, 255)
CREAM = (244, 236, 220, 255)
TAPE = (229, 207, 165, 255)
GOLD = (244, 201, 93, 255)
SILVER = (196, 206, 218, 255)

_GRAIN_TILE: Image.Image | None = None


def _hex(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def _load_paper_grain() -> Image.Image:
    global _GRAIN_TILE
    if _GRAIN_TILE is not None:
        return _GRAIN_TILE
    if PAPER_SRC.exists():
        g = Image.open(PAPER_SRC).convert("L").resize((CELL, CELL), Image.Resampling.BILINEAR)
        g = ImageEnhance.Contrast(g).enhance(0.45)
        _GRAIN_TILE = g.convert("RGB")
    else:
        _GRAIN_TILE = Image.new("RGB", (CELL, CELL), (218, 214, 206))
    return _GRAIN_TILE


def _make_card_cell(base_rgb: tuple[int, int, int], edge_dark: float = 0.08) -> Image.Image:
    base = Image.new("RGB", (CELL, CELL), base_rgb)
    grain = _load_paper_grain()
    mult = ImageChops.multiply(base, grain)
    blended = Image.blend(base, mult, 0.24 + edge_dark)
    return blended.convert("RGBA")


def _finish_cell(cell: Image.Image, border: int = 4) -> Image.Image:
    d = ImageDraw.Draw(cell)
    # Warm worn crease highlight just inside the ink line
    d.rectangle([border, border, CELL - 1 - border, CELL - 1 - border], outline=(244, 236, 220, 130), width=2)
    # Hand-inked dark charcoal border
    d.rectangle([0, 0, CELL - 1, CELL - 1], outline=INK, width=border)
    # Subtle corner fold-tab dots
    for cx, cy in [(border + 5, border + 5), (CELL - border - 6, border + 5),
                   (border + 5, CELL - border - 6), (CELL - border - 6, CELL - border - 6)]:
        d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=(36, 28, 24, 95))
    return cell


def _paste_cells(cells: list[Image.Image]) -> Image.Image:
    sheet = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    positions = [(0, 0), (CELL, 0), (CELL * 2, 0), (0, CELL), (CELL, CELL), (CELL * 2, CELL)]
    for idx, c in enumerate(cells):
        sheet.paste(_finish_cell(c), positions[idx])
    return sheet


def _draw_tape_strip(d: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int) -> None:
    d.rectangle([x0, y0, x1, y1], fill=TAPE, outline=INK, width=2)
    d.line([x0 + 4, (y0 + y1) // 2, x1 - 4, (y0 + y1) // 2], fill=(180, 155, 118, 160), width=2)


def _draw_face_eyes(d: ImageDraw.ImageDraw, eye_style: str, skin_rgb: tuple[int, int, int],
                    trim_rgb: tuple[int, int, int], hair_rgb: tuple[int, int, int]) -> None:
    # Inner face window
    d.rounded_rectangle([18, 26, 110, 112], radius=14, fill=(*skin_rgb, 255), outline=INK, width=4)
    # Rosy cheeks
    d.ellipse([26, 76, 40, 86], fill=(238, 132, 122, 180))
    d.ellipse([88, 76, 102, 86], fill=(238, 132, 122, 180))

    if eye_style == "visor":
        # Glowing visor slit
        d.rounded_rectangle([24, 50, 104, 74], radius=8, fill=(32, 36, 48, 255), outline=INK, width=3)
        d.line([34, 62, 56, 62], fill=(*trim_rgb, 255), width=5)
        d.line([72, 62, 94, 62], fill=(*trim_rgb, 255), width=5)
    elif eye_style == "fierce":
        for ex in (44, 84):
            d.ellipse([ex - 7, 52, ex + 7, 68], fill=INK)
            d.ellipse([ex - 3, 55, ex + 1, 60], fill=(255, 255, 255, 255))
        d.line([33, 46, 53, 52], fill=INK, width=4)
        d.line([95, 46, 75, 52], fill=INK, width=4)
        d.arc([52, 82, 76, 94], 190, 350, fill=INK, width=3)
    elif eye_style == "mystic":
        for ex in (44, 84):
            d.ellipse([ex - 8, 52, ex + 8, 70], fill=(*trim_rgb, 255), outline=INK, width=3)
            d.ellipse([ex - 3, 56, ex + 3, 64], fill=(255, 250, 220, 255))
        d.arc([54, 82, 74, 92], 10, 170, fill=INK, width=3)
    elif eye_style == "happy":
        for ex in (44, 84):
            d.ellipse([ex - 6, 53, ex + 6, 68], fill=INK)
            d.ellipse([ex - 2, 55, ex + 2, 60], fill=(255, 255, 255, 255))
        d.arc([54, 80, 74, 94], 15, 165, fill=INK, width=3)
    else:  # heroic / standard
        for ex in (44, 84):
            d.ellipse([ex - 6, 53, ex + 6, 69], fill=INK)
            d.ellipse([ex - 2, 55, ex + 2, 60], fill=(255, 255, 255, 255))
        d.line([36, 48, 52, 50], fill=INK, width=3)
        d.line([76, 50, 92, 48], fill=INK, width=3)
        d.line([55, 86, 73, 86], fill=INK, width=3)

    # Top brow / hair bangs / helm rim
    d.rectangle([10, 8, 118, 34], fill=(*hair_rgb, 255), outline=INK, width=3)
    d.line([14, 34, 114, 34], fill=(*trim_rgb, 255), width=4)


def make_hero_nets(uid: str, pal: dict[str, str], eye_style: str, motif: str) -> None:
    armor = _hex(pal["armor"])
    trim = _hex(pal["trim"])
    skin = _hex(pal["skin"])
    hair = _hex(pal["hair"])
    cape = _hex(pal["cape"])

    # 1. HEAD NET
    h_cells = [_make_card_cell(armor) for _ in range(6)]
    d0 = ImageDraw.Draw(h_cells[0])
    _draw_face_eyes(d0, eye_style, skin, trim, hair)
    if motif in ("box", "paladin", "berserker"):
        _draw_tape_strip(d0, 42, 10, 86, 26)
    if motif == "berserker":
        d0.polygon([(18, 86), (34, 72), (38, 92)], fill=(*trim, 255), outline=INK)
        d0.polygon([(110, 86), (94, 72), (90, 92)], fill=(*trim, 255), outline=INK)
    if motif == "ninja":
        d0.rectangle([18, 72, 110, 112], fill=(*cape, 255), outline=INK, width=3)
        d0.line([24, 78, 104, 78], fill=(*trim, 255), width=3)

    for si in (1, 3):  # Right & Left sides
        ds = ImageDraw.Draw(h_cells[si])
        ds.rectangle([12, 14, 116, 40], fill=(*hair, 255), outline=INK, width=3)
        ds.rounded_rectangle([42, 52, 86, 92], radius=8, fill=(*trim, 255), outline=INK, width=3)
        ds.ellipse([54, 62, 74, 82], fill=(*armor, 255), outline=INK, width=2)
        ds.line([16, 106, 112, 106], fill=INK, width=3)

    db = ImageDraw.Draw(h_cells[2])  # Back
    db.rectangle([12, 12, 116, 92], fill=(*hair, 255), outline=INK, width=3)
    _draw_tape_strip(db, 28, 42, 100, 62)

    dt = ImageDraw.Draw(h_cells[4])  # Top
    dt.line([64, 8, 64, 120], fill=INK, width=3)
    dt.line([8, 64, 120, 64], fill=INK, width=3)
    _draw_tape_strip(dt, 24, 52, 104, 76)

    _paste_cells(h_cells).save(NETS_DIR / f"{uid}_head.png")

    # 2. TORSO NET
    t_cells = [_make_card_cell(armor) for _ in range(6)]
    tf = ImageDraw.Draw(t_cells[0])
    tf.polygon([(34, 8), (94, 8), (64, 42)], fill=(*trim, 255), outline=INK)
    tf.rectangle([10, 82, 118, 102], fill=(56, 42, 34, 255), outline=INK, width=3)
    tf.rectangle([50, 78, 78, 106], fill=GOLD, outline=INK, width=3)
    tf.line([20, 14, 64, 76], fill=INK, width=3)
    tf.line([108, 14, 64, 76], fill=INK, width=3)
    for si in (1, 3):
        ds = ImageDraw.Draw(t_cells[si])
        ds.rectangle([10, 82, 118, 102], fill=(56, 42, 34, 255), outline=INK, width=3)
        ds.line([64, 12, 64, 80], fill=INK, width=3)
    tb = ImageDraw.Draw(t_cells[2])
    tb.rectangle([16, 14, 112, 114], fill=(*cape, 255), outline=INK, width=3)
    tb.line([36, 14, 36, 114], fill=INK, width=2)
    tb.line([92, 14, 92, 114], fill=INK, width=2)
    _paste_cells(t_cells).save(NETS_DIR / f"{uid}_torso.png")

    # 3. LIMB NET
    l_cells = [_make_card_cell(armor) for _ in range(6)]
    for i in range(4):
        dl = ImageDraw.Draw(l_cells[i])
        dl.rectangle([8, 12, 120, 32], fill=(*trim, 255), outline=INK, width=3)
        dl.line([14, 64, 114, 64], fill=INK, width=3)
        dl.rectangle([8, 90, 120, 120], fill=(48, 38, 34, 255), outline=INK, width=3)
    _paste_cells(l_cells).save(NETS_DIR / f"{uid}_limb.png")


def make_enemy_nets() -> None:
    # 1. Dust: Pink/white eraser in blue/white paper sleeve
    cells = [_make_card_cell((242, 178, 188)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(cells[i])
        d.rectangle([8, 44, 120, 120], fill=(74, 118, 178, 255), outline=INK, width=3)
        d.rectangle([16, 56, 112, 74], fill=CREAM, outline=INK, width=2)
    d0 = ImageDraw.Draw(cells[0])
    d0.ellipse([36, 18, 48, 30], fill=INK)
    d0.ellipse([80, 18, 92, 30], fill=INK)
    d0.line([30, 12, 52, 22], fill=INK, width=4)
    d0.line([98, 12, 76, 22], fill=INK, width=4)
    d0.line([52, 35, 76, 35], fill=INK, width=3)
    _paste_cells(cells).save(NETS_DIR / "enemy_dust.png")

    # 2. Mold: Corrugated brown packing box + tape bands
    cells = [_make_card_cell((176, 125, 79)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(cells[i])
        _draw_tape_strip(d, 10, 48, 118, 68)
        d.line([20, 90, 108, 90], fill=INK, width=2)
    d0 = ImageDraw.Draw(cells[0])
    d0.rounded_rectangle([24, 18, 104, 42], radius=6, fill=(38, 26, 22, 255), outline=INK, width=3)
    d0.ellipse([38, 24, 50, 36], fill=(255, 92, 72, 255))
    d0.ellipse([78, 24, 90, 36], fill=(255, 92, 72, 255))
    _paste_cells(cells).save(NETS_DIR / "enemy_mold.png")

    # 3. Screw: Red & steel desktop stapler
    cells = [_make_card_cell((214, 69, 80)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(cells[i])
        d.rectangle([10, 82, 118, 118], fill=SILVER, outline=INK, width=3)
        for sx in range(22, 108, 12):
            d.line([sx, 86, sx, 112], fill=INK, width=2)
    d0 = ImageDraw.Draw(cells[0])
    d0.line([28, 32, 54, 44], fill=INK, width=4)
    d0.line([100, 32, 74, 44], fill=INK, width=4)
    d0.ellipse([36, 46, 50, 60], fill=(255, 240, 140, 255), outline=INK, width=2)
    d0.ellipse([78, 46, 92, 60], fill=(255, 240, 140, 255), outline=INK, width=2)
    _paste_cells(cells).save(NETS_DIR / "enemy_screw.png")

    # 4. Vac: Dark slate iron paperweight + hazard stripes
    cells = [_make_card_cell((74, 85, 104)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(cells[i])
        d.rectangle([8, 86, 120, 116], fill=(244, 185, 66, 255), outline=INK, width=3)
        for hx in range(-10, 120, 24):
            d.polygon([(hx, 88), (hx + 12, 88), (hx + 24, 114), (hx + 12, 114)], fill=INK)
    d0 = ImageDraw.Draw(cells[0])
    d0.rectangle([28, 36, 100, 56], fill=(24, 24, 30, 255), outline=INK, width=3)
    d0.line([38, 46, 90, 46], fill=(255, 80, 60, 255), width=5)
    _paste_cells(cells).save(NETS_DIR / "enemy_vac.png")

    # 5. Collector: Matte black bulldog clip + glaring eyes
    cells = [_make_card_cell((45, 55, 72)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(cells[i])
        d.ellipse([20, 20, 34, 34], fill=SILVER, outline=INK, width=2)
        d.ellipse([94, 20, 108, 34], fill=SILVER, outline=INK, width=2)
    d0 = ImageDraw.Draw(cells[0])
    d0.ellipse([32, 46, 54, 68], fill=(255, 210, 72, 255), outline=INK, width=3)
    d0.ellipse([74, 46, 96, 68], fill=(255, 210, 72, 255), outline=INK, width=3)
    d0.ellipse([40, 54, 46, 60], fill=INK)
    d0.ellipse([82, 54, 88, 60], fill=INK)
    d0.rectangle([26, 84, 102, 108], fill=SILVER, outline=INK, width=3)
    _paste_cells(cells).save(NETS_DIR / "enemy_collector.png")

    # Boss 1: Red Stamp
    cells = [_make_card_cell((182, 124, 78)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(cells[i])
        d.rectangle([8, 76, 120, 120], fill=(196, 44, 52, 255), outline=INK, width=3)
        d.rectangle([16, 42, 112, 62], fill=CREAM, outline=INK, width=2)
    d0 = ImageDraw.Draw(cells[0])
    d0.line([28, 22, 54, 34], fill=INK, width=5)
    d0.line([100, 22, 74, 34], fill=INK, width=5)
    d0.ellipse([36, 30, 50, 44], fill=(255, 64, 64, 255), outline=INK, width=2)
    d0.ellipse([78, 30, 92, 44], fill=(255, 64, 64, 255), outline=INK, width=2)
    _paste_cells(cells).save(NETS_DIR / "boss_red_stamp.png")

    # Boss 2: Shred Roller
    cells = [_make_card_cell((54, 58, 70)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(cells[i])
        d.rectangle([8, 84, 120, 114], fill=(244, 185, 66, 255), outline=INK, width=3)
        for hx in range(-10, 120, 22):
            d.polygon([(hx, 86), (hx + 10, 86), (hx + 22, 112), (hx + 12, 112)], fill=INK)
    d0 = ImageDraw.Draw(cells[0])
    d0.rectangle([20, 26, 108, 56], fill=(20, 18, 24, 255), outline=INK, width=3)
    d0.line([28, 41, 100, 41], fill=(255, 60, 56, 255), width=7)
    _paste_cells(cells).save(NETS_DIR / "boss_shred_roller.png")


def make_prop_nets() -> None:
    # 1. Ruler
    c = [_make_card_cell((228, 198, 140)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(c[i])
        for y in range(10, 120, 12):
            tw = 30 if y % 24 == 10 else 16
            d.line([6, y, 6 + tw, y], fill=INK, width=3)
    _paste_cells(c).save(NETS_DIR / "prop_ruler.png")

    # 2. Pencil
    c = [_make_card_cell((244, 196, 56)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(c[i])
        d.rectangle([8, 8, 120, 26], fill=(236, 134, 152, 255), outline=INK, width=2)
        d.rectangle([8, 26, 120, 42], fill=SILVER, outline=INK, width=2)
        d.line([44, 42, 44, 120], fill=(198, 146, 30, 255), width=2)
        d.line([84, 42, 84, 120], fill=(198, 146, 30, 255), width=2)
    _paste_cells(c).save(NETS_DIR / "prop_pencil.png")

    # 3. Newspaper
    c = [_make_card_cell((232, 224, 206)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(c[i])
        d.rectangle([12, 12, 116, 28], fill=(54, 48, 44, 255))
        for y in range(38, 114, 12):
            d.line([14, y, 58, y], fill=(90, 82, 74, 255), width=4)
            d.line([68, y, 114, y], fill=(90, 82, 74, 255), width=4)
    _paste_cells(c).save(NETS_DIR / "prop_newspaper.png")

    # 4. Gold Foil
    c = [_make_card_cell((246, 206, 86), edge_dark=0.14) for _ in range(6)]
    for i in range(6):
        d = ImageDraw.Draw(c[i])
        d.line([8, 8, 120, 120], fill=(255, 245, 185, 200), width=3)
        d.line([120, 8, 8, 120], fill=(196, 144, 28, 200), width=3)
        d.polygon([(64, 16), (112, 64), (64, 112), (16, 64)], outline=INK, width=2)
    _paste_cells(c).save(NETS_DIR / "prop_gold_foil.png")

    # 5. Kraft Tape
    c = [_make_card_cell((194, 148, 98)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(c[i])
        d.line([14, 14, 114, 114], fill=TAPE, width=16)
        d.line([114, 14, 14, 114], fill=TAPE, width=16)
        d.line([14, 14, 114, 114], fill=INK, width=2)
        d.line([114, 14, 14, 114], fill=INK, width=2)
    _paste_cells(c).save(NETS_DIR / "prop_kraft_tape.png")

    # 6. Origami Horse
    c = [_make_card_cell((238, 224, 194)) for _ in range(6)]
    for i in range(6):
        d = ImageDraw.Draw(c[i])
        d.line([8, 64, 120, 20], fill=(214, 174, 92, 220), width=4)
        d.line([8, 100, 120, 64], fill=INK, width=2)
    d0 = ImageDraw.Draw(c[0])
    d0.ellipse([42, 36, 54, 48], fill=INK)
    d0.ellipse([74, 36, 86, 48], fill=INK)
    _paste_cells(c).save(NETS_DIR / "prop_origami_horse.png")

    # 7. Blade Silver
    c = [_make_card_cell((192, 204, 218)) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(c[i])
        for y in range(20, 116, 20):
            d.line([10, y, 118, y - 10], fill=INK, width=3)
        d.ellipse([56, 98, 72, 114], fill=GOLD, outline=INK, width=2)
    _paste_cells(c).save(NETS_DIR / "prop_blade_silver.png")


def build_qa_sheet() -> None:
    sample_names = [
        "warrior_head", "archer_head", "spearman_head", "mage_head", "cavalry_head", "duelist_head",
        "paladin_head", "berserker_head", "marksman_head", "dragoon_head", "pyromancer_head", "blademaster_head",
        "enemy_dust", "enemy_mold", "enemy_screw", "enemy_vac", "enemy_collector", "boss_red_stamp",
        "boss_shred_roller", "prop_ruler", "prop_pencil", "prop_newspaper", "prop_gold_foil", "prop_kraft_tape",
    ]
    cols = 6
    rows = 4
    pad = 12
    qa = Image.new("RGBA", (cols * (CELL * 2 + pad) + pad, rows * (CELL + pad) + pad), (32, 36, 52, 255))
    d = ImageDraw.Draw(qa)
    for idx, name in enumerate(sample_names):
        p = NETS_DIR / f"{name}.png"
        if not p.exists():
            continue
        im = Image.open(p).convert("RGBA").crop((0, 0, CELL * 2, CELL))
        cx = pad + (idx % cols) * (CELL * 2 + pad)
        cy = pad + (idx // cols) * (CELL + pad)
        qa.paste(im, (cx, cy))
        d.text((cx + 4, cy + 4), name, fill=(255, 255, 200, 255))
    QA_OUT.parent.mkdir(parents=True, exist_ok=True)
    qa.save(QA_OUT)


def main() -> None:
    NETS_DIR.mkdir(parents=True, exist_ok=True)
    heroes = [
        ("warrior", {"armor": "#c89f72", "trim": "#e85d4a", "skin": "#f6efe2", "hair": "#5c3d2e", "cape": "#d94e4e"}, "heroic", "box"),
        ("archer", {"armor": "#3a9d78", "trim": "#f4b942", "skin": "#f6efe2", "hair": "#2b6cb0", "cape": "#2d7d5e"}, "happy", "goggles"),
        ("spearman", {"armor": "#4a78a8", "trim": "#ffd166", "skin": "#f6efe2", "hair": "#2b3a67", "cape": "#2d527c"}, "heroic", "kabuto"),
        ("mage", {"armor": "#6b4c9a", "trim": "#ff9f43", "skin": "#f6efe2", "hair": "#e85d4a", "cape": "#493170"}, "mystic", "mage"),
        ("cavalry", {"armor": "#f4b942", "trim": "#fff3b0", "skin": "#f6efe2", "hair": "#b87b35", "cape": "#2b6cb0"}, "heroic", "knight"),
        ("duelist", {"armor": "#2f3548", "trim": "#2ec4b6", "skin": "#f6efe2", "hair": "#1c2030", "cape": "#1f7a7a"}, "fierce", "ninja"),
        ("paladin", {"armor": "#f4c95d", "trim": "#fff3b0", "skin": "#f6efe2", "hair": "#c89f72", "cape": "#2b6cb0"}, "heroic", "paladin"),
        ("berserker", {"armor": "#7f2336", "trim": "#ff595e", "skin": "#f6efe2", "hair": "#3a151c", "cape": "#b52328"}, "fierce", "berserker"),
        ("marksman", {"armor": "#3b4f78", "trim": "#ffd166", "skin": "#f6efe2", "hair": "#2b3a67", "cape": "#d62828"}, "visor", "goggles"),
        ("trapper", {"armor": "#2c6e73", "trim": "#90e0ef", "skin": "#f6efe2", "hair": "#4895ef", "cape": "#1d4e56"}, "happy", "hood"),
        ("dragoon", {"armor": "#9b2226", "trim": "#ffd166", "skin": "#f6efe2", "hair": "#2b2d42", "cape": "#ae2012"}, "fierce", "kabuto"),
        ("sentinel", {"armor": "#4a6fa5", "trim": "#caf0f8", "skin": "#f6efe2", "hair": "#1b263b", "cape": "#274c77"}, "visor", "kabuto"),
        ("pyromancer", {"armor": "#8c2323", "trim": "#ff9f1c", "skin": "#f6efe2", "hair": "#ff595e", "cape": "#b52b2b"}, "mystic", "mage"),
        ("necromancer", {"armor": "#2e1a47", "trim": "#b388ff", "skin": "#efe7f7", "hair": "#5a189a", "cape": "#1a0d2e"}, "mystic", "mage"),
        ("lancer_knight", {"armor": "#e9c46a", "trim": "#ff6b6b", "skin": "#f6efe2", "hair": "#d4a373", "cape": "#e76f51"}, "heroic", "knight"),
        ("clockwork", {"armor": "#5c677d", "trim": "#ffd166", "skin": "#f6efe2", "hair": "#33415c", "cape": "#33415c"}, "visor", "knight"),
        ("assassin", {"armor": "#1e1b2e", "trim": "#4ecdc4", "skin": "#f6efe2", "hair": "#0f0d1a", "cape": "#115e59"}, "fierce", "ninja"),
        ("blademaster", {"armor": "#dce6f2", "trim": "#38bdf8", "skin": "#f6efe2", "hair": "#1e293b", "cape": "#0284c7"}, "fierce", "ninja"),
    ]
    for uid, pal, eye, motif in heroes:
        make_hero_nets(uid, pal, eye, motif)
    make_enemy_nets()
    make_prop_nets()
    build_qa_sheet()
    print(f"GENERATED_NETS count={len(list(NETS_DIR.glob('*.png')))} qa={QA_OUT}")


if __name__ == "__main__":
    main()
