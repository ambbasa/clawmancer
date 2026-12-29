class_name GameCatalog
extends RefCounted

## v7.0 Pure Core Mode — Clean 4-step baseline (Claw -> Pusher -> Prep -> Basic-Attack Battle).
## Toggle individual flags in CORE_FEATURES to true one-by-one as each mechanic earns its place.
static var CORE_ONLY_MODE: bool = true
static var CORE_FEATURES: Dictionary = {
	"skills": true,
	"synergies": true,
	"drones": true,
	"elite_affixes": true,
	"imprints": true,
	"board_tiles": true,
	"prep_telegraphs": true,
	"forge_anvil": true,
	"mod_shop": true,
	"relics": true,
	"evolution_branch": true,
	"run_map": true,
	"smash_orbs": true,
}



const CORE_BRANCH_EFFECTS: Dictionary = {
	"paladin": {"star2_name": "수호기사", "star3_name": "불멸의 방패", "hp_mult": 1.20, "shield": 50, "desc": "최대 HP +20% · 개인 시작 보호막 +50"},
	"berserker": {"star2_name": "광전사", "star3_name": "혈전사", "atk_mult": 1.28, "lifesteal": 0.18, "desc": "공격력 +28% · 흡혈 +18%"},
	"marksman": {"star2_name": "명사수", "star3_name": "신궁", "atk_mult": 1.24, "crit_chance": 0.22, "desc": "공격력 +24% · 치명타 +22%"},
	"storm_ranger": {"star2_name": "속사수", "star3_name": "유성궁", "aps_mult": 1.32, "desc": "공격 속도 +32%"},
	"sentinel": {"star2_name": "방진병", "star3_name": "강철 성벽", "hp_mult": 1.22, "armor": 25, "desc": "최대 HP +22% · 방어력 +25"},
	"dragoon": {"star2_name": "장창병", "star3_name": "관통창성", "atk_mult": 1.28, "desc": "공격력 +28%"},
	"pyromancer": {"star2_name": "대마도사", "star3_name": "현자", "atk_mult": 1.32, "desc": "공격력 +32%"},
	"tesla_archmage": {"star2_name": "비전 마도사", "star3_name": "아크메이지", "aps_mult": 1.26, "crit_chance": 0.15, "desc": "공격 속도 +26% · 치명타 +15%"},
	"lancer_knight": {"star2_name": "심판자", "star3_name": "처형자", "atk_mult": 1.22, "aps_mult": 1.18, "desc": "공격력 +22% · 공격 속도 +18%"},
	"clockwork_rider": {"star2_name": "지휘관", "star3_name": "성군", "hp_mult": 1.15, "team_shield": 28, "desc": "최대 HP +15% · 아군 전체 시작 보호막 +28"},
	"assassin": {"star2_name": "암살자", "star3_name": "그림자 군주", "atk_mult": 1.15, "crit_chance": 0.30, "desc": "공격력 +15% · 치명타 +30%"},
	"blademaster": {"star2_name": "검성", "star3_name": "무쌍 검성", "aps_mult": 1.22, "lifesteal": 0.12, "desc": "공격 속도 +22% · 흡혈 +12%"},
}


static func feature_enabled(key: String) -> bool:
	if not CORE_ONLY_MODE:
		return true
	return bool(CORE_FEATURES.get(key, false))


static func is_act_feature_enabled(key: String, act_id: int, min_act: int = 2) -> bool:
	if not feature_enabled(key):
		return false
	return (not CORE_ONLY_MODE) or act_id >= min_act


static func is_smash_ui_enabled(wave: int, tutorial_active: bool) -> bool:
	if not feature_enabled("smash_orbs"):
		return false
	return (not CORE_ONLY_MODE) or (wave >= 3 and not tutorial_active)

## Static game catalog (GDD v2.0 Unified — Slice 1):
## - 6 Engine Synergies (iron/fire/frost/volt/clockwork/jackpot, rule-changing 2/4 tiers)
## - 6 Reworked Heroes with Mana, Signature Active Skills, Target Priority, Adjacency Auras & 2-Star Branching Evolutions
## - 10 Inheritable Combat Imprints for Unit Absorption
## - 5 Role-Distinct Enemies + 2 Bosses, 4 Capsule Physics Variants, 6 Core Claw Mods.

const SYNERGIES := {
	"iron": {
		"name": "철벽 반격", "color": Color("#6488a8"),
		"desc": "체력·방어 + 가시 반사 + 보호막 파괴 충격파 (2/4)",
		"tier2": "HP +18%, 방어 +16, 체력비례 반사",
		"tier4": "HP +30%, 방어 +30, 반사 강화 + 보호막 파괴 기절",
	},
	"fire": {
		"name": "기폭", "color": Color("#e05a36"),
		"desc": "화상 중첩 → 5스택 광역 기폭 · 보호막 생성 (2/4)",
		"tier2": "공격 +18%, 화상 +1스택 (기폭 시 체력비례 보호막)",
		"tier4": "개전 적 화상 2스택 · 공격 +34%, 화상 +2스택 (기폭 보호막 강화)",
	},
	"frost": {
		"name": "파쇄", "color": Color("#4db8d8"),
		"desc": "빙결 감속·공격력 약화 → 임계 체력 이하 즉사 파쇄 (2/4)",
		"tier2": "적 감속 35%·공격 -15%, 체력 15% 파쇄",
		"tier4": "개전 빙결·감속 50%·공격 -22%, 24% 광역 파쇄",
	},
	"volt": {
		"name": "과부하", "color": Color("#f0c438"),
		"desc": "공속·연쇄 번개(0.25s 경직) + 인접 마나 전파 (2/4)",
		"tier2": "공속 +16%, 공격비례 연쇄 번개(0.25초 경직), 스킬 시 마나 +6",
		"tier4": "개전 아군 마나 +15 · 공속 +34%, 다중 번개(0.35초 경직), 마나 +9",
	},
	"clockwork": {
		"name": "태엽 군단", "color": Color("#a88b5a"),
		"desc": "전투 시작 시 아군 전체 공속·보호막 강화 (1/2)",
		"tier2": "아군 전체 공속 +12% · 전투 시작 보호막 +18",
		"tier4": "아군 전체 공속 +24% · 전투 시작 보호막 +36 · 잡동사니당 공격 +2",
	},
	"jackpot": {
		"name": "잭팟", "color": Color("#f59e0b"),
		"desc": "치명타·처치 시 전투 중 즉시 골드 & 피버 충전 (1/2)",
		"tier2": "처치 시 +2G & 피버 +10%, 치명타 피해 +20%",
		"tier4": "처치 시 +4G & 피버 +20%, 치명타 피해 +45%",
	},
}

const BOARD_TILES := {
	"clockwork_haste": {
		"id": "clockwork_haste",
		"name": "태엽 가속 타일",
		"short": "가속",
		"desc": "시작 마나 +10 · 공속 +22% · 마나 충전 +25%",
		"color": Color("#38bdf8"),
		"aps_mult": 1.22,
		"mana_gain_mult": 1.25,
		"start_mana": 10.0,
		"prefer_col": 0,
	},
	"brass_aegis": {
		"id": "brass_aegis",
		"name": "황동 방벽 타일",
		"short": "방벽",
		"desc": "최대 HP 20% 보호막 · 첫 강타/스킬 피해 -40% · 개전 도발 2.5초",
		"color": Color("#f5d482"),
		"shield_pct": 0.20,
		"first_hit_dr": 0.40,
		"taunt_s": 2.5,
		"prefer_col": 2,
	},
	"mirror_clone": {
		"id": "mirror_clone",
		"name": "거울 복제 타일",
		"short": "복제",
		"desc": "전투 시작 시 능력치 42% 소형 분신 1기 소환 (어그로·화력 분산)",
		"color": Color("#c084fc"),
		"hp_pct": 0.42,
		"atk_pct": 0.42,
		"aps_mult": 0.85,
		"prefer_col": 1,
	},
}

const IMPRINTS := {
	"vampiric": {"id": "vampiric", "name": "흡혈 각인", "desc": "가한 피해의 14% 체력 회복"},
	"chain_crit": {"id": "chain_crit", "name": "전격 치명", "desc": "치명타 확률 +15%, 치명타 시 번개 +10"},
	"start_shield": {"id": "start_shield", "name": "강철 막", "desc": "전투 시작 시 보호막 +32"},
	"mana_surge": {"id": "mana_surge", "name": "마력 충전", "desc": "전투 시작 마나 +18"},
	"backline_hunter": {"id": "backline_hunter", "name": "후열 사냥꾼", "desc": "원거리·보스 대상 피해 +22%"},
	"thorns_shell": {"id": "thorns_shell", "name": "가시 외피", "desc": "피격 시 공격자에게 반사 피해 +6"},
	"burn_edge": {"id": "burn_edge", "name": "인화 칼날", "desc": "기본 공격마다 화상 +1스택 부여"},
	"frost_touch": {"id": "frost_touch", "name": "서리 손길", "desc": "공격 시 빙결 감속 1.5초 추가"},
	"jackpot_coin": {"id": "jackpot_coin", "name": "황금 손", "desc": "적 처치 시 골드 +3G 및 피버 +12%"},
	"clockwork_core": {"id": "clockwork_core", "name": "태엽 핵", "desc": "스킬 시전 시 아군 전체 보호막 +14"},
}

