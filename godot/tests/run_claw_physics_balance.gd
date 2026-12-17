extends SceneTree

## Clawmancer Jolt 3D Claw Physics Balance & Telemetry Harness (v2)
## Runs the REAL Main.tscn -> ClawStage -> ClawPhysicsRig -> ClawPrizeSpawner Jolt physics
## without altering production code, logging per-pull physical metrics to JSONL.

const STATE_IDLE := 0
const STATE_DESCEND := 1
const STATE_CLOSE := 2
const STATE_LIFT := 3
const STATE_TO_CHUTE := 4
const STATE_RELEASE := 5

const BIN_W := 2.45
const BIN_D := 2.20
const BIN_H := 2.82
const CEILING_Y := 2.68
const MIN_CABLE_LEN := 0.28
const MAX_CABLE_LEN := 2.13
const CHUTE_POS := Vector3(-0.82, 2.68, 0.70)
const CHUTE_XZ := Vector2(-0.82, 0.70)
const WALL1_CENTER := Vector3(-0.44, 0.36, 0.72)
const WALL1_HALF := Vector3(0.0225, 0.26, 0.38)
const WALL2_CENTER := Vector3(-0.84, 0.36, 0.34)
const WALL2_HALF := Vector3(0.40, 0.26, 0.0225)

var _main: Node
var _claw: Node
var _rs: Node
var _tm: Node
var _sm: Node
var _pm: Node
var _eb: Node
var _out_file: FileAccess
var _phys_hz: int = 120
var _vsteps: int = 10
var _psteps: int = 4
var _captured_events: Array[Dictionary] = []
var _turn_finished_flag: bool = false
var _turn_captured_flag: bool = false


func _initialize() -> void:
	await process_frame
	var args := _parse_args()
	var suite := String(args.get("suite", "A"))
	var out_path := String(args.get("out", "/tmp/claw_balance.jsonl"))
	_phys_hz = int(args.get("hz", "120"))
	_vsteps = int(args.get("vsteps", "10"))
	_psteps = int(args.get("psteps", "4"))
	var limit := int(args.get("limit", "0"))
	var profile_id := String(args.get("profile", "steam"))

	Engine.physics_ticks_per_second = _phys_hz
	Engine.max_physics_steps_per_frame = 4 if _phys_hz >= 100 else 2
	ProjectSettings.set_setting("physics/jolt_physics_3d/simulation/velocity_steps", _vsteps)
	ProjectSettings.set_setting("physics/jolt_physics_3d/simulation/position_steps", _psteps)

	_rs = root.get_node("/root/RunState")
	_tm = root.get_node("/root/TutorialManager")
	_sm = root.get_node("/root/SaveManager")
	_pm = root.get_node("/root/ProfileManager")
	_eb = root.get_node("/root/EventBus")

	_sm.meta["tutorial_done"] = true
	_pm.select_by_id(profile_id)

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

	_eb.prize_captured.connect(_on_prize_captured)
	_eb.claw_turn_finished.connect(_on_turn_finished)

	_out_file = FileAccess.open(out_path, FileAccess.WRITE)
	if _out_file == null:
		push_error("Cannot open output file: %s" % out_path)
		quit(2)
		return

	var t0 := Time.get_ticks_msec()
	var count := 0
	match suite:
		"A":
			count = await _run_suite_a(18, limit)
		"B":
			count = await _run_suite_b(75, limit)
		"C":
			count = await _run_suite_c(limit)
		"D":
			count = await _run_suite_d(12, limit)
		_:
			push_error("Unknown suite: %s" % suite)
			quit(3)
			return

	_out_file.flush()
	_out_file.close()
	var elapsed := float(Time.get_ticks_msec() - t0) / 1000.0
	print("BALANCE_SUITE_%s_DONE: pulls=%d hz=%d vsteps=%d psteps=%d elapsed=%.2fs out=%s" % [suite, count, _phys_hz, _vsteps, _psteps, elapsed, out_path])
	_main.queue_free()
	await process_frame
	quit(0)


func _parse_args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		var s := String(a).trim_prefix("--")
		var parts := s.split("=", true, 1)
		if parts.size() == 2:
			d[parts[0]] = parts[1]
		elif parts.size() == 1:
			d[parts[0]] = "1"
	return d


func _on_prize_captured(info: Dictionary) -> void:
	_captured_events.append(info)


func _on_turn_finished(captured: bool) -> void:
	_turn_finished_flag = true
	_turn_captured_flag = captured


func _step_seconds(sec: float) -> void:
	var ticks := int(round(sec * float(_phys_hz)))
	for _i in range(ticks):
		await physics_frame


func _apply_mods(mods: Dictionary) -> void:
	for k in _rs.claw_mods.keys():
		_rs.claw_mods[k] = 0
	for k in mods.keys():
		_rs.claw_mods[k] = int(mods[k])
	_claw.physics_rig.sync_mods()
	await physics_frame


