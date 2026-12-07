class_name HUD
extends CanvasLayer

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
var syn_label: Label
var relic_label: Label
var insp_panel: PanelContainer
var insp_title: Label
var insp_stats: Label
var insp_opts: Label
var insp_imprint: Label
var insp_branch: Label
var btn_insp_lock: Button
var btn_absorb_one: Button
var btn_absorb_all: Button
var _insp_uid := -1
var evo_overlay: ColorRect
var evo_title_lbl: Label
var evo_choices_box: VBoxContainer
var core_overlay: ColorRect
var core_choices_box: VBoxContainer
var core_label: Label
var item_grid: GridContainer
var insp_items: Label
var btn_shop_reroll: Button

var shop_overlay: ColorRect
var shop_items_box: VBoxContainer
var shop_coin_lbl: Label
var end_overlay: ColorRect
var end_title_lbl: Label
var end_desc_lbl: Label

var _caption_t := 0.0

func _ready() -> void:
	_build_ui()

func _style_panel(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8)
	return sb

func _build_ui() -> void:
	# Top HUD Bar
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _style_panel(Color("#1b1726"), Color("#3d3354")))
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 44
	add_child(top)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 12)
	top.add_child(th)

	lbl_wave = Label.new(); lbl_wave.text = "웨이브 1 / 5"; th.add_child(lbl_wave)
	lbl_phase = Label.new(); lbl_phase.text = "🕹️ Jolt 3D 뽑기"; th.add_child(lbl_phase)
	lbl_hp = Label.new(); lbl_hp.text = "가게 ❤️❤️❤️"; th.add_child(lbl_hp)
	lbl_coin = Label.new(); lbl_coin.text = "🪙 45"; th.add_child(lbl_coin)
	lbl_claw = Label.new(); lbl_claw.text = "집게 Lv.1"; th.add_child(lbl_claw)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(spacer)

	btn_feel = Button.new(); btn_feel.text = "⚡ 연출:강"
	btn_feel.pressed.connect(func(): feel_mode_pressed.emit())
	th.add_child(btn_feel)

	btn_cam = Button.new(); btn_cam.text = "🎥 유리창 포커스"
	btn_cam.pressed.connect(func(): cam_mode_pressed.emit())
	th.add_child(btn_cam)

	btn_speed = Button.new(); btn_speed.text = "1× 배속"
	btn_speed.pressed.connect(func(): speed_pressed.emit())
	th.add_child(btn_speed)

	btn_mute = Button.new(); btn_mute.text = "🔊 소리"
	btn_mute.pressed.connect(func(): mute_pressed.emit())
	th.add_child(btn_mute)

	var btn_rst := Button.new(); btn_rst.text = "↻ 리셋"
	btn_rst.pressed.connect(func(): restart_pressed.emit())
	th.add_child(btn_rst)

	# Caption Toast
	lbl_caption = Label.new()
	lbl_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_caption.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_caption.offset_top = 54
	lbl_caption.offset_left = -260
	lbl_caption.offset_right = 260
	lbl_caption.add_theme_color_override("font_color", Color("#ffe8a3"))
	lbl_caption.visible = false
	add_child(lbl_caption)

	# Boss HP Label
	lbl_boss = Label.new()
	lbl_boss.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lbl_boss.offset_left = -520
	lbl_boss.offset_right = -290
	lbl_boss.offset_top = 54
	lbl_boss.add_theme_color_override("font_color", Color("#ff8e8e"))
	lbl_boss.visible = false
	add_child(lbl_boss)

	# Bottom Control Hint
	var hint := Label.new()
	hint.text = "마우스 이동·클릭으로 바로 뽑기 (WASD·Space 병행) | 측면뷰: Q/E·우클릭 | 흔들기: R"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 14
	hint.offset_top = -30
	hint.add_theme_color_override("font_color", Color("#c4b8d8"))
	add_child(hint)

	# Right Side Panel
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", _style_panel(Color("#1b1726"), Color("#3d3354")))
	side.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -275
	side.offset_top = 46
	add_child(side)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	side.add_child(sv)

	var phase_row := HBoxContainer.new()
	var pl := Label.new(); pl.text = "Jolt 3D 뽑기 기계"; pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_timer = Label.new(); lbl_timer.text = "18.0s"
	phase_row.add_child(pl); phase_row.add_child(lbl_timer)
	sv.add_child(phase_row)

	claw_box = VBoxContainer.new()
	lbl_grabs = Label.new(); lbl_grabs.text = "⏱️ 무제한 스피드 뽑기"
	claw_box.add_child(lbl_grabs)
	var crow := HBoxContainer.new()
	btn_shake = Button.new(); btn_shake.text = "🫨 흔들기(R·무료)"; btn_shake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_shake.pressed.connect(func(): shake_pressed.emit())
	btn_reroll = Button.new(); btn_reroll.text = "🔄 리롤(20🪙)"; btn_reroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reroll.pressed.connect(func(): reroll_pressed.emit())
	crow.add_child(btn_shake); crow.add_child(btn_reroll)
	claw_box.add_child(crow)
	btn_skip_claw = Button.new(); btn_skip_claw.text = "배치 페이즈로 →"
	btn_skip_claw.pressed.connect(func(): skip_claw_pressed.emit())
	claw_box.add_child(btn_skip_claw)
	sv.add_child(claw_box)

	deploy_box = VBoxContainer.new(); deploy_box.visible = false
	var dl := Label.new(); dl.text = "대기석 영웅 클릭 → 초록 커팅매트 위 자유 배치!\n배치된 영웅은 마우스 드래그로 자유롭게 이동!"; dl.autowrap_mode = TextServer.AUTOWRAP_WORD
	deploy_box.add_child(dl)
	btn_start_battle = Button.new(); btn_start_battle.text = "⚔️ 자동전투 시작!"
	btn_start_battle.pressed.connect(func(): start_battle_pressed.emit())
	deploy_box.add_child(btn_start_battle)
	sv.add_child(deploy_box)

	battle_box = VBoxContainer.new(); battle_box.visible = false
	var bl := Label.new(); bl.text = "종이 영웅들이 파쇄단으로부터 공방을 수호 중!"
	battle_box.add_child(bl)
	sv.add_child(battle_box)

	var btitle := Label.new(); btitle.text = "대기석 (최대 9)"
	sv.add_child(btitle)
	bench_grid = GridContainer.new(); bench_grid.columns = 3
	sv.add_child(bench_grid)

	var jtitle := Label.new(); jtitle.text = "꽝 주머니 (클릭→배치 영웅 클릭)"
	sv.add_child(jtitle)
	junk_grid = GridContainer.new(); junk_grid.columns = 3
	sv.add_child(junk_grid)

	var ititle := Label.new(); ititle.text = "장비 주머니 (영웅 선택 후 클릭 장착)"
	sv.add_child(ititle)
	item_grid = GridContainer.new(); item_grid.columns = 2
	sv.add_child(item_grid)

	core_label = Label.new(); core_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	core_label.add_theme_color_override("font_color", Color("#ffd93d"))
	sv.add_child(core_label)

	syn_label = Label.new(); syn_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	sv.add_child(syn_label)

	relic_label = Label.new(); relic_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	sv.add_child(relic_label)

	# Unit Detail Inspector Card (Slotbound-style random stats, imprints, XP, lock)
	insp_panel = PanelContainer.new()
	insp_panel.add_theme_stylebox_override("panel", _style_panel(Color("#231c36"), Color("#6d5a94")))
	insp_panel.visible = false
	sv.add_child(insp_panel)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 3)
	insp_panel.add_child(iv)
	var ih := HBoxContainer.new()
	insp_title = Label.new(); insp_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_title.add_theme_color_override("font_color", Color("#ffd93d"))
	btn_insp_lock = Button.new(); btn_insp_lock.text = "🔓"
	btn_insp_lock.pressed.connect(func():
		if _insp_uid != -1:
			unit_lock_toggled.emit(_insp_uid))
	ih.add_child(insp_title); ih.add_child(btn_insp_lock)
	iv.add_child(ih)
	insp_stats = Label.new(); insp_stats.autowrap_mode = TextServer.AUTOWRAP_WORD
	insp_opts = Label.new(); insp_opts.autowrap_mode = TextServer.AUTOWRAP_WORD
	insp_opts.add_theme_color_override("font_color", Color("#a5f3fc"))
	insp_imprint = Label.new(); insp_imprint.autowrap_mode = TextServer.AUTOWRAP_WORD
	insp_imprint.add_theme_color_override("font_color", Color("#f9a8d4"))
	insp_branch = Label.new(); insp_branch.autowrap_mode = TextServer.AUTOWRAP_WORD
	insp_branch.add_theme_color_override("font_color", Color("#fde68a"))
	insp_items = Label.new(); insp_items.autowrap_mode = TextServer.AUTOWRAP_WORD
	insp_items.add_theme_color_override("font_color", Color("#93c5fd"))
	iv.add_child(insp_stats); iv.add_child(insp_opts); iv.add_child(insp_imprint); iv.add_child(insp_items); iv.add_child(insp_branch)
	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 6)
	btn_absorb_one = Button.new(); btn_absorb_one.text = "✂️ 덧접기(흡수)"
	btn_absorb_one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_absorb_one.pressed.connect(func(): absorb_mode_toggled.emit())
	btn_absorb_all = Button.new(); btn_absorb_all.text = "⚡ 1성 일괄덧접기"
	btn_absorb_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_absorb_all.pressed.connect(func():
		if _insp_uid != -1:
			absorb_all_pressed.emit(_insp_uid))
	arow.add_child(btn_absorb_one); arow.add_child(btn_absorb_all)
	iv.add_child(arow)

	# Shop Modal Overlay
	shop_overlay = ColorRect.new()
	shop_overlay.color = Color(0.05, 0.04, 0.08, 0.82)
	shop_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop_overlay.visible = false
	add_child(shop_overlay)

	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", _style_panel(Color("#1b1726"), Color("#f5a623")))
	sp.set_anchors_preset(Control.PRESET_CENTER)
	sp.offset_left = -285; sp.offset_right = 285; sp.offset_top = -225; sp.offset_bottom = 225
	shop_overlay.add_child(sp)

	var shop_v := VBoxContainer.new()
	shop_v.add_theme_constant_override("separation", 10)
	sp.add_child(shop_v)
	shop_coin_lbl = Label.new(); shop_coin_lbl.text = "🔧 밤의 공방 — 🪙 0"
	shop_v.add_child(shop_coin_lbl)
	shop_items_box = VBoxContainer.new()
	shop_v.add_child(shop_items_box)
	var sfoot := HBoxContainer.new()
	sfoot.add_theme_constant_override("separation", 8)
	btn_shop_reroll = Button.new(); btn_shop_reroll.text = "🔄 상점 리롤 (10🪙)"
	btn_shop_reroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_shop_reroll.pressed.connect(func(): shop_reroll_pressed.emit())
	var btn_next := Button.new(); btn_next.text = "다음 웨이브로 →"
	btn_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_next.pressed.connect(func(): shop_next_pressed.emit())
	sfoot.add_child(btn_shop_reroll); sfoot.add_child(btn_next)
	shop_v.add_child(sfoot)

	# End Modal Overlay
	end_overlay = ColorRect.new()
	end_overlay.color = Color(0.05, 0.04, 0.08, 0.85)
	end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_overlay.visible = false
	add_child(end_overlay)

	var ep := PanelContainer.new()
	ep.add_theme_stylebox_override("panel", _style_panel(Color("#1b1726"), Color("#ffd93d")))
	ep.set_anchors_preset(Control.PRESET_CENTER)
	ep.offset_left = -210; ep.offset_right = 210; ep.offset_top = -120; ep.offset_bottom = 120
	end_overlay.add_child(ep)

	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 12)
	ep.add_child(ev)
	end_title_lbl = Label.new(); end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_desc_lbl = Label.new(); end_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; end_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	var btn_er := Button.new(); btn_er.text = "↻ 새 런 시작"
	btn_er.pressed.connect(func(): restart_pressed.emit())
	ev.add_child(end_title_lbl); ev.add_child(end_desc_lbl); ev.add_child(btn_er)

	# Branching Evolution Modal Overlay (2-star / 3-star 2-choice)
	evo_overlay = ColorRect.new()
	evo_overlay.color = Color(0.04, 0.03, 0.09, 0.86)
	evo_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	evo_overlay.visible = false
	add_child(evo_overlay)

	var evp := PanelContainer.new()
	evp.add_theme_stylebox_override("panel", _style_panel(Color("#1d162e"), Color("#ffd93d")))
	evp.set_anchors_preset(Control.PRESET_CENTER)
	evp.offset_left = -260; evp.offset_right = 260; evp.offset_top = -170; evp.offset_bottom = 170
	evo_overlay.add_child(evp)

	var evv := VBoxContainer.new()
	evv.add_theme_constant_override("separation", 12)
	evp.add_child(evv)
	evo_title_lbl = Label.new()
	evo_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	evo_title_lbl.add_theme_color_override("font_color", Color("#ffd93d"))
	evv.add_child(evo_title_lbl)
	evo_choices_box = VBoxContainer.new()
	evo_choices_box.add_theme_constant_override("separation", 10)
	evv.add_child(evo_choices_box)

	# Master Craft Tool (Core) 3-Choice Modal Overlay
	core_overlay = ColorRect.new()
	core_overlay.color = Color(0.04, 0.03, 0.09, 0.88)
	core_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	core_overlay.visible = false
	add_child(core_overlay)

	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", _style_panel(Color("#1e1730"), Color("#4ecdc4")))
	cp.set_anchors_preset(Control.PRESET_CENTER)
	cp.offset_left = -280; cp.offset_right = 280; cp.offset_top = -205; cp.offset_bottom = 205
	core_overlay.add_child(cp)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	cp.add_child(cv)
	var ctitle := Label.new()
	ctitle.text = "🧰 공방 마스터 도구 (코어) 3택1 — 룰을 비트는 패시브!"
	ctitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctitle.add_theme_color_override("font_color", Color("#4ecdc4"))
	cv.add_child(ctitle)
	core_choices_box = VBoxContainer.new()
	core_choices_box.add_theme_constant_override("separation", 10)
	cv.add_child(core_choices_box)

	_disable_button_focus(self)

