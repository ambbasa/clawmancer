extends SceneTree

const SIM_ROSTERS: Dictionary = {
	"A_claw": {
		6: [["warrior", 2], ["spearman", 2], ["archer", 2], ["mage", 2], ["cavalry", 1], ["duelist", 1]],
		7: [["warrior", 2], ["spearman", 2], ["archer", 2], ["mage", 2], ["duelist", 2], ["cavalry", 1]],
		8: [["warrior", 3], ["spearman", 2], ["archer", 2], ["mage", 2], ["cavalry", 2], ["duelist", 1]],
		9: [["warrior", 3], ["archer", 3], ["spearman", 2], ["mage", 2], ["duelist", 2], ["cavalry", 1]],
		10: [["warrior", 3], ["archer", 3], ["mage", 3], ["spearman", 2], ["cavalry", 2], ["duelist", 1]],
	},
	"frost5": {
		6: [["warrior", 2, ["paladin"]], ["spearman", 2, ["sentinel"]], ["archer", 2, ["trapper"]], ["mage", 2, ["pyromancer"]], ["spearman", 1]],
		7: [["warrior", 2, ["paladin"]], ["spearman", 2, ["sentinel"]], ["archer", 2, ["trapper"]], ["mage", 2, ["pyromancer"]], ["spearman", 1]],
		8: [["warrior", 3, ["paladin", "seraph_guard"]], ["spearman", 2, ["sentinel"]], ["archer", 2, ["trapper"]], ["mage", 2, ["pyromancer"]], ["spearman", 1]],
		9: [["warrior", 3, ["paladin", "seraph_guard"]], ["archer", 3, ["trapper", "frost_ranger"]], ["spearman", 2, ["sentinel"]], ["mage", 2, ["pyromancer"]], ["spearman", 1]],
		10: [["warrior", 3, ["paladin", "seraph_guard"]], ["archer", 3, ["trapper", "frost_ranger"]], ["mage", 3, ["pyromancer", "solar_archmage"]], ["spearman", 2, ["sentinel"]], ["spearman", 1]],
	},
	"fire5": {
		6: [["warrior", 2, ["berserker"]], ["spearman", 2, ["dragoon"]], ["archer", 2], ["mage", 2, ["pyromancer"]], ["cavalry", 1]],
		7: [["warrior", 2, ["berserker"]], ["spearman", 2, ["dragoon"]], ["archer", 2], ["mage", 2, ["pyromancer"]], ["duelist", 2]],
		8: [["warrior", 3, ["berserker", "blood_warlord"]], ["spearman", 2, ["dragoon"]], ["archer", 2], ["mage", 2, ["pyromancer"]], ["cavalry", 2, ["lancer_knight"]]],
		9: [["warrior", 3, ["berserker", "blood_warlord"]], ["archer", 3, ["marksman", "sniper_lord"]], ["spearman", 2, ["dragoon"]], ["mage", 2, ["pyromancer"]], ["cavalry", 2, ["lancer_knight"]]],
		10: [["warrior", 3, ["berserker", "blood_warlord"]], ["archer", 3, ["marksman", "sniper_lord"]], ["mage", 3, ["pyromancer", "solar_archmage"]], ["spearman", 2, ["dragoon"]], ["cavalry", 2, ["lancer_knight"]]],
	},
	"frost6": {
		6: [["warrior", 2, ["paladin"]], ["spearman", 2, ["sentinel"]], ["archer", 2, ["trapper"]], ["mage", 2, ["pyromancer"]], ["spearman", 1], ["cavalry", 1]],
		7: [["warrior", 2, ["paladin"]], ["spearman", 2, ["sentinel"]], ["archer", 2, ["trapper"]], ["mage", 2, ["pyromancer"]], ["spearman", 1], ["duelist", 2, ["blademaster"]]],
		8: [["warrior", 3, ["paladin", "seraph_guard"]], ["spearman", 2, ["sentinel"]], ["archer", 2, ["trapper"]], ["mage", 2, ["pyromancer"]], ["spearman", 1], ["cavalry", 2, ["clockwork"]]],
		9: [["warrior", 3, ["paladin", "seraph_guard"]], ["archer", 3, ["trapper", "frost_ranger"]], ["spearman", 2, ["sentinel"]], ["mage", 2, ["pyromancer"]], ["spearman", 1], ["cavalry", 2, ["clockwork"]]],
		10: [["warrior", 3, ["paladin", "seraph_guard"]], ["archer", 3, ["trapper", "frost_ranger"]], ["mage", 3, ["pyromancer", "solar_archmage"]], ["spearman", 2, ["sentinel"]], ["spearman", 1], ["cavalry", 2, ["clockwork"]]],
	},
	"fire6": {
		6: [["warrior", 2, ["berserker"]], ["spearman", 2, ["dragoon"]], ["archer", 2], ["mage", 2, ["pyromancer"]], ["cavalry", 1], ["warrior", 1]],
		7: [["warrior", 2, ["berserker"]], ["spearman", 2, ["dragoon"]], ["archer", 2], ["mage", 2, ["pyromancer"]], ["duelist", 2], ["cavalry", 1]],
		8: [["warrior", 3, ["berserker", "blood_warlord"]], ["spearman", 2, ["dragoon"]], ["archer", 2], ["mage", 2, ["pyromancer"]], ["cavalry", 2, ["lancer_knight"]], ["warrior", 1]],
		9: [["warrior", 3, ["berserker", "blood_warlord"]], ["archer", 3, ["marksman", "sniper_lord"]], ["spearman", 2, ["dragoon"]], ["mage", 2, ["pyromancer"]], ["cavalry", 2, ["lancer_knight"]], ["warrior", 1]],
		10: [["warrior", 3, ["berserker", "blood_warlord"]], ["archer", 3, ["marksman", "sniper_lord"]], ["mage", 3, ["pyromancer", "solar_archmage"]], ["spearman", 2, ["dragoon"]], ["cavalry", 2, ["lancer_knight"]], ["warrior", 1]],
	},
}