func _setup_single_capsule(pkey: String, cap_xz: Vector2, seed_val: int) -> Dictionary:
	seed(seed_val)
	_claw.spawner.respawn_bin_capsules()
	var kept: Dictionary = {}
	var caps: Array = _claw.spawner.get_capsules()
	for i in range(caps.size() - 1, -1, -1):
		var entry: Dictionary = caps[i]
		if kept.is_empty() and String(entry.get("phys_key", "")) == pkey:
			kept = entry
		else:
			var rb: RigidBody3D = entry["rb"]
			if is_instance_valid(rb):
				_claw.unregister_body(rb)
				rb.queue_free()
			caps.remove_at(i)
	if kept.is_empty():
		return {}
	var rb: RigidBody3D = kept["rb"]
	var cap_r := float(kept.get("radius", 0.19))
	rb.position = Vector3(cap_xz.x, 0.12 + cap_r + 0.008, cap_xz.y)
	rb.rotation = Vector3(0.0, float((seed_val * 37) % 360) * PI / 180.0, 0.0)
	rb.linear_velocity = Vector3.ZERO
	rb.angular_velocity = Vector3.ZERO
	rb.sleeping = false
	return kept


func _snap_claw_clean(xz: Vector2) -> void:
	_claw.state = STATE_IDLE
	_claw.state_timer = 0.0
	_claw.trolley_pos = Vector3(xz.x, CEILING_Y, xz.y)
	_claw.trolley_vel = Vector3.ZERO
	_claw.input_move = Vector2.ZERO
	_claw.cable_len = MIN_CABLE_LEN
	_claw.physics_rig.set_descend_slip_mode(false)
	_claw.physics_rig.snap_to_trolley(_claw.trolley_pos, _claw.cable_len)
	await _step_seconds(0.25)


func _drive_trolley_to(target_xz: Vector2, max_sec: float = 2.6) -> float:
	var start_xz := Vector2(_claw.trolley_pos.x, _claw.trolley_pos.z)
	var travel := start_xz.distance_to(target_xz)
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
	await _step_seconds(0.08)
	return travel


func _box_point_dist(p: Vector3, c: Vector3, h: Vector3) -> float:
	var q := Vector3(
		maxf(absf(p.x - c.x) - h.x, 0.0),
		maxf(absf(p.y - c.y) - h.y, 0.0),
		maxf(absf(p.z - c.z) - h.z, 0.0)
	)
	return q.length()


func _acrylic_wall_clearance(p: Vector3, cap_r: float) -> float:
	var d1 := _box_point_dist(p, WALL1_CENTER, WALL1_HALF) - cap_r
	var d2 := _box_point_dist(p, WALL2_CENTER, WALL2_HALF) - cap_r
	return minf(d1, d2)


func _count_target_contacts(target_rb: RigidBody3D) -> int:
	if not is_instance_valid(target_rb):
		return 0
	var c := 0
	for pr in _claw.physics_rig.prongs:
		if is_instance_valid(pr) and pr.get_colliding_bodies().has(target_rb):
			c += 1
	if is_instance_valid(_claw.physics_rig.claw_hub) and _claw.physics_rig.claw_hub.get_colliding_bodies().has(target_rb):
		c += 1
	return c


func _any_prong_capsule_contact() -> bool:
	var caps: Array = _claw.spawner.get_capsules()
	for pr in _claw.physics_rig.prongs:
		if not is_instance_valid(pr):
			continue
		for b in pr.get_colliding_bodies():
			for entry in caps:
				if entry["rb"] == b:
					return true
	return false


func _hub_tilt_deg() -> float:
	var up: Vector3 = _claw.physics_rig.claw_hub.global_transform.basis.y.normalized()
	return rad_to_deg(acos(clampf(up.dot(Vector3.UP), -1.0, 1.0)))


func _min_prong_tip_y() -> float:
	var my := 99.0
	for pr in _claw.physics_rig.prongs:
		if is_instance_valid(pr):
			var tip_y: float = _claw.to_local(pr.to_global(Vector3(0.10, -0.56, 0.0))).y
			my = minf(my, tip_y)
	return my


func _mean_prong_tip_radius() -> float:
	var hub_xz := Vector2(_claw.physics_rig.claw_hub.position.x, _claw.physics_rig.claw_hub.position.z)
	var sum := 0.0
	var n := 0
	for pr in _claw.physics_rig.prongs:
		if is_instance_valid(pr):
			var tp: Vector3 = _claw.to_local(pr.to_global(Vector3(0.10, -0.56, 0.0)))
			sum += Vector2(tp.x, tp.z).distance_to(hub_xz)
			n += 1
	return sum / float(maxi(n, 1))