func _disable_button_focus(node: Node) -> void:
	if node is BaseButton:
		(node as BaseButton).focus_mode = Control.FOCUS_NONE
	for c in node.get_children():
		_disable_button_focus(c)

func show_evolution(unit_name: String, target_star: int, choices: Array[Dictionary]) -> void:
	evo_overlay.visible = true
	evo_title_lbl.text = "📐 %s → %d성 전개도 선택!" % [unit_name, target_star]
	for c in evo_choices_box.get_children():
		c.queue_free()
	for ch: Dictionary in choices:
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(460, 74)
		btn.text = "⭐ %s  [%s]\n%s" % [str(ch["name"]), str(ch["tags_str"]), str(ch["desc"])]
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
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(510, 74)
		btn.text = "%s %s\n%s" % [str(ch["icon"]), str(ch["name"]), str(ch["desc"])]
		var cid := str(ch["id"])
		btn.pressed.connect(func(): core_chosen.emit(cid))
		core_choices_box.add_child(btn)

func hide_core_choices() -> void:
	core_overlay.visible = false

func show_caption(msg: String) -> void:
	lbl_caption.text = msg
	lbl_caption.visible = true
	_caption_t = 2.4

func _process(delta: float) -> void:
	if _caption_t > 0.0:
		_caption_t -= delta / maxf(Engine.time_scale, 0.0001)
		if _caption_t <= 0.0:
			lbl_caption.visible = false

