class_name WorkshopHubModal
extends ColorRect

signal rune_upgrade_pressed(rune_id: String)
signal gacha_pull_pressed()
signal essence_fuse_pressed()
signal quest_claim_pressed(quest_id: String)
signal glory_buy_pressed(offer_id: String)

var _hud: HUD
var _header_lbl: Label
var _content_box: VBoxContainer
var _tab := "runes"
var _last_meta: MetaState = null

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
	_header_lbl = _hud._make_ink_label("공방 성장 허브", HUD.COL_INK)
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var btn_close := Button.new(); btn_close.text = "닫기"; btn_close.custom_minimum_size = Vector2(72, 38)
	_hud._style_btn(btn_close, HUD.COL_RED, Color.WHITE)
	btn_close.pressed.connect(func(): visible = false)
	htop.add_child(_header_lbl); htop.add_child(btn_close)
	hv.add_child(htop)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	for td: Array in [["runes", "룬 항아리"], ["bonds", "영웅 유대"], ["gacha", "스페셜 상자"], ["quests", "퀘스트·상점"]]:
		var tb := Button.new(); tb.text = str(td[1]); tb.custom_minimum_size = Vector2(0, 40)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hud._style_btn(tb, HUD.COL_TEAL, Color.WHITE)
		var t_id: String = str(td[0])
		tb.pressed.connect(func(): _tab = t_id; if _last_meta != null: show_hub(_last_meta))
		tabs.add_child(tb)
	hv.add_child(tabs)

	var hscroll := ScrollContainer.new()
	hscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hv.add_child(hscroll)
	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 6)
	hscroll.add_child(_content_box)

func show_hub(meta: MetaState) -> void:
	_last_meta = meta
	var was_vis := visible
	visible = true
	if not was_vis and _hud != null and get_child_count() > 0:
		_hud.animate_paper_open(get_child(0) as Control)
	_header_lbl.text = "공방 성장 | 장인 Lv.%d (%d/%d XP) | 가루 %d | 별사탕 %d | 별보석 %d | 정수 %d" % [
		meta.player_lv, meta.player_xp, meta.xp_for_next_player_lv(),
		meta.paper_dust, meta.sugar_stars, meta.star_gems, meta.paper_essence
	]
	for c in _content_box.get_children():
		c.queue_free()

	if _tab == "runes":
		_content_box.add_child(_hud._make_ink_label("[공방 룬 항아리] 종이 가루로 모든 영웅의 영구 전투력을 강화하세요.", HUD.COL_INK_MUTED, true))
		for rd: Dictionary in MetaState.RUNE_DEFS:
			var rid: String = str(rd["id"])
			var lv: int = int(meta.runes.get(rid, 0))
			var cost: int = meta.rune_cost(rid)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			var info := _hud._make_ink_label("%s (Lv.%d) — %s" % [str(rd["name"]), lv, str(rd["desc"])], HUD.COL_INK, true)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var ub := Button.new(); ub.custom_minimum_size = Vector2(0, 40)
			ub.text = "강화 (가루 %d)" % cost
			ub.disabled = meta.paper_dust < cost
			_hud._style_btn(ub, HUD.COL_GOLD, HUD.COL_INK)
			ub.pressed.connect(func(): rune_upgrade_pressed.emit(rid))
			row.add_child(info); row.add_child(ub)
			_content_box.add_child(row)
	elif _tab == "bonds":
		_content_box.add_child(_hud._make_ink_label("[영웅 유대감] 전투에 출전한 영웅 계열의 친밀도가 오르며 영구 HP/공격력 +5%%/Lv가 적용됩니다.", HUD.COL_INK_MUTED, true))
		var fam_names := {"warrior": "박스 기사", "archer": "비행기 사수", "spearman": "연필 창병", "mage": "잉크 마법사", "cavalry": "종이말 기병", "duelist": "가위 결투가"}
		for fam: String in ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"]:
			var b: Dictionary = meta.unit_bonds.get(fam, {"lv": 1, "xp": 0})
			var blv := int(b.get("lv", 1))
			var bxp := int(b.get("xp", 0))
			var nxt := meta.xp_for_next_bond_lv(blv)
			var bonus_pct := (blv - 1) * 5
			_content_box.add_child(_hud._make_ink_label("%s — 유대 Lv.%d (%d/%d XP) | 영구 HP·공격 +%d%%" % [fam_names[fam], blv, bxp, nxt, bonus_pct], HUD.COL_INK))
	elif _tab == "gacha":
		_content_box.add_child(_hud._make_ink_label("[스페셜 뽑기 상자] 별 보석 15개로 영웅 도면을 뽑으세요. 중복 시 종이 정수 +15로 자동 변환됩니다!", HUD.COL_INK_MUTED, true))
		var pb := Button.new(); pb.custom_minimum_size = Vector2(0, 40)
		pb.text = "스페셜 상자 뽑기 (별 보석 15) — 보유 %d" % meta.star_gems
		pb.disabled = meta.star_gems < 15
		_hud._style_btn(pb, HUD.COL_GOLD, HUD.COL_INK)
		pb.pressed.connect(func(): gacha_pull_pressed.emit())
		_content_box.add_child(pb)

		var fb := Button.new(); fb.custom_minimum_size = Vector2(0, 40)
		fb.text = "종이 정수 합성 (정수 30 → 전 영웅 +6%%, 현재 +%d단계)" % meta.fusion_tier
		fb.disabled = meta.paper_essence < 30
		_hud._style_btn(fb, HUD.COL_TEAL, Color.WHITE)
		fb.pressed.connect(func(): essence_fuse_pressed.emit())
		_content_box.add_child(fb)

		_content_box.add_child(_hud._make_ink_label("수집된 스페셜 도면: %d / %d종" % [meta.unlocked_blueprints.size(), MetaState.SPECIAL_POOL.size()], HUD.COL_INK))
	else:
		_content_box.add_child(_hud._make_ink_label("[일일 퀘스트] 목표를 완료해 별사탕을 모으세요.", HUD.COL_INK_MUTED))
		for q: Dictionary in meta.daily_quests:
			var qid: String = str(q["id"])
			var row := HBoxContainer.new()
			var ql := _hud._make_ink_label("%s (%d/%d) — 별사탕 +%d" % [str(q["title"]), int(q["cur"]), int(q["goal"]), int(q["reward"])], HUD.COL_INK, true)
			ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var cb := Button.new(); cb.custom_minimum_size = Vector2(0, 40)
			var done := int(q["cur"]) >= int(q["goal"])
			var clm := bool(q.get("claimed", false))
			cb.text = "완료됨" if clm else ("수령" if done else "진행 중")
			cb.disabled = clm or not done
			_hud._style_btn(cb, HUD.COL_GOLD if (done and not clm) else HUD.COL_CARD, HUD.COL_INK)
			cb.pressed.connect(func(): quest_claim_pressed.emit(qid))
			row.add_child(ql); row.add_child(cb)
			_content_box.add_child(row)

		_content_box.add_child(_hud._make_ink_label("[영광의 공방 상점] 보유 별사탕: %d" % meta.sugar_stars, HUD.COL_INK))
		for off: Array in [["dust_pack", "종이 가루 +45 (별사탕 15)", 15], ["gem_pack", "별 보석 +20 (별사탕 20)", 20], ["essence_pack", "종이 정수 +25 (별사탕 15)", 15]]:
			var oid: String = str(off[0])
			var ob := Button.new(); ob.custom_minimum_size = Vector2(0, 40); ob.text = str(off[1])
			ob.disabled = meta.sugar_stars < int(off[2])
			_hud._style_btn(ob, HUD.COL_TEAL, Color.WHITE)
			ob.pressed.connect(func(): glory_buy_pressed.emit(oid))
			_content_box.add_child(ob)
