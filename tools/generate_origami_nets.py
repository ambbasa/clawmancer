"""Generate 384x256 3x2 hand-inked pepakura/origami unfold nets for all 42 Clawmancer
units (1*, 2*, 3*), Shredder Corp enemies, bosses, and stationery props.

Each unit gets 4 dedicated 3x2 nets anchored to its approved concept board palette:
- {uid}_head.png
- {uid}_torso.png
- {uid}_limb.png
- {uid}_equip.png  (weapon blade/bow/staff, shield face, cape/wing fabric, hilt, foil, shadow)
"""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
NETS_DIR = ROOT / "godot" / "assets" / "pc_v2" / "nets"
PAPER_SRC = ROOT / "godot" / "assets" / "pc_v2" / "card_hab_wall.png"
ART_DIR = Path(r"C:\Users\cheon\.gemini\antigravity\brain\d766ea46-475b-43da-a60d-c1d3273824e9")
QA_OUT = ART_DIR / "scratch" / "origami_nets_qa.png"

CELL = 128
W = CELL * 3
H = CELL * 2
INK = (54, 32, 20, 255)
INK_SOFT = (74, 46, 30, 150)
CREAM = (244, 234, 214, 255)
TAPE = (224, 198, 152, 255)
GOLD = (228, 182, 78, 255)
SILVER = (196, 206, 218, 255)

UNIT_BOARDS: dict[str, tuple[str, int, int, int, int]] = {
    "warrior": ("tier1_board_all6_1796827836489.jpg", 3, 2, 0, 0),
    "archer": ("tier1_board_all6_1796827836489.jpg", 3, 2, 1, 0),
    "spearman": ("tier1_board_all6_1796827836489.jpg", 3, 2, 2, 0),
    "mage": ("tier1_board_all6_1796827836489.jpg", 3, 2, 0, 1),
    "cavalry": ("tier1_board_all6_1796827836489.jpg", 3, 2, 1, 1),
    "duelist": ("tier1_board_all6_1796827836489.jpg", 3, 2, 2, 1),
    "paladin": ("tier2_board_1_warrior_archer_1796827832040.jpg", 2, 2, 0, 0),
    "berserker": ("tier2_board_1_warrior_archer_1796827832040.jpg", 2, 2, 1, 0),
    "marksman": ("tier2_board_1_warrior_archer_1796827832040.jpg", 2, 2, 0, 1),
    "trapper": ("tier2_board_1_warrior_archer_1796827832040.jpg", 2, 2, 1, 1),
    "dragoon": ("tier2_board_2_spearman_mage_1796827836524.jpg", 2, 2, 0, 0),
    "sentinel": ("tier2_board_2_spearman_mage_1796827836524.jpg", 2, 2, 1, 0),
    "pyromancer": ("tier2_board_2_spearman_mage_1796827836524.jpg", 2, 2, 0, 1),
    "necromancer": ("tier2_board_2_spearman_mage_1796827836524.jpg", 2, 2, 1, 1),
    "lancer_knight": ("tier2_board_3_cavalry_duelist_1796827836220.jpg", 2, 2, 0, 0),
    "clockwork": ("tier2_board_3_cavalry_duelist_1796827836220.jpg", 2, 2, 1, 0),
    "assassin": ("tier2_board_3_cavalry_duelist_1796827836220.jpg", 2, 2, 0, 1),
    "blademaster": ("tier2_board_3_cavalry_duelist_1796827836220.jpg", 2, 2, 1, 1),
    "seraph_guard": ("tier3_board_1_warrior_1796826806236.jpg", 2, 2, 0, 0),
    "veil_judge": ("tier3_board_1_warrior_1796826806236.jpg", 2, 2, 1, 0),
    "blood_warlord": ("tier3_board_1_warrior_1796826806236.jpg", 2, 2, 0, 1),
    "doom_reaver": ("tier3_board_1_warrior_1796826806236.jpg", 2, 2, 1, 1),
    "sniper_lord": ("tier3_board_2_archer_1796826840412.jpg", 2, 2, 0, 0),
    "star_archer": ("tier3_board_2_archer_1796826840412.jpg", 2, 2, 1, 0),
    "frost_ranger": ("tier3_board_2_archer_1796826840412.jpg", 2, 2, 0, 1),
    "tempest_hunter": ("tier3_board_2_archer_1796826840412.jpg", 2, 2, 1, 1),
    "sky_dragoon": ("tier3_board_3_spearman_1796826809070.jpg", 2, 2, 0, 0),
    "inferno_lancer": ("tier3_board_3_spearman_1796826809070.jpg", 2, 2, 1, 0),
    "glacier_warden": ("tier3_board_3_spearman_1796826809070.jpg", 2, 2, 0, 1),
    "iron_bastion": ("tier3_board_3_spearman_1796826809070.jpg", 2, 2, 1, 1),
    "solar_archmage": ("tier3_board_4_mage_1796826850418.jpg", 2, 2, 0, 0),
    "meteor_sage": ("tier3_board_4_mage_1796826850418.jpg", 2, 2, 1, 0),
    "necro_lord": ("tier3_board_4_mage_1796826850418.jpg", 2, 2, 0, 1),
    "lich_king": ("tier3_board_4_mage_1796826850418.jpg", 2, 2, 1, 1),
    "sun_cavalier": ("tier3_board_5_cavalry_1796826853158.jpg", 2, 2, 0, 0),
    "dawn_breaker": ("tier3_board_5_cavalry_1796826853158.jpg", 2, 2, 1, 0),
    "iron_chariot": ("tier3_board_5_cavalry_1796826853158.jpg", 2, 2, 0, 1),
    "chrono_knight": ("tier3_board_5_cavalry_1796826853158.jpg", 2, 2, 1, 1),
    "phantom_blade": ("tier3_board_6_duelist_1796826853059.jpg", 2, 2, 0, 0),
    "night_reaper": ("tier3_board_6_duelist_1796826853059.jpg", 2, 2, 1, 0),
    "shadowless_sage": ("tier3_board_6_duelist_1796826853059.jpg", 2, 2, 0, 1),
    "celestial_blade": ("tier3_board_6_duelist_1796826853059.jpg", 2, 2, 1, 1),
}

