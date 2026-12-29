class_name TitleHubOverlay
extends Control

## Live 3D Diorama Title Hub (v6.2).
## Floats cleanly over the orbiting L-corner workshop showcase with responsive desktop/portrait scaling.

signal play_requested(mode: String, asc_lv: int)
signal codex_requested()

var _selected_asc: int = 0
var _selected_act: int = 1
var _selected_challenge: String = ""
var _card: PanelContainer
var _root_v: VBoxContainer
var _lbl_ver: Label
var _logo_rect: TextureRect
var _title_fallback: Label
var _lbl_sub: Label
var _btn_continue: Button
var _btn_new: Button
var _btn_daily: Button
var _act_row: HBoxContainer
var _act_btns: Array[Button] = []
var _lbl_act_desc: Label
var _asc_row: HBoxContainer
var _asc_btns: Array[Button] = []
var _lbl_asc_desc: Label
var _chal_row: HBoxContainer
var _chal_btns: Array[Button] = []
var _lbl_chal_desc: Label
var _btn_codex: Button
var _lbl_record: Label
var _fade_tw: Tween = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()


func _make_btn_style(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	return UiThemeKit.flat_box(bg, border, bw, 10, 14.0, 8.0, 2)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.06, 0.04, 0.03, 0.44)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(486, 0)
	UiThemeKit.apply_ornate_frame(_card, 32.0, 28.0)
	center.add_child(_card)

	_root_v = VBoxContainer.new()
	_root_v.add_theme_constant_override("separation", 12)
	_card.add_child(_root_v)

	_lbl_ver = Label.new()
	_lbl_ver.text = "v8.0 · 엔진 빌딩 로그라이크 오토배틀러"
	_lbl_ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_ver.add_theme_font_size_override("font_size", 12)
	_lbl_ver.add_theme_color_override("font_color", Color("#facc15"))
	_root_v.add_child(_lbl_ver)

	var logo_tex := UiThemeKit.load_v2_tex("logo_clawmancer.png")
	if logo_tex != null:
		_logo_rect = TextureRect.new()
		_logo_rect.texture = logo_tex
		_logo_rect.custom_minimum_size = Vector2(390, 90)
		_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root_v.add_child(_logo_rect)
	else:
		_title_fallback = Label.new()
		_title_fallback.text = "CLAWMANCER"
		_title_fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title_fallback.add_theme_font_size_override("font_size", 40)
		_title_fallback.add_theme_color_override("font_color", Color("#fff2cc"))
		_title_fallback.add_theme_color_override("font_outline_color", Color("#3b1e08"))
		_title_fallback.add_theme_constant_override("outline_size", 8)
		_root_v.add_child(_title_fallback)

	_lbl_sub = Label.new()
	_lbl_sub.text = "토이메이커 크레인 × 코인 푸셔 × 오토배틀러"
	_lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sub.add_theme_font_size_override("font_size", 13)
	_lbl_sub.add_theme_color_override("font_color", Color("#e5cfb0"))
	_root_v.add_child(_lbl_sub)

	_btn_continue = Button.new()
	_btn_continue.text = "★ 이어하기"
	_btn_continue.custom_minimum_size = Vector2(0, 48)
	UiThemeKit.style_button_plated(_btn_continue, "btn_cta_gold.png", Color("#1a1006"), 17, 20.0, 10.0, 24.0, 12.0)
	_btn_continue.pressed.connect(func(): _emit_play("continue"))
	_root_v.add_child(_btn_continue)

	_btn_new = Button.new()
	_btn_new.text = "새 런 시작"
	_btn_new.custom_minimum_size = Vector2(0, 48)
	UiThemeKit.style_button_plated(_btn_new, "btn_cta_crimson.png", Color("#fff4dc"), 17, 20.0, 10.0, 24.0, 12.0)
	_btn_new.pressed.connect(func(): _emit_play("new"))
	_root_v.add_child(_btn_new)

	_btn_daily = Button.new()
	_btn_daily.text = "데일리 챌린지"
	_btn_daily.custom_minimum_size = Vector2(0, 44)
	UiThemeKit.style_button_plated(_btn_daily, "btn_cta_sapphire.png", Color("#eef9ff"), 15, 20.0, 9.0, 24.0, 12.0)
	_btn_daily.pressed.connect(func(): _emit_play("daily"))
	_root_v.add_child(_btn_daily)

	_act_row = HBoxContainer.new()
	_act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_act_row.add_theme_constant_override("separation", 6)
	_root_v.add_child(_act_row)
	_act_btns.clear()
	for aid in range(1, GameCatalog.MAX_ACTS + 1):
		var acfg: Dictionary = GameCatalog.get_act_config(aid)
		var act_b := Button.new()
		act_b.text = String(acfg.get("short", "%d막" % aid))
		act_b.custom_minimum_size = Vector2(92, 42)
		act_b.add_theme_font_size_override("font_size", 12)
		var cap_aid := aid
		act_b.pressed.connect(func():
			AudioManager.play_combat_sfx("ui_click")
			_selected_act = cap_aid
			SaveManager.set_selected_act(cap_aid)
			_refresh_act_ui()
		)
		_act_row.add_child(act_b)
		_act_btns.append(act_b)

	_lbl_act_desc = Label.new()
	_lbl_act_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_act_desc.add_theme_font_size_override("font_size", 12)
	_lbl_act_desc.add_theme_color_override("font_color", Color("#f8d794"))
	_root_v.add_child(_lbl_act_desc)

	_asc_row = HBoxContainer.new()
	_asc_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_asc_row.add_theme_constant_override("separation", 6)
	_root_v.add_child(_asc_row)
	_asc_btns.clear()
	for lv in range(GameCatalog.MAX_ASCENSION + 1):
		var ab := Button.new()
		ab.text = "A%d" % lv
		ab.custom_minimum_size = Vector2(54, 44)
		ab.add_theme_font_size_override("font_size", 13)
		var cap_lv := lv
		ab.pressed.connect(func():
			AudioManager.play_combat_sfx("ui_click")
			_selected_asc = cap_lv
			SaveManager.meta["selected_ascension"] = cap_lv
			_refresh_asc_ui()
		)
		_asc_row.add_child(ab)
		_asc_btns.append(ab)

	_lbl_asc_desc = Label.new()
	_lbl_asc_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_asc_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_asc_desc.add_theme_font_size_override("font_size", 12)
	_lbl_asc_desc.add_theme_color_override("font_color", Color("#fde68a"))
	_root_v.add_child(_lbl_asc_desc)

	_chal_row = HBoxContainer.new()
	_chal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_chal_row.add_theme_constant_override("separation", 5)
	_root_v.add_child(_chal_row)
	_chal_btns.clear()
	var chal_defs: Array = [["", "표준"]]
	for cid_s6 in GameCatalog.get_challenge_mode_ids():
		chal_defs.append([cid_s6, String(GameCatalog.CHALLENGE_MODES[cid_s6].get("short", cid_s6))])
	for cd_v in chal_defs:
		var cid_val := String(cd_v[0])
		var cb := Button.new()
		cb.text = String(cd_v[1])
		cb.custom_minimum_size = Vector2(76, 34)
		cb.add_theme_font_size_override("font_size", 11)
		cb.set_meta("challenge_id", cid_val)
		cb.pressed.connect(func():
			AudioManager.play_combat_sfx("ui_click")
			_selected_challenge = cid_val
			SaveManager.meta["selected_challenge"] = cid_val
			_refresh_challenge_ui()
		)
		_chal_row.add_child(cb)
		_chal_btns.append(cb)

	_lbl_chal_desc = Label.new()
	_lbl_chal_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_chal_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_chal_desc.add_theme_font_size_override("font_size", 11)
	_lbl_chal_desc.add_theme_color_override("font_color", Color("#93c5fd"))
	_root_v.add_child(_lbl_chal_desc)

	_btn_codex = Button.new()
	_btn_codex.text = "도감 (유물 36 · 레시피 15 · Reborn 12)"
	_btn_codex.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(_btn_codex, 12, 12.0, 5.0)
	_btn_codex.pressed.connect(func():
		AudioManager.play_combat_sfx("ui_click")
		codex_requested.emit()
	)
	_root_v.add_child(_btn_codex)

	_lbl_record = Label.new()
	_lbl_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_record.add_theme_font_size_override("font_size", 12)
	_lbl_record.add_theme_color_override("font_color", Color("#cbb79b"))
	_root_v.add_child(_lbl_record)


