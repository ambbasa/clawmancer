class_name HUD
extends CanvasLayer

# 100% Handcrafted Papercraft Workshop UI (Cream Cardstock, Kraft Clipboard, Ink Borders, Paper Shadows)

signal shake_pressed()
signal reroll_pressed()
signal skip_claw_pressed()
signal start_battle_pressed()
signal cam_mode_pressed()
signal feel_mode_pressed()
signal speed_pressed()
signal mute_pressed()
signal restart_pressed()
signal bench_selected(uid: int)
signal junk_selected(idx: int)
signal shop_buy_pressed(item_idx: int)
signal shop_next_pressed()
signal unit_lock_toggled(uid: int)
signal absorb_mode_toggled()
signal absorb_all_pressed(target_uid: int)
signal evolution_chosen(choice_id: String)
signal core_chosen(core_id: String)
signal item_equip_pressed(item_idx: int)
signal shop_freeze_toggled(item_idx: int)
signal shop_reroll_pressed()
signal drop_claw_pressed()
signal side_view_pressed()

const COL_CREAM := Color("#f5ecd9")
const COL_KRAFT := Color("#e7d7ba")
const COL_CARD := Color("#fbf5e8")
const COL_INK := Color("#2e1e14")
const COL_INK_MUTED := Color("#5c4434")
const COL_BORDER := Color("#3f2a1d")
const COL_SHADOW := Color(0.12, 0.08, 0.05, 0.42)
const COL_RED := Color("#d9534f")
const COL_TEAL := Color("#2a8f85")
const COL_GOLD := Color("#d99b26")
const COL_BLUE := Color("#3b6e9c")

var lbl_wave: Label
var lbl_phase: Label
var lbl_hp: Label
var lbl_coin: Label
var lbl_claw: Label
var lbl_timer: Label
var lbl_grabs: Label
var lbl_caption: Label
var lbl_boss: Label

var btn_cam: Button
var btn_feel: Button
var btn_speed: Button
var btn_mute: Button
var btn_shake: Button
var btn_reroll: Button
var btn_skip_claw: Button
var btn_start_battle: Button

var claw_box: VBoxContainer
var deploy_box: VBoxContainer
var battle_box: VBoxContainer
var bench_grid: GridContainer
var junk_grid: GridContainer
var item_grid: GridContainer
var syn_label: Label
var relic_label: Label
var core_label: Label

var insp_panel: PanelContainer
var insp_title: Label
var insp_stats: Label
var insp_opts: Label
var insp_imprint: Label
var insp_items: Label
var insp_branch: Label
var btn_insp_lock: Button
var btn_absorb_one: Button
var btn_absorb_all: Button
var _insp_uid := -1

var shop_overlay: ColorRect
var shop_items_box: VBoxContainer
var shop_coin_lbl: Label
var btn_shop_reroll: Button
var end_overlay: ColorRect
var end_title_lbl: Label
var end_desc_lbl: Label
var evo_overlay: ColorRect
var evo_title_lbl: Label
var evo_choices_box: VBoxContainer
var core_overlay: ColorRect
var core_choices_box: VBoxContainer

var _caption_panel: PanelContainer
var _boss_panel: PanelContainer
var _caption_t := 0.0
var lbl_wave_rule: Label
var dps_panel: PanelContainer
var dps_list: VBoxContainer
var touch_bar: HBoxContainer
var joy_pad: Panel
var joy_knob: PanelContainer
var joy_vec := Vector2.ZERO
var _joy_touch_idx := -1

func _ready() -> void:
	_build_ui()

