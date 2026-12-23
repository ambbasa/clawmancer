class_name ModShopModal
extends PanelContainer

## Modern Obsidian & Champagne Gold Claw Machine Mod Upgrade Modal (v6.0).
## Auto-fits content height cleanly on both portrait & landscape (zero empty bottom void),
## shows live gold pill + level pips + vivid champagne CTA for affordable upgrades.

signal closed()

var _scroll: ScrollContainer
var _cards_grid: GridContainer
var _title_lbl: Label
var _gold_badge: Label
var _scroll_hint: Label
var _close_btn: Button
var _buy_buttons: Dictionary = {}
var _card_panels: Dictionary = {}
var _pip_labels: Dictionary = {}
var _name_labels: Array[Label] = []
var _desc_labels: Array[Label] = []
var _is_portrait: bool = false
var _last_k: float = 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	visible = false

	UiThemeKit.apply_modal_frame(self, 22.0, 20.0)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 14)
	add_child(root_v)

	# Clean modern header: Title + Live Gold Pill + Close Pill
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_v.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.text = "기계 개조 공방"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color("#faf5ec"))
	_title_lbl.add_theme_color_override("font_outline_color", Color("#0a0808cc"))
	_title_lbl.add_theme_constant_override("outline_size", 1)
	header.add_child(_title_lbl)

	var gold_pill := PanelContainer.new()
	gold_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gold_pill.add_theme_stylebox_override("panel", UiThemeKit.flat_box(Color("#241d12e8"), Color("#e6bc6488"), 1, 999, 12.0, 5.0, 0))
	header.add_child(gold_pill)
	_gold_badge = Label.new()
	_gold_badge.text = "0G"
	_gold_badge.add_theme_font_size_override("font_size", 14)
	_gold_badge.add_theme_color_override("font_color", Color("#fde047"))
	gold_pill.add_child(_gold_badge)

	_close_btn = Button.new()
	_close_btn.text = "닫기 ✕"
	_close_btn.custom_minimum_size = Vector2(78, 36)
	UiThemeKit.style_button_quiet(_close_btn, 13, 12.0, 6.0)
	_close_btn.pressed.connect(close_modal)
	header.add_child(_close_btn)

	# Subtle hairline divider
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = Color("#d9b97833")
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_child(div)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_v.add_child(_scroll)

	var grid_pad := MarginContainer.new()
	grid_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_pad.add_theme_constant_override("margin_right", 2)
	grid_pad.add_theme_constant_override("margin_bottom", 2)
	_scroll.add_child(grid_pad)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 12)
	_cards_grid.add_theme_constant_override("v_separation", 10)
	grid_pad.add_child(_cards_grid)

	for mod_id in GameCatalog.CLAW_MODS.keys():
		var mid := String(mod_id)
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var accent: Color = def.get("color", Color("#e6bc64"))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeKit.style_card_panel(card, UiThemeKit.BORDER_GOLD_SOFT, UiThemeKit.BG_CARD, 1, 14, 14.0, 12.0, 4)
		_cards_grid.add_child(card)
		_card_panels[mid] = card

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.add_theme_constant_override("separation", 4)
		row.add_child(info)

		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 8)
		info.add_child(title_row)

		var lbl_name := Label.new()
		lbl_name.name = "Name_" + mid
		lbl_name.text = String(def["name"])
		lbl_name.add_theme_font_size_override("font_size", 15)
		lbl_name.add_theme_color_override("font_color", accent.lightened(0.12))
		lbl_name.add_theme_color_override("font_outline_color", Color("#0a0808cc"))
		lbl_name.add_theme_constant_override("outline_size", 1)
		title_row.add_child(lbl_name)
		_name_labels.append(lbl_name)

		var lbl_pips := Label.new()
		lbl_pips.text = "○○○"
		lbl_pips.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_pips.add_theme_font_size_override("font_size", 12)
		lbl_pips.add_theme_color_override("font_color", Color("#e6bc64"))
		title_row.add_child(lbl_pips)
		_pip_labels[mid] = lbl_pips

		var lbl_desc := Label.new()
		lbl_desc.text = String(def["desc"])
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_desc.add_theme_font_size_override("font_size", 13)
		lbl_desc.add_theme_color_override("font_color", Color("#d6cfc4"))
		lbl_desc.add_theme_color_override("font_outline_color", Color("#0a0808aa"))
		lbl_desc.add_theme_constant_override("outline_size", 1)
		info.add_child(lbl_desc)
		_desc_labels.append(lbl_desc)

		var btn := Button.new()
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.custom_minimum_size = Vector2(96, 48)
		UiThemeKit.style_button_dark(btn, 13, 10.0, 6.0)
		btn.pressed.connect(_on_buy_pressed.bind(mid))
		row.add_child(btn)
		_buy_buttons[mid] = btn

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
	_is_portrait = is_portrait
	var k := clampf(sz.x / 1280.0, 0.56, 1.0)
	_last_k = k
	var w := minf(sz.x - 44.0, 1120.0) if is_portrait else minf(820.0, maxf(320.0, sz.x - 36.0))
	if _cards_grid != null:
		_cards_grid.columns = 1 if (is_portrait or w < 640.0) else 2
		_cards_grid.add_theme_constant_override("v_separation", int(roundf(14.0 * k)) if is_portrait else 10)
	if _title_lbl != null:
		_title_lbl.add_theme_font_size_override("font_size", int(roundf(34.0 * k)) if is_portrait else 20)
	if _gold_badge != null:
		_gold_badge.add_theme_font_size_override("font_size", int(roundf(26.0 * k)) if is_portrait else 14)
	if _close_btn != null:
		_close_btn.custom_minimum_size = Vector2(142.0 * k, 58.0 * k) if is_portrait else Vector2(82, 36)
		_close_btn.add_theme_font_size_override("font_size", int(roundf(24.0 * k)) if is_portrait else 13)
	for lbl in _name_labels:
		lbl.add_theme_font_size_override("font_size", int(roundf(27.0 * k)) if is_portrait else 15)
	for lbl in _pip_labels.values():
		(lbl as Label).add_theme_font_size_override("font_size", int(roundf(21.0 * k)) if is_portrait else 12)
	for lbl in _desc_labels:
		lbl.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_portrait else 13)
	for btn in _buy_buttons.values():
		var b: Button = btn
		b.custom_minimum_size = Vector2(198.0 * k, 78.0 * k) if is_portrait else Vector2(96, 48)
		b.add_theme_font_size_override("font_size", int(roundf(23.0 * k)) if is_portrait else 13)

	# Auto-fit height tightly to actual card count so there is ZERO empty black void!
	var card_count := maxi(1, _buy_buttons.size())
	var rows := card_count if _cards_grid.columns == 1 else int(ceili(float(card_count) / 2.0))
	var est_row_h := (124.0 * k) if is_portrait else 108.0
	var header_h := (110.0 * k) if is_portrait else 78.0
	var ideal_h := header_h + float(rows) * est_row_h + float(maxi(0, rows - 1)) * (14.0 * k if is_portrait else 10.0)
	var max_h := (sz.y * 0.78) if is_portrait else minf(480.0, maxf(300.0, sz.y - 110.0))
	var h := clampf(ideal_h, 280.0, max_h)
	custom_minimum_size = Vector2(w, h)
	size = Vector2(w, h)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -w * 0.5
	offset_right = w * 0.5
	offset_top = -h * 0.5
	offset_bottom = h * 0.5


