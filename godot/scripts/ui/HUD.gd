class_name HUD
extends Control

## Clean responsive Control-based HUD (desktop + phone touch):
## - Top bar: Gold, Booth HP, Wave, Grabs Left, Per-Turn Timer (CLAW), Live FPS + RenderProfile badge
## - Synergy & Pusher Elemental Orb Buff readout
## - Bottom bar: Phase switcher (1:뽑기 / 2:푸셔 / 3:배치 / 4:전투), Claw D-pad + Action button, Mod Shop

signal drop_pressed()
signal coin_drop_pressed()
signal side_view_toggled(is_side: bool)
signal virtual_move_changed(vec: Vector2)
signal speed_toggled(mult: float)
signal next_wave_pressed()
signal run_restart_requested()

var _lbl_gold: Label
var _lbl_hp: Label
var _lbl_wave: Label
var _lbl_grabs: Label
var _lbl_timer: Label
var _timer_pill: PanelContainer
var _lbl_perf: Label
var _lbl_synergy: Label
var _toast_panel: PanelContainer
var _lbl_toast: Label
var _toast_timer: float = 0.0
var _wave_track_panel: PanelContainer
var _wave_track_dots: Array[Label] = []
var _summary_panel: PanelContainer
var _lbl_summary: Label
var _summary_bars_box: VBoxContainer
var _summary_timer: float = 0.0
var _judgement_banner: PanelContainer
var _lbl_judgement: Label
var _toast_tween: Tween

var _phase_btns: Dictionary = {}
var _phase_grid: GridContainer
var _btn_action: Button
var _btn_next_wave: Button
var _btn_side: Button
var _btn_shake: Button
var _btn_speed: Button
var _btn_mod_shop: Button
var _btn_mute: Button
var _btn_settings: Button
var _settings_popup: PanelContainer
var _btn_set_shake: Button
var _btn_set_flash: Button
var _btn_set_bgm: Button
var _btn_set_sfx: Button
var _btn_set_asc: Button
var _lbl_set_asc_desc: Label
var _btn_set_resume: Button
var _btn_set_daily: Button
var _btn_set_title: Button
var _btn_set_close: Button
var _lbl_set_title: Label
var _btn_set_help: Button
var _synergy_rail: HudSynergyRail
var _title_hub: TitleHubOverlay
var _top_margin_box: MarginContainer
var _gameplay_chrome_nodes: Array[CanvasItem] = []
var _top_vbox: VBoxContainer
var _top_row1: HBoxContainer
var _top_row2: HBoxContainer
var _top_spacer1: Control
var _top_spacer2: Control
var _util_box: BoxContainer
var _side_panel: PanelContainer
var _fever_bar: ProgressBar
var _syn_help_btn: Button
var _syn_help_popup: PanelContainer
var _lbl_syn_help: Label
var _bottom_margin: MarginContainer
var _dpad_box: GridContainer
var _mod_modal: ModShopModal
var _claw_part_modal: ClawPartPickModal
var _run_over_modal: RunOverModal
var _evolution_modal: EvolutionPickModal
var _pending_evolutions: Array[Dictionary] = []
var _modal_queue: Array[Dictionary] = []
var _relic_modal: RelicPickModal
var _imprint_modal: ImprintCraftModal
var _campfire_modal: CampfireModal
var _codex_modal: CodexModal
var _map_modal: RunMapModal
var _slice2_row: HBoxContainer
var _btn_reroll: Button
var _btn_extra_grab: Button
var _btn_slot_up: Button
var _btn_run_map: Button
var _btn_forge_toggle: Button
var _forge_expanded: bool = false
var _forge_row: HBoxContainer
var _btn_forge_imp: Button
var _btn_anvil_relic: Button
var _btn_forge_promote: Button
var _unit_inspect_card: UnitInspectCard
var _dps_panel: PanelContainer
var _lbl_dps: Label
var _team_mana_panel: PanelContainer
var _team_mana_row: HBoxContainer
var _team_mana_slots: Dictionary = {}
var _skill_flash_until: Dictionary = {}
var _boss_banner: PanelContainer
var _lbl_boss_name: Label
var _bar_boss_hp: ProgressBar
var _bar_boss_poise: ProgressBar
var _lbl_boss_alert: Label
var _combo_badge: PanelContainer
var _lbl_combo: Label
var _exam_banner: PanelContainer
var _lbl_exam: Label
var _proc_feed_box: VBoxContainer
var _proc_feed_entries: Array[Dictionary] = []
var _proc_sfx_cd: float = 0.0
var _counter_callout: PanelContainer
var _lbl_counter_callout: Label
var _counter_callout_shown: bool = false
var _free_imp_auto_expanded_wave: int = -1
var _tutorial_banner_clearance_y: float = 0.0

var _current_phase: String = "CLAW"
var _claw_busy: bool = false
var _claw_descending: bool = false
var _claw_voltage_low: bool = false
var _claw_voltage_ratio: float = 1.0
var _battle_orbs_ready: int = 0
var _battle_orbs_auto_left: float = 0.0
var _smash_charge: float = 0.0
var _smash_ready: bool = false
var _smash_counter_window: bool = false
var _cam_mode: int = 0
var _speed_mult: float = 1.0
var _held_dirs := {"L": false, "R": false, "U": false, "D": false}
var _perf_accum: float = 0.0
var _boot_elapsed: float = 0.0
var _last_shown_gold: int = -1
var _last_shown_hp: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiThemeKit.build_master_theme()
	_build_top_bar()
	_apply_obsidian_brass_theme()
	_last_layout_key = ""
	_update_responsive_controls()


func _apply_obsidian_brass_theme() -> void:
	_build_side_panel()
	_build_bottom_bar()
	_build_toast()
	_build_wave_track()
	_build_battle_summary()
	_build_judgement_banner()

	_mod_modal = ModShopModal.new()
	add_child(_mod_modal)
	_claw_part_modal = ClawPartPickModal.new()
	_claw_part_modal.visibility_changed.connect(_on_reward_modal_visibility_changed.bind(_claw_part_modal))
	add_child(_claw_part_modal)
	_run_over_modal = RunOverModal.new()
	_run_over_modal.restart_confirmed.connect(func():
		_modal_queue.clear()
		_pending_evolutions.clear()
		_sync_blocking_modal_state()
		run_restart_requested.emit()
	)
	_run_over_modal.endless_confirmed.connect(func():
		if RunState.continue_into_endless():
			EventBus.phase_requested.emit("CLAW")
	)
	add_child(_run_over_modal)
	_evolution_modal = EvolutionPickModal.new()
	_evolution_modal.visibility_changed.connect(_on_reward_modal_visibility_changed.bind(_evolution_modal))
	add_child(_evolution_modal)
	_relic_modal = RelicPickModal.new()
	_relic_modal.visibility_changed.connect(_on_reward_modal_visibility_changed.bind(_relic_modal))
	add_child(_relic_modal)
	_imprint_modal = ImprintCraftModal.new()
	_imprint_modal.visibility_changed.connect(_on_reward_modal_visibility_changed.bind(_imprint_modal))
	add_child(_imprint_modal)
	_campfire_modal = CampfireModal.new()
	_campfire_modal.visibility_changed.connect(_on_reward_modal_visibility_changed.bind(_campfire_modal))
	add_child(_campfire_modal)
	_codex_modal = CodexModal.new()
	_codex_modal.visibility_changed.connect(_on_reward_modal_visibility_changed.bind(_codex_modal))
	add_child(_codex_modal)
	_map_modal = RunMapModal.new()
	_map_modal.visibility_changed.connect(_on_reward_modal_visibility_changed.bind(_map_modal))
	add_child(_map_modal)
	_unit_inspect_card = UnitInspectCard.new()
	_unit_inspect_card.absorb_requested.connect(func(uid: int):
		EventBus.unit_absorb_mode_requested.emit(uid)
	)
	_unit_inspect_card.feed_junk_requested.connect(func(uid: int):
		if RunState.feed_junk_to_unit(uid):
			EventBus.toast_requested.emit("★ 잡동사니 먹이기 완료! 영구 스탯 + XP 증가", Color("#4ade80"))
			_unit_inspect_card.clear_card()
	)
	_unit_inspect_card.evolve_requested.connect(func(uid: int):
		var u := RunState.get_roster_unit(uid)
		if not u.is_empty():
			_enqueue_or_open_modal({"kind": "evolution", "uid": uid, "unit_id": String(u["unit_id"])})
	)
	_unit_inspect_card.sell_requested.connect(func(uid: int):
		var refund := RunState.sell_unit(uid)
		if refund > 0:
			EventBus.toast_requested.emit("유닛 매각 완료! +%dG 획득" % refund, Color("#fde047"))
			_unit_inspect_card.clear_card()
	)
	add_child(_unit_inspect_card)
	_build_dps_panel()
	_build_team_mana_bar()
	_build_boss_banner()
	_build_combo_badge()
	_build_exam_banner()
	_build_proc_feed()
	_build_counter_callout()
	_synergy_rail = HudSynergyRail.new()
	_synergy_rail.name = "HudSynergyRail"
	add_child(_synergy_rail)
	_title_hub = TitleHubOverlay.new()
	_title_hub.name = "TitleHubOverlay"
	_title_hub.play_requested.connect(_on_title_play_requested)
	_title_hub.codex_requested.connect(func():
		if _codex_modal != null:
			_codex_modal.open_codex("relics")
	)
	add_child(_title_hub)
	_gameplay_chrome_nodes = [_top_margin_box, _side_panel, _bottom_margin, _synergy_rail, _wave_track_panel, _dps_panel, _team_mana_panel, _boss_banner, _combo_badge, _exam_banner, _proc_feed_box, _counter_callout]

	EventBus.gold_changed.connect(func(_g): _refresh_labels())
	EventBus.hp_changed.connect(func(_h, _m): _refresh_labels())
	EventBus.wave_changed.connect(func(_w): _refresh_labels())
	EventBus.roster_changed.connect(_refresh_labels)
	EventBus.claw_drop_started.connect(func():
		_claw_busy = true
		_claw_descending = true
		_refresh_labels()
		sync_tutorial_locks()
	)
	EventBus.claw_clamp_started.connect(func():
		_claw_descending = false
		_refresh_labels()
		sync_tutorial_locks()
	)
	EventBus.claw_turn_finished.connect(func(_c):
		_claw_busy = false
		_claw_descending = false
		_refresh_labels()
		sync_tutorial_locks()
	)
	EventBus.claw_turn_timer_updated.connect(_on_turn_timer_updated)
	EventBus.claw_tilt_state_changed.connect(_on_tilt_state_changed)
	EventBus.claw_view_mode_changed.connect(_on_view_mode_changed)
	EventBus.claw_voltage_updated.connect(_on_claw_voltage_updated)
	EventBus.pusher_drops_changed.connect(func(_l, _m): _refresh_labels())
	EventBus.pusher_orb_scored.connect(_on_pusher_orb_scored)
	EventBus.pusher_fragment_scored.connect(func(): _on_pusher_item_fly("fragment"))
	EventBus.pusher_claw_part_scored.connect(func(): _on_pusher_item_fly("claw_part"))
	EventBus.pusher_mini_figure_scored.connect(func(): _on_pusher_item_fly("mini_figure"))
	EventBus.pusher_relic_scored.connect(func(_rid: String, is_choice: bool): _on_pusher_item_fly("relic_choice" if is_choice else "relic_random"))
	EventBus.pusher_items_changed.connect(_refresh_labels)
	EventBus.claw_part_pick_requested.connect(func(): _enqueue_or_open_modal({"kind": "claw_part"}))
	EventBus.pending_orbs_changed.connect(_refresh_labels)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.toast_requested.connect(_show_toast)
	EventBus.unit_acquired.connect(_on_unit_acquired_banner)
	EventBus.unit_inspected.connect(_on_unit_inspected)
	EventBus.unit_evolution_ready.connect(_on_unit_evolution_ready)
	_evolution_modal.branch_chosen.connect(func(_uid: int, _bid: String): _flush_pending_evolutions())
	EventBus.relic_pick_requested.connect(func(choices: Array):
		if not TutorialManager.is_run_active():
			_enqueue_or_open_modal({"kind": "relic", "choices": choices.duplicate()})
	)
	EventBus.imprint_craft_requested.connect(func(choices: Array, cost: int):
		if not TutorialManager.is_run_active():
			_enqueue_or_open_modal({"kind": "imprint_craft", "choices": choices.duplicate(), "cost": cost})
	)
	EventBus.campfire_requested.connect(func(src: String):
		if not TutorialManager.is_run_active():
			_enqueue_or_open_modal({"kind": "campfire", "source": src})
	)
	EventBus.relic_acquired.connect(func(_id: String): _refresh_labels())
	EventBus.deploy_slots_changed.connect(func(_m: int): _refresh_labels())
	EventBus.run_node_selected.connect(func(_nt: String): _refresh_labels())
	EventBus.battle_dps_updated.connect(_on_battle_dps_updated)
	EventBus.battle_mana_updated.connect(_on_battle_mana_updated)
	EventBus.skill_cast.connect(_on_skill_cast_hud)
	EventBus.pusher_fever_changed.connect(func(_a, _g): _refresh_labels())
	EventBus.run_over.connect(_on_run_over_summary)
	EventBus.battle_orbs_state_changed.connect(_on_battle_orbs_state_changed)
	EventBus.battle_smash_state_changed.connect(_on_battle_smash_state_changed)
	EventBus.battle_boss_hud_updated.connect(_on_battle_boss_hud_updated)
	EventBus.battle_combo_changed.connect(_on_battle_combo_changed)
	EventBus.engine_proc_triggered.connect(_on_engine_proc_triggered)
	EventBus.settings_changed.connect(_refresh_settings_labels)
	_refresh_labels()
	_on_phase_changed("CLAW", "")
	if DisplayServer.get_name() != "headless" and OS.get_environment("CLAW_QA_PHASE") == "" and not TutorialManager.wants_tutorial_run():
		open_title_hub()