const LEGENDARY_IMPRINTS := {
	"overheat_furnace": {
		"id": "overheat_furnace", "tier": 2, "ingredients": ["mana_surge", "burn_edge"],
		"name": "과열 용광로", "penalty": "최대 마나 +18",
		"desc": "스킬 시전 시 모든 적 화상 2배 증폭 + 즉시 광역 화염 폭발",
		"color": Color("#fb923c"),
	},
	"bloodthorn_plate": {
		"id": "bloodthorn_plate", "tier": 2, "ingredients": ["vampiric", "thorns_shell"],
		"name": "피의 가시갑옷", "penalty": "",
		"desc": "반사 피해 220% 증폭 + 반사 흡혈 100% + 초과 회복→보호막",
		"color": Color("#f43f5e"),
	},
	"superconductor_storm": {
		"id": "superconductor_storm", "tier": 2, "ingredients": ["chain_crit", "frost_touch"],
		"name": "초전도 폭풍", "penalty": "",
		"desc": "빙결/감속 적 100% 치명타 + 치명타마다 연쇄 번개 2회",
		"color": Color("#38bdf8"),
	},
	"clockwork_bastion": {
		"id": "clockwork_bastion", "tier": 2, "ingredients": ["start_shield", "clockwork_core"],
		"name": "태엽 요새", "penalty": "",
		"desc": "현재 보호막 45%를 공격력에 실시간 합산 + 스킬 시 보호막 +28",
		"color": Color("#d9a74a"),
	},
	"gilded_thunder": {
		"id": "gilded_thunder", "tier": 2, "ingredients": ["jackpot_coin", "chain_crit"],
		"name": "황금 낙뢰", "penalty": "",
		"desc": "보유 10G당 치명타 피해 +10%(최대 +120%) + 치명타 처치 시 푸셔 코인 +1",
		"color": Color("#facc15"),
	},
	"perpetual_core": {
		"id": "perpetual_core", "tier": 2, "ingredients": ["mana_surge", "clockwork_core"],
		"name": "무한 태엽 심장", "penalty": "평타 피해 -30%",
		"desc": "스킬 시전 시 자신·인접 아군 마나 +20 환급 + 공속 +12% 중첩",
		"color": Color("#c084fc"),
	},
	"absolute_zero_scope": {
		"id": "absolute_zero_scope", "tier": 2, "ingredients": ["backline_hunter", "frost_touch"],
		"name": "절대영도 저격경", "penalty": "",
		"desc": "거리 비례 피해 최대 +55% + 파쇄 처형 임계치 +10%",
		"color": Color("#22d3ee"),
	},
	"magma_carapace": {
		"id": "magma_carapace", "tier": 2, "ingredients": ["burn_edge", "thorns_shell"],
		"name": "용암 외피", "penalty": "",
		"desc": "피격 시 공격자 화상 2스택 + 화상 기폭 시 체력 15% 회복",
		"color": Color("#ef4444"),
	},
	"shadow_predator": {
		"id": "shadow_predator", "tier": 2, "ingredients": ["vampiric", "backline_hunter"],
		"name": "그림자 포식자", "penalty": "최대 체력 -20%",
		"desc": "후열/보스 흡혈 35% + 처치 시 대상 최대 HP 18% 영구 보호막",
		"color": Color("#e879f9"),
	},
	"reactive_aegis": {
		"id": "reactive_aegis", "tier": 2, "ingredients": ["start_shield", "thorns_shell"],
		"name": "충격 방벽", "penalty": "",
		"desc": "보호막 보유 중 피해 -25%, 파괴 시 파괴량 160% 광역 충격파 + 1.2초 기절",
		"color": Color("#60a5fa"),
	},
	"alchemical_flame": {
		"id": "alchemical_flame", "tier": 2, "ingredients": ["burn_edge", "jackpot_coin"],
		"name": "연금술 화염", "penalty": "",
		"desc": "화상 기폭마다 +3G + 이번 웨이브 아군 공격력 +6% 중첩",
		"color": Color("#f59e0b"),
	},
	"arcane_executioner": {
		"id": "arcane_executioner", "tier": 2, "ingredients": ["mana_surge", "backline_hunter"],
		"name": "비전 처형자", "penalty": "",
		"desc": "HP 50% 이하 적에게 스킬 피해 +65% + 스킬 처치 시 마나 70% 반환",
		"color": Color("#a855f7"),
	},
	"bio_clockwork": {
		"id": "bio_clockwork", "tier": 2, "ingredients": ["vampiric", "clockwork_core"],
		"name": "생체 태엽 장치", "penalty": "",
		"desc": "스킬 시전 시 최저 체력 아군 2기 HP 18% 회복 + 공속 +25%(3초)",
		"color": Color("#4ade80"),
	},
	"glacial_ward": {
		"id": "glacial_ward", "tier": 2, "ingredients": ["frost_touch", "start_shield"],
		"name": "빙하 장갑", "penalty": "",
		"desc": "시작 보호막 +65 + 보호막 유지 동안 주변 적 공속 -35% 오라",
		"color": Color("#7dd3fc"),
	},
	"golden_distributor": {
		"id": "golden_distributor", "tier": 2, "ingredients": ["jackpot_coin", "clockwork_core"],
		"name": "황금 분배기", "penalty": "스킬당 골드 5% 소비(최대 8G)",
		"desc": "소비 1G당 아군 전체 보호막 +12 & 피해 +6% 영구 중첩",
		"color": Color("#fde047"),
	},
}

const MYTHIC_ENCHANT_MULT: float = 1.75

const CAMPFIRE_GUARANTEED_WAVES := {
	1: [6],
	2: [7, 14],
	3: [8, 16, 24],
	4: [8, 16, 24],
}

const HERO_REBORN_TRAITS := {
	"immortal_citadel": {
		"id": "immortal_citadel", "hero_id": "hero_warrior", "slot": "A",
		"name": "불멸의 성채", "tag": "안정·성채", "color": Color("#60a5fa"),
		"desc": "전장 아군 피해 30% 대신 흡수 + 잃은 HP %만큼 반사 피해 최대 +250%",
	},
	"berserk_engine": {
		"id": "berserk_engine", "hero_id": "hero_warrior", "slot": "B",
		"name": "광폭 엔진", "tag": "하이리스크·폭딜", "color": Color("#f97316"),
		"desc": "방어력 0 고정 대신 최대 HP의 14%를 공격력으로 전환",
	},
	"fixed_turret": {
		"id": "fixed_turret", "hero_id": "hero_archer", "slot": "A",
		"name": "고정 포대", "tag": "안정·연사", "color": Color("#38bdf8"),
		"desc": "이동 불가 대신 사거리 무한 + 평타 2발 동시 발사",
	},
	"frost_stormer": {
		"id": "frost_stormer", "hero_id": "hero_archer", "slot": "B",
		"name": "서리 폭풍수", "tag": "제어·회전", "color": Color("#22d3ee"),
		"desc": "평타 치명타 불가 대신 100% 빙결 + 스킬 최대 마나 35% 감소",
	},
	"phalanx_commander": {
		"id": "phalanx_commander", "hero_id": "hero_spearman", "slot": "A",
		"name": "방진 지휘관", "tag": "안정·오라", "color": Color("#93c5fd"),
		"desc": "인접 아군 전원에게 본인 방어력·보호막 50% 공유",
	},
	"dragon_lancer": {
		"id": "dragon_lancer", "hero_id": "hero_spearman", "slot": "B",
		"name": "용기사 돌격", "tag": "관통·취약", "color": Color("#fb923c"),
		"desc": "개전 시 적 최후열로 관통 돌진 + 경로 모든 적 취약 +35%",
	},
	"blood_archmage": {
		"id": "blood_archmage", "hero_id": "hero_mage", "slot": "A",
		"name": "혈마도사", "tag": "하이리스크·속사", "color": Color("#f43f5e"),
		"desc": "최대 마나 30 고정 · 시전마다 현재 HP 12% 소모 대신 운석 범위 2배 · 피해 +55%",
	},
	"elemental_conductor": {
		"id": "elemental_conductor", "hero_id": "hero_mage", "slot": "B",
		"name": "원소 전도체", "tag": "시너지·폭발", "color": Color("#c084fc"),
		"desc": "스킬 시전 시 적의 화상·빙결·번개 디버프 종류당 피해 +40%",
	},
	"judgment_chariot": {
		"id": "judgment_chariot", "hero_id": "hero_cavalry", "slot": "A",
		"name": "심판의 전차", "tag": "돌진·연쇄", "color": Color("#facc15"),
		"desc": "스킬 돌진 후 보호막이 유지되면 2초 뒤 즉시 재돌진(전투당 최대 3회)",
	},
	"golden_crusade": {
		"id": "golden_crusade", "hero_id": "hero_cavalry", "slot": "B",
		"name": "황금 기사단", "tag": "유물·오라", "color": Color("#fde047"),
		"desc": "보유 유물 1개당 아군 전체 최대 HP +8% · 공격력 +6% 오라",
	},
	"phantom_clone": {
		"id": "phantom_clone", "hero_id": "hero_duelist", "slot": "A",
		"name": "환영 분신술", "tag": "분신·연쇄", "color": Color("#e879f9"),
		"desc": "치명타 3회마다 체력 35% 분신 1기 소환(전장 최대 2기)",
	},
	"one_strike_kill": {
		"id": "one_strike_kill", "hero_id": "hero_duelist", "slot": "B",
		"name": "일격 필살", "tag": "고정·처형", "color": Color("#fb7185"),
		"desc": "공속 0.65 고정 대신 평타 항상 치명타 + 적 현재 HP 10% 추가 고정 피해",
	},
}

const UNITS := {
	"hero_warrior": {
		"id": "hero_warrior", "name": "철갑 기사", "rarity": "common",
		"synergies": ["iron", "fire"], "hp": 175, "atk": 8, "range": 0.78, "aps": 0.85,
		"max_mana": 46, "target_rule": "nearest", "role_label": "전열 도발 탱커",
		"skill_id": "taunt_slam", "skill_name": "도발 방패 강타",
		"skill_desc": "마나 46: 2.2초 도발 + 체력비례 보호막 + 광역 화상 2스택",
		"star3_desc": "방패 강타 2연타 충격파 (+48% 추가 피해 · 도발 +0.5초)",
		"aura_id": "back_guard", "aura_desc": "후방 1칸 아군 피해 25% 대신 흡수",
		"branches": {
			"paladin": {
				"id": "paladin", "name": "수호기사", "bonus_trait": "iron",
				"desc": "[철벽 +1] 방패 강타 보호막 +22, 반사 +6, 최대체력 +18%",
				"hp_mult": 1.18, "atk_mult": 1.0, "aps_mult": 1.0,
			},
			"berserker": {
				"id": "berserker", "name": "광전사", "bonus_trait": "fire",
				"desc": "[기폭 +1] 방패 강타 피해 +35%·화상 4스택·공격 +28%·흡혈 15%",
				"hp_mult": 1.06, "atk_mult": 1.28, "aps_mult": 1.14,
			},
		},
		"battle_glb": "res://assets/battle_rigged/hero_warrior.glb",
		"lod_glb": "res://assets/capsule_lod/hero_warrior.glb",
		"color": Color("#d94b3d"),
	},
	"hero_archer": {
		"id": "hero_archer", "name": "별빛 궁수", "rarity": "common",
		"synergies": ["frost", "volt"], "hp": 96, "atk": 10, "range": 4.2, "aps": 1.00,
		"max_mana": 46, "target_rule": "lowest_hp", "role_label": "후열 저격 원딜",
		"skill_id": "frost_volley", "skill_name": "관통 서리 3연사",
		"skill_desc": "마나 46: 최저 체력 적에게 서리 화살 3연사(빙결 시 치명타 + 마나 12 회수)",
		"star3_desc": "서리 화살 5연사 진화 (적 처치 시 마나 45% 회수)",
		"aura_id": "snipe_clear", "aura_desc": "전방 1칸이 비어 있으면 공격력 +18%",
		"branches": {
			"marksman": {
				"id": "marksman", "name": "명사수", "bonus_trait": "frost",
				"desc": "[파쇄 +1] 서리 3연사 치명타 피해 +20%, 파쇄 처형 임계 +6%",
				"hp_mult": 1.0, "atk_mult": 1.14, "aps_mult": 1.05,
			},
			"storm_ranger": {
				"id": "storm_ranger", "name": "속사수", "bonus_trait": "volt",
				"desc": "[과부하 +1] 공속 +18%, 스킬 시 연쇄 번개 2회 추가",
				"hp_mult": 1.0, "atk_mult": 1.08, "aps_mult": 1.18,
			},
		},
		"battle_glb": "res://assets/battle_rigged/hero_archer.glb",
		"lod_glb": "res://assets/capsule_lod/hero_archer.glb",
		"color": Color("#46a870"),
	},
	"hero_spearman": {
		"id": "hero_spearman", "name": "창병", "rarity": "common",
		"synergies": ["iron", "frost"], "hp": 150, "atk": 10, "range": 1.22, "aps": 0.90,
		"max_mana": 50, "target_rule": "nearest", "role_label": "중열 취약 브루저",
		"skill_id": "glacial_thrust", "skill_name": "빙하 관통 찌르기",
		"skill_desc": "마나 50: 전방 직선 관통 피해 + 3초 취약(+20% 피해) + 2.5초 빙결",
		"star3_desc": "전장 관통 찌르기 (사거리 대폭 확대 · 취약 +28% · 피해 +14%)",
		"aura_id": "flank_armor", "aura_desc": "좌우 인접 아군 받는 피해 -14% 공유",
		"branches": {
			"sentinel": {
				"id": "sentinel", "name": "방진병", "bonus_trait": "iron",
				"desc": "[철벽 +1] HP +20%, 방어 +20, 찌르기 시 체력비례 보호막",
				"hp_mult": 1.20, "atk_mult": 1.08, "aps_mult": 1.02,
			},
			"dragoon": {
				"id": "dragoon", "name": "장창병", "bonus_trait": "frost",
				"desc": "[파쇄 +1] 공격력 +26%, 관통 범위 확대 및 파쇄 폭발 강화",
				"hp_mult": 1.08, "atk_mult": 1.26, "aps_mult": 1.10,
			},
		},
		"battle_glb": "res://assets/battle_rigged/hero_spearman.glb",
		"lod_glb": "res://assets/capsule_lod/hero_spearman.glb",
		"color": Color("#3f82c4"),
	},
	"hero_mage": {
		"id": "hero_mage", "name": "화염 마도사", "rarity": "rare",
		"synergies": ["fire", "volt"], "hp": 94, "atk": 13, "range": 3.8, "aps": 0.82,
		"max_mana": 46, "target_rule": "cluster", "role_label": "후열 광역 누커",
		"skill_id": "meteor_ignition", "skill_name": "화염 운석 기폭",
		"skill_desc": "마나 46: 밀집 지점에 운석 낙하(광역 피해 + 화상 3스택 즉시 부여)",
		"star3_desc": "주 운석 + 소형 운석 2발 추가 낙하 (화상 +1스택)",
		"aura_id": "mana_spark", "aura_desc": "인접 아군 스킬 발동 시 자신 마나 +6",
		"branches": {
			"pyromancer": {
				"id": "pyromancer", "name": "대마도사", "bonus_trait": "fire",
				"desc": "[기폭 +1] 운석 화상 5스택 즉시 기폭, 공격력 +22%",
				"hp_mult": 1.0, "atk_mult": 1.22, "aps_mult": 1.0,
			},
			"tesla_archmage": {
				"id": "tesla_archmage", "name": "비전 마도사", "bonus_trait": "volt",
				"desc": "[과부하 +1] 운석 적중 시 인접 아군 마나 +22 및 번개 사슬",
				"hp_mult": 1.05, "atk_mult": 1.10, "aps_mult": 1.14,
			},
		},
		"battle_glb": "res://assets/battle_rigged/hero_mage.glb",
		"lod_glb": "res://assets/capsule_lod/hero_mage.glb",
		"color": Color("#9c52c9"),
	},
	"hero_cavalry": {
		"id": "hero_cavalry", "name": "성전사", "rarity": "rare",
		"synergies": ["iron", "volt"], "hp": 146, "atk": 11, "range": 0.88, "aps": 0.92,
		"max_mana": 50, "target_rule": "farthest", "role_label": "후열 돌파 기병",
		"skill_id": "volt_charge", "skill_name": "전격 열 돌진",
		"skill_desc": "마나 50: 최원거리 적 방향으로 고속 돌진(경로 적 기절 1.1초 + 전격 피해)",
		"star3_desc": "전격 왕복 돌진 (귀환 2차 타격 + 기절 +0.3초)",
		"aura_id": "vanguard_haste", "aura_desc": "인접 아군 공격 속도 +14%",
		"branches": {
			"lancer_knight": {
				"id": "lancer_knight", "name": "심판자", "bonus_trait": "volt",
				"desc": "[과부하 +1] 돌진 피해 +48%, 공속 +16%, 기절 1.6초",
				"hp_mult": 1.10, "atk_mult": 1.26, "aps_mult": 1.16,
			},
			"clockwork_rider": {
				"id": "clockwork_rider", "name": "지휘관", "bonus_trait": "clockwork",
				"desc": "[태엽 군단 +1] 전투 시작 시 아군 전체 보호막 +18",
				"hp_mult": 1.14, "atk_mult": 1.08, "aps_mult": 1.08,
			},
		},
		"battle_glb": "res://assets/battle_rigged/hero_cavalry.glb",
		"lod_glb": "res://assets/capsule_lod/hero_cavalry.glb",
		"color": Color("#e09832"),
	},
	"hero_duelist": {
		"id": "hero_duelist", "name": "섬광 검사", "rarity": "epic",
		"synergies": ["fire", "frost"], "hp": 136, "atk": 13, "range": 0.82, "aps": 1.06,
		"max_mana": 40, "target_rule": "lowest_hp", "role_label": "고속 처형 암살자",
		"skill_id": "flash_execute", "skill_name": "섬광 처형",
		"skill_desc": "마나 40: 순간이동 보호막 + 최저 체력 적 처형(체력 45% 이하 2.15배, 처치 시 마나 45% 회수)",
		"star3_desc": "잔상 2차 참격 (처치 시 가장 가까운 적에게 즉시 전이)",
		"aura_id": "lone_blade", "aura_desc": "인접 아군 0명(고립 배치) 시 치명타 +30%",
		"branches": {
			"assassin": {
				"id": "assassin", "name": "암살자", "bonus_trait": "jackpot",
				"desc": "[잭팟 +1] 개전 후열 도약 + 치명/처치 시 +1G(쿨1.5초) & 피버 +8%",
				"hp_mult": 1.02, "atk_mult": 1.14, "aps_mult": 1.08,
			},
			"blademaster": {
				"id": "blademaster", "name": "검성", "bonus_trait": "fire",
				"bonus_traits": ["fire", "frost"],
				"desc": "[기폭+1 · 파쇄+1] 섬광 처형 시 화상 3스택 + 빙결 부여, 공격력 +8%",
				"hp_mult": 1.04, "atk_mult": 1.08, "aps_mult": 1.06,
			},
		},
		"battle_glb": "res://assets/battle_rigged/hero_duelist.glb",
		"lod_glb": "res://assets/capsule_lod/hero_duelist.glb",
		"color": Color("#e64c7a"),
	},
}

