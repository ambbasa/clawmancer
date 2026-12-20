class_name PusherItemsBalance
extends RefCounted

const ORB_TYPES := {
	"fire": {
		"name": "루비 (화염 보석)",
		"color": Color("#ff3a12"),
		"desc": "전투 시작 시 적 전체에게 최대 HP 8% 피해 (1개당)",
		"effect": "enemy_max_hp_damage_pct",
		"value_per_gem": 0.08,
		"max_stack": 3,
	},
	"frost": {
		"name": "사파이어 (빙결 보석)",
		"color": Color("#16b8ff"),
		"desc": "전투 시작 시 적 이동·공격 속도 -25%, 4초 (1개당 지속 +4초)",
		"effect": "enemy_slow",
		"slow_pct": 0.25,
		"duration_s_per_gem": 4.0,
		"max_stack": 3,
		"move_slow_factor": 0.75,
	},
	"volt": {
		"name": "토파즈 (번개 보석)",
		"color": Color("#ffaa00"),
		"desc": "전투 시작 시 아군 공격 속도 +25% (1개당)",
		"effect": "ally_aps_pct",
		"value_per_gem": 0.25,
		"max_stack": 3,
	},
	"heal": {
		"name": "에메랄드 (치유 보석)",
		"color": Color("#22de64"),
		"desc": "전투 시작 시 아군 최대 HP 12% 보호막 (1개당)",
		"effect": "ally_shield_max_hp_pct",
		"value_per_gem": 0.12,
		"max_stack": 3,
	},
}

const GEM_RULES := {
	"max_stack_per_type": 3,
	"overflow_gold_per_gem": 3,
	"gem_type_roll": ["fire", "frost", "volt", "heal"],
}

const PUSHER_ITEMS := {
	"coin": {"gold_per_coin": 3, "gold_per_coin_fever": 5, "manual_drop_cost": 3},
	"summon_fragment": {
		"name": "소환석 조각",
		"color": Color("#c084fc"),
		"fragments_per_golden_stone": 3,
	},
	"claw_part": {
		"name": "집게 부품",
		"color": Color("#eab308"),
		"fallback_gold_if_all_max": 10,
	},
	"mini_figure": {
		"name": "미니 피규어",
		"color": Color("#fb7185"),
	},
}

const DROP_TABLE := {
	"normal_wave_enemy": {"coins": 1, "gem_chance": 0.16, "fragment_chance": 0.10},
	"boss_wave_enemy": {"coins": 1, "gem_count": 1, "fragment_chance": 0.20},
	"boss_wave_bonus": {"claw_part": 1, "mini_figure_chance": 0.35},
	"tutorial_overrides": {
		"1": {"coins_only": true, "coins_per_enemy": 1},
		"2": {"guarantee_first_gem": true},
		"3": {"guarantee_first_fragment": true},
	},
	"pity_first_golden_from_wave": 3,
}

static func is_drop_boss_wave(wave: int) -> bool:
	return wave > 0 and (wave == 3 or wave % 5 == 0)


static func roll_gem_type(rng: RandomNumberGenerator) -> String:
	var pool: Array = GEM_RULES["gem_type_roll"]
	return String(pool[rng.randi() % pool.size()])


static func roll_hero_id(rng: RandomNumberGenerator) -> String:
	var ids := GameCatalog.get_hero_ids()
	return ids[rng.randi() % ids.size()]