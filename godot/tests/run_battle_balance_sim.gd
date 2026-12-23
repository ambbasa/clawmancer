extends SceneTree

## Headless Wave 1..5 Combat Balance Monte Carlo Harness
## Runs the REAL BattleStage.gd + RunState.gd + GameCatalog.gd combat rules at fixed dt=0.05s.
## Usage: godot --headless --path godot -s res://tests/run_battle_balance_sim.gd

const FIXED_DT := 0.05
const RUNS_PER_ARCHETYPE := 150
const SYN_TRIALS := 60
const BASE_SEED := 20261217

var _battle: Node
var _sim_rng := RandomNumberGenerator.new()
var _last_battle_snapshot: Dictionary = {}


func _initialize() -> void:
	await process_frame
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = true
	sm.meta["tutorial_completed"] = true

	_battle = load("res://scripts/stages/BattleStage.gd").new()
	_battle.name = "SimBattleStage"
	root.add_child(_battle)
	await process_frame
	_battle.set_stage_active(true)
	var am := root.get_node("/root/AudioManager")
	am.muted = true

	# Snapshot exact pre-resolve battle outcome BEFORE RunState.resolve_wave() triggers wave_changed->_refresh_prep_preview()
	var eb := root.get_node("/root/EventBus")
	eb.battle_finished.connect(_on_battle_finished_snapshot)

	# Parity check: real GLB load vs lightweight visual stub (same combat rules!)
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(424242)
	rs.add_unit("hero_archer")
	rs.add_unit("hero_spearman")
	var parity_real := _run_single_battle(rs, 2, 12345, false)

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

	rs.start_new_run(424242)
	rs.add_unit("hero_archer")
	rs.add_unit("hero_spearman")
	var parity_fast := _run_single_battle(rs, 2, 12345, true)
	var parity_ok: bool = (
		parity_real["victory"] == parity_fast["victory"]
		and is_equal_approx(float(parity_real["duration"]), float(parity_fast["duration"]))
		and is_equal_approx(float(parity_real["ally_hp_pct"]), float(parity_fast["ally_hp_pct"]))
	)

	print("==========================================================================")
	print("CLAWMANCER WAVE 1..5 REAL-ENGINE COMBAT BALANCE SIMULATION (seed=%d)" % BASE_SEED)
	print("Runs/archetype: %d | Synergy trials: %d | dt=%.2fs | Parity=%s" % [
		RUNS_PER_ARCHETYPE, SYN_TRIALS, FIXED_DT, "PASS" if parity_ok else "FAIL"
	])
	if not parity_ok:
		print("  [Parity DIFF] real=%s fast=%s" % [str(parity_real), str(parity_fast)])
	print("==========================================================================")

	for arch in ["casual", "average", "skilled"]:
		await _run_archetype_suite(arch)

	print("\n--- FULL 5-WAVE CAMPAIGN CLEAR RATE (3 Booth HP, Real Retry Loop) ---")
	for arch in ["casual", "average", "skilled"]:
		await _run_full_campaign_suite(arch)

	print("\n--- SYNERGY POWER & MATCHUP AUDIT (Controlled Squads, 0 Orbs) ---")
	await _run_synergy_audit()

	print("\n--- 6-HERO CARRY PARITY AUDIT (Wave 5, 2* Branched Carry in Std Shell, n=40) ---")
	await _run_hero_parity_audit()

	print("\n--- ASCENSION DIFFICULTY CURVE (A0..A5, SKILLED Full 5-Wave Clear, n=80) ---")
	await _run_ascension_curve_audit()

	print("\n--- ACTIVE AGENCY DELTA (SMASH / Counter-SMASH vs Passive, AVERAGE, n=60) ---")
	await _run_smash_agency_audit()

	print("\n--- HERO & ENEMY STAT AUDIT (1-star / Base Values) ---")
	for hid in GameCatalog.get_hero_ids():
		var d: Dictionary = GameCatalog.UNITS[hid]
		print("  HERO  %-14s (%-6s) | HP=%3d ATK=%2d APS=%.2f RNG=%.2f | DPS=%5.1f | Syn=%s" % [
			hid, String(d["rarity"]), int(d["hp"]), int(d["atk"]), float(d["aps"]), float(d["range"]),
			float(d["atk"]) * float(d["aps"]), str(d["synergies"])
		])
	for eid in GameCatalog.ENEMIES.keys():
		var d: Dictionary = GameCatalog.ENEMIES[eid]
		print("  ENEMY %-17s        | HP=%3d ATK=%2d APS=%.2f RNG=%.2f | DPS=%5.1f" % [
			String(eid), int(d["hp"]), int(d["atk"]), float(d["aps"]), float(d["range"]),
			float(d["atk"]) * float(d["aps"])
		])

	_run_determinism_check()

	_cleanup_battle_nodes()
	_battle.queue_free()
	await process_frame
	quit(0)


