#!/usr/bin/env python3
"""
Generate new D1 Guild 2D texture assets & calibrate D1 palette textures
to match the measured D1 Fantasy Guild Arcade concept art.
"""
import os
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

TEX_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")
os.makedirs(TEX_DIR, exist_ok=True)


def load_font(size: int, bold: bool = True):
    cands = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ]
    for p in cands:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def make_guild_props_atlas():
    """1024x1024 atlas:
    - TL (0..512, 0..512): D1 GUILD hanging banner (burgundy + gold)
    - TR (512..1024, 0..512): 3 framed paintings + parchment notices
    - BL (0..512, 512..1024): Carved walnut wood & brass trim details
    - BR (512..1024, 512..1024): D1 shield emblem for Battle Table sides
    """
    im = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # --- TL: D1 GUILD Banner (with pointed bottom & gold trim) ---
    d.rectangle([20, 20, 492, 492], fill=(110, 27, 41, 255))
    # Gold outer border & inner filigree frame
    d.rectangle([28, 28, 484, 484], outline=(185, 142, 70, 255), width=10)
    d.rectangle([46, 46, 466, 466], outline=(212, 170, 90, 255), width=4)
    # Top hanging rod
    d.rectangle([12, 10, 500, 28], fill=(160, 120, 54, 255))
    # Shield crest in center
    shield_pts = [(256, 86), (344, 122), (332, 240), (256, 296), (180, 240), (168, 122)]
    d.polygon(shield_pts, fill=(31, 51, 88, 255), outline=(212, 170, 90, 255))
    d.line(shield_pts + [shield_pts[0]], fill=(212, 170, 90, 255), width=7)
    f_big = load_font(84, bold=True)
    f_sub = load_font(56, bold=True)
    d.text((256, 188), "D1", fill=(240, 212, 145, 255), font=f_big, anchor="mm")
    d.text((256, 368), "GUILD", fill=(240, 212, 145, 255), font=f_sub, anchor="mm")
    # Decorative corner stars
    for (cx, cy) in [(74, 74), (438, 74), (74, 438), (438, 438)]:
        d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=(212, 170, 90, 255))

    # --- TR: 3 Framed Guild Paintings + Parchment Notices ---
    # Painting 1 (top-left of TR: 528..756, 24..236) - mountain castle
    def draw_painting(x0, y0, x1, y1, bg_col, acc_col):
        d.rectangle([x0, y0, x1, y1], fill=(168, 128, 62, 255))
        d.rectangle([x0 + 10, y0 + 10, x1 - 10, y1 - 10], outline=(90, 62, 28, 255), width=4)
        d.rectangle([x0 + 18, y0 + 18, x1 - 18, y1 - 18], fill=bg_col)
        mx = (x0 + x1) // 2
        my = (y0 + y1) // 2
        d.polygon([(x0 + 22, y1 - 22), (mx - 16, my - 10), (mx + 24, y1 - 22)], fill=acc_col)
        d.polygon([(mx - 10, y1 - 22), (mx + 38, my - 26), (x1 - 22, y1 - 22)], fill=(48, 62, 78, 255))
        d.ellipse([x1 - 54, y0 + 28, x1 - 30, y0 + 52], fill=(235, 198, 120, 255))

    draw_painting(528, 24, 756, 236, (44, 58, 84, 255), (72, 92, 114, 255))
    draw_painting(772, 24, 1000, 236, (86, 46, 38, 255), (128, 76, 48, 255))
    # Parchment notice (bottom-left of TR: 528..756, 256..492)
    d.rectangle([536, 264, 748, 484], fill=(223, 206, 174, 255), outline=(146, 124, 92, 255), width=4)
    for ly in range(296, 456, 22):
        d.line([(560, ly), (720, ly)], fill=(115, 92, 68, 255), width=4)
    d.ellipse([690, 424, 728, 462], fill=(142, 32, 42, 255))  # wax seal
    # Painting 3 (bottom-right of TR: 772..1000, 256..492)
    draw_painting(772, 256, 1000, 492, (36, 52, 68, 255), (146, 108, 64, 255))

    # --- BL: Deep Navy Velvet + Walnut Molding Detail ---
    d.rectangle([0, 512, 512, 1024], fill=(31, 51, 88, 255))
    rng = np.random.default_rng(7)
    noise = rng.normal(0, 5, (512, 512, 1))
    arr = np.asarray(im, dtype=np.float32)
    arr[512:1024, 0:512, :3] = np.clip(arr[512:1024, 0:512, :3] + noise, 0, 255)
    im = Image.fromarray(arr.astype(np.uint8), mode="RGBA")
    d = ImageDraw.Draw(im)
    d.rectangle([18, 530, 494, 1006], outline=(185, 142, 70, 255), width=6)

    # --- BR: Battle Table Side D1 Shield Emblem ---
    d.rectangle([512, 512, 1024, 1024], fill=(27, 44, 75, 255))
    d.rectangle([528, 528, 1008, 1008], outline=(185, 142, 70, 255), width=10)
    d.rectangle([546, 546, 990, 990], outline=(110, 27, 41, 255), width=12)
    s2 = [(768, 592), (892, 642), (874, 824), (768, 922), (662, 824), (644, 642)]
    d.polygon(s2, fill=(110, 27, 41, 255))
    d.line(s2 + [s2[0]], fill=(212, 170, 90, 255), width=10)
    f_d1 = load_font(120, bold=True)
    d.text((768, 752), "D1", fill=(242, 214, 148, 255), font=f_d1, anchor="mm")

    out_path = os.path.join(TEX_DIR, "d1_guild_props_atlas.png")
    im.save(out_path)
    print(f"Saved {out_path} {im.size}")


