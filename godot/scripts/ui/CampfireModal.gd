class_name CampfireModal
extends PanelContainer

## v8.0 Slice 3: Workshop Campfire 3-Pick Modal
## - Main: Repair (+1 HP / +1 maxHP + free Tier-1 3-pick craft) / Mythic Enchant (x1.75) / Hero Reborn (once per run)
## - Mythic subview: choose any owned non-mythic imprint across roster
## - Reborn subview: choose any hero -> pick A or B Reborn Awakening trait
## Responsive across landscape desktop and portrait mobile with explicit widths on all HFlow/autowrapped controls.

signal campfire_action_done(kind: String, result: Dictionary)

var _view_mode: String = "main" # "main" | "mythic" | "reborn"
var _selected_uid: int = -1
var _last_layout_vp: Vector2 = Vector2.ZERO
var _vp_size_override: Vector2 = Vector2.ZERO
var _is_portrait_mode: bool = false
var _source: String = "manual"

var _lbl_title: Label
var _lbl_sub: Label
var _selector_row: HFlowContainer
var _cards_row: BoxContainer
var _btn_back: Button
var _btn_close: Button
var _first_focus_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(640, 0)
	visible = false
	z_index = 48

	UiThemeKit.apply_modal_frame(self, 18.0, 16.0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	_lbl_title = Label.new()
	_lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_title.add_theme_font_size_override("font_size", 21)
	_lbl_title.add_theme_color_override("font_color", Color("#fb923c"))
	vbox.add_child(_lbl_title)

	_lbl_sub = Label.new()
	_lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_sub.add_theme_font_size_override("font_size", 13)
	_lbl_sub.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(_lbl_sub)

	_selector_row = HFlowContainer.new()
	_selector_row.add_theme_constant_override("h_separation", 6)
	_selector_row.add_theme_constant_override("v_separation", 6)
	vbox.add_child(_selector_row)

	_cards_row = BoxContainer.new()
	_cards_row.vertical = false
	_cards_row.add_theme_constant_override("separation", 10)
	vbox.add_child(_cards_row)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 12)
	vbox.add_child(footer)

	_btn_back = Button.new()
	_btn_back.text = "← 뒤로"
	_btn_back.custom_minimum_size = Vector2(110, 36)
	_btn_back.visible = false
	UiThemeKit.style_button_dark(_btn_back, 13, 12.0, 6.0)
	_btn_back.pressed.connect(func():
		_view_mode = "main"
		_rebuild_for_viewport(_current_vp_size())
		_focus_first()
	)
	footer.add_child(_btn_back)

	_btn_close = Button.new()
	_btn_close.text = "닫기"
	_btn_close.custom_minimum_size = Vector2(124, 36)
	UiThemeKit.style_button_dark(_btn_close, 13, 14.0, 6.0)
	_btn_close.pressed.connect(_on_close_pressed)
	footer.add_child(_btn_close)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()


func _on_close_pressed() -> void:
	RunState.dismiss_campfire()
	visible = false


func is_portrait_layout() -> bool:
	return _is_portrait_mode


func get_view_mode() -> String:
	return _view_mode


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


func _current_vp_size() -> Vector2:
	return _vp_size_override if _vp_size_override.x > 0.0 else _get_viewport_size()


func open_campfire(source: String = "manual") -> void:
	_vp_size_override = Vector2.ZERO
	_source = source
	_view_mode = "main"
	_selected_uid = _pick_default_hero_uid()
	_rebuild_for_viewport(_get_viewport_size())
	visible = true
	UiThemeKit.animate_modal_open(self)
	_focus_first()


func open_subview(mode: String) -> void:
	if mode in ["main", "mythic", "reborn"]:
		_view_mode = mode
	if _selected_uid < 0:
		_selected_uid = _pick_default_hero_uid()
	_rebuild_for_viewport(_current_vp_size())
	visible = true
	_focus_first()


func refresh_layout_for_size(vp_sz: Vector2) -> void:
	_vp_size_override = vp_sz
	if visible:
		_rebuild_for_viewport(vp_sz)


func _process(_delta: float) -> void:
	if not visible:
		return
	var sz := _current_vp_size()
	if absf(sz.x - _last_layout_vp.x) > 4.0 or absf(sz.y - _last_layout_vp.y) > 4.0:
		_rebuild_for_viewport(sz)