func _build_top_bar() -> void:
	HudChromeBuilder.build_top_bar(self)


func _build_side_panel() -> void:
	HudChromeBuilder.build_side_panel(self)

func _refresh_syn_and_relic_popup() -> void:
	if _lbl_syn_help == null:
		return
	var lines: PackedStringArray = [
		"◆ 6대 엔진 시너지 (2★ 전직으로 4시너지 도달)",
		"• 철벽(2/4): HP·방어 + 반사 가시 + 실드 파열 경직",
		"• 화염(2/4): 5중첩 화상 기폭(최대HP 광역폭발)",
		"• 빙결(2/4): 감속 + 15%/24% 이하 즉시 파쇄 처형",
		"• 번개(2/4): 공속 + 스킬 시 인접 마나·피버 전도",
		"• 태엽(1/2): 전투 시작 아군 전체 공속·보호막 강화",
		"• 잭팟(1/2): 치명타·피해↑ + 치명타/처치 골드·피버",
		"",
		"★ 보유 유물 (%d개)" % RunState.relics.size(),
	]
	if RunState.relics.is_empty():
		lines.append("• 아직 없음 (푸셔의 보라 캡슐·황금 유물함을 밀어 획득!)")
	else:
		for rid_v in RunState.relics:
			var rid := String(rid_v)
			var rdef: Dictionary = GameCatalog.RELICS.get(rid, {})
			lines.append("• %s: %s" % [String(rdef.get("name", rid)), String(rdef.get("desc", ""))])
	_lbl_syn_help.text = "\n".join(lines)


func _build_bottom_bar() -> void:
	HudChromeBuilder.build_bottom_bar(self)

func _on_claw_voltage_updated(is_low: bool, _weak_idx: int, ratio: float) -> void:
	_claw_voltage_low = is_low
	_claw_voltage_ratio = ratio
	_refresh_labels()
	if is_low and _current_phase == "CLAW" and not TutorialManager.is_run_active():
		TutorialManager.notify_low_voltage()


func _on_view_mode_changed(mode: int) -> void:
	_cam_mode = mode
	var labels := ["시점: 정면", "시점: 측면", "시점: 360°"]
	if _btn_side != null:
		_btn_side.text = labels[posmod(mode, 3)]
	if mode == 2:
		EventBus.toast_requested.emit("360° 모드: 빈 바닥/우클릭 드래그·Q/E로 회전, 유닛은 그대로 드래그 배치!", Color("#fde047"))
	elif _toast_panel != null and _toast_panel.visible and _lbl_toast != null and _lbl_toast.text.begins_with("360°"):
		_toast_panel.visible = false
		_toast_timer = 0.0


func _on_pusher_orb_scored(orb_type: String) -> void:
	_refresh_labels()
	_on_pusher_item_fly(orb_type)


func _on_pusher_item_fly(kind: String) -> void:
	_refresh_labels()
	if _side_panel == null:
		return
	var label_text := ""
	var col := Color.WHITE
	if PusherItemsBalance.ORB_TYPES.has(kind):
		var def: Dictionary = PusherItemsBalance.ORB_TYPES[kind]
		label_text = "+1 %s" % String(def.get("name", kind))
		col = def.get("color", Color.WHITE)
	elif kind == "fragment":
		var fd: Dictionary = PusherItemsBalance.PUSHER_ITEMS["summon_fragment"]
		label_text = "+1 %s" % String(fd.get("name", "조각"))
		col = fd.get("color", Color.WHITE)
	elif kind == "claw_part":
		var cd: Dictionary = PusherItemsBalance.PUSHER_ITEMS["claw_part"]
		label_text = "+1 %s" % String(cd.get("name", "부품"))
		col = cd.get("color", Color.WHITE)
	elif kind == "mini_figure":
		var md: Dictionary = PusherItemsBalance.PUSHER_ITEMS["mini_figure"]
		label_text = "+1 %s" % String(md.get("name", "피규어"))
		col = md.get("color", Color.WHITE)
	elif kind == "relic_random":
		label_text = "★ 랜덤 유물!"
		col = Color("#e879f9")
	elif kind == "relic_choice":
		label_text = "★ 황금 유물함!"
		col = Color("#fde047")
	else:
		return
	var floater := Label.new()
	floater.text = label_text
	floater.add_theme_font_size_override("font_size", 18)
	floater.add_theme_color_override("font_color", col)
	floater.position = get_viewport().get_visible_rect().size * Vector2(0.42, 0.36)
	add_child(floater)
	var tw := create_tween()
	tw.tween_property(floater, "global_position", _side_panel.global_position + Vector2(20, 40), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(floater, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(floater.queue_free)


func _on_turn_timer_updated(time_left: float, _max_time: float) -> void:
	if _lbl_timer == null:
		return
	if TutorialManager.hide_claw_timer():
		_timer_pill.visible = false
		return
	if _timer_pill != null:
		_timer_pill.visible = (_current_phase == "CLAW")
	_lbl_timer.text = "제한 %.1f초" % maxf(0.0, time_left)
	_lbl_timer.add_theme_color_override("font_color", Color("#dc2626") if time_left <= 5.0 else Color("#8a4b08"))


func _on_tilt_state_changed(strikes: int, locked_time: float) -> void:
	if _btn_shake == null:
		return
	if locked_time > 0.0:
		_btn_shake.text = "TILT %.1f초" % locked_time
		_btn_shake.disabled = true
		_btn_shake.add_theme_color_override("font_color", Color("#ef4444"))
	elif strikes >= 1:
		_btn_shake.text = "경고 1/2 (R)"
		_btn_shake.disabled = false
		_btn_shake.add_theme_color_override("font_color", Color("#b45309"))
	else:
		_btn_shake.text = "흔들기 (R)"
		_btn_shake.disabled = false
		_btn_shake.add_theme_color_override("font_color", Color("#3b2412"))


func _add_dir_btn(txt: String, key: String) -> void:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(44, 42)
	UiThemeKit.style_button_dpad(b, 16)
	b.button_down.connect(func(): _set_dir(key, true))
	b.button_up.connect(func(): _set_dir(key, false))
	_dpad_box.add_child(b)


func _set_dir(key: String, down: bool) -> void:
	_held_dirs[key] = down
	var vx := (1.0 if _held_dirs["R"] else 0.0) - (1.0 if _held_dirs["L"] else 0.0)
	var vy := (1.0 if _held_dirs["D"] else 0.0) - (1.0 if _held_dirs["U"] else 0.0)
	virtual_move_changed.emit(Vector2(vx, vy))


func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_top = 60
	_toast_panel.offset_left = -260
	_toast_panel.offset_right = 260
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	UiThemeKit.style_toast_panel(_toast_panel)
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_panel)

	_lbl_toast = Label.new()
	_lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_toast.add_theme_font_size_override("font_size", 16)
	_lbl_toast.add_theme_color_override("font_outline_color", Color("#0d111a"))
	_lbl_toast.add_theme_constant_override("outline_size", 4)
	_lbl_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_lbl_toast)


func _pill_panel(lbl: Label) -> PanelContainer:
	if lbl == null:
		return null
	var p := lbl.get_parent()
	while p != null:
		if p is PanelContainer:
			return p as PanelContainer
		p = p.get_parent()
	return null


func _make_pill(parent: Control, txt: String, col: Color, icon_file: String = "") -> Label:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiThemeKit.apply_status_pill(pc, 7.0, 4.0)
	parent.add_child(pc)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 3)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(hb)

	if icon_file != "":
		hb.add_child(UiThemeKit.make_icon(icon_file, 18))

	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color("#140b06"))
	l.add_theme_constant_override("outline_size", 2)
	hb.add_child(l)
	return l


func _apply_dev_phase_shortcuts() -> void:
	var show_dev := ProfileManager.dev_phase_shortcuts_enabled()
	if _phase_grid != null:
		_phase_grid.visible = show_dev
	for k in _phase_btns:
		var b: Button = _phase_btns[k]
		b.visible = show_dev
		b.disabled = not show_dev


func check_deferred_claw_part_modal() -> void:
	if not GameCatalog.feature_enabled("mod_shop"):
		return
	if RunState.claw_parts_pending > 0 and RunState.any_mod_below_max():
		_enqueue_or_open_modal({"kind": "claw_part"})


