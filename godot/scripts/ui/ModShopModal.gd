class_name ModShopModal
extends PanelContainer

## Claw Machine Mod Upgrade Modal (11 D1 Fantasy Guild Workshop Mods in ScrollContainer 2-column grid).
## Follows godot-ui-control guidelines: ScrollContainer + GridContainer + initial gamepad/keyboard focus.

signal closed()

var _scroll: ScrollContainer
var _cards_grid: GridContainer
var _close_btn: Button
var _buy_buttons: Dictionary = {}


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
	var title := Label.new()
	title.text = "기계 개조 공방 — 집게 커스텀 파츠 (11종)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#f7d88b"))
	header.add_child(title)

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

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 12)
	_cards_grid.add_theme_constant_override("v_separation", 10)
	_scroll.add_child(_cards_grid)

	for mod_id in GameCatalog.CLAW_MODS.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color("#203054e8")
		csb.border_color = Color("#8f6c2e")
		csb.set_border_width_all(2)
		csb.set_corner_radius_all(8)
		csb.set_content_margin_all(8)
		card.add_theme_stylebox_override("panel", csb)
		_cards_grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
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

		var lbl_desc := Label.new()
		lbl_desc.text = String(def["desc"])
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_desc.add_theme_font_size_override("font_size", 11)
		lbl_desc.add_theme_color_override("font_color", Color("#e8e0cf"))
		info.add_child(lbl_desc)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 46)
		btn.pressed.connect(_on_buy_pressed.bind(String(mod_id)))
		row.add_child(btn)
		_buy_buttons[String(mod_id)] = btn

	EventBus.gold_changed.connect(func(_g): refresh())
	EventBus.mods_changed.connect(refresh)
	refresh()


func open_modal() -> void:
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
