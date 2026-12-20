class_name UiThemeKit
extends RefCounted

## Centralized Victorian Brass & Mahogany Toymaker Atelier UI Theme Kit (v5.7).
## Enforces 9-slice bespoke textures, >10:1 text contrast, touch targets, and spring modal open.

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


static func apply_status_pill(panel: PanelContainer, pad_x: float = 10.0, pad_y: float = 5.0) -> void:
	panel.add_theme_stylebox_override("panel", tex_box("hud_pill_brass.png", 24.0, 22.0, pad_x, pad_y))


static func style_button_dark(btn: Button, font_size: int = 12, pad_x: float = 10.0, pad_y: float = 6.0, tint: Color = Color.WHITE) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color("#fff4d8"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("#fde047"))
	btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color("#8a7760"))
	btn.add_theme_stylebox_override("normal", tex_box("hud_btn_dark.png", 22.0, 22.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("hover", tex_box("hud_btn_dark_hover.png", 22.0, 22.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("pressed", tex_box("hud_btn_dark_pressed.png", 22.0, 22.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("focus", tex_box("hud_btn_dark_hover.png", 22.0, 22.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("disabled", tex_box("hud_btn_dark_pressed.png", 22.0, 22.0, pad_x, pad_y, Color(0.7, 0.7, 0.7, 0.78)))


static func style_button_brass(btn: Button, font_size: int = 13, pad_x: float = 12.0, pad_y: float = 6.0) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color("#2b1a10"))
	btn.add_theme_color_override("font_hover_color", Color("#1b0f08"))
	btn.add_theme_color_override("font_pressed_color", Color("#2b1a10"))
	btn.add_theme_color_override("font_focus_color", Color("#1b0f08"))
	btn.add_theme_color_override("font_disabled_color", Color("#7c6852"))
	btn.add_theme_stylebox_override("normal", tex_box("hud_btn_cream.png", 24.0, 24.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("hover", tex_box("hud_btn_cream_hover.png", 24.0, 24.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("pressed", tex_box("hud_btn_cream_pressed.png", 24.0, 24.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("focus", tex_box("hud_btn_cream_hover.png", 24.0, 24.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("disabled", tex_box("hud_btn_cream_pressed.png", 24.0, 24.0, pad_x, pad_y, Color(0.82, 0.80, 0.76, 0.75)))


static func style_button_cta(btn: Button, font_size: int = 17, pad_x: float = 16.0, pad_y: float = 10.0) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color("#fff8e7"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("#fde047"))
	btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
	btn.add_theme_stylebox_override("normal", tex_box("hud_btn_drop.png", 34.0, 34.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("hover", tex_box("hud_btn_drop_hover.png", 34.0, 34.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("pressed", tex_box("hud_btn_drop_pressed.png", 34.0, 34.0, pad_x, pad_y))
	btn.add_theme_stylebox_override("focus", tex_box("hud_btn_drop_hover.png", 34.0, 34.0, pad_x, pad_y))


static func style_choice_card(btn: Button, font_size: int = 13, pad_x: float = 14.0, pad_y: float = 12.0, tint: Color = Color.WHITE) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color("#fff6e0"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("#fde047"))
	btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
	btn.add_theme_stylebox_override("normal", tex_box("hud_card_option.png", 26.0, 26.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("hover", tex_box("hud_card_option_hover.png", 26.0, 26.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("pressed", tex_box("hud_card_option_pressed.png", 26.0, 26.0, pad_x, pad_y, tint))
	btn.add_theme_stylebox_override("focus", tex_box("hud_card_option_hover.png", 26.0, 26.0, pad_x, pad_y, tint))


static func make_icon(filename: String, sz: int = 18) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load_tex(filename)
	tr.custom_minimum_size = Vector2(sz, sz)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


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
