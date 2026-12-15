class_name GameCatalog
extends RefCounted

## Static game catalog: Heroes, Enemies, Bosses, 4 Synergies, 4 Capsule Physics Variants, 11 Claw Mods.

const SYNERGIES := {
	"iron": {"name": "철벽", "color": Color("#6488a8"), "desc": "방어력·체력 증가 (2/4)"},
	"fire": {"name": "화염", "color": Color("#e05a36"), "desc": "공격 시 화상 폭발 (2/4)"},
	"frost": {"name": "빙결", "color": Color("#4db8d8"), "desc": "적 이동·공격 감속 (2/4)"},
	"volt": {"name": "번개", "color": Color("#f0c438"), "desc": "연쇄 번개·공속 증가 (2/4)"},
}

const UNITS := {
	"hero_warrior": {
		"id": "hero_warrior", "name": "철갑 기사", "rarity": "common",
		"synergies": ["iron", "fire"], "hp": 220, "atk": 24, "range": 1.35, "aps": 0.95,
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
		"synergies": ["iron", "frost"], "hp": 195, "atk": 26, "range": 1.9, "aps": 1.0,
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
		"synergies": ["fire", "frost"], "hp": 185, "atk": 46, "range": 1.4, "aps": 1.35,
		"battle_glb": "res://assets/battle_rigged/hero_duelist.glb",
		"lod_glb": "res://assets/capsule_lod/hero_duelist.glb",
		"color": Color("#e64c7a"),
	},
}

const ENEMIES := {
	"enemy_screw": {
		"id": "enemy_screw", "name": "태엽 나사", "hp": 130, "atk": 16, "range": 1.3, "aps": 0.9,
		"battle_glb": "res://assets/battle_rigged/enemy_screw.glb", "scale": 0.92,
	},
	"enemy_dust": {
		"id": "enemy_dust", "name": "먼지 뭉치", "hp": 110, "atk": 14, "range": 1.25, "aps": 1.05,
		"battle_glb": "res://assets/battle_rigged/enemy_dust.glb", "scale": 0.88,
	},
	"enemy_mold": {
		"id": "enemy_mold", "name": "녹 곰팡이", "hp": 170, "atk": 18, "range": 2.4, "aps": 0.8,
		"battle_glb": "res://assets/battle_rigged/enemy_mold.glb", "scale": 0.95,
	},
	"enemy_vac": {
		"id": "enemy_vac", "name": "진공 청소병", "hp": 210, "atk": 24, "range": 1.5, "aps": 0.85,
		"battle_glb": "res://assets/battle_rigged/enemy_vac.glb", "scale": 1.02,
	},
	"enemy_collector": {
		"id": "enemy_collector", "name": "고물 수집가", "hp": 260, "atk": 28, "range": 2.8, "aps": 0.9,
		"battle_glb": "res://assets/battle_rigged/enemy_collector.glb", "scale": 1.05,
	},
	"boss_red_stamp": {
		"id": "boss_red_stamp", "name": "보스: 붉은 도장", "hp": 620, "atk": 42, "range": 1.65, "aps": 0.78,
		"battle_glb": "res://assets/battle_rigged/boss_red_stamp.glb", "scale": 1.38, "is_boss": true,
	},
	"boss_shred_roller": {
		"id": "boss_shred_roller", "name": "보스: 파쇄 롤러", "hp": 840, "atk": 50, "range": 1.75, "aps": 0.85,
		"battle_glb": "res://assets/battle_rigged/boss_shred_roller.glb", "scale": 1.42, "is_boss": true,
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
		"mass": 1.55, "friction": 0.20, "bounce": 0.08, "magnetic": true,
		"com_offset": Vector3(0.0, -0.02, 0.0), "shell_color": Color("#a78bfa"), "coins": 6,
	},
	"capsule_tumbler": {
		"label": "편심 오뚝이 캡슐", "shape": "sphere", "radius": 0.19,
		"mass": 1.10, "friction": 0.34, "bounce": 0.16, "magnetic": true,
		"com_offset": Vector3(0.035, -0.065, 0.03), "shell_color": Color("#fb923c"), "coins": 5,
	},
}

const JUNK_PROPS := {
	"rock": {"id": "rock", "name": "무거운 돌멩이", "buff_key": "hp", "buff_val": 20, "desc": "아군 최대 체력 +20"},
	"can": {"id": "can", "name": "구르는 깡통", "buff_key": "shield", "buff_val": 16, "desc": "아군 전투 보호막 +16"},
	"rubberduck": {"id": "rubberduck", "name": "고무 오리", "buff_key": "aps", "buff_val": 10, "desc": "아군 공격 속도 +10%"},
}

