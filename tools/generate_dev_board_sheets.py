"""Generate dev_assembled.webp (1792x1536, 7x6 grid of 256x256 renders) and
dev_parts.webp (960x4032, 10x42 grid of 96x96 unfold net faces):
- 1* (6 units): cute folded Box-Knight 3D renders from nets
- 2* (12 units): upgraded faceted-helm & pleated-cape 3D renders from nets
- 3* (24 units): clean studio cutouts from the 6 user-approved sculptural pepakura boards
"""
import collections
import json
import math
import re
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
NETS_DIR = ROOT / "godot" / "assets" / "pc_v2" / "nets"
DEV_HTML = ROOT / "dev.html"
ART_DIR = Path(r"C:\Users\cheon\.gemini\antigravity\brain\d766ea46-475b-43da-a60d-c1d3273824e9")

CELL = 128
OUT_CARD = 256
PART_CELL = 96

TIER3_BOARDS = {
    "seraph_guard": ("tier3_board_1_warrior_1796826806236.jpg", 0, 0),
    "veil_judge": ("tier3_board_1_warrior_1796826806236.jpg", 1, 0),
    "blood_warlord": ("tier3_board_1_warrior_1796826806236.jpg", 0, 1),
    "doom_reaver": ("tier3_board_1_warrior_1796826806236.jpg", 1, 1),
    "sniper_lord": ("tier3_board_2_archer_1796826840412.jpg", 0, 0),
    "star_archer": ("tier3_board_2_archer_1796826840412.jpg", 1, 0),
    "frost_ranger": ("tier3_board_2_archer_1796826840412.jpg", 0, 1),
    "tempest_hunter": ("tier3_board_2_archer_1796826840412.jpg", 1, 1),
    "sky_dragoon": ("tier3_board_3_spearman_1796826809070.jpg", 0, 0),
    "inferno_lancer": ("tier3_board_3_spearman_1796826809070.jpg", 1, 0),
    "glacier_warden": ("tier3_board_3_spearman_1796826809070.jpg", 0, 1),
    "iron_bastion": ("tier3_board_3_spearman_1796826809070.jpg", 1, 1),
    "solar_archmage": ("tier3_board_4_mage_1796826850418.jpg", 0, 0),
    "meteor_sage": ("tier3_board_4_mage_1796826850418.jpg", 1, 0),
    "necro_lord": ("tier3_board_4_mage_1796826850418.jpg", 0, 1),
    "lich_king": ("tier3_board_4_mage_1796826850418.jpg", 1, 1),
    "sun_cavalier": ("tier3_board_5_cavalry_1796826853158.jpg", 0, 0),
    "dawn_breaker": ("tier3_board_5_cavalry_1796826853158.jpg", 1, 0),
    "iron_chariot": ("tier3_board_5_cavalry_1796826853158.jpg", 0, 1),
    "chrono_knight": ("tier3_board_5_cavalry_1796826853158.jpg", 1, 1),
    "phantom_blade": ("tier3_board_6_duelist_1796826853059.jpg", 0, 0),
    "night_reaper": ("tier3_board_6_duelist_1796826853059.jpg", 1, 0),
    "shadowless_sage": ("tier3_board_6_duelist_1796826853059.jpg", 0, 1),
    "celestial_blade": ("tier3_board_6_duelist_1796826853059.jpg", 1, 1),
}


def _load_heroes() -> list[dict]:
    txt = DEV_HTML.read_text(encoding="utf-8")
    m = re.search(r"const DATA = (\{.*?\});", txt)
    if not m:
        raise RuntimeError("Could not find const DATA in dev.html")
    return json.loads(m.group(1))["heroes"]


def _net_cell(im: Image.Image, col: int, row: int) -> Image.Image:
    return im.crop((col * CELL, row * CELL, (col + 1) * CELL, (row + 1) * CELL)).convert("RGBA")


def _find_persp_coeffs(dst_pts: list[tuple[float, float]], src_pts: list[tuple[float, float]]) -> list[float]:
    matrix = []
    for p1, p2 in zip(dst_pts, src_pts):
        matrix.append([p1[0], p1[1], 1, 0, 0, 0, -p2[0] * p1[0], -p2[0] * p1[1], p2[0]])
        matrix.append([0, 0, 0, p1[0], p1[1], 1, -p2[1] * p1[0], -p2[1] * p1[1], p2[1]])
    n = 8
    for i in range(n):
        piv = max(range(i, n), key=lambda r: abs(matrix[r][i]))
        matrix[i], matrix[piv] = matrix[piv], matrix[i]
        div = matrix[i][i]
        if abs(div) < 1e-12:
            continue
        for j in range(i, n + 1):
            matrix[i][j] /= div
        for r in range(n):
            if r != i:
                f = matrix[r][i]
                for j in range(i, n + 1):
                    matrix[r][j] -= f * matrix[i][j]
    return [matrix[i][n] for i in range(n)]


def _warp_quad(canvas: Image.Image, face: Image.Image, quad: list[tuple[float, float]], shade: float = 1.0) -> None:
    if shade != 1.0:
        r, g, b, a = face.split()
        rgb = ImageEnhance.Brightness(Image.merge("RGB", (r, g, b))).enhance(shade)
        face = Image.merge("RGBA", (*rgb.split(), a))
    w, h = face.size
    src = [(0, 0), (w, 0), (w, h), (0, h)]
    coeffs = _find_persp_coeffs(quad, src)
    warped = face.transform(canvas.size, Image.Transform.PERSPECTIVE, coeffs, Image.Resampling.BILINEAR)
    canvas.alpha_composite(warped)


def _draw_iso_box(canvas: Image.Image, cx: float, cy: float, bw: float, bh: float, bd: float,
                  front_im: Image.Image, side_im: Image.Image, top_im: Image.Image) -> None:
    dx = bd * 0.44
    dy = bd * 0.26
    x0, x1 = cx - bw * 0.5, cx + bw * 0.5
    y0, y1 = cy - bh * 0.5, cy + bh * 0.5
    _warp_quad(canvas, side_im, [(x1, y0), (x1 + dx, y0 - dy), (x1 + dx, y1 - dy), (x1, y1)], 0.80)
    _warp_quad(canvas, top_im, [(x0 + dx, y0 - dy), (x1 + dx, y0 - dy), (x1, y0), (x0, y0)], 1.05)
    _warp_quad(canvas, front_im, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], 1.0)


