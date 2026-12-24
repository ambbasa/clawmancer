class_name UiThemeKit
extends RefCounted

## Modern Warm Obsidian Glass & Champagne Gold UI Design System (v6.0).
## Replaces dated beveled 9-slice frames with crisp anti-aliased vector glass surfaces,
## subtle champagne hairlines, soft elevation shadows, distinct focus rings, and >=12px type.

const ASSET_BASE := "res://assets/ui/"

# Core Obsidian & Champagne Gold tokens (warm obsidian keeps r > b for subtle luxury warmth)
const BG_MODAL := Color("#141010f7")
const BG_PANEL := Color("#181312ee")
const BG_CARD := Color("#1f1814f5")
const BG_CARD_HOVER := Color("#2e241dfa")
const BG_PILL := Color("#171210ec")
const BG_BTN_DARK := Color("#211a16f5")
const BG_BTN_DARK_HOV := Color("#33271ffa")
const BG_BTN_DARK_PRS := Color("#141213fa")
const BG_BTN_QUIET := Color("#171516d4")
const BG_BTN_QUIET_HOV := Color("#242022ee")
const BG_BTN_DISABLED := Color("#181617b8")

const BORDER_GOLD_SOFT := Color("#d4a6539c")
const BORDER_GOLD := Color("#e2b866d9")
const BORDER_GOLD_BRIGHT := Color("#fce19c")
const BORDER_FOCUS := Color("#fde047")
const BORDER_DISABLED := Color("#5a534a55")

const TEXT_PRIMARY := Color("#fff6e4")
const TEXT_MUTED := Color("#d9cbb5")
const TEXT_DISABLED := Color("#787168")
const TEXT_DARK := Color("#16110c")
const TEXT_OUTLINE := Color("#0a0808cc")

static var _tex_cache: Dictionary = {}


static func load_part_icon(mod_id: String) -> Texture2D:
	return load_tex("parts/part_" + mod_id + ".png")


static func load_tex(filename: String) -> Texture2D:
	if _tex_cache.has(filename):
		return _tex_cache[filename] as Texture2D
	var path := ASSET_BASE + filename
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path) as Texture2D
		_tex_cache[filename] = t
		return t
	return null


static func tex_box(
	filename: String,
	margin_x: float = 24.0,
	margin_y: float = 24.0,
	pad_x: float = 12.0,
	pad_y: float = 8.0,
	modulate: Color = Color.WHITE
) -> StyleBox:
	var t := load_tex(filename)
	if t == null:
		return flat_box(BG_MODAL, BORDER_GOLD, 1, 14, pad_x, pad_y, 8)
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = margin_x
	sb.texture_margin_right = margin_x
	sb.texture_margin_top = margin_y
	sb.texture_margin_bottom = margin_y
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.modulate_color = modulate
	return sb


static func flat_box(
	bg: Color,
	border: Color,
	border_w: int = 1,
	radius: int = 12,
	pad_x: float = 12.0,
	pad_y: float = 8.0,
	shadow_sz: int = 0,
	shadow_y: float = 3.0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.0
	sb.border_blend = true
	if shadow_sz > 0:
		sb.shadow_size = shadow_sz
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.68)
		sb.shadow_offset = Vector2(0, shadow_y)
	return sb


static func apply_modal_frame(panel: PanelContainer, pad_x: float = 20.0, pad_y: float = 18.0) -> void:
	var t := load_v2_tex("panel_brass_frame.png")
	if t != null:
		var sb := StyleBoxTexture.new()
		sb.texture = t
		sb.texture_margin_left = 68.0
		sb.texture_margin_right = 68.0
		sb.texture_margin_top = 68.0
		sb.texture_margin_bottom = 68.0
		sb.content_margin_left = maxf(pad_x, 34.0)
		sb.content_margin_right = maxf(pad_x, 34.0)
		sb.content_margin_top = maxf(pad_y, 30.0)
		sb.content_margin_bottom = maxf(pad_y, 28.0)
		panel.add_theme_stylebox_override("panel", sb)
		return
	panel.add_theme_stylebox_override("panel", flat_box(BG_MODAL, BORDER_GOLD_BRIGHT, 2, 16, pad_x, pad_y, 22, 8.0))


static func apply_atelier_panel(panel: PanelContainer, pad_x: float = 14.0, pad_y: float = 10.0) -> void:
	panel.add_theme_stylebox_override("panel", flat_box(BG_PANEL, BORDER_GOLD, 2, 14, pad_x, pad_y, 12, 4.0))


static func focus_ring_box(pad_x: float = 12.0, pad_y: float = 8.0, radius: int = 12) -> StyleBoxFlat:
	return flat_box(Color("#2d251bf5"), BORDER_FOCUS, 2, radius, pad_x, pad_y, 6, 2.0)


static func style_card_panel(
	panel: PanelContainer,
	border_col: Color = BORDER_GOLD_SOFT,
	bg_col: Color = BG_CARD,
	border_w: int = 1,
	radius: int = 14,
	pad_x: float = 14.0,
	pad_y: float = 12.0,
	shadow_sz: int = 5
) -> void:
	panel.add_theme_stylebox_override("panel", flat_box(bg_col, border_col, border_w, radius, pad_x, pad_y, shadow_sz, 3.0))


static func style_toast_panel(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", flat_box(BG_MODAL, BORDER_GOLD_BRIGHT, 1, 999, 20.0, 9.0, 10, 4.0))


static func style_progress_bar(
	bar: ProgressBar,
	bg_col: Color,
	fill_col: Color,
	radius: int = 999
) -> StyleBoxFlat:
	var bg := flat_box(bg_col, Color("#ffffff18"), 1, radius, 0.0, 0.0, 0)
	var fill := flat_box(fill_col, Color.TRANSPARENT, 0, radius, 0.0, 0.0, 0)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return fill


static func build_master_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 14
	th.set_stylebox("normal", "Button", flat_box(BG_BTN_DARK, BORDER_GOLD_SOFT, 1, 12, 12.0, 7.0, 4, 2.0))
	th.set_stylebox("hover", "Button", flat_box(BG_BTN_DARK_HOV, BORDER_GOLD_BRIGHT, 1, 12, 12.0, 7.0, 5, 2.0))
	th.set_stylebox("pressed", "Button", flat_box(BG_BTN_DARK_PRS, BORDER_GOLD_BRIGHT, 1, 12, 12.0, 7.0, 1, 1.0))
	th.set_stylebox("focus", "Button", focus_ring_box(12.0, 7.0, 12))
	th.set_stylebox("disabled", "Button", flat_box(BG_BTN_DISABLED, BORDER_DISABLED, 1, 12, 12.0, 7.0, 0))
	th.set_color("font_color", "Button", TEXT_PRIMARY)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_focus_color", "Button", Color.WHITE)
	th.set_color("font_hover_pressed_color", "Button", BORDER_FOCUS)
	th.set_color("font_pressed_color", "Button", BORDER_FOCUS)
	th.set_color("font_disabled_color", "Button", TEXT_DISABLED)
	th.set_color("font_outline_color", "Button", TEXT_OUTLINE)
	th.set_constant("outline_size", "Button", 2)
	th.set_color("font_color", "Label", TEXT_PRIMARY)
	th.set_color("font_outline_color", "Label", TEXT_OUTLINE)
	th.set_constant("outline_size", "Label", 1)
	return th


static func apply_status_pill(panel: PanelContainer, pad_x: float = 12.0, pad_y: float = 6.0) -> void:
	panel.add_theme_stylebox_override("panel", flat_box(BG_PILL, BORDER_GOLD, 2, 14, pad_x, pad_y, 8, 3.0))


static func style_button_dark(btn: Button, font_size: int = 13, pad_x: float = 12.0, pad_y: float = 7.0, tint: Color = Color.WHITE) -> void:
	attach_button_juice(btn)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", BORDER_FOCUS)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
	btn.add_theme_color_override("font_outline_color", TEXT_OUTLINE)
	btn.add_theme_constant_override("outline_size", 1)
	var bg_n := BG_BTN_DARK if tint == Color.WHITE else BG_BTN_DARK.lerp(tint.darkened(0.62), 0.45)
	var bd_n := BORDER_GOLD if tint == Color.WHITE else tint.lightened(0.12)
	btn.add_theme_stylebox_override("normal", flat_box(bg_n, bd_n, 2, 12, pad_x, pad_y, 6, 3.0))
	btn.add_theme_stylebox_override("hover", flat_box(bg_n.lightened(0.08), BORDER_GOLD_BRIGHT, 1, 12, pad_x, pad_y, 6, 2.0))
	btn.add_theme_stylebox_override("pressed", flat_box(BG_BTN_DARK_PRS, BORDER_GOLD_BRIGHT, 1, 12, pad_x, pad_y, 1, 1.0))
	btn.add_theme_stylebox_override("focus", focus_ring_box(pad_x, pad_y, 12))
	btn.add_theme_stylebox_override("disabled", flat_box(BG_BTN_DISABLED, BORDER_DISABLED, 1, 12, pad_x, pad_y, 0))


static func style_button_quiet(btn: Button, font_size: int = 13, pad_x: float = 12.0, pad_y: float = 6.0) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", TEXT_MUTED)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", BORDER_FOCUS)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
	btn.add_theme_color_override("font_outline_color", TEXT_OUTLINE)
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_stylebox_override("normal", flat_box(BG_BTN_QUIET, BORDER_GOLD_SOFT, 1, 12, pad_x, pad_y, 3, 2.0))
	btn.add_theme_stylebox_override("hover", flat_box(BG_BTN_QUIET_HOV, BORDER_GOLD, 1, 12, pad_x, pad_y, 4, 2.0))
	btn.add_theme_stylebox_override("pressed", flat_box(BG_BTN_DARK_PRS, BORDER_GOLD_BRIGHT, 1, 12, pad_x, pad_y, 1, 1.0))
	btn.add_theme_stylebox_override("focus", focus_ring_box(pad_x, pad_y, 12))
	btn.add_theme_stylebox_override("disabled", flat_box(BG_BTN_DISABLED, BORDER_DISABLED, 1, 12, pad_x, pad_y, 0))


static func style_button_brass(btn: Button, font_size: int = 13, pad_x: float = 14.0, pad_y: float = 7.0) -> void:
	attach_button_juice(btn)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", Color("#0c0805"))
	btn.add_theme_color_override("font_pressed_color", TEXT_DARK)
	btn.add_theme_color_override("font_focus_color", Color("#0c0805"))
	btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
	btn.add_theme_constant_override("outline_size", 0)
	btn.add_theme_stylebox_override("normal", flat_box(Color("#e6bc64"), Color("#fae3a7"), 1, 12, pad_x, pad_y, 5, 2.0))
	btn.add_theme_stylebox_override("hover", flat_box(Color("#f3cc78"), Color("#fff0c2"), 1, 12, pad_x, pad_y, 7, 3.0))
	btn.add_theme_stylebox_override("pressed", flat_box(Color("#c99d44"), Color("#e6bc64"), 1, 12, pad_x, pad_y, 1, 1.0))
	btn.add_theme_stylebox_override("focus", flat_box(Color("#f3cc78"), BORDER_FOCUS, 2, 12, pad_x, pad_y, 6, 2.0))
	btn.add_theme_stylebox_override("disabled", flat_box(BG_BTN_DISABLED, BORDER_DISABLED, 1, 12, pad_x, pad_y, 0))


static func style_button_cta(btn: Button, font_size: int = 17, pad_x: float = 16.0, pad_y: float = 10.0) -> void:
	if load_v2_tex("btn_cta_crimson.png") != null:
		style_button_plated(btn, "btn_cta_crimson.png", Color("#fff6e4"), font_size, pad_x, pad_y, 26.0, 12.0)
		return
	attach_button_juice(btn)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", Color("#ffffff"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("#fef08a"))
	btn.add_theme_color_override("font_hover_pressed_color", Color("#fef08a"))
	btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
	btn.add_theme_color_override("font_outline_color", Color("#2a090c"))
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_stylebox_override("normal", flat_box(Color("#b92b27"), Color("#fce19c"), 3, 18, pad_x, pad_y, 14, 5.0))
	btn.add_theme_stylebox_override("hover", flat_box(Color("#d9382e"), Color("#fff0be"), 3, 18, pad_x, pad_y, 16, 5.0))
	btn.add_theme_stylebox_override("pressed", flat_box(Color("#9e1c28"), Color("#e5ba68"), 2, 16, pad_x, pad_y, 2, 1.0))
	btn.add_theme_stylebox_override("hover_pressed", flat_box(Color("#9e1c28"), Color("#e5ba68"), 2, 16, pad_x, pad_y, 2, 1.0))
	btn.add_theme_stylebox_override("focus", flat_box(Color("#df3645"), BORDER_FOCUS, 3, 16, pad_x, pad_y, 10, 4.0))
	btn.add_theme_stylebox_override("disabled", flat_box(BG_BTN_DISABLED, BORDER_DISABLED, 1, 16, pad_x, pad_y, 0))


static func style_button_accent(
	btn: Button,
	bg: Color,
	border: Color = BORDER_GOLD_BRIGHT,
	font_col: Color = Color("#ffffff"),
	font_size: int = 16,
	pad_x: float = 16.0,
	pad_y: float = 10.0,
	radius: int = 14,
	border_w: int = 1
) -> void:
	attach_button_juice(btn)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col.lightened(0.10) if font_col.get_luminance() > 0.4 else font_col)
	btn.add_theme_color_override("font_pressed_color", BORDER_FOCUS if font_col.get_luminance() > 0.4 else font_col)
	btn.add_theme_color_override("font_hover_pressed_color", BORDER_FOCUS if font_col.get_luminance() > 0.4 else font_col)
	btn.add_theme_color_override("font_focus_color", font_col)
	btn.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
	if font_col.get_luminance() > 0.4:
		btn.add_theme_color_override("font_outline_color", TEXT_OUTLINE)
		btn.add_theme_constant_override("outline_size", 1)
	else:
		btn.add_theme_constant_override("outline_size", 0)
	btn.add_theme_stylebox_override("normal", flat_box(bg, border, border_w, radius, pad_x, pad_y, 6, 3.0))
	btn.add_theme_stylebox_override("hover", flat_box(bg.lightened(0.09), border.lightened(0.12), border_w, radius, pad_x, pad_y, 8, 3.0))
	btn.add_theme_stylebox_override("pressed", flat_box(bg.darkened(0.16), border, border_w, radius, pad_x, pad_y, 1, 1.0))
	btn.add_theme_stylebox_override("hover_pressed", flat_box(bg.darkened(0.16), border, border_w, radius, pad_x, pad_y, 1, 1.0))
	btn.add_theme_stylebox_override("focus", flat_box(bg.lightened(0.07), BORDER_FOCUS, 2, radius, pad_x, pad_y, 7, 3.0))
	btn.add_theme_stylebox_override("disabled", flat_box(BG_BTN_DISABLED, BORDER_DISABLED, 1, radius, pad_x, pad_y, 0))


static func style_choice_card(btn: Button, font_size: int = 13, pad_x: float = 16.0, pad_y: float = 14.0, tint: Color = Color.WHITE) -> void:
	attach_button_juice(btn)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", BORDER_FOCUS)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	var bd := BORDER_GOLD_SOFT if tint == Color.WHITE else tint
	btn.add_theme_stylebox_override("normal", flat_box(BG_CARD, bd, 1, 14, pad_x, pad_y, 6, 3.0))
	btn.add_theme_stylebox_override("hover", flat_box(BG_CARD_HOVER, BORDER_GOLD_BRIGHT, 2, 14, pad_x, pad_y, 8, 3.0))
	btn.add_theme_stylebox_override("pressed", flat_box(BG_BTN_DARK_PRS, BORDER_GOLD_BRIGHT, 2, 14, pad_x, pad_y, 2, 1.0))
	btn.add_theme_stylebox_override("focus", focus_ring_box(pad_x, pad_y, 14))


static func make_icon(filename: String, sz: int = 18) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load_tex(filename)
	tr.custom_minimum_size = Vector2(sz, sz)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func safe_insets() -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	if safe.size.x <= 0 or safe.size.y <= 0 or win.x <= 0 or win.y <= 0:
		return {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	return {
		"top": clampf(float(safe.position.y), 0.0, 64.0),
		"left": clampf(float(safe.position.x), 0.0, 48.0),
		"right": clampf(float(win.x - (safe.position.x + safe.size.x)), 0.0, 48.0),
		"bottom": clampf(float(win.y - (safe.position.y + safe.size.y)), 0.0, 48.0),
	}


static func animate_modal_open(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or DisplayServer.get_name() == "headless":
		return
	var sm := ctrl.get_tree().root.get_node_or_null("/root/SaveManager") if ctrl.is_inside_tree() else null
	var reduce := bool(sm.meta.get("reduce_flashing", false)) if sm != null else false
	if reduce:
		ctrl.modulate.a = 1.0
		ctrl.scale = Vector2.ONE
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(0.95, 0.95)
	ctrl.modulate.a = 0.0
	var tw := ctrl.create_tween().set_parallel(true)
	tw.set_ignore_time_scale(true)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func attach_button_juice(btn: Button, hover_scale: float = 1.035, press_scale: float = 0.96) -> void:
	if btn == null or not is_instance_valid(btn) or btn.get_meta("_ui_juiced", false):
		return
	btn.set_meta("_ui_juiced", true)
	if DisplayServer.get_name() == "headless":
		return
	if "offset_transform_enabled" in btn:
		btn.set("offset_transform_enabled", true)
	var anim := func(target_s: float, dur: float, trans: int) -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		var sm := btn.get_tree().root.get_node_or_null("/root/SaveManager") if btn.is_inside_tree() else null
		if sm != null and bool(sm.meta.get("reduce_flashing", false)):
			return
		btn.pivot_offset = btn.size * 0.5
		var prev = btn.get_meta("_juice_tw") if btn.has_meta("_juice_tw") else null
		if prev is Tween and (prev as Tween).is_valid():
			(prev as Tween).kill()
		var tw := btn.create_tween()
		tw.set_ignore_time_scale(true)
		var prop := "offset_transform_scale" if ("offset_transform_scale" in btn) else "scale"
		tw.tween_property(btn, prop, Vector2(target_s, target_s), dur).set_trans(trans).set_ease(Tween.EASE_OUT)
		btn.set_meta("_juice_tw", tw)
	btn.mouse_entered.connect(func(): anim.call(hover_scale, 0.11, Tween.TRANS_BACK))
	btn.focus_entered.connect(func(): anim.call(hover_scale, 0.11, Tween.TRANS_BACK))
	btn.mouse_exited.connect(func(): anim.call(1.0, 0.12, Tween.TRANS_QUAD))
	btn.focus_exited.connect(func(): anim.call(1.0, 0.12, Tween.TRANS_QUAD))
	btn.button_down.connect(func(): anim.call(press_scale, 0.06, Tween.TRANS_QUAD))
	btn.button_up.connect(func(): anim.call(hover_scale if btn.is_hovered() else 1.0, 0.14, Tween.TRANS_BACK))


static func load_v2_tex(filename: String) -> Texture2D:
	return load_tex("v2/" + filename)


static func load_synergy_icon(syn_key: String) -> Texture2D:
	return load_v2_tex("syn_" + syn_key + ".png")


static func load_hero_portrait(def_id: String) -> Texture2D:
	var tex := load_v2_tex("port_" + def_id + ".png")
	if tex != null:
		return tex
	# Fallback mapping for evolved/alias hero ids
	if "mage" in def_id or "pyro" in def_id or "archmage" in def_id or "tesla" in def_id:
		return load_v2_tex("port_hero_mage.png")
	if "archer" in def_id or "marksman" in def_id or "ranger" in def_id:
		return load_v2_tex("port_hero_archer.png")
	if "spear" in def_id or "lancer" in def_id or "dragoon" in def_id or "sentinel" in def_id:
		return load_v2_tex("port_hero_spearman.png")
	if "cavalry" in def_id or "rider" in def_id or "berserker" in def_id:
		return load_v2_tex("port_hero_cavalry.png")
	if "duelist" in def_id or "blade" in def_id or "assassin" in def_id:
		return load_v2_tex("port_hero_duelist.png")
	return load_v2_tex("port_hero_warrior.png")


static func apply_ornate_frame(panel: PanelContainer, pad_x: float = 28.0, pad_y: float = 24.0) -> void:
	var t := load_v2_tex("panel_brass_frame.png")
	if t == null:
		apply_modal_frame(panel, pad_x, pad_y)
		return
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = 72.0
	sb.texture_margin_right = 72.0
	sb.texture_margin_top = 72.0
	sb.texture_margin_bottom = 72.0
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	panel.add_theme_stylebox_override("panel", sb)


static func apply_boss_bar_frame(panel: PanelContainer) -> void:
	var t := load_v2_tex("boss_bar_frame.png")
	if t == null:
		apply_atelier_panel(panel, 16.0, 10.0)
		return
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = 88.0
	sb.texture_margin_right = 88.0
	sb.texture_margin_top = 22.0
	sb.texture_margin_bottom = 22.0
	sb.content_margin_left = 44.0
	sb.content_margin_right = 44.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", sb)


static func style_button_plated(
	btn: Button,
	tex_name: String,
	text_col: Color,
	font_size: int = 15,
	pad_x: float = 16.0,
	pad_y: float = 8.0,
	margin_x: float = 28.0,
	margin_y: float = 14.0
) -> void:
	attach_button_juice(btn)
	var t := load_v2_tex(tex_name)
	if t == null:
		style_button_dark(btn, font_size, pad_x, pad_y)
		return
	var mk := func(mod: Color) -> StyleBoxTexture:
		var sb := StyleBoxTexture.new()
		sb.texture = t
		sb.texture_margin_left = margin_x
		sb.texture_margin_right = margin_x
		sb.texture_margin_top = margin_y
		sb.texture_margin_bottom = margin_y
		sb.content_margin_left = pad_x
		sb.content_margin_right = pad_x
		sb.content_margin_top = pad_y
		sb.content_margin_bottom = pad_y
		sb.modulate_color = mod
		return sb
	btn.add_theme_stylebox_override("normal", mk.call(Color(1.0, 1.0, 1.0, 1.0)))
	btn.add_theme_stylebox_override("hover", mk.call(Color(1.14, 1.12, 1.08, 1.0)))
	btn.add_theme_stylebox_override("pressed", mk.call(Color(0.84, 0.80, 0.76, 1.0)))
	btn.add_theme_stylebox_override("focus", mk.call(Color(1.18, 1.14, 1.04, 1.0)))
	btn.add_theme_stylebox_override("disabled", mk.call(Color(0.52, 0.49, 0.46, 0.78)))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col.lightened(0.08))
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#b8a894"))
	var is_light_text := text_col.get_luminance() > 0.45
	btn.add_theme_color_override("font_outline_color", Color("#120906ee") if is_light_text else Color("#fff4d855"))
	btn.add_theme_constant_override("outline_size", 2 if is_light_text else 0)


static func style_button_dpad(btn: Button, font_size: int = 16) -> void:
	attach_button_juice(btn, 1.04, 0.92)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(14, font_size))
	btn.add_theme_color_override("font_color", Color("#fae7bd"))
	btn.add_theme_color_override("font_hover_color", Color("#fff9e6"))
	btn.add_theme_color_override("font_pressed_color", Color("#fde047"))
	btn.add_theme_color_override("font_focus_color", Color("#fff9e6"))
	btn.add_theme_color_override("font_outline_color", TEXT_OUTLINE)
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_stylebox_override("normal", flat_box(Color("#1e1612f2"), Color("#d4a653d4"), 2, 11, 6.0, 4.0, 5, 2.0))
	btn.add_theme_stylebox_override("hover", flat_box(Color("#2f231cf6"), BORDER_GOLD_BRIGHT, 2, 11, 6.0, 4.0, 6, 2.0))
	btn.add_theme_stylebox_override("pressed", flat_box(Color("#3f2e18f8"), BORDER_FOCUS, 2, 11, 6.0, 4.0, 1, 1.0))
	btn.add_theme_stylebox_override("focus", flat_box(Color("#2f231cf6"), BORDER_FOCUS, 2, 11, 6.0, 4.0, 6, 2.0))
	btn.add_theme_stylebox_override("disabled", flat_box(BG_BTN_DISABLED, BORDER_DISABLED, 1, 11, 6.0, 4.0, 0))
