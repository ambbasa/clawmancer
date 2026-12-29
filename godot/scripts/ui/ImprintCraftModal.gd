class_name ImprintCraftModal
extends PanelContainer

## v8.0 Slice 2: Imprint Craft Workshop (3-Pick + Target Hero + 2->1 Legendary Synthesis)
## & Consolidated Promote/Emblem Shop (Amp 18G / Emblem 26G / Master Crown 60G).
## Responsive across landscape desktop and portrait mobile via container layout.

signal imprint_crafted(result: Dictionary)
signal promote_action_done(result: Dictionary)

var _mode: String = "imprint" # "imprint" | "promote"
var _choices: Array[String] = []
var _cost: int = GameCatalog.FORGE_IMPRINT_COST
var _selected_uid: int = -1
var _selected_trait: String = "fire"
var _last_layout_vp: Vector2 = Vector2.ZERO
var _vp_size_override: Vector2 = Vector2.ZERO
var _is_portrait_mode: bool = false

var _lbl_title: Label
var _lbl_sub: Label
var _hero_row: HFlowContainer
var _cards_row: BoxContainer
var _btn_close: Button
var _first_focus_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(620, 0)
	visible = false
	z_index = 46

	UiThemeKit.apply_modal_frame(self, 18.0, 16.0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	_lbl_title = Label.new()
	_lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_title.add_theme_font_size_override("font_size", 21)
	_lbl_title.add_theme_color_override("font_color", Color("#fde68a"))
	vbox.add_child(_lbl_title)

	_lbl_sub = Label.new()
	_lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_sub.add_theme_font_size_override("font_size", 13)
	_lbl_sub.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(_lbl_sub)

	_hero_row = HFlowContainer.new()
	_hero_row.add_theme_constant_override("h_separation", 6)
	_hero_row.add_theme_constant_override("v_separation", 6)
	vbox.add_child(_hero_row)

	_cards_row = BoxContainer.new()
	_cards_row.vertical = false
	_cards_row.add_theme_constant_override("separation", 10)
	vbox.add_child(_cards_row)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(footer)

	_btn_close = Button.new()
	_btn_close.text = "닫기"
	_btn_close.custom_minimum_size = Vector2(128, 36)
	UiThemeKit.style_button_dark(_btn_close, 13, 14.0, 6.0)
	_btn_close.pressed.connect(_on_close_pressed)
	footer.add_child(_btn_close)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()


func _on_close_pressed() -> void:
	if _mode == "imprint":
		RunState.cancel_imprint_craft_offer()
	visible = false


func is_portrait_layout() -> bool:
	return _is_portrait_mode


func get_selected_uid() -> int:
	return _selected_uid


func get_mode() -> String:
	return _mode


func _get_viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	var ws := DisplayServer.window_get_size()
	if ws.x > 0 and ws.y > 0:
		return Vector2(float(ws.x), float(ws.y))
	return Vector2(1280.0, 720.0)


func open_imprint_craft(choices: Array, cost: int = GameCatalog.FORGE_IMPRINT_COST) -> void:
	_vp_size_override = Vector2.ZERO
	_mode = "imprint"
	_cost = cost
	_choices.clear()
	for c in choices:
		var cid := String(c)
		if GameCatalog.IMPRINTS.has(cid):
			_choices.append(cid)
	if _choices.is_empty() or RunState.roster.is_empty():
		visible = false
		return
	_selected_uid = _pick_default_hero_uid(true)
	_rebuild_for_viewport(_get_viewport_size())
	visible = true
	UiThemeKit.animate_modal_open(self)
	_focus_first()


func open_promote_shop() -> void:
	_vp_size_override = Vector2.ZERO
	_mode = "promote"
	_choices.clear()
	if RunState.roster.is_empty():
		visible = false
		return
	_selected_uid = _pick_default_hero_uid(false)
	_selected_trait = _pick_recommended_trait()
	_rebuild_for_viewport(_get_viewport_size())
	visible = true
	UiThemeKit.animate_modal_open(self)
	_focus_first()


func refresh_layout_for_size(vp_sz: Vector2) -> void:
	_vp_size_override = vp_sz
	if visible or not _choices.is_empty() or _mode == "promote":
		_rebuild_for_viewport(vp_sz)


func _process(_delta: float) -> void:
	if not visible:
		return
	var sz := _vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size()
	if absf(sz.x - _last_layout_vp.x) > 4.0 or absf(sz.y - _last_layout_vp.y) > 4.0:
		_rebuild_for_viewport(sz)


func _focus_first() -> void:
	if _first_focus_btn != null and is_instance_valid(_first_focus_btn) and not _first_focus_btn.disabled:
		_first_focus_btn.grab_focus()
	elif _btn_close != null and is_instance_valid(_btn_close):
		_btn_close.grab_focus()


func _sorted_roster() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u in RunState.get_deployed_units():
		out.append(u)
	for u in RunState.get_bench_units():
		out.append(u)
	return out


func _hero_has_synth(u: Dictionary) -> bool:
	var owned: Array = u.get("imprints", [])
	for cid in _choices:
		if not GameCatalog.find_craftable_legendaries_for_unit(owned, cid).is_empty():
			return true
	return false


func _pick_default_hero_uid(prefer_synth: bool) -> int:
	var ordered := _sorted_roster()
	if ordered.is_empty():
		return -1
	if prefer_synth:
		for u in ordered:
			if _hero_has_synth(u):
				return int(u["uid"])
	var best_uid := int(ordered[0]["uid"])
	var best_sc := -1
	for u in ordered:
		var deployed := (u.get("grid_pos", Vector2i(-1, -1)) as Vector2i).x >= 0
		var sc := (1000 if deployed else 0) + int(u.get("star", 1)) * 100 + int(u.get("xp", 0))
		if sc > best_sc:
			best_sc = sc
			best_uid = int(u["uid"])
	return best_uid


func _pick_recommended_trait() -> String:
	var syn: Dictionary = RunState.compute_active_synergies()
	var best_sc := -1
	var best_t := "fire"
	for tk in ["clockwork", "jackpot", "fire", "volt", "iron", "frost"]:
		var v := int(syn.get(tk, 0))
		var sc := 100 if (tk in ["clockwork", "jackpot"] and v == 1) else (90 if v == 3 else (60 if v == 1 else v * 10))
		if sc > best_sc:
			best_sc = sc
			best_t = tk
	return best_t


func _clear_container(c: Control) -> void:
	while c.get_child_count() > 0:
		var ch := c.get_child(0)
		c.remove_child(ch)
		ch.queue_free()


func _short_imprint_list(owned: Array) -> String:
	if owned.is_empty():
		return "없음"
	var parts: PackedStringArray = []
	for iv in owned:
		var iid := String(iv)
		var def := GameCatalog.get_imprint_def(iid)
		var nm := String(def.get("name", iid))
		parts.append(("★" + nm) if GameCatalog.is_legendary_imprint(iid) else nm)
	return ", ".join(parts)


func _rebuild_for_viewport(vp_sz: Vector2) -> void:
	_last_layout_vp = vp_sz
	var is_p := vp_sz.y > vp_sz.x
	_is_portrait_mode = is_p
	_cards_row.vertical = is_p
	var modal_w := clampf(vp_sz.x * 0.92, 320.0, 680.0) if is_p else clampf(vp_sz.x * 0.72, 660.0, 860.0)
	var inner_w := maxf(260.0, modal_w - 40.0)
	var card_w := inner_w if is_p else floorf((inner_w - 24.0) / 3.0)
	custom_minimum_size = Vector2(modal_w, 0.0)
	_lbl_sub.custom_minimum_size = Vector2(inner_w, 0.0)
	_hero_row.custom_minimum_size = Vector2(inner_w, 0.0)
	var title_fs := 18 if is_p else 21
	var sub_fs := 12 if is_p else 13
	_lbl_title.add_theme_font_size_override("font_size", title_fs)
	_lbl_sub.add_theme_font_size_override("font_size", sub_fs)
	_cards_row.add_theme_constant_override("separation", 8 if is_p else 12)

	if _mode == "imprint":
		_lbl_title.text = "★ 각인 공방 (3택 1 · 전설 합성)"
		if _cost == 0:
			_lbl_sub.text = "★ 무료 각인 체험! 영웅을 선택하고 3종 중 1종을 바로 장착하세요. (조합 시 2→1 전설 합성!)"
		else:
			_lbl_sub.text = "보유 골드 %dG · 영웅을 고르고 각인을 장착하세요. 조합 시 2→1 전설 압축! (슬롯 3/3에서도 합성 가능)" % RunState.gold
	else:
		_lbl_title.text = "★ 승급 · 엠블럼 공방"
		_lbl_sub.text = "보유 골드 %dG · 대상 영웅을 선택한 뒤 강화/엠블럼/크라운을 적용하세요." % RunState.gold

	_clear_container(_hero_row)
	_clear_container(_cards_row)
	_first_focus_btn = null

	var ordered := _sorted_roster()
	var selected_unit: Dictionary = {}
	for u in ordered:
		var uid := int(u["uid"])
		var is_sel := (uid == _selected_uid)
		if is_sel:
			selected_unit = u
		var uname := String(GameCatalog.UNITS.get(String(u["unit_id"]), {}).get("name", "영웅"))
		var owned: Array = u.get("imprints", [])
		var has_synth := (_mode == "imprint") and _hero_has_synth(u)
		var b := Button.new()
		var badge := " ★합성!" if has_synth else ""
		b.text = "%s ★%d (%d/3)%s" % [uname, int(u.get("star", 1)), owned.size(), badge]
		b.tooltip_text = "보유 각인: %s" % _short_imprint_list(owned)
		b.custom_minimum_size = Vector2(0, 32)
		if is_sel:
			UiThemeKit.style_button_brass(b, 12, 10.0, 5.0)
		else:
			UiThemeKit.style_button_dark(b, 12, 10.0, 5.0)
			if has_synth:
				b.add_theme_color_override("font_color", Color("#fde047"))
		b.pressed.connect(func():
			_selected_uid = uid
			AudioManager.play_combat_sfx("ui_click")
			_rebuild_for_viewport(_vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size())
		)
		_hero_row.add_child(b)

	if selected_unit.is_empty() and not ordered.is_empty():
		selected_unit = ordered[0]
		_selected_uid = int(selected_unit["uid"])

	if _mode == "imprint":
		for cid in _choices:
			_cards_row.add_child(_build_imprint_card(cid, selected_unit, is_p, card_w))
	else:
		_cards_row.add_child(_build_promote_amp_card(selected_unit, is_p, card_w))
		_cards_row.add_child(_build_promote_emblem_card(is_p, card_w))
		_cards_row.add_child(_build_promote_crown_card(selected_unit, is_p, card_w))

	size = Vector2.ZERO
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _build_imprint_card(imp_id: String, hero: Dictionary, is_p: bool, card_w: float) -> PanelContainer:
	var def: Dictionary = GameCatalog.IMPRINTS.get(imp_id, {})
	var owned: Array = hero.get("imprints", [])
	var synth_list: Array[Dictionary] = GameCatalog.find_craftable_legendaries_for_unit(owned, imp_id)
	var can_synth := not synth_list.is_empty()
	var already_has := owned.has(imp_id)
	var slots_full := owned.size() >= RunState.MAX_IMPRINTS_PER_UNIT
	var affordable := RunState.can_afford(_cost)

	var accent := Color("#c084fc")
	if can_synth:
		accent = (synth_list[0]["def"] as Dictionary).get("color", Color("#fde047"))

	var text_w := maxf(150.0, card_w - 28.0)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(card_w, 0.0 if is_p else 200.0)
	UiThemeKit.style_card_panel(card, accent, UiThemeKit.BG_CARD, 2 if can_synth else 1, 14, 12.0, 10.0, 5)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)

	var tag := Label.new()
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.custom_minimum_size = Vector2(text_w, 0.0)
	tag.add_theme_font_size_override("font_size", 12)
	if can_synth:
		var partner_name := String(GameCatalog.IMPRINTS.get(String(synth_list[0]["partner_id"]), {}).get("name", ""))
		tag.text = "★ 전설 합성! (%s + %s)" % [partner_name, String(def.get("name", imp_id))]
		tag.add_theme_color_override("font_color", Color("#fde047"))
	else:
		tag.text = "[Tier 1 각인]"
		tag.add_theme_color_override("font_color", Color("#d8b4fe"))
	vb.add_child(tag)

	var nm := Label.new()
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_font_size_override("font_size", 16)
	nm.add_theme_color_override("font_color", Color("#fff7ed"))
	if can_synth:
		var ldef: Dictionary = synth_list[0]["def"]
		nm.text = "★ " + String(ldef.get("name", ""))
	else:
		nm.text = String(def.get("name", imp_id))
	vb.add_child(nm)

	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(text_w, 0.0)
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color("#e2e8f0"))
	if can_synth:
		var ldef2: Dictionary = synth_list[0]["def"]
		var pen := String(ldef2.get("penalty", ""))
		var pen_line := ("\n[조건] " + pen) if pen != "" else ""
		desc.text = String(ldef2.get("desc", "")) + pen_line
	else:
		var recipe_names: PackedStringArray = []
		for lid in GameCatalog.get_recipes_using_imprint(imp_id):
			var rd: Dictionary = GameCatalog.LEGENDARY_IMPRINTS.get(lid, {})
			if recipe_names.size() < 2:
				recipe_names.append(String(rd.get("name", lid)))
		var hint := ("\n조합: " + ", ".join(recipe_names)) if not recipe_names.is_empty() else ""
		desc.text = String(def.get("desc", "")) + hint
	vb.add_child(desc)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 36)
	var partner_id := String(synth_list[0]["partner_id"]) if can_synth else ""
	if can_synth:
		btn.text = "★ 무료 전설 합성!" if _cost == 0 else ("★ 전설 합성 (%dG)" % _cost)
		btn.disabled = not affordable
		UiThemeKit.style_button_brass(btn, 13, 10.0, 6.0)
	elif already_has:
		btn.text = "보유 중"
		btn.disabled = true
		UiThemeKit.style_button_dark(btn, 12, 10.0, 6.0)
	elif slots_full:
		btn.text = "슬롯 가득 (3/3)"
		btn.disabled = true
		UiThemeKit.style_button_dark(btn, 12, 10.0, 6.0)
	else:
		btn.text = "★ 무료 장착!" if _cost == 0 else ("장착 (%dG)" % _cost)
		btn.disabled = not affordable
		if _cost == 0:
			UiThemeKit.style_button_brass(btn, 13, 10.0, 6.0)
		else:
			UiThemeKit.style_button_dark(btn, 13, 10.0, 6.0)
	if _first_focus_btn == null and not btn.disabled:
		_first_focus_btn = btn
	btn.pressed.connect(func():
		var res := RunState.craft_imprint_onto_unit(_selected_uid, imp_id, partner_id, _cost)
		if bool(res.get("ok", false)):
			AudioManager.play_combat_sfx("anvil_strike")
			imprint_crafted.emit(res)
			visible = false
	)
	vb.add_child(btn)
	return card


