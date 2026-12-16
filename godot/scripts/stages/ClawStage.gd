class_name ClawStage
extends StageBase

## Clawmancer 2.0 — 100% Authentic Real-World Arcade Claw Machine Orchestrator.
## Modularized into ClawVisuals, ClawPhysicsRig, and ClawPrizeSpawner.
## Phase 5-1~5-5: Hybrid count + per-turn timer, camera-relative WASD, 4-type 2-tier prizes,
## R cabinet shake + TILT 3s lock, and 11 custom mods (incl. l_hook, swivel, fine_gear).

enum ClawState { IDLE, DESCEND, CLOSE, LIFT, TO_CHUTE, RELEASE }

const BIN_W := 2.45
const BIN_D := 2.20
const BIN_H := 2.82
const CEILING_Y := BIN_H - 0.14
const MIN_CABLE_LEN := 0.28
const MAX_CABLE_LEN := 2.13
const CHUTE_POS := Vector3(-0.82, CEILING_Y, 0.70)
const CHUTE_MAX_X := -0.44
const CHUTE_MIN_Z := 0.34

var state: ClawState = ClawState.IDLE
var state_timer: float = 0.0
var _descend_elapsed: float = 0.0
var _slack_timer: float = 0.0
var _vr2_switched: bool = false
var _ceiling_thud_played: bool = false
var _carrying_prize: bool = false

var trolley_pos := Vector3(0.22, CEILING_Y, -0.08)
var trolley_vel := Vector3.ZERO
var cable_len: float = MIN_CABLE_LEN
var input_move := Vector2.ZERO
var _captured_this_turn: bool = false
var _motor_sfx_cd: float = 0.0
var _prev_move_active: bool = false

# Arcade Hybrid Per-Turn Timer (18s normal / 12s boss; timeout triggers auto-drop in place)
var turn_time_max: float = 18.0
var turn_time_left: float = 18.0
var _turn_timer_active: bool = false
var _last_countdown_sec: int = 99
var _timer_emit_accum: float = 0.0

# Phase 5-4: R Cabinet Shake & TILT Warning System (1st warning, 2nd -> 3.0s TILT lock)
var tilt_strikes: int = 0
var tilt_lock_timer: float = 0.0
var _tilt_decay_timer: float = 0.0
var _shake_cd: float = 0.0
var _tilt_emit_accum: float = 0.0

# Submodules
var visuals: ClawVisuals
var physics_rig: ClawPhysicsRig
var spawner: ClawPrizeSpawner

# Convenience accessors kept for compatibility
var claw_hub: RigidBody3D:
	get: return physics_rig.claw_hub if physics_rig != null else null
var prongs: Array[RigidBody3D]:
	get: return physics_rig.prongs if physics_rig != null else []
var hinges: Array[HingeJoint3D]:
	get: return physics_rig.hinges if physics_rig != null else []


func _ready() -> void:
	visuals = ClawVisuals.new(self)
	physics_rig = ClawPhysicsRig.new(self)
	spawner = ClawPrizeSpawner.new(self)

	visuals.build_cabinet()
	visuals.build_gantry_and_console()
	physics_rig.build_assembly(3)
	spawner.build_multimeshes()
	spawner.respawn_bin_capsules()

	EventBus.mods_changed.connect(_sync_claw_mods)
	EventBus.profile_changed.connect(apply_profile)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.claw_shake_requested.connect(trigger_shake)
	EventBus.wave_changed.connect(func(_w):
		if not TutorialManager.lock_claw_to_tutorial_target():
			spawner.ensure_min_capsules(8)
	)
	apply_profile(ProfileManager.profile)
	_sync_claw_mods()
	reset_turn_timer()


func align_to_tutorial_target() -> void:
	var xz := ClawPrizeSpawner.TUTORIAL_TARGET_XZ
	for entry in spawner.get_capsules():
		if bool(entry.get("tutorial_target", false)):
			var rb: RigidBody3D = entry["rb"]
			if is_instance_valid(rb):
				var cap_r := float(entry.get("radius", 0.19))
				rb.position = Vector3(xz.x, 0.12 + cap_r + 0.005, xz.y)
				rb.linear_velocity = Vector3.ZERO
				rb.angular_velocity = Vector3.ZERO
			break
	trolley_pos = Vector3(xz.x, CEILING_Y, xz.y)
	trolley_vel = Vector3.ZERO
	input_move = Vector2.ZERO
	cable_len = MIN_CABLE_LEN
	state = ClawState.IDLE
	state_timer = 0.0
	if physics_rig != null:
		physics_rig.snap_to_trolley(trolley_pos, cable_len)


