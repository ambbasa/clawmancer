class_name EvolutionPickModal
extends PanelContainer

## Compact 2-choice Star-2 Evolution Branch picker (v5.7 Victorian Brass Atelier theme).

signal branch_chosen(uid: int, branch_id: String)

var _uid: int = -1
var _title_lbl: Label
var _sub_lbl: Label
var _cards_grid: GridContainer
var _branch_btns: Array[Button] = []


func _ready() -> void:
	visible = false
	z_index = 95
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	UiThemeKit.apply_modal_frame(self, 20.0, 18.0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_theme_constant_override("separation", 8)
	vbox.add_child(hdr)

	hdr.add_child(UiThemeKit.make_icon("icon_star_gold.png", 22))

	_title_lbl = Label.new()
	_title_lbl.text = "2★ 전직 각성 — 진화 분기 선택"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", Color("#fde047"))
	_title_lbl.add_theme_color_override("font_outline_color", Color("#120a06"))
	_title_lbl.add_theme_constant_override("outline_size", 2)
	hdr.add_child(_title_lbl)

	hdr.add_child(UiThemeKit.make_icon("icon_star_gold.png", 22))

	_sub_lbl = Label.new()
	_sub_lbl.text = "+10강 돌파! 전직 분기를 선택하면 고유 스킬·스탯이 진화하고 보너스 시너지가 해금됩니다."
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_size_override("font_size", 13)
	_sub_lbl.add_theme_color_override("font_color", Color("#fff4d8"))
	_sub_lbl.add_theme_color_override("font_outline_color", Color("#120a06"))
	_sub_lbl.add_theme_constant_override("outline_size", 1)
	vbox.add_child(_sub_lbl)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.add_theme_constant_override("h_separation", 12)
	_cards_grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(_cards_grid)


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		return vp.get_visible_rect().size
	return Vector2(1280, 720)


func open_for_unit(uid: int, unit_id: String) -> void:
	_uid = uid
	var udef: Dictionary = GameCatalog.UNITS.get(unit_id, {})
	var branches: Dictionary = udef.get("branches", {})
	if branches.size() < 2:
		return
	_branch_btns.clear()
	_title_lbl.text = "2★ 전직 각성 — %s" % String(udef.get("name", unit_id))
	# Immediately remove old cards before sizing so dead height never accumulates!
	for ch in _cards_grid.get_children():
		_cards_grid.remove_child(ch)
		ch.queue_free()

	var sz := _viewport_size()
	var is_portrait := sz.y > sz.x and sz.x < 900.0
	var modal_w := clampf(sz.x - 36.0, 320.0, 520.0) if is_portrait else 540.0
	_cards_grid.columns = 1 if is_portrait else 2
	custom_minimum_size = Vector2(modal_w, 0.0)

	var title_fs := 19 if is_portrait else 18
	var sub_fs := 13
	var btn_fs := 15 if is_portrait else 14
	_title_lbl.add_theme_font_size_override("font_size", title_fs)
	_sub_lbl.add_theme_font_size_override("font_size", sub_fs)
	_sub_lbl.custom_minimum_size = Vector2(modal_w - 44.0, 0.0)

	for bid_v in branches.keys():
		var bid: String = String(bid_v)
		var b: Dictionary = branches[bid]
		var bname: String = String(b.get("name", bid))
		var base_desc: String = String(b.get("desc", ""))
		var core_b: Dictionary = GameCatalog.CORE_BRANCH_EFFECTS.get(bid, {}) if GameCatalog.CORE_ONLY_MODE else {}
		var core_desc: String = String(core_b.get("desc", ""))
		var bdesc: String = base_desc
		if GameCatalog.CORE_ONLY_MODE and core_desc != "":
			bdesc = (base_desc + "\n" + core_desc) if base_desc != "" else core_desc
		if GameCatalog.CORE_ONLY_MODE and core_b.has("star3_name"):
			bname = "%s -> ★3 %s" % [String(core_b.get("star2_name", bname)), String(core_b["star3_name"])]

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.custom_minimum_size = Vector2(modal_w - 44.0, 114.0) if is_portrait else Vector2(252.0, 142.0)
		btn.text = ""
		UiThemeKit.style_choice_card(btn, btn_fs, 12.0, 10.0)

		var cm := MarginContainer.new()
		cm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cm.add_theme_constant_override("margin_left", 12)
		cm.add_theme_constant_override("margin_right", 12)
		cm.add_theme_constant_override("margin_top", 10)
		cm.add_theme_constant_override("margin_bottom", 10)
		cm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(cm)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 6)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cm.add_child(cv)

		var tl := Label.new()
		tl.text = "★ %s" % bname
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.add_theme_font_size_override("font_size", btn_fs + 2)
		tl.add_theme_color_override("font_color", Color("#fde047"))
		tl.add_theme_color_override("font_outline_color", Color("#120a06"))
		tl.add_theme_constant_override("outline_size", 2)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(tl)

		var dl := Label.new()
		dl.text = bdesc
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", maxi(13, btn_fs - 1))
		dl.add_theme_color_override("font_color", Color("#fff6e0"))
		dl.add_theme_color_override("font_outline_color", Color("#120a06"))
		dl.add_theme_constant_override("outline_size", 1)
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(dl)

		btn.pressed.connect(func():
			if RunState.choose_unit_branch(_uid, bid):
				AudioManager.play_combat_sfx("ui_close")
				visible = false
				branch_chosen.emit(_uid, bid)
		)
		_cards_grid.add_child(btn)
		_branch_btns.append(btn)

	# Wire explicit gamepad/keyboard focus neighbors
	if _branch_btns.size() >= 2:
		if is_portrait:
			_branch_btns[0].focus_neighbor_bottom = _branch_btns[1].get_path()
			_branch_btns[1].focus_neighbor_top = _branch_btns[0].get_path()
		else:
			_branch_btns[0].focus_neighbor_right = _branch_btns[1].get_path()
			_branch_btns[1].focus_neighbor_left = _branch_btns[0].get_path()

	visible = true
	reset_size()
	call_deferred("_recenter")
	if not _branch_btns.is_empty():
		_branch_btns[0].grab_focus()


func _recenter() -> void:
	if not visible:
		return
	var sz := _viewport_size()
	var is_portrait := sz.y > sz.x and sz.x < 900.0
	var ms := get_combined_minimum_size()
	var w := minf(maxf(custom_minimum_size.x, ms.x), sz.x - 24.0)
	var max_h := 372.0 if is_portrait else 292.0
	var h := minf(maxf(ms.y, 210.0), minf(max_h, sz.y - 80.0))
	size = Vector2(w, h)
	position = (sz - size) * 0.5
	UiThemeKit.animate_modal_open(self)
