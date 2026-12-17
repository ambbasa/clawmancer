class_name RunOverModal
extends Control

## End-of-Run Victory / Game Over Summary Modal (Desktop + Mobile Portrait responsive).
## Blocks background clicks while open and pauses the claw turn timer via RunState.run_over_modal_open.

signal restart_confirmed()

var _dim: ColorRect
var _panel: PanelContainer
var _lbl_title: Label
var _lbl_subtitle: Label
var _lbl_stats: Label
var _btn_restart: Button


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
	sb.set_content_margin_all(26)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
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
	_lbl_subtitle.add_theme_font_size_override("font_size", 16)
	_lbl_subtitle.add_theme_color_override("font_color", Color("#e2d9c5"))
	vbox.add_child(_lbl_subtitle)

	var stats_box := PanelContainer.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color("#101a30e8")
	ssb.border_color = Color("#8f6c2e")
	ssb.set_border_width_all(2)
	ssb.set_corner_radius_all(12)
	ssb.set_content_margin_all(16)
	stats_box.add_theme_stylebox_override("panel", ssb)
	vbox.add_child(stats_box)

	_lbl_stats = Label.new()
	_lbl_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_stats.add_theme_font_size_override("font_size", 17)
	_lbl_stats.add_theme_color_override("font_color", Color("#f8f1df"))
	stats_box.add_child(_lbl_stats)

	_btn_restart = Button.new()
	_btn_restart.text = "새 런 시작 ▶"
	_btn_restart.custom_minimum_size = Vector2(240, 56)
	_btn_restart.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bnorm := StyleBoxFlat.new()
	bnorm.bg_color = Color("#b91c1c")
	bnorm.border_color = Color("#f5c869")
	bnorm.set_border_width_all(3)
	bnorm.set_corner_radius_all(12)
	bnorm.set_content_margin_all(12)
	var bhov := bnorm.duplicate() as StyleBoxFlat
	bhov.bg_color = Color("#dc2626")
	var bprs := bnorm.duplicate() as StyleBoxFlat
	bprs.bg_color = Color("#8f1515")
	_btn_restart.add_theme_stylebox_override("normal", bnorm)
	_btn_restart.add_theme_stylebox_override("hover", bhov)
	_btn_restart.add_theme_stylebox_override("focus", bhov)
	_btn_restart.add_theme_stylebox_override("pressed", bprs)
	_btn_restart.add_theme_color_override("font_color", Color("#fff9ea"))
	_btn_restart.add_theme_color_override("font_hover_color", Color("#ffffff"))
	_btn_restart.add_theme_font_size_override("font_size", 20)
	_btn_restart.pressed.connect(dismiss)
	vbox.add_child(_btn_restart)

	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_responsive_size)
	_update_responsive_size()


func _update_responsive_size() -> void:
	var vp := get_viewport()
	if vp == null or _panel == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var is_p := sz.y > sz.x
	var k := clampf(sz.x / 1280.0, 0.56, 1.0)
	var w := minf(sz.x - 64.0, 1020.0) if is_p else minf(560.0, maxf(320.0, sz.x - 60.0))
	var h := minf(sz.y * 0.44, 780.0) if is_p else minf(380.0, maxf(280.0, sz.y - 120.0))
	_panel.offset_left = -w * 0.5
	_panel.offset_right = w * 0.5
	_panel.offset_top = -h * 0.5
	_panel.offset_bottom = h * 0.5
	_panel.custom_minimum_size = Vector2(w, h)
	_lbl_title.add_theme_font_size_override("font_size", int(roundf(52.0 * k)) if is_p else 32)
	_lbl_subtitle.add_theme_font_size_override("font_size", int(roundf(28.0 * k)) if is_p else 16)
	_lbl_stats.add_theme_font_size_override("font_size", int(roundf(30.0 * k)) if is_p else 17)
	_btn_restart.custom_minimum_size = Vector2(420.0 * k, 104.0 * k) if is_p else Vector2(240, 56)
	_btn_restart.add_theme_font_size_override("font_size", int(roundf(36.0 * k)) if is_p else 20)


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

	if victory:
		_lbl_title.text = "★ 클로맨서 클리어!"
		_lbl_title.add_theme_color_override("font_color", Color("#ffd859"))
		_lbl_subtitle.text = "모든 웨이브 보스를 격파하고 길드 진열장을 지켜냈습니다!"
	else:
		_lbl_title.text = "게임 오버"
		_lbl_title.add_theme_color_override("font_color", Color("#f87171"))
		_lbl_subtitle.text = "부스 내구도가 모두 소진되었습니다. 집게 개조와 배치로 다시 도전하세요!"

	_lbl_stats.text = (
		"도달 웨이브: WAVE %d / %d  (최고 기록: WAVE %d)\n" % [wave, max_waves, best_wave]
		+ "최종 보유 영웅: %d명  (최고 성급: ★%d)\n" % [roster_n, max_star]
		+ "최종 골드: %dG  ·  누적 도전: %d회" % [gold, total_runs]
	)
	RunState.run_over_modal_open = true
	visible = true
	_btn_restart.grab_focus()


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
