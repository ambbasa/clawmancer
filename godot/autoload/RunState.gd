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

# v5.3 Elite Encounter Affixes (3 deterministic per-wave modifiers)
const ELITE_AFFIXES := {
	"iron_plating": {"name": "철갑 코팅", "desc": "시작 보호막 +28% · 포이즈 +30%"},
	"overheat_spring": {"name": "과열 태엽", "desc": "공속 +18% · 사망 시 화염 폭발"},
	"regen_oil": {"name": "재생 윤활유", "desc": "4초마다 최대 HP 6% 회복"},
}
var active_elite_affix: String = "" 


func queue_next_run_options(asc_lv: int = -1, daily: bool = false, act_id: int = -1) -> void:
	_queued_next_ascension = asc_lv
	_queued_next_daily = daily
	_queued_next_act = act_id


func start_new_run(custom_seed: int = 0, asc_override: int = -1, daily_mode: bool = false, act_override: int = -1) -> void:
	var use_daily := daily_mode or _queued_next_daily
	var use_asc := asc_override if asc_override >= 0 else _queued_next_ascension
	var use_act := act_override if act_override >= 1 else _queued_next_act
	_queued_next_ascension = -1
	_queued_next_daily = false
	_queued_next_act = -1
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
	max_booth_hp = 2 if ascension_level >= 4 else 3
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
	active_elite_affix = ""
	generate_next_wave_nodes(1)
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
		2: return "A2 압박: 제한시간 -2초 · 적 HP +40% · 공격 +26%"
		3: return "A3 맹공: 적 HP +68% · 공격 +45% · 공속 +12%"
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
	if gold < cost:
		return false
	gold = maxi(0, gold - cost)
	run_gold_spent += cost
	claw_mods[mod_id] = cur_lv + 1
	if mod_id == "precision_laser":
		grabs_left += 1
	EventBus.gold_changed.emit(gold)
	EventBus.mods_changed.emit()
	return true


func add_gold(amount: int) -> void:
	if amount > 0:
		run_gold_earned += amount
	elif amount < 0:
		run_gold_spent += -amount
	gold = maxi(0, gold + amount)
	EventBus.gold_changed.emit(gold)


func export_run_snapshot(current_phase: String = "CLAW") -> Dictionary:
	var ser_roster: Array = []
	for u in roster:
		var gp: Vector2i = u.get("grid_pos", Vector2i(-1, -1))
		var bp: Vector2 = u.get("board_pos", Vector2.ZERO)
		var imps_copy: Array = []
		for imp_v in u.get("imprints", []):
			imps_copy.append(String(imp_v))
		ser_roster.append({
			"uid": int(u.get("uid", 0)),
			"unit_id": String(u.get("unit_id", "")),
			"star": int(u.get("star", 1)),
			"grid_pos": [gp.x, gp.y],
			"has_free_pos": bool(u.get("has_free_pos", false)),
			"board_pos": [bp.x, bp.y],
			"xp": int(u.get("xp", 0)),
			"xp_next": int(u.get("xp_next", XP_TO_STAR2)),
			"branch": String(u.get("branch", "")),
			"pending_branch_choice": bool(u.get("pending_branch_choice", false)),
			"imprints": imps_copy,
			"bonus_hp": int(u.get("bonus_hp", 0)),
			"bonus_atk": int(u.get("bonus_atk", 0)),
			"bonus_aps": float(u.get("bonus_aps", 0.0)),
			"absorb_count": int(u.get("absorb_count", 0)),
			"overfeed_lv": int(u.get("overfeed_lv", 0)),
		})
	var ser_nodes: Array = []
	for n in next_wave_node_options:
		ser_nodes.append({
			"id": String(n.get("id", "normal")),
			"name": String(n.get("name", "")),
			"tag": String(n.get("tag", "")),
			"desc": String(n.get("desc", "")),
		})
	var ser_relics: Array = []
	for r in relics:
		ser_relics.append(String(r))
	var ser_emblems: Array = []
	for e in forge_emblems:
		ser_emblems.append(String(e))
	return {
		"phase": current_phase,
		"seed_value": seed_value,
		"ascension_level": ascension_level,
		"is_daily_run": is_daily_run,
		"current_act": current_act,
		"wave": wave,
		"max_waves": max_waves,
		"gold": gold,
		"run_gold_earned": run_gold_earned,
		"run_gold_spent": run_gold_spent,
		"booth_hp": booth_hp,
		"max_booth_hp": max_booth_hp,
		"grabs_left": grabs_left,
		"max_deploy_slots": max_deploy_slots,
		"next_uid": _next_uid,
		"claw_mods": claw_mods.duplicate(true),
		"roster": ser_roster,
		"pending_orbs": pending_orbs.duplicate(true),
		"summon_fragments": summon_fragments,
		"golden_stone_charges": golden_stone_charges,
		"obtained_golden_stone": obtained_golden_stone,
		"claw_parts_pending": claw_parts_pending,
		"pending_junk_buffs": pending_junk_buffs.duplicate(true),
		"junk_inventory": junk_inventory.duplicate(true),
		"total_junk_collected": total_junk_collected,
		"fever_gauge": fever_gauge,
		"fever_active": fever_active,
		"pusher_manual_drops_left": pusher_manual_drops_left,
		"pusher_manual_drops_max": pusher_manual_drops_max,
		"relics": ser_relics,
		"prism_pity": prism_pity,
		"prism_jackpot_count": prism_jackpot_count,
		"current_node_type": current_node_type,
		"node_locked_this_wave": node_locked_this_wave,
		"next_wave_node_options": ser_nodes,
		"paid_deploy_slots_bought": paid_deploy_slots_bought,
		"vampire_fang_stacks": vampire_fang_stacks,
		"forge_emblems": ser_emblems,
	}


