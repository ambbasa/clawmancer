class_name TitleHubOverlay
extends Control

## Live 3D Diorama Title Hub (v5.0).
## Floats cleanly over the orbiting L-corner workshop showcase with Continue / New Run / Daily / Ascension pills.

signal play_requested(mode: String, asc_lv: int)

var _selected_asc: int = 0
var _selected_act: int = 1
var _btn_continue: Button
var _btn_new: Button
var _btn_daily: Button
var _act_btns: Array[Button] = []
var _lbl_act_desc: Label
var _asc_btns: Array[Button] = []
var _lbl_asc_desc: Label
var _lbl_record: Label
var _fade_tw: Tween = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _make_card_style(bg: Color, border: Color, bw: int = 2, rad: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	return sb


func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.05, 0.03, 0.28)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(440, 0)
	card.add_theme_stylebox_override("panel", _make_card_style(Color(0.11, 0.07, 0.05, 0.90), Color("#d9a94e"), 3, 18))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var ver := Label.new()
	ver.text = "v5.4 · 4-ACT STAGE & +10/+20강"
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.add_theme_font_size_override("font_size", 11)
	ver.add_theme_color_override("font_color", Color("#facc15"))
	v.add_child(ver)

	var title := Label.new()
	title.text = "CLAWMANCER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color("#fff2cc"))
	title.add_theme_color_override("font_outline_color", Color("#3b1e08"))
	title.add_theme_constant_override("outline_size", 8)
	v.add_child(title)

	var sub := Label.new()
	sub.text = "토이메이커 크레인 × 코인 푸셔 × 오토배틀러"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color("#e5cfb0"))
	v.add_child(sub)

	_btn_continue = Button.new()
	_btn_continue.text = "★ 이어하기"
	_btn_continue.custom_minimum_size = Vector2(0, 48)
	_btn_continue.add_theme_font_size_override("font_size", 17)
	_btn_continue.add_theme_stylebox_override("normal", _make_btn_style(Color("#c88a22"), Color("#fde68a")))
	_btn_continue.add_theme_stylebox_override("hover", _make_btn_style(Color("#dfa030"), Color("#fef08a")))
	_btn_continue.add_theme_stylebox_override("pressed", _make_btn_style(Color("#a87018"), Color("#f59e0b")))
	_btn_continue.add_theme_color_override("font_color", Color("#1e1206"))
	_btn_continue.pressed.connect(func(): _emit_play("continue"))
	v.add_child(_btn_continue)

	_btn_new = Button.new()
	_btn_new.text = "새 런 시작"
	_btn_new.custom_minimum_size = Vector2(0, 48)
	_btn_new.add_theme_font_size_override("font_size", 17)
	_btn_new.add_theme_stylebox_override("normal", _make_btn_style(Color("#9e2b25"), Color("#f2b866")))
	_btn_new.add_theme_stylebox_override("hover", _make_btn_style(Color("#b83730"), Color("#ffd87a")))
	_btn_new.add_theme_stylebox_override("pressed", _make_btn_style(Color("#7f201b"), Color("#d99a3e")))
	_btn_new.add_theme_color_override("font_color", Color("#fff4dc"))
	_btn_new.pressed.connect(func(): _emit_play("new"))
	v.add_child(_btn_new)

	_btn_daily = Button.new()
	_btn_daily.text = "데일리 챌린지"
	_btn_daily.custom_minimum_size = Vector2(0, 44)
	_btn_daily.add_theme_font_size_override("font_size", 14)
	_btn_daily.add_theme_stylebox_override("normal", _make_btn_style(Color("#1f4d61"), Color("#67c8e0")))
	_btn_daily.add_theme_stylebox_override("hover", _make_btn_style(Color("#29637c"), Color("#99e3f5")))
	_btn_daily.add_theme_color_override("font_color", Color("#e6f7fc"))
	_btn_daily.pressed.connect(func(): _emit_play("daily"))
	v.add_child(_btn_daily)

	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_row.add_theme_constant_override("separation", 6)
	v.add_child(act_row)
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
		act_row.add_child(act_b)
		_act_btns.append(act_b)

	_lbl_act_desc = Label.new()
	_lbl_act_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_act_desc.add_theme_font_size_override("font_size", 12)
	_lbl_act_desc.add_theme_color_override("font_color", Color("#f8d794"))
	v.add_child(_lbl_act_desc)

	var asc_row := HBoxContainer.new()
	asc_row.alignment = BoxContainer.ALIGNMENT_CENTER
	asc_row.add_theme_constant_override("separation", 6)
	v.add_child(asc_row)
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
		asc_row.add_child(ab)
		_asc_btns.append(ab)

	_lbl_asc_desc = Label.new()
	_lbl_asc_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_asc_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_asc_desc.add_theme_font_size_override("font_size", 12)
	_lbl_asc_desc.add_theme_color_override("font_color", Color("#fde68a"))
	v.add_child(_lbl_asc_desc)

	_lbl_record = Label.new()
	_lbl_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_record.add_theme_font_size_override("font_size", 12)
	_lbl_record.add_theme_color_override("font_color", Color("#cbb79b"))
	v.add_child(_lbl_record)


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
		var bg := Color("#b86b24") if active else (Color("#231914") if locked else Color("#3c2a1e"))
		var bd := Color("#fde68a") if active else (Color("#554438") if locked else Color("#a87b36"))
		ab.add_theme_stylebox_override("normal", _make_btn_style(bg, bd))
		ab.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.08), bd))
		ab.add_theme_color_override("font_color", Color("#1e1206") if active else (Color("#7f7062") if locked else Color("#f7ebd0")))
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
		var bg := Color("#c89336") if active else (Color("#231914") if locked else Color("#3c2a1e"))
		var bd := Color("#fef08a") if active else (Color("#554438") if locked else Color("#a87b36"))
		ab.add_theme_stylebox_override("normal", _make_btn_style(bg, bd))
		ab.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.08), bd))
		ab.add_theme_color_override("font_color", Color("#1e1206") if active else (Color("#7f7062") if locked else Color("#f7ebd0")))
	if _lbl_asc_desc != null:
		_lbl_asc_desc.text = RunState.get_ascension_desc(_selected_asc)


func open_hub() -> void:
	if _fade_tw != null and _fade_tw.is_valid():
		_fade_tw.kill()
	modulate.a = 1.0
	visible = true
	var max_u := clampi(int(SaveManager.meta.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
	_selected_asc = clampi(int(SaveManager.meta.get("selected_ascension", 0)), 0, max_u)
	var max_a := clampi(int(SaveManager.meta.get("max_act_unlocked", 1)), 1, GameCatalog.MAX_ACTS)
	_selected_act = clampi(int(SaveManager.meta.get("selected_act", 1)), 1, max_a)
	_btn_continue.visible = SaveManager.has_run_snapshot()
	var wins := int(SaveManager.meta.get("total_clears", 0))
	var best_w := int(SaveManager.meta.get("best_wave", 1))
	_lbl_record.text = "클리어 %d회 · 최고 W%d · 해금 %d막 · 승천 A%d" % [wins, best_w, max_a, max_u]
	_refresh_act_ui()
	_refresh_asc_ui()
	if _btn_continue.visible:
		_btn_continue.grab_focus()
	else:
		_btn_new.grab_focus()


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
	play_requested.emit(mode, _selected_asc)