func _focus_first() -> void:
	if _first_focus_btn != null and is_instance_valid(_first_focus_btn) and not _first_focus_btn.disabled:
		_first_focus_btn.grab_focus()
	elif _btn_back != null and _btn_back.visible and is_instance_valid(_btn_back):
		_btn_back.grab_focus()
	elif _btn_close != null and is_instance_valid(_btn_close):
		_btn_close.grab_focus()


func _sorted_roster() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u in RunState.get_deployed_units():
		out.append(u)
	for u in RunState.get_bench_units():
		out.append(u)
	return out


func _pick_default_hero_uid() -> int:
	var ordered := _sorted_roster()
	if ordered.is_empty():
		return -1
	var best_uid := int(ordered[0]["uid"])
	var best_sc := -1
	for u in ordered:
		var deployed := (u.get("grid_pos", Vector2i(-1, -1)) as Vector2i).x >= 0
		var already_rb := String(u.get("reborn_trait", "")) != ""
		var sc := (1000 if deployed else 0) + (0 if already_rb else 200) + int(u.get("star", 1)) * 100 + int(u.get("xp", 0))
		if sc > best_sc:
			best_sc = sc
			best_uid = int(u["uid"])
	return best_uid


func _clear_container(c: Control) -> void:
	while c.get_child_count() > 0:
		var ch := c.get_child(0)
		c.remove_child(ch)
		ch.queue_free()