func import_run_snapshot(snap: Dictionary) -> bool:
	if not snap.has("wave") or not snap.has("roster") or typeof(snap.get("roster")) != TYPE_ARRAY:
		return false
	seed_value = int(snap.get("seed_value", 0))
	rng.seed = seed_value
	ascension_level = clampi(int(snap.get("ascension_level", 0)), 0, GameCatalog.MAX_ASCENSION)
	is_daily_run = bool(snap.get("is_daily_run", false))
	current_act = clampi(int(snap.get("current_act", 1)), 1, GameCatalog.MAX_ACTS)
	wave = maxi(1, int(snap.get("wave", 1)))
	max_waves = maxi(1, int(snap.get("max_waves", int(GameCatalog.get_act_config(current_act).get("max_waves", 10)))))
	gold = maxi(0, int(snap.get("gold", 30)))
	run_gold_earned = maxi(0, int(snap.get("run_gold_earned", 0)))
	run_gold_spent = maxi(0, int(snap.get("run_gold_spent", 0)))
	max_booth_hp = maxi(1, int(snap.get("max_booth_hp", 3)))
	booth_hp = clampi(int(snap.get("booth_hp", max_booth_hp)), 1, max_booth_hp)
	grabs_left = maxi(0, int(snap.get("grabs_left", 3)))
	max_deploy_slots = clampi(int(snap.get("max_deploy_slots", 4)), 1, 8)
	_next_uid = maxi(1, int(snap.get("next_uid", 1)))

	claw_mods = {
		"power_grip": 0, "l_hook": 0, "precision_laser": 0,
		"magnet_coil": 0, "chaos_shockwave": 0, "swivel": 0,
	}
	var src_mods: Dictionary = snap.get("claw_mods", {}) if typeof(snap.get("claw_mods")) == TYPE_DICTIONARY else {}
	for mk in claw_mods.keys():
		claw_mods[mk] = maxi(0, int(src_mods.get(mk, 0)))

	roster.clear()
	for ru in snap.get("roster", []):
		if typeof(ru) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = ru
		var gp_raw: Variant = d.get("grid_pos", [-1, -1])
		var gp := Vector2i(int(gp_raw[0]), int(gp_raw[1])) if (gp_raw is Array and (gp_raw as Array).size() >= 2) else Vector2i(-1, -1)
		var bp_raw: Variant = d.get("board_pos", [0.0, 0.0])
		var bp := Vector2(float(bp_raw[0]), float(bp_raw[1])) if (bp_raw is Array and (bp_raw as Array).size() >= 2) else Vector2.ZERO
		var imps: Array[String] = []
		for iv in d.get("imprints", []):
			imps.append(String(iv))
		var uid_val := int(d.get("uid", _next_uid))
		_next_uid = maxi(_next_uid, uid_val + 1)
		roster.append({
			"uid": uid_val,
			"unit_id": String(d.get("unit_id", "")),
			"star": clampi(int(d.get("star", 1)), 1, 3),
			"grid_pos": gp,
			"has_free_pos": bool(d.get("has_free_pos", false)),
			"board_pos": bp,
			"xp": maxi(0, int(d.get("xp", 0))),
			"xp_next": maxi(1, int(d.get("xp_next", XP_TO_STAR2))),
			"branch": String(d.get("branch", "")),
			"pending_branch_choice": bool(d.get("pending_branch_choice", false)),
			"imprints": imps,
			"bonus_hp": int(d.get("bonus_hp", 0)),
			"bonus_atk": int(d.get("bonus_atk", 0)),
			"bonus_aps": float(d.get("bonus_aps", 0.0)),
			"absorb_count": maxi(0, int(d.get("absorb_count", 0))),
			"overfeed_lv": maxi(0, int(d.get("overfeed_lv", 0))),
		})

	pending_orbs = {"fire": 0, "frost": 0, "volt": 0, "heal": 0}
	var src_orbs: Dictionary = snap.get("pending_orbs", {}) if typeof(snap.get("pending_orbs")) == TYPE_DICTIONARY else {}
	for ok in pending_orbs.keys():
		pending_orbs[ok] = maxi(0, int(src_orbs.get(ok, 0)))

	summon_fragments = maxi(0, int(snap.get("summon_fragments", 0)))
	golden_stone_charges = maxi(0, int(snap.get("golden_stone_charges", 0)))
	obtained_golden_stone = bool(snap.get("obtained_golden_stone", false))
	claw_parts_pending = maxi(0, int(snap.get("claw_parts_pending", 0)))

	pending_junk_buffs = {"hp": 0, "shield": 0, "aps": 0}
	var src_jb: Dictionary = snap.get("pending_junk_buffs", {}) if typeof(snap.get("pending_junk_buffs")) == TYPE_DICTIONARY else {}
	for jk in pending_junk_buffs.keys():
		pending_junk_buffs[jk] = maxi(0, int(src_jb.get(jk, 0)))

	junk_inventory = {"rock": 0, "can": 0, "rubberduck": 0}
	var src_ji: Dictionary = snap.get("junk_inventory", {}) if typeof(snap.get("junk_inventory")) == TYPE_DICTIONARY else {}
	for jik in junk_inventory.keys():
		junk_inventory[jik] = maxi(0, int(src_ji.get(jik, 0)))

	total_junk_collected = maxi(0, int(snap.get("total_junk_collected", 0)))
	fever_gauge = clampf(float(snap.get("fever_gauge", 0.0)), 0.0, 1.0)
	fever_active = bool(snap.get("fever_active", false))
	pusher_manual_drops_max = maxi(1, int(snap.get("pusher_manual_drops_max", 5)))
	pusher_manual_drops_left = clampi(int(snap.get("pusher_manual_drops_left", pusher_manual_drops_max)), 0, 15)

	relics.clear()
	for rv in snap.get("relics", []):
		var rid := String(rv)
		if rid != "":
			relics.append(rid)
	prism_pity = maxi(0, int(snap.get("prism_pity", 0)))
	prism_jackpot_count = maxi(0, int(snap.get("prism_jackpot_count", 0)))
	current_node_type = String(snap.get("current_node_type", "normal"))
	node_locked_this_wave = bool(snap.get("node_locked_this_wave", false))
	next_wave_node_options.clear()
	for nv in snap.get("next_wave_node_options", []):
		if typeof(nv) == TYPE_DICTIONARY:
			next_wave_node_options.append((nv as Dictionary).duplicate(true))
	paid_deploy_slots_bought = maxi(0, int(snap.get("paid_deploy_slots_bought", 0)))
	vampire_fang_stacks = maxi(0, int(snap.get("vampire_fang_stacks", 0)))
	forge_emblems.clear()
	for ev in snap.get("forge_emblems", []):
		forge_emblems.append(String(ev))

	run_over_modal_open = false
	blocking_modal_open = false
	EventBus.gold_changed.emit(gold)
	EventBus.hp_changed.emit(booth_hp, max_booth_hp)
	EventBus.wave_changed.emit(wave)
	EventBus.mods_changed.emit()
	EventBus.roster_changed.emit()
	EventBus.pending_orbs_changed.emit()
	EventBus.pusher_items_changed.emit()
	EventBus.pusher_drops_changed.emit(pusher_manual_drops_left, pusher_manual_drops_max)
	return true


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
	var key := String(def["buff_key"])
	var val := int(def["buff_val"])
	if pending_junk_buffs.has(key):
		pending_junk_buffs[key] = int(pending_junk_buffs[key]) + val
	if junk_inventory.has(junk_id):
		junk_inventory[junk_id] = int(junk_inventory[junk_id]) + 1
	total_junk_collected += 1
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
	var k_imps: Array = keeper.get("imprints", [])
	for imp_v in donor.get("imprints", []):
		var imp := String(imp_v)
		if imp != "" and not k_imps.has(imp) and k_imps.size() < MAX_IMPRINTS_PER_UNIT:
			k_imps.append(imp)
	keeper["imprints"] = k_imps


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
			keeper["xp_next"] = XP_TO_STAR3 if int(keeper["star"]) == 2 else XP_PER_OVERFEED
			if int(keeper["star"]) == 2:
				_queue_branch_evolution_if_needed(keeper)
			if int(keeper["star"]) >= 3:
				SaveManager.unlock_achievement("ach_three_star")
			var removed := 0
			for i in range(roster.size() - 1, -1, -1):
				if roster[i]["uid"] != keeper["uid"] and roster[i]["unit_id"] == unit_id and int(roster[i]["star"]) == star_lv:
					_inherit_imprints(keeper, roster[i])
					keeper["bonus_hp"] = int(keeper.get("bonus_hp", 0)) + int(roster[i].get("bonus_hp", 0))
					keeper["bonus_atk"] = int(keeper.get("bonus_atk", 0)) + int(roster[i].get("bonus_atk", 0))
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
	return counts


