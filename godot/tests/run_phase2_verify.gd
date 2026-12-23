extends SceneTree

## Phase 2 Verification Harness:
## 1. Pure Core Mode flag audit (all 7 disabled flags remain false; only mod_shop flipped to true)
## 2. Total max mod cost check (452G)
## 3. Bug #4 deferred claw_part modal check with mod_shop=true
## 4. Act 1 (10W) Economy & Mod-Shop Tempo Audit (n=40/archetype) using Jolt CLAW_GRAB_TABLE
## 5. Act 4 (30W) Skilled Clear Rate (n=16)

const FIXED_DT := 0.05
const BASE_SEED := 20261222

var _battle: Node
var _sim_rng := RandomNumberGenerator.new()
var _last_snap: Dictionary = {}


func _wilson(k: int, n: int) -> Array[float]:
	if n <= 0:
		return [0.0, 0.0]
	var z := 1.95996398454
	var p := float(k) / float(n)
	var denom := 1.0 + (z * z) / float(n)
	var center := (p + (z * z) / (2.0 * float(n))) / denom
	var half := (z / denom) * sqrt((p * (1.0 - p) / float(n)) + (z * z) / (4.0 * float(n) * float(n)))
	return [maxf(0.0, center - half) * 100.0, minf(1.0, center + half) * 100.0]


func _initialize() -> void:
	await process_frame
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true
	sm.meta["max_act_unlocked"] = 4

	print("==========================================================================")
	print("PHASE 2 VERIFICATION: PURE CORE + DEFERRED MODAL + ECONOMY + ACT 1/4 SIM")
	print("==========================================================================")

	# 1. Pure Core Mode audit
	var enabled_feats: Array[String] = []
	var disabled_feats: Array[String] = []
	for k in GameCatalog.CORE_FEATURES.keys():
		if bool(GameCatalog.CORE_FEATURES[k]):
			enabled_feats.append(String(k))
		else:
			disabled_feats.append(String(k))
	var must_stay_off := ["elite_affixes", "imprints", "board_tiles", "prep_telegraphs", "forge_anvil", "run_map", "smash_orbs"]
	var pure_core_ok := bool(GameCatalog.CORE_FEATURES.get("mod_shop", false))
	for f in must_stay_off:
		if bool(GameCatalog.CORE_FEATURES.get(f, true)):
			pure_core_ok = false
	print("[1] CORE_FEATURES enabled=%s disabled=%s PASS=%s" % [str(enabled_feats), str(disabled_feats), str(pure_core_ok)])

	# 2. Total max mod cost check
	var max_mod_cost := 0
	for mid in GameCatalog.CLAW_MODS.keys():
		var mdef: Dictionary = GameCatalog.CLAW_MODS[mid]
		for lv in range(int(mdef["max_lv"])):
			max_mod_cost += GameCatalog.get_mod_upgrade_cost(mid, lv)
	print("[2] CLAW_MODS total_max_cost=%dG" % max_mod_cost)

	# 3. Bug #4 deferred claw_part modal check with mod_shop=true
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(77777, 0, false, 1)
	rs.bank_claw_part()
	var banked_ok: bool = (rs.claw_parts_pending == 1)
	var hud_script := load("res://scripts/ui/HUD.gd")
	var hud: Node = hud_script.new()
	root.add_child(hud)
	await process_frame
	hud.check_deferred_claw_part_modal()
	await process_frame
	var modal_open := false
	if hud.get("_active_modal_kind") != null and String(hud.get("_active_modal_kind")) == "claw_part":
		modal_open = true
	if not modal_open and hud.get("_modal_open") != null and bool(hud.get("_modal_open")):
		modal_open = true
	if not modal_open and hud.get("_claw_part_modal") != null:
		var m = hud.get("_claw_part_modal")
		if m != null and m.visible:
			modal_open = true
	if not modal_open and hud.get("_modal_overlay") != null:
		var ov = hud.get("_modal_overlay")
		if ov != null and ov.visible:
			modal_open = true
	print("[3] BUG4_DEFERRED_MODAL (mod_shop=true) banked=%s pending=%d modal_open=%s PASS=%s" % [
		str(banked_ok), rs.claw_parts_pending, str(modal_open), str(banked_ok and modal_open)
	])
	hud.queue_free()
	await process_frame

	# 4. Battle & Economy Simulations
	_battle = load("res://scripts/stages/BattleStage.gd").new()
	_battle.name = "SimBattleP2"
	root.add_child(_battle)
	await process_frame
	_battle.set_stage_active(true)
	var am := root.get_node("/root/AudioManager")
	am.muted = true

	var eb := root.get_node("/root/EventBus")
	eb.battle_finished.connect(_on_battle_finished)

	for u in GameCatalog.UNITS.values():
		_battle._model_cache[String(u["battle_glb"])] = null
	for e in GameCatalog.ENEMIES.values():
		_battle._model_cache[String(e["battle_glb"])] = null
	_battle._combat_vfx.clear()
	_battle._combat_vfx.bind_root(null)
	_battle._boss_ctrl._vfx_root = null
	_battle._vfx_root.queue_free()
	await process_frame
	_battle._vfx_root = null

	print("\n[4] ACT 1 (10W) ECONOMY & CLEAR RATE AUDIT (n=40/archetype, Jolt CLAW_GRAB_TABLE)")
	for arch in ["casual", "average", "skilled"]:
		await _run_act_audit(1, arch, 40)

	print("\n[5] ACT 4 (30W) SKILLED CLEAR RATE (n=16, Jolt CLAW_GRAB_TABLE)")
	await _run_act_audit(4, "skilled", 16)

	_cleanup()
	_battle.queue_free()
	await process_frame
	quit(0)


func _on_battle_finished(victory: bool, _dmg: int) -> void:
	_last_snap = {
		"victory": victory,
		"timed_out": _battle._battle_timer >= _battle.BATTLE_TIMEOUT_S,
		"duration": _battle._battle_timer,
	}


func _cleanup() -> void:
	for c in _battle._units_root.get_children():
		c.free()
	_battle._actors.clear()


func _pick_claw_hero(wave: int, rng: RandomNumberGenerator) -> String:
	var w: Dictionary = GameCatalog.get_wave_capsule_rarity_weights(wave)
	var r := rng.randf()
	var pool: Array[String]
	if r < float(w["common"]):
		pool = GameCatalog.get_heroes_by_rarities(["common"])
	elif r < float(w["common"]) + float(w["rare"]):
		pool = GameCatalog.get_heroes_by_rarities(["rare"])
	else:
		pool = GameCatalog.get_heroes_by_rarities(["epic"])
	if pool.is_empty():
		pool = GameCatalog.get_hero_ids()
	return pool[rng.randi() % pool.size()]


func _simulate_between_waves(rs: Node, arch: String, cur_w: int, rng: RandomNumberGenerator, econ: Dictionary) -> void:
	# 0. Mod shop purchases
	if GameCatalog.feature_enabled("mod_shop") and arch != "casual":
		var m_order: Array[String] = ["power_grip", "precision_laser", "swivel", "l_hook", "magnet_coil", "chaos_shockwave"]
		var m_reserve := 18 if arch == "average" else 12
		for mid in m_order:
			var cur_lv: int = rs.get_mod_level(mid)
			var mdef: Dictionary = GameCatalog.CLAW_MODS[mid]
			if cur_lv >= int(mdef["max_lv"]):
				continue
			if arch == "average" and cur_lv >= 2:
				continue
			var mcost: int = GameCatalog.get_mod_upgrade_cost(mid, cur_lv)
			if rs.gold >= mcost + m_reserve:
				if rs.buy_mod(mid):
					econ["mod_gold"] = int(econ["mod_gold"]) + mcost
					econ["mod_buys"] = int(econ["mod_buys"]) + 1
					if cur_lv == 0:
						econ["lv1_mods"] = int(econ["lv1_mods"]) + 1
				break

	# 1. Claw grabs using Jolt 3D measured CLAW_GRAB_TABLE
	var total_mlv := 0
	for mk in rs.claw_mods.keys():
		total_mlv += int(rs.claw_mods[mk])
	var m_tier := GameCatalog.get_mod_tier_from_total_levels(total_mlv)
	var act_id: int = int(rs.current_act)
	var grabs: int = rs.get_grabs_per_round()
	for _g in range(grabs):
		var ctype := GameCatalog.sample_claw_capsule_type(act_id, rng)
		var r_sk := rng.randf()
		var skill := "good"
		if arch == "casual":
			skill = "auto" if r_sk < 0.65 else ("good" if r_sk < 0.95 else "perfect")
		elif arch == "average":
			skill = "auto" if r_sk < 0.15 else ("good" if r_sk < 0.80 else "perfect")
		else:
			skill = "good" if r_sk < 0.35 else "perfect"
		var grab_rate := GameCatalog.get_measured_claw_grab_prob(act_id, m_tier, skill, ctype)
		if rng.randf() < grab_rate:
			var hid := _pick_claw_hero(cur_w, rng)
			rs.add_unit(hid)
			econ["units_grabbed"] = int(econ["units_grabbed"]) + 1
		else:
			var jks := ["rock", "can", "rubberduck"]
			var jk: String = jks[rng.randi() % jks.size()]
			rs.junk_inventory[jk] = int(rs.junk_inventory.get(jk, 0)) + 1

	# 2. Pusher coins & orbs
	var orb_n := 1 if arch == "casual" else (2 if arch == "average" else 3)
	var orb_types := ["fire", "frost", "volt", "heal"]
	for _o in range(orb_n):
		var ot: String = orb_types[rng.randi() % orb_types.size()]
		rs.pending_orbs[ot] = int(rs.pending_orbs.get(ot, 0)) + 1
	var pusher_gold := 5 if arch == "casual" else (8 if arch == "average" else 11)
	rs.add_gold(pusher_gold)

	# 3. Deploy slots
	if arch != "casual":
		while rs.get_next_deploy_slot_cost() > 0 and rs.gold >= rs.get_next_deploy_slot_cost() + 10:
			rs.buy_deploy_slot()

	# 4. Absorb bench + feed junk + branch
	var deployed: Array[Dictionary] = rs.get_deployed_units()
	var bench: Array[Dictionary] = rs.get_bench_units()
	if not deployed.is_empty():
		deployed.sort_custom(func(a, b): return int(a["star"]) * 100 + int(a["xp"]) > int(b["star"]) * 100 + int(b["xp"]))
		var carry: Dictionary = deployed[0]
		var carry_uid: int = int(carry["uid"])
		var min_keep := 0 if arch == "skilled" else (1 if arch == "average" else 3)
		while bench.size() > min_keep:
			var sac: Dictionary = bench.pop_back()
			rs.absorb_unit(carry_uid, int(sac["uid"]))
		if arch != "casual":
			for jk in ["rock", "can", "rubberduck"]:
				while int(rs.junk_inventory.get(jk, 0)) > 0:
					rs.feed_junk_to_unit(carry_uid, jk)
		for u in rs.roster:
			if bool(u.get("pending_branch_choice", false)):
				var udef: Dictionary = GameCatalog.UNITS.get(String(u["unit_id"]), {})
				var brs: Dictionary = udef.get("branches", {})
				if not brs.is_empty():
					var bkeys := brs.keys()
					rs.choose_unit_branch(int(u["uid"]), String(bkeys[0]))

	# 5. Relic on boss waves
	if cur_w > 1 and rs.is_boss_wave(cur_w - 1) and rs.relics.size() < 6:
		for rid in GameCatalog.get_relic_ids():
			if not rs.has_relic(rid):
				rs.grant_relic(rid)
				break

	# 6. Formation
	var front_slots := [Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 0), Vector2i(2, 3), Vector2i(1, 1), Vector2i(1, 2)]
	var back_slots := [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 0), Vector2i(0, 3), Vector2i(1, 0), Vector2i(1, 3)]
	var used_slots := {}
	for u in rs.get_deployed_units():
		var udef: Dictionary = GameCatalog.UNITS.get(String(u["unit_id"]), {})
		var pref: Array = front_slots if float(udef.get("range", 1.2)) < 2.2 else back_slots
		var alt: Array = back_slots if float(udef.get("range", 1.2)) < 2.2 else front_slots
		var assigned := false
		for s in pref:
			if not used_slots.has(s):
				u["grid_pos"] = s
				u.erase("board_xz")
				used_slots[s] = true
				assigned = true
				break
		if not assigned:
			for s in alt:
				if not used_slots.has(s):
					u["grid_pos"] = s
					u.erase("board_xz")
					used_slots[s] = true
					break