func refresh(state: Dictionary) -> void:
	lbl_wave.text = "웨이브 %d / 5" % int(state["wave"])
	var pnames := {"claw": "🕹️ Jolt 3D 뽑기", "emergency_claw": "🚨 긴급 뽑기!", "deploy": "📖 언박싱 배치", "battle": "⚔️ 자동전투", "shop": "🔧 공방"}
	lbl_phase.text = pnames.get(state["phase"], state["phase"])
	var hp := int(state["shop_hp"])
	lbl_hp.text = "가게 " + "❤️".repeat(hp) + "🖤".repeat(maxi(0, 3 - hp))
	lbl_coin.text = "🪙 %d" % int(state["coins"])
	lbl_claw.text = "집게 Lv.%d (토크 %.1f)" % [int(state["claw_lv"]), float(state["torque"])]
	if bool(state.get("overtime", false)):
		lbl_grabs.text = "⚡ 오버타임 인양 중!"
	elif bool(state.get("tilt_locked", false)):
		lbl_grabs.text = "🚨 TILT 잠금 중!"
	else:
		lbl_grabs.text = "⏱️ 무제한 스피드 뽑기"

	var ph: String = state["phase"]
	claw_box.visible = (ph == "claw" or ph == "emergency_claw")
	deploy_box.visible = (ph == "deploy")
	battle_box.visible = (ph == "battle")
	btn_shake.disabled = bool(state.get("tilt_locked", false)) or ph == "emergency_claw"
	btn_reroll.disabled = int(state["coins"]) < 20 or ph == "emergency_claw"

	for c in bench_grid.get_children():
		c.queue_free()
	var bench: Array = state["bench"]
	var sel_b := int(state["selected_bench_uid"])
	for i in range(9):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(78, 38)
		if i < bench.size():
			var u: Dictionary = bench[i]
			b.text = "%s%s\n%s" % ["🔒" if bool(u.get("locked", false)) else "", "★".repeat(int(u["star"])), u["name"]]
			if int(u["uid"]) == sel_b:
				b.modulate = Color("#ffd93d")
			var uid := int(u["uid"])
			b.pressed.connect(func(): bench_selected.emit(uid))
		else:
			b.text = "빈 칸"
			b.disabled = true
		bench_grid.add_child(b)

	for c in junk_grid.get_children():
		c.queue_free()
	var jbag: Array = state["junk_bag"]
	var sel_j := int(state["selected_junk_idx"])
	for i in range(mini(6, jbag.size())):
		var jd: Dictionary = GameData.JUNK_TYPES[jbag[i]]
		var jb := Button.new()
		jb.focus_mode = Control.FOCUS_NONE
		jb.custom_minimum_size = Vector2(78, 34)
		jb.text = jd["name"]
		if i == sel_j:
			jb.modulate = Color("#4ecdc4")
		var idx := i
		jb.pressed.connect(func(): junk_selected.emit(idx))
		junk_grid.add_child(jb)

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

	for c in item_grid.get_children():
		c.queue_free()
	var ibag: Array = state.get("item_bag", [])
	for i in range(mini(6, ibag.size())):
		var idf := GameData.get_item(str(ibag[i]))
		var ib := Button.new()
		ib.focus_mode = Control.FOCUS_NONE
		ib.custom_minimum_size = Vector2(118, 30)
		ib.text = "🔧 " + str(idf["name"])
		var idx := i
		ib.pressed.connect(func(): item_equip_pressed.emit(idx))
		item_grid.add_child(ib)

	var iu: Dictionary = state.get("inspected_unit", {})
	if iu.is_empty():
		insp_panel.visible = false
		_insp_uid = -1
	else:
		insp_panel.visible = true
		_insp_uid = int(iu["uid"])
		var locked := bool(iu.get("locked", false))
		btn_insp_lock.text = "🔒 잠금" if locked else "🔓 해제"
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
		btn_absorb_one.text = "✂️ 대기석 클릭!(취소)" if abs_on else "✂️ 덧접기(흡수)"
		btn_absorb_one.modulate = Color("#ff8787") if abs_on else Color.WHITE
		var can_abs := (ph == "deploy" or ph == "claw")
		btn_absorb_one.disabled = not can_abs
		btn_absorb_all.disabled = not can_abs