func open_modal() -> void:
	_update_responsive_size()
	visible = true
	refresh()
	UiThemeKit.animate_modal_open(self)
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
	if _gold_badge != null:
		_gold_badge.text = "보유 %dG" % RunState.gold
	var btn_fs := int(roundf(23.0 * _last_k)) if _is_portrait else 13
	for mod_id in _buy_buttons.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var accent: Color = def.get("color", Color("#e6bc64"))
		var lv := RunState.get_mod_level(mod_id)
		var max_lv := int(def["max_lv"])
		var cost := GameCatalog.get_mod_upgrade_cost(mod_id, lv)
		var btn: Button = _buy_buttons[mod_id]
		var card: PanelContainer = _card_panels.get(mod_id) as PanelContainer
		var pips_lbl: Label = _pip_labels.get(mod_id) as Label
		if pips_lbl != null:
			var pips := ""
			for i in range(max_lv):
				pips += "●" if i < lv else "○"
			pips_lbl.text = pips
			pips_lbl.add_theme_color_override("font_color", Color("#34d399") if lv >= max_lv else Color("#e6bc64"))

		if lv >= max_lv:
			btn.text = "MAX\nLv.%d" % lv
			btn.disabled = true
			UiThemeKit.style_button_quiet(btn, btn_fs, 10.0, 6.0)
			if card != null:
				UiThemeKit.style_card_panel(card, Color("#34d39988"), Color("#17201bf4"), 1, 14, 14.0, 12.0, 4)
		else:
			var can_buy := RunState.gold >= cost
			btn.text = "Lv.%d→%d\n%dG" % [lv, lv + 1, cost]
			btn.disabled = not can_buy
			if can_buy:
				UiThemeKit.style_button_brass(btn, btn_fs, 10.0, 6.0)
				if card != null:
					UiThemeKit.style_card_panel(card, accent.lerp(Color("#f4d58d"), 0.45), UiThemeKit.BG_CARD, 1, 14, 14.0, 12.0, 5)
			else:
				UiThemeKit.style_button_quiet(btn, btn_fs, 10.0, 6.0)
				if card != null:
					UiThemeKit.style_card_panel(card, UiThemeKit.BORDER_GOLD_SOFT, UiThemeKit.BG_CARD, 1, 14, 14.0, 12.0, 3)


func _on_buy_pressed(mod_id: String) -> void:
	if RunState.buy_mod(mod_id):
		AudioManager.play_combat_sfx("anvil_strike")
		EventBus.toast_requested.emit("%s 업그레이드 완료!" % String(GameCatalog.CLAW_MODS[mod_id]["name"]), Color("#f5d482"))
		refresh()
