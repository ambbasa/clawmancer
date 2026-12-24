class_name CameraRig
extends Node3D

## Smooth pivot camera controller for TRUE Layout 09 90-deg L-Corner Workshop.
## Supports 0.18s one-touch Front/Side snap (Q/E, Tab, Right-Click), direct 1-finger/mouse
## free orbit + 2-finger pinch / wheel zoom in CLAW & PUSHER, and full 360° mode.

var camera: Camera3D
var _tween: Tween
var _base_pos: Vector3 = Vector3(-1.95, 1.08, 1.75)
var _base_look: Vector3 = Vector3(-1.95, 0.96, -3.55)
var _trauma: float = 0.0
var _shake_t: float = 0.0
var _fov_punch: float = 0.0
var _fov_punch_decay_rate: float = 18.0
var _finisher_t: float = 0.0
var _finisher_dur: float = 0.0
var _finisher_target: Vector3 = Vector3.ZERO
var _finisher_push_ratio: float = 0.18
var _finisher_dutch_rad: float = 0.0
var _claw_view_mode: int = 0   # 0=Front, 1=Side Aim (90 deg), 2=360 Orbit
var _orbit_yaw: float = 0.62
var _orbit_dist: float = 8.4
var _orbit_dragging: bool = false
var _title_orbit_active: bool = false
var _title_orbit_t: float = 0.0
var _free_yaw: float = 0.0
var _free_pitch: float = 0.0
var _free_zoom: float = 1.0
var _free_dragging: bool = false
var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0
var _current_phase: String = "CLAW"
var _parallax_target := Vector2.ZERO
var _parallax_cur := Vector2.ZERO
var _mouse_moved: bool = false

const SNAP_DURATION := 0.18
const PHASE_DURATION := 0.35
const MAX_PARALLAX_YAW_DEG := 8.5
const MAX_PARALLAX_PITCH_DEG := 4.5
const MAX_FREE_YAW_RAD := deg_to_rad(55.0)
const MIN_FREE_PITCH_RAD := deg_to_rad(-18.0)
const MAX_FREE_PITCH_RAD := deg_to_rad(34.0)
const MIN_FREE_ZOOM := 0.68
const MAX_FREE_ZOOM := 1.28

const STAGE_ORBIT := {
	"CLAW": {"center": Vector3(-1.95, 0.92, -3.55), "dist": 6.4, "height": 1.25, "yaw": 0.62},
	"PUSHER": {"center": Vector3(3.75, 0.48, 1.35), "dist": 4.4, "height": 1.45, "yaw": -1.35},
	"PREP": {"center": Vector3(-1.45, -0.10, 2.05), "dist": 8.8, "height": 4.35, "yaw": -0.68},
	"BATTLE": {"center": Vector3(-1.35, -0.05, 2.05), "dist": 9.6, "height": 4.55, "yaw": -0.68},
}
const PRESETS := {
	"CLAW": {"pos": Vector3(-1.95, 1.08, 1.75), "look": Vector3(-1.95, 0.96, -3.55)},
	"CLAW_SIDE": {"pos": Vector3(1.45, 1.20, -3.55), "look": Vector3(-1.95, 0.72, -3.55)},
	"PUSHER": {"pos": Vector3(-0.68, 1.34, 1.35), "look": Vector3(3.75, 0.78, 1.35)},
	"PUSHER_SIDE": {"pos": Vector3(-0.35, 1.62, 4.25), "look": Vector3(3.75, 0.36, 1.35)},
	"PREP": {"pos": Vector3(-5.85, 4.40, 6.65), "look": Vector3(-1.50, -0.15, 2.05)},
	"PREP_SIDE": {"pos": Vector3(-1.50, 4.65, 7.75), "look": Vector3(-1.50, -0.15, 2.05)},
	"BATTLE": {"pos": Vector3(-6.75, 4.95, 7.65), "look": Vector3(-1.35, -0.10, 2.05)},
	"BATTLE_SIDE": {"pos": Vector3(-1.35, 5.10, 9.05), "look": Vector3(-1.35, -0.10, 2.05)},
}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = 50.0
	camera.near = 0.1
	camera.far = 90.0
	camera.current = true
	add_child(camera)

	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.claw_side_view_toggled.connect(_on_side_view_toggled)
	EventBus.camera_shake_requested.connect(add_trauma)
	EventBus.camera_zoom_punch_requested.connect(add_zoom_punch)
	EventBus.camera_finisher_push_requested.connect(trigger_finisher_push)
	EventBus.profile_changed.connect(_apply_profile)
	_apply_profile(ProfileManager.profile)
	snap_to_phase("CLAW")


func _apply_profile(profile: RenderProfile) -> void:
	if camera == null or profile == null:
		return
	if profile.enable_postfx:
		var ca := CameraAttributesPractical.new()
		ca.dof_blur_far_enabled = true
		ca.dof_blur_far_distance = 16.0
		ca.dof_blur_far_transition = 5.0
		ca.dof_blur_amount = 0.035
		camera.attributes = ca
	else:
		camera.attributes = null


func get_claw_view_mode() -> int:
	return _claw_view_mode


func set_title_orbit_active(active: bool) -> void:
	_title_orbit_active = active
	if active:
		_title_orbit_t = 0.0
	else:
		_transition_to_current(0.65)


func is_title_orbit_active() -> bool:
	return _title_orbit_active


func reset_free_orbit() -> void:
	_free_yaw = 0.0
	_free_pitch = 0.0
	_free_zoom = 1.0
	_free_dragging = false
	_touches.clear()
	_prev_pinch_dist = 0.0


func set_claw_view_mode(mode: int, fast_snap: bool = true) -> int:
	_claw_view_mode = posmod(mode, 3)
	reset_free_orbit()
	if _claw_view_mode == 2:
		var cfg: Dictionary = STAGE_ORBIT.get(_current_phase, STAGE_ORBIT["CLAW"])
		_orbit_yaw = float(cfg.get("yaw", 0.62))
		_orbit_dist = float(cfg["dist"])
	_transition_to_current(SNAP_DURATION if fast_snap else PHASE_DURATION)
	EventBus.claw_view_mode_changed.emit(_claw_view_mode)
	return _claw_view_mode


func toggle_front_side_snap() -> int:
	var next_mode := 1 if _claw_view_mode == 0 else 0
	return set_claw_view_mode(next_mode, true)


func cycle_claw_view() -> int:
	return set_claw_view_mode((_claw_view_mode + 1) % 3, true)


func snap_to_phase(phase_name: String) -> void:
	_current_phase = phase_name
	reset_free_orbit()
	var target := _resolve_target()
	_base_pos = target["pos"]
	_base_look = target["look"]
	_parallax_cur = Vector2.ZERO
	_parallax_target = Vector2.ZERO
	_fov_punch = 0.0
	_finisher_t = 0.0
	_finisher_dur = 0.0
	camera.position = _base_pos
	camera.look_at(_base_look, Vector3.UP)


func _on_phase_changed(new_phase: String, _prev_phase: String) -> void:
	_current_phase = new_phase
	_parallax_target = Vector2.ZERO
	_fov_punch = 0.0
	_finisher_t = 0.0
	_finisher_dur = 0.0
	reset_free_orbit()
	_transition_to_current(PHASE_DURATION)


func _on_side_view_toggled(is_side: bool) -> void:
	set_claw_view_mode(1 if is_side else 0, true)


func _clamp_room_orbit_pos(pos: Vector3) -> Vector3:
	if _current_phase in ["CLAW", "PUSHER"]:
		pos.x = minf(pos.x, 4.25)
		pos.z = maxf(pos.z, -4.25)
	return pos


func _resolve_target() -> Dictionary:
	if _claw_view_mode == 1:
		var side_key := "%s_SIDE" % _current_phase
		if PRESETS.has(side_key):
			return PRESETS[side_key]
	if _claw_view_mode == 2:
		var cfg: Dictionary = STAGE_ORBIT.get(_current_phase, STAGE_ORBIT["CLAW"])
		var ctr: Vector3 = cfg["center"]
		var orb_pos := _clamp_room_orbit_pos(ctr + Vector3(sin(_orbit_yaw) * _orbit_dist, float(cfg["height"]), cos(_orbit_yaw) * _orbit_dist))
		return {
			"pos": orb_pos,
			"look": ctr,
		}
	return PRESETS.get(_current_phase, PRESETS["CLAW"])


func _transition_to_current(duration: float = PHASE_DURATION) -> void:
	var p := _resolve_target()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.set_ignore_time_scale(true)
	_tween.tween_property(self, "_base_pos", p["pos"], duration)
	_tween.tween_property(self, "_base_look", p["look"], duration)


func _can_free_orbit() -> bool:
	return _claw_view_mode != 2 and (_current_phase in ["CLAW", "PUSHER"])


func _can_zoom_only() -> bool:
	return _claw_view_mode != 2 and (_current_phase in ["PREP", "BATTLE"])


func _is_battle_dragging_unit() -> bool:
	var p := get_parent()
	if p != null:
		var bs := p.get_node_or_null("BattleStage")
		if bs != null and bs.has_method("is_dragging_unit"):
			return bool(bs.call("is_dragging_unit"))
	return false


func _unhandled_input(event: InputEvent) -> void:
	# Multi-touch tracking for 1-finger drag orbit + 2-finger pinch zoom (isolated from HUD via _unhandled_input)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		if _touches.size() == 2:
			var pts := _touches.values()
			_prev_pinch_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
		else:
			_prev_pinch_dist = 0.0
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _is_battle_dragging_unit():
			_orbit_dragging = false
			return
		if _claw_view_mode == 2:
			_orbit_yaw -= sd.relative.x * 0.0095
			return
		if _can_zoom_only() and _touches.size() >= 2:
			var pts_z := _touches.values()
			var dist_z: float = (pts_z[0] as Vector2).distance_to(pts_z[1] as Vector2)
			if _prev_pinch_dist > 8.0 and dist_z > 8.0:
				_free_zoom = clampf(_free_zoom * (_prev_pinch_dist / dist_z), MIN_FREE_ZOOM, 1.38)
			_prev_pinch_dist = dist_z
			return
		if _can_free_orbit():
			if _touches.size() >= 2:
				var pts := _touches.values()
				var dist: float = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
				if _prev_pinch_dist > 8.0 and dist > 8.0:
					var ratio := _prev_pinch_dist / dist
					_free_zoom = clampf(_free_zoom * ratio, MIN_FREE_ZOOM, MAX_FREE_ZOOM)
				_prev_pinch_dist = dist
			else:
				_free_yaw = clampf(_free_yaw - sd.relative.x * 0.0065, -MAX_FREE_YAW_RAD, MAX_FREE_YAW_RAD)
				_free_pitch = clampf(_free_pitch + sd.relative.y * 0.0048, MIN_FREE_PITCH_RAD, MAX_FREE_PITCH_RAD)
		return

	# Track mouse drag orbit + subtle mouse parallax
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _is_battle_dragging_unit():
			_orbit_dragging = false
			return
		if _claw_view_mode == 2 and _orbit_dragging:
			_orbit_yaw -= mm.relative.x * 0.0085
			return
		if _can_free_orbit() and _free_dragging:
			_free_yaw = clampf(_free_yaw - mm.relative.x * 0.0060, -MAX_FREE_YAW_RAD, MAX_FREE_YAW_RAD)
			_free_pitch = clampf(_free_pitch + mm.relative.y * 0.0045, MIN_FREE_PITCH_RAD, MAX_FREE_PITCH_RAD)
			return
		var vp := get_viewport()
		if vp != null:
			var sz := vp.get_visible_rect().size
			if sz.x > 1.0 and sz.y > 1.0:
				_mouse_moved = true
				var nx := clampf((mm.position.x / sz.x) * 2.0 - 1.0, -1.0, 1.0)
				var ny := clampf((mm.position.y / sz.y) * 2.0 - 1.0, -1.0, 1.0)
				_parallax_target = Vector2(nx, ny)
		return

	# One-touch 0.18s snap (Q / E / Tab / Right-Click) during CLAW Front/Side views
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if _current_phase == "CLAW":
			if k == KEY_TAB:
				toggle_front_side_snap()
				get_viewport().set_input_as_handled()
				return
			if _claw_view_mode != 2 and (k == KEY_Q or k == KEY_E):
				toggle_front_side_snap()
				get_viewport().set_input_as_handled()
				return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if _claw_view_mode == 2:
			if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE or (mb.button_index == MOUSE_BUTTON_LEFT and not _is_battle_dragging_unit()):
				_orbit_dragging = mb.pressed
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				_orbit_dist = clampf(_orbit_dist - 0.7, 4.4, 15.0)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				_orbit_dist = clampf(_orbit_dist + 0.7, 4.4, 15.0)
		elif _can_zoom_only():
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				_free_zoom = clampf(_free_zoom - 0.08, MIN_FREE_ZOOM, 1.38)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				_free_zoom = clampf(_free_zoom + 0.08, MIN_FREE_ZOOM, 1.38)
		elif _can_free_orbit():
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_free_dragging = mb.pressed
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				_free_zoom = clampf(_free_zoom - 0.08, MIN_FREE_ZOOM, MAX_FREE_ZOOM)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				_free_zoom = clampf(_free_zoom + 0.08, MIN_FREE_ZOOM, MAX_FREE_ZOOM)
			elif _current_phase == "CLAW" and mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				toggle_front_side_snap()
				get_viewport().set_input_as_handled()


func add_trauma(amount: float) -> void:
	var shake_scale := SaveManager.get_screen_shake_scale()
	if shake_scale <= 0.001:
		_trauma = 0.0
		return
	_trauma = clampf(_trauma + amount * shake_scale, 0.0, 1.0)


func get_trauma() -> float:
	return _trauma


func clear_trauma() -> void:
	_trauma = 0.0


func add_zoom_punch(fov_delta: float, duration: float = 0.25) -> void:
	var shake_scale := SaveManager.get_screen_shake_scale()
	if shake_scale <= 0.001:
		_fov_punch = 0.0
		return
	var scaled := clampf(fov_delta * shake_scale, -7.0, 4.0)
	if absf(scaled) >= absf(_fov_punch):
		_fov_punch = scaled
	_fov_punch_decay_rate = maxf(6.0, absf(_fov_punch) / maxf(0.10, duration))


func get_fov_punch() -> float:
	return _fov_punch


func trigger_finisher_push(world_pos: Vector3, hold_sec: float = 0.42, push_ratio: float = 0.18, dutch_deg: float = 3.0) -> void:
	var shake_scale := SaveManager.get_screen_shake_scale()
	if shake_scale <= 0.001:
		_finisher_t = 0.0
		_finisher_dur = 0.0
		return
	_finisher_target = world_pos
	_finisher_dur = clampf(hold_sec, 0.18, 0.65)
	_finisher_t = _finisher_dur
	_finisher_push_ratio = clampf(push_ratio * maxf(0.35, shake_scale), 0.05, 0.24)
	_finisher_dutch_rad = deg_to_rad(clampf(dutch_deg, -5.0, 5.0) * shake_scale)


func is_finisher_push_active() -> bool:
	return _finisher_t > 0.001 and _finisher_dur > 0.001


func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.0001)
	var root_vp := get_tree().root if get_tree() != null else null
	var is_portrait := false
	if root_vp != null and camera != null:
		var ws := DisplayServer.window_get_size()
		var sz := Vector2(ws.x, ws.y) if (ws.x > 0 and ws.y > 0) else root_vp.get_visible_rect().size
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		is_portrait = sz.y > 0.0 and sz.x < sz.y
		var is_portrait_arcade := is_portrait and (_current_phase in ["CLAW", "PUSHER"]) and _claw_view_mode == 0
		if is_portrait:
			var aspect := sz.x / sz.y
			camera.fov = clampf(54.0 + (1.0 - aspect) * 14.0, 54.0, 62.0) if is_portrait_arcade else clampf(50.0 + (1.0 - aspect) * 20.0, 50.0, 60.0)
		else:
			camera.fov = 52.0 if ((_current_phase in ["CLAW", "PUSHER"]) and _claw_view_mode == 0) else 50.0
		if absf(_fov_punch) > 0.001:
			_fov_punch = move_toward(_fov_punch, 0.0, _fov_punch_decay_rate * real_dt)
			if absf(_fov_punch) <= 0.001:
				_fov_punch = 0.0
			camera.fov = clampf(camera.fov + _fov_punch, 36.0, 68.0)
	if _title_orbit_active:
		_title_orbit_t += real_dt
		var t_yaw := -0.55 + sin(_title_orbit_t * 0.14) * 0.40
		var t_ctr := Vector3(0.15, 0.85, -0.35)
		var t_pos := Vector3(t_ctr.x + sin(t_yaw) * 7.6, 3.35, t_ctr.z + cos(t_yaw) * 7.6)
		_base_pos = _base_pos.lerp(t_pos, clampf(2.2 * real_dt, 0.0, 1.0))
		_base_look = _base_look.lerp(t_ctr, clampf(2.2 * real_dt, 0.0, 1.0))
		camera.position = _base_pos
		if camera.position.distance_squared_to(_base_look) > 0.001:
			camera.look_at(_base_look, Vector3.UP)
		return
	if _claw_view_mode == 2:
		var q := Input.is_key_pressed(KEY_Q)
		var e := Input.is_key_pressed(KEY_E)
		if q:
			_orbit_yaw -= 1.35 * real_dt
		if e:
			_orbit_yaw += 1.35 * real_dt
		if _tween == null or not _tween.is_running():
			var cfg: Dictionary = STAGE_ORBIT.get(_current_phase, STAGE_ORBIT["CLAW"])
			var ctr: Vector3 = cfg["center"]
			var desired := _clamp_room_orbit_pos(ctr + Vector3(sin(_orbit_yaw) * _orbit_dist, float(cfg["height"]), cos(_orbit_yaw) * _orbit_dist))
			_base_pos = _base_pos.lerp(desired, clampf(10.0 * real_dt, 0.0, 1.0))
			_base_look = ctr

	var look_pt := _base_look
	var base_pos_adj := _base_pos
	if is_portrait and _claw_view_mode == 0:
		if _current_phase == "CLAW":
			# Snug showcase framing on phones: marquee clears top HUD, capsules fill center
			base_pos_adj += Vector3(0.0, 0.12, 0.55)
			look_pt += Vector3(0.0, 0.04, 0.0)
		elif _current_phase == "PUSHER":
			# Centered on Pusher cabinet & coin bed with zero right-edge marquee clipping
			base_pos_adj += Vector3(-0.55, 0.06, 0.0)
			look_pt += Vector3(0.0, 0.02, 0.0)

	# Apply direct free orbit + pinch zoom (and subtle mouse parallax when not manually orbited)
	var cam_pos := base_pos_adj
	var has_free_adjust := absf(_free_yaw) > 0.001 or absf(_free_pitch) > 0.001 or absf(_free_zoom - 1.0) > 0.001
	if (_can_free_orbit() or _can_zoom_only()) and has_free_adjust:
		var rel := (base_pos_adj - look_pt) * _free_zoom
		rel = rel.rotated(Vector3.UP, _free_yaw)
		var right_axis := rel.cross(Vector3.UP).normalized()
		if right_axis.length_squared() > 0.001:
			rel = rel.rotated(right_axis, _free_pitch)
		cam_pos = look_pt + rel
		_parallax_cur = _parallax_cur.lerp(Vector2.ZERO, clampf(8.0 * real_dt, 0.0, 1.0))
	elif _current_phase == "CLAW" and _claw_view_mode != 2 and _mouse_moved:
		_parallax_cur = _parallax_cur.lerp(_parallax_target, clampf(8.5 * real_dt, 0.0, 1.0))
		var rel := base_pos_adj - look_pt
		var yaw_rad := -_parallax_cur.x * deg_to_rad(MAX_PARALLAX_YAW_DEG)
		var pitch_rad := -_parallax_cur.y * deg_to_rad(MAX_PARALLAX_PITCH_DEG)
		rel = rel.rotated(Vector3.UP, yaw_rad)
		var right_axis := rel.cross(Vector3.UP).normalized()
		if right_axis.length_squared() > 0.001:
			rel = rel.rotated(right_axis, pitch_rad)
		cam_pos = look_pt + rel
	else:
		_parallax_cur = _parallax_cur.lerp(Vector2.ZERO, clampf(8.0 * real_dt, 0.0, 1.0))

	var offset := Vector3.ZERO
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - 1.8 * real_dt)
		if _trauma > 0.0:
			var shake := _trauma * _trauma * 0.16
			_shake_t += real_dt * 32.0
			offset = Vector3(shake * sin(_shake_t * 1.7), shake * sin(_shake_t * 2.3), 0.0)
	var dutch_roll := 0.0
	if _finisher_t > 0.0 and _finisher_dur > 0.001:
		_finisher_t = maxf(0.0, _finisher_t - real_dt)
		var prog := 1.0 - (_finisher_t / _finisher_dur)
		var env := 0.0
		if prog < 0.18:
			env = smoothstep(0.0, 0.18, prog)
		elif prog < 0.58:
			env = 1.0
		else:
			env = 1.0 - smoothstep(0.58, 1.0, prog)
		cam_pos = cam_pos.lerp(_finisher_target, _finisher_push_ratio * env)
		look_pt = look_pt.lerp(_finisher_target, 0.25 * env)
		dutch_roll = _finisher_dutch_rad * env
	camera.position = cam_pos + offset
	if camera.position.distance_squared_to(look_pt) > 0.001:
		camera.look_at(look_pt, Vector3.UP)
		if absf(dutch_roll) > 0.0005:
			camera.rotate_object_local(Vector3.FORWARD, dutch_roll)
