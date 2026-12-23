class_name UiThemeKit
extends RefCounted

## Centralized Victorian Brass & Mahogany Toymaker Atelier UI Theme Kit (v5.8).
## Single source of truth for 9-slice textures, Atelier card/badge/bar styles,
## distinct keyboard/gamepad focus rings, >=12px readable type, safe areas, and spring modal motion.

const ASSET_BASE := "res://assets/ui/"

static var _tex_cache: Dictionary = {}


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
		var fb := StyleBoxFlat.new()
		fb.bg_color = Color("#1e130d")
		fb.border_color = Color("#c8963e")
		fb.set_border_width_all(2)
		fb.set_corner_radius_all(10)
		fb.content_margin_left = pad_x
		fb.content_margin_right = pad_x
		fb.content_margin_top = pad_y
		fb.content_margin_bottom = pad_y
		return fb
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


static func apply_modal_frame(panel: PanelContainer, pad_x: float = 18.0, pad_y: float = 16.0) -> void:
	panel.add_theme_stylebox_override("panel", tex_box("hud_modal_frame.png", 34.0, 34.0, pad_x, pad_y))


static func apply_atelier_panel(panel: PanelContainer, pad_x: float = 12.0, pad_y: float = 10.0) -> void:
	panel.add_theme_stylebox_override("panel", tex_box("hud_panel_atelier.png", 28.0, 28.0, pad_x, pad_y))


static func flat_box(
	bg: Color,
	border: Color,
	border_w: int = 2,
	radius: int = 8,
	pad_x: float = 10.0,
	pad_y: float = 6.0,
	shadow_sz: int = 0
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
	if shadow_sz > 0:
		sb.shadow_size = shadow_sz
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_offset = Vector2(0, 2)
	return sb


static func focus_ring_box(pad_x: float = 10.0, pad_y: float = 6.0, radius: int = 8) -> StyleBoxFlat:
	return flat_box(Color("#3b2718f2"), Color("#fde047"), 3, radius, pad_x, pad_y, 3)


static func style_card_panel(
	panel: PanelContainer,
	border_col: Color = Color("#c8963e"),
	bg_col: Color = Color("#241b13f5"),
	border_w: int = 2,
	radius: int = 12,
	pad_x: float = 12.0,
	pad_y: float = 10.0,
	shadow_sz: int = 2
) -> void:
	panel.add_theme_stylebox_override("panel", flat_box(bg_col, border_col, border_w, radius, pad_x, pad_y, shadow_sz))


static func style_toast_panel(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", flat_box(Color("#1e130df2"), Color("#d4a24c"), 2, 10, 18.0, 8.0, 4))


static func style_progress_bar(
	bar: ProgressBar,
	bg_col: Color,
	fill_col: Color,
	radius: int = 4
) -> StyleBoxFlat:
	var bg := flat_box(bg_col, Color.TRANSPARENT, 0, radius, 0.0, 0.0, 0)
	var fill := flat_box(fill_col, Color.TRANSPARENT, 0, radius, 0.0, 0.0, 0)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return fill


static func build_master_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 14
	th.set_stylebox("normal", "Button", tex_box("hud_btn_dark.png", 22.0, 22.0, 10.0, 6.0))
	th.set_stylebox("hover", "Button", tex_box("hud_btn_dark_hover.png", 22.0, 22.0, 10.0, 6.0))
	th.set_stylebox("pressed", "Button", tex_box("hud_btn_dark_pressed.png", 22.0, 22.0, 10.0, 6.0))
	th.set_stylebox("focus", "Button", focus_ring_box(10.0, 6.0, 8))
	th.set_stylebox("disabled", "Button", tex_box("hud_btn_dark_pressed.png", 22.0, 22.0, 10.0, 6.0, Color(0.68, 0.65, 0.62, 0.72)))
	th.set_color("font_color", "Button", Color("#fff6e0"))
	th.set_color("font_hover_color", "Button", Color("#ffffff"))
	th.set_color("font_focus_color", "Button", Color("#ffffff"))
	th.set_color("font_hover_pressed_color", "Button", Color("#fde047"))
	th.set_color("font_pressed_color", "Button", Color("#fde047"))
	th.set_color("font_disabled_color", "Button", Color("#8c7a66"))
	th.set_color("font_outline_color", "Button", Color("#120a06"))
	th.set_constant("outline_size", "Button", 2)
	th.set_color("font_color", "Label", Color("#fff6e0"))
	th.set_color("font_outline_color", "Label", Color("#120a06"))
	th.set_constant("outline_size", "Label", 2)
	return th


static func apply_status_pill(panel: PanelContainer, pad_x: float = 10.0, pad_y: float = 5.0) -> void:
	panel.add_theme_stylebox_override("panel", flat_box(Color("#18100be8"), Color("#d4a24c"), 2, 12, pad_x, pad_y, 4))


static func style_button_dark(btn: Button, font_size: int = 13, pad_x: float = 10.0, pad_y: float = 6.0, tint: Color = Color.WHITE) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", Color("#fff6e0"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("#fde047"))
	btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color("#8c7a66"))
	btn.add_theme_color_override("font_outline_color", Color("#120a06"))
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_stylebox_override("normal", tex_box("hud_btn_dark.png", 22.0, 22.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("hover", tex_box("hud_btn_dark_hover.png", 22.0, 22.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("pressed", tex_box("hud_btn_dark_pressed.png", 22.0, 22.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("focus", focus_ring_box(pad_x, pad_y, 8))
	btn.add_theme_stylebox_override("disabled", tex_box("hud_btn_dark_pressed.png", 22.0, 22.0, pad_x, pad_y, Color(0.68, 0.65, 0.62, 0.72)))


static func style_button_quiet(btn: Button, font_size: int = 13, pad_x: float = 10.0, pad_y: float = 6.0) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", Color("#f2e4c8"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("#fde047"))
	btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color("#7f6f5c"))
	btn.add_theme_color_override("font_outline_color", Color("#120a06"))
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_stylebox_override("normal", flat_box(Color("#1d130ee0"), Color("#8f6c36"), 1, 8, pad_x, pad_y, 2))
	btn.add_theme_stylebox_override("hover", flat_box(Color("#2d1e15ee"), Color("#d4a24c"), 1, 8, pad_x, pad_y, 2))
	btn.add_theme_stylebox_override("pressed", flat_box(Color("#140d09f2"), Color("#fde047"), 1, 8, pad_x, pad_y, 1))
	btn.add_theme_stylebox_override("focus", focus_ring_box(pad_x, pad_y, 8))
	btn.add_theme_stylebox_override("disabled", flat_box(Color("#160f0bb0"), Color("#564636"), 1, 8, pad_x, pad_y, 0))


static func style_button_brass(btn: Button, font_size: int = 13, pad_x: float = 12.0, pad_y: float = 6.0) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", Color("#2b1a10"))
	btn.add_theme_color_override("font_hover_color", Color("#1b0f08"))
	btn.add_theme_color_override("font_pressed_color", Color("#2b1a10"))
	btn.add_theme_color_override("font_focus_color", Color("#1b0f08"))
	btn.add_theme_color_override("font_disabled_color", Color("#7c6852"))
	btn.add_theme_constant_override("outline_size", 0)
	btn.add_theme_stylebox_override("normal", tex_box("hud_btn_cream.png", 24.0, 24.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("hover", tex_box("hud_btn_cream_hover.png", 24.0, 24.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("pressed", tex_box("hud_btn_cream_pressed.png", 24.0, 24.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("focus", flat_box(Color("#f7e5be"), Color("#fde047"), 3, 8, pad_x, pad_y, 3))
	btn.add_theme_stylebox_override("disabled", tex_box("hud_btn_cream_pressed.png", 24.0, 24.0, pad_x, pad_y, Color(0.82, 0.80, 0.76, 0.75)))


static func style_button_cta(btn: Button, font_size: int = 17, pad_x: float = 16.0, pad_y: float = 10.0) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", Color("#fff8e7"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("#fde047"))
	btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
	btn.add_theme_color_override("font_outline_color", Color("#1a0905"))
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_stylebox_override("normal", tex_box("hud_btn_drop.png", 34.0, 34.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("hover", tex_box("hud_btn_drop_hover.png", 34.0, 34.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("pressed", tex_box("hud_btn_drop_pressed.png", 34.0, 34.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("focus", focus_ring_box(pad_x, pad_y, 10))


static func style_button_accent(
	btn: Button,
	bg: Color,
	border: Color = Color("#f5c869"),
	font_col: Color = Color("#fff9ea"),
	font_size: int = 16,
	pad_x: float = 16.0,
	pad_y: float = 10.0,
	radius: int = 10,
	border_w: int = 2
) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col.lightened(0.12) if font_col.get_luminance() > 0.4 else font_col)
	btn.add_theme_color_override("font_pressed_color", Color("#fde047") if font_col.get_luminance() > 0.4 else font_col)
	btn.add_theme_color_override("font_hover_pressed_color", Color("#fde047") if font_col.get_luminance() > 0.4 else font_col)
	btn.add_theme_color_override("font_focus_color", font_col)
	btn.add_theme_color_override("font_disabled_color", Color("#a89b8a"))
	if font_col.get_luminance() > 0.4:
		btn.add_theme_color_override("font_outline_color", Color("#1a0905"))
		btn.add_theme_constant_override("outline_size", 2)
	else:
		btn.add_theme_constant_override("outline_size", 0)
	var norm := flat_box(bg, border, border_w, radius, pad_x, pad_y, 4)
	var hov := flat_box(bg.lightened(0.10), border.lightened(0.12), border_w, radius, pad_x, pad_y, 4)
	var prs := flat_box(bg.darkened(0.18), border, border_w, radius, pad_x, pad_y, 1)
	var foc := flat_box(bg.lightened(0.08), Color("#fde047"), maxi(3, border_w + 1), radius, pad_x, pad_y, 4)
	var dis := flat_box(Color("#4a3a2f"), Color("#806d54"), border_w, radius, pad_x, pad_y, 0)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("hover_pressed", prs)
	btn.add_theme_stylebox_override("focus", foc)
	btn.add_theme_stylebox_override("disabled", dis)


static func style_choice_card(btn: Button, font_size: int = 13, pad_x: float = 14.0, pad_y: float = 12.0, tint: Color = Color.WHITE) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", maxi(12, font_size))
	btn.add_theme_color_override("font_color", Color("#fff6e0"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("#fde047"))
	btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
	btn.add_theme_stylebox_override("normal", tex_box("hud_card_option.png", 26.0, 26.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("hover", tex_box("hud_card_option_hover.png", 26.0, 26.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("pressed", tex_box("hud_card_option_pressed.png", 26.0, 26.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("focus", focus_ring_box(pad_x, pad_y, 10))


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
	ctrl.scale = Vector2(0.94, 0.94)
	ctrl.modulate.a = 0.0
	var tw := ctrl.create_tween().set_parallel(true)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
