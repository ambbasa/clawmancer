# Clawmancer (클로맨서) — Gameplay Elevation GDD v0.4

## 1. Benchmark Synthesis
- **Slotbound**: Explosive Prism jackpot dopamine, zero-waste Fold-Merge absorption & branching T1→T2→T3 evolutions, Judgement Waves & backline-sniping Boss encounters.
- **Dungeon Clawler**: Swappable Claw Heads (Standard / Wide / Magnet / Vacuum) and physical bin gimmicks (device capsules, shredder cogs).
- **Mechabellum**: Wide tactical battlefield (`11.0m × 6.8m`), clear unit range/role differentiation, flanking cavalry AI, and pre-battle multi-lane enemy telegraphs.
- **Thronefall**: Crisp 1–2 minute wave rhythm and placeable papercraft defense structures on the battlefield.

## 2. Expanded Cutting Mat Arena (`11.0m × 6.8m`)
- **Total Mat**: `X: -0.2 .. +10.8`, `Z: -3.4 .. +3.4` (6.5× larger than v0.3's `4.4 × 2.6m`).
- **Zone 1 — Ally Deployment (`X: 0.15 .. 5.60`)**: Free-form placement supporting 3 lanes (Top `Z=-2.1`, Mid `Z=0`, Bot `Z=+2.1`) and 3 depth rows (Frontline / Midline / Backline).
- **Zone 2 — Center Skirmish & Terrain (`X: 4.4 .. 8.0`)**: Per-wave papercraft terrain features:
  - *Glue Pool (딱풀 웅덩이)*: `-42%` enemy move speed.
  - *Magnet Clip Pad (자석 클립 장판)*: `+25%` ally attack speed.
  - *Cardboard Barricade (골판지 바리케이드)*: physical lane obstacle forcing enemy detour.
- **Zone 3 — Enemy Entry Gates (`X: 10.35`)**: 3 lanes with pre-battle 3D pulsing telegraph arrows & floating wave composition badges.

## 3. Role-Distinct Ranges, Flanking & Boss Encounters
- **Warrior**: `1.15m` melee, `3.0m` taunt radius.
- **Spearman**: `2.15m` 2nd-line reach.
- **Cavalry / Duelist**: Fast hop (`2.1–2.25 m/s`) with outer-flank / backline-priority targeting.
- **Mage / Archer**: `5.4m` / `6.6m` long-range artillery.
- **10-Wave Escalation**: Waves 3 & 7 are Judgement Waves; Wave 5 Boss (**붉은 검수 도장**) snipes farthest backline unit with a `0.85s` warning tell; Wave 10 Boss (**대형 파쇄 롤러**) telegraphs and slams a full-lane sweep.
- **Real-Time DPS Meter**: Throttled (`0.25s`) live damage breakdown per unit on the right clipboard HUD.