func _update_responsive_layout() -> void:
	var vp := get_viewport()
	if vp == null or _card == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var is_p := sz.y > sz.x
	var k := clampf(sz.x / 1280.0, 0.56, 1.0)
	if is_p:
		var card_w := minf(sz.x * 0.86, 1040.0 * k)
		_card.custom_minimum_size = Vector2(card_w, 0)
		UiThemeKit.apply_ornate_frame(_card, 48.0 * k, 42.0 * k)
		_root_v.add_theme_constant_override("separation", int(roundf(18.0 * k)))
		_lbl_ver.add_theme_font_size_override("font_size", int(roundf(22.0 * k)))
		if _logo_rect != null:
			_logo_rect.custom_minimum_size = Vector2(760.0 * k, 178.0 * k)
		if _title_fallback != null:
			_title_fallback.add_theme_font_size_override("font_size", int(roundf(64.0 * k)))
		_lbl_sub.add_theme_font_size_override("font_size", int(roundf(23.0 * k)))
		_btn_continue.custom_minimum_size = Vector2(0, 86.0 * k)
		_btn_continue.add_theme_font_size_override("font_size", int(roundf(32.0 * k)))
		_btn_new.custom_minimum_size = Vector2(0, 86.0 * k)
		_btn_new.add_theme_font_size_override("font_size", int(roundf(32.0 * k)))
		_btn_daily.custom_minimum_size = Vector2(0, 76.0 * k)
		_btn_daily.add_theme_font_size_override("font_size", int(roundf(28.0 * k)))
		_act_row.add_theme_constant_override("separation", int(roundf(12.0 * k)))
		for ab in _act_btns:
			ab.custom_minimum_size = Vector2(198.0 * k, 68.0 * k)
			ab.add_theme_font_size_override("font_size", int(roundf(22.0 * k)))
		_lbl_act_desc.add_theme_font_size_override("font_size", int(roundf(21.0 * k)))
		_asc_row.add_theme_constant_override("separation", int(roundf(12.0 * k)))
		for ab in _asc_btns:
			ab.custom_minimum_size = Vector2(118.0 * k, 68.0 * k)
			ab.add_theme_font_size_override("font_size", int(roundf(24.0 * k)))
		_lbl_asc_desc.add_theme_font_size_override("font_size", int(roundf(21.0 * k)))
		_lbl_record.add_theme_font_size_override("font_size", int(roundf(20.0 * k)))
	else:
		_card.custom_minimum_size = Vector2(486, 0)
		UiThemeKit.apply_ornate_frame(_card, 32.0, 28.0)
		_root_v.add_theme_constant_override("separation", 12)
		_lbl_ver.add_theme_font_size_override("font_size", 12)
		if _logo_rect != null:
			_logo_rect.custom_minimum_size = Vector2(390, 90)
		if _title_fallback != null:
			_title_fallback.add_theme_font_size_override("font_size", 40)
		_lbl_sub.add_theme_font_size_override("font_size", 13)
		_btn_continue.custom_minimum_size = Vector2(0, 48)
		_btn_continue.add_theme_font_size_override("font_size", 17)
		_btn_new.custom_minimum_size = Vector2(0, 48)
		_btn_new.add_theme_font_size_override("font_size", 17)
		_btn_daily.custom_minimum_size = Vector2(0, 44)
		_btn_daily.add_theme_font_size_override("font_size", 15)
		_act_row.add_theme_constant_override("separation", 6)
		for ab in _act_btns:
			ab.custom_minimum_size = Vector2(92, 42)
			ab.add_theme_font_size_override("font_size", 12)
		_lbl_act_desc.add_theme_font_size_override("font_size", 12)
		_asc_row.add_theme_constant_override("separation", 6)
		for ab in _asc_btns:
			ab.custom_minimum_size = Vector2(54, 44)
			ab.add_theme_font_size_override("font_size", 13)
		_lbl_asc_desc.add_theme_font_size_override("font_size", 12)
		_lbl_record.add_theme_font_size_override("font_size", 12)