func _init() -> void:
	var num_seeds := 200
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			num_seeds = maxi(1, int(arg.substr(8)))

	var board := BattleBoard.new()
	root.add_child(board)
	board._ready()
	board.reduce_flash = true

	var st: Dictionary = {"cleared": false, "breaches": 0}
	board.wave_cleared.connect(func(_is_boss: bool) -> void: st["cleared"] = true)
	board.shop_damaged.connect(func(d: int) -> void: st["breaches"] = int(st["breaches"]) + d)

	print("=== CLAWMANCER MONTE CARLO BALANCE SIM (seeds=%d, rune=0) ===" % num_seeds)
	print("Build  | Stage | Clear  | TTK p10 /  med  / p90  | AvgBreach")
	print("-------+-------+--------+------------------------+----------")

	var a1_base := _run_act(board, st, "A_base", [1, 2, 3, 4, 5], num_seeds)
	var a2_base := _run_act(board, st, "A_base", [6, 7, 8, 9, 10], num_seeds)
	var a2_claw := _run_act(board, st, "A_claw", [6, 7, 8, 9, 10], num_seeds)
	var a2_frost5 := _run_act(board, st, "frost5", [6, 7, 8, 9, 10], num_seeds)
	var a2_fire5 := _run_act(board, st, "fire5", [6, 7, 8, 9, 10], num_seeds)
	var a2_frost6 := _run_act(board, st, "frost6", [6, 7, 8, 9, 10], num_seeds)
	var a2_fire6 := _run_act(board, st, "fire6", [6, 7, 8, 9, 10], num_seeds)

	print("\n--- ACT RUN PASS RATES ---")
	print("A_base Act 1 (1-1..1-5): %.3f" % float(a1_base["run_pass"]))
	print("A_base Act 2 (2-1..2-5): %.3f" % float(a2_base["run_pass"]))
	print("A_claw Act 2 (2-1..2-5): %.3f" % float(a2_claw["run_pass"]))
	print("frost5 Act 2 (2-1..2-5): %.3f" % float(a2_frost5["run_pass"]))
	print("fire5  Act 2 (2-1..2-5): %.3f" % float(a2_fire5["run_pass"]))
	print("frost6 Act 2 (2-1..2-5): %.3f" % float(a2_frost6["run_pass"]))
	print("fire6  Act 2 (2-1..2-5): %.3f" % float(a2_fire6["run_pass"]))

	print("\n--- ACCEPTANCE GATES (P1-P11, W1) ---")
	var all_pass := true
	all_pass = _check_gate("P1  A_base Act1 wave clear >= 0.95", _all_waves_ge(a1_base, "clear", 0.95)) and all_pass
	all_pass = _check_gate("P2  A_base Act1 run pass >= 0.90", float(a1_base["run_pass"]) >= 0.90) and all_pass
	all_pass = _check_gate("P3  A_base Act1 TTK med in [36,55]", _all_waves_range(a1_base, "med", 36.0, 55.0)) and all_pass
	var w5_med := float((a1_base["waves"][5] as Dictionary)["med"])
	all_pass = _check_gate("P4  A_base 1-5 TTK med in [38,50] (%.1fs)" % w5_med, w5_med >= 38.0 and w5_med <= 50.0) and all_pass
	all_pass = _check_gate("P5  A_base Act2 wave clear in [0.30,0.65]", _all_waves_range(a2_base, "clear", 0.30, 0.65)) and all_pass
	all_pass = _check_gate("P6  A_base Act2 run pass <= 0.10", float(a2_base["run_pass"]) <= 0.10) and all_pass
	all_pass = _check_gate("P7  A_claw Act2 run pass in [0.50,0.75]", float(a2_claw["run_pass"]) >= 0.50 and float(a2_claw["run_pass"]) <= 0.75) and all_pass
	all_pass = _check_gate("P8  frost5 Act2 run pass in [0.55,0.80]", float(a2_frost5["run_pass"]) >= 0.55 and float(a2_frost5["run_pass"]) <= 0.80) and all_pass
	all_pass = _check_gate("P9  frost6 & fire6 Act2 clear >= 0.95", _all_waves_ge(a2_frost6, "clear", 0.95) and _all_waves_ge(a2_fire6, "clear", 0.95)) and all_pass
	all_pass = _check_gate("P10 frost6 & fire6 Act2 run >= 0.90", float(a2_frost6["run_pass"]) >= 0.90 and float(a2_fire6["run_pass"]) >= 0.90) and all_pass
	all_pass = _check_gate("P11 frost6 Act2 TTK med in [35,60]", _all_waves_range(a2_frost6, "med", 35.0, 60.0)) and all_pass
	var w1_fast := _any_wave_lt(a2_fire5, "med", 35.0) or _any_wave_lt(a2_fire6, "med", 35.0)
	print("W1  fire5/6 any wave TTK med < 35s: %s" % ("WARN" if w1_fast else "OK"))
	print("OVERALL GATES: %s" % ("PASS" if all_pass else "FAIL"))

	board.queue_free()
	PixelHeroArt.clear_cache()
	quit(0)