func _on_battle_finished_snapshot(victory: bool, _dmg: int) -> void:
	var ally_hp := 0
	var enemy_hp := 0
	var allies_alive := 0
	var enemies_alive := 0
	for a in _battle._actors:
		if bool(a["alive"]) and not bool(a.get("bench_preview", false)):
			if a["ally"]:
				allies_alive += 1
				ally_hp += int(a["hp"])
			else:
				enemies_alive += 1
				enemy_hp += int(a["hp"])
	_last_battle_snapshot = {
		"victory": victory,
		"timed_out": _battle._battle_timer >= _battle.BATTLE_TIMEOUT_S,
		"duration": _battle._battle_timer,
		"ally_hp": ally_hp,
		"enemy_hp": enemy_hp,
		"allies_alive": allies_alive,
		"enemies_alive": enemies_alive,
	}


func _cleanup_battle_nodes() -> void:
	for c in _battle._units_root.get_children():
		c.free()
	_battle._actors.clear()
	_battle._drop_marker_pool.clear()
	_battle._floater_pool_sm.clear()
	_battle._floater_pool_lg.clear()
	_battle._active_floater_anims.clear()
	for c in _battle._drops_root.get_children():
		c.free()
	_battle._field_drops.clear()
	if _battle._vfx_root != null:
		for c in _battle._vfx_root.get_children():
			c.free()
	_battle._combat_vfx.clear()


func _roll_hero_for_archetype(arch: String, rng: RandomNumberGenerator, rs: Node = null) -> String:
	var common := GameCatalog.get_heroes_by_rarities(["common"])
	var rare_epic := GameCatalog.get_heroes_by_rarities(["rare", "epic"])
	var all_h := GameCatalog.get_hero_ids()
	if arch == "casual":
		return common[rng.randi() % common.size()] if rng.randf() < 0.72 else all_h[rng.randi() % all_h.size()]
	if arch == "skilled":
		if rs != null:
			var front_cnt := 0
			var trait_counts := {}
			for u in rs.roster:
				var uid_s := String(u.get("unit_id", ""))
				if uid_s == "hero_warrior" or uid_s == "hero_spearman":
					front_cnt += 1
				for tr in GameCatalog.UNITS.get(uid_s, {}).get("synergies", []):
					var tr_s := String(tr)
					trait_counts[tr_s] = int(trait_counts.get(tr_s, 0)) + 1
			if front_cnt < 2 and rng.randf() < 0.68:
				return "hero_warrior" if rng.randf() < 0.5 else "hero_spearman"
			if front_cnt >= 2 and not trait_counts.is_empty() and rng.randf() < 0.55:
				var matched: Array[String] = []
				for hid in all_h:
					for tr in GameCatalog.UNITS.get(hid, {}).get("synergies", []):
						if trait_counts.has(String(tr)):
							matched.append(hid)
							break
				if not matched.is_empty():
					return matched[rng.randi() % matched.size()]
		return rare_epic[rng.randi() % rare_epic.size()] if rng.randf() < 0.55 else all_h[rng.randi() % all_h.size()]
	return all_h[rng.randi() % all_h.size()]


func _auto_pick_branches(rs: Node, arch: String, rng: RandomNumberGenerator) -> void:
	for u in rs.roster:
		if not bool(u.get("pending_branch_choice", false)) or String(u.get("branch", "")) != "":
			continue
		var uid_s := String(u.get("unit_id", ""))
		var brs: Dictionary = GameCatalog.UNITS.get(uid_s, {}).get("branches", {})
		if brs.is_empty():
			continue
		var bkeys := brs.keys()
		if arch == "casual":
			if rng.randf() < 0.50:
				rs.choose_unit_branch(int(u["uid"]), String(bkeys[rng.randi() % bkeys.size()]))
		elif arch == "average":
			if rng.randf() < 0.80:
				rs.choose_unit_branch(int(u["uid"]), String(bkeys[rng.randi() % bkeys.size()]))
		else:
			var cur_syn: Dictionary = rs.compute_active_synergies()
			var best_b := String(bkeys[0])
			var best_score := -1
			for bk in bkeys:
				var bdef: Dictionary = brs[bk]
				var tr := String(bdef.get("bonus_trait", ""))
				var sc := int(cur_syn.get(tr, 0))
				if sc > best_score:
					best_score = sc
					best_b = String(bk)
			rs.choose_unit_branch(int(u["uid"]), best_b)


