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
const CHUTE_POS := Vector3(-0.90, CEILING_Y, 0.78)

var state: ClawState = ClawState.IDLE
var state_timer: float = 0.0
var _descend_elapsed: float = 0.0
var _slack_timer: float = 0.0
var _vr2_switched: bool = false
var _ceiling_thud_played: bool = false
var _carrying_prize: bool = false
var _chute_settle_timer: float = 0.0
var _ceiling_thud_timer: float = 0.0
var _ceiling_thud_damp: float = 1.0
var _drop_vr2_jitter: float = 1.0
var _drop_prong_scales: Array[float] = []
var _turn_solenoid_ready: bool = false
var _current_weak_prong_idx: int = -1
var _current_voltage_is_low: bool = false
var _clamp_timing_grade: String = ""

var trolley_pos := Vector3(0.04, CEILING_Y, -0.06)
var trolley_vel := Vector3.ZERO
var cable_len: float = MIN_CABLE_LEN
var input_move := Vector2.ZERO
var _captured_this_turn: bool = false
var _consecutive_misses: int = 0
var _motor_sfx_cd: float = 0.0
var _prev_move_active: bool = false

# Arcade Hybrid Per-Turn Timer (18s normal / 12s boss; timeout triggers auto-drop in place)
var turn_time_max: float = 18.0
var turn_time_left: float = 18.0
var _turn_timer_active: bool = false
var _title_paused: bool = false
var _last_countdown_sec: int = 99
var _timer_emit_accum: float = 0.0
var _turn_capture_count: int = 0
var _turn_tech_awarded: bool = false
var _turn_triad_awarded: bool = false
var _com_locked: bool = false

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
	EventBus.claw_reroll_requested.connect(_on_claw_reroll_requested)
	EventBus.wave_changed.connect(func(_w):
		if not TutorialManager.lock_claw_to_tutorial_target():
			spawner.ensure_min_capsules(8)
	)
	apply_profile(ProfileManager.profile)
	_sync_claw_mods()
	_init_drop_solenoid_profile()
	reset_turn_timer()


func align_to_tutorial_target() -> void:
	var xz := ClawPrizeSpawner.TUTORIAL_TARGET_XZ
	for entry in spawner.get_capsules():
		if bool(entry.get("tutorial_target", false)):
			var rb: RigidBody3D = entry["rb"]
			if is_instance_valid(rb):
				var cap_r := float(entry.get("radius", 0.19))
				rb.position = Vector3(xz.x, 0.12 + cap_r, xz.y)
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
		physics_rig.set_descend_slip_mode(false)
		physics_rig.snap_to_trolley(trolley_pos, cable_len)


func _unhandled_input(event: InputEvent) -> void:
	if not stage_active:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		trigger_shake()


func is_busy() -> bool:
	return state != ClawState.IDLE


func _on_phase_changed(new_phase: String, _prev_phase: String) -> void:
	if new_phase != "CLAW" and state != ClawState.IDLE:
		state = ClawState.IDLE
		state_timer = 0.0
		_chute_settle_timer = 0.0
		_ceiling_thud_timer = 0.0
		cable_len = MIN_CABLE_LEN
		if physics_rig != null:
			physics_rig.set_descend_slip_mode(false)
			physics_rig.set_free_open_limit(false)
			physics_rig.snap_to_trolley(trolley_pos, cable_len)
	if new_phase == "CLAW" and state == ClawState.IDLE:
		if not _turn_solenoid_ready:
			_init_drop_solenoid_profile()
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
	FeedbackBus.trigger("medium", Vector3.ZERO, {"sfx": "ceiling_thud", "pitch": 0.78, "trauma_scale": 0.88, "skip_hit_stop": true})

	if tilt_strikes == 1:
		AudioManager.play_sfx("countdown_beep", 0.72)
		EventBus.toast_requested.emit("[경고] 캐비닛 흔들기 경고 (1/2) — 한 번 더 흔들면 TILT 잠금!", Color("#facc15"))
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
	if state == ClawState.IDLE:
		_init_drop_solenoid_profile()


