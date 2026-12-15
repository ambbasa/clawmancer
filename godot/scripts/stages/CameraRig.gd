class_name CameraRig
extends Node3D

## Smooth rail camera controller with wide workshop framing, 3-mode Claw view
## (0: Front Full Workshop, 1: Side Depth Aim, 2: 360° Exterior/Workshop Orbit),
## and summed-sine trauma shake.

var camera: Camera3D
var _tween: Tween
var _base_pos: Vector3 = Vector3(-4.2, 1.32, 11.15)
var _base_look: Vector3 = Vector3(-4.2, 0.92, 0.0)
var _trauma: float = 0.0
var _shake_t: float = 0.0
var _claw_view_mode: int = 0   # 0=Front, 1=Side Aim, 2=360 Exterior Orbit
var _orbit_yaw: float = 0.62   # ~35 deg 3/4 exterior angle by default
var _orbit_dist: float = 11.4
var _orbit_dragging: bool = false
var _current_phase: String = "CLAW"

const CLAW_CENTER := Vector3(-4.2, 0.92, 0.0)
const STAGE_ORBIT := {
	"CLAW": {"center": Vector3(-4.2, 0.92, 0.0), "dist": 11.4, "height": 1.35},
	"PUSHER": {"center": Vector3(6.2, 0.25, 0.4), "dist": 6.8, "height": 2.0},
	"PREP": {"center": Vector3(14.2, 0.25, 0.2), "dist": 8.8, "height": 4.4},
	"BATTLE": {"center": Vector3(14.2, 0.35, 0.2), "dist": 8.8, "height": 4.0},
}
const PRESETS := {
	"CLAW": {"pos": Vector3(-4.2, 1.32, 11.15), "look": Vector3(-4.2, 0.92, 0.0)},
	"CLAW_SIDE": {"pos": Vector3(0.45, 1.65, 4.65), "look": Vector3(-4.2, 1.05, 0.0)},
	"PUSHER": {"pos": Vector3(6.2, 2.25, 7.15), "look": Vector3(6.2, 0.14, 0.2)},
	"PUSHER_SIDE": {"pos": Vector3(10.6, 2.1, 4.2), "look": Vector3(6.2, 0.25, 0.3)},
	"PREP": {"pos": Vector3(14.2, 5.6, 5.9), "look": Vector3(14.2, 0.2, 0.2)},
	"PREP_SIDE": {"pos": Vector3(18.8, 4.6, 4.4), "look": Vector3(14.2, 0.2, 0.2)},
	"BATTLE": {"pos": Vector3(14.2, 4.8, 6.4), "look": Vector3(14.2, 0.35, 0.2)},
	"BATTLE_SIDE": {"pos": Vector3(18.8, 4.2, 4.8), "look": Vector3(14.2, 0.35, 0.2)},
}


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.fov = 38.0
	camera.near = 0.1
	camera.far = 90.0
	camera.current = true
	add_child(camera)

	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.claw_side_view_toggled.connect(_on_side_view_toggled)
	EventBus.camera_shake_requested.connect(add_trauma)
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


func cycle_claw_view() -> int:
	_claw_view_mode = (_claw_view_mode + 1) % 3
	if _claw_view_mode == 2:
		var cfg: Dictionary = STAGE_ORBIT.get(_current_phase, STAGE_ORBIT["CLAW"])
		_orbit_yaw = 0.62
		_orbit_dist = float(cfg["dist"])
	_transition_to_current()
	return _claw_view_mode


func snap_to_phase(phase_name: String) -> void:
	_current_phase = phase_name
	var target := _resolve_target()
	_base_pos = target["pos"]
	_base_look = target["look"]
	camera.position = _base_pos
	camera.look_at(_base_look, Vector3.UP)


func _on_phase_changed(new_phase: String, _prev_phase: String) -> void:
	_current_phase = new_phase
	_transition_to_current()


func _on_side_view_toggled(is_side: bool) -> void:
	_claw_view_mode = 1 if is_side else 0
	if _current_phase == "CLAW":
		_transition_to_current()


func _resolve_target() -> Dictionary:
	if _claw_view_mode == 1:
		var side_key := "%s_SIDE" % _current_phase
		if PRESETS.has(side_key):
			return PRESETS[side_key]
	if _claw_view_mode == 2:
		var cfg: Dictionary = STAGE_ORBIT.get(_current_phase, STAGE_ORBIT["CLAW"])
		var ctr: Vector3 = cfg["center"]
		return {
			"pos": ctr + Vector3(sin(_orbit_yaw) * _orbit_dist, float(cfg["height"]), cos(_orbit_yaw) * _orbit_dist),
			"look": ctr,
		}
	return PRESETS.get(_current_phase, PRESETS["CLAW"])


func _transition_to_current() -> void:
	var p := _resolve_target()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.set_ignore_time_scale(true)
	_tween.tween_property(self, "_base_pos", p["pos"], 0.35)
	_tween.tween_property(self, "_base_look", p["look"], 0.35)


func _unhandled_input(event: InputEvent) -> void:
	if _claw_view_mode != 2:
		_orbit_dragging = false
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbit_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_orbit_dist = clampf(_orbit_dist - 0.7, 6.2, 16.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_orbit_dist = clampf(_orbit_dist + 0.7, 6.2, 16.0)
	elif event is InputEventMouseMotion and _orbit_dragging:
		var mm := event as InputEventMouseMotion
		_orbit_yaw -= mm.relative.x * 0.0085
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_orbit_yaw -= sd.relative.x * 0.0095


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.0001)
	var root_vp := get_tree().root if get_tree() != null else null
	if root_vp != null and camera != null:
		var ws := DisplayServer.window_get_size()
		var sz := Vector2(ws.x, ws.y) if (ws.x > 0 and ws.y > 0) else root_vp.get_visible_rect().size
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		if sz.y > 0.0 and sz.x < sz.y:
			var aspect := sz.x / sz.y
			camera.fov = clampf(38.0 + (1.0 - aspect) * 26.0, 38.0, 52.0)
		else:
			camera.fov = 38.0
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
			var desired := ctr + Vector3(sin(_orbit_yaw) * _orbit_dist, float(cfg["height"]), cos(_orbit_yaw) * _orbit_dist)
			_base_pos = _base_pos.lerp(desired, clampf(10.0 * real_dt, 0.0, 1.0))
			_base_look = ctr

	var offset := Vector3.ZERO
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - 1.8 * real_dt)
		var shake := _trauma * _trauma * 0.16
		_shake_t += real_dt * 32.0
		offset = Vector3(shake * sin(_shake_t * 1.7), shake * sin(_shake_t * 2.3), 0.0)
	camera.position = _base_pos + offset
	if camera.position.distance_squared_to(_base_look) > 0.001:
		camera.look_at(_base_look, Vector3.UP)