func _simulate_claw_round(rs: Node, arch: String, wave_num: int, rng: RandomNumberGenerator) -> void:
	if GameCatalog.feature_enabled("mod_shop"):
		var mod_order: Array[String] = ["power_grip", "precision_laser", "swivel", "l_hook", "magnet_coil", "chaos_shockwave"]
		var buy_cap := 0 if arch == "casual" else (1 if arch == "average" else 2)
		var reserve_g := 18 if arch == "average" else 10
		var bought := 0
		for mid in mod_order:
			if bought >= buy_cap:
				break
			var cur_lv: int = rs.get_mod_level(mid)
			var mdef: Dictionary = GameCatalog.CLAW_MODS[mid]
			if cur_lv >= int(mdef["max_lv"]):
				continue
			# Average players focus on Lv1 mods in Act 1; skilled pushes further
			if arch == "average" and cur_lv >= 1:
				continue
			var mcost: int = GameCatalog.get_mod_upgrade_cost(mid, cur_lv)
			if rs.gold >= mcost + reserve_g:
				if rs.buy_mod(mid):
					bought += 1
	var grabs: int = rs.get_grabs_per_round()
	var total_mod_lv := 0
	for mk in rs.claw_mods.keys():
		total_mod_lv += int(rs.claw_mods[mk])
	var mod_tier := GameCatalog.get_mod_tier_from_total_levels(total_mod_lv)
	var act_id := GameCatalog.get_act_for_wave(wave_num)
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
		var cap_prob := GameCatalog.get_measured_claw_grab_prob(act_id, mod_tier, skill, ctype)
		if rng.randf() < cap_prob:
			var hid := _roll_hero_for_archetype(arch, rng, rs)
			rs.add_unit(hid)
		elif arch != "casual" and rng.randf() < 0.20:
			var jkeys := GameCatalog.JUNK_PROPS.keys()
			rs.add_junk_buff(String(jkeys[rng.randi() % jkeys.size()]))
	_auto_pick_branches(rs, arch, rng)


func _simulate_pusher_rewards(rs: Node, arch: String, wave_num: int, rng: RandomNumberGenerator) -> void:
	if wave_num <= 1:
		return
	var orb_count := 0
	if arch == "casual":
		orb_count = 1 if rng.randf() < 0.35 else 0
	elif arch == "average":
		orb_count = 1 + (1 if wave_num >= 4 and rng.randf() < 0.5 else 0)
	else:
		orb_count = 2 + (1 if wave_num >= 4 else 0)
	var otypes := ["fire", "frost", "volt", "heal"]
	for _i in range(orb_count):
		rs.add_orb_buff(otypes[rng.randi() % otypes.size()])
	# v5.2 Golden Anvil gold sink: drain late-game surplus gold into Crown / Graft / Relic
	if arch != "casual" and wave_num >= 3 and not rs.roster.is_empty():
		if not rs.anvil_crown_used and rs.gold >= rs.ANVIL_CROWN_COST:
			rs.buy_anvil_crown()
		elif rs.gold >= rs.ANVIL_GRAFT_COST + 15:
			rs.buy_anvil_graft()
		elif rs.gold >= rs.ANVIL_RELIC_COST + 15:
			rs.buy_anvil_relic(true)


