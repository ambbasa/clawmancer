class_name WorkshopHubModal
extends ColorRect

var _hud: HUD
var _header_lbl: Label
var _content_box: VBoxContainer
var _btn_close: Button

func setup(hud_ref: HUD) -> void:
	_hud = hud_ref
	color = Color(0.10, 0.08, 0.06, 0.72)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			visible = false)

	var hp_panel := PanelContainer.new()
	hp_panel.add_theme_stylebox_override("panel", _hud._style_paper(HUD.COL_CREAM, HUD.COL_BORDER, 8, 16, 8))
	hp_panel.set_anchors_preset(Control.PRESET_CENTER)
	hp_panel.offset_left = -330; hp_panel.offset_right = 330
	hp_panel.offset_top = -240; hp_panel.offset_bottom = 240
	add_child(hp_panel)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 8)
	hp_panel.add_child(hv)

	var htop := HBoxContainer.new()
	_header_lbl = _hud._make_ink_label("영웅 유대 · 기록", HUD.COL_INK)
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_close = Button.new(); _btn_close.text = "닫기"; _btn_close.custom_minimum_size = Vector2(72, 38)
	_hud._style_btn(_btn_close, HUD.COL_RED, Color.WHITE)
	_btn_close.focus_mode = Control.FOCUS_ALL
	_btn_close.pressed.connect(func(): visible = false)
	htop.add_child(_header_lbl); htop.add_child(_btn_close)
	hv.add_child(htop)

	var hscroll := ScrollContainer.new()
	hscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hv.add_child(hscroll)
	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 6)
	hscroll.add_child(_content_box)

func show_hub(meta: MetaState) -> void:
	var was_vis := visible
	visible = true
	if not was_vis and _hud != null and get_child_count() > 0:
		_hud.animate_paper_open(get_child(0) as Control)
	if _btn_close != null:
		_btn_close.call_deferred("grab_focus")
	_header_lbl.text = "영웅 유대 | 장인 Lv.%d (%d/%d XP) | 클리어 %d | 나사 %d" % [
		meta.player_lv, meta.player_xp, meta.xp_for_next_player_lv(),
		meta.stage_stars.size(), meta.paper_dust
	]
	for c in _content_box.get_children():
		c.queue_free()

	_content_box.add_child(_hud._make_ink_label("[영웅 유대감] 전투에 출전한 영웅 계열의 친밀도가 오르며 영구 HP/공격력 +5%%/Lv가 적용됩니다.", HUD.COL_INK_MUTED, true))
	var fam_names := {"warrior": "박스 기사", "archer": "비행기 사수", "spearman": "연필 창병", "mage": "잉크 마법사", "cavalry": "태엽말 기병", "duelist": "커터 결투가"}
	for fam: String in ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"]:
		var b: Dictionary = meta.unit_bonds.get(fam, {"lv": 1, "xp": 0})
		var blv := int(b.get("lv", 1))
		var bxp := int(b.get("xp", 0))
		var nxt := meta.xp_for_next_bond_lv(blv)
		var bonus_pct := (blv - 1) * 5
		_content_box.add_child(_hud._make_ink_label("%s — 유대 Lv.%d (%d/%d XP) | 영구 HP·공격 +%d%%" % [fam_names[fam], blv, bxp, nxt, bonus_pct], HUD.COL_INK))
	if not meta.stage_stars.is_empty():
		var total_stars := 0
		for sk in meta.stage_stars.keys():
			total_stars += int(meta.stage_stars[sk])
		_content_box.add_child(_hud._make_ink_label("[스테이지 별 기록] 클리어 %d스테이지 · 누적 ★%d" % [meta.stage_stars.size(), total_stars], HUD.COL_INK))
