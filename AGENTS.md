# Clawmancer 개발 및 에이전트 필수 지침 (`AGENTS.md`)

> **엔진 / 스택:** Godot 4.7.2 + Jolt Physics (`gl_compatibility` WebGL2 / Desktop Forward+)  
> **관련 상세 문서:** `ASSET_GUIDELINES.md`, `docs/NEXT_SESSION_HANDOFF.md`, `.cursor/skills/README.md`

## 1. 설치된 개발 스킬 우선 적용 원칙 (최우선 · 절대 준수)

1. **스킬 우선 탐색 및 적용 (Skill-First Mandate)**
   - 새로 개발하거나 수정·개선하려는 기능, 3D 프롭/캐릭터, 셰이더·재질, 전투 애니메이션·스킬 VFX, 보스 패턴, UI/HUD, 오디오, 밸런스, 테스트 영역에 **설치된 개발 스킬이 적합할 경우, 임의 코드로 바로 구현하지 말고 반드시 작업 착수 전에 해당 스킬을 먼저 조회하고 그 절차와 품질 기준을 그대로 따른다.**
2. **임시 프리미티브·재탕 금지**
   - 3D 모델링·셰이더·VFX 스킬이 설치되어 있는 영역에서 단순 코드 프리미티브(`BoxMesh`, `TorusMesh`, 저폴리곤 임시 도형)나 기존 단일 이펙트(단순 원형 링 등) 재탕으로 최종 에셋·연출을 대체하지 않는다.
3. **복합 작업의 다중 스킬 결합**
   - 하나의 작업이 여러 분야에 걸치면 관련된 모든 스킬을 함께 적용한다.
   - 예: 푸셔 신규 3D 유물 프롭 제작 → 3D 모델링 + 3D 에셋 QA + 셰이더/재질 + 시각 렌더 검수.
   - 예: 영웅 액티브 스킬·시너지 VFX 개편 → 전투 스킬 폴리싱 + 에너지/셰이더 VFX + 타격감 + 프레임 캡처 검수.
4. **불가피한 예외 보고 의무**
   - 웹 용량/드로우콜 예산이나 엔진 제약 등으로 설치된 스킬 파이프라인을 그대로 쓰기 어려운 경우, 임의로 건너뛰지 말고 사유와 대안을 먼저 사용자에게 명확히 보고한다.

## 2. 개발 영역별 설치 스킬 매핑표

작업 착수 전 아래 표에서 현재 작업과 일치하는 영역의 스킬을 반드시 먼저 확인하고 적용한다.

| 개발 영역 | 우선 적용할 설치 스킬 |
|---|---|
| **3D 프롭 · 캐릭터 · 모델링 & 에셋 QA** | `sculta`, `blender-image-to-3d`, `3d-character-mocap-pipeline`, `asset-qa-3d-object`, `asset-optimization`, `uv-workflow`, `materials`, `lighting`, `anime-style` |
| **전투 스킬 연출 · VFX · 애니메이션 · 타격감** | `game-dev-combat-skill-polish`, `game-dev-combat-animation`, `lightning-energy-skill-vfx`, `game-feel` |
| **셰이더 · PBR 재질 (금속/나무/천/종이 등)** | `godot-shaders`, `3d-metal-material`, `3d-wood-material`, `3d-cloth-material`, `3d-paper-material` |
| **보스전 · 공격 예고 · 전투 메카닉 · 로그라이크** | `boss-design`, `attack-tell`, `parry-guard`, `poise-stagger`, `roguelike` |
| **UI · HUD · 모달 · 모바일 레이아웃** | `game-ui-ux`, `godot-ui-control` |
| **사운드 · BGM · SFX 제작 및 QA** | `game-audio-director`, `asset-qa-audio` |
| **밸런스 · 경제 · 재미/경험 감사 · 플레이테스트** | `game-balance-check`, `experience-engine`, `game-economy-designer`, `game-design-review`, `game-playtest`, `level-design` |
| **Godot 4.7 코어 · 물리 · 성능 · CI 테스트 · 배포** | `godot-3d-essentials`, `godot-animation`, `godot-gdscript`, `godot-nodes-scenes`, `godot-physics`, `physics-tuning`, `godot-gdscript-headless-testing`, `godot-export`, `game-perf`, `save-systems`, `steam-publish` |

## 3. 필수 검증 및 릴리스 게이트

1. **시각 QA 게이트**
   - **3D 프롭 · 캐릭터:** 5뷰 오쏘/렌더 시트로 실루엣·스케일·정면 방향·재질 확인(`asset-qa-3d-object` 기준).
   - **전투 스킬 · VFX:** 스텝드 클록 기반 핵심 프레임(예고 · 임팩트 · 잔상) 캡처 및 가독성 확인(`game-dev-combat-skill-polish` 기준).
   - **UI · 카메라 · 스테이지:** 모바일 세로 및 데스크톱 해상도 헤드리스 렌더 스크린샷으로 겹침·잘림·대비 확인.
2. **Dual-Hz 헤드리스 CI 게이트**
   - 코드·씬·리소스 수정 후 반드시 **120Hz 및 60Hz** 환경 모두에서 `godot/tests/run_ci_gates.gd` 전체 통과를 확인한다(v2.2 기준 328/328 passed, 0 failed).
3. **밸런스 · 시뮬레이션 검증**
   - 전투 수치·경제·유물·시너지 규칙을 변경한 경우 몬테카를로 시뮬레이션으로 승률 분포, 타임아웃율(0%), 승천(A0~A5) 난이도 곡선을 함께 검증한다.
4. **아키텍처 · 예산 준수**
   - `Main.gd` 줄 수 상한(`<= 210`줄), 웹 `index.pck` 용량 및 Draw Call/Triangle 예산은 `docs/NEXT_SESSION_HANDOFF.md` 및 `ASSET_GUIDELINES.md` 기준을 따른다.
