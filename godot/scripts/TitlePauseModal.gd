class_name TitlePauseModal
extends ColorRect

signal start_new_pressed()
signal continue_run_pressed()
signal resume_pressed()
signal open_hub_pressed()
signal settings_changed(muted: bool, bgm_vol: float, sfx_vol: float, reduce_motion: bool)
signal graphics_changed(gfx: Dictionary)

var _mode := "title"
var _title_lbl: Label
var _sub_lbl: Label
var _guide_lbl: Label
var _btn_continue: Button
var _btn_new: Button
var _btn_resume: Button
var _btn_hub: Button
var _settings_box: VBoxContainer
var _chk_mute: CheckBox
var _chk_reduce: CheckBox
var _chk_fullscreen: CheckBox
var _chk_vsync: CheckBox
var _chk_tilt_shift: CheckBox
var _chk_high_postfx: CheckBox
var _bgm_slider: HSlider
var _sfx_slider: HSlider
var _bgm_val_lbl: Label
var _sfx_val_lbl: Label
var _suppress_emit := false

var _style_paper_cb: Callable
var _style_btn_cb: Callable
var _make_label_cb: Callable

func _style_paper_checkbox(cb: CheckBox) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color("#f4ead6")
	norm.border_color = HUD.COL_BORDER
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(5)
	norm.content_margin_left = 8; norm.content_margin_right = 10
	norm.content_margin_top = 4; norm.content_margin_bottom = 4
	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = Color("#fbf3e2")
	hov.border_color = HUD.COL_INK
	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = Color("#efe0c2")
	prs.border_color = HUD.COL_GOLD
	cb.add_theme_stylebox_override("normal", norm)
	cb.add_theme_stylebox_override("hover", hov)
	cb.add_theme_stylebox_override("pressed", prs)
	cb.add_theme_stylebox_override("hover_pressed", prs)
	cb.add_theme_color_override("font_color", HUD.COL_INK)
	cb.add_theme_color_override("font_hover_color", HUD.COL_INK)
	cb.add_theme_color_override("font_pressed_color", HUD.COL_INK)
	cb.add_theme_font_size_override("font_size", 13)
	cb.focus_mode = Control.FOCUS_NONE

func _style_paper_slider(sl: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#d9c49c")
	track.border_color = HUD.COL_INK
	track.set_border_width_all(1)
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill := StyleBoxFlat.new()
	fill.bg_color = HUD.COL_GOLD
	fill.border_color = HUD.COL_INK
	fill.set_border_width_all(1)
	fill.set_corner_radius_all(4)
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)