def make_stone_pilaster():
    """512x512 warm carved limestone block texture."""
    rng = np.random.default_rng(42)
    base = np.full((512, 512, 3), [138, 131, 120], dtype=np.float32)
    grain = rng.normal(0, 7.5, (512, 512, 1))
    base = np.clip(base + grain, 40, 220)
    im = Image.fromarray(base.astype(np.uint8), mode="RGB").filter(ImageFilter.GaussianBlur(0.6))
    d = ImageDraw.Draw(im)
    for y in range(0, 512, 128):
        d.line([(0, y), (512, y)], fill=(86, 80, 72), width=5)
        d.line([(0, y + 4), (512, y + 4)], fill=(166, 158, 146), width=2)
        off = 0 if (y // 128) % 2 == 0 else 128
        for x in range(off, 512, 256):
            d.line([(x, y), (x, y + 128)], fill=(86, 80, 72), width=5)
    out_path = os.path.join(TEX_DIR, "d1_stone_pilaster.png")
    im.save(out_path)
    print(f"Saved {out_path} {im.size}")


def calibrate_palette_textures():
    """Tone-match existing D1 textures to the deep burgundy, deep navy, dark walnut, warm parchment palette."""
    # 1. Deep burgundy crimson enamel (replaces bright red)
    rng = np.random.default_rng(11)
    burg = np.full((512, 512, 3), [114, 26, 39], dtype=np.float32)
    burg += rng.normal(0, 4.0, (512, 512, 1))
    # Subtle vertical lacquer sheen variation
    x_grad = np.sin(np.linspace(0, math.pi * 2, 512))[None, :, None] * 6.0
    burg = np.clip(burg + x_grad, 30, 200)
    Image.fromarray(burg.astype(np.uint8), "RGB").save(os.path.join(TEX_DIR, "d1_crimson_enamel.png"))

    # 2. Deep midnight royal navy enamel
    navy = np.full((512, 512, 3), [29, 48, 82], dtype=np.float32)
    navy += rng.normal(0, 3.5, (512, 512, 1))
    navy = np.clip(navy, 10, 160)
    Image.fromarray(navy.astype(np.uint8), "RGB").save(os.path.join(TEX_DIR, "d1_royal_blue_enamel_tile.png"))

    # 3. Rich dark walnut timber
    walnut = np.full((512, 512, 3), [74, 46, 28], dtype=np.float32)
    y_coord = np.linspace(0, 28, 512)[:, None, None]
    x_coord = np.linspace(0, 6, 512)[None, :, None]
    rings = np.sin(y_coord + np.sin(x_coord) * 2.2) * 10.0
    walnut += rings + rng.normal(0, 3.5, (512, 512, 1))
    walnut = np.clip(walnut, 20, 140)
    Image.fromarray(walnut.astype(np.uint8), "RGB").save(os.path.join(TEX_DIR, "dark_oak_timber.png"))

    # 4. Antique brushed gold/brass
    brass = np.full((512, 512, 3), [184, 142, 70], dtype=np.float32)
    streak = rng.normal(0, 6.0, (512, 1, 1)) + rng.normal(0, 2.5, (512, 512, 1))
    brass = np.clip(brass + streak, 60, 235)
    Image.fromarray(brass.astype(np.uint8), "RGB").save(os.path.join(TEX_DIR, "d1_brushed_brass_tile.png"))

    # 5. Calibrate d1_wall_panel.png warmth & lower wainscoting saturation
    wp_path = os.path.join(TEX_DIR, "d1_wall_panel.png")
    if os.path.exists(wp_path):
        wp = np.asarray(Image.open(wp_path).convert("RGB"), dtype=np.float32)
        # Shift bright white/grey toward warm aged parchment and darken blue slightly
        luma = wp.mean(axis=2, keepdims=True)
        warm_tint = np.array([1.03, 0.98, 0.87], dtype=np.float32)
        wp = np.where(luma > 130, wp * warm_tint * 0.94, wp * np.array([0.78, 0.82, 0.92]))
        Image.fromarray(np.clip(wp, 0, 255).astype(np.uint8), "RGB").save(wp_path)

    print("Calibrated palette textures in", TEX_DIR)


if __name__ == "__main__":
    make_guild_props_atlas()
    make_stone_pilaster()
    calibrate_palette_textures()