func _optimize_formation(rs: Node, smart: bool) -> void:
	if not smart:
		return
	var all_u: Array[Dictionary] = rs.roster.duplicate()
	all_u.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(a["star"]) * 100 + (30 if String(GameCatalog.UNITS[a["unit_id"]]["rarity"]) == "epic" else (15 if String(GameCatalog.UNITS[a["unit_id"]]["rarity"]) == "rare" else 0))
		var sb := int(b["star"]) * 100 + (30 if String(GameCatalog.UNITS[b["unit_id"]]["rarity"]) == "epic" else (15 if String(GameCatalog.UNITS[b["unit_id"]]["rarity"]) == "rare" else 0))
		return sa > sb
	)
	for u in rs.roster:
		u["grid_pos"] = Vector2i(-1, -1)
	var slots: int = mini(int(rs.max_deploy_slots), all_u.size())
	var front_rows := [1, 2, 0, 3]
	var back_rows := [1, 2, 0, 3]
	var fi := 0
	var bi := 0
	for i in range(slots):
		var u: Dictionary = all_u[i]
		var rng_val := float(GameCatalog.UNITS[u["unit_id"]]["range"])
		if rng_val <= 2.0:
			if fi < front_rows.size():
				u["grid_pos"] = Vector2i(1, front_rows[fi])
				fi += 1
			else:
				u["grid_pos"] = Vector2i(0, back_rows[bi])
				bi += 1
		else:
			if bi < back_rows.size():
				u["grid_pos"] = Vector2i(0, back_rows[bi])
				bi += 1
			else:
				u["grid_pos"] = Vector2i(1, front_rows[fi])
				fi += 1


func _run_single_battle(rs: Node, wave_num: int, battle_seed: int, immediate_cleanup: bool = true, use_smash_bot: bool = false) -> Dictionary:
	_cleanup_battle_nodes()
	_last_battle_snapshot = {}
	seed(battle_seed)
	rs.rng.seed = battle_seed
	rs.wave = wave_num
	_battle.start_battle()
	var ally_max_hp := 0
	var enemy_max_hp := 0
	var ally_count := 0
	var enemy_count := 0
	for a in _battle._actors:
		if bool(a.get("bench_preview", false)):
			continue
		if a["ally"]:
			ally_max_hp += int(a["max_hp"])
			ally_count += 1
		else:
			enemy_max_hp += int(a["max_hp"])
			enemy_count += 1

	var steps := 0
	var smash_ready_t := 0.0
	var smash_uses := 0
	var counter_uses := 0
	while _battle._in_battle and steps < 1000:
		if use_smash_bot and _battle.is_smash_ready():
			if _battle.has_active_boss_telegraph() or smash_ready_t >= 2.0:
				var sres: Dictionary = _battle.trigger_battle_smash(true)
				if bool(sres.get("ok", false)):
					smash_uses += 1
					if bool(sres.get("counter", false)):
						counter_uses += 1
				smash_ready_t = 0.0
			else:
				smash_ready_t += FIXED_DT
		else:
			smash_ready_t = 0.0
		_battle._process(FIXED_DT)
		steps += 1

	var victory: bool = bool(_last_battle_snapshot.get("victory", false))
	var timed_out: bool = bool(_last_battle_snapshot.get("timed_out", false))
	var duration: float = float(_last_battle_snapshot.get("duration", _battle._battle_timer))
	var ally_hp: int = int(_last_battle_snapshot.get("ally_hp", 0))
	var enemy_hp: int = int(_last_battle_snapshot.get("enemy_hp", 0))
	var result := {
		"victory": victory,
		"timed_out": timed_out,
		"duration": duration,
		"ally_hp_pct": float(ally_hp) / maxf(1.0, float(ally_max_hp)),
		"enemy_hp_pct": float(enemy_hp) / maxf(1.0, float(enemy_max_hp)),
		"allies_start": ally_count,
		"allies_end": int(_last_battle_snapshot.get("allies_alive", 0)),
		"enemies_start": enemy_count,
		"smash_uses": smash_uses,
		"counter_uses": counter_uses,
		"dps_totals": _battle._skills.dps_totals.duplicate(true),
	}
	if immediate_cleanup:
		_cleanup_battle_nodes()
	return result


func _percentile(arr: Array[float], p: float) -> float:
	if arr.is_empty():
		return 0.0
	var s := arr.duplicate()
	s.sort()
	var idx := clampi(int(roundf(p * float(s.size() - 1))), 0, s.size() - 1)
	return s[idx]