func setup(style_paper_cb: Callable, style_btn_cb: Callable, make_label_cb: Callable) -> void:
	_style_paper_cb = style_paper_cb
	_style_btn_cb = style_btn_cb
	_make_label_cb = make_label_cb
	color = Color(0.07, 0.05, 0.04, 0.72)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _btn_resume != null and _btn_resume.visible:
			resume_pressed.emit())

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style_paper_cb.call(HUD.COL_CREAM, HUD.COL_BORDER, 10, 20, 10))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -280; card.offset_right = 280; card.offset_top = -235; card.offset_bottom = 235
	add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	_title_lbl = _make_label_cb.call("★ CLAWMANCER : 클로맨서 ★", HUD.COL_INK)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 22)
	vbox.add_child(_title_lbl)

	_sub_lbl = _make_label_cb.call("3D 물리 집게 × 피규어 오토배틀러 로그라이트", HUD.COL_INK_MUTED)
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_sub_lbl)

	var guide_panel := PanelContainer.new()
	guide_panel.add_theme_stylebox_override("panel", _style_paper_cb.call(HUD.COL_CARD, HUD.COL_KRAFT, 6, 10, 2))
	vbox.add_child(guide_panel)
	_guide_lbl = _make_label_cb.call(
		"조작: [WASD/방향키/스틱] 집게 이동 · [SPACE/클릭/A] 투하 및 브레이크\n" +
		"시점: [Q/E/우클릭/RB] 측면 조준 · [R/Y] 본체 흔들기 · [ESC/Start] 메뉴\n" +
		"전투: 대기석 영웅을 진열대에 배치하고 3기 합성으로 2·3성 진화!",
		HUD.COL_INK
	)
	_guide_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	guide_panel.add_child(_guide_lbl)

	_settings_box = VBoxContainer.new()
	_settings_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_settings_box)

	var bgm_row := HBoxContainer.new()
	bgm_row.add_child(_make_label_cb.call("BGM 음량", HUD.COL_INK))
	_bgm_slider = HSlider.new()
	_bgm_slider.min_value = 0.0; _bgm_slider.max_value = 1.0; _bgm_slider.step = 0.05; _bgm_slider.value = 0.85
	_bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_paper_slider(_bgm_slider)
	_bgm_slider.value_changed.connect(func(_v): _emit_settings())
	bgm_row.add_child(_bgm_slider)
	_bgm_val_lbl = _make_label_cb.call("85%", HUD.COL_INK_MUTED)
	bgm_row.add_child(_bgm_val_lbl)
	_settings_box.add_child(bgm_row)

	var sfx_row := HBoxContainer.new()
	sfx_row.add_child(_make_label_cb.call("SFX 음량", HUD.COL_INK))
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0; _sfx_slider.max_value = 1.0; _sfx_slider.step = 0.05; _sfx_slider.value = 0.85
	_sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_paper_slider(_sfx_slider)
	_sfx_slider.value_changed.connect(func(_v): _emit_settings())
	sfx_row.add_child(_sfx_slider)
	_sfx_val_lbl = _make_label_cb.call("85%", HUD.COL_INK_MUTED)
	sfx_row.add_child(_sfx_val_lbl)
	_settings_box.add_child(sfx_row)

	var tog_row := HBoxContainer.new()
	tog_row.add_theme_constant_override("separation", 14)
	_chk_mute = CheckBox.new()
	_chk_mute.text = "전체 음소거"
	_chk_mute.add_theme_color_override("font_color", HUD.COL_INK)
	_style_paper_checkbox(_chk_mute)
	_chk_mute.toggled.connect(func(_b): _emit_settings())
	tog_row.add_child(_chk_mute)

	_chk_reduce = CheckBox.new()
	_chk_reduce.text = "연출 약화 (저사양/모바일 권장)"
	_chk_reduce.add_theme_color_override("font_color", HUD.COL_INK)
	_style_paper_checkbox(_chk_reduce)
	_chk_reduce.toggled.connect(func(_b): _emit_settings())
	tog_row.add_child(_chk_reduce)
	_settings_box.add_child(tog_row)

	if not OS.has_feature("web"):
		var gfx_row := HBoxContainer.new()
		gfx_row.add_theme_constant_override("separation", 10)
		_chk_fullscreen = CheckBox.new()
		_chk_fullscreen.text = "전체화면"
		_chk_fullscreen.add_theme_color_override("font_color", HUD.COL_INK)
		_style_paper_checkbox(_chk_fullscreen)
		_chk_fullscreen.toggled.connect(func(_b): _emit_graphics())
		gfx_row.add_child(_chk_fullscreen)

		_chk_vsync = CheckBox.new()
		_chk_vsync.text = "VSync"
		_chk_vsync.add_theme_color_override("font_color", HUD.COL_INK)
		_style_paper_checkbox(_chk_vsync)
		_chk_vsync.toggled.connect(func(_b): _emit_graphics())
		gfx_row.add_child(_chk_vsync)

		_chk_tilt_shift = CheckBox.new()
		_chk_tilt_shift.text = "틸트시프트·DOF"
		_chk_tilt_shift.add_theme_color_override("font_color", HUD.COL_INK)
		_style_paper_checkbox(_chk_tilt_shift)
		_chk_tilt_shift.toggled.connect(func(_b): _emit_graphics())
		gfx_row.add_child(_chk_tilt_shift)

		_chk_high_postfx = CheckBox.new()
		_chk_high_postfx.text = "고급 후처리"
		_chk_high_postfx.add_theme_color_override("font_color", HUD.COL_INK)
		_style_paper_checkbox(_chk_high_postfx)
		_chk_high_postfx.toggled.connect(func(_b): _emit_graphics())
		gfx_row.add_child(_chk_high_postfx)
		_settings_box.add_child(gfx_row)

	var btn_box := VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_box)

	_btn_resume = Button.new()
	_btn_resume.text = "게임 계속하기 (ESC)"
	_btn_resume.custom_minimum_size = Vector2(0, 42)
	_style_btn_cb.call(_btn_resume, HUD.COL_TEAL, Color.WHITE)
	_btn_resume.add_theme_font_size_override("font_size", 15)
	_btn_resume.focus_mode = Control.FOCUS_ALL
	_btn_resume.pressed.connect(func(): resume_pressed.emit())
	btn_box.add_child(_btn_resume)

	_btn_continue = Button.new()
	_btn_continue.text = "저장된 런 이어하기"
	_btn_continue.add_theme_font_size_override("font_size", 15)
	_btn_continue.custom_minimum_size = Vector2(0, 42)
	_style_btn_cb.call(_btn_continue, HUD.COL_GOLD, HUD.COL_INK)
	_btn_continue.focus_mode = Control.FOCUS_ALL
	_btn_continue.pressed.connect(func(): continue_run_pressed.emit())
	btn_box.add_child(_btn_continue)

	_btn_new = Button.new()
	_btn_new.text = "새 런 시작"
	_btn_new.custom_minimum_size = Vector2(0, 42)
	_style_btn_cb.call(_btn_new, HUD.COL_RED, Color.WHITE)
	_btn_new.focus_mode = Control.FOCUS_ALL
	_btn_new.pressed.connect(func(): start_new_pressed.emit())
	btn_box.add_child(_btn_new)

	_btn_hub = Button.new()
	_btn_hub.text = "영웅 유대 · 기록"
	_btn_hub.add_theme_font_size_override("font_size", 15)
	_btn_hub.custom_minimum_size = Vector2(0, 36)
	_style_btn_cb.call(_btn_hub, HUD.COL_CARD, HUD.COL_INK)
	_btn_hub.pressed.connect(func(): open_hub_pressed.emit())
	btn_box.add_child(_btn_hub)