func _style_paper(bg: Color, border: Color = COL_BORDER, radius: int = 5, pad: int = 8, shadow: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.shadow_color = COL_SHADOW
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(2, 3)
	return sb

func _style_btn(btn: Button, bg: Color = COL_CARD, txt_col: Color = COL_INK, border: Color = COL_BORDER) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", Color(txt_col.r, txt_col.g, txt_col.b, 0.42))
	btn.add_theme_stylebox_override("normal", _style_paper(bg, border, 4, 5, 2))
	btn.add_theme_stylebox_override("hover", _style_paper(bg.lightened(0.08), border, 4, 5, 3))
	var pressed_sb := _style_paper(bg.darkened(0.10), border, 4, 5, 1)
	pressed_sb.shadow_offset = Vector2(1, 1)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", _style_paper(bg.darkened(0.08), Color(border.r, border.g, border.b, 0.4), 4, 5, 0))

func _make_ink_label(txt: String, col: Color = COL_INK, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
	return l

func _build_ui() -> void:
	# 1. Top Paper Ribbon Header Bar
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _style_paper(COL_CREAM, COL_BORDER, 0, 7, 5))
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 46
	add_child(top)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 12)
	top.add_child(th)

	lbl_wave = _make_ink_label("웨이브 1 / 5", COL_INK); th.add_child(lbl_wave)
	lbl_phase = _make_ink_label("✂️ 종이 공방 뽑기", COL_TEAL); th.add_child(lbl_phase)
	lbl_hp = _make_ink_label("공방 ❤️❤️❤️", COL_RED); th.add_child(lbl_hp)
	lbl_coin = _make_ink_label("🪙 45", Color("#9a650c")); th.add_child(lbl_coin)
	lbl_claw = _make_ink_label("집게 Lv.1", COL_INK_MUTED); th.add_child(lbl_claw)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(spacer)

	btn_feel = Button.new(); btn_feel.text = "⚡ 연출:강"
	_style_btn(btn_feel, COL_CARD)
	btn_feel.pressed.connect(func(): feel_mode_pressed.emit())
	th.add_child(btn_feel)

	btn_cam = Button.new(); btn_cam.text = "🎥 유리창 포커스"
	_style_btn(btn_cam, COL_CARD)
	btn_cam.pressed.connect(func(): cam_mode_pressed.emit())
	th.add_child(btn_cam)

	btn_speed = Button.new(); btn_speed.text = "1× 배속"
	_style_btn(btn_speed, COL_CARD)
	btn_speed.pressed.connect(func(): speed_pressed.emit())
	th.add_child(btn_speed)

	btn_mute = Button.new(); btn_mute.text = "🔊 소리"
	_style_btn(btn_mute, COL_CARD)
	btn_mute.pressed.connect(func(): mute_pressed.emit())
	th.add_child(btn_mute)

	var btn_rst := Button.new(); btn_rst.text = "↻ 새 런"
	_style_btn(btn_rst, Color("#f2d0cb"), Color("#6b1d1a"))
	btn_rst.pressed.connect(func(): restart_pressed.emit())
	th.add_child(btn_rst)

	# 2. Paper Tape Caption Toast
	_caption_panel = PanelContainer.new()
	_caption_panel.add_theme_stylebox_override("panel", _style_paper(Color("#fff6dc"), COL_GOLD, 6, 6, 4))
	_caption_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_caption_panel.offset_top = 54
	_caption_panel.offset_left = -270
	_caption_panel.offset_right = 270
	_caption_panel.visible = false
	add_child(_caption_panel)

	lbl_caption = _make_ink_label("", COL_INK)
	lbl_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_panel.add_child(lbl_caption)

	# 3. Boss Red Stamp Banner
	_boss_panel = PanelContainer.new()
	_boss_panel.add_theme_stylebox_override("panel", _style_paper(Color("#fde8e8"), COL_RED, 6, 6, 4))
	_boss_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_boss_panel.offset_left = -560
	_boss_panel.offset_right = -295
	_boss_panel.offset_top = 54
	_boss_panel.visible = false
	add_child(_boss_panel)

	lbl_boss = _make_ink_label("", Color("#8c1d18"))
	lbl_boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_panel.add_child(lbl_boss)

	# 4. Bottom Paper Note Control Hint
	var hint_p := PanelContainer.new()
	hint_p.add_theme_stylebox_override("panel", _style_paper(Color(0.96, 0.92, 0.85, 0.90), COL_BORDER, 4, 4, 2))
	hint_p.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint_p.offset_left = 10
	hint_p.offset_top = -34
	add_child(hint_p)
	var hint := _make_ink_label("PC: 마우스·WASD·Space·휠 줌 | 모바일: 통 드래그 조준·패드 이동", COL_INK_MUTED)
	hint_p.add_child(hint)

	# 4b. Papercraft Mobile Touch Arcade Controls (Joystick Pad + Big Yellow DROP + Side View)
	touch_bar = HBoxContainer.new()
	touch_bar.add_theme_constant_override("separation", 12)
	touch_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	touch_bar.offset_left = 14
	touch_bar.offset_top = -152
	touch_bar.offset_bottom = -42
	touch_bar.offset_right = 330
	add_child(touch_bar)

	# Circular Papercraft Analog Joypad (108x108)
	joy_pad = Panel.new()
	joy_pad.custom_minimum_size = Vector2(108, 108)
	joy_pad.add_theme_stylebox_override("panel", _style_paper(Color(0.95, 0.91, 0.82, 0.92), COL_BORDER, 54, 0, 4))
	joy_pad.mouse_filter = Control.MOUSE_FILTER_STOP
	joy_pad.gui_input.connect(_on_joy_pad_gui_input)
	touch_bar.add_child(joy_pad)

	var joy_lbl := _make_ink_label("🕹️\n이동", COL_INK_MUTED)
	joy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	joy_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	joy_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	joy_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_pad.add_child(joy_lbl)

	joy_knob = PanelContainer.new()
	joy_knob.custom_minimum_size = Vector2(40, 40)
	joy_knob.size = Vector2(40, 40)
	joy_knob.position = Vector2(34, 34)
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_knob.add_theme_stylebox_override("panel", _style_paper(COL_RED, COL_BORDER, 20, 0, 2))
	joy_pad.add_child(joy_knob)

	# Big Yellow Papercraft DROP Button + Side View Button
	var tcol := VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 6)
	touch_bar.add_child(tcol)

	var btn_drop := Button.new()
	btn_drop.text = "⬇ 집게 내리기"
	btn_drop.custom_minimum_size = Vector2(150, 56)
	_style_btn(btn_drop, Color("#f4c95d"), COL_INK, COL_BORDER)
	btn_drop.pressed.connect(func(): drop_claw_pressed.emit())
	tcol.add_child(btn_drop)

	var btn_side := Button.new()
	btn_side.text = "👁️ 정면↔측면"
	btn_side.custom_minimum_size = Vector2(150, 42)
	_style_btn(btn_side, Color("#d8ecf0"), COL_INK, COL_TEAL)
	btn_side.pressed.connect(func(): side_view_pressed.emit())
	tcol.add_child(btn_side)

	# 5. Right Kraft Clipboard Side Panel (Scrollable so nothing ever overflows!)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", _style_paper(COL_KRAFT, COL_BORDER, 0, 8, 6))
	side.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -286
	side.offset_top = 48
	add_child(side)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(scroll)

	var sv := VBoxContainer.new()
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.add_theme_constant_override("separation", 7)
	scroll.add_child(sv)

	var phase_row := HBoxContainer.new()
	var pl := _make_ink_label("✂️ 오리가미 뽑기 공방", COL_INK)
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_timer = _make_ink_label("28.0s", COL_RED)
	phase_row.add_child(pl); phase_row.add_child(lbl_timer)
	sv.add_child(phase_row)

	claw_box = VBoxContainer.new()
	claw_box.add_theme_constant_override("separation", 5)
	lbl_grabs = _make_ink_label("⏱️ 무제한 스피드 뽑기", COL_INK_MUTED)
	claw_box.add_child(lbl_grabs)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 6)
	btn_shake = Button.new(); btn_shake.text = "🫨 흔들기(R)"
	btn_shake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(btn_shake, Color("#f7dfba"))
	btn_shake.pressed.connect(func(): shake_pressed.emit())
	btn_reroll = Button.new(); btn_reroll.text = "🔄 리롤(20🪙)"
	btn_reroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(btn_reroll, Color("#d8ecf0"))
	btn_reroll.pressed.connect(func(): reroll_pressed.emit())
	crow.add_child(btn_shake); crow.add_child(btn_reroll)
	claw_box.add_child(crow)
	btn_skip_claw = Button.new(); btn_skip_claw.text = "📐 커팅매트 배치로 →"
	_style_btn(btn_skip_claw, COL_TEAL, Color.WHITE)
	btn_skip_claw.pressed.connect(func(): skip_claw_pressed.emit())
	claw_box.add_child(btn_skip_claw)
	sv.add_child(claw_box)

	deploy_box = VBoxContainer.new(); deploy_box.visible = false
	deploy_box.add_theme_constant_override("separation", 5)
	lbl_wave_rule = _make_ink_label("📍 다음 웨이브 예고", Color("#8c2d19"), true)
	deploy_box.add_child(lbl_wave_rule)
	var dl := _make_ink_label("대기석 클릭 → 넓은 커팅매트 자유 배치!\n배치된 영웅은 드래그로 전열·후열·측면 이동!", COL_INK_MUTED, true)
	deploy_box.add_child(dl)
	btn_start_battle = Button.new(); btn_start_battle.text = "⚔️ 파쇄단 방어 시작!"
	_style_btn(btn_start_battle, COL_RED, Color.WHITE)
	btn_start_battle.pressed.connect(func(): start_battle_pressed.emit())
	deploy_box.add_child(btn_start_battle)
	sv.add_child(deploy_box)

	battle_box = VBoxContainer.new(); battle_box.visible = false
	battle_box.add_theme_constant_override("separation", 5)
	var bl := _make_ink_label("종이 영웅들이 대형 커팅매트에서 방어 중!", COL_TEAL, true)
	battle_box.add_child(bl)

	dps_panel = PanelContainer.new()
	dps_panel.add_theme_stylebox_override("panel", _style_paper(COL_CARD, COL_BORDER, 6, 7, 2))
	battle_box.add_child(dps_panel)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 3)
	dps_panel.add_child(dv)
	dv.add_child(_make_ink_label("📊 실시간 피해량 (DPS TOP 5)", COL_INK))
	dps_list = VBoxContainer.new()
	dps_list.add_theme_constant_override("separation", 3)
	dv.add_child(dps_list)
	sv.add_child(battle_box)

	sv.add_child(_make_ink_label("📦 대기석 (최대 9)", COL_INK))
	bench_grid = GridContainer.new(); bench_grid.columns = 3
	bench_grid.add_theme_constant_override("h_separation", 4)
	bench_grid.add_theme_constant_override("v_separation", 4)
	sv.add_child(bench_grid)

	sv.add_child(_make_ink_label("📎 잡동사니 (클릭→영웅 덧대기)", COL_INK))
	junk_grid = GridContainer.new(); junk_grid.columns = 3
	junk_grid.add_theme_constant_override("h_separation", 4)
	sv.add_child(junk_grid)

	sv.add_child(_make_ink_label("🎒 장비 주머니 (영웅 선택 후 장착)", COL_INK))
	item_grid = GridContainer.new(); item_grid.columns = 2
	item_grid.add_theme_constant_override("h_separation", 4)
	sv.add_child(item_grid)

	core_label = _make_ink_label("코어(0/5): 없음", Color("#8a5808"), true)
	sv.add_child(core_label)
	syn_label = _make_ink_label("진영: 없음", COL_TEAL, true)
	sv.add_child(syn_label)
	relic_label = _make_ink_label("개조/유물: 없음", COL_INK_MUTED, true)
	sv.add_child(relic_label)

	# 6. Papercraft Kraft Tag Unit Inspector Card
	insp_panel = PanelContainer.new()
	insp_panel.add_theme_stylebox_override("panel", _style_paper(COL_CARD, COL_BORDER, 6, 8, 3))
	insp_panel.visible = false
	sv.add_child(insp_panel)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 4)
	insp_panel.add_child(iv)
	var ih := HBoxContainer.new()
	insp_title = _make_ink_label("", Color("#8c2d19"))
	insp_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_insp_lock = Button.new(); btn_insp_lock.text = "🔓 해제"
	_style_btn(btn_insp_lock, COL_CREAM)
	btn_insp_lock.pressed.connect(func():
		if _insp_uid != -1:
			unit_lock_toggled.emit(_insp_uid))
	ih.add_child(insp_title); ih.add_child(btn_insp_lock)
	iv.add_child(ih)
	insp_stats = _make_ink_label("", COL_INK, true)
	insp_opts = _make_ink_label("", COL_TEAL, true)
	insp_imprint = _make_ink_label("", Color("#a8324c"), true)
	insp_items = _make_ink_label("", COL_BLUE, true)
	insp_branch = _make_ink_label("", Color("#9a650c"), true)
	iv.add_child(insp_stats); iv.add_child(insp_opts); iv.add_child(insp_imprint); iv.add_child(insp_items); iv.add_child(insp_branch)
	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 5)
	btn_absorb_one = Button.new(); btn_absorb_one.text = "✂️ 덧접기"
	btn_absorb_one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(btn_absorb_one, Color("#f7dfba"))
	btn_absorb_one.pressed.connect(func(): absorb_mode_toggled.emit())
	btn_absorb_all = Button.new(); btn_absorb_all.text = "⚡ 1성 일괄"
	btn_absorb_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(btn_absorb_all, Color("#d4edda"), Color("#1b4d3e"))
	btn_absorb_all.pressed.connect(func():
		if _insp_uid != -1:
			absorb_all_pressed.emit(_insp_uid))
	arow.add_child(btn_absorb_one); arow.add_child(btn_absorb_all)
	iv.add_child(arow)

	# 7. Shop Modal Overlay (Craft Sketchbook Sheet)
	shop_overlay = ColorRect.new()
	shop_overlay.color = Color(0.08, 0.06, 0.05, 0.72)
	shop_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop_overlay.visible = false
	add_child(shop_overlay)

	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", _style_paper(COL_CREAM, COL_GOLD, 8, 14, 8))
	sp.set_anchors_preset(Control.PRESET_CENTER)
	sp.offset_left = -300; sp.offset_right = 300; sp.offset_top = -235; sp.offset_bottom = 235
	shop_overlay.add_child(sp)

	var shop_v := VBoxContainer.new()
	shop_v.add_theme_constant_override("separation", 10)
	sp.add_child(shop_v)
	shop_coin_lbl = _make_ink_label("🔧 밤의 종이 공방 — 🪙 0", COL_INK)
	shop_v.add_child(shop_coin_lbl)
	shop_items_box = VBoxContainer.new()
	shop_items_box.add_theme_constant_override("separation", 6)
	shop_v.add_child(shop_items_box)
	var sfoot := HBoxContainer.new()
	sfoot.add_theme_constant_override("separation", 8)
	btn_shop_reroll = Button.new(); btn_shop_reroll.text = "🔄 상점 리롤 (10🪙)"
	btn_shop_reroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(btn_shop_reroll, Color("#d8ecf0"))
	btn_shop_reroll.pressed.connect(func(): shop_reroll_pressed.emit())
	var btn_next := Button.new(); btn_next.text = "다음 웨이브로 →"
	btn_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(btn_next, COL_TEAL, Color.WHITE)
	btn_next.pressed.connect(func(): shop_next_pressed.emit())
	sfoot.add_child(btn_shop_reroll); sfoot.add_child(btn_next)
	shop_v.add_child(sfoot)

	# 8. End Modal Overlay
	end_overlay = ColorRect.new()
	end_overlay.color = Color(0.08, 0.06, 0.05, 0.78)
	end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_overlay.visible = false
	add_child(end_overlay)

	var ep := PanelContainer.new()
	ep.add_theme_stylebox_override("panel", _style_paper(COL_CREAM, COL_GOLD, 8, 16, 8))
	ep.set_anchors_preset(Control.PRESET_CENTER)
	ep.offset_left = -230; ep.offset_right = 230; ep.offset_top = -125; ep.offset_bottom = 125
	end_overlay.add_child(ep)

	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 12)
	ep.add_child(ev)
	end_title_lbl = _make_ink_label("", COL_INK); end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_desc_lbl = _make_ink_label("", COL_INK_MUTED, true); end_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var btn_er := Button.new(); btn_er.text = "↻ 새 런 시작"
	_style_btn(btn_er, COL_TEAL, Color.WHITE)
	btn_er.pressed.connect(func(): restart_pressed.emit())
	ev.add_child(end_title_lbl); ev.add_child(end_desc_lbl); ev.add_child(btn_er)

	# 9. Blueprint Evolution Modal (전개도 2택1)
	evo_overlay = ColorRect.new()
	evo_overlay.color = Color(0.08, 0.06, 0.05, 0.76)
	evo_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	evo_overlay.visible = false
	add_child(evo_overlay)

	var evp := PanelContainer.new()
	evp.add_theme_stylebox_override("panel", _style_paper(COL_CREAM, COL_GOLD, 8, 16, 8))
	evp.set_anchors_preset(Control.PRESET_CENTER)
	evp.offset_left = -270; evp.offset_right = 270; evp.offset_top = -170; evp.offset_bottom = 170
	evo_overlay.add_child(evp)

	var evv := VBoxContainer.new()
	evv.add_theme_constant_override("separation", 12)
	evp.add_child(evv)
	evo_title_lbl = _make_ink_label("", Color("#8c2d19"))
	evo_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	evv.add_child(evo_title_lbl)
	evo_choices_box = VBoxContainer.new()
	evo_choices_box.add_theme_constant_override("separation", 10)
	evv.add_child(evo_choices_box)

	# 10. Master Craft Tool (Core) 3-Choice Modal
	core_overlay = ColorRect.new()
	core_overlay.color = Color(0.08, 0.06, 0.05, 0.76)
	core_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	core_overlay.visible = false
	add_child(core_overlay)

	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", _style_paper(COL_CREAM, COL_TEAL, 8, 16, 8))
	cp.set_anchors_preset(Control.PRESET_CENTER)
	cp.offset_left = -290; cp.offset_right = 290; cp.offset_top = -215; cp.offset_bottom = 215
	core_overlay.add_child(cp)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	cp.add_child(cv)
	var ctitle := _make_ink_label("🧰 공방 마스터 도구 (코어) 3택1 — 런의 룰을 선택하세요!", COL_TEAL)
	ctitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(ctitle)
	core_choices_box = VBoxContainer.new()
	core_choices_box.add_theme_constant_override("separation", 10)
	cv.add_child(core_choices_box)

