class_name HudChromeBuilder
extends RefCounted

## One-time UI chrome builders (top bar, side panel, bottom bar) for HUD.gd.
## Separates static Control tree construction from runtime HUD state updates.


static func build_top_bar(hud: Control) -> void:
	var margin := MarginContainer.new()
	hud._top_margin_box = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(margin)

	hud._top_vbox = VBoxContainer.new()
	hud._top_vbox.add_theme_constant_override("separation", 8)
	hud._top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hud._top_vbox)

	hud._top_row1 = HBoxContainer.new()
	hud._top_row1.add_theme_constant_override("separation", 8)
	hud._top_row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._top_vbox.add_child(hud._top_row1)

	hud._top_row2 = HBoxContainer.new()
	hud._top_row2.add_theme_constant_override("separation", 8)
	hud._top_row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._top_row2.visible = false
	hud._top_vbox.add_child(hud._top_row2)

	hud._lbl_gold = hud._make_pill(hud._top_row1, "30G", Color("#fde047"), "icon_gold_coin.png")
	hud._lbl_hp = hud._make_pill(hud._top_row1, "부스 HP 3/3", Color("#fda4af"), "icon_booth_heart.png")
	hud._lbl_wave = hud._make_pill(hud._top_row1, "WAVE 1/10", Color("#fff4d8"), "icon_wave_flag.png")
	hud._lbl_grabs = hud._make_pill(hud._top_row1, "뽑기 3회", Color("#7dd3fc"))
	hud._lbl_timer = hud._make_pill(hud._top_row1, "제한 18.0초", Color("#fdba74"))
	hud._timer_pill = hud._pill_panel(hud._lbl_timer)

	hud._top_spacer1 = Control.new()
	hud._top_spacer1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._top_spacer1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._top_row1.add_child(hud._top_spacer1)

	hud._top_spacer2 = Control.new()
	hud._top_spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._top_spacer2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._top_row2.add_child(hud._top_spacer2)

	hud._lbl_perf = hud._make_pill(hud._top_row1, "60 FPS | --", Color("#86efac"))
	(hud._pill_panel(hud._lbl_perf) as PanelContainer).visible = (OS.get_environment("CLAW_SHOW_PERF") == "1")

	hud._btn_mod_shop = Button.new()
	hud._btn_mod_shop.text = "부품 상점"
	hud._btn_mod_shop.icon = UiThemeKit.load_tex("icon_gear_wrench.png")
	hud._btn_mod_shop.expand_icon = true
	hud._btn_mod_shop.add_theme_constant_override("icon_max_width", 18)
	hud._btn_mod_shop.add_theme_constant_override("h_separation", 6)
	hud._btn_mod_shop.custom_minimum_size = Vector2(122, 38)
	UiThemeKit.style_button_plated(hud._btn_mod_shop, "btn_dark_brass.png", Color("#fff2d6"), 14, 16.0, 6.0, 18.0, 8.0)
	hud._btn_mod_shop.pressed.connect(func():
		if TutorialManager.allows_hud_action("mod_shop"):
			hud._mod_modal.open_modal()
	)
	hud._top_row1.add_child(hud._btn_mod_shop)

	hud._btn_mute = Button.new()
	hud._btn_mute.text = "소리켬" if AudioManager.muted else "음소거"
	hud._btn_mute.icon = UiThemeKit.load_v2_tex("icon_sound_off.png" if AudioManager.muted else "icon_sound_on.png")
	hud._btn_mute.expand_icon = true
	hud._btn_mute.add_theme_constant_override("icon_max_width", 18)
	hud._btn_mute.add_theme_constant_override("h_separation", 5)
	hud._btn_mute.custom_minimum_size = Vector2(96, 38)
	UiThemeKit.style_button_plated(hud._btn_mute, "btn_dark_brass.png", Color("#f5e8cc"), 13, 14.0, 6.0, 18.0, 8.0)
	hud._btn_mute.pressed.connect(func():
		var m := AudioManager.toggle_mute()
		hud._btn_mute.text = "소리켬" if m else "음소거"
		hud._btn_mute.icon = UiThemeKit.load_v2_tex("icon_sound_off.png" if m else "icon_sound_on.png")
	)
	hud._top_row1.add_child(hud._btn_mute)

	hud._btn_settings = Button.new()
	hud._btn_settings.text = "설정"
	hud._btn_settings.icon = UiThemeKit.load_v2_tex("icon_settings_cog.png")
	hud._btn_settings.expand_icon = true
	hud._btn_settings.add_theme_constant_override("icon_max_width", 18)
	hud._btn_settings.add_theme_constant_override("h_separation", 5)
	hud._btn_settings.custom_minimum_size = Vector2(84, 38)
	UiThemeKit.style_button_plated(hud._btn_settings, "btn_dark_brass.png", Color("#f5e8cc"), 13, 14.0, 6.0, 18.0, 8.0)
	hud._btn_settings.pressed.connect(func():
		if hud._settings_popup != null:
			hud._settings_popup.visible = not hud._settings_popup.visible
			if hud._settings_popup.visible:
				hud.move_child(hud._settings_popup, hud.get_child_count() - 1)
				hud._refresh_settings_labels()
				UiThemeKit.animate_modal_open(hud._settings_popup)
				if hud._btn_set_shake != null:
					hud._btn_set_shake.grab_focus()
	)
	hud._top_row1.add_child(hud._btn_settings)
	hud._build_settings_popup()


static func build_side_panel(hud: Control) -> void:
	var panel := PanelContainer.new()
	hud._side_panel = panel
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_END
	panel.offset_left = -258
	panel.offset_right = -12
	panel.offset_top = 58
	panel.offset_bottom = 58
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	UiThemeKit.apply_atelier_panel(panel, 12.0, 10.0)
	hud.add_child(panel)

	var side_v := VBoxContainer.new()
	side_v.add_theme_constant_override("separation", 5)
	side_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(side_v)

	hud._lbl_synergy = Label.new()
	hud._lbl_synergy.add_theme_font_size_override("font_size", 13)
	hud._lbl_synergy.add_theme_color_override("font_color", Color("#fbf0d6"))
	hud._lbl_synergy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud._lbl_synergy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_v.add_child(hud._lbl_synergy)

	hud._fever_bar = ProgressBar.new()
	hud._fever_bar.min_value = 0.0
	hud._fever_bar.max_value = 100.0
	hud._fever_bar.value = 0.0
	hud._fever_bar.show_percentage = false
	hud._fever_bar.custom_minimum_size = Vector2(0, 10)
	hud._fever_bar.visible = false
	UiThemeKit.style_progress_bar(hud._fever_bar, Color("#1a1018"), Color("#e879f9"), 999)
	side_v.add_child(hud._fever_bar)

	hud._syn_help_btn = Button.new()
	hud._syn_help_btn.text = "시너지·유물 (0) ?"
	hud._syn_help_btn.custom_minimum_size = Vector2(0, 32)
	UiThemeKit.style_button_dark(hud._syn_help_btn, 12, 8.0, 4.0)
	hud._syn_help_btn.visible = false
	hud._syn_help_btn.pressed.connect(func():
		if hud._syn_help_popup != null:
			hud._refresh_syn_and_relic_popup()
			hud._syn_help_popup.visible = not hud._syn_help_popup.visible
			if hud._syn_help_popup.visible:
				UiThemeKit.animate_modal_open(hud._syn_help_popup)
	)
	side_v.add_child(hud._syn_help_btn)

	hud._slice2_row = HBoxContainer.new()
	hud._slice2_row.add_theme_constant_override("separation", 4)
	hud._slice2_row.visible = false
	side_v.add_child(hud._slice2_row)

	hud._btn_reroll = Button.new()
	hud._btn_reroll.text = "리롤 4G"
	hud._btn_reroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._btn_reroll.custom_minimum_size = Vector2(0, 34)
	hud._btn_reroll.add_theme_font_size_override("font_size", 13)
	hud._btn_reroll.pressed.connect(func():
		if String(hud._current_phase) == "CLAW" and not bool(hud._claw_busy):
			RunState.reroll_claw_capsules()
	)
	hud._slice2_row.add_child(hud._btn_reroll)

	hud._btn_extra_grab = Button.new()
	hud._btn_extra_grab.text = "+1뽑 6G"
	hud._btn_extra_grab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._btn_extra_grab.custom_minimum_size = Vector2(0, 34)
	hud._btn_extra_grab.add_theme_font_size_override("font_size", 13)
	hud._btn_extra_grab.pressed.connect(func():
		if String(hud._current_phase) == "CLAW" and not bool(hud._claw_busy):
			RunState.buy_extra_claw_grab()
	)
	hud._slice2_row.add_child(hud._btn_extra_grab)

	hud._btn_slot_up = Button.new()
	hud._btn_slot_up.text = "슬롯+1 (12G)"
	hud._btn_slot_up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._btn_slot_up.custom_minimum_size = Vector2(0, 34)
	hud._btn_slot_up.add_theme_font_size_override("font_size", 13)
	hud._btn_slot_up.pressed.connect(func():
		RunState.buy_deploy_slot()
	)
	hud._slice2_row.add_child(hud._btn_slot_up)

	hud._btn_run_map = Button.new()
	hud._btn_run_map.text = "경로 맵"
	hud._btn_run_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._btn_run_map.custom_minimum_size = Vector2(0, 34)
	hud._btn_run_map.add_theme_font_size_override("font_size", 13)
	hud._btn_run_map.pressed.connect(func():
		if hud._unit_inspect_card != null:
			hud._unit_inspect_card.visible = false
		if hud._map_modal != null:
			hud._map_modal.open_modal()
	)
	hud._slice2_row.add_child(hud._btn_run_map)

	hud._btn_forge_toggle = Button.new()
	hud._btn_forge_toggle.text = "대장간 · 모루 ▾"
	hud._btn_forge_toggle.custom_minimum_size = Vector2(0, 30)
	hud._btn_forge_toggle.visible = false
	UiThemeKit.style_button_quiet(hud._btn_forge_toggle, 13, 8.0, 4.0)
	hud._btn_forge_toggle.pressed.connect(func():
		hud._forge_expanded = not bool(hud._forge_expanded)
		AudioManager.play_combat_sfx("ui_click")
		hud._refresh_labels()
	)
	side_v.add_child(hud._btn_forge_toggle)

	hud._forge_row = HBoxContainer.new()
	hud._forge_row.add_theme_constant_override("separation", 4)
	hud._forge_row.visible = false
	side_v.add_child(hud._forge_row)

	hud._btn_forge_amp = Button.new()
	hud._btn_forge_amp.text = "특훈 18G"
	hud._btn_forge_amp.tooltip_text = "황금 대장간: 주력 영웅 XP+22 · ATK+4 · HP+20 (3★ 진화 가속)"
	hud._btn_forge_amp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._btn_forge_amp.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(hud._btn_forge_amp, 12, 6.0, 5.0)
	hud._btn_forge_amp.pressed.connect(func():
		if String(hud._current_phase) == "PREP" and RunState.buy_forge_amp():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	hud._forge_row.add_child(hud._btn_forge_amp)

	hud._btn_forge_imp = Button.new()
	hud._btn_forge_imp.text = "각인 14G"
	hud._btn_forge_imp.tooltip_text = "황금 대장간: 주력 영웅에게 미보유 전투 각인 1종 즉시 부여"
	hud._btn_forge_imp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._btn_forge_imp.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(hud._btn_forge_imp, 12, 6.0, 5.0)
	hud._btn_forge_imp.pressed.connect(func():
		if String(hud._current_phase) == "PREP" and RunState.buy_forge_imprint():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	hud._forge_row.add_child(hud._btn_forge_imp)

	hud._btn_forge_emb = Button.new()
	hud._btn_forge_emb.text = "엠블럼 26G"
	hud._btn_forge_emb.tooltip_text = "황금 대장간(런당 1회): 핵심 시너지 +1 영구 토큰 획득"
	hud._btn_forge_emb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._btn_forge_emb.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(hud._btn_forge_emb, 12, 6.0, 5.0)
	hud._btn_forge_emb.pressed.connect(func():
		if String(hud._current_phase) == "PREP" and RunState.buy_forge_emblem():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	hud._forge_row.add_child(hud._btn_forge_emb)

	hud._anvil_row = HBoxContainer.new()
	hud._anvil_row.add_theme_constant_override("separation", 4)
	hud._anvil_row.visible = false
	side_v.add_child(hud._anvil_row)

	hud._btn_anvil_relic = Button.new()
	hud._btn_anvil_relic.text = "모루 유물 25G"
	hud._btn_anvil_relic.tooltip_text = "황금 모루: 유물 3지선다 단조 (전 유물 보유 시 아군 전원 ATK+5 · HP+25)"
	hud._btn_anvil_relic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._btn_anvil_relic.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(hud._btn_anvil_relic, 12, 6.0, 5.0)
	hud._btn_anvil_relic.pressed.connect(func():
		if String(hud._current_phase) == "PREP" and RunState.buy_anvil_relic():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	hud._anvil_row.add_child(hud._btn_anvil_relic)

	hud._btn_anvil_graft = Button.new()
	hud._btn_anvil_graft.text = "각인 이식 35G"
	hud._btn_anvil_graft.tooltip_text = "황금 모루: 주력 영웅 각인 이식 + 영구 ATK+6 · HP+30"
	hud._btn_anvil_graft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._btn_anvil_graft.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(hud._btn_anvil_graft, 12, 6.0, 5.0)
	hud._btn_anvil_graft.pressed.connect(func():
		if String(hud._current_phase) == "PREP" and RunState.buy_anvil_graft():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	hud._anvil_row.add_child(hud._btn_anvil_graft)

	hud._btn_anvil_crown = Button.new()
	hud._btn_anvil_crown.text = "크라운 60G"
	hud._btn_anvil_crown.tooltip_text = "황금 모루(런당 1회): 주력 영웅 즉시 +1★ 승급 (3★은 초월 ATK+12 · HP+65)"
	hud._btn_anvil_crown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._btn_anvil_crown.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(hud._btn_anvil_crown, 12, 6.0, 5.0)
	hud._btn_anvil_crown.pressed.connect(func():
		if String(hud._current_phase) == "PREP" and RunState.buy_anvil_crown():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	hud._anvil_row.add_child(hud._btn_anvil_crown)

	hud._syn_help_popup = PanelContainer.new()
	hud._syn_help_popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	hud._syn_help_popup.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud._syn_help_popup.grow_vertical = Control.GROW_DIRECTION_END
	hud._syn_help_popup.offset_left = -280
	hud._syn_help_popup.offset_right = -12
	hud._syn_help_popup.offset_top = 186
	hud._syn_help_popup.offset_bottom = 186
	hud._syn_help_popup.visible = false
	UiThemeKit.apply_modal_frame(hud._syn_help_popup, 14.0, 12.0)
	hud._lbl_syn_help = Label.new()
	hud._lbl_syn_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud._lbl_syn_help.custom_minimum_size = Vector2(288, 0)
	hud._lbl_syn_help.add_theme_font_size_override("font_size", 12)
	hud._lbl_syn_help.add_theme_color_override("font_color", Color("#f5efe2"))
	hud._syn_help_popup.add_child(hud._lbl_syn_help)
	hud._refresh_syn_and_relic_popup()
	hud.add_child(hud._syn_help_popup)


static func build_bottom_bar(hud: Control) -> void:
	var margin := MarginContainer.new()
	hud._bottom_margin = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	margin.offset_top = -104
	margin.offset_bottom = 0
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	# Touch D-Pad for phone testing
	hud._dpad_box = GridContainer.new()
	hud._dpad_box.columns = 3
	hud._dpad_box.add_theme_constant_override("h_separation", 4)
	hud._dpad_box.add_theme_constant_override("v_separation", 4)
	row.add_child(hud._dpad_box)
	hud._dpad_box.add_child(Control.new())
	hud._add_dir_btn("▲", "U")
	hud._dpad_box.add_child(Control.new())
	hud._add_dir_btn("◀", "L")
	hud._add_dir_btn("▼", "D")
	hud._add_dir_btn("▶", "R")

	# Phase switcher (4x1 on desktop, crisp 2x2 grid on mobile portrait)
	hud._phase_grid = GridContainer.new()
	hud._phase_grid.columns = 4
	hud._phase_grid.add_theme_constant_override("h_separation", 6)
	hud._phase_grid.add_theme_constant_override("v_separation", 6)
	hud._phase_grid.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(hud._phase_grid)
	var phases: Array = [["CLAW", "1:뽑기"], ["PUSHER", "2:푸셔"], ["PREP", "3:배치"], ["BATTLE", "4:전투"]]
	for p in phases:
		var b := Button.new()
		b.text = String(p[1])
		b.custom_minimum_size = Vector2(76, 48)
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		var phase_id: String = String(p[0])
		b.pressed.connect(func():
			if String(hud._current_phase) == "CLAW" and bool(hud._claw_busy):
				return
			if TutorialManager.allows_hud_action("phase"):
				EventBus.phase_requested.emit(phase_id)
		)
		hud._phase_grid.add_child(b)
		hud._phase_btns[phase_id] = b
	hud._apply_dev_phase_shortcuts()

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	hud._util_box = BoxContainer.new()
	hud._util_box.vertical = false
	hud._util_box.add_theme_constant_override("separation", 10)
	hud._util_box.size_flags_vertical = Control.SIZE_SHRINK_END
	hud._util_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hud._util_box)

	hud._btn_shake = Button.new()
	hud._btn_shake.text = "흔들기 (R)"
	hud._btn_shake.custom_minimum_size = Vector2(96, 48)
	UiThemeKit.style_button_dark(hud._btn_shake, 14, 12.0, 7.0)
	hud._btn_shake.pressed.connect(func():
		if TutorialManager.allows_hud_action("shake"):
			EventBus.claw_shake_requested.emit()
	)
	hud._util_box.add_child(hud._btn_shake)

	hud._btn_side = Button.new()
	hud._btn_side.text = "시점: 정면"
	hud._btn_side.custom_minimum_size = Vector2(104, 48)
	UiThemeKit.style_button_dark(hud._btn_side, 14, 12.0, 7.0)
	hud._btn_side.pressed.connect(func():
		if TutorialManager.allows_hud_action("side"):
			hud.side_view_toggled.emit(int(hud._cam_mode) == 0)
	)
	hud._util_box.add_child(hud._btn_side)

	hud._speed_mult = SaveManager.get_battle_speed_mult()
	hud._btn_speed = Button.new()
	hud._btn_speed.text = "%dx 배속" % int(hud._speed_mult)
	hud._btn_speed.alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud._btn_speed.icon = UiThemeKit.load_v2_tex("icon_speed_x2.png")
	hud._btn_speed.expand_icon = true
	hud._btn_speed.add_theme_constant_override("icon_max_width", 20)
	hud._btn_speed.add_theme_constant_override("h_separation", 6)
	hud._btn_speed.custom_minimum_size = Vector2(122, 48)
	UiThemeKit.style_button_plated(hud._btn_speed, "btn_cta_gold.png", Color("#1a1006"), 14, 16.0, 8.0, 18.0, 8.0)
	hud._btn_speed.pressed.connect(func():
		var cur_spd := float(hud._speed_mult)
		var next_spd := 2.0 if cur_spd < 1.5 else (3.0 if cur_spd < 2.5 else 1.0)
		hud._speed_mult = next_spd
		hud._btn_speed.text = "%dx 배속" % int(next_spd)
		SaveManager.set_battle_speed_mult(next_spd)
		hud.speed_toggled.emit(next_spd)
	)
	hud._util_box.add_child(hud._btn_speed)

	hud._btn_next_wave = Button.new()
	hud._btn_next_wave.text = "다음 웨이브"
	hud._btn_next_wave.custom_minimum_size = Vector2(124, 52)
	UiThemeKit.style_button_plated(hud._btn_next_wave, "btn_cta_sapphire.png", Color("#eef9ff"), 15, 16.0, 8.0, 18.0, 8.0)
	hud._btn_next_wave.visible = false
	hud._btn_next_wave.pressed.connect(func():
		if TutorialManager.allows_hud_action("next_wave"):
			if TutorialManager.is_run_active():
				TutorialManager.on_step_action_done()
			hud.next_wave_pressed.emit()
	)
	hud._util_box.add_child(hud._btn_next_wave)

	hud._btn_action = Button.new()
	hud._btn_action.text = "DROP!"
	hud._btn_action.alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud._btn_action.icon = UiThemeKit.load_v2_tex("icon_claw_drop.png")
	hud._btn_action.expand_icon = true
	hud._btn_action.add_theme_constant_override("icon_max_width", 26)
	hud._btn_action.add_theme_constant_override("h_separation", 8)
	hud._btn_action.custom_minimum_size = Vector2(148, 56)
	UiThemeKit.style_button_cta(hud._btn_action, 18, 18.0, 10.0)
	hud._btn_action.pressed.connect(hud._on_action_pressed)
	row.add_child(hud._btn_action)