func _on_phase_changed(new_phase: String, _prev: String) -> void:
	check_deferred_claw_part_modal()
	_current_phase = new_phase
	_claw_busy = false
	_claw_descending = false
	_dpad_box.visible = (new_phase == "CLAW") and (DisplayServer.is_touchscreen_available() or DisplayServer.get_name() == "headless")
	var gp := _pill_panel(_lbl_grabs)
	if gp != null:
		gp.visible = (new_phase == "CLAW")
	if _timer_pill != null:
		_timer_pill.visible = (new_phase == "CLAW") and not TutorialManager.hide_claw_timer()
	if _btn_shake != null:
		_btn_shake.visible = (new_phase == "CLAW")
	_btn_side.visible = true
	_btn_speed.visible = (new_phase in ["BATTLE", "PUSHER"])
	if _btn_next_wave != null:
		_btn_next_wave.visible = (new_phase == "PUSHER")
	if _syn_help_popup != null:
		_syn_help_popup.visible = false
	if _settings_popup != null:
		_settings_popup.visible = false
	if new_phase != "BATTLE":
		_battle_orbs_ready = 0
		_battle_orbs_auto_left = 0.0
		_smash_charge = 0.0
		_smash_ready = false
		_smash_counter_window = false
		if _boss_banner != null:
			_boss_banner.visible = false
		if _combo_badge != null:
			_combo_badge.visible = false
		if _counter_callout != null:
			_counter_callout.visible = false
		_counter_callout_shown = false
		_clear_proc_feed()
	_refresh_exam_banner()
	if _unit_inspect_card != null and new_phase != "PREP":
		_unit_inspect_card.visible = false
	if new_phase == "BATTLE" and _summary_panel != null:
		_summary_panel.visible = false
		_summary_timer = 0.0
	if _dps_panel != null:
		_dps_panel.visible = (new_phase == "BATTLE") and not TutorialManager.is_run_active()
		if new_phase != "BATTLE" and _lbl_dps != null:
			_lbl_dps.text = "실시간 DPS\n전투 대기 중..."
	if _team_mana_panel != null:
		if new_phase != "BATTLE" or not GameCatalog.feature_enabled("skills"):
			_team_mana_panel.visible = false
			_clear_team_mana_slots()
	if _btn_action != null:
		_btn_action.visible = (new_phase != "BATTLE") or GameCatalog.is_smash_ui_enabled(RunState.wave, TutorialManager.is_run_active())
	match new_phase:
		"CLAW":
			_btn_action.text = "DROP!"
			_btn_action.icon = UiThemeKit.load_v2_tex("icon_claw_drop.png")
			_btn_action.disabled = false
		"PUSHER":
			var pcost := int(PusherItemsBalance.PUSHER_ITEMS["coin"].get("manual_drop_cost", 3))
			_btn_action.text = "코인 투하 (%dG)\n남은 %d/%d" % [pcost, RunState.pusher_manual_drops_left, RunState.pusher_manual_drops_max]
			_btn_action.icon = null
			_btn_action.disabled = (RunState.pusher_manual_drops_left <= 0 or RunState.gold < pcost)
		"PREP":
			_btn_action.text = "전투 시작!"
			_btn_action.icon = null
			_btn_action.disabled = false
		"BATTLE":
			_btn_action.text = "전투 중..."
			_btn_action.icon = null
			_btn_action.disabled = true
	_last_layout_key = ""
	_update_responsive_controls()
	if new_phase == "PREP":
		_flush_pending_evolutions()
	elif new_phase == "CLAW" and _prev == "PUSHER" and DisplayServer.get_name() != "headless" and not TutorialManager.is_run_active():
		if RunState.campfire_pending:
			_enqueue_or_open_modal({"kind": "campfire", "source": "guaranteed_wave"})
		if RunState.wave >= 2 and not RunState.node_locked_this_wave and GameCatalog.feature_enabled("run_map"):
			_enqueue_or_open_modal({"kind": "run_map"})
	_refresh_labels()
	sync_tutorial_locks()


func _has_active_reward_modal() -> bool:
	return (
		(_relic_modal != null and _relic_modal.visible)
		or (_imprint_modal != null and _imprint_modal.visible)
		or (_campfire_modal != null and _campfire_modal.visible)
		or (_codex_modal != null and _codex_modal.visible)
		or (_claw_part_modal != null and _claw_part_modal.visible)
		or (_evolution_modal != null and _evolution_modal.visible)
		or (_map_modal != null and _map_modal.visible)
	)


func _sync_blocking_modal_state() -> void:
	var open_now := _has_active_reward_modal()
	RunState.blocking_modal_open = open_now
	EventBus.blocking_modal_state_changed.emit(open_now)


func _on_reward_modal_visibility_changed(modal: Control) -> void:
	_sync_blocking_modal_state()
	if modal != null and not modal.visible:
		call_deferred("_flush_modal_queue")


func _open_modal_entry(entry: Dictionary) -> bool:
	var kind := String(entry.get("kind", ""))
	match kind:
		"relic":
			var choices: Array = entry.get("choices", [])
			if choices.is_empty():
				return false
			if _unit_inspect_card != null:
				_unit_inspect_card.visible = false
			_relic_modal.open_choices(choices)
			return _relic_modal.visible
		"imprint_craft":
			if _imprint_modal == null:
				return false
			var ic_choices: Array = entry.get("choices", [])
			if ic_choices.is_empty() or RunState.roster.is_empty():
				return false
			if _unit_inspect_card != null:
				_unit_inspect_card.visible = false
			_imprint_modal.open_imprint_craft(ic_choices, int(entry.get("cost", GameCatalog.FORGE_IMPRINT_COST)))
			return _imprint_modal.visible
		"campfire":
			if _campfire_modal == null:
				return false
			if _unit_inspect_card != null:
				_unit_inspect_card.visible = false
			_campfire_modal.open_campfire(String(entry.get("source", "manual")))
			return _campfire_modal.visible
		"claw_part":
			if RunState.claw_parts_pending <= 0:
				return false
			_claw_part_modal.open_modal()
			return _claw_part_modal.visible
		"evolution":
			var uid := int(entry.get("uid", -1))
			var unit_id := String(entry.get("unit_id", ""))
			var still_valid := false
			for u in RunState.roster:
				if int(u.get("uid", -1)) == uid and String(u.get("branch", "")) == "":
					still_valid = true
					break
			if not still_valid:
				return false
			if _unit_inspect_card != null:
				_unit_inspect_card.visible = false
			_evolution_modal.open_for_unit(uid, unit_id)
			return _evolution_modal.visible
		"run_map":
			if _map_modal == null or RunState.node_locked_this_wave:
				return false
			if _unit_inspect_card != null:
				_unit_inspect_card.visible = false
			_map_modal.open_modal()
			return _map_modal.visible
	return false


func _enqueue_or_open_modal(entry: Dictionary) -> void:
	var mk := String(entry.get("kind", ""))
	if mk == "evolution" and not GameCatalog.feature_enabled("evolution_branch"):
		return
	if mk == "relic" and not GameCatalog.feature_enabled("relics"):
		return
	if mk == "claw_part" and not GameCatalog.feature_enabled("mod_shop"):
		return
	if mk == "run_map" and not GameCatalog.feature_enabled("run_map"):
		return
	var kind := String(entry.get("kind", ""))
	if kind == "claw_part":
		if _claw_part_modal != null and _claw_part_modal.visible:
			return
		for q in _modal_queue:
			if String(q.get("kind", "")) == "claw_part":
				return
	elif kind == "imprint_craft":
		if _imprint_modal != null and _imprint_modal.visible:
			return
		for q in _modal_queue:
			if String(q.get("kind", "")) == "imprint_craft":
				return
	elif kind == "campfire":
		if _campfire_modal != null and _campfire_modal.visible:
			return
		for q in _modal_queue:
			if String(q.get("kind", "")) == "campfire":
				return
	elif kind == "run_map":
		if _map_modal != null and _map_modal.visible:
			return
		for q in _modal_queue:
			if String(q.get("kind", "")) == "run_map":
				return
	elif kind == "evolution":
		var uid := int(entry.get("uid", -1))
		for q in _modal_queue:
			if String(q.get("kind", "")) == "evolution" and int(q.get("uid", -1)) == uid:
				return
	if _has_active_reward_modal():
		_modal_queue.append(entry)
		return
	_open_modal_entry(entry)
	_sync_blocking_modal_state()


func _flush_modal_queue() -> void:
	_sync_blocking_modal_state()
	if _has_active_reward_modal():
		return
	while not _modal_queue.is_empty():
		var next_entry: Dictionary = _modal_queue.pop_front()
		if _open_modal_entry(next_entry):
			_sync_blocking_modal_state()
			return


func _on_unit_evolution_ready(uid: int, unit_id: String) -> void:
	if _current_phase == "CLAW":
		for entry in _pending_evolutions:
			if int(entry.get("uid", -1)) == uid:
				return
		_pending_evolutions.append({"uid": uid, "unit_id": unit_id})
		var udef: Dictionary = GameCatalog.UNITS.get(unit_id, {})
		EventBus.toast_requested.emit("★2 %s 진화 대기! 배치 단계에서 전직을 선택하세요" % String(udef.get("name", unit_id)), Color("#fde047"))
		return
	_enqueue_or_open_modal({"kind": "evolution", "uid": uid, "unit_id": unit_id})


func _flush_pending_evolutions() -> void:
	if _pending_evolutions.is_empty() or _evolution_modal == null or _has_active_reward_modal():
		return
	while not _pending_evolutions.is_empty():
		var next_ev: Dictionary = _pending_evolutions.pop_front()
		var uid := int(next_ev.get("uid", -1))
		var unit_id := String(next_ev.get("unit_id", ""))
		var still_valid := false
		for u in RunState.roster:
			if int(u.get("uid", -1)) == uid and String(u.get("branch", "")) == "":
				still_valid = true
				break
		if still_valid:
			_enqueue_or_open_modal({"kind": "evolution", "uid": uid, "unit_id": unit_id})
			return


func sync_tutorial_locks() -> void:
	var tut := TutorialManager.is_run_active()
	var dpad_ok := (not tut) or TutorialManager.allows_hud_action("dpad")
	if _dpad_box != null:
		_dpad_box.modulate.a = 1.0 if dpad_ok else 0.38
		for c in _dpad_box.get_children():
			if c is Button:
				(c as Button).disabled = not dpad_ok
	var phase_ok := ((not tut) or TutorialManager.allows_hud_action("phase")) and not (_current_phase == "CLAW" and _claw_busy)
	for b in _phase_btns.values():
		var pb := b as Button
		if pb.visible:
			pb.disabled = not phase_ok
			pb.modulate.a = 1.0 if phase_ok else 0.42
	if _btn_shake != null:
		var shake_ok := (not tut) or TutorialManager.allows_hud_action("shake")
		if not _btn_shake.text.begins_with("TILT"):
			_btn_shake.disabled = not shake_ok
		_btn_shake.modulate.a = 1.0 if shake_ok else 0.42
	if _btn_side != null:
		var side_ok := (not tut) or TutorialManager.allows_hud_action("side")
		_btn_side.disabled = not side_ok
		_btn_side.modulate.a = 1.0 if side_ok else 0.42
	if _btn_mod_shop != null:
		_btn_mod_shop.visible = GameCatalog.feature_enabled("mod_shop")
		var shop_ok := GameCatalog.feature_enabled("mod_shop") and ((not tut) or TutorialManager.allows_hud_action("mod_shop"))
		_btn_mod_shop.disabled = not shop_ok
		_btn_mod_shop.modulate.a = 1.0 if shop_ok else 0.42
	if _btn_next_wave != null:
		var nw_ok := (not tut) or TutorialManager.allows_hud_action("next_wave")
		_btn_next_wave.disabled = not nw_ok
		_btn_next_wave.modulate.a = 1.0 if nw_ok else 0.42
	if _btn_action != null:
		if _current_phase == "BATTLE":
			var can_orb := _battle_orbs_ready > 0
			_btn_action.disabled = not can_orb
			_btn_action.modulate.a = 1.0 if can_orb else 0.72
		elif _current_phase == "CLAW" and _claw_busy:
			var can_brake := _claw_descending and not TutorialManager.force_claw_success()
			_btn_action.disabled = not can_brake
			_btn_action.modulate.a = 1.0 if can_brake else 0.78
		elif _current_phase == "CLAW" and TutorialManager.force_claw_success():
			_btn_action.disabled = true
			_btn_action.modulate.a = 0.78
		elif _current_phase == "PUSHER":
			var pcost2 := int(PusherItemsBalance.PUSHER_ITEMS["coin"].get("manual_drop_cost", 3))
			var act_ok_p := ((not tut) or TutorialManager.allows_hud_action("action")) and RunState.pusher_manual_drops_left > 0 and RunState.gold >= pcost2
			_btn_action.disabled = not act_ok_p
			_btn_action.modulate.a = 1.0 if act_ok_p else 0.50
		else:
			var act_ok := (not tut) or TutorialManager.allows_hud_action("action")
			_btn_action.disabled = not act_ok
			_btn_action.modulate.a = 1.0 if act_ok else 0.45