func show_evolution(unit_name: String, target_star: int, choices: Array[Dictionary]) -> void:
	evo_overlay.visible = true
	evo_title_lbl.text = "📐 %s → %d성 전개도 선택!" % [unit_name, target_star]
	for c in evo_choices_box.get_children():
		c.queue_free()
	for ch: Dictionary in choices:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(480, 74)
		btn.text = "⭐ %s  [%s]\n%s" % [str(ch["name"]), str(ch["tags_str"]), str(ch["desc"])]
		_style_btn(btn, COL_CARD, COL_INK, COL_GOLD)
		var cid := str(ch["id"])
		btn.pressed.connect(func(): evolution_chosen.emit(cid))
		evo_choices_box.add_child(btn)

func hide_evolution() -> void:
	evo_overlay.visible = false

func show_core_choices(choices: Array[Dictionary]) -> void:
	core_overlay.visible = true
	for c in core_choices_box.get_children():
		c.queue_free()
	for ch: Dictionary in choices:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(520, 74)
		btn.text = "%s %s\n%s" % [str(ch["icon"]), str(ch["name"]), str(ch["desc"])]
		_style_btn(btn, COL_CARD, COL_INK, COL_TEAL)
		var cid := str(ch["id"])
		btn.pressed.connect(func(): core_chosen.emit(cid))
		core_choices_box.add_child(btn)

