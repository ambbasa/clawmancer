#!/usr/bin/env python3
"""
Single source of truth for Clawmancer D1 Fantasy Guild Arcade dimensions.
Scale: 1,000 mm = 3.000 Godot units (MM = 0.003).
Preserves Jolt Physics capsule/coin scale while matching the measured concept art 1:1.
"""

MM = 0.003
Y_FLOOR = -2.280

# 1. Workshop Room (90° L-Corner Cutaway): 3,400 x 3,400 x 2,600 mm
ROOM_W_MM = 3400
ROOM_D_MM = 3400
ROOM_H_MM = 2600
ROOM_W = ROOM_W_MM * MM        # 10.200 u
ROOM_D = ROOM_D_MM * MM        # 10.200 u
ROOM_H = ROOM_H_MM * MM        # 7.800 u
ROOM_HALF = ROOM_W * 0.5       # 5.100 u
Y_CEIL = Y_FLOOR + ROOM_H      # 5.520 u

# 2. Claw Machine (CLAWMANCER): 950 x 900 x 1,920 mm (680 mm clearance above)
CLAW_W = 950 * MM              # 2.850 u
CLAW_D = 900 * MM              # 2.700 u
CLAW_H = 1920 * MM             # 5.760 u
CLAW_TOP_Y = Y_FLOOR + CLAW_H  # 3.480 u (clearance to Y_CEIL = 2.040 u = 680 mm)
CLAW_STAGE_POS = (-1.95, 0.0, -3.55)

# 3. Coin Pusher (COIN PUSHER): 920 x 780 x 1,710 mm
PUSHER_W = 920 * MM            # 2.760 u
PUSHER_D = 780 * MM            # 2.340 u
PUSHER_H = 1710 * MM           # 5.130 u
PUSHER_TOP_Y = Y_FLOOR + PUSHER_H  # 2.850 u
PUSHER_STAGE_POS = (3.75, 0.0, 1.35)

# 4. Central 5x4 Battle Table: 1,280 x 1,055 x 740 mm (scale = 1.0 in Main.gd)
BATTLE_W = 1280 * MM           # 3.840 u
BATTLE_D = 1055 * MM           # 3.165 u
BATTLE_H = 740 * MM            # 2.220 u
BATTLE_TOP_Y = Y_FLOOR + BATTLE_H  # -0.060 u
BATTLE_STAGE_POS = (-1.35, 0.0, 2.05)

# D1 Guild Palette (sRGB hex)
PALETTE = {
    "burgundy_deep": "#6e1b29",
    "burgundy_mid": "#852232",
    "navy_deep": "#1b2c4b",
    "navy_mid": "#233961",
    "walnut_dark": "#472b1a",
    "walnut_mid": "#5c3923",
    "gold_antique": "#b98e46",
    "gold_bright": "#d4aa5a",
    "parchment": "#dfd2b8",
    "parchment_dark": "#c5b597",
    "stone_light": "#8e887d",
    "stone_dark": "#5c574f",
    "crystal_cyan": "#4fd8e8",
    "bg_midnight": "#080c16",
}