func _sync_sliders(settings: Dictionary) -> void:
	_suppress_emit = true
	_chk_mute.button_pressed = bool(settings.get("muted", false))
	_chk_reduce.button_pressed = bool(settings.get("reduce_motion", false))
	_bgm_slider.value = float(settings.get("bgm_vol", 0.85))
	_sfx_slider.value = float(settings.get("sfx_vol", 0.85))
	_bgm_val_lbl.text = "%d%%" % int(round(_bgm_slider.value * 100.0))
	_sfx_val_lbl.text = "%d%%" % int(round(_sfx_slider.value * 100.0))
	if _chk_fullscreen != null:
		_chk_fullscreen.button_pressed = bool(settings.get("fullscreen", false))
		_chk_vsync.button_pressed = bool(settings.get("vsync", true))
		_chk_tilt_shift.button_pressed = bool(settings.get("tilt_shift", true))
		_chk_high_postfx.button_pressed = bool(settings.get("high_postfx", true))
	_suppress_emit = false

func _emit_settings() -> void:
	_bgm_val_lbl.text = "%d%%" % int(round(_bgm_slider.value * 100.0))
	_sfx_val_lbl.text = "%d%%" % int(round(_sfx_slider.value * 100.0))
	if _suppress_emit:
		return
	settings_changed.emit(_chk_mute.button_pressed, _bgm_slider.value, _sfx_slider.value, _chk_reduce.button_pressed)

func _emit_graphics() -> void:
	if _suppress_emit or _chk_fullscreen == null:
		return
	graphics_changed.emit({
		"fullscreen": _chk_fullscreen.button_pressed,
		"vsync": _chk_vsync.button_pressed,
		"tilt_shift": _chk_tilt_shift.button_pressed,
		"high_postfx": _chk_high_postfx.button_pressed,
	})

func show_title(has_save: bool, saved_wave: int, meta: MetaState) -> void:
	_mode = "title"
	visible = true
	_title_lbl.text = "★ CLAWMANCER : 클로맨서 ★"
	_sub_lbl.text = "장인 Lv.%d | 클리어 기록 %d개 | 나사 %d" % [
		meta.player_lv, meta.stage_stars.size(), meta.paper_dust
	]
	_btn_resume.visible = false
	_btn_continue.visible = has_save
	if has_save:
		var wdef := GameData.get_wave(saved_wave)
		_btn_continue.text = "이어하기 ([%s] %s)" % [str(wdef.get("stage_tag", "1-1")), str(wdef.get("name", ""))]
	_btn_new.text = "새 런 시작"
	_sync_sliders(meta.settings)
	(_btn_continue if has_save else _btn_new).grab_focus()

func show_pause(settings: Dictionary, wave: int) -> void:
	_mode = "pause"
	visible = true
	var wdef := GameData.get_wave(wave)
	_title_lbl.text = "일시정지 및 설정"
	_sub_lbl.text = "현재 스테이지: [%s] %s (자동 저장됨)" % [str(wdef.get("stage_tag", "1-1")), str(wdef.get("name", ""))]
	_btn_resume.visible = true
	_btn_continue.visible = false
	_btn_new.text = "현재 런 포기하고 새 런 시작"
	_sync_sliders(settings)
	_btn_resume.grab_focus()

func is_title_mode() -> bool:
	return visible and _mode == "title"
