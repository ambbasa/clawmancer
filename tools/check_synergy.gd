extends SceneTree

var _errors: Array[String] = []

func _init() -> void:
	seed(101)
	var board := BattleBoard.new()
	root.add_child(board)
	board._ready()
	board.reduce_flash = true

	_test_synergy_mods(board)
	_test_unit_tags_and_clockwork()
	_test_frost4_freeze(board)
	_test_arcane_shield_and_trapper_slow(board)
	_test_rune_disabled(board)

	_cleanup_wave_nodes(board)
	board.queue_free()
	PixelHeroArt.clear_cache()

	if _errors.is_empty():
		print("SYNERGY OK")
		quit(0)
		return
	for e in _errors:
		printerr("SYNERGY FAIL: ", e)
	quit(1)

func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)

func _assert_near(actual: float, expected: float, tol: float, msg: String) -> void:
	if absf(actual - expected) > tol:
		_errors.append("%s (got %.4f, expected %.4f)" % [msg, actual, expected])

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

func _test_synergy_mods(board: BattleBoard) -> void:
	var m0 := board._compute_synergy_mods({})
	_assert_near(float(m0["mag_syn"]), 1.0, 0.001, "Flame 0 mag_syn")
	_assert_near(float(m0["core_dmg_mult"]), 1.0, 0.001, "Flame 0 core_dmg_mult")
	_assert_near(float(m0["frost_slow"]), 1.0, 0.001, "Frost 0")
	_assert_true(not bool(m0["frost_freeze"]), "Frost 0 freeze off")
	_assert_near(float(m0["arcane_skill"]), 1.0, 0.001, "Arcane 0")
	_assert_near(float(m0["dark_ls"]), 0.0, 0.001, "Dark 0")

	for pair in [[2, 1.12], [3, 1.22], [4, 1.32]]:
		var tier := int(pair[0])
		var expected := float(pair[1])
		var fm := board._compute_synergy_mods({"화염": tier})
		_assert_near(float(fm["mag_syn"]), expected, 0.001, "Flame %d mag_syn" % tier)
		_assert_near(float(fm["core_dmg_mult"]), expected, 0.001, "Flame %d core_dmg_mult" % tier)

	var f2 := board._compute_synergy_mods({"빙결": 2})
	_assert_near(float(f2["frost_slow"]), 0.82, 0.001, "Frost 2 slow")
	_assert_true(not bool(f2["frost_freeze"]), "Frost 2 freeze off")
	var f3 := board._compute_synergy_mods({"빙결": 3})
	_assert_near(float(f3["frost_slow"]), 0.70, 0.001, "Frost 3 slow")
	_assert_true(not bool(f3["frost_freeze"]), "Frost 3 freeze off")
	var f4 := board._compute_synergy_mods({"빙결": 4})
	_assert_near(float(f4["frost_slow"]), 0.62, 0.001, "Frost 4 slow")
	_assert_true(bool(f4["frost_freeze"]), "Frost 4 freeze on")

	_assert_near(float(board._compute_synergy_mods({"비전": 2})["arcane_skill"]), 1.18, 0.001, "Arcane 2")
	_assert_near(float(board._compute_synergy_mods({"비전": 3})["arcane_skill"]), 1.36, 0.001, "Arcane 3")

	_assert_near(float(board._compute_synergy_mods({"암흑": 3})["dark_ls"]), 0.0, 0.001, "Dark 3")
	_assert_near(float(board._compute_synergy_mods({"암흑": 4})["dark_ls"]), 0.12, 0.001, "Dark 4")

func _test_unit_tags_and_clockwork() -> void:
	var sp := UnitOps.create_unit(1, "spearman", 1)
	_assert_true((sp.get("tags", []) as Array).has("빙결"), "spearman has 빙결 tag")

	var tr := UnitOps.create_unit(2, "archer", 1)
	UnitOps.apply_evolution(tr, "trapper")
	_assert_true((tr.get("tags", []) as Array).has("빙결"), "trapper has 빙결 tag")
	_assert_near(float(GameData.get_unit("trapper").get("frost_slow_t", 0.0)), 1.5, 0.001, "trapper frost_slow_t")

	var clk := UnitOps.create_unit(3, "cavalry", 1)
	UnitOps.apply_evolution(clk, "clockwork")
	_assert_true(clk.get("tags", []) == ["기계", "빙결"], "clockwork tags")
	_assert_true(str(GameData.get_unit(str(clk["id"])).get("desc", "")) == "냉각 태엽 궤도 + 아군 전체 가속", "clockwork desc")

	var se := UnitOps.create_unit(4, "spearman", 1)
	UnitOps.apply_evolution(se, "sentinel")
	var frost_cnt := 0
	for u in [sp, se, tr, clk]:
		if (u.get("tags", []) as Array).has("빙결"):
			frost_cnt += 1
	_assert_true(frost_cnt == 4, "4 Frost units trigger tier 4")

