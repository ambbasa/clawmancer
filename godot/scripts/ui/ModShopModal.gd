class_name ModShopModal
extends PanelContainer

## Claw Machine Mod Upgrade Modal (11 D1 Fantasy Guild Workshop Mods in ScrollContainer).
## Follows godot-ui-control guidelines: ScrollContainer + GridContainer + initial focus + portrait 1-column scaling.

signal closed()

var _scroll: ScrollContainer
var _cards_grid: GridContainer
var _title_lbl: Label
var _scroll_hint: Label
var _close_btn: Button
var _buy_buttons: Dictionary = {}
var _name_labels: Array[Label] = []
var _desc_labels: Array[Label] = []


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -390.0
	offset_right = 390.0
	offset_top = -250.0
	offset_bottom = 250.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(780, 500)
	visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#182542f5")
	sb.border_color = Color("#d8a444")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(16)
	add_theme_stylebox_override("panel", sb)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	add_child(root_v)

	var header := HBoxContainer.new()
	root_v.add_child(header)
	_title_lbl = Label.new()
	_title_lbl.text = "기계 개조 공방 — 집게 커스텀 파츠 (11종)"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color("#f7d88b"))
	header.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.text = "닫기"
	_close_btn.custom_minimum_size = Vector2(76, 34)
	_close_btn.pressed.connect(close_modal)
	header.add_child(_close_btn)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_v.add_child(_scroll)

	var grid_pad := MarginContainer.new()
	grid_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_pad.add_theme_constant_override("margin_right", 10)
	grid_pad.add_theme_constant_override("margin_bottom", 36)
	_scroll.add_child(grid_pad)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 12)
	_cards_grid.add_theme_constant_override("v_separation", 10)
	grid_pad.add_child(_cards_grid)

	for mod_id in GameCatalog.CLAW_MODS.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color("#203054e8")
		csb.border_color = Color("#8f6c2e")
		csb.set_border_width_all(2)
		csb.set_corner_radius_all(8)
		csb.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", csb)
		_cards_grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var lbl_name := Label.new()
		lbl_name.name = "Name_" + String(mod_id)
		lbl_name.text = String(def["name"])
		lbl_name.add_theme_font_size_override("font_size", 14)
		lbl_name.add_theme_color_override("font_color", def["color"])
		info.add_child(lbl_name)
		_name_labels.append(lbl_name)

		var lbl_desc := Label.new()
		lbl_desc.text = String(def["desc"])
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_desc.add_theme_font_size_override("font_size", 11)
		lbl_desc.add_theme_color_override("font_color", Color("#e8e0cf"))
		info.add_child(lbl_desc)
		_desc_labels.append(lbl_desc)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 46)
		btn.pressed.connect(_on_buy_pressed.bind(String(mod_id)))
		row.add_child(btn)
		_buy_buttons[String(mod_id)] = btn

	_scroll_hint = Label.new()
	_scroll_hint.text = "▼ 아래로 스크롤하여 11종 파츠 전체를 확인하세요"
	_scroll_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll_hint.add_theme_font_size_override("font_size", 12)
	_scroll_hint.add_theme_color_override("font_color", Color("#cbd5e1"))
	root_v.add_child(_scroll_hint)

	EventBus.gold_changed.connect(func(_g): refresh())
	EventBus.mods_changed.connect(refresh)
	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_responsive_size)
	_update_responsive_size()
	refresh()


func _update_responsive_size() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var is_portrait := sz.y > sz.x
	var k := clampf(sz.x / 1280.0, 0.56, 1.0)
	var w := minf(sz.x - 40.0, 1140.0) if is_portrait else minf(780.0, maxf(320.0, sz.x - 28.0))
	var h := minf(sz.y * 0.68, 1680.0) if is_portrait else minf(520.0, maxf(300.0, sz.y - 140.0))
	offset_left = -w * 0.5
	offset_right = w * 0.5
	offset_top = -h * 0.5
	offset_bottom = h * 0.5
	custom_minimum_size = Vector2(w, h)
	if _cards_grid != null:
		_cards_grid.columns = 1 if (is_portrait or w < 640.0) else 2
		_cards_grid.add_theme_constant_override("v_separation", int(roundf(16.0 * k)) if is_portrait else 10)
	if _title_lbl != null:
		_title_lbl.add_theme_font_size_override("font_size", int(roundf(34.0 * k)) if is_portrait else 20)
	if _scroll_hint != null:
		_scroll_hint.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_portrait else 12)
	if _close_btn != null:
		_close_btn.custom_minimum_size = Vector2(138.0 * k, 64.0 * k) if is_portrait else Vector2(76, 34)
		_close_btn.add_theme_font_size_override("font_size", int(roundf(26.0 * k)) if is_portrait else 14)
	for lbl in _name_labels:
		lbl.add_theme_font_size_override("font_size", int(roundf(28.0 * k)) if is_portrait else 14)
	for lbl in _desc_labels:
		lbl.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_portrait else 11)
	for btn in _buy_buttons.values():
		var b: Button = btn
		b.custom_minimum_size = Vector2(204.0 * k, 84.0 * k) if is_portrait else Vector2(96, 46)
		b.add_theme_font_size_override("font_size", int(roundf(24.0 * k)) if is_portrait else 13)


func open_modal() -> void:
	_update_responsive_size()
	visible = true
	refresh()
	if _buy_buttons.size() > 0:
		var first_btn: Button = _buy_buttons.values()[0]
		first_btn.grab_focus()


func close_modal() -> void:
	visible = false
	closed.emit()


func refresh() -> void:
	for mod_id in _buy_buttons.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var lv := RunState.get_mod_level(mod_id)
		var max_lv := int(def["max_lv"])
		var cost := int(def["cost"]) + lv * 10
		var btn: Button = _buy_buttons[mod_id]
		if lv >= max_lv:
			btn.text = "MAX (Lv.%d)" % lv
			btn.disabled = true
		else:
			btn.text = "Lv.%d→%d\n%dG" % [lv, lv + 1, cost]
			btn.disabled = RunState.gold < cost


func _on_buy_pressed(mod_id: String) -> void:
	if RunState.buy_mod(mod_id):
		AudioManager.play_sfx("jackpot", 1.1)
		EventBus.toast_requested.emit("%s 업그레이드 완료!" % String(GameCatalog.CLAW_MODS[mod_id]["name"]), Color("#f5d482"))
		refresh()
