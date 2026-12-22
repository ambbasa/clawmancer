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


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	offset_left = 14
	offset_top = 104
	offset_right = 158
	offset_bottom = 104
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_END
	mouse_filter = Control.MOUSE_FILTER_PASS
	visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.07, 0.05, 0.84)
	sb.border_color = Color("#b8893c")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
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
		btn.custom_minimum_size = Vector2(138, 30)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_outline_color", Color("#120a06"))
		btn.add_theme_constant_override("outline_size", 2)
		var cap_sk: String = sk
		btn.pressed.connect(func():
			AudioManager.play_combat_sfx("ui_click")
			_selected_key = "" if _selected_key == cap_sk else cap_sk
			_sync_tooltip()
		)
		btn.mouse_entered.connect(func():
			_selected_key = cap_sk
			_sync_tooltip()
		)
		btn.mouse_exited.connect(func():
			if _selected_key == cap_sk:
				_selected_key = ""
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
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.08, 0.05, 0.03, 0.94)
	tsb.border_color = Color("#e5be62")
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(8)
	tsb.content_margin_left = 8
	tsb.content_margin_right = 8
	tsb.content_margin_top = 6
	tsb.content_margin_bottom = 6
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
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = bd
	st.set_border_width_all(bw)
	st.set_corner_radius_all(6)
	st.content_margin_left = 7
	st.content_margin_right = 7
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	return st


func refresh(syn: Dictionary, relics: Array, phase: String, is_portrait: bool) -> void:
	var show_rail := (phase in ["PREP", "BATTLE"]) and not TutorialManager.is_run_active()
	visible = show_rail
	if not show_rail:
		_selected_key = ""
		if _tooltip_panel != null:
			_tooltip_panel.visible = false
		return

	offset_top = (196.0 if phase == "BATTLE" else 132.0) if is_portrait else (168.0 if phase == "BATTLE" else 104.0)
	for sk in SYN_ORDER:
		var cnt := int(syn.get(sk, 0))
		var is_12: bool = (String(sk) == "clockwork" or String(sk) == "jackpot")
		var th_lo := 1 if is_12 else 2
		var th_hi := 2 if is_12 else 4
		var tier := 2 if cnt >= th_hi else (1 if cnt >= th_lo else 0)
		_tiers[sk] = tier
		var btn: Button = _pills[sk] as Button
		var sdef: Dictionary = GameCatalog.SYNERGIES.get(sk, {})
		var accent: Color = sdef.get("color", Color("#b8893c"))
		var glyph := String(SYN_GLYPHS.get(sk, "●"))
		var label := String(SYN_SHORT.get(sk, sk))
		btn.text = "%s %s %d/%d" % [glyph, label, cnt, th_hi if cnt >= th_lo else th_lo]
		if tier == 2:
			btn.add_theme_stylebox_override("normal", _make_tier_style(Color("#594214f2"), Color("#f5c542"), 2))
			btn.add_theme_stylebox_override("hover", _make_tier_style(Color("#70541bf8"), Color("#fef08a"), 2))
			btn.add_theme_color_override("font_color", Color("#fef08a"))
			btn.modulate.a = 1.0
		elif tier == 1:
			btn.add_theme_stylebox_override("normal", _make_tier_style(Color("#3a2613f0"), accent.lerp(Color("#e5b554"), 0.5), 2))
			btn.add_theme_stylebox_override("hover", _make_tier_style(Color("#4f361bf8"), accent, 2))
			btn.add_theme_color_override("font_color", Color("#fff6e0"))
			btn.modulate.a = 1.0
		else:
			btn.add_theme_stylebox_override("normal", _make_tier_style(Color("#18110ce0"), Color("#63503d"), 1))
			btn.add_theme_stylebox_override("hover", _make_tier_style(Color("#2b1f17f0"), Color("#9e7d52"), 1))
			btn.add_theme_color_override("font_color", Color("#cfc0ac"))
			btn.modulate.a = 0.62
		btn.custom_minimum_size = Vector2(138, 30 if not is_portrait else 38)
		btn.add_theme_font_size_override("font_size", 13 if not is_portrait else 15)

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
		var csb := StyleBoxFlat.new()
		var rcol: Color = rdef.get("color", Color("#d99b38"))
		csb.bg_color = rcol.darkened(0.55)
		csb.border_color = rcol
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(4)
		csb.content_margin_left = 4; csb.content_margin_right = 4
		csb.content_margin_top = 2; csb.content_margin_bottom = 2
		chip.add_theme_stylebox_override("normal", csb)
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
	_tooltip_lbl.text = "%s %s\n• %s\n• %s" % [
		String(SYN_GLYPHS.get(_selected_key, "●")),
		String(sdef.get("name", _selected_key)),
		String(sdef.get("tier2", "")),
		String(sdef.get("tier4", "")),
	]
	_tooltip_panel.visible = true
