class_name CameraRig
extends Node3D

## Smooth rail camera controller with per-phase presets, claw side-view toggle,
## and summed-sine trauma shake (game-feel pattern — zero per-frame random buzz).

var camera: Camera3D
var _tween: Tween
var _base_pos: Vector3 = Vector3(-3.8, 2.35, 5.2)
var _base_look: Vector3 = Vector3(-3.8, 1.02, 0.0)
var _trauma: float = 0.0
var _shake_t: float = 0.0
var _side_view: bool = false
var _current_phase: String = "CLAW"

const PRESETS := {
	"CLAW": {"pos": Vector3(-3.8, 2.35, 5.2), "look": Vector3(-3.8, 1.02, 0.0)},
	"CLAW_SIDE": {"pos": Vector3(-0.35, 2.15, 2.95), "look": Vector3(-3.8, 0.92, 0.0)},
	"PUSHER": {"pos": Vector3(-3.8, 2.55, 6.45), "look": Vector3(-3.8, 0.25, 3.0)},
	"PREP": {"pos": Vector3(3.4, 5.8, 5.6), "look": Vector3(3.4, 0.2, 0.2)},
	"BATTLE": {"pos": Vector3(3.4, 4.7, 6.1), "look": Vector3(3.4, 0.35, 0.2)},
}


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.fov = 34.0
	camera.near = 0.1
	camera.far = 80.0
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
		ca.dof_blur_far_distance = 13.5
		ca.dof_blur_far_transition = 4.5
		ca.dof_blur_amount = 0.04
		camera.attributes = ca
	else:
		camera.attributes = null


func snap_to_phase(phase_name: String) -> void:
	_current_phase = phase_name
	var key := "CLAW_SIDE" if (phase_name == "CLAW" and _side_view) else phase_name
	var p: Dictionary = PRESETS.get(key, PRESETS["CLAW"])
	_base_pos = p["pos"]
	_base_look = p["look"]
	camera.position = _base_pos
	camera.look_at(_base_look, Vector3.UP)


func _on_phase_changed(new_phase: String, _prev_phase: String) -> void:
	_current_phase = new_phase
	_transition_to_current()


func _on_side_view_toggled(is_side: bool) -> void:
	_side_view = is_side
	if _current_phase == "CLAW":
		_transition_to_current()


func _transition_to_current() -> void:
	var key := "CLAW_SIDE" if (_current_phase == "CLAW" and _side_view) else _current_phase
	var p: Dictionary = PRESETS.get(key, PRESETS["CLAW"])
	var target_pos: Vector3 = p["pos"]
	var target_look: Vector3 = p["look"]
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.set_ignore_time_scale(true)
	_tween.tween_property(self, "_base_pos", target_pos, 0.35)
	_tween.tween_property(self, "_base_look", target_look, 0.35)


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.0001)
	var offset := Vector3.ZERO
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - 1.8 * real_dt)
		var shake := _trauma * _trauma * 0.16
		_shake_t += real_dt * 32.0
		offset = Vector3(shake * sin(_shake_t * 1.7), shake * sin(_shake_t * 2.3), 0.0)
	camera.position = _base_pos + offset
	if camera.position.distance_squared_to(_base_look) > 0.001:
		camera.look_at(_base_look, Vector3.UP)
