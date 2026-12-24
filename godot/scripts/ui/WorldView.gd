class_name WorldView
extends TextureRect

## Full-viewport 3D presenter + reactive Cinema Post-FX driver.
## Connects to EventBus.feedback_triggered and decays chromatic punch, speed-lines,
## 2-frame impact flash, ultimate spotlight dim, and radial zoom punch in real time.

var world: SubViewport

var _chromatic: float = 0.0
var _speedlines: float = 0.0
var _flash: float = 0.0
var _flash_color: Color = Color(1.0, 0.92, 0.72, 1.0)
var _ult_dim: float = 0.0
var _zoom_punch: float = 0.0
var _fx_time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if EventBus != null and not EventBus.feedback_triggered.is_connected(_on_feedback_triggered):
		EventBus.feedback_triggered.connect(_on_feedback_triggered)
	if EventBus != null and not EventBus.phase_changed.is_connected(_on_phase_changed):
		EventBus.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(_new_phase: String, _prev_phase: String) -> void:
	_chromatic = 0.0
	_speedlines = 0.0
	_flash = 0.0
	_ult_dim = 0.0
	_zoom_punch = 0.0
	_apply_shader_uniforms()


func _on_feedback_triggered(tier: String, _world_pos: Vector3, info: Dictionary) -> void:
	var reduce_flash: bool = bool(info.get("reduce_flashing", false))
	var flash_allowed: bool = bool(info.get("flash_allowed", false)) and not reduce_flash
	var shake_scale: float = clampf(float(info.get("shake_scale", 1.0)), 0.0, 1.0)
	var custom_col: Variant = info.get("flash_color", null)
	if custom_col is Color:
		_flash_color = custom_col as Color
	else:
		_flash_color = Color("#ffe59e") if tier == "large" else Color("#d8f3ff")

	var req_ult_dim: float = float(info.get("ult_dim", 0.0))
	var req_chroma: float = float(info.get("chromatic", -1.0))
	var req_speed: float = float(info.get("speedlines", -1.0))
	var req_zoom: float = float(info.get("zoom_punch", -1.0))

	if tier == "large":
		_chromatic = maxf(_chromatic, (req_chroma if req_chroma >= 0.0 else 0.024) * (0.35 if reduce_flash else 1.0))
		_speedlines = maxf(_speedlines, (req_speed if req_speed >= 0.0 else 0.78) * (0.30 if reduce_flash else 1.0))
		_zoom_punch = maxf(_zoom_punch, (req_zoom if req_zoom >= 0.0 else 0.038) * maxf(0.25, shake_scale))
		_ult_dim = maxf(_ult_dim, maxf(req_ult_dim, 0.46))
		if flash_allowed:
			_flash = maxf(_flash, 0.34)
	elif tier == "medium":
		_chromatic = maxf(_chromatic, (req_chroma if req_chroma >= 0.0 else 0.013) * (0.35 if reduce_flash else 1.0))
		_speedlines = maxf(_speedlines, (req_speed if req_speed >= 0.0 else 0.42) * (0.25 if reduce_flash else 1.0))
		_zoom_punch = maxf(_zoom_punch, (req_zoom if req_zoom >= 0.0 else 0.019) * maxf(0.25, shake_scale))
		if req_ult_dim > 0.01:
			_ult_dim = maxf(_ult_dim, req_ult_dim)
		if flash_allowed:
			_flash = maxf(_flash, 0.22)
	else:
		_chromatic = maxf(_chromatic, (req_chroma if req_chroma > 0.0 else 0.0038) * (0.35 if reduce_flash else 1.0))
		_zoom_punch = maxf(_zoom_punch, 0.005 * maxf(0.25, shake_scale))
		if false:
			_chromatic = maxf(_chromatic, req_chroma * (0.35 if reduce_flash else 1.0))
		if req_ult_dim > 0.0:
			_ult_dim = maxf(_ult_dim, req_ult_dim)
	_apply_shader_uniforms()


func _process(delta: float) -> void:
	if _chromatic <= 0.0002 and _speedlines <= 0.002 and _flash <= 0.002 and _ult_dim <= 0.002 and _zoom_punch <= 0.0004:
		return
	var real_dt := minf(delta / maxf(Engine.time_scale, 0.0001), 0.05)
	_fx_time += real_dt
	_chromatic = maxf(0.0, _chromatic - real_dt * 0.075)
	_speedlines = maxf(0.0, _speedlines - real_dt * 2.45)
	_flash = maxf(0.0, _flash - real_dt * 3.80)
	_ult_dim = maxf(0.0, _ult_dim - real_dt * 1.15)
	_zoom_punch = maxf(0.0, _zoom_punch - real_dt * 0.135)
	_apply_shader_uniforms()


func _apply_shader_uniforms() -> void:
	var sm := material as ShaderMaterial
	if sm == null:
		return
	sm.set_shader_parameter("chromatic_strength", _chromatic)
	sm.set_shader_parameter("speedline_strength", _speedlines)
	sm.set_shader_parameter("flash_strength", _flash)
	sm.set_shader_parameter("flash_color", _flash_color)
	sm.set_shader_parameter("ult_dim_strength", _ult_dim)
	sm.set_shader_parameter("zoom_punch", _zoom_punch)
	sm.set_shader_parameter("fx_time", _fx_time)


func view_transform() -> Transform2D:
	var tex := Vector2(world.size)
	var s := maxf(size.x / tex.x, size.y / tex.y)
	return Transform2D(0.0, Vector2(s, s), 0.0, (size - tex * s) * 0.5)


func _gui_input(event: InputEvent) -> void:
	world.push_input(event.xformed_by(view_transform().affine_inverse()), true)