func _run_archetype_suite(arch: String) -> void:
	var rs := root.get_node("/root/RunState")
	print("\n[Archetype: %s] Independent Wave-by-Wave Snapshot (n=%d/wave)" % [arch.to_upper(), RUNS_PER_ARCHETYPE])
	print("Wave | Win%%  | TO%%  | MedTTK | P10-P90 TTK | WinHP%% | LossEHP%% | AvgUnits | Avg2*+")
	for w in range(1, 6):
		var wins := 0
		var tos := 0
		var durs: Array[float] = []
		var win_hps: Array[float] = []
		var loss_ehps: Array[float] = []
		var sum_units := 0
		var sum_stars := 0
		for i in range(RUNS_PER_ARCHETYPE):
			if i % 30 == 0:
				await process_frame
			var rseed := BASE_SEED + w * 10000 + i * 17 + (arch.hash() & 1023)
			_sim_rng.seed = rseed
			rs.start_new_run(rseed)
			for pw in range(1, w + 1):
				rs.wave = pw
				rs.max_deploy_slots = mini(6, 3 + pw)
				_simulate_claw_round(rs, arch, pw, _sim_rng)
				if pw == w:
					_simulate_pusher_rewards(rs, arch, pw, _sim_rng)
			_optimize_formation(rs, arch != "casual")
			var dep: Array = rs.get_deployed_units()
			sum_units += dep.size()
			var hi_star := 0
			for u in dep:
				if int(u["star"]) >= 2:
					hi_star += 1
			sum_stars += hi_star

			var res := _run_single_battle(rs, w, rseed + 999)
			durs.append(float(res["duration"]))
			if bool(res["victory"]):
				wins += 1
				win_hps.append(float(res["ally_hp_pct"]) * 100.0)
			else:
				loss_ehps.append(float(res["enemy_hp_pct"]) * 100.0)
			if bool(res["timed_out"]):
				tos += 1
		var win_pct := 100.0 * float(wins) / float(RUNS_PER_ARCHETYPE)
		var to_pct := 100.0 * float(tos) / float(RUNS_PER_ARCHETYPE)
		var med_t := _percentile(durs, 0.5)
		var p10_t := _percentile(durs, 0.1)
		var p90_t := _percentile(durs, 0.9)
		var med_whp := _percentile(win_hps, 0.5) if not win_hps.is_empty() else 0.0
		var med_lhp := _percentile(loss_ehps, 0.5) if not loss_ehps.is_empty() else 0.0
		print(" W%d  | %5.1f | %4.1f | %5.1fs | %4.1f-%4.1fs  | %5.1f%% |  %5.1f%%  |   %.2f   |  %.2f" % [
			w, win_pct, to_pct, med_t, p10_t, p90_t, med_whp, med_lhp,
			float(sum_units) / float(RUNS_PER_ARCHETYPE),
			float(sum_stars) / float(RUNS_PER_ARCHETYPE)
		])


func _run_full_campaign_suite(arch: String) -> void:
	var rs := root.get_node("/root/RunState")
	var clears := 0
	var wave_deaths := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var hp_left_on_clear: Array[float] = []
	var sum_earn := 0.0
	var sum_spend := 0.0
	var sum_end_gold := 0.0
	for i in range(RUNS_PER_ARCHETYPE):
		if i % 30 == 0:
			await process_frame
		var rseed := BASE_SEED + 700000 + i * 31 + (arch.hash() & 1023)
		_sim_rng.seed = rseed
		rs.start_new_run(rseed)
		var cleared := false
		var safety := 0
		while safety < 20:
			safety += 1
			var cur_w: int = rs.wave
			_simulate_claw_round(rs, arch, cur_w, _sim_rng)
			_optimize_formation(rs, arch != "casual")
			var res := _run_single_battle(rs, cur_w, rseed + safety * 131)
			if bool(res["victory"]):
				if cur_w >= rs.max_waves:
					cleared = true
					hp_left_on_clear.append(float(rs.booth_hp))
					break
				_simulate_pusher_rewards(rs, arch, rs.wave, _sim_rng)
			else:
				if rs.booth_hp <= 0:
					wave_deaths[cur_w] = int(wave_deaths[cur_w]) + 1
					break
		sum_earn += float(rs.run_gold_earned)
		sum_spend += float(rs.run_gold_spent)
		sum_end_gold += float(rs.gold)
		if cleared:
			clears += 1
	var clr_pct := 100.0 * float(clears) / float(RUNS_PER_ARCHETYPE)
	var avg_hp := 0.0
	for h in hp_left_on_clear:
		avg_hp += h
	if not hp_left_on_clear.is_empty():
		avg_hp /= float(hp_left_on_clear.size())
	print("  %-8s: Clear=%5.1f%% | AvgHPOnClear=%.2f/3 | Deaths by Wave: W1=%d W2=%d W3=%d W4=%d W5=%d | Gold(Earn=%.0f Spend=%.0f End=%.0f)" % [
		arch.to_upper(), clr_pct, avg_hp,
		wave_deaths[1], wave_deaths[2], wave_deaths[3], wave_deaths[4], wave_deaths[5],
		sum_earn / float(RUNS_PER_ARCHETYPE),
		sum_spend / float(RUNS_PER_ARCHETYPE),
		sum_end_gold / float(RUNS_PER_ARCHETYPE)
	])