func _refresh_act_ui() -> void:
	var max_a := clampi(int(SaveManager.meta.get("max_act_unlocked", 1)), 1, GameCatalog.MAX_ACTS)
	_selected_act = clampi(_selected_act, 1, max_a)
	for i in range(_act_btns.size()):
		var aid := i + 1
		var ab := _act_btns[i]
		var acfg: Dictionary = GameCatalog.get_act_config(aid)
		var locked := aid > max_a
		ab.disabled = locked
		ab.text = ("%d막 잠김" % aid) if locked else String(acfg.get("short", "%d막" % aid))
		var active := (aid == _selected_act)
		var bg := Color("#e6bc64") if active else (UiThemeKit.BG_BTN_DISABLED if locked else UiThemeKit.BG_BTN_DARK)
		var bd := Color("#fde68a") if active else (Color("#554438") if locked else Color("#a87b36"))
		ab.add_theme_stylebox_override("normal", _make_btn_style(bg, bd))
		ab.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.08), bd))
		ab.add_theme_stylebox_override("focus", _make_btn_style(bg.lightened(0.08), Color("#fde047"), 3))
		ab.add_theme_color_override("font_color", Color("#1e1206") if active else (Color("#8d7f70") if locked else Color("#f7ebd0")))
	if _lbl_act_desc != null:
		var sel_cfg: Dictionary = GameCatalog.get_act_config(_selected_act)
		_lbl_act_desc.text = "%s (%d웨이브 · 해금 %d/%d막)" % [
			String(sel_cfg.get("name", "1막")), int(sel_cfg.get("max_waves", 10)), max_a, GameCatalog.MAX_ACTS
		]