func _unhandled_input(event: InputEvent) -> void:
	if not stage_active:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		trigger_shake()


func _on_phase_changed(new_phase: String, _prev_phase: String) -> void:
	if new_phase == "CLAW" and state == ClawState.IDLE:
		reset_turn_timer()


func reset_turn_timer() -> void:
	turn_time_max = RunState.get_turn_time_limit()
	turn_time_left = turn_time_max
	_turn_timer_active = (RunState.grabs_left > 0) and not TutorialManager.hide_claw_timer()
	_last_countdown_sec = 99
	_timer_emit_accum = 0.0
	EventBus.claw_turn_timer_updated.emit(turn_time_left, turn_time_max)


## Phase 5-4: Free cabinet shake (R key / HUD button). 1st -> warning, 2nd within window -> 3.0s TILT lock.
func trigger_shake() -> bool:
	if not stage_active or not TutorialManager.allows_hud_action("shake"):
		return false
	if tilt_lock_timer > 0.0:
		AudioManager.play_sfx("tilt_alarm", 1.15)
		return false
	if _shake_cd > 0.0:
		return false
	_shake_cd = 0.45
	tilt_strikes += 1
	_tilt_decay_timer = 6.0
	spawner.apply_cabinet_shake(1.0)
	EventBus.camera_shake_requested.emit(0.28)
	AudioManager.play_sfx("ceiling_thud", 0.78)

	if tilt_strikes == 1:
		AudioManager.play_sfx("countdown_beep", 0.72)
		EventBus.toast_requested.emit("⚠ 캐비닛 흔들기 경고 (1/2) — 한 번 더 흔들면 TILT 잠금!", Color("#facc15"))
		EventBus.claw_tilt_state_changed.emit(1, 0.0)
	else:
		tilt_lock_timer = 3.0
		trolley_vel = Vector3.ZERO
		AudioManager.play_sfx("tilt_alarm", 1.0)
		EventBus.toast_requested.emit("TILT! 기계 3.0초 잠금", Color("#ef4444"))
		EventBus.claw_tilt_state_changed.emit(2, tilt_lock_timer)
	return true


func _sync_claw_mods() -> void:
	if physics_rig != null:
		physics_rig.sync_mods()


func apply_profile(profile: RenderProfile) -> void:
	if spawner != null:
		spawner.trim_to_profile(profile)
	if visuals != null:
		visuals.apply_profile(profile)


## Real-world 2-stage arcade button:
## 1st press in IDLE -> start descending
## 2nd press in DESCEND (after delay) -> instant mid-air STOP & CLAMP
func trigger_drop(auto_timeout: bool = false) -> void:
	if not stage_active:
		return
	if not TutorialManager.allows_claw_drop():
		return
	if not auto_timeout and tilt_lock_timer > 0.0:
		EventBus.toast_requested.emit("TILT 잠금 중! (%.1f초)" % tilt_lock_timer, Color("#ef4444"))
		return
	var brake_delay := 0.10 if RunState.get_mod_level("drop_brake") >= 1 else 0.22
	if not auto_timeout and not TutorialManager.force_claw_success() and state == ClawState.DESCEND and _descend_elapsed >= brake_delay:
		_enter_close_state(true)
		return
	if state != ClawState.IDLE:
		return
	if RunState.grabs_left <= 0:
		EventBus.toast_requested.emit("이번 라운드 뽑기 완료! 배치/전투로 이동하세요.", Color("#f0c438"))
		return
	RunState.grabs_left -= 1
	_turn_timer_active = false
	_captured_this_turn = false
	_descend_elapsed = 0.0
	_slack_timer = 0.0
	_vr2_switched = false
	_ceiling_thud_played = false
	_carrying_prize = false
	state = ClawState.DESCEND
	state_timer = 0.0
	AudioManager.play_sfx("cable_drop", 1.0)
	EventBus.claw_drop_started.emit()


func _enter_close_state(manual_brake: bool) -> void:
	var dist := physics_rig.claw_hub.position.distance_to(trolley_pos)
	cable_len = clampf(dist + 0.02, MIN_CABLE_LEN, MAX_CABLE_LEN)
	physics_rig.apply_chaos_shockwave(spawner.get_capsules())
	state = ClawState.CLOSE
	state_timer = 0.0
	visuals.trigger_clamp_fx(physics_rig.claw_hub.position)
	AudioManager.play_sfx("clamp", 1.22 if manual_brake else 1.12)
	EventBus.camera_shake_requested.emit(0.18 if manual_brake else 0.12)
	if manual_brake:
		EventBus.toast_requested.emit("⚡ 정밀 멈춤 클램프!", Color("#38bdf8"))


func set_virtual_move(vec: Vector2) -> void:
	input_move = vec


## Maps screen-space WASD / D-pad vector into ClawStage local XZ based on active camera orientation.
func _camera_relative_move(raw_move: Vector2) -> Vector2:
	if raw_move.length_squared() < 0.0001:
		return Vector2.ZERO
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam == null:
		return raw_move
	var world_right := cam.global_transform.basis.x
	var world_fwd := -cam.global_transform.basis.z
	var inv_basis := global_transform.basis.inverse()
	var local_r := inv_basis * world_right
	var local_f := inv_basis * world_fwd
	var r_xz := Vector2(local_r.x, local_r.z)
	var f_xz := Vector2(local_f.x, local_f.z)
	if r_xz.length_squared() < 0.001 or f_xz.length_squared() < 0.001:
		return raw_move
	r_xz = r_xz.normalized()
	f_xz = f_xz.normalized()
	var out := r_xz * raw_move.x + f_xz * (-raw_move.y)
	return out.normalized() if out.length() > 1.0 else out


func _physics_process(delta: float) -> void:
	if not stage_active:
		return
	_step_tilt_state(delta)
	_step_turn_timer(delta)
	_step_claw_state(delta)
	physics_rig.apply_cable_pendulum(delta, trolley_pos, trolley_vel, cable_len)
	var active_carry := state in [ClawState.CLOSE, ClawState.LIFT, ClawState.TO_CHUTE]
	var lift_or_chute := state in [ClawState.LIFT, ClawState.TO_CHUTE]
	var tut_release := state == ClawState.RELEASE and TutorialManager.force_claw_success()
	_carrying_prize = physics_rig.step_cradle_grip(delta, active_carry, lift_or_chute, _vr2_switched, spawner.get_capsules(), trolley_pos, tut_release, state_timer)
	if spawner.check_chute_captures():
		_captured_this_turn = true
		visuals.trigger_capture_fx()


func _process(delta: float) -> void:
	if not visible:
		return
	visuals.sync_gantry_and_aim(delta, state, trolley_pos, physics_rig.claw_hub, _carrying_prize, turn_time_left, _turn_timer_active)
	spawner.sync_multimeshes(delta)


func _step_tilt_state(delta: float) -> void:
	_shake_cd = maxf(0.0, _shake_cd - delta)
	if tilt_lock_timer > 0.0:
		tilt_lock_timer = maxf(0.0, tilt_lock_timer - delta)
		_tilt_emit_accum += delta
		if _tilt_emit_accum >= 0.12 or tilt_lock_timer <= 0.0:
			_tilt_emit_accum = 0.0
			if tilt_lock_timer <= 0.0:
				tilt_strikes = 0
				EventBus.claw_tilt_state_changed.emit(0, 0.0)
				EventBus.toast_requested.emit("TILT 해제 — 조작 재개", Color("#4ade80"))
			else:
				EventBus.claw_tilt_state_changed.emit(2, tilt_lock_timer)
	elif tilt_strikes > 0:
		_tilt_decay_timer = maxf(0.0, _tilt_decay_timer - delta)
		if _tilt_decay_timer <= 0.0:
			tilt_strikes = 0
			EventBus.claw_tilt_state_changed.emit(0, 0.0)


func _step_turn_timer(delta: float) -> void:
	if state != ClawState.IDLE or not _turn_timer_active or RunState.grabs_left <= 0:
		return
	turn_time_left = maxf(0.0, turn_time_left - delta)
	_timer_emit_accum += delta
	if _timer_emit_accum >= 0.08 or turn_time_left <= 0.0:
		_timer_emit_accum = 0.0
		EventBus.claw_turn_timer_updated.emit(turn_time_left, turn_time_max)
	if turn_time_left <= 5.0 and turn_time_left > 0.0:
		var sec := int(ceilf(turn_time_left))
		if sec < _last_countdown_sec:
			_last_countdown_sec = sec
			AudioManager.play_sfx("countdown_beep", 1.0 + float(5 - sec) * 0.09)
	if turn_time_left <= 0.0:
		_turn_timer_active = false
		EventBus.toast_requested.emit("턴 시간 초과! 자동 하강!", Color("#f87171"))
		trigger_drop(true)


func _step_claw_state(delta: float) -> void:
	var raw_move := Vector2.ZERO
	if tilt_lock_timer <= 0.0:
		raw_move = input_move
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): raw_move.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): raw_move.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): raw_move.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): raw_move.y += 1.0
		if raw_move.length() > 1.0:
			raw_move = raw_move.normalized()

	var move := _camera_relative_move(raw_move)
	if not TutorialManager.allows_claw_move():
		move = Vector2.ZERO
	var move_active := move.length() > 0.15
	if move_active and not _prev_move_active and state == ClawState.IDLE:
		AudioManager.play_sfx("joystick_click", randf_range(0.95, 1.08), -4.0)
	_prev_move_active = move_active
	visuals.update_console_controls(delta, raw_move, state)

	var max_spd := 1.82 + float(RunState.get_mod_level("precision_laser")) * 0.25
	var fine_lv := RunState.get_mod_level("fine_gear")
	if fine_lv >= 1 and Input.is_key_pressed(KEY_SHIFT):
		max_spd *= (0.38 if fine_lv == 1 else 0.30)

	var grip_lv := RunState.get_mod_level("power_grip")
	var vr2_lv := RunState.get_mod_level("vr2_hold")
	var brake_lv := RunState.get_mod_level("drop_brake")
	var vr1_torque := 2.6 + float(grip_lv) * 0.95 + float(brake_lv) * 0.35
	var vr2_ratio := minf(1.0, (0.78 if grip_lv == 0 else (0.90 if grip_lv == 1 else 1.0)) + float(vr2_lv) * 0.10)
	var vr2_torque := vr1_torque * vr2_ratio
	_motor_sfx_cd = maxf(0.0, _motor_sfx_cd - delta)
	state_timer += delta
	var prev_trolley := trolley_pos

	match state:
		ClawState.IDLE:
			if TutorialManager.lock_claw_to_tutorial_target():
				var txz := ClawPrizeSpawner.TUTORIAL_TARGET_XZ
				trolley_pos = Vector3(txz.x, CEILING_Y, txz.y)
				trolley_vel = Vector3.ZERO
				cable_len = MIN_CABLE_LEN
				if physics_rig != null and physics_rig.claw_hub != null:
					physics_rig.claw_hub.position.x = txz.x
					physics_rig.claw_hub.position.z = txz.y
					physics_rig.claw_hub.linear_velocity.x = 0.0
					physics_rig.claw_hub.linear_velocity.z = 0.0
			else:
				var target_vel := Vector3(move.x * max_spd, 0.0, move.y * max_spd)
				trolley_vel = trolley_vel.lerp(target_vel, clampf(11.0 * delta, 0.0, 1.0))
				trolley_pos.x = clampf(trolley_pos.x + trolley_vel.x * delta, -BIN_W * 0.5 + 0.26, BIN_W * 0.5 - 0.26)
				trolley_pos.z = clampf(trolley_pos.z + trolley_vel.z * delta, -BIN_D * 0.5 + 0.26, BIN_D * 0.5 - 0.26)
				if move.length() > 0.15 and _motor_sfx_cd <= 0.0:
					AudioManager.play_sfx("motor_hum", randf_range(0.95, 1.05))
					_motor_sfx_cd = 0.14
				cable_len = lerpf(cable_len, MIN_CABLE_LEN, clampf(8.0 * delta, 0.0, 1.0))
			physics_rig.set_hinge_motor(-2.6, 1.6)

		ClawState.DESCEND:
			trolley_vel = Vector3.ZERO
			_descend_elapsed += delta
			cable_len = minf(MAX_CABLE_LEN, cable_len + 1.92 * delta)
			physics_rig.set_hinge_motor(-3.0, 1.8)
			physics_rig.apply_magnet_pull(delta, spawner.get_capsules())
			var tut_reached := false
			if TutorialManager.force_claw_success() and physics_rig.claw_hub != null:
				var txz2 := ClawPrizeSpawner.TUTORIAL_TARGET_XZ
				physics_rig.claw_hub.position.x = lerpf(physics_rig.claw_hub.position.x, txz2.x, clampf(14.0 * delta, 0.0, 1.0))
				physics_rig.claw_hub.position.z = lerpf(physics_rig.claw_hub.position.z, txz2.y, clampf(14.0 * delta, 0.0, 1.0))
				physics_rig.claw_hub.linear_velocity.x *= 0.5
				physics_rig.claw_hub.linear_velocity.z *= 0.5
				for entry in spawner.get_capsules():
					if bool(entry.get("tutorial_target", false)) and is_instance_valid(entry["rb"]):
						var cap_rb: RigidBody3D = entry["rb"]
						if physics_rig.claw_hub.position.y <= cap_rb.position.y + 0.38:
							tut_reached = true
						break
			var dist := physics_rig.claw_hub.position.distance_to(trolley_pos)
			if cable_len - dist > 0.16 and _descend_elapsed > 0.36:
				_slack_timer += delta
			else:
				_slack_timer = 0.0
			if TutorialManager.force_claw_success():
				if tut_reached or _descend_elapsed >= 2.6:
					_enter_close_state(false)
			elif cable_len >= MAX_CABLE_LEN - 0.02 or _slack_timer >= 0.15 or _descend_elapsed >= 1.75:
				_enter_close_state(false)

		ClawState.CLOSE:
			trolley_vel = Vector3.ZERO
			physics_rig.set_hinge_motor(3.5, vr1_torque)
			physics_rig.apply_magnet_pull(delta, spawner.get_capsules())
			if state_timer >= 0.65:
				state = ClawState.LIFT
				state_timer = 0.0

		ClawState.LIFT:
			trolley_vel = Vector3.ZERO
			cable_len = maxf(MIN_CABLE_LEN, cable_len - 1.48 * delta)
			if not _vr2_switched and cable_len < 1.35:
				_vr2_switched = true
			physics_rig.set_hinge_motor(2.8, vr2_torque if _vr2_switched else vr1_torque)
			if cable_len <= MIN_CABLE_LEN + 0.02:
				if not _ceiling_thud_played:
					_ceiling_thud_played = true
					var damp := 0.20 if RunState.get_mod_level("stopper") >= 1 else 1.0
					AudioManager.play_sfx("ceiling_thud", 1.15 if damp < 0.5 else 0.95)
					EventBus.camera_shake_requested.emit(0.10 * damp)
				state = ClawState.TO_CHUTE
				state_timer = 0.0

		ClawState.TO_CHUTE:
			var diff := Vector2(CHUTE_POS.x - trolley_pos.x, CHUTE_POS.z - trolley_pos.z)
			physics_rig.set_hinge_motor(2.6, vr2_torque)
			if diff.length() <= 0.04:
				trolley_pos.x = CHUTE_POS.x
				trolley_pos.z = CHUTE_POS.z
				trolley_vel = Vector3.ZERO
				state = ClawState.RELEASE
				state_timer = 0.0
				AudioManager.play_sfx("clamp", 0.85)
			else:
				var step := diff.normalized() * minf(diff.length(), 1.82 * delta)
				trolley_pos.x += step.x
				trolley_pos.z += step.y
				trolley_vel = (trolley_pos - prev_trolley) / maxf(delta, 0.0001)

		ClawState.RELEASE:
			trolley_vel = Vector3.ZERO
			physics_rig.set_hinge_motor(-3.4, 2.4)
			var release_done := state_timer >= 0.95
			if TutorialManager.force_claw_success() and not _captured_this_turn:
				release_done = state_timer >= 1.75
			if release_done:
				state = ClawState.IDLE
				state_timer = 0.0
				EventBus.claw_turn_finished.emit(_captured_this_turn)
				reset_turn_timer()