const ENEMIES := {
	"enemy_screw": {
		"id": "enemy_screw", "name": "태엽 나사", "hp": 155, "atk": 11, "range": 2.6, "aps": 0.85,
		"role_label": "후열 저격", "target_rule": "farthest", "enemy_role": "sniper",
		"special": "역할: 최원거리 아군 후열 우선 저격 (전열 탱커·도발로 시선 차단)",
		"battle_glb": "res://assets/battle_rigged/enemy_screw.glb", "scale": 0.92,
	},
	"enemy_dust": {
		"id": "enemy_dust", "name": "먼지 뭉치", "hp": 140, "atk": 10, "range": 0.75, "aps": 0.95,
		"role_label": "측면 암살", "target_rule": "backline_jump", "enemy_role": "flanker",
		"special": "역할: 전투 시작 시 아군 후열로 도약 기습 (구석 미끼 배치로 대응)",
		"battle_glb": "res://assets/battle_rigged/enemy_dust.glb", "scale": 0.88,
	},
	"enemy_mold": {
		"id": "enemy_mold", "name": "녹 곰팡이", "hp": 180, "atk": 11, "range": 2.4, "aps": 0.78,
		"role_label": "수리 지원", "target_rule": "nearest", "enemy_role": "medic",
		"special": "역할: 3.5초마다 체력이 가장 낮은 적군 15% 치유 (저격·암살자 우선 처리)",
		"battle_glb": "res://assets/battle_rigged/enemy_mold.glb", "scale": 0.95,
	},
	"enemy_vac": {
		"id": "enemy_vac", "name": "진공 청소병", "hp": 225, "atk": 14, "range": 0.90, "aps": 0.82,
		"role_label": "전열 방벽", "target_rule": "nearest", "enemy_role": "shield_wall",
		"special": "역할: 전투 시작 보호막 +55 획득 및 전열 도발 (화상 기폭·기병 돌파 유효)",
		"battle_glb": "res://assets/battle_rigged/enemy_vac.glb", "scale": 1.02,
	},
	"enemy_collector": {
		"id": "enemy_collector", "name": "고물 수집가", "hp": 265, "atk": 15, "range": 2.8, "aps": 0.84,
		"role_label": "광역 박격포", "target_rule": "cluster", "enemy_role": "mortar",
		"special": "역할: 가장 뭉친 아군 지점에 광역 스플래시 포격 (산개 배치로 대응)",
		"battle_glb": "res://assets/battle_rigged/enemy_collector.glb", "scale": 1.05,
	},
	"boss_red_stamp": {
		"id": "boss_red_stamp", "name": "보스: 붉은 도장", "hp": 450, "atk": 21, "range": 1.05, "aps": 0.80,
		"role_label": "1막 보스", "target_rule": "nearest",
		"battle_glb": "res://assets/battle_rigged/boss_red_stamp.glb", "scale": 1.38, "is_boss": true,
		"special": "특수기: 3회 공격마다 2×2 도장 낙하 예고(바닥 룬·포즈·경적) · HP 50% 이하 광폭화",
	},
	"boss_shred_roller": {
		"id": "boss_shred_roller", "name": "보스: 파쇄 롤러", "hp": 620, "atk": 24, "range": 1.12, "aps": 0.86,
		"role_label": "2막 보스", "target_rule": "nearest",
		"battle_glb": "res://assets/battle_rigged/boss_shred_roller.glb", "scale": 1.42, "is_boss": true,
		"special": "특수기: 3회 공격마다 열(Row) 관통 파쇄 돌진 예고(화살표 레인·포즈·모터 경보) · HP 50% 이하 과부하",
	},
}

## Option A: Unified 4-Variant Transparent Capsule Ecosystem
const CAPSULE_PHYSICS := {
	"capsule_standard": {
		"label": "일반 캡슐", "shape": "sphere", "radius": 0.185,
		"mass": 0.78, "friction": 0.58, "bounce": 0.12, "magnetic": false,
		"com_offset": Vector3.ZERO, "shell_color": Color("#38bdf8"), "coins": 3,
	},
	"capsule_ring": {
		"label": "황동 고리 캡슐", "shape": "ring", "radius": 0.19,
		"mass": 0.94, "friction": 0.42, "bounce": 0.10, "magnetic": false,
		"com_offset": Vector3(0.0, -0.025, 0.0), "shell_color": Color("#34d399"), "coins": 4,
	},
	"capsule_metal_hex": {
		"label": "금속 자성 캡슐", "shape": "box", "radius": 0.195,
		"mass": 1.48, "friction": 0.28, "bounce": 0.08, "magnetic": true,
		"com_offset": Vector3(0.0, -0.025, 0.0), "shell_color": Color("#a78bfa"), "coins": 6,
	},
	"capsule_tumbler": {
		"label": "편심 오뚝이 캡슐", "shape": "sphere", "radius": 0.19,
		"mass": 1.08, "friction": 0.30, "bounce": 0.12, "magnetic": true,
		"com_offset": Vector3(0.032, -0.068, 0.026), "shell_color": Color("#fb923c"), "coins": 5,
	},
}

const JUNK_PROPS := {
	"rock": {"id": "rock", "name": "무거운 돌멩이", "buff_key": "hp", "buff_val": 12, "feed_hp": 16, "feed_atk": 0, "feed_aps": 0.0, "feed_xp": 1, "desc": "아군 최대 체력 +12 (먹이기: 영구 HP+16, XP+8)"},
	"can": {"id": "can", "name": "구르는 깡통", "buff_key": "shield", "buff_val": 10, "feed_hp": 6, "feed_atk": 2, "feed_aps": 0.0, "feed_xp": 1, "desc": "아군 전투 보호막 +10 (먹이기: 영구 HP+6·ATK+2, XP+8)"},
	"rubberduck": {"id": "rubberduck", "name": "고무 오리", "buff_key": "aps", "buff_val": 10, "feed_hp": 0, "feed_atk": 1, "feed_aps": 0.06, "feed_xp": 1, "desc": "아군 공격 속도 +10% (먹이기: 영구 ATK+1·공속+6%, XP+8)"},
}

