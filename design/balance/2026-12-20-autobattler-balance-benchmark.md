# Balance Report: Auto-Battler Benchmark & Monte Carlo Calibration -- 2026-12-20

**Build/base commit:** `6ee38b8` (working tree `v4.9.6`) | **Engine:** Godot 4.7.2 + Jolt Physics | **Seed:** `20261217` (`dt=0.05s`)
**Evidence used:** Real-engine headless Monte Carlo (`godot/tests/run_battle_balance_sim.gd`, `n=150/wave`, `n=60/synergy`, `n=40/hero`, `n=80/ascension`, `n=60/SMASH`) + Dual-Hz CI (`120Hz` & `60Hz`: `367 passed, 0 failed`)

---

## Executive Summary

Clawmancer's combat math was benchmarked against modern auto-battlers (**Teamfight Tactics**, **Dota Underlords**, **Backpack Battles**, and **Mechabellum**) and rebuilt to eliminate five structural defects: flat armor decay, flat late-game skill/synergy scaling, flat incoming tank mana, live-reuse starting mana wipe, and basic-attack melee knockback self-sabotage. The simulation harness also achieved **live-to-headless parity (`Parity=PASS`)** and **determinism (`Determinism=PASS`)** after isolating actor cooldown RNG to `RunState.rng` and modeling ranged projectile travel time headlessly. Across all six synergy archetypes, Wave 5 viability converged into a tight `63.3%–79.0%` surviving-HP band (lifting `Fire3_Frost3` from `18.3%` to `100% / 74.5% WinHP`), all six heroes achieved balanced role DPS shares (`14.0%–31.0%`), Ascension A0–A5 forms a smooth monotonic ramp (`100% -> 38.8%`), and timed Counter-SMASH provides a `+11.7%` Wave 5 Boss agency boost.

---

## Industry Auto-Battler Benchmark Comparison

| Combat Pillar | Industry Reference | Pre-Overhaul Clawmancer (`v4.9.5`) | Calibrated Clawmancer (`v4.9.6`) | Impact |
|---|---|---|---|---|
| **Armor Mitigation** | **TFT / Underlords**: `100 / (100 + Armor)` (linear EHP, scales W1–W5) | Flat subtraction `dmg - 2/4` (27% DR in W1, 3.6% DR vs W5 Boss) | Hyperbolic `100 / (100 + Armor)` (`Iron2=+16`, `Iron4=+30`, `Sentinel=+20`) | Consistent `13.8%–23.1%` DR from W1 to W5 Boss |
| **Star Scaling** | **TFT**: `1.0x / 1.8x / 3.24x` | `1.0x / 1.45x / 2.00x` (+branch ~`1.65x / 2.3x`) | `1.0x / 1.50x / 2.45x` (+branch ~`1.75x / 2.85x`) | Meaningful 3-star carry climax payoff |
| **Skill & Synergy Scaling** | **TFT / Backpack Battles**: `% MaxHP` shields & `% ATK` procs | Flat shields (`36/30/16`) & flat procs (`7/8/9/12` dmg) fell off in W5 | `% MaxHP` shields/thorns/shatter & `% ATK` Volt/Fire4 procs | Every synergy remains relevant in W5 Boss |
| **Mana Economy** | **TFT**: Attack mana + damage-taken `% MaxHP` mana + start mana | Flat `+4` per hit; reused prep actors wiped start mana to `0.0` | `clamp(3 + 28 * dmg/max_hp, 3, 14)` + preserved `22%` start mana on reuse | Tanks cast clutch shields vs Boss slams; live matches sim |
| **Positional CC / Knockback** | **Mechabellum / TFT**: Knockback only on deliberate CC/AoE/ranged | Every `crit`/`fire`/`volt` basic hit pushed enemies `0.12m` out of melee range | Removed melee auto-knockback; kept on `SMASH!`, `glacial_thrust`, ranged crits (`0.10m`) | Eliminated melee Fire DPS tax (`Fire3_Frost3`: `18.3% -> 100%`) |
| **Hero Power Budgets** | **TFT / Underlords**: Pure Tank > Bruiser HP; Epic carries scale | Common Spearman (`165 HP`, `9.2 DPS`) beat Warrior (`155 HP`, `6.8 DPS`) & Epic Duelist (`118 HP`) | Warrior `175 HP` (Pure Tank), Spearman `150 HP` (Bruiser), Mage `60 mana`, Duelist `136 HP` + blink shield + `<45%` execute | Clear combat triangle; zero dominant or dead heroes |
| **Iron 2 vs Iron 4 Rule Gate** | **TFT**: Tier 4 unlocks signature rule-changer | Bug: `had_bulwark_shield` triggered AoE stun at Iron 2 | Fixed: `had_bulwark_shield = (iron_lv >= 4)` | Prevents Iron 2 quadruple-dipping |

---

## Verified Monte Carlo Simulation Results (`seed=20261217`, `dt=0.05s`)

- **Parity Check (Real GLB+VFX vs Headless Fast-Sim):** `PASS`
- **Determinism Check:** `PASS` (`t1=29.45s, t2=29.45s, hp1=0.127, hp2=0.127`)
- **Timeout Rate (`TO%`):** `0.0%` across all AVERAGE & SKILLED waves (`0.7%` on 1/150 CASUAL W4 run; `0.0%` W1/W2/W3/W5)

### 1. Archetype Wave-by-Wave Snapshot (`n=150/wave`)

| Archetype | Wave | Win% | TO% | MedTTK | P10–P90 TTK | WinHP% | LossEHP% | AvgUnits | Avg2★+ |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **CASUAL** | W1 | 86.7% | 0.0% | 15.2s | 10.5–26.4s | 77.7% | 77.9% | 2.29 | 0.03 |
| **CASUAL** | W2 | 77.3% | 0.0% | 16.8s | 9.6–28.7s | 86.3% | 69.0% | 3.47 | 0.20 |
| **CASUAL** | W3 | 45.3% | 0.0% | 20.2s | 8.3–30.5s | 55.6% | 78.3% | 3.62 | 0.42 |
| **CASUAL** | W4 | 54.0% | 0.7% | 13.0s | 7.1–21.9s | 55.9% | 62.6% | 4.29 | 0.77 |
| **CASUAL** | W5 | 37.3% | 0.0% | 19.9s | 9.1–30.2s | 50.1% | 74.4% | 4.85 | 1.04 |
| **AVERAGE** | W1 | 95.3% | 0.0% | 11.0s | 6.4–23.9s | 89.8% | 50.0% | 2.85 | 0.05 |
| **AVERAGE** | W2 | 98.0% | 0.0% | 10.0s | 6.9–20.6s | 97.1% | 74.1% | 4.23 | 0.31 |
| **AVERAGE** | W3 | 90.0% | 0.0% | 13.6s | 10.1–21.7s | 80.5% | 46.2% | 5.09 | 0.49 |
| **AVERAGE** | W4 | 96.0% | 0.0% | 9.2s | 6.9–13.3s | 79.2% | 60.2% | 5.71 | 0.91 |
| **AVERAGE** | W5 | 72.0% | 0.0% | 18.4s | 11.5–26.2s | 54.4% | 31.7% | 5.79 | 1.30 |
| **SKILLED** | W1 | 99.3% | 0.0% | 8.0s | 5.4–15.2s | 96.0% | 42.0% | 3.38 | 0.09 |
| **SKILLED** | W2 | 100.0% | 0.0% | 7.9s | 5.5–10.0s | 99.8% | 0.0% | 4.89 | 0.57 |
| **SKILLED** | W3 | 100.0% | 0.0% | 10.0s | 7.5–14.3s | 92.9% | 0.0% | 5.91 | 1.19 |
| **SKILLED** | W4 | 96.7% | 0.0% | 6.9s | 5.6–10.1s | 98.9% | 34.5% | 5.99 | 2.30 |
| **SKILLED** | W5 | 96.7% | 0.0% | 12.3s | 9.7–16.3s | 89.6% | 24.8% | 5.99 | 3.35 |

### 2. Full 5-Wave Campaign Clear Rate (A0, 3 Booth HP, Real Retry Loop, `n=150`)

| Archetype | Clear Rate | Avg HP on Clear | Wave Deaths (W1/W2/W3/W4/W5) | Gold Flow (Earn / Spend / End) |
|---|---:|---:|---|---|
| **CASUAL** | **62.0%** | 1.96 / 3 | `0 / 1 / 24 / 7 / 25` | `156 / 0 / 190` |
| **AVERAGE** | **96.0%** | 2.70 / 3 | `0 / 0 / 0 / 0 / 6` | `184 / 0 / 218` |
| **SKILLED** | **100.0%** | 2.97 / 3 | `0 / 0 / 0 / 0 / 0` | `177 / 36 / 175` |

### 3. Controlled Synergy Power Audit (Wave 5 Final Boss, 2× 2★ Branched + 4× 1★, 0 Orbs, `n=60`)

| Comp | Pre-Overhaul Win% | Post-Overhaul Win% | MedTTK | WinHP% | Verdict |
|---|---:|---:|---:|---:|---|
| `NoSyn_6u` | 0.0% | **0.0%** | 6.7s | 0.0% | Properly punishes ignoring synergies |
| `Iron3_Fire2` | 96.7% | **100.0%** | 20.0s | **74.4%** | Balanced tank/detonate core |
| `Fire3_Frost3` | 18.3% | **100.0%** | 14.2s | **74.5%** | Fixed (+81.7pp winrate recovery via melee KB fix & Duelist shield) |
| `Volt3_Iron3` | 86.7% | **100.0%** | 14.7s | **63.3%** | Balanced chain-stun carry comp |
| `All6_Balanced` | 76.7% | **100.0%** | 18.2s | **79.0%** | Rewarding 6-unique rainbow payoff |
| `Clockwork_Iron` | n/a | **100.0%** | 15.4s | **76.1%** | Viable drone swarm + self-destruct |
| `Jackpot_Volt` | n/a | **100.0%** | 14.7s | **66.5%** | Viable crit-gold + Volt overdrive |

### 4. Symmetric 6-Hero Carry Parity Audit (Wave 5, 2★ Branched Carry + Fixed 2★ Anchor in 6-Hero Shell, `n=40`)

| Hero | Branch Tested | Win% | MedTTK | Carry DPS Share | Role Verdict |
|---|---|---:|---:|---:|---|
| `hero_warrior` | `paladin` | 100.0% | 18.2s | **14.0%** | Pure frontline tank & guard anchor |
| `hero_cavalry` | `lancer_knight` | 100.0% | 14.7s | **17.2%** | Fastest clear via backline charge stun |
| `hero_spearman` | `dragoon` | 100.0% | 18.6s | **21.7%** | Mid-line vuln & chill bruiser |
| `hero_mage` | `pyromancer` | 100.0% | 15.1s | **28.3%** | Reliable fast-cast AoE ignition nuker |
| `hero_duelist` | `blademaster` | 100.0% | 15.0s | **29.3%** | True Epic execute carry |
| `hero_archer` | `marksman` | 100.0% | 18.2s | **31.0%** | Top single-target backline sniper |

### 5. Ascension Difficulty Curve (`SKILLED`, Full 5-Wave Campaign, `n=80/tier`)

| Ascension | Booth HP | Enemy HP | Enemy ATK | Boss ATK | Enemy APS | Clear% | Avg HP | Deaths (W1/W2/W3/W4/W5) |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| **A0** | 3 | 1.00x | 1.00x | 1.00x | 1.00x | **100.0%** | 2.95 | `0 / 0 / 0 / 0 / 0` |
| **A1** | 3 | 1.18x | 1.12x | 1.16x | 1.03x | **100.0%** | 2.92 | `0 / 0 / 0 / 0 / 0` |
| **A2** | 3 | 1.40x | 1.26x | 1.34x | 1.07x | **100.0%** | 2.84 | `0 / 0 / 0 / 0 / 0` |
| **A3** | 3 | 1.68x | 1.45x | 1.56x | 1.12x | **92.5%** | 2.45 | `0 / 0 / 0 / 0 / 6` |
| **A4** | 2 | 2.00x | 1.68x | 1.80x | 1.17x | **66.3%** | 1.60 | `0 / 0 / 5 / 3 / 19` |
| **A5** | 2 | 2.30x | 1.90x | 2.04x | 1.22x | **38.8%** | 1.48 | `0 / 2 / 14 / 3 / 30` |

### 6. Active Player Agency Delta (`SMASH!` / Counter-SMASH vs Passive, `AVERAGE`, `n=60`)

| Encounter | Passive Win% | Active SMASH Win% | Agency Delta | Avg SMASH Uses (Counters) |
|---|---:|---:|---:|---:|
| **W3 Mid-Boss** | 98.3% | **100.0%** | `+1.7%` | 1.15 (0.73 counters) |
| **W5 Final Boss** | 80.0% | **91.7%** | **`+11.7%`** | 1.87 (0.83 counters) |

---

## Remaining Observations & Next Check

1. **Gold Surplus in Late Runs (`End=175–218G`)**: Sim bots only buy 2 claw mods and do not buy Forge Amps/Emblems/Extra Deploy Slots. Live playtest telemetry should verify whether real players spend surplus gold on Forge/Slots.
2. **Wave 4 Swarm Pace (`AVERAGE 9.2s`)**: Wave 4 clears slightly faster than Wave 3 (`13.6s`) because 5 non-boss enemies receive simultaneous AoE cleave — works cleanly as a fast power-fantasy wave between W3 and W5 Bosses.
3. **Next Check**: Re-run `run_battle_balance_sim.gd` and Dual-Hz CI (`367/367`) after any future hero/relic/orb change. Revert or retune if `A5 Clear%` drops `<15%` or any synergy falls `<50%` WinHP.
