#!/usr/bin/env python3
"""
Generate high-craft 9-slice 2D Cozy Toymaker Arcade HUD textures
into godot/assets/ui/ for HUD.gd (StyleBoxTexture).
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "ui")
os.makedirs(OUT_DIR, exist_ok=True)


def rounded_grad_box(W, H, radius, top_rgb, bot_rgb, border_outer, border_inner, border_w=4, glossy=False):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Build vertical gradient fill
    ys = np.linspace(0.0, 1.0, H).reshape(H, 1, 1)
    top = np.array(top_rgb, dtype=np.float32).reshape(1, 1, 3)
    bot = np.array(bot_rgb, dtype=np.float32).reshape(1, 1, 3)
    grad = np.clip(top * (1.0 - ys) + bot * ys, 0, 255).astype(np.uint8)
    grad_img = Image.fromarray(np.broadcast_to(grad, (H, W, 3)).copy(), mode="RGB").convert("RGBA")

    # Outer border mask
    mask_out = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask_out).rounded_rectangle([2, 2, W - 3, H - 3], radius=radius, fill=255)

    # Subtle drop shadow
    shadow = Image.new("RGBA", (W, H), (35, 20, 10, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([3, 5, W - 2, H - 1], radius=radius, fill=(38, 22, 10, 110))
    shadow = shadow.filter(ImageFilter.GaussianBlur(2.5))
    img.alpha_composite(shadow)

    # Outer brass/gold rim
    rim = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(rim).rounded_rectangle([2, 2, W - 3, H - 4], radius=radius, fill=border_outer)
    img.alpha_composite(rim)

    # Inner highlight bevel
    in_r = max(4, radius - border_w)
    mask_in = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask_in).rounded_rectangle(
        [2 + border_w, 2 + border_w, W - 3 - border_w, H - 4 - border_w], radius=in_r, fill=255
    )
    inner_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    inner_layer.paste(grad_img, (0, 0), mask_in)
    img.alpha_composite(inner_layer)

    # Crisp inner gold pinstripe
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(
        [2 + border_w + 1, 2 + border_w + 1, W - 4 - border_w, H - 5 - border_w],
        radius=max(3, in_r - 1),
        outline=border_inner,
        width=2,
    )

    if glossy:
        # Arcade dome specular highlight arc on upper half
        hl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        hd = ImageDraw.Draw(hl)
        hd.rounded_rectangle(
            [border_w + 10, border_w + 6, W - border_w - 10, int(H * 0.48)],
            radius=max(6, in_r - 6),
            fill=(255, 245, 220, 72),
        )
        hl = hl.filter(ImageFilter.GaussianBlur(2.0))
        img.alpha_composite(hl)
        # Cute corner sparkle
        cx, cy = W - border_w - 22, border_w + 18
        d.polygon([(cx, cy - 8), (cx + 3, cy - 3), (cx + 8, cy), (cx + 3, cy + 3),
                   (cx, cy + 8), (cx - 3, cy + 3), (cx - 8, cy), (cx - 3, cy - 3)],
                  fill=(255, 248, 215, 210))
    else:
        # Soft top inner shine
        hl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(hl).rounded_rectangle(
            [border_w + 6, border_w + 4, W - border_w - 6, border_w + 12],
            radius=4,
            fill=(255, 252, 240, 85),
        )
        img.alpha_composite(hl)

    return img


def main():
    specs = {
        "hud_pill_cream.png": rounded_grad_box(
            256, 84, 18, (252, 243, 222), (236, 218, 184),
            (178, 130, 56, 255), (245, 218, 152, 230), border_w=4, glossy=False
        ),
        "hud_panel_cream.png": rounded_grad_box(
            256, 256, 22, (252, 244, 226), (238, 221, 188),
            (168, 120, 50, 255), (240, 210, 145, 220), border_w=5, glossy=False
        ),
        "hud_btn_cream.png": rounded_grad_box(
            256, 112, 20, (250, 239, 214), (228, 204, 162),
            (166, 116, 46, 255), (255, 238, 190, 220), border_w=4, glossy=False
        ),
        "hud_btn_cream_hover.png": rounded_grad_box(
            256, 112, 20, (255, 247, 228), (242, 219, 174),
            (204, 150, 62, 255), (255, 245, 206, 245), border_w=4, glossy=False
        ),
        "hud_btn_cream_pressed.png": rounded_grad_box(
            256, 112, 20, (226, 202, 162), (206, 178, 134),
            (142, 96, 36, 255), (230, 196, 128, 200), border_w=4, glossy=False
        ),
        "hud_btn_drop.png": rounded_grad_box(
            320, 144, 28, (226, 62, 50), (168, 28, 24),
            (214, 162, 66, 255), (255, 224, 140, 240), border_w=6, glossy=True
        ),
        "hud_btn_drop_hover.png": rounded_grad_box(
            320, 144, 28, (242, 78, 64), (186, 36, 30),
            (236, 186, 86, 255), (255, 238, 168, 255), border_w=6, glossy=True
        ),
        "hud_btn_drop_pressed.png": rounded_grad_box(
            320, 144, 28, (176, 36, 30), (138, 20, 18),
            (184, 134, 48, 255), (235, 194, 108, 220), border_w=6, glossy=False
        ),
    }
    for name, img in specs.items():
        out = os.path.join(OUT_DIR, name)
        img.save(out, optimize=True)
        print(f"BUILT {name}: {img.size} ({os.path.getsize(out)/1024:.1f} KiB)")


if __name__ == "__main__":
    main()
