class_name ModShopModal
extends PanelContainer

## Claw Machine Mod Upgrade Modal (6 Core Archetype Mods — zero-scroll fit on desktop & portrait).
## Follows godot-ui-control guidelines: responsive GridContainer + initial focus + clean overflow guard.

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
	offset_top = -225.0
	offset_bottom = 225.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(780, 450)
	visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#182542f5")
	sb.border_color = Color("#d8a444")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(14)
	UiThemeKit.apply_modal_frame(self, 18.0, 16.0)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	add_child(root_v)

	var header := HBoxContainer.new()
	root_v.add_child(header)
	_title_lbl = Label.new()
	_title_lbl.text = "기계 개조 공방 — 핵심 커스텀 파츠 (6종)"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color("#fde047"))
	_title_lbl.add_theme_color_override("font_outline_color", Color("#120a06"))
	_title_lbl.add_theme_constant_override("outline_size", 2)
	header.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.text = "닫기"
	_close_btn.custom_minimum_size = Vector2(76, 34)
	UiThemeKit.style_button_quiet(_close_btn, 14, 10.0, 6.0)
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
	grid_pad.add_theme_constant_override("margin_right", 4)
	grid_pad.add_theme_constant_override("margin_bottom", 6)
	_scroll.add_child(grid_pad)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 10)
	_cards_grid.add_theme_constant_override("v_separation", 10)
	grid_pad.add_child(_cards_grid)

	for mod_id in GameCatalog.CLAW_MODS.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb := UiThemeKit.flat_box(Color("#22160ff2"), Color("#b8893c"), 2, 10, 12.0, 10.0, 3)
		card.add_theme_stylebox_override("panel", csb)
		_cards_grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		row.add_child(info)

		var lbl_name := Label.new()
		lbl_name.name = "Name_" + String(mod_id)
		lbl_name.text = String(def["name"])
		lbl_name.add_theme_font_size_override("font_size", 15)
		lbl_name.add_theme_color_override("font_color", def["color"])
		lbl_name.add_theme_color_override("font_outline_color", Color("#120a06"))
		lbl_name.add_theme_constant_override("outline_size", 2)
		info.add_child(lbl_name)
		_name_labels.append(lbl_name)

		var lbl_desc := Label.new()
		lbl_desc.text = String(def["desc"])
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_desc.add_theme_font_size_override("font_size", 13)
		lbl_desc.add_theme_color_override("font_color", Color("#f7ecd5"))
		lbl_desc.add_theme_color_override("font_outline_color", Color("#120a06"))
		lbl_desc.add_theme_constant_override("outline_size", 1)
		info.add_child(lbl_desc)
		_desc_labels.append(lbl_desc)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 48)
		UiThemeKit.style_button_dark(btn, 13, 10.0, 6.0)
		btn.pressed.connect(_on_buy_pressed.bind(String(mod_id)))
		row.add_child(btn)
		_buy_buttons[String(mod_id)] = btn

	_scroll_hint = Label.new()
	_scroll_hint.text = ""
	_scroll_hint.visible = false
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
	var h := minf(sz.y * 0.66, 1520.0) if is_portrait else minf(440.0, maxf(290.0, sz.y - 120.0))
	offset_left = -w * 0.5
	offset_right = w * 0.5
	offset_top = -h * 0.5
	offset_bottom = h * 0.5
	custom_minimum_size = Vector2(w, h)
	if _cards_grid != null:
		_cards_grid.columns = 1 if (is_portrait or w < 640.0) else 2
		_cards_grid.add_theme_constant_override("v_separation", int(roundf(14.0 * k)) if is_portrait else 10)
	if _title_lbl != null:
		_title_lbl.add_theme_font_size_override("font_size", int(roundf(34.0 * k)) if is_portrait else 20)
	if _close_btn != null:
		_close_btn.custom_minimum_size = Vector2(138.0 * k, 64.0 * k) if is_portrait else Vector2(76, 34)
		_close_btn.add_theme_font_size_override("font_size", int(roundf(26.0 * k)) if is_portrait else 14)
	for lbl in _name_labels:
		lbl.add_theme_font_size_override("font_size", int(roundf(28.0 * k)) if is_portrait else 15)
	for lbl in _desc_labels:
		lbl.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_portrait else 13)
	for btn in _buy_buttons.values():
		var b: Button = btn
		b.custom_minimum_size = Vector2(204.0 * k, 82.0 * k) if is_portrait else Vector2(96, 48)
		b.add_theme_font_size_override("font_size", int(roundf(24.0 * k)) if is_portrait else 13)


func open_modal() -> void:
	_update_responsive_size()
	visible = true
	refresh()
	if _buy_buttons.size() > 0:
		var first_btn: Button = _buy_buttons.values()[0]
		first_btn.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close_modal()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if not get_global_rect().has_point((event as InputEventMouseButton).position):
			close_modal()
			get_viewport().set_input_as_handled()


func close_modal() -> void:
	visible = false
	closed.emit()


func refresh() -> void:
	for mod_id in _buy_buttons.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var lv := RunState.get_mod_level(mod_id)
		var max_lv := int(def["max_lv"])
		var cost := GameCatalog.get_mod_upgrade_cost(mod_id, lv)
		var btn: Button = _buy_buttons[mod_id]
		if lv >= max_lv:
			btn.text = "MAX (Lv.%d)" % lv
			btn.disabled = true
		else:
			btn.text = "Lv.%d→%d\n%dG" % [lv, lv + 1, cost]
			btn.disabled = RunState.gold < cost


func _on_buy_pressed(mod_id: String) -> void:
	if RunState.buy_mod(mod_id):
		AudioManager.play_combat_sfx("anvil_strike")
		EventBus.toast_requested.emit("%s 업그레이드 완료!" % String(GameCatalog.CLAW_MODS[mod_id]["name"]), Color("#f5d482"))
		refresh()