func _on_action_pressed() -> void:
	match _current_phase:
		"CLAW":
			if not TutorialManager.allows_hud_action("action"):
				return
			if _claw_busy:
				if _claw_descending and not TutorialManager.force_claw_success():
					drop_pressed.emit()
				return
			if RunState.grabs_left <= 0:
				if TutorialManager.allows_hud_action("phase"):
					EventBus.phase_requested.emit("PREP")
			else:
				drop_pressed.emit()
		"PUSHER":
			if TutorialManager.allows_hud_action("action"):
				coin_drop_pressed.emit()
		"PREP":
			if TutorialManager.allows_hud_action("action"):
				TutorialManager.on_battle_started()
				EventBus.phase_requested.emit("BATTLE")
		"BATTLE":
			if _battle_orbs_ready > 0 or _smash_ready:
				EventBus.battle_orbs_trigger_requested.emit()


func _refresh_labels() -> void:
	if _lbl_gold == null:
		return
	_lbl_gold.text = "%dG" % RunState.gold
	_lbl_hp.text = "부스 HP %d/%d" % [RunState.booth_hp, RunState.max_booth_hp]
	if _last_shown_gold >= 0 and RunState.gold != _last_shown_gold:
		_pulse_hud_pill(_pill_panel(_lbl_gold), 1.11 if RunState.gold > _last_shown_gold else 0.94)
	_last_shown_gold = RunState.gold
	if _last_shown_hp >= 0 and RunState.booth_hp < _last_shown_hp:
		_pulse_hud_pill(_pill_panel(_lbl_hp), 1.14)
	_last_shown_hp = RunState.booth_hp
	var w_tag := (" · 일일" if RunState.is_daily_run else "") + ((" · A%d" % RunState.ascension_level) if RunState.ascension_level > 0 else "")
	var int_g := RunState.get_gold_interest()
	var g_extras: PackedStringArray = []
	if not TutorialManager.is_run_active():
		if int_g > 0:
			g_extras.append("+%d이자" % int_g)
		if RunState.win_streak >= 2:
			g_extras.append("%d연승" % RunState.win_streak)
	_lbl_gold.text = ("%dG (%s)" % [RunState.gold, " · ".join(g_extras)]) if not g_extras.is_empty() else ("%dG" % RunState.gold)
	_lbl_wave.text = "WAVE %d/%d · %d막%s" % [RunState.wave, RunState.max_waves, RunState.get_current_act(), w_tag]
	_refresh_wave_track()
	_refresh_judgement_banner()
	_lbl_grabs.text = "뽑기 %d회" % RunState.grabs_left
	if _current_phase == "CLAW" and _btn_action != null:
		if _claw_busy:
			_btn_action.text = "STOP!\n(클램프)" if (_claw_descending and not TutorialManager.force_claw_success()) else "집는 중..."
		else:
			_btn_action.text = "배치/전투 ▶" if RunState.grabs_left <= 0 else "DROP!"
	elif _current_phase == "PUSHER" and _btn_action != null:
		var pcost := int(PusherItemsBalance.PUSHER_ITEMS["coin"].get("manual_drop_cost", 3))
		_btn_action.text = "코인 투하 (%dG)\n남은 %d/%d" % [pcost, RunState.pusher_manual_drops_left, RunState.pusher_manual_drops_max]
		var can_drop := RunState.pusher_manual_drops_left > 0 and RunState.gold >= pcost and ((not TutorialManager.is_run_active()) or TutorialManager.allows_hud_action("action"))
		_btn_action.disabled = not can_drop
		_btn_action.modulate.a = 1.0 if can_drop else 0.50
	elif _current_phase == "BATTLE" and _btn_action != null:
		if not GameCatalog.is_smash_ui_enabled(RunState.wave, TutorialManager.is_run_active()):
			_btn_action.visible = false
		elif _battle_orbs_ready > 0:
			_btn_action.text = "★ 보석 해방! +40%%·차단 (%d개)\n(%d초 후 자동)" % [_battle_orbs_ready, maxi(1, int(ceilf(_battle_orbs_auto_left)))]
			_btn_action.disabled = false
			_btn_action.modulate = Color(1.0, 1.0, 1.0, 1.0)
		elif _smash_ready:
			if _smash_counter_window:
				_btn_action.text = "★ 카운터 강타!\nSMASH! (SPACE)"
				_btn_action.modulate = Color(1.0, 0.92, 0.45, 1.0)
			else:
				_btn_action.text = "★ SMASH! 강타\n(SPACE)"
				_btn_action.modulate = Color(1.0, 1.0, 1.0, 1.0)
			_btn_action.disabled = false
		else:
			_btn_action.text = "SMASH 충전 %d%%" % int(roundf(_smash_charge * 100.0))
			_btn_action.disabled = true
			_btn_action.modulate = Color(1.0, 1.0, 1.0, 0.76)

	var syn := RunState.compute_active_synergies()
	var orbs := RunState.pending_orbs
	var jb := RunState.pending_junk_buffs
	var junk_line := ("\n소품: HP+%d 보호+%d 공속+%d%%" % [jb["hp"], jb["shield"], jb["aps"]]) if (int(jb["hp"]) + int(jb["shield"]) + int(jb["aps"]) > 0) else ""
	var orb_parts: PackedStringArray = []
	if int(orbs["fire"]) > 0: orb_parts.append("화%d" % int(orbs["fire"]))
	if int(orbs["frost"]) > 0: orb_parts.append("빙%d" % int(orbs["frost"]))
	if int(orbs["volt"]) > 0: orb_parts.append("번%d" % int(orbs["volt"]))
	if int(orbs["heal"]) > 0: orb_parts.append("치%d" % int(orbs["heal"]))
	var orb_line := ("\n보석: " + " ".join(orb_parts)) if orb_parts.size() > 0 else ""

	if _fever_bar != null:
		_fever_bar.visible = GameCatalog.is_smash_ui_enabled(RunState.wave, TutorialManager.is_run_active()) and (_current_phase in ["PUSHER", "BATTLE"])
		_fever_bar.value = clampf(RunState.fever_gauge * 100.0, 0.0, 100.0)
	var show_s2 := (not TutorialManager.is_run_active()) and (_current_phase in ["CLAW", "PREP"])
	if _slice2_row != null:
		_slice2_row.visible = show_s2
		if show_s2:
			var rr_cost := RunState.get_claw_reroll_cost()
			_btn_reroll.visible = (_current_phase == "CLAW")
			_btn_reroll.text = ("★ 무료 리롤 (%d)" % RunState.free_claw_rerolls) if rr_cost == 0 else ("리롤 %dG" % rr_cost)
			_btn_reroll.disabled = _claw_busy or (rr_cost > 0 and RunState.gold < rr_cost)
			if _btn_extra_grab != null:
				var eg_cost := RunState.get_claw_extra_grab_cost()
				_btn_extra_grab.visible = (_current_phase == "CLAW")
				_btn_extra_grab.text = "+1뽑 %dG" % eg_cost
				_btn_extra_grab.disabled = _claw_busy or RunState.gold < eg_cost
			var sl_cost := RunState.get_next_deploy_slot_cost()
			_btn_slot_up.visible = (_current_phase == "PREP")
			_btn_slot_up.text = ("슬롯+1 (%dG)" % sl_cost) if sl_cost >= 0 else "슬롯 MAX"
			_btn_slot_up.disabled = sl_cost < 0 or RunState.gold < sl_cost
			_btn_run_map.visible = GameCatalog.feature_enabled("run_map") and (RunState.wave >= 2 or not GameCatalog.CORE_ONLY_MODE)
			var nd_name := String(GameCatalog.RUN_NODE_TYPES.get(RunState.current_node_type, {}).get("name", "표준"))
			_btn_run_map.text = ("%d막·%s ✓" % [RunState.get_current_act(), nd_name.substr(0, 3)]) if RunState.node_locked_this_wave else "★ 경로 선택"
	var can_forge := GameCatalog.feature_enabled("forge_anvil") and (not TutorialManager.is_run_active()) and (_current_phase == "PREP") and (RunState.wave >= 2 or RunState.gold >= 25 or not GameCatalog.CORE_ONLY_MODE)
	if not can_forge:
		_forge_expanded = false
	if _btn_forge_toggle != null:
		_btn_forge_toggle.visible = can_forge
		_btn_forge_toggle.text = "공방 제작 ▴" if _forge_expanded else "공방 제작 ▾"
	if _forge_row != null:
		var imp_cost := RunState.get_imprint_craft_cost()
		if can_forge and imp_cost == 0 and _free_imp_auto_expanded_wave != RunState.wave:
			_free_imp_auto_expanded_wave = RunState.wave
			_forge_expanded = true
			if _btn_forge_toggle != null:
				_btn_forge_toggle.text = "공방 제작 ▴"
		var show_forge := can_forge and _forge_expanded
		_forge_row.visible = show_forge
		if show_forge:
			if imp_cost == 0:
				_btn_forge_imp.text = "★ 무료 각인! (%d)" % RunState.free_imprint_crafts
				UiThemeKit.style_button_brass(_btn_forge_imp, 12, 6.0, 5.0)
			else:
				_btn_forge_imp.text = "각인 공방 %dG" % imp_cost
				UiThemeKit.style_button_dark(_btn_forge_imp, 12, 6.0, 5.0)
			_btn_forge_imp.disabled = (not RunState.can_afford(imp_cost)) or RunState.roster.is_empty()
			_btn_anvil_relic.text = "유물 단조 %dG" % RunState.ANVIL_RELIC_COST
			_btn_anvil_relic.disabled = RunState.gold < RunState.ANVIL_RELIC_COST
			var min_promo_cost := mini(GameCatalog.FORGE_AMP_COST, GameCatalog.FORGE_EMBLEM_COST)
			_btn_forge_promote.disabled = RunState.roster.is_empty() or (RunState.gold < min_promo_cost and (RunState.anvil_crown_used or RunState.gold < RunState.ANVIL_CROWN_COST))
	_refresh_exam_banner()
	if _syn_help_btn != null:
		_syn_help_btn.visible = GameCatalog.feature_enabled("synergies") and (_current_phase in ["PREP", "BATTLE"]) and not TutorialManager.is_run_active()
		_syn_help_btn.text = "시너지·유물 (%d) ?" % RunState.relics.size()
		if _syn_help_popup != null and _syn_help_popup.visible:
			_refresh_syn_and_relic_popup()
	if _synergy_rail != null:
		if not GameCatalog.feature_enabled("synergies") or _is_result_modal_open():
			_synergy_rail.visible = false
		else:
			_synergy_rail.refresh(syn, RunState.relics, _current_phase, _last_portrait)

	if GameCatalog.CORE_ONLY_MODE:
		match _current_phase:
			"CLAW":
				_lbl_synergy.text = "뽑기 %d회 · 배치 %d/%d" % [RunState.grabs_left, RunState.get_deployed_units().size(), RunState.max_deploy_slots]
			"PUSHER":
				_lbl_synergy.text = "코인 %d/%d" % [RunState.pusher_manual_drops_left, RunState.pusher_manual_drops_max]
			_:
				var base_txt := "배치 %d/%d · 대기석 %d/%d" % [RunState.get_deployed_units().size(), RunState.max_deploy_slots, RunState.get_bench_units().size(), RunState.MAX_BENCH_SLOTS]
				if _current_phase == "PREP" and not TutorialManager.is_run_active():
					var ctip := BattleTacticalOverlay.get_prep_counter_tip(RunState.wave, RunState.current_act)
					if ctip != "":
						base_txt += "\n" + ctip
				_lbl_synergy.text = base_txt
		return

	match _current_phase:
		"CLAW":
			var v_txt := "전압: [주의] 저전압" if (_last_portrait and _claw_voltage_low) else ("전압: 정상" if _last_portrait else ("전압: [주의] 저전압 (가벼운 캡슐)" if _claw_voltage_low else "전압: 정상 (100%)"))
			if _last_portrait:
				_lbl_synergy.text = (
					"뽑기 %d · 배치 %d/%d · %s\n" % [RunState.grabs_left, RunState.get_deployed_units().size(), RunState.max_deploy_slots, v_txt]
					+ "조각 %d/3 · 황금석 %d · 부품 %d" % [RunState.summon_fragments, RunState.golden_stone_charges, RunState.claw_parts_pending]
					+ junk_line
				)
			else:
				_lbl_synergy.text = (
					"뽑기 %d회 · 배치 %d/%d\n" % [RunState.grabs_left, RunState.get_deployed_units().size(), RunState.max_deploy_slots]
					+ v_txt + "\n"
					+ "조각 %d/3 · 황금석 %d · 부품 %d" % [RunState.summon_fragments, RunState.golden_stone_charges, RunState.claw_parts_pending]
					+ junk_line
				)
		"PUSHER":
			if _last_portrait:
				_lbl_synergy.text = (
					"코인 %d/%d · 피버 %d%% · 유물 %d\n" % [RunState.pusher_manual_drops_left, RunState.pusher_manual_drops_max, int(roundf(RunState.fever_gauge * 100.0)), RunState.relics.size()]
					+ "조각 %d/3 · 부품 %d · 프리즘 %d/%d" % [RunState.summon_fragments, RunState.claw_parts_pending, RunState.prism_pity, RunState.get_prism_pity_max()]
					+ orb_line
				)
			else:
				_lbl_synergy.text = (
					"수동 코인 %d/%d · 피버 %d%%\n" % [RunState.pusher_manual_drops_left, RunState.pusher_manual_drops_max, int(roundf(RunState.fever_gauge * 100.0))]
					+ "조각 %d/3 · 부품 %d · 프리즘 %d/%d\n" % [RunState.summon_fragments, RunState.claw_parts_pending, RunState.prism_pity, RunState.get_prism_pity_max()]
					+ "유물 %d개" % RunState.relics.size()
					+ orb_line
				)
		_:
			var s_iron := ("★철벽%d" if int(syn.get("iron", 0)) >= 2 else "철벽%d") % int(syn.get("iron", 0))
			var s_fire := ("★화염%d" if int(syn.get("fire", 0)) >= 2 else "화염%d") % int(syn.get("fire", 0))
			var s_frost := ("★빙결%d" if int(syn.get("frost", 0)) >= 2 else "빙결%d") % int(syn.get("frost", 0))
			var s_volt := ("★번개%d" if int(syn.get("volt", 0)) >= 2 else "번개%d") % int(syn.get("volt", 0))
			var s_cw := ("★태엽%d" if int(syn.get("clockwork", 0)) >= 1 else "태엽%d") % int(syn.get("clockwork", 0))
			var s_jp := ("★잭팟%d" if int(syn.get("jackpot", 0)) >= 1 else "잭팟%d") % int(syn.get("jackpot", 0))
			var affix_line := ""
			if RunState.current_node_type == "elite":
				var aid := RunState.active_elite_affix if RunState.active_elite_affix != "" else RunState.roll_elite_affix_for_wave(RunState.wave)
				if aid != "" and RunState.ELITE_AFFIXES.has(aid):
					affix_line = "\n엘리트 접사: %s" % String(RunState.ELITE_AFFIXES[aid]["name"])
			_lbl_synergy.text = (
				"배치 %d/%d · 대기석 %d/%d\n" % [RunState.get_deployed_units().size(), RunState.max_deploy_slots, RunState.get_bench_units().size(), RunState.MAX_BENCH_SLOTS]
				+ ("유물 %d · 프리즘 %d/%d · 피버 %d%%" % [RunState.relics.size(), RunState.prism_pity, RunState.get_prism_pity_max(), int(roundf(RunState.fever_gauge * 100.0))])
				+ affix_line
				+ orb_line
				+ junk_line
			)


