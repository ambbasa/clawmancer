extends SceneTree

## Phase 1 Comprehensive Jolt 3D Monte Carlo Harness (120Hz production parity)
## Tests ALL 6 claw mods, 4 capsule types, Mid/Max-mod caps (85-90%), and Acts 1-4 difficulty.
## Configure via env vars: MC_GROUP (mods|matrix), MC_N (default 64), MC_HZ (default 120)

const STATE_IDLE := 0
const STATE_DESCEND := 1
const STATE_CLOSE := 2
const STATE_LIFT := 3
const STATE_TO_CHUTE := 4
const STATE_RELEASE := 5

const CEILING_Y := 2.68
const MIN_CABLE_LEN := 0.28

const MID_MODS := {"power_grip": 1, "l_hook": 1, "swivel": 1, "magnet_coil": 1}
const MAX_MODS := {"power_grip": 3, "l_hook": 2, "magnet_coil": 3, "chaos_shockwave": 3, "swivel": 2, "precision_laser": 3}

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
	var grp := OS.get_environment("MC_GROUP")
	if grp.is_empty():
		grp = "mods"
	var n_str := OS.get_environment("MC_N")
	var n_pulls := int(n_str) if not n_str.is_empty() else 64
	var hz_str := OS.get_environment("MC_HZ")
	_phys_hz = int(hz_str) if not hz_str.is_empty() else 120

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

	_eb.prize_captured.connect(func(_info: Dictionary): _captured_count += 1)
	_eb.claw_turn_finished.connect(func(_cap: bool): _turn_finished = true)

	var specs: Array[Dictionary] = []
	if grp == "maxcheck":
		specs = [
			{"name": "max_std_perf", "act": 1, "cap": "capsule_standard", "mode": "perfect", "mods": MAX_MODS},
			{"name": "max_metal_g", "act": 1, "cap": "capsule_metal_hex", "mode": "good", "mods": MAX_MODS},
			{"name": "max_metal_perf", "act": 1, "cap": "capsule_metal_hex", "mode": "perfect", "mods": MAX_MODS},
		]
	elif grp == "mods":
		specs = [
			{"name": "lhook0_ring_g", "act": 1, "cap": "capsule_ring", "mode": "good", "mods": {}},
			{"name": "lhook2_ring_g", "act": 1, "cap": "capsule_ring", "mode": "good", "mods": {"l_hook": 2}},
			{"name": "mag0_metal_g", "act": 1, "cap": "capsule_metal_hex", "mode": "good", "mods": {}},
			{"name": "mag3_metal_g", "act": 1, "cap": "capsule_metal_hex", "mode": "good", "mods": {"magnet_coil": 3}},
			{"name": "chaos0_std_g", "act": 1, "cap": "capsule_standard", "mode": "good", "mods": {}},
			{"name": "chaos3_std_g", "act": 1, "cap": "capsule_standard", "mode": "good", "mods": {"chaos_shockwave": 3}},
			{"name": "laser3_std_g", "act": 1, "cap": "capsule_standard", "mode": "good", "mods": {"precision_laser": 3}},
		]
	else:
		specs = [
			{"name": "lv0_std_g", "act": 1, "cap": "capsule_standard", "mode": "good", "mods": {}},
			{"name": "lv0_ring_g", "act": 1, "cap": "capsule_ring", "mode": "good", "mods": {}},
			{"name": "lv0_tumb_g", "act": 1, "cap": "capsule_tumbler", "mode": "good", "mods": {}},
			{"name": "lv0_metal_g", "act": 1, "cap": "capsule_metal_hex", "mode": "good", "mods": {}},
			{"name": "mid_std_g", "act": 1, "cap": "capsule_standard", "mode": "good", "mods": MID_MODS},
			{"name": "max_std_perf", "act": 1, "cap": "capsule_standard", "mode": "perfect", "mods": MAX_MODS},
			{"name": "max_metal_g", "act": 1, "cap": "capsule_metal_hex", "mode": "good", "mods": MAX_MODS},
			{"name": "max_metal_perf", "act": 1, "cap": "capsule_metal_hex", "mode": "perfect", "mods": MAX_MODS},
			{"name": "act3_mid_std_g", "act": 3, "cap": "capsule_standard", "mode": "good", "mods": MID_MODS},
			{"name": "act4_mid_std_g", "act": 4, "cap": "capsule_standard", "mode": "good", "mods": MID_MODS},
		]

	var t0 := Time.get_ticks_msec()
	for idx in range(specs.size()):
		var sp: Dictionary = specs[idx]
		var res := await _run_spec(sp, n_pulls, 7100 + idx * 1000)
		_print_result(String(sp["name"]), res)

	var elapsed := float(Time.get_ticks_msec() - t0) / 1000.0
	print("PHASE1_MC_DONE group=%s elapsed=%.1fs hz=%d n=%d" % [grp, elapsed, _phys_hz, n_pulls])
	_main.queue_free()
	await process_frame
	quit(0)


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