func _run_act(board: BattleBoard, st: Dictionary, build_name: String, waves: Array, num_seeds: int) -> Dictionary:
	var wave_data: Dictionary = {}
	for w in waves:
		wave_data[w] = {"clears": 0, "breaches": 0, "clear_ttks": [] as Array[float], "all_ttks": [] as Array[float]}

	var run_pass_cnt := 0
	var uid := 1
	for s in range(1, num_seeds + 1):
		seed(s)
		var run_breaches := 0
		var run_ok := true
		for w in waves:
			var wdef := GameData.get_wave(int(w))
			board.board_units.clear()
			var roster := _build_roster(build_name, int(w))
			for idx in range(roster.size()):
				var spec: Array = roster[idx]
				var u := _spawn_spec(uid, spec)
				uid += 1
				var lane_z: float = BattleBoard.LANE_ZS[idx % 3]
				var col_x: float = 3.2 if float(u["range"]) <= 2.4 else 1.4
				u["x"] = col_x
				u["z"] = lane_z
				u["home_x"] = col_x
				u["home_z"] = lane_z
				board.board_units.append(u)

			var syn := _calc_syn(board.board_units)
			st["cleared"] = false
			st["breaches"] = 0
			board.start_wave(int(w), syn, {})

			var elapsed := 0.0
			var dt := 0.05
			var max_t := float(wdef.get("time", 140.0)) + 25.0
			while board.wave_active and not bool(st["cleared"]) and int(st["breaches"]) < 3 and elapsed < max_t:
				board.step_battle(dt, syn, 1.0)
				elapsed += dt

			var b_cnt := int(st["breaches"])
			var cleared := bool(st["cleared"]) and b_cnt < 3
			run_breaches += b_cnt
			if not cleared:
				run_ok = false
			var wd: Dictionary = wave_data[w]
			wd["breaches"] = int(wd["breaches"]) + b_cnt
			(wd["all_ttks"] as Array[float]).append(elapsed)
			if cleared:
				wd["clears"] = int(wd["clears"]) + 1
				(wd["clear_ttks"] as Array[float]).append(elapsed)
			_cleanup_wave_nodes(board)

		if run_ok and run_breaches < 3:
			run_pass_cnt += 1

	var summary_waves: Dictionary = {}
	for w in waves:
		var wd: Dictionary = wave_data[w]
		var wdef := GameData.get_wave(int(w))
		var clear_rate := float(wd["clears"]) / float(num_seeds)
		var avg_b := float(wd["breaches"]) / float(num_seeds)
		var ttks: Array[float] = (wd["clear_ttks"] as Array[float]).duplicate()
		if ttks.is_empty():
			ttks = (wd["all_ttks"] as Array[float]).duplicate()
		ttks.sort()
		var p10 := _pct(ttks, 0.10)
		var med := _median(ttks)
		var p90 := _pct(ttks, 0.90)
		summary_waves[w] = {"clear": clear_rate, "p10": p10, "med": med, "p90": p90, "avg_breach": avg_b}
		print("%-6s | %-5s | %5.1f%% | %5.1f / %5.1f / %5.1f | %6.2f" % [
			build_name, str(wdef["stage_tag"]), clear_rate * 100.0, p10, med, p90, avg_b
		])

	return {"run_pass": float(run_pass_cnt) / float(num_seeds), "waves": summary_waves}

