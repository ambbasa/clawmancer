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
INK = (61, 36, 21, 255)
CREAM = (244, 234, 214, 255)
TAPE = (224, 198, 152, 255)
GOLD = (226, 178, 76, 255)
SILVER = (188, 194, 198, 255)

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


def _finish_cell(cell: Image.Image, border: int = 3) -> Image.Image:
    d = ImageDraw.Draw(cell)
    # Lit-side warm cream paper lip on top & left edges only (Papertrails rule)
    d.line([border, border, CELL - 1 - border, border], fill=(251, 243, 226, 175), width=2)
    d.line([border, border, border, CELL - 1 - border], fill=(251, 243, 226, 175), width=2)
    # Soft shadow lip on bottom & right edges
    d.line([border, CELL - 1 - border, CELL - 1 - border, CELL - 1 - border], fill=(61, 36, 21, 75), width=2)
    d.line([CELL - 1 - border, border, CELL - 1 - border, CELL - 1 - border], fill=(61, 36, 21, 75), width=2)
    # Hand-inked dark umber border
    d.rectangle([0, 0, CELL - 1, CELL - 1], outline=INK, width=border)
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


def make_hero_nets(uid: str, pal: dict[str, str], eye_style: str, motif: str, is_tier3: bool = False) -> None:
    armor = _hex(pal["armor"])
    trim = _hex(pal["trim"])
    skin = _hex(pal["skin"])
    hair = _hex(pal["hair"])
    cape = _hex(pal["cape"])

    # 1. HEAD NET
    h_cells = [_make_card_cell(armor, 0.14 if is_tier3 else 0.08) for _ in range(6)]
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
    if is_tier3:
        # Gold-foil / wood-puzzle corner filigree & brow jewel
        d0.polygon([(64, 10), (74, 20), (64, 30), (54, 20)], fill=GOLD, outline=INK, width=2)
        for cx, cy in [(14, 14), (114, 14), (14, 114), (114, 114)]:
            d0.rectangle([cx - 5, cy - 5, cx + 5, cy + 5], fill=GOLD, outline=INK, width=2)

    for si in (1, 3):  # Right & Left sides
        ds = ImageDraw.Draw(h_cells[si])
        ds.rectangle([12, 14, 116, 40], fill=(*hair, 255), outline=INK, width=3)
        ds.rounded_rectangle([42, 52, 86, 92], radius=8, fill=(*trim, 255), outline=INK, width=3)
        ds.ellipse([54, 62, 74, 82], fill=(*armor, 255), outline=INK, width=2)
        ds.line([16, 106, 112, 106], fill=INK, width=3)
        if is_tier3:
            ds.polygon([(64, 46), (76, 58), (64, 70), (52, 58)], fill=GOLD, outline=INK, width=2)

    db = ImageDraw.Draw(h_cells[2])  # Back
    db.rectangle([12, 12, 116, 92], fill=(*hair, 255), outline=INK, width=3)
    _draw_tape_strip(db, 28, 42, 100, 62)

    dt = ImageDraw.Draw(h_cells[4])  # Top
    dt.line([64, 8, 64, 120], fill=INK, width=3)
    dt.line([8, 64, 120, 64], fill=INK, width=3)
    _draw_tape_strip(dt, 24, 52, 104, 76)
    if is_tier3:
        dt.polygon([(64, 22), (106, 64), (64, 106), (22, 64)], outline=GOLD, width=4)

    _paste_cells(h_cells).save(NETS_DIR / f"{uid}_head.png")

    # 2. TORSO NET
    t_cells = [_make_card_cell(armor, 0.14 if is_tier3 else 0.08) for _ in range(6)]
    tf = ImageDraw.Draw(t_cells[0])
    tf.polygon([(34, 8), (94, 8), (64, 42)], fill=(*trim, 255), outline=INK)
    tf.rectangle([10, 82, 118, 102], fill=(56, 42, 34, 255), outline=INK, width=3)
    tf.rectangle([50, 78, 78, 106], fill=GOLD, outline=INK, width=3)
    tf.line([20, 14, 64, 76], fill=INK, width=3)
    tf.line([108, 14, 64, 76], fill=INK, width=3)
    if is_tier3:
        tf.polygon([(64, 34), (92, 58), (64, 78), (36, 58)], fill=GOLD, outline=INK, width=3)
        tf.ellipse([54, 48, 74, 66], fill=(*trim, 255), outline=INK, width=2)
    for si in (1, 3):
        ds = ImageDraw.Draw(t_cells[si])
        ds.rectangle([10, 82, 118, 102], fill=(56, 42, 34, 255), outline=INK, width=3)
        ds.line([64, 12, 64, 80], fill=INK, width=3)
        if is_tier3:
            ds.rectangle([20, 22, 108, 36], fill=GOLD, outline=INK, width=2)
    tb = ImageDraw.Draw(t_cells[2])
    tb.rectangle([16, 14, 112, 114], fill=(*cape, 255), outline=INK, width=3)
    tb.line([36, 14, 36, 114], fill=INK, width=2)
    tb.line([92, 14, 92, 114], fill=INK, width=2)
    if is_tier3:
        tb.polygon([(64, 24), (98, 64), (64, 104), (30, 64)], fill=GOLD, outline=INK, width=3)
    _paste_cells(t_cells).save(NETS_DIR / f"{uid}_torso.png")

    # 3. LIMB NET
    l_cells = [_make_card_cell(armor, 0.12 if is_tier3 else 0.08) for _ in range(6)]
    for i in range(4):
        dl = ImageDraw.Draw(l_cells[i])
        dl.rectangle([8, 12, 120, 32], fill=(*trim, 255), outline=INK, width=3)
        dl.line([14, 64, 114, 64], fill=INK, width=3)
        dl.rectangle([8, 90, 120, 120], fill=(48, 38, 34, 255), outline=INK, width=3)
        if is_tier3:
            dl.rectangle([26, 46, 102, 58], fill=GOLD, outline=INK, width=2)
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


def build_42_tree_qa(all_ids: list[str]) -> None:
    cols = 7
    rows = 6
    pad = 10
    tw = CELL * 2
    qa = Image.new("RGBA", (cols * (tw + pad) + pad, rows * (CELL + pad) + pad), (42, 34, 28, 255))
    d = ImageDraw.Draw(qa)
    for idx, uid in enumerate(all_ids[:42]):
        p = NETS_DIR / f"{uid}_head.png"
        if not p.exists():
            continue
        im = Image.open(p).convert("RGBA").crop((0, 0, tw, CELL))
        cx = pad + (idx % cols) * (tw + pad)
        cy = pad + (idx // cols) * (CELL + pad)
        qa.paste(im, (cx, cy))
        d.text((cx + 4, cy + 4), uid, fill=(255, 240, 190, 255))
    tree_out = QA_OUT.parent / "origami_42_tree_qa.png"
    tree_out.parent.mkdir(parents=True, exist_ok=True)
    qa.save(tree_out)


def main() -> None:
    NETS_DIR.mkdir(parents=True, exist_ok=True)
    heroes = [
        ("warrior", {"armor": "#c9a272", "trim": "#c95b42", "skin": "#f4ead6", "hair": "#5e3d2a", "cape": "#b9563c"}, "heroic", "box"),
        ("archer", {"armor": "#588b68", "trim": "#d9a441", "skin": "#f4ead6", "hair": "#466882", "cape": "#467054"}, "happy", "goggles"),
        ("spearman", {"armor": "#587898", "trim": "#e2b254", "skin": "#f4ead6", "hair": "#3e4e68", "cape": "#44607a"}, "heroic", "kabuto"),
        ("mage", {"armor": "#725888", "trim": "#d99248", "skin": "#f4ead6", "hair": "#c46246", "cape": "#58426c"}, "mystic", "mage"),
        ("cavalry", {"armor": "#d9a441", "trim": "#f3e3b4", "skin": "#f4ead6", "hair": "#9c6c38", "cape": "#4c7496"}, "heroic", "knight"),
        ("duelist", {"armor": "#444a5c", "trim": "#569c96", "skin": "#f4ead6", "hair": "#343846", "cape": "#3c7c76"}, "fierce", "ninja"),
        ("paladin", {"armor": "#dcb254", "trim": "#f4e6be", "skin": "#f4ead6", "hair": "#b48a5c", "cape": "#4e7496"}, "heroic", "paladin"),
        ("berserker", {"armor": "#8a383e", "trim": "#d4644e", "skin": "#f4ead6", "hair": "#4e2426", "cape": "#a6443c"}, "fierce", "berserker"),
        ("marksman", {"armor": "#4c627e", "trim": "#e0b052", "skin": "#f4ead6", "hair": "#3b4c68", "cape": "#b64c3e"}, "visor", "goggles"),
        ("trapper", {"armor": "#4a7c78", "trim": "#9ec8c4", "skin": "#f4ead6", "hair": "#547c96", "cape": "#386460"}, "happy", "hood"),
        ("dragoon", {"armor": "#9a3c38", "trim": "#e0b052", "skin": "#f4ead6", "hair": "#423c48", "cape": "#a84438"}, "fierce", "kabuto"),
        ("sentinel", {"armor": "#567496", "trim": "#d4e6e8", "skin": "#f4ead6", "hair": "#324054", "cape": "#425c7a"}, "visor", "kabuto"),
        ("pyromancer", {"armor": "#923c36", "trim": "#df9642", "skin": "#f4ead6", "hair": "#c85e46", "cape": "#a8463a"}, "mystic", "mage"),
        ("necromancer", {"armor": "#4e3c62", "trim": "#a888c4", "skin": "#eee6dc", "hair": "#664284", "cape": "#3b2c4e"}, "mystic", "mage"),
        ("lancer_knight", {"armor": "#d8b262", "trim": "#cc6652", "skin": "#f4ead6", "hair": "#b28858", "cape": "#c4684a"}, "heroic", "knight"),
        ("clockwork", {"armor": "#667080", "trim": "#dfb256", "skin": "#f4ead6", "hair": "#465062", "cape": "#485466"}, "visor", "knight"),
        ("assassin", {"armor": "#363846", "trim": "#5ca69e", "skin": "#f4ead6", "hair": "#282834", "cape": "#386e6a"}, "fierce", "ninja"),
        ("blademaster", {"armor": "#d4dcd8", "trim": "#5c98b4", "skin": "#f4ead6", "hair": "#364250", "cape": "#467a94"}, "fierce", "ninja"),
    ]
    tier3_heroes = [
        # Warrior 3*
        ("seraph_guard", {"armor": "#e2bc62", "trim": "#f7ebd0", "skin": "#f4ead6", "hair": "#c99f58", "cape": "#4c7496"}, "heroic", "paladin"),
        ("veil_judge", {"armor": "#d9b458", "trim": "#e8d6a8", "skin": "#f4ead6", "hair": "#8a6838", "cape": "#a8483c"}, "visor", "paladin"),
        ("blood_warlord", {"armor": "#9e3636", "trim": "#e2b24c", "skin": "#f4ead6", "hair": "#4a1e1e", "cape": "#782424"}, "fierce", "berserker"),
        ("doom_reaver", {"armor": "#483438", "trim": "#c94c42", "skin": "#eadfd2", "hair": "#2c1e22", "cape": "#642628"}, "visor", "berserker"),
        # Archer 3*
        ("sniper_lord", {"armor": "#425878", "trim": "#e2b24c", "skin": "#f4ead6", "hair": "#2e3c54", "cape": "#b84c3e"}, "visor", "goggles"),
        ("star_archer", {"armor": "#5c8c78", "trim": "#f0c85a", "skin": "#f4ead6", "hair": "#3d5e7a", "cape": "#446e5a"}, "happy", "goggles"),
        ("frost_ranger", {"armor": "#78a4b2", "trim": "#eef4f4", "skin": "#f4ead6", "hair": "#486e82", "cape": "#527c8c"}, "heroic", "hood"),
        ("tempest_hunter", {"armor": "#487c76", "trim": "#d9a441", "skin": "#f4ead6", "hair": "#38605c", "cape": "#325c58"}, "fierce", "hood"),
        # Spearman 3*
        ("sky_dragoon", {"armor": "#c99e52", "trim": "#c95842", "skin": "#f4ead6", "hair": "#5c3c2a", "cape": "#9e3c34"}, "fierce", "kabuto"),
        ("inferno_lancer", {"armor": "#a63e34", "trim": "#e8a446", "skin": "#f4ead6", "hair": "#4e221e", "cape": "#c44e38"}, "fierce", "kabuto"),
        ("glacier_warden", {"armor": "#5c829e", "trim": "#dcebf0", "skin": "#f4ead6", "hair": "#3a546a", "cape": "#42627a"}, "visor", "kabuto"),
        ("iron_bastion", {"armor": "#66707a", "trim": "#d9a441", "skin": "#f4ead6", "hair": "#40464e", "cape": "#4a525c"}, "visor", "kabuto"),
        # Mage 3*
        ("solar_archmage", {"armor": "#c9623e", "trim": "#f2c45a", "skin": "#f4ead6", "hair": "#d98842", "cape": "#9c442c"}, "mystic", "mage"),
        ("meteor_sage", {"armor": "#785488", "trim": "#e29e4c", "skin": "#f4ead6", "hair": "#b8644c", "cape": "#563c64"}, "mystic", "mage"),
        ("necro_lord", {"armor": "#3c2e4e", "trim": "#9e7cb8", "skin": "#ede4dc", "hair": "#563a72", "cape": "#2c203a"}, "mystic", "mage"),
        ("lich_king", {"armor": "#2e3446", "trim": "#d9b254", "skin": "#e8e2d8", "hair": "#464e66", "cape": "#3c2e54"}, "visor", "mage"),
        # Cavalry 3*
        ("sun_cavalier", {"armor": "#e2b858", "trim": "#f6ead0", "skin": "#f4ead6", "hair": "#b28246", "cape": "#c46242"}, "heroic", "knight"),
        ("dawn_breaker", {"armor": "#d48452", "trim": "#f2ca68", "skin": "#f4ead6", "hair": "#8c4a2e", "cape": "#b45238"}, "fierce", "knight"),
        ("iron_chariot", {"armor": "#76726a", "trim": "#d9a441", "skin": "#f4ead6", "hair": "#4a4640", "cape": "#56524a"}, "visor", "knight"),
        ("chrono_knight", {"armor": "#58687e", "trim": "#e8c058", "skin": "#f4ead6", "hair": "#3c485c", "cape": "#465870"}, "visor", "knight"),
        # Duelist 3*
        ("phantom_blade", {"armor": "#404656", "trim": "#72b4ac", "skin": "#f4ead6", "hair": "#2c303c", "cape": "#346460"}, "fierce", "ninja"),
        ("night_reaper", {"armor": "#2e2c38", "trim": "#c9584e", "skin": "#ece2d8", "hair": "#1e1c24", "cape": "#48242c"}, "visor", "ninja"),
        ("shadowless_sage", {"armor": "#dce2dc", "trim": "#56969e", "skin": "#f4ead6", "hair": "#36444c", "cape": "#46767e"}, "heroic", "ninja"),
        ("celestial_blade", {"armor": "#e4c268", "trim": "#f7edd4", "skin": "#f4ead6", "hair": "#9e783c", "cape": "#4c7496"}, "fierce", "ninja"),
    ]
    for uid, pal, eye, motif in heroes:
        make_hero_nets(uid, pal, eye, motif, False)
    for uid, pal, eye, motif in tier3_heroes:
        make_hero_nets(uid, pal, eye, motif, True)
    make_enemy_nets()
    make_prop_nets()
    build_qa_sheet()
    tree_order = [
        "warrior", "paladin", "berserker", "seraph_guard", "veil_judge", "blood_warlord", "doom_reaver",
        "archer", "marksman", "trapper", "sniper_lord", "star_archer", "frost_ranger", "tempest_hunter",
        "spearman", "dragoon", "sentinel", "sky_dragoon", "inferno_lancer", "glacier_warden", "iron_bastion",
        "mage", "pyromancer", "necromancer", "solar_archmage", "meteor_sage", "necro_lord", "lich_king",
        "cavalry", "lancer_knight", "clockwork", "sun_cavalier", "dawn_breaker", "iron_chariot", "chrono_knight",
        "duelist", "assassin", "blademaster", "phantom_blade", "night_reaper", "shadowless_sage", "celestial_blade",
    ]
    build_42_tree_qa(tree_order)
    print(f"GENERATED_NETS count={len(list(NETS_DIR.glob('*.png')))} qa={QA_OUT}")


if __name__ == "__main__":
    main()
