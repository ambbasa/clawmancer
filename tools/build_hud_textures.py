#!/usr/bin/env python3
"""
Generate bespoke Victorian Brass & Mahogany Toymaker Atelier 2D UX/UI assets
into godot/assets/ui/ for UiThemeKit.gd, HUD.gd, HudSynergyRail.gd, and all Modals.
Includes 9-slice frames, riveted brass & velvet buttons, ruby arcade CTA domes,
choice cards, and 6 crisp anti-aliased UI icons.
"""
from __future__ import annotations

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "ui")
os.makedirs(OUT_DIR, exist_ok=True)


def _vgrad(w: int, h: int, top_rgb: tuple[int, int, int], bot_rgb: tuple[int, int, int]) -> Image.Image:
    ys = np.linspace(0.0, 1.0, h).reshape(h, 1, 1)
    top = np.array(top_rgb, dtype=np.float32).reshape(1, 1, 3)
    bot = np.array(bot_rgb, dtype=np.float32).reshape(1, 1, 3)
    arr = np.clip(top * (1.0 - ys) + bot * ys, 0, 255).astype(np.uint8)
    return Image.fromarray(np.broadcast_to(arr, (h, w, 3)).copy(), mode="RGB").convert("RGBA")


def _draw_rivet(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int = 3) -> None:
    draw.ellipse([cx - r - 1, cy - r, cx + r + 1, cy + r + 2], fill=(42, 24, 10, 180))
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(214, 168, 82, 255), outline=(120, 82, 28, 255))
    draw.ellipse([cx - r + 1, cy - r + 1, cx, cy], fill=(255, 242, 198, 235))


def _draw_corner_filigree(draw: ImageDraw.ImageDraw, w: int, h: int, inset: int, arm: int, col: tuple[int, int, int, int]) -> None:
    # Subtle brass L-brackets in all 4 corners for Victorian atelier craft
    corners = [
        (inset, inset, 1, 1),
        (w - 1 - inset, inset, -1, 1),
        (inset, h - 1 - inset, 1, -1),
        (w - 1 - inset, h - 1 - inset, -1, -1),
    ]
    for x, y, dx, dy in corners:
        draw.line([(x, y), (x + dx * arm, y)], fill=col, width=2)
        draw.line([(x, y), (x, y + dy * arm)], fill=col, width=2)