func show_shop(coins: int, offers: Array[Dictionary], reroll_cost: int = 10) -> void:
	shop_overlay.visible = true
	shop_coin_lbl.text = "🔧 밤의 공방 — 보유 🪙 %d (❄️ 잠금 시 다음 웨이브 유지)" % coins
	btn_shop_reroll.text = "🔄 상점 리롤 (%d🪙)" % reroll_cost
	btn_shop_reroll.disabled = coins < reroll_cost
	for c in shop_items_box.get_children():
		c.queue_free()
	for i in range(offers.size()):
		var o: Dictionary = offers[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = "%s (%d🪙) — %s" % [o["title"], int(o["cost"]), o["desc"]]
		btn.disabled = coins < int(o["cost"])
		var idx := i
		btn.pressed.connect(func(): shop_buy_pressed.emit(idx))
		var fbtn := Button.new()
		fbtn.focus_mode = Control.FOCUS_NONE
		var is_frz := bool(o.get("frozen", false))
		fbtn.text = "❄️잠금됨" if is_frz else "❄️잠금"
		fbtn.modulate = Color("#7dd3fc") if is_frz else Color.WHITE
		fbtn.pressed.connect(func(): shop_freeze_toggled.emit(idx))
		row.add_child(btn); row.add_child(fbtn)
		shop_items_box.add_child(row)

func hide_shop() -> void:
	shop_overlay.visible = false

func show_end(won: bool, wave: int) -> void:
	end_overlay.visible = true
	end_title_lbl.text = "🏆 오리가미 공방을 지켜냈습니다!" if won else "💀 파쇄단이 공방을 철거했습니다..."
	end_desc_lbl.text = "3D 물리 집게 & 페이퍼크래프트 영웅들과 파쇄단을 막아냈습니다!" if won else ("웨이브 %d에서 패배했습니다." % wave)