def _cutout_tier3_quadrant(board_cache: dict[str, Image.Image], fname: str, qx: int, qy: int) -> Image.Image:
    if fname not in board_cache:
        board_cache[fname] = Image.open(ART_DIR / fname).convert("RGB")
    board = board_cache[fname]
    bw, bh = board.size
    qw, qh = bw // 2, bh // 2
    top_trim = int(qh * 0.09) if "spearman" in fname else 12
    quad = board.crop((qx * qw + 16, qy * qh + top_trim, (qx + 1) * qw - 16, (qy + 1) * qh - 12))
    # Resize to 244x244 cover-fit and apply a smooth soft studio-card vignette mask (preserves 100% of white/silver armor!)
    qw2, qh2 = quad.size
    side = min(qw2, qh2)
    cx_frac = (0.68 if qx == 0 else 0.32) if "archer" in fname else 0.5
    cx = max(side // 2, min(qw2 - side // 2, int(qw2 * cx_frac)))
    cy = qh2 // 2
    sq = quad.crop((cx - side // 2, cy - side // 2, cx + side // 2, cy + side // 2)).resize((236, 236), Image.Resampling.LANCZOS).convert("RGBA")

    mask = Image.new("L", (236, 236), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([8, 8, 228, 228], radius=46, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(radius=9.0))
    sq.putalpha(mask)

    out = Image.new("RGBA", (OUT_CARD, OUT_CARD), (0, 0, 0, 0))
    out.paste(sq, (10, 10))
    return out


def _draw_1_2_extras(canvas: Image.Image, uid: str, family: str, tier: int) -> None:
    d = ImageDraw.Draw(canvas)
    ink = (61, 36, 21, 255)
    gold = (226, 178, 76, 255)
    silver = (192, 200, 206, 255)
    crim = (176, 62, 54, 255)

    if family == "mage":
        d.polygon([(74, 62), (186, 62), (134, 16)], fill=(216, 206, 186, 255), outline=ink, width=3)
        d.line([68, 62, 192, 62], fill=ink, width=4)
    elif uid == "berserker":
        d.polygon([(88, 52), (68, 22), (102, 46)], fill=crim, outline=ink, width=3)
        d.polygon([(168, 52), (188, 22), (154, 46)], fill=crim, outline=ink, width=3)
    elif tier == 2:
        d.polygon([(94, 54), (128, 32), (162, 54)], fill=gold, outline=ink, width=3)

    if family == "warrior":
        wcol = silver if uid == "berserker" else (228, 198, 140, 255)
        d.polygon([(176, 148), (192, 82), (204, 86), (188, 152)], fill=wcol, outline=ink, width=3)
        d.rectangle([168, 146, 194, 156], fill=(182, 138, 86, 255), outline=ink, width=2)
    elif family == "archer":
        d.polygon([(164, 146), (212, 118), (198, 158)], fill=(238, 226, 200, 255), outline=ink, width=3)
    elif family in ("spearman", "cavalry"):
        d.line([176, 186, 198, 72], fill=(214, 168, 72, 255), width=7)
        d.polygon([(192, 74), (202, 52), (206, 78)], fill=silver, outline=ink, width=2)
    elif family == "mage":
        d.line([180, 184, 188, 92], fill=(154, 110, 72, 255), width=6)
        d.ellipse([178, 76, 198, 96], fill=gold, outline=ink, width=2)
    elif family == "duelist":
        d.polygon([(176, 152), (206, 108), (212, 118), (184, 158)], fill=silver, outline=ink, width=3)


def _render_1_2_card(h: dict, props: dict[str, Image.Image]) -> Image.Image:
    uid = h["id"]
    family = h["family"]
    tier = int(h["tier"])

    head_im = Image.open(NETS_DIR / f"{uid}_head.png").convert("RGBA")
    torso_im = Image.open(NETS_DIR / f"{uid}_torso.png").convert("RGBA")
    limb_im = Image.open(NETS_DIR / f"{uid}_limb.png").convert("RGBA")

    hf, hs, ht = _net_cell(head_im, 0, 0), _net_cell(head_im, 1, 0), _net_cell(head_im, 1, 1)
    tf, ts, tt = _net_cell(torso_im, 0, 0), _net_cell(torso_im, 1, 0), _net_cell(torso_im, 1, 1)
    lf, ls, lt = _net_cell(limb_im, 0, 0), _net_cell(limb_im, 1, 0), _net_cell(limb_im, 1, 1)

    canvas = Image.new("RGBA", (OUT_CARD, OUT_CARD), (0, 0, 0, 0))
    sh = Image.new("RGBA", (OUT_CARD, OUT_CARD), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.ellipse([68, 196, 196, 226], fill=(74, 40, 16, 110))
    sh = sh.filter(ImageFilter.GaussianBlur(radius=6.0))
    canvas.alpha_composite(sh)

    # 2* pleated origami cape goes BEHIND torso & arms!
    if tier == 2:
        d = ImageDraw.Draw(canvas)
        d.polygon([(78, 124), (178, 124), (196, 198), (64, 198)], fill=(124, 96, 76, 225), outline=(61, 36, 21, 255), width=2)

    y_off = -16 if family == "cavalry" else 0
    if family == "cavalry":
        mt = props["prop_origami_horse"] if uid != "clockwork" else torso_im
        _draw_iso_box(canvas, 128, 184, 72, 34, 44, _net_cell(mt, 0, 0), _net_cell(mt, 1, 0), _net_cell(mt, 1, 1))

    _draw_iso_box(canvas, 110, 188 + y_off, 20, 34, 20, lf, ls, lt)
    _draw_iso_box(canvas, 144, 188 + y_off, 20, 34, 20, lf, ls, lt)
    _draw_iso_box(canvas, 86, 144 + y_off, 18, 34, 18, lf, ls, lt)
    _draw_iso_box(canvas, 126, 142 + y_off, 54, 50, 38, tf, ts, tt)
    _draw_iso_box(canvas, 126, 88 + y_off, 64, 58, 48, hf, hs, ht)
    _draw_iso_box(canvas, 166, 146 + y_off, 18, 34, 18, lf, ls, lt)
    _draw_1_2_extras(canvas, uid, family, tier)
    return canvas


def _get_9_parts(h: dict, props: dict[str, Image.Image]) -> list[Image.Image]:
    uid = h["id"]
    family = h["family"]
    head_im = Image.open(NETS_DIR / f"{uid}_head.png").convert("RGBA")
    torso_im = Image.open(NETS_DIR / f"{uid}_torso.png").convert("RGBA")
    limb_im = Image.open(NETS_DIR / f"{uid}_limb.png").convert("RGBA")
    wprop_key = {
        "warrior": "prop_ruler",
        "archer": "prop_newspaper",
        "spearman": "prop_pencil",
        "mage": "prop_gold_foil",
        "cavalry": "prop_origami_horse",
        "duelist": "prop_blade_silver",
    }.get(family, "prop_ruler")
    return [
        _net_cell(head_im, 0, 0), _net_cell(head_im, 1, 0), _net_cell(head_im, 2, 0),
        _net_cell(torso_im, 0, 0), _net_cell(torso_im, 1, 0), _net_cell(torso_im, 2, 0),
        _net_cell(limb_im, 0, 0), _net_cell(limb_im, 1, 0), _net_cell(props[wprop_key], 0, 0),
    ]


def main() -> None:
    heroes = _load_heroes()
    props = {p.stem: Image.open(p).convert("RGBA") for p in NETS_DIR.glob("prop_*.png")}
    board_cache: dict[str, Image.Image] = {}

    assembled = Image.new("RGBA", (OUT_CARD * 7, OUT_CARD * 6), (0, 0, 0, 0))
    parts_sheet = Image.new("RGBA", (PART_CELL * 10, PART_CELL * 42), (0, 0, 0, 0))

    for h in heroes:
        idx = int(h["idx"])
        uid = h["id"]
        if uid in TIER3_BOARDS:
            fname, qx, qy = TIER3_BOARDS[uid]
            card_im = _cutout_tier3_quadrant(board_cache, fname, qx, qy)
        else:
            card_im = _render_1_2_card(h, props)
        col = idx % 7
        row = idx // 7
        assembled.paste(card_im, (col * OUT_CARD, row * OUT_CARD))
        for pi, pim in enumerate(_get_9_parts(h, props)):
            parts_sheet.paste(pim.resize((88, 88), Image.Resampling.LANCZOS), (pi * PART_CELL + 4, idx * PART_CELL + 4))

    assembled.save(ROOT / "dev_assembled.webp", format="WEBP", quality=92, method=6)
    parts_sheet.save(ROOT / "dev_parts.webp", format="WEBP", quality=90, method=6)
    print(f"GENERATED_DEV_SHEETS heroes={len(heroes)} tier3_boards={len(TIER3_BOARDS)}")


if __name__ == "__main__":
    main()