func _prong_phase_deg(aim_deg: float, n_prongs: int) -> float:
	# Minimum angular distance (0 deg = aligned with a prong, 180/n deg = dead between two prongs)
	var best := 180.0
	for i in range(n_prongs):
		var pyaw := rad_to_deg((float(i) / float(n_prongs)) * TAU + 0.3)
		var d := absf(fposmod(aim_deg - pyaw + 180.0, 360.0) - 180.0)
		best = minf(best, d)
	return best


func _execute_and_measure_pull(meta: Dictionary, target_entry: Dictionary) -> Dictionary:
	var target_rb: RigidBody3D = target_entry.get("rb", null)
	var target_r := float(target_entry.get("radius", 0.19))
	var target_pkey := String(target_entry.get("phys_key", "unknown"))
	var target_start_pos := target_rb.position if is_instance_valid(target_rb) else Vector3.ZERO
	var start_dist_to_chute := Vector2(target_start_pos.x, target_start_pos.z).distance_to(CHUTE_XZ)

	var all_start_y := {}
	for e in _claw.spawner.get_capsules():
		var rb: RigidBody3D = e["rb"]
		if is_instance_valid(rb):
			all_start_y[rb.get_instance_id()] = rb.position.y

	_rs.grabs_left = 10
	_claw.turn_time_left = 18.0
	_claw._turn_timer_active = false
	_claw.tilt_strikes = 0
	_claw.tilt_lock_timer = 0.0
	_captured_events.clear()
	_turn_finished_flag = false
	_turn_captured_flag = false

	var hub: RigidBody3D = _claw.physics_rig.claw_hub
	var sway_on_drop_m := Vector2(hub.position.x - _claw.trolley_pos.x, hub.position.z - _claw.trolley_pos.z).length()
	var drop_trolley_xz := Vector2(_claw.trolley_pos.x, _claw.trolley_pos.z)

	_claw.trigger_drop(false)

	var prev_state: int = int(_claw.state)
	var dt := 1.0 / float(_phys_hz)

	# Track previous tick DESCEND values BEFORE _enter_close_state clamps cable_len
	var prev_desc_cable := MIN_CABLE_LEN
	var prev_desc_slack_timer := 0.0
	var prev_desc_elapsed := 0.0

	var descend_time := 0.0
	var descend_end_reason := "UNKNOWN"
	var descend_end_cable := 0.0
	var descend_min_hub_y := 99.0
	var descend_min_tip_y := 99.0
	var descend_peak_slack := 0.0
	var descend_peak_sway := 0.0
	var descend_hub_drift_xz := 0.0
	var descend_target_push_xz := 0.0
	var descend_contact_frames := 0

	var close_max_contacts := 0
	var close_end_contacts := 0
	var close_end_cap_xz_err := -1.0
	var close_end_cap_rel_y := -99.0
	var close_cap_disp := 0.0
	var close_start_cap_pos := target_start_pos
	var close_peak_tilt := 0.0
	var close_peak_angvel := 0.0
	var close_end_tip_radius := 0.0

	var target_max_y := target_start_pos.y
	var any_cap_max_lift := 0.0
	var vr2_switched := false
	var carrying_at_lift_start := false
	var carrying_at_vr2_switch := false
	var carrying_at_lift_end := false
	var lift_peak_tilt := 0.0
	var lift_peak_angvel := 0.0
	var lift_peak_sway := 0.0
	var lift_ceiling_vel_y := 0.0
	var prev_vr2 := false

	var chute_peak_sway := 0.0
	var chute_peak_tilt := 0.0
	var carrying_at_release_start := false
	var release_hub_xz_err := -1.0
	var release_hub_vel_xz := 0.0
	var release_cap_start := Vector3.ZERO
	var release_cap_vel_xz := 0.0
	var release_cap_vel_toward_bin := 0.0
	var release_time_to_cap := -1.0
	var release_elapsed := 0.0
	var min_wall_clearance := 99.0
	var hit_acrylic_wall := false

	var target_carried_now := false
	var target_dropped_phase := "NONE"
	var drop_hub_y := -1.0
	var drop_cap_y := -1.0
	var drop_contacts := 0
	var drop_tilt := 0.0

	var target_captured_in_turn := false
	var target_captured_late := false
	var any_captured_in_turn := false
	var any_captured_late := false

	var max_pull_ticks := int(round(12.0 * float(_phys_hz)))
	var tick := 0
	while not _turn_finished_flag and tick < max_pull_ticks:
		await physics_frame
		tick += 1
		var st: int = int(_claw.state)
		var hpos: Vector3 = hub.position
		var hsway := Vector2(hpos.x - _claw.trolley_pos.x, hpos.z - _claw.trolley_pos.z).length()
		var htilt := _hub_tilt_deg()
		var hang := hub.angular_velocity.length()

		var t_valid := is_instance_valid(target_rb)
		var t_contacts := _count_target_contacts(target_rb) if t_valid else 0
		if t_valid:
			target_max_y = maxf(target_max_y, target_rb.position.y)
		for e in _claw.spawner.get_capsules():
			var crb: RigidBody3D = e["rb"]
			if is_instance_valid(crb):
				var sy: float = float(all_start_y.get(crb.get_instance_id(), crb.position.y))
				any_cap_max_lift = maxf(any_cap_max_lift, crb.position.y - sy)

		if st != prev_state:
			if prev_state == STATE_DESCEND and st == STATE_CLOSE:
				descend_end_cable = float(_claw.cable_len)
				if prev_desc_slack_timer >= 0.33:
					descend_end_reason = "SLACK_TRIGGER"
				elif prev_desc_cable >= MAX_CABLE_LEN - 0.04:
					descend_end_reason = "MAX_CABLE"
				elif prev_desc_elapsed >= 1.82:
					descend_end_reason = "TIMEOUT"
				else:
					descend_end_reason = "SLACK_TRIGGER"
				if t_valid:
					close_start_cap_pos = target_rb.position
					descend_target_push_xz = Vector2(target_rb.position.x - target_start_pos.x, target_rb.position.z - target_start_pos.z).length()
			elif prev_state == STATE_CLOSE and st == STATE_LIFT:
				close_end_contacts = t_contacts
				close_end_tip_radius = _mean_prong_tip_radius()
				if t_valid:
					var pocket := hub.to_global(Vector3(0.0, -0.37, 0.0))
					var rel_p := hub.to_local(target_rb.global_position)
					close_end_cap_xz_err = Vector2(target_rb.global_position.x - pocket.x, target_rb.global_position.z - pocket.z).length()
					close_end_cap_rel_y = rel_p.y
					close_cap_disp = Vector2(target_rb.position.x - close_start_cap_pos.x, target_rb.position.z - close_start_cap_pos.z).length()
				carrying_at_lift_start = bool(_claw._carrying_prize) or (t_contacts >= 2)
			elif prev_state == STATE_LIFT and st == STATE_TO_CHUTE:
				carrying_at_lift_end = bool(_claw._carrying_prize)
				lift_ceiling_vel_y = hub.linear_velocity.y
			elif prev_state == STATE_TO_CHUTE and st == STATE_RELEASE:
				carrying_at_release_start = bool(_claw._carrying_prize) or (t_valid and target_rb.position.y > 1.2)
				release_hub_xz_err = Vector2(hpos.x - CHUTE_POS.x, hpos.z - CHUTE_POS.z).length()
				release_hub_vel_xz = Vector2(hub.linear_velocity.x, hub.linear_velocity.z).length()
				if t_valid:
					release_cap_start = target_rb.position
					var vxz := Vector2(target_rb.linear_velocity.x, target_rb.linear_velocity.z)
					release_cap_vel_xz = vxz.length()
					# Direction from chute corner toward bin center (+X, -Z)
					var toward_bin := Vector2(1.0, -1.0).normalized()
					release_cap_vel_toward_bin = vxz.dot(toward_bin)
			prev_state = st

		match st:
			STATE_DESCEND:
				descend_time += dt
				prev_desc_cable = float(_claw.cable_len)
				prev_desc_slack_timer = float(_claw._slack_timer)
				prev_desc_elapsed = float(_claw._descend_elapsed)
				descend_min_hub_y = minf(descend_min_hub_y, hpos.y)
				descend_min_tip_y = minf(descend_min_tip_y, _min_prong_tip_y())
				var slack := float(_claw.cable_len) - hpos.distance_to(_claw.trolley_pos)
				descend_peak_slack = maxf(descend_peak_slack, slack)
				descend_peak_sway = maxf(descend_peak_sway, hsway)
				descend_hub_drift_xz = maxf(descend_hub_drift_xz, Vector2(hpos.x - drop_trolley_xz.x, hpos.z - drop_trolley_xz.y).length())
				if _any_prong_capsule_contact():
					descend_contact_frames += 1

			STATE_CLOSE:
				close_max_contacts = maxi(close_max_contacts, t_contacts)
				close_peak_tilt = maxf(close_peak_tilt, htilt)
				close_peak_angvel = maxf(close_peak_angvel, hang)

			STATE_LIFT:
				lift_peak_tilt = maxf(lift_peak_tilt, htilt)
				lift_peak_angvel = maxf(lift_peak_angvel, hang)
				lift_peak_sway = maxf(lift_peak_sway, hsway)
				if bool(_claw._vr2_switched) and not prev_vr2:
					prev_vr2 = true
					vr2_switched = true
					carrying_at_vr2_switch = bool(_claw._carrying_prize) or (t_valid and target_rb.position.y > target_start_pos.y + 0.30)

			STATE_TO_CHUTE:
				chute_peak_sway = maxf(chute_peak_sway, hsway)
				chute_peak_tilt = maxf(chute_peak_tilt, htilt)

			STATE_RELEASE:
				release_elapsed += dt
				if t_valid:
					var clr := _acrylic_wall_clearance(target_rb.position, target_r)
					min_wall_clearance = minf(min_wall_clearance, clr)
					if clr <= 0.025 and target_rb.position.y >= 0.14 and target_rb.position.y <= 0.85:
						hit_acrylic_wall = true

		if st in [STATE_CLOSE, STATE_LIFT, STATE_TO_CHUTE]:
			var in_pocket := false
			if t_valid:
				var rp := hub.to_local(target_rb.global_position)
				in_pocket = (Vector2(rp.x, rp.z).length() <= 0.32 and rp.y <= -0.14 and rp.y >= -0.78 and (t_contacts >= 1 or target_rb.position.y > target_start_pos.y + 0.25))
			if in_pocket and (t_contacts >= 2 or (st != STATE_CLOSE and target_rb.position.y > target_start_pos.y + 0.25)):
				target_carried_now = true
			elif target_carried_now and not in_pocket and target_dropped_phase == "NONE":
				target_carried_now = false
				drop_hub_y = hpos.y
				drop_cap_y = target_rb.position.y if t_valid else -1.0
				drop_contacts = t_contacts
				drop_tilt = htilt
				if st == STATE_CLOSE:
					target_dropped_phase = "CLOSE"
				elif st == STATE_LIFT:
					if float(_claw.cable_len) <= MIN_CABLE_LEN + 0.12:
						target_dropped_phase = "LIFT_CEILING"
					elif bool(_claw._vr2_switched):
						target_dropped_phase = "LIFT_POST_VR2"
					else:
						target_dropped_phase = "LIFT_PRE_VR2"
				elif st == STATE_TO_CHUTE:
					target_dropped_phase = "TO_CHUTE"

		if not t_valid and release_time_to_cap < 0.0 and st == STATE_RELEASE:
			release_time_to_cap = release_elapsed

	any_captured_in_turn = _captured_events.size() > 0 or _turn_captured_flag
	target_captured_in_turn = (not is_instance_valid(target_rb))

	var cap_before_settle := _captured_events.size()
	var settle_ticks := int(round(1.2 * float(_phys_hz)))
	for s_i in range(settle_ticks):
		await physics_frame
		if is_instance_valid(target_rb):
			var clr2 := _acrylic_wall_clearance(target_rb.position, target_r)
			min_wall_clearance = minf(min_wall_clearance, clr2)
			if clr2 <= 0.025 and target_rb.position.y >= 0.14 and target_rb.position.y <= 0.85:
				hit_acrylic_wall = true
		elif not target_captured_in_turn and not target_captured_late:
			target_captured_late = true
			release_time_to_cap = release_elapsed + float(s_i + 1) * dt

	any_captured_late = (_captured_events.size() > cap_before_settle) and not any_captured_in_turn

	var end_pos := target_rb.position if is_instance_valid(target_rb) else Vector3(0.0, -99.0, 0.0)
	var target_push_total_m := Vector2(end_pos.x - target_start_pos.x, end_pos.z - target_start_pos.z).length() if is_instance_valid(target_rb) else -1.0
	var chute_dist_delta_m := (start_dist_to_chute - Vector2(end_pos.x, end_pos.z).distance_to(CHUTE_XZ)) if is_instance_valid(target_rb) else 0.0

	var stuck_on_chute_rim := false
	var bounced_back_to_bin := false
	if is_instance_valid(target_rb) and carrying_at_release_start:
		var near_wall1 := absf(end_pos.x - (-0.44)) <= 0.24 and end_pos.z >= 0.26
		var near_wall2 := absf(end_pos.z - 0.34) <= 0.24 and end_pos.x <= -0.36
		if end_pos.y >= 0.52 and (near_wall1 or near_wall2):
			stuck_on_chute_rim = true
		elif end_pos.x > -0.44 or end_pos.z < 0.34:
			bounced_back_to_bin = true

	var lifted_off_floor := (target_max_y - target_start_pos.y) >= 0.22
	var any_lifted_off_floor := any_cap_max_lift >= 0.22

	var failure_mode := "MISS_NO_GRIP"
	if target_captured_in_turn or (bool(meta.get("bin_crowded", false)) and any_captured_in_turn):
		failure_mode = "CAPTURED_CLEAN"
	elif target_captured_late or (bool(meta.get("bin_crowded", false)) and any_captured_late):
		failure_mode = "CAPTURED_LATE_AFTER_TURN"
	elif carrying_at_release_start:
		if stuck_on_chute_rim:
			failure_mode = "RELEASE_CHUTE_RIM_STUCK"
		elif hit_acrylic_wall:
			failure_mode = "RELEASE_WALL_BOUNCE_TO_BIN"
		else:
			failure_mode = "RELEASE_PRONG_FLING_TO_BIN"
	elif target_dropped_phase == "TO_CHUTE" or (carrying_at_lift_end and not carrying_at_release_start):
		failure_mode = "TO_CHUTE_SWING_DROP"
	elif target_dropped_phase == "LIFT_CEILING":
		failure_mode = "LIFT_CEILING_DROP"
	elif target_dropped_phase == "LIFT_POST_VR2":
		failure_mode = "LIFT_POST_VR2_DROP"
	elif target_dropped_phase == "LIFT_PRE_VR2" or lifted_off_floor:
		failure_mode = "LIFT_PRE_VR2_DROP"
	elif descend_end_reason == "SLACK_TRIGGER" and descend_min_hub_y > target_start_pos.y + 0.48:
		failure_mode = "DESCEND_HANGUP_EARLY_SLACK"
	elif close_max_contacts >= 1 and close_cap_disp >= 0.22:
		failure_mode = "CLOSE_SLAP_EJECT"
	else:
		failure_mode = "MISS_NO_GRIP"

	var row := meta.duplicate()
	row["phys_hz"] = _phys_hz
	row["vsteps"] = _vsteps
	row["psteps"] = _psteps
	row["capsule_type"] = target_pkey
	row["prong_phase_deg"] = snappedf(_prong_phase_deg(float(meta.get("aim_angle_deg", 0.0)), _claw.physics_rig.prongs.size()), 0.1)
	row["target_start_y"] = snappedf(target_start_pos.y, 0.001)
	row["sway_on_drop_m"] = snappedf(sway_on_drop_m, 0.001)
	row["descend_time_s"] = snappedf(descend_time, 0.001)
	row["descend_end_reason"] = descend_end_reason
	row["descend_end_cable_len"] = snappedf(descend_end_cable, 0.001)
	row["descend_min_hub_y"] = snappedf(descend_min_hub_y, 0.001)
	row["descend_min_tip_y"] = snappedf(descend_min_tip_y, 0.001)
	row["descend_peak_slack"] = snappedf(descend_peak_slack, 0.001)
	row["descend_peak_sway_m"] = snappedf(descend_peak_sway, 0.001)
	row["descend_hub_drift_xz_m"] = snappedf(descend_hub_drift_xz, 0.001)
	row["descend_target_push_xz_m"] = snappedf(descend_target_push_xz, 0.001)
	row["descend_contact_frames"] = descend_contact_frames
	row["close_max_contacts"] = close_max_contacts
	row["close_end_contacts"] = close_end_contacts
	row["close_end_cap_xz_err_m"] = snappedf(close_end_cap_xz_err, 0.001)
	row["close_end_cap_rel_y"] = snappedf(close_end_cap_rel_y, 0.001)
	row["close_cap_disp_m"] = snappedf(close_cap_disp, 0.001)
	row["close_peak_tilt_deg"] = snappedf(close_peak_tilt, 0.01)
	row["close_peak_angvel"] = snappedf(close_peak_angvel, 0.01)
	row["close_end_tip_radius_m"] = snappedf(close_end_tip_radius, 0.001)
	row["target_max_y"] = snappedf(target_max_y, 0.001)
	row["any_cap_max_lift_m"] = snappedf(any_cap_max_lift, 0.001)
	row["lifted_off_floor"] = lifted_off_floor
	row["any_lifted_off_floor"] = any_lifted_off_floor
	row["vr2_switched"] = vr2_switched
	row["carrying_at_lift_start"] = carrying_at_lift_start
	row["carrying_at_vr2_switch"] = carrying_at_vr2_switch
	row["carrying_at_lift_end"] = carrying_at_lift_end
	row["lift_peak_tilt_deg"] = snappedf(lift_peak_tilt, 0.01)
	row["lift_peak_angvel"] = snappedf(lift_peak_angvel, 0.01)
	row["lift_peak_sway_m"] = snappedf(lift_peak_sway, 0.001)
	row["lift_ceiling_vel_y"] = snappedf(lift_ceiling_vel_y, 0.001)
	row["chute_peak_sway_m"] = snappedf(chute_peak_sway, 0.001)
	row["chute_peak_tilt_deg"] = snappedf(chute_peak_tilt, 0.01)
	row["carrying_at_release_start"] = carrying_at_release_start
	row["release_hub_xz_err_m"] = snappedf(release_hub_xz_err, 0.001)
	row["release_hub_vel_xz"] = snappedf(release_hub_vel_xz, 0.001)
	row["release_cap_start_x"] = snappedf(release_cap_start.x, 0.001)
	row["release_cap_start_z"] = snappedf(release_cap_start.z, 0.001)
	row["release_cap_vel_xz"] = snappedf(release_cap_vel_xz, 0.001)
	row["release_cap_vel_toward_bin"] = snappedf(release_cap_vel_toward_bin, 0.001)
	row["release_time_to_cap_s"] = snappedf(release_time_to_cap, 0.001)
	row["min_wall_clearance_m"] = snappedf(min_wall_clearance, 0.001)
	row["hit_acrylic_wall"] = hit_acrylic_wall
	row["stuck_on_chute_rim"] = stuck_on_chute_rim
	row["bounced_back_to_bin"] = bounced_back_to_bin
	row["drop_phase"] = target_dropped_phase
	row["drop_hub_y"] = snappedf(drop_hub_y, 0.001)
	row["drop_cap_y"] = snappedf(drop_cap_y, 0.001)
	row["drop_contacts"] = drop_contacts
	row["drop_tilt_deg"] = snappedf(drop_tilt, 0.01)
	row["captured_in_turn"] = any_captured_in_turn if bool(meta.get("bin_crowded", false)) else target_captured_in_turn
	row["captured_late"] = any_captured_late if bool(meta.get("bin_crowded", false)) else target_captured_late
	row["captured_total"] = _captured_events.size()
	row["captured_target"] = target_captured_in_turn or target_captured_late
	row["target_push_total_m"] = snappedf(target_push_total_m, 0.001)
	row["chute_dist_delta_m"] = snappedf(chute_dist_delta_m, 0.001)
	row["end_x"] = snappedf(end_pos.x, 0.001)
	row["end_y"] = snappedf(end_pos.y, 0.001)
	row["end_z"] = snappedf(end_pos.z, 0.001)
	row["failure_mode"] = failure_mode

	_out_file.store_line(JSON.stringify(row))
	return row


