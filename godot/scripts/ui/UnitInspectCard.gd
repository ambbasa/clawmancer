class_name UnitInspectCard
extends PanelContainer

## Compact 1-tap unit/enemy inspector card for PREP phase (GDD v2.0 Unified — Slice 1).
## Shows Name/Star/Branch/Role, scaled combat stats, Signature Skill, Imprints, XP,
## active synergies, and PREP growth actions (Unit Absorption, Junk Feeding, 2★ Evolution).

signal dismissed()
signal absorb_requested(uid: int)
signal feed_junk_requested(uid: int)
signal evolve_requested(uid: int)
signal sell_requested(uid: int)

var _lbl_header: Label
var _lbl_role: Label
var _lbl_stats: Label
var _lbl_detail: Label
var _btn_close: Button
var _actions_row: GridContainer
var _btn_absorb: Button
var _btn_feed_junk: Button
var _btn_evolve: Button
var _btn_sell: Button
var _last_info: Dictionary = {}
var _sell_confirm_uid: int = -1


func _ready() -> void:
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = 14.0
	offset_right = 476.0
	offset_top = -312.0
	offset_bottom = -114.0
	visible = false

	UiThemeKit.apply_modal_frame(self, 14.0, 12.0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	add_child(vbox)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	vbox.add_child(head)

	_lbl_header = Label.new()
	_lbl_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_header.add_theme_font_size_override("font_size", 16)
	_lbl_header.add_theme_color_override("font_color", Color("#fde68a"))
	_lbl_header.add_theme_color_override("font_outline_color", Color("#120a06"))
	_lbl_header.add_theme_constant_override("outline_size", 2)
	head.add_child(_lbl_header)

	_lbl_role = Label.new()
	_lbl_role.add_theme_font_size_override("font_size", 13)
	_lbl_role.add_theme_color_override("font_color", Color("#93c5fd"))
	_lbl_role.add_theme_color_override("font_outline_color", Color("#120a06"))
	_lbl_role.add_theme_constant_override("outline_size", 2)
	head.add_child(_lbl_role)

	_btn_close = Button.new()
	_btn_close.text = "X"
	_btn_close.custom_minimum_size = Vector2(30, 28)
	UiThemeKit.style_button_quiet(_btn_close, 13, 6.0, 4.0)
	_btn_close.pressed.connect(clear_card)
	head.add_child(_btn_close)

	_lbl_stats = Label.new()
	_lbl_stats.add_theme_font_size_override("font_size", 14)
	_lbl_stats.add_theme_color_override("font_color", Color("#fff6e0"))
	_lbl_stats.add_theme_color_override("font_outline_color", Color("#120a06"))
	_lbl_stats.add_theme_constant_override("outline_size", 2)
	vbox.add_child(_lbl_stats)

	_lbl_detail = Label.new()
	_lbl_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_detail.add_theme_font_size_override("font_size", 13)
	_lbl_detail.add_theme_color_override("font_color", Color("#f5ead4"))
	_lbl_detail.add_theme_color_override("font_outline_color", Color("#120a06"))
	_lbl_detail.add_theme_constant_override("outline_size", 1)
	vbox.add_child(_lbl_detail)

	_actions_row = GridContainer.new()
	_actions_row.columns = 2
	_actions_row.add_theme_constant_override("h_separation", 8)
	_actions_row.add_theme_constant_override("v_separation", 6)
	_actions_row.visible = false
	vbox.add_child(_actions_row)

	_btn_absorb = Button.new()
	_btn_absorb.text = "흡수 먹이기"
	_btn_absorb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_absorb.custom_minimum_size = Vector2(0, 36)
	UiThemeKit.style_button_dark(_btn_absorb, 13, 8.0, 5.0)
	_btn_absorb.pressed.connect(func():
		var uid := int(_last_info.get("roster_uid", -1))
		if uid >= 0:
			absorb_requested.emit(uid)
	)
	_actions_row.add_child(_btn_absorb)

	_btn_feed_junk = Button.new()
	_btn_feed_junk.text = "잡동사니 먹이기"
	_btn_feed_junk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_feed_junk.custom_minimum_size = Vector2(0, 36)
	UiThemeKit.style_button_dark(_btn_feed_junk, 13, 8.0, 5.0)
	_btn_feed_junk.pressed.connect(func():
		var uid := int(_last_info.get("roster_uid", -1))
		if uid >= 0:
			feed_junk_requested.emit(uid)
	)
	_actions_row.add_child(_btn_feed_junk)

	_btn_evolve = Button.new()
	_btn_evolve.text = "★2 전직!"
	_btn_evolve.custom_minimum_size = Vector2(0, 36)
	UiThemeKit.style_button_cta(_btn_evolve, 13, 8.0, 5.0)
	_btn_evolve.visible = false
	_btn_evolve.pressed.connect(func():
		var uid := int(_last_info.get("roster_uid", -1))
		if uid >= 0:
			evolve_requested.emit(uid)
	)
	_actions_row.add_child(_btn_evolve)

	_btn_sell = Button.new()
	_btn_sell.text = "매각 (+4G)"
	_btn_sell.custom_minimum_size = Vector2(0, 36)
	UiThemeKit.style_button_dark(_btn_sell, 13, 8.0, 5.0)
	_btn_sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_sell.pressed.connect(func():
		var uid := int(_last_info.get("roster_uid", -1))
		if uid < 0:
			return
		if _sell_confirm_uid != uid:
			_sell_confirm_uid = uid
			_btn_sell.text = "정말 매각? (+%dG)" % int(_last_info.get("sell_gold", 4))
			_btn_sell.add_theme_color_override("font_color", Color("#fca5a5"))
			return
		_sell_confirm_uid = -1
		sell_requested.emit(uid)
	)
	_actions_row.add_child(_btn_sell)

	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_layout)
	_update_layout()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		clear_card()
		get_viewport().set_input_as_handled()


func show_info(info: Dictionary) -> void:
	var was_visible := visible
	_sell_confirm_uid = -1
	if info.is_empty():
		visible = false
		_last_info = {}
		return
	_last_info = info.duplicate(true)
	var is_ally := bool(info.get("ally", true))
	var uname := String(info.get("name", "유닛"))
	var star := int(info.get("star", 1))
	var is_boss := bool(info.get("is_boss", false))
	var bench := bool(info.get("bench", false))
	var branch_name := String(info.get("branch_name", ""))
	if is_ally:
		var bench_tag := " [대기석]" if bench else ""
		var br_tag := (" · %s" % branch_name) if branch_name != "" else ""
		_lbl_header.text = "%s ★%d%s%s" % [uname, star, br_tag, bench_tag]
		_lbl_header.add_theme_color_override("font_color", Color("#fde68a"))
	else:
		_lbl_header.text = uname
		_lbl_header.add_theme_color_override("font_color", Color("#fca5a5") if is_boss else Color("#fecaca"))

	_lbl_role.text = String(info.get("role", ""))
	_lbl_role.add_theme_color_override("font_color", Color("#fb7185") if not is_ally else Color("#7dd3fc"))

	var xp_str := ""
	if is_ally and int(info.get("xp_next", 0)) > 0:
		var cur_enh := int(info.get("xp", 0))
		var req_enh := int(info.get("xp_next", RunState.XP_TO_STAR2))
		if star >= 3:
			xp_str = " · 초월 +%d/%d강" % [cur_enh, req_enh]
		elif star == 2:
			xp_str = " · +%d/%d강(★★★)" % [cur_enh, req_enh]
		else:
			xp_str = " · +%d/%d강(★★)" % [cur_enh, req_enh]
	_lbl_stats.text = "HP %d · 공격 %d · 공속 %.2f/s · 사거리 %.1f%s" % [
		int(info.get("hp", 0)),
		int(info.get("atk", 0)),
		float(info.get("aps", 1.0)),
		float(info.get("range", 1.0)),
		xp_str,
	]

	var lines: PackedStringArray = []
	if is_ally and GameCatalog.CORE_ONLY_MODE:
		if GameCatalog.feature_enabled("skills"):
			var sk_name_c := String(info.get("skill_name", ""))
			var sk_desc_c := String(info.get("skill_desc", ""))
			if sk_name_c != "":
				lines.append("★ 스킬 [%s]: %s" % [sk_name_c, sk_desc_c])
		var aura_desc_c := String(info.get("aura_desc", ""))
		if aura_desc_c != "":
			lines.append("◆ 배치 오라: %s" % aura_desc_c)
		var br_k := String(info.get("branch", ""))
		if br_k != "" and GameCatalog.CORE_BRANCH_EFFECTS.has(br_k):
			var cb: Dictionary = GameCatalog.CORE_BRANCH_EFFECTS[br_k]
			var udef_b: Dictionary = GameCatalog.UNITS.get(String(info.get("id", "")), {})
			var br_full: Dictionary = (udef_b.get("branches", {}) as Dictionary).get(br_k, {})
			var br_desc_full := String(br_full.get("desc", ""))
			var br_desc := (br_desc_full + " · " + String(cb["desc"])) if br_desc_full != "" else String(cb["desc"])
			var s3n := String(cb.get("star3_name", ""))
			if s3n != "":
				lines.append("★ %s → ★3 %s: %s" % [String(cb.get("star2_name", br_k)), s3n, br_desc])
			else:
				lines.append("★ 전직 효과: %s" % br_desc)
		var s3_desc_core := String(info.get("star3_desc", ""))
		if s3_desc_core != "":
			var s3_tag := "★ 3성 각성 활성" if star >= 3 else "◆ 3성 각성"
			lines.append("%s: %s" % [s3_tag, s3_desc_core])
		if GameCatalog.feature_enabled("imprints"):
			var imp_c: Array = info.get("imprints", [])
			if imp_c.size() > 0:
				var imp_s: PackedStringArray = []
				for iv in imp_c:
					imp_s.append(String(iv))
				lines.append("◆ 각인(%d/3): %s" % [imp_s.size(), ", ".join(imp_s)])
		var rb_name_c := String(info.get("reborn_name", ""))
		if rb_name_c != "":
			lines.append("❖ Reborn [%s]: %s" % [rb_name_c, String(info.get("reborn_desc", ""))])
		var syns_c: Array = info.get("synergies", []) if GameCatalog.feature_enabled("synergies") else []
		if syns_c.size() > 0:
			var sp_c: PackedStringArray = []
			for s in syns_c:
				var sd: Dictionary = s
				var scnt := int(sd.get("count", 0))
				var sreq := int(sd.get("next_tier", 2))
				var sact := bool(sd.get("active", false))
				var near_s := " (+1!)" if (not sact and scnt == sreq - 1 and scnt > 0) else ""
				sp_c.append("%s%s %d/%d%s" % ["★" if sact else "", String(sd.get("name", "")), scnt, sreq, near_s])
			lines.append("시너지: " + " · ".join(sp_c))
		if GameCatalog.feature_enabled("board_tiles"):
			var ft_c := String(info.get("floor_tile", ""))
			if ft_c != "":
				var ft_def_c: Dictionary = GameCatalog.BOARD_TILES.get(ft_c, {})
				if not ft_def_c.is_empty():
					lines.append("지형: %s (%s)" % [String(ft_def_c["name"]), String(ft_def_c["desc"])])
		lines.append("드래그: 배치·합체 강화 (+10강 → ★2 전직)")
		_lbl_detail.add_theme_color_override("font_color", Color("#bbf7d0") if _has_any_active(syns_c) else Color("#f5ead4"))
		var uid := int(info.get("roster_uid", -1))
		_actions_row.visible = (uid >= 0)
		if uid >= 0:
			var rcnt := int(info.get("roster_count", 1))
			_btn_absorb.visible = true
			_btn_absorb.disabled = (rcnt < 2)
			var ru := RunState.get_roster_unit(uid)
			var u_star := int(ru.get("star", 1))
			var u_xp := int(ru.get("xp", 0))
			if u_star == 1:
				_btn_absorb.text = "흡수 +10XP (★2까지 %d)" % maxi(0, RunState.XP_TO_STAR2 - u_xp)
			elif u_star == 2:
				_btn_absorb.text = "흡수 +10XP (★3까지 %d)" % maxi(0, RunState.XP_TO_STAR3 - u_xp)
			else:
				_btn_absorb.text = "흡수 먹이기 (+10강)"
			_btn_feed_junk.visible = false
			_btn_evolve.visible = GameCatalog.feature_enabled("evolution_branch") and bool(info.get("pending_branch_choice", false))
			var sell_v := RunState.get_unit_sell_value(uid)
			_btn_sell.text = "매각 (+%dG)" % sell_v
			_btn_sell.disabled = (not bench and RunState.get_deployed_units().size() <= 1)
	elif is_ally:
		_btn_feed_junk.visible = true
		var sk_name := String(info.get("skill_name", ""))
		var sk_desc := String(info.get("skill_desc", ""))
		if sk_name != "":
			lines.append("★ 스킬 [%s]: %s" % [sk_name, sk_desc])
		var s3_desc := String(info.get("star3_desc", ""))
		if s3_desc != "":
			var s3_tag2 := "★ 3성 각성 활성" if star >= 3 else "◆ 3성 각성"
			lines.append("%s: %s" % [s3_tag2, s3_desc])
		var aura_desc := String(info.get("aura_desc", ""))
		if aura_desc != "":
			lines.append("◆ 배치 오라: %s" % aura_desc)
		var imp_names: Array = info.get("imprints", [])
		if imp_names.size() > 0:
			var imp_strs: PackedStringArray = []
			for iv in imp_names:
				imp_strs.append(String(iv))
			lines.append("◆ 각인(%d/3): %s" % [imp_strs.size(), ", ".join(imp_strs)])
		var syns: Array = info.get("synergies", [])
		var syn_parts: PackedStringArray = []
		for s in syns:
			var sd: Dictionary = s
			var tag := "★" if bool(sd.get("active", false)) else ""
			syn_parts.append("%s%s %d/%d" % [tag, String(sd.get("name", "")), int(sd.get("count", 0)), int(sd.get("next_tier", 2))])
		if syn_parts.size() > 0:
			lines.append("시너지: " + " · ".join(syn_parts))
		var ft := String(info.get("floor_tile", ""))
		if ft != "":
			var ft_def: Dictionary = GameCatalog.BOARD_TILES.get(ft, {})
			var ft_name := "%s (%s)" % [String(ft_def["name"]), String(ft_def["desc"])] if not ft_def.is_empty() else ("과부하 타일(공속+22%/마나+15)" if ft == "overclock" else ("방벽 타일(실드+100)" if ft == "bulwark" else "기름 타일(화상 증폭·광역 인화)"))
			lines.append("지형: %s" % ft_name)
		lines.append("[팁] 대기석 영웅을 아군 위로 드래그(보드는 Shift+드래그) → 흡수 강화 (+10강→★★, +20강→★★★)")
		_lbl_detail.add_theme_color_override("font_color", Color("#bbf7d0") if _has_any_active(syns) else Color("#f5ead4"))

		var uid := int(info.get("roster_uid", -1))
		_actions_row.visible = (uid >= 0)
		if uid >= 0:
			var rcnt := int(info.get("roster_count", 1))
			var jcnt := int(info.get("junk_count", 0))
			_btn_absorb.disabled = (rcnt < 2)
			_btn_feed_junk.text = "소품 먹이기 (%d)" % jcnt
			_btn_feed_junk.disabled = (jcnt <= 0)
			_btn_evolve.visible = bool(info.get("pending_branch_choice", false))
			var sell_v := RunState.get_unit_sell_value(uid)
			_btn_sell.text = "매각 (+%dG)" % sell_v
			_btn_sell.disabled = (not bench and RunState.get_deployed_units().size() <= 1)
	else:
		_actions_row.visible = false
		lines.append(String(info.get("special", "웨이브 적군")))
		_lbl_detail.add_theme_color_override("font_color", Color("#fecdd3"))
	_lbl_detail.text = "\n".join(lines)

	var sb := get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = Color("#38bdf8") if is_ally else Color("#f43f5e")
	_update_layout()
	visible = true
	if not was_visible:
		UiThemeKit.animate_modal_open(self)
	if _actions_row.visible:
		if _btn_evolve.visible and not _btn_evolve.disabled:
			_btn_evolve.grab_focus()
		elif not _btn_absorb.disabled:
			_btn_absorb.grab_focus()
		elif not _btn_feed_junk.disabled:
			_btn_feed_junk.grab_focus()
		else:
			_btn_close.grab_focus()
	else:
		_btn_close.grab_focus()


func _has_any_active(syns: Array) -> bool:
	for s in syns:
		if bool((s as Dictionary).get("active", false)):
			return true
	return false


func clear_card() -> void:
	visible = false
	_last_info = {}
	dismissed.emit()


func get_last_info() -> Dictionary:
	return _last_info


func _update_layout() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var is_p := sz.y > sz.x
	var k := clampf(sz.x / 1280.0, 0.56, 1.0)
	if is_p:
		anchor_left = 0.03
		anchor_right = 0.97
		anchor_top = 1.0
		anchor_bottom = 1.0
		offset_left = 0.0
		offset_right = 0.0
		offset_bottom = -int(roundf(262.0 * k))
		offset_top = -int(roundf(520.0 * k))
		_lbl_header.add_theme_font_size_override("font_size", int(roundf(28.0 * k)))
		_lbl_role.add_theme_font_size_override("font_size", int(roundf(22.0 * k)))
		_lbl_stats.add_theme_font_size_override("font_size", int(roundf(24.0 * k)))
		_lbl_detail.add_theme_font_size_override("font_size", int(roundf(20.0 * k)))
		_btn_close.custom_minimum_size = Vector2(54.0 * k, 48.0 * k)
		_btn_close.add_theme_font_size_override("font_size", int(roundf(26.0 * k)))
		for ab in [_btn_absorb, _btn_feed_junk, _btn_evolve, _btn_sell]:
			ab.custom_minimum_size = Vector2(0, 52.0 * k)
			ab.add_theme_font_size_override("font_size", int(roundf(22.0 * k)))
	else:
		anchor_left = 0.0
		anchor_right = 0.0
		anchor_top = 1.0
		anchor_bottom = 1.0
		offset_left = 14.0
		offset_right = 476.0
		offset_bottom = -114.0
		offset_top = -312.0
		_lbl_header.add_theme_font_size_override("font_size", 16)
		_lbl_role.add_theme_font_size_override("font_size", 13)
		_lbl_stats.add_theme_font_size_override("font_size", 14)
		_lbl_detail.add_theme_font_size_override("font_size", 13)
		_btn_close.custom_minimum_size = Vector2(30, 28)
		_btn_close.add_theme_font_size_override("font_size", 13)
		for ab in [_btn_absorb, _btn_feed_junk, _btn_evolve, _btn_sell]:
			ab.custom_minimum_size = Vector2(0, 36)
			ab.add_theme_font_size_override("font_size", 13)
