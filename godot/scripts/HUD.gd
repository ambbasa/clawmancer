class_name HUD
extends CanvasLayer

# 100% Handcrafted Papercraft Workshop UI (Cream Cardstock, Kraft Clipboard, Ink Borders, Paper Shadows)

signal shake_pressed()
signal reroll_pressed()
signal skip_claw_pressed()
signal start_battle_pressed()
signal cam_mode_pressed()
signal chapter_theme_pressed()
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
signal bench_drag_started(uid: int)
signal bench_hover_changed(uid: int)
signal inspector_closed()
signal evolution_chosen(choice_id: String)
signal core_chosen(core_id: String)
signal item_equip_pressed(item_idx: int)
signal shop_freeze_toggled(item_idx: int)
signal shop_reroll_pressed()
signal drop_claw_pressed()
signal side_view_pressed()
signal pusher_nudge_pressed()
signal unit_return_bench_pressed(uid: int)
signal unit_sell_pressed(uid: int)
signal auto_deploy_pressed()
signal hub_opened()
signal hub_rune_upgrade(rune_id: String)
signal hub_gacha_pull()
signal hub_essence_fuse()
signal hub_quest_claim(quest_id: String)
signal hub_glory_buy(offer_id: String)
signal outcome_continue_pressed()
signal claw_head_selected(head_id: String)
signal menu_pressed()
signal title_new_run_pressed()
signal title_continue_pressed()
signal pause_resume_pressed()
signal settings_changed(muted: bool, bgm_vol: float, sfx_vol: float, reduce_motion: bool)
signal cam_zone_selected(zone: String)
signal guide_dismissed()
signal early_call_pressed()

const COL_CREAM := Color("#f5ecd9")
const COL_KRAFT := Color("#e7d7ba")
const COL_CARD := Color("#fbf5e8")
const COL_INK := Color("#2e1e14")
const COL_INK_MUTED := Color("#5c4434")
const COL_BORDER := Color("#3f2a1d")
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
var lbl_prism_pity: Label
var prism_pity_bar: ProgressBar
var head_btns: Dictionary = {}
var lbl_caption: Label
var lbl_boss: Label

var btn_cam: Button
var btn_chapter: Button
var btn_right_toggle: Button
var right_panel: PanelContainer
var _right_panel_manual := false
var bottom_quick_bar: PanelContainer
var bottom_bench_row: HBoxContainer
var btn_quick_phase: Button
var btn_side_quick: Button
var btn_pusher_nudge: Button
var btn_early_call: Button
var lbl_squad_prog: Label
var _q_sig := ""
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
var btn_return_bench: Button
var btn_sell_unit: Button
var btn_auto_deploy: Button
var drag_ghost_panel: PanelContainer
var drag_ghost_lbl: Label
var boss_bar_panel: PanelContainer
var boss_bar_title: Label
var boss_bar_prog: ProgressBar
var boss_bar_hp_lbl: Label
var _insp_uid := -1

var shop_overlay: ShopModal
var end_overlay: ColorRect
var end_title_lbl: Label
var end_desc_lbl: Label
var evo_overlay: ColorRect
var evo_title_lbl: Label
var evo_choices_box: VBoxContainer
var core_overlay: ColorRect
var core_choices_box: VBoxContainer
var menu_overlay: TitlePauseModal

var _caption_panel: PanelContainer
var _boss_panel: PanelContainer
var _caption_t := 0.0
var _ribbon_root: Control
var _ribbon_title: Label
var _ribbon_sub: Label
var _ribbon_t: float = 0.0
var _chain_panel: PanelContainer
var _chain_lbl: Label
var _chain_t: float = 0.0
var _target_tag_panel: PanelContainer
var _target_tag_lbl: Label
var _fever_box: HBoxContainer
var _fever_bar: ProgressBar
var _guide_panel: PanelContainer
var _guide_lbls: Array[Label] = []
var _cam_zone_bar: PanelContainer
var _cam_zone_btns: Dictionary = {}
var _nudge_pulse_on: bool = false
var _nudge_pulse_t: float = 0.0
var _guide_prev_done: Array[bool] = [false, false, false]
var _guide_complete_banner_shown: bool = false
var _cam_zone_tweens: Dictionary = {}
var _fever_lbl: Label
var _btn_claw_drop_quick: Button
var _focus_vignette: ColorRect
var lbl_wave_rule: Label
var dps_panel: PanelContainer
var dps_list: VBoxContainer
var lbl_meta: Label
var btn_hub: Button
var hub_overlay: WorkshopHubModal
var _last_meta: MetaState = null

var outcome_overlay: ColorRect
var outcome_title_lbl: Label
var outcome_stars_lbl: Label
var outcome_body_lbl: Label

var _ui_tex: Dictionary = {}
var _btn_sb_cache: Dictionary = {}
var _bench_sig := ""
var _junk_sig := ""
var _item_sig := ""
var show_touch_pad := false
var btn_pad: Button
var touch_bar: HBoxContainer
var joy_pad: Panel
var joy_knob: Control
var joy_vec := Vector2.ZERO
var _joy_touch_idx := -1

func _ready() -> void:
	show_touch_pad = false
	_build_ui()

func _get_ui_tex(name: String) -> Texture2D:
	if _ui_tex.has(name):
		return _ui_tex[name]
	var path := "res://assets/ui/%s.png" % name
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = ResourceLoader.load(path) as Texture2D
	_ui_tex[name] = t
	return t

func _style_paper(bg: Color, border: Color = COL_BORDER, radius: int = 10, pad: int = 10, shadow: int = 4) -> StyleBox:
	var is_kraft := (bg == COL_KRAFT or (bg.r < 0.92 and bg.g < 0.87))
	var base_c := Color("#fff5e6") if is_kraft else (Color("#fffcf6") if (bg == COL_CREAM or bg == COL_CARD) else bg)
	var fb := StyleBoxFlat.new()
	fb.bg_color = base_c
	fb.border_color = border.lerp(Color("#d99a4e"), 0.35) if is_kraft else Color("#d8ccb8")
	fb.border_width_left = 2
	fb.border_width_right = 2
	fb.border_width_top = 2
	fb.border_width_bottom = 5
	fb.set_corner_radius_all(maxi(radius, 8))
	fb.shadow_color = Color(0.14, 0.10, 0.06, 0.18)
	fb.shadow_size = shadow
	fb.shadow_offset = Vector2(0, 3)
	fb.content_margin_left = pad + 4
	fb.content_margin_right = pad + 4
	fb.content_margin_top = pad + 2
	fb.content_margin_bottom = pad + 2
	return fb

func _style_paper_slim(bg: Color, pad_x: int = 12, pad_y: int = 5) -> StyleBox:
	var fb := _style_paper(bg, COL_BORDER, 9, pad_y, 3) as StyleBoxFlat
	fb.content_margin_left = pad_x
	fb.content_margin_right = pad_x
	fb.content_margin_top = pad_y
	fb.content_margin_bottom = pad_y
	return fb

func animate_paper_open(ctrl: Control) -> void:
	if ctrl == null:
		return
	ctrl.modulate.a = 0.0
	ctrl.scale = Vector2(0.95, 0.95)
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.14)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.17)

func _pick_btn_tex_name(bg: Color) -> String:
	if bg == COL_RED or (bg.r > 0.78 and bg.g < 0.50 and bg.b < 0.50):
		return "ui_btn_red"
	if bg == COL_TEAL or bg == COL_BLUE or (bg.g > 0.42 and bg.b > 0.45 and bg.r < 0.45):
		return "ui_btn_teal"
	if bg == COL_GOLD or (bg.r > 0.85 and bg.g > 0.65 and bg.b < 0.55):
		return "ui_btn_gold"
	return "ui_btn_cream"

func _make_btn_sb(tex: Texture2D, tint: Color, pad_v: int = 6, pressed_shift: int = 0) -> StyleBoxTexture:
	var key := "%d_%s_%d_%d" % [tex.get_instance_id(), tint.to_html(true), pad_v, pressed_shift]
	if _btn_sb_cache.has(key):
		return _btn_sb_cache[key] as StyleBoxTexture
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 12
	sb.texture_margin_right = 12
	sb.texture_margin_top = 8
	sb.texture_margin_bottom = 8
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = pad_v + pressed_shift
	sb.content_margin_bottom = maxi(2, pad_v - pressed_shift)
	sb.modulate_color = tint
	_btn_sb_cache[key] = sb
	return sb

func _style_btn(btn: Button, bg: Color = COL_CARD, txt_col: Color = COL_INK, border: Color = COL_BORDER) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	var tname := _pick_btn_tex_name(bg)
	var is_dark_btn := (tname == "ui_btn_red" or tname == "ui_btn_teal")
	var final_txt := Color("#fffaf0") if is_dark_btn else txt_col
	btn.add_theme_color_override("font_color", final_txt)
	btn.add_theme_color_override("font_hover_color", final_txt)
	btn.add_theme_color_override("font_pressed_color", final_txt)
	btn.add_theme_color_override("font_disabled_color", Color(final_txt.r, final_txt.g, final_txt.b, 0.45))
	if is_dark_btn:
		btn.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.04, 0.85))
		btn.add_theme_constant_override("outline_size", 3)
	# 3D Beveled Toy Arcade Pushable Button
	var toy_bg := Color("#e63946") if tname == "ui_btn_red" else (Color("#2a9d8f") if tname == "ui_btn_teal" else (Color("#ffca3a") if tname == "ui_btn_gold" else Color("#fff9ee")))
	var toy_bdr := toy_bg.darkened(0.28)
	var _mk_bevel := func(c: Color, b_bot: int, pad_top: int, sh_sz: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.border_color = toy_bdr
		sb.border_width_left = 2
		sb.border_width_right = 2
		sb.border_width_top = 2
		sb.border_width_bottom = b_bot
		sb.set_corner_radius_all(10)
		sb.shadow_color = Color(0.12, 0.08, 0.04, 0.22)
		sb.shadow_size = sh_sz
		sb.shadow_offset = Vector2(0, 2)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = pad_top
		sb.content_margin_bottom = maxi(3, 8 - pad_top)
		return sb
	btn.add_theme_stylebox_override("normal", _mk_bevel.call(toy_bg, 5, 6, 3))
	btn.add_theme_stylebox_override("hover", _mk_bevel.call(toy_bg.lightened(0.08), 5, 6, 4))
	btn.add_theme_stylebox_override("pressed", _mk_bevel.call(toy_bg.darkened(0.10), 2, 8, 1))
	btn.add_theme_stylebox_override("disabled", _mk_bevel.call(Color("#cfc8be"), 3, 6, 0))

func _make_ink_label(txt: String, col: Color = COL_INK, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
	return l

func _build_ui() -> void:
	# 1. Concept-Art Floating Arcade Top HUD (NO full-width white bar!)
	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 58
	top.add_theme_constant_override("margin_left", 14)
	top.add_theme_constant_override("margin_right", 14)
	top.add_theme_constant_override("margin_top", 10)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 8)
	th.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(th)

	# Top-Left: Concept-Art Gold Coin Pill (240G) + Compact HP/Claw Tag
	var coin_pill := PanelContainer.new()
	var coin_sb := StyleBoxFlat.new()
	coin_sb.bg_color = Color("#fff8e6")
	coin_sb.border_color = Color("#d4962a")
	coin_sb.set_border_width_all(3)
	coin_sb.border_width_bottom = 5
	coin_sb.set_corner_radius_all(18)
	coin_sb.content_margin_left = 12; coin_sb.content_margin_right = 14
	coin_sb.content_margin_top = 4; coin_sb.content_margin_bottom = 4
	coin_sb.shadow_color = Color(0.12, 0.07, 0.03, 0.30); coin_sb.shadow_size = 5
	coin_pill.add_theme_stylebox_override("panel", coin_sb)
	th.add_child(coin_pill)
	var coin_h := HBoxContainer.new()
	coin_h.add_theme_constant_override("separation", 8)
	coin_pill.add_child(coin_h)
	var coin_dot := PanelContainer.new()
	var dot_sb := StyleBoxFlat.new()
	dot_sb.bg_color = Color("#f6bd36"); dot_sb.border_color = Color("#b87414"); dot_sb.set_border_width_all(2); dot_sb.set_corner_radius_all(12)
	dot_sb.content_margin_left = 7; dot_sb.content_margin_right = 7; dot_sb.content_margin_top = 1; dot_sb.content_margin_bottom = 1
	coin_dot.add_theme_stylebox_override("panel", dot_sb)
	var dot_l := _make_ink_label("G", Color("#6b3b06")); dot_l.add_theme_font_size_override("font_size", 13)
	coin_dot.add_child(dot_l)
	coin_h.add_child(coin_dot)
	lbl_coin = _make_ink_label("45G", Color("#5e3508")); lbl_coin.add_theme_font_size_override("font_size", 16); coin_h.add_child(lbl_coin)
	lbl_hp = _make_ink_label("HP 3/3", Color("#b82924")); lbl_hp.add_theme_font_size_override("font_size", 13); coin_h.add_child(lbl_hp)
	lbl_claw = _make_ink_label("Lv.1", COL_INK_MUTED); lbl_claw.add_theme_font_size_override("font_size", 12); coin_h.add_child(lbl_claw)
	lbl_phase = _make_ink_label("뽑기", Color("#175e57")); lbl_phase.visible = false; coin_h.add_child(lbl_phase)
	lbl_meta = _make_ink_label("장인 Lv.1", Color("#3b281c")); lbl_meta.visible = false; coin_h.add_child(lbl_meta)

	var spacer_l := Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	th.add_child(spacer_l)

	# Top-Center: Concept-Art Candy-Red & Gold ★ WAVE ★ Pill Badge
	var wave_pill := PanelContainer.new()
	var wave_sb := StyleBoxFlat.new()
	wave_sb.bg_color = Color("#cf2c36")
	wave_sb.border_color = Color("#f5c242")
	wave_sb.set_border_width_all(3)
	wave_sb.border_width_bottom = 5
	wave_sb.set_corner_radius_all(20)
	wave_sb.content_margin_left = 18; wave_sb.content_margin_right = 18
	wave_sb.content_margin_top = 5; wave_sb.content_margin_bottom = 5
	wave_sb.shadow_color = Color(0.10, 0.05, 0.03, 0.35); wave_sb.shadow_size = 6
	wave_pill.add_theme_stylebox_override("panel", wave_sb)
	th.add_child(wave_pill)
	lbl_wave = _make_ink_label("★ WAVE 1-1 ★", Color("#fff9ea"))
	lbl_wave.add_theme_font_size_override("font_size", 16)
	lbl_wave.add_theme_color_override("font_outline_color", Color("#5e1418"))
	lbl_wave.add_theme_constant_override("outline_size", 3)
	wave_pill.add_child(lbl_wave)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	th.add_child(spacer)

	btn_hub = Button.new(); btn_hub.text = "공방 성장"
	_style_btn(btn_hub, COL_GOLD, COL_INK)
	btn_hub.pressed.connect(func(): hub_opened.emit())
	th.add_child(btn_hub)

	btn_pad = Button.new(); btn_pad.text = "패드:ON" if show_touch_pad else "패드:OFF"
	_style_btn(btn_pad, COL_CARD)
	btn_pad.pressed.connect(func(): set_touch_pad(not show_touch_pad))
	btn_pad.visible = false
	th.add_child(btn_pad)

	btn_feel = Button.new(); btn_feel.text = "연출:강"
	_style_btn(btn_feel, COL_CARD)
	btn_feel.pressed.connect(func(): feel_mode_pressed.emit())
	btn_feel.visible = false
	th.add_child(btn_feel)

	btn_cam = Button.new(); btn_cam.text = "시점:정면"
	_style_btn(btn_cam, COL_CARD)
	btn_cam.pressed.connect(func(): cam_mode_pressed.emit())
	btn_cam.visible = false
	th.add_child(btn_cam)

	btn_chapter = Button.new(); btn_chapter.text = "맵:1막 공방"
	_style_btn(btn_chapter, COL_TEAL, Color.WHITE)
	btn_chapter.pressed.connect(func(): chapter_theme_pressed.emit())
	btn_chapter.visible = false
	th.add_child(btn_chapter)

	btn_right_toggle = Button.new(); btn_right_toggle.text = "공방/가방"
	_style_btn(btn_right_toggle, COL_CARD)
	btn_right_toggle.pressed.connect(func():
		_right_panel_manual = not _right_panel_manual
		if right_panel != null:
			right_panel.visible = _right_panel_manual)
	th.add_child(btn_right_toggle)

	btn_speed = Button.new(); btn_speed.text = "1x 배속"
	_style_btn(btn_speed, COL_CARD)
	btn_speed.pressed.connect(func(): speed_pressed.emit())
	th.add_child(btn_speed)

	btn_mute = Button.new(); btn_mute.text = "소리 ON"
	_style_btn(btn_mute, COL_CARD)
	btn_mute.pressed.connect(func(): mute_pressed.emit())
	btn_mute.visible = false
	th.add_child(btn_mute)

	var btn_menu := Button.new(); btn_menu.text = "메뉴"
	_style_btn(btn_menu, COL_BLUE, Color.WHITE)
	btn_menu.pressed.connect(func(): menu_pressed.emit())
	th.add_child(btn_menu)

	var btn_rst := Button.new(); btn_rst.text = "새 런"
	_style_btn(btn_rst, COL_RED, Color.WHITE)
	btn_rst.pressed.connect(func(): restart_pressed.emit())
	btn_rst.visible = false
	th.add_child(btn_rst)

	# 2. Paper Tape Caption Toast
	_caption_panel = PanelContainer.new()
	_caption_panel.add_theme_stylebox_override("panel", _style_paper_slim(Color("#fff6dc"), 14, 5))
	_caption_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_caption_panel.offset_top = 64
	_caption_panel.offset_left = -280
	_caption_panel.offset_right = 280
	_caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_panel.visible = false
	add_child(_caption_panel)

	lbl_caption = _make_ink_label("", COL_INK)
	lbl_caption.add_theme_font_size_override("font_size", 13)
	lbl_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_panel.add_child(lbl_caption)

	# 2B. Subtle Warm Edge Focus Vignette during Claw Phase (mouse_filter IGNORE)
	_focus_vignette = ColorRect.new()
	_focus_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_focus_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_vignette.color = Color(0.10, 0.06, 0.03, 0.14)
	_focus_vignette.visible = false
	add_child(_focus_vignette)
	move_child(_focus_vignette, 0)

	# 2C. Papercraft Celebration Ribbon Banner (DOUBLE GRAB!, PERFECT CLAMP!, GOLDEN FEVER!)
	_ribbon_root = Control.new()
	_ribbon_root.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_ribbon_root.offset_left = -240
	_ribbon_root.offset_right = 240
	_ribbon_root.offset_top = 56
	_ribbon_root.offset_bottom = 206
	_ribbon_root.pivot_offset = Vector2(240, 75)
	_ribbon_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon_root.visible = false
	add_child(_ribbon_root)

	var r_tex_rect := TextureRect.new()
	r_tex_rect.texture = load("res://assets/pc_v2/banner_ribbon_crimson.png") as Texture2D
	r_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	r_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon_root.add_child(r_tex_rect)

	_ribbon_title = _make_ink_label("DOUBLE GRAB!", Color("#fff4cc"))
	_ribbon_title.add_theme_font_size_override("font_size", 28)
	_ribbon_title.add_theme_color_override("font_outline_color", Color("#3a120c"))
	_ribbon_title.add_theme_constant_override("outline_size", 7)
	_ribbon_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ribbon_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ribbon_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ribbon_title.offset_top = -14
	_ribbon_title.offset_bottom = -14
	_ribbon_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon_root.add_child(_ribbon_title)

	_ribbon_sub = _make_ink_label("", Color("#ffe7a6"))
	_ribbon_sub.add_theme_font_size_override("font_size", 13)
	_ribbon_sub.add_theme_color_override("font_outline_color", Color("#2b170d"))
	_ribbon_sub.add_theme_constant_override("outline_size", 4)
	_ribbon_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ribbon_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_ribbon_sub.offset_left = -200
	_ribbon_sub.offset_right = 200
	_ribbon_sub.offset_top = -22
	_ribbon_sub.offset_bottom = 4
	_ribbon_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon_root.add_child(_ribbon_sub)

	# 2D. Pusher Chain Combo Badge (CHAIN x2, x3, x4!)
	_chain_panel = PanelContainer.new()
	_chain_panel.add_theme_stylebox_override("panel", _style_paper_slim(Color("#fff2cc"), 16, 6))
	_chain_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_chain_panel.offset_left = 26
	_chain_panel.offset_right = 216
	_chain_panel.offset_top = -132
	_chain_panel.offset_bottom = -82
	_chain_panel.pivot_offset = Vector2(95, 25)
	_chain_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chain_panel.visible = false
	add_child(_chain_panel)
	_chain_lbl = _make_ink_label("CHAIN ×2!", Color("#b83024"))
	_chain_lbl.add_theme_font_size_override("font_size", 20)
	_chain_lbl.add_theme_color_override("font_outline_color", Color("#fff7de"))
	_chain_lbl.add_theme_constant_override("outline_size", 4)
	_chain_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chain_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chain_panel.add_child(_chain_lbl)

	# 2E. Hanging Parchment Target Prize Tag beside Claw Cabinet
	_target_tag_panel = PanelContainer.new()
	_target_tag_panel.add_theme_stylebox_override("panel", _style_paper_slim(Color("#f7ebd0"), 14, 7))
	_target_tag_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_target_tag_panel.offset_left = 18
	_target_tag_panel.offset_top = 64
	_target_tag_panel.offset_right = 238
	_target_tag_panel.offset_bottom = 114
	_target_tag_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_tag_panel.visible = false
	add_child(_target_tag_panel)
	_target_tag_lbl = _make_ink_label("", COL_INK)
	_target_tag_lbl.add_theme_font_size_override("font_size", 13)
	_target_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_tag_panel.add_child(_target_tag_lbl)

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
	lbl_boss.visible = false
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
	hint_p.visible = false

	# 4b. Handcrafted Papercraft Mobile Arcade Controls (Textured Joypad + Big Gold DROP + Teal Side View)
	touch_bar = HBoxContainer.new()
	touch_bar.add_theme_constant_override("separation", 10)
	touch_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	touch_bar.offset_left = 12
	touch_bar.offset_top = -146
	touch_bar.offset_bottom = -12
	touch_bar.offset_right = 286
	touch_bar.visible = false
	add_child(touch_bar)

	joy_pad = Panel.new()
	joy_pad.custom_minimum_size = Vector2(106, 106)
	var empty_sb := StyleBoxEmpty.new()
	joy_pad.add_theme_stylebox_override("panel", empty_sb)
	joy_pad.mouse_filter = Control.MOUSE_FILTER_STOP
	joy_pad.gui_input.connect(_on_joy_pad_gui_input)
	touch_bar.add_child(joy_pad)

	var joy_bg := TextureRect.new()
	joy_bg.texture = _get_ui_tex("ui_joy_base")
	joy_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	joy_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	joy_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	joy_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_pad.add_child(joy_bg)

	var knob_tr := TextureRect.new()
	knob_tr.texture = _get_ui_tex("ui_joy_knob")
	knob_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	knob_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	knob_tr.custom_minimum_size = Vector2(46, 46)
	knob_tr.size = Vector2(46, 46)
	knob_tr.position = Vector2(34, 34)
	knob_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_pad.add_child(knob_tr)
	joy_knob = knob_tr

	var tcol := VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 8)
	touch_bar.add_child(tcol)

	var btn_drop := Button.new()
	btn_drop.text = "▼ 집게 내리기"
	btn_drop.custom_minimum_size = Vector2(142, 56)
	_style_btn(btn_drop, COL_GOLD, COL_INK)
	btn_drop.pressed.connect(func(): drop_claw_pressed.emit())
	tcol.add_child(btn_drop)

	var btn_side := Button.new()
	btn_side.text = "◀ 정면 / 측면"
	btn_side.custom_minimum_size = Vector2(142, 44)
	_style_btn(btn_side, COL_TEAL, Color.WHITE)
	btn_side.pressed.connect(func(): side_view_pressed.emit())
	tcol.add_child(btn_side)

	# 4B. Compact Bottom-Center Bench & Phase Bar (visible when Right Panel is closed!)
	bottom_quick_bar = PanelContainer.new()
	bottom_quick_bar.add_theme_stylebox_override("panel", _style_paper_slim(Color(0.97, 0.94, 0.87, 0.95), 18, 5))
	bottom_quick_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom_quick_bar.offset_left = -430
	bottom_quick_bar.offset_right = 430
	bottom_quick_bar.offset_top = -62
	bottom_quick_bar.offset_bottom = -8
	add_child(bottom_quick_bar)
	var qh := HBoxContainer.new()
	qh.add_theme_constant_override("separation", 6)
	bottom_quick_bar.add_child(qh)
	bottom_bench_row = HBoxContainer.new()
	bottom_bench_row.add_theme_constant_override("separation", 4)
	bottom_bench_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qh.add_child(bottom_bench_row)

	# Focused Claw Phase Brass Fever Gauge Bar
	_fever_box = HBoxContainer.new()
	_fever_box.add_theme_constant_override("separation", 8)
	_fever_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fever_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_fever_box.visible = false
	qh.add_child(_fever_box)

	_fever_lbl = _make_ink_label("피버 0%", Color("#784815"))
	_fever_lbl.add_theme_font_size_override("font_size", 13)
	_fever_box.add_child(_fever_lbl)

	_fever_bar = ProgressBar.new()
	_fever_bar.min_value = 0.0
	_fever_bar.max_value = 100.0
	_fever_bar.value = 0.0
	_fever_bar.show_percentage = false
	_fever_bar.custom_minimum_size = Vector2(210, 20)
	_fever_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fever_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fbg := StyleBoxFlat.new()
	fbg.bg_color = Color("#4a331d")
	fbg.border_color = Color("#8f672b")
	fbg.set_border_width_all(2)
	fbg.set_corner_radius_all(6)
	var ffill := StyleBoxFlat.new()
	ffill.bg_color = Color("#e8a832")
	ffill.set_corner_radius_all(4)
	_fever_bar.add_theme_stylebox_override("background", fbg)
	_fever_bar.add_theme_stylebox_override("fill", ffill)
	_fever_box.add_child(_fever_bar)

	_btn_claw_drop_quick = Button.new()
	_btn_claw_drop_quick.text = "집게 내리기"
	_btn_claw_drop_quick.custom_minimum_size = Vector2(114, 42)
	_style_btn(_btn_claw_drop_quick, COL_GOLD, Color("#241409"))
	_btn_claw_drop_quick.pressed.connect(func(): drop_claw_pressed.emit())
	_btn_claw_drop_quick.visible = false
	qh.add_child(_btn_claw_drop_quick)
	btn_quick_phase = Button.new()
	btn_quick_phase.text = "배치로 ▶"
	btn_quick_phase.custom_minimum_size = Vector2(118, 42)
	_style_btn(btn_quick_phase, COL_TEAL, Color.WHITE)
	btn_quick_phase.pressed.connect(func():
		if btn_skip_claw != null and claw_box.visible:
			skip_claw_pressed.emit()
		elif btn_start_battle != null and deploy_box.visible:
			start_battle_pressed.emit())
	btn_auto_deploy = Button.new()
	btn_auto_deploy.text = "자동 배치"
	btn_auto_deploy.custom_minimum_size = Vector2(92, 42)
	_style_btn(btn_auto_deploy, Color("#d4edda"), Color("#1b4d3e"), COL_TEAL)
	btn_auto_deploy.pressed.connect(func(): auto_deploy_pressed.emit())
	btn_auto_deploy.visible = false
	qh.add_child(btn_auto_deploy)

	btn_side_quick = Button.new()
	btn_side_quick.text = "측면 조준"
	btn_side_quick.custom_minimum_size = Vector2(92, 42)
	_style_btn(btn_side_quick, COL_CARD, COL_INK)
	btn_side_quick.pressed.connect(func(): side_view_pressed.emit())
	qh.add_child(btn_side_quick)

	btn_pusher_nudge = Button.new()
	btn_pusher_nudge.text = "푸셔 강타!"
	btn_pusher_nudge.custom_minimum_size = Vector2(118, 42)
	_style_btn(btn_pusher_nudge, COL_GOLD, COL_INK)
	btn_pusher_nudge.pressed.connect(func(): pusher_nudge_pressed.emit())

	# Pillar 1: Wave 1 Non-Blocking Interactive Coach Guide Card (Top-Left)
	_guide_panel = PanelContainer.new()
	_guide_panel.add_theme_stylebox_override("panel", _style_paper(COL_CREAM, COL_GOLD, 8, 8, 4))
	_guide_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_guide_panel.offset_left = 14
	_guide_panel.offset_top = 56
	_guide_panel.offset_right = 326
	_guide_panel.offset_bottom = 176
	_guide_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_guide_panel.visible = false
	add_child(_guide_panel)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 4)
	_guide_panel.add_child(gv)
	var gh := HBoxContainer.new()
	gv.add_child(gh)
	var gtitle := _make_ink_label("[가이드] 첫 1분 공방 가이드", Color("#6b3c0a"))
	gtitle.add_theme_font_size_override("font_size", 13)
	gtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gh.add_child(gtitle)
	var gskip := Button.new()
	gskip.text = "닫기"
	gskip.custom_minimum_size = Vector2(48, 24)
	_style_btn(gskip, COL_CARD, COL_INK_MUTED)
	gskip.pressed.connect(func(): guide_dismissed.emit())
	gh.add_child(gskip)
	_guide_lbls.clear()
	for step_txt in [
		"[ ] 1. 집게 조준 & 내리기 (WASD / 스페이스)",
		"[ ] 2. 영웅 배치 또는 자동 배치 (배치로 ▶)",
		"[ ] 3. 전투 시작 & 푸셔 연쇄·강타 발동!"
	]:
		var sl := _make_ink_label(step_txt, COL_INK, true)
		sl.add_theme_font_size_override("font_size", 12)
		gv.add_child(sl)
		_guide_lbls.append(sl)

	# Pillar 2: 4-Zone Quick Camera Focus Pills (Top-Right below header)
	_cam_zone_bar = PanelContainer.new()
	_cam_zone_bar.add_theme_stylebox_override("panel", _style_paper_slim(COL_CREAM, 6, 4))
	_cam_zone_bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_cam_zone_bar.offset_left = -312
	_cam_zone_bar.offset_right = -14
	_cam_zone_bar.offset_top = 54
	_cam_zone_bar.offset_bottom = 90
	add_child(_cam_zone_bar)
	var czh := HBoxContainer.new()
	czh.add_theme_constant_override("separation", 4)
	_cam_zone_bar.add_child(czh)
	_cam_zone_btns.clear()
	for zd in [
		{"id": "all", "label": "1:전체"},
		{"id": "claw", "label": "2:뽑기"},
		{"id": "pusher", "label": "3:푸셔"},
		{"id": "battle", "label": "4:전투"},
	]:
		var zb := Button.new()
		zb.text = str(zd["label"])
		zb.custom_minimum_size = Vector2(68, 26)
		zb.add_theme_font_size_override("font_size", 12)
		_style_btn(zb, COL_CARD, COL_INK)
		var zid := str(zd["id"])
		zb.pressed.connect(func():
			_pop_paper_tab(zb)
			cam_zone_selected.emit(zid))
		czh.add_child(zb)
		_cam_zone_btns[zid] = zb
	lbl_squad_prog = _make_ink_label("", COL_INK)
	lbl_squad_prog.add_theme_font_size_override("font_size", 12)
	lbl_squad_prog.visible = false
	qh.add_child(lbl_squad_prog)

	btn_early_call = Button.new()
	btn_early_call.text = "다음 편대 +5G"
	btn_early_call.custom_minimum_size = Vector2(126, 42)
	_style_btn(btn_early_call, Color("#d4edda"), Color("#1b4d3e"), COL_TEAL)
	btn_early_call.pressed.connect(func(): early_call_pressed.emit())
	btn_early_call.visible = false
	qh.add_child(btn_early_call)

	btn_pusher_nudge.visible = false
	qh.add_child(btn_pusher_nudge)

	qh.add_child(btn_quick_phase)

	# 5. Right Kraft Clipboard Side Panel (Closed by default! Opens on unit click or toggle)
	var side := PanelContainer.new()
	right_panel = side
	side.visible = false
	side.add_theme_stylebox_override("panel", _style_paper(COL_CREAM, COL_BORDER, 0, 8, 6))
	side.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -286
	side.offset_top = 52
	side.offset_bottom = -68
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
	var pl := _make_ink_label("오리가미 뽑기 공방", COL_INK); pl.add_theme_font_size_override("font_size", 15)
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_timer = _make_ink_label("45.0s", COL_RED); lbl_timer.add_theme_font_size_override("font_size", 15)
	var btn_close_right := Button.new(); btn_close_right.text = "닫기"; btn_close_right.custom_minimum_size = Vector2(58, 36)
	_style_btn(btn_close_right, COL_CREAM)
	btn_close_right.pressed.connect(func():
		_right_panel_manual = false
		if right_panel != null:
			right_panel.visible = false
		inspector_closed.emit())
	phase_row.add_child(pl); phase_row.add_child(lbl_timer); phase_row.add_child(btn_close_right)
	sv.add_child(phase_row)

	claw_box = VBoxContainer.new()
	claw_box.add_theme_constant_override("separation", 5)
	lbl_grabs = _make_ink_label("크레딧 뽑기 진행 중", COL_INK_MUTED)
	claw_box.add_child(lbl_grabs)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 6)
	btn_shake = Button.new(); btn_shake.text = "흔들기(R)"; btn_shake.custom_minimum_size = Vector2(0, 38)
	btn_shake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(btn_shake, Color("#f7dfba"))
	btn_shake.pressed.connect(func(): shake_pressed.emit())
	btn_reroll = Button.new(); btn_reroll.text = "리롤(20G)"; btn_reroll.custom_minimum_size = Vector2(0, 38)
	btn_reroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(btn_reroll, Color("#d8ecf0"))
	btn_reroll.pressed.connect(func(): reroll_pressed.emit())
	crow.add_child(btn_shake); crow.add_child(btn_reroll)
	claw_box.add_child(crow)
	btn_skip_claw = Button.new(); btn_skip_claw.text = "커팅매트 배치로 ▶"; btn_skip_claw.custom_minimum_size = Vector2(0, 40)
	_style_btn(btn_skip_claw, COL_TEAL, Color.WHITE)
	btn_skip_claw.pressed.connect(func(): skip_claw_pressed.emit())
	claw_box.add_child(btn_skip_claw)

	# 4-Way Swappable Claw Head Selector (Dungeon Clawler-inspired!)
	claw_box.add_child(_make_ink_label("집게 헤드 교체 (실시간 물리 전환)", COL_INK))
	var hgrid := GridContainer.new()
	hgrid.columns = 2
	hgrid.add_theme_constant_override("h_separation", 4)
	hgrid.add_theme_constant_override("v_separation", 4)
	for hd_def: Dictionary in GameData.CLAW_HEADS:
		var hid: String = str(hd_def["id"])
		var hb := Button.new()
		hb.text = str(hd_def["name"])
		hb.tooltip_text = str(hd_def["desc"])
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_btn(hb, COL_GOLD if hid == "standard" else COL_CARD, COL_INK)
		hb.pressed.connect(func(): claw_head_selected.emit(hid))
		hgrid.add_child(hb)
		head_btns[hid] = hb
	claw_box.add_child(hgrid)

	# 10-Slot Hologram Prism Pity Gauge (Phase 4 Jackpot!)
	lbl_prism_pity = _make_ink_label("프리즘 천장 게이지: 0 / 10", Color("#7a2e61"))
	claw_box.add_child(lbl_prism_pity)
	prism_pity_bar = ProgressBar.new()
	prism_pity_bar.max_value = 10.0
	prism_pity_bar.value = 0.0
	prism_pity_bar.show_percentage = false
	prism_pity_bar.custom_minimum_size = Vector2(0, 10)
	var pbg := StyleBoxFlat.new(); pbg.bg_color = Color("#d9c49c"); pbg.border_color = COL_INK; pbg.set_border_width_all(1); pbg.set_corner_radius_all(3)
	var pfg := StyleBoxFlat.new(); pfg.bg_color = Color("#9b3d7a"); pfg.border_color = Color("#fbf6ea"); pfg.border_width_top = 1; pfg.set_corner_radius_all(3)
	prism_pity_bar.add_theme_stylebox_override("background", pbg)
	prism_pity_bar.add_theme_stylebox_override("fill", pfg)
	claw_box.add_child(prism_pity_bar)
	sv.add_child(claw_box)

	deploy_box = VBoxContainer.new(); deploy_box.visible = false
	deploy_box.add_theme_constant_override("separation", 5)
	lbl_wave_rule = _make_ink_label("다음 스테이지 예고", Color("#8c2d19"), true)
	deploy_box.add_child(lbl_wave_rule)
	var dl := _make_ink_label("대기석 클릭 → 넓은 커팅매트 자유 배치!\n배치된 영웅은 드래그로 전열·후열·측면 이동!", COL_INK_MUTED, true)
	deploy_box.add_child(dl)
	btn_start_battle = Button.new(); btn_start_battle.text = "파쇄단 방어 시작!"; btn_start_battle.custom_minimum_size = Vector2(0, 42)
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
	dv.add_child(_make_ink_label("실시간 피해량 (DPS TOP 5)", COL_INK))
	dps_list = VBoxContainer.new()
	dps_list.add_theme_constant_override("separation", 3)
	dv.add_child(dps_list)
	sv.add_child(battle_box)

	sv.add_child(_make_ink_label("대기석 (최대 9)", COL_INK))
	bench_grid = GridContainer.new(); bench_grid.columns = 3
	bench_grid.add_theme_constant_override("h_separation", 4)
	bench_grid.add_theme_constant_override("v_separation", 4)
	sv.add_child(bench_grid)

	sv.add_child(_make_ink_label("잡동사니 (클릭→덧대기)", COL_INK))
	junk_grid = GridContainer.new(); junk_grid.columns = 3
	junk_grid.add_theme_constant_override("h_separation", 4)
	sv.add_child(junk_grid)

	sv.add_child(_make_ink_label("장비 주머니 (영웅 선택 후 장착)", COL_INK))
	item_grid = GridContainer.new(); item_grid.columns = 2
	item_grid.add_theme_constant_override("h_separation", 4)
	sv.add_child(item_grid)

	core_label = _make_ink_label("코어(0/5): 없음", Color("#8a5808"), true)
	sv.add_child(core_label)
	syn_label = _make_ink_label("진영: 없음", COL_TEAL, true)
	sv.add_child(syn_label)
	relic_label = _make_ink_label("개조/유물: 없음", COL_INK_MUTED, true)
	sv.add_child(relic_label)

	# 6. Floating Papercraft Unit Status Popup (appears near the clicked unit, never opens right panel!)
	insp_panel = PanelContainer.new()
	insp_panel.add_theme_stylebox_override("panel", _style_paper(Color(0.99, 0.96, 0.89, 0.97), COL_BORDER, 10, 10, 4))
	insp_panel.custom_minimum_size = Vector2(310, 0)
	insp_panel.visible = false
	add_child(insp_panel)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 4)
	insp_panel.add_child(iv)
	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 4)
	insp_title = _make_ink_label("", Color("#8c2d19"))
	insp_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_insp_lock = Button.new(); btn_insp_lock.text = "잠금 해제"
	_style_btn(btn_insp_lock, COL_CREAM)
	btn_insp_lock.pressed.connect(func():
		if _insp_uid != -1:
			unit_lock_toggled.emit(_insp_uid))
	var btn_insp_close := Button.new(); btn_insp_close.text = "닫기"
	_style_btn(btn_insp_close, Color("#f4c2c2"), COL_INK)
	btn_insp_close.pressed.connect(func(): inspector_closed.emit())
	ih.add_child(insp_title); ih.add_child(btn_insp_lock); ih.add_child(btn_insp_close)
	iv.add_child(ih)
	insp_stats = _make_ink_label("", COL_INK, true)
	insp_opts = _make_ink_label("", COL_TEAL, true)
	insp_imprint = _make_ink_label("", Color("#a8324c"), true)
	insp_items = _make_ink_label("", COL_BLUE, true)
	insp_branch = _make_ink_label("", Color("#9a650c"), true)
	iv.add_child(insp_stats); iv.add_child(insp_opts); iv.add_child(insp_imprint); iv.add_child(insp_items); iv.add_child(insp_branch)
	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 5)
	btn_absorb_one = Button.new(); btn_absorb_one.text = "덧접기"
	btn_absorb_one.size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn_absorb_one.custom_minimum_size = Vector2(0, 38)
	_style_btn(btn_absorb_one, Color("#f7dfba"))
	btn_absorb_one.pressed.connect(func(): absorb_mode_toggled.emit())
	btn_absorb_all = Button.new(); btn_absorb_all.text = "1성 일괄"
	btn_absorb_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn_absorb_all.custom_minimum_size = Vector2(0, 38)
	_style_btn(btn_absorb_all, Color("#d4edda"), Color("#1b4d3e"))
	btn_absorb_all.pressed.connect(func():
		if _insp_uid != -1:
			absorb_all_pressed.emit(_insp_uid))
	arow.add_child(btn_absorb_one); arow.add_child(btn_absorb_all)
	iv.add_child(arow)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 5)
	btn_return_bench = Button.new(); btn_return_bench.text = "대기석 회수"
	btn_return_bench.size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn_return_bench.custom_minimum_size = Vector2(0, 38)
	_style_btn(btn_return_bench, Color("#e8eef4"), COL_INK, COL_BLUE)
	btn_return_bench.pressed.connect(func():
		if _insp_uid != -1:
			unit_return_bench_pressed.emit(_insp_uid))
	btn_sell_unit = Button.new(); btn_sell_unit.text = "매각 (+6G)"
	btn_sell_unit.size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn_sell_unit.custom_minimum_size = Vector2(0, 38)
	_style_btn(btn_sell_unit, Color("#fde8e4"), Color("#8b1e1e"), COL_RED)
	btn_sell_unit.pressed.connect(func():
		if _insp_uid != -1:
			unit_sell_pressed.emit(_insp_uid))
	brow.add_child(btn_return_bench); brow.add_child(btn_sell_unit)
	iv.add_child(brow)

	# Top-center Dedicated Papercraft Boss HP Bar (warm cream cardstock + terracotta crimson ink)
	boss_bar_panel = PanelContainer.new()
	boss_bar_panel.add_theme_stylebox_override("panel", _style_paper_slim(Color("#f4e4c8"), 14, 6))
	boss_bar_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_bar_panel.offset_left = -255; boss_bar_panel.offset_right = 255
	boss_bar_panel.offset_top = 52; boss_bar_panel.offset_bottom = 104
	boss_bar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_panel.visible = false
	add_child(boss_bar_panel)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_panel.add_child(bv)
	var bh := HBoxContainer.new()
	bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_title = _make_ink_label("★ 보스", Color("#8c1d18"))
	boss_bar_title.add_theme_font_size_override("font_size", 14)
	boss_bar_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_bar_hp_lbl = _make_ink_label("0 / 0", COL_INK)
	boss_bar_hp_lbl.add_theme_font_size_override("font_size", 13)
	bh.add_child(boss_bar_title); bh.add_child(boss_bar_hp_lbl)
	bv.add_child(bh)
	boss_bar_prog = ProgressBar.new()
	boss_bar_prog.custom_minimum_size = Vector2(0, 14)
	boss_bar_prog.show_percentage = false
	boss_bar_prog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bfill := StyleBoxFlat.new()
	bfill.bg_color = Color("#b83a2d")
	bfill.border_color = Color("#fbf6ea")
	bfill.border_width_top = 1
	bfill.set_corner_radius_all(3)
	var bbg := StyleBoxFlat.new()
	bbg.bg_color = Color("#d9c49c")
	bbg.border_color = COL_INK
	bbg.set_border_width_all(1)
	bbg.set_corner_radius_all(3)
	boss_bar_prog.add_theme_stylebox_override("fill", bfill)
	boss_bar_prog.add_theme_stylebox_override("background", bbg)
	bv.add_child(boss_bar_prog)

	# Floating Drag Ghost Card (follows finger/cursor during bench drag)
	drag_ghost_panel = PanelContainer.new()
	drag_ghost_panel.add_theme_stylebox_override("panel", _style_paper(Color(1.0, 0.96, 0.85, 0.92), COL_GOLD, 8, 10, 6))
	drag_ghost_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_ghost_panel.visible = false
	drag_ghost_panel.z_index = 90
	add_child(drag_ghost_panel)
	drag_ghost_lbl = _make_ink_label("", COL_INK)
	drag_ghost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_ghost_panel.add_child(drag_ghost_lbl)

	# 6Z. Concept-Art Bottom-Right Big 3D Red Round SMASH! Arcade Button
	var smash_ring := PanelContainer.new()
	var ring_sb := StyleBoxFlat.new()
	ring_sb.bg_color = Color("#e5ae3c")
	ring_sb.border_color = Color("#9b6414")
	ring_sb.set_border_width_all(3)
	ring_sb.border_width_bottom = 7
	ring_sb.set_corner_radius_all(48)
	ring_sb.content_margin_left = 7; ring_sb.content_margin_right = 7
	ring_sb.content_margin_top = 6; ring_sb.content_margin_bottom = 8
	ring_sb.shadow_color = Color(0.10, 0.05, 0.02, 0.42); ring_sb.shadow_size = 10; ring_sb.shadow_offset = Vector2(0, 5)
	smash_ring.add_theme_stylebox_override("panel", ring_sb)
	smash_ring.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	smash_ring.offset_left = -114
	smash_ring.offset_right = -18
	smash_ring.offset_top = -112
	smash_ring.offset_bottom = -16
	add_child(smash_ring)
	var btn_smash := Button.new()
	btn_smash.text = "SMASH!"
	btn_smash.focus_mode = Control.FOCUS_NONE
	btn_smash.add_theme_font_size_override("font_size", 16)
	btn_smash.add_theme_color_override("font_color", Color("#fffaf0"))
	btn_smash.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn_smash.add_theme_color_override("font_pressed_color", Color("#ffe8b0"))
	btn_smash.add_theme_color_override("font_outline_color", Color("#6b1014"))
	btn_smash.add_theme_constant_override("outline_size", 4)
	var _mk_smash := func(bg: Color, bbot: int) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = bg; s.border_color = Color("#8c161c")
		s.set_border_width_all(2); s.border_width_bottom = bbot; s.set_corner_radius_all(42)
		return s
	btn_smash.add_theme_stylebox_override("normal", _mk_smash.call(Color("#e63338"), 7))
	btn_smash.add_theme_stylebox_override("hover", _mk_smash.call(Color("#f24449"), 7))
	btn_smash.add_theme_stylebox_override("pressed", _mk_smash.call(Color("#bd2226"), 2))
	btn_smash.pressed.connect(func():
		if _btn_claw_drop_quick != null and _btn_claw_drop_quick.visible:
			drop_claw_pressed.emit()
		else:
			pusher_nudge_pressed.emit())
	smash_ring.add_child(btn_smash)

	shop_overlay = ShopModal.new()
	shop_overlay.setup(self)
	shop_overlay.buy_pressed.connect(func(idx: int): shop_buy_pressed.emit(idx))
	shop_overlay.freeze_toggled.connect(func(idx: int): shop_freeze_toggled.emit(idx))
	shop_overlay.reroll_pressed.connect(func(): shop_reroll_pressed.emit())
	shop_overlay.next_pressed.connect(func(): shop_next_pressed.emit())
	add_child(shop_overlay)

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

	hub_overlay = WorkshopHubModal.new()
	hub_overlay.setup(self)
	hub_overlay.rune_upgrade_pressed.connect(func(rid: String): hub_rune_upgrade.emit(rid))
	hub_overlay.gacha_pull_pressed.connect(func(): hub_gacha_pull.emit())
	hub_overlay.essence_fuse_pressed.connect(func(): hub_essence_fuse.emit())
	hub_overlay.quest_claim_pressed.connect(func(qid: String): hub_quest_claim.emit(qid))
	hub_overlay.glory_buy_pressed.connect(func(oid: String): hub_glory_buy.emit(oid))
	add_child(hub_overlay)

	# 11. Post-Stage 3-Star + 4-Track Outcome Modal
	outcome_overlay = ColorRect.new()
	outcome_overlay.color = Color(0.10, 0.08, 0.06, 0.72)
	outcome_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	outcome_overlay.visible = false
	add_child(outcome_overlay)

	var op := PanelContainer.new()
	op.add_theme_stylebox_override("panel", _style_paper(COL_CREAM, COL_BORDER, 8, 18, 8))
	op.set_anchors_preset(Control.PRESET_CENTER)
	op.offset_left = -260; op.offset_right = 260
	op.offset_top = -175; op.offset_bottom = 175
	outcome_overlay.add_child(op)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 10)
	op.add_child(ov)
	outcome_title_lbl = _make_ink_label("스테이지 클리어!", COL_INK); outcome_title_lbl.add_theme_font_size_override("font_size", 19)
	outcome_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outcome_stars_lbl = _make_ink_label("★ ★ ★", COL_GOLD); outcome_stars_lbl.add_theme_font_size_override("font_size", 26)
	outcome_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outcome_body_lbl = _make_ink_label("", COL_INK_MUTED, true)
	outcome_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ov.add_child(outcome_title_lbl); ov.add_child(outcome_stars_lbl); ov.add_child(outcome_body_lbl)

	var obtn_row := HBoxContainer.new()
	obtn_row.add_theme_constant_override("separation", 8)
	var ob_hub := Button.new(); ob_hub.text = "공방 성장 (룬/퀘스트)"
	ob_hub.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ob_hub.custom_minimum_size = Vector2(0, 42)
	_style_btn(ob_hub, COL_GOLD, COL_INK)
	ob_hub.pressed.connect(func(): hub_opened.emit())
	var ob_next := Button.new(); ob_next.text = "다음으로 ▶"
	ob_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ob_next.custom_minimum_size = Vector2(0, 42)
	_style_btn(ob_next, COL_TEAL, Color.WHITE)
	ob_next.pressed.connect(func(): outcome_overlay.visible = false; outcome_continue_pressed.emit())
	obtn_row.add_child(ob_hub); obtn_row.add_child(ob_next)
	ov.add_child(obtn_row)

	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 12)
	ep.add_child(ev)
	end_title_lbl = _make_ink_label("", COL_INK); end_title_lbl.add_theme_font_size_override("font_size", 20); end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_desc_lbl = _make_ink_label("", COL_INK_MUTED, true); end_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var btn_er := Button.new(); btn_er.text = "↻ 새 런 시작"; btn_er.custom_minimum_size = Vector2(0, 44); btn_er.add_theme_font_size_override("font_size", 15)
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
	evo_title_lbl = _make_ink_label("", Color("#8c2d19")); evo_title_lbl.add_theme_font_size_override("font_size", 18)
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
	var ctitle := _make_ink_label("[코어] 공방 마스터 도구 3택1 — 런의 룰을 선택하세요!", COL_TEAL); ctitle.add_theme_font_size_override("font_size", 17)
	ctitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(ctitle)
	core_choices_box = VBoxContainer.new()
	core_choices_box.add_theme_constant_override("separation", 10)
	cv.add_child(core_choices_box)

	# 11. Title & Pause / Settings Modal
	menu_overlay = TitlePauseModal.new()
	menu_overlay.setup(_style_paper, _style_btn, _make_ink_label)
	menu_overlay.start_new_pressed.connect(func(): title_new_run_pressed.emit())
	menu_overlay.continue_run_pressed.connect(func(): title_continue_pressed.emit())
	menu_overlay.resume_pressed.connect(func(): pause_resume_pressed.emit())
	menu_overlay.open_hub_pressed.connect(func(): hub_opened.emit())
	menu_overlay.settings_changed.connect(func(m, bv, sv, rm): settings_changed.emit(m, bv, sv, rm))
	add_child(menu_overlay)

func show_evolution(unit_name: String, target_star: int, choices: Array[Dictionary]) -> void:
	evo_overlay.visible = true
	if evo_overlay.get_child_count() > 0:
		animate_paper_open(evo_overlay.get_child(0) as Control)
	evo_title_lbl.text = "[전개도] %s → %d성 선택!" % [unit_name, target_star]
	for c in evo_choices_box.get_children():
		c.queue_free()
	for ch: Dictionary in choices:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(480, 74)
		btn.text = "★ %s  [%s]\n%s" % [str(ch["name"]), str(ch["tags_str"]), str(ch["desc"])]
		_style_btn(btn, COL_CARD, COL_INK, COL_GOLD)
		var cid := str(ch["id"])
		btn.pressed.connect(func(): evolution_chosen.emit(cid))
		evo_choices_box.add_child(btn)

func hide_evolution() -> void:
	evo_overlay.visible = false

func show_core_choices(choices: Array[Dictionary]) -> void:
	core_overlay.visible = true
	if core_overlay.get_child_count() > 0:
		animate_paper_open(core_overlay.get_child(0) as Control)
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
	if _ribbon_t > 0.15:
		return
	lbl_caption.text = msg
	_caption_panel.visible = true
	_caption_t = 2.6

func _process(delta: float) -> void:
	var rdt := delta / maxf(Engine.time_scale, 0.0001)
	if _caption_t > 0.0:
		_caption_t -= rdt
		if _caption_t <= 0.0:
			_caption_panel.visible = false
	if _ribbon_t > 0.0 and _ribbon_root != null:
		_ribbon_t -= rdt
		if _ribbon_t <= 0.0:
			_ribbon_root.visible = false
		else:
			var elapsed := 1.65 - _ribbon_t
			var sc := 1.0
			if elapsed < 0.14:
				sc = lerpf(0.35, 1.10, elapsed / 0.14)
			elif elapsed < 0.24:
				sc = lerpf(1.10, 1.0, (elapsed - 0.14) / 0.10)
			_ribbon_root.scale = Vector2(sc, sc)
			_ribbon_root.modulate.a = clampf(_ribbon_t / 0.30, 0.0, 1.0)
	if _chain_t > 0.0 and _chain_panel != null:
		_chain_t -= rdt
		if _chain_t <= 0.0:
			_chain_panel.visible = false
		else:
			var cel := 1.45 - _chain_t
			var csc := lerpf(1.24, 1.0, clampf(cel / 0.18, 0.0, 1.0))
			_chain_panel.scale = Vector2(csc, csc)
			_chain_panel.modulate.a = clampf(_chain_t / 0.25, 0.0, 1.0)
	if _nudge_pulse_on and btn_pusher_nudge != null and btn_pusher_nudge.visible and not btn_pusher_nudge.disabled:
		_nudge_pulse_t += rdt * 7.2
		var beat := maxf(0.0, sin(_nudge_pulse_t))
		var ps := 1.0 + 0.075 * (beat * beat)
		btn_pusher_nudge.pivot_offset = btn_pusher_nudge.size * 0.5
		btn_pusher_nudge.scale = Vector2(ps, ps)
	elif btn_pusher_nudge != null and btn_pusher_nudge.scale != Vector2.ONE:
		btn_pusher_nudge.scale = Vector2.ONE
	_boss_panel.visible = false

func set_touch_pad(_enabled: bool) -> void:
	show_touch_pad = false
	if btn_pad != null:
		btn_pad.text = "패드:ON" if show_touch_pad else "패드:OFF"
	if touch_bar != null:
		touch_bar.visible = show_touch_pad and claw_box.visible
		if not touch_bar.visible:
			_reset_joy()

func refresh_fast(coins_val: int, shop_hp_val: int) -> void:
	if lbl_coin != null:
		lbl_coin.text = "%dG" % coins_val
	if lbl_hp != null:
		lbl_hp.text = "공방 HP %d/3" % shop_hp_val

func refresh(state: Dictionary) -> void:
	var wv_n := int(state["wave"])
	var wdef: Dictionary = GameData.WAVES[clampi(wv_n - 1, 0, GameData.WAVES.size() - 1)]
	lbl_wave.text = "[%s] %s" % [str(wdef.get("stage_tag", "%d" % wv_n)), str(wdef.get("name", ""))]
	if lbl_wave_rule != null:
		lbl_wave_rule.text = str(wdef.get("rule", "파쇄단 진입"))
	var pnames := {
		"claw": "공방 뽑기", "emergency_claw": "긴급 뽑기!",
		"deploy": "전술 배치", "battle": "전투 방어",
		"shop": "밤의 공방", "core_select": "코어 선택", "outcome": "스테이지 결산"
	}
	lbl_phase.text = pnames.get(state["phase"], state["phase"])
	var hp := int(state["shop_hp"])
	lbl_hp.text = "공방 HP %d/3" % hp
	lbl_coin.text = "%dG" % int(state["coins"])
	var meta_obj: MetaState = state.get("meta") as MetaState
	if meta_obj != null:
		_last_meta = meta_obj
		lbl_meta.text = "장인 Lv.%d | 가루 %d | 별 %d | 사탕 %d" % [meta_obj.player_lv, meta_obj.paper_dust, meta_obj.star_gems, meta_obj.sugar_stars]
	lbl_claw.text = "집게 Lv.%d" % int(state["claw_lv"])
	if bool(state.get("overtime", false)):
		lbl_grabs.text = "오버타임 인양 중!"
	elif bool(state.get("tilt_locked", false)):
		lbl_grabs.text = "TILT 잠금 중!"
	else:
		lbl_grabs.text = "크레딧 뽑기 진행 중"

	var cur_head: String = str(state.get("claw_head", "standard"))
	var unlocked_heads: Array = state.get("unlocked_heads", ["standard", "wide"])
	for hd_def: Dictionary in GameData.CLAW_HEADS:
		var hid: String = str(hd_def["id"])
		if not head_btns.has(hid):
			continue
		var hb: Button = head_btns[hid]
		var is_unl := unlocked_heads.has(hid)
		hb.disabled = not is_unl
		if is_unl:
			hb.text = str(hd_def["name"])
			hb.tooltip_text = str(hd_def["desc"])
			_style_btn(hb, COL_GOLD if hid == cur_head else COL_CARD, COL_INK)
		else:
			hb.text = "[잠금] %s" % str(hd_def["name"])
			hb.tooltip_text = "웨이브 %d 또는 장인 Lv.%d 달성 시 해금\n%s" % [int(hd_def.get("unlock_wave", 3)), int(hd_def.get("unlock_lv", 2)), str(hd_def["desc"])]
			_style_btn(hb, COL_CREAM, COL_INK_MUTED)
	var ppity := int(state.get("prism_pity", 0))
	if lbl_prism_pity != null:
		lbl_prism_pity.text = "프리즘 천장 게이지: %d / 10" % ppity
	if prism_pity_bar != null:
		prism_pity_bar.value = float(ppity)
	var ph: String = state["phase"]
	var is_claw_ph := (ph == "claw" or ph == "emergency_claw")
	claw_box.visible = is_claw_ph
	if touch_bar != null:
		touch_bar.visible = is_claw_ph and show_touch_pad
	if not (is_claw_ph and show_touch_pad):
		_reset_joy()
	deploy_box.visible = (ph == "deploy")
	battle_box.visible = (ph == "battle")
	btn_shake.disabled = bool(state.get("tilt_locked", false)) or ph == "emergency_claw"
	btn_reroll.disabled = int(state["coins"]) < (10 if (state.get("cores", []) as Array).has("discount_coupon") else 20) or ph == "emergency_claw"

	var bench: Array = state["bench"]
	var sel_b := int(state["selected_bench_uid"])
	var abs_on_b := bool(state.get("absorb_mode", false))
	var insp_u_b: Dictionary = state.get("inspected_unit", {})
	var insp_uid_b := int(insp_u_b.get("uid", -1))
	var insp_fam_b := str(insp_u_b.get("family", ""))
	var bsig := "%d|%d|%d|%s|" % [sel_b, 1 if abs_on_b else 0, insp_uid_b, insp_fam_b]
	for u: Dictionary in bench:
		bsig += "%d:%d:%d:%s|" % [int(u["uid"]), int(u["star"]), 1 if bool(u.get("locked", false)) else 0, str(u["name"])]
	if bsig != _bench_sig:
		_bench_sig = bsig
		for c in bench_grid.get_children():
			c.queue_free()
		for i in range(9):
			var b := Button.new()
			b.custom_minimum_size = Vector2(82, 42)
			if i < bench.size():
				var u: Dictionary = bench[i]
				var uid := int(u["uid"])
				var is_lck := bool(u.get("locked", false))
				var card_bg := Color("#ffe9a8") if uid == sel_b else (Color("#e8daf7") if str(u.get("rarity")) == "epic" else (Color("#d7eef5") if str(u.get("rarity")) == "rare" else COL_CARD))
				var card_bd := COL_GOLD if uid == sel_b else COL_BORDER
				if abs_on_b and insp_uid_b != -1 and uid != insp_uid_b and not is_lck:
					var same_f := str(u.get("family", "")) == insp_fam_b
					var fv := UnitOps.calc_base_fold_value(insp_u_b, u)
					var tag_txt := ("동종+%d겹" % fv) if same_f else ("+%d겹" % fv)
					b.text = "%s %s\n%s" % ["★".repeat(int(u["star"])), tag_txt, u["name"]]
					if same_f:
						card_bg = Color("#ffe39e")
						card_bd = COL_GOLD
				else:
					b.text = "%s%s\n%s" % ["[잠금]" if is_lck else "", "★".repeat(int(u["star"])), u["name"]]
				_style_btn(b, card_bg, COL_INK, card_bd)
				b.button_down.connect(func(): bench_drag_started.emit(uid))
				b.mouse_entered.connect(func(): bench_hover_changed.emit(uid))
				b.mouse_exited.connect(func(): bench_hover_changed.emit(-1))
				b.pressed.connect(func(): bench_selected.emit(uid))
			else:
				b.text = "빈 칸"
				b.disabled = true
				_style_btn(b, COL_CREAM, COL_INK_MUTED)
			bench_grid.add_child(b)

	var jbag: Array = state["junk_bag"]
	var sel_j := int(state["selected_junk_idx"])
	var jsig := "%d|" % sel_j + ",".join(jbag.slice(0, 6))
	if jsig != _junk_sig:
		_junk_sig = jsig
		for c in junk_grid.get_children():
			c.queue_free()
		for i in range(mini(6, jbag.size())):
			var jd: Dictionary = GameData.JUNK_TYPES[jbag[i]]
			var jb := Button.new()
			jb.custom_minimum_size = Vector2(82, 32)
			jb.text = jd["name"]
			_style_btn(jb, Color("#c7ece8") if i == sel_j else COL_CARD, COL_INK, COL_TEAL if i == sel_j else COL_BORDER)
			var idx := i
			jb.pressed.connect(func(): junk_selected.emit(idx))
			junk_grid.add_child(jb)

	var ibag: Array = state.get("item_bag", [])
	var isig := ",".join(ibag.slice(0, 6))
	if isig != _item_sig:
		_item_sig = isig
		for c in item_grid.get_children():
			c.queue_free()
		for i in range(mini(6, ibag.size())):
			var idf := GameData.get_item(str(ibag[i]))
			var ib := Button.new()
			ib.custom_minimum_size = Vector2(124, 30)
			ib.text = str(idf["name"])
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
		c_names.append("[%s]" % str(cd["name"]))
	core_label.text = "코어(%d/5): %s" % [c_names.size(), (" ".join(c_names) if not c_names.is_empty() else "없음")]

	# Refresh compact bottom-center Bench & Quick-Phase Strip
	var qsig := "%s|%d|" % [ph, sel_b] + bsig
	var in_claw_ph := (ph == "claw" or ph == "emergency_claw")
	if _focus_vignette != null:
		_focus_vignette.visible = in_claw_ph
	if _target_tag_panel != null and not in_claw_ph:
		_target_tag_panel.visible = false
	if bottom_bench_row != null and _fever_box != null:
		bottom_bench_row.visible = not in_claw_ph
		_fever_box.visible = in_claw_ph
	if _btn_claw_drop_quick != null:
		_btn_claw_drop_quick.visible = in_claw_ph
	if _fever_bar != null and state.has("claw_fever"):
		var fv := float(state["claw_fever"])
		_fever_bar.value = fv
		if _fever_lbl != null:
			var ms := int(state.get("miss_streak", 0))
			if bool(state.get("fever_active", false)):
				_fever_lbl.text = "★ 황금 피버 발동! (과전압)"
			elif ms >= 2:
				_fever_lbl.text = "★ 다음 미스 시 황금 피버! (%d%%)" % int(round(fv))
			else:
				_fever_lbl.text = "피버 %d%%" % int(round(fv))
	if bottom_quick_bar != null:
		bottom_quick_bar.visible = (ph != "shop" and ph != "ended")
		var f_cred := int(state.get("free_credits", 0))
		var ex_cost := int(state.get("extra_credit_cost", 12))
		var n_cd := float(state.get("pusher_nudge_cd", 0.0))
		if ph == "claw" or ph == "emergency_claw":
			lbl_phase.text = ("뽑기 · 무료 %d회" % f_cred) if f_cred > 0 else ("뽑기 · 추가 %dG" % ex_cost)
			lbl_grabs.text = ("무료 크레딧 %d회 남음 (추가 1회 %dG)" % [f_cred, ex_cost]) if f_cred > 0 else ("추가 크레딧 %dG · 원할 때 배치로 이동" % ex_cost)
		var touch_on := (touch_bar != null and touch_bar.visible)
		if touch_on:
			bottom_quick_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			bottom_quick_bar.offset_right = -12
			bottom_quick_bar.offset_left = -890
			bottom_quick_bar.offset_top = -62
			bottom_quick_bar.offset_bottom = -8
		else:
			bottom_quick_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
			bottom_quick_bar.offset_left = -430
			bottom_quick_bar.offset_right = 430
			bottom_quick_bar.offset_top = -62
			bottom_quick_bar.offset_bottom = -8
		if btn_side_quick != null:
			btn_side_quick.visible = (ph == "claw" or ph == "emergency_claw") and (not touch_on)
		if _cam_zone_bar != null:
			_cam_zone_bar.visible = (ph != "shop" and ph != "outcome" and ph != "ended")
			update_cam_zone_ui(str(state.get("cam_focus_zone", "auto")), ph)
		if btn_early_call != null and ph != "battle":
			btn_early_call.visible = false
		if lbl_squad_prog != null and ph != "battle":
			lbl_squad_prog.visible = false
		if btn_pusher_nudge != null:
			btn_pusher_nudge.visible = (ph == "battle")
			if ph == "battle":
				update_pusher_nudge_badge(n_cd, int(state.get("pusher_cliff_ready", 0)))
			else:
				_nudge_pulse_on = false
		if btn_auto_deploy != null:
			var max_b := 10 if state.get("relics", []).has("shelf") else 8
			var cur_b := int(state.get("board_count", 0))
			btn_auto_deploy.visible = (ph == "deploy" or ph == "claw") and (not bench.is_empty()) and (cur_b < max_b)
		if btn_quick_phase != null:
			if ph == "claw" or ph == "emergency_claw":
				btn_quick_phase.visible = true
				btn_quick_phase.text = "배치로 ▶"
				_style_btn(btn_quick_phase, COL_TEAL, Color.WHITE)
			elif ph == "deploy":
				btn_quick_phase.visible = true
				btn_quick_phase.text = "방어 시작!"
				_style_btn(btn_quick_phase, COL_RED, Color.WHITE)
			else:
				btn_quick_phase.visible = false
		if qsig != _q_sig and bottom_bench_row != null:
			_q_sig = qsig
			for c in bottom_bench_row.get_children():
				c.queue_free()
			if bench.is_empty():
				bottom_bench_row.add_child(_make_ink_label("대기석 비어있음 (뽑기로 영입 · 드래그로 덧접기!)", COL_INK_MUTED))
			else:
				var b_cnt := mini(6, bench.size())
				var qb_w := 102 if b_cnt <= 4 else (88 if b_cnt == 5 else 78)
				for bi in range(b_cnt):
					var bu: Dictionary = bench[bi]
					var buid := int(bu["uid"])
					var qb := Button.new()
					qb.custom_minimum_size = Vector2(qb_w, 42)
					qb.clip_text = true
					qb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
					qb.text = "%s%s" % ["★".repeat(int(bu["star"])), str(bu["name"]).substr(0, 7)]
					var qbg := Color("#ffe9a8") if buid == sel_b else COL_CARD
					_style_btn(qb, qbg, COL_INK, COL_GOLD if buid == sel_b else COL_BORDER)
					qb.button_down.connect(func(): bench_drag_started.emit(buid))
					qb.mouse_entered.connect(func(): bench_hover_changed.emit(buid))
					qb.mouse_exited.connect(func(): bench_hover_changed.emit(-1))
					qb.pressed.connect(func(): bench_selected.emit(buid))
					bottom_bench_row.add_child(qb)

	if right_panel != null:
		right_panel.visible = _right_panel_manual
	var iu: Dictionary = state.get("inspected_unit", {})
	if iu.is_empty():
		insp_panel.visible = false
		_insp_uid = -1
	else:
		var newly_opened := (not insp_panel.visible) or (_insp_uid != int(iu["uid"]))
		insp_panel.visible = true
		_insp_uid = int(iu["uid"])
		if newly_opened:
			animate_paper_open(insp_panel)
		var vp_sz := get_viewport().get_visible_rect().size
		var anchor_pos: Vector2 = state.get("insp_screen_pos", Vector2(vp_sz.x * 0.5, vp_sz.y * 0.48))
		var pw := maxf(310.0, insp_panel.size.x)
		var ph_px := maxf(220.0, insp_panel.size.y)
		var px := anchor_pos.x + 42.0
		if px + pw > vp_sz.x - 14.0:
			px = anchor_pos.x - pw - 42.0
		px = clampf(px, 14.0, maxf(14.0, vp_sz.x - pw - 14.0))
		var py := clampf(anchor_pos.y - ph_px * 0.45, 58.0, maxf(58.0, vp_sz.y - ph_px - 74.0))
		insp_panel.position = Vector2(px, py)
		var locked := bool(iu.get("locked", false))
		btn_insp_lock.text = "잠금됨" if locked else "잠금 해제"
		_style_btn(btn_insp_lock, Color("#f7d6d0") if locked else COL_CREAM)
		var ovf := int(iu.get("overfeed", 0))
		var ovf_str := " (+%d초월)" % ovf if ovf > 0 else ""
		insp_title.text = "%s %s%s [%s]" % ["★".repeat(int(iu["star"])), str(iu["name"]), ovf_str, "/".join(iu["tags"])]
		var crit_p := int(round(float(iu.get("crit_chance", 0.10)) * 100.0))
		var crit_d := int(round(float(iu.get("crit_mult", 1.55)) * 100.0))
		var ls_p := int(round(float(iu.get("lifesteal", 0.0)) * 100.0))
		var aspd_v := float(iu.get("atk_spd", 1.0))
		var arm_v := int(iu.get("armor", 0))
		var cdr_p := int(round(float(iu.get("cdr", 0.0)) * 100.0))
		var sh_v := int(iu.get("start_shield", 0))
		var sf_mod := int(iu.get("same_folds", 0)) % 3
		insp_stats.text = "HP %d | DPS %d | 공속 %.2f | 방어 %d | 실드 %d\n치명 %d%%(%d%%) | 흡혈 %d%% | 쿨감 %d%% | 덧접기 %d/%d겹 (공명 %d/3)" % [int(iu["max_hp"]), int(iu["dps"]), aspd_v, arm_v, sh_v, crit_p, crit_d, ls_p, cdr_p, int(iu.get("xp", 0)), int(iu.get("xp_next", 10)), sf_mod]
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
		btn_absorb_one.text = "대기석 클릭(취소)" if abs_on else "덧접기"
		_style_btn(btn_absorb_one, Color("#f4c2c2") if abs_on else Color("#f7dfba"))
		var can_abs := (ph == "deploy" or ph == "claw")
		btn_absorb_one.disabled = not can_abs
		btn_absorb_all.disabled = not can_abs
		var is_on_board := bool(state.get("insp_on_board", false))
		var sell_val := int(state.get("insp_sell_val", 6))
		btn_return_bench.visible = is_on_board
		btn_return_bench.disabled = (not can_abs) or (bench.size() >= 9)
		btn_sell_unit.text = "매각 (+%dG)" % sell_val
		btn_sell_unit.disabled = (not can_abs) or locked
	if boss_bar_panel != null:
		var bi: Dictionary = state.get("boss_info", {})
		if bi.is_empty() or int(bi.get("hp", 0)) <= 0:
			boss_bar_panel.visible = false
		else:
			boss_bar_panel.visible = true
			var bname: String = str(bi.get("name", "보스"))
			var bhp := int(bi.get("hp", 0))
			var bmhp := maxi(1, int(bi.get("max_hp", 1)))
			var warn_txt := " ⚠ 필살기 준비!" if float(bi.get("tell_t", 0.0)) > 0.0 else ""
			boss_bar_title.text = "★ [보스] %s%s" % [bname, warn_txt]
			boss_bar_hp_lbl.text = "%d / %d" % [bhp, bmhp]
			boss_bar_prog.max_value = float(bmhp)
			boss_bar_prog.value = float(bhp)
		if _caption_panel != null:
			_caption_panel.offset_top = 114 if boss_bar_panel.visible else 64

func set_drag_ghost(active: bool, text: String = "", screen_pos: Vector2 = Vector2.ZERO, is_merge: bool = false) -> void:
	if drag_ghost_panel == null:
		return
	drag_ghost_panel.visible = active
	if not active:
		return
	drag_ghost_lbl.text = text
	var bg := Color(1.0, 0.91, 0.62, 0.95) if is_merge else Color(0.99, 0.96, 0.88, 0.92)
	var bd := Color("#d97706") if is_merge else COL_TEAL
	drag_ghost_panel.add_theme_stylebox_override("panel", _style_paper(bg, bd, 8, 10, 6))
	drag_ghost_panel.position = screen_pos + Vector2(-drag_ghost_panel.size.x * 0.5, -54.0)

func show_shop(coins: int, offers: Array[Dictionary], reroll_cost: int = 10) -> void:
	shop_overlay.show_offers(coins, offers, reroll_cost)

func hide_shop() -> void:
	shop_overlay.visible = false

func show_end(won: bool, wave: int) -> void:
	end_overlay.visible = true
	if end_overlay.get_child_count() > 0:
		animate_paper_open(end_overlay.get_child(0) as Control)
	end_title_lbl.text = "★ 오리가미 공방을 지켜냈습니다! ★" if won else "파쇄단이 공방을 돌파했습니다..."
	end_desc_lbl.text = "3D 물리 집게 & 페이퍼크래프트 영웅들과 파쇄단을 막아냈습니다!" if won else ("웨이브 %d에서 패배했습니다." % wave)

var _dps_sb_bg: StyleBoxFlat = null
var _dps_sb_fg: Array[StyleBoxFlat] = []

func update_dps_meter(rows: Array[Dictionary]) -> void:
	if dps_list == null or not dps_list.is_visible_in_tree():
		return
	if _dps_sb_bg == null:
		_dps_sb_bg = StyleBoxFlat.new(); _dps_sb_bg.bg_color = Color("#e3d5bc"); _dps_sb_bg.border_color = COL_BORDER; _dps_sb_bg.set_border_width_all(1); _dps_sb_bg.set_corner_radius_all(3)
		for col in [COL_RED, COL_GOLD, COL_TEAL]:
			var s := StyleBoxFlat.new(); s.bg_color = col; s.set_corner_radius_all(3)
			_dps_sb_fg.append(s)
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
		bar.add_theme_stylebox_override("background", _dps_sb_bg)
		bar.add_theme_stylebox_override("fill", _dps_sb_fg[mini(i, _dps_sb_fg.size() - 1)])
		row_box.add_child(bar)
		dps_list.add_child(row_box)

func show_workshop_hub(meta: MetaState) -> void:
	_last_meta = meta
	hub_overlay.show_hub(meta)

func show_stage_outcome(out: Dictionary) -> void:
	outcome_overlay.visible = true
	if outcome_overlay.get_child_count() > 0:
		animate_paper_open(outcome_overlay.get_child(0) as Control)
	var stars := int(out.get("stars", 1))
	outcome_title_lbl.text = "[%s] %s 클리어!" % [str(out.get("stage_tag", "")), str(out.get("stage_name", ""))]
	outcome_stars_lbl.text = "★ ".repeat(stars) + "☆ ".repeat(maxi(0, 3 - stars))
	var lines: Array[String] = [
		"1. 장인 XP: +%d %s" % [int(out.get("xp", 0)), ("(레벨업 Lv.%d! 가루+20 · 별+5!)" % int(out.get("player_lv", 1)) if bool(out.get("leveled_up", false)) else "")],
		"2. 출전 영웅 유대 XP: +%d %s" % [int(out.get("bond_xp", 0)), ("(" + ", ".join(out.get("bond_ups", [])) + ")" if not (out.get("bond_ups", []) as Array).is_empty() else "")],
		"3. 종이 가루: +%d (룬 항아리 강화 재료)" % int(out.get("dust", 0)),
		"4. 별 보석: +%d %s" % [int(out.get("gems", 0)), ("(최초 3성 보너스 포함!)" if bool(out.get("first_3star", false)) else "")],
		"런 코인 획득: +%dG" % int(out.get("coins_gain", 0)),
	]
	var mvp_line := str(out.get("mvp_line", ""))
	var syn_line := str(out.get("synergy_line", ""))
	var p_skills := int(out.get("pusher_skills", 0))
	if mvp_line != "" or syn_line != "" or p_skills > 0:
		lines.append("─── 전투 리포트 ───")
		if mvp_line != "":
			lines.append("MVP 영웅: %s" % mvp_line)
		if syn_line != "":
			lines.append("활성 시너지: %s" % syn_line)
		lines.append("푸셔 연쇄 스킬 지원: %d회" % p_skills)
	outcome_body_lbl.text = "\n".join(lines)


func update_chapter_label(chapter_idx: int) -> void:
	if btn_chapter == null:
		return
	match chapter_idx:
		2: btn_chapter.text = "맵:2막 제련소"
		3: btn_chapter.text = "맵:3막 잉크운하"
		4: btn_chapter.text = "맵:4막 검수실"
		_: btn_chapter.text = "맵:1막 공방"

func show_ribbon_banner(title: String, subtitle: String = "", accent_col: Color = Color("#fff4cc")) -> void:
	if _ribbon_root == null:
		return
	_ribbon_title.text = title
	_ribbon_title.add_theme_color_override("font_color", accent_col)
	_ribbon_sub.text = subtitle
	_ribbon_sub.visible = (subtitle != "")
	if _caption_panel != null:
		_caption_panel.visible = false
		_caption_t = 0.0
	if _target_tag_panel != null:
		_target_tag_panel.visible = false
	_ribbon_root.visible = true
	_ribbon_root.scale = Vector2(0.35, 0.35)
	_ribbon_root.modulate.a = 1.0
	_ribbon_t = 1.65

func show_chain_badge(text: String) -> void:
	if _chain_panel == null:
		return
	_chain_lbl.text = text
	_chain_panel.visible = true
	_chain_panel.scale = Vector2(1.24, 1.24)
	_chain_panel.modulate.a = 1.0
	_chain_t = 1.45

func set_target_prize_tag(text: String, screen_pos: Vector2 = Vector2(-1, -1)) -> void:
	if _target_tag_panel == null:
		return
	if text == "" or _ribbon_t > 0.05:
		_target_tag_panel.visible = false
		return
	_target_tag_lbl.text = text
	_target_tag_panel.visible = true
	if screen_pos.x > 0.0:
		var vp := get_viewport().get_visible_rect().size
		var tx := clampf(screen_pos.x + 28.0, 16.0, vp.x - 240.0)
		var ty := clampf(screen_pos.y - 36.0, 56.0, vp.y - 130.0)
		_target_tag_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_target_tag_panel.offset_left = tx
		_target_tag_panel.offset_top = ty
		_target_tag_panel.offset_right = tx + 210.0
		_target_tag_panel.offset_bottom = ty + 46.0

func _pop_paper_tab(ctrl: Control) -> void:
	if ctrl == null:
		return
	var key := ctrl.get_instance_id()
	if _cam_zone_tweens.has(key):
		var old_tw: Tween = _cam_zone_tweens[key]
		if is_instance_valid(old_tw):
			old_tw.kill()
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(0.90, 1.08)
	var tw := create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.22)
	_cam_zone_tweens[key] = tw

func update_guide_state(visible_on: bool, s1: bool, s2: bool, s3: bool) -> void:
	if _guide_panel == null:
		return
	var was_vis := _guide_panel.visible
	_guide_panel.visible = false # Keep diorama uncluttered by default (Unit 9)
	if visible_on and not was_vis:
		_guide_prev_done = [s1, s2, s3]
		_guide_complete_banner_shown = false
		animate_paper_open(_guide_panel)
	if not visible_on or _guide_lbls.size() < 3:
		return
	var steps := [
		{"done": s1, "txt": "1. 집게 조준 & 내리기 (WASD / 스페이스)"},
		{"done": s2, "txt": "2. 영웅 배치 또는 자동 배치 (배치로 ▶)"},
		{"done": s3, "txt": "3. 전투 시작 & 푸셔 연쇄·강타 발동!"},
	]
	for i in range(3):
		var done: bool = bool(steps[i]["done"])
		_guide_lbls[i].text = ("%s %s" % ["[OK]" if done else "[ ]", str(steps[i]["txt"])])
		_guide_lbls[i].add_theme_color_override("font_color", Color("#1b6e42") if done else COL_INK)
		if done and not _guide_prev_done[i]:
			_guide_prev_done[i] = true
			_pop_paper_tab(_guide_lbls[i])
	if s1 and s2 and s3 and not _guide_complete_banner_shown:
		_guide_complete_banner_shown = true
		show_caption("★ 공방 기본 루프 마스터! 이제 본격적으로 파쇄단을 막아보세요!")
		get_tree().create_timer(2.4, true, false, true).timeout.connect(func():
			if is_instance_valid(_guide_panel) and _guide_panel.visible:
				guide_dismissed.emit())

func update_cam_zone_ui(active_zone: String, ph: String = "") -> void:
	if _cam_zone_btns.is_empty():
		return
	var eff := active_zone
	if eff == "auto":
		eff = "claw" if (ph == "claw" or ph == "emergency_claw") else "all"
	for zid in _cam_zone_btns.keys():
		var b: Button = _cam_zone_btns[zid]
		if is_instance_valid(b):
			_style_btn(b, COL_GOLD if zid == eff else COL_CARD, COL_INK)

func update_pusher_nudge_badge(n_cd: float, cliff_ready: int, frontline_crisis: bool = false) -> void:
	if btn_pusher_nudge == null or not btn_pusher_nudge.visible:
		_nudge_pulse_on = false
		return
	btn_pusher_nudge.disabled = (n_cd > 0.05)
	if n_cd > 0.05:
		btn_pusher_nudge.text = "푸셔 충전 %ds" % int(ceil(n_cd))
		_style_btn(btn_pusher_nudge, COL_CARD, COL_INK_MUTED)
		_nudge_pulse_on = false
	elif frontline_crisis and cliff_ready >= 1:
		btn_pusher_nudge.text = "[위험] 지금 밀어내기! (%d)" % cliff_ready
		_style_btn(btn_pusher_nudge, COL_RED, Color.WHITE)
		_nudge_pulse_on = true
	elif cliff_ready >= 3:
		btn_pusher_nudge.text = "[강타] 지금 강타! (%d개)" % cliff_ready
		_style_btn(btn_pusher_nudge, COL_RED, Color.WHITE)
		_nudge_pulse_on = true
	elif cliff_ready >= 1:
		btn_pusher_nudge.text = "푸셔 강타! (대기 %d)" % cliff_ready
		_style_btn(btn_pusher_nudge, COL_GOLD, COL_INK)
		_nudge_pulse_on = false
	else:
		btn_pusher_nudge.text = "푸셔 강타!"
		_style_btn(btn_pusher_nudge, COL_GOLD, COL_INK)
		_nudge_pulse_on = false

func update_battle_tactics_ui(sq: Dictionary, can_early: bool, n_cd: float, cliff_ready: int) -> void:
	if btn_early_call != null:
		btn_early_call.visible = can_early
	if lbl_squad_prog != null:
		lbl_squad_prog.visible = true
		var done := int(sq.get("done", 0))
		var tot := maxi(1, int(sq.get("total", 3)))
		var dots := ""
		for i in range(1, tot + 1):
			dots += "●" if i <= done else "○"
		var rcd := float(sq.get("redeploy_cd", 0.0))
		var rtxt := "드래그 이동 가능" if rcd <= 0.05 else ("재배치 %ds" % int(ceil(rcd)))
		lbl_squad_prog.text = "%d/%d파 %s · %s" % [done, tot, dots, rtxt]
	update_pusher_nudge_badge(n_cd, cliff_ready, bool(sq.get("frontline_crisis", false)))