func _refresh_asc_ui() -> void:
	var max_u := clampi(int(SaveManager.meta.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
	_selected_asc = clampi(_selected_asc, 0, max_u)
	for i in range(_asc_btns.size()):
		var ab := _asc_btns[i]
		var locked := i > max_u
		ab.disabled = locked
		var active := (i == _selected_asc)
		var bg := Color("#e6bc64") if active else (UiThemeKit.BG_BTN_DISABLED if locked else UiThemeKit.BG_BTN_DARK)
		var bd := Color("#fef08a") if active else (Color("#554438") if locked else Color("#a87b36"))
		ab.add_theme_stylebox_override("normal", _make_btn_style(bg, bd))
		ab.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.08), bd))
		ab.add_theme_stylebox_override("focus", _make_btn_style(bg.lightened(0.08), Color("#fde047"), 3))
		ab.add_theme_color_override("font_color", Color("#1e1206") if active else (Color("#8d7f70") if locked else Color("#f7ebd0")))
	if _lbl_asc_desc != null:
		_lbl_asc_desc.text = RunState.get_ascension_desc(_selected_asc)


func _refresh_challenge_ui() -> void:
	for cb in _chal_btns:
		var cid_val := String(cb.get_meta("challenge_id", ""))
		var active := (cid_val == _selected_challenge)
		var bg := Color("#60a5fa") if active else UiThemeKit.BG_BTN_DARK
		var bd := Color("#bae6fd") if active else Color("#a87b36")
		cb.add_theme_stylebox_override("normal", _make_btn_style(bg, bd))
		cb.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.08), bd))
		cb.add_theme_stylebox_override("focus", _make_btn_style(bg.lightened(0.08), Color("#fde047"), 3))
		cb.add_theme_color_override("font_color", Color("#0f172a") if active else Color("#f7ebd0"))
	if _lbl_chal_desc != null:
		if _selected_challenge == "":
			_lbl_chal_desc.text = "도전 모드: 표준 규칙"
		else:
			var cdef: Dictionary = GameCatalog.CHALLENGE_MODES.get(_selected_challenge, {})
			_lbl_chal_desc.text = "[%s] %s" % [String(cdef.get("name", _selected_challenge)), String(cdef.get("desc", ""))]


func open_hub() -> void:
	if _fade_tw != null and _fade_tw.is_valid():
		_fade_tw.kill()
	modulate.a = 1.0
	visible = true
	_update_responsive_layout()
	var max_u := clampi(int(SaveManager.meta.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
	_selected_asc = clampi(int(SaveManager.meta.get("selected_ascension", 0)), 0, max_u)
	var max_a := clampi(int(SaveManager.meta.get("max_act_unlocked", 1)), 1, GameCatalog.MAX_ACTS)
	_selected_act = clampi(int(SaveManager.meta.get("selected_act", 1)), 1, max_a)
	_selected_challenge = String(SaveManager.meta.get("selected_challenge", ""))
	if _selected_challenge != "" and not GameCatalog.CHALLENGE_MODES.has(_selected_challenge):
		_selected_challenge = ""
	_btn_continue.visible = SaveManager.has_run_snapshot()
	var wins := int(SaveManager.meta.get("total_clears", 0))
	var best_w := int(SaveManager.meta.get("best_wave", 1))
	var best_end := int(SaveManager.meta.get("best_endless_wave", 0))
	_lbl_record.text = "클리어 %d회 · 최고 W%d · 무한 W%d · %d막 · A%d" % [wins, best_w, best_end, max_a, max_u]
	_refresh_act_ui()
	_refresh_asc_ui()
	_refresh_challenge_ui()
	var target_btn: Button = _btn_continue if _btn_continue.visible else _btn_new
	target_btn.grab_focus.call_deferred()


func close_hub() -> void:
	if not visible:
		return
	if _fade_tw != null and _fade_tw.is_valid():
		_fade_tw.kill()
	_fade_tw = create_tween()
	_fade_tw.set_ignore_time_scale(true)
	_fade_tw.tween_property(self, "modulate:a", 0.0, 0.20)
	_fade_tw.tween_callback(func():
		visible = false
		modulate.a = 1.0
	)


func _emit_play(mode: String) -> void:
	AudioManager.play_combat_sfx("ui_click")
	SaveManager.set_selected_act(_selected_act)
	RunState.queue_next_challenge(_selected_challenge if mode == "new" else "")
	play_requested.emit(mode, _selected_asc)
