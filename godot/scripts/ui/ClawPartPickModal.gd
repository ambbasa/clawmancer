class_name ClawPartPickModal
extends PanelContainer

signal closed()

var _grid: GridContainer
var _buttons: Dictionary = {}


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -320.0
	offset_right = 320.0
	offset_top = -220.0
	offset_bottom = 220.0
	visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#182542f5")
	sb.border_color = Color("#eab308")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(14)
	add_theme_stylebox_override("panel", sb)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	add_child(root_v)

	var title := Label.new()
	title.text = "집게 부품 — 무료 +1 레벨 모드 선택"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#fde68a"))
	root_v.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)

	for mod_id in GameCatalog.CLAW_MODS.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var btn := Button.new()
		btn.text = String(def["name"])
		btn.custom_minimum_size = Vector2(140, 44)
		btn.pressed.connect(_on_pick.bind(String(mod_id)))
		_grid.add_child(btn)
		_buttons[String(mod_id)] = btn

	var cancel := Button.new()
	cancel.text = "나중에"
	cancel.pressed.connect(close_modal)
	root_v.add_child(cancel)


func open_modal() -> void:
	_refresh()
	visible = true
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
		var btn: Button = _buttons[mod_id]
		if lv >= max_lv:
			btn.text = "%s MAX" % String(def["name"])
			btn.disabled = true
		else:
			btn.text = "%s Lv.%d→%d (무료)" % [String(def["name"]), lv, lv + 1]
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