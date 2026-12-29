extends Node

## Authoritative run state (GDD v2.0 Unified — Slice 1):
## Gold, wave, HP, 6 claw mods, roster with 6-slot bench auto-merge + manual Unit Absorption,
## 10 inheritable Imprints, 2-Star Branching Evolutions, permanent Junk feeding, and 6 Engine Synergies.

const MAX_BENCH_SLOTS := 6
const MAX_IMPRINTS_PER_UNIT := 3
const XP_TO_STAR2 := 10
const XP_TO_STAR3 := 20
const XP_PER_OVERFEED := 10

var seed_value: int = 0
var rng := RandomNumberGenerator.new()
var ascension_level: int = 0
var is_daily_run: bool = false
var _queued_next_ascension: int = -1
var _queued_next_daily: bool = false
var _queued_next_act: int = -1
var challenge_mode: String = ""
var _queued_next_challenge: String = ""
var endless_mode: bool = false

var current_act: int = 1
var wave: int = 1
var max_waves: int = 10
var gold: int = 30
var booth_hp: int = 3
var max_booth_hp: int = 3
var grabs_left: int = 3
var max_deploy_slots: int = 4

# 6 Core Claw mod archetypes
const LEGACY_MOD_ALIASES := {
	"vr2_hold": "power_grip",
	"rubber_tip": "power_grip",
	"drop_brake": "l_hook",
	"fine_gear": "precision_laser",
	"stopper": "swivel",
}

var claw_mods: Dictionary = {
	"power_grip": 0,
	"l_hook": 0,
	"precision_laser": 0,
	"magnet_coil": 0,
	"chaos_shockwave": 0,
	"swivel": 0,
}

# Owned units: Array of {uid, unit_id, star, grid_pos, has_free_pos, board_pos, xp, xp_next, branch, pending_branch_choice, imprints, bonus_hp, bonus_atk, bonus_aps, absorb_count, overfeed_lv}
var roster: Array[Dictionary] = []
var _next_uid: int = 1
var last_unit_refunded: bool = false
var last_refund_gold: int = 0

# Elemental orb buffs earned from PusherStage for the upcoming battle
var pending_orbs: Dictionary = {"fire": 0, "frost": 0, "volt": 0, "heal": 0}
var summon_fragments: int = 0
var golden_stone_charges: int = 0
var obtained_golden_stone: bool = false
var claw_parts_pending: int = 0
# Passive battle buffs earned from junk props + persistent junk inventory for hero feeding / Clockwork drones
var pending_junk_buffs: Dictionary = {"hp": 0, "shield": 0, "aps": 0}
var junk_inventory: Dictionary = {"rock": 0, "can": 0, "rubberduck": 0}
var total_junk_collected: int = 0
var fever_gauge: float = 0.0
var fever_active: bool = false
var run_over_modal_open: bool = false
var blocking_modal_open: bool = false
var pusher_manual_drops_left: int = 5
var pusher_manual_drops_max: int = 5

# GDD v2.0 Slice 2: Unified Economy, 12 Relics, Prism Pity, Battle->Pusher Fever Coins, 3-Act Run Map
var relics: Array[String] = []
var pending_relic_choices: Array[String] = []
var prism_pity: int = 0
var prism_jackpot_count: int = 0
var current_node_type: String = "normal"
var node_locked_this_wave: bool = false
var next_wave_node_options: Array[Dictionary] = []
var pending_battle_fever_coins: int = 0
var pending_pusher_relic_capsules: Array[String] = []
var paid_deploy_slots_bought: int = 0
var last_interest_gold: int = 0
var win_streak: int = 0
var last_streak_gold: int = 0
var free_claw_rerolls: int = 0
var free_imprint_crafts: int = 0
var start_blessing_offered: bool = false
var vampire_fang_stacks: int = 0
var forge_emblems: Array[String] = []
var run_gold_earned: int = 0
var run_gold_spent: int = 0

# v5.2 Triad Physical Chain (Claw <-> Pusher <-> Battle) & Golden Anvil Sinks
const ANVIL_RELIC_COST: int = 25
const ANVIL_GRAFT_COST: int = 35
const ANVIL_CROWN_COST: int = 60
var pending_triad_golden_tokens: int = 0
var pending_triad_fever_bonus: float = 0.0
var pending_super_orbs: bool = false
var pending_smash_precharge: float = 0.0
var anvil_crown_used: bool = false
var anvil_relic_forges: int = 0
var pending_imprint_choices: Array[String] = []
var pending_imprint_cost: int = GameCatalog.FORGE_IMPRINT_COST
var imprint_craft_count: int = 0
var reborn_used_this_run: bool = false
var campfire_visits: int = 0
var campfire_pending: bool = false
var campfire_triggered_waves: Array[int] = []
var compound_crown_hp_pct: float = 0.0
var rage_whiff_stacks: int = 0
var pusher_wave_coins_scored: int = 0
var prism_overdrive_active: bool = false


func _ready() -> void:
	EventBus.claw_turn_finished.connect(_on_claw_turn_finished_relic)
	EventBus.pusher_coin_scored.connect(_on_pusher_coin_scored_relic)


func _on_claw_turn_finished_relic(captured: bool) -> void:
	if not captured and has_relic("rage_whiff"):
		rage_whiff_stacks = mini(4, rage_whiff_stacks + 1)


func _on_pusher_coin_scored_relic(_gold_amt: int) -> void:
	pusher_wave_coins_scored += 1

# v5.3 Elite Encounter Affixes (3 deterministic per-wave modifiers)
const ELITE_AFFIXES := {
	"iron_plating": {"name": "철갑 코팅", "desc": "시작 보호막 +28% · 포이즈 +30%"},
	"overheat_spring": {"name": "과열 태엽", "desc": "공속 +18% · 사망 시 화염 폭발"},
	"regen_oil": {"name": "재생 윤활유", "desc": "4초마다 최대 HP 6% 회복"},
}
var active_elite_affix: String = ""
var active_elite_affixes: Array[String] = []


func queue_next_run_options(asc_lv: int = -1, daily: bool = false, act_id: int = -1) -> void:
	_queued_next_ascension = asc_lv
	_queued_next_daily = daily
	_queued_next_act = act_id


func queue_next_challenge(mode_id: String) -> void:
	if mode_id == "" or GameCatalog.CHALLENGE_MODES.has(mode_id):
		_queued_next_challenge = mode_id


func get_max_imprints_per_unit() -> int:
	return 6 if challenge_mode == "elite_few" else MAX_IMPRINTS_PER_UNIT


