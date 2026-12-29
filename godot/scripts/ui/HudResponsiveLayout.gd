class_name HudResponsiveLayout
extends RefCounted

## Responsive desktop / mobile portrait layout controller for HUD.gd.
## Applies safe-area margins, top-row reparenting, popup sizing, and scaled fonts/buttons.


static func apply(hud: Control, sz: Vector2, is_p: bool, k: float) -> void:
	if hud._top_row1 != null and hud._top_row2 != null:
		var perf_pill: PanelContainer = hud._pill_panel(hud._lbl_perf)
		var grabs_pill: PanelContainer = hud._pill_panel(hud._lbl_grabs)
		if is_p:
			hud._top_row2.visible = true
			hud._top_spacer1.visible = false
			hud._reparent_keep_order(grabs_pill, hud._top_row1)
			hud._reparent_keep_order(hud._timer_pill, hud._top_row2)
			hud._reparent_keep_order(hud._top_spacer2, hud._top_row2)
			hud._reparent_keep_order(perf_pill, hud._top_row2)
			hud._reparent_keep_order(hud._btn_mod_shop, hud._top_row2)
			hud._reparent_keep_order(hud._btn_mute, hud._top_row2)
			hud._reparent_keep_order(hud._btn_settings, hud._top_row2)
		else:
			# Desktop: keep top-left pills in 2 compact rows completely clear of the center CLAWMANCER marquee!
			hud._top_row2.visible = true
			hud._top_spacer1.visible = true
			hud._reparent_keep_order(hud._top_spacer1, hud._top_row1)
			hud._reparent_keep_order(perf_pill, hud._top_row1)
			hud._reparent_keep_order(hud._btn_mod_shop, hud._top_row1)
			hud._reparent_keep_order(hud._btn_mute, hud._top_row1)
			hud._reparent_keep_order(hud._btn_settings, hud._top_row1)
			hud._reparent_keep_order(grabs_pill, hud._top_row2)
			hud._reparent_keep_order(hud._timer_pill, hud._top_row2)
			hud._reparent_keep_order(hud._top_spacer2, hud._top_row2)

	var safe := DisplayServer.get_display_safe_area()
	var win_sz := Vector2(DisplayServer.window_get_size())
	var vp_sz := hud.get_viewport_rect().size
	var safe_top := 12
	var safe_bottom := 12
	var safe_left := 16
	var safe_right := 16
	if safe.size.x > 0 and safe.size.y > 0 and win_sz.x > 0.0 and win_sz.y > 0.0:
		var sy := vp_sz.y / win_sz.y
		var sx := vp_sz.x / win_sz.x
		safe_top = maxi(12, int(roundf(float(safe.position.y) * sy)) + 6)
		safe_bottom = maxi(12, int(roundf((win_sz.y - float(safe.end.y)) * sy)) + 8)
		safe_left = maxi(14, int(roundf(float(safe.position.x) * sx)) + 8)
		safe_right = maxi(14, int(roundf((win_sz.x - float(safe.end.x)) * sx)) + 8)
	if hud._top_margin_box != null:
		hud._top_margin_box.add_theme_constant_override("margin_top", safe_top)
		hud._top_margin_box.add_theme_constant_override("margin_left", safe_left)
		hud._top_margin_box.add_theme_constant_override("margin_right", safe_right)
	if hud._bottom_margin != null:
		hud._bottom_margin.add_theme_constant_override("margin_bottom", safe_bottom)
		hud._bottom_margin.add_theme_constant_override("margin_left", safe_left)
		hud._bottom_margin.add_theme_constant_override("margin_right", safe_right)

	var pill_fs := int(roundf(25.0 * k)) if is_p else 13
	for lbl in [hud._lbl_gold, hud._lbl_hp, hud._lbl_wave, hud._lbl_grabs, hud._lbl_timer, hud._lbl_perf]:
		if lbl != null:
			(lbl as Label).add_theme_font_size_override("font_size", pill_fs)
	if hud._btn_mod_shop != null:
		hud._btn_mod_shop.custom_minimum_size = Vector2(216.0 * k, 58.0 * k) if is_p else Vector2(118, 38)
		hud._btn_mod_shop.add_theme_font_size_override("font_size", int(roundf(23.0 * k)) if is_p else 14)
		hud._btn_mod_shop.add_theme_constant_override("icon_max_width", int(roundf(26.0 * k)) if is_p else 18)
	if hud._btn_mute != null:
		hud._btn_mute.custom_minimum_size = Vector2(154.0 * k, 58.0 * k) if is_p else Vector2(92, 38)
		hud._btn_mute.add_theme_font_size_override("font_size", int(roundf(23.0 * k)) if is_p else 13)
		hud._btn_mute.add_theme_constant_override("icon_max_width", int(roundf(24.0 * k)) if is_p else 18)
	if hud._btn_settings != null:
		hud._btn_settings.custom_minimum_size = Vector2(134.0 * k, 58.0 * k) if is_p else Vector2(82, 38)
		hud._btn_settings.add_theme_font_size_override("font_size", int(roundf(23.0 * k)) if is_p else 13)
		hud._btn_settings.add_theme_constant_override("icon_max_width", int(roundf(24.0 * k)) if is_p else 18)
	if hud._settings_popup != null:
		var set_btns: Array = [
			hud._btn_set_shake, hud._btn_set_flash, hud._btn_set_bgm, hud._btn_set_sfx,
			hud._btn_set_asc, hud._btn_set_resume, hud._btn_set_daily, hud._btn_set_help,
			hud._btn_set_title, hud._btn_set_close,
		]
		if is_p:
			var sw := minf(sz.x * 0.84, 960.0 * k)
			hud._settings_popup.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			hud._settings_popup.grow_horizontal = Control.GROW_DIRECTION_BOTH
			hud._settings_popup.grow_vertical = Control.GROW_DIRECTION_BOTH
			hud._settings_popup.custom_minimum_size = Vector2(sw, 0)
			hud._settings_popup.offset_left = -sw * 0.5
			hud._settings_popup.offset_right = sw * 0.5
			if hud._lbl_set_title != null:
				hud._lbl_set_title.add_theme_font_size_override("font_size", int(roundf(28.0 * k)))
			if hud._lbl_set_asc_desc != null:
				hud._lbl_set_asc_desc.custom_minimum_size = Vector2(sw - 96.0 * k, 0)
				hud._lbl_set_asc_desc.add_theme_font_size_override("font_size", int(roundf(21.0 * k)))
			for sb in set_btns:
				if sb != null:
					(sb as Button).custom_minimum_size = Vector2(sw - 96.0 * k, 70.0 * k)
					(sb as Button).add_theme_font_size_override("font_size", int(roundf(24.0 * k)))
		else:
			hud._settings_popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			hud._settings_popup.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			hud._settings_popup.grow_vertical = Control.GROW_DIRECTION_END
			hud._settings_popup.custom_minimum_size = Vector2(256, 0)
			hud._settings_popup.offset_left = -256
			hud._settings_popup.offset_right = -12
			hud._settings_popup.offset_top = 54
			hud._settings_popup.offset_bottom = 54
			if hud._lbl_set_title != null:
				hud._lbl_set_title.add_theme_font_size_override("font_size", 14)
			if hud._lbl_set_asc_desc != null:
				hud._lbl_set_asc_desc.custom_minimum_size = Vector2(220, 0)
				hud._lbl_set_asc_desc.add_theme_font_size_override("font_size", 12)
			for sb in set_btns:
				if sb != null:
					(sb as Button).custom_minimum_size = Vector2(220, 34)
					(sb as Button).add_theme_font_size_override("font_size", 13)
	if hud._side_panel != null and hud._lbl_synergy != null:
		var cur_phase: String = String(hud._current_phase)
		var base_side_top := (int(roundf(492.0 * k)) if cur_phase == "CLAW" else int(roundf(138.0 * k))) if is_p else (62 if cur_phase == "PUSHER" else 58)
		var final_side_top := maxi(base_side_top, int(roundf(float(hud._tutorial_banner_clearance_y))))
		hud._side_panel.offset_left = -int(roundf(470.0 * k)) if is_p else -240
		hud._side_panel.offset_top = final_side_top
		hud._side_panel.offset_bottom = final_side_top
		hud._lbl_synergy.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_p else 14)
		hud._lbl_synergy.add_theme_color_override("font_outline_color", Color("#120a06"))
		hud._lbl_synergy.add_theme_constant_override("outline_size", 2)
		if hud._syn_help_popup != null:
			hud._syn_help_popup.offset_left = -int(roundf(540.0 * k)) if is_p else -328
			hud._syn_help_popup.offset_top = final_side_top + (int(roundf(220.0 * k)) if is_p else 144)
			hud._syn_help_popup.offset_bottom = hud._syn_help_popup.offset_top
			if hud._lbl_syn_help != null:
				hud._lbl_syn_help.custom_minimum_size = Vector2(500.0 * k, 0) if is_p else Vector2(296, 0)
				hud._lbl_syn_help.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_p else 13)
				hud._lbl_syn_help.add_theme_color_override("font_outline_color", Color("#120a06"))
				hud._lbl_syn_help.add_theme_constant_override("outline_size", 1)
		var chip_pad_h := float(int(roundf(10.0 * k)) if is_p else 7)
		var chip_pad_v := float(int(roundf(7.0 * k)) if is_p else 5)
		var chip_sb := UiThemeKit.flat_box(Color("#241710f0"), Color("#b8893c"), 1, 7, chip_pad_h, chip_pad_v, 2)
		var chip_hov := UiThemeKit.flat_box(Color("#362318f8"), Color("#e5be62"), 1, 7, chip_pad_h, chip_pad_v, 2)
		var chip_prs := UiThemeKit.flat_box(Color("#19100bf5"), Color("#fde047"), 1, 7, chip_pad_h, chip_pad_v, 1)
		var chip_foc := UiThemeKit.focus_ring_box(chip_pad_h, chip_pad_v, 7)
		var chip_dis := UiThemeKit.flat_box(Color("#1a120dc0"), Color("#5c4a38"), 1, 7, chip_pad_h, chip_pad_v, 0)
		var chip_fs := int(roundf(21.0 * k)) if is_p else 12
		var chip_h := 40.0 * k if is_p else 30.0
		for s2b in [
			hud._syn_help_btn, hud._btn_reroll, hud._btn_extra_grab, hud._btn_slot_up, hud._btn_run_map,
			hud._btn_forge_toggle, hud._btn_forge_imp, hud._btn_anvil_relic, hud._btn_forge_promote,
		]:
			if s2b != null:
				var btn := s2b as Button
				btn.add_theme_stylebox_override("normal", chip_sb)
				btn.add_theme_stylebox_override("hover", chip_hov)
				btn.add_theme_stylebox_override("pressed", chip_prs)
				btn.add_theme_stylebox_override("focus", chip_foc)
				btn.add_theme_stylebox_override("disabled", chip_dis)
				btn.add_theme_color_override("font_color", Color("#fff6e0"))
				btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
				btn.add_theme_color_override("font_pressed_color", Color("#fde047"))
				btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
				btn.add_theme_color_override("font_disabled_color", Color("#8c7a66"))
				btn.add_theme_color_override("font_outline_color", Color("#120a06"))
				btn.add_theme_constant_override("outline_size", 2)
				btn.add_theme_font_size_override("font_size", chip_fs)
				btn.custom_minimum_size = Vector2(0, chip_h)
	if hud._bottom_margin != null:
		hud._bottom_margin.offset_top = -int(roundf(206.0 * k)) if is_p else -104
	if hud._util_box != null:
		hud._util_box.vertical = is_p
		hud._util_box.add_theme_constant_override("separation", int(roundf(8.0 * k)) if is_p else 10)
	var dsz := Vector2(92.0 * k, 84.0 * k) if is_p else Vector2(44, 42)
	for c in hud._dpad_box.get_children():
		if c is Button:
			var btn := c as Button
			btn.custom_minimum_size = dsz
			btn.add_theme_font_size_override("font_size", int(roundf(34.0 * k)) if is_p else 14)
	if hud._phase_grid != null:
		hud._phase_grid.columns = 2 if is_p else 4
	for b in hud._phase_btns.values():
		var pb := b as Button
		pb.custom_minimum_size = Vector2(168.0 * k, 68.0 * k) if is_p else Vector2(76, 48)
		pb.size_flags_vertical = Control.SIZE_SHRINK_END
		pb.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_p else 14)
	var util_sz := Vector2(216.0 * k, 68.0 * k) if is_p else Vector2(104, 48)
	var util_fs := int(roundf(24.0 * k)) if is_p else 14
	if hud._btn_shake != null:
		hud._btn_shake.custom_minimum_size = util_sz if is_p else Vector2(96, 48)
		hud._btn_shake.add_theme_font_size_override("font_size", util_fs)
	if hud._btn_side != null:
		hud._btn_side.custom_minimum_size = util_sz
		hud._btn_side.add_theme_font_size_override("font_size", util_fs)
	if hud._btn_speed != null:
		hud._btn_speed.custom_minimum_size = Vector2(244.0 * k, 76.0 * k) if is_p else Vector2(122, 48)
		hud._btn_speed.add_theme_font_size_override("font_size", int(roundf(24.0 * k)) if is_p else 14)
		hud._btn_speed.add_theme_constant_override("icon_max_width", int(roundf(28.0 * k)) if is_p else 20)
	if hud._btn_next_wave != null:
		hud._btn_next_wave.custom_minimum_size = Vector2(230.0 * k, 74.0 * k) if is_p else Vector2(124, 52)
		hud._btn_next_wave.add_theme_font_size_override("font_size", util_fs if is_p else 15)
	if hud._btn_action != null:
		hud._btn_action.custom_minimum_size = Vector2(276.0 * k, 156.0 * k) if is_p else Vector2(148, 56)
		hud._btn_action.add_theme_font_size_override("font_size", int(roundf(32.0 * k)) if is_p else 18)
		hud._btn_action.add_theme_constant_override("icon_max_width", int(roundf(34.0 * k)) if is_p else 26)
	if hud._dps_panel != null:
		var dps_top := int(roundf(124.0 * k)) if is_p else 56
		hud._dps_panel.offset_left = 10
		hud._dps_panel.offset_top = dps_top
		hud._dps_panel.offset_bottom = dps_top
		hud._dps_panel.offset_right = int(roundf(356.0 * k)) if is_p else 206
		if hud._lbl_dps != null:
			hud._lbl_dps.add_theme_font_size_override("font_size", int(roundf(18.0 * k)) if is_p else 11)
	if hud._team_mana_panel != null:
		hud._team_mana_panel.offset_bottom = -int(roundf(192.0 * k)) if is_p else -64
		hud._team_mana_panel.offset_top = -int(roundf(336.0 * k)) if is_p else -140
		hud._rescale_team_mana_slots(is_p, k)
	if hud._boss_banner != null:
		var bw := 290 if is_p else 356
		var btop := int(roundf(120.0 * k)) if is_p else 58
		hud._boss_banner.offset_left = -bw * 0.5
		hud._boss_banner.offset_right = bw * 0.5
		hud._boss_banner.offset_top = btop
		hud._boss_banner.offset_bottom = btop
	if hud._combo_badge != null:
		var ctop := int(roundf(250.0 * k)) if is_p else 132
		hud._combo_badge.offset_top = ctop
		hud._combo_badge.offset_bottom = ctop
	if hud._exam_banner != null:
		var ew := minf(sz.x - 24.0, 440.0 * k) if is_p else 440.0
		var etop := int(roundf(138.0 * k)) if is_p else 64
		hud._exam_banner.offset_left = -ew * 0.5
		hud._exam_banner.offset_right = ew * 0.5
		hud._exam_banner.offset_top = etop
		hud._exam_banner.offset_bottom = etop
		if hud._lbl_exam != null:
			hud._lbl_exam.custom_minimum_size = Vector2(maxf(220.0, ew - 40.0), 0.0)
			hud._lbl_exam.add_theme_font_size_override("font_size", int(roundf(19.0 * k)) if is_p else 13)
	if hud._proc_feed_box != null:
		var ptop := int(roundf(248.0 * k)) if is_p else 148
		hud._proc_feed_box.offset_left = 12 if is_p else 16
		hud._proc_feed_box.offset_top = ptop
		hud._proc_feed_box.offset_right = 280 if is_p else 240
	if hud._counter_callout != null:
		var cw := minf(sz.x - 24.0, 380.0 * k) if is_p else 380.0
		var cktop := int(roundf(204.0 * k)) if is_p else 108
		hud._counter_callout.offset_left = -cw * 0.5
		hud._counter_callout.offset_right = cw * 0.5
		hud._counter_callout.offset_top = cktop
		hud._counter_callout.offset_bottom = cktop
		if hud._lbl_counter_callout != null:
			hud._lbl_counter_callout.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_p else 16)
	if hud._toast_panel != null:
		hud._toast_panel.offset_top = int(roundf(456.0 * k)) if is_p else 58
		hud._toast_panel.offset_left = -int(roundf(540.0 * k)) if is_p else -260
		hud._toast_panel.offset_right = int(roundf(540.0 * k)) if is_p else 260
	if hud._lbl_toast != null:
		hud._lbl_toast.add_theme_font_size_override("font_size", int(roundf(30.0 * k)) if is_p else 16)
