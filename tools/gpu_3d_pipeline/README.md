# Clawmancer PC GPU 2D-to-3D Pipeline

세라핌 가드 GPU 기준선(`Hunyuan3D-2mv` + 4면 Z-Buffer 가시성 텍스처 베이킹 + Godot 정규화)을 개인 PC에서 그대로 실행하는 독립형 파이프라인입니다.

## 폴더 구성
- `clawmancer_gpu_3d_pipeline.py` : 6×4 시트 자동 분할 → GPU 3D 형상 생성 → 자동 정면 정렬 → 폴리곤 최적화 → `xatlas` UV 전개 → 4면 Z-Buffer 텍스처 베이킹 → Godot 정규화 GLB 출력 → 6각도 QA 시트 생성
- `requirements.txt` : 공통 및 HF 원격 실행용 Python 패키지
- `sheets/warrior.png` : 1성 박스 기사(`warrior`) 고퀄 6×4 2D 시트 원본

## 1. 설치

### 공통 패키지
```bash
cd tools/gpu_3d_pipeline
pip install -r requirements.txt
```

### A) 로컬 NVIDIA GPU (CUDA) 실행 시 (권장 · 무제한)
```bash
pip install torch torchvision --index-url https://download.pytorch.org/whl/cu121
git clone https://github.com/Tencent-Hunyuan/Hunyuan3D-2.git
cd Hunyuan3D-2 && pip install -r requirements.txt && pip install -e .
```

## 2. 실행 예시

### 박스 기사(`warrior`) 1종 생성 (로컬 GPU)
```bash
python clawmancer_gpu_3d_pipeline.py \
  --sheet sheets/warrior.png --unit warrior --out ./out \
  --backend local --patch-sword-45
```
- 속도를 약 3배 높이려면 `--turbo` 옵션을 추가하세요 (`5 steps`).
- 이미 생성된 파츠(`*_shape.glb`, `*.glb`)는 자동 건너뛰므로 중단 후 재실행하면 이어서 진행됩니다.

### 본인 Hugging Face 토큰으로 실행 (로컬 GPU 없을 때)
```bash
python clawmancer_gpu_3d_pipeline.py \
  --sheet sheets/warrior.png --unit warrior --out ./out \
  --backend hf --hf-token hf_본인토큰 --patch-sword-45
```

### 42유닛 전체 일괄 생성
```bash
python clawmancer_gpu_3d_pipeline.py \
  --batch-dir ./sheets --out ./out --backend local
```

## 3. Godot 프로젝트 반영
1. `./out/qa/<unit>_qa_6angles.png`로 6개 각도(0°/30°/45°/90°/135°/180°)를 확인합니다.
2. `./out/parts3d/<unit>/*.glb` 6개 파일을 `godot/assets/pc_v2/parts3d/<unit>/`에 덮어씁니다.