func _run_synergy_audit() -> void:
	var rs := root.get_node("/root/RunState")
	# Compare single-synergy focus on Wave 3 Mid-Boss (4x 1-star, 0 orbs)
	var squads_w3 := {
		"NoSyn_4x1*": ["hero_warrior", "hero_warrior", "hero_archer", "hero_archer"],
		"Iron2_Only": ["hero_warrior", "hero_spearman", "hero_warrior", "hero_spearman"],
		"Fire2_Only": ["hero_warrior", "hero_mage", "hero_warrior", "hero_mage"],
		"Frost2_Only": ["hero_spearman", "hero_archer", "hero_spearman", "hero_archer"],
		"Volt2_Only": ["hero_cavalry", "hero_archer", "hero_cavalry", "hero_archer"],
		"Fire2_Frost2": ["hero_warrior", "hero_duelist", "hero_archer", "hero_spearman"],
	}
	print(" [Wave 3 Mid-Boss: 4x 1-star, 0 orbs]")
	for label in squads_w3.keys():
		await process_frame
		var wins := 0
		var durs: Array[float] = []
		var win_hps: Array[float] = []
		for i in range(SYN_TRIALS):
			rs.start_new_run(30000 + i)
			rs.roster.clear()
			rs.wave = 3
			rs.max_deploy_slots = 6
			for hid in squads_w3[label]:
				rs.add_unit(String(hid))
			_optimize_formation(rs, true)
			var res := _run_single_battle(rs, 3, 30000 + i)
			if bool(res["victory"]):
				wins += 1
				win_hps.append(float(res["ally_hp_pct"]) * 100.0)
			durs.append(float(res["duration"]))
		print("  %-14s | Win=%5.1f%% | MedTTK=%4.1fs | WinHP=%5.1f%%" % [
			label, 100.0 * float(wins) / float(SYN_TRIALS), _percentile(durs, 0.5),
			_percentile(win_hps, 0.5) if not win_hps.is_empty() else 0.0
		])

	# Wave 5 Final Boss: 6 units (2x 2-star branched + 4x 1-star), 0 orbs
	var squads_w5 := {
		"NoSyn_6u": [["hero_warrior", 2, ""], ["hero_archer", 2, ""], ["hero_warrior", 1, ""], ["hero_archer", 1, ""], ["hero_warrior", 1, ""], ["hero_archer", 1, ""]],
		"Iron3_Fire2": [["hero_warrior", 2, "paladin"], ["hero_spearman", 2, "sentinel"], ["hero_cavalry", 1, ""], ["hero_mage", 1, ""], ["hero_archer", 1, ""], ["hero_warrior", 1, ""]],
		"Fire3_Frost3": [["hero_warrior", 2, "berserker"], ["hero_duelist", 2, "blademaster"], ["hero_mage", 1, ""], ["hero_archer", 1, ""], ["hero_spearman", 1, ""], ["hero_duelist", 1, ""]],
		"Volt3_Iron3": [["hero_cavalry", 2, "lancer_knight"], ["hero_archer", 2, "storm_ranger"], ["hero_mage", 1, ""], ["hero_warrior", 1, ""], ["hero_spearman", 1, ""], ["hero_cavalry", 1, ""]],
		"All6_Balanced": [["hero_warrior", 2, "paladin"], ["hero_archer", 2, "marksman"], ["hero_spearman", 1, ""], ["hero_mage", 1, ""], ["hero_cavalry", 1, ""], ["hero_duelist", 1, ""]],
		"Clockwork_Iron": [["hero_cavalry", 2, "clockwork_rider"], ["hero_warrior", 2, "paladin"], ["hero_spearman", 1, ""], ["hero_archer", 1, ""], ["hero_mage", 1, ""], ["hero_cavalry", 1, ""]],
		"Jackpot_Volt": [["hero_duelist", 2, "assassin"], ["hero_archer", 2, "storm_ranger"], ["hero_cavalry", 1, ""], ["hero_mage", 1, ""], ["hero_warrior", 1, ""], ["hero_spearman", 1, ""]],
	}
	print(" [Wave 5 Final Boss: 6 units (2x 2-star branched + 4x 1-star), 0 orbs]")
	for label in squads_w5.keys():
		await process_frame
		var wins := 0
		var durs: Array[float] = []
		var win_hps: Array[float] = []
		for i in range(SYN_TRIALS):
			rs.start_new_run(50000 + i)
			rs.roster.clear()
			rs.wave = 5
			rs.max_deploy_slots = 6
			if label == "Clockwork_Iron":
				rs.total_junk_collected = 4
			var uid_c := 1
			for spec in squads_w5[label]:
				rs.roster.append({
					"uid": uid_c, "unit_id": String(spec[0]), "star": int(spec[1]),
					"branch": String(spec[2]), "grid_pos": Vector2i(1, 0),
				})
				uid_c += 1
			_optimize_formation(rs, true)
			var res := _run_single_battle(rs, 5, 50000 + i)
			if bool(res["victory"]):
				wins += 1
				win_hps.append(float(res["ally_hp_pct"]) * 100.0)
			durs.append(float(res["duration"]))
		print("  %-14s | Win=%5.1f%% | MedTTK=%4.1fs | WinHP=%5.1f%%" % [
			label, 100.0 * float(wins) / float(SYN_TRIALS), _percentile(durs, 0.5),
			_percentile(win_hps, 0.5) if not win_hps.is_empty() else 0.0
		])


