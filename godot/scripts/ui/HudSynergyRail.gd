class_name HudSynergyRail
extends PanelContainer

## Compact TFT-style interactive Synergy & Relic Rail (v5.0).
## Dual-coded (geometric shape + color) for colorblind readability; Galmuri11-safe glyphs only.

const SYN_ORDER := ["iron", "fire", "frost", "volt", "clockwork", "jackpot"]
const SYN_GLYPHS := {
	"iron": "■",
	"fire": "▲",
	"frost": "◆",
	"volt": "★",
	"clockwork": "●",
	"jackpot": "+",
}
const SYN_SHORT := {
	"iron": "철벽",
	"fire": "기폭",
	"frost": "파쇄",
	"volt": "과부하",
	"clockwork": "태엽",
	"jackpot": "잭팟",
}

var _pill_vbox: VBoxContainer
var _relic_row: HFlowContainer
var _tooltip_lbl: Label
var _tooltip_panel: PanelContainer
var _pills: Dictionary = {}
var _tiers: Dictionary = {}
var _selected_key: String = ""
var _pinned_key: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	offset_left = 10
	offset_top = 104
	offset_right = 158
	offset_bottom = 104
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_END
	mouse_filter = Control.MOUSE_FILTER_PASS
	visible = false

	UiThemeKit.apply_atelier_panel(self, 10.0, 8.0)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 4)
	add_child(root_v)

	_pill_vbox = VBoxContainer.new()
	_pill_vbox.add_theme_constant_override("separation", 3)
	root_v.add_child(_pill_vbox)

	for sk in SYN_ORDER:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.icon = UiThemeKit.load_synergy_icon(sk)
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 24)
		btn.add_theme_constant_override("h_separation", 7)
		btn.custom_minimum_size = Vector2(162, 36)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_outline_color", Color("#120a06"))
		btn.add_theme_constant_override("outline_size", 2)
		var cap_sk: String = sk
		btn.pressed.connect(func():
			AudioManager.play_combat_sfx("ui_click")
			_pinned_key = "" if _pinned_key == cap_sk else cap_sk
			_selected_key = _pinned_key
			EventBus.synergy_highlight_changed.emit(_pinned_key)
			_sync_tooltip()
		)
		btn.mouse_entered.connect(func():
			_selected_key = cap_sk
			_sync_tooltip()
		)
		btn.mouse_exited.connect(func():
			_selected_key = _pinned_key
			_sync_tooltip()
		)
		_pill_vbox.add_child(btn)
		_pills[sk] = btn
		_tiers[sk] = 0

	_relic_row = HFlowContainer.new()
	_relic_row.add_theme_constant_override("h_separation", 4)
	_relic_row.add_theme_constant_override("v_separation", 4)
	root_v.add_child(_relic_row)

	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.visible = false
	UiThemeKit.apply_modal_frame(_tooltip_panel, 12.0, 10.0)
	root_v.add_child(_tooltip_panel)

	_tooltip_lbl = Label.new()
	_tooltip_lbl.custom_minimum_size = Vector2(204, 0)
	_tooltip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_lbl.add_theme_font_size_override("font_size", 13)
	_tooltip_lbl.add_theme_color_override("font_color", Color("#fff6e0"))
	_tooltip_lbl.add_theme_color_override("font_outline_color", Color("#120a06"))
	_tooltip_lbl.add_theme_constant_override("outline_size", 1)
	_tooltip_panel.add_child(_tooltip_lbl)


func get_pill_count() -> int:
	return _pills.size()


func get_active_tier(syn_key: String) -> int:
	return int(_tiers.get(syn_key, 0))


func _make_tier_style(bg: Color, bd: Color, bw: int = 1) -> StyleBoxFlat:
	return UiThemeKit.flat_box(bg, bd, bw, 6, 7.0, 3.0, 0)


func refresh(syn: Dictionary, relics: Array, phase: String, is_portrait: bool) -> void:
	var show_rail := (phase in ["PREP", "BATTLE"]) and not TutorialManager.is_run_active()
	visible = show_rail
	if not show_rail:
		if _pinned_key != "":
			_pinned_key = ""
			EventBus.synergy_highlight_changed.emit("")
		_selected_key = ""
		if _tooltip_panel != null:
			_tooltip_panel.visible = false
		return

	var vp_x := get_viewport_rect().size.x if get_viewport() != null else 1280.0
	var k := clampf(vp_x / 1280.0, 0.56, 1.0)
	offset_left = 10.0
	offset_top = ((292.0 * k) if phase == "BATTLE" else (142.0 * k)) if is_portrait else (188.0 if phase == "BATTLE" else 104.0)
	offset_bottom = offset_top
	offset_right = (240.0 * k) if is_portrait else 158.0
	for sk in SYN_ORDER:
		var cnt := int(syn.get(sk, 0))
		var is_12: bool = (String(sk) == "clockwork" or String(sk) == "jackpot")
		var th_lo := 1 if is_12 else 2
		var th_hi := 2 if is_12 else 4
		var tier := 2 if cnt >= th_hi else (1 if cnt >= th_lo else 0)
		var prev_tier := int(_tiers.get(sk, 0))
		_tiers[sk] = tier
		var btn: Button = _pills[sk] as Button
		if tier > prev_tier and DisplayServer.get_name() != "headless" and not SaveManager.get_reduce_flashing():
			btn.pivot_offset = btn.size * 0.5
			var ptw := btn.create_tween()
			ptw.set_ignore_time_scale(true)
			ptw.tween_property(btn, "scale", Vector2(1.11, 1.11), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			ptw.tween_property(btn, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var sdef: Dictionary = GameCatalog.SYNERGIES.get(sk, {})
		var accent: Color = sdef.get("color", Color("#b8893c"))
		var glyph := String(SYN_GLYPHS.get(sk, "●"))
		var label := String(SYN_SHORT.get(sk, sk))
		var is_near := (tier == 0 and cnt > 0 and cnt == th_lo - 1)
		btn.text = "%s  %d/%d%s" % [label, cnt, th_hi if cnt >= th_lo else th_lo, " (+1)" if is_near else ""]
		if tier == 2:
			btn.add_theme_stylebox_override("normal", _make_tier_style(Color("#362b14f2"), Color("#f4d58d"), 1))
			btn.add_theme_stylebox_override("hover", _make_tier_style(Color("#70541bf8"), Color("#fef08a"), 2))
			btn.add_theme_stylebox_override("focus", UiThemeKit.focus_ring_box(7.0, 3.0, 6))
			btn.add_theme_color_override("font_color", Color("#fef08a"))
			btn.modulate.a = 1.0
		elif tier == 1:
			btn.add_theme_stylebox_override("normal", _make_tier_style(Color("#262018f0"), accent.lerp(Color("#d9b978"), 0.5), 1))
			btn.add_theme_stylebox_override("hover", _make_tier_style(Color("#4f361bf8"), accent, 2))
			btn.add_theme_stylebox_override("focus", UiThemeKit.focus_ring_box(7.0, 3.0, 6))
			btn.add_theme_color_override("font_color", Color("#fff6e0"))
			btn.modulate.a = 1.0
		elif is_near:
			btn.add_theme_stylebox_override("normal", _make_tier_style(Color("#261d14f0"), Color("#d4a44a"), 1))
			btn.add_theme_stylebox_override("hover", _make_tier_style(Color("#3a2a19f5"), Color("#f4d58d"), 1))
			btn.add_theme_stylebox_override("focus", UiThemeKit.focus_ring_box(7.0, 3.0, 6))
			btn.add_theme_color_override("font_color", Color("#fde68a"))
			btn.modulate.a = 0.96
		else:
			btn.add_theme_stylebox_override("normal", _make_tier_style(Color("#1c1512eb"), accent.darkened(0.35), 1))
			btn.add_theme_stylebox_override("hover", _make_tier_style(Color("#2b1f17f0"), Color("#9e7d52"), 1))
			btn.add_theme_stylebox_override("focus", UiThemeKit.focus_ring_box(7.0, 3.0, 6))
			btn.add_theme_color_override("font_color", Color("#a89b88"))
			btn.modulate.a = 0.62
		btn.custom_minimum_size = Vector2(216.0 * k, 46.0 * k) if is_portrait else Vector2(134, 30)
		btn.add_theme_constant_override("icon_max_width", int(roundf(28.0 * k)) if is_portrait else 20)
		btn.add_theme_constant_override("h_separation", int(roundf(8.0 * k)) if is_portrait else 6)
		btn.add_theme_font_size_override("font_size", int(roundf(19.0 * k)) if is_portrait else 12)

	for ch in _relic_row.get_children():
		ch.queue_free()
	var shown := 0
	for rv in relics:
		var rid := String(rv)
		var rdef: Dictionary = GameCatalog.RELICS.get(rid, {})
		if rdef.is_empty():
			continue
		var chip := Label.new()
		var rname := String(rdef.get("name", rid))
		chip.text = rname.left(2)
		chip.tooltip_text = "%s: %s" % [rname, String(rdef.get("desc", ""))]
		chip.add_theme_font_size_override("font_size", 12)
		chip.add_theme_color_override("font_color", Color("#fff6e0"))
		chip.add_theme_color_override("font_outline_color", Color("#120a06"))
		chip.add_theme_constant_override("outline_size", 1)
		var rcol: Color = rdef.get("color", Color("#d99b38"))
		chip.add_theme_stylebox_override("normal", UiThemeKit.flat_box(rcol.darkened(0.55), rcol, 1, 4, 4.0, 2.0, 0))
		_relic_row.add_child(chip)
		shown += 1
		if shown >= 6:
			break
	_relic_row.visible = (shown > 0)
	_sync_tooltip()


func _sync_tooltip() -> void:
	if _tooltip_panel == null or _tooltip_lbl == null:
		return
	if _selected_key == "" or not GameCatalog.SYNERGIES.has(_selected_key):
		_tooltip_panel.visible = false
		return
	var sdef: Dictionary = GameCatalog.SYNERGIES[_selected_key]
	var cur_t := int(_tiers.get(_selected_key, 0))
	var is_12 := (_selected_key == "clockwork" or _selected_key == "jackpot")
	var lo_tag := "★[1]" if (is_12 and cur_t >= 1) else ("[1]" if is_12 else ("★[2]" if cur_t >= 1 else "[2]"))
	var hi_tag := "★[2]" if (is_12 and cur_t >= 2) else ("[2]" if is_12 else ("★[4]" if cur_t >= 2 else "[4]"))
	_tooltip_lbl.text = "%s %s\n%s %s\n%s %s" % [
		String(SYN_GLYPHS.get(_selected_key, "●")),
		String(sdef.get("name", _selected_key)),
		lo_tag, String(sdef.get("tier2", "")),
		hi_tag, String(sdef.get("tier4", "")),
	]
	_tooltip_panel.visible = true
