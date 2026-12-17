extends Node

## Authoritative run state (gold, wave, HP, 11 claw mods, roster with 6-slot bench auto-merge priority + gold refund, pusher & junk battle buffs).

const MAX_BENCH_SLOTS := 6

var seed_value: int = 0
var rng := RandomNumberGenerator.new()
var ascension_level: int = 0
var is_daily_run: bool = false
var _queued_next_ascension: int = -1
var _queued_next_daily: bool = false

var wave: int = 1
var max_waves: int = 5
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

# Owned units: Array of {uid: int, unit_id: String, star: int (1..3), grid_pos: Vector2i (-1,-1 = bench)}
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
# Passive battle buffs earned from junk props (rock=hp, can=shield, rubberduck=aps)
var pending_junk_buffs: Dictionary = {"hp": 0, "shield": 0, "aps": 0}
var fever_gauge: float = 0.0
var fever_active: bool = false
var run_over_modal_open: bool = false
var pusher_manual_drops_left: int = 5
var pusher_manual_drops_max: int = 5


func queue_next_run_options(asc_lv: int = -1, daily: bool = false) -> void:
	_queued_next_ascension = asc_lv
	_queued_next_daily = daily


func start_new_run(custom_seed: int = 0, asc_override: int = -1, daily_mode: bool = false) -> void:
	var use_daily := daily_mode or _queued_next_daily
	var use_asc := asc_override if asc_override >= 0 else _queued_next_ascension
	_queued_next_ascension = -1
	_queued_next_daily = false
	is_daily_run = use_daily
	if use_daily:
		seed_value = SaveManager.get_daily_seed()
	else:
		seed_value = custom_seed if custom_seed != 0 else int(Time.get_unix_time_from_system()) % 1000000
	rng.seed = seed_value
	var max_u := clampi(int(SaveManager.meta.get("max_ascension_unlocked", 0)), 0, 3)
	if use_asc >= 0:
		ascension_level = clampi(use_asc, 0, 3)
	else:
		ascension_level = clampi(int(SaveManager.meta.get("selected_ascension", 0)), 0, max_u)
	wave = 1
	max_booth_hp = 2 if ascension_level >= 3 else 3
	gold = 34 if (bool(SaveManager.meta.get("ach_first_clear", false)) and not TutorialManager.wants_tutorial_run()) else 30
	booth_hp = max_booth_hp
	max_deploy_slots = 4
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
	fever_gauge = 0.0
	fever_active = false
	run_over_modal_open = false
	grabs_left = get_grabs_per_round()
	reset_pusher_drops_for_wave(1)
	if not TutorialManager.wants_tutorial_run():
		add_unit("hero_warrior", Vector2i(2, 1))
	TutorialManager.begin_run()
	EventBus.gold_changed.emit(gold)
	EventBus.hp_changed.emit(booth_hp, max_booth_hp)
	EventBus.wave_changed.emit(wave)
	EventBus.mods_changed.emit()
	EventBus.roster_changed.emit()


## Mid-Boss (Wave 3) and Final Boss (Wave 5) both follow Boss Wave rules.
func is_boss_wave() -> bool:
	return wave in [3, 5] or wave >= max_waves


func get_grabs_per_round() -> int:
	var base_grabs := 2 if is_boss_wave() else 3
	return base_grabs + int(claw_mods.get("precision_laser", 0))


func get_turn_time_limit() -> float:
	var base_t := 12.0 if is_boss_wave() else 18.0
	return maxf(8.0, base_t - (2.0 if ascension_level >= 2 else 0.0))


func get_ascension_enemy_hp_mult() -> float:
	return 1.12 if ascension_level >= 1 else 1.0


func get_ascension_boss_atk_mult() -> float:
	return 1.10 if ascension_level >= 2 else 1.0


func get_wave_subseed(purpose: String, w: int = -1) -> int:
	var tw := wave if w < 0 else w
	var h: int = (seed_value ^ (tw * 73856093)) & 0x7FFFFFFF
	for i in range(purpose.length()):
		h = ((h * 33) ^ purpose.unicode_at(i)) & 0x7FFFFFFF
	return h


func get_pusher_drops_for_wave(w: int = -1) -> int:
	var target_w := wave if w < 0 else w
	return 7 if (target_w == 3 or target_w >= max_waves) else 5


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
	pusher_manual_drops_left += amount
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
	var cost: int = int(def["cost"]) + cur_lv * 10
	if gold < cost:
		return false
	gold -= cost
	claw_mods[mod_id] = cur_lv + 1
	if mod_id == "precision_laser":
		grabs_left += 1
	EventBus.gold_changed.emit(gold)
	EventBus.mods_changed.emit()
	return true


func add_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)
	EventBus.gold_changed.emit(gold)