_GRAIN_TILE: Image.Image | None = None
_BOARD_CACHE: dict[str, Image.Image] = {}


def _hex(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def _clamp_rgb(c: tuple[float, float, float]) -> tuple[int, int, int]:
    return (
        max(0, min(255, int(round(c[0])))),
        max(0, min(255, int(round(c[1])))),
        max(0, min(255, int(round(c[2])))),
    )


def _mix(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return _clamp_rgb((
        a[0] * (1.0 - t) + b[0] * t,
        a[1] * (1.0 - t) + b[1] * t,
        a[2] * (1.0 - t) + b[2] * t,
    ))


def _shade(c: tuple[int, int, int], factor: float) -> tuple[int, int, int]:
    if factor >= 1.0:
        return _mix(c, (252, 245, 228), min(0.65, factor - 1.0))
    return _clamp_rgb((c[0] * factor, c[1] * factor, c[2] * factor))


def _sample_concept_palette(uid: str, fallback_pal: dict[str, str]) -> dict[str, tuple[int, int, int]]:
    fb = {k: _hex(v) for k, v in fallback_pal.items()}
    spec = UNIT_BOARDS.get(uid)
    if not spec:
        return fb
    fname, cols, rows, qx, qy = spec
    fpath = ART_DIR / fname
    if not fpath.exists():
        return fb
    if fname not in _BOARD_CACHE:
        _BOARD_CACHE[fname] = Image.open(fpath).convert("RGB")
    board = _BOARD_CACHE[fname]
    bw, bh = board.size
    qw, qh = bw // cols, bh // rows
    cx0 = qx * qw + int(qw * 0.22)
    cy0 = qy * qh + int(qh * 0.20)
    cx1 = (qx + 1) * qw - int(qw * 0.22)
    cy1 = (qy + 1) * qh - int(qh * 0.16)
    crop = board.crop((cx0, cy0, cx1, cy1)).resize((48, 48), Image.Resampling.BILINEAR)

    mid_px: list[tuple[int, int, int]] = []
    bright_px: list[tuple[int, int, int]] = []
    deep_px: list[tuple[int, int, int]] = []
    for r, g, b in crop.getdata():
        mx, mn = max(r, g, b), min(r, g, b)
        lum = (r + g + b) / 3.0
        sat = (mx - mn) / max(1.0, float(mx))
        # Skip warm cream/white studio background
        if lum > 218 and sat < 0.18:
            continue
        if lum < 38:
            continue
        if sat >= 0.24 and lum >= 115:
            bright_px.append((r, g, b))
        elif lum < 105:
            deep_px.append((r, g, b))
        else:
            mid_px.append((r, g, b))

    def _avg(lst: list[tuple[int, int, int]], default: tuple[int, int, int]) -> tuple[int, int, int]:
        if not lst:
            return default
        n = len(lst)
        return (
            sum(p[0] for p in lst) // n,
            sum(p[1] for p in lst) // n,
            sum(p[2] for p in lst) // n,
        )

    s_armor = _avg(mid_px, fb["armor"])
    s_trim = _avg(bright_px, fb["trim"])
    s_cape = _avg(deep_px if deep_px else bright_px, fb["cape"])
    return {
        "armor": _mix(fb["armor"], s_armor, 0.55),
        "trim": _mix(fb["trim"], s_trim, 0.50),
        "skin": fb["skin"],
        "hair": _mix(fb["hair"], s_cape, 0.35),
        "cape": _mix(fb["cape"], s_cape, 0.50),
    }


def _load_paper_grain() -> Image.Image:
    global _GRAIN_TILE
    if _GRAIN_TILE is not None:
        return _GRAIN_TILE
    if PAPER_SRC.exists():
        g = Image.open(PAPER_SRC).convert("L").resize((CELL, CELL), Image.Resampling.BILINEAR)
        g = ImageEnhance.Contrast(g).enhance(0.42)
        _GRAIN_TILE = g.convert("RGB")
    else:
        _GRAIN_TILE = Image.new("RGB", (CELL, CELL), (218, 214, 206))
    return _GRAIN_TILE


def _make_card_cell(base_rgb: tuple[int, int, int], edge_dark: float = 0.08, facet_style: int = 0) -> Image.Image:
    base = Image.new("RGB", (CELL, CELL), base_rgb)
    grain = _load_paper_grain()
    mult = ImageChops.multiply(base, grain)
    blended = Image.blend(base, mult, 0.22 + edge_dark).convert("RGBA")
    d = ImageDraw.Draw(blended)
    hi = (*_shade(base_rgb, 1.16), 210)
    lo = (*_shade(base_rgb, 0.84), 210)
    # Crisp pepakura geometric facet triangles
    if facet_style == 0:
        d.polygon([(0, 0), (CELL, 0), (64, 64)], fill=hi)
        d.polygon([(0, CELL), (CELL, CELL), (64, 64)], fill=lo)
        d.line([(0, 0), (CELL, CELL)], fill=INK_SOFT, width=2)
        d.line([(CELL, 0), (0, CELL)], fill=INK_SOFT, width=2)
    elif facet_style == 1:
        d.polygon([(0, 0), (64, 0), (0, CELL)], fill=hi)
        d.polygon([(CELL, 0), (CELL, CELL), (64, CELL)], fill=lo)
        d.line([(64, 0), (64, CELL)], fill=INK_SOFT, width=2)
        d.line([(0, 64), (CELL, 64)], fill=INK_SOFT, width=2)
    else:
        d.polygon([(0, 0), (CELL, 0), (CELL, 48), (0, 82)], fill=hi)
        d.polygon([(0, 82), (CELL, 48), (CELL, CELL), (0, CELL)], fill=lo)
        d.line([(0, 82), (CELL, 48)], fill=INK_SOFT, width=2)
    return blended


def _finish_cell(cell: Image.Image, border: int = 3) -> Image.Image:
    d = ImageDraw.Draw(cell)
    d.line([border, border, CELL - 1 - border, border], fill=(251, 243, 226, 175), width=2)
    d.line([border, border, border, CELL - 1 - border], fill=(251, 243, 226, 175), width=2)
    d.line([border, CELL - 1 - border, CELL - 1 - border, CELL - 1 - border], fill=(54, 32, 20, 80), width=2)
    d.line([CELL - 1 - border, border, CELL - 1 - border, CELL - 1 - border], fill=(54, 32, 20, 80), width=2)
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


def _draw_pepakura_helm_front(
    d: ImageDraw.ImageDraw,
    eye_style: str,
    motif: str,
    armor: tuple[int, int, int],
    trim: tuple[int, int, int],
    skin: tuple[int, int, int],
    hair: tuple[int, int, int],
    cape: tuple[int, int, int],
    tier: int,
) -> None:
    # Recessed face/visor aperture framed by folded origami cheek & brow plates
    if motif in ("mage", "hood", "ninja"):
        # Shadowed hood / mask interior
        d.polygon([(20, 32), (108, 32), (98, 108), (30, 108)], fill=(34, 28, 38, 255), outline=INK, width=3)
    else:
        d.polygon([(22, 34), (106, 34), (94, 106), (34, 106)], fill=(*skin, 255), outline=INK, width=3)

    # Angular folded cheek guards
    d.polygon([(8, 42), (34, 52), (38, 116), (8, 116)], fill=(*_shade(armor, 0.90), 255), outline=INK, width=3)
    d.polygon([(120, 42), (94, 52), (90, 116), (120, 116)], fill=(*_shade(armor, 0.84), 255), outline=INK, width=3)

    # Sculpted origami chin / jaw guard or ninja cloth mask
    if motif == "ninja":
        d.polygon([(26, 72), (102, 72), (94, 114), (34, 114)], fill=(*cape, 255), outline=INK, width=3)
        d.line([(28, 76), (100, 76)], fill=(*trim, 255), width=3)
    elif motif in ("paladin", "knight", "kabuto", "berserker"):
        d.polygon([(34, 84), (64, 76), (94, 84), (86, 116), (42, 116)], fill=(*_shade(armor, 0.94), 255), outline=INK, width=3)
        d.line([(64, 76), (64, 116)], fill=INK, width=3)

    # Eyes / Visor slit
    if eye_style == "visor" or motif in ("paladin", "knight"):
        # Angular T/V helmet visor slit with glowing focus
        d.polygon([(24, 50), (64, 56), (104, 50), (96, 70), (64, 66), (32, 70)], fill=(26, 28, 38, 255), outline=INK, width=3)
        glow = (*trim, 255) if tier >= 2 else (246, 224, 148, 255)
        d.line([(34, 60), (57, 62)], fill=glow, width=4)
        d.line([(71, 62), (94, 60)], fill=glow, width=4)
    elif eye_style == "mystic":
        for ex, sgn in ((46, 1), (82, -1)):
            d.polygon([(ex - 10, 56), (ex + 8 * sgn, 52), (ex + 10, 66), (ex - 6, 68)], fill=(*trim, 255), outline=INK, width=2)
            d.ellipse([ex - 3, 57, ex + 3, 63], fill=(255, 250, 220, 255))
    elif eye_style == "fierce":
        for ex, sgn in ((46, 1), (82, -1)):
            d.polygon([(ex - 9, 52), (ex + 9, 58 if sgn > 0 else 52), (ex + 7, 68), (ex - 7, 66)], fill=INK)
            d.ellipse([ex - 2, 57, ex + 2, 62], fill=(255, 220, 120, 255))
    else:
        for ex in (46, 82):
            d.polygon([(ex - 8, 54), (ex + 8, 54), (ex + 6, 68), (ex - 6, 68)], fill=INK)
            d.ellipse([ex - 3, 56, ex + 1, 61], fill=(255, 255, 255, 255))
        d.line([(56, 86), (72, 86)], fill=INK, width=3)

    # Folded V-brow crest / helm rim
    d.polygon([(8, 12), (120, 12), (112, 42), (64, 52), (16, 42)], fill=(*_shade(armor, 1.08), 255), outline=INK, width=3)
    d.polygon([(16, 36), (64, 46), (112, 36), (108, 44), (64, 54), (20, 44)], fill=(*trim, 255), outline=INK, width=2)
    d.line([(64, 12), (64, 52)], fill=INK, width=3)

    if tier >= 2:
        d.polygon([(64, 14), (74, 28), (64, 42), (54, 28)], fill=GOLD if tier >= 3 else (*trim, 255), outline=INK, width=2)
    if tier >= 3:
        for cx, cy in [(14, 16), (114, 16)]:
            d.polygon([(cx, cy - 6), (cx + 6, cy), (cx, cy + 6), (cx - 6, cy)], fill=GOLD, outline=INK, width=2)


def make_hero_nets(uid: str, fallback_pal: dict[str, str], eye_style: str, motif: str, tier: int) -> None:
    pal = _sample_concept_palette(uid, fallback_pal)
    armor = pal["armor"]
    trim = pal["trim"]
    skin = pal["skin"]
    hair = pal["hair"]
    cape = pal["cape"]
    edge_d = 0.14 if tier >= 3 else (0.10 if tier == 2 else 0.06)
    foil = GOLD if tier >= 3 else (*trim, 255)

    # 1. HEAD NET
    h_cells = [_make_card_cell(armor, edge_d, i % 3) for i in range(6)]
    _draw_pepakura_helm_front(ImageDraw.Draw(h_cells[0]), eye_style, motif, armor, trim, skin, hair, cape, tier)
    for si in (1, 3):
        ds = ImageDraw.Draw(h_cells[si])
        ds.polygon([(10, 14), (118, 14), (110, 44), (18, 44)], fill=(*_shade(armor, 1.06), 255), outline=INK, width=3)
        ds.polygon([(18, 44), (110, 44), (96, 108), (32, 108)], fill=(*_shade(armor, 0.90), 255), outline=INK, width=3)
        ds.polygon([(64, 50), (90, 74), (64, 98), (38, 74)], fill=(*trim, 255), outline=INK, width=3)
        if tier >= 3:
            ds.polygon([(64, 58), (80, 74), (64, 90), (48, 74)], fill=GOLD, outline=INK, width=2)
    db = ImageDraw.Draw(h_cells[2])
    db.polygon([(14, 14), (114, 14), (96, 114), (32, 114)], fill=(*_shade(armor, 0.82), 255), outline=INK, width=3)
    db.line([(64, 14), (64, 114)], fill=INK, width=3)
    db.polygon([(32, 32), (96, 32), (64, 58)], fill=(*trim, 255), outline=INK, width=2)
    dt = ImageDraw.Draw(h_cells[4])
    dt.polygon([(64, 12), (116, 64), (64, 116), (12, 64)], fill=(*_shade(armor, 1.12), 255), outline=INK, width=3)
    dt.polygon([(64, 34), (94, 64), (64, 94), (34, 64)], fill=foil, outline=INK, width=2)
    _paste_cells(h_cells).save(NETS_DIR / f"{uid}_head.png")

    # 2. TORSO NET
    t_cells = [_make_card_cell(armor, edge_d, i % 3) for i in range(6)]
    tf = ImageDraw.Draw(t_cells[0])
    # V-folded origami breastplate
    tf.polygon([(12, 10), (116, 10), (96, 82), (32, 82)], fill=(*_shade(armor, 1.06), 255), outline=INK, width=3)
    tf.polygon([(30, 10), (98, 10), (64, 48)], fill=(*trim, 255), outline=INK, width=3)
    tf.line([(64, 48), (64, 82)], fill=INK, width=3)
    tf.rectangle([10, 82, 118, 102], fill=(*_shade(hair, 0.85), 255), outline=INK, width=3)
    tf.polygon([(64, 76), (80, 92), (64, 108), (48, 92)], fill=foil, outline=INK, width=3)
    if tier >= 2:
        tf.polygon([(64, 36), (88, 56), (64, 74), (40, 56)], fill=foil, outline=INK, width=3)
    if tier >= 3:
        tf.polygon([(64, 44), (78, 56), (64, 68), (50, 56)], fill=(*trim, 255), outline=INK, width=2)
    for si in (1, 3):
        ds = ImageDraw.Draw(t_cells[si])
        ds.rectangle([10, 82, 118, 102], fill=(*_shade(hair, 0.85), 255), outline=INK, width=3)
        ds.polygon([(20, 16), (108, 16), (92, 76), (36, 76)], fill=(*_shade(armor, 0.92), 255), outline=INK, width=2)
        if tier >= 2:
            ds.rectangle([18, 22, 110, 36], fill=foil, outline=INK, width=2)
    # Cell (2,0): Pleated origami cape texture
    tb = ImageDraw.Draw(t_cells[2])
    tb.rectangle([8, 8, 120, 120], fill=(*cape, 255), outline=INK, width=3)
    for px, shade_f in [(20, 1.12), (48, 0.85), (76, 1.10), (102, 0.82)]:
        tb.polygon([(px, 10), (px + 22, 10), (px + 14, 118), (px - 6, 118)], fill=(*_shade(cape, shade_f), 255), outline=INK_SOFT, width=2)
    tb.rectangle([8, 98, 120, 120], fill=foil, outline=INK, width=3)
    _paste_cells(t_cells).save(NETS_DIR / f"{uid}_torso.png")

    # 3. LIMB NET
    l_cells = [_make_card_cell(armor, edge_d, i % 3) for i in range(6)]
    for i in range(4):
        dl = ImageDraw.Draw(l_cells[i])
        dl.rectangle([8, 10, 120, 32], fill=(*trim, 255), outline=INK, width=3)
        dl.polygon([(64, 38), (94, 64), (64, 90), (34, 64)], fill=(*_shade(armor, 1.12), 255), outline=INK, width=3)
        dl.rectangle([8, 92, 120, 120], fill=(*_shade(hair, 0.80), 255), outline=INK, width=3)
        if tier >= 3:
            dl.polygon([(64, 48), (82, 64), (64, 80), (46, 64)], fill=GOLD, outline=INK, width=2)
    _paste_cells(l_cells).save(NETS_DIR / f"{uid}_limb.png")

    # 4. EQUIP NET (Weapon, Shield, Cape/Wing, Hilt, Foil, Shadow)
    blade_base = GOLD[:3] if tier >= 3 and motif in ("paladin", "mage", "knight") else _mix(SILVER[:3], trim, 0.28)
    e0 = _make_card_cell(blade_base, 0.10, 0)
    de0 = ImageDraw.Draw(e0)
    de0.polygon([(14, 114), (114, 14), (114, 42), (42, 114)], fill=(*_shade(blade_base, 1.22), 255), outline=INK, width=2)
    de0.line([(10, 118), (118, 10)], fill=INK, width=3)
    de0.polygon([(64, 42), (86, 64), (64, 86), (42, 64)], fill=(*trim, 255), outline=INK, width=2)

    e1 = _make_card_cell(armor, 0.10, 1)
    de1 = ImageDraw.Draw(e1)
    de1.rectangle([10, 10, 118, 118], outline=foil, width=8)
    de1.polygon([(64, 18), (104, 64), (64, 110), (24, 64)], fill=(*trim, 255), outline=INK, width=3)
    de1.line([(64, 18), (64, 110)], fill=INK, width=3)

    e2 = _make_card_cell(cape, 0.12, 2)
    de2 = ImageDraw.Draw(e2)
    for px in (24, 64, 104):
        de2.line([(px, 8), (px, 120)], fill=INK_SOFT, width=3)
    de2.rectangle([8, 98, 120, 120], fill=foil, outline=INK, width=3)

    e3 = _make_card_cell(hair, 0.10, 2)
    de3 = ImageDraw.Draw(e3)
    for y in range(18, 120, 22):
        de3.line([(10, y), (118, y - 12)], fill=(*trim, 220), width=5)

    e4 = _make_card_cell(GOLD[:3] if tier >= 2 else trim, 0.14, 0)
    de4 = ImageDraw.Draw(e4)
    de4.polygon([(64, 16), (112, 64), (64, 112), (16, 64)], outline=INK, width=3)

    e5 = _make_card_cell(_shade(armor, 0.68), 0.14, 1)
    _paste_cells([e0, e1, e2, e3, e4, e5]).save(NETS_DIR / f"{uid}_equip.png")


def make_enemy_nets() -> None:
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
    c = [_make_card_cell((228, 198, 140), 0.08, 1) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(c[i])
        for y in range(12, 120, 16):
            d.line([8, y, 30 if y % 32 == 12 else 18, y], fill=INK, width=3)
    _paste_cells(c).save(NETS_DIR / "prop_ruler.png")

    c = [_make_card_cell((244, 196, 56), 0.08, 1) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(c[i])
        d.rectangle([8, 8, 120, 24], fill=(236, 134, 152, 255), outline=INK, width=2)
        d.rectangle([8, 24, 120, 40], fill=SILVER, outline=INK, width=2)
    _paste_cells(c).save(NETS_DIR / "prop_pencil.png")

    c = [_make_card_cell((232, 224, 206), 0.08, 0) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(c[i])
        d.rectangle([12, 12, 116, 26], fill=(54, 48, 44, 255))
        for y in range(38, 114, 14):
            d.line([14, y, 114, y], fill=(90, 82, 74, 255), width=3)
    _paste_cells(c).save(NETS_DIR / "prop_newspaper.png")

    c = [_make_card_cell((246, 206, 86), 0.14, 0) for _ in range(6)]
    for i in range(6):
        d = ImageDraw.Draw(c[i])
        d.polygon([(64, 16), (112, 64), (64, 112), (16, 64)], outline=INK, width=3)
    _paste_cells(c).save(NETS_DIR / "prop_gold_foil.png")

    c = [_make_card_cell((194, 148, 98), 0.08, 2) for _ in range(6)]
    _paste_cells(c).save(NETS_DIR / "prop_kraft_tape.png")

    c = [_make_card_cell((236, 222, 192), 0.10, 0) for _ in range(6)]
    d0 = ImageDraw.Draw(c[0])
    d0.polygon([(38, 34), (54, 42), (46, 54)], fill=INK)
    d0.polygon([(90, 34), (74, 42), (82, 54)], fill=INK)
    _paste_cells(c).save(NETS_DIR / "prop_origami_horse.png")

    c = [_make_card_cell((196, 208, 222), 0.10, 0) for _ in range(6)]
    for i in range(4):
        d = ImageDraw.Draw(c[i])
        d.line([10, 110, 118, 18], fill=INK, width=3)
    _paste_cells(c).save(NETS_DIR / "prop_blade_silver.png")


def build_42_tree_qa(all_ids: list[str]) -> None:
    cols, rows, pad, tw = 7, 6, 10, CELL * 2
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
    tier1_heroes = [
        ("warrior", {"armor": "#c9a272", "trim": "#c95b42", "skin": "#f4ead6", "hair": "#5e3d2a", "cape": "#b9563c"}, "heroic", "knight"),
        ("archer", {"armor": "#588b68", "trim": "#d9a441", "skin": "#f4ead6", "hair": "#466882", "cape": "#467054"}, "heroic", "hood"),
        ("spearman", {"armor": "#587898", "trim": "#e2b254", "skin": "#f4ead6", "hair": "#3e4e68", "cape": "#44607a"}, "heroic", "kabuto"),
        ("mage", {"armor": "#725888", "trim": "#d99248", "skin": "#f4ead6", "hair": "#c46246", "cape": "#58426c"}, "mystic", "mage"),
        ("cavalry", {"armor": "#d9a441", "trim": "#f3e3b4", "skin": "#f4ead6", "hair": "#9c6c38", "cape": "#4c7496"}, "heroic", "knight"),
        ("duelist", {"armor": "#444a5c", "trim": "#569c96", "skin": "#f4ead6", "hair": "#343846", "cape": "#3c7c76"}, "fierce", "ninja"),
    ]
    tier2_heroes = [
        ("paladin", {"armor": "#dcb254", "trim": "#f4e6be", "skin": "#f4ead6", "hair": "#b48a5c", "cape": "#4e7496"}, "visor", "paladin"),
        ("berserker", {"armor": "#8a383e", "trim": "#d4644e", "skin": "#f4ead6", "hair": "#4e2426", "cape": "#a6443c"}, "fierce", "berserker"),
        ("marksman", {"armor": "#4c627e", "trim": "#e0b052", "skin": "#f4ead6", "hair": "#3b4c68", "cape": "#b64c3e"}, "visor", "goggles"),
        ("trapper", {"armor": "#4a7c78", "trim": "#9ec8c4", "skin": "#f4ead6", "hair": "#547c96", "cape": "#386460"}, "fierce", "hood"),
        ("dragoon", {"armor": "#9a3c38", "trim": "#e0b052", "skin": "#f4ead6", "hair": "#423c48", "cape": "#a84438"}, "fierce", "kabuto"),
        ("sentinel", {"armor": "#567496", "trim": "#d4e6e8", "skin": "#f4ead6", "hair": "#324054", "cape": "#425c7a"}, "visor", "kabuto"),
        ("pyromancer", {"armor": "#923c36", "trim": "#df9642", "skin": "#f4ead6", "hair": "#c85e46", "cape": "#a8463a"}, "mystic", "mage"),
        ("necromancer", {"armor": "#4e3c62", "trim": "#a888c4", "skin": "#eee6dc", "hair": "#664284", "cape": "#3b2c4e"}, "mystic", "mage"),
        ("lancer_knight", {"armor": "#d8b262", "trim": "#cc6652", "skin": "#f4ead6", "hair": "#b28858", "cape": "#c4684a"}, "visor", "knight"),
        ("clockwork", {"armor": "#667080", "trim": "#dfb256", "skin": "#f4ead6", "hair": "#465062", "cape": "#485466"}, "visor", "knight"),
        ("assassin", {"armor": "#363846", "trim": "#5ca69e", "skin": "#f4ead6", "hair": "#282834", "cape": "#386e6a"}, "fierce", "ninja"),
        ("blademaster", {"armor": "#d4dcd8", "trim": "#5c98b4", "skin": "#f4ead6", "hair": "#364250", "cape": "#467a94"}, "fierce", "ninja"),
    ]
    tier3_heroes = [
        ("seraph_guard", {"armor": "#e2bc62", "trim": "#f7ebd0", "skin": "#f4ead6", "hair": "#c99f58", "cape": "#4c7496"}, "visor", "paladin"),
        ("veil_judge", {"armor": "#d9b458", "trim": "#e8d6a8", "skin": "#f4ead6", "hair": "#8a6838", "cape": "#a8483c"}, "visor", "paladin"),
        ("blood_warlord", {"armor": "#9e3636", "trim": "#e2b24c", "skin": "#f4ead6", "hair": "#4a1e1e", "cape": "#782424"}, "fierce", "berserker"),
        ("doom_reaver", {"armor": "#483438", "trim": "#c94c42", "skin": "#eadfd2", "hair": "#2c1e22", "cape": "#642628"}, "visor", "berserker"),
        ("sniper_lord", {"armor": "#425878", "trim": "#e2b24c", "skin": "#f4ead6", "hair": "#2e3c54", "cape": "#b84c3e"}, "visor", "goggles"),
        ("star_archer", {"armor": "#5c8c78", "trim": "#f0c85a", "skin": "#f4ead6", "hair": "#3d5e7a", "cape": "#446e5a"}, "heroic", "goggles"),
        ("frost_ranger", {"armor": "#78a4b2", "trim": "#eef4f4", "skin": "#f4ead6", "hair": "#486e82", "cape": "#527c8c"}, "heroic", "hood"),
        ("tempest_hunter", {"armor": "#487c76", "trim": "#d9a441", "skin": "#f4ead6", "hair": "#38605c", "cape": "#325c58"}, "fierce", "hood"),
        ("sky_dragoon", {"armor": "#c99e52", "trim": "#c95842", "skin": "#f4ead6", "hair": "#5c3c2a", "cape": "#9e3c34"}, "fierce", "kabuto"),
        ("inferno_lancer", {"armor": "#a63e34", "trim": "#e8a446", "skin": "#f4ead6", "hair": "#4e221e", "cape": "#c44e38"}, "fierce", "kabuto"),
        ("glacier_warden", {"armor": "#5c829e", "trim": "#dcebf0", "skin": "#f4ead6", "hair": "#3a546a", "cape": "#42627a"}, "visor", "kabuto"),
        ("iron_bastion", {"armor": "#66707a", "trim": "#d9a441", "skin": "#f4ead6", "hair": "#40464e", "cape": "#4a525c"}, "visor", "kabuto"),
        ("solar_archmage", {"armor": "#c9623e", "trim": "#f2c45a", "skin": "#f4ead6", "hair": "#d98842", "cape": "#9c442c"}, "mystic", "mage"),
        ("meteor_sage", {"armor": "#785488", "trim": "#e29e4c", "skin": "#f4ead6", "hair": "#b8644c", "cape": "#563c64"}, "mystic", "mage"),
        ("necro_lord", {"armor": "#3c2e4e", "trim": "#9e7cb8", "skin": "#ede4dc", "hair": "#563a72", "cape": "#2c203a"}, "mystic", "mage"),
        ("lich_king", {"armor": "#2e3446", "trim": "#d9b254", "skin": "#e8e2d8", "hair": "#464e66", "cape": "#3c2e54"}, "visor", "mage"),
        ("sun_cavalier", {"armor": "#e2b858", "trim": "#f6ead0", "skin": "#f4ead6", "hair": "#b28246", "cape": "#c46242"}, "visor", "knight"),
        ("dawn_breaker", {"armor": "#d48452", "trim": "#f2ca68", "skin": "#f4ead6", "hair": "#8c4a2e", "cape": "#b45238"}, "fierce", "knight"),
        ("iron_chariot", {"armor": "#76726a", "trim": "#d9a441", "skin": "#f4ead6", "hair": "#4a4640", "cape": "#56524a"}, "visor", "knight"),
        ("chrono_knight", {"armor": "#58687e", "trim": "#e8c058", "skin": "#f4ead6", "hair": "#3c485c", "cape": "#465870"}, "visor", "knight"),
        ("phantom_blade", {"armor": "#404656", "trim": "#72b4ac", "skin": "#f4ead6", "hair": "#2c303c", "cape": "#346460"}, "fierce", "ninja"),
        ("night_reaper", {"armor": "#2e2c38", "trim": "#c9584e", "skin": "#ece2d8", "hair": "#1e1c24", "cape": "#48242c"}, "visor", "ninja"),
        ("shadowless_sage", {"armor": "#dce2dc", "trim": "#56969e", "skin": "#f4ead6", "hair": "#36444c", "cape": "#46767e"}, "heroic", "ninja"),
        ("celestial_blade", {"armor": "#e4c268", "trim": "#f7edd4", "skin": "#f4ead6", "hair": "#9e783c", "cape": "#4c7496"}, "fierce", "ninja"),
    ]
    for uid, pal, eye, motif in tier1_heroes:
        make_hero_nets(uid, pal, eye, motif, 1)
    for uid, pal, eye, motif in tier2_heroes:
        make_hero_nets(uid, pal, eye, motif, 2)
    for uid, pal, eye, motif in tier3_heroes:
        make_hero_nets(uid, pal, eye, motif, 3)
    make_enemy_nets()
    make_prop_nets()
    tree_order = [
        "warrior", "paladin", "berserker", "seraph_guard", "veil_judge", "blood_warlord", "doom_reaver",
        "archer", "marksman", "trapper", "sniper_lord", "star_archer", "frost_ranger", "tempest_hunter",
        "spearman", "dragoon", "sentinel", "sky_dragoon", "inferno_lancer", "glacier_warden", "iron_bastion",
        "mage", "pyromancer", "necromancer", "solar_archmage", "meteor_sage", "necro_lord", "lich_king",
        "cavalry", "lancer_knight", "clockwork", "sun_cavalier", "dawn_breaker", "iron_chariot", "chrono_knight",
        "duelist", "assassin", "blademaster", "phantom_blade", "night_reaper", "shadowless_sage", "celestial_blade",
    ]
    build_42_tree_qa(tree_order)
    print(f"GENERATED_NETS count={len(list(NETS_DIR.glob('*.png')))}")


if __name__ == "__main__":
    main()