func _pick_target_by_key(rng: RandomNumberGenerator, pkey: String) -> Dictionary:
	var caps: Array = _claw.spawner.get_capsules()
	var cands: Array[Dictionary] = []
	for e in caps:
		var rb: RigidBody3D = e.get("rb")
		if not is_instance_valid(rb):
			continue
		if String(e.get("phys_key", "")) != pkey:
			continue
		var p := rb.position
		if p.x < -0.32 and p.z > 0.22:
			continue
		if absf(p.x) > 0.94 or absf(p.z) > 0.82:
			continue
		cands.append(e)
	if cands.is_empty():
		return {}
	cands.sort_custom(func(a, b): return a["rb"].position.y > b["rb"].position.y)
	var top_k := mini(cands.size(), 4)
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
	await _step_seconds(0.16)


func _run_spec(sp: Dictionary, n_pulls: int, seed_val: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	_rs.current_act = int(sp["act"])
	var pkey := String(sp["cap"])
	var mode := String(sp["mode"])
	await _apply_mods(sp["mods"])

	var wins := 0
	var double_caps := 0
	var lift_drops := 0
	var carry_drops := 0
	var misses := 0

	for i in range(n_pulls):
		if i % 3 == 0:
			seed(seed_val + i * 19)
			_claw.spawner.respawn_bin_capsules()
			await _step_seconds(0.32)

		var target := _pick_target_by_key(rng, pkey)
		if target.is_empty():
			seed(seed_val + i * 37)
			_claw.spawner.respawn_bin_capsules()
			await _step_seconds(0.32)
			target = _pick_target_by_key(rng, pkey)
			if target.is_empty():
				continue

		var trb: RigidBody3D = target["rb"]
		var ang := rng.randf_range(0.0, TAU)
		# Realistic human aim jitter (0..0.032m; precision_laser tightens slightly to 0..0.020m)
		var laser_lv: int = int(_rs.get_mod_level("precision_laser"))
		var aim_max := 0.020 if laser_lv >= 1 else 0.032
		var rad := rng.randf_range(0.0, aim_max)
		var aim_xz := Vector2(
			clampf(trb.position.x + cos(ang) * rad, -0.95, 0.95),
			clampf(trb.position.z + sin(ang) * rad, -0.82, 0.82)
		)
		await _snap_claw(aim_xz)

		var brake_frac := rng.randf_range(0.15, 0.85)
		_rs.grabs_left = 10
		_claw.turn_time_left = 18.0
		_claw._turn_timer_active = false
		_claw.tilt_strikes = 0
		_claw.tilt_lock_timer = 0.0
		_captured_count = 0
		_turn_finished = false

		_claw.trigger_drop(false)

		var braked := false
		var peak_y := trb.position.y if is_instance_valid(trb) else 0.3
		var in_lift := false
		var in_chute := false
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
					if mode == "good":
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
				peak_y = maxf(peak_y, trb.position.y)
			if st == STATE_LIFT and is_instance_valid(trb) and trb.position.y > 0.72:
				in_lift = true
			elif st == STATE_TO_CHUTE and is_instance_valid(trb) and trb.position.y > 1.25:
				in_chute = true

		if _captured_count > 0:
			wins += 1
			if _captured_count >= 2:
				double_caps += 1
		elif in_chute:
			carry_drops += 1
		elif in_lift or peak_y > 0.62:
			lift_drops += 1
		else:
			misses += 1

	return {
		"n": n_pulls,
		"wins": wins,
		"double_caps": double_caps,
		"lift_drops": lift_drops,
		"carry_drops": carry_drops,
		"misses": misses,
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
	print("P1_ROW cond=%-15s n=%3d wins=%3d rate=%5.1f%% ci95=[%4.1f,%4.1f] dbl=%2d lift_drop=%4.1f%% carry_drop=%4.1f%% miss=%4.1f%%" % [
		cname, n, w, rate, ci.x, ci.y, int(r["double_caps"]), ld, cd, ms
	])