## 11 Claw Mod Custom Parts — "순정 오락실 → 프로 커스텀 머신"
const CLAW_MODS := {
	"power_grip": {
		"id": "power_grip", "name": "파워 그립 (고무·유압)",
		"desc": "발톱 마찰계수·조임 토크 대폭 증가. 무거운 금속·자성 캡슐 강제 인양.",
		"cost": 18, "max_lv": 3, "color": Color("#e05a36"),
	},
	"magnet_coil": {
		"id": "magnet_coil", "name": "마그네틱 크레인",
		"desc": "집게 중앙 전자석 활성화. 하강 시 주변 자성·오뚝이 캡슐을 끌어당겨 동시 인양.",
		"cost": 22, "max_lv": 3, "color": Color("#9c52c9"),
	},
	"precision_laser": {
		"id": "precision_laser", "name": "정밀 레이저·추가 턴",
		"desc": "바닥 레이저 조준선 + 크레인 흔들림 감쇄 + 라운드당 뽑기 횟수 +1.",
		"cost": 20, "max_lv": 3, "color": Color("#4db8d8"),
	},
	"chaos_shockwave": {
		"id": "chaos_shockwave", "name": "와일드 4발·충격파",
		"desc": "집게 하강 시 충격파로 주변 캡슐을 배출구로 튕겨 넣고 푸셔 코인 +2 추가 투하.",
		"cost": 24, "max_lv": 3, "color": Color("#f0c438"),
	},
	"vr2_hold": {
		"id": "vr2_hold", "name": "VR2 홀드 전압 유지기",
		"desc": "상승 중 집게 유지 토크 강화(0.78→0.96). 인양 도중 캡슐 미끄러짐 방지.",
		"cost": 16, "max_lv": 2, "color": Color("#ff9f43"),
	},
	"rubber_tip": {
		"id": "rubber_tip", "name": "고마찰 실리콘 골무",
		"desc": "발톱 끝 고마찰 실리콘 장착. 매끄러운 오뚝이·자성 캡슐 파지력 대폭 향상.",
		"cost": 15, "max_lv": 2, "color": Color("#ee5253"),
	},
	"l_hook": {
		"id": "l_hook", "name": "L자 갈고리 팁",
		"desc": "발톱 끝을 L자 갈고리로 교체. 황동 고리 캡슐·금속 프레임 모서리 걸기 특화.",
		"cost": 17, "max_lv": 2, "color": Color("#f97316"),
	},
	"stopper": {
		"id": "stopper", "name": "천장 완충 스토퍼",
		"desc": "최상단 도달 시 '쿵' 충격 80% 감쇄. 천장 반동으로 인한 낙하 사고 차단.",
		"cost": 14, "max_lv": 2, "color": Color("#1dd1a1"),
	},
	"swivel": {
		"id": "swivel", "name": "롱 와이어·회전 스위블",
		"desc": "와이어 진자 스윙 증폭 및 집게 Y축 자유 회전 해금. 스윙·회오리 낚시 특화.",
		"cost": 18, "max_lv": 2, "color": Color("#a855f7"),
	},
	"drop_brake": {
		"id": "drop_brake", "name": "하강 중도 브레이크",
		"desc": "하강 중 Space 재입력 정밀 멈춤 반응 가속 및 솔레노이드 즉각 물림 강화.",
		"cost": 16, "max_lv": 2, "color": Color("#54a0ff"),
	},
	"fine_gear": {
		"id": "fine_gear", "name": "정밀 감속 기어",
		"desc": "Shift 키 유지 시 크레인 이동 속도를 38%로 초정밀 감속해 미세 조준.",
		"cost": 14, "max_lv": 2, "color": Color("#06b6d4"),
	},
}

const ORB_TYPES := {
	"fire": {"name": "화염 오브", "color": Color("#ff5a2a"), "desc": "전투 시작 시 적 전체 화염 폭발"},
	"frost": {"name": "빙결 오브", "color": Color("#38c6ff"), "desc": "전투 시작 시 적 4초 빙결 감속"},
	"volt": {"name": "번개 오브", "color": Color("#ffe040"), "desc": "전투 시작 시 아군 공속 +30%"},
	"heal": {"name": "치유 오브", "color": Color("#46e078"), "desc": "전투 시작 시 아군 보호막 +35"},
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
