"""Deterministic structural verifier for Clawmancer.

Checks:
1. Every character in godot/scripts/*.gd exists in godot/fonts/Galmuri11.ttf (zero tofu/emoji).
2. Every declared signal in godot/scripts/*.gd is both emitted and connected.
3. No dead energy trap references remain in gameplay/HUD scripts.
4. Font file size stays under 600 KB budget.
"""
import glob
import os
import re
import sys
from fontTools.ttLib import TTFont


def main() -> int:
    errors: list[str] = []
    scripts: dict[str, str] = {}
    for p in sorted(glob.glob("godot/scripts/*.gd")):
        with open(p, encoding="utf-8") as f:
            scripts[os.path.basename(p)] = f.read()

    # 1. Font coverage & size budget
    font_path = "godot/fonts/Galmuri11.ttf"
    font_kb = os.path.getsize(font_path) / 1024.0
    if font_kb > 600.0:
        errors.append(f"Font budget exceeded: {font_path} is {font_kb:.1f} KB (limit 600 KB)")
    cmap = set(TTFont(font_path).getBestCmap().keys())
    for name, src in scripts.items():
        for i, line in enumerate(src.splitlines(), 1):
            for ch in line:
                cp = ord(ch)
                if cp < 32:
                    continue
                if cp == 0xFE0F or cp not in cmap:
                    errors.append(f"Missing glyph in {name}:{i}: U+{cp:04X} ({ch})")
                    break

    # 2. Signal wiring
    for name, src in scripts.items():
        for sig in re.findall(r"^signal (\w+)", src, re.M):
            emits = len(re.findall(r"\b" + sig + r"\.emit\(", src))
            conns = sum(len(re.findall(r"\b" + sig + r"\.connect\(", s)) for s in scripts.values())
            if emits == 0 or conns == 0:
                errors.append(f"Unwired signal {name}::{sig} (emit={emits}, connect={conns})")

    # 3. Dead energy trap regression guard
    for name in ("MetaState.gd", "HUD.gd", "Main.gd"):
        for i, line in enumerate(scripts[name].splitlines(), 1):
            if "energy_tea" in line or "MAX_ENERGY" in line or "에너지" in line:
                errors.append(f"Dead energy reference in {name}:{i}: {line.strip()}")

    # 4. Atomic next_uid guard (only incremented inside _create_unit)
    uid_incs = [i for i, l in enumerate(scripts["Main.gd"].splitlines(), 1) if "next_uid +=" in l]
    if len(uid_incs) != 1:
        errors.append(f"Main.gd next_uid += must occur exactly once inside _create_unit (found lines {uid_incs})")

    # 5. Cache cleanup guard
    if "PixelHeroArt.clear_cache()" not in scripts["Main.gd"]:
        errors.append("Main.gd must call PixelHeroArt.clear_cache() in _exit_tree()")

    # 6. Required InputMap actions in project.godot
    with open("godot/project.godot", encoding="utf-8") as f:
        proj_txt = f.read()
    for act in ("claw_left", "claw_right", "claw_up", "claw_down", "claw_drop", "claw_side_view", "claw_shake", "claw_fine", "pause_menu"):
        if f"{act}={{" not in proj_txt:
            errors.append(f"Missing InputMap action in godot/project.godot: {act}")

    if errors:
        print(f"VERIFICATION FAILED ({len(errors)} issues):")
        for e in errors[:25]:
            print("  -", e)
        return 1

    print(f"VERIFICATION PASSED: {len(scripts)} scripts, 0 missing glyphs, 0 unwired signals, font={font_kb:.1f} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
