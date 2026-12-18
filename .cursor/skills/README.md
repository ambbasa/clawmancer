# Agent skills (Godot)

Vendored Cursor agent skills for working on this repository’s Godot project. Each folder is self-contained (`SKILL.md`, plus `references/`, `scripts/`, and `assets/` where upstream provides them).

## 필수 적용 원칙 (Skill-First Policy)

- 개발·수정·개선하려는 기능, 3D 에셋, 셰이더, 전투 VFX/애니메이션, 보스/어택 텔, UI/HUD, 오디오, 밸런스, 테스트 영역에 **이 폴더의 벤더링 스킬 또는 실행 환경에 설치된 개발 스킬이 적합할 경우, 임의 코드나 임시 프리미티브로 구현하지 말고 반드시 해당 스킬을 먼저 조회해 적용한다.**
- 전체 개발 영역별 설치 스킬 매핑과 시각/CI 검수 기준은 저장소 루트의 [`AGENTS.md`](../../AGENTS.md)를 따른다.

| Skill | Source | Pinned commit | License |
| --- | --- | --- | --- |
| [godot-gdscript](./godot-gdscript/) | [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) | [`5e8c07b9b0298fc565b7336cc5f6e4f2fe655509`](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/commit/5e8c07b9b0298fc565b7336cc5f6e4f2fe655509) | Apache-2.0 (`LICENSE`, `NOTICE` in folder) |
| [godot-nodes-scenes](./godot-nodes-scenes/) | [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) | [`5e8c07b9b0298fc565b7336cc5f6e4f2fe655509`](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/commit/5e8c07b9b0298fc565b7336cc5f6e4f2fe655509) | Apache-2.0 (`LICENSE`, `NOTICE` in folder) |
| [godot-verify](./godot-verify/) | [ziva-sh/godot-skills](https://github.com/ziva-sh/godot-skills) | [`f3199da6413bc40bfb8733bd0189761c237c64cf`](https://github.com/ziva-sh/godot-skills/commit/f3199da6413bc40bfb8733bd0189761c237c64cf) | MIT (`LICENSE` in folder) |

**Version note:** `godot-gdscript` and `godot-nodes-scenes` target Godot **4.8**. This project uses Godot **4.7.2**—check upstream docs and release notes for API differences before applying guidance blindly.