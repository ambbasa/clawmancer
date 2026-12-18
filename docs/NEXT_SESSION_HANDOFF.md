# Clawmancer 2.0 — 다음 세션 개발 인계 지침 및 상세 개발계획

> **기준 시점:** 2026-12-15 (로컬 커밋 `e88223d` 기준)  
> **엔진 / 스택:** Godot 4.7.2 + Jolt Physics (`gl_compatibility` / WebGL2 / Steam Forward+)  
> **프로젝트 컨셉:** D1 판타지 길드 아케이드 공방(90° L자 코너) 안의 3D 인형뽑기 + 2단 코인 푸셔 + 5×4 테이블톱 오토배틀러 로그라이트

---

## 1. 다음 세션 시작 시 필수 확인 사항 (최우선)

1. **원격 푸시 선행 실행**
   - 최신 커밋 `e88223d` (GLB/WebP 압축, SFX 7종, 8종 개조 파츠, UI 정렬·대비 수정, 웹 빌드 `index.pck` 11.38 MiB)는 로컬 `main`에만 반영되어 있음.
   - GitHub Pages(`https://ambbasa.github.io/clawmancer/`) 라이브 반영을 위해 먼저 아래 명령을 실행:
     ```bash
     git push origin main
     ```
2. **작업 전 기준선(CI 게이트) 확인**
   - 코드 수정 전후로 반드시 33개 CI 게이트를 실행해 회귀 여부를 확인:
     ```bash
     timeout 30 /home/spark/.local/bin/godot --headless --path godot --script res://tests/run_ci_gates.gd
     ```
   - 통과 기준: `CLAWMANCER_V2_CI: 33 passed, 0 failed`

---

## 2. 필수 개발 지침 (절대 준수 규칙)

### 2.0 설치된 개발 스킬 우선 적용 원칙 (최우선 · 절대 준수)
- **스킬 우선 적용:** 개발·수정·개선하려는 기능, 3D 프롭/캐릭터, 셰이더/재질, 전투 애니메이션/스킬 VFX, 보스 패턴/어택 텔, UI/HUD, 오디오, 밸런스, 테스트 영역에 **설치된 개발 스킬이 적합하면 반드시 해당 스킬을 먼저 조회하고 그 절차와 품질 기준을 따라 구현한다.**
- **임시 프리미티브·재탕 금지:** 3D 모델링·셰이더·VFX 스킬로 고품질 제작이 가능한 대상을 `BoxMesh`/`TorusMesh` 같은 임시 코드 도형이나 단순 기본 링 이펙트 재탕으로 끝내지 않는다.
- **영역별 스킬 매핑 & 검수 기준:** 전체 영역별 설치 스킬 목록(3D/셰이더/VFX/보스/UI/오디오/밸런스/Godot 4.7 CI)과 시각·Dual-Hz(120Hz & 60Hz) QA 게이트는 루트 `AGENTS.md`를 최우선 기준으로 따른다.

### 2.1 성능 & 릴리스 예산 (CI 하드 게이트)
| 항목 | Steam (Desktop) | Web (Mobile/Browser) | 현재 실측 (`e88223d`) |
| --- | --- | --- | --- |
| Draw Calls | `<= 115` | `<= 85` | Steam `108` / Web `76` |
| Triangles | `<= 150,000` | `<= 65,000` | Steam `119,612` / Web `61,057` |
| Skeletons | `<= 6` | Claw 페이즈 `0` | Steam `3` / Web Claw `0` |
| `Main.gd` 줄 수 | `<= 210` 줄 | 동일 | **`209` 줄** (여유 1줄 — 추가 로직은 별도 스크립트 분리 필수) |
| Web `index.pck` | — | `< 36.5 MiB` | **`11.38 MiB`** (`11,927,792 bytes`) |
| Web MSAA | — | `0` (비활성) | `0` |