func start_new_run(custom_seed: int = 0, asc_override: int = -1, daily_mode: bool = false, act_override: int = -1) -> void:
	var use_daily := daily_mode or _queued_next_daily
	var use_asc := asc_override if asc_override >= 0 else _queued_next_ascension
	var use_act := act_override if act_override >= 1 else _queued_next_act
	_queued_next_ascension = -1
	_queued_next_daily = false
	_queued_next_act = -1
	challenge_mode = _queued_next_challenge
	_queued_next_challenge = ""
	endless_mode = false
	is_daily_run = use_daily
	if use_daily:
		seed_value = SaveManager.get_daily_seed()
	else:
		seed_value = custom_seed if custom_seed != 0 else int(Time.get_unix_time_from_system()) % 1000000
	rng.seed = seed_value
	var max_u := clampi(int(SaveManager.meta.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
	if use_asc >= 0:
		ascension_level = clampi(use_asc, 0, GameCatalog.MAX_ASCENSION)
	else:
		ascension_level = clampi(int(SaveManager.meta.get("selected_ascension", 0)), 0, max_u)
	if use_act >= 1:
		current_act = clampi(use_act, 1, GameCatalog.MAX_ACTS)
	else:
		var max_a := clampi(int(SaveManager.meta.get("max_act_unlocked", 1)), 1, GameCatalog.MAX_ACTS)
		current_act = clampi(int(SaveManager.meta.get("selected_act", 1)), 1, max_a)
	var act_cfg: Dictionary = GameCatalog.get_act_config(current_act)
	max_waves = int(act_cfg.get("max_waves", 10))
	wave = 1
	max_booth_hp = 1 if challenge_mode == "glass_booth" else (2 if ascension_level >= 4 else 3)
	gold = 34 if (bool(SaveManager.meta.get("ach_first_clear", false)) and not TutorialManager.wants_tutorial_run()) else 30
	booth_hp = max_booth_hp
	max_deploy_slots = 3 if challenge_mode == "elite_few" else 4
	claw_mods = {
		"power_grip": 0, "l_hook": 0, "precision_laser": 0,
		"magnet_coil": 0, "chaos_shockwave": 0, "swivel": 0,
	}
	roster.clear()
	_next_uid = 1
	last_unit_refunded = false
	last_refund_gold = 0
	pending_orbs = {"fire": 0, "frost": 0, "volt": 0, "heal": 0}
	summon_fragments = 0
	golden_stone_charges = 0
	obtained_golden_stone = false
	claw_parts_pending = 0
	pending_junk_buffs = {"hp": 0, "shield": 0, "aps": 0}
	junk_inventory = {"rock": 0, "can": 0, "rubberduck": 0}
	total_junk_collected = 0
	fever_gauge = 0.0
	fever_active = false
	run_over_modal_open = false
	blocking_modal_open = false
	relics.clear()
	pending_relic_choices.clear()
	prism_pity = 0
	prism_jackpot_count = 0
	current_node_type = "normal"
	node_locked_this_wave = false
	next_wave_node_options.clear()
	pending_battle_fever_coins = 0
	pending_pusher_relic_capsules.clear()
	paid_deploy_slots_bought = 0
	last_interest_gold = 0
	win_streak = 0
	last_streak_gold = 0
	free_claw_rerolls = 0
	free_imprint_crafts = 0
	start_blessing_offered = false
	vampire_fang_stacks = 0
	forge_emblems.clear()
	run_gold_earned = 0
	run_gold_spent = 0
	pending_triad_golden_tokens = 0
	pending_triad_fever_bonus = 0.0
	pending_super_orbs = false
	pending_smash_precharge = 0.0
	anvil_crown_used = false
	anvil_relic_forges = 0
	pending_imprint_choices.clear()
	pending_imprint_cost = GameCatalog.FORGE_IMPRINT_COST
	imprint_craft_count = 0
	reborn_used_this_run = false
	campfire_visits = 0
	campfire_pending = false
	campfire_triggered_waves.clear()
	compound_crown_hp_pct = 0.0
	rage_whiff_stacks = 0
	pusher_wave_coins_scored = 0
	prism_overdrive_active = false
	active_elite_affix = ""
	active_elite_affixes.clear()
	generate_next_wave_nodes(1)
	grabs_left = get_grabs_per_round()
	reset_pusher_drops_for_wave(1)
	if challenge_mode == "glass_booth":
		for rid_gb in roll_relic_choices(2):
			grant_relic(rid_gb)
		max_booth_hp = 1
		booth_hp = 1
	if not TutorialManager.wants_tutorial_run():
		add_unit("hero_warrior", Vector2i(2, 1))
	TutorialManager.begin_run()
	EventBus.gold_changed.emit(gold)
	EventBus.hp_changed.emit(booth_hp, max_booth_hp)
	EventBus.wave_changed.emit(wave)
	EventBus.mods_changed.emit()
	EventBus.roster_changed.emit()


## v5.4: Every 5th wave (W5/10/15/20/25/30) and the Act final wave follow Boss Wave rules.
func is_boss_wave(w: int = -1) -> bool:
	var tw := wave if w < 0 else w
	return (tw % 5 == 0) or tw >= max_waves


func get_grabs_per_round() -> int:
	var base_grabs := 2 if is_boss_wave() else 3
	var relic_bonus := 1 if has_relic("magnetic_chute") else 0
	return base_grabs + int(claw_mods.get("precision_laser", 0)) + relic_bonus


func get_turn_time_limit() -> float:
	var base_t := 12.0 if is_boss_wave() else 18.0
	return maxf(8.0, base_t - (2.0 if ascension_level >= 2 else 0.0))


func get_ascension_enemy_hp_mult() -> float:
	const TABLE := [1.0, 1.18, 1.40, 1.68, 2.00, 2.30]
	return float(TABLE[clampi(ascension_level, 0, TABLE.size() - 1)])


func get_ascension_enemy_atk_mult() -> float:
	const TABLE := [1.0, 1.12, 1.26, 1.45, 1.68, 1.90]
	return float(TABLE[clampi(ascension_level, 0, TABLE.size() - 1)])


func get_ascension_boss_atk_mult() -> float:
	const TABLE := [1.0, 1.16, 1.34, 1.56, 1.80, 2.04]
	return float(TABLE[clampi(ascension_level, 0, TABLE.size() - 1)])


func get_ascension_enemy_aps_mult() -> float:
	const TABLE := [1.0, 1.03, 1.07, 1.12, 1.17, 1.22]
	return float(TABLE[clampi(ascension_level, 0, TABLE.size() - 1)])


func get_ascension_boss_special_hits() -> int:
	return 2 if ascension_level >= 5 else 3


static func get_ascension_desc(lv: int) -> String:
	match clampi(lv, 0, GameCatalog.MAX_ASCENSION):
		0: return "A0 표준: 기본 밸런스 · 부스 HP 3"
		1: return "A1 강화: 적 HP +18% · 공격 +12% · 보스 +16%"
		2: return "A2 압박: 크레인 제한 -2초 · 적 HP +40% · 공격 +26%"
		3: return "A3 맹공: 적 HP +68% · 공격 +45% · 공속 +12% · 보상 -3G"
		4: return "A4 배수진: 부스 HP 2 · 적 HP +100% · 공속 +17%"
		_: return "A5 극한: 보스 특수기 2타 주기 · 적 HP +130% · 공속 +22%"


func get_wave_subseed(purpose: String, w: int = -1) -> int:
	var tw := wave if w < 0 else w
	var h: int = (seed_value ^ (tw * 73856093)) & 0x7FFFFFFF
	for i in range(purpose.length()):
		h = ((h * 33) ^ purpose.unicode_at(i)) & 0x7FFFFFFF
	return h


func get_pusher_drops_for_wave(w: int = -1) -> int:
	var target_w := wave if w < 0 else w
	var base_d := 7 if is_boss_wave(target_w) else 5
	return base_d + (2 if has_relic("heavy_pusher") else 0)


func reset_pusher_drops_for_wave(w: int = -1) -> void:
	pusher_manual_drops_max = get_pusher_drops_for_wave(w)
	pusher_manual_drops_left = pusher_manual_drops_max
	EventBus.pusher_drops_changed.emit(pusher_manual_drops_left, pusher_manual_drops_max)


func consume_pusher_manual_drop() -> bool:
	var cost := int(PusherItemsBalance.PUSHER_ITEMS["coin"].get("manual_drop_cost", 3))
	if pusher_manual_drops_left <= 0 or gold < cost:
		return false
	pusher_manual_drops_left -= 1
	add_gold(-cost)
	EventBus.pusher_drops_changed.emit(pusher_manual_drops_left, pusher_manual_drops_max)
	return true


func grant_bonus_pusher_drops(amount: int) -> void:
	if amount <= 0:
		return
	pusher_manual_drops_left = mini(pusher_manual_drops_left + amount, 15)
	pusher_manual_drops_max = maxi(pusher_manual_drops_max, pusher_manual_drops_left)
	EventBus.pusher_drops_changed.emit(pusher_manual_drops_left, pusher_manual_drops_max)


func is_run_ending_result(victory: bool) -> bool:
	if victory:
		return wave >= max_waves
	var dmg := 0 if (TutorialManager.tutorial_wave_rules() and wave == 1) else 1
	return (booth_hp - dmg) <= 0


func resolve_mod_id(mod_id: String) -> String:
	return String(LEGACY_MOD_ALIASES.get(mod_id, mod_id))


func get_mod_level(mod_id: String) -> int:
	return int(claw_mods.get(resolve_mod_id(mod_id), 0))


func buy_mod(mod_id: String) -> bool:
	mod_id = resolve_mod_id(mod_id)
	if not GameCatalog.CLAW_MODS.has(mod_id):
		return false
	var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
	var cur_lv: int = get_mod_level(mod_id)
	if cur_lv >= int(def["max_lv"]):
		return false
	var cost: int = GameCatalog.get_mod_upgrade_cost(mod_id, cur_lv)
	if not can_afford(cost):
		return false
	gold = maxi(get_gold_floor(), gold - cost)
	run_gold_spent += cost
	claw_mods[mod_id] = cur_lv + 1
	if mod_id == "precision_laser":
		grabs_left += 1
	EventBus.gold_changed.emit(gold)
	EventBus.mods_changed.emit()
	return true


func get_gold_floor() -> int:
	return -30 if has_relic("debt_contract") else 0


func can_afford(cost: int) -> bool:
	return (gold - cost) >= get_gold_floor()


func get_total_claw_mod_levels() -> int:
	var total := 0
	for v in claw_mods.values():
		total += int(v)
	return total


func on_claw_capsule_captured(unit_id: String) -> int:
	if not has_relic("midas_claw"):
		return 0
	var rarity := String(GameCatalog.UNITS.get(unit_id, {}).get("rarity", "common"))
	var bonus := 10 if (rarity == "epic" or rarity == "legendary") else (6 if rarity == "rare" else 3)
	add_gold(bonus)
	EventBus.toast_requested.emit("◆ 미다스의 집게 +%dG!" % bonus, Color("#facc15"))
	return bonus


func add_gold(amount: int) -> void:
	if amount > 0:
		run_gold_earned += amount
	elif amount < 0:
		run_gold_spent += -amount
	gold = maxi(get_gold_floor(), gold + amount)
	EventBus.gold_changed.emit(gold)


func export_run_snapshot(current_phase: String = "CLAW") -> Dictionary:
	return RunStateSerializer.export_snapshot(self, current_phase)


func import_run_snapshot(snap: Dictionary) -> bool:
	return RunStateSerializer.import_snapshot(self, snap)

func add_fever_charge(amount: float) -> void:
	if amount <= 0.0 or fever_active:
		return
	var mult := 1.18 if has_relic("prism_capacitor") else 1.0
	fever_gauge = minf(1.0, fever_gauge + amount * mult)
	if fever_gauge >= 1.0:
		fever_active = true
		EventBus.pusher_fever_changed.emit(true, 1.0)
	else:
		EventBus.pusher_fever_changed.emit(false, fever_gauge)


func add_orb_buff(orb_type: String) -> void:
	if not pending_orbs.has(orb_type):
		return
	var max_st: int = int(PusherItemsBalance.GEM_RULES["max_stack_per_type"])
	if int(pending_orbs[orb_type]) >= max_st:
		add_gold(int(PusherItemsBalance.GEM_RULES["overflow_gold_per_gem"]))
	else:
		pending_orbs[orb_type] = int(pending_orbs[orb_type]) + 1
	EventBus.pending_orbs_changed.emit()
	add_fever_charge(0.25)


func consume_pending_orbs() -> Dictionary:
	var copy := pending_orbs.duplicate()
	pending_orbs = {"fire": 0, "frost": 0, "volt": 0, "heal": 0}
	EventBus.pending_orbs_changed.emit()
	return copy


func add_summon_fragment() -> void:
	summon_fragments += 1
	var need: int = int(PusherItemsBalance.PUSHER_ITEMS["summon_fragment"]["fragments_per_golden_stone"])
	while summon_fragments >= need:
		summon_fragments -= need
		golden_stone_charges += 1
		obtained_golden_stone = true
	EventBus.pusher_items_changed.emit()


func bank_claw_part() -> void:
	if not any_mod_below_max():
		add_gold(int(PusherItemsBalance.PUSHER_ITEMS["claw_part"]["fallback_gold_if_all_max"]))
		EventBus.pusher_items_changed.emit()
		return
	claw_parts_pending += 1
	EventBus.pusher_items_changed.emit()
	if GameCatalog.feature_enabled("mod_shop"):
		EventBus.claw_part_pick_requested.emit()
	else:
		EventBus.toast_requested.emit("집게 부품 +1 보관됨 (개조 상점 해금 시 사용 가능)", Color("#fbbf24"))


func any_mod_below_max() -> bool:
	for mod_id in GameCatalog.CLAW_MODS.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		if get_mod_level(mod_id) < int(def["max_lv"]):
			return true
	return false


func apply_free_mod_level(mod_id: String) -> bool:
	if claw_parts_pending <= 0:
		return false
	if not GameCatalog.CLAW_MODS.has(mod_id):
		return false
	var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
	var cur: int = get_mod_level(mod_id)
	if cur >= int(def["max_lv"]):
		return false
	claw_mods[mod_id] = cur + 1
	if mod_id == "precision_laser":
		grabs_left += 1
	claw_parts_pending -= 1
	EventBus.gold_changed.emit(gold)
	EventBus.mods_changed.emit()
	EventBus.pusher_items_changed.emit()
	return true


func grant_golden_stone_hero() -> bool:
	if golden_stone_charges <= 0:
		return false
	golden_stone_charges -= 1
	var hid := PusherItemsBalance.roll_hero_id(rng)
	add_unit(hid)
	EventBus.pusher_items_changed.emit()
	return true


func grant_mini_figure_hero() -> void:
	add_unit(PusherItemsBalance.roll_hero_id(rng))
	EventBus.pusher_items_changed.emit()


func should_pity_summon_fragment() -> bool:
	if obtained_golden_stone:
		return false
	if wave < int(PusherItemsBalance.DROP_TABLE["pity_first_golden_from_wave"]):
		return false
	return PusherItemsBalance.is_drop_boss_wave(wave)


func add_junk_buff(junk_id: String) -> void:
	if not GameCatalog.JUNK_PROPS.has(junk_id):
		return
	var def: Dictionary = GameCatalog.JUNK_PROPS[junk_id]
	var mult := 3 if challenge_mode == "junk_brawl" else 1
	var key := String(def["buff_key"])
	var val := int(def["buff_val"]) * mult
	if pending_junk_buffs.has(key):
		pending_junk_buffs[key] = int(pending_junk_buffs[key]) + val
	if junk_inventory.has(junk_id):
		junk_inventory[junk_id] = int(junk_inventory[junk_id]) + mult
	total_junk_collected += mult
	EventBus.roster_changed.emit()


func get_total_junk_inventory() -> int:
	return int(junk_inventory.get("rock", 0)) + int(junk_inventory.get("can", 0)) + int(junk_inventory.get("rubberduck", 0))


func consume_pending_junk_buffs() -> Dictionary:
	var copy := pending_junk_buffs.duplicate()
	pending_junk_buffs = {"hp": 0, "shield": 0, "aps": 0}
	return copy


func get_roster_unit(uid: int) -> Dictionary:
	for u in roster:
		if int(u["uid"]) == uid:
			return u
	return {}


func get_bench_units() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u in roster:
		if (u["grid_pos"] as Vector2i).x < 0:
			out.append(u)
	return out


func _roll_imprint() -> String:
	var ids := GameCatalog.get_imprint_ids()
	if ids.is_empty():
		return ""
	return ids[rng.randi() % ids.size()]


func _get_refund_gold(unit_id: String) -> int:
	var rarity := String(GameCatalog.UNITS.get(unit_id, {}).get("rarity", "common"))
	match rarity:
		"epic": return 14
		"rare": return 10
		_: return 6


## Phase 6-2 + v2.0 Slice 1: Bench 6-slot cap with auto-merge priority, deterministic Imprints,
## manual Unit Absorption, permanent Junk feeding, and 2-Star Branching Evolution.
func add_unit(unit_id: String, preferred_pos: Vector2i = Vector2i(-1, -1)) -> bool:
	last_unit_refunded = false
	last_refund_gold = 0

	var deploy_pos := preferred_pos
	if deploy_pos == Vector2i(-1, -1) and get_deployed_units().size() < max_deploy_slots:
		deploy_pos = _find_open_grid_slot()

	var bench_full := (deploy_pos == Vector2i(-1, -1) and get_bench_units().size() >= MAX_BENCH_SLOTS)
	var new_uid := _next_uid
	_next_uid += 1
	var rolled_imp := _roll_imprint()
	var imps: Array[String] = []
	if rolled_imp != "":
		imps.append(rolled_imp)
	roster.append({
		"uid": new_uid,
		"unit_id": unit_id,
		"star": 1,
		"grid_pos": deploy_pos,
		"has_free_pos": false,
		"board_pos": Vector2.ZERO,
		"xp": 0,
		"xp_next": XP_TO_STAR2,
		"branch": "",
		"pending_branch_choice": false,
		"imprints": imps,
		"reborn_trait": "",
		"mythic_imprints": [],
		"bonus_hp": 0,
		"bonus_atk": 0,
		"bonus_aps": 0.0,
		"absorb_count": 0,
		"overfeed_lv": 0,
	})

	# v5.7: Promotion to 2★ (+10강) / 3★ (+20강) happens via drag-enhance / forge / crown,
	# NOT silent 3-copy auto-merge during CLAW (prevents premature evolution popup before battle).
	# If bench exceeded 6 slots, refund gold cleanly.
	if bench_full and get_bench_units().size() > MAX_BENCH_SLOTS:
		for i in range(roster.size() - 1, -1, -1):
			if int(roster[i]["uid"]) == new_uid:
				roster.remove_at(i)
				break
		var refund := _get_refund_gold(unit_id)
		last_unit_refunded = true
		last_refund_gold = refund
		add_gold(refund)
		AudioManager.play_sfx("coin_clink", 1.12)
		var uname := String(GameCatalog.UNITS.get(unit_id, {}).get("name", unit_id))
		EventBus.toast_requested.emit("대기석 가득(6/6)! %s → +%dG 환급" % [uname, refund], Color("#fbbf24"))
		EventBus.roster_changed.emit()
		return false

	EventBus.unit_acquired.emit(unit_id, false)
	EventBus.roster_changed.emit()
	return false


func _inherit_imprints(keeper: Dictionary, donor: Dictionary) -> void:
	var k_imps: Array = (keeper.get("imprints", []) as Array).duplicate()
	var k_myth: Array = (keeper.get("mythic_imprints", []) as Array).duplicate()
	var d_myth: Array = donor.get("mythic_imprints", []) as Array
	for imp_v in donor.get("imprints", []):
		var imp := String(imp_v)
		if imp == "":
			continue
		var synth: Array[Dictionary] = GameCatalog.find_craftable_legendaries_for_unit(k_imps, imp)
		if not synth.is_empty():
			var sc: Dictionary = synth[0]
			var pid := String(sc["partner_id"])
			var lid := String(sc["legendary_id"])
			var p_idx := k_imps.find(pid)
			if p_idx >= 0:
				k_imps.remove_at(p_idx)
			k_imps.append(lid)
			if k_myth.has(pid) or d_myth.has(imp):
				k_myth.erase(pid)
				if not k_myth.has(lid):
					k_myth.append(lid)
			SaveManager.record_codex_discovery("legendary", lid)
		elif not k_imps.has(imp) and k_imps.size() < get_max_imprints_per_unit():
			k_imps.append(imp)
			if d_myth.has(imp) and not k_myth.has(imp):
				k_myth.append(imp)
	keeper["imprints"] = k_imps
	keeper["mythic_imprints"] = k_myth


func _promote_if_xp_ready(u: Dictionary) -> bool:
	var promoted := false
	while true:
		var st := int(u.get("star", 1))
		var cur_xp := int(u.get("xp", 0))
		if st == 1 and cur_xp >= XP_TO_STAR2:
			u["xp"] = cur_xp - XP_TO_STAR2
			u["star"] = 2
			u["xp_next"] = XP_TO_STAR3
			promoted = true
			_queue_branch_evolution_if_needed(u)
		elif st == 2 and cur_xp >= XP_TO_STAR3:
			u["xp"] = cur_xp - XP_TO_STAR3
			u["star"] = 3
			u["xp_next"] = XP_PER_OVERFEED
			promoted = true
			SaveManager.unlock_achievement("ach_three_star")
		elif st >= 3 and cur_xp >= XP_PER_OVERFEED:
			u["xp"] = cur_xp - XP_PER_OVERFEED
			u["overfeed_lv"] = int(u.get("overfeed_lv", 0)) + 1
			promoted = true
		else:
			break
	return promoted


func _queue_branch_evolution_if_needed(u: Dictionary) -> void:
	if int(u.get("star", 1)) >= 2 and String(u.get("branch", "")) == "":
		var def: Dictionary = GameCatalog.UNITS.get(String(u.get("unit_id", "")), {})
		var branches: Dictionary = def.get("branches", {})
		if branches.size() >= 2:
			u["pending_branch_choice"] = true
			EventBus.unit_evolution_ready.emit(int(u["uid"]), String(u["unit_id"]))


## v2.0 Unified Slice 1 (Slotbound Core): Feed a sacrifice unit into a target hero for XP, stats, and Imprint inheritance.
func absorb_unit(target_uid: int, sacrifice_uid: int) -> Dictionary:
	if target_uid == sacrifice_uid or target_uid < 0 or sacrifice_uid < 0:
		return {"ok": false}
	var target := get_roster_unit(target_uid)
	var sac := get_roster_unit(sacrifice_uid)
	if target.is_empty() or sac.is_empty():
		return {"ok": false}
	var sac_star := int(sac.get("star", 1))
	var same_kind := String(target["unit_id"]) == String(sac["unit_id"])
	var gain_xp := 5 if sac_star >= 2 else ((3 if same_kind else 2) if GameCatalog.CORE_ONLY_MODE else (2 if same_kind else 1))
	if wave >= 21:
		gain_xp = int(roundf(float(gain_xp) * 1.5))
	if has_relic("glutton_spoon"):
		gain_xp = int(roundf(float(gain_xp) * 1.5))
	target["xp"] = int(target.get("xp", 0)) + gain_xp
	target["bonus_hp"] = int(target.get("bonus_hp", 0)) + (24 if sac_star >= 2 else 14) + int(sac.get("bonus_hp", 0)) / 2
	target["bonus_atk"] = int(target.get("bonus_atk", 0)) + (6 if sac_star >= 2 else 3) + int(sac.get("bonus_atk", 0)) / 2
	target["absorb_count"] = int(target.get("absorb_count", 0)) + 1
	_inherit_imprints(target, sac)
	var sac_name := String(GameCatalog.UNITS.get(String(sac["unit_id"]), {}).get("name", String(sac["unit_id"])))
	for i in range(roster.size() - 1, -1, -1):
		if int(roster[i]["uid"]) == sacrifice_uid:
			roster.remove_at(i)
			break
	var promoted := _promote_if_xp_ready(target)
	AudioManager.play_sfx("merge_chime" if promoted else "coin_clink", 1.12)
	EventBus.unit_absorbed.emit(target_uid, sac_name, gain_xp)
	EventBus.roster_changed.emit()
	return {"ok": true, "gained_xp": gain_xp, "promoted": promoted, "star": int(target["star"]), "imprints": target.get("imprints", []).duplicate()}


## v2.0 Unified Slice 1: Permanently feed a collected junk prop (rock/can/rubberduck) to a hero.
func feed_junk_to_unit(target_uid: int, junk_id: String = "") -> bool:
	var target := get_roster_unit(target_uid)
	if target.is_empty():
		return false
	var chosen := junk_id
	if chosen == "":
		for k in ["rock", "can", "rubberduck"]:
			if int(junk_inventory.get(k, 0)) > 0:
				chosen = k
				break
	if chosen == "" or int(junk_inventory.get(chosen, 0)) <= 0 or not GameCatalog.JUNK_PROPS.has(chosen):
		return false
	var jdef: Dictionary = GameCatalog.JUNK_PROPS[chosen]
	junk_inventory[chosen] = int(junk_inventory[chosen]) - 1
	target["bonus_hp"] = int(target.get("bonus_hp", 0)) + int(jdef.get("feed_hp", 15))
	target["bonus_atk"] = int(target.get("bonus_atk", 0)) + int(jdef.get("feed_atk", 2))
	target["bonus_aps"] = float(target.get("bonus_aps", 0.0)) + float(jdef.get("feed_aps", 0.0))
	var feed_xp := int(jdef.get("feed_xp", 1))
	if has_relic("glutton_spoon"):
		feed_xp = int(roundf(float(feed_xp) * 1.5))
	target["xp"] = int(target.get("xp", 0)) + feed_xp
	target["absorb_count"] = int(target.get("absorb_count", 0)) + 1
	_promote_if_xp_ready(target)
	AudioManager.play_sfx("merge_chime", 1.08)
	EventBus.unit_absorbed.emit(target_uid, String(jdef.get("name", chosen)), feed_xp)
	EventBus.roster_changed.emit()
	return true


## v2.0 Unified Slice 1: Lock 2-Star Branching Evolution (Branch A or B), unlocking subclass trait & skill bonuses.
func choose_unit_branch(uid: int, branch_id: String) -> bool:
	var u := get_roster_unit(uid)
	if u.is_empty():
		return false
	var def: Dictionary = GameCatalog.UNITS.get(String(u["unit_id"]), {})
	var branches: Dictionary = def.get("branches", {})
	if not branches.has(branch_id):
		return false
	u["branch"] = branch_id
	u["pending_branch_choice"] = false
	var syn := compute_active_synergies()
	for sv in syn.values():
		if int(sv) >= 4:
			SaveManager.unlock_achievement("ach_synergy4")
	AudioManager.play_sfx("merge_chime", 1.18)
	EventBus.unit_evolved.emit(uid, branch_id)
	EventBus.roster_changed.emit()
	return true


func get_first_pending_evolution_uid() -> int:
	for u in roster:
		if bool(u.get("pending_branch_choice", false)):
			return int(u["uid"])
	return -1


func _find_open_grid_slot() -> Vector2i:
	var used := {}
	for u in roster:
		var gp: Vector2i = u["grid_pos"]
		if gp.x >= 0:
			used[gp] = true
	for col in [2, 1, 0]:
		for row in range(4):
			var p := Vector2i(col, row)
			if not used.has(p):
				return p
	return Vector2i(-1, -1)


func get_deployed_units() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u in roster:
		if (u["grid_pos"] as Vector2i).x >= 0:
			out.append(u)
	return out


func move_unit_to_grid(uid: int, target: Vector2i) -> void:
	var moving: Dictionary = {}
	for u in roster:
		if int(u["uid"]) == uid:
			moving = u
			break
	if moving.is_empty():
		return
	var occupant: Dictionary = {}
	if target.x >= 0:
		for u in roster:
			if int(u["uid"]) != uid and u["grid_pos"] == target:
				occupant = u
				break
	if not occupant.is_empty():
		occupant["grid_pos"] = moving["grid_pos"]
		occupant["has_free_pos"] = false
		occupant["board_pos"] = Vector2.ZERO
		moving["grid_pos"] = target
		moving["has_free_pos"] = false
		moving["board_pos"] = Vector2.ZERO
	elif target.x < 0 or get_deployed_units().size() < max_deploy_slots or (moving["grid_pos"] as Vector2i).x >= 0:
		moving["grid_pos"] = target
		moving["has_free_pos"] = false
		moving["board_pos"] = Vector2.ZERO
	EventBus.roster_changed.emit()


func move_unit_free(uid: int, local_xz: Vector2, nearest_grid: Vector2i, swap_uid: int = -1) -> bool:
	var moving: Dictionary = {}
	for u in roster:
		if int(u["uid"]) == uid:
			moving = u
			break
	if moving.is_empty():
		return false
	var moving_on_board := (moving["grid_pos"] as Vector2i).x >= 0
	if swap_uid >= 0 and swap_uid != uid:
		var other: Dictionary = {}
		for u in roster:
			if int(u["uid"]) == swap_uid:
				other = u
				break
		if other.is_empty():
			return false
		var other_on_board := (other["grid_pos"] as Vector2i).x >= 0
		var prev_gp: Vector2i = moving["grid_pos"]
		var prev_has := bool(moving.get("has_free_pos", false))
		var prev_bp: Vector2 = moving.get("board_pos", Vector2.ZERO)
		if moving_on_board and other_on_board:
			moving["grid_pos"] = other["grid_pos"]
			moving["has_free_pos"] = bool(other.get("has_free_pos", false))
			moving["board_pos"] = other.get("board_pos", Vector2.ZERO)
			other["grid_pos"] = prev_gp
			other["has_free_pos"] = prev_has
			other["board_pos"] = prev_bp
		elif not moving_on_board and other_on_board:
			moving["grid_pos"] = nearest_grid
			moving["has_free_pos"] = true
			moving["board_pos"] = local_xz
			other["grid_pos"] = Vector2i(-1, -1)
			other["has_free_pos"] = false
			other["board_pos"] = Vector2.ZERO
		elif moving_on_board and not other_on_board:
			other["grid_pos"] = prev_gp
			other["has_free_pos"] = prev_has
			other["board_pos"] = prev_bp
			moving["grid_pos"] = Vector2i(-1, -1)
			moving["has_free_pos"] = false
			moving["board_pos"] = Vector2.ZERO
		else:
			return false
		EventBus.roster_changed.emit()
		return true
	if not moving_on_board and get_deployed_units().size() >= max_deploy_slots:
		return false
	moving["grid_pos"] = nearest_grid
	moving["has_free_pos"] = true
	moving["board_pos"] = local_xz
	EventBus.roster_changed.emit()
	return true


## v2.0 Slice 1: Computes all 6 Engine Synergies, including 2-Star Branch bonus traits so Tier 4 is 100% reachable!
func compute_active_synergies() -> Dictionary:
	var counts := {"iron": 0, "fire": 0, "frost": 0, "volt": 0, "clockwork": 0, "jackpot": 0}
	var seen_types := {}
	var seen_branches := {}
	for u in get_deployed_units():
		var uid_key: String = u["unit_id"]
		var def: Dictionary = GameCatalog.UNITS.get(uid_key, {})
		if not seen_types.has(uid_key):
			seen_types[uid_key] = true
			for syn in def.get("synergies", []):
				if counts.has(syn):
					counts[syn] = int(counts[syn]) + 1
		var br := String(u.get("branch", ""))
		if br != "" and not seen_branches.has(br):
			seen_branches[br] = true
			var bdef: Dictionary = def.get("branches", {}).get(br, {})
			var btraits: Array = bdef.get("bonus_traits", [])
			if btraits.is_empty():
				var single_bt := String(bdef.get("bonus_trait", ""))
				if single_bt != "":
					btraits = [single_bt]
			for bt_v in btraits:
				var btrait := String(bt_v)
				if btrait != "" and counts.has(btrait):
					counts[btrait] = int(counts[btrait]) + 1
	if has_relic("brass_factory"):
		counts["clockwork"] = int(counts["clockwork"]) + 1
	if has_relic("jackpot_bell"):
		counts["jackpot"] = int(counts["jackpot"]) + 1
	for emb in forge_emblems:
		if counts.has(emb):
			counts[emb] = int(counts[emb]) + 1
	if prism_overdrive_active and has_relic("prism_overdrive"):
		for sk_o in counts.keys():
			var sk_s := String(sk_o)
			var cur_v := int(counts[sk_s])
			if sk_s in ["clockwork", "jackpot"]:
				if cur_v >= 1:
					counts[sk_s] = cur_v + 1
			elif cur_v >= 2:
				counts[sk_s] = cur_v + 2
	return counts


func resolve_wave(victory: bool) -> void:
	if victory:
		var is_tut_w1 := TutorialManager.tutorial_wave_rules() and wave == 1
		var interest := 0 if is_tut_w1 else get_gold_interest()
		last_interest_gold = interest
		if not is_tut_w1:
			win_streak += 1
		var streak_bonus := 0 if is_tut_w1 else (4 if win_streak >= 4 else (2 if win_streak >= 2 else 0))
		last_streak_gold = streak_bonus
		var ledger_bonus := 3 if has_relic("golden_ledger") else 0
		var node_gold := 8 if current_node_type == "elite" else (6 if current_node_type == "normal" else (-6 if current_node_type == "workshop" else 0))
		var asc_pen := -3 if ascension_level >= 3 else 0
		var base_wave_gold := 10 + mini(wave, 10) * 2 + maxi(0, wave - 10)
		var clear_gold := maxi(4, base_wave_gold + interest + streak_bonus + ledger_bonus + node_gold + asc_pen)
		add_gold(clear_gold)
		if interest > 0 or streak_bonus > 0:
			var bparts: PackedStringArray = []
			if interest > 0:
				bparts.append("이자 +%dG" % interest)
			if streak_bonus > 0:
				bparts.append("%d연승 +%dG" % [win_streak, streak_bonus])
			EventBus.toast_requested.emit("★ 웨이브 승리! +%dG (%s)" % [clear_gold, " · ".join(bparts)], Color("#fde047"))
		if has_relic("vampire_fang"):
			vampire_fang_stacks += 1
		if has_relic("compound_crown"):
			var icap := GameCatalog.GOLD_INTEREST_CAP_LEDGER if has_relic("golden_ledger") else GameCatalog.GOLD_INTEREST_CAP
			var over_steps := maxi(0, maxi(0, gold / GameCatalog.GOLD_INTEREST_STEP) - icap)
			if over_steps > 0:
				compound_crown_hp_pct = minf(0.60, compound_crown_hp_pct + float(over_steps) * 0.03)
		if has_relic("glutton_spoon"):
			var jk_keys := ["rock", "can", "rubberduck"]
			var rj: String = jk_keys[rng.randi() % jk_keys.size()]
			junk_inventory[rj] = int(junk_inventory.get(rj, 0)) + 1
			total_junk_collected += 1
		if not endless_mode and wave >= max_waves:
			EventBus.run_over.emit(true)
			return
		var cleared_wave := wave
		var cleared_node := current_node_type
		if is_boss_wave(cleared_wave):
			prism_overdrive_active = false
		rage_whiff_stacks = 0
		pusher_wave_coins_scored = 0
		reset_pusher_drops_for_wave(wave)
		wave += 1
		if wave == 2 and not TutorialManager.is_run_active():
			free_imprint_crafts += 1
			EventBus.toast_requested.emit("★ 공방 보너스! [각인 공방] 무료 제작 1회 지급 — 영웅에게 첫 각인을 새기세요!", Color("#fde047"))
		if endless_mode:
			max_waves = maxi(max_waves, wave + 10)
			SaveManager.meta["best_endless_wave"] = maxi(int(SaveManager.meta.get("best_endless_wave", 0)), wave)
			if wave % 5 == 0:
				campfire_pending = true
				queue_pusher_relic_capsule("choice")
		if not TutorialManager.is_run_active() and GameCatalog.is_guaranteed_campfire_wave(current_act, wave) and not campfire_triggered_waves.has(wave):
			campfire_triggered_waves.append(wave)
			campfire_pending = true
		var act_max_slots := get_max_deploy_slots()
		max_deploy_slots = mini(act_max_slots, mini(6, 4 + int((wave - 1) / 3)) + paid_deploy_slots_bought)
		current_node_type = "normal"
		node_locked_this_wave = false
		generate_next_wave_nodes(wave)
		grabs_left = get_grabs_per_round()
		EventBus.wave_changed.emit(wave)
		if not TutorialManager.is_run_active() and (cleared_node == "elite" or is_boss_wave(cleared_wave)):
			queue_pusher_relic_capsule("choice")
			EventBus.toast_requested.emit("★ 황금 유물함이 푸셔에 투하되었습니다! 밀어 떨어뜨려 유물을 고르세요!", Color("#f5d0fe"))
	else:
		if not (TutorialManager.tutorial_wave_rules() and wave == 1):
			booth_hp = maxi(0, booth_hp - 1)
			EventBus.hp_changed.emit(booth_hp, max_booth_hp)
		if booth_hp <= 0:
			EventBus.run_over.emit(false)
			return
		rage_whiff_stacks = 0
		pusher_wave_coins_scored = 0
		reset_pusher_drops_for_wave(wave)
		win_streak = 0
		last_streak_gold = 0
		var def_interest := 0 if (TutorialManager.tutorial_wave_rules() and wave == 1) else get_gold_interest()
		last_interest_gold = def_interest
		var defeat_gold := 20 + def_interest
		add_gold(defeat_gold)
		grabs_left = get_grabs_per_round() + 1
		free_claw_rerolls += 1
		var int_tag := (" (이자 +%dG)" % def_interest) if def_interest > 0 else ""
		EventBus.toast_requested.emit("◆ 패배 역전 지원 +%dG%s · 무료 뽑기 +1 · 무료 리롤 +1!" % [defeat_gold, int_tag], Color("#fcd34d"))


## ---- GDD v2.0 Slice 2: Unified Gold Economy ----
func get_gold_interest() -> int:
	var cap := GameCatalog.GOLD_INTEREST_CAP_LEDGER if has_relic("golden_ledger") else GameCatalog.GOLD_INTEREST_CAP
	return mini(cap, maxi(0, gold / GameCatalog.GOLD_INTEREST_STEP))


func get_unit_sell_value(uid: int) -> int:
	var u := get_roster_unit(uid)
	if u.is_empty():
		return 0
	var def: Dictionary = GameCatalog.UNITS.get(String(u["unit_id"]), {})
	var rarity := String(def.get("rarity", "common"))
	var base_v := int(GameCatalog.UNIT_SELL_VALUES.get(rarity, 4))
	var star := int(u.get("star", 1))
	if star >= 3:
		return base_v * 4 + 5
	if star == 2:
		return base_v * 2 + 2
	return base_v


func sell_unit(uid: int) -> int:
	var u := get_roster_unit(uid)
	if u.is_empty():
		return 0
	var is_deployed := (u["grid_pos"] as Vector2i).x >= 0
	if is_deployed and get_deployed_units().size() <= 1:
		EventBus.toast_requested.emit("최소 1명의 아군은 배치되어야 합니다!", Color("#f87171"))
		return 0
	var refund := get_unit_sell_value(uid)
	for i in range(roster.size() - 1, -1, -1):
		if int(roster[i]["uid"]) == uid:
			roster.remove_at(i)
			break
	add_gold(refund)
	AudioManager.play_sfx("coin_clink", 1.15)
	EventBus.roster_changed.emit()
	return refund


func get_max_deploy_slots() -> int:
	if challenge_mode == "elite_few":
		return 3
	return GameCatalog.get_max_deploy_slots_for_act(current_act)


func get_next_deploy_slot_cost() -> int:
	if max_deploy_slots >= get_max_deploy_slots():
		return -1
	var idx := clampi(paid_deploy_slots_bought, 0, GameCatalog.DEPLOY_SLOT_COSTS.size() - 1)
	return int(GameCatalog.DEPLOY_SLOT_COSTS[idx])


func buy_deploy_slot() -> bool:
	var cap := get_max_deploy_slots()
	var cost := get_next_deploy_slot_cost()
	if cost < 0 or not can_afford(cost):
		return false
	add_gold(-cost)
	paid_deploy_slots_bought += 1
	max_deploy_slots = mini(cap, max_deploy_slots + 1)
	AudioManager.play_sfx("merge_chime", 1.10)
	EventBus.deploy_slots_changed.emit(max_deploy_slots)
	EventBus.roster_changed.emit()
	EventBus.toast_requested.emit("★ 배치 슬롯 확장! (%d/%d)" % [max_deploy_slots, cap], Color("#4ade80"))
	return true


func get_claw_reroll_cost() -> int:
	if free_claw_rerolls > 0:
		return 0
	if challenge_mode == "junk_brawl":
		return 2
	var base_c := GameCatalog.CLAW_REROLL_COST
	return maxi(2, base_c - (2 if has_relic("magnetic_chute") else 0))


func reroll_claw_capsules() -> bool:
	if free_claw_rerolls > 0:
		free_claw_rerolls -= 1
		AudioManager.play_sfx("merge_chime", 1.08)
		EventBus.gold_changed.emit(gold)
		EventBus.claw_reroll_requested.emit()
		EventBus.toast_requested.emit("★ 역전 무료 리롤 사용! (남은 %d회)" % free_claw_rerolls, Color("#6ee7b7"))
		return true
	var cost := get_claw_reroll_cost()
	if not can_afford(cost):
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return false
	add_gold(-cost)
	AudioManager.play_sfx("coin_clink", 1.05)
	EventBus.claw_reroll_requested.emit()
	return true


func get_claw_extra_grab_cost() -> int:
	return GameCatalog.CLAW_EXTRA_GRAB_COST


func buy_extra_claw_grab() -> bool:
	var cost := get_claw_extra_grab_cost()
	if not can_afford(cost):
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return false
	add_gold(-cost)
	grabs_left += 1
	AudioManager.play_sfx("coin_clink", 1.12)
	EventBus.roster_changed.emit()
	EventBus.toast_requested.emit("★ 크레인 뽑기 +1회 구매! (남은 %d회)" % grabs_left, Color("#38bdf8"))
	return true


## ---- v2.1 Golden Forge (Hard Gold Sinks for Late-Game Economy & 3-Star Pacing) ----
func _pick_forge_target(target_uid: int) -> Dictionary:
	return RunForgeService.pick_forge_target(self, target_uid)


func buy_forge_amp(target_uid: int = -1) -> Dictionary:
	return RunForgeService.buy_forge_amp(self, target_uid)


func buy_forge_imprint(target_uid: int = -1) -> Dictionary:
	return RunForgeService.buy_forge_imprint(self, target_uid)


func get_imprint_craft_cost() -> int:
	return 0 if free_imprint_crafts > 0 else GameCatalog.FORGE_IMPRINT_COST


func request_imprint_craft_offer(cost: int = GameCatalog.FORGE_IMPRINT_COST) -> Array[String]:
	var choices: Array[String] = RunForgeService.roll_imprint_offer(self, 3)
	pending_imprint_choices = choices.duplicate()
	pending_imprint_cost = cost
	EventBus.imprint_craft_requested.emit(choices, cost)
	return choices


func craft_imprint_onto_unit(target_uid: int, imprint_id: String, partner_imprint_id: String = "", charge_cost: int = -1) -> Dictionary:
	return RunForgeService.craft_imprint_onto_unit(self, target_uid, imprint_id, partner_imprint_id, charge_cost)


func cancel_imprint_craft_offer() -> void:
	pending_imprint_choices.clear()


func buy_forge_emblem(trait_id: String = "") -> Dictionary:
	return RunForgeService.buy_forge_emblem(self, trait_id)

## ---- GDD v2.0 Slice 2: 12 Core Relics ----
func has_relic(relic_id: String) -> bool:
	return relic_id in relics


func grant_relic(relic_id: String) -> bool:
	if not GameCatalog.RELICS.has(relic_id) or has_relic(relic_id):
		return false
	relics.append(relic_id)
	match relic_id:
		"aegis_plate":
			if challenge_mode != "glass_booth":
				max_booth_hp += 1
				booth_hp = mini(max_booth_hp, booth_hp + 1)
				EventBus.hp_changed.emit(booth_hp, max_booth_hp)
		"heavy_pusher":
			pusher_manual_drops_max += 2
			pusher_manual_drops_left += 2
			EventBus.pusher_drops_changed.emit(pusher_manual_drops_left, pusher_manual_drops_max)
		"magnetic_chute":
			grabs_left += 1
	SaveManager.record_codex_discovery("relic", relic_id)
	AudioManager.play_sfx("jackpot", 1.18)
	var rdef: Dictionary = GameCatalog.RELICS[relic_id]
	EventBus.relic_acquired.emit(relic_id)
	EventBus.roster_changed.emit()
	EventBus.toast_requested.emit("★ 유물 획득: [%s] — %s" % [String(rdef["name"]), String(rdef["desc"])], rdef.get("color", Color("#fde047")))
	return true


func roll_relic_choices(count: int = 3) -> Array[String]:
	var pool: Array[String] = []
	for rid in GameCatalog.get_relic_ids_for_act(current_act):
		if not has_relic(rid):
			pool.append(rid)
	if pool.size() < count:
		for rid2 in GameCatalog.get_relic_ids():
			if not has_relic(rid2) and not (rid2 in pool):
				pool.append(rid2)
	var out: Array[String] = []
	while out.size() < count and pool.size() > 0:
		var idx := rng.randi() % pool.size()
		out.append(pool[idx])
		pool.remove_at(idx)
	return out


func maybe_offer_start_blessing() -> bool:
	if start_blessing_offered or wave != 1 or not relics.is_empty():
		return false
	if TutorialManager.wants_tutorial_run() or TutorialManager.is_run_active():
		return false
	if not GameCatalog.feature_enabled("relics"):
		return false
	start_blessing_offered = true
	var ch := request_relic_pick("start_blessing")
	if not ch.is_empty():
		EventBus.toast_requested.emit("★ 시작 축복: 이번 판 빌드를 이끌 유물을 고르세요!", Color("#fde047"))
		return true
	return false


func roll_balanced_start_relics() -> Array[String]:
	const BUCKETS := [
		["golden_ledger", "glutton_spoon", "jackpot_bell", "prism_capacitor"],
		["ember_core", "cryo_prism", "tesla_coil", "brass_factory"],
		["magnetic_chute", "heavy_pusher", "aegis_plate", "vampire_fang"],
	]
	var out: Array[String] = []
	for b in BUCKETS:
		var avail: Array[String] = []
		for rid_v in b:
			var rid := String(rid_v)
			if not has_relic(rid) and not (rid in out):
				avail.append(rid)
		if not avail.is_empty():
			out.append(avail[rng.randi() % avail.size()])
	if out.size() < 3:
		for extra in roll_relic_choices(3):
			if not (extra in out):
				out.append(extra)
			if out.size() >= 3:
				break
	for si in range(out.size() - 1, 0, -1):
		var sj := rng.randi() % (si + 1)
		var tmp := out[si]
		out[si] = out[sj]
		out[sj] = tmp
	return out


func request_relic_pick(source: String = "reward") -> Array[String]:
	var choices := roll_balanced_start_relics() if source == "start_blessing" else roll_relic_choices(3)
	if choices.is_empty():
		add_gold(15)
		EventBus.toast_requested.emit("모든 유물 보유 중! 보너스 +15G 지급", Color("#fde047"))
		return choices
	pending_relic_choices = choices.duplicate()
	EventBus.relic_pick_requested.emit(choices)
	return choices


func choose_relic(relic_id: String) -> bool:
	if not (relic_id in pending_relic_choices) and pending_relic_choices.size() > 0:
		return false
	pending_relic_choices.clear()
	return grant_relic(relic_id)


func grant_random_relic(_source: String = "pusher_capsule") -> String:
	var choices := roll_relic_choices(1)
	if choices.is_empty():
		add_gold(15)
		EventBus.toast_requested.emit("모든 유물 보유 중! 캡슐 보너스 +15G 지급", Color("#fde047"))
		return ""
	var rid := choices[0]
	grant_relic(rid)
	return rid


func queue_pusher_relic_capsule(kind: String = "choice") -> void:
	var k := "choice" if kind == "choice" else "random"
	pending_pusher_relic_capsules.append(k)
	EventBus.pusher_relic_capsule_spawned.emit(k == "choice")


func consume_pending_pusher_relic_capsules() -> Array[String]:
	var out: Array[String] = pending_pusher_relic_capsules.duplicate()
	pending_pusher_relic_capsules.clear()
	return out


## ---- GDD v2.0 Slice 2: Prism Jackpot & Pity Counter + Battle->Pusher Fever Coins ----
func get_prism_pity_max() -> int:
	return 6 if has_relic("prism_capacitor") else GameCatalog.PRISM_PITY_MAX


func advance_prism_pity(amount: int = 1, source: String = "pusher") -> bool:
	if amount <= 0:
		return false
	var max_p := get_prism_pity_max()
	prism_pity += amount
	if prism_pity >= max_p:
		prism_pity = 0
		prism_jackpot_count += 1
		add_gold(10)
		if has_relic("prism_overdrive"):
			prism_overdrive_active = true
		var reward_txt := "★ 프리즘 잭팟! +10G + 황금 유물함 푸셔 투하!"
		if not TutorialManager.is_run_active():
			queue_pusher_relic_capsule("choice")
		EventBus.prism_jackpot_triggered.emit(source, reward_txt)
		EventBus.toast_requested.emit(reward_txt, Color("#e879f9"))
		EventBus.pusher_items_changed.emit()
		return true
	EventBus.pusher_items_changed.emit()
	return false


func bank_battle_fever_coins(amount: int) -> void:
	if amount > 0:
		pending_battle_fever_coins += amount


func consume_pending_battle_fever_coins() -> int:
	var out := pending_battle_fever_coins
	pending_battle_fever_coins = 0
	return out


## ---- v5.2 Triad Physical Chain (Claw <-> Pusher <-> Battle) ----
func bank_claw_triad_bonus(_reason: String = "TECH GRAB") -> void:
	pending_triad_golden_tokens += 1
	pending_triad_fever_bonus = minf(100.0, pending_triad_fever_bonus + 25.0)


func consume_claw_triad_bonus() -> Dictionary:
	var out := {
		"tokens": pending_triad_golden_tokens,
		"fever": pending_triad_fever_bonus,
	}
	pending_triad_golden_tokens = 0
	pending_triad_fever_bonus = 0.0
	return out


func bank_pusher_cascade_triad() -> void:
	pending_super_orbs = true
	pending_smash_precharge = maxf(pending_smash_precharge, 0.85)


func consume_battle_triad_bonus() -> Dictionary:
	var out := {
		"super_orbs": pending_super_orbs,
		"smash_precharge": pending_smash_precharge,
	}
	pending_super_orbs = false
	pending_smash_precharge = 0.0
	return out


func roll_elite_affix_for_wave(w: int = -1) -> String:
	active_elite_affixes.clear()
	if current_node_type != "elite":
		active_elite_affix = ""
		return ""
	var tw := wave if w < 0 else w
	var keys: Array[String] = ["iron_plating", "overheat_spring", "regen_oil"]
	var sub_rng := RandomNumberGenerator.new()
	sub_rng.seed = get_wave_subseed("elite_affix", tw)
	var first_idx: int = sub_rng.randi() % keys.size()
	active_elite_affix = keys[first_idx]
	active_elite_affixes.append(active_elite_affix)
	if current_act >= 2:
		var second_idx: int = (first_idx + 1 + (sub_rng.randi() % (keys.size() - 1))) % keys.size()
		active_elite_affixes.append(keys[second_idx])
	return active_elite_affix


## ---- v5.2 Golden Toymaker Anvil (25G Relic / 35G Graft / 60G Master Crown) ----
func buy_anvil_relic(auto_pick: bool = false) -> Dictionary:
	return RunForgeService.buy_anvil_relic(self, auto_pick)


func buy_anvil_graft(target_uid: int = -1) -> Dictionary:
	return RunForgeService.buy_anvil_graft(self, target_uid)


func buy_anvil_crown(target_uid: int = -1) -> Dictionary:
	return RunForgeService.buy_anvil_crown(self, target_uid)

## ---- GDD v2.0 Slice 2: 3-Act Branching Run Map ----
func get_current_act(w: int = -1) -> int:
	if w < 0:
		return current_act
	return GameCatalog.get_act_for_wave(w)


func generate_next_wave_nodes(target_w: int = -1) -> Array[Dictionary]:
	var w := wave if target_w < 0 else target_w
	var sub_rng := RandomNumberGenerator.new()
	sub_rng.seed = get_wave_subseed("run_map_nodes", w)
	var ids: Array[String] = []
	if is_boss_wave(w):
		ids = ["normal", "workshop", "prism_vault"]
	else:
		var third := "workshop" if (sub_rng.randi() % 2 == 0) else "prism_vault"
		ids = ["normal", "elite", third]
	next_wave_node_options.clear()
	for nid in ids:
		var def: Dictionary = GameCatalog.RUN_NODE_TYPES.get(nid, {})
		if not def.is_empty():
			next_wave_node_options.append(def.duplicate(true))
	return next_wave_node_options


func select_next_wave_node(node_type: String) -> bool:
	if not GameCatalog.RUN_NODE_TYPES.has(node_type):
		return false
	if node_locked_this_wave:
		return false
	node_locked_this_wave = true
	var prev := current_node_type
	current_node_type = node_type
	if node_type != prev:
		if node_type == "workshop":
			open_campfire("workshop_node")
			EventBus.toast_requested.emit("★ 공방 모닥불 입장! 수리·초월제련·Reborn 중 1가지를 선택하세요!", Color("#fb923c"))
		elif node_type == "prism_vault":
			add_gold(8)
			bank_battle_fever_coins(3)
			advance_prism_pity(3, "prism_vault")
			EventBus.toast_requested.emit("프리즘 금고 선택! +8G · 천장 +3 · 푸셔 보너스 코인 3개!", Color("#e879f9"))
		elif node_type == "elite":
			EventBus.toast_requested.emit("엘리트 전투 도전! 승리 시 [황금 유물함 푸셔 투하] + 8G!", Color("#f43f5e"))
	EventBus.run_node_selected.emit(node_type)
	EventBus.wave_changed.emit(wave)
	EventBus.roster_changed.emit()
	return true


## ---- v8.0 Slice 3: Campfire 3-Pick (Repair+Imprint / Mythic ×1.75 / Hero Reborn) ----
func open_campfire(source: String = "manual") -> bool:
	campfire_pending = true
	EventBus.campfire_requested.emit(source)
	return true


func dismiss_campfire() -> void:
	campfire_pending = false


func get_enchantable_imprint_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ordered: Array[Dictionary] = []
	for u in get_deployed_units():
		ordered.append(u)
	for u in get_bench_units():
		ordered.append(u)
	for u in ordered:
		var uid := int(u.get("uid", -1))
		var unit_id := String(u.get("unit_id", ""))
		var uname := String(GameCatalog.UNITS.get(unit_id, {}).get("name", unit_id))
		var myth: Array = u.get("mythic_imprints", []) as Array
		for iv in u.get("imprints", []):
			var iid := String(iv)
			if iid == "" or myth.has(iid):
				continue
			var idef := GameCatalog.get_imprint_def(iid)
			if idef.is_empty():
				continue
			out.append({
				"uid": uid,
				"unit_id": unit_id,
				"unit_name": uname,
				"star": int(u.get("star", 1)),
				"imprint_id": iid,
				"imprint_name": String(idef.get("name", iid)),
				"is_legendary": GameCatalog.is_legendary_imprint(iid),
			})
	return out


func apply_campfire_repair() -> Dictionary:
	if booth_hp < max_booth_hp:
		booth_hp = mini(max_booth_hp, booth_hp + 1)
	else:
		max_booth_hp += 1
		booth_hp = max_booth_hp
	EventBus.hp_changed.emit(booth_hp, max_booth_hp)
	campfire_visits += 1
	campfire_pending = false
	var choices: Array[String] = RunForgeService.roll_imprint_offer(self, 3)
	pending_imprint_choices = choices.duplicate()
	pending_imprint_cost = 0
	if not choices.is_empty() and not roster.is_empty():
		EventBus.imprint_craft_requested.emit(choices.duplicate(), 0)
	var res := {
		"ok": true,
		"booth_hp": booth_hp,
		"max_booth_hp": max_booth_hp,
		"choices": choices,
	}
	AudioManager.play_sfx("merge_chime", 1.08)
	EventBus.campfire_completed.emit("repair", res)
	EventBus.toast_requested.emit("★ 모닥불 수리 완료! 부스 HP %d/%d + 무료 각인 3택 1!" % [booth_hp, max_booth_hp], Color("#34d399"))
	return res


func apply_campfire_mythic_enchant(target_uid: int, imprint_id: String) -> Dictionary:
	var target: Dictionary = get_roster_unit(target_uid)
	if target.is_empty():
		return {"ok": false, "reason": "invalid_target"}
	var owned: Array = target.get("imprints", []) as Array
	if not owned.has(imprint_id):
		return {"ok": false, "reason": "imprint_not_owned"}
	var myth: Array = (target.get("mythic_imprints", []) as Array).duplicate()
	if myth.has(imprint_id):
		return {"ok": false, "reason": "already_mythic"}
	myth.append(imprint_id)
	target["mythic_imprints"] = myth
	campfire_visits += 1
	campfire_pending = false
	var uname := String(GameCatalog.UNITS.get(String(target["unit_id"]), {}).get("name", "영웅"))
	var idef := GameCatalog.get_imprint_def(imprint_id)
	var iname := String(idef.get("name", imprint_id))
	var res := {
		"ok": true,
		"uid": target_uid,
		"imprint_id": imprint_id,
		"mythic_imprints": myth.duplicate(),
	}
	AudioManager.play_sfx("merge_chime", 1.18)
	EventBus.roster_changed.emit()
	EventBus.campfire_completed.emit("mythic", res)
	EventBus.toast_requested.emit("✦ 초월 제련 성공! %s [%s] 효과 ×1.75!" % [uname, iname], Color("#fde047"))
	return res


func apply_campfire_reborn(target_uid: int, trait_id: String) -> Dictionary:
	if reborn_used_this_run:
		return {"ok": false, "reason": "reborn_already_used"}
	var target: Dictionary = get_roster_unit(target_uid)
	if target.is_empty():
		return {"ok": false, "reason": "invalid_target"}
	if String(target.get("reborn_trait", "")) != "":
		return {"ok": false, "reason": "unit_already_reborn"}
	if not GameCatalog.HERO_REBORN_TRAITS.has(trait_id):
		return {"ok": false, "reason": "invalid_trait"}
	var tdef: Dictionary = GameCatalog.HERO_REBORN_TRAITS[trait_id]
	if String(tdef.get("hero_id", "")) != String(target.get("unit_id", "")):
		return {"ok": false, "reason": "hero_mismatch"}
	target["reborn_trait"] = trait_id
	reborn_used_this_run = true
	campfire_visits += 1
	campfire_pending = false
	SaveManager.record_codex_discovery("reborn", trait_id)
	var uname := String(GameCatalog.UNITS.get(String(target["unit_id"]), {}).get("name", "영웅"))
	var tname := String(tdef.get("name", trait_id))
	var res := {
		"ok": true,
		"uid": target_uid,
		"trait_id": trait_id,
	}
	AudioManager.play_sfx("merge_chime", 1.22)
	EventBus.roster_changed.emit()
	EventBus.campfire_completed.emit("reborn", res)
	EventBus.toast_requested.emit("❖ 에이스 Reborn 각성! %s → [%s]!" % [uname, tname], tdef.get("color", Color("#c084fc")))
	return res


func continue_into_endless() -> bool:
	if booth_hp <= 0:
		return false
	endless_mode = true
	wave += 1
	max_waves = maxi(max_waves, wave + 10)
	current_node_type = "normal"
	node_locked_this_wave = false
	grabs_left = get_grabs_per_round()
	reset_pusher_drops_for_wave(wave)
	generate_next_wave_nodes(wave)
	if wave % 5 == 0:
		campfire_pending = true
		queue_pusher_relic_capsule("choice")
	SaveManager.meta["best_endless_wave"] = maxi(int(SaveManager.meta.get("best_endless_wave", 0)), wave)
	EventBus.wave_changed.emit(wave)
	EventBus.roster_changed.emit()
	EventBus.toast_requested.emit("★ 무한 모드(Endless) 돌입! WAVE %d 시작!" % wave, Color("#c084fc"))
	return true
