class_name GameCatalog
extends RefCounted

## Static game catalog: Heroes, Enemies, Bosses, 4 Synergies, 4 Capsule Physics Variants, 6 Core Claw Mods.

const SYNERGIES := {
	"iron": {
		"name": "철벽", "color": Color("#6488a8"),
		"desc": "방어력·체력 증가 (2/4)",
		"tier2": "HP +24%, 피해 -4",
		"tier4": "HP +52%, 피해 -9",
	},
	"fire": {
		"name": "화염", "color": Color("#e05a36"),
		"desc": "공격 시 화상 폭발 (2/4)",
		"tier2": "공격마다 화상 광역 폭발",
		"tier4": "강력한 화상 연쇄 폭발",
	},
	"frost": {
		"name": "빙결", "color": Color("#4db8d8"),
		"desc": "적 이동·공격 감속 (2/4)",
		"tier2": "적 이동·공속 감속",
		"tier4": "강한 빙결 감속 지속",
	},
	"volt": {
		"name": "번개", "color": Color("#f0c438"),
		"desc": "연쇄 번개·공속 증가 (2/4)",
		"tier2": "공속 +16%, 연쇄 번개",
		"tier4": "공속 +34%, 다중 연쇄 번개",
	},
}

const UNITS := {
	"hero_warrior": {
		"id": "hero_warrior", "name": "철갑 기사", "rarity": "common",
		"synergies": ["iron", "fire"], "hp": 235, "atk": 25, "range": 1.35, "aps": 0.95,
		"battle_glb": "res://assets/battle_rigged/hero_warrior.glb",
		"lod_glb": "res://assets/capsule_lod/hero_warrior.glb",
		"color": Color("#d94b3d"),
	},
	"hero_archer": {
		"id": "hero_archer", "name": "별빛 궁수", "rarity": "common",
		"synergies": ["frost", "volt"], "hp": 135, "atk": 30, "range": 4.2, "aps": 1.15,
		"battle_glb": "res://assets/battle_rigged/hero_archer.glb",
		"lod_glb": "res://assets/capsule_lod/hero_archer.glb",
		"color": Color("#46a870"),
	},
	"hero_spearman": {
		"id": "hero_spearman", "name": "창병 파수꾼", "rarity": "common",
		"synergies": ["iron", "frost"], "hp": 210, "atk": 27, "range": 1.9, "aps": 1.0,
		"battle_glb": "res://assets/battle_rigged/hero_spearman.glb",
		"lod_glb": "res://assets/capsule_lod/hero_spearman.glb",
		"color": Color("#3f82c4"),
	},
	"hero_mage": {
		"id": "hero_mage", "name": "화염 마도사", "rarity": "rare",
		"synergies": ["fire", "volt"], "hp": 130, "atk": 42, "range": 3.8, "aps": 0.85,
		"battle_glb": "res://assets/battle_rigged/hero_mage.glb",
		"lod_glb": "res://assets/capsule_lod/hero_mage.glb",
		"color": Color("#9c52c9"),
	},
	"hero_cavalry": {
		"id": "hero_cavalry", "name": "돌격 기병", "rarity": "rare",
		"synergies": ["iron", "volt"], "hp": 245, "atk": 34, "range": 1.45, "aps": 1.05,
		"battle_glb": "res://assets/battle_rigged/hero_cavalry.glb",
		"lod_glb": "res://assets/capsule_lod/hero_cavalry.glb",
		"color": Color("#e09832"),
	},
	"hero_duelist": {
		"id": "hero_duelist", "name": "섬광 검사", "rarity": "epic",
		"synergies": ["fire", "frost"], "hp": 190, "atk": 39, "range": 1.4, "aps": 1.24,
		"battle_glb": "res://assets/battle_rigged/hero_duelist.glb",
		"lod_glb": "res://assets/capsule_lod/hero_duelist.glb",
		"color": Color("#e64c7a"),
	},
}