### 2.2 에셋·텍스처·GLB 파이프라인 규칙
- **무텍스처 표면 금지:** 3대 머신(인형뽑기·푸셔·배틀 테이블) 및 워크샵 GLB는 모든 표면(발광 LED 제외)에 UV 매핑과 PBR 텍스처 적용을 유지한다.
- **GLB 압축 파이프라인:** GLB를 재생성(`tools/build_*_glb.py`)한 뒤에는 반드시 `python3 tools/compress_glb_textures.py`를 실행해 불투명 PNG를 JPEG q86(최대 1024px)로 압축한다. (동일 `bufferView`를 공유하는 복수 glTF 이미지의 `mimeType`이 모두 갱신되는지 유지)
- **Godot 텍스처 임포트 규칙:** 신규 `.jpg` / `.png` 텍스처의 `.import` 파일은 `compress/mode=1`(Lossy WebP), `compress/lossy_quality=0.8`을 적용해 `index.pck` 용량 급증을 방지한다.
- **GLB 재임포트 시 캐시 정리:** `godot/assets/stage_modular/` 내 추출 텍스처를 교체할 때는 `godot/.godot/imported/`의 해당 GLB `.scn` 및 `.ctex` 캐시를 함께 삭제한 뒤 `godot --headless --path godot --import`를 실행한다.

### 2.3 UI / 렌더링 / QA 규칙
- **시각 검수 필수:** 3D 머신, 카메라, HUD, 모달을 수정하면 반드시 `1280×720` 헤드리스 렌더(`xvfb-run` + `--rendering-method gl_compatibility`)로 스크린샷을 캡처하고 직접 눈으로 확인한다.
- **UI 정렬 및 포커스 대비:** 모달/패널은 `PRESET_CENTER` 단독 호출 대신 명시적 중앙 앵커(`0.5`) + 오프셋 + `GROW_DIRECTION_BOTH`를 사용한다. 크림 톤 버튼의 `font_color`, `font_hover_color`, `font_focus_color`는 어두운 갈색(`#3b2412` / `#261508`) 대비를 유지한다.
- **`CameraRig` 탐색 주의:** `CameraRig`는 `SubViewport` 내부에 있으므로 테스트/캡처 스크립트에서 `main.find_child("CameraRig", true, false)`로 찾는다.
- **아키텍처 경계:** `Main.gd`는 209줄로 상한(210줄)에 도달했으므로, 신규 기능은 `ClawStage.gd`, `PusherStage.gd`, `BattleStage.gd`, `RunState.gd`, 전용 UI/모듈 스크립트에 배치한다.

---

## 3. 현재까지 완료된 마일스톤 요약

| 단계 | 내용 | 상태 |
| --- | --- | --- |
| **Phase 1~3** | 실측 블루프린트 3대 머신(인형뽑기·2단 푸셔·배틀 테이블), D1 90° L자 워크샵, 360° 오빗 카메라, 3페이즈 루프, 물리 분리(비활성 머신 프리즈) | 완료 |
| **Phase 4** | 3대 머신 + 런타임 메시 전 표면 100% UV 텍스처 매핑(0 untextured), 6종 심리스 PBR 타일, 배틀/푸셔/캡슐 VFX | 완료 |
| **V2 개선 1** | GLB 텍스처 압축(`25.25 → 3.83 MiB`) + Lossy WebP `.ctex` 최적화로 웹 `index.pck` `44 → 11.38 MiB` 달성, Win64 `Clawmancer.exe` 빌드 | 완료 |
| **V2 개선 2** | 아케이드 기계음 SFX 7종 마스터링 WAV(`118 KiB`) 생성 및 `AudioManager`(8채널) + 집게·푸셔·합성 연동 | 완료 |
| **V2 개선 3** | 집게 커스텀 파츠 4종 → **8종** 확장(`vr2_hold`, `rubber_tip`, `stopper`, `drop_brake` 물리 연동) + 2열 D1 개조 공방 모달 정렬·대비 수정 | 완료 |
| **V2 개선 4** | 외곽 딥 슬레이트 길드홀 배경(`#141926`) 정비 및 CI 33/33 통과 | 완료 |

---

## 4. 다음 세션 상세 개발계획 (Phase 5 → Phase 7)

원본 기획서(`docs/claw_renewal_spec.md`, `docs/clawmancer-master-loop-stage-balance.md`) 기준 미구현 핵심 항목을 우선순위 순으로 정리한다.

### Phase 5 — "현실 100% 인형뽑기" 물리·조작·생태계 완성 (최우선)

1. **빠른 아케이드 타이머 템포 전환 (`ClawStage.gd`, `RunState.gd`, `HUD.gd`)**
   - 기존 횟수 제한(`grabs_left`) 중심 흐름을 **실시간 타이머 모드**(일반 웨이브 **28초** / 보스 긴급 **15초**)로 전환(또는 룰 토글 지원, CI 호환 유지).
   - `0초` 도달 시: 집게가 이미 하강/인양 중이면 마지막 1회 투하 완료까지 허용, `IDLE` 상태면 즉시 페이즈 종료.
   - 투하 완료 후 강제 원점 복귀를 제거해 연속 조작 속도감 확보.
2. **2층 적층 경품 물리 생태계 4종 구현 (총 20~24개)**
   - **봉제인형 (`plush`, 상단 8~10개):** 단일 `RigidBody3D` + 복합 콜라이더(머리/몸통/팔다리 홈 + 실제 `ㄷ`자 종이 태그 고리) + 집게 접촉 시 시각 젤리 스쿼시.
   - **3D 피규어 박스 (`box`, 하단 5~6개):** 레어/에픽/2성 영웅, `CENTER_OF_MASS_MODE_CUSTOM` 편심 무게중심으로 뒤집기/걸기 공략 지원.
   - **가챠 캡슐 (`capsule`, 하단 3~4개):** 구형 저마찰(`SphereShape3D`), 잘 구르는 물리 특성.
   - **실물 꽝/버프 소품 (`junk`, 하단 4개):** `rock`(무거운 다면체, HP+), `can`(구르는 원기둥, 방어+), `rubberduck`(고마찰 오리, 공속+).
3. **오락실 시점 & 깊이감 조작 (`CameraRig.gd`, `ClawStage.gd`)**
   - `Q/E`, `Tab`, `우클릭`으로 **0.18초 원터치 스냅**(정면 `0°` ↔ 좌측 `-90°`) + 카메라 방향 기준 `WASD` 이동축 자동 회전.
   - 마우스 미세 패럴랙스(`±10°`) 추가.
   - 순정 상태에서는 `aim_ring`/탑뷰를 숨기고 천장 LED 그림자·레일 눈금으로 거리감 판단(레이저 개조 구매 시에만 조준선 활성화).
4. **흔들기(`R`) & 틸트(TILT) 경보 시스템**
   - `R` 키로 캐비닛 무료 흔들기(충격 임펄스 부여).
   - 1회 사용 시 틸트 경고 토스트 + 경고음, 연속 2회째 `TILT` 발동으로 3초간 조작 잠금.
5. **나머지 공방 개조 파츠 3종 확장 (`GameCatalog.gd`, `ClawStage.gd`, `ModShopModal.gd`)**
   - `l_hook` (L자 갈고리 팁 — 박스 모서리/인형 태그 걸기 특화)
   - `swivel` (롱 와이어·회전 스위블 — 스윙/회오리 테크닉 특화 vs 스윙 댐퍼)
   - `fine_gear` (`Shift` 정밀 감속 기어)
   - 8종 → 11종 확장 시 `ModShopModal`에 `ScrollContainer` 적용해 `1280×720` 및 모바일 해상도 넘침 방지.

### Phase 6 — 사운드 고도화, 대기석 루프 & 밸런스 튜닝

1. **사운드 피드백 보강 (`tools/build_arcade_sfx.py`, `AudioManager.gd`)**
   - 재질별 충돌음 3종(봉제 푹신함 / 박스 둔탁함 / 캡슐·금속 튕김), 10초 카운트다운 비프, 틸트 경보음, 공방 BGM 루프(경량 OGG/WAV) 추가.
