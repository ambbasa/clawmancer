class_name HudWidgetsBuilder
extends RefCounted

## Procedural HUD widget factories (Settings Popup & Team Mana Slot cards).
## Extracted from HUD.gd to keep UI layout builders decoupled from gameplay event wiring.


static func build_settings_popup(parent: Control, callbacks: Dictionary) -> Dictionary:
	var popup := PanelContainer.new()
	popup.z_index = 40
	popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	popup.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	popup.grow_vertical = Control.GROW_DIRECTION_END
	popup.offset_left = -256
	popup.offset_right = -12
	popup.offset_top = 54
	popup.offset_bottom = 54
	popup.visible = false
	UiThemeKit.apply_modal_frame(popup, 16.0, 14.0)
	parent.add_child(popup)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	popup.add_child(vb)

	var hdr_panel := PanelContainer.new()
	hdr_panel.add_theme_stylebox_override("panel", UiThemeKit.flat_box(UiThemeKit.BG_CARD, UiThemeKit.BORDER_GOLD_SOFT, 1, 10, 10.0, 6.0, 0))
	vb.add_child(hdr_panel)

	var lbl_title := Label.new()
	lbl_title.text = "설정 · 접근성 · 도전"
	lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_title.add_theme_font_size_override("font_size", 14)
	lbl_title.add_theme_color_override("font_color", Color("#fff6d1"))
	lbl_title.add_theme_color_override("font_outline_color", Color("#090d16"))
	lbl_title.add_theme_constant_override("outline_size", 3)
	hdr_panel.add_child(lbl_title)

	var refresh_cb: Callable = callbacks["refresh_labels"]
	var restart_cb: Callable = callbacks["restart_run"]
	var title_cb: Callable = callbacks["open_title"]

	var btn_shake := _make_set_btn(vb, 36, func():
		SaveManager.cycle_screen_shake()
		refresh_cb.call()
	)
	var btn_flash := _make_set_btn(vb, 32, func():
		SaveManager.toggle_reduce_flashing()
		refresh_cb.call()
	)
	var btn_bgm := _make_set_btn(vb, 32, func():
		SaveManager.cycle_bgm_volume()
		refresh_cb.call()
	)
	var btn_sfx := _make_set_btn(vb, 32, func():
		SaveManager.cycle_sfx_volume()
		refresh_cb.call()
	)
	var btn_asc := _make_set_btn(vb, 36, func():
		var max_u: int = clampi(int(SaveManager.meta.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
		if max_u > 0:
			var cur: int = int(SaveManager.meta.get("selected_ascension", 0))
			SaveManager.set_selected_ascension((cur + 1) % (max_u + 1))
			refresh_cb.call()
	)

	var lbl_asc_desc := Label.new()
	lbl_asc_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_asc_desc.custom_minimum_size = Vector2(220, 0)
	lbl_asc_desc.add_theme_font_size_override("font_size", 12)
	lbl_asc_desc.add_theme_color_override("font_color", Color("#fde68a"))
	vb.add_child(lbl_asc_desc)

	var btn_resume := _make_set_btn(vb, 36, func():
		var snap: Dictionary = SaveManager.load_run_snapshot()
		if not snap.is_empty() and RunState.import_run_snapshot(snap):
			popup.visible = false
			EventBus.phase_requested.emit(String(snap.get("phase", "CLAW")))
			EventBus.toast_requested.emit("이전 런을 이어서 진행합니다!", Color("#34d399"))
	)
	btn_resume.visible = false

	var btn_daily := _make_set_btn(vb, 36, func():
		popup.visible = false
		RunState.queue_next_run_options(int(SaveManager.meta.get("selected_ascension", 0)), true)
		restart_cb.call()
	)
	var btn_help := _make_set_btn(vb, 32, func():
		popup.visible = false
		TutorialManager.replay_help()
	, "도움말 다시 보기")
	var btn_title := _make_set_btn(vb, 32, func():
		popup.visible = false
		title_cb.call()
	, "타이틀 화면")
	var btn_close := _make_set_btn(vb, 34, func():
		popup.visible = false
	, "닫기 X")
	UiThemeKit.style_button_quiet(btn_close, 13, 10.0, 6.0)

	return {
		"popup": popup,
		"lbl_title": lbl_title,
		"btn_shake": btn_shake,
		"btn_flash": btn_flash,
		"btn_bgm": btn_bgm,
		"btn_sfx": btn_sfx,
		"btn_asc": btn_asc,
		"lbl_asc_desc": lbl_asc_desc,
		"btn_resume": btn_resume,
		"btn_daily": btn_daily,
		"btn_help": btn_help,
		"btn_title": btn_title,
		"btn_close": btn_close,
	}


static func _make_set_btn(parent: Control, min_h: float, cb: Callable, label_txt: String = "") -> Button:
	var b := Button.new()
	if label_txt != "":
		b.text = label_txt
	b.custom_minimum_size = Vector2(220, min_h)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


static func build_mana_slot(row: Control, uid: int) -> Dictionary:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(204, 68)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var normal_sb := UiThemeKit.flat_box(UiThemeKit.BG_CARD, UiThemeKit.BORDER_GOLD, 2, 10, 8.0, 6.0, 6, 2.0)
	var flash_sb := UiThemeKit.flat_box(Color("#2a2216f5"), UiThemeKit.BORDER_FOCUS, 2, 10, 8.0, 5.0, 4)
	card.add_theme_stylebox_override("panel", normal_sb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(hb)

	var port_frame := PanelContainer.new()
	port_frame.custom_minimum_size = Vector2(50, 50)
	port_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_frame.add_theme_stylebox_override("panel", UiThemeKit.flat_box(Color("#120d0c"), Color("#c8a258"), 1, 6, 1.0, 1.0, 0))
	hb.add_child(port_frame)

	var port_tex := TextureRect.new()
	port_tex.custom_minimum_size = Vector2(46, 46)
	port_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	port_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_frame.add_child(port_tex)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	var lbl_name := Label.new()
	lbl_name.add_theme_font_size_override("font_size", 12)
	lbl_name.add_theme_color_override("font_color", Color("#fef3c7"))
	lbl_name.clip_text = true
	lbl_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lbl_name)

	var hp_bar := ProgressBar.new()
	hp_bar.min_value = 0.0
	hp_bar.max_value = 1.0
	hp_bar.value = 1.0
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(0, 6)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiThemeKit.style_progress_bar(hp_bar, Color("#271616"), Color("#22c55e"), 3)
	vb.add_child(hp_bar)

	var mana_bar := ProgressBar.new()
	mana_bar.min_value = 0.0
	mana_bar.max_value = 1.0
	mana_bar.value = 0.0
	mana_bar.show_percentage = false
	mana_bar.custom_minimum_size = Vector2(0, 8)
	mana_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mn_fill := UiThemeKit.style_progress_bar(mana_bar, Color("#101b29"), Color("#38bdf8"), 3)
	vb.add_child(mana_bar)

	var lbl_skill := Label.new()
	lbl_skill.add_theme_font_size_override("font_size", 12)
	lbl_skill.add_theme_color_override("font_color", Color("#93c5fd"))
	lbl_skill.clip_text = true
	lbl_skill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lbl_skill)

	row.add_child(card)
	return {
		"uid": uid,
		"id": "",
		"card": card,
		"port_frame": port_frame,
		"normal_sb": normal_sb,
		"flash_sb": flash_sb,
		"lbl_name": lbl_name,
		"hp_bar": hp_bar,
		"mana_bar": mana_bar,
		"mana_fill": mn_fill,
		"lbl_skill": lbl_skill,
		"portrait": port_tex,
	}


static func build_boss_banner(parent: Control) -> Dictionary:
	var boss_banner := PanelContainer.new()
	boss_banner.name = "BossHudBanner"
	boss_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_banner.offset_left = -178
	boss_banner.offset_right = 178
	boss_banner.offset_top = 58
	boss_banner.offset_bottom = 58
	boss_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boss_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_banner.visible = false
	UiThemeKit.apply_boss_bar_frame(boss_banner)
	parent.add_child(boss_banner)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	boss_banner.add_child(vb)

	var lbl_boss_name := Label.new()
	lbl_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_boss_name.add_theme_font_size_override("font_size", 13)
	lbl_boss_name.add_theme_color_override("font_color", Color("#ffe8c2"))
	lbl_boss_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lbl_boss_name)

	var bar_boss_hp := ProgressBar.new()
	bar_boss_hp.custom_minimum_size = Vector2(0, 14)
	bar_boss_hp.show_percentage = false
	bar_boss_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiThemeKit.style_progress_bar(bar_boss_hp, Color("#2c1215"), Color("#dc2626"), 4)
	vb.add_child(bar_boss_hp)

	var bar_boss_poise := ProgressBar.new()
	bar_boss_poise.custom_minimum_size = Vector2(0, 7)
	bar_boss_poise.show_percentage = false
	bar_boss_poise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiThemeKit.style_progress_bar(bar_boss_poise, Color("#23190c"), Color("#f59e0b"), 3)
	vb.add_child(bar_boss_poise)

	var lbl_boss_alert := Label.new()
	lbl_boss_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_boss_alert.add_theme_font_size_override("font_size", 12)
	lbl_boss_alert.add_theme_color_override("font_color", Color("#fbbf24"))
	lbl_boss_alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_boss_alert.visible = false
	vb.add_child(lbl_boss_alert)

	return {
		"banner": boss_banner,
		"lbl_name": lbl_boss_name,
		"bar_hp": bar_boss_hp,
		"bar_poise": bar_boss_poise,
		"lbl_alert": lbl_boss_alert,
	}
