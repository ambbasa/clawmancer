"""Generate dev_assembled.webp (1792x1536, 7x6 grid of 256x256 renders) and
dev_parts.webp (960x4032, 10x42 grid of 96x96 unfold net faces) using the
approved sculptural faceted origami / pepakura boards for all 42 units (1*, 2*, 3*).
"""
import json
import re
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
NETS_DIR = ROOT / "godot" / "assets" / "pc_v2" / "nets"
DEV_HTML = ROOT / "dev.html"
ART_DIR = Path(r"C:\Users\cheon\.gemini\antigravity\brain\d766ea46-475b-43da-a60d-c1d3273824e9")

CELL = 128
OUT_CARD = 256
PART_CELL = 96

# (filename, cols, rows, qx, qy)
UNIT_BOARDS: dict[str, tuple[str, int, int, int, int]] = {
    # 1* Base Units (3x2 grid)
    "warrior": ("tier1_board_all6_1796827836489.jpg", 3, 2, 0, 0),
    "archer": ("tier1_board_all6_1796827836489.jpg", 3, 2, 1, 0),
    "spearman": ("tier1_board_all6_1796827836489.jpg", 3, 2, 2, 0),
    "mage": ("tier1_board_all6_1796827836489.jpg", 3, 2, 0, 1),
    "cavalry": ("tier1_board_all6_1796827836489.jpg", 3, 2, 1, 1),
    "duelist": ("tier1_board_all6_1796827836489.jpg", 3, 2, 2, 1),
    # 2* Branching Evolutions (2x2 grids)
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
    # 3* Masterworks (2x2 grids)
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


def _load_heroes() -> list[dict]:
    txt = DEV_HTML.read_text(encoding="utf-8")
    m = re.search(r"const DATA = (\{.*?\});", txt)
    if not m:
        raise RuntimeError("Could not find const DATA in dev.html")
    return json.loads(m.group(1))["heroes"]


def _net_cell(im: Image.Image, col: int, row: int) -> Image.Image:
    return im.crop((col * CELL, row * CELL, (col + 1) * CELL, (row + 1) * CELL)).convert("RGBA")


def _cutout_board_cell(board_cache: dict[str, Image.Image], spec: tuple[str, int, int, int, int]) -> Image.Image:
    fname, cols, rows, qx, qy = spec
    if fname not in board_cache:
        board_cache[fname] = Image.open(ART_DIR / fname).convert("RGB")
    board = board_cache[fname]
    bw, bh = board.size
    qw, qh = bw // cols, bh // rows
    top_trim = int(qh * 0.09) if "spearman" in fname and "tier3" in fname else 10
    quad = board.crop((qx * qw + 12, qy * qh + top_trim, (qx + 1) * qw - 12, (qy + 1) * qh - 10))
    qw2, qh2 = quad.size
    side = min(qw2, qh2)
    cx_frac = (0.68 if qx == 0 else 0.32) if (("archer" in fname and "tier3" in fname) or ("spearman_mage" in fname)) else 0.5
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


def _get_9_parts(h: dict, props: dict[str, Image.Image]) -> list[Image.Image]:
    uid = h["id"]
    family = h["family"]
    head_im = Image.open(NETS_DIR / f"{uid}_head.png").convert("RGBA")
    torso_im = Image.open(NETS_DIR / f"{uid}_torso.png").convert("RGBA")
    limb_im = Image.open(NETS_DIR / f"{uid}_limb.png").convert("RGBA")
    equip_path = NETS_DIR / f"{uid}_equip.png"
    if equip_path.exists():
        equip_cell = _net_cell(Image.open(equip_path).convert("RGBA"), 0, 0)
    else:
        wprop_key = {
            "warrior": "prop_ruler",
            "archer": "prop_newspaper",
            "spearman": "prop_pencil",
            "mage": "prop_gold_foil",
            "cavalry": "prop_origami_horse",
            "duelist": "prop_blade_silver",
        }.get(family, "prop_ruler")
        equip_cell = _net_cell(props[wprop_key], 0, 0)
    return [
        _net_cell(head_im, 0, 0), _net_cell(head_im, 1, 0), _net_cell(head_im, 2, 0),
        _net_cell(torso_im, 0, 0), _net_cell(torso_im, 1, 0), _net_cell(torso_im, 2, 0),
        _net_cell(limb_im, 0, 0), _net_cell(limb_im, 1, 0), equip_cell,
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
        card_im = _cutout_board_cell(board_cache, UNIT_BOARDS[uid])
        col = idx % 7
        row = idx // 7
        assembled.paste(card_im, (col * OUT_CARD, row * OUT_CARD))
        for pi, pim in enumerate(_get_9_parts(h, props)):
            parts_sheet.paste(pim.resize((88, 88), Image.Resampling.LANCZOS), (pi * PART_CELL + 4, idx * PART_CELL + 4))

    assembled.save(ROOT / "dev_assembled.webp", format="WEBP", quality=92, method=6)
    parts_sheet.save(ROOT / "dev_parts.webp", format="WEBP", quality=90, method=6)
    print(f"GENERATED_DEV_SHEETS heroes={len(heroes)} unified_boards={len(UNIT_BOARDS)}")


if __name__ == "__main__":
    main()