func apply_profile(profile: RenderProfile) -> void:
	if spawner != null:
		spawner.trim_to_profile(profile)
	if visuals != null:
		visuals.apply_profile(profile)


## Real-world 2-stage arcade button:
## 1st press in IDLE -> start descending
## 2nd press in DESCEND (after delay) -> instant mid-air STOP & CLAMP
func trigger_drop(auto_timeout: bool = false) -> void:
	if not stage_active or RunState.run_over_modal_open:
		return
	if not TutorialManager.allows_claw_drop():
		return
	if not auto_timeout and tilt_lock_timer > 0.0:
		EventBus.toast_requested.emit("TILT 잠금 중! (%.1f초)" % tilt_lock_timer, Color("#ef4444"))
		return
	var brake_delay := 0.10 if RunState.get_mod_level("l_hook") >= 1 else 0.22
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
	_clamp_timing_grade = ""
	_descend_elapsed = 0.0
	_slack_timer = 0.0
	_vr2_switched = false
	_ceiling_thud_played = false
	_carrying_prize = false
	_chute_settle_timer = 0.0
	_ceiling_thud_timer = 0.0
	if not _turn_solenoid_ready:
		_init_drop_solenoid_profile()
	_turn_solenoid_ready = false
	for entry in spawner.get_capsules():
		var rb_ecc: RigidBody3D = entry.get("rb")
		if is_instance_valid(rb_ecc):
			entry["_lift_ecc"] = Vector2(rb_ecc.position.x - trolley_pos.x, rb_ecc.position.z - trolley_pos.z).length()
		else:
			entry.erase("_lift_ecc")
	state = ClawState.DESCEND
	state_timer = 0.0
	_turn_capture_count = 0
	_turn_tech_awarded = false
	_turn_triad_awarded = false
	if physics_rig != null:
		physics_rig.set_descend_slip_mode(true)
	if visuals != null and physics_rig != null and physics_rig.claw_hub != null:
		visuals.trigger_descend_fx(physics_rig.claw_hub.position)
	AudioManager.play_sfx("cable_drop", 1.0)
	EventBus.claw_drop_started.emit()


func set_title_paused(paused: bool) -> void:
	_title_paused = paused
	if not paused and stage_active and state == ClawState.IDLE and RunState.grabs_left > 0:
		turn_time_left = turn_time_max
		_last_countdown_sec = 99
		EventBus.claw_turn_timer_updated.emit(turn_time_left, turn_time_max)


func is_title_paused() -> bool:
	return _title_paused


func is_com_locked() -> bool:
	return _com_locked



func is_voltage_low() -> bool:
	return _current_voltage_is_low


func get_clamp_timing_grade() -> String:
	return _clamp_timing_grade


func get_weak_prong_index() -> int:
	return _current_weak_prong_idx


func _init_drop_solenoid_profile() -> void:
	_drop_prong_scales.clear()
	_turn_solenoid_ready = true
	var n := physics_rig.hinges.size() if physics_rig != null else 3
	if TutorialManager.force_claw_success() or TutorialManager.lock_claw_to_tutorial_target():
		_drop_vr2_jitter = 1.0
		_current_voltage_is_low = false
		_current_weak_prong_idx = -1
		for _i in range(n):
			_drop_prong_scales.append(1.0)
		if visuals != null:
			visuals.set_voltage_state(false, 1.0)
		if physics_rig != null:
			physics_rig.set_weak_prong_indicator(-1, 1.0)
		EventBus.claw_voltage_updated.emit(false, -1, 1.0)
		return
	if _consecutive_misses >= 2:
		_drop_vr2_jitter = 1.06
		_current_voltage_is_low = false
		_current_weak_prong_idx = -1
		for _i in range(n):
			_drop_prong_scales.append(1.0)
		if visuals != null:
			visuals.set_voltage_state(false, 1.06)
		if physics_rig != null:
			physics_rig.set_weak_prong_indicator(-1, 1.0)
		EventBus.claw_voltage_updated.emit(false, -1, 1.06)
		return
	var grip_lv := RunState.get_mod_level("power_grip")
	var swivel_lv := RunState.get_mod_level("swivel")
	# Readable arcade solenoid VR2 PWM voltage profile & worn-linkage 1-prong asymmetry (power_grip Lv2+ stabilizes 100%)
	var dip_roll := randf()
	var act_prof: Dictionary = GameCatalog.get_act_claw_profile(RunState.current_act)
	var act_low_v := float(act_prof.get("low_v_prob", 0.24))
	if grip_lv == 0:
		var dip_p := clampf(act_low_v - float(swivel_lv) * 0.05, 0.08, 0.55)
		_drop_vr2_jitter = randf_range(0.45, 0.58) if dip_roll < dip_p else randf_range(0.92, 1.12)
	elif grip_lv == 1:
		var dip_p1 := clampf(act_low_v * 0.62 - float(swivel_lv) * 0.03, 0.06, 0.40)
		_drop_vr2_jitter = randf_range(0.54, 0.68) if dip_roll < dip_p1 else randf_range(0.95, 1.14)
	elif grip_lv == 2:
		_drop_vr2_jitter = randf_range(0.92, 1.08)
	else:
		_drop_vr2_jitter = randf_range(1.06, 1.22)
	_current_voltage_is_low = _drop_vr2_jitter < 0.75
	var weak_idx := randi() % maxi(1, n)
	var weak_scale := clampf(0.58 + float(grip_lv) * 0.14, 0.58, 1.0)
	_current_weak_prong_idx = weak_idx if weak_scale < 0.92 else -1
	var strong_scale := 1.0 + (1.0 - weak_scale) * 0.22
	for i in range(n):
		_drop_prong_scales.append(weak_scale if i == weak_idx else strong_scale)
	if visuals != null:
		visuals.set_voltage_state(_current_voltage_is_low, _drop_vr2_jitter)
	if physics_rig != null:
		physics_rig.set_weak_prong_indicator(_current_weak_prong_idx, weak_scale)
	EventBus.claw_voltage_updated.emit(_current_voltage_is_low, _current_weak_prong_idx, _drop_vr2_jitter)
	if _current_voltage_is_low and stage_active and not TutorialManager.is_run_active():
		AudioManager.play_sfx("skill_volt_zap", 0.52, 1.48)
		EventBus.toast_requested.emit("◆ 저전압 감지! 쉬운 캡슐을 노리거나 흔들기(R)로 대응하세요", Color("#fbbf24"))


func get_clamp_timing_state() -> Dictionary:
	if physics_rig == null or physics_rig.claw_hub == null or spawner == null:
		return {"valid": false, "dy": 99.0, "in_perfect": false, "in_good": false, "progress": -1.0}
	var hub_p := physics_rig.claw_hub.position
	var best_rb: RigidBody3D = null
	var best_entry: Dictionary = {}
	var best_d := 0.26
	for entry in spawner.get_capsules():
		var rb: RigidBody3D = entry.get("rb")
		if not is_instance_valid(rb):
			continue
		var d := Vector2(rb.position.x - hub_p.x, rb.position.z - hub_p.z).length()
		if d < best_d:
			best_d = d
			best_rb = rb
			best_entry = entry
	if best_rb == null:
		return {"valid": false, "dy": 99.0, "in_perfect": false, "in_good": false, "progress": -1.0}
	var uid_str := String(best_entry.get("unit_id", ""))
	var udef: Dictionary = GameCatalog.UNITS.get(uid_str, {})
	var rarity := String(udef.get("rarity", "common"))
	var rarity_perf_scale := 1.00 if rarity == "common" else (0.85 if rarity == "rare" else 0.70)
	var sweet_y := best_rb.position.y + 0.32
	var dy := hub_p.y - sweet_y
	var grip_lv := RunState.get_mod_level("power_grip")
	# Asymmetric PERFECT & GOOD windows: upper bounds stay fixed (never widen into mid-air),
	# rarity narrows PERFECT only (1.00/0.85/0.70), while GOOD width stays unchanged.
	var perfect_up := 0.06 * rarity_perf_scale
	var perfect_down := (0.06 + float(grip_lv) * 0.014) * rarity_perf_scale
	var good_up := 0.20
	var good_down := 0.22 + float(grip_lv) * 0.040
	var prog := clampf(1.0 - maxf(0.0, dy) / 1.45, 0.0, 1.0)
	return {
		"valid": true,
		"dy": dy,
		"in_perfect": dy <= perfect_up and dy >= -perfect_down,
		"in_good": dy <= good_up and dy >= -good_down,
		"perfect_half": perfect_up,
		"good_up": good_up,
		"good_down": good_down,
		"progress": prog,
	}


func _enter_close_state(manual_brake: bool) -> void:
	var dist := physics_rig.claw_hub.position.distance_to(trolley_pos)
	cable_len = clampf(dist + 0.02, MIN_CABLE_LEN, MAX_CABLE_LEN)
	physics_rig.set_descend_slip_mode(false)
	physics_rig.set_free_open_limit(true)
	physics_rig.apply_chaos_shockwave(spawner.get_capsules())
	_clamp_timing_grade = ""
	var pitch := 1.12
	var trauma_sc := 1.0
	if manual_brake:
		var ts := get_clamp_timing_state()
		if bool(ts.get("in_perfect", false)):
			_clamp_timing_grade = "perfect"
			pitch = 1.36
			trauma_sc = 1.75
			EventBus.toast_requested.emit("★ PERFECT CLAMP! (그립·유지력 강화)", Color("#fde047"))
		elif bool(ts.get("in_good", false)):
			_clamp_timing_grade = "good"
			pitch = 1.22
			trauma_sc = 1.35
			EventBus.toast_requested.emit("★ GOOD CLAMP!", Color("#38bdf8"))
		else:
			_clamp_timing_grade = "early"
			pitch = 0.96
			trauma_sc = 0.90
			EventBus.toast_requested.emit("정밀 멈춤 (타이밍 빠름)", Color("#cbd5e1"))
	state = ClawState.CLOSE
	state_timer = 0.0
	EventBus.claw_clamp_started.emit()
	visuals.trigger_clamp_fx(physics_rig.claw_hub.position)
	FeedbackBus.trigger("small", physics_rig.claw_hub.position, {"sfx": "clamp", "pitch": pitch, "trauma_scale": trauma_sc})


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
	if not stage_active or _title_paused:
		return
	_step_tilt_state(delta)
	_step_turn_timer(delta)
	_step_claw_state(delta)
	var active_carry := state in [ClawState.CLOSE, ClawState.LIFT, ClawState.TO_CHUTE]
	var in_chute_settle := (state == ClawState.TO_CHUTE and _chute_settle_timer > 0.0) or state == ClawState.RELEASE
	physics_rig.apply_cable_pendulum(delta, trolley_pos, trolley_vel, cable_len, active_carry, state == ClawState.DESCEND, in_chute_settle)
	var lift_or_chute := state in [ClawState.LIFT, ClawState.TO_CHUTE]
	var tut_release := state == ClawState.RELEASE and TutorialManager.force_claw_success()
	_carrying_prize = physics_rig.step_cradle_grip(delta, active_carry, lift_or_chute, _vr2_switched, spawner.get_capsules(), trolley_pos, tut_release, state_timer)
	if spawner.check_chute_captures():
		_captured_this_turn = true
		visuals.trigger_capture_fx()
		_evaluate_tech_and_triad_capture()


func _evaluate_tech_and_triad_capture() -> void:
	var batch: Array[Dictionary] = spawner.last_capture_batch
	_turn_capture_count += batch.size()
	var has_tech_phys := false
	for item in batch:
		var pk := String(item.get("phys_key", "standard"))
		if pk in ["heavy", "magnet", "tumbler", "slippery"]:
			has_tech_phys = true
			break
	var is_double := _turn_capture_count >= 2
	var is_tech := _current_voltage_is_low or has_tech_phys or is_double
	if is_tech and not _turn_tech_awarded:
		_turn_tech_awarded = true
		RunState.add_gold(5)
		AudioManager.play_combat_sfx("tech_grab")
		var tag := "★ DOUBLE GRAB! +5G" if is_double else "★ TECH GRAB! +5G"
		EventBus.toast_requested.emit("%s · 푸셔 황금 토큰 + 피버 +25%% 예약!" % tag, Color("#34d399"))
	if (is_double or is_tech) and not _turn_triad_awarded:
		_turn_triad_awarded = true
		RunState.bank_claw_triad_bonus("DOUBLE GRAB" if is_double else "TECH GRAB")


func _compute_com_lock() -> bool:
	if physics_rig == null or physics_rig.claw_hub == null or spawner == null:
		return false
	if state != ClawState.IDLE and state != ClawState.DESCEND:
		return false
	var hx := physics_rig.claw_hub.position.x
	var hz := physics_rig.claw_hub.position.z
	for entry in spawner.get_capsules():
		var rb: RigidBody3D = entry.get("rb")
		if is_instance_valid(rb):
			var dx := rb.position.x - hx
			var dz := rb.position.z - hz
			if dx * dx + dz * dz <= 0.0135:
				return true
	return false


func _process(delta: float) -> void:
	if not visible:
		return
	_com_locked = _compute_com_lock()
	var t_prog := -1.0
	var t_perf := false
	if state == ClawState.DESCEND and not TutorialManager.force_claw_success():
		var ts_vis := get_clamp_timing_state()
		if bool(ts_vis.get("valid", false)):
			t_prog = float(ts_vis.get("progress", -1.0))
			t_perf = bool(ts_vis.get("in_perfect", false))
	visuals.sync_gantry_and_aim(delta, state, trolley_pos, physics_rig.claw_hub, _carrying_prize, turn_time_left, _turn_timer_active, _com_locked, t_prog, t_perf)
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
	if state != ClawState.IDLE or not _turn_timer_active or _title_paused or RunState.grabs_left <= 0 or RunState.run_over_modal_open:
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

	var laser_lv := RunState.get_mod_level("precision_laser")
	var max_spd := 1.82 + float(laser_lv) * 0.25
	if laser_lv >= 1 and Input.is_key_pressed(KEY_SHIFT):
		max_spd *= (0.40 if laser_lv == 1 else 0.30)

	var grip_lv := RunState.get_mod_level("power_grip")
	var hook_lv := RunState.get_mod_level("l_hook")
	var swivel_lv := RunState.get_mod_level("swivel")
	var grip_mult := TutorialManager.claw_grip_multiplier()
	# Calibrated physical solenoid torque in N*m (set_hinge_motor multiplies by dt for exact 60Hz/120Hz parity)
	var vr1_torque := (14.4 + float(grip_lv) * 1.05 + float(hook_lv) * 0.90 + float(swivel_lv) * 0.65) * grip_mult
	var vr2_ratio := clampf(0.165 + float(grip_lv) * 0.020 + float(swivel_lv) * 0.012 + float(hook_lv) * 0.012, 0.10, 0.25)
	if _clamp_timing_grade == "perfect":
		vr1_torque *= 1.15
		vr2_ratio = minf(0.28, vr2_ratio + 0.055)
	elif _clamp_timing_grade == "good":
		vr1_torque *= 1.07
		vr2_ratio = minf(0.26, vr2_ratio + 0.024)
	if grip_mult > 1.1:
		vr2_ratio = maxf(vr2_ratio, 0.85)
	else:
		# Physical solenoid ceiling: prevents stacked mods from reaching 100% vise-lock
		vr1_torque = minf(vr1_torque, 19.2)
	# Conserve solenoid torque across prong count (4-prong splits motor torque across 4 fingers,
	# with realistic holding-voltage droop so even Max-mod caps at ~85-90% instead of 100% vise-lock)
	var prong_n := maxi(3, physics_rig.prongs.size()) if physics_rig != null else 3
	var prong_tq_share := 3.0 / float(prong_n)
	if grip_mult <= 1.1:
		vr1_torque *= prong_tq_share
	var vr2_torque := vr1_torque * vr2_ratio * _drop_vr2_jitter
	if grip_mult <= 1.1:
		var vr2_cap := 1.67 if prong_n >= 4 else 3.55
		vr2_torque = minf(vr2_torque, vr2_cap)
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
					var hub_err := Vector2(physics_rig.claw_hub.position.x - txz.x, physics_rig.claw_hub.position.z - txz.y).length()
					if hub_err > 0.05:
						physics_rig.snap_to_trolley(trolley_pos, cable_len)
					else:
						physics_rig.claw_hub.position.x = txz.x
						physics_rig.claw_hub.position.z = txz.y
						physics_rig.claw_hub.linear_velocity.x = 0.0
						physics_rig.claw_hub.linear_velocity.z = 0.0
			else:
				var target_vel := Vector3(move.x * max_spd, 0.0, move.y * max_spd)
				trolley_vel = trolley_vel.lerp(target_vel, 1.0 - exp(-12.0 * delta))
				trolley_pos.x = clampf(trolley_pos.x + trolley_vel.x * delta, -BIN_W * 0.5 + 0.26, BIN_W * 0.5 - 0.26)
				trolley_pos.z = clampf(trolley_pos.z + trolley_vel.z * delta, -BIN_D * 0.5 + 0.26, BIN_D * 0.5 - 0.26)
				if move.length() > 0.15 and _motor_sfx_cd <= 0.0:
					AudioManager.play_sfx("motor_hum", randf_range(0.95, 1.05))
					_motor_sfx_cd = 0.14
				cable_len = lerpf(cable_len, MIN_CABLE_LEN, clampf(8.0 * delta, 0.0, 1.0))
			physics_rig.set_hinge_motor(-2.6, 16.0, delta)

		ClawState.DESCEND:
			trolley_vel = Vector3.ZERO
			_descend_elapsed += delta
			var eff_max_cable := MAX_CABLE_LEN + float(swivel_lv) * 0.06
			cable_len = minf(eff_max_cable, cable_len + 2.28 * delta)
			# Real arcade solenoid-OFF descent: soft open spring lets prongs yield past neighboring capsules
			physics_rig.set_hinge_motor(-1.5, 1.8, delta)
			physics_rig.apply_magnet_pull(delta, spawner.get_capsules())
			var tut_reached := false
			if TutorialManager.force_claw_success() and physics_rig.claw_hub != null:
				var txz2 := ClawPrizeSpawner.TUTORIAL_TARGET_XZ
				physics_rig.claw_hub.position.x = lerpf(physics_rig.claw_hub.position.x, txz2.x, clampf(14.0 * delta, 0.0, 1.0))
				physics_rig.claw_hub.position.z = lerpf(physics_rig.claw_hub.position.z, txz2.y, clampf(14.0 * delta, 0.0, 1.0))
				for entry in spawner.get_capsules():
					if bool(entry.get("tutorial_target", false)):
						var trb: RigidBody3D = entry["rb"]
						if is_instance_valid(trb):
							trb.position.x = lerpf(trb.position.x, txz2.x, clampf(18.0 * delta, 0.0, 1.0))
							trb.position.z = lerpf(trb.position.z, txz2.y, clampf(18.0 * delta, 0.0, 1.0))
							trb.linear_velocity.x *= exp(-16.0 * delta)
							trb.linear_velocity.z *= exp(-16.0 * delta)
						break
				physics_rig.claw_hub.linear_velocity.x *= 0.5
				physics_rig.claw_hub.linear_velocity.z *= 0.5
				for entry in spawner.get_capsules():
					if bool(entry.get("tutorial_target", false)) and is_instance_valid(entry["rb"]):
						var cap_rb: RigidBody3D = entry["rb"]
						if physics_rig.claw_hub.position.y <= cap_rb.position.y + 0.34:
							tut_reached = true
						break
			var dist := physics_rig.claw_hub.position.distance_to(trolley_pos)
			if cable_len - dist > 0.11 and _descend_elapsed > 0.22:
				_slack_timer += delta
			else:
				_slack_timer = 0.0
			if TutorialManager.force_claw_success():
				if tut_reached or _descend_elapsed >= 2.6:
					_enter_close_state(false)
			elif cable_len >= eff_max_cable - 0.02 or _slack_timer >= 0.11 or _descend_elapsed >= 1.85:
				_enter_close_state(false)

		ClawState.CLOSE:
			trolley_vel = Vector3.ZERO
			if TutorialManager.force_claw_success() and physics_rig.claw_hub != null:
				var txz_c := ClawPrizeSpawner.TUTORIAL_TARGET_XZ
				var damp_c := exp(-14.0 * delta)
				physics_rig.claw_hub.position.x = lerpf(physics_rig.claw_hub.position.x, txz_c.x, clampf(12.0 * delta, 0.0, 1.0))
				physics_rig.claw_hub.position.z = lerpf(physics_rig.claw_hub.position.z, txz_c.y, clampf(12.0 * delta, 0.0, 1.0))
				physics_rig.claw_hub.position.y = maxf(physics_rig.claw_hub.position.y, 0.56)
				physics_rig.claw_hub.linear_velocity *= damp_c
			physics_rig.set_hinge_motor(3.0, vr1_torque, delta)
			physics_rig.apply_magnet_pull(delta, spawner.get_capsules())
			var close_dur := maxf(0.46, 0.58 - float(hook_lv) * 0.06)
			if state_timer >= close_dur:
				state = ClawState.LIFT
				state_timer = 0.0

		ClawState.LIFT:
			trolley_vel = Vector3.ZERO
			if TutorialManager.force_claw_success() and physics_rig.claw_hub != null:
				var damp_l := exp(-8.0 * delta)
				physics_rig.claw_hub.linear_velocity.x *= damp_l
				physics_rig.claw_hub.linear_velocity.z *= damp_l
			var lift_rem := cable_len - MIN_CABLE_LEN
			var lift_spd := clampf(lift_rem * 6.0, 0.45, 1.48)
			cable_len = maxf(MIN_CABLE_LEN, cable_len - lift_spd * delta)
			var vr2_switch_len := 1.35 - float(swivel_lv) * 0.12
			if not _vr2_switched and cable_len < vr2_switch_len:
				_vr2_switched = true
				if _current_voltage_is_low:
					AudioManager.play_sfx("pulley_strain", 0.96, -2.0)
			physics_rig.set_hinge_motor(2.8, vr2_torque if _vr2_switched else vr1_torque, delta, _drop_prong_scales if _vr2_switched else [])
			physics_rig.apply_magnet_pull(delta, spawner.get_capsules())
			if cable_len <= MIN_CABLE_LEN + 0.08 and not _ceiling_thud_played:
				_ceiling_thud_played = true
				_ceiling_thud_damp = 1.0 if swivel_lv == 0 else (0.25 if swivel_lv == 1 else 0.05)
				if not TutorialManager.force_claw_success():
					_ceiling_thud_timer = 0.075
				AudioManager.play_sfx("ceiling_thud", 1.15 if _ceiling_thud_damp < 0.5 else 0.95)
				EventBus.camera_shake_requested.emit(0.15 * _ceiling_thud_damp)
			if cable_len <= MIN_CABLE_LEN + 0.05 and physics_rig.claw_hub != null:
				if physics_rig.claw_hub.linear_velocity.y > 0.35:
					physics_rig.claw_hub.linear_velocity.y *= exp(-18.0 * delta)
			if _ceiling_thud_timer > 0.0 and physics_rig.claw_hub != null:
				# Frame-rate-invariant 75ms ceiling bumper recoil pulse (damped 80%/96% by stopper Lv1/Lv2)
				_ceiling_thud_timer = maxf(0.0, _ceiling_thud_timer - delta)
				physics_rig.claw_hub.apply_central_force(Vector3(0.0, -physics_rig.claw_hub.mass * 38.0 * _ceiling_thud_damp, 0.0))
			if cable_len <= MIN_CABLE_LEN + 0.02 and _ceiling_thud_timer <= 0.0:
				_chute_settle_timer = 0.0
				state = ClawState.TO_CHUTE
				state_timer = 0.0

		ClawState.TO_CHUTE:
			var diff := Vector2(CHUTE_POS.x - trolley_pos.x, CHUTE_POS.z - trolley_pos.z)
			var dist_chute := diff.length()
			var is_tut := TutorialManager.force_claw_success()
			physics_rig.set_hinge_motor(2.6, vr2_torque, delta, _drop_prong_scales)
			physics_rig.apply_magnet_pull(delta, spawner.get_capsules())
			if dist_chute <= 0.03:
				trolley_pos.x = CHUTE_POS.x
				trolley_pos.z = CHUTE_POS.z
				trolley_vel = Vector3.ZERO
				_chute_settle_timer += delta
				var hub_vxz := 0.0
				var hub_err := 0.0
				if physics_rig.claw_hub != null:
					hub_vxz = Vector2(physics_rig.claw_hub.linear_velocity.x, physics_rig.claw_hub.linear_velocity.z).length()
					hub_err = Vector2(physics_rig.claw_hub.position.x - CHUTE_POS.x, physics_rig.claw_hub.position.z - CHUTE_POS.z).length()
				var min_dwell := 0.06 if is_tut else 0.22
				var max_dwell := 0.12 if is_tut else 0.60
				var settled := (_chute_settle_timer >= min_dwell and hub_vxz <= 0.14 and hub_err <= 0.06) or _chute_settle_timer >= max_dwell
				if settled:
					_chute_settle_timer = 0.0
					state = ClawState.RELEASE
					state_timer = 0.0
					AudioManager.play_sfx("clamp", 0.85)
			else:
				if is_tut:
					var tstep := diff.normalized() * minf(dist_chute, 2.25 * delta)
					trolley_pos.x += tstep.x
					trolley_pos.z += tstep.y
				else:
					# Smooth 0.35G gantry ramp & deceleration prevents TO_CHUTE swing drop and wall backswing
					var desired_spd := clampf(dist_chute * 3.6, 0.28, 1.32)
					var target_v := Vector3(diff.x / dist_chute * desired_spd, 0.0, diff.y / dist_chute * desired_spd)
					trolley_vel = trolley_vel.lerp(target_v, 1.0 - exp(-3.3 * delta))
					var step_v := Vector2(trolley_vel.x, trolley_vel.z) * delta
					if step_v.length() > dist_chute:
						trolley_pos.x = CHUTE_POS.x
						trolley_pos.z = CHUTE_POS.z
					else:
						trolley_pos.x += step_v.x
						trolley_pos.z += step_v.y
				trolley_vel = (trolley_pos - prev_trolley) / maxf(delta, 0.0001)

		ClawState.RELEASE:
			trolley_vel = Vector3.ZERO
			physics_rig.set_hinge_motor(-3.6, 22.0, delta)
			var post_cap_wait := 0.12 if TutorialManager.force_claw_success() else 0.65
			var release_done := state_timer >= 1.35 or (_captured_this_turn and state_timer >= post_cap_wait)
			if TutorialManager.force_claw_success() and not _captured_this_turn:
				release_done = state_timer >= 1.75
			if release_done:
				physics_rig.set_free_open_limit(false)
				state = ClawState.IDLE
				state_timer = 0.0
				if not _captured_this_turn and not TutorialManager.is_run_active() and not TutorialManager.force_claw_success():
					RunState.add_fever_charge(0.08)
					RunState.bank_battle_fever_coins(1)
					EventBus.toast_requested.emit("아깝다! 피버 +8% · 푸셔 보너스 코인 +1 적립", Color("#fbbf24"))
				if _captured_this_turn:
					_consecutive_misses = 0
				elif not TutorialManager.is_run_active():
					_consecutive_misses += 1
					if _consecutive_misses == 2 and RunState.grabs_left > 0:
						EventBus.toast_requested.emit("★ 연속 빈손 보정! 다음 뽑기 정상 전압·균형 집게 보장!", Color("#6ee7b7"))
				EventBus.claw_turn_finished.emit(_captured_this_turn)
				_init_drop_solenoid_profile()
				reset_turn_timer()


func _on_claw_reroll_requested() -> void:
	if state != ClawState.IDLE or TutorialManager.lock_claw_to_tutorial_target():
		return
	if spawner != null:
		spawner.respawn_bin_capsules()
	AudioManager.play_sfx("merge_chime", 1.06)
	EventBus.toast_requested.emit("★ 크레인 캡슐 라인업 리롤 완료!", Color("#38bdf8"))