func resolve_wave(victory: bool) -> void:
	if victory:
		var is_tut_w1 := TutorialManager.tutorial_wave_rules() and wave == 1
		var interest := 0 if is_tut_w1 else get_gold_interest()
		last_interest_gold = interest
		var ledger_bonus := 3 if has_relic("golden_ledger") else 0
		var node_gold := 8 if current_node_type == "elite" else (6 if current_node_type == "normal" else (-6 if current_node_type == "workshop" else 0))
		var asc_pen := -3 if ascension_level >= 3 else 0
		var base_wave_gold := 10 + mini(wave, 10) * 2 + maxi(0, wave - 10)
		var clear_gold := maxi(4, base_wave_gold + interest + ledger_bonus + node_gold + asc_pen)
		add_gold(clear_gold)
		if interest > 0:
			EventBus.toast_requested.emit("★ 웨이브 승리! +%dG (이자 +%dG 포함)" % [clear_gold, interest], Color("#fde047"))
		if has_relic("vampire_fang"):
			vampire_fang_stacks += 1
		if has_relic("glutton_spoon"):
			var jk_keys := ["rock", "can", "rubberduck"]
			var rj: String = jk_keys[rng.randi() % jk_keys.size()]
			junk_inventory[rj] = int(junk_inventory.get(rj, 0)) + 1
			total_junk_collected += 1
		if wave >= max_waves:
			EventBus.run_over.emit(true)
			return
		var cleared_wave := wave
		var cleared_node := current_node_type
		reset_pusher_drops_for_wave(wave)
		wave += 1
		var act_max_slots := get_max_deploy_slots()
		max_deploy_slots = mini(act_max_slots, mini(6, 3 + wave) + paid_deploy_slots_bought)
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
		reset_pusher_drops_for_wave(wave)
		add_gold(10)
		grabs_left = get_grabs_per_round()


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
	return GameCatalog.get_max_deploy_slots_for_act(current_act)