const ENEMIES := {
	"enemy_screw": {
		"id": "enemy_screw", "name": "태엽 나사", "hp": 155, "atk": 17, "range": 1.3, "aps": 0.9,
		"battle_glb": "res://assets/battle_rigged/enemy_screw.glb", "scale": 0.92,
	},
	"enemy_dust": {
		"id": "enemy_dust", "name": "먼지 뭉치", "hp": 135, "atk": 15, "range": 1.25, "aps": 1.05,
		"battle_glb": "res://assets/battle_rigged/enemy_dust.glb", "scale": 0.88,
	},
	"enemy_mold": {
		"id": "enemy_mold", "name": "녹 곰팡이", "hp": 195, "atk": 20, "range": 2.4, "aps": 0.82,
		"battle_glb": "res://assets/battle_rigged/enemy_mold.glb", "scale": 0.95,
	},
	"enemy_vac": {
		"id": "enemy_vac", "name": "진공 청소병", "hp": 245, "atk": 26, "range": 1.5, "aps": 0.88,
		"battle_glb": "res://assets/battle_rigged/enemy_vac.glb", "scale": 1.02,
	},
	"enemy_collector": {
		"id": "enemy_collector", "name": "고물 수집가", "hp": 310, "atk": 30, "range": 2.8, "aps": 0.92,
		"battle_glb": "res://assets/battle_rigged/enemy_collector.glb", "scale": 1.05,
	},
	"boss_red_stamp": {
		"id": "boss_red_stamp", "name": "보스: 붉은 도장", "hp": 760, "atk": 44, "range": 1.65, "aps": 0.80,
		"battle_glb": "res://assets/battle_rigged/boss_red_stamp.glb", "scale": 1.38, "is_boss": true,
		"special": "특수기: 3회 공격마다 2×2 도장 낙하 예고(바닥 룬·포즈·경적) · HP 50% 이하 광폭화",
	},
	"boss_shred_roller": {
		"id": "boss_shred_roller", "name": "보스: 파쇄 롤러", "hp": 1080, "atk": 54, "range": 1.75, "aps": 0.88,
		"battle_glb": "res://assets/battle_rigged/boss_shred_roller.glb", "scale": 1.42, "is_boss": true,
		"special": "특수기: 3회 공격마다 열(Row) 관통 파쇄 돌진 예고(화살표 레인·포즈·모터 경보) · HP 50% 이하 과부하",
	},
}

## Option A: Unified 4-Variant Transparent Capsule Ecosystem
const CAPSULE_PHYSICS := {
	"capsule_standard": {
		"label": "일반 캡슐", "shape": "sphere", "radius": 0.185,
		"mass": 0.82, "friction": 0.62, "bounce": 0.12, "magnetic": false,
		"com_offset": Vector3.ZERO, "shell_color": Color("#38bdf8"), "coins": 3,
	},
	"capsule_ring": {
		"label": "황동 고리 캡슐", "shape": "ring", "radius": 0.19,
		"mass": 0.92, "friction": 0.48, "bounce": 0.10, "magnetic": false,
		"com_offset": Vector3(0.0, -0.02, 0.0), "shell_color": Color("#34d399"), "coins": 4,
	},
	"capsule_metal_hex": {
		"label": "금속 자성 캡슐", "shape": "box", "radius": 0.195,
		"mass": 1.24, "friction": 0.37, "bounce": 0.08, "magnetic": true,
		"com_offset": Vector3(0.0, -0.02, 0.0), "shell_color": Color("#a78bfa"), "coins": 6,
	},
	"capsule_tumbler": {
		"label": "편심 오뚝이 캡슐", "shape": "sphere", "radius": 0.19,
		"mass": 1.04, "friction": 0.38, "bounce": 0.12, "magnetic": true,
		"com_offset": Vector3(0.020, -0.055, 0.018), "shell_color": Color("#fb923c"), "coins": 5,
	},
}