func _test_frost4_freeze(board: BattleBoard) -> void:
	board.board_units.clear()
	var anchor := UnitOps.create_unit(10, "warrior", 1)
	anchor["x"] = -6.0
	anchor["z"] = 0.0
	anchor["home_x"] = -6.0
	anchor["home_z"] = 0.0
	anchor["hp"] = 99999
	anchor["max_hp"] = 99999
	board.board_units.append(anchor)

	var syn := {"빙결": 4}
	board.start_wave(1, syn, {})
	anchor["sealed_t"] = 99.0
	var dt := 0.05
	var t := 0.0
	while board.enemies.is_empty() and t < 2.0:
		board.step_battle(dt, syn, 1.0)
		t += dt
	_assert_true(not board.enemies.is_empty(), "Frost 4 test spawned enemy")
	if board.enemies.is_empty():
		return

	var tracked: Dictionary = board.enemies[0]
	var initial_x := float(tracked["x"])
	var froze_at := -1.0
	var frozen_x := 0.0
	var frozen_dur := 0.0
	var moved_while_frozen := false
	var resumed := false

	while t < 5.5:
		board.step_battle(dt, syn, 1.0)
		t += dt
		if int(tracked["hp"]) <= 0 or not board.enemies.has(tracked):
			break
		var ex := float(tracked["x"])
		var ft := float(tracked.get("stun_t", 0.0))
		if froze_at < 0.0 and ft > 0.0:
			froze_at = t
			frozen_x = ex
			_assert_true(frozen_x < initial_x - 0.5, "Enemy walked before Frost 4 freeze")
		if froze_at >= 0.0 and ft > 0.0:
			frozen_dur += dt
			if absf(ex - frozen_x) > 0.002:
				moved_while_frozen = true
		elif froze_at >= 0.0 and absf(ex - frozen_x) <= 0.002:
			frozen_dur += dt
		elif froze_at >= 0.0 and ex < frozen_x - 0.1:
			resumed = true
			break

	_assert_true(froze_at >= 2.8 and froze_at <= 3.3, "Frost 4 froze near 3.0s (at %.2fs)" % froze_at)
	_assert_true(not moved_while_frozen, "Enemy stayed still while Frost 4 frozen")
	_assert_true(frozen_dur >= 0.90 and frozen_dur <= 1.15, "Frost 4 freeze lasted ~1.0s (%.2fs)" % frozen_dur)
	_assert_true(resumed, "Enemy resumed moving after Frost 4 freeze")

func _test_arcane_shield_and_trapper_slow(board: BattleBoard) -> void:
	for pair in [[0, 90], [2, 106], [3, 122]]:
		var tier := int(pair[0])
		var expected_shield := int(pair[1])
		board.board_units.clear()
		var tank := UnitOps.create_unit(20 + tier, "cavalry", 1)
		tank["x"] = 3.2
		tank["z"] = 0.0
		tank["home_x"] = 3.2
		tank["home_z"] = 0.0
		board.board_units.append(tank)

		var syn := {"비전": tier} if tier > 0 else {}
		board.start_wave(1, syn, {})
		board.spawn_queue.clear()
		board.enemies.clear()
		tank["shield"] = 0
		tank["skill_t"] = 0.01
		board.enemies.append({
			"type": "dust", "x": 3.8, "z": 0.0,
			"hp": 9999, "max_hp": 9999, "elite": false,
			"spd": 0.0, "dmg": 0, "range": 0.8,
			"atk_t": 9.9, "skill": "none", "wobble": 0.0, "node": null,
		})
		board.step_battle(0.05, syn, 1.0)
		_assert_true(int(tank["shield"]) == expected_shield, "Arcane %d shield=%d (got %d)" % [tier, expected_shield, int(tank["shield"])])

	board.board_units.clear()
	var trapper := UnitOps.create_unit(30, "archer", 1)
	UnitOps.apply_evolution(trapper, "trapper")
	trapper["x"] = 1.4
	trapper["z"] = 0.0
	trapper["home_x"] = 1.4
	trapper["home_z"] = 0.0
	board.board_units.append(trapper)
	board.start_wave(1, {}, {})
	board.spawn_queue.clear()
	board.enemies.clear()
	trapper["skill_t"] = 0.01
	var dummy := {
		"type": "dust", "x": 5.0, "z": 0.0,
		"hp": 9999, "max_hp": 9999, "elite": false,
		"spd": 0.0, "dmg": 0, "range": 0.8,
		"atk_t": 9.9, "skill": "none", "wobble": 0.0, "node": null,
	}
	board.enemies.append(dummy)
	var slow_seen := 0.0
	for _i in range(40):
		board.step_battle(0.05, {}, 1.0)
		slow_seen = maxf(slow_seen, float(dummy.get("slow_t", 0.0)))
		if slow_seen >= 1.4:
			break
	_assert_true(slow_seen >= 1.4 and slow_seen <= 1.55, "Trapper triple applies frost_slow_t=1.5 (got %.2f)" % slow_seen)

func _test_rune_disabled(board: BattleBoard) -> void:
	board.board_units.clear()
	var u := UnitOps.create_unit(40, "warrior", 1)
	u["x"] = 3.2
	u["z"] = 0.0
	u["home_x"] = 3.2
	u["home_z"] = 0.0
	board.board_units.append(u)
	var base_hp := int(u["max_hp"])
	board.start_wave(1, {}, {"hp_mult": 2.0, "dps_mult": 2.0, "aspd_mult": 2.0})
	_assert_true(int(u["hp"]) == base_hp, "Rune HP bonus disabled (got %d, expected %d)" % [int(u["hp"]), base_hp])
	_assert_near(board._meta_dps_mult, 1.0, 0.001, "Rune DPS bonus disabled")
	_assert_near(board._meta_aspd_mult, 1.0, 0.001, "Rune ASPD bonus disabled")