func get_next_deploy_slot_cost() -> int:
	if max_deploy_slots >= get_max_deploy_slots():
		return -1
	var idx := clampi(paid_deploy_slots_bought, 0, GameCatalog.DEPLOY_SLOT_COSTS.size() - 1)
	return int(GameCatalog.DEPLOY_SLOT_COSTS[idx])


func buy_deploy_slot() -> bool:
	var cap := get_max_deploy_slots()
	var cost := get_next_deploy_slot_cost()
	if cost < 0 or gold < cost:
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
	var base_c := GameCatalog.CLAW_REROLL_COST
	return maxi(2, base_c - (2 if has_relic("magnetic_chute") else 0))


func reroll_claw_capsules() -> bool:
	var cost := get_claw_reroll_cost()
	if gold < cost:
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
	if gold < cost:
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
	if target_uid >= 0:
		var exact := get_roster_unit(target_uid)
		if not exact.is_empty():
			return exact
	var best: Dictionary = {}
	var best_score := -1
	for u in get_deployed_units():
		var sc := int(u.get("star", 1)) * 100 + int(u.get("xp", 0))
		if int(u.get("star", 1)) >= 3:
			sc -= 250
		if sc > best_score:
			best_score = sc
			best = u
	if best.is_empty() and not roster.is_empty():
		best = roster[0]
	return best