func _build_promote_amp_card(hero: Dictionary, is_p: bool, card_w: float) -> PanelContainer:
	var cost := GameCatalog.FORGE_AMP_COST
	var text_w := maxf(150.0, card_w - 28.0)
	var uname := String(GameCatalog.UNITS.get(String(hero.get("unit_id", "")), {}).get("name", "영웅"))
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(card_w, 0.0 if is_p else 184.0)
	UiThemeKit.style_card_panel(card, Color("#4ade80"), UiThemeKit.BG_CARD, 1, 14, 12.0, 10.0, 5)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)
	var t := Label.new()
	t.text = "특훈 앰플"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", Color("#86efac"))
	vb.add_child(t)
	var d := Label.new()
	d.text = "%s XP+2 · ATK+4 · HP+20 (★2/★3 승급 가속)" % uname
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(text_w, 0.0)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_theme_font_size_override("font_size", 12)
	d.add_theme_color_override("font_color", Color("#e2e8f0"))
	vb.add_child(d)
	var btn := Button.new()
	btn.text = "특훈 (%dG)" % cost
	btn.custom_minimum_size = Vector2(0, 36)
	btn.disabled = RunState.gold < cost or hero.is_empty()
	UiThemeKit.style_button_dark(btn, 13, 10.0, 6.0)
	if _first_focus_btn == null and not btn.disabled:
		_first_focus_btn = btn
	btn.pressed.connect(func():
		var res := RunState.buy_forge_amp(_selected_uid)
		if bool(res.get("ok", false)):
			AudioManager.play_combat_sfx("anvil_strike")
			promote_action_done.emit(res)
			_rebuild_for_viewport(_vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size())
	)
	vb.add_child(btn)
	return card