## 6 Core Claw Mod Archetypes (consolidated from 11 — each mod transforms physics & strategy immediately)
const CLAW_MODS := {
	"power_grip": {
		"id": "power_grip", "name": "유압 그립·전압 안정기",
		"short": "실리콘 팁·토크↑ · Lv2부터 저전압 완전 차단",
		"desc": "고마찰 실리콘 팁·조임 토크 강화 + 저전압 발생 억제(Lv2부터 완전 안정화). 무거운 금속·오뚝이 정공법.",
		"cost": 42, "max_lv": 3, "color": Color("#e05a36"),
	},
	"l_hook": {
		"id": "l_hook", "name": "L자 갈고리·중도 브레이크",
		"short": "L자 갈고리 · 고리/금속 캡슐 포획 강화",
		"desc": "발톱 끝 L자 갈고리 장착 + 황동 고리·금속 캡슐 미끄러짐 대폭 감소 및 빠른 클램프 가속.",
		"cost": 38, "max_lv": 2, "color": Color("#f97316"),
	},
	"precision_laser": {
		"id": "precision_laser", "name": "정밀 레이저·추가 턴",
		"short": "바닥 레이저·감속 기어 · 라운드 뽑기 +1",
		"desc": "수직 레이저 조준선 + Shift 미세 감속 기어·흔들림 댐퍼 + 라운드당 뽑기 횟수 +1/Lv.",
		"cost": 44, "max_lv": 3, "color": Color("#4db8d8"),
	},
	"magnet_coil": {
		"id": "magnet_coil", "name": "마그네틱 크레인",
		"short": "전자석 흡착 · 자성/오뚝이 안정화(Lv3 전캡슐)",
		"desc": "집게 중앙 전자석 가동. 자성·오뚝이 캡슐 상승 흡착 보조(Lv3 모든 캡슐 적용, 인접 동시 인양 기회).",
		"cost": 48, "max_lv": 3, "color": Color("#9c52c9"),
	},
	"chaos_shockwave": {
		"id": "chaos_shockwave", "name": "와일드 4발·충격파",
		"short": "매몰 분산 · Lv2 와이드 · Lv3 4발 전환 · 코인 +2",
		"desc": "클램프 시 타겟 외 주변 매몰 캡슐을 배출구로 분산하고 푸셔 코인 +2/Lv. Lv2 와이드 오픈, 최종 Lv3(MAX)에서 3발→4발 크레인 해금.",
		"cost": 52, "max_lv": 3, "color": Color("#f0c438"),
	},
	"swivel": {
		"id": "swivel", "name": "회전 스위블·천장 스토퍼",
		"short": "운반 흔들림 억제 · 천장 반동 75/95% 감쇄",
		"desc": "천장 도달 '쿵' 반동 75%/95% 감쇄 + 운반 중 흔들림 억제·VR2 지연 전환 + 빈 집게 Y축 회전.",
		"cost": 36, "max_lv": 2, "color": Color("#a855f7"),
	},
}



## GDD v2.0 Slice 2 — Unified Gold Economy Constants
const GOLD_INTEREST_STEP := 10
const GOLD_INTEREST_CAP := 5
const GOLD_INTEREST_CAP_LEDGER := 8
const MAX_DEPLOY_SLOTS := 7
const MAX_DEPLOY_SLOTS_LATE := 8
const DEPLOY_SLOT_COSTS := [12, 20, 30, 45]
const MAX_ACTS := 4
const CLAW_REROLL_COST := 4
const CLAW_EXTRA_GRAB_COST := 6
const PRISM_PITY_MAX := 8
const MAX_ASCENSION := 5
const FORGE_IMPRINT_COST := 14
const FORGE_AMP_COST := 18
const FORGE_EMBLEM_COST := 26
const UNIT_SELL_VALUES := {
	"common": 4,
	"rare": 7,
	"epic": 12,
}

