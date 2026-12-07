# Clawmancer External Sprite Sheet Assets (`res://assets/`)

`PixelHeroArt.gd` automatically checks this directory before falling back to procedural 64×64 pixel art.
Drop PNG files here and re-import in Godot (or export) to replace any hero or enemy sprite with custom art.

## Folder Structure

- `res://assets/heroes/` — Playable hero sprites (`knight`, `paladin`, `lancer`, `archer`, `musketeer`, `pyro`, `bard`, `rogue`)
- `res://assets/enemies/` — Enemy & boss sprites (`dust`, `mold`, `screw`, `vac`, `collector`, `boss`)

## Supported File Formats (Priority Order)

1. **Combined 2-row Sprite Sheet (Recommended):**
   - `<id>_sheet.png`
   - Frame size: `64×64` px (or any square frame where `frame_h = height / 2` for 2 rows).
   - **Row 0:** `idle` animation (2–4 frames left-to-right, e.g. `256×128` for 4 frames).
   - **Row 1:** `attack` animation (2–4 frames left-to-right; empty trailing frames are automatically skipped).
2. **Separate State Strips:**
   - `<id>_idle.png` (horizontal strip, e.g. `256×64` for 4 frames)
   - `<id>_attack.png` (horizontal strip, e.g. `192×64` for 3 frames)
3. **Single Static Frame:**
   - `<id>.png` (`64×64` px — automatically used for both idle and attack, plus figure box front window)

## Notes

- Transparent background (`RGBA8`), crisp nearest-neighbor pixel art.
- 2-star and 3-star badges (and gold 3-star outline tint) are automatically composited at runtime.
- The first `idle` frame is also automatically used inside the 3D claw machine figure box display window.
