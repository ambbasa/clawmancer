class_name RelicPickModal
extends PanelContainer

## GDD v2.2 Responsive Relic Selection Modal (3-Choice):
## - Portrait mobile (vp.y > vp.x): compact vertical stack of 3 horizontal banner cards (icon badge + title/desc + chunky equip button, ZERO empty vertical void).
## - Landscape desktop: crisp 3-column compact cards with colored category icon badges and auto-fitted height.

signal relic_chosen(relic_id: String)

var _choices: Array[String] = []
var _cards_row: BoxContainer
var _lbl_title: Label
var _lbl_sub: Label
var _is_portrait_mode: bool = false
var _last_layout_vp: Vector2 = Vector2.ZERO
var _vp_size_override: Vector2 = Vector2.ZERO
var _first_equip_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(560, 0)
	visible = false
	z_index = 45

	UiThemeKit.apply_modal_frame(self, 18.0, 16.0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	_lbl_title = Label.new()
	_lbl_title.text = "★ 황금 유물함 선택 (3택 1)"
	_lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_title.add_theme_font_size_override("font_size", 21)
	_lbl_title.add_theme_color_override("font_color", Color("#f5d0fe"))
	vbox.add_child(_lbl_title)

	_lbl_sub = Label.new()
	_lbl_sub.text = "크레인·푸셔·전투 엔진을 영구 강화할 유물 1종을 고르세요."
	_lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_sub.custom_minimum_size = Vector2(520.0, 0.0)
	_lbl_sub.add_theme_font_size_override("font_size", 13)
	_lbl_sub.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(_lbl_sub)

	_cards_row = BoxContainer.new()
	_cards_row.vertical = false
	_cards_row.add_theme_constant_override("separation", 10)
	vbox.add_child(_cards_row)


func is_portrait_layout() -> bool:
	return _is_portrait_mode


func _get_viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	var ws := DisplayServer.window_get_size()
	if ws.x > 0 and ws.y > 0:
		return Vector2(float(ws.x), float(ws.y))
	return Vector2(1280.0, 720.0)


func _get_relic_glyph(relic_id: String, category: String) -> String:
	match relic_id:
		"brass_factory": return "기"
		"heavy_pusher": return "금"
		"glutton_spoon": return "식"
		"golden_ledger": return "부"
		"magnetic_chute": return "자"
		"aegis_plate": return "방"
		"prism_capacitor": return "빛"
		"ember_core": return "화"
		"cryo_prism": return "빙"
		"tesla_coil": return "전"
		"jackpot_bell": return "복"
		"vampire_fang": return "혈"
	match category:
		"태엽": return "기"
		"푸셔": return "금"
		"크레인": return "자"
		"경제": return "부"
		"전투": return "검"
		"자본": return "◆"
		"마나": return "★"
		"방벽": return "❖"
		"원소": return "✦"
		"공방": return "▲"
		"육성": return "★"
	return "★"


func open_choices(choices: Array) -> void:
	_vp_size_override = Vector2.ZERO
	_choices.clear()
	for c in choices:
		var cid := String(c)
		if GameCatalog.RELICS.has(cid):
			_choices.append(cid)
	if _choices.is_empty():
		visible = false
		return
	_rebuild_cards_for_viewport(_get_viewport_size())
	visible = true
	UiThemeKit.animate_modal_open(self)
	if _first_equip_btn != null and is_instance_valid(_first_equip_btn):
		_first_equip_btn.grab_focus()


func refresh_layout_for_size(vp_sz: Vector2) -> void:
	_vp_size_override = vp_sz
	if _choices.is_empty():
		return
	_rebuild_cards_for_viewport(vp_sz)


func _process(_delta: float) -> void:
	if not visible or _choices.is_empty():
		return
	var sz := _vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size()
	if absf(sz.x - _last_layout_vp.x) > 4.0 or absf(sz.y - _last_layout_vp.y) > 4.0:
		_rebuild_cards_for_viewport(sz)


func _rebuild_cards_for_viewport(vp_sz: Vector2) -> void:
	_last_layout_vp = vp_sz
	var is_p := vp_sz.y > vp_sz.x
	_is_portrait_mode = is_p
	_cards_row.vertical = is_p
	var k := clampf(vp_sz.x / 1080.0, 0.52, 1.0) if is_p else 1.0

	var modal_w := clampf(vp_sz.x * 0.90, 320.0, 920.0) if is_p else clampf(vp_sz.x * 0.62, 620.0, 740.0)
	custom_minimum_size = Vector2(modal_w, 0.0)
	_lbl_sub.custom_minimum_size = Vector2(maxf(240.0, modal_w - 40.0), 0.0)
	if is_p:
		_cards_row.add_theme_constant_override("separation", int(roundf(12.0 * k)))
		_lbl_title.add_theme_font_size_override("font_size", int(roundf(32.0 * k)))
		_lbl_sub.add_theme_font_size_override("font_size", int(roundf(19.0 * k)))
	else:
		_cards_row.add_theme_constant_override("separation", 12)
		_lbl_title.add_theme_font_size_override("font_size", 21)
		_lbl_sub.add_theme_font_size_override("font_size", 13)

	# Clear previous children immediately so child_count is exact on the same frame
	while _cards_row.get_child_count() > 0:
		var ch := _cards_row.get_child(0)
		_cards_row.remove_child(ch)
		ch.queue_free()

	_first_equip_btn = null
	var info_w := maxf(160.0, modal_w - 56.0 - (70.0 + 118.0 + 62.0) * k)
	for cid in _choices:
		var def: Dictionary = GameCatalog.RELICS[cid]
		var card := _build_portrait_card(cid, def, k, info_w) if is_p else _build_landscape_card(cid, def)
		_cards_row.add_child(card)

	size = Vector2.ZERO
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	call_deferred("_recenter_modal")


func _recenter_modal() -> void:
	if not is_inside_tree():
		return
	var min_s := get_combined_minimum_size()
	var vp_s := _vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size()
	size = Vector2(minf(min_s.x, vp_s.x - 24.0), minf(min_s.y, vp_s.y - 24.0))
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _make_icon_badge(relic_id: String, def: Dictionary, badge_sz: float, glyph_fs: int) -> PanelContainer:
	var col: Color = def.get("color", Color("#fde047"))
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(badge_sz, badge_sz)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", UiThemeKit.flat_box(Color(col.r * 0.24, col.g * 0.24, col.b * 0.24, 0.96), col, 2, int(badge_sz * 0.24), 0.0, 0.0, 1))

	var gl := Label.new()
	gl.text = _get_relic_glyph(relic_id, String(def.get("category", "")))
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gl.add_theme_font_size_override("font_size", glyph_fs)
	gl.add_theme_color_override("font_color", col.lightened(0.28))
	badge.add_child(gl)
	return badge


func _build_portrait_card(relic_id: String, def: Dictionary, k: float, info_w: float) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col: Color = def.get("color", Color("#fde047"))
	UiThemeKit.style_card_panel(card, col, UiThemeKit.BG_CARD, 1, 14, roundf(16.0 * k), roundf(14.0 * k), 5)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", int(roundf(14.0 * k)))
	card.add_child(hb)

	hb.add_child(_make_icon_badge(relic_id, def, roundf(68.0 * k), int(roundf(30.0 * k))))

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_vb.add_theme_constant_override("separation", int(roundf(4.0 * k)))
	hb.add_child(info_vb)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", int(roundf(8.0 * k)))
	info_vb.add_child(title_row)

	var cat := Label.new()
	cat.text = "[%s]" % String(def.get("category", "유물"))
	cat.add_theme_font_size_override("font_size", int(roundf(20.0 * k)))
	cat.add_theme_color_override("font_color", col)
	title_row.add_child(cat)

	var nm := Label.new()
	nm.text = String(def.get("name", relic_id))
	nm.add_theme_font_size_override("font_size", int(roundf(26.0 * k)))
	nm.add_theme_color_override("font_color", Color("#fff7ed"))
	title_row.add_child(nm)

	var desc := Label.new()
	desc.text = String(def.get("desc", ""))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(info_w, 0.0)
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc.add_theme_font_size_override("font_size", int(roundf(19.0 * k)))
	desc.add_theme_color_override("font_color", Color("#e2e8f0"))
	info_vb.add_child(desc)

	var btn := Button.new()
	btn.text = "장착"
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.custom_minimum_size = Vector2(roundf(116.0 * k), roundf(58.0 * k))
	UiThemeKit.style_button_brass(btn, maxi(14, int(roundf(24.0 * k))), 12.0, 6.0)
	if _first_equip_btn == null:
		_first_equip_btn = btn
	btn.pressed.connect(func():
		if RunState.choose_relic(relic_id):
			relic_chosen.emit(relic_id)
		visible = false
	)
	hb.add_child(btn)
	return card


func _build_landscape_card(relic_id: String, def: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(188, 196)
	var col: Color = def.get("color", Color("#fde047"))
	UiThemeKit.style_card_panel(card, col, UiThemeKit.BG_CARD, 1, 14, 14.0, 12.0, 5)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	vb.add_child(_make_icon_badge(relic_id, def, 44.0, 22))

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
	desc.custom_minimum_size = Vector2(164.0, 0.0)
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color("#e2e8f0"))
	vb.add_child(desc)

	var btn := Button.new()
	btn.text = "유물 장착"
	btn.custom_minimum_size = Vector2(0, 36)
	UiThemeKit.style_button_brass(btn, 13, 12.0, 6.0)
	if _first_equip_btn == null:
		_first_equip_btn = btn
	btn.pressed.connect(func():
		if RunState.choose_relic(relic_id):
			relic_chosen.emit(relic_id)
		visible = false
	)
	vb.add_child(btn)
	return card
