# 클로맨서 3D 토이 PBR 에셋 규격 (`ASSET_GUIDELINES`)

신규 에셋은 종이 공예 규칙(무광, `roughness >= 0.88`, `SPECULAR_DISABLED`, `paper_glb` 셰이더)을 **더 이상 사용하지 않으며**, 아케이드 토이 피규어 PBR 규격을 따른다.

- **에셋 배치 및 A/B 우선 전환:** 원본 `godot/assets/pc_v2/`는 읽기 전용으로 보존하고 절대 수정하지 않는다. 신규 에셋은 `godot/assets/pc_v3/` 아래에 `pc_v2`와 **동일한 상대 경로 및 파일명**으로 둔다(예: `godot/assets/pc_v3/stage_3d/battle_tray_frame.glb`, `godot/assets/pc_v3/toy_2mv/hero_warrior.glb`).
- **경로 해석:** 모든 스크립트는 `AssetPaths.resolve("<rel>")`를 통해 `res://assets/pc_v3/<rel>` 존재 여부를 먼저 확인하고, 없으면 `res://assets/pc_v2/<rel>`로 자동 폴백한다.

---

## 0. 설치된 개발 스킬 우선 적용 원칙 (필수)

- 신규 3D 프롭(푸셔 유물·부품·조각·오브 등), 캐릭터, 머신, 머티리얼·셰이더, 전투 VFX, 오디오 에셋을 제작하거나 개선할 때 **설치된 개발 스킬이 해당 작업에 적합하면 반드시 작업 전에 해당 스킬을 먼저 조회하고 그 파이프라인과 품질·QA 기준을 그대로 따른다.**
- 3D 모델링·셰이더·VFX 스킬이 설치된 영역에서 코드 임시 프리미티브(`BoxMesh`, `TorusMesh`, 저폴리곤 임시 도형)나 단일 기본 이펙트(단순 원형 링 등) 재탕으로 최종 결과물을 대체하는 것을 금지한다.
- 주요 적용 스킬:
  - 3D 모델링 · 최적화 · QA: `sculta`, `blender-image-to-3d`, `3d-character-mocap-pipeline`, `asset-qa-3d-object`, `asset-optimization`, `uv-workflow`, `materials`, `lighting`, `anime-style`
  - 셰이더 · 재질 · 전투 VFX · 타격감: `godot-shaders`, `game-dev-combat-skill-polish`, `game-dev-combat-animation`, `lightning-energy-skill-vfx`, `game-feel`, `3d-metal-material`, `3d-wood-material`, `3d-cloth-material`, `3d-paper-material`
  - 오디오: `game-audio-director`, `asset-qa-audio`
- 전체 영역별 스킬 매핑과 시각/CI 검수 게이트는 저장소 루트의 `AGENTS.md`를 따른다.

---

## 1. 좌표 · 크기 · 네이밍

- **포맷/축:** glTF 2.0 `.glb` 1파일 1에셋, **+Y Up**, 미터 단위(1유닛 = Godot 장면 단위).
  - 캐비닛 내부 공간: `BIN_W 2.45 / BIN_D 2.20 / BIN_H 3.35`, 보드 트레이: 약 `10.9 × 7.5`.
  - 영웅·적은 **높이 1.0 정규화** 유지(코드에서 영웅 `scale` 약 `1.22`, 적 `0.88~1.02` 곱함).
- **정면 방향:** 기존 `pc_v2/toy_2mv/hero_warrior.glb`가 보는 정면 방향을 기준으로 일치시킨다(코드가 영웅 `rotation.y = +0.52`, 적 `-0.52` 적용).
- **피벗(원점):**
  - 영웅·적·받침 = 발바닥 중심 `(0, 0, 0)`
  - 무기·방패 = 손잡이 쥐는 위치
  - 캐비닛 = 바닥 중심(앞면이 카메라 방향)
  - 보드 = 중심 바닥
- **변환/네이밍:** Export 전 Apply All Transforms(스케일 `1.0`, 회전 `0`, 음수 스케일 금지). 파일명 `snake_case` 소문자(`<종류>_<이름>[_변형].glb`), 메시 노드 `<이름>_mesh`, 재질 `mat_<부위>`.

---

## 2. 폴리곤 예산 (삼각형 수)

화면 내 동시 최대 부하 기준: 적 최대 26마리, 영웅 약 10기 이하. 총합 목표 **데스크톱 High ≤ 1.2M tris / 웹 Low ≤ 450k tris**.

| 분류 | 데스크톱 High (tris) | 웹 Low (tris) | LOD |
|---|---|---|---|
| 영웅 몸체 | 7,000 ~ 9,000 | 2,500 | Godot 자동 LOD (3,000 / 1,000) |
| 영웅 무기·방패 | 600 ~ 1,500 | 400 | 자동 |
| 적 몸체 (26마리 동시) | 3,500 ~ 5,000 | 1,500 | 자동 |
| 캐비닛 프레임 | 15,000 ~ 25,000 | 6,000 | 수동 1단계 (간판 전구 단순화) |
| 유리 패널 | 합계 600 | 200 | 없음 |
| 보드 트레이 | 20,000 ~ 30,000 | 8,000 | 수동 1단계 |
| 소품 (책·레고·돔) | 개당 300 ~ 3,000 | 반감 | 자동 |
| 코인 | 400 (디테일은 노멀맵) | 150 | 없음 (멀티/다량 사용) |

---

## 3. 텍스처 · ORM 패킹

- **임베드 포맷:** `.glb` 내부 이미지는 **PNG**만 허용(JPEG 압축 손실 금지 — 비닐 하이라이트 노이즈 유발).
- **색 공간:** `baseColor` = **sRGB**, `ORM` / `normal` = **Linear**.
- **ORM 채널 패킹:** glTF 표준 `R = AO`, `G = Roughness`, `B = Metallic`. 상수 팩터로 충분한 단색 영역은 ORM 텍스처 생략 가능.
- **해상도 규격:**
  - 영웅·적: `baseColor 1024` + `ORM 512` (노멀맵 생략, 지오메트리로 처리)
  - 캐비닛·보드·선반: 재질별 `baseColor / ORM / normal` `1024` (핵심 히어로 재질에 한해 `2048` 최대 4장), 반복 재질(나무·펠트·락카 먼지)은 `512~1024` 공용 타일링.
- **베이킹:** Blender에서 AO·곡률을 `baseColor`/ORM에 베이크한다. 동적 조명·이동 집게 환경이므로 **라이트맵 베이킹은 금지**한다.
- **파일 용량 상한:** 영웅·적 1개 `≤ 700 KB`, 캐비닛 전체 `≤ 6 MB`, 보드·소품 전체 `≤ 4 MB`.

---

## 4. 재질별 PBR 기준표

glTF에는 `baseColor`·`ORM`·`normal`·`emissive`만 확실히 내보내고, **clearcoat·투명·이방성**은 Godot 머티리얼/셰이더에서 덮어쓴다(웹 `gl_compatibility`는 저사양 재질 경로 유지).

| 재질 | baseColor 기준 | Roughness | Metallic | 추가 설정 |
|---|---|---|---|---|
| **비닐 피규어 (영웅·적)** | 채도 높은 단색 면 + 얇은 어두운 선 + AO | `0.35 ~ 0.45` | `0.0` | `clearcoat 0.35 / cc-roughness 0.2`, 림 `0.25` (`toy_vinyl.gdshader`) |
| **매트 PVC 받침** | 1성 `#2e3440` · 2성 `#b45309` · 3성 `#ca8a04` | `0.60 ~ 0.70` | `0.0` | clearcoat 없음 |
| **락카 캐비닛 (빨강)** | `#d6282b` 계열 + 미세한 가장자리 마모 | `0.28 ~ 0.35` | `0.0` | `clearcoat 0.5 / 0.15`, `ReflectionProbe` (`UPDATE_ONCE`) |
| **크림 트림 · 간판 판** | 크림 `#f3e3bd` | `0.40` | `0.0` | 간판 글씨 `marquee_clawmancer.png` (`1024×256` 또는 `2048×512`) |
| **간판 전구 (LED)** | 따뜻한 흰 `#fff1c9` | `0.20` | `0.0` | `emission 2.0 ~ 3.0`, 전구 12~16개 단일 메시 (glow 임계값 `1.2`) |
| **유리 · 아크릴** | 거의 흰색 (`#f7faff`) | `0.04` | `0.0` | 프레넬 알파 `0.02(정면) ~ 0.30(엣지)`, 굴절 끔, `depth_draw_never`, `glass_fresnel.gdshader` |
| **솔질 금속 (집게·레일)** | 은 `#c9ced6` | `0.22` | `1.0` | 이방성 `0.3`, 헤어라인 노멀 `512` |
| **칠한 나무 (책상·선반)** | 따뜻한 오크/월넛 갈색 | `0.55` | `0.0` | `clearcoat 0.15`, 노멀 `1024` |
| **펠트 · 보드 천** | 민트 `#bfe3cf` / 크림 `#f3efe0` 체크 | `0.90` | `0.0` | 직물 노멀, 반사 없음 (UV 타일링) |
| **가죽 (책 장정 받침)** | 진한 갈색 `#6b3b22` + 스티치 | `0.50` | `0.0` | 노멀 `1024`, 황동 코너 `metallic 1.0 / roughness 0.30` |
| **코인 (금화)** | 금 `#e8b22c` (면 보정 밝은 금색) | `0.28` | `1.0` | 상시 emission 금지 (보상 연출 시에만 코드 제어), `ReflectionProbe` 반사 확보 |
| **구슬 · 캡슐** | 선명한 반투명 셸 + 내부 소품 | `0.05` | `0.0` | 상·하단 분리 메시, 상단 투명 돔 + 하단 비닐 컵 |

---

## 5. Godot `.glb` 임포트 규칙 및 집게 물리 보존

| 임포트 항목 | 설정값 | 비고 |
|---|---|---|
| Root Type / Root Scale | `Node3D` / `1.0` | 스케일은 코드가 제어 |
| Apply Root Scale / Nodes | **켬** | 변환 안정화 |
| Meshes → Ensure Tangents | **켬** (노멀맵 사용 에셋) | — |
| Meshes → Generate LODs | 영웅·적·소품 **켬** / 캐비닛·보드 **끔** | 적 다수 동시 부하 완화 |
| Meshes → Create Shadow Meshes | **켬** | 그림자 패스 비용 절감 |
| Meshes → Light Baking / Lightmap UV | **Disabled** / **끔** | 동적 조명 환경 |
| Materials → Extract | 영웅·적 **원본 유지** / 캐비닛·보드 **`.tres` 추출** | clearcoat·유리 덮어쓰기 |
| glTF → Embedded Image Handling | `Extract Textures` (`pc_v3/.../textures`) | VRAM 압축 및 mipmap 적용 |
| 텍스처 압축 | baseColor·ORM = VRAM Compressed + mipmaps, 노멀 = Normal Map 모드 | S3TC/BPTC(데스크톱) |
| 충돌 (`-col`) | **임포트 금지** (`-col` 접미사 사용 안 함) | 아래 물리 보존 원칙 |
| 애니메이션 | **없음** | 이동·공격은 코드 `PaperMotion` 힌지로 처리 |
| Meshopt 압축 | **사용 안 함** | Godot 4.7 임포터 검증 전까지 금지 |

- **집게 물리 보존 원칙 (필수):** `ClawRig`의 시각적 캐비닛/프레임/유리/경품 에셋 교체는 **절대 내부 Jolt Physics(케이블 진자, 3발 모터 조(Jaw), 캡슐 텀블링, 슈트 IR 센서 및 충돌 박스)를 변경하거나 파괴해서는 안 된다.** 모든 `.glb`는 순수 시각 메시로만 임포트하고 충돌체는 코드(`_add_static_box` 등)의 기존 규격을 그대로 유지한다.