func _build_promote_emblem_card(is_p: bool, card_w: float) -> PanelContainer:
	var cost := GameCatalog.FORGE_EMBLEM_COST
	var text_w := maxf(150.0, card_w - 28.0)
	var used := RunState.forge_emblems.size() >= 1
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(card_w, 0.0 if is_p else 184.0)
	UiThemeKit.style_card_panel(card, Color("#fde047"), UiThemeKit.BG_CARD, 1, 14, 12.0, 10.0, 5)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)
	var t := Label.new()
	t.text = "시너지 엠블럼 (1회)"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", Color("#fde047"))
	vb.add_child(t)
	var trait_row := HFlowContainer.new()
	trait_row.custom_minimum_size = Vector2(text_w, 0.0)
	trait_row.add_theme_constant_override("h_separation", 4)
	trait_row.add_theme_constant_override("v_separation", 4)
	trait_row.alignment = FlowContainer.ALIGNMENT_CENTER
	vb.add_child(trait_row)
	for tk in ["iron", "fire", "frost", "volt", "clockwork", "jackpot"]:
		var sdef: Dictionary = GameCatalog.SYNERGIES.get(tk, {})
		var tb := Button.new()
		tb.text = String(sdef.get("name", tk)).substr(0, 2)
		tb.custom_minimum_size = Vector2(44, 28)
		tb.disabled = used
		if tk == _selected_trait:
			UiThemeKit.style_button_brass(tb, 12, 4.0, 3.0)
		else:
			UiThemeKit.style_button_dark(tb, 12, 4.0, 3.0)
		tb.pressed.connect(func():
			_selected_trait = tk
			_rebuild_for_viewport(_vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size())
		)
		trait_row.add_child(tb)
	var btn := Button.new()
	btn.text = "엠블럼 완료" if used else ("엠블럼 (%dG)" % cost)
	btn.custom_minimum_size = Vector2(0, 36)
	btn.disabled = used or RunState.gold < cost
	UiThemeKit.style_button_brass(btn, 13, 10.0, 6.0)
	if _first_focus_btn == null and not btn.disabled:
		_first_focus_btn = btn
	btn.pressed.connect(func():
		var res := RunState.buy_forge_emblem(_selected_trait)
		if bool(res.get("ok", false)):
			AudioManager.play_combat_sfx("anvil_strike")
			promote_action_done.emit(res)
			_rebuild_for_viewport(_vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size())
	)
	vb.add_child(btn)
	return card