const JUNK_PROPS := {
	"rock": {"id": "rock", "name": "무거운 돌멩이", "buff_key": "hp", "buff_val": 20, "desc": "아군 최대 체력 +20"},
	"can": {"id": "can", "name": "구르는 깡통", "buff_key": "shield", "buff_val": 16, "desc": "아군 전투 보호막 +16"},
	"rubberduck": {"id": "rubberduck", "name": "고무 오리", "buff_key": "aps", "buff_val": 10, "desc": "아군 공격 속도 +10%"},
}

## 6 Core Claw Mod Archetypes (consolidated from 11 — each mod transforms physics & strategy immediately)
const CLAW_MODS := {
	"power_grip": {
		"id": "power_grip", "name": "유압 그립·전압 안정기",
		"short": "실리콘 팁·토크↑ · Lv2부터 저전압 완전 차단",
		"desc": "고마찰 실리콘 팁·조임 토크 강화 + 저전압 발생 억제(Lv2부터 완전 안정화). 무거운 금속·오뚝이 정공법.",
		"cost": 18, "max_lv": 3, "color": Color("#e05a36"),
	},
	"l_hook": {
		"id": "l_hook", "name": "L자 갈고리·중도 브레이크",
		"short": "L자 갈고리 장착 · 하강 정밀 브레이크(0.10초)",
		"desc": "발톱 끝 L자 갈고리 장착 + 하강 중 Space 재입력 정밀 멈춤 가속(0.10초) 및 즉각 물림 강화.",
		"cost": 17, "max_lv": 2, "color": Color("#f97316"),
	},
	"precision_laser": {
		"id": "precision_laser", "name": "정밀 레이저·추가 턴",
		"short": "바닥 레이저·감속 기어 · 라운드 뽑기 +1",
		"desc": "바닥 레이저 조준선·링 + Shift 미세 감속 기어 해금 + 라운드당 뽑기 횟수 +1.",
		"cost": 18, "max_lv": 3, "color": Color("#4db8d8"),
	},
	"magnet_coil": {
		"id": "magnet_coil", "name": "마그네틱 크레인",
		"short": "중앙 전자석 흡착 · 1턴 2캡슐 동시 인양",
		"desc": "집게 중앙 전자석 가동. 하강·상승 중 주변 자성·오뚝이 캡슐을 흡착해 동시 인양.",
		"cost": 22, "max_lv": 3, "color": Color("#9c52c9"),
	},
	"chaos_shockwave": {
		"id": "chaos_shockwave", "name": "와일드 4발·충격파",
		"short": "4발 크레인 전환 · 충격파 · 푸셔 코인 +2",
		"desc": "3발→4발 크레인 전환 + 클램프 충격파로 주변 캡슐을 배출구로 튕기고 푸셔 보너스 코인 +2/Lv.",
		"cost": 24, "max_lv": 3, "color": Color("#f0c438"),
	},
	"swivel": {
		"id": "swivel", "name": "회전 스위블·천장 스토퍼",
		"short": "Y축 회전 스윙 · 천장 반동 75/95% 감쇄",
		"desc": "집게 Y축 자유 회전·스윙 해금 + 천장 도달 '쿵' 물리 반동 75%/95% 감쇄.",
		"cost": 16, "max_lv": 2, "color": Color("#a855f7"),
	},
}


static func get_hero_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in UNITS.keys():
		ids.append(String(k))
	return ids


static func get_heroes_by_rarities(rarities: Array[String]) -> Array[String]:
	var ids: Array[String] = []
	for k in UNITS.keys():
		if String(UNITS[k]["rarity"]) in rarities:
			ids.append(String(k))
	return ids


static func get_wave_enemies(wave: int) -> Array[String]:
	match wave:
		1:
			return ["enemy_screw", "enemy_dust"]
		2:
			return ["enemy_screw", "enemy_mold", "enemy_dust"]
		3:
			return ["enemy_vac", "enemy_mold", "boss_red_stamp"]
		4:
			return ["enemy_vac", "enemy_collector", "enemy_screw", "enemy_mold"]
		_:
			return ["enemy_collector", "enemy_vac", "boss_shred_roller"]
