class_name CodexModal
extends PanelContainer

## v8.0 Slice 6: Persistent Relic / Legendary Recipe / Hero Reborn Codex Modal.
## Responsive across landscape desktop and portrait mobile with explicit ScrollContainer & Label widths.

var _active_tab: String = "relics" # "relics" | "legendaries" | "reborns"
var _last_layout_vp: Vector2 = Vector2.ZERO
var _vp_size_override: Vector2 = Vector2.ZERO

var _lbl_title: Label
var _lbl_counts: Label
var _tab_row: HBoxContainer
var _btn_tab_relics: Button
var _btn_tab_leg: Button
var _btn_tab_reborn: Button
var _scroll: ScrollContainer
var _list_vb: VBoxContainer
var _btn_close: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	visible = false
	z_index = 95

	UiThemeKit.apply_modal_frame(self, 18.0, 16.0)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	add_child(vb)

	_lbl_title = Label.new()
	_lbl_title.text = "◆ 클로맨서 엔진 도감"
	_lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_title.add_theme_font_size_override("font_size", 20)
	_lbl_title.add_theme_color_override("font_color", Color("#fde68a"))
	vb.add_child(_lbl_title)

	_lbl_counts = Label.new()
	_lbl_counts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_counts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_counts.add_theme_font_size_override("font_size", 12)
	_lbl_counts.add_theme_color_override("font_color", Color("#cbd5e1"))
	vb.add_child(_lbl_counts)

	_tab_row = HBoxContainer.new()
	_tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tab_row.add_theme_constant_override("separation", 8)
	vb.add_child(_tab_row)

	_btn_tab_relics = _make_tab_btn("유물 (36)", "relics")
	_btn_tab_leg = _make_tab_btn("전설 레시피 (15)", "legendaries")
	_btn_tab_reborn = _make_tab_btn("Reborn (12)", "reborns")
	_tab_row.add_child(_btn_tab_relics)
	_tab_row.add_child(_btn_tab_leg)
	_tab_row.add_child(_btn_tab_reborn)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)

	_list_vb = VBoxContainer.new()
	_list_vb.add_theme_constant_override("separation", 6)
	_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list_vb)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(foot)

	_btn_close = Button.new()
	_btn_close.text = "닫기"
	_btn_close.custom_minimum_size = Vector2(128, 36)
	UiThemeKit.style_button_dark(_btn_close, 13, 14.0, 6.0)
	_btn_close.pressed.connect(func(): visible = false)
	foot.add_child(_btn_close)


func _make_tab_btn(label: String, tab_id: String) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(128, 34)
	b.pressed.connect(func():
		AudioManager.play_combat_sfx("ui_click")
		switch_tab(tab_id)
	)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		visible = false
		get_viewport().set_input_as_handled()


func get_active_tab() -> String:
	return _active_tab


func _get_viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	return Vector2(1280.0, 720.0)


func open_codex(tab: String = "relics") -> void:
	_vp_size_override = Vector2.ZERO
	if tab in ["relics", "legendaries", "reborns"]:
		_active_tab = tab
	_rebuild(_get_viewport_size())
	visible = true
	UiThemeKit.animate_modal_open(self)
	_focus_active_tab()


func switch_tab(tab: String) -> void:
	if tab in ["relics", "legendaries", "reborns"]:
		_active_tab = tab
	_rebuild(_vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size())
	_focus_active_tab()


func refresh_layout_for_size(vp_sz: Vector2) -> void:
	_vp_size_override = vp_sz
	if visible:
		_rebuild(vp_sz)


func _focus_active_tab() -> void:
	if _active_tab == "relics" and is_instance_valid(_btn_tab_relics):
		_btn_tab_relics.grab_focus()
	elif _active_tab == "legendaries" and is_instance_valid(_btn_tab_leg):
		_btn_tab_leg.grab_focus()
	elif _active_tab == "reborns" and is_instance_valid(_btn_tab_reborn):
		_btn_tab_reborn.grab_focus()
	elif is_instance_valid(_btn_close):
		_btn_close.grab_focus()


func _style_tabs() -> void:
	var pairs := [
		[_btn_tab_relics, "relics"],
		[_btn_tab_leg, "legendaries"],
		[_btn_tab_reborn, "reborns"],
	]
	for p in pairs:
		var b: Button = p[0]
		if String(p[1]) == _active_tab:
			UiThemeKit.style_button_brass(b, 12, 10.0, 5.0)
		else:
			UiThemeKit.style_button_dark(b, 12, 10.0, 5.0)


