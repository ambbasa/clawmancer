class_name RelicPickModal
extends PanelContainer

## GDD v2.0 Slice 2: 3-Choice Relic Selection Modal (triggered on Elite clear, Mid-Boss clear, or Prism Jackpot).

signal relic_chosen(relic_id: String)

var _choices: Array[String] = []
var _cards_row: HBoxContainer
var _lbl_title: Label
var _lbl_sub: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(680, 320)
	visible = false
	z_index = 45

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#16110cf5")
	sb.border_color = Color("#e879f9")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(16)
	add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	_lbl_title = Label.new()
	_lbl_title.text = "★ 유물 선택 (3택 1)"
	_lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_title.add_theme_font_size_override("font_size", 21)
	_lbl_title.add_theme_color_override("font_color", Color("#f5d0fe"))
	vbox.add_child(_lbl_title)

	_lbl_sub = Label.new()
	_lbl_sub.text = "크레인·푸셔·전투 엔진을 영구적으로 강화할 유물 1종을 고르세요."
	_lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sub.add_theme_font_size_override("font_size", 13)
	_lbl_sub.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(_lbl_sub)

	_cards_row = HBoxContainer.new()
	_cards_row.add_theme_constant_override("separation", 10)
	_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_cards_row)


func open_choices(choices: Array) -> void:
	_choices.clear()
	for c in choices:
		var cid := String(c)
		if GameCatalog.RELICS.has(cid):
			_choices.append(cid)
	if _choices.is_empty():
		visible = false
		return
	for ch in _cards_row.get_children():
		ch.queue_free()
	for cid in _choices:
		var def: Dictionary = GameCatalog.RELICS[cid]
		var card := _build_relic_card(cid, def)
		_cards_row.add_child(card)
	visible = true


func _build_relic_card(relic_id: String, def: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(198, 200)
	var col: Color = def.get("color", Color("#fde047"))
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("#241b13f0")
	csb.border_color = col
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(10)
	csb.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", csb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var cat := Label.new()
	cat.text = "[%s]" % String(def.get("category", "유물"))
	cat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cat.add_theme_font_size_override("font_size", 12)
	cat.add_theme_color_override("font_color", col)
	vb.add_child(cat)

	var nm := Label.new()
	nm.text = String(def.get("name", relic_id))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_font_size_override("font_size", 16)
	nm.add_theme_color_override("font_color", Color("#fff7ed"))
	vb.add_child(nm)

	var desc := Label.new()
	desc.text = String(def.get("desc", ""))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color("#e2e8f0"))
	vb.add_child(desc)

	var btn := Button.new()
	btn.text = "유물 장착"
	btn.custom_minimum_size = Vector2(0, 34)
	btn.pressed.connect(func():
		if RunState.choose_relic(relic_id):
			relic_chosen.emit(relic_id)
		visible = false
	)
	vb.add_child(btn)
	return card
