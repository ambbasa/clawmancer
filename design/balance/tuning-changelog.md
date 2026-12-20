# Clawmancer Tuning Change Log

## 2026-12-20 -- Auto-Battler Benchmark Combat Overhaul (`v4.9.6`, base commit `6ee38b8`)

- **Why:** Benchmarked Clawmancer combat math against TFT, Dota Underlords, Backpack Battles, and Mechabellum (`design/balance/2026-12-20-autobattler-balance-benchmark.md`). Fixed 5 structural defects: flat armor late-game decay, flat late-game skill/synergy constants, flat tank incoming mana, starting mana wipe on board reuse, and melee basic-hit knockback self-sabotage (which had dropped `Fire3_Frost3` to `18.3%`).
- **Core Formula Changes (`godot/scripts/stages/BattleStage.gd`, `BattleCombatSkills.gd`, `BattleCombatVfx.gd`):**
  - Armor mitigation: flat `dmg - armor` -> hyperbolic `round(dmg * 100 / (100 + armor))` (`Iron 2 = 16`, `Iron 4 = 30`, `Sentinel = +20`).
  - Iron synergy HP: `+24% / +48%` -> `+18% / +30%`; fixed `had_bulwark_shield` to trigger only at `Iron >= 4`.
  - Star scaling: `1.0x / 1.45x / 2.00x` -> `1.0x / 1.50x / 2.45x`.
  - Tank incoming mana: flat `+4.0` -> `clamp(3.0 + 28.0 * (dealt / max_hp), 3.0, 14.0)`.
  - Board reuse starting mana: `0.0` -> `round(max_mana * 0.22)`.
  - Knockback: removed unconditional `0.12m` push on melee basic `crit/fire/volt` hits; kept on `SMASH!`, `glacial_thrust`, and ranged crits (`0.10m`).
  - Scaled flat procs/shields to `% MaxHP` / `% ATK`: `taunt_slam` (`22+12%` / Paladin `34+18%`), `sentinel` (`18+10%`), `iron` opening shield (`10% / 15%`), `iron` thorns (`2.5% / 3.8%`, Paladin `+4%`), `iron` shield-break (`10% MaxHP`), `fire` detonate shield (`11% / 17%`, defensive `source.get("max_hp", 150)`), `fire4` splash (`28% ATK`), `volt` 3rd-hit chains (`55% ATK x1` / `90% ATK x3` + `0.35s` stun), `frost` chill ATK debuff (`-15% / -22%`) + Frost 4 `2.5s` opening chill + shatter splash (`10% / 16%` target MaxHP + `+10` mana), `clockwork` drone self-destruct (`42% MaxHP`).
  - Simulation parity: headless ranged projectile flight timer in `BattleCombatVfx.gd` + `cd` RNG moved to `RunState.rng` -> `Parity=PASS`.
- **Hero & Branch Changes (`godot/resources/schemas/GameCatalog.gd`, `BattleCombatSkills.gd`):**
  - `hero_warrior`: `HP 155 -> 175`, `max_mana 65 -> 60`.
  - `hero_spearman`: `HP 165 -> 150`, `APS 0.92 -> 0.90`.
  - `hero_archer`: `HP 92 -> 96`, `ATK 9 -> 10`; `marksman` `atk_mult 1.20 -> 1.14`, `crit_mult 1.65 -> 1.50`; `storm_ranger` chain `0.75 -> 0.95`.
  - `hero_mage`: `HP 88 -> 94`, `ATK 12 -> 13`, `APS 0.78 -> 0.82`, `max_mana 70 -> 60`.
  - `hero_cavalry`: `HP 150 -> 146`; `lancer_knight` `atk_mult 1.18 -> 1.26`, `charge_mult 1.85 -> 2.15`.
  - `hero_duelist`: `HP 118 -> 136`, `ATK 12 -> 13`, `APS 1.04 -> 1.06`, `max_mana 55 -> 50`; `flash_execute` gains `18% MaxHP` shield and `2.15x` execute damage below `45%` target HP (`+0.15x` Blademaster).
- **Wave & Ascension Calibration (`BattleStage.gd`, `RunState.gd`):**
  - `WAVE_ENEMY_HP_SCALE`: `[1.90, 2.75, 3.70, 5.25, 5.55]` -> `[2.15, 3.55, 5.45, 10.60, 7.60]`.
  - `WAVE_ENEMY_ATK_SCALE`: `[1.50, 1.88, 2.25, 2.75, 3.05]` -> `[1.68, 2.25, 2.72, 3.45, 4.15]`.
  - Ascension HP: `[1.0, 1.18, 1.40, 1.68, 2.00, 2.30]`, ATK: `[1.0, 1.12, 1.26, 1.45, 1.68, 1.90]`, Boss ATK: `[1.0, 1.16, 1.34, 1.56, 1.80, 2.04]`, APS: `[1.0, 1.03, 1.07, 1.12, 1.17, 1.22]`.
- **Verified Effect (`seed=20261217`, Dual-Hz CI `367/367 PASS`):**
  - `Parity=PASS`, `Determinism=PASS`, `CASUAL 62.0%` < `AVERAGE 96.0%` < `SKILLED 100.0%`.
  - All 6 W5 synergy comps viable with `63.3%–79.0%` WinHP (`Fire3_Frost3` `18.3% -> 100% / 74.5% WinHP`), `NoSyn_6u = 0.0%`.
  - Symmetric 6-Hero Carry DPS shares: `14.0%` (Paladin) to `31.0%` (Marksman), 100% viable.
  - Ascension ramp: `A0 100% -> A3 92.5% -> A4 66.3% -> A5 38.8%`.
  - Active SMASH agency delta: `+11.7%` on W5 Boss (`80.0% -> 91.7%`).
- **Next Check:** Next live playtest / WebGL telemetry batch (`n >= 100` runs). Revert or retune if A5 drops `<15%` or any core synergy drops `<50%` WinHP.