func _rebuild(vp_sz: Vector2) -> void:
	_last_layout_vp = vp_sz
	var is_p := vp_sz.y > vp_sz.x
	var modal_w := clampf(vp_sz.x * 0.92, 320.0, 740.0) if is_p else clampf(vp_sz.x * 0.72, 660.0, 860.0)
	var inner_w := maxf(260.0, modal_w - 40.0)
	var scroll_h := clampf(vp_sz.y * 0.50, 260.0, 640.0) if is_p else clampf(vp_sz.y * 0.56, 260.0, 400.0)
	custom_minimum_size = Vector2(modal_w, 0.0)
	_lbl_counts.custom_minimum_size = Vector2(inner_w, 0.0)
	_scroll.custom_minimum_size = Vector2(inner_w, scroll_h)
	_list_vb.custom_minimum_size = Vector2(inner_w - 14.0, 0.0)

	var counts: Dictionary = SaveManager.get_codex_counts()
	_lbl_counts.text = "유물 %d/%d  ·  전설 레시피 %d/%d  ·  Reborn %d/%d  ·  무한 최고 W%d" % [
		int(counts["relics"]), int(counts["relics_total"]),
		int(counts["legendaries"]), int(counts["legendaries_total"]),
		int(counts["reborns"]), int(counts["reborns_total"]),
		int(SaveManager.meta.get("best_endless_wave", 0)),
	]
	_style_tabs()

	while _list_vb.get_child_count() > 0:
		var ch := _list_vb.get_child(0)
		_list_vb.remove_child(ch)
		ch.queue_free()

	var text_w := maxf(180.0, inner_w - 44.0)
	if _active_tab == "relics":
		var disc_r: Array = SaveManager.meta.get("codex_relics", []) as Array
		for rid in GameCatalog.get_relic_ids():
			var def: Dictionary = GameCatalog.RELICS[rid]
			var found := disc_r.has(rid)
			var tag := "[발견] " if found else "[미발견] "
			var col: Color = def.get("color", Color("#fde047")) if found else Color("#94a3b8")
			var head := "%s[%s] %s" % [tag, String(def.get("category", "유물")), String(def.get("name", rid))]
			_add_entry_card(head, String(def.get("desc", "")), col, text_w)
	elif _active_tab == "legendaries":
		var disc_l: Array = SaveManager.meta.get("codex_legendaries", []) as Array
		for lid in GameCatalog.get_legendary_imprint_ids():
			var ldef: Dictionary = GameCatalog.LEGENDARY_IMPRINTS[lid]
			var found_l := disc_l.has(lid)
			var ing: Array = ldef.get("ingredients", [])
			var i1 := String(GameCatalog.IMPRINTS.get(String(ing[0]), {}).get("name", String(ing[0]))) if ing.size() >= 1 else ""
			var i2 := String(GameCatalog.IMPRINTS.get(String(ing[1]), {}).get("name", String(ing[1]))) if ing.size() >= 2 else ""
			var pen := String(ldef.get("penalty", ""))
			var pen_str := (" | 패널티: %s" % pen) if pen != "" else ""
			var head_l := "%s★ %s  (%s + %s)" % ["[합성됨] " if found_l else "", String(ldef.get("name", lid)), i1, i2]
			_add_entry_card(head_l, String(ldef.get("desc", "")) + pen_str, ldef.get("color", Color("#fde047")), text_w)
	else:
		var disc_rb: Array = SaveManager.meta.get("codex_reborns", []) as Array
		for rbid in GameCatalog.HERO_REBORN_TRAITS.keys():
			var rdef: Dictionary = GameCatalog.HERO_REBORN_TRAITS[rbid]
			var found_rb := disc_rb.has(String(rbid))
			var hname := String(GameCatalog.UNITS.get(String(rdef.get("hero_id", "")), {}).get("name", "영웅"))
			var head_rb := "%s%s [%s] ❖ %s" % ["[각성됨] " if found_rb else "", hname, String(rdef.get("slot", "A")), String(rdef.get("name", String(rbid)))]
			_add_entry_card(head_rb, String(rdef.get("desc", "")), rdef.get("color", Color("#c084fc")), text_w)

	size = Vector2.ZERO
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	call_deferred("_recenter")


func _recenter() -> void:
	if not is_inside_tree():
		return
	var min_s := get_combined_minimum_size()
	var vp_s := _vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size()
	size = Vector2(minf(min_s.x, vp_s.x - 24.0), minf(min_s.y, vp_s.y - 24.0))
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _add_entry_card(head: String, body: String, accent: Color, text_w: float) -> void:
	var card := PanelContainer.new()
	UiThemeKit.style_card_panel(card, accent, UiThemeKit.BG_CARD, 1, 8, 10.0, 8.0, 1)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)
	var hl := Label.new()
	hl.text = head
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hl.custom_minimum_size = Vector2(text_w, 0.0)
	hl.add_theme_font_size_override("font_size", 13)
	hl.add_theme_color_override("font_color", accent)
	v.add_child(hl)
	var bl := Label.new()
	bl.text = body
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.custom_minimum_size = Vector2(text_w, 0.0)
	bl.add_theme_font_size_override("font_size", 12)
	bl.add_theme_color_override("font_color", Color("#e2e8f0"))
	v.add_child(bl)
	_list_vb.add_child(card)