func _spawn_spec(uid: int, spec: Array) -> Dictionary:
	var base_id := str(spec[0])
	var star := int(spec[1])
	if spec.size() >= 3 and spec[2] is Array:
		var u := UnitOps.create_unit(uid, base_id, 1)
		for evo_id in (spec[2] as Array):
			UnitOps.apply_evolution(u, str(evo_id))
		return u
	return UnitOps.create_unit(uid, base_id, star)

func _build_roster(build_name: String, w: int) -> Array:
	if build_name != "A_base":
		var build_map: Dictionary = SIM_ROSTERS.get(build_name, {})
		return build_map.get(w, [])
	match w:
		1: return [["warrior", 1], ["archer", 1], ["spearman", 1]]
		2: return [["warrior", 1], ["spearman", 1], ["archer", 1], ["mage", 1]]
		3: return [["warrior", 2], ["spearman", 1], ["archer", 1], ["mage", 1]]
		4: return [["warrior", 2], ["archer", 2], ["spearman", 1], ["mage", 1], ["cavalry", 1]]
		5: return [["warrior", 2], ["archer", 2], ["mage", 2], ["spearman", 1], ["duelist", 1]]
		6: return [["warrior", 2], ["spearman", 2], ["archer", 2], ["mage", 2], ["cavalry", 1]]
		7: return [["warrior", 2], ["spearman", 2], ["archer", 2], ["mage", 2], ["duelist", 2]]
		8: return [["warrior", 3], ["spearman", 2], ["archer", 2], ["mage", 2], ["cavalry", 2]]
		9: return [["warrior", 3], ["archer", 3], ["spearman", 2], ["mage", 2], ["duelist", 2]]
		_: return [["warrior", 3], ["archer", 3], ["mage", 3], ["spearman", 2], ["cavalry", 2]]

func _calc_syn(units: Array[Dictionary]) -> Dictionary:
	var counts: Dictionary = {}
	var seen: Dictionary = {}
	for u in units:
		var uid_k := str(u["id"])
		if seen.has(uid_k):
			continue
		seen[uid_k] = true
		for t in u.get("tags", []):
			counts[t] = int(counts.get(t, 0)) + 1
	return counts

func _pct(sorted_arr: Array[float], p: float) -> float:
	if sorted_arr.is_empty():
		return 0.0
	var idx := clampi(int(round(p * float(sorted_arr.size() - 1))), 0, sorted_arr.size() - 1)
	return sorted_arr[idx]

func _median(sorted_arr: Array[float]) -> float:
	if sorted_arr.is_empty():
		return 0.0
	var n := sorted_arr.size()
	if n % 2 == 1:
		return sorted_arr[n / 2]
	return 0.5 * (sorted_arr[n / 2 - 1] + sorted_arr[n / 2])

func _all_waves_ge(act_res: Dictionary, key: String, thr: float) -> bool:
	var waves: Dictionary = act_res["waves"]
	for w in waves.keys():
		if float((waves[w] as Dictionary)[key]) < thr:
			return false
	return true

func _all_waves_range(act_res: Dictionary, key: String, lo: float, hi: float) -> bool:
	var waves: Dictionary = act_res["waves"]
	for w in waves.keys():
		var v := float((waves[w] as Dictionary)[key])
		if v < lo or v > hi:
			return false
	return true

func _any_wave_lt(act_res: Dictionary, key: String, thr: float) -> bool:
	var waves: Dictionary = act_res["waves"]
	for w in waves.keys():
		if float((waves[w] as Dictionary)[key]) < thr:
			return true
	return false

func _check_gate(label: String, ok: bool) -> bool:
	print("%-48s : %s" % [label, "PASS" if ok else "FAIL"])
	return ok

func _cleanup_wave_nodes(board: BattleBoard) -> void:
	board.enemies.clear()
	board.boss = {}
	board.projectiles.clear()
	for cd: Dictionary in board._active_collapses:
		var cr: Node3D = cd.get("root")
		if is_instance_valid(cr):
			cr.free()
	board._active_collapses.clear()
	for c in board.enemies_root.get_children():
		c.free()
	for c in board.fx_root.get_children():
		c.free()
