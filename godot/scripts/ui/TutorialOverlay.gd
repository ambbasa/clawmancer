class_name TutorialOverlay
extends Control

var _hud: HUD
var _main: Node
var _panel: PanelContainer
var _lbl: Label
var _finger: Label
var _skip: Button
var _settings: Button
var _dim: ColorRect
var _highlight: Panel

var _active_grid: Vector2i = Vector2i(-9, -9)
var _active_hud_target: Control = null
var _is_hint_mode: bool = false
var _hint_timer: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.35)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	_highlight = Panel.new()
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color(1, 0.85, 0.2, 0.22)
	hs.border_color = Color("#ffd859")
	hs.set_border_width_all(3)
	hs.set_corner_radius_all(8)
	_highlight.add_theme_stylebox_override("panel", hs)
	_highlight.visible = false
	_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_highlight)

	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.offset_top = 112
	_panel.custom_minimum_size = Vector2(540, 0)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color("#f6ebd4f2")
	ps.border_color = Color("#b8893c")
	ps.set_border_width_all(3)
	ps.set_corner_radius_all(14)
	ps.content_margin_left = 18
	ps.content_margin_right = 14
	ps.content_margin_top = 10
	ps.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", ps)
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel.add_child(hbox)

	_lbl = Label.new()
	_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl.add_theme_font_size_override("font_size", 19)
	_lbl.add_theme_color_override("font_color", Color("#3b2412"))
	_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_lbl)

	_skip = Button.new()
	_skip.text = "건너뛰기"
	_skip.custom_minimum_size = Vector2(82, 32)
	_skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skip.mouse_filter = Control.MOUSE_FILTER_STOP
	_skip.pressed.connect(func(): TutorialManager.skip_tutorial())
	hbox.add_child(_skip)

	_finger = Label.new()
	_finger.text = "▲"
	_finger.add_theme_color_override("font_color", Color("#ffd859"))
	_finger.add_theme_color_override("font_outline_color", Color("#3b2412"))
	_finger.add_theme_constant_override("outline_size", 6)
	_finger.add_theme_font_size_override("font_size", 24)
	_finger.visible = false
	_finger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_finger)

	gui_input.connect(_on_gui_input)
	hide_step()


func bind_main(main: Node) -> void:
	_main = main


func bind_hud(hud: HUD) -> void:
	_hud = hud
	if _settings == null and hud != null:
		_settings = Button.new()
		_settings.text = "도움말 다시 보기"
		_settings.pressed.connect(func(): TutorialManager.replay_help())
		hud.add_child(_settings)
		_settings.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_settings.offset_left = 12
		_settings.offset_top = 52
	_sync_replay_button()


func _sync_replay_button() -> void:
	if _settings != null and is_instance_valid(_settings):
		_settings.visible = not TutorialManager.is_run_active()


func on_phase_changed(_phase: String) -> void:
	_sync_replay_button()
	if _is_hint_mode and visible:
		hide_step()


func show_step(st: Dictionary, grid: Vector2i) -> void:
	_is_hint_mode = false
	_hint_timer = 0.0
	_active_grid = Vector2i(-9, -9)
	_active_hud_target = null
	visible = true
	var is_tap := bool(st.get("tap", false))
	mouse_filter = Control.MOUSE_FILTER_STOP if is_tap else Control.MOUSE_FILTER_IGNORE
	_skip.visible = TutorialManager.is_run_active()
	_lbl.text = String(st.get("line", ""))
	_sync_replay_button()

	var hud_key: String = String(st.get("hud", ""))
	if hud_key != "" and _hud != null:
		var target: Control = null
		match hud_key:
			"action":
				target = _hud._btn_action
			"next_wave":
				target = _hud._btn_next_wave
			"dpad":
				target = _hud._dpad_box
		if target != null and target.visible:
			_active_hud_target = target
			_position_highlight(target)
		else:
			_highlight.visible = false
			_finger.visible = false
	elif grid.x >= 0:
		_active_grid = grid
		if not _position_grid_highlight(grid):
			_highlight.visible = false
			_finger.visible = false
	else:
		_highlight.visible = false
		_finger.visible = false
	_dim.visible = is_tap


func show_hint(line: String, highlight: Control = null, duration: float = 4.2) -> void:
	_is_hint_mode = true
	_hint_timer = maxf(1.5, duration)
	_active_grid = Vector2i(-9, -9)
	_active_hud_target = null
	visible = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl.text = line
	_skip.visible = false
	_dim.visible = false
	if highlight != null and highlight.visible:
		_active_hud_target = highlight
		_position_highlight(highlight)
	else:
		_highlight.visible = false
		_finger.visible = false


func hide_step() -> void:
	_is_hint_mode = false
	_hint_timer = 0.0
	_active_grid = Vector2i(-9, -9)
	_active_hud_target = null
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_highlight.visible = false
	_finger.visible = false
	_dim.visible = false
	_sync_replay_button()


func _process(delta: float) -> void:
	if not visible:
		return
	if _is_hint_mode and _hint_timer > 0.0:
		_hint_timer = maxf(0.0, _hint_timer - delta)
		if _hint_timer <= 0.0:
			hide_step()
			return
	if _active_grid.x >= 0:
		_position_grid_highlight(_active_grid)
	elif _active_hud_target != null and is_instance_valid(_active_hud_target):
		if _active_hud_target.visible:
			_position_highlight(_active_hud_target)
		else:
			_highlight.visible = false
			_finger.visible = false


func _position_grid_highlight(grid: Vector2i) -> bool:
	if _main == null or not is_instance_valid(_main):
		return false
	var bs: Node3D = _main.get("battle_stage")
	var cam_rig: Node = _main.get("camera_rig")
	var vp_view: Control = _main.get("vp_view")
	if bs == null or cam_rig == null or vp_view == null:
		return false
	var cam: Camera3D = cam_rig.get("camera")
	if cam == null:
		return false
	var world_pt: Vector3 = bs.to_global(bs.grid_to_local(grid))
	if cam.is_position_behind(world_pt):
		_highlight.visible = false
		_finger.visible = false
		return false
	var vp_pt: Vector2 = cam.unproject_position(world_pt)
	var screen_pt: Vector2 = vp_view.get_global_transform() * vp_view.view_transform() * vp_pt
	var box := Vector2(86.0, 86.0)
	_highlight.global_position = screen_pt - box * 0.5
	_highlight.size = box
	_highlight.visible = true
	_finger.global_position = screen_pt + Vector2(-12.0, box.y * 0.5 + 4.0)
	_finger.visible = true
	return true


func _position_highlight(target: Control) -> void:
	var r: Rect2 = target.get_global_rect()
	if r.size.x <= 1.0 or r.size.y <= 1.0:
		_highlight.visible = false
		_finger.visible = false
		return
	_highlight.global_position = r.position - Vector2(6, 6)
	_highlight.size = r.size + Vector2(12, 12)
	_highlight.visible = true
	var vp_h := get_viewport_rect().size.y
	if r.position.y + r.size.y + 34.0 <= vp_h:
		_finger.text = "▲"
		_finger.global_position = r.position + Vector2(r.size.x * 0.5 - 12.0, r.size.y + 4.0)
	else:
		_finger.text = "▼"
		_finger.global_position = r.position + Vector2(r.size.x * 0.5 - 12.0, -34.0)
	_finger.visible = true


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch and event.pressed:
		TutorialManager.on_tap_advance()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		TutorialManager.on_tap_advance()