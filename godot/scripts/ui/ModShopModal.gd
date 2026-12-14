class_name ModShopModal
extends PanelContainer

## Claw Machine Mod Upgrade Modal (4 Archetypes: Power Grip, Magnet Coil, Precision Laser, Chaos Shockwave).
## Follows godot-ui-control guidelines: Container layout + initial gamepad/keyboard focus.

signal closed()

var _cards_box: VBoxContainer
var _close_btn: Button
var _buy_buttons: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(540, 380)
	visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#241913f2")
	sb.border_color = Color("#e0a642")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(16)
	add_theme_stylebox_override("panel", sb)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	add_child(root_v)

	var header := HBoxContainer.new()
	root_v.add_child(header)
	var title := Label.new()
	title.text = "기계 개조 공방 (집게 빌드)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#f5d482"))
	header.add_child(title)

	_close_btn = Button.new()
	_close_btn.text = "닫기"
	_close_btn.custom_minimum_size = Vector2(76, 34)
	_close_btn.pressed.connect(close_modal)
	header.add_child(_close_btn)

	_cards_box = VBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 8)
	root_v.add_child(_cards_box)

	for mod_id in GameCatalog.CLAW_MODS.keys():
		var def: Dictionary = GameCatalog.CLAW_MODS[mod_id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_cards_box.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var lbl_name := Label.new()
		lbl_name.name = "Name_" + String(mod_id)
		lbl_name.text = String(def["name"])
		lbl_name.add_theme_font_size_override("font_size", 15)
		lbl_name.add_theme_color_override("font_color", def["color"])
		info.add_child(lbl_name)

		var lbl_desc := Label.new()
		lbl_desc.text = String(def["desc"])
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_desc.add_theme_font_size_override("font_size", 12)
		lbl_desc.add_theme_color_override("font_color", Color("#e5dccb"))
		info.add_child(lbl_desc)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(118, 44)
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
