# Clawmancer (클로맨서)

> **"운은 통이 정하고, 결과는 손이 정한다."**
> 3D 픽셀아트 가우시안 스플랫 인형뽑기 × 오토배틀러 디펜스 프로토타입

## 구성 파일
- `index.html` — WebGL 2 3D 픽셀아트 가우시안 스플랫 프로토타입 (`@shapeshift-labs/ink-studio` SDF → 4×4 Bayer 디더링 아키텍처, 진자 3발 집게, Q/E 3D 측면 보기, 5웨이브 + 보스)
- `prototypes/clawmancer-2.5d-canvas.html` — 좌/우 분할 2.5D 아케이드 캔버스 프로토타입
- `docs/clawmancer-gdd-v0.2.md` — 상세 게임 기획서 v0.2
- `ink-studio-scenes/clawmancer-plushies.js` — 로컬 `@shapeshift-labs/ink-studio` CLI 렌더링용 SDF 씬 모듈

## 로컬 실행
`index.html`을 브라우저로 바로 열거나, 아래 명령으로 로컬 서버를 띄우세요:
```bash
npx serve .
```

## GitHub 새 저장소로 바로 올리기
```bash
git init
git add .
git commit -m "feat: Clawmancer v0.2 GDD & 3D Gaussian Splat prototype"
gh repo create clawmancer --public --source=. --remote=origin --push
```