func _run_single_battle(rs: Node, w: int, bseed: int, use_smash: bool) -> Dictionary:
	rs.wave = w
	rs.rng.seed = bseed
	_cleanup()
	_last_snap.clear()
	seed(bseed)
	_battle.start_battle()
	var steps := 0
	while _battle._in_battle and steps < 900:
		steps += 1
		if use_smash and _battle.is_smash_ready():
			if (not _battle.has_active_boss_telegraph() and _battle._battle_timer > 7.5) or _battle.has_active_boss_telegraph():
				_battle.trigger_battle_smash(true)
		_battle._process(FIXED_DT)
	return _last_snap.duplicate()


func _run_act_audit(act_id: int, arch: String, n_runs: int) -> void:
	var rs := root.get_node("/root/RunState")
	var clears := 0
	var sum_w := 0.0
	var sum_mod_gold := 0.0
	var max_mod_gold := 0
	var sum_mod_buys := 0.0
	var sum_lv1 := 0.0
	var sum_units := 0.0
	var ttks: Array[float] = []
	var use_smash := (arch != "casual")

	for i in range(n_runs):
		if i % 8 == 0:
			await process_frame
		var rseed := BASE_SEED + act_id * 100000 + i * 73
		_sim_rng.seed = rseed
		rs.start_new_run(rseed, 0, false, act_id)
		var econ := {"mod_gold": 0, "mod_buys": 0, "lv1_mods": 0, "units_grabbed": 0}
		var cleared := false
		var safety := 0
		var max_steps: int = rs.max_waves + 12
		while safety < max_steps:
			safety += 1
			var cw: int = rs.wave
			_simulate_between_waves(rs, arch, cw, _sim_rng, econ)
			var res := _run_single_battle(rs, cw, rseed + safety * 197, use_smash)
			ttks.append(float(res.get("duration", 0.0)))
			if bool(res.get("victory", false)):
				if cw >= rs.max_waves:
					cleared = true
					break
			else:
				if rs.booth_hp <= 0:
					break
		if cleared:
			clears += 1
		sum_w += float(rs.wave)
		sum_mod_gold += float(econ["mod_gold"])
		max_mod_gold = maxi(max_mod_gold, int(econ["mod_gold"]))
		sum_mod_buys += float(econ["mod_buys"])
		sum_lv1 += float(econ["lv1_mods"])
		sum_units += float(econ["units_grabbed"])

	ttks.sort()
	var med_ttk := ttks[ttks.size() / 2] if not ttks.is_empty() else 0.0
	var ci := _wilson(clears, n_runs)
	print("  Act%d (%2dW) %-7s | n=%2d | Clear=%5.1f%% (CI %4.1f~%5.1f%%) | AvgW=%4.1f | MedTTK=%4.1fs | ModBuys=%4.2f (Lv1=%4.2f) | ModGold=%5.1fG (max=%3dG / 986G) | Grabbed=%4.1f" % [
		act_id, rs.max_waves, arch, n_runs,
		100.0 * float(clears) / float(n_runs), ci[0], ci[1],
		sum_w / float(n_runs), med_ttk,
		sum_mod_buys / float(n_runs), sum_lv1 / float(n_runs),
		sum_mod_gold / float(n_runs), max_mod_gold,
		sum_units / float(n_runs)
	])