func add_orb_buff(orb_type: String) -> void:
	if not pending_orbs.has(orb_type):
		return
	var max_st: int = int(PusherItemsBalance.GEM_RULES["max_stack_per_type"])
	if int(pending_orbs[orb_type]) >= max_st:
		add_gold(int(PusherItemsBalance.GEM_RULES["overflow_gold_per_gem"]))
	else:
		pending_orbs[orb_type] = int(pending_orbs[orb_type]) + 1
	EventBus.pending_orbs_changed.emit()
	fever_gauge = minf(1.0, fever_gauge + 0.25)
	if fever_gauge >= 1.0 and not fever_active:
		fever_active = true
		EventBus.pusher_fever_changed.emit(true, 1.0)
	else:
		EventBus.pusher_fever_changed.emit(fever_active, fever_gauge)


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
	EventBus.claw_part_pick_requested.emit()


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
	var key := String(def["buff_key"])
	var val := int(def["buff_val"])
	if pending_junk_buffs.has(key):
		pending_junk_buffs[key] = int(pending_junk_buffs[key]) + val
	EventBus.roster_changed.emit()


func consume_pending_junk_buffs() -> Dictionary:
	var copy := pending_junk_buffs.duplicate()
	pending_junk_buffs = {"hp": 0, "shield": 0, "aps": 0}
	return copy


func get_bench_units() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u in roster:
		if (u["grid_pos"] as Vector2i).x < 0:
			out.append(u)
	return out


func _get_refund_gold(unit_id: String) -> int:
	var rarity := String(GameCatalog.UNITS.get(unit_id, {}).get("rarity", "common"))
	match rarity:
		"epic": return 14
		"rare": return 10
		_: return 6


## Phase 6-2: Bench 6-slot cap with auto-merge priority; refunds rarity-scaled gold if full & unmergeable.
func add_unit(unit_id: String, preferred_pos: Vector2i = Vector2i(-1, -1)) -> bool:
	last_unit_refunded = false
	last_refund_gold = 0

	var deploy_pos := preferred_pos
	if deploy_pos == Vector2i(-1, -1) and get_deployed_units().size() < max_deploy_slots:
		deploy_pos = _find_open_grid_slot()

	var bench_full := (deploy_pos == Vector2i(-1, -1) and get_bench_units().size() >= MAX_BENCH_SLOTS)
	var new_uid := _next_uid
	_next_uid += 1
	roster.append({
		"uid": new_uid,
		"unit_id": unit_id,
		"star": 1,
		"grid_pos": deploy_pos,
		"has_free_pos": false,
		"board_pos": Vector2.ZERO,
	})

	# Priority 1: Always attempt auto-merge first (even when bench is at 6/6)
	var merged := _try_auto_merge(unit_id)
	if merged:
		AudioManager.play_sfx("merge_chime", 1.05)
		EventBus.unit_acquired.emit(unit_id, true)
		EventBus.roster_changed.emit()
		return true

	# Priority 2: If bench exceeded 6 slots and could not merge, refund gold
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


func _try_auto_merge(unit_id: String) -> bool:
	var did_merge := false
	for star_lv in [1, 2]:
		var matches: Array[Dictionary] = []
		for u in roster:
			if u["unit_id"] == unit_id and int(u["star"]) == star_lv:
				matches.append(u)
		if matches.size() >= 3:
			var keeper: Dictionary = matches[0]
			for u in matches:
				if u["grid_pos"] != Vector2i(-1, -1):
					keeper = u
					break
			keeper["star"] = star_lv + 1
			if int(keeper["star"]) >= 3:
				SaveManager.unlock_achievement("ach_three_star")
			var removed := 0
			for i in range(roster.size() - 1, -1, -1):
				if roster[i]["uid"] != keeper["uid"] and roster[i]["unit_id"] == unit_id and int(roster[i]["star"]) == star_lv:
					roster.remove_at(i)
					removed += 1
					if removed >= 2:
						break
			did_merge = true
	return did_merge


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


func compute_active_synergies() -> Dictionary:
	var counts := {"iron": 0, "fire": 0, "frost": 0, "volt": 0}
	var seen_types := {}
	for u in get_deployed_units():
		var uid_key: String = u["unit_id"]
		if seen_types.has(uid_key):
			continue
		seen_types[uid_key] = true
		var def: Dictionary = GameCatalog.UNITS.get(uid_key, {})
		for syn in def.get("synergies", []):
			if counts.has(syn):
				counts[syn] = int(counts[syn]) + 1
	return counts


func resolve_wave(victory: bool) -> void:
	if victory:
		add_gold(15 + wave * 4)
		if wave >= max_waves:
			EventBus.run_over.emit(true)
			return
		reset_pusher_drops_for_wave(wave)
		wave += 1
		max_deploy_slots = mini(6, 3 + wave)
		grabs_left = get_grabs_per_round()
		EventBus.wave_changed.emit(wave)
	else:
		if not (TutorialManager.tutorial_wave_rules() and wave == 1):
			booth_hp = maxi(0, booth_hp - 1)
			EventBus.hp_changed.emit(booth_hp, max_booth_hp)
		if booth_hp <= 0:
			EventBus.run_over.emit(false)
			return
		reset_pusher_drops_for_wave(wave)
		add_gold(10)
		grabs_left = get_grabs_per_round()
