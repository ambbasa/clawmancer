class_name EvolutionPickModal
extends Control

## 2-Star Branching Evolution picker modal (GDD v2.0 Unified — Slotbound Core).
## Pops up cleanly when a hero promotes to 2★ so the player chooses Branch A or Branch B,
## transforming the unit's skill behavior and unlocking its bonus Engine Synergy trait.

var _target_uid: int = -1
var _title_lbl: Label
var _sub_lbl: Label
var _cards_row: HBoxContainer
var _branch_btns: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.02, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 290)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1b130ef5")
	sb.border_color = Color("#f59e0b")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color("#fde68a"))
	vbox.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 13)
	_sub_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(_sub_lbl)

	_cards_row = HBoxContainer.new()
	_cards_row.add_theme_constant_override("separation", 14)
	_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_cards_row)


func open_for_unit(uid: int, unit_id: String) -> void:
	if TutorialManager.is_run_active():
		return
	var def: Dictionary = GameCatalog.UNITS.get(unit_id, {})
	var branches: Dictionary = def.get("branches", {})
	if branches.size() < 2:
		return
	_target_uid = uid
	_title_lbl.text = "★2 전직 각성 — %s" % String(def.get("name", unit_id))
	_sub_lbl.text = "전직 분기를 선택하면 고유 스킬이 진화하고 보너스 시너지 특성이 해금됩니다"

	for c in _cards_row.get_children():
		c.queue_free()
	_branch_btns.clear()

	for bid in branches.keys():
		var bdef: Dictionary = branches[bid]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(240, 150)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = "%s\n\n%s" % [String(bdef.get("name", bid)), String(bdef.get("desc", ""))]
		btn.add_theme_font_size_override("font_size", 14)
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color("#2a1e16")
		bsb.border_color = Color("#38bdf8")
		bsb.set_border_width_all(2)
		bsb.set_corner_radius_all(8)
		bsb.set_content_margin_all(12)
		btn.add_theme_stylebox_override("normal", bsb)
		var chosen_id := String(bid)
		btn.pressed.connect(func():
			if RunState.choose_unit_branch(_target_uid, chosen_id):
				EventBus.toast_requested.emit("★ 전직 완료: %s!" % String(bdef.get("name", chosen_id)), Color("#fde68a"))
			visible = false
			_target_uid = -1
		)
		_cards_row.add_child(btn)
		_branch_btns.append(btn)
	visible = true
