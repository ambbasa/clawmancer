# 클로맨서(Clawmancer) 전체 퀄리티 1000% 상승 마스터 기획안 (`v4.9.6 → v6.0`)

> **작성 기준:** 로컬 작업 트리 `v4.9.6` (베이스 커밋 `6ee38b8`) · Godot 4.7.2 + Jolt Physics (`gl_compatibility` WebGL2 / Steam Forward+)  
> **목적:** 이미 검증된 전투·밸런스 기반 위에 **"인디 히트작 스팀 스토어 첫 스크린샷·첫 60초·50시간 리플레이"** 수준으로 도약하기 위한 8대 필라(Pillar) 상세 설계와 4단계 릴리스 로드맵을 정의합니다. 모든 항목은 실제 코드 실측 수치와 *Experience Engine* 감정/트레이드오프 원칙, 그리고 설치된 43종 스킬에 근거합니다.

---

## 1. 현재 기준선 실측 요약 (`v4.9.6`)

### 1.1 이미 완성된 강력한 토대
- **전투 클라이맥스 & 손맛 (`v4.9` ~ `v4.9.5`):** 보스 포이즈/스태거 브레이크(`BREAK!`), 전열 가드/패링 리포스트, 12분기 비주얼 틴트, 능동 `SMASH!` & 보스 예고 `카운터 강타`, 탭 표적 집중 공격(`Focus Target`), 연쇄 킬 콤보(`2.8s`), 카메라 FOV 줌 펀치, 보스 상단 HP/포이즈 배너, 듀얼 BGM 크로스페이드/덕킹, 24/24 오디오 QA 통과.
- **벤치마크 밸런스 & 무결성 (`v4.9.6`):** TFT/Underlords/Backpack Battles/Mechabellum 수식 기준 쌍곡선 방어력(`100/(100+armor)`), 성급 `1.0/1.50/2.45x`, 피격 데미지 비례 마나, 근접 넉백 자폭 제거, `% MaxHP`/`% ATK` 스케일링. 몬테카를로 시뮬(`seed=20261217`) **`Parity=PASS` · `Determinism=PASS`**, Dual-Hz CI **`120Hz/60Hz 367/367 PASS`**, `Main.gd 202 / 210줄`, 6시너지 `WinHP 63.3%–79.0%` 균일화, 승천 `A0 100% → A5 38.8%`, 이모지 두부 현상 0건.

### 1.2 "1000% 퀄리티"를 가로막는 8대 병목 (실측 근거)
1. **비주얼/조명 컨셉 아트 격차:** [WorkshopStage.gd](file:///c:/Users/cheon/Downloads/project/clawmancer/godot/scripts/stages/WorkshopStage.gd#L61-L83) 에디슨 라이트 2개가 `enable_postfx` 꺼진 WebGL2에서 비활성화되고 [project.godot](file:///c:/Users/cheon/Downloads/project/clawmancer/godot/project.godot#L60-L65) 웹 설정(`msaa=0`, `shadow=512`)과 평면 받침대 때문에 미니어처 장난감 공방의 따뜻한 입체감이 깎입니다. `godot/assets/pc_v2/` 레거시 폴더에 **1,183파일 / 14.93 MB**가 남아 있으며, 데스크톱 푸셔 화면 상단 `COIN PUSHER` 마퀴와 버튼 겹침이 잔존합니다.
2. **삼위일체(크레인·푸셔·전투) 물리 연쇄 부족 & 후반 골드 잉여:** 몬테카를로 결과 후반 종료 골드가 **`175–218G`** 남아돕니다([2026-12-20-autobattler-balance-benchmark.md](file:///c:/Users/cheon/Downloads/project/clawmancer/design/balance/2026-12-20-autobattler-balance-benchmark.md)). 크레인→푸셔→전투가 물리적 연쇄 폭발이 아니라 단순 숫자 전달에 가깝습니다.
3. **아케이드 손맛·스킬 천장(Skill Ceiling) 여지:** [ClawStage.gd](file:///c:/Users/cheon/Downloads/project/clawmancer/godot/scripts/stages/ClawStage.gd)에 캡슐 무게중심(CoM) 그림자 락·인양 긴장 떨림·테크 그랩 보너스가 없고, [PusherStage.gd](file:///c:/Users/cheon/Downloads/project/clawmancer/godot/scripts/stages/PusherStage.gd)에 타이밍형 파친코 배율 게이트가 없습니다.
4. **전투 배치 예고·분기 VFX 차별화 부족:** `PREP` 단계에 인접 오라 연결선(Tether) 및 `먼지 뭉치` 도약/`태엽 나사` 저격 예고 호가 없으며, 보스 2종 외 엘리트 접사(Affix) 다양성이 부족합니다.
5. **첫인상(Title Hub) & HUD 밀도:** 3D 디오라마가 살아 움직이는 타이틀 허브 없이 곧장 플레이 화면으로 진입하고, [HUD.gd](file:///c:/Users/cheon/Downloads/project/clawmancer/godot/scripts/ui/HUD.gd) 시너지 표기가 텍스트 중심이라 TFT식 브론즈/실버/골드 배지 시인성이 부족합니다.
6. **오디오-햅틱 밀도 한계:** BGM이 2트랙(`bgm_workshop.ogg`, `bgm_boss.ogg`)뿐이고 푸셔 피버 전용 스템·X좌표 스테레오 패닝·나무 피규어/황동 래틀 기계 폴리(Foley)가 부족합니다.
7. **리플레이성·메타 동기 부재:** 스타터 캐비닛(덱/특성), 수집 도감(Codex), W5 클리어 후 **무한 모드(Endless Wave 6+)**가 없습니다.
8. **아키텍처 부채 & Steam Deck 미대응:** `BattleStage.gd` **3,559줄**, `BattleCombatVfx.gd` **2,062줄**, `HUD.gd` **1,825줄**, `PusherStage.gd` **1,319줄**, `RunState.gd` **1,440줄**로 비대화되어 있고, 헤드리스 CI에 `Parameter "material" is null.` 경고 1줄과 모달 `focus_neighbor_*` 게임패드 내비게이션 공백이 남아 있습니다.

---

## 2. 융합 핵심 루프 아키텍처 (Triad Chain-Reaction Engine)

세 장르가 따로 노는 구조에서, **한 단계의 묘기(Skill Expression)가 다음 단계에 물리적 보상 폭발로 직결**되는 진짜 경험 엔진(Experience Engine)으로 재설계합니다.

```mermaid
flowchart LR
    Claw["크레인 뽑기 (Tech-Grab / Double-Grab)"] --> Token["황금 토큰·캡슐 물리 낙하"]
    Token --> Pusher["코인 푸셔 (이동형 ×2 배율 게이트 · 연쇄 붕괴)"]
    Pusher --> Super["슈퍼 원소 오브 + SMASH 85% 선충전"]
    Super --> Prep["전투 배치 (오라 연결선 · 적 도약/저격 예고)"]
    Prep --> Battle["전투 (카운터 강타 · 브레이크 · 엘리트 접사)"]
    Battle --> Rain["물리 전리품 폭우 (푸셔 회귀)"]
    Battle --> Anvil["황금 모루 골드 싱크 (25G / 35G / 60G)"]
    Anvil --> Endless["승천 A0~A5 · 무한 웨이브 6+"]
    Rain --> Claw
```

---

## 3. 1000% 퀄리티 상승 8대 필라 (상세 설계)

### Pillar 1. 골든아워 토이메이커 디오라마 & 라이팅/재질 대개편 (`P0`)
- **적용 스킬:** `godot-3d-essentials`, `lighting`, `materials`, `anime-style`, `asset-qa-3d-object`, `asset-optimization`, `uv-workflow`, `blender-image-to-3d`
- **현재 병목:** [WorkshopStage.gd](file:///c:/Users/cheon/Downloads/project/clawmancer/godot/scripts/stages/WorkshopStage.gd) 웹 라이트 비활성화, 웹 그림자 `512px`, 단순 받침대, `pc_v2` 14.93 MB 잔존.
- **핵심 개선안:**
  1. **WebGL2 안전 3점 룩데브 + 컨택트 AO:** `DirectionalLight` 웜 키(`#ffdfad`) + 쿨 림라이트(`#88c4ff`, 셰이더 림 근사) + 베이크드/그라데이션 공방 코너 AO로 WebGL2에서도 **라이트 1개 + 셰이더 림**만으로 스팀 Forward+와 유사한 컨셉 아트 톤을 재현.
  2. **부유 먼지 티끌(MultiMesh Dust Motes) & `tilt_shift.gdshader` 미니어처 심도:** 따뜻한 햇살 콘(`downlight_cone.gdshader`) 아래 24~32개의 저부하 먼지 입자가 느리게 떠다니고, 상하단 미세 틸트시프트로 "진짜 책상 위 미니어처" 착각을 완성.
  3. **성급별 피규어 받침대(Plinth) 차별화:** `1★` 매트 우드 베이스 → `2★` 브러시드 황동 테두리 + 각인 → `3★` 회전 룬 각인 에나멜 페데스탈(MultiMesh 배칭으로 드로우콜 +2 이내).
  4. **`pc_v2` 전수 감사 및 5뷰 오쏘 3D QA:** `godot/assets/pc_v2/`(1,183파일/14.93 MB) 미사용 에셋을 [export_presets.cfg](file:///c:/Users/cheon/Downloads/project/clawmancer/godot/export_presets.cfg)에서 완전 제외/아카이브하고, `battle_rigged` 13종·`battle_weapons` 18종·`props` 6종을 정면·스케일·피벗·색공간(`sRGB`/`Non-Color`) 5뷰 시트로 검수.
- **감정 설계 & 트레이드오프 (Experience Engine):**
  - *감정 전환:* "단순 웹 3D 프로토타입" → **경외감·수집 욕구(Awe & Tactile Warmth)**로 첫 1초의 매력을 고정합니다.
  - *트레이드오프:* 틸트시프트 포스트패스와 그림자/텍스처 밀도 증가로 저사양 모바일 GPU 필레이트 비용이 상승합니다 → `ProfileManager`의 `web_phone` 프로필에서 틸트시프트·먼지 입자를 자동 경량화(드로우/FPS 예산 방어)합니다.
- **완료 기준(DoD):** WebGL2 Draw Calls `<= 80`, Triangles `<= 60,000`, `index.pck <= 12.5 MB`, 데스크톱(`1280×720`)·모바일(`390×844`) 1차 컨셉 아트 대비 조명/실루엣 검수 통과.

---

### Pillar 2. 삼위일체 물리 연쇄 & 후반 골드 싱크 (`P0`)
- **적용 스킬:** `experience-engine`, `game-economy-designer`, `game-balance-check`, `roguelike`
- **현재 병목:** 캠페인 종료 시 잉여 골드 **`175–218G`** 누적, 장르 간 전환이 수치만 전달.
- **핵심 개선안:**
  1. **크레인→푸셔 물리 연쇄:** `더블 그랩`(2캡슐 동시 인양) 또는 `테크 그랩`(저전압/편심 캡슐 회수) 성공 시 **푸셔 상단에 대형 황금 토큰 1개 + 피버 +25%**가 실제로 낙하.
  2. **푸셔→전투 폭발 연쇄:** 푸셔에서 `5+ 코인 동시 낙하(Coin Cascade ×2)` 달성 시 해당 웨이브의 원소 오브가 **`슈퍼 오브`(위력 +35%)**로 승격되며 전투 시작 **`SMASH!` 게이지 85% 선충전**으로 바로 카운터 강타 기회를 제공.
  3. **전투→푸셔 전리품 폭우:** 보스/엘리트 처치 시 단순 숫자 추가 대신 실제 황동 코인/보석/유물 상자가 푸셔 상단 노즐로 빨려 들어가는 짧은 시각 피드백 연출.
  4. **황금 모루(Golden Toymaker Anvil) 하드 싱크 3종:** 후반 `175–218G` 잉여 골드를 의미 있는 파워 스파이크로 전환.
     - `25G`: **유물 단조**(보유 유물 1종 강화 또는 3택 리롤)
     - `35G`: **각인 이식**(원하는 아군에게 지정 각인 부여)
     - `60G`: **마스터 크라운**(1회 한정 영웅 1체 즉시 +1성 승급 또는 `3★+` 오버피드 +2레벨)
  5. **도금 계약(Gilded Contracts):** 웨이브 진입 전 고위험/고보상 계약 3택 1(예: *"부스 HP 1 소비 대신 엘리트 유물 + 35G"*, *"적 공격 +15% 대신 푸셔 코인 2배"*).
- **감정 설계 & 트레이드오프:**
  - *감정 전환:* "돈이 남아도 쓸 데 없는 후반 이완" → **연쇄 쾌감(Chain Satisfaction) & 긴장감 있는 투자 고민(Strategic Tension)**으로 전환합니다.
  - *트레이드오프:* `마스터 크라운(60G)`과 `슈퍼 오브`가 후반 파워 인플레를 유발할 수 있습니다 → 도입 후 반드시 `run_battle_balance_sim.gd` 봇 정책에 골드 싱크를 반영해 `A0~A5` 및 `SKILLED > AVERAGE > CASUAL` 단조성을 재검증합니다.
- **완료 기준(DoD):** 몬테카를로 시뮬 후반 잔여 골드 평균 `175–218G → <= 65G`, `TO% = 0.0%`, `A5 Clear 20%–45%`, `Parity=PASS` 유지.

---

### Pillar 3. 크레인 · 푸셔 10배 촉각 아케이드 손맛 (`P0`)
- **적용 스킬:** `game-feel`, `physics-tuning`, `godot-physics`
- **현재 병목:** 조준 시 무게중심 가독성 및 인양 서스펜스가 약하고, 푸셔 투입은 단순 드롭 위치 조절에 머무름.
- **핵심 개선안:**
  1. **크레인 CoM 정밀 그림자 락(Precision Shadow Lock):** 발톱 바로 아래 캡슐 무게중심(CoM)과 일치하면 바닥 링이 `앰버 → 에메랄드`로 잠금 점멸(미세 보정 손맛 극대화).
  2. **인양 서스펜스 흔들림 & 저전압 스릴러 연출:** 상승 중 캡슐이 기울어질 때 0.05s 미세 펄스 + 긴장감 있는 케이블 마찰음 + 집게 LED 급점멸. 저전압 상태에서 떨어지지 않고 건지거나, 편심 오뚝이/금속 자성을 벽면 걸기로 회수하면 **`TECH GRAB! +5G`** 팝업.
  3. **푸셔 이동형 파친코 배율 게이트 3종:** 백월 페그보드 하단에 느리게 좌우 왕복하는 게이트(`×2 코인` / `★ 원소 오브` / `피버 부스트`) 배치. 코인 투하 타이밍을 맞추면 즉시 황금 링 폭발과 함께 보너스가 터집니다.
  4. **가장자리 아슬아슬 코인 반짝임(Edge-Teeter Glint):** 낙하 직전 구역(`Z in [0.95, 1.25]`)에 놓인 코인·유물에 림 반짝임을 강조해 "한 개만 더 밀면 떨어진다!"는 도박적 몰입 극대화.
- **감정 설계 & 트레이드오프:**
  - *감정 전환:* "운에 맡기는 미니게임" → **손끝 숙련도(Agency & Mastery)와 아찔한 서스펜스(Thrilling Near-Miss)**를 극대화합니다.
  - *트레이드오프:* CoM 락 힌트가 지나치게 쉬우면 크레인 도전이 사라지고, 튜토리얼 첫 뽑기(`tutorial_first_claw_success_20_20`)를 방해할 수 있습니다 → CoM 링은 물리력 보정이 아닌 순수 시각 피드백으로만 제공하고 튜토리얼 강제 성공률 20/20을 유지합니다.
- **완료 기준(DoD):** 60Hz/120Hz/144Hz 터널링 0건, `tutorial_first_claw_success_20_20 = 20`, 크레인/푸셔 프레임 타임 `p99 < 16.6ms`.

---

### Pillar 4. 전투 스펙터클 · 배치 전술 예고 · 조우 다양성 (`P1`)
- **적용 스킬:** `game-dev-combat-skill-polish`, `game-dev-combat-animation`, `attack-tell`, `boss-design`, `poise-stagger`, `parry-guard`, `godot-shaders`
- **현재 병목:** `PREP` 단계에서 인접 오라와 적 기습이 보이지 않고, `impact_decal_cool.gdshader` 활용 및 2성 12분기 고유 연출 차별화가 미완성.
- **핵심 개선안:**
  1. **배치(`PREP`) 실시간 전술 예고선(Tactical Preview):**
     - 아군 드래그 시 인접 오라(`back_guard`, `flank_armor`, `vanguard_haste`, `mana_spark`, `lone_blade`)를 빛나는 황동/청록 테더(Tether) 선으로 즉시 연결.
     - 적 `먼지 뭉치`의 후열 도약 포물선 예고 호, `태엽 나사`의 최원거리 저격 조준선을 반투명으로 표시해 **배치하는 5초가 TFT급 두뇌 싸움**이 되도록 개선.
  2. **스텝드 클록 VFX 12분기 차별화 & 잔류 그라운드 데칼:**
     - `BattleStage.step_qa_frame()`으로 6영웅·12분기·2보스의 예고/임팩트/잔상을 캡처해 블라인드 채점.
     - 풀링된 `impact_decal_cool.gdshader`로 화염 운석(그을음), 빙하 찌르기(서리 결정), 전격 돌진(타버린 번개 자국) 데칼을 짧은 시간(2.5s) 바닥에 남겨 난전의 무게감 극대화.
  3. **보스 2페이즈 환경 조명 시프트:** `붉은 도장` / `파쇄 롤러` HP 50% 이하 광폭화 시 보드 코너 라이트와 배경 림이 웜 골드 → 크림슨/앰버 경보색으로 부드럽게 전환(접근성 `reduce_flashing` 존중).
  4. **엘리트 전투 접사(Affix) 3종:** `철갑 코팅`(시작 보호막+포이즈 +30%), `과열 태엽`(공속 +18%·사망 시 작은 화염 폭발), `재생 윤활유`(4초마다 6% 회복). 매 런 W2/W4 엘리트 노드가 다른 공략을 요구합니다.
- **감정 설계 & 트레이드오프:**
  - *감정 전환:* "운으로 배치하고 구경하는 자동 전투" → **예측·카운터 배치의 지적 쾌감(Tactical Outplay)과 보스전의 드라마(Epic Spectacle)**로 격상합니다.
  - *트레이드오프:* 예고선과 데칼이 과하면 `v4.8` 이전처럼 난잡해질 수 있습니다 → `PREP` 예고선은 선택/드래그 시 강조하고, 전투 데칼은 풀 상한 `<= 6개`·알파 `<= 0.45`로 제한합니다.
- **완료 기준(DoD):** 6영웅·2보스 스텝드 클록 시각 QA 통과, `v46_zero_alloc_hot_combat_spawners` 유지, `reduce_flashing` 토글 연동 확인.

---

### Pillar 5. AAA 인디 UI/UX · 살아있는 3D 타이틀 허브 · 온보딩 (`P1`)
- **적용 스킬:** `game-ui-ux`, `godot-ui-control`, `a11y-debugging`
- **현재 병목:** 즉시 플레이 진입(타이틀 허브 부재), 텍스트형 시너지 패널, 데스크톱 푸셔 상단 `COIN PUSHER` 마퀴 겹침.
- **핵심 개선안:**
  1. **살아있는 3D 디오라마 타이틀 허브:** 게임 시작 시 따뜻한 공방 디오라마를 천천히 궤도 회전(Orbit)시키며, 중앙 `CLAWMANCER` 황동 엠블럼과 함께 `새 런 시작` / `계속하기`(스냅샷 존재 시) / `데일리 챌린지` / `승천 A0~A5` / `도감` 배치. 시작 클릭 시 카메라가 그대로 크레인 안으로 부드럽게 다이브(Seamless Swoop).
  2. **TFT식 인터랙티브 시너지 레일 & 유물 스트립:** 화면 좌측에 컴팩트한 브론즈/실버/골드 배지(아이콘 모양+색상 이중 코딩으로 색맹 완벽 대응)로 활성 시너지와 유물을 표시. 마우스오버/탭 시 해당 유닛 하이라이트 + 상세 카드 팝업.
  3. **데스크톱 푸셔 `COIN PUSHER` 마퀴 겹침 수정 & 스프링 모달:** [HUD.gd](file:///c:/Users/cheon/Downloads/project/clawmancer/godot/scripts/ui/HUD.gd) 상단 바 세이프 마진/배치를 조정해 마퀴 가림 0건 확보. 모든 모달 등장/버튼 클릭에 0.14s 스프링 스케일과 `ui_click` 사운드를 부여하고, **런 종료 화면에 MVP 유닛·DPS 파이차트·시너지 배지·골드 흐름 요약 카드** 제공.
  4. **접근성 기준 준수:** 모바일 세로 터치 영역 `>= 44×44px`, `Galmuri11.ttf` 기반 100% 두부 없음(`v49b_zero_emoji_tofu_in_scripts`).
- **감정 설계 & 트레이드오프:**
  - *감정 전환:* "툴/데모 같은 첫 화면" → **"돈 주고 산 프리미엄 인디 게임"**이라는 즉각적인 신뢰감과 직관적 정보 인지(Effortless Clarity).
  - *트레이드오프:* 3D 궤도 타이틀이 웹 첫 로딩 시간과 모바일 초기 프레임을 소모할 수 있습니다 → 기존 `WorkshopStage`/`ClawStage` 씬을 재사용(추가 씬/에셋 0 KB)하여 로딩 비용을 0에 가깝게 억제합니다.
- **완료 기준(DoD):** 데스크톱(`1280×720`)·모바일(`390×844`)·Steam Deck(`1280×800`) 3해상도 헤드리스 스크린샷 겹침/잘림 0건, 터치 영역 `>= 44px`.

---

### Pillar 6. 3트랙 적응형 사운드 바이블 & 공간 기계 폴리 (`P1`)
- **적용 스킬:** `game-audio-director`, `asset-qa-audio`, `plinkfx`
- **현재 병목:** BGM 2트랙뿐, 푸셔 피버 전용 스템·스테레오 패닝·기계식 장난감 폴리 부족.
- **핵심 개선안:**
  1. **3트랙 적응형 BGM (`bgm_pusher_fever.ogg` 추가):** `공방/크레인 ↔ 푸셔 피버 ↔ 보스전` 3단 듀얼 플레이어 크로스페이드(0.6s) 및 브레이크/카운터 강타 `-6 dB` 덕킹.
  2. **`plinkfx` 코드 생성 & 마스터링 신규 SFX 7종:**
     - 나무 피규어 착지 `똑딱(wood_clack)`
     - 푸셔 코인 연쇄 `펜타토닉 상승 차임(cascade_chime_1..5)`
     - 크레인 케이블 인양 텐션 `pulley_strain`
     - 황동 버튼/모달 호버·닫기(`ui_brass_hover`, `ui_brass_close`)
     - `TECH GRAB` 성공 벨 & `황금 모루` 망치 타격(`anvil_strike`)
  3. **보드 X좌표 스테레오 패닝 (`-0.55 ~ +0.55`):** 전장 왼쪽/오른쪽 공격과 코인 낙하 위치가 헤드폰/스피커에서 입체적으로 들리도록 경량 `AudioStreamPlayer` 패닝 또는 2D 버스 매핑(WebGL2 `"Sample"` 호환 방식 유지).
- **감정 설계 & 트레이드오프:**
  - *감정 전환:* "반복되는 효과음" → **아케이드 오락실 앞에 실제로 서 있는 듯한 ASMR급 물리 몰입감(Tactile Auditory Pleasure)**.
  - *트레이드오프:* WAV 파일 추가로 `index.pck`가 소폭 증가할 수 있습니다 → 모노 22.05kHz~32kHz 짧은 원샷(< 0.4s) + OGG 압축으로 전체 오디오 증가량을 `<= 350 KB` 이내로 제한합니다.
- **완료 기준(DoD):** `python tools/qa_audio_assets.py` 전 파일 100% 통과(앞무음 `< 25ms`, 피크 `<= -1.0 dBFS`), 총 오디오 용량 `<= 1.4 MB`.

---

### Pillar 7. 50시간 로그라이크 리플레이성 & 메타 성장 (`P2`)
- **적용 스킬:** `roguelike`, `level-design`, `save-systems`, `game-economy-designer`
- **현재 병목:** 매 런 시작 조건이 동일하고, W5 클리어 후 바로 끝나며, 수집 보상 허브가 없음.
- **핵심 개선안:**
  1. **스타터 아케이드 캐비닛 3종 (Slay the Spire식 런 변주):**
     - `표준 황동 캐비닛`: 균형형 (기존 `v4.9.6` 기본)
     - `마그넷 과부하 캐비닛`: 시작 `자석 코일 Lv1` + 자성 캡슐 비율↑, 초기 골드 `-6G`
     - `황금 잭팟 캐비닛`: 푸셔 코인 배율↑ + `잭팟` 시너지 +1, 부스 최대 HP `2`
  2. **토이메이커 수집 도감(Codex) & 업적 해금 디오라마 테마:** 6영웅/12분기/12유물/7적·보스·각인 수집률 추적 + 승천/업적 달성 시 공방 테이블/마퀴 테마 스킨(`황동 공방 / 달빛 서재 / 로얄 에메랄드`) 해금.
  3. **무한 웨이브 모드(`Endless Wave 6+`):** W5 최종 보스 격파 후 "승리 종료" 또는 "무한 도전 계속" 선택 가능. 6웨이브 이후 스케일링+엘리트 접사 중첩으로 빌드 완성의 카타르시스를 끝까지 시험.
- **감정 설계 & 트레이드오프:**
  - *감정 전환:* "1회 클리어 후 끝나는 짧은 웹게임" → **"다음엔 이 캐비닛으로 3성 검성 + 무한 10웨이브를 찍어보자!"는 장기 목표(Fulfillment & Curiosity)**.
  - *트레이드오프:* 세이브 스키마 확장(`SAVE_VERSION := 5`) 및 캐비닛별 밸런스 변수가 늘어납니다 → 기존 `SaveManager` 마이그레이션/손상 복구 CI 게이트에 `v4 -> v5` 업그레이드 검증을 추가하고, 신규 캐비닛 2종을 몬테카를로 시뮬에 편입합니다.
- **완료 기준(DoD):** `v4 -> v5` 세이브 무손실 마이그레이션 CI 통과, 3캐비닛 모두 `A0` 클리어 가능(편차 `<= 15%`), Endless W6~W10 `TO% = 0%`.

---

### Pillar 8. 모듈러 아키텍처 · 물리 무결성 · Steam/Web 출시 완결 (`P2`)
- **적용 스킬:** `refactor`, `godot-gdscript`, `physics-tuning`, `godot-gdscript-headless-testing`, `steam-publish`, `godot-export`, `game-cg-director`, `youtube-shorts-studio`
- **현재 병목:** 5개 대형 스크립트(총 `10,205줄`), 헤드리스 `Parameter "material" is null.` 경고 1줄, 게임패드 내비게이션 0건, 인계 문서 노후화.
- **핵심 개선안:**
  1. **행동 불변 모듈 분리 (`refactor`):**
     - `BattleStage.gd`(3,559줄) → `BattleActorFactory.gd` / `BattleInputController.gd` / `BattleJuiceController.gd` + 슬림 `BattleStage.gd` (`<= 1,400줄`)
     - `BattleCombatVfx.gd`(2,062줄) → `BattleVfxPools.gd` / `BattleSkillVfx.gd`
     - `HUD.gd`(1,825줄) → `HudThemeFactory.gd` / `HudSynergyRail.gd` / `HudModalQueue.gd`
  2. **CI 경고 0화 & 물리 60/120/144Hz 감사:** `Parameter "material" is null.` 근본 원인 제거, `ClawPhysicsRig.gd`/`PusherStage.gd` CCD 및 보간 감사, [docs/NEXT_SESSION_HANDOFF.md](file:///c:/Users/cheon/Downloads/project/clawmancer/docs/NEXT_SESSION_HANDOFF.md) 및 `tools/verify_clawmancer.py` 최신화.
  3. **Steam Deck Verified 완전 대응:** 전 모달 `focus_neighbor_*` 방향키 체인 + `ui_cancel`(B/ESC) 닫기 + `ui_accept` 확인 + `1280×800` 가독성 및 컨트롤러 글리프 힌트.
  4. **출시 · 홍보 자동화 패키지:** SteamPipe `app_build.vdf`/Depot 스크립트, 30초 스팀 트레일러 콘티(`game-cg-director`), 9:16 세로 쇼츠 훅/캡처 템플릿(`youtube-shorts-studio`).
- **감정 설계 & 트레이드오프:**
  - *감정 전환:* "개발자/모드 유지보수가 불안한 모놀리스" → **버그 없이 빠르게 진화하고 스팀·웹·모바일 어디서든 매끄러운 신뢰도(Polish & Trust)**.
  - *트레이드오프:* 대규모 파일 분리는 회귀 버그 위험이 높습니다 → 기능 추가 턴과 분리해 **순수 리팩터링 전용 PR/단계**로 수행하고 전/후 Dual-Hz CI(`367+`) 및 몬테카를로 결정론 해시를 100% 대조합니다.
- **완료 기준(DoD):** `Main.gd <= 210`, `BattleStage.gd <= 1,500`, Dual-Hz CI **경고 0건 · 0 failed**, 키보드/게임패드만으로 전체 1런 완주 가능.

---

## 4. 4단계 릴리스 실행 로드맵 (`v5.0 → v6.0`)

| 릴리스 | 핵심 포함 필라 | 플레이어 체감 임팩트 | 위험도 | 주요 검증 게이트 |
| :---: | --- | :---: | :---: | --- |
| **`v5.0` Vertical Polish** | **Pillar 1** (라이팅·먼지·3단계 받침대·`pc_v2` 슬림화) + **Pillar 5-핵심** (3D 궤도 타이틀·TFT 시너지 레일·마퀴 겹침 수정) + **Pillar 4-핵심** (`PREP` 오라/도약 예고선) | **"완전히 다른 게임처럼 보인다!"** 첫인상 10배 도약 | 중 | 3해상도 스크린샷 QA · `index.pck <= 12.5 MB` · CI 0 failed |
| **`v5.2` Triad Synergy & Tactile** | **Pillar 2** (크레인→푸셔→전투 물리 연쇄·황금 모루·도금 계약) + **Pillar 3** (CoM 그림자 락·`TECH GRAB`·파친코 ×2 게이트) | **"한 판만 더!"** 손맛·골드 소비·중독성 폭발 | 중 | 몬테카를로 잔여골드 `<= 65G` · `tutorial 20/20` · `Parity=PASS` |
| **`v5.5` Spectacle & Audio Bible** | **Pillar 4-확장** (12분기 VFX·데칼·보스 2페이즈 조명·엘리트 접사 3종) + **Pillar 6** (3rd BGM·`plinkfx` SFX 7종·X축 패닝) | **오감 카타르시스 완성** (전투 가독성·사운드 입체감) | 하~중 | 스텝드 클록 블라인드 채점 · `qa_audio_assets.py` 100% |
| **`v6.0` Steam Launch Edition** | **Pillar 7** (스타터 캐비닛 3종·도감·Endless 6+) + **Pillar 8** (대형 스크립트 분리·CI 경고 0화·Steam Deck·홍보 키트) | **50시간 리플레이 & 스팀/웹 정식 출시 완결** | 중 | 패드 단독 완주 · `v4->v5` 세이브 · Dual-Hz 경고 0 |

---

## 5. 의존성 가드레일 (절대 준수 기준)
- **`Main.gd` 줄 수:** `<= 210줄` (현재 `202줄`)
- **Dual-Hz CI (`120Hz` + `60Hz`):** 모든 코드 변경 후 `0 failed`, `v46_zero_alloc_hot_combat_spawners`, `v49b_zero_emoji_tofu_in_scripts (clean=0)`, `tutorial_first_claw_success_20_20 (ok=20)` 유지
- **밸런스 & 결정론:** `run_battle_balance_sim.gd` **`Parity=PASS` · `Determinism=PASS` · `TO% = 0.0%`**
- **가장 빠른 검증 가설 (Map ≠ Territory):** 각 릴리스 구현 전 `v5.0` 타이틀 허브와 `PREP` 예고선은 **먼저 회색박스(Greybox) 플레이테스트로 60초 내 인지 가능 여부**를 확인하고(`experience-engine` 침묵 관찰 프로토콜), 과밀 시 정보 계층을 즉시 절제합니다.

---

## 6. 추천 착수 순서 & 사용자 확인 사항

1. **선행 선택:** 현재 로컬에 검증 완료된 `v4.9.6` (전투 재미 `v4.9.5` + 벤치마크 밸런스 `v4.9.6`)을 **먼저 커밋·WebGL 배포·실브라우저 QA**하고 `v5.0`으로 넘어갈지, 아니면 바로 **`v5.0`** 작업을 누적할지 선택해 주세요.
2. **착수 범위:** 위 4단계 로드맵 중 **`v5.0` (디오라마 라이팅·`pc_v2` 슬림화 + 3D 타이틀 허브 + TFT 시너지 레일 + `PREP` 오라/도약 예고선 + 마퀴 겹침 수정)**부터 바로 착수하는 것을 강력히 추천합니다. (원하시면 특정 Pillar 우선순위 변경도 반영하겠습니다.)