func _run_hero_parity_audit() -> void:
	var rs := root.get_node("/root/RunState")
	const TRIALS := 40
	var hero_specs := [
		["hero_warrior", "paladin"],
		["hero_spearman", "dragoon"],
		["hero_archer", "marksman"],
		["hero_mage", "pyromancer"],
		["hero_cavalry", "lancer_knight"],
		["hero_duelist", "blademaster"],
	]
	for spec in hero_specs:
		await process_frame
		var cid := String(spec[0])
		var cbr := String(spec[1])
		var wins := 0
		var share_sum := 0.0
		var durs: Array[float] = []
		for i in range(TRIALS):
			rs.start_new_run(80000 + i)
			rs.roster.clear()
			rs.wave = 5
			rs.max_deploy_slots = 6
			var anchor_id := "hero_archer" if cid == "hero_warrior" else "hero_warrior"
			var anchor_br := "marksman" if cid == "hero_warrior" else "paladin"
			var shell := [
				[cid, 2, cbr],
				[anchor_id, 2, anchor_br],
			]
			for hid_s in ["hero_warrior", "hero_spearman", "hero_archer", "hero_mage", "hero_cavalry", "hero_duelist"]:
				if hid_s != cid and hid_s != anchor_id:
					shell.append([hid_s, 1, ""])
			var uid_c := 1
			for item in shell:
				rs.roster.append({
					"uid": uid_c, "unit_id": String(item[0]), "star": int(item[1]),
					"branch": String(item[2]), "grid_pos": Vector2i(1, 0),
				})
				uid_c += 1
			_optimize_formation(rs, true)
			var res := _run_single_battle(rs, 5, 80000 + i)
			if bool(res["victory"]):
				wins += 1
			durs.append(float(res["duration"]))
			var dtots: Dictionary = res.get("dps_totals", {})
			var carry_k := "%s_1" % cid
			var grand := 0.0
			for v in dtots.values():
				grand += float(v)
			if grand > 0.0:
				share_sum += 100.0 * float(dtots.get(carry_k, 0)) / grand
		print("  %-14s (%-13s) | Win=%5.1f%% | MedTTK=%4.1fs | CarryDPS=%4.1f%%" % [
			cid, cbr, 100.0 * float(wins) / float(TRIALS), _percentile(durs, 0.5), share_sum / float(TRIALS)
		])