2. **대기석(6칸) & 자동 합성 우선 판정 (`RunState.gd`, `BattleStage.gd`)**
   - 대기석 6칸 초과 획득 시 **자동 합성 가능 여부를 먼저 판정**하고, 합성이 불가능한 경우에만 즉시 코인 환급 + 토스트 알림.
3. **웨이브 1~5 밸런스 & 보스전 튜닝**
   - 5웨이브 적 조합 및 보스(`boss_red_stamp`, `boss_shred_roller`) 체력·공격력·스킬 쿨타임 실전 플레이테스트 및 조정.
   - 푸셔 원소 오브(화염·빙결·번개·치유) 버프 수치와 전투 시너지 가독성 강화.

### Phase 7 — 코드 구조화 & 멀티플랫폼 최종 출시

1. **`ClawStage.gd` 모듈 분리 리팩토링 (현재 1,282줄)**
   - 경품 스폰/생태계(`ClawPrizeSpawner.gd`), 집게 물리 제어(`ClawPhysicsRig.gd`), 비주얼/이펙트(`ClawVisuals.gd`)로 분리해 유지보수성과 테스트 용이성 확보.
2. **자동화 QA & 회귀 테스트 보강**
   - 신규 4종 개조 파츠(`vr2_hold`, `rubber_tip`, `stopper`, `drop_brake`) 및 Phase 5 타이머/틸트/경품 생태계 검증을 `run_ci_gates.gd`에 추가(33 → 40+ 게이트).
   - 4개 핵심 뷰(워크샵·뽑기·푸셔·배틀 + 개조 모달) 자동 캡처 스크립트를 `godot/tests/`에 상시 통합.
3. **배포 패키징**
   - Web 빌드(`index.html`, `index.pck < 36.5 MiB`) GitHub Pages 자동 검증.
   - Win64(`Clawmancer_Win64.zip`) 배포 번들 및 Steamworks 메타데이터/아이콘 정리.

---

## 5. 핵심 파일 맵 & 자주 쓰는 명령어

### 주요 소스 파일
- **오토로드/데이터:** `godot/resources/schemas/GameCatalog.gd`, `godot/autoload/RunState.gd`, `godot/autoload/AudioManager.gd`, `godot/autoload/EventBus.gd`
- **스테이지:** `godot/scripts/Main.gd`(209줄 상한), `godot/scripts/stages/ClawStage.gd`, `godot/scripts/stages/PusherStage.gd`, `godot/scripts/stages/BattleStage.gd`, `godot/scripts/stages/CameraRig.gd`
- **UI:** `godot/scripts/ui/HUD.gd`, `godot/scripts/ui/ModShopModal.gd`
- **빌드/툴 스크립트:** `tools/build_{claw_cabinet,pusher,battle_board}_glb.py`, `tools/compress_glb_textures.py`, `tools/build_arcade_sfx.py`

### 핵심 CLI 명령어
```bash
# 1. CI 릴리스 게이트 (33/33 통과 필수)
timeout 30 /home/spark/.local/bin/godot --headless --path godot --script res://tests/run_ci_gates.gd

# 2. 에셋 재임포트
timeout 90 /home/spark/.local/bin/godot --headless --path godot --import

# 3. Web 릴리스 빌드 (index.pck < 36.5 MiB 확인)
timeout 90 /home/spark/.local/bin/godot --headless --path godot --export-release "Web" ../index.html
ls -lh index.pck

# 4. Windows 64비트 릴리스 빌드
mkdir -p godot/build/win64
timeout 90 /home/spark/.local/bin/godot --headless --path godot --export-release "Windows Desktop" build/win64/Clawmancer.exe
```

---

## 6. 다음 세션 첫 프롬프트 추천 (복사해서 바로 사용)

> `docs/NEXT_SESSION_HANDOFF.md`를 읽고, 먼저 CI 33/33 통과 여부를 확인한 뒤 **Phase 5(현실 100% 인형뽑기 타이머 28초/15초 전환, 2층 적층 4종 경품 물리 생태계, Q/E 원터치 시점 스냅 & R 흔들기/틸트 경보)**부터 순서대로 구현해줘.