func buy_forge_amp(target_uid: int = -1) -> Dictionary:
	var cost := GameCatalog.FORGE_AMP_COST
	if gold < cost:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return {"ok": false}
	var target := _pick_forge_target(target_uid)
	if target.is_empty():
		return {"ok": false}
	add_gold(-cost)
	var xp_gain := 2
	if has_relic("glutton_spoon"):
		xp_gain = int(roundf(float(xp_gain) * 1.5))
	target["xp"] = int(target.get("xp", 0)) + xp_gain
	target["bonus_hp"] = int(target.get("bonus_hp", 0)) + 20
	target["bonus_atk"] = int(target.get("bonus_atk", 0)) + 4
	var promoted := _promote_if_xp_ready(target)
	var uname := String(GameCatalog.UNITS.get(String(target["unit_id"]), {}).get("name", "영웅"))
	AudioManager.play_sfx("merge_chime" if promoted else "coin_clink", 1.15)
	EventBus.toast_requested.emit("★ 특훈 앰플! %s +%d강 · ATK+4 · HP+20" % [uname, xp_gain], Color("#4ade80"))
	EventBus.roster_changed.emit()
	return {"ok": true, "uid": int(target["uid"]), "promoted": promoted, "star": int(target["star"])}


func buy_forge_imprint(target_uid: int = -1) -> Dictionary:
	var cost := GameCatalog.FORGE_IMPRINT_COST
	if gold < cost:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return {"ok": false}
	var target := _pick_forge_target(target_uid)
	if target.is_empty():
		return {"ok": false}
	var owned: Array = target.get("imprints", [])
	var pool: Array[String] = []
	for iid in GameCatalog.get_imprint_ids():
		if not owned.has(iid):
			pool.append(iid)
	if pool.is_empty():
		EventBus.toast_requested.emit("이미 모든 각인을 보유했습니다", Color("#f87171"))
		return {"ok": false}
	add_gold(-cost)
	var chosen := pool[rng.randi() % pool.size()]
	owned.append(chosen)
	target["imprints"] = owned
	var uname := String(GameCatalog.UNITS.get(String(target["unit_id"]), {}).get("name", "영웅"))
	var iname := String(GameCatalog.IMPRINTS.get(chosen, {}).get("name", chosen))
	AudioManager.play_sfx("merge_chime", 1.12)
	EventBus.toast_requested.emit("★ 각인 재련! %s ← [%s]" % [uname, iname], Color("#c084fc"))
	EventBus.roster_changed.emit()
	return {"ok": true, "uid": int(target["uid"]), "imprint": chosen}


func buy_forge_emblem(trait_id: String = "") -> Dictionary:
	var cost := GameCatalog.FORGE_EMBLEM_COST
	if forge_emblems.size() >= 1:
		EventBus.toast_requested.emit("시너지 엠블럼은 런당 1회만 구매 가능합니다", Color("#f87171"))
		return {"ok": false}
	if gold < cost:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return {"ok": false}
	var chosen := trait_id
	if chosen == "" or not GameCatalog.SYNERGIES.has(chosen):
		var syn := compute_active_synergies()
		var best_sc := -1
		chosen = "fire"
		for tk in ["clockwork", "jackpot", "fire", "volt", "iron", "frost"]:
			var v := int(syn.get(tk, 0))
			var sc := 0
			if tk in ["clockwork", "jackpot"] and v == 1:
				sc = 100
			elif v == 3:
				sc = 90
			elif v == 1:
				sc = 60
			else:
				sc = v * 10
			if sc > best_sc:
				best_sc = sc
				chosen = tk
	add_gold(-cost)
	forge_emblems.append(chosen)
	var sname := String(GameCatalog.SYNERGIES.get(chosen, {}).get("name", chosen))
	var new_syn := compute_active_synergies()
	for sv in new_syn.values():
		if int(sv) >= 4:
			SaveManager.unlock_achievement("ach_synergy4")
	AudioManager.play_sfx("fever_fanfare", 1.12)
	EventBus.toast_requested.emit("★ 시너지 엠블럼 획득! [%s +1]" % sname, Color("#fde047"))
	EventBus.roster_changed.emit()
	return {"ok": true, "trait": chosen}


