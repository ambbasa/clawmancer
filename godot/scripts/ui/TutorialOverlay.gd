class_name TutorialOverlay
extends Control

var _hud: HUD
var _panel: PanelContainer
var _lbl: Label
var _finger: Label
var _skip: Button
var _settings: Button
var _dim: ColorRect
var _highlight: Panel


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
	_panel.offset_top = 118
	_panel.custom_minimum_size = Vector2(520, 0)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color("#f6ebd4f2")
	ps.border_color = Color("#b8893c")
	ps.set_border_width_all(3)
	ps.set_corner_radius_all(14)
	ps.content_margin_left = 16
	ps.content_margin_right = 16
	ps.content_margin_top = 12
	ps.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", ps)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_lbl = Label.new()
	_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl.add_theme_font_size_override("font_size", 20)
	_lbl.add_theme_color_override("font_color", Color("#3b2412"))
	_panel.add_child(_lbl)
	_finger = Label.new()
	_finger.text = "👆"
	_finger.add_theme_font_size_override("font_size", 42)
	_finger.visible = false
	add_child(_finger)
	_skip = Button.new()
	_skip.text = "건너뛰기"
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skip.offset_top = 12
	_skip.offset_right = -12
	_skip.pressed.connect(func(): TutorialManager.skip_tutorial())
	add_child(_skip)
	gui_input.connect(_on_gui_input)
	hide_step()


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


func show_step(st: Dictionary, grid: Vector2i) -> void:
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP if bool(st.get("tap", false)) else Control.MOUSE_FILTER_IGNORE
	_skip.visible = TutorialManager.should_play_tutorial()
	_lbl.text = String(st.get("line", ""))
	var hud_key: String = String(st.get("hud", ""))
	_finger.visible = hud_key != ""
	if hud_key != "" and _hud != null:
		var target: Control = null
		match hud_key:
			"action":
				target = _hud._btn_action
			"next_wave":
				target = _hud._btn_next_wave
			"dpad":
				target = _hud._dpad_box
		if target != null:
			_position_highlight(target)
		else:
			_highlight.visible = false
	else:
		_highlight.visible = false
	_dim.visible = bool(st.get("tap", false)) or hud_key != ""


func show_hint(line: String, highlight: Control = null) -> void:
	visible = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl.text = line
	_skip.visible = false
	_dim.visible = false
	if highlight != null:
		_position_highlight(highlight)
	else:
		_highlight.visible = false


func hide_step() -> void:
	visible = false
	_highlight.visible = false
	_finger.visible = false
	_dim.visible = false


func _position_highlight(target: Control) -> void:
	var r: Rect2 = target.get_global_rect()
	_highlight.global_position = r.position - Vector2(6, 6)
	_highlight.size = r.size + Vector2(12, 12)
	_highlight.visible = true
	_finger.global_position = r.position + Vector2(r.size.x * 0.5 - 16, r.size.y + 6)
	_finger.visible = true


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch and event.pressed:
		TutorialManager.on_tap_advance()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		TutorialManager.on_tap_advance()