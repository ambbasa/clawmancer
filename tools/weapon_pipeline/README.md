# Clawmancer 로컬 무기 모델링 & 소켓 튜너 (`tools/weapon_pipeline/`)

`docs/concept_art/weapons_2d/`의 **무기 2D 레퍼런스 24종(★2 12종 + ★3 12종)** 을 로컬 PC에서 3D `.glb`로 생성·정규화하고, **Godot `BattleWeaponSockets.gd`와 동일한 `YXZ` 오일러 좌표계**로 주무기(`weapon`)·보조무기(`offhand`) 위치를 동시에 조정할 수 있는 도구 세트입니다.

## 구성 파일
- `build_weapons_local.py`:
  - `weapon + shield` / `bow + quiver` 쌍 이미지를 좌/우 여백 골짜기 기준으로 **자동 분할**
  - `#E0DED9` 단색 배경 제거 → `1024x1024` RGBA 컷아웃 생성 (우하단 작은 별 워터마크 자동 제외)
  - 로컬 NVIDIA GPU `Hunyuan3D-2.1` (24GB+ VRAM, 2K PBR) 또는 `Hunyuan3D-2.0` (8~12GB VRAM, `--low-vram`) 변환
  - 선택적 `--normalize-blender`: 최장축 `1.0m` 정규화 + 그립(`grip` 하단 20%) / 중앙(`center`) 피벗 정렬 + WebP 압축
  - `--install-godot`: `godot/assets/battle_weapons/`에 자동 복사
- `clawmancer_weapon_tuner.html`:
  - 오프라인 단독 실행 가능한 **Three.js r128 인라인 3D 무기 소켓 튜너** (별도 CDN 애드온 의존 없음)
  - Godot `EULER_ORDER_YXZ`와 **완전히 동일한 회전 순서(`YXZ`)** 및 기본 본 이름(`weapon_grip.R`, `weapon_grip.L`, `hand.L`, `chest`) 지원
  - **주무기(`weapon`) + 보조무기(`offhand`) 동시 부착/튜닝**
  - 기존 6대 클래스(`hero_warrior`~`hero_mage`)의 `BattleWeaponSockets.gd` 보정값 + 12종 ★2 / 12종 ★3 프리셋 내장
  - **GDScript 복사** 버튼: `BattleWeaponSockets.gd`의 `SOCKET_CFG`에 바로 붙여넣는 정확한 `Vector3` 문법 출력
  - `localStorage` 자동 저장 및 JSON 내보내기/불러오기

## 1. 컷아웃 분할 & 사전 확인 (GPU 불필요)
```bash
python tools/weapon_pipeline/build_weapons_local.py --all --dry-run
```
실행 후 `tools/weapon_pipeline/out/cutouts/`에 무기·방패·화살통이 분리된 투명 PNG와 `manifest.json`이 생성됩니다.

## 2. 로컬 GPU로 무기 `.glb` 생성
### RTX 3070 / 4060 / 3060 (8~12GB VRAM, 권장 기본값)
```bash
python tools/weapon_pipeline/build_weapons_local.py \
  --only paladin --version 2.0 --low-vram --normalize-blender --install-godot
```
### RTX 3090 / 4090 (24GB+ VRAM, Native 2K PBR)
```bash
python tools/weapon_pipeline/build_weapons_local.py \
  --all --version 2.1 --low-vram --normalize-blender --skip-existing --install-godot
```
### 웹(Tripo / Meshy / Hunyuan Web)에서 수동 생성한 `.glb` 정규화만 할 때
```bash
python tools/weapon_pipeline/build_weapons_local.py \
  --only paladin --slot weapon \
  --from-glb ./paladin_sword_raw.glb --normalize-blender --install-godot
```

## 3. 소켓 튜너(`clawmancer_weapon_tuner.html`)로 위치 조정
1. 저장소 루트에서 간단한 로컬 서버를 띄우거나 브라우저에서 파일을 엽니다:
   ```bash
   python -m http.server 8080
   # 브라우저: http://localhost:8080/tools/weapon_pipeline/clawmancer_weapon_tuner.html
   ```
   (로컬 HTTP 서버로 열면 프리셋 선택 시 `godot/assets/battle_rigged/hero_*.glb`와 기존 1★ 무기 `.glb`를 **자동으로 불러옵니다**.)
2. 새로 모델링한 무기 `.glb`를 `주무기 GLB` / `보조무기 GLB` 슬롯에 드래그 앤 드롭합니다.
3. 하단 애니메이션(`idle`, `walk`, `attack`, `skill`, `hit`, `death`)을 재생하며 **기즈모 드래그 / 슬라이더**로 `Position`, `Rotation (YXZ)`, `Scale`을 맞춥니다.
4. **GDScript 복사** 버튼을 눌러 출력된 블록을 `godot/scripts/stages/BattleWeaponSockets.gd`의 `SOCKET_CFG`에 붙여넣으세요.
