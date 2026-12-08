extends SceneTree

# Headless 10-stage combat balance simulator for Clawmancer.
# Usage: Godot_v4.7.2-stable_win64_console.exe --headless --path godot --script ../tools/sim_balance.gd

func _init() -> void:
	seed(42)
	var board := BattleBoard.new()
	root.add_child(board)
	board._ready()
	board.reduce_flash = true

	var meta := MetaState.new()
	print("=== CLAWMANCER 10-STAGE BALANCE SIMULATION ===")
	print("Stage | Result | TTK(s) | Breach | Alive/Total | BossHP")
	print("------+--------+--------+--------+-------------+-------")

	var uid := 1
	var pass_count := 0
	for w in range(1, GameData.WAVES.size() + 1):
		var wdef := GameData.get_wave(w)
		board.board_units.clear()
		var roster := _build_expected_roster(w)
		for idx in range(roster.size()):
			var spec: Dictionary = roster[idx]
			var u := UnitOps.create_unit(uid, str(spec["id"]), int(spec["star"]))
			uid += 1
			var lane_z: float = BattleBoard.LANE_ZS[idx % 3]
			var col_x: float = 3.2 if float(u["range"]) <= 2.4 else 1.4
			u["x"] = col_x; u["z"] = lane_z
			u["home_x"] = col_x; u["home_z"] = lane_z
			board.board_units.append(u)
		board.rebuild_unit_meshes()

		var st := {"cleared": false, "breaches": 0}
		var on_clear := func(_is_boss: bool): st["cleared"] = true
		var on_dmg := func(d: int): st["breaches"] = int(st["breaches"]) + d
		board.wave_cleared.connect(on_clear)
		board.shop_damaged.connect(on_dmg)

		var syn := _calc_syn(board.board_units)
		board.start_wave(w, syn, meta.get_rune_bonuses())
		var elapsed := 0.0
		var dt := 0.05
		var max_t := float(wdef.get("time", 140.0)) + 25.0
		while board.wave_active and not bool(st["cleared"]) and int(st["breaches"]) < 3 and elapsed < max_t:
			board.step_battle(dt, syn, 1.0)
			elapsed += dt

		board.wave_cleared.disconnect(on_clear)
		board.shop_damaged.disconnect(on_dmg)

		var alive_n := 0
		for u in board.board_units:
			if int(u["hp"]) > 0:
				alive_n += 1
		var status := "CLEAR" if (bool(st["cleared"]) and int(st["breaches"]) < 3) else "FAIL "
		if status == "CLEAR":
			pass_count += 1
		var boss_hp := "-" if board.boss.is_empty() else ("%d/%d" % [maxi(0, int(board.boss["hp"])), int(board.boss["max_hp"])])
		print("%-5s | %s  | %6.1f | %6d | %5d/%-5d | %s" % [
			str(wdef["stage_tag"]), status, elapsed, int(st["breaches"]), alive_n, board.board_units.size(), boss_hp
		])

	print("----------------------------------------------")
	print("SUMMARY: %d/%d stages cleared with expected progression rosters." % [pass_count, GameData.WAVES.size()])
	board.queue_free()
	PixelHeroArt.clear_cache()
	quit(0)

func _build_expected_roster(w: int) -> Array[Dictionary]:
	match w:
		1:
			return [{"id": "warrior", "star": 1}, {"id": "archer", "star": 1}, {"id": "spearman", "star": 1}]
		2:
			return [{"id": "warrior", "star": 1}, {"id": "spearman", "star": 1}, {"id": "archer", "star": 1}, {"id": "mage", "star": 1}]
		3:
			return [{"id": "warrior", "star": 2}, {"id": "spearman", "star": 1}, {"id": "archer", "star": 1}, {"id": "mage", "star": 1}]
		4:
			return [{"id": "warrior", "star": 2}, {"id": "archer", "star": 2}, {"id": "spearman", "star": 1}, {"id": "mage", "star": 1}, {"id": "cavalry", "star": 1}]
		5:
			return [{"id": "warrior", "star": 2}, {"id": "archer", "star": 2}, {"id": "mage", "star": 2}, {"id": "spearman", "star": 1}, {"id": "duelist", "star": 1}]
		6:
			return [{"id": "warrior", "star": 2}, {"id": "spearman", "star": 2}, {"id": "archer", "star": 2}, {"id": "mage", "star": 2}, {"id": "cavalry", "star": 1}]
		7:
			return [{"id": "warrior", "star": 2}, {"id": "spearman", "star": 2}, {"id": "archer", "star": 2}, {"id": "mage", "star": 2}, {"id": "duelist", "star": 2}]
		8:
			return [{"id": "warrior", "star": 3}, {"id": "spearman", "star": 2}, {"id": "archer", "star": 2}, {"id": "mage", "star": 2}, {"id": "cavalry", "star": 2}]
		9:
			return [{"id": "warrior", "star": 3}, {"id": "archer", "star": 3}, {"id": "spearman", "star": 2}, {"id": "mage", "star": 2}, {"id": "duelist", "star": 2}]
		_:
			return [{"id": "warrior", "star": 3}, {"id": "archer", "star": 3}, {"id": "mage", "star": 3}, {"id": "spearman", "star": 2}, {"id": "cavalry", "star": 2}]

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