def make_atelier_frame(
    w: int,
    h: int,
    radius: int,
    top_rgb: tuple[int, int, int],
    bot_rgb: tuple[int, int, int],
    rim_outer: tuple[int, int, int, int],
    rim_mid: tuple[int, int, int, int],
    rim_inner: tuple[int, int, int, int],
    border_w: int = 5,
    rivets: bool = True,
    filigree: bool = False,
    glossy: bool = False,
    fill_alpha: int = 248,
) -> Image.Image:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))

    # Grounded soft drop shadow
    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([3, 5, w - 3, h - 1], radius=radius, fill=(14, 8, 4, 135))
    shadow = shadow.filter(ImageFilter.GaussianBlur(2.8))
    img.alpha_composite(shadow)

    # Outer dark bronze outline
    outer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(outer).rounded_rectangle([2, 2, w - 3, h - 4], radius=radius, fill=rim_outer)
    img.alpha_composite(outer)

    # Beveled burnished brass ring
    mid = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(mid).rounded_rectangle([4, 4, w - 5, h - 6], radius=max(4, radius - 2), fill=rim_mid)
    img.alpha_composite(mid)

    # Top brass catchlight bevel
    bevel = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(bevel).rounded_rectangle(
        [5, 4, w - 6, min(h - 8, 4 + border_w + 4)],
        radius=max(3, radius - 3),
        fill=(255, 238, 186, 110),
    )
    img.alpha_composite(bevel)

    # Interior velvet / parchment / enamel fill
    in_r = max(4, radius - border_w)
    fill_grad = _vgrad(w, h, top_rgb, bot_rgb)
    if fill_alpha < 255:
        r_c, g_c, b_c, _ = fill_grad.split()
        fill_grad = Image.merge("RGBA", (r_c, g_c, b_c, Image.new("L", (w, h), fill_alpha)))
    mask_in = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask_in).rounded_rectangle(
        [2 + border_w, 2 + border_w, w - 3 - border_w, h - 4 - border_w],
        radius=in_r,
        fill=255,
    )
    interior = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    interior.paste(fill_grad, (0, 0), mask_in)
    img.alpha_composite(interior)

    d = ImageDraw.Draw(img)
    # Crisp inner gold pinstripe
    d.rounded_rectangle(
        [2 + border_w + 1, 2 + border_w + 1, w - 4 - border_w, h - 5 - border_w],
        radius=max(3, in_r - 1),
        outline=rim_inner,
        width=2,
    )

    if glossy:
        hl = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ImageDraw.Draw(hl).rounded_rectangle(
            [border_w + 12, border_w + 6, w - border_w - 12, int(h * 0.46)],
            radius=max(6, in_r - 6),
            fill=(255, 245, 220, 78),
        )
        hl = hl.filter(ImageFilter.GaussianBlur(2.2))
        img.alpha_composite(hl)
        # Star glint on top-right dome
        cx, cy = w - border_w - 22, border_w + 18
        d.polygon(
            [(cx, cy - 8), (cx + 2, cy - 2), (cx + 8, cy), (cx + 2, cy + 2),
             (cx, cy + 8), (cx - 2, cy + 2), (cx - 8, cy), (cx - 2, cy - 2)],
            fill=(255, 248, 215, 220),
        )
    else:
        # Soft top interior sheen
        hl = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ImageDraw.Draw(hl).rounded_rectangle(
            [border_w + 8, border_w + 5, w - border_w - 8, border_w + 13],
            radius=3,
            fill=(255, 246, 216, 42),
        )
        img.alpha_composite(hl)

    if filigree:
        _draw_corner_filigree(d, w, h, border_w + 6, 12, (238, 196, 110, 175))

    if rivets:
        off = border_w + 6
        for rx, ry in [(off, off), (w - 1 - off, off), (off, h - 2 - off), (w - 1 - off, h - 2 - off)]:
            _draw_rivet(d, rx, ry, r=3)

    return img


def make_icon_gold_coin() -> Image.Image:
    sz = 64
    img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([6, 8, 58, 60], fill=(70, 40, 10, 150))
    d.ellipse([6, 5, 58, 57], fill=(176, 122, 32, 255), outline=(92, 58, 16, 255), width=3)
    d.ellipse([11, 10, 53, 52], fill=(246, 200, 74, 255), outline=(255, 238, 168, 255), width=2)
    # Embossed diamond crest in center
    d.polygon([(32, 18), (43, 31), (32, 44), (21, 31)], fill=(208, 146, 36, 255), outline=(255, 242, 184, 255))
    d.ellipse([18, 14, 28, 21], fill=(255, 250, 224, 180))
    return img.resize((32, 32), Image.Resampling.LANCZOS)


