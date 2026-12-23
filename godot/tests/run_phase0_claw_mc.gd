extends SceneTree

## Phase 0 Jolt 3D Monte Carlo Verification Harness (120Hz production parity)
## Configure via env vars: MC_COND, MC_N, MC_HZ, MC_SEED

const STATE_IDLE := 0
const STATE_DESCEND := 1
const STATE_CLOSE := 2
const STATE_LIFT := 3
const STATE_TO_CHUTE := 4
const STATE_RELEASE := 5

const CEILING_Y := 2.68
const MIN_CABLE_LEN := 0.28

var _main: Node
var _claw: Node
var _rs: Node
var _tm: Node
var _sm: Node
var _pm: Node
var _eb: Node
var _phys_hz: int = 120
var _captured_count: int = 0
var _turn_finished: bool = false


func _initialize() -> void:
	await process_frame
	var cond_arg := OS.get_environment("MC_COND")
	if cond_arg.is_empty():
		cond_arg = "all"
	var n_str := OS.get_environment("MC_N")
	var n_pulls := int(n_str) if not n_str.is_empty() else 80
	var hz_str := OS.get_environment("MC_HZ")
	_phys_hz = int(hz_str) if not hz_str.is_empty() else 120
	var seed_str := OS.get_environment("MC_SEED")
	var base_seed := int(seed_str) if not seed_str.is_empty() else 5100

	Engine.physics_ticks_per_second = _phys_hz
	Engine.max_physics_steps_per_frame = 4 if _phys_hz >= 100 else 2
	ProjectSettings.set_setting("physics/jolt_physics_3d/simulation/velocity_steps", 10 if _phys_hz >= 100 else 6)
	ProjectSettings.set_setting("physics/jolt_physics_3d/simulation/position_steps", 4 if _phys_hz >= 100 else 2)

	_rs = root.get_node("/root/RunState")
	_tm = root.get_node("/root/TutorialManager")
	_sm = root.get_node("/root/SaveManager")
	_pm = root.get_node("/root/ProfileManager")
	_eb = root.get_node("/root/EventBus")

	_sm.meta["tutorial_done"] = true
	_pm.select_by_id("steam")

	var packed := load("res://scenes/Main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	await process_frame
	await process_frame
	_tm.skip_tutorial()
	_main.set_phase("CLAW")
	_claw = _main.claw_stage
	await physics_frame
	await physics_frame

	# Verify Bug 4: claw_part banking when mod_shop=false (must store safely, never open modal)
	_verify_bug4_claw_part_banking()

	_eb.prize_captured.connect(func(_info: Dictionary): _captured_count += 1)
	_eb.claw_turn_finished.connect(func(_cap: bool): _turn_finished = true)

	var conds: Array[String] = []
	match cond_arg:
		"phase0_core":
			conds = ["lv0_auto", "lv0_good", "lv0_perfect", "lv0_early", "grip1_good", "grip2_good", "grip3_good"]
		"swivel":
			conds = ["swivel0_auto", "swivel1_auto", "swivel2_auto"]
		"all":
			conds = ["lv0_auto", "lv0_good", "lv0_perfect", "lv0_early", "grip1_good", "grip2_good", "grip3_good", "swivel0_auto", "swivel1_auto", "swivel2_auto"]
		_:
			for part in cond_arg.split(","):
				if not part.strip_edges().is_empty():
					conds.append(part.strip_edges())

	var t0 := Time.get_ticks_msec()
	for idx in range(conds.size()):
		var cname := conds[idx]
		var res := await _run_condition(cname, n_pulls, base_seed + idx * 1000)
		_print_result(cname, res)

	var elapsed := float(Time.get_ticks_msec() - t0) / 1000.0
	print("PHASE0_MC_DONE elapsed=%.1fs hz=%d n=%d" % [elapsed, _phys_hz, n_pulls])
	_main.queue_free()
	await process_frame
	quit(0)


func _verify_bug4_claw_part_banking() -> void:
	var prev_pending: int = int(_rs.claw_parts_pending)
	_rs.claw_parts_pending = 0
	var mod_shop_enabled: bool = GameCatalog.feature_enabled("mod_shop")
	_rs.bank_claw_part()
	var after_bank: int = int(_rs.claw_parts_pending)
	var hud: Node = _main.hud
	var modal_vis: bool = hud._claw_part_modal != null and hud._claw_part_modal.visible
	var ok_disabled := (not mod_shop_enabled) and (after_bank == 1) and (not modal_vis)
	# Verify save snapshot preserves claw_parts_pending
	var snap: Dictionary = _rs.export_run_snapshot() if _rs.has_method("export_run_snapshot") else {"claw_parts_pending": _rs.claw_parts_pending}
	var ok_snap := int(snap.get("claw_parts_pending", 0)) == 1
	_rs.claw_parts_pending = prev_pending
	print("BUG4_CHECK mod_shop=%s banked=%d modal_vis=%s snap_ok=%s PASS=%s" % [
		str(mod_shop_enabled), after_bank, str(modal_vis), str(ok_snap), str(ok_disabled and ok_snap)
	])


func _apply_mods(mods: Dictionary) -> void:
	for k in _rs.claw_mods.keys():
		_rs.claw_mods[k] = 0
	for k in mods.keys():
		_rs.claw_mods[k] = int(mods[k])
	_claw.physics_rig.sync_mods()
	await physics_frame


func _step_seconds(sec: float) -> void:
	var ticks := int(round(sec * float(_phys_hz)))
	for _i in range(ticks):
		await physics_frame


func _pick_target_capsule(rng: RandomNumberGenerator) -> Dictionary:
	var caps: Array = _claw.spawner.get_capsules()
	var cands: Array[Dictionary] = []
	for e in caps:
		var rb: RigidBody3D = e.get("rb")
		if not is_instance_valid(rb):
			continue
		if String(e.get("phys_key", "")) != "capsule_standard":
			continue
		var p := rb.position
		if p.x < -0.32 and p.z > 0.22:
			continue
		if absf(p.x) > 0.92 or absf(p.z) > 0.80:
			continue
		cands.append(e)
	if cands.is_empty():
		return {}
	cands.sort_custom(func(a, b): return a["rb"].position.y > b["rb"].position.y)
	var top_k := mini(cands.size(), 5)
	return cands[rng.randi_range(0, top_k - 1)]


func _snap_claw(xz: Vector2) -> void:
	_claw.state = STATE_IDLE
	_claw.state_timer = 0.0
	_claw.trolley_pos = Vector3(xz.x, CEILING_Y, xz.y)
	_claw.trolley_vel = Vector3.ZERO
	_claw.input_move = Vector2.ZERO
	_claw.cable_len = MIN_CABLE_LEN
	_claw.physics_rig.set_descend_slip_mode(false)
	_claw.physics_rig.snap_to_trolley(_claw.trolley_pos, _claw.cable_len)
	await _step_seconds(0.18)


func _drive_trolley_to(target_xz: Vector2, max_sec: float = 2.0) -> void:
	var max_ticks := int(round(max_sec * float(_phys_hz)))
	for _i in range(max_ticks):
		var cur := Vector2(_claw.trolley_pos.x, _claw.trolley_pos.z)
		var diff := target_xz - cur
		if diff.length() <= 0.025:
			_claw.set_virtual_move(Vector2.ZERO)
			break
		var dir := diff.normalized()
		_claw.set_virtual_move(Vector2(dir.x, dir.y))
		await physics_frame
	_claw.set_virtual_move(Vector2.ZERO)
	await _step_seconds(0.12)


func _run_condition(cname: String, n_pulls: int, seed_val: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var mods := {}
	var mode := "auto"
	var aim_err_max := 0.025
	var use_travel := false

	match cname:
		"lv0_auto":
			mode = "auto"
		"lv0_good":
			mode = "good"
		"lv0_perfect":
			mode = "perfect"
		"lv0_early":
			mode = "early"
			aim_err_max = 0.16
		"grip1_good":
			mods = {"power_grip": 1}
			mode = "good"
		"grip2_good":
			mods = {"power_grip": 2}
			mode = "good"
		"grip3_good":
			mods = {"power_grip": 3}
			mode = "good"
		"swivel0_auto":
			mods = {"swivel": 0}
			mode = "auto"
			use_travel = true
		"swivel1_auto":
			mods = {"swivel": 1}
			mode = "auto"
			use_travel = true
		"swivel2_auto":
			mods = {"swivel": 2}
			mode = "auto"
			use_travel = true

	await _apply_mods(mods)

	var wins := 0
	var lift_drops := 0
	var carry_drops := 0
	var misses := 0
	var grade_hits := {"perfect": 0, "good": 0, "early": 0, "auto": 0}
	var sum_carry_sway := 0.0
	var carry_sway_samples := 0

	for i in range(n_pulls):
		if i % 4 == 0:
			seed(seed_val + i * 17)
			_claw.spawner.respawn_bin_capsules()
			await _step_seconds(0.35)

		var target := _pick_target_capsule(rng)
		if target.is_empty():
			seed(seed_val + i * 31)
			_claw.spawner.respawn_bin_capsules()
			await _step_seconds(0.35)
			target = _pick_target_capsule(rng)
			if target.is_empty():
				continue

		var trb: RigidBody3D = target["rb"]
		var ang := rng.randf_range(0.0, TAU)
		var rad := rng.randf_range(0.10, aim_err_max) if mode == "early" else rng.randf_range(0.0, aim_err_max)
		var aim_xz := Vector2(
			clampf(trb.position.x + cos(ang) * rad, -0.95, 0.95),
			clampf(trb.position.z + sin(ang) * rad, -0.82, 0.82)
		)

		if use_travel:
			await _snap_claw(Vector2(-0.65, 0.55))
			await _drive_trolley_to(aim_xz, 2.0)
		else:
			await _snap_claw(aim_xz)

		var brake_frac := rng.randf_range(0.15, 0.85)
		var brake_dy := rng.randf_range(0.45, 0.65) if mode == "early" else 0.0

		_rs.grabs_left = 10
		_claw.turn_time_left = 18.0
		_claw._turn_timer_active = false
		_claw.tilt_strikes = 0
		_claw.tilt_lock_timer = 0.0
		_captured_count = 0
		_turn_finished = false

		_claw.trigger_drop(false)

		var braked := false
		var peak_cap_y := trb.position.y if is_instance_valid(trb) else 0.3
		var carried_in_lift := false
		var carried_in_chute := false
		var pull_max_carry_sway := 0.0
		var max_ticks := int(round(10.0 * float(_phys_hz)))
		var tick := 0
		while not _turn_finished and tick < max_ticks:
			await physics_frame
			tick += 1
			var st: int = int(_claw.state)
			if st == STATE_DESCEND and not braked and mode != "auto":
				var ts: Dictionary = _claw.get_clamp_timing_state()
				if bool(ts.get("valid", false)):
					var cur_dy := float(ts.get("dy", 99.0))
					var p_half := float(ts.get("perfect_half", 0.12))
					var g_up := float(ts.get("good_up", 0.20))
					var should_brake := false
					if mode == "early" and cur_dy <= brake_dy:
						should_brake = true
					elif mode == "good":
						var target_g := lerpf(p_half + 0.004, g_up - 0.004, brake_frac)
						if bool(ts.get("in_good", false)) and not bool(ts.get("in_perfect", false)) and cur_dy <= target_g:
							should_brake = true
					elif mode == "perfect":
						var target_p := lerpf(p_half * 0.35, p_half * 0.92, brake_frac)
						if bool(ts.get("in_perfect", false)) and cur_dy <= target_p:
							should_brake = true
					if should_brake:
						braked = true
						_claw.trigger_drop(false)

			if is_instance_valid(trb):
				peak_cap_y = maxf(peak_cap_y, trb.position.y)
			if st == STATE_LIFT:
				if is_instance_valid(trb) and trb.position.y > 0.72:
					carried_in_lift = true
			elif st == STATE_TO_CHUTE:
				var hub: RigidBody3D = _claw.physics_rig.claw_hub
				var sway := Vector2(hub.position.x - _claw.trolley_pos.x, hub.position.z - _claw.trolley_pos.z).length()
				pull_max_carry_sway = maxf(pull_max_carry_sway, sway)
				if is_instance_valid(trb) and trb.position.y > 1.25:
					carried_in_chute = true

		if pull_max_carry_sway > 0.0:
			sum_carry_sway += pull_max_carry_sway
			carry_sway_samples += 1

		var g := String(_claw._clamp_timing_grade)
		if g.is_empty():
			grade_hits["auto"] += 1
		elif grade_hits.has(g):
			grade_hits[g] += 1

		if _captured_count > 0:
			wins += 1
		elif carried_in_chute:
			carry_drops += 1
		elif carried_in_lift or peak_cap_y > 0.62:
			lift_drops += 1
		else:
			misses += 1

	return {
		"n": n_pulls,
		"wins": wins,
		"lift_drops": lift_drops,
		"carry_drops": carry_drops,
		"misses": misses,
		"grades": grade_hits,
		"avg_carry_sway": (sum_carry_sway / float(maxi(carry_sway_samples, 1))),
	}


func _wilson_ci(k: int, n: int) -> Vector2:
	if n <= 0:
		return Vector2.ZERO
	var p := float(k) / float(n)
	var z := 1.96
	var z2 := z * z
	var denom := 1.0 + z2 / float(n)
	var center := (p + z2 / (2.0 * float(n))) / denom
	var half := (z * sqrt((p * (1.0 - p) + z2 / (4.0 * float(n))) / float(n))) / denom
	return Vector2(maxf(0.0, center - half) * 100.0, minf(1.0, center + half) * 100.0)


func _print_result(cname: String, r: Dictionary) -> void:
	var n := int(r["n"])
	var w := int(r["wins"])
	var rate := 100.0 * float(w) / float(maxi(n, 1))
	var ci := _wilson_ci(w, n)
	var ld := 100.0 * float(r["lift_drops"]) / float(maxi(n, 1))
	var cd := 100.0 * float(r["carry_drops"]) / float(maxi(n, 1))
	var ms := 100.0 * float(r["misses"]) / float(maxi(n, 1))
	print("MC_ROW cond=%-14s n=%3d wins=%3d rate=%5.1f%% ci95=[%4.1f,%4.1f] lift_drop=%4.1f%% carry_drop=%4.1f%% miss=%4.1f%% carry_sway=%.3fm grades=%s" % [
		cname, n, w, rate, ci.x, ci.y, ld, cd, ms, float(r["avg_carry_sway"]), JSON.stringify(r["grades"])
	])
