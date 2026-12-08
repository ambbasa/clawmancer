# Clawmancer (클로맨서) — Master Core Loop, 4-Track Economy & 10-Stage Balance Spec (v0.5)

## 1. Root-Cause Audit of Current Monotony & Balance Gaps
1. **No Meta Loop (Zero 4-Track Outcomes)**: Clearing a wave only yields flat coins; there is no persistent Workshop XP, Unit Bond XP, Rune Jar progression, or Duplicate Essence fusion.
2. **Broken Early-Game Combat Math**:
   - Current Wave 1 total enemy EHP = `364 HP` vs ~`52 DPS` player squad (`~9s` melt, zero tension).
   - Enemy damage (`10–19`) does NOT scale across waves, so frontline tanks take 35–50 hits with zero danger until a sudden Wave 5 Boss wall (`2,600 HP` + `3.5s` seal).
3. **Dead Air on 11m Battlefield**: Enemies spawning at `X = 10.25` at `0.72–1.18 m/s` spend 6–9 seconds walking empty mat before first contact.
4. **Repetitive Stage Structure**: Waves only increment enemy count without distinct stage gimmicks, 3-star mastery objectives, or mid-run Rush events.

## 2. Master Core Loop Architecture (Mapped 1:1 to Reference Loop Diagram)
- **Entry & Daily Loop**:
  - **Energy (Workshop Tea Cups / Tickets)**: Max 10, regenerates over time (`Wait -> Energy`) + Full Refill on Player Level Up + Optional Refill.
  - **Daily Quests -> Sugar Stars -> Glory Workshop Shop**: 3 bite-sized daily goals (e.g., *Grab 10 Boxes*, *Clear 2 Stages*, *Upgrade 1 Rune*) awarding **Sugar Stars** to spend in the Glory Shop for guaranteed Rare/Epic Blueprints & Craft Dust.
- **Core Play Loop (4 Modes)**:
  1. `[Diorama Stage Play]`: Claw Pull (Limited 6–8 Grabs with Strategic Target Priority, not spam) -> 11m Cutting Mat Deployment -> Tactical Auto-Battle.
  2. `[Event / Rush Waves]`: Time-limited Paper Fever Rush (double Paper Dust & Gold drops, high-speed waves).
  3. `[Workshop Assist / Coop]`: Borrow 1 Friend/Guild Champion Standee for tough Boss stages.
  4. `[Continue / Retry]`: Watch/Spend Ticket to revive Workshop Barrier once on Boss wipe.
- **4-Track Outcomes (Post-Stage Rewards)**:
  1. **Workshop (Player) XP -> Level Up -> Full Energy Refill & Permanent Unlocks** (Claw Heads, Max Board Slots, New Chapters).
  2. **Unit Bond XP -> Hero Bond Level Up -> Unlock Poses, Paper Skins & +5% Base Stat Tiers**.
  3. **Paper Dust / Coins -> Manage Craft Rune Jars (4 Slots per Hero) -> Level Up Runes -> Increase Workshop Power**.
  4. **Star Gems -> Special Treat Claw Box (Gacha) -> New Hero/Costume OR Duplicate (`Paper Essence`) -> Rune/Perk Fusion**.

## 3. Currency Sink/Source Model
| Currency | One-Sentence Purpose | Primary Faucets | Primary Sinks |
| :--- | :--- | :--- | :--- |
| **Coins (런 코인)** | Buy in-run claw mods, relics, rerolls, and shop items | Stage clears (`30–140`), enemy drops, interest core | Shop upgrades, rerolls, emergency mods (resets per run) |
| **Paper Dust (종이 가루)** | Level up permanent Craft Runes in Rune Jars | Stage clears (`18–130`), Rush events, Daily Quests | Rune Jar upgrades Lv.1→10 (progressive hard sink) |
| **Sugar Stars (별사탕)** | Exchange for guaranteed blueprints & dust in Glory Shop | Daily Quests, 3-Star Stage Milestones | Glory Shop weekly/daily rotation |
| **Star Gems (별 보석)** | Pull Special Claw Boxes for new heroes/costumes/essence | First-clear 3★ bonuses, Boss clears, Level milestones | Special Claw Box (10-pull pity guaranteed Epic+) |
| **Paper Essence (종이 정수)** | Fuse duplicate pulls into high-tier Runes & Bond Perks | Automatic conversion of duplicate pulls | Rune/Perk Fusion (zero wasted pulls) |