func _on_unit_inspected(info: Dictionary) -> void:
	if _unit_inspect_card == null:
		return
	if _current_phase != "PREP" or TutorialManager.is_run_active():
		_unit_inspect_card.visible = false
		return
	_unit_inspect_card.show_info(info)


func set_tutorial_banner_clearance(clearance_y: float) -> void:
	var next_y := maxf(0.0, clearance_y)
	if absf(next_y - _tutorial_banner_clearance_y) < 1.0:
		return
	_tutorial_banner_clearance_y = next_y
	_last_layout_key = ""
	_update_responsive_controls()


func _is_result_modal_open() -> bool:
	return (_run_over_modal != null and _run_over_modal.visible) or RunState.run_over_modal_open


func _hide_battle_hud_for_modal() -> void:
	if _dps_panel != null:
		_dps_panel.visible = false
	if _synergy_rail != null:
		_synergy_rail.visible = false
	if _team_mana_panel != null:
		_team_mana_panel.visible = false


func _on_run_over_summary(victory: bool) -> void:
	if _run_over_modal == null:
		return
	_modal_queue.clear()
	_sync_blocking_modal_state()
	_hide_battle_hud_for_modal()
	var max_star := 1
	for u in RunState.roster:
		max_star = maxi(max_star, int(u.get("star", 1)))
	var summary := {
		"victory": victory,
		"wave": RunState.wave,
		"max_waves": RunState.max_waves,
		"best_wave": maxi(int(SaveManager.meta.get("best_wave", 1)), RunState.wave),
		"roster_count": RunState.roster.size(),
		"max_star": max_star,
		"gold": RunState.gold,
		"total_runs": int(SaveManager.meta.get("total_runs", 0)),
		"ascension_level": RunState.ascension_level,
		"is_daily_run": RunState.is_daily_run,
	}
	_run_over_modal.open_summary(summary)


func _on_unit_acquired_banner(unit_id: String, star_merged: bool) -> void:
	if _boot_elapsed < 0.8 and not star_merged:
		return
	var spec: Dictionary = GameCatalog.UNITS.get(unit_id, {})
	var hname: String = str(spec.get("name", unit_id))
	var syn_arr: Array = spec.get("synergies", [])
	var syn_names: PackedStringArray = []
	for s in syn_arr:
		syn_names.append(str(GameCatalog.SYNERGIES.get(str(s), {}).get("name", str(s))))
	var syn: String = " · ".join(syn_names) if syn_names.size() > 0 else "영웅"
	if star_merged:
		_show_toast("★ %s 자동 합성 성공! (%s 강화)" % [hname, syn], Color("#ffd859"))
	else:
		_show_toast("캡슐 오픈! [%s] 합류 (%s)" % [hname, syn], Color("#ffb347"))


