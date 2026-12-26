class_name ClawPartPickModal
extends PanelContainer

signal closed()

var _title: Label
var _scroll: ScrollContainer
var _grid: GridContainer
var _cancel: Button
var _buttons: Dictionary = {}


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -380.0
	offset_right = 380.0
	offset_top = -230.0
	offset_bottom = 230.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	visible = false
	UiThemeKit.apply_modal_frame(self, 18.0, 16.0)

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 10)
	add_child(root_v)

	_title = Label.new()
	_title.text = "집게 부품 보상 — 무료 +1 레벨 개조 선택 (6종)"
	_title.add_theme_font_size_override("font_size", 18)
	_title.add_theme_color_override("font_color", Color("#fde68a"))
	root_v.add_child(_title)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0, 260)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(_scroll)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_scroll.add_child(_grid)

	for mod_id in GameCatalog.CLAW_MODS.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var btn := Button.new()
		btn.text = String(def["name"])
		btn.icon = UiThemeKit.load_part_icon(String(mod_id))
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_constant_override("icon_max_width", 40)
		btn.add_theme_constant_override("h_separation", 10)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		btn.custom_minimum_size = Vector2(280, 76)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiThemeKit.style_choice_card(btn, 13, 12.0, 10.0, def.get("color", Color.WHITE))
		btn.pressed.connect(_on_pick.bind(String(mod_id)))
		_grid.add_child(btn)
		_buttons[String(mod_id)] = btn

	_cancel = Button.new()
	_cancel.text = "나중에"
	_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel.pressed.connect(close_modal)
	root_v.add_child(_cancel)

	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_responsive_size)
	_update_responsive_size()


func _update_responsive_size() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var is_p := sz.y > sz.x
	var k := clampf(sz.x / 1280.0, 0.56, 1.0)
	var w := minf(sz.x - 40.0, 1100.0) if is_p else minf(760.0, maxf(320.0, sz.x - 28.0))
	var h := minf(sz.y * 0.66, 1340.0) if is_p else minf(440.0, maxf(320.0, sz.y - 100.0))
	offset_left = -w * 0.5
	offset_right = w * 0.5
	offset_top = -h * 0.5
	offset_bottom = h * 0.5
	if _scroll != null:
		_scroll.custom_minimum_size = Vector2(0, maxf(240.0, h - 140.0))
	if _grid != null:
		_grid.columns = 1 if is_p else 2
	if _title != null:
		_title.add_theme_font_size_override("font_size", int(roundf(28.0 * k)) if is_p else 18)
	if _cancel != null:
		_cancel.custom_minimum_size = Vector2(0, 62.0 * k) if is_p else Vector2(0, 36)
		_cancel.add_theme_font_size_override("font_size", int(roundf(24.0 * k)) if is_p else 14)
	var icon_px := int(roundf(48.0 * k)) if is_p else 40
	for btn in _buttons.values():
		var b: Button = btn
		b.custom_minimum_size = Vector2(220, 108.0 * k) if is_p else Vector2(280, 76)
		b.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_p else 13)
		b.add_theme_constant_override("icon_max_width", icon_px)
		b.add_theme_constant_override("h_separation", int(roundf(12.0 * k)) if is_p else 10)


func open_modal() -> void:
	_update_responsive_size()
	_refresh()
	visible = true
	UiThemeKit.animate_modal_open(self)
	for btn in _buttons.values():
		var b: Button = btn
		if not b.disabled:
			b.grab_focus()
			break


func close_modal() -> void:
	visible = false
	closed.emit()


func _refresh() -> void:
	for mod_id in _buttons.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var lv := RunState.get_mod_level(mod_id)
		var max_lv := int(def["max_lv"])
		var short_desc := String(def.get("short", def.get("desc", "")))
		var btn: Button = _buttons[mod_id]
		if lv >= max_lv:
			btn.text = "%s MAX\n%s" % [String(def["name"]), short_desc]
			btn.disabled = true
		else:
			btn.text = "%s Lv.%d→%d (무료)\n%s" % [String(def["name"]), lv, lv + 1, short_desc]
			btn.disabled = false


func _on_pick(mod_id: String) -> void:
	if RunState.apply_free_mod_level(mod_id):
		AudioManager.play_sfx("jackpot", 1.05)
		EventBus.toast_requested.emit("%s 무료 강화!" % String(GameCatalog.CLAW_MODS[mod_id]["name"]), Color("#eab308"))
	if RunState.claw_parts_pending > 0:
		_refresh()
		open_modal()
	else:
		close_modal()