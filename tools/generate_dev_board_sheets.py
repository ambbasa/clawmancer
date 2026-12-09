"""Generate dev_assembled.webp (1792x1536, 7x6 grid of 256x256 3D Box-Knight renders)
and dev_parts.webp (960x4032, 10x42 grid of 96x96 unfold net faces) directly from
godot/assets/pc_v2/nets/ for all 42 units in dev.html.
"""
import json
import math
import re
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
NETS_DIR = ROOT / "godot" / "assets" / "pc_v2" / "nets"
DEV_HTML = ROOT / "dev.html"

CELL = 128
OUT_CARD = 256
PART_CELL = 96


def _load_heroes() -> list[dict]:
    txt = DEV_HTML.read_text(encoding="utf-8")
    m = re.search(r"const DATA = (\{.*?\});", txt)
    if not m:
        raise RuntimeError("Could not find const DATA in dev.html")
    data = json.loads(m.group(1))
    return data["heroes"]


def _net_cell(im: Image.Image, col: int, row: int) -> Image.Image:
    return im.crop((col * CELL, row * CELL, (col + 1) * CELL, (row + 1) * CELL)).convert("RGBA")


def _find_persp_coeffs(dst_pts: list[tuple[float, float]], src_pts: list[tuple[float, float]]) -> list[float]:
    # Solve 8x8 linear system using Gaussian elimination (pure Python, no numpy)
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
    # 3/4 camera projection matching Godot Box Knight look
    dx = bd * 0.44
    dy = bd * 0.26
    x0, x1 = cx - bw * 0.5, cx + bw * 0.5
    y0, y1 = cy - bh * 0.5, cy + bh * 0.5

    # Right side face (shaded)
    _warp_quad(canvas, side_im, [(x1, y0), (x1 + dx, y0 - dy), (x1 + dx, y1 - dy), (x1, y1)], 0.80)
    # Top face (lit)
    _warp_quad(canvas, top_im, [(x0 + dx, y0 - dy), (x1 + dx, y0 - dy), (x1, y0), (x0, y0)], 1.05)
    # Front face
    _warp_quad(canvas, front_im, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], 1.0)


def _draw_3d_extras(canvas: Image.Image, uid: str, family: str, tier: int, props: dict[str, Image.Image]) -> None:
    d = ImageDraw.Draw(canvas)
    ink = (61, 36, 21, 255)
    gold = (226, 178, 76, 255)
    silver = (192, 200, 206, 255)
    crim = (176, 62, 54, 255)
    ice = (158, 202, 210, 255)

    # Back 3* Gold Wings / Spin Halo
    if tier >= 3:
        if uid in ("seraph_guard", "veil_judge", "sky_dragoon", "sun_cavalier", "dawn_breaker", "star_archer"):
            for s in (-1, 1):
                for wi in range(3):
                    ox = 128 + s * (36 + wi * 12)
                    oy = 112 + wi * 14
                    pts = [(128 + s * 16, 130), (ox, oy - 24), (ox + s * 16, oy + 4), (128 + s * 18, 146)]
                    d.polygon(pts, fill=gold, outline=ink, width=2)
        elif uid in ("shadowless_sage", "celestial_blade", "chrono_knight"):
            col = gold if uid in ("celestial_blade", "chrono_knight") else silver
            for si in range(6):
                ang = si * (math.tau / 6.0)
                px = 128 + math.cos(ang) * 44
                py = 124 + math.sin(ang) * 44
                d.polygon([(128, 124), (px - 6, py), (px + 6, py)], fill=col, outline=ink, width=2)
        elif uid in ("solar_archmage", "meteor_sage"):
            col = gold if uid == "solar_archmage" else crim
            for oi in range(4):
                ang = oi * (math.pi * 0.5) + 0.4
                px = 128 + math.cos(ang) * 48
                py = 116 + math.sin(ang) * 44
                d.rectangle([px - 7, py - 7, px + 7, py + 7], fill=col, outline=ink, width=2)

    # Headgear
    if family == "mage":
        d.polygon([(74, 62), (186, 62), (134, 16)], fill=(216, 206, 186, 255), outline=ink, width=3)
        d.line([68, 62, 192, 62], fill=ink, width=4)
    elif uid in ("berserker", "blood_warlord", "doom_reaver"):
        hcol = crim if uid != "doom_reaver" else silver
        d.polygon([(88, 52), (68, 22), (102, 46)], fill=hcol, outline=ink, width=3)
        d.polygon([(168, 52), (188, 22), (154, 46)], fill=hcol, outline=ink, width=3)
    elif uid in ("glacier_warden", "iron_bastion"):
        bcol = ice if uid == "glacier_warden" else silver
        for bx in (96, 122, 148):
            d.rectangle([bx, 34, bx + 14, 52], fill=bcol, outline=ink, width=2)
    elif tier >= 3:
        d.polygon([(104, 46), (112, 26), (128, 38), (144, 26), (152, 46)], fill=gold, outline=ink, width=3)

    # Weapon silhouette on right side
    if family == "warrior":
        wcol = silver if uid in ("berserker", "doom_reaver") else (228, 198, 140, 255)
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


def render_hero_card(h: dict, props: dict[str, Image.Image]) -> tuple[Image.Image, list[Image.Image]]:
    uid = h["id"]
    family = h["family"]
    tier = int(h["tier"])

    head_im = Image.open(NETS_DIR / f"{uid}_head.png").convert("RGBA")
    torso_im = Image.open(NETS_DIR / f"{uid}_torso.png").convert("RGBA")
    limb_im = Image.open(NETS_DIR / f"{uid}_limb.png").convert("RGBA")

    hf, hs, hb, ht = _net_cell(head_im, 0, 0), _net_cell(head_im, 1, 0), _net_cell(head_im, 2, 0), _net_cell(head_im, 1, 1)
    tf, ts, tb, tt = _net_cell(torso_im, 0, 0), _net_cell(torso_im, 1, 0), _net_cell(torso_im, 2, 0), _net_cell(torso_im, 1, 1)
    lf, ls, lt = _net_cell(limb_im, 0, 0), _net_cell(limb_im, 1, 0), _net_cell(limb_im, 1, 1)

    canvas = Image.new("RGBA", (OUT_CARD, OUT_CARD), (0, 0, 0, 0))
    # Soft warm-umber contact shadow
    sh = Image.new("RGBA", (OUT_CARD, OUT_CARD), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.ellipse([68, 196, 196, 226], fill=(74, 40, 16, 110))
    sh = sh.filter(ImageFilter.GaussianBlur(radius=6.0))
    canvas.alpha_composite(sh)

    y_off = -16 if family == "cavalry" else 0
    # Cavalry mount box under rider
    if family == "cavalry":
        mt = props["prop_origami_horse"] if uid not in ("clockwork", "iron_chariot", "chrono_knight") else torso_im
        _draw_iso_box(canvas, 128, 184, 72, 34, 44, _net_cell(mt, 0, 0), _net_cell(mt, 1, 0), _net_cell(mt, 1, 1))

    # Left & Right Legs
    _draw_iso_box(canvas, 110, 188 + y_off, 20, 34, 20, lf, ls, lt)
    _draw_iso_box(canvas, 144, 188 + y_off, 20, 34, 20, lf, ls, lt)
    # Left Arm (back)
    _draw_iso_box(canvas, 86, 144 + y_off, 18, 34, 18, lf, ls, lt)
    # Torso
    _draw_iso_box(canvas, 126, 142 + y_off, 54, 50, 38, tf, ts, tt)
    # Head
    _draw_iso_box(canvas, 126, 88 + y_off, 64, 58, 48, hf, hs, ht)
    # Right Arm (front)
    _draw_iso_box(canvas, 166, 146 + y_off, 18, 34, 18, lf, ls, lt)

    _draw_3d_extras(canvas, uid, family, tier, props)

    # 9-part breakdown for dev_parts.webp
    wprop_key = {
        "warrior": "prop_ruler",
        "archer": "prop_newspaper",
        "spearman": "prop_pencil",
        "mage": "prop_gold_foil",
        "cavalry": "prop_origami_horse",
        "duelist": "prop_blade_silver",
    }.get(family, "prop_ruler")
    wp = _net_cell(props[wprop_key], 0, 0)
    parts9 = [hf, hs, hb, tf, ts, tb, lf, lf, wp]
    return canvas, parts9


def main() -> None:
    heroes = _load_heroes()
    props = {
        p.stem: Image.open(p).convert("RGBA")
        for p in NETS_DIR.glob("prop_*.png")
    }

    assembled = Image.new("RGBA", (OUT_CARD * 7, OUT_CARD * 6), (0, 0, 0, 0))
    parts_sheet = Image.new("RGBA", (PART_CELL * 10, PART_CELL * 42), (0, 0, 0, 0))

    for h in heroes:
        idx = int(h["idx"])
        card_im, parts9 = render_hero_card(h, props)
        col = idx % 7
        row = idx // 7
        assembled.paste(card_im, (col * OUT_CARD, row * OUT_CARD))
        for pi, pim in enumerate(parts9):
            p_resized = pim.resize((88, 88), Image.Resampling.LANCZOS)
            parts_sheet.paste(p_resized, (pi * PART_CELL + 4, idx * PART_CELL + 4))

    assembled.save(ROOT / "dev_assembled.webp", format="WEBP", quality=92, method=6)
    parts_sheet.save(ROOT / "dev_parts.webp", format="WEBP", quality=90, method=6)
    print(f"GENERATED_DEV_SHEETS heroes={len(heroes)}")


if __name__ == "__main__":
    main()