func _run_ascension_curve_audit() -> void:
	var rs := root.get_node("/root/RunState")
	const ASC_RUNS := 80
	for asc in range(GameCatalog.MAX_ASCENSION + 1):
		await process_frame
		var clears := 0
		var wave_deaths := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
		var hp_left_on_clear: Array[float] = []
		for i in range(ASC_RUNS):
			if i % 20 == 0:
				await process_frame
			var rseed := BASE_SEED + 900000 + asc * 10000 + i * 31
			_sim_rng.seed = rseed
			rs.start_new_run(rseed, asc, false)
			var cleared := false
			var safety := 0
			while safety < 20:
				safety += 1
				var cur_w: int = rs.wave
				_simulate_claw_round(rs, "skilled", cur_w, _sim_rng)
				_optimize_formation(rs, true)
				var res := _run_single_battle(rs, cur_w, rseed + safety * 131)
				if bool(res["victory"]):
					if cur_w >= rs.max_waves:
						cleared = true
						hp_left_on_clear.append(float(rs.booth_hp))
						break
					_simulate_pusher_rewards(rs, "skilled", rs.wave, _sim_rng)
				else:
					if rs.booth_hp <= 0:
						wave_deaths[cur_w] = int(wave_deaths[cur_w]) + 1
						break
			if cleared:
				clears += 1
		var avg_hp := 0.0
		for h in hp_left_on_clear:
			avg_hp += h
		if not hp_left_on_clear.is_empty():
			avg_hp /= float(hp_left_on_clear.size())
		print("  A%d (HP=%d) | Clear=%5.1f%% | AvgHP=%.2f | Deaths: W1=%d W2=%d W3=%d W4=%d W5=%d" % [
			asc, 2 if asc >= 4 else 3, 100.0 * float(clears) / float(ASC_RUNS), avg_hp,
			wave_deaths[1], wave_deaths[2], wave_deaths[3], wave_deaths[4], wave_deaths[5]
		])


func _run_smash_agency_audit() -> void:
	var rs := root.get_node("/root/RunState")
	const TRIALS := 60
	for w in [3, 5]:
		await process_frame
		var pass_wins := 0
		var act_wins := 0
		var tot_smash := 0.0
		var tot_ctr := 0.0
		for i in range(TRIALS):
			var rseed: int = BASE_SEED + 1200000 + int(w) * 10000 + i * 29
			_sim_rng.seed = rseed
			rs.start_new_run(rseed)
			for pw in range(1, w + 1):
				rs.wave = pw
				rs.max_deploy_slots = mini(6, 3 + pw)
				_simulate_claw_round(rs, "average", pw, _sim_rng)
				if pw == w:
					_simulate_pusher_rewards(rs, "average", pw, _sim_rng)
			_optimize_formation(rs, true)
			var saved_roster: Array = rs.roster.duplicate(true)
			var saved_orbs: Dictionary = rs.pending_orbs.duplicate(true)
			var saved_junk: Dictionary = rs.pending_junk_buffs.duplicate(true)
			var r_pass := _run_single_battle(rs, w, rseed + 77, true, false)
			if bool(r_pass["victory"]):
				pass_wins += 1
			rs.roster = saved_roster
			rs.pending_orbs = saved_orbs
			rs.pending_junk_buffs = saved_junk
			var r_act := _run_single_battle(rs, w, rseed + 77, true, true)
			if bool(r_act["victory"]):
				act_wins += 1
			tot_smash += float(r_act["smash_uses"])
			tot_ctr += float(r_act["counter_uses"])
		var p_pct := 100.0 * float(pass_wins) / float(TRIALS)
		var a_pct := 100.0 * float(act_wins) / float(TRIALS)
		print("  W%d Boss | Passive=%5.1f%% | ActiveSMASH=%5.1f%% | Delta=%+5.1f%% | AvgUses=%.2f (Counter=%.2f)" % [
			w, p_pct, a_pct, a_pct - p_pct, tot_smash / float(TRIALS), tot_ctr / float(TRIALS)
		])


func _run_determinism_check() -> void:
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(424242)
	rs.add_unit("hero_archer")
	rs.add_unit("hero_spearman")
	var r1 := _run_single_battle(rs, 2, 12345)
	rs.start_new_run(424242)
	rs.add_unit("hero_archer")
	rs.add_unit("hero_spearman")
	var r2 := _run_single_battle(rs, 2, 12345)
	var det_ok: bool = (r1["victory"] == r2["victory"] and is_equal_approx(float(r1["duration"]), float(r2["duration"])) and is_equal_approx(float(r1["ally_hp_pct"]), float(r2["ally_hp_pct"])))
	print("\n[Determinism Check]: %s (t1=%.2f t2=%.2f hp1=%.3f hp2=%.3f)" % [
		"PASS" if det_ok else "FAIL", float(r1["duration"]), float(r2["duration"]), float(r1["ally_hp_pct"]), float(r2["ally_hp_pct"])
	])
