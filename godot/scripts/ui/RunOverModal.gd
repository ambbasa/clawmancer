class_name RunOverModal
extends Control

## End-of-Run Victory / Game Over Summary Modal (Desktop + Mobile Portrait responsive).
## Shows Run Seed, Ascension (0..5) challenge option, Daily Seed challenge, and 3 Guild Achievements.

signal restart_confirmed()

var _dim: ColorRect
var _panel: PanelContainer
var _lbl_title: Label
var _lbl_subtitle: Label
var _lbl_stats: Label
var _btn_row: HBoxContainer
var _btn_restart: Button
var _btn_ascension: Button
var _btn_daily: Button
var _next_asc_target: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.05, 0.03, 0.02, 0.72)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#182542fa")
	sb.border_color = Color("#e0ad48")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(24)
	UiThemeKit.apply_modal_frame(_panel, 22.0, 18.0)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(vbox)

	_lbl_title = Label.new()
	_lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_title.add_theme_font_size_override("font_size", 32)
	_lbl_title.add_theme_color_override("font_color", Color("#ffd859"))
	vbox.add_child(_lbl_title)

	_lbl_subtitle = Label.new()
	_lbl_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_subtitle.add_theme_font_size_override("font_size", 15)
	_lbl_subtitle.add_theme_color_override("font_color", Color("#e2d9c5"))
	vbox.add_child(_lbl_subtitle)

	var stats_box := PanelContainer.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color("#101a30e8")
	ssb.border_color = Color("#8f6c2e")
	ssb.set_border_width_all(2)
	ssb.set_corner_radius_all(12)
	ssb.set_content_margin_all(14)
	stats_box.add_theme_stylebox_override("panel", ssb)
	vbox.add_child(stats_box)

	_lbl_stats = Label.new()
	_lbl_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_stats.add_theme_font_size_override("font_size", 15)
	_lbl_stats.add_theme_color_override("font_color", Color("#f8f1df"))
	stats_box.add_child(_lbl_stats)

	_btn_row = HBoxContainer.new()
	_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(_btn_row)

	_btn_restart = _make_action_btn("새 런 시작 ▶", Color("#b91c1c"), Color("#dc2626"), Color("#8f1515"))
	_btn_restart.pressed.connect(dismiss)
	_btn_row.add_child(_btn_restart)

	_btn_ascension = _make_action_btn("승천 A1 도전", Color("#7c3aed"), Color("#8b5cf6"), Color("#5b21b6"))
	_btn_ascension.visible = false
	_btn_ascension.pressed.connect(_on_ascension_pressed)
	_btn_row.add_child(_btn_ascension)

	_btn_daily = _make_action_btn("오늘의 진열장", Color("#0f766e"), Color("#14b8a6"), Color("#115e59"))
	_btn_daily.pressed.connect(_on_daily_pressed)
	_btn_row.add_child(_btn_daily)

	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_responsive_size)
	_update_responsive_size()


func _make_action_btn(label: String, c_norm: Color, c_hov: Color, c_prs: Color) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(168, 52)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bnorm := StyleBoxFlat.new()
	bnorm.bg_color = c_norm
	bnorm.border_color = Color("#f5c869")
	bnorm.set_border_width_all(3)
	bnorm.set_corner_radius_all(12)
	bnorm.set_content_margin_all(10)
	var bhov := bnorm.duplicate() as StyleBoxFlat
	bhov.bg_color = c_hov
	var bprs := bnorm.duplicate() as StyleBoxFlat
	bprs.bg_color = c_prs
	btn.add_theme_stylebox_override("normal", bnorm)
	btn.add_theme_stylebox_override("hover", bhov)
	btn.add_theme_stylebox_override("focus", bhov)
	btn.add_theme_stylebox_override("pressed", bprs)
	btn.add_theme_color_override("font_color", Color("#fff9ea"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_font_size_override("font_size", 17)
	return btn


func _update_responsive_size() -> void:
	var vp := get_viewport()
	if vp == null or _panel == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var is_p := sz.y > sz.x
	var k := clampf(sz.x / 1280.0, 0.56, 1.0)
	var w := minf(sz.x - 56.0, 1040.0) if is_p else minf(620.0, maxf(360.0, sz.x - 48.0))
	var h := minf(sz.y * 0.50, 860.0) if is_p else minf(430.0, maxf(300.0, sz.y - 96.0))
	_panel.offset_left = -w * 0.5
	_panel.offset_right = w * 0.5
	_panel.offset_top = -h * 0.5
	_panel.offset_bottom = h * 0.5
	_panel.custom_minimum_size = Vector2(w, h)
	_lbl_title.add_theme_font_size_override("font_size", int(roundf(50.0 * k)) if is_p else 30)
	_lbl_subtitle.add_theme_font_size_override("font_size", int(roundf(26.0 * k)) if is_p else 15)
	_lbl_stats.add_theme_font_size_override("font_size", int(roundf(26.0 * k)) if is_p else 15)
	for b in [_btn_restart, _btn_ascension, _btn_daily]:
		if b != null:
			b.custom_minimum_size = Vector2(280.0 * k, 92.0 * k) if is_p else Vector2(168, 52)
			b.add_theme_font_size_override("font_size", int(roundf(28.0 * k)) if is_p else 16)


func open_summary(summary: Dictionary) -> void:
	_update_responsive_size()
	var victory := bool(summary.get("victory", false))
	var wave := int(summary.get("wave", 1))
	var max_waves := int(summary.get("max_waves", 5))
	var best_wave := int(summary.get("best_wave", wave))
	var roster_n := int(summary.get("roster_count", 0))
	var max_star := int(summary.get("max_star", 1))
	var gold := int(summary.get("gold", 0))
	var total_runs := int(summary.get("total_runs", 1))
	var asc_lv := int(summary.get("ascension_level", RunState.ascension_level))
	var max_asc := clampi(int(SaveManager.meta.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
	var is_daily := bool(summary.get("is_daily_run", RunState.is_daily_run))
	var seed_txt := ("오늘의 진열장 " + SaveManager.get_daily_seed_key()) if is_daily else ("시드 #%d" % RunState.seed_value)

	if victory:
		_lbl_title.text = "★ 클로맨서 클리어!"
		_lbl_title.add_theme_color_override("font_color", Color("#ffd859"))
		if max_asc > asc_lv:
			_lbl_subtitle.text = "모든 보스 격파! 다음 승천 단계 [A%d] 도전이 해금되었습니다!" % max_asc
		else:
			_lbl_subtitle.text = "모든 웨이브 보스를 격파하고 길드 진열장을 지켜냈습니다!"
	else:
		_lbl_title.text = "게임 오버"
		_lbl_title.add_theme_color_override("font_color", Color("#f87171"))
		_lbl_subtitle.text = "부스 내구도가 모두 소진되었습니다. 집게 개조와 배치로 다시 도전하세요!"

	var ach_parts: PackedStringArray = []
	ach_parts.append(("★" if bool(SaveManager.meta.get("ach_first_clear", false)) else "☆") + "첫클리어(+4G)")
	ach_parts.append(("★" if bool(SaveManager.meta.get("ach_three_star", false)) else "☆") + "3성합성")
	ach_parts.append(("★" if bool(SaveManager.meta.get("ach_synergy4", false)) else "☆") + "4시너지(황금크레인)")

	_lbl_stats.text = (
		"도달 웨이브: WAVE %d / %d  (최고: WAVE %d)  ·  승천 A%d
" % [wave, max_waves, best_wave, asc_lv]
		+ "최종 영웅: %d명 (최고 ★%d)  ·  도전 %d회
" % [roster_n, max_star, total_runs]
		+ "골드 흐름: 수입 +%dG · 소비 -%dG  ·  잔액 %dG
" % [RunState.run_gold_earned, RunState.run_gold_spent, gold]
		+ "%s  ·  일일 최고 %d점
" % [seed_txt, int(SaveManager.meta.get("daily_best_score", 0))]
		+ "길드 업적: " + "  ".join(ach_parts)
	)

	if max_asc > 0:
		_next_asc_target = mini(max_asc, asc_lv + 1) if victory and asc_lv < max_asc else max_asc
		_btn_ascension.text = "승천 A%d 도전 ▶" % _next_asc_target
		_btn_ascension.visible = true
	else:
		_btn_ascension.visible = false
	_btn_daily.text = "오늘의 진열장 ✓" if SaveManager.is_daily_cleared_today() else "오늘의 진열장 ▶"

	RunState.run_over_modal_open = true
	visible = true
	_btn_restart.grab_focus()


func _on_ascension_pressed() -> void:
	SaveManager.set_selected_ascension(_next_asc_target)
	RunState.queue_next_run_options(_next_asc_target, false)
	dismiss()


func _on_daily_pressed() -> void:
	RunState.queue_next_run_options(int(SaveManager.meta.get("selected_ascension", 0)), true)
	dismiss()


func dismiss() -> void:
	visible = false
	RunState.run_over_modal_open = false
	restart_confirmed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			get_viewport().set_input_as_handled()
			dismiss()


func _exit_tree() -> void:
	if visible:
		RunState.run_over_modal_open = false