func _build_promote_crown_card(hero: Dictionary, is_p: bool, card_w: float) -> PanelContainer:
	var cost := RunState.ANVIL_CROWN_COST
	var text_w := maxf(150.0, card_w - 28.0)
	var used := RunState.anvil_crown_used
	var uname := String(GameCatalog.UNITS.get(String(hero.get("unit_id", "")), {}).get("name", "영웅"))
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(card_w, 0.0 if is_p else 184.0)
	UiThemeKit.style_card_panel(card, Color("#f59e0b"), UiThemeKit.BG_CARD, 1, 14, 12.0, 10.0, 5)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)
	var t := Label.new()
	t.text = "마스터 크라운 (1회)"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", Color("#fbbf24"))
	vb.add_child(t)
	var d := Label.new()
	d.text = "%s 즉시 +1★ 승급 (3★은 ATK+12 · HP+65 초월)" % uname
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(text_w, 0.0)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_theme_font_size_override("font_size", 12)
	d.add_theme_color_override("font_color", Color("#e2e8f0"))
	vb.add_child(d)
	var btn := Button.new()
	btn.text = "크라운 완료" if used else ("크라운 (%dG)" % cost)
	btn.custom_minimum_size = Vector2(0, 36)
	btn.disabled = used or RunState.gold < cost or hero.is_empty()
	UiThemeKit.style_button_brass(btn, 13, 10.0, 6.0)
	if _first_focus_btn == null and not btn.disabled:
		_first_focus_btn = btn
	btn.pressed.connect(func():
		var res := RunState.buy_anvil_crown(_selected_uid)
		if bool(res.get("ok", false)):
			AudioManager.play_combat_sfx("anvil_strike")
			promote_action_done.emit(res)
			_rebuild_for_viewport(_vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size())
	)
	vb.add_child(btn)
	return card