## 4. Calibrated 10-Stage Progression & Balance Table (Chapters 1–2)
- **Combat Pacing Fixes**:
  - First 2 vanguard enemies spawn forward at `X = 7.8` (clash within `2.5s`, zero dead air).
  - Enemy damage scales by `dmg_mult` (`1.00×` → `2.35×`) so tanks take meaningful `30–55%` HP pressure every stage.
  - 3-Star Mastery Rating per stage: `★ Clear`, `★★ Workshop HP Full (0 breaches)`, `★★★ Clear under Target Time / Zero Deaths`.

| Stage | Name | Lanes | Terrain Gimmick | Enemies (Count / Base HP / DMG× / SPD×) | Boss HP | Est. TTK | Rewards (Coin / Dust / XP / Bond) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **1-1** | 공방 정문 정찰 | 중앙 | 딱풀 1 + 자석 1 | 9기 / 95 / 1.00× / 1.00× (`dust, mold`) | - | 24s | 30🪙 / 18✨ / 25XP / 20❤️ |
| **1-2** | 양측면 포위 행군 | 상·하 | 바리케이드 1 + 딱풀 1 | 12기 / 125 / 1.12× / 1.05× (`dust, mold, screw`) | - | 33s | 35🪙 / 24✨ / 32XP / 26❤️ |
| **1-3** | ⚖️ 심판: 고속 돌격 | 전 레인 | 바리케이드 1 + 자석 1 | 16기 / 145 / 1.25× / 1.25× (`dust, screw`) | - | 36s | 45🪙 / 34✨ / 42XP / 34❤️ |
| **1-4** | 문진·스테이플 협공 | 상·하 | 딱풀 2 + 자석 1 | 15기 / 210 / 1.38× / 1.08× (`mold, vac, screw`) | - | 37s | 48🪙 / 40✨ / 50XP / 40❤️ |
| **1-5** | 🚨 보스: 붉은 검수 도장 | 전 레인 | 바리케이드 1 + 자석 1 | 12기 / 235 / 1.50× / 1.05× (`dust, screw, collector`) | 3,800 | 53s | 80🪙 / 65✨ / 80XP / 65❤️ |
| **2-1** | 3레인 전면 압박 | 전 레인 | 바리케이드 2 + 딱풀 1 | 18기 / 290 / 1.65× / 1.10× (`mold, screw, vac`) | - | 39s | 58🪙 / 52✨ / 65XP / 52❤️ |
| **2-2** | ⚖️ 심판: 양면 기습 | 상·하 | 딱풀 2 + 자석 1 | 22기 / 330 / 1.80× / 1.22× (`dust, screw, collector`) | - | 44s | 68🪙 / 64✨ / 78XP / 62❤️ |
| **2-3** | 정예 파쇄 혼성대 | 전 레인 | 바리케이드 1 + 딱풀 1 + 자석 1 | 20기 / 440 / 1.98× / 1.12× (`mold, vac, screw, collector`) | - | 42s | 72🪙 / 72✨ / 90XP / 72❤️ |
| **2-4** | ⚖️ 최종 심판: 총공세 | 전 레인 | 바리케이드 2 + 자석 1 | 24기 / 510 / 2.15× / 1.20× (전 병종) | - | 48s | 85🪙 / 88✨ / 108XP / 86❤️ |
| **2-5** | 🚨 최종 보스: 대형 파쇄 롤러 | 전 레인 | 바리케이드 1 + 딱풀 2 | 16기 / 560 / 2.35× / 1.10× (`mold, vac, screw, collector`) | 11,500 | 52s | 140🪙 / 130✨ / 160XP / 130❤️ |