func _rebuild_for_viewport(vp_sz: Vector2) -> void:
	_last_layout_vp = vp_sz
	var is_p := vp_sz.y > vp_sz.x
	_is_portrait_mode = is_p
	var modal_w := clampf(vp_sz.x * 0.92, 320.0, 680.0) if is_p else clampf(vp_sz.x * 0.74, 660.0, 880.0)
	var inner_w := maxf(260.0, modal_w - 40.0)
	custom_minimum_size = Vector2(modal_w, 0.0)
	_lbl_sub.custom_minimum_size = Vector2(inner_w, 0.0)
	_selector_row.custom_minimum_size = Vector2(inner_w, 0.0)
	_lbl_title.add_theme_font_size_override("font_size", 18 if is_p else 21)
	_lbl_sub.add_theme_font_size_override("font_size", 12 if is_p else 13)
	_cards_row.vertical = is_p
	_cards_row.add_theme_constant_override("separation", 8 if is_p else 12)

	_clear_container(_selector_row)
	_clear_container(_cards_row)
	_first_focus_btn = null
	_btn_back.visible = (_view_mode != "main")

	if _view_mode == "main":
		_selector_row.visible = false
		_cards_row.visible = true
		var src_lbl := "WAVE %d 정기 모닥불" % RunState.wave if _source == "guaranteed_wave" else "공방 모닥불 휴식"
		_lbl_title.text = "◆ 공방 모닥불 (3택 1)"
		_lbl_sub.text = "%s · 부스 HP %d/%d · 세 가지 중 1가지만 선택할 수 있습니다." % [src_lbl, RunState.booth_hp, RunState.max_booth_hp]
		var card_w := inner_w if is_p else floorf((inner_w - 24.0) / 3.0)
		_cards_row.add_child(_build_repair_card(is_p, card_w))
		_cards_row.add_child(_build_mythic_main_card(is_p, card_w))
		_cards_row.add_child(_build_reborn_main_card(is_p, card_w))
	elif _view_mode == "mythic":
		_selector_row.visible = true
		_cards_row.visible = false
		_lbl_title.text = "✦ 초월 제련 — 각인 선택 (×1.75)"
		var entries: Array[Dictionary] = RunState.get_enchantable_imprint_entries()
		if entries.is_empty():
			_lbl_sub.text = "강화할 수 있는 각인이 없습니다. 수리+각인 조달로 돌아가세요."
		else:
			_lbl_sub.text = "보유 중인 각인 1개를 선택하면 효과가 ×1.75로 영구 증폭됩니다 (합성 시에도 계승!)."
			var max_items := mini(entries.size(), 18)
			for ei in range(max_items):
				var ent: Dictionary = entries[ei]
				var uid := int(ent["uid"])
				var iid := String(ent["imprint_id"])
				var is_leg := bool(ent["is_legendary"])
				var btn := Button.new()
				btn.text = "%s ★%d · %s%s" % [String(ent["unit_name"]), int(ent["star"]), "★ " if is_leg else "", String(ent["imprint_name"])]
				btn.custom_minimum_size = Vector2(0, 38)
				if is_leg:
					UiThemeKit.style_button_brass(btn, 12, 10.0, 6.0)
				else:
					UiThemeKit.style_button_dark(btn, 12, 10.0, 6.0)
				btn.pressed.connect(func():
					var res: Dictionary = RunState.apply_campfire_mythic_enchant(uid, iid)
					if bool(res.get("ok", false)):
						visible = false
						campfire_action_done.emit("mythic", res)
				)
				_selector_row.add_child(btn)
				if _first_focus_btn == null:
					_first_focus_btn = btn
	else:
		_selector_row.visible = true
		_cards_row.visible = true
		_lbl_title.text = "❖ 에이스 개조 (Hero Reborn · 런당 1회)"
		_lbl_sub.text = "각성시킬 영웅을 고른 뒤 전용 Reborn 특성 A / B 중 하나를 선택하세요."
		var ordered := _sorted_roster()
		var selected_unit: Dictionary = {}
		for u in ordered:
			var uid := int(u["uid"])
			var is_sel := (uid == _selected_uid)
			if is_sel:
				selected_unit = u
			var uname := String(GameCatalog.UNITS.get(String(u["unit_id"]), {}).get("name", "영웅"))
			var has_rb := String(u.get("reborn_trait", "")) != ""
			var hb := Button.new()
			hb.text = "%s ★%d%s" % [uname, int(u.get("star", 1)), " [완료]" if has_rb else ""]
			hb.disabled = has_rb
			hb.custom_minimum_size = Vector2(0, 34)
			if is_sel:
				UiThemeKit.style_button_brass(hb, 12, 10.0, 5.0)
			else:
				UiThemeKit.style_button_dark(hb, 12, 10.0, 5.0)
			hb.pressed.connect(func():
				_selected_uid = uid
				AudioManager.play_combat_sfx("ui_click")
				_rebuild_for_viewport(_current_vp_size())
				_focus_first()
			)
			_selector_row.add_child(hb)
		if selected_unit.is_empty() and not ordered.is_empty():
			selected_unit = ordered[0]
			_selected_uid = int(selected_unit["uid"])
		if not selected_unit.is_empty():
			var traits: Array[Dictionary] = GameCatalog.get_reborn_traits_for_hero(String(selected_unit["unit_id"]))
			var card_w2 := inner_w if is_p else floorf((inner_w - 12.0) / 2.0)
			var already_rb := String(selected_unit.get("reborn_trait", "")) != ""
			for tdef in traits:
				_cards_row.add_child(_build_reborn_trait_card(selected_unit, tdef, already_rb or RunState.reborn_used_this_run, is_p, card_w2))

	size = Vector2.ZERO
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _make_card_shell(accent: Color, card_w: float) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(card_w, 0.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeKit.style_card_panel(card, accent, UiThemeKit.BG_CARD, 2, 10, 12.0, 10.0, 2)
	return card


func _add_wrapped_label(parent: Control, text: String, width: float, font_size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(maxf(140.0, width), 0.0)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	parent.add_child(lbl)
	return lbl


func _build_repair_card(is_p: bool, card_w: float) -> PanelContainer:
	var card := _make_card_shell(Color("#34d399"), card_w)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var text_w := maxf(140.0, card_w - 28.0)
	var hp_line := "부스 HP %d→%d/%d" % [RunState.booth_hp, RunState.booth_hp + 1, RunState.max_booth_hp] if RunState.booth_hp < RunState.max_booth_hp else "최대 부스 HP %d→%d" % [RunState.max_booth_hp, RunState.max_booth_hp + 1]
	_add_wrapped_label(v, "[안정 · 수리]", text_w, 12, Color("#34d399"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_wrapped_label(v, "부스 수리 & 각인 조달", text_w, 15 if is_p else 16, Color("#f8fafc"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_wrapped_label(v, "%s + 무료 Tier 1 각인 3택 1 즉시 획득" % hp_line, text_w, 12, Color("#cbd5e1"))
	var btn := Button.new()
	btn.text = "수리 + 무료 각인"
	btn.custom_minimum_size = Vector2(0, 38)
	UiThemeKit.style_button_cta(btn, 13, 10.0, 6.0)
	btn.pressed.connect(func():
		var res: Dictionary = RunState.apply_campfire_repair()
		if bool(res.get("ok", false)):
			visible = false
			campfire_action_done.emit("repair", res)
	)
	v.add_child(btn)
	if _first_focus_btn == null:
		_first_focus_btn = btn
	return card


func _build_mythic_main_card(is_p: bool, card_w: float) -> PanelContainer:
	var entries: Array[Dictionary] = RunState.get_enchantable_imprint_entries()
	var can_use := not entries.is_empty()
	var card := _make_card_shell(Color("#fde047") if can_use else Color("#64748b"), card_w)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var text_w := maxf(140.0, card_w - 28.0)
	_add_wrapped_label(v, "[엔진 · 초월]", text_w, 12, Color("#fde047"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_wrapped_label(v, "초월 제련 (×1.75)", text_w, 15 if is_p else 16, Color("#f8fafc"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_wrapped_label(v, "보유 각인 1개를 Mythic(×1.75)으로 영구 강화 · 강화 가능 %d개" % entries.size(), text_w, 12, Color("#cbd5e1"))
	var btn := Button.new()
	btn.text = "각인 제련 선택" if can_use else "대상 각인 없음"
	btn.disabled = not can_use
	btn.custom_minimum_size = Vector2(0, 38)
	UiThemeKit.style_button_brass(btn, 13, 10.0, 6.0)
	btn.pressed.connect(func():
		_view_mode = "mythic"
		AudioManager.play_combat_sfx("ui_click")
		_rebuild_for_viewport(_current_vp_size())
		_focus_first()
	)
	v.add_child(btn)
	if _first_focus_btn == null and not btn.disabled:
		_first_focus_btn = btn
	return card


func _build_reborn_main_card(is_p: bool, card_w: float) -> PanelContainer:
	var can_use := (not RunState.reborn_used_this_run) and (not RunState.roster.is_empty())
	var card := _make_card_shell(Color("#c084fc") if can_use else Color("#64748b"), card_w)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var text_w := maxf(140.0, card_w - 28.0)
	_add_wrapped_label(v, "[런당 1회 · 각성]", text_w, 12, Color("#c084fc"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_wrapped_label(v, "에이스 Reborn", text_w, 15 if is_p else 16, Color("#f8fafc"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_wrapped_label(v, "영웅 1기를 전용 규칙 변형 특성 A/B 중 하나로 영구 각성" if not RunState.reborn_used_this_run else "이번 런의 Reborn 각성을 이미 사용했습니다.", text_w, 12, Color("#cbd5e1"))
	var btn := Button.new()
	btn.text = "Reborn 각성 선택" if can_use else ("사용 완료" if RunState.reborn_used_this_run else "영웅 없음")
	btn.disabled = not can_use
	btn.custom_minimum_size = Vector2(0, 38)
	UiThemeKit.style_button_dark(btn, 13, 10.0, 6.0)
	btn.pressed.connect(func():
		_view_mode = "reborn"
		AudioManager.play_combat_sfx("ui_click")
		_rebuild_for_viewport(_current_vp_size())
		_focus_first()
	)
	v.add_child(btn)
	if _first_focus_btn == null and not btn.disabled:
		_first_focus_btn = btn
	return card


func _build_reborn_trait_card(hero: Dictionary, tdef: Dictionary, disabled_all: bool, is_p: bool, card_w: float) -> PanelContainer:
	var col: Color = tdef.get("color", Color("#c084fc"))
	var tid := String(tdef.get("id", ""))
	var uid := int(hero.get("uid", -1))
	var card := _make_card_shell(col, card_w)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var text_w := maxf(140.0, card_w - 28.0)
	_add_wrapped_label(v, "[%s · %s]" % [String(tdef.get("slot", "A")), String(tdef.get("tag", ""))], text_w, 12, col, HORIZONTAL_ALIGNMENT_CENTER)
	_add_wrapped_label(v, "❖ " + String(tdef.get("name", tid)), text_w, 15 if is_p else 17, Color("#f8fafc"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_wrapped_label(v, String(tdef.get("desc", "")), text_w, 12, Color("#e2e8f0"))
	var btn := Button.new()
	btn.text = "이 각성으로 Reborn" if not disabled_all else "선택 불가"
	btn.disabled = disabled_all
	btn.custom_minimum_size = Vector2(0, 38)
	UiThemeKit.style_button_cta(btn, 13, 10.0, 6.0)
	btn.pressed.connect(func():
		var res: Dictionary = RunState.apply_campfire_reborn(uid, tid)
		if bool(res.get("ok", false)):
			visible = false
			campfire_action_done.emit("reborn", res)
	)
	v.add_child(btn)
	if _first_focus_btn == null and not btn.disabled:
		_first_focus_btn = btn
	return card