## GDD v2.0 Slice 2 — 12 Core Synergistic Relics (Claw / Pusher / Economy / 6 Battle Engines)
const RELICS := {
	"golden_ledger": {
		"id": "golden_ledger", "name": "황금 원장", "category": "경제",
		"color": Color("#f59e0b"),
		"desc": "이자 한도 5G→8G 확장 · 웨이브 승리 시 추가 +3G.",
	},
	"magnetic_chute": {
		"id": "magnetic_chute", "name": "자석 배출구", "category": "크레인",
		"color": Color("#38bdf8"),
		"desc": "라운드당 뽑기 횟수 +1 · 캡슐 리롤 비용 -2G (최소 2G).",
	},
	"heavy_pusher": {
		"id": "heavy_pusher", "name": "중량 푸셔판", "category": "푸셔",
		"color": Color("#eab308"),
		"desc": "푸셔 수동 투하 횟수 +2 · 낙하 코인당 획득 골드 +1G.",
	},
	"prism_capacitor": {
		"id": "prism_capacitor", "name": "프리즘 축전기", "category": "프리즘",
		"color": Color("#e879f9"),
		"desc": "프리즘 잭팟 천장 8→6 단축 · 피버 충전 속도 +18%.",
	},
	"ember_core": {
		"id": "ember_core", "name": "화염 노심", "category": "화염",
		"color": Color("#f97316"),
		"desc": "전투 시작 시 모든 적 화상 2스택 · 화염 스킬 피해 +25%.",
	},
	"cryo_prism": {
		"id": "cryo_prism", "name": "서리 프리즘", "category": "빙결",
		"color": Color("#67e8f9"),
		"desc": "적 공속 -22% · 빙결 적 받는 피해 +15% · 감속 +1.5초.",
	},
	"tesla_coil": {
		"id": "tesla_coil", "name": "테슬라 코일", "category": "번개",
		"color": Color("#fde047"),
		"desc": "아군 전체 공속 +14% · 치명타 적중 시 마나 +6 추가.",
	},
	"aegis_plate": {
		"id": "aegis_plate", "name": "이지스 장갑판", "category": "철벽",
		"color": Color("#94a3b8"),
		"desc": "부스 최대 HP +1 (즉시 회복) · 전열 아군 시작 보호막 +40.",
	},
	"brass_factory": {
		"id": "brass_factory", "name": "태엽 공방", "category": "태엽",
		"color": Color("#fbbf24"),
		"desc": "전투 시작 시 아군 전체 공속 +10% · 보호막 +20 · [태엽 군단 +1] 시너지 부여.",
	},
	"jackpot_bell": {
		"id": "jackpot_bell", "name": "잭팟 벨", "category": "잭팟",
		"color": Color("#facc15"),
		"desc": "치명타율 +12% · 치명 피해 +25% · [잭팟 +1] · 피버 폭격 +5G.",
	},
	"glutton_spoon": {
		"id": "glutton_spoon", "name": "미식가 스푼", "category": "육성",
		"color": Color("#4ade80"),
		"desc": "흡수·소품 먹이기 XP +50% · 웨이브 승리마다 랜덤 소품 +1.",
	},
	"vampire_fang": {
		"id": "vampire_fang", "name": "흡혈 송곳니", "category": "지속",
		"archetype": "shield", "min_act": 1,
		"color": Color("#fb7185"),
		"desc": "아군 전체 흡혈 +10% · 웨이브 승리마다 누적 시작 보호막 +14.",
	},
	# --- v8.0 Slice 4: 24 Rule-Bending Relics across 5 Archetypes (Total 36) ---
	# Engine A: Gold-Scaling (5)
	"midas_claw": {
		"id": "midas_claw", "name": "미다스의 집게", "category": "자본",
		"archetype": "gold", "min_act": 1, "color": Color("#facc15"),
		"desc": "크레인 캡슐 획득 시 등급당 즉시 +3G (희귀 +6G, 전설 +10G).",
	},
	"coin_artillery": {
		"id": "coin_artillery", "name": "코인 폭격기", "category": "자본",
		"archetype": "gold", "min_act": 1, "color": Color("#fbbf24"),
		"desc": "전투 시작 시 보유 15G당 무작위 적에게 금화 포격(25 원소 피해, 최대 12발).",
	},
	"debt_contract": {
		"id": "debt_contract", "name": "악마의 어음", "category": "자본",
		"archetype": "gold", "min_act": 2, "color": Color("#f43f5e"),
		"desc": "-30G까지 외상 구매 허용 · 부채 10G당 아군 전체 공격력 +12%.",
	},
	"compound_crown": {
		"id": "compound_crown", "name": "복리 왕관", "category": "자본",
		"archetype": "gold", "min_act": 2, "color": Color("#eab308"),
		"desc": "이자 한도 초과분 10G당 아군 최대 HP +3% 영구 누적(최대 +60%).",
	},
	"golden_bullet": {
		"id": "golden_bullet", "name": "황금 탄환", "category": "자본",
		"archetype": "gold", "min_act": 2, "color": Color("#fde047"),
		"desc": "최고 공격력 영웅 평타 시(골드≥10G) 1G 소비해 피해 +65%.",
	},
	# Engine B: Mana-Break (5)
	"broken_spring": {
		"id": "broken_spring", "name": "고장난 태엽", "category": "마나",
		"archetype": "mana", "min_act": 1, "color": Color("#a855f7"),
		"desc": "아군 최대 마나 38 고정 · 평타 피해 -30% 대신 스킬 피해 +60%.",
	},
	"resonance_bell": {
		"id": "resonance_bell", "name": "마력 공명종", "category": "마나",
		"archetype": "mana", "min_act": 1, "color": Color("#c084fc"),
		"desc": "아군 스킬 시전마다 다른 생존 아군 전원 마나 +10.",
	},
	"overclock_battery": {
		"id": "overclock_battery", "name": "과충전 전지", "category": "마나",
		"archetype": "mana", "min_act": 2, "color": Color("#38bdf8"),
		"desc": "아군 전원 시작 마나 100% · 12초 경과 후 마나 충전 -40%.",
	},
	"echo_lens": {
		"id": "echo_lens", "name": "메아리 렌즈", "category": "마나",
		"archetype": "mana", "min_act": 2, "color": Color("#818cf8"),
		"desc": "매 웨이브 각 아군의 첫 스킬 2회 연속 발동(2타 피해 75%).",
	},
	"mana_vampire": {
		"id": "mana_vampire", "name": "마력 흡수기", "category": "마나",
		"archetype": "mana", "min_act": 2, "color": Color("#e879f9"),
		"desc": "적 처치 영웅의 마나 즉시 100% 충전(내부 쿨 1.5초).",
	},
	# Engine C: Shield / Thorns (5)
	"mirror_plate": {
		"id": "mirror_plate", "name": "반사 거울판", "category": "방벽",
		"archetype": "shield", "min_act": 1, "color": Color("#60a5fa"),
		"desc": "보호막 파괴 시 파괴량의 180% 광역 반사 피해.",
	},
	"compressed_armor": {
		"id": "compressed_armor", "name": "압축 장갑", "category": "방벽",
		"archetype": "shield", "min_act": 2, "color": Color("#93c5fd"),
		"desc": "모든 회복·흡혈이 HP 대신 200% 보호막으로 변환.",
	},
	"spiked_pendulum": {
		"id": "spiked_pendulum", "name": "가시 진자", "category": "방벽",
		"archetype": "shield", "min_act": 1, "color": Color("#94a3b8"),
		"desc": "아군 전체 방어력 +10 · 방어력의 60%를 가시 반사 피해로 추가.",
	},
	"last_bastion": {
		"id": "last_bastion", "name": "최후의 보루", "category": "방벽",
		"archetype": "shield", "min_act": 2, "color": Color("#fb923c"),
		"desc": "아군 1기 생존 시 즉시 최대 HP 100% 보호막 + 공속 2배.",
	},
	"guardian_pact": {
		"id": "guardian_pact", "name": "수호 서약", "category": "방벽",
		"archetype": "shield", "min_act": 2, "color": Color("#34d399"),
		"desc": "전열 유닛 HP +45% · 후열 유닛 HP -20% 대신 공격력 +35%.",
	},
	# Engine D: Elemental Reactions (4)
	"thermal_shock": {
		"id": "thermal_shock", "name": "열충격 반응로", "category": "원소",
		"archetype": "element", "min_act": 1, "color": Color("#fb7185"),
		"desc": "화상+빙결 동시 보유 적에게 매 2초 최대 HP 10% 고정 피해.",
	},
	"arc_ignition": {
		"id": "arc_ignition", "name": "과전류 점화", "category": "원소",
		"archetype": "element", "min_act": 2, "color": Color("#f97316"),
		"desc": "연쇄 번개 적중 시 화상 스택을 인접 적에게 복제 전염.",
	},
	"frost_nova_core": {
		"id": "frost_nova_core", "name": "서리 신성 핵", "category": "원소",
		"archetype": "element", "min_act": 2, "color": Color("#22d3ee"),
		"desc": "빙결 적 사망 시 주변 2칸 적 2초 동결 + 취약 +25%.",
	},
	"elemental_prism": {
		"id": "elemental_prism", "name": "원소 프리즘", "category": "원소",
		"archetype": "element", "min_act": 2, "color": Color("#d946ef"),
		"desc": "상태이상 3종 이상 보유 적에게 받는 모든 피해 +45%.",
	},
	# Engine E: Claw / Pusher / Junk Bridge (5)
	"junk_cannon": {
		"id": "junk_cannon", "name": "고물상 대포", "category": "공방",
		"archetype": "arcade", "min_act": 1, "color": Color("#a3e635"),
		"desc": "보유 잡동사니 1개당 개전 시 유도 미사일 1발(28 피해, 최대 10발).",
	},
	"rage_whiff": {
		"id": "rage_whiff", "name": "분노의 헛손질", "category": "공방",
		"archetype": "arcade", "min_act": 1, "color": Color("#ef4444"),
		"desc": "크레인 실패마다 다음 전투 아군 공격력 +15% · 치명타 +15%(최대 4중첩).",
	},
	"pusher_avalanche": {
		"id": "pusher_avalanche", "name": "푸셔 눈사태", "category": "공방",
		"archetype": "arcade", "min_act": 1, "color": Color("#f59e0b"),
		"desc": "직전 푸셔 낙하 코인 5개당 시작 보호막 +18 · 공속 +4%.",
	},
	"heavy_hook_buff": {
		"id": "heavy_hook_buff", "name": "철제 갈고리 축복", "category": "공방",
		"archetype": "arcade", "min_act": 2, "color": Color("#2dd4bf"),
		"desc": "크레인 개조 레벨 합계 1당 아군 최대 HP +5% · 공격력 +3%.",
	},
	"prism_overdrive": {
		"id": "prism_overdrive", "name": "프리즘 과부하", "category": "공방",
		"archetype": "arcade", "min_act": 2, "color": Color("#c084fc"),
		"desc": "프리즘 잭팟 달성 시 다음 보스전까지 모든 활성 시너지 티어 +1.",
	},
}

## v5.4 — 4-Act Independent Stage System (10W / 20W / 30W / 30W)
const ACT_CONFIGS := {
	1: {
		"id": 1, "name": "1막 · 황동 공방 입구", "short": "1막 (10W)", "waves": "W1-W10",
		"max_waves": 10, "hp_mult": 1.01, "atk_mult": 1.48, "aps_mult": 1.00,
		"dual_boss": false, "accent": Color("#fbbf24"),
		"claw_profile": {
			"low_v_prob": 0.24, "sway_mult": 1.00, "slip_mult": 1.00, "hard_bottom_bias": 0.55,
			"variant_weights": {"capsule_standard": 0.68, "capsule_ring": 0.14, "capsule_tumbler": 0.10, "capsule_metal_hex": 0.08},
		},
	},
	2: {
		"id": 2, "name": "2막 · 태엽 기어 회랑", "short": "2막 (20W)", "waves": "W1-W20",
		"max_waves": 20, "hp_mult": 2.90, "atk_mult": 4.55, "aps_mult": 1.24,
		"dual_boss": false, "accent": Color("#f97316"),
		"claw_profile": {
			"low_v_prob": 0.28, "sway_mult": 1.10, "slip_mult": 1.14, "hard_bottom_bias": 0.72,
			"variant_weights": {"capsule_standard": 0.42, "capsule_ring": 0.24, "capsule_tumbler": 0.14, "capsule_metal_hex": 0.20},
		},
	},
	3: {
		"id": 3, "name": "3막 · 프리즘 보물고", "short": "3막 (30W)", "waves": "W1-W30",
		"max_waves": 30, "hp_mult": 3.65, "atk_mult": 6.15, "aps_mult": 1.30,
		"dual_boss": true, "accent": Color("#c084fc"),
		"claw_profile": {
			"low_v_prob": 0.34, "sway_mult": 1.22, "slip_mult": 1.28, "hard_bottom_bias": 0.85,
			"variant_weights": {"capsule_standard": 0.30, "capsule_ring": 0.22, "capsule_tumbler": 0.24, "capsule_metal_hex": 0.24},
		},
	},
	4: {
		"id": 4, "name": "4막 · 토이메이커의 심장", "short": "4막 (30W)", "waves": "W1-W30",
		"max_waves": 30, "hp_mult": 4.30, "atk_mult": 7.40, "aps_mult": 1.34,
		"dual_boss": true, "accent": Color("#f43f5e"),
		"claw_profile": {
			"low_v_prob": 0.38, "sway_mult": 1.32, "slip_mult": 1.40, "hard_bottom_bias": 0.95,
			"variant_weights": {"capsule_standard": 0.22, "capsule_ring": 0.24, "capsule_tumbler": 0.24, "capsule_metal_hex": 0.30},
		},
	},
}

const ACTS := {
	1: {"name": "1막 · 황동 공방 입구", "waves": "W1-W10", "accent": Color("#fbbf24")},
	2: {"name": "2막 · 태엽 기어 회랑", "waves": "W1-W20", "accent": Color("#f97316")},
	3: {"name": "3막 · 프리즘 보물고", "waves": "W1-W30", "accent": Color("#c084fc")},
	4: {"name": "4막 · 토이메이커의 심장", "waves": "W1-W30", "accent": Color("#f43f5e")},
}

const RUN_NODE_TYPES := {
	"normal": {
		"id": "normal", "name": "표준 전투", "tag": "보상 +6G",
		"color": Color("#60a5fa"),
		"desc": "표준 적군 편성 · 승리 시 추가 골드 +6G & 안정적인 전리품.",
	},
	"elite": {
		"id": "elite", "name": "엘리트 전투", "tag": "고위험·유물",
		"color": Color("#f43f5e"),
		"desc": "적 HP +28% · ATK +18% · 승리 시 [유물 3택 1] + 보너스 8G!",
	},
	"workshop": {
		"id": "workshop", "name": "공방 모닥불", "tag": "모닥불·3택1",
		"color": Color("#34d399"),
		"desc": "공방 모닥불 입장(수리+각인3택1 / 초월제련 ×1.75 / 에이스 Reborn) · 적 HP -10%.",
	},
	"prism_vault": {
		"id": "prism_vault", "name": "프리즘 금고", "tag": "위험·잭팟",
		"color": Color("#e879f9"),
		"desc": "즉시 +8G · 프리즘 천장 +3 · 코인 3개 (적 공격력 +12%).",
	},
}


static func get_relic_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in RELICS.keys():
		ids.append(String(k))
	return ids


static func get_relic_ids_for_act(act_id: int) -> Array[String]:
	var ids: Array[String] = []
	for k in RELICS.keys():
		var rid := String(k)
		if int(RELICS[rid].get("min_act", 1)) <= act_id:
			ids.append(rid)
	return ids


static func get_act_for_wave(w: int) -> int:
	if w <= 10:
		return 1
	if w <= 20:
		return 2
	if w <= 30:
		return 3
	return 4


static func get_hero_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in UNITS.keys():
		ids.append(String(k))
	return ids


static func get_imprint_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in IMPRINTS.keys():
		ids.append(String(k))
	return ids


static func get_legendary_imprint_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in LEGENDARY_IMPRINTS.keys():
		ids.append(String(k))
	return ids


static func is_legendary_imprint(imprint_id: String) -> bool:
	return LEGENDARY_IMPRINTS.has(imprint_id)


static func get_imprint_def(imprint_id: String) -> Dictionary:
	if IMPRINTS.has(imprint_id):
		return IMPRINTS[imprint_id]
	if LEGENDARY_IMPRINTS.has(imprint_id):
		return LEGENDARY_IMPRINTS[imprint_id]
	return {}


static func find_imprint_recipe(imp_a: String, imp_b: String) -> String:
	if imp_a == "" or imp_b == "" or imp_a == imp_b:
		return ""
	for lid_v in LEGENDARY_IMPRINTS.keys():
		var lid := String(lid_v)
		var ing: Array = LEGENDARY_IMPRINTS[lid].get("ingredients", [])
		if ing.size() == 2:
			var a := String(ing[0])
			var b := String(ing[1])
			if (a == imp_a and b == imp_b) or (a == imp_b and b == imp_a):
				return lid
	return ""


static func find_craftable_legendaries_for_unit(owned_imprints: Array, candidate_imp: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not IMPRINTS.has(candidate_imp):
		return out
	for owned_v in owned_imprints:
		var owned_id := String(owned_v)
		var lid := find_imprint_recipe(owned_id, candidate_imp)
		if lid != "" and not owned_imprints.has(lid):
			out.append({
				"legendary_id": lid,
				"partner_id": owned_id,
				"def": LEGENDARY_IMPRINTS[lid],
			})
	return out


static func get_recipes_using_imprint(imp_id: String) -> Array[String]:
	var out: Array[String] = []
	for lid_v in LEGENDARY_IMPRINTS.keys():
		var lid := String(lid_v)
		var ing: Array = LEGENDARY_IMPRINTS[lid].get("ingredients", [])
		if ing.has(imp_id):
			out.append(lid)
	return out


static func get_reborn_traits_for_hero(unit_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var slot_a: Dictionary = {}
	var slot_b: Dictionary = {}
	for k in HERO_REBORN_TRAITS.keys():
		var def: Dictionary = HERO_REBORN_TRAITS[k]
		if String(def.get("hero_id", "")) == unit_id:
			if String(def.get("slot", "")) == "A":
				slot_a = def
			else:
				slot_b = def
	if not slot_a.is_empty():
		out.append(slot_a)
	if not slot_b.is_empty():
		out.append(slot_b)
	return out


static func get_reborn_trait_def(trait_id: String) -> Dictionary:
	return HERO_REBORN_TRAITS.get(trait_id, {})


static func is_guaranteed_campfire_wave(act_id: int, w: int) -> bool:
	var waves: Array = CAMPFIRE_GUARANTEED_WAVES.get(act_id, [])
	return waves.has(w)


static func get_heroes_by_rarities(rarities: Array[String]) -> Array[String]:
	var ids: Array[String] = []
	for k in UNITS.keys():
		if String(UNITS[k]["rarity"]) in rarities:
			ids.append(String(k))
	return ids


static func get_act_config(act_id: int) -> Dictionary:
	return ACT_CONFIGS.get(clampi(act_id, 1, MAX_ACTS), ACT_CONFIGS[1])


static func get_act_claw_profile(act_id: int) -> Dictionary:
	var cfg: Dictionary = get_act_config(act_id)
	return cfg.get("claw_profile", ACT_CONFIGS[1]["claw_profile"])


static func get_max_deploy_slots_for_act(act_id: int) -> int:
	return MAX_DEPLOY_SLOTS_LATE if act_id >= 3 else MAX_DEPLOY_SLOTS


static func get_wave_capsule_rarity_weights(wave: int) -> Dictionary:
	if wave <= 5:
		return {"common": 0.65, "rare": 0.28, "epic": 0.07, "imprint_chance": 0.45}
	if wave <= 12:
		return {"common": 0.48, "rare": 0.37, "epic": 0.15, "imprint_chance": 0.58}
	if wave <= 20:
		return {"common": 0.34, "rare": 0.42, "epic": 0.24, "imprint_chance": 0.72}
	return {"common": 0.24, "rare": 0.42, "epic": 0.34, "imprint_chance": 0.85}


const CHALLENGE_MODES := {
	"elite_few": {
		"id": "elite_few", "name": "소수 정예", "short": "소수정예",
		"desc": "배치 3칸 고정 · 영웅당 각인 슬롯 6칸 확장",
		"color": Color("#60a5fa"),
	},
	"mana_overdrive": {
		"id": "mana_overdrive", "name": "마나 폭주", "short": "마나폭주",
		"desc": "모든 영웅 최대 마나 절반 · 적 최대 HP +40%",
		"color": Color("#c084fc"),
	},
	"junk_brawl": {
		"id": "junk_brawl", "name": "고물상 대난투", "short": "고물난투",
		"desc": "잡동사니 드롭 3배 · 크레인 리롤 2G 고정",
		"color": Color("#a3e635"),
	},
	"glass_booth": {
		"id": "glass_booth", "name": "유리 부스", "short": "유리부스",
		"desc": "부스 최대 HP 1 고정 · 시작 유물 2개 지급",
		"color": Color("#f43f5e"),
	},
}


static func get_challenge_mode_ids() -> Array[String]:
	return ["elite_few", "mana_overdrive", "junk_brawl", "glass_booth"]


const ENCOUNTER_EXAMS := {
	"backline_ambush": {
		"id": "backline_ambush", "name": "암살 급습대",
		"tip": "후열 도약 3기! 전열 탱커 후방 수호 또는 구석 미끼를 배치하세요",
		"enemies": ["enemy_dust", "enemy_dust", "enemy_dust", "enemy_vac"],
	},
	"fortress_medic": {
		"id": "fortress_medic", "name": "철벽 수리진",
		"tip": "전열 방벽 + 수리병 2기! 집중 타겟(Tab)으로 수리병을 먼저 점사하세요",
		"enemies": ["enemy_vac", "enemy_vac", "enemy_mold", "enemy_mold"],
	},
	"mortar_volley": {
		"id": "mortar_volley", "name": "포격 화망",
		"tip": "광역 박격포 2기! 아군을 1칸씩 산개 배치해 스플래시를 피하세요",
		"enemies": ["enemy_collector", "enemy_collector", "enemy_vac", "enemy_screw"],
	},
	"blitz_rush": {
		"id": "blitz_rush", "name": "과부하 돌격대",
		"tip": "고속 돌격 편성! 시작 보호막·빙결 감속으로 초반 화력을 버티세요",
		"enemies": ["enemy_screw", "enemy_screw", "enemy_dust", "enemy_dust"],
	},
	"twin_affix_elite": {
		"id": "twin_affix_elite", "name": "엘리트 듀오",
		"tip": "이중 엘리트 접사! 엘리트 강타 예고 시 SMASH 카운터로 끊으세요",
		"enemies": ["enemy_vac", "enemy_collector", "enemy_mold", "enemy_dust"],
	},
	"boss_exam": {
		"id": "boss_exam", "name": "보스 전술 시험",
		"tip": "보스 1·2차 패턴 교차! 예고 시 카운터 SMASH와 집중 타겟으로 브레이크하세요",
		"enemies": [],
	},
}


static func get_encounter_exam_for_wave(wave: int, act_id: int = 1, node_type: String = "normal") -> Dictionary:
	var cfg: Dictionary = get_act_config(act_id)
	var act_max: int = int(cfg.get("max_waves", 10))
	if act_id <= 1 and wave <= 4:
		return {}
	if wave % 5 == 0 or wave >= act_max:
		return ENCOUNTER_EXAMS["boss_exam"]
	if act_id >= 2 and node_type == "elite":
		return ENCOUNTER_EXAMS["twin_affix_elite"]
	if (act_id <= 1 and wave >= 6) or (act_id >= 2 and wave >= 3):
		var keys: Array[String] = ["backline_ambush", "fortress_medic", "mortar_volley", "blitz_rush"]
		return ENCOUNTER_EXAMS[keys[posmod(wave + act_id * 3, keys.size())]]
	return {}


static func get_wave_enemies(wave: int, act_id: int = 1, node_type: String = "normal") -> Array[String]:
	var cfg: Dictionary = get_act_config(act_id)
	var act_max: int = int(cfg.get("max_waves", 10))
	var dual_boss: bool = bool(cfg.get("dual_boss", false))
	if wave <= 1:
		return ["enemy_screw", "enemy_dust"]
	if wave == 2:
		return ["enemy_screw", "enemy_mold", "enemy_dust"]
	if wave == 3:
		return ["enemy_screw", "enemy_mold", "enemy_vac"]
	if wave == 4:
		return ["enemy_screw", "enemy_mold", "enemy_vac", "enemy_dust"]
	if wave % 5 == 0 or wave >= act_max:
		if dual_boss and wave >= act_max:
			return ["enemy_collector", "enemy_vac", "boss_red_stamp", "boss_shred_roller"]
		if wave % 10 == 0 or wave >= act_max:
			if wave >= 20:
				return ["enemy_collector", "enemy_vac", "enemy_mold", "enemy_screw", "boss_shred_roller"]
			return ["enemy_collector", "enemy_vac", "enemy_mold", "boss_shred_roller"]
		if wave >= 15:
			return ["enemy_collector", "enemy_vac", "enemy_mold", "boss_red_stamp"]
		return ["enemy_vac", "enemy_mold", "boss_red_stamp"]
	var exam: Dictionary = get_encounter_exam_for_wave(wave, act_id, node_type)
	if not exam.is_empty():
		var e_out: Array[String] = []
		for eid_v in exam.get("enemies", []):
			e_out.append(String(eid_v))
		if not e_out.is_empty():
			if act_id >= 3 and wave >= 20:
				e_out.append("enemy_collector" if (wave % 2 == 0) else "enemy_vac")
			return e_out
	if wave <= 9:
		if wave % 2 == 0:
			return ["enemy_vac", "enemy_collector", "enemy_mold", "enemy_screw"]
		return ["enemy_vac", "enemy_collector", "enemy_mold", "enemy_dust"]
	if wave <= 19:
		if wave % 3 == 0:
			return ["enemy_collector", "enemy_collector", "enemy_vac", "enemy_mold", "enemy_screw"]
		return ["enemy_collector", "enemy_vac", "enemy_mold", "enemy_screw", "enemy_dust"]
	return ["enemy_collector", "enemy_collector", "enemy_vac", "enemy_vac", "enemy_mold", "enemy_screw"]

## Phase 2: Jolt 3D 120Hz Monte Carlo measured capture rates (Act 1 baseline; scaled by act_mult & variant_weights)
## Keys: mod_tier ("lv0"|"mid"|"max") -> skill ("auto"|"good"|"perfect") -> capsule_type -> prob
const CLAW_GRAB_TABLE := {
	"lv0": {
		"auto": {"capsule_standard": 0.375, "capsule_ring": 0.300, "capsule_tumbler": 0.180, "capsule_metal_hex": 0.010},
		"good": {"capsule_standard": 0.500, "capsule_ring": 0.450, "capsule_tumbler": 0.250, "capsule_metal_hex": 0.025},
		"perfect": {"capsule_standard": 0.760, "capsule_ring": 0.650, "capsule_tumbler": 0.420, "capsule_metal_hex": 0.100},
	},
	"mid": {
		"auto": {"capsule_standard": 0.560, "capsule_ring": 0.500, "capsule_tumbler": 0.380, "capsule_metal_hex": 0.220},
		"good": {"capsule_standard": 0.740, "capsule_ring": 0.680, "capsule_tumbler": 0.520, "capsule_metal_hex": 0.350},
		"perfect": {"capsule_standard": 0.840, "capsule_ring": 0.780, "capsule_tumbler": 0.650, "capsule_metal_hex": 0.480},
	},
	"max": {
		"auto": {"capsule_standard": 0.720, "capsule_ring": 0.680, "capsule_tumbler": 0.580, "capsule_metal_hex": 0.350},
		"good": {"capsule_standard": 0.830, "capsule_ring": 0.780, "capsule_tumbler": 0.660, "capsule_metal_hex": 0.453},
		"perfect": {"capsule_standard": 0.900, "capsule_ring": 0.860, "capsule_tumbler": 0.760, "capsule_metal_hex": 0.688},
	},
}

const CLAW_ACT_GRAB_MULT := {1: 1.00, 2: 0.96, 3: 0.92, 4: 0.88}


static func get_mod_upgrade_cost(mod_id: String, cur_lv: int) -> int:
	var def: Dictionary = CLAW_MODS.get(mod_id, {})
	if def.is_empty():
		return 999
	return int(def["cost"]) + cur_lv * 20


static func get_mod_tier_from_total_levels(total_lv: int) -> String:
	if total_lv >= 12:
		return "max"
	if total_lv >= 3:
		return "mid"
	return "lv0"


static func get_measured_claw_grab_prob(act_id: int, mod_tier: String, skill: String, capsule_type: String) -> float:
	var tier_d: Dictionary = CLAW_GRAB_TABLE.get(mod_tier, CLAW_GRAB_TABLE["lv0"])
	var skill_d: Dictionary = tier_d.get(skill, tier_d["good"])
	var base_p: float = float(skill_d.get(capsule_type, 0.45))
	var act_m: float = float(CLAW_ACT_GRAB_MULT.get(clampi(act_id, 1, MAX_ACTS), 1.0))
	return clampf(base_p * act_m, 0.01, 0.90)


static func sample_claw_capsule_type(act_id: int, rng: RandomNumberGenerator) -> String:
	var prof: Dictionary = get_act_claw_profile(act_id)
	var vw: Dictionary = prof.get("variant_weights", {"capsule_standard": 0.68, "capsule_ring": 0.14, "capsule_tumbler": 0.10, "capsule_metal_hex": 0.08})
	var r := rng.randf()
	var acc := float(vw.get("capsule_standard", 0.68))
	if r < acc:
		return "capsule_standard"
	acc += float(vw.get("capsule_ring", 0.14))
	if r < acc:
		return "capsule_ring"
	acc += float(vw.get("capsule_tumbler", 0.10))
	if r < acc:
		return "capsule_tumbler"
	return "capsule_metal_hex"