def make_icon_booth_heart() -> Image.Image:
    sz = 64
    img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(60):
        t = (i / 60.0) * math.tau
        x = 16.0 * (math.sin(t) ** 3)
        y = -(13.0 * math.cos(t) - 5.0 * math.cos(2 * t) - 2.0 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((32.0 + x * 1.45, 31.0 + y * 1.45))
    d.polygon([(x, y + 3) for x, y in pts], fill=(56, 14, 14, 150))
    d.polygon(pts, fill=(224, 52, 62, 255), outline=(245, 198, 102, 255))
    # Specular ruby highlight
    d.ellipse([18, 17, 27, 25], fill=(255, 190, 190, 195))
    return img.resize((32, 32), Image.Resampling.LANCZOS)


def make_icon_wave_flag() -> Image.Image:
    sz = 64
    img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Brass banner shield
    shield = [(14, 10), (50, 10), (50, 38), (32, 56), (14, 38)]
    d.polygon([(x, y + 3) for x, y in shield], fill=(26, 16, 8, 145))
    d.polygon(shield, fill=(44, 78, 132, 255), outline=(232, 186, 88, 255))
    d.line([(18, 15), (46, 15)], fill=(255, 232, 160, 235), width=3)
    # Central gold chevron
    d.polygon([(32, 22), (41, 33), (32, 44), (23, 33)], fill=(246, 204, 92, 255))
    return img.resize((32, 32), Image.Resampling.LANCZOS)


def make_icon_anvil_hammer() -> Image.Image:
    sz = 64
    img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Forged brass anvil silhouette
    d.polygon([(10, 28), (54, 28), (48, 38), (22, 38)], fill=(232, 178, 72, 255), outline=(108, 68, 20, 255))
    d.rectangle([24, 38, 42, 48], fill=(186, 132, 44, 255), outline=(96, 60, 18, 255), width=2)
    d.rounded_rectangle([14, 48, 52, 56], radius=3, fill=(214, 158, 58, 255), outline=(96, 60, 18, 255), width=2)
    # Spark above anvil
    d.polygon([(32, 8), (35, 16), (43, 19), (35, 22), (32, 26), (29, 22), (21, 19), (29, 16)], fill=(255, 238, 150, 255))
    return img.resize((32, 32), Image.Resampling.LANCZOS)


def make_icon_gear_wrench() -> Image.Image:
    sz = 64
    img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = 32, 32
    for i in range(8):
        ang = i * (math.tau / 8.0)
        x1 = cx + math.cos(ang) * 23
        y1 = cy + math.sin(ang) * 23
        d.ellipse([x1 - 5, y1 - 5, x1 + 5, y1 + 5], fill=(222, 172, 74, 255), outline=(104, 68, 20, 255))
    d.ellipse([14, 14, 50, 50], fill=(238, 190, 92, 255), outline=(112, 74, 22, 255), width=3)
    d.ellipse([23, 23, 41, 41], fill=(34, 22, 14, 255), outline=(255, 232, 164, 255), width=2)
    return img.resize((32, 32), Image.Resampling.LANCZOS)


def make_icon_star_gold() -> Image.Image:
    sz = 64
    img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(10):
        ang = -math.pi / 2.0 + i * (math.pi / 5.0)
        rad = 24.0 if i % 2 == 0 else 10.5
        pts.append((32.0 + math.cos(ang) * rad, 32.0 + math.sin(ang) * rad))
    d.polygon([(x, y + 2) for x, y in pts], fill=(70, 40, 10, 150))
    d.polygon(pts, fill=(252, 212, 78, 255), outline=(255, 246, 198, 255))
    return img.resize((32, 32), Image.Resampling.LANCZOS)


def main() -> None:
    dark_bronze = (72, 44, 18, 255)
    brass_mid = (196, 144, 58, 255)
    brass_bright = (232, 184, 88, 255)
    brass_dim = (146, 102, 38, 255)
    filigree_gold = (246, 214, 134, 210)

    specs: dict[str, Image.Image] = {
        # New bespoke Victorian Brass & Mahogany Atelier 9-slice suite
        "hud_pill_brass.png": make_atelier_frame(
            256, 84, 18, (46, 30, 21), (26, 16, 11),
            dark_bronze, brass_mid, filigree_gold, border_w=4, rivets=False, filigree=False, fill_alpha=240
        ),
        "hud_panel_atelier.png": make_atelier_frame(
            256, 256, 20, (42, 27, 19), (24, 15, 10),
            dark_bronze, brass_mid, (226, 182, 98, 195), border_w=5, rivets=True, filigree=True, fill_alpha=242
        ),
        "hud_modal_frame.png": make_atelier_frame(
            320, 320, 24, (44, 28, 19), (22, 13, 9),
            dark_bronze, brass_bright, (252, 220, 138, 225), border_w=6, rivets=True, filigree=True, fill_alpha=250
        ),
        "hud_card_option.png": make_atelier_frame(
            256, 160, 18, (64, 42, 28), (38, 24, 16),
            dark_bronze, brass_mid, (242, 204, 122, 205), border_w=4, rivets=True, filigree=False, fill_alpha=248
        ),
        "hud_card_option_hover.png": make_atelier_frame(
            256, 160, 18, (88, 58, 36), (54, 34, 21),
            dark_bronze, brass_bright, (255, 236, 168, 245), border_w=4, rivets=True, filigree=False, fill_alpha=252
        ),
        "hud_card_option_pressed.png": make_atelier_frame(
            256, 160, 18, (46, 30, 20), (28, 18, 12),
            dark_bronze, brass_dim, (216, 174, 96, 190), border_w=4, rivets=True, filigree=False, fill_alpha=250
        ),
        "hud_btn_dark.png": make_atelier_frame(
            256, 112, 16, (66, 44, 29), (40, 25, 16),
            dark_bronze, brass_mid, (238, 198, 118, 200), border_w=4, rivets=False, filigree=False, fill_alpha=248
        ),
        "hud_btn_dark_hover.png": make_atelier_frame(
            256, 112, 16, (92, 62, 38), (58, 37, 22),
            dark_bronze, brass_bright, (255, 232, 158, 245), border_w=4, rivets=False, filigree=False, fill_alpha=252
        ),
        "hud_btn_dark_pressed.png": make_atelier_frame(
            256, 112, 16, (44, 29, 19), (28, 18, 12),
            dark_bronze, brass_dim, (206, 166, 92, 185), border_w=4, rivets=False, filigree=False, fill_alpha=250
        ),
        # Upgraded warm brass-parchment legacy names so every existing reference upgrades seamlessly
        "hud_pill_cream.png": make_atelier_frame(
            256, 84, 18, (48, 31, 21), (27, 17, 11),
            dark_bronze, brass_mid, filigree_gold, border_w=4, rivets=False, filigree=False, fill_alpha=240
        ),
        "hud_panel_cream.png": make_atelier_frame(
            256, 256, 20, (42, 27, 19), (24, 15, 10),
            dark_bronze, brass_mid, (226, 182, 98, 195), border_w=5, rivets=True, filigree=True, fill_alpha=242
        ),
        "hud_btn_cream.png": make_atelier_frame(
            256, 112, 18, (246, 230, 194), (218, 188, 138),
            dark_bronze, brass_mid, (255, 242, 200, 230), border_w=4, rivets=True, filigree=False
        ),
        "hud_btn_cream_hover.png": make_atelier_frame(
            256, 112, 18, (255, 242, 212), (234, 206, 154),
            dark_bronze, brass_bright, (255, 248, 216, 250), border_w=4, rivets=True, filigree=False
        ),
        "hud_btn_cream_pressed.png": make_atelier_frame(
            256, 112, 18, (214, 186, 138), (186, 154, 108),
            dark_bronze, brass_dim, (230, 196, 128, 200), border_w=4, rivets=True, filigree=False
        ),
        # Ruby-enamel & gilded brass arcade CTA button
        "hud_btn_drop.png": make_atelier_frame(
            320, 144, 26, (222, 54, 46), (148, 22, 20),
            dark_bronze, brass_bright, (255, 228, 146, 240), border_w=6, rivets=True, glossy=True
        ),
        "hud_btn_drop_hover.png": make_atelier_frame(
            320, 144, 26, (242, 72, 60), (174, 30, 26),
            dark_bronze, (248, 204, 104, 255), (255, 242, 176, 255), border_w=6, rivets=True, glossy=True
        ),
        "hud_btn_drop_pressed.png": make_atelier_frame(
            320, 144, 26, (164, 30, 26), (118, 16, 14),
            dark_bronze, brass_dim, (235, 194, 108, 210), border_w=6, rivets=True, glossy=False
        ),
        # 6 crisp bespoke UI icons
        "icon_gold_coin.png": make_icon_gold_coin(),
        "icon_booth_heart.png": make_icon_booth_heart(),
        "icon_wave_flag.png": make_icon_wave_flag(),
        "icon_anvil_hammer.png": make_icon_anvil_hammer(),
        "icon_gear_wrench.png": make_icon_gear_wrench(),
        "icon_star_gold.png": make_icon_star_gold(),
    }

    total_kb = 0.0
    for name, img in specs.items():
        out = os.path.join(OUT_DIR, name)
        img.save(out, optimize=True)
        kb = os.path.getsize(out) / 1024.0
        total_kb += kb
        print(f"BUILT {name:28s} {str(img.size):10s} ({kb:.1f} KiB)")
    print(f"TOTAL_UI_ASSETS: {len(specs)} files, {total_kb:.1f} KiB")


if __name__ == "__main__":
    main()