func hide_core_choices() -> void:
	core_overlay.visible = false

func _update_joy_from_local(local_pos: Vector2) -> void:
	var center := joy_pad.size * 0.5
	var delta := local_pos - center
	var max_r := 36.0
	if delta.length() > max_r:
		delta = delta.normalized() * max_r
	joy_vec = delta / max_r
	joy_knob.position = center + delta - joy_knob.size * 0.5

func _reset_joy() -> void:
	joy_vec = Vector2.ZERO
	_joy_touch_idx = -1
	if joy_knob != null and joy_pad != null:
		joy_knob.position = joy_pad.size * 0.5 - joy_knob.size * 0.5

func _on_joy_pad_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_joy_touch_idx = event.index
			_update_joy_from_local(event.position)
		elif event.index == _joy_touch_idx:
			_reset_joy()
	elif event is InputEventScreenDrag and event.index == _joy_touch_idx:
		_update_joy_from_local(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_joy_touch_idx = 99
			_update_joy_from_local(event.position)
		else:
			_reset_joy()
	elif event is InputEventMouseMotion and _joy_touch_idx == 99:
		_update_joy_from_local(event.position)

func show_caption(msg: String) -> void:
	lbl_caption.text = msg
	_caption_panel.visible = true
	_caption_t = 2.6

func _process(delta: float) -> void:
	if _caption_t > 0.0:
		_caption_t -= delta / maxf(Engine.time_scale, 0.0001)
		if _caption_t <= 0.0:
			_caption_panel.visible = false
	_boss_panel.visible = lbl_boss.visible

func refresh(state: Dictionary) -> void:
	var wv_n := int(state["wave"])
	lbl_wave.text = "웨이브 %d / %d" % [wv_n, GameData.WAVES.size()]
	if lbl_wave_rule != null:
		var wdef: Dictionary = GameData.WAVES[clampi(wv_n - 1, 0, GameData.WAVES.size() - 1)]
		lbl_wave_rule.text = "📍 " + str(wdef.get("rule", "파쇄단 진입"))
	var pnames := {
		"claw": "✂️ 종이 공방 뽑기", "emergency_claw": "🚨 긴급 뽑기!",
		"deploy": "📐 커팅매트 배치", "battle": "⚔️ 파쇄단 방어",
		"shop": "🔧 밤의 공방", "core_select": "🧰 코어 선택"
	}
	lbl_phase.text = pnames.get(state["phase"], state["phase"])
	var hp := int(state["shop_hp"])
	lbl_hp.text = "공방 " + "❤️".repeat(hp) + "🖤".repeat(maxi(0, 3 - hp))
	lbl_coin.text = "🪙 %d" % int(state["coins"])
	lbl_claw.text = "집게 Lv.%d (토크 %.1f)" % [int(state["claw_lv"]), float(state["torque"])]
	if bool(state.get("overtime", false)):
		lbl_grabs.text = "⚡ 오버타임 인양 중!"
	elif bool(state.get("tilt_locked", false)):
		lbl_grabs.text = "🚨 TILT 잠금 중!"
	else:
		lbl_grabs.text = "⏱️ 무제한 스피드 뽑기"

	var ph: String = state["phase"]
	var is_claw_ph := (ph == "claw" or ph == "emergency_claw")
	claw_box.visible = is_claw_ph
	if touch_bar != null:
		touch_bar.visible = is_claw_ph
	if not is_claw_ph:
		_reset_joy()
	deploy_box.visible = (ph == "deploy")
	battle_box.visible = (ph == "battle")
	btn_shake.disabled = bool(state.get("tilt_locked", false)) or ph == "emergency_claw"
	btn_reroll.disabled = int(state["coins"]) < (10 if (state.get("cores", []) as Array).has("discount_coupon") else 20) or ph == "emergency_claw"

	for c in bench_grid.get_children():
		c.queue_free()
	var bench: Array = state["bench"]
	var sel_b := int(state["selected_bench_uid"])
	for i in range(9):
		var b := Button.new()
		b.custom_minimum_size = Vector2(82, 38)
		if i < bench.size():
			var u: Dictionary = bench[i]
			b.text = "%s%s\n%s" % ["🔒" if bool(u.get("locked", false)) else "", "★".repeat(int(u["star"])), u["name"]]
			var card_bg := Color("#ffe9a8") if int(u["uid"]) == sel_b else (Color("#e8daf7") if str(u.get("rarity")) == "epic" else (Color("#d7eef5") if str(u.get("rarity")) == "rare" else COL_CARD))
			_style_btn(b, card_bg, COL_INK, COL_GOLD if int(u["uid"]) == sel_b else COL_BORDER)
			var uid := int(u["uid"])
			b.pressed.connect(func(): bench_selected.emit(uid))
		else:
			b.text = "빈 칸"
			b.disabled = true
			_style_btn(b, COL_KRAFT, COL_INK_MUTED)
		bench_grid.add_child(b)

	for c in junk_grid.get_children():
		c.queue_free()
	var jbag: Array = state["junk_bag"]
	var sel_j := int(state["selected_junk_idx"])
	for i in range(mini(6, jbag.size())):
		var jd: Dictionary = GameData.JUNK_TYPES[jbag[i]]
		var jb := Button.new()
		jb.custom_minimum_size = Vector2(82, 32)
		jb.text = jd["name"]
		_style_btn(jb, Color("#c7ece8") if i == sel_j else COL_CARD, COL_INK, COL_TEAL if i == sel_j else COL_BORDER)
		var idx := i
		jb.pressed.connect(func(): junk_selected.emit(idx))
		junk_grid.add_child(jb)

	for c in item_grid.get_children():
		c.queue_free()
	var ibag: Array = state.get("item_bag", [])
	for i in range(mini(6, ibag.size())):
		var idf := GameData.get_item(str(ibag[i]))
		var ib := Button.new()
		ib.custom_minimum_size = Vector2(124, 30)
		ib.text = "🔧 " + str(idf["name"])
		_style_btn(ib, Color("#dcebf7"), COL_INK, COL_BLUE)
		var idx := i
		ib.pressed.connect(func(): item_equip_pressed.emit(idx))
		item_grid.add_child(ib)

	var syn: Dictionary = state["syn_counts"]
	var sparts: Array[String] = []
	for s: Dictionary in GameData.SYNERGIES:
		var t: String = s["tag"]
		var cnt := int(syn.get(t, 0))
		if cnt > 0:
			sparts.append("%s(%d)" % [t, cnt])
	syn_label.text = "진영: " + (" ".join(sparts) if not sparts.is_empty() else "없음")
	relic_label.text = "개조/유물: " + (", ".join(state["upgrades"]) if not state["upgrades"].is_empty() else "없음")

	var c_names: Array[String] = []
	for cid: String in state.get("cores", []):
		var cd := GameData.get_core(cid)
		c_names.append("%s%s" % [str(cd["icon"]), str(cd["name"])])
	core_label.text = "코어(%d/5): %s" % [c_names.size(), (" ".join(c_names) if not c_names.is_empty() else "없음")]

	var iu: Dictionary = state.get("inspected_unit", {})
	if iu.is_empty():
		insp_panel.visible = false
		_insp_uid = -1
	else:
		insp_panel.visible = true
		_insp_uid = int(iu["uid"])
		var locked := bool(iu.get("locked", false))
		btn_insp_lock.text = "🔒 잠금" if locked else "🔓 해제"
		_style_btn(btn_insp_lock, Color("#f7d6d0") if locked else COL_CREAM)
		var ovf := int(iu.get("overfeed", 0))
		var ovf_str := " (+%d초월)" % ovf if ovf > 0 else ""
		insp_title.text = "%s %s%s [%s]" % ["★".repeat(int(iu["star"])), str(iu["name"]), ovf_str, "/".join(iu["tags"])]
		var crit_p := int(round(float(iu.get("crit_chance", 0.10)) * 100.0))
		var ls_p := int(round(float(iu.get("lifesteal", 0.0)) * 100.0))
		insp_stats.text = "HP %d | DPS %d | 치명 %d%% | 흡혈 %d%% | XP %d/%d" % [int(iu["max_hp"]), int(iu["dps"]), crit_p, ls_p, int(iu.get("xp", 0)), int(iu.get("xp_next", 30))]
		var opt_strs: Array[String] = []
		for rs: Dictionary in iu.get("random_stats", []):
			opt_strs.append("• " + str(rs["text"]))
		insp_opts.text = "옵션: " + (" ".join(opt_strs) if not opt_strs.is_empty() else "기본")
		var imp_strs: Array[String] = []
		for im: Dictionary in iu.get("imprints", []):
			var lv := int(im.get("lv", 1))
			imp_strs.append("[%s Lv.%d]" % [str(im["name"]), lv])
		insp_imprint.text = "실링(%d): %s" % [imp_strs.size(), (" ".join(imp_strs) if not imp_strs.is_empty() else "없음")]
		var eq_names: Array[String] = []
		for iid: String in iu.get("items", []):
			eq_names.append(str(GameData.get_item(iid)["name"]))
		insp_items.text = "장비(%d/3): %s" % [eq_names.size(), (", ".join(eq_names) if not eq_names.is_empty() else "없음")]
		insp_branch.text = GameData.get_branch_preview(str(iu["id"]))
		var abs_on := bool(state.get("absorb_mode", false))
		btn_absorb_one.text = "✂️ 대기석 클릭!(취소)" if abs_on else "✂️ 덧접기"
		_style_btn(btn_absorb_one, Color("#f4c2c2") if abs_on else Color("#f7dfba"))
		var can_abs := (ph == "deploy" or ph == "claw")
		btn_absorb_one.disabled = not can_abs
		btn_absorb_all.disabled = not can_abs

func show_shop(coins: int, offers: Array[Dictionary], reroll_cost: int = 10) -> void:
	shop_overlay.visible = true
	shop_coin_lbl.text = "🔧 밤의 종이 공방 — 보유 🪙 %d (❄️ 잠금 시 다음 웨이브 유지)" % coins
	btn_shop_reroll.text = "🔄 상점 리롤 (%d🪙)" % reroll_cost
	btn_shop_reroll.disabled = coins < reroll_cost
	for c in shop_items_box.get_children():
		c.queue_free()
	for i in range(offers.size()):
		var o: Dictionary = offers[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = "%s (%d🪙) — %s" % [o["title"], int(o["cost"]), o["desc"]]
		btn.disabled = coins < int(o["cost"])
		_style_btn(btn, COL_CARD)
		var idx := i
		btn.pressed.connect(func(): shop_buy_pressed.emit(idx))
		var fbtn := Button.new()
		var is_frz := bool(o.get("frozen", false))
		fbtn.text = "❄️잠금됨" if is_frz else "❄️잠금"
		_style_btn(fbtn, Color("#cbe9f7") if is_frz else COL_KRAFT, COL_INK, COL_BLUE if is_frz else COL_BORDER)
		fbtn.pressed.connect(func(): shop_freeze_toggled.emit(idx))
		row.add_child(btn); row.add_child(fbtn)
		shop_items_box.add_child(row)

func hide_shop() -> void:
	shop_overlay.visible = false

func show_end(won: bool, wave: int) -> void:
	end_overlay.visible = true
	end_title_lbl.text = "🏆 오리가미 공방을 지켜냈습니다!" if won else "💀 파쇄단이 공방을 철거했습니다..."
	end_desc_lbl.text = "3D 물리 집게 & 페이퍼크래프트 영웅들과 파쇄단을 막아냈습니다!" if won else ("웨이브 %d에서 패배했습니다." % wave)

func update_dps_meter(rows: Array[Dictionary]) -> void:
	if dps_list == null:
		return
	for c in dps_list.get_children():
		c.queue_free()
	if rows.is_empty():
		dps_list.add_child(_make_ink_label("교전 대기 중...", COL_INK_MUTED))
		return
	for i: int in range(rows.size()):
		var r: Dictionary = rows[i]
		var pct := float(r.get("pct", 0.0))
		var row_box := VBoxContainer.new()
		row_box.add_theme_constant_override("separation", 1)
		var txt := "%d. %s%s  %d (%.0f%%)" % [i + 1, "★".repeat(int(r["star"])), str(r["name"]), int(r["dmg"]), pct * 100.0]
		row_box.add_child(_make_ink_label(txt, COL_INK if i == 0 else COL_INK_MUTED))
		var bar := ProgressBar.new()
		bar.max_value = 100.0
		bar.value = clampf(pct * 100.0, 2.0, 100.0)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 7)
		var bg := StyleBoxFlat.new(); bg.bg_color = Color("#e3d5bc"); bg.set_corner_radius_all(3)
		var fg := StyleBoxFlat.new()
		fg.bg_color = COL_RED if i == 0 else (COL_GOLD if i == 1 else COL_TEAL)
		fg.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		row_box.add_child(bar)
		dps_list.add_child(row_box)
