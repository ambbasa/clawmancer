class_name RunMapModal
extends PanelContainer

## GDD v2.0 Slice 2: 3-Act Branching Run Map Modal (Standard / Elite / Workshop / Prism Vault).

signal node_chosen(node_type: String)

var _lbl_header: Label
var _lbl_acts: Label
var _cards_row: HBoxContainer
var _btn_close: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(680, 340)
	visible = false
	z_index = 44

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#141a28f5")
	sb.border_color = Color("#d8a444")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(16)
	add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	var head := HBoxContainer.new()
	vbox.add_child(head)

	_lbl_header = Label.new()
	_lbl_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_header.add_theme_font_size_override("font_size", 20)
	_lbl_header.add_theme_color_override("font_color", Color("#fde68a"))
	head.add_child(_lbl_header)

	_btn_close = Button.new()
	_btn_close.text = "닫기 ✕"
	_btn_close.custom_minimum_size = Vector2(76, 32)
	_btn_close.pressed.connect(func(): visible = false)
	head.add_child(_btn_close)

	_lbl_acts = Label.new()
	_lbl_acts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_acts.add_theme_font_size_override("font_size", 13)
	_lbl_acts.add_theme_color_override("font_color", Color("#93c5fd"))
	vbox.add_child(_lbl_acts)

	_cards_row = HBoxContainer.new()
	_cards_row.add_theme_constant_override("separation", 10)
	_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_cards_row)


func open_modal() -> void:
	var act := RunState.get_current_act()
	var act_def: Dictionary = GameCatalog.ACTS.get(act, {})
	_lbl_header.text = "진열장 원정 지도 · %s (WAVE %d/%d)" % [String(act_def.get("name", "1막")), RunState.wave, RunState.max_waves]
	var act_parts: PackedStringArray = []
	for a_idx in [1, 2, 3]:
		var ad: Dictionary = GameCatalog.ACTS[a_idx]
		var mark := "▶ " if a_idx == act else ("✓ " if a_idx < act else "")
		act_parts.append("%s%d막(%s)" % [mark, a_idx, String(ad["waves"])])
	_lbl_acts.text = "  →  ".join(act_parts) + ("\n[이번 웨이브 경로 확정됨]" if RunState.node_locked_this_wave else "\n이번 웨이브 분기 경로를 선택하세요 (1회 확정)")

	for ch in _cards_row.get_children():
		ch.queue_free()
	var opts := RunState.next_wave_node_options
	if opts.is_empty():
		opts = RunState.generate_next_wave_nodes(RunState.wave)
	for nd in opts:
		_cards_row.add_child(_build_node_card(nd))
	visible = true


func _build_node_card(nd: Dictionary) -> PanelContainer:
	var nid := String(nd.get("id", "normal"))
	var col: Color = nd.get("color", Color("#60a5fa"))
	var is_cur := (RunState.current_node_type == nid)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(198, 200)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("#1e293bf0") if not is_cur else Color("#2d2214f5")
	csb.border_color = Color("#fde047") if is_cur else col
	csb.set_border_width_all(3 if is_cur else 2)
	csb.set_corner_radius_all(10)
	csb.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", csb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var tag := Label.new()
	tag.text = "[%s]" % String(nd.get("tag", ""))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", col)
	vb.add_child(tag)

	var nm := Label.new()
	nm.text = String(nd.get("name", nid))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_font_size_override("font_size", 16)
	nm.add_theme_color_override("font_color", Color("#f8fafc"))
	vb.add_child(nm)

	var desc := Label.new()
	desc.text = String(nd.get("desc", ""))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color("#cbd5e1"))
	vb.add_child(desc)

	var btn := Button.new()
	if RunState.node_locked_this_wave:
		btn.text = "현재 선택됨 ✓" if is_cur else "잠김"
		btn.disabled = true
	else:
		btn.text = "이 경로로 진행"
		btn.disabled = false
	btn.custom_minimum_size = Vector2(0, 34)
	btn.pressed.connect(func():
		if RunState.select_next_wave_node(nid):
			node_chosen.emit(nid)
			visible = false
	)
	vb.add_child(btn)
	return card