## ---- GDD v2.0 Slice 2: 12 Core Relics ----
func has_relic(relic_id: String) -> bool:
	return relic_id in relics


func grant_relic(relic_id: String) -> bool:
	if not GameCatalog.RELICS.has(relic_id) or has_relic(relic_id):
		return false
	relics.append(relic_id)
	match relic_id:
		"aegis_plate":
			max_booth_hp += 1
			booth_hp = mini(max_booth_hp, booth_hp + 1)
			EventBus.hp_changed.emit(booth_hp, max_booth_hp)
		"heavy_pusher":
			pusher_manual_drops_max += 2
			pusher_manual_drops_left += 2
			EventBus.pusher_drops_changed.emit(pusher_manual_drops_left, pusher_manual_drops_max)
		"magnetic_chute":
			grabs_left += 1
	AudioManager.play_sfx("jackpot", 1.18)
	var rdef: Dictionary = GameCatalog.RELICS[relic_id]
	EventBus.relic_acquired.emit(relic_id)
	EventBus.roster_changed.emit()
	EventBus.toast_requested.emit("★ 유물 획득: [%s] — %s" % [String(rdef["name"]), String(rdef["desc"])], rdef.get("color", Color("#fde047")))
	return true


func roll_relic_choices(count: int = 3) -> Array[String]:
	var pool: Array[String] = []
	for rid in GameCatalog.get_relic_ids():
		if not has_relic(rid):
			pool.append(rid)
	var out: Array[String] = []
	while out.size() < count and pool.size() > 0:
		var idx := rng.randi() % pool.size()
		out.append(pool[idx])
		pool.remove_at(idx)
	return out


func request_relic_pick(_source: String = "reward") -> Array[String]:
	var choices := roll_relic_choices(3)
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
	if current_node_type != "elite":
		active_elite_affix = ""
		return ""
	var tw := wave if w < 0 else w
	var keys := ["iron_plating", "overheat_spring", "regen_oil"]
	var sub_rng := RandomNumberGenerator.new()
	sub_rng.seed = get_wave_subseed("elite_affix", tw)
	active_elite_affix = keys[sub_rng.randi() % keys.size()]
	return active_elite_affix


## ---- v5.2 Golden Toymaker Anvil (25G Relic / 35G Graft / 60G Master Crown) ----
func buy_anvil_relic(auto_pick: bool = false) -> Dictionary:
	if gold < ANVIL_RELIC_COST:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % ANVIL_RELIC_COST, Color("#f87171"))
		return {"ok": false}
	add_gold(-ANVIL_RELIC_COST)
	anvil_relic_forges += 1
	var unowned: Array[String] = []
	for rid in GameCatalog.RELICS.keys():
		if not has_relic(String(rid)):
			unowned.append(String(rid))
	if not unowned.is_empty():
		if auto_pick:
			var rid := grant_random_relic("golden_anvil")
			return {"ok": true, "mode": "relic", "relic_id": rid}
		request_relic_pick("golden_anvil")
		AudioManager.play_sfx("merge_chime", 1.12)
		EventBus.toast_requested.emit("★ 황금 모루 유물 단조! 유물 3지선다 개방!", Color("#ffd859"))
		return {"ok": true, "mode": "relic_pick"}
	for u in roster:
		if bool(u.get("deployed", false)):
			u["bonus_atk"] = int(u.get("bonus_atk", 0)) + 5
			u["bonus_hp"] = int(u.get("bonus_hp", 0)) + 25
	AudioManager.play_sfx("merge_chime", 1.18)
	EventBus.toast_requested.emit("★ 황금 모루 축복! 배치 영웅 전원 ATK+5 · HP+25", Color("#ffd859"))
	EventBus.roster_changed.emit()
	return {"ok": true, "mode": "blessing"}


func buy_anvil_graft(target_uid: int = -1) -> Dictionary:
	if gold < ANVIL_GRAFT_COST:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % ANVIL_GRAFT_COST, Color("#f87171"))
		return {"ok": false}
	var target := _pick_forge_target(target_uid)
	if target.is_empty():
		return {"ok": false}
	add_gold(-ANVIL_GRAFT_COST)
	var owned: Array = target.get("imprints", [])
	var pool: Array[String] = []
	for iid in GameCatalog.get_imprint_ids():
		if not owned.has(iid):
			pool.append(iid)
	var chosen := ""
	if not pool.is_empty():
		chosen = pool[rng.randi() % pool.size()]
		owned.append(chosen)
		target["imprints"] = owned
	target["bonus_atk"] = int(target.get("bonus_atk", 0)) + 6
	target["bonus_hp"] = int(target.get("bonus_hp", 0)) + 30
	var uname := String(GameCatalog.UNITS.get(String(target["unit_id"]), {}).get("name", "영웅"))
	AudioManager.play_sfx("merge_chime", 1.16)
	if chosen != "":
		var iname := String(GameCatalog.IMPRINTS.get(chosen, {}).get("name", chosen))
		EventBus.toast_requested.emit("★ 황금 모루 각인 이식! %s <- [%s] · ATK+6 · HP+30" % [uname, iname], Color("#c084fc"))
	else:
		EventBus.toast_requested.emit("★ 황금 모루 정밀 단조! %s ATK+6 · HP+30" % uname, Color("#c084fc"))
	EventBus.roster_changed.emit()
	return {"ok": true, "uid": int(target["uid"]), "imprint": chosen}


func buy_anvil_crown(target_uid: int = -1) -> Dictionary:
	if anvil_crown_used:
		EventBus.toast_requested.emit("마스터 크라운은 런당 1회만 사용 가능합니다", Color("#f87171"))
		return {"ok": false}
	if gold < ANVIL_CROWN_COST:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % ANVIL_CROWN_COST, Color("#f87171"))
		return {"ok": false}
	var target := _pick_forge_target(target_uid)
	if target.is_empty():
		return {"ok": false}
	add_gold(-ANVIL_CROWN_COST)
	anvil_crown_used = true
	var cur_star := int(target.get("star", 1))
	var uname := String(GameCatalog.UNITS.get(String(target["unit_id"]), {}).get("name", "영웅"))
	var promoted := false
	if cur_star < 3:
		target["star"] = cur_star + 1
		promoted = true
		if cur_star + 1 == 2 and String(target.get("branch", "")) == "":
			target["pending_branch_choice"] = true
		target["bonus_atk"] = int(target.get("bonus_atk", 0)) + 4
		target["bonus_hp"] = int(target.get("bonus_hp", 0)) + 25
		EventBus.toast_requested.emit("★ 마스터 크라운! %s 즉시 %d★ 승급!" % [uname, cur_star + 1], Color("#ffd859"))
	else:
		target["bonus_atk"] = int(target.get("bonus_atk", 0)) + 12
		target["bonus_hp"] = int(target.get("bonus_hp", 0)) + 65
		EventBus.toast_requested.emit("★ 마스터 크라운 초월! %s ATK+12 · HP+65!" % uname, Color("#ffd859"))
	AudioManager.play_sfx("jackpot", 1.10)
	EventBus.roster_changed.emit()
	return {"ok": true, "uid": int(target["uid"]), "promoted": promoted, "star": int(target["star"])}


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
			if booth_hp < max_booth_hp:
				booth_hp = mini(max_booth_hp, booth_hp + 1)
				EventBus.hp_changed.emit(booth_hp, max_booth_hp)
			var jk_keys := ["rock", "can", "rubberduck"]
			for _i in range(2):
				var rj: String = jk_keys[rng.randi() % jk_keys.size()]
				junk_inventory[rj] = int(junk_inventory.get(rj, 0)) + 1
				total_junk_collected += 1
			EventBus.toast_requested.emit("공방 정비소 선택! 부스 HP 회복 + 랜덤 소품 2개 지급", Color("#34d399"))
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
