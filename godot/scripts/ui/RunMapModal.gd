class_name RunMapModal
extends PanelContainer

## Slay-the-Spire-style Act & Wave Branching Expedition Map (3 paths per wave: Standard / Elite / Prism Vault).
## Responsive: compact 1-column horizontal cards on mobile portrait, 3-column grid on desktop landscape.

signal node_picked(node_type: String)

var _title_lbl: Label
var _act_lbl: Label
var _cards_row: GridContainer
var _btn_close: Button


func _ready() -> void:
	visible = false
	z_index = 90
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	UiThemeKit.apply_modal_frame(self, 18.0, 16.0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	_title_lbl = Label.new()
	_title_lbl.text = "진열장 원정 지도"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", Color("#fde047"))
	top.add_child(_title_lbl)

	_btn_close = Button.new()
	_btn_close.text = "닫기 X"
	_btn_close.custom_minimum_size = Vector2(76, 34)
	UiThemeKit.style_button_quiet(_btn_close, 13, 10.0, 4.0)
	_btn_close.pressed.connect(func(): visible = false)
	top.add_child(_btn_close)

	_act_lbl = Label.new()
	_act_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_act_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_act_lbl.add_theme_font_size_override("font_size", 12)
	_act_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(_act_lbl)

	_cards_row = GridContainer.new()
	_cards_row.columns = 3
	_cards_row.add_theme_constant_override("h_separation", 10)
	_cards_row.add_theme_constant_override("v_separation", 8)
	vbox.add_child(_cards_row)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		visible = false
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not get_global_rect().has_point(event.position):
			visible = false
			get_viewport().set_input_as_handled()


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		return vp.get_visible_rect().size
	return Vector2(1280, 720)


func open_modal() -> void:
	var act := RunState.get_current_act()
	var act_def: Dictionary = GameCatalog.ACTS.get(act, {})
	var act_name: String = String(act_def.get("name", "%d막" % act))
	_title_lbl.text = "진열장 원정 지도 · %s (WAVE %d/%d)" % [act_name, RunState.wave, RunState.max_waves]
	var progress_parts: PackedStringArray = []
	for a in range(1, GameCatalog.MAX_ACTS + 1):
		var acfg: Dictionary = GameCatalog.get_act_config(a)
		var mark := "▶ " if a == act else ("✓ " if a < act else "○ ")
		progress_parts.append("%s%d막(%dW)" % [mark, a, int(acfg.get("max_waves", 10))])
	var chosen := RunState.current_node_type
	var lock_note := "이번 웨이브 경로 확정됨: %s" % String(GameCatalog.RUN_NODE_TYPES.get(chosen, {}).get("name", chosen)) if RunState.node_locked_this_wave else "이번 웨이브 분기 경로를 선택하세요 (1회 확정)"
	_act_lbl.text = "  →  ".join(progress_parts) + "\n" + lock_note

	for ch in _cards_row.get_children():
		ch.queue_free()

	var sz := _viewport_size()
	var is_portrait := sz.y > sz.x and sz.x < 900.0
	var modal_w := clampf(sz.x - 36.0, 320.0, 620.0) if is_portrait else 680.0
	_cards_row.columns = 1 if is_portrait else 3
	custom_minimum_size = Vector2(modal_w, 0.0)

	_title_lbl.add_theme_font_size_override("font_size", 17 if is_portrait else 18)
	_act_lbl.add_theme_font_size_override("font_size", 12)

	var opts: Array = RunState.next_wave_node_options
	if opts.is_empty():
		opts = RunState.generate_next_wave_nodes(RunState.wave)
	var first_btn: Button = null
	for nd_v in opts:
		var nd: Dictionary = nd_v
		var nid: String = String(nd.get("id", "normal"))
		var col: Color = nd.get("color", Color("#93c5fd"))
		var is_cur: bool = (String(chosen) == nid)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeKit.style_card_panel(
			card,
			Color("#fde047") if is_cur else col,
			UiThemeKit.BG_CARD_HOVER if is_cur else UiThemeKit.BG_CARD,
			3 if is_cur else 2,
			10,
			10.0,
			10.0,
			2
		)

		var btn := Button.new()
		btn.text = "선택됨 ✓" if (is_cur and RunState.node_locked_this_wave) else ("선택" if is_portrait else "이 경로로 진행")
		btn.disabled = RunState.node_locked_this_wave
		btn.custom_minimum_size = Vector2(92, 44) if is_portrait else Vector2(0, 36)
		UiThemeKit.style_button_dark(btn, 14 if is_portrait else 13, 10.0, 5.0)
		btn.pressed.connect(func():
			if RunState.select_next_wave_node(nid):
				visible = false
				node_picked.emit(nid)
		)

		if is_portrait:
			card.custom_minimum_size = Vector2(modal_w - 32.0, 86.0)
			var hbox := HBoxContainer.new()
			hbox.add_theme_constant_override("separation", 10)
			card.add_child(hbox)

			var left := VBoxContainer.new()
			left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			left.add_theme_constant_override("separation", 3)
			hbox.add_child(left)

			var top_line := Label.new()
			top_line.text = "[%s]  %s" % [String(nd.get("tag", "")), String(nd.get("name", nid))]
			top_line.add_theme_font_size_override("font_size", 15)
			top_line.add_theme_color_override("font_color", col)
			left.add_child(top_line)

			var desc := Label.new()
			desc.text = String(nd.get("desc", ""))
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc.add_theme_font_size_override("font_size", 12)
			desc.add_theme_color_override("font_color", Color("#e2e8f0"))
			left.add_child(desc)

			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hbox.add_child(btn)
		else:
			card.custom_minimum_size = Vector2(204, 174)
			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 6)
			card.add_child(cv)

			var badge := Label.new()
			badge.text = "[%s]" % String(nd.get("tag", ""))
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge.add_theme_font_size_override("font_size", 12)
			badge.add_theme_color_override("font_color", col)
			cv.add_child(badge)

			var title := Label.new()
			title.text = String(nd.get("name", nid))
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title.add_theme_font_size_override("font_size", 16)
			title.add_theme_color_override("font_color", Color("#f8fafc"))
			cv.add_child(title)

			var desc := Label.new()
			desc.text = String(nd.get("desc", ""))
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
			desc.add_theme_font_size_override("font_size", 12)
			desc.add_theme_color_override("font_color", Color("#cbd5e1"))
			cv.add_child(desc)

			cv.add_child(btn)

		_cards_row.add_child(card)
		if first_btn == null and not btn.disabled:
			first_btn = btn

	visible = true
	reset_size()
	call_deferred("_recenter")
	UiThemeKit.animate_modal_open(self)
	if first_btn != null:
		first_btn.grab_focus()
	else:
		_btn_close.grab_focus()


func _recenter() -> void:
	if not visible:
		return
	var sz := _viewport_size()
	var ms := get_combined_minimum_size()
	var w := minf(maxf(custom_minimum_size.x, ms.x), sz.x - 24.0)
	var h := minf(ms.y, sz.y - 80.0)
	size = Vector2(w, h)
	position = (sz - size) * 0.5
