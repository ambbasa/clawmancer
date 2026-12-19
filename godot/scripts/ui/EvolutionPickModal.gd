class_name EvolutionPickModal
extends PanelContainer

## Compact 2-choice Star-2 Evolution Branch picker (high-contrast typography + portrait responsive).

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
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.08, 0.06, 0.97)
	sb.border_color = Color("#f59e0b")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(14)
	add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.text = "★2 전직 각성 — 진화 분기 선택"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", Color("#fde047"))
	vbox.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.text = "전직 분기를 선택하면 고유 스킬이 진화하고 보너스 시너지 특성이 해금됩니다"
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_size_override("font_size", 12)
	_sub_lbl.add_theme_color_override("font_color", Color("#f1e4cc"))
	vbox.add_child(_sub_lbl)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.add_theme_constant_override("h_separation", 10)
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
	_title_lbl.text = "★2 전직 각성 — %s" % String(udef.get("name", unit_id))
	for ch in _cards_grid.get_children():
		ch.queue_free()

	var sz := _viewport_size()
	var is_portrait := sz.y > sz.x and sz.x < 900.0
	var modal_w := clampf(sz.x - 40.0, 320.0, 560.0) if is_portrait else 540.0
	_cards_grid.columns = 1 if is_portrait else 2
	custom_minimum_size = Vector2(modal_w, 0.0)

	var title_fs := 20 if is_portrait else 18
	var sub_fs := 13 if is_portrait else 12
	var btn_fs := 14 if is_portrait else 13
	_title_lbl.add_theme_font_size_override("font_size", title_fs)
	_sub_lbl.add_theme_font_size_override("font_size", sub_fs)

	var first_btn: Button = null
	for bid_v in branches.keys():
		var bid: String = String(bid_v)
		var b: Dictionary = branches[bid]
		var bname: String = String(b.get("name", bid))
		var bdesc: String = String(b.get("desc", ""))
		var bcol: Color = b.get("color", Color("#fbbf24"))

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(modal_w - 34.0, 96.0) if is_portrait else Vector2(246.0, 128.0)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = "★ %s\n\n%s" % [bname, bdesc]
		btn.add_theme_font_size_override("font_size", btn_fs)
		btn.add_theme_color_override("font_color", Color("#fff7e2"))
		btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
		btn.add_theme_color_override("font_pressed_color", Color("#fde047"))
		btn.add_theme_color_override("font_focus_color", Color("#ffffff"))

		var csb := StyleBoxFlat.new()
		csb.bg_color = Color("#2d2017")
		csb.border_color = bcol
		csb.set_border_width_all(2)
		csb.set_corner_radius_all(10)
		csb.set_content_margin_all(12)
		var chov := csb.duplicate() as StyleBoxFlat
		chov.bg_color = Color("#422f22")
		chov.border_color = Color("#fde047")
		var cprs := csb.duplicate() as StyleBoxFlat
		cprs.bg_color = Color("#1f1610")
		btn.add_theme_stylebox_override("normal", csb)
		btn.add_theme_stylebox_override("hover", chov)
		btn.add_theme_stylebox_override("pressed", cprs)
		btn.add_theme_stylebox_override("focus", chov)

		btn.pressed.connect(func():
			if RunState.choose_unit_branch(_uid, bid):
				visible = false
				branch_chosen.emit(_uid, bid)
		)
		_cards_grid.add_child(btn)
		_branch_btns.append(btn)
		if first_btn == null:
			first_btn = btn

	visible = true
	reset_size()
	call_deferred("_recenter")
	if first_btn != null:
		first_btn.grab_focus()


func _recenter() -> void:
	if not visible:
		return
	var sz := _viewport_size()
	var ms := get_combined_minimum_size()
	var w := minf(maxf(custom_minimum_size.x, ms.x), sz.x - 24.0)
	var h := minf(ms.y, sz.y - 80.0)
	size = Vector2(w, h)
	position = (sz - size) * 0.5