func _show_toast(message: String, accent: Color) -> void:
	_lbl_toast.text = message
	_lbl_toast.add_theme_color_override("font_color", accent)
	_toast_panel.visible = true
	_toast_panel.pivot_offset = _toast_panel.size * 0.5
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_panel.scale = Vector2(1.14, 0.88)
	_toast_tween = create_tween()
	_toast_tween.set_ignore_time_scale(true)
	_toast_tween.tween_property(_toast_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_timer = 2.6


var _last_portrait: bool = false
var _last_layout_key: String = ""
var _last_vp_int_size: Vector2i = Vector2i.ZERO

func _reparent_keep_order(node: Control, target: Control) -> void:
	if node == null or target == null:
		return
	if node.get_parent() != target:
		node.reparent(target, false)
	target.move_child(node, target.get_child_count() - 1)


func _update_responsive_controls() -> void:
	var vp := get_viewport()
	if vp == null or _dpad_box == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		var ws := DisplayServer.window_get_size()
		sz = Vector2(ws.x, ws.y)
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var ivp := Vector2i(int(roundf(sz.x)), int(roundf(sz.y)))
	if ivp == _last_vp_int_size and _last_layout_key != "":
		return
	var is_p := sz.y > sz.x
	var key := "%s_%d" % [str(is_p), ivp.x]
	if key == _last_layout_key:
		_last_vp_int_size = ivp
		return
	_last_vp_int_size = ivp
	_last_layout_key = key
	_last_portrait = is_p
	var k := clampf(sz.x / 1280.0, 0.56, 1.0)
	HudResponsiveLayout.apply(self, sz, is_p, k)

func _process(delta: float) -> void:
	_boot_elapsed += delta
	_update_responsive_controls()
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
	if _summary_timer > 0.0:
		_summary_timer = maxf(0.0, _summary_timer - delta)
		if _summary_timer <= 0.0 and _summary_panel != null:
			_summary_panel.visible = false
	if _proc_sfx_cd > 0.0:
		_proc_sfx_cd = maxf(0.0, _proc_sfx_cd - delta)
	_tick_proc_feed(delta)
	_perf_accum += delta
	if _perf_accum >= 0.4:
		_perf_accum = 0.0
		var fps := Engine.get_frames_per_second()
		var pid := ProfileManager.profile.profile_id if ProfileManager.profile != null else "?"
		_lbl_perf.text = "%d FPS | %s" % [fps, pid]


func _on_battle_orbs_state_changed(orb_count: int, triggered: bool, auto_left: float) -> void:
	_battle_orbs_ready = 0 if triggered else orb_count
	_battle_orbs_auto_left = 0.0 if triggered else auto_left
	_refresh_labels()


func _on_battle_smash_state_changed(charge_ratio: float, ready: bool, counter_window: bool, _uses: int) -> void:
	_smash_charge = clampf(charge_ratio, 0.0, 1.0)
	_smash_ready = ready
	_smash_counter_window = counter_window
	var show_ctr := _current_phase == "BATTLE" and _smash_ready and _smash_counter_window
	if _counter_callout != null:
		_counter_callout.visible = show_ctr
		if show_ctr and not _counter_callout_shown:
			_counter_callout_shown = true
			if DisplayServer.get_name() != "headless":
				AudioManager.play_sfx("tech_grab_bell", 1.22)
				if not SaveManager.reduce_flashing:
					_counter_callout.pivot_offset = _counter_callout.size * 0.5
					_counter_callout.scale = Vector2(1.16, 1.16)
					var tw_c := create_tween()
					tw_c.set_ignore_time_scale(true)
					tw_c.tween_property(_counter_callout, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif not show_ctr:
			_counter_callout_shown = false
	_refresh_labels()


func _build_boss_banner() -> void:
	var refs := HudWidgetsBuilder.build_boss_banner(self)
	_boss_banner = refs["banner"] as PanelContainer
	_lbl_boss_name = refs["lbl_name"] as Label
	_bar_boss_hp = refs["bar_hp"] as ProgressBar
	_bar_boss_poise = refs["bar_poise"] as ProgressBar
	_lbl_boss_alert = refs["lbl_alert"] as Label

func _on_battle_boss_hud_updated(info: Dictionary) -> void:
	if _boss_banner == null:
		return
	if _current_phase != "BATTLE" or not bool(info.get("visible", false)):
		_boss_banner.visible = false
		return
	var ph := int(info.get("phase", 1))
	var hp := int(info.get("hp", 0))
	var mhp := maxi(1, int(info.get("max_hp", 1)))
	var poise := float(info.get("poise", 0.0))
	var mpoise := maxf(1.0, float(info.get("max_poise", 100.0)))
	var stg := bool(info.get("staggered", false))
	var tele := bool(info.get("telegraphing", false))
	_lbl_boss_name.text = "BOSS P%d · %s  %d/%d" % [ph, String(info.get("name", "보스")), hp, mhp]
	_bar_boss_hp.max_value = float(mhp)
	_bar_boss_hp.value = float(hp)
	_bar_boss_poise.max_value = mpoise
	_bar_boss_poise.value = 0.0 if stg else clampf(poise, 0.0, mpoise)
	if stg:
		_lbl_boss_alert.text = "★ BREAK! %.1f초 경직 · 피해 +30%%" % float(info.get("stagger_t", 0.0))
		_lbl_boss_alert.add_theme_color_override("font_color", Color("#fef08a"))
		_lbl_boss_alert.visible = true
	elif tele:
		var lbl_w := String(info.get("telegraph_label", "[경고] 강타 예고!"))
		var sfx_hint := " -> SMASH 저지!" if bool(info.get("smash_ready", false)) else ""
		_lbl_boss_alert.text = lbl_w + sfx_hint
		_lbl_boss_alert.add_theme_color_override("font_color", Color("#fde047") if bool(info.get("smash_ready", false)) else Color("#fb7185"))
		_lbl_boss_alert.visible = true
	else:
		_lbl_boss_alert.visible = false
	_boss_banner.visible = true


func _build_combo_badge() -> void:
	_combo_badge = PanelContainer.new()
	_combo_badge.name = "BattleComboBadge"
	_combo_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_combo_badge.offset_left = -220
	_combo_badge.offset_right = -16
	_combo_badge.offset_top = 132
	_combo_badge.offset_bottom = 132
	_combo_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_combo_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_badge.visible = false
	_combo_badge.add_theme_stylebox_override("panel", UiThemeKit.flat_box(Color(0.24, 0.10, 0.06, 0.92), Color("#f59e0b"), 2, 8, 10.0, 4.0, 2))
	add_child(_combo_badge)

	_lbl_combo = Label.new()
	_lbl_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_combo.add_theme_font_size_override("font_size", 14)
	_lbl_combo.add_theme_color_override("font_color", Color("#fde047"))
	_lbl_combo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_badge.add_child(_lbl_combo)


func _on_battle_combo_changed(streak: int, tier_label: String) -> void:
	if _combo_badge == null or _lbl_combo == null:
		return
	if _current_phase != "BATTLE" or streak < 2:
		_combo_badge.visible = false
		return
	_lbl_combo.text = tier_label if tier_label != "" else ("%d연쇄!" % streak)
	_combo_badge.visible = true


func _build_exam_banner() -> void:
	_exam_banner = PanelContainer.new()
	_exam_banner.name = "PrepExamBanner"
	_exam_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_exam_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_exam_banner.offset_left = -220
	_exam_banner.offset_right = 220
	_exam_banner.offset_top = 64
	_exam_banner.offset_bottom = 64
	_exam_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exam_banner.visible = false
	_exam_banner.add_theme_stylebox_override("panel", UiThemeKit.flat_box(Color(0.14, 0.09, 0.06, 0.92), Color("#e5be62"), 2, 10, 14.0, 6.0, 4))
	add_child(_exam_banner)

	_lbl_exam = Label.new()
	_lbl_exam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_exam.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_exam.custom_minimum_size = Vector2(360, 0)
	_lbl_exam.add_theme_font_size_override("font_size", 13)
	_lbl_exam.add_theme_color_override("font_color", Color("#fde68a"))
	_lbl_exam.add_theme_color_override("font_outline_color", Color("#120c08"))
	_lbl_exam.add_theme_constant_override("outline_size", 3)
	_lbl_exam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exam_banner.add_child(_lbl_exam)


func _refresh_exam_banner() -> void:
	if _exam_banner == null or _lbl_exam == null:
		return
	var show_ex := (_current_phase == "PREP") and (not TutorialManager.is_run_active()) and not _is_result_modal_open()
	if not show_ex:
		_exam_banner.visible = false
		return
	var exam_def: Dictionary = GameCatalog.get_encounter_exam_for_wave(RunState.wave, RunState.current_act, RunState.current_node_type)
	if exam_def.is_empty():
		_exam_banner.visible = false
		return
	var txt := "◆ 전술 시험 [%s] — %s" % [String(exam_def.get("name", "")), String(exam_def.get("tip", ""))]
	if not RunState.active_elite_affixes.is_empty():
		var af_names: PackedStringArray = []
		for af_v in RunState.active_elite_affixes:
			var adef: Dictionary = RunState.ELITE_AFFIXES.get(String(af_v), {})
			af_names.append(String(adef.get("name", String(af_v))))
		txt += "\n[엘리트 접사] " + " + ".join(af_names)
	_lbl_exam.text = txt
	_exam_banner.visible = true


func _build_proc_feed() -> void:
	_proc_feed_box = VBoxContainer.new()
	_proc_feed_box.name = "EngineProcFeed"
	_proc_feed_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_proc_feed_box.offset_left = 16
	_proc_feed_box.offset_right = 240
	_proc_feed_box.offset_top = 148
	_proc_feed_box.offset_bottom = 260
	_proc_feed_box.add_theme_constant_override("separation", 4)
	_proc_feed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_proc_feed_box)


func _clear_proc_feed() -> void:
	_proc_feed_entries.clear()
	if _proc_feed_box == null:
		return
	while _proc_feed_box.get_child_count() > 0:
		var ch := _proc_feed_box.get_child(0)
		_proc_feed_box.remove_child(ch)
		ch.queue_free()


func _on_engine_proc_triggered(source_id: String, display_text: String, accent: Color) -> void:
	if _proc_feed_box == null or _current_phase != "BATTLE" or source_id == "":
		return
	for entry in _proc_feed_entries:
		if String(entry.get("id", "")) == source_id:
			var cnt := int(entry.get("count", 1)) + 1
			entry["count"] = cnt
			entry["ttl"] = 2.4
			var lbl_ex: Label = entry.get("lbl") as Label
			if is_instance_valid(lbl_ex):
				lbl_ex.text = "%s x%d" % [display_text, cnt]
			var pnl_ex: PanelContainer = entry.get("panel") as PanelContainer
			if is_instance_valid(pnl_ex):
				pnl_ex.modulate.a = 1.0
				if DisplayServer.get_name() != "headless":
					pnl_ex.pivot_offset = pnl_ex.size * 0.5
					pnl_ex.scale = Vector2(1.08, 1.08)
					var tw_p := create_tween()
					tw_p.set_ignore_time_scale(true)
					tw_p.tween_property(pnl_ex, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			return
	while _proc_feed_entries.size() >= 3:
		var oldest: Dictionary = _proc_feed_entries.pop_front()
		var old_p: Node = oldest.get("panel") as Node
		if is_instance_valid(old_p):
			old_p.queue_free()
	var pnl := PanelContainer.new()
	pnl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pnl.add_theme_stylebox_override("panel", UiThemeKit.flat_box(Color(0.11, 0.08, 0.06, 0.90), accent, 2, 8, 10.0, 4.0, 2))
	var lbl := Label.new()
	lbl.text = display_text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", accent)
	lbl.add_theme_color_override("font_outline_color", Color("#0d0907"))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pnl.add_child(lbl)
	_proc_feed_box.add_child(pnl)
	_proc_feed_entries.append({"id": source_id, "count": 1, "ttl": 2.4, "panel": pnl, "lbl": lbl})
	if DisplayServer.get_name() != "headless" and _proc_sfx_cd <= 0.0:
		_proc_sfx_cd = 0.25
		AudioManager.play_sfx("coin_clink", 1.28, -8.0)


func _tick_proc_feed(delta: float) -> void:
	if _proc_feed_entries.is_empty():
		return
	var i := _proc_feed_entries.size() - 1
	while i >= 0:
		var entry: Dictionary = _proc_feed_entries[i]
		var ttl := float(entry.get("ttl", 0.0)) - delta
		entry["ttl"] = ttl
		var pnl: PanelContainer = entry.get("panel") as PanelContainer
		if ttl <= 0.0 or not is_instance_valid(pnl):
			if is_instance_valid(pnl):
				pnl.queue_free()
			_proc_feed_entries.remove_at(i)
		elif ttl < 0.5:
			pnl.modulate.a = clampf(ttl / 0.5, 0.0, 1.0)
		i -= 1


func _build_counter_callout() -> void:
	_counter_callout = PanelContainer.new()
	_counter_callout.name = "CounterSmashCallout"
	_counter_callout.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_counter_callout.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_counter_callout.offset_left = -190
	_counter_callout.offset_right = 190
	_counter_callout.offset_top = 108
	_counter_callout.offset_bottom = 108
	_counter_callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counter_callout.visible = false
	_counter_callout.z_index = 25
	_counter_callout.add_theme_stylebox_override("panel", UiThemeKit.flat_box(Color(0.32, 0.06, 0.06, 0.94), Color("#fde047"), 3, 10, 16.0, 7.0, 6))
	add_child(_counter_callout)

	_lbl_counter_callout = Label.new()
	_lbl_counter_callout.text = "★ 지금! 카운터 SMASH! [SPACE] ★"
	_lbl_counter_callout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_counter_callout.add_theme_font_size_override("font_size", 16)
	_lbl_counter_callout.add_theme_color_override("font_color", Color("#fef08a"))
	_lbl_counter_callout.add_theme_color_override("font_outline_color", Color("#1a0505"))
	_lbl_counter_callout.add_theme_constant_override("outline_size", 4)
	_lbl_counter_callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counter_callout.add_child(_lbl_counter_callout)


func _build_settings_popup() -> void:
	var refs: Dictionary = HudWidgetsBuilder.build_settings_popup(self, {
		"refresh_labels": _refresh_settings_labels,
		"restart_run": func(): run_restart_requested.emit(),
		"open_title": open_title_hub,
	})
	_settings_popup = refs["popup"]
	_lbl_set_title = refs["lbl_title"]
	_btn_set_shake = refs["btn_shake"]
	_btn_set_flash = refs["btn_flash"]
	_btn_set_bgm = refs["btn_bgm"]
	_btn_set_sfx = refs["btn_sfx"]
	_btn_set_asc = refs["btn_asc"]
	_lbl_set_asc_desc = refs["lbl_asc_desc"]
	_btn_set_resume = refs["btn_resume"]
	_btn_set_daily = refs["btn_daily"]
	_btn_set_help = refs["btn_help"]
	_btn_set_title = refs["btn_title"]
	_btn_set_close = refs["btn_close"]
	_refresh_settings_labels()


func open_title_hub() -> void:
	if _title_hub == null:
		return
	for n in _gameplay_chrome_nodes:
		if n != null and is_instance_valid(n):
			n.visible = false
	var claw := get_tree().root.find_child("ClawStage", true, false)
	if claw != null and claw.has_method("set_title_paused"):
		claw.set_title_paused(true)
	var cam := get_tree().root.find_child("CameraRig", true, false)
	if cam != null and cam.has_method("set_title_orbit_active"):
		cam.set_title_orbit_active(true)
	_title_hub.open_hub()


func close_title_hub() -> void:
	if _title_hub != null:
		_title_hub.close_hub()
	var claw := get_tree().root.find_child("ClawStage", true, false)
	if claw != null and claw.has_method("set_title_paused"):
		claw.set_title_paused(false)
	var cam := get_tree().root.find_child("CameraRig", true, false)
	if cam != null and cam.has_method("set_title_orbit_active"):
		cam.set_title_orbit_active(false)
	for n in [_top_margin_box, _side_panel, _bottom_margin]:
		if n != null and is_instance_valid(n):
			n.visible = true
	_refresh_labels()


func _on_title_play_requested(mode: String, asc_lv: int) -> void:
	close_title_hub()
	if mode == "continue":
		var snap := SaveManager.load_run_snapshot()
		if not snap.is_empty() and RunState.import_run_snapshot(snap):
			EventBus.phase_requested.emit(String(snap.get("phase", "CLAW")))
			EventBus.toast_requested.emit("이전 런을 이어서 진행합니다!", Color("#34d399"))
			return
	if mode == "daily":
		RunState.queue_next_run_options(asc_lv, true)
	else:
		RunState.queue_next_run_options(asc_lv, false)
	run_restart_requested.emit()
	if DisplayServer.get_name() != "headless":
		RunState.call_deferred("maybe_offer_start_blessing")


func _refresh_settings_labels() -> void:
	if _btn_set_shake == null:
		return
	var sc := SaveManager.get_screen_shake_scale()
	var sc_txt := "기본 (100%)" if sc > 0.7 else ("약하게 (35%)" if sc > 0.1 else "끄기 (0%)")
	_btn_set_shake.text = "화면 흔들림: " + sc_txt
	if _btn_set_flash != null:
		_btn_set_flash.text = "플래시 감쇄: " + ("켜기 (WCAG)" if SaveManager.get_reduce_flashing() else "끄기")
	var bgm_v := int(roundf(float(SaveManager.meta.get("bgm_volume_scale", 1.0)) * 100.0))
	var sfx_v := int(roundf(float(SaveManager.meta.get("sfx_volume_scale", 1.0)) * 100.0))
	_btn_set_bgm.text = "BGM 볼륨: %d%%" % bgm_v
	_btn_set_sfx.text = "효과음 볼륨: %d%%" % sfx_v
	var max_u := clampi(int(SaveManager.meta.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
	var sel_u := clampi(int(SaveManager.meta.get("selected_ascension", 0)), 0, max_u)
	_btn_set_asc.text = ("승천 난이도: A%d (최대 A%d)" % [sel_u, max_u]) if max_u > 0 else "승천: 첫 클리어 시 해금"
	_btn_set_asc.disabled = (max_u <= 0)
	if _lbl_set_asc_desc != null:
		_lbl_set_asc_desc.text = RunState.get_ascension_desc(sel_u)
	if _btn_set_resume != null:
		var snap := SaveManager.load_run_snapshot()
		_btn_set_resume.visible = not snap.is_empty()
		if not snap.is_empty():
			_btn_set_resume.text = "이전 런 이어하기 (W%d)" % int(snap.get("wave", 1))
	_btn_set_daily.text = "오늘의 진열장 " + ("✓ (재도전)" if SaveManager.is_daily_cleared_today() else "시작 ▶")


func _build_dps_panel() -> void:
	_dps_panel = PanelContainer.new()
	_dps_panel.name = "BattleDpsPanel"
	_dps_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_dps_panel.offset_left = 12
	_dps_panel.offset_top = 56
	_dps_panel.offset_right = 252
	_dps_panel.offset_bottom = 56
	_dps_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dps_panel.visible = false
	UiThemeKit.apply_atelier_panel(_dps_panel, 10.0, 8.0)
	add_child(_dps_panel)

	_lbl_dps = Label.new()
	_lbl_dps.text = "실시간 DPS\n전투 대기 중..."
	_lbl_dps.add_theme_font_size_override("font_size", 12)
	_lbl_dps.add_theme_color_override("font_color", Color("#f8fafc"))
	_lbl_dps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dps_panel.add_child(_lbl_dps)




func _build_team_mana_bar() -> void:
	_team_mana_panel = PanelContainer.new()
	_team_mana_panel.name = "BattleTeamManaBar"
	_team_mana_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_team_mana_panel.offset_left = -96
	_team_mana_panel.offset_right = 96
	_team_mana_panel.offset_top = -140
	_team_mana_panel.offset_bottom = -64
	_team_mana_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_team_mana_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_team_mana_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_team_mana_panel.visible = false
	_team_mana_panel.add_theme_stylebox_override("panel", UiThemeKit.flat_box(Color("#15100ef2"), Color("#e2b866"), 2, 14, 10.0, 8.0, 12, 4.0))
	add_child(_team_mana_panel)

	_team_mana_row = HBoxContainer.new()
	_team_mana_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_team_mana_row.add_theme_constant_override("separation", 6)
	_team_mana_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_team_mana_panel.add_child(_team_mana_row)


func _clear_team_mana_slots() -> void:
	_team_mana_slots.clear()
	_skill_flash_until.clear()
	if _team_mana_row != null:
		for c in _team_mana_row.get_children():
			c.queue_free()


func _make_mana_slot(uid: int) -> Dictionary:
	var slot: Dictionary = HudWidgetsBuilder.build_mana_slot(_team_mana_row, uid)
	_team_mana_slots[uid] = slot
	var vp_x: float = get_viewport_rect().size.x if get_viewport() != null else 1280.0
	_apply_mana_slot_scale(slot, _last_portrait, clampf(vp_x / 1280.0, 0.56, 1.0))
	return slot


func _apply_mana_slot_scale(slot: Dictionary, is_p: bool, k: float) -> void:
	var card := slot.get("card") as PanelContainer
	var pf := slot.get("port_frame") as PanelContainer
	var pt := slot.get("portrait") as TextureRect
	var ln := slot.get("lbl_name") as Label
	var ls := slot.get("lbl_skill") as Label
	var hb := slot.get("hp_bar") as ProgressBar
	var mb := slot.get("mana_bar") as ProgressBar
	if is_p:
		if card != null: card.custom_minimum_size = Vector2(360.0 * k, 114.0 * k)
		if pf != null: pf.custom_minimum_size = Vector2(88.0 * k, 88.0 * k)
		if pt != null: pt.custom_minimum_size = Vector2(82.0 * k, 82.0 * k)
		if ln != null: ln.add_theme_font_size_override("font_size", int(roundf(22.0 * k)))
		if ls != null: ls.add_theme_font_size_override("font_size", int(roundf(19.0 * k)))
		if hb != null: hb.custom_minimum_size = Vector2(0, 11.0 * k)
		if mb != null: mb.custom_minimum_size = Vector2(0, 14.0 * k)
	else:
		if card != null: card.custom_minimum_size = Vector2(204, 68)
		if pf != null: pf.custom_minimum_size = Vector2(50, 50)
		if pt != null: pt.custom_minimum_size = Vector2(46, 46)
		if ln != null: ln.add_theme_font_size_override("font_size", 12)
		if ls != null: ls.add_theme_font_size_override("font_size", 12)
		if hb != null: hb.custom_minimum_size = Vector2(0, 6)
		if mb != null: mb.custom_minimum_size = Vector2(0, 8)


func _rescale_team_mana_slots(is_p: bool, k: float) -> void:
	for slot_v in _team_mana_slots.values():
		_apply_mana_slot_scale(slot_v as Dictionary, is_p, k)


func _on_skill_cast_hud(actor_id: String, _skill_name: String, _world_pos: Vector3) -> void:
	var now_ms := Time.get_ticks_msec()
	for uid in _team_mana_slots.keys():
		var slot: Dictionary = _team_mana_slots[uid]
		if String(slot.get("id", "")) == actor_id:
			_skill_flash_until[uid] = now_ms + 900
			_pulse_hud_pill(slot.get("card") as Control, 1.08)


func _on_battle_mana_updated(rows: Array) -> void:
	if _team_mana_panel == null or _team_mana_row == null:
		return
	if _current_phase != "BATTLE" or not GameCatalog.feature_enabled("skills") or rows.is_empty():
		_team_mana_panel.visible = false
		return
	var seen := {}
	var now_ms := Time.get_ticks_msec()
	for r in rows:
		var row: Dictionary = r
		var uid := int(row.get("uid", -1))
		if uid < 0:
			continue
		seen[uid] = true
		var slot: Dictionary = _team_mana_slots[uid] if _team_mana_slots.has(uid) else _make_mana_slot(uid)
		var hero_id := String(row.get("id", ""))
		slot["id"] = hero_id
		var p_rect := slot.get("portrait", null) as TextureRect
		if p_rect != null and p_rect.texture == null:
			p_rect.texture = UiThemeKit.load_hero_portrait(hero_id)
		var alive := bool(row.get("alive", false))
		var star := int(row.get("star", 1))
		var hp_r := clampf(float(row.get("hp", 0)) / maxf(1.0, float(row.get("max_hp", 1))), 0.0, 1.0)
		var max_m := maxf(1.0, float(row.get("max_mana", 0.0)))
		var mana_r := clampf(float(row.get("mana", 0.0)) / max_m, 0.0, 1.0) if alive else 0.0
		var flashing := int(_skill_flash_until.get(uid, 0)) > now_ms
		var card := slot["card"] as PanelContainer
		card.modulate = Color(1, 1, 1, 1.0) if alive else Color(0.55, 0.55, 0.55, 0.65)
		card.add_theme_stylebox_override("panel", slot["flash_sb"] if flashing else slot["normal_sb"])
		var pf := slot.get("port_frame") as PanelContainer
		if pf != null:
			var ready_glow := alive and (flashing or mana_r >= 0.88)
			pf.modulate = Color(1.22, 1.14, 0.88, 1.0) if ready_glow else Color.WHITE
		(slot["lbl_name"] as Label).text = "%s%s" % ["★".repeat(clampi(star, 1, 3)), String(row.get("name", ""))]
		(slot["hp_bar"] as ProgressBar).value = hp_r if alive else 0.0
		(slot["mana_bar"] as ProgressBar).value = mana_r
		var mn_fill := slot["mana_fill"] as StyleBoxFlat
		mn_fill.bg_color = Color("#fde047") if (flashing or mana_r >= 0.99) else Color("#38bdf8")
		var sk_lbl := slot["lbl_skill"] as Label
		var sk_name := String(row.get("skill_name", "스킬"))
		if flashing:
			sk_lbl.text = "★ %s!" % sk_name
			sk_lbl.add_theme_color_override("font_color", Color("#fde047"))
		elif not alive:
			sk_lbl.text = "전투불능"
			sk_lbl.add_theme_color_override("font_color", Color("#fca5a5"))
		else:
			sk_lbl.text = "%s %d%%" % [sk_name, int(roundf(mana_r * 100.0))]
			sk_lbl.add_theme_color_override("font_color", Color("#93c5fd"))
	for uid in _team_mana_slots.keys().duplicate():
		if not seen.has(uid):
			(_team_mana_slots[uid]["card"] as Node).queue_free()
			_team_mana_slots.erase(uid)
			_skill_flash_until.erase(uid)
	_team_mana_panel.visible = not _is_result_modal_open()


func _on_battle_dps_updated(rows: Array) -> void:
	if _dps_panel == null or _lbl_dps == null:
		return
	if _current_phase != "BATTLE" or TutorialManager.is_run_active() or _is_result_modal_open():
		_dps_panel.visible = false
		return
	var lines: PackedStringArray = ["★ 실시간 딜미터기"]
	var limit := mini(4, rows.size())
	for i in range(limit):
		var r: Dictionary = rows[i]
		var pct := int(roundf(float(r.get("share", 0.0)) * 100.0))
		lines.append("%d. %s  %d (%d%%) ★%d" % [i + 1, String(r.get("name", "")), int(r.get("damage", 0)), pct, int(r.get("casts", 0))])
	if limit == 0:
		lines.append("교전 시작...")
	_lbl_dps.text = "\n".join(lines)
	_dps_panel.visible = true


func _build_wave_track() -> void:
	_wave_track_panel = PanelContainer.new()
	_wave_track_panel.name = "WaveMilestoneTrack"
	_wave_track_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_wave_track_panel.offset_top = 60
	_wave_track_panel.offset_left = -210
	_wave_track_panel.offset_right = 210
	_wave_track_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_wave_track_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_track_panel.add_theme_stylebox_override("panel", UiThemeKit.flat_box(UiThemeKit.BG_PILL, UiThemeKit.BORDER_GOLD_SOFT, 1, 999, 14.0, 5.0, 4))
	add_child(_wave_track_panel)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 5)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_track_panel.add_child(hb)
	_wave_track_dots.clear()
	for w in range(1, 11):
		var l := Label.new()
		l.text = "W5심판" if w == 5 else ("W10보스" if w == 10 else ("W%d" % w))
		l.add_theme_font_size_override("font_size", 13 if (w == 5 or w == 10) else 12)
		l.add_theme_color_override("font_outline_color", Color("#120a06"))
		l.add_theme_constant_override("outline_size", 1)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(l)
		_wave_track_dots.append(l)
	_refresh_wave_track()


func _refresh_wave_track() -> void:
	if _wave_track_dots.is_empty():
		return
	var cur_w := mini(10, RunState.wave)
	for i in range(_wave_track_dots.size()):
		var w := i + 1
		var lbl := _wave_track_dots[i]
		var special := (w == 5 or w == 10)
		if w < cur_w:
			lbl.add_theme_color_override("font_color", Color("#4ade80"))
		elif w == cur_w:
			lbl.add_theme_color_override("font_color", Color("#fde047"))
			lbl.text = ("▶W5심판" if w == 5 else ("▶W10보스" if w == 10 else ("▶W%d" % w)))
			continue
		else:
			lbl.add_theme_color_override("font_color", Color("#fda4af") if special else Color("#a89984"))
		lbl.text = "W5심판" if w == 5 else ("W10보스" if w == 10 else ("W%d" % w))


func _build_battle_summary() -> void:
	_summary_panel = PanelContainer.new()
	_summary_panel.name = "BattleSummaryCard"
	_summary_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_summary_panel.offset_top = 102
	_summary_panel.offset_left = -180
	_summary_panel.offset_right = 180
	_summary_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_summary_panel.visible = false
	_summary_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_summary_panel.add_theme_stylebox_override("panel", UiThemeKit.flat_box(UiThemeKit.BG_MODAL, UiThemeKit.BORDER_GOLD, 1, 16, 16.0, 12.0, 12, 5.0))
	_summary_panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_summary_panel.visible = false
			_summary_timer = 0.0
	)
	add_child(_summary_panel)
	var sum_v := VBoxContainer.new()
	sum_v.add_theme_constant_override("separation", 6)
	_summary_panel.add_child(sum_v)
	_lbl_summary = Label.new()
	_lbl_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_summary.add_theme_font_size_override("font_size", 13)
	_lbl_summary.add_theme_color_override("font_color", Color("#fff6e0"))
	_lbl_summary.add_theme_color_override("font_outline_color", Color("#120a06"))
	_lbl_summary.add_theme_constant_override("outline_size", 2)
	sum_v.add_child(_lbl_summary)
	_summary_bars_box = VBoxContainer.new()
	_summary_bars_box.name = "SummaryMiniBars"
	_summary_bars_box.add_theme_constant_override("separation", 4)
	_summary_bars_box.visible = false
	sum_v.add_child(_summary_bars_box)


func show_battle_summary(summary: Dictionary) -> void:
	if _summary_panel == null or _lbl_summary == null or summary.is_empty():
		return
	var vic := bool(summary.get("victory", false))
	var dur := float(summary.get("duration", 0.0))
	var total_casts := int(summary.get("total_casts", 0))
	var mvp_casts := int(summary.get("mvp_dealer_casts", 0))
	var hdr := ("★ 승리! (%.1f초 · 스킬 %d회)" % [dur, total_casts] if total_casts > 0 else "★ 승리! (%.1f초)" % dur) if vic else ("◆ 패배... (%.1f초 · 스킬 %d회)" % [dur, total_casts] if total_casts > 0 else "◆ 패배... (%.1f초)" % dur)
	var mvp_line := "%s (%d · ★%d)" % [String(summary.get("mvp_dealer_name", "-")), int(summary.get("mvp_dealer_dmg", 0)), mvp_casts] if mvp_casts > 0 else "%s (%d)" % [String(summary.get("mvp_dealer_name", "-")), int(summary.get("mvp_dealer_dmg", 0))]
	var body := "%s\nMVP 딜러: %s\nMVP 탱커: %s (피격 %d)" % [
		hdr,
		mvp_line,
		String(summary.get("mvp_tank_name", "-")),
		int(summary.get("mvp_tank_dmg", 0)),
	]
	var syn_lbl := String(summary.get("active_synergies_label", ""))
	if syn_lbl != "":
		body += "\n시너지: %s" % syn_lbl
	var engine_lbl := String(summary.get("top_engine_label", ""))
	if engine_lbl != "":
		body += "\n%s" % engine_lbl
	if not vic:
		var fallen := String(summary.get("first_fallen_name", ""))
		var tip := String(summary.get("defeat_tip", ""))
		if fallen != "":
			body += "\n첫 이탈: %s" % fallen
		if tip != "":
			body += "\n%s" % tip
	else:
		var tnote := String(summary.get("tactical_note", ""))
		if tnote != "":
			body += "\n◆ %s" % tnote
	_lbl_summary.text = body
	if _summary_bars_box != null:
		for ch in _summary_bars_box.get_children():
			ch.queue_free()
		var t_dealers: Array = summary.get("top_dealers", [])
		var bar_cols := [Color("#f59e0b"), Color("#38bdf8"), Color("#a78bfa")]
		for bi in range(mini(3, t_dealers.size())):
			var td: Dictionary = t_dealers[bi]
			var pct := clampi(int(td.get("pct", 0)), 1, 100)
			var row_h := HBoxContainer.new()
			row_h.add_theme_constant_override("separation", 6)
			var nm := Label.new()
			nm.text = String(td.get("name", "-"))
			nm.custom_minimum_size = Vector2(78, 0)
			nm.add_theme_font_size_override("font_size", 12)
			nm.add_theme_color_override("font_color", Color("#f5ead4"))
			row_h.add_child(nm)
			var track := Control.new()
			track.custom_minimum_size = Vector2(152, 12)
			track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var bg := ColorRect.new()
			bg.color = Color("#1e1612")
			bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			track.add_child(bg)
			var fill := ColorRect.new()
			fill.color = bar_cols[bi]
			fill.anchor_left = 0.0
			fill.anchor_top = 0.0
			fill.anchor_bottom = 1.0
			fill.anchor_right = float(pct) / 100.0
			track.add_child(fill)
			row_h.add_child(track)
			var vl := Label.new()
			var c_cnt := int(td.get("casts", 0))
			vl.text = "%d%% (%d · ★%d)" % [pct, int(td.get("dmg", 0)), c_cnt] if c_cnt > 0 else "%d%% (%d)" % [pct, int(td.get("dmg", 0))]
			vl.custom_minimum_size = Vector2(96, 0)
			vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			vl.add_theme_font_size_override("font_size", 12)
			vl.add_theme_color_override("font_color", Color("#fde68a"))
			row_h.add_child(vl)
			_summary_bars_box.add_child(row_h)
		var t_tank: Dictionary = summary.get("top_tank", {})
		if not t_tank.is_empty() and int(t_tank.get("dmg", 0)) > 0:
			var tpct := clampi(int(t_tank.get("pct", 0)), 1, 100)
			var trow := HBoxContainer.new()
			trow.add_theme_constant_override("separation", 6)
			var tnm := Label.new()
			tnm.text = "방어 " + String(t_tank.get("name", "-"))
			tnm.custom_minimum_size = Vector2(78, 0)
			tnm.add_theme_font_size_override("font_size", 12)
			tnm.add_theme_color_override("font_color", Color("#a7f3d0"))
			trow.add_child(tnm)
			var ttrack := Control.new()
			ttrack.custom_minimum_size = Vector2(152, 12)
			ttrack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var tbg := ColorRect.new()
			tbg.color = Color("#1e1612")
			tbg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ttrack.add_child(tbg)
			var tfill := ColorRect.new()
			tfill.color = Color("#34d399")
			tfill.anchor_left = 0.0
			tfill.anchor_top = 0.0
			tfill.anchor_bottom = 1.0
			tfill.anchor_right = float(tpct) / 100.0
			ttrack.add_child(tfill)
			trow.add_child(ttrack)
			var tvl := Label.new()
			tvl.text = "%d%% (%d)" % [tpct, int(t_tank.get("dmg", 0))]
			tvl.custom_minimum_size = Vector2(74, 0)
			tvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			tvl.add_theme_font_size_override("font_size", 12)
			tvl.add_theme_color_override("font_color", Color("#6ee7b7"))
			trow.add_child(tvl)
			_summary_bars_box.add_child(trow)
		_summary_bars_box.visible = (not t_dealers.is_empty()) or (not t_tank.is_empty())
	_summary_panel.visible = true
	_summary_timer = 5.5


func _build_judgement_banner() -> void:
	_judgement_banner = PanelContainer.new()
	_judgement_banner.name = "JudgementWaveBanner"
	_judgement_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_judgement_banner.offset_top = 96
	_judgement_banner.offset_left = -240
	_judgement_banner.offset_right = 240
	_judgement_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_judgement_banner.visible = false
	_judgement_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_judgement_banner.add_theme_stylebox_override("panel", UiThemeKit.flat_box(Color("#4a1212ee"), Color("#f5c542"), 2, 10, 14.0, 7.0, 4))
	add_child(_judgement_banner)
	_lbl_judgement = Label.new()
	_lbl_judgement.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_judgement.add_theme_font_size_override("font_size", 14)
	_lbl_judgement.add_theme_color_override("font_color", Color("#fef08a"))
	_lbl_judgement.add_theme_color_override("font_outline_color", Color("#180806"))
	_lbl_judgement.add_theme_constant_override("outline_size", 2)
	_judgement_banner.add_child(_lbl_judgement)


func _refresh_judgement_banner() -> void:
	if _judgement_banner == null or _lbl_judgement == null:
		return
	if _current_phase == "PREP" and RunState.wave == 5:
		_lbl_judgement.text = "★ W5 심판 웨이브! 전열을 갖추고 주력 영웅을 +10강(★2 전직)으로 키우세요"
		_judgement_banner.visible = true
	elif _current_phase == "PREP" and RunState.wave == 10:
		_lbl_judgement.text = "★ W10 최종 보스전! 전직 영웅과 진형을 점검하고 결전을 시작하세요"
		_judgement_banner.visible = true
	else:
		_judgement_banner.visible = false

func _unhandled_input(event: InputEvent) -> void:
	var has_settings := _settings_popup != null and _settings_popup.visible
	var has_syn := _syn_help_popup != null and _syn_help_popup.visible
	if not has_settings and not has_syn:
		return
	if event.is_action_pressed("ui_cancel"):
		if has_settings:
			_settings_popup.visible = false
		if has_syn:
			_syn_help_popup.visible = false
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var pos := (event as InputEventMouseButton).position
		var closed_any := false
		if has_settings and not _settings_popup.get_global_rect().has_point(pos):
			if _btn_settings == null or not _btn_settings.get_global_rect().has_point(pos):
				_settings_popup.visible = false
				closed_any = true
		if has_syn and not _syn_help_popup.get_global_rect().has_point(pos):
			if _syn_help_btn == null or not _syn_help_btn.get_global_rect().has_point(pos):
				_syn_help_popup.visible = false
				closed_any = true
		if closed_any:
			get_viewport().set_input_as_handled()



func _pulse_hud_pill(ctrl: Control, peak_scale: float = 1.10) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or DisplayServer.get_name() == "headless":
		return
	if SaveManager.get_reduce_flashing():
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	var prev = ctrl.get_meta("_pill_tw") if ctrl.has_meta("_pill_tw") else null
	if prev is Tween and (prev as Tween).is_valid():
		(prev as Tween).kill()
	var tw := ctrl.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(ctrl, "scale", Vector2(peak_scale, peak_scale), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ctrl.set_meta("_pill_tw", tw)