func _run_suite_a(n_az: int, limit: int) -> int:
	await _apply_mods({})
	var types := ["capsule_standard", "capsule_ring", "capsule_metal_hex", "capsule_tumbler"]
	var offsets := [0.00, 0.04, 0.08, 0.12, 0.16, 0.20]
	var base_xz := Vector2(0.22, -0.06)
	var done := 0
	var s := 1000
	for pkey in types:
		for off in offsets:
			for ai in range(n_az):
				if limit > 0 and done >= limit:
					return done
				s += 1
				var ang_deg := (360.0 / float(n_az)) * float(ai)
				var ang := deg_to_rad(ang_deg)
				var aim_xz := base_xz + Vector2(cos(ang), sin(ang)) * float(off)
				var entry := _setup_single_capsule(pkey, base_xz, s)
				await _snap_claw_clean(aim_xz)
				await _execute_and_measure_pull({
					"suite": "A_aim_curve",
					"seed": s,
					"mod_config": "stock",
					"policy": "clean_snap",
					"aim_offset_m": off,
					"aim_angle_deg": snappedf(ang_deg, 0.1),
					"bin_crowded": false,
				}, entry)
				done += 1
	return done


func _run_suite_b(pulls_per_policy: int, limit: int) -> int:
	await _apply_mods({})
	var policies := [
		{"name": "pro_center", "sigma": 0.025, "mode": "highest"},
		{"name": "avg_player", "sigma": 0.060, "mode": "highest"},
		{"name": "novice_player", "sigma": 0.110, "mode": "random"},
		{"name": "near_chute", "sigma": 0.045, "mode": "near_chute"},
	]
	var done := 0
	for p_idx in range(policies.size()):
		var pol: Dictionary = policies[p_idx]
		var rng := RandomNumberGenerator.new()
		rng.seed = 20000 + p_idx * 1000
		for p_i in range(pulls_per_policy):
			if limit > 0 and done >= limit:
				return done
			if p_i % 3 == 0 or _claw.spawner.get_capsules().size() < 4:
				seed(20000 + p_idx * 1000 + p_i)
				_claw.spawner.respawn_bin_capsules()
				await _snap_claw_clean(Vector2(0.22, -0.08))
				await _step_seconds(0.95)
			var caps: Array = _claw.spawner.get_capsules()
			var candidates: Array = []
			for e in caps:
				var rb: RigidBody3D = e["rb"]
				if not is_instance_valid(rb):
					continue
				if absf(rb.position.x) <= 0.96 and absf(rb.position.z) <= 0.84:
					if not (rb.position.x < -0.40 and rb.position.z > 0.30):
						candidates.append(e)
			if candidates.is_empty():
				candidates = caps.duplicate()
			if candidates.is_empty():
				continue
			var chosen: Dictionary = candidates[0]
			if pol["mode"] == "highest":
				candidates.sort_custom(func(a, b): return (a["rb"] as RigidBody3D).position.y > (b["rb"] as RigidBody3D).position.y)
				var top_k := mini(3, candidates.size())
				chosen = candidates[rng.randi_range(0, top_k - 1)]
			elif pol["mode"] == "near_chute":
				candidates.sort_custom(func(a, b):
					var pa: Vector3 = (a["rb"] as RigidBody3D).position
					var pb: Vector3 = (b["rb"] as RigidBody3D).position
					return Vector2(pa.x, pa.z).distance_to(Vector2(-0.44, 0.34)) < Vector2(pb.x, pb.z).distance_to(Vector2(-0.44, 0.34))
				)
				chosen = candidates[rng.randi_range(0, mini(2, candidates.size() - 1))]
			else:
				chosen = candidates[rng.randi_range(0, candidates.size() - 1)]

			var trb: RigidBody3D = chosen["rb"]
			var sigma: float = float(pol["sigma"])
			var jx := clampf(rng.randfn(0.0, sigma), -0.22, 0.22)
			var jz := clampf(rng.randfn(0.0, sigma), -0.22, 0.22)
			var aim_x := clampf(trb.position.x + jx, -BIN_W * 0.5 + 0.26, BIN_W * 0.5 - 0.26)
			var aim_z := clampf(trb.position.z + jz, -BIN_D * 0.5 + 0.26, BIN_D * 0.5 - 0.26)
			var actual_off := Vector2(aim_x - trb.position.x, aim_z - trb.position.z).length()
			var travel := await _drive_trolley_to(Vector2(aim_x, aim_z), 2.2)
			await _execute_and_measure_pull({
				"suite": "B_crowded_bin",
				"seed": 20000 + p_idx * 1000 + p_i,
				"mod_config": "stock",
				"policy": String(pol["name"]),
				"aim_offset_m": snappedf(actual_off, 0.001),
				"aim_angle_deg": snappedf(rad_to_deg(atan2(aim_z - trb.position.z, aim_x - trb.position.x)), 0.1),
				"trolley_travel_m": snappedf(travel, 0.001),
				"bin_crowded": true,
				"bin_count_before": caps.size(),
			}, chosen)
			done += 1
	return done


