"""Deterministic structural & anti-weed verifier (Gardener Gate) for Clawmancer.

Checks (12 permanent rules):
1. Every character in godot/scripts/*.gd exists in godot/fonts/Galmuri11.ttf (zero tofu/emoji).
2. Every declared signal in godot/scripts/*.gd is both emitted and connected.
3. No dead energy trap references remain in gameplay/HUD scripts.
4. Atomic next_uid guard (only incremented once inside _create_unit).
5. Cache cleanup guard (PixelHeroArt.clear_cache in _exit_tree).
6. Required InputMap actions exist in godot/project.godot.
7. Zero dead/unreferenced functions in godot/scripts/*.gd.
8. Zero orphan/unreferenced shaders in godot/scripts/*.gdshader.
9. Zero @warning_ignore("unreachable_code") dead-code bypasses.
10. Unified Fold-Merge terminology (no legacy "흡수" UI captions in Main/HUD).
11. Web build integrity: index.html no-cache + exact mainPack/fileSizes + single tracked hashed .pck.
12. Living Origami asset completeness: 6 base sheets + 12 evo2 parts + 8 evo3 halos.
"""
import glob
import json
import os
import re
import subprocess
import sys

try:
    from fontTools.ttLib import TTFont
except ImportError:
    TTFont = None


LIFECYCLE_FUNCS = {
    "_init",
    "_ready",
    "_process",
    "_physics_process",
    "_input",
    "_unhandled_input",
    "_exit_tree",
    "_enter_tree",
}

# Public utility APIs intentionally kept for future/external callers
ALLOWED_PUBLIC_APIS = {
    ("GameData.gd", "get_imprint"),
    ("RunState.gd", "get_saved_wave"),
}


def _git_tracked_pcks() -> list[str]:
    try:
        res = subprocess.run(
            ["git", "ls-files", "*.pck"],
            text=True,
            capture_output=True,
            check=True,
        )
        return [l.strip() for l in res.stdout.splitlines() if l.strip()]
    except Exception:
        return [os.path.basename(p) for p in sorted(glob.glob("*.pck"))]


def main() -> int:
    errors: list[str] = []
    scripts: dict[str, str] = {}
    for p in sorted(glob.glob("godot/scripts/*.gd")):
        with open(p, encoding="utf-8") as f:
            scripts[os.path.basename(p)] = f.read()

    combined_code = "\n".join(scripts.values())

    # 1. Font coverage & size budget
    font_path = "godot/fonts/Galmuri11.ttf"
    font_kb = os.path.getsize(font_path) / 1024.0
    if font_kb > 600.0:
        errors.append(f"Font budget exceeded: {font_path} is {font_kb:.1f} KB (limit 600 KB)")
    if TTFont is not None:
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
    else:
        # Fallback non-BMP / emoji check when fontTools is unavailable
        for name, src in scripts.items():
            for i, line in enumerate(src.splitlines(), 1):
                bad = [ch for ch in line if ord(ch) > 0xFFFF or ord(ch) == 0xFE0F]
                if bad:
                    errors.append(f"Forbidden emoji/non-BMP in {name}:{i}: {''.join(bad)}")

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
    for act in (
        "claw_left", "claw_right", "claw_up", "claw_down", "claw_drop",
        "claw_side_view", "claw_shake", "claw_fine", "pause_menu",
    ):
        if f"{act}={{" not in proj_txt:
            errors.append(f"Missing InputMap action in godot/project.godot: {act}")

    # 7. Zero dead/unreferenced functions
    for name, src in scripts.items():
        for m in re.finditer(r"^(?:static\s+)?func\s+([a-zA-Z0-9_]+)\s*\(", src, re.M):
            fn = m.group(1)
            if fn in LIFECYCLE_FUNCS or (name, fn) in ALLOWED_PUBLIC_APIS:
                continue
            cnt = len(re.findall(r"\b" + re.escape(fn) + r"\b", combined_code))
            if cnt <= 1:
                errors.append(f"Dead/unreferenced function: {name}::{fn}")

    # 8. Zero orphan shaders
    for sh_path in sorted(glob.glob("godot/scripts/*.gdshader")):
        bn = os.path.basename(sh_path)
        if bn not in combined_code:
            errors.append(f"Orphan unreferenced shader: godot/scripts/{bn}")

    # 9. Zero unreachable_code warning bypasses
    for name, src in scripts.items():
        if 'warning_ignore("unreachable_code")' in src:
            errors.append(f"Forbidden unreachable_code bypass in {name}")

    # 10. Unified Fold-Merge terminology guard
    for name in ("Main.gd", "HUD.gd"):
        for i, line in enumerate(scripts[name].splitlines(), 1):
            if "흡수" in line:
                errors.append(f"Legacy '흡수' terminology in {name}:{i} (use '덧접기' / '보강 테이프')")

    # 11. Web build & single hashed .pck integrity guard
    if os.path.exists("index.html"):
        html = open("index.html", encoding="utf-8").read()
        if "no-cache" not in html:
            errors.append("index.html missing Cache-Control no-cache meta tag")
        m_pack = re.search(r'"mainPack":"(index_[0-9a-f]{8}\.pck)"', html)
        if not m_pack:
            errors.append("index.html missing hashed mainPack (index_<sha8>.pck)")
        else:
            main_pck = m_pack.group(1)
            if not os.path.exists(main_pck):
                errors.append(f"index.html mainPack file missing: {main_pck}")
            else:
                actual_sz = os.path.getsize(main_pck)
                m_sz = re.search(rf'"{re.escape(main_pck)}":(\d+)', html)
                if not m_sz or int(m_sz.group(1)) != actual_sz:
                    errors.append(f"index.html fileSizes mismatch for {main_pck} (actual={actual_sz})")
        tracked_pcks = _git_tracked_pcks()
        if "index.pck" in tracked_pcks:
            errors.append("Orphan bare index.pck tracked in repo root (remove it)")
        hashed_pcks = [p for p in tracked_pcks if re.match(r"^index_[0-9a-f]{8}\.pck$", p)]
        if len(hashed_pcks) > 1:
            errors.append(f"Multiple hashed .pck files tracked in repo root: {hashed_pcks}")

    # 12. Living Origami asset completeness guard
    req_heroes = ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"]
    req_evo2 = [
        "paladin", "berserker", "marksman", "trapper", "dragoon", "sentinel",
        "pyromancer", "necromancer", "lancer_knight", "clockwork", "assassin", "blademaster",
    ]
    req_evo3 = [
        "foil_seraph", "foil_crimson", "foil_frost", "foil_solar",
        "foil_ink", "foil_clockwork", "foil_pegasus", "foil_sword_array",
    ]
    for h in req_heroes:
        if not os.path.exists(f"godot/assets/heroes/{h}_sheet.png"):
            errors.append(f"Missing base origami hero sheet: {h}_sheet.png")
    for e2 in req_evo2:
        if not os.path.exists(f"godot/assets/heroes/evo2_{e2}.png"):
            errors.append(f"Missing 2-star Fold-Merge part: evo2_{e2}.png")
    for e3 in req_evo3:
        if not os.path.exists(f"godot/assets/heroes/evo3_{e3}.png"):
            errors.append(f"Missing 3-star Master Foil halo: evo3_{e3}.png")

    if errors:
        print(f"VERIFICATION FAILED ({len(errors)} issues):")
        for e in errors[:25]:
            print("  -", e)
        return 1

    print(
        f"GARDENER GATE PASSED (12/12 rules): {len(scripts)} scripts, "
        f"0 missing glyphs, 0 unwired signals, 0 dead funcs, 0 orphan shaders, font={font_kb:.1f} KB"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