func _run_suite_c(limit: int) -> int:
	var mod_configs := [
		{"name": "stock", "mods": {}},
		{"name": "power_grip_1", "mods": {"power_grip": 1}},
		{"name": "power_grip_2", "mods": {"power_grip": 2}},
		{"name": "power_grip_3", "mods": {"power_grip": 3}},
		{"name": "rubber_tip_1", "mods": {"rubber_tip": 1}},
		{"name": "rubber_tip_2", "mods": {"rubber_tip": 2}},
		{"name": "vr2_hold_1", "mods": {"vr2_hold": 1}},
		{"name": "vr2_hold_2", "mods": {"vr2_hold": 2}},
		{"name": "l_hook_1", "mods": {"l_hook": 1}},
		{"name": "magnet_coil_1", "mods": {"magnet_coil": 1}},
		{"name": "magnet_coil_2", "mods": {"magnet_coil": 2}},
		{"name": "stopper_1", "mods": {"stopper": 1}},
		{"name": "swivel_1", "mods": {"swivel": 1}},
		{"name": "drop_brake_1", "mods": {"drop_brake": 1}},
		{"name": "chaos_4prong_1", "mods": {"chaos_shockwave": 1}},
	]
	var types := ["capsule_standard", "capsule_ring", "capsule_metal_hex", "capsule_tumbler"]
	var offsets := [0.04, 0.10]
	var base_xz := Vector2(0.22, -0.06)
	var n_az := 4
	var done := 0
	var s := 40000
	for mc in mod_configs:
		await _apply_mods(mc["mods"])
		for pkey in types:
			for off in offsets:
				for ai in range(n_az):
					if limit > 0 and done >= limit:
						return done
					s += 1
					var ang_deg := (360.0 / float(n_az)) * float(ai) + 15.0
					var ang := deg_to_rad(ang_deg)
					var aim_xz := base_xz + Vector2(cos(ang), sin(ang)) * float(off)
					var entry := _setup_single_capsule(pkey, base_xz, s)
					await _snap_claw_clean(aim_xz)
					await _execute_and_measure_pull({
						"suite": "C_mods",
						"seed": s,
						"mod_config": String(mc["name"]),
						"policy": "clean_snap",
						"aim_offset_m": off,
						"aim_angle_deg": snappedf(ang_deg, 0.1),
						"bin_crowded": false,
					}, entry)
					done += 1
	return done


func _run_suite_d(n_az: int, limit: int) -> int:
	await _apply_mods({})
	var types := ["capsule_standard", "capsule_ring", "capsule_metal_hex", "capsule_tumbler"]
	var offsets := [0.00, 0.06, 0.12]
	var base_xz := Vector2(0.22, -0.06)
	var done := 0
	var s := 70000
	for pkey in types:
		for off in offsets:
			for ai in range(n_az):
				if limit > 0 and done >= limit:
					return done
				s += 1
				var ang_deg := (360.0 / float(n_az)) * float(ai)
				var ang := deg_to_rad(ang_deg)
				var aim_xz := base_xz + Vector2(cos(ang), sin(ang)) * float(off)
				var entry := _setup_single_capsule(pkey, base_xz, s)
				await _snap_claw_clean(aim_xz)
				await _execute_and_measure_pull({
					"suite": "D_hz_parity",
					"seed": s,
					"mod_config": "stock",
					"policy": "clean_snap",
					"aim_offset_m": off,
					"aim_angle_deg": snappedf(ang_deg, 0.1),
					"bin_crowded": false,
				}, entry)
				done += 1
	return done
