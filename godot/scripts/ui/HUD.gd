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
var _map_modal: RunMapModal
var _slice2_row: HBoxContainer
var _btn_reroll: Button
var _btn_extra_grab: Button
var _btn_slot_up: Button
var _btn_run_map: Button
var _btn_forge_toggle: Button
var _forge_expanded: bool = false
var _forge_row: HBoxContainer
var _btn_forge_amp: Button
var _btn_forge_imp: Button
var _btn_forge_emb: Button
var _anvil_row: HBoxContainer
var _btn_anvil_relic: Button
var _btn_anvil_graft: Button
var _btn_anvil_crown: Button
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
	add_child(_run_over_modal)
	_evolution_modal = EvolutionPickModal.new()
	_evolution_modal.visibility_changed.connect(_on_reward_modal_visibility_changed.bind(_evolution_modal))
	add_child(_evolution_modal)
	_relic_modal = RelicPickModal.new()
	_relic_modal.visibility_changed.connect(_on_reward_modal_visibility_changed.bind(_relic_modal))
	add_child(_relic_modal)
	_map_modal = RunMapModal.new()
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
	_synergy_rail = HudSynergyRail.new()
	_synergy_rail.name = "HudSynergyRail"
	add_child(_synergy_rail)
	_title_hub = TitleHubOverlay.new()
	_title_hub.name = "TitleHubOverlay"
	_title_hub.play_requested.connect(_on_title_play_requested)
	add_child(_title_hub)
	_gameplay_chrome_nodes = [_top_margin_box, _side_panel, _bottom_margin, _synergy_rail, _wave_track_panel, _dps_panel, _team_mana_panel, _boss_banner, _combo_badge]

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
	EventBus.settings_changed.connect(_refresh_settings_labels)
	_refresh_labels()
	_on_phase_changed("CLAW", "")
	if DisplayServer.get_name() != "headless" and OS.get_environment("CLAW_QA_PHASE") == "" and not TutorialManager.wants_tutorial_run():
		open_title_hub()


func _build_top_bar() -> void:
	var margin := MarginContainer.new()
	_top_margin_box = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	_top_vbox = VBoxContainer.new()
	_top_vbox.add_theme_constant_override("separation", 8)
	_top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_top_vbox)

	_top_row1 = HBoxContainer.new()
	_top_row1.add_theme_constant_override("separation", 8)
	_top_row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_vbox.add_child(_top_row1)

	_top_row2 = HBoxContainer.new()
	_top_row2.add_theme_constant_override("separation", 8)
	_top_row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row2.visible = false
	_top_vbox.add_child(_top_row2)

	_lbl_gold = _make_pill(_top_row1, "30G", Color("#fde047"), "icon_gold_coin.png")
	_lbl_hp = _make_pill(_top_row1, "부스 HP 3/3", Color("#fda4af"), "icon_booth_heart.png")
	_lbl_wave = _make_pill(_top_row1, "WAVE 1/10", Color("#fff4d8"), "icon_wave_flag.png")
	_lbl_grabs = _make_pill(_top_row1, "뽑기 3회", Color("#7dd3fc"))
	_lbl_timer = _make_pill(_top_row1, "제한 18.0초", Color("#fdba74"))
	_timer_pill = _pill_panel(_lbl_timer)

	_top_spacer1 = Control.new()
	_top_spacer1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_spacer1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row1.add_child(_top_spacer1)

	_top_spacer2 = Control.new()
	_top_spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_spacer2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row2.add_child(_top_spacer2)

	_lbl_perf = _make_pill(_top_row1, "60 FPS | --", Color("#86efac"))
	_pill_panel(_lbl_perf).visible = (OS.get_environment("CLAW_SHOW_PERF") == "1")

	_btn_mod_shop = Button.new()
	_btn_mod_shop.text = "부품 상점"
	_btn_mod_shop.icon = UiThemeKit.load_tex("icon_gear_wrench.png")
	_btn_mod_shop.expand_icon = true
	_btn_mod_shop.add_theme_constant_override("icon_max_width", 18)
	_btn_mod_shop.add_theme_constant_override("h_separation", 6)
	_btn_mod_shop.custom_minimum_size = Vector2(122, 38)
	UiThemeKit.style_button_plated(_btn_mod_shop, "btn_dark_brass.png", Color("#fff2d6"), 14, 16.0, 6.0, 18.0, 8.0)
	_btn_mod_shop.pressed.connect(func():
		if TutorialManager.allows_hud_action("mod_shop"):
			_mod_modal.open_modal()
	)
	_top_row1.add_child(_btn_mod_shop)

	_btn_mute = Button.new()
	_btn_mute.text = "소리켬" if AudioManager.muted else "음소거"
	_btn_mute.icon = UiThemeKit.load_v2_tex("icon_sound_off.png" if AudioManager.muted else "icon_sound_on.png")
	_btn_mute.expand_icon = true
	_btn_mute.add_theme_constant_override("icon_max_width", 18)
	_btn_mute.add_theme_constant_override("h_separation", 5)
	_btn_mute.custom_minimum_size = Vector2(96, 38)
	UiThemeKit.style_button_plated(_btn_mute, "btn_dark_brass.png", Color("#f5e8cc"), 13, 14.0, 6.0, 18.0, 8.0)
	_btn_mute.pressed.connect(func():
		var m := AudioManager.toggle_mute()
		_btn_mute.text = "소리켬" if m else "음소거"
		_btn_mute.icon = UiThemeKit.load_v2_tex("icon_sound_off.png" if m else "icon_sound_on.png")
	)
	_top_row1.add_child(_btn_mute)

	_btn_settings = Button.new()
	_btn_settings.text = "설정"
	_btn_settings.icon = UiThemeKit.load_v2_tex("icon_settings_cog.png")
	_btn_settings.expand_icon = true
	_btn_settings.add_theme_constant_override("icon_max_width", 18)
	_btn_settings.add_theme_constant_override("h_separation", 5)
	_btn_settings.custom_minimum_size = Vector2(84, 38)
	UiThemeKit.style_button_plated(_btn_settings, "btn_dark_brass.png", Color("#f5e8cc"), 13, 14.0, 6.0, 18.0, 8.0)
	_btn_settings.pressed.connect(func():
		if _settings_popup != null:
			_settings_popup.visible = not _settings_popup.visible
			if _settings_popup.visible:
				move_child(_settings_popup, get_child_count() - 1)
				_refresh_settings_labels()
				UiThemeKit.animate_modal_open(_settings_popup)
				if _btn_set_shake != null:
					_btn_set_shake.grab_focus()
	)
	_top_row1.add_child(_btn_settings)
	_build_settings_popup()


func _build_side_panel() -> void:
	var panel := PanelContainer.new()
	_side_panel = panel
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_END
	panel.offset_left = -258
	panel.offset_right = -12
	panel.offset_top = 58
	panel.offset_bottom = 58
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	UiThemeKit.apply_atelier_panel(panel, 12.0, 10.0)
	add_child(panel)

	var side_v := VBoxContainer.new()
	side_v.add_theme_constant_override("separation", 5)
	side_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(side_v)

	_lbl_synergy = Label.new()
	_lbl_synergy.add_theme_font_size_override("font_size", 13)
	_lbl_synergy.add_theme_color_override("font_color", Color("#fbf0d6"))
	_lbl_synergy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_synergy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_v.add_child(_lbl_synergy)

	_fever_bar = ProgressBar.new()
	_fever_bar.min_value = 0.0
	_fever_bar.max_value = 100.0
	_fever_bar.value = 0.0
	_fever_bar.show_percentage = false
	_fever_bar.custom_minimum_size = Vector2(0, 10)
	_fever_bar.visible = false
	UiThemeKit.style_progress_bar(_fever_bar, Color("#1a1018"), Color("#e879f9"), 999)
	side_v.add_child(_fever_bar)

	_syn_help_btn = Button.new()
	_syn_help_btn.text = "시너지·유물 (0) ?"
	_syn_help_btn.custom_minimum_size = Vector2(0, 32)
	UiThemeKit.style_button_dark(_syn_help_btn, 12, 8.0, 4.0)
	_syn_help_btn.visible = false
	_syn_help_btn.pressed.connect(func():
		if _syn_help_popup != null:
			_refresh_syn_and_relic_popup()
			_syn_help_popup.visible = not _syn_help_popup.visible
			if _syn_help_popup.visible:
				UiThemeKit.animate_modal_open(_syn_help_popup)
	)
	side_v.add_child(_syn_help_btn)

	_slice2_row = HBoxContainer.new()
	_slice2_row.add_theme_constant_override("separation", 4)
	_slice2_row.visible = false
	side_v.add_child(_slice2_row)

	_btn_reroll = Button.new()
	_btn_reroll.text = "리롤 4G"
	_btn_reroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_reroll.custom_minimum_size = Vector2(0, 34)
	_btn_reroll.add_theme_font_size_override("font_size", 13)
	_btn_reroll.pressed.connect(func():
		if _current_phase == "CLAW" and not _claw_busy:
			RunState.reroll_claw_capsules()
	)
	_slice2_row.add_child(_btn_reroll)

	_btn_extra_grab = Button.new()
	_btn_extra_grab.text = "+1뽑 6G"
	_btn_extra_grab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_extra_grab.custom_minimum_size = Vector2(0, 34)
	_btn_extra_grab.add_theme_font_size_override("font_size", 13)
	_btn_extra_grab.pressed.connect(func():
		if _current_phase == "CLAW" and not _claw_busy:
			RunState.buy_extra_claw_grab()
	)
	_slice2_row.add_child(_btn_extra_grab)

	_btn_slot_up = Button.new()
	_btn_slot_up.text = "슬롯+1 (12G)"
	_btn_slot_up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_slot_up.custom_minimum_size = Vector2(0, 34)
	_btn_slot_up.add_theme_font_size_override("font_size", 13)
	_btn_slot_up.pressed.connect(func():
		RunState.buy_deploy_slot()
	)
	_slice2_row.add_child(_btn_slot_up)

	_btn_run_map = Button.new()
	_btn_run_map.text = "경로 맵"
	_btn_run_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_run_map.custom_minimum_size = Vector2(0, 34)
	_btn_run_map.add_theme_font_size_override("font_size", 13)
	_btn_run_map.pressed.connect(func():
		if _unit_inspect_card != null:
			_unit_inspect_card.visible = false
		if _map_modal != null:
			_map_modal.open_modal()
	)
	_slice2_row.add_child(_btn_run_map)

	_btn_forge_toggle = Button.new()
	_btn_forge_toggle.text = "대장간 · 모루 ▾"
	_btn_forge_toggle.custom_minimum_size = Vector2(0, 30)
	_btn_forge_toggle.visible = false
	UiThemeKit.style_button_quiet(_btn_forge_toggle, 13, 8.0, 4.0)
	_btn_forge_toggle.pressed.connect(func():
		_forge_expanded = not _forge_expanded
		AudioManager.play_combat_sfx("ui_click")
		_refresh_labels()
	)
	side_v.add_child(_btn_forge_toggle)

	_forge_row = HBoxContainer.new()
	_forge_row.add_theme_constant_override("separation", 4)
	_forge_row.visible = false
	side_v.add_child(_forge_row)

	_btn_forge_amp = Button.new()
	_btn_forge_amp.text = "특훈 18G"
	_btn_forge_amp.tooltip_text = "황금 대장간: 주력 영웅 XP+22 · ATK+4 · HP+20 (3★ 진화 가속)"
	_btn_forge_amp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_forge_amp.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(_btn_forge_amp, 12, 6.0, 5.0)
	_btn_forge_amp.pressed.connect(func():
		if _current_phase == "PREP" and RunState.buy_forge_amp():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	_forge_row.add_child(_btn_forge_amp)

	_btn_forge_imp = Button.new()
	_btn_forge_imp.text = "각인 14G"
	_btn_forge_imp.tooltip_text = "황금 대장간: 주력 영웅에게 미보유 전투 각인 1종 즉시 부여"
	_btn_forge_imp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_forge_imp.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(_btn_forge_imp, 12, 6.0, 5.0)
	_btn_forge_imp.pressed.connect(func():
		if _current_phase == "PREP" and RunState.buy_forge_imprint():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	_forge_row.add_child(_btn_forge_imp)

	_btn_forge_emb = Button.new()
	_btn_forge_emb.text = "엠블럼 26G"
	_btn_forge_emb.tooltip_text = "황금 대장간(런당 1회): 핵심 시너지 +1 영구 토큰 획득"
	_btn_forge_emb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_forge_emb.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(_btn_forge_emb, 12, 6.0, 5.0)
	_btn_forge_emb.pressed.connect(func():
		if _current_phase == "PREP" and RunState.buy_forge_emblem():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	_forge_row.add_child(_btn_forge_emb)

	_anvil_row = HBoxContainer.new()
	_anvil_row.add_theme_constant_override("separation", 4)
	_anvil_row.visible = false
	side_v.add_child(_anvil_row)

	_btn_anvil_relic = Button.new()
	_btn_anvil_relic.text = "모루 유물 25G"
	_btn_anvil_relic.tooltip_text = "황금 모루: 유물 3지선다 단조 (전 유물 보유 시 아군 전원 ATK+5 · HP+25)"
	_btn_anvil_relic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_anvil_relic.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(_btn_anvil_relic, 12, 6.0, 5.0)
	_btn_anvil_relic.pressed.connect(func():
		if _current_phase == "PREP" and RunState.buy_anvil_relic():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	_anvil_row.add_child(_btn_anvil_relic)

	_btn_anvil_graft = Button.new()
	_btn_anvil_graft.text = "각인 이식 35G"
	_btn_anvil_graft.tooltip_text = "황금 모루: 주력 영웅 각인 이식 + 영구 ATK+6 · HP+30"
	_btn_anvil_graft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_anvil_graft.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(_btn_anvil_graft, 12, 6.0, 5.0)
	_btn_anvil_graft.pressed.connect(func():
		if _current_phase == "PREP" and RunState.buy_anvil_graft():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	_anvil_row.add_child(_btn_anvil_graft)

	_btn_anvil_crown = Button.new()
	_btn_anvil_crown.text = "크라운 60G"
	_btn_anvil_crown.tooltip_text = "황금 모루(런당 1회): 주력 영웅 즉시 +1★ 승급 (3★은 초월 ATK+12 · HP+65)"
	_btn_anvil_crown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_anvil_crown.custom_minimum_size = Vector2(0, 34)
	UiThemeKit.style_button_dark(_btn_anvil_crown, 12, 6.0, 5.0)
	_btn_anvil_crown.pressed.connect(func():
		if _current_phase == "PREP" and RunState.buy_anvil_crown():
			AudioManager.play_combat_sfx("anvil_strike")
	)
	_anvil_row.add_child(_btn_anvil_crown)

	_syn_help_popup = PanelContainer.new()
	_syn_help_popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_syn_help_popup.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_syn_help_popup.grow_vertical = Control.GROW_DIRECTION_END
	_syn_help_popup.offset_left = -280
	_syn_help_popup.offset_right = -12
	_syn_help_popup.offset_top = 186
	_syn_help_popup.offset_bottom = 186
	_syn_help_popup.visible = false
	UiThemeKit.apply_modal_frame(_syn_help_popup, 14.0, 12.0)
	_lbl_syn_help = Label.new()
	_lbl_syn_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_syn_help.custom_minimum_size = Vector2(288, 0)
	_lbl_syn_help.add_theme_font_size_override("font_size", 12)
	_lbl_syn_help.add_theme_color_override("font_color", Color("#f5efe2"))
	_syn_help_popup.add_child(_lbl_syn_help)
	_refresh_syn_and_relic_popup()
	add_child(_syn_help_popup)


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
	var margin := MarginContainer.new()
	_bottom_margin = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	margin.offset_top = -104
	margin.offset_bottom = 0
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	# Touch D-Pad for phone testing
	_dpad_box = GridContainer.new()
	_dpad_box.columns = 3
	_dpad_box.add_theme_constant_override("h_separation", 4)
	_dpad_box.add_theme_constant_override("v_separation", 4)
	row.add_child(_dpad_box)
	_dpad_box.add_child(Control.new())
	_add_dir_btn("▲", "U")
	_dpad_box.add_child(Control.new())
	_add_dir_btn("◀", "L")
	_add_dir_btn("▼", "D")
	_add_dir_btn("▶", "R")

	# Phase switcher (4x1 on desktop, crisp 2x2 grid on mobile portrait)
	_phase_grid = GridContainer.new()
	_phase_grid.columns = 4
	_phase_grid.add_theme_constant_override("h_separation", 6)
	_phase_grid.add_theme_constant_override("v_separation", 6)
	_phase_grid.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(_phase_grid)
	var phases := [["CLAW", "1:뽑기"], ["PUSHER", "2:푸셔"], ["PREP", "3:배치"], ["BATTLE", "4:전투"]]
	for p in phases:
		var b := Button.new()
		b.text = p[1]
		b.custom_minimum_size = Vector2(76, 48)
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		b.pressed.connect(func():
			if _current_phase == "CLAW" and _claw_busy:
				return
			if TutorialManager.allows_hud_action("phase"):
				EventBus.phase_requested.emit(p[0])
		)
		_phase_grid.add_child(b)
		_phase_btns[p[0]] = b
	_apply_dev_phase_shortcuts()

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	_util_box = BoxContainer.new()
	_util_box.vertical = false
	_util_box.add_theme_constant_override("separation", 10)
	_util_box.size_flags_vertical = Control.SIZE_SHRINK_END
	_util_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_util_box)

	_btn_shake = Button.new()
	_btn_shake.text = "흔들기 (R)"
	_btn_shake.custom_minimum_size = Vector2(96, 48)
	UiThemeKit.style_button_dark(_btn_shake, 14, 12.0, 7.0)
	_btn_shake.pressed.connect(func():
		if TutorialManager.allows_hud_action("shake"):
			EventBus.claw_shake_requested.emit()
	)
	_util_box.add_child(_btn_shake)

	_btn_side = Button.new()
	_btn_side.text = "시점: 정면"
	_btn_side.custom_minimum_size = Vector2(104, 48)
	UiThemeKit.style_button_dark(_btn_side, 14, 12.0, 7.0)
	_btn_side.pressed.connect(func():
		if TutorialManager.allows_hud_action("side"):
			side_view_toggled.emit(_cam_mode == 0)
	)
	_util_box.add_child(_btn_side)

	_speed_mult = SaveManager.get_battle_speed_mult()
	_btn_speed = Button.new()
	_btn_speed.text = "%dx 배속" % int(_speed_mult)
	_btn_speed.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn_speed.icon = UiThemeKit.load_v2_tex("icon_speed_x2.png")
	_btn_speed.expand_icon = true
	_btn_speed.add_theme_constant_override("icon_max_width", 20)
	_btn_speed.add_theme_constant_override("h_separation", 6)
	_btn_speed.custom_minimum_size = Vector2(122, 48)
	UiThemeKit.style_button_plated(_btn_speed, "btn_cta_gold.png", Color("#1a1006"), 14, 16.0, 8.0, 18.0, 8.0)
	_btn_speed.pressed.connect(func():
		_speed_mult = 2.0 if _speed_mult < 1.5 else (3.0 if _speed_mult < 2.5 else 1.0)
		_btn_speed.text = "%dx 배속" % int(_speed_mult)
		SaveManager.set_battle_speed_mult(_speed_mult)
		speed_toggled.emit(_speed_mult)
	)
	_util_box.add_child(_btn_speed)

	_btn_next_wave = Button.new()
	_btn_next_wave.text = "다음 웨이브"
	_btn_next_wave.custom_minimum_size = Vector2(124, 52)
	UiThemeKit.style_button_plated(_btn_next_wave, "btn_cta_sapphire.png", Color("#eef9ff"), 15, 16.0, 8.0, 18.0, 8.0)
	_btn_next_wave.visible = false
	_btn_next_wave.pressed.connect(func():
		if TutorialManager.allows_hud_action("next_wave"):
			if TutorialManager.is_run_active():
				TutorialManager.on_step_action_done()
			next_wave_pressed.emit()
	)
	_util_box.add_child(_btn_next_wave)

	_btn_action = Button.new()
	_btn_action.text = "DROP!"
	_btn_action.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn_action.icon = UiThemeKit.load_v2_tex("icon_claw_drop.png")
	_btn_action.expand_icon = true
	_btn_action.add_theme_constant_override("icon_max_width", 26)
	_btn_action.add_theme_constant_override("h_separation", 8)
	_btn_action.custom_minimum_size = Vector2(148, 56)
	UiThemeKit.style_button_cta(_btn_action, 18, 18.0, 10.0)
	_btn_action.pressed.connect(_on_action_pressed)
	row.add_child(_btn_action)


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
	if _unit_inspect_card != null and new_phase != "PREP":
		_unit_inspect_card.visible = false
	if _dps_panel != null:
		_dps_panel.visible = (new_phase == "BATTLE") and not TutorialManager.is_run_active()
		if new_phase != "BATTLE" and _lbl_dps != null:
			_lbl_dps.text = "실시간 DPS\n전투 대기 중..."
	if _team_mana_panel != null:
		if new_phase != "BATTLE" or not GameCatalog.feature_enabled("skills"):
			_team_mana_panel.visible = false
			_clear_team_mana_slots()
	if _btn_action != null:
		var allow_smash_ui: bool = GameCatalog.feature_enabled("smash_orbs") and (not GameCatalog.CORE_ONLY_MODE or (RunState.wave >= 3 and not TutorialManager.is_run_active()))
		_btn_action.visible = (new_phase != "BATTLE") or allow_smash_ui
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
	_refresh_labels()
	sync_tutorial_locks()


func _has_active_reward_modal() -> bool:
	return (
		(_relic_modal != null and _relic_modal.visible)
		or (_claw_part_modal != null and _claw_part_modal.visible)
		or (_evolution_modal != null and _evolution_modal.visible)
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
	return false


func _enqueue_or_open_modal(entry: Dictionary) -> void:
	var mk := String(entry.get("kind", ""))
	if mk == "evolution" and not GameCatalog.feature_enabled("evolution_branch"):
		return
	if mk == "relic" and not GameCatalog.feature_enabled("relics"):
		return
	if mk == "claw_part" and not GameCatalog.feature_enabled("mod_shop"):
		return
	var kind := String(entry.get("kind", ""))
	if kind == "claw_part":
		if _claw_part_modal != null and _claw_part_modal.visible:
			return
		for q in _modal_queue:
			if String(q.get("kind", "")) == "claw_part":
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
	_lbl_gold.text = ("%dG (+%d이자)" % [RunState.gold, int_g]) if (int_g > 0 and not TutorialManager.is_run_active()) else ("%dG" % RunState.gold)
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
		if not GameCatalog.feature_enabled("smash_orbs") or (GameCatalog.CORE_ONLY_MODE and (RunState.wave < 3 or TutorialManager.is_run_active())):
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
		_fever_bar.visible = GameCatalog.feature_enabled("smash_orbs") and (not GameCatalog.CORE_ONLY_MODE or (RunState.wave >= 3 and not TutorialManager.is_run_active())) and (_current_phase in ["PUSHER", "BATTLE"])
		_fever_bar.value = clampf(RunState.fever_gauge * 100.0, 0.0, 100.0)
	var show_s2 := (not TutorialManager.is_run_active()) and (_current_phase in ["CLAW", "PREP"])
	if _slice2_row != null:
		_slice2_row.visible = show_s2
		if show_s2:
			var rr_cost := RunState.get_claw_reroll_cost()
			_btn_reroll.visible = (_current_phase == "CLAW")
			_btn_reroll.text = "리롤 %dG" % rr_cost
			_btn_reroll.disabled = _claw_busy or RunState.gold < rr_cost
			if _btn_extra_grab != null:
				var eg_cost := RunState.get_claw_extra_grab_cost()
				_btn_extra_grab.visible = (_current_phase == "CLAW")
				_btn_extra_grab.text = "+1뽑 %dG" % eg_cost
				_btn_extra_grab.disabled = _claw_busy or RunState.gold < eg_cost
			var sl_cost := RunState.get_next_deploy_slot_cost()
			_btn_slot_up.visible = (_current_phase == "PREP")
			_btn_slot_up.text = ("슬롯+1 (%dG)" % sl_cost) if sl_cost >= 0 else "슬롯 MAX"
			_btn_slot_up.disabled = sl_cost < 0 or RunState.gold < sl_cost
			_btn_run_map.visible = GameCatalog.feature_enabled("run_map") and (RunState.wave >= 3 or not GameCatalog.CORE_ONLY_MODE)
			var nd_name := String(GameCatalog.RUN_NODE_TYPES.get(RunState.current_node_type, {}).get("name", "표준"))
			_btn_run_map.text = "%d막·%s" % [RunState.get_current_act(), nd_name.substr(0, 3)]
	var can_forge := GameCatalog.feature_enabled("forge_anvil") and (not TutorialManager.is_run_active()) and (_current_phase == "PREP") and (RunState.wave >= 2 or RunState.gold >= 25 or not GameCatalog.CORE_ONLY_MODE)
	if not can_forge:
		_forge_expanded = false
	if _btn_forge_toggle != null:
		_btn_forge_toggle.visible = can_forge
		_btn_forge_toggle.text = "대장간 · 모루 ▴" if _forge_expanded else "대장간 · 모루 ▾"
	if _forge_row != null:
		var show_forge := can_forge and _forge_expanded
		_forge_row.visible = show_forge
		if show_forge:
			_btn_forge_amp.disabled = RunState.gold < GameCatalog.FORGE_AMP_COST or RunState.roster.is_empty()
			_btn_forge_imp.disabled = RunState.gold < GameCatalog.FORGE_IMPRINT_COST or RunState.roster.is_empty()
			var emb_used := RunState.forge_emblems.size() >= 1
			_btn_forge_emb.text = "엠블럼 완료" if emb_used else ("엠블럼 %dG" % GameCatalog.FORGE_EMBLEM_COST)
			_btn_forge_emb.disabled = emb_used or RunState.gold < GameCatalog.FORGE_EMBLEM_COST
	if _anvil_row != null:
		var show_anvil := can_forge and _forge_expanded
		_anvil_row.visible = show_anvil
		if show_anvil:
			_btn_anvil_relic.disabled = RunState.gold < RunState.ANVIL_RELIC_COST
			_btn_anvil_graft.disabled = RunState.gold < RunState.ANVIL_GRAFT_COST or RunState.roster.is_empty()
			var crown_used := RunState.anvil_crown_used
			_btn_anvil_crown.text = "크라운 완료" if crown_used else ("크라운 %dG" % RunState.ANVIL_CROWN_COST)
			_btn_anvil_crown.disabled = crown_used or RunState.gold < RunState.ANVIL_CROWN_COST or RunState.roster.is_empty()
	if _syn_help_btn != null:
		_syn_help_btn.visible = GameCatalog.feature_enabled("synergies") and (_current_phase in ["PREP", "BATTLE"]) and not TutorialManager.is_run_active()
		_syn_help_btn.text = "시너지·유물 (%d) ?" % RunState.relics.size()
		if _syn_help_popup != null and _syn_help_popup.visible:
			_refresh_syn_and_relic_popup()
	if _synergy_rail != null:
		if not GameCatalog.feature_enabled("synergies"):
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
				_lbl_synergy.text = "배치 %d/%d · 대기석 %d/%d" % [RunState.get_deployed_units().size(), RunState.max_deploy_slots, RunState.get_bench_units().size(), RunState.MAX_BENCH_SLOTS]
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


func _on_run_over_summary(victory: bool) -> void:
	if _run_over_modal == null:
		return
	_modal_queue.clear()
	_sync_blocking_modal_state()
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

	if _top_row1 != null and _top_row2 != null:
		var perf_pill := _pill_panel(_lbl_perf)
		var grabs_pill := _pill_panel(_lbl_grabs)
		if is_p:
			_top_row2.visible = true
			_top_spacer1.visible = false
			_reparent_keep_order(grabs_pill, _top_row1)
			_reparent_keep_order(_timer_pill, _top_row2)
			_reparent_keep_order(_top_spacer2, _top_row2)
			_reparent_keep_order(perf_pill, _top_row2)
			_reparent_keep_order(_btn_mod_shop, _top_row2)
			_reparent_keep_order(_btn_mute, _top_row2)
			_reparent_keep_order(_btn_settings, _top_row2)
		else:
			# Desktop: keep top-left pills in 2 compact rows completely clear of the center CLAWMANCER marquee!
			_top_row2.visible = true
			_top_spacer1.visible = true
			_reparent_keep_order(_top_spacer1, _top_row1)
			_reparent_keep_order(perf_pill, _top_row1)
			_reparent_keep_order(_btn_mod_shop, _top_row1)
			_reparent_keep_order(_btn_mute, _top_row1)
			_reparent_keep_order(_btn_settings, _top_row1)
			_reparent_keep_order(grabs_pill, _top_row2)
			_reparent_keep_order(_timer_pill, _top_row2)
			_reparent_keep_order(_top_spacer2, _top_row2)

	var safe := DisplayServer.get_display_safe_area()
	var win_sz := Vector2(DisplayServer.window_get_size())
	var vp_sz := get_viewport_rect().size
	var safe_top := 12
	var safe_bottom := 12
	var safe_left := 16
	var safe_right := 16
	if safe.size.x > 0 and safe.size.y > 0 and win_sz.x > 0.0 and win_sz.y > 0.0:
		var sy := vp_sz.y / win_sz.y
		var sx := vp_sz.x / win_sz.x
		safe_top = maxi(12, int(roundf(float(safe.position.y) * sy)) + 6)
		safe_bottom = maxi(12, int(roundf((win_sz.y - float(safe.end.y)) * sy)) + 8)
		safe_left = maxi(14, int(roundf(float(safe.position.x) * sx)) + 8)
		safe_right = maxi(14, int(roundf((win_sz.x - float(safe.end.x)) * sx)) + 8)
	if _top_margin_box != null:
		_top_margin_box.add_theme_constant_override("margin_top", safe_top)
		_top_margin_box.add_theme_constant_override("margin_left", safe_left)
		_top_margin_box.add_theme_constant_override("margin_right", safe_right)
	if _bottom_margin != null:
		_bottom_margin.add_theme_constant_override("margin_bottom", safe_bottom)
		_bottom_margin.add_theme_constant_override("margin_left", safe_left)
		_bottom_margin.add_theme_constant_override("margin_right", safe_right)

	var pill_fs := int(roundf(25.0 * k)) if is_p else 13
	for lbl in [_lbl_gold, _lbl_hp, _lbl_wave, _lbl_grabs, _lbl_timer, _lbl_perf]:
		if lbl != null:
			lbl.add_theme_font_size_override("font_size", pill_fs)
	if _btn_mod_shop != null:
		_btn_mod_shop.custom_minimum_size = Vector2(216.0 * k, 58.0 * k) if is_p else Vector2(118, 38)
		_btn_mod_shop.add_theme_font_size_override("font_size", int(roundf(23.0 * k)) if is_p else 14)
		_btn_mod_shop.add_theme_constant_override("icon_max_width", int(roundf(26.0 * k)) if is_p else 18)
	if _btn_mute != null:
		_btn_mute.custom_minimum_size = Vector2(154.0 * k, 58.0 * k) if is_p else Vector2(92, 38)
		_btn_mute.add_theme_font_size_override("font_size", int(roundf(23.0 * k)) if is_p else 13)
		_btn_mute.add_theme_constant_override("icon_max_width", int(roundf(24.0 * k)) if is_p else 18)
	if _btn_settings != null:
		_btn_settings.custom_minimum_size = Vector2(134.0 * k, 58.0 * k) if is_p else Vector2(82, 38)
		_btn_settings.add_theme_font_size_override("font_size", int(roundf(23.0 * k)) if is_p else 13)
		_btn_settings.add_theme_constant_override("icon_max_width", int(roundf(24.0 * k)) if is_p else 18)
	if _settings_popup != null:
		var set_btns: Array = [_btn_set_shake, _btn_set_flash, _btn_set_bgm, _btn_set_sfx, _btn_set_asc, _btn_set_resume, _btn_set_daily, _btn_set_help, _btn_set_title, _btn_set_close]
		if is_p:
			var sw := minf(sz.x * 0.84, 960.0 * k)
			_settings_popup.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			_settings_popup.grow_horizontal = Control.GROW_DIRECTION_BOTH
			_settings_popup.grow_vertical = Control.GROW_DIRECTION_BOTH
			_settings_popup.custom_minimum_size = Vector2(sw, 0)
			_settings_popup.offset_left = -sw * 0.5
			_settings_popup.offset_right = sw * 0.5
			if _lbl_set_title != null:
				_lbl_set_title.add_theme_font_size_override("font_size", int(roundf(28.0 * k)))
			if _lbl_set_asc_desc != null:
				_lbl_set_asc_desc.custom_minimum_size = Vector2(sw - 96.0 * k, 0)
				_lbl_set_asc_desc.add_theme_font_size_override("font_size", int(roundf(21.0 * k)))
			for sb in set_btns:
				if sb != null:
					(sb as Button).custom_minimum_size = Vector2(sw - 96.0 * k, 70.0 * k)
					(sb as Button).add_theme_font_size_override("font_size", int(roundf(24.0 * k)))
		else:
			_settings_popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			_settings_popup.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			_settings_popup.grow_vertical = Control.GROW_DIRECTION_END
			_settings_popup.custom_minimum_size = Vector2(256, 0)
			_settings_popup.offset_left = -256
			_settings_popup.offset_right = -12
			_settings_popup.offset_top = 54
			_settings_popup.offset_bottom = 54
			if _lbl_set_title != null:
				_lbl_set_title.add_theme_font_size_override("font_size", 14)
			if _lbl_set_asc_desc != null:
				_lbl_set_asc_desc.custom_minimum_size = Vector2(220, 0)
				_lbl_set_asc_desc.add_theme_font_size_override("font_size", 12)
			for sb in set_btns:
				if sb != null:
					(sb as Button).custom_minimum_size = Vector2(220, 34)
					(sb as Button).add_theme_font_size_override("font_size", 13)
	if _side_panel != null and _lbl_synergy != null:
		var base_side_top := (int(roundf(492.0 * k)) if _current_phase == "CLAW" else int(roundf(138.0 * k))) if is_p else (62 if _current_phase == "PUSHER" else 58)
		var final_side_top := maxi(base_side_top, int(roundf(_tutorial_banner_clearance_y)))
		_side_panel.offset_left = -int(roundf(470.0 * k)) if is_p else -240
		_side_panel.offset_top = final_side_top
		_side_panel.offset_bottom = final_side_top
		_lbl_synergy.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_p else 14)
		_lbl_synergy.add_theme_color_override("font_outline_color", Color("#120a06"))
		_lbl_synergy.add_theme_constant_override("outline_size", 2)
		if _syn_help_popup != null:
			_syn_help_popup.offset_left = -int(roundf(540.0 * k)) if is_p else -328
			_syn_help_popup.offset_top = final_side_top + (int(roundf(220.0 * k)) if is_p else 144)
			_syn_help_popup.offset_bottom = _syn_help_popup.offset_top
			if _lbl_syn_help != null:
				_lbl_syn_help.custom_minimum_size = Vector2(500.0 * k, 0) if is_p else Vector2(296, 0)
				_lbl_syn_help.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_p else 13)
				_lbl_syn_help.add_theme_color_override("font_outline_color", Color("#120a06"))
				_lbl_syn_help.add_theme_constant_override("outline_size", 1)
		var chip_pad_h := float(int(roundf(10.0 * k)) if is_p else 7)
		var chip_pad_v := float(int(roundf(7.0 * k)) if is_p else 5)
		var chip_sb := UiThemeKit.flat_box(Color("#241710f0"), Color("#b8893c"), 1, 7, chip_pad_h, chip_pad_v, 2)
		var chip_hov := UiThemeKit.flat_box(Color("#362318f8"), Color("#e5be62"), 1, 7, chip_pad_h, chip_pad_v, 2)
		var chip_prs := UiThemeKit.flat_box(Color("#19100bf5"), Color("#fde047"), 1, 7, chip_pad_h, chip_pad_v, 1)
		var chip_foc := UiThemeKit.focus_ring_box(chip_pad_h, chip_pad_v, 7)
		var chip_dis := UiThemeKit.flat_box(Color("#1a120dc0"), Color("#5c4a38"), 1, 7, chip_pad_h, chip_pad_v, 0)
		var chip_fs := int(roundf(21.0 * k)) if is_p else 12
		var chip_h := 40.0 * k if is_p else 30.0
		for s2b in [_syn_help_btn, _btn_reroll, _btn_extra_grab, _btn_slot_up, _btn_run_map, _btn_forge_toggle, _btn_forge_amp, _btn_forge_imp, _btn_forge_emb, _btn_anvil_relic, _btn_anvil_graft, _btn_anvil_crown]:
			if s2b != null:
				s2b.add_theme_stylebox_override("normal", chip_sb)
				s2b.add_theme_stylebox_override("hover", chip_hov)
				s2b.add_theme_stylebox_override("pressed", chip_prs)
				s2b.add_theme_stylebox_override("focus", chip_foc)
				s2b.add_theme_stylebox_override("disabled", chip_dis)
				s2b.add_theme_color_override("font_color", Color("#fff6e0"))
				s2b.add_theme_color_override("font_hover_color", Color("#ffffff"))
				s2b.add_theme_color_override("font_pressed_color", Color("#fde047"))
				s2b.add_theme_color_override("font_focus_color", Color("#ffffff"))
				s2b.add_theme_color_override("font_disabled_color", Color("#8c7a66"))
				s2b.add_theme_color_override("font_outline_color", Color("#120a06"))
				s2b.add_theme_constant_override("outline_size", 2)
				s2b.add_theme_font_size_override("font_size", chip_fs)
				s2b.custom_minimum_size = Vector2(0, chip_h)
	if _bottom_margin != null:
		_bottom_margin.offset_top = -int(roundf(206.0 * k)) if is_p else -104
	if _util_box != null:
		_util_box.vertical = is_p
		_util_box.add_theme_constant_override("separation", int(roundf(8.0 * k)) if is_p else 10)
	var dsz := Vector2(92.0 * k, 84.0 * k) if is_p else Vector2(44, 42)
	for c in _dpad_box.get_children():
		if c is Button:
			var btn := c as Button
			btn.custom_minimum_size = dsz
			btn.add_theme_font_size_override("font_size", int(roundf(34.0 * k)) if is_p else 14)
	if _phase_grid != null:
		_phase_grid.columns = 2 if is_p else 4
	for b in _phase_btns.values():
		var pb := b as Button
		pb.custom_minimum_size = Vector2(168.0 * k, 68.0 * k) if is_p else Vector2(76, 48)
		pb.size_flags_vertical = Control.SIZE_SHRINK_END
		pb.add_theme_font_size_override("font_size", int(roundf(22.0 * k)) if is_p else 14)
	var util_sz := Vector2(216.0 * k, 68.0 * k) if is_p else Vector2(104, 48)
	var util_fs := int(roundf(24.0 * k)) if is_p else 14
	if _btn_shake != null:
		_btn_shake.custom_minimum_size = util_sz if is_p else Vector2(96, 48)
		_btn_shake.add_theme_font_size_override("font_size", util_fs)
	if _btn_side != null:
		_btn_side.custom_minimum_size = util_sz
		_btn_side.add_theme_font_size_override("font_size", util_fs)
	if _btn_speed != null:
		_btn_speed.custom_minimum_size = Vector2(244.0 * k, 76.0 * k) if is_p else Vector2(122, 48)
		_btn_speed.add_theme_font_size_override("font_size", int(roundf(24.0 * k)) if is_p else 14)
		_btn_speed.add_theme_constant_override("icon_max_width", int(roundf(28.0 * k)) if is_p else 20)
	if _btn_next_wave != null:
		_btn_next_wave.custom_minimum_size = Vector2(230.0 * k, 74.0 * k) if is_p else Vector2(124, 52)
		_btn_next_wave.add_theme_font_size_override("font_size", util_fs if is_p else 15)
	if _btn_action != null:
		_btn_action.custom_minimum_size = Vector2(276.0 * k, 156.0 * k) if is_p else Vector2(148, 56)
		_btn_action.add_theme_font_size_override("font_size", int(roundf(32.0 * k)) if is_p else 18)
		_btn_action.add_theme_constant_override("icon_max_width", int(roundf(34.0 * k)) if is_p else 26)
	if _dps_panel != null:
		var dps_top := int(roundf(138.0 * k)) if is_p else 56
		_dps_panel.offset_top = dps_top
		_dps_panel.offset_bottom = dps_top
		_dps_panel.offset_right = int(roundf(430.0 * k)) if is_p else 252
		if _lbl_dps != null:
			_lbl_dps.add_theme_font_size_override("font_size", int(roundf(20.0 * k)) if is_p else 12)
	if _team_mana_panel != null:
		_team_mana_panel.offset_bottom = -int(roundf(192.0 * k)) if is_p else -64
		_team_mana_panel.offset_top = -int(roundf(336.0 * k)) if is_p else -140
		_rescale_team_mana_slots(is_p, k)
	if _boss_banner != null:
		var bw := 290 if is_p else 356
		var btop := int(roundf(120.0 * k)) if is_p else 58
		_boss_banner.offset_left = -bw * 0.5
		_boss_banner.offset_right = bw * 0.5
		_boss_banner.offset_top = btop
		_boss_banner.offset_bottom = btop
	if _combo_badge != null:
		var ctop := int(roundf(250.0 * k)) if is_p else 132
		_combo_badge.offset_top = ctop
		_combo_badge.offset_bottom = ctop
	if _toast_panel != null:
		_toast_panel.offset_top = int(roundf(456.0 * k)) if is_p else 58
		_toast_panel.offset_left = -int(roundf(540.0 * k)) if is_p else -260
		_toast_panel.offset_right = int(roundf(540.0 * k)) if is_p else 260
	if _lbl_toast != null:
		_lbl_toast.add_theme_font_size_override("font_size", int(roundf(30.0 * k)) if is_p else 16)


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
	_refresh_labels()


func _build_boss_banner() -> void:
	_boss_banner = PanelContainer.new()
	_boss_banner.name = "BossHudBanner"
	_boss_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_banner.offset_left = -178
	_boss_banner.offset_right = 178
	_boss_banner.offset_top = 58
	_boss_banner.offset_bottom = 58
	_boss_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_banner.visible = false
	UiThemeKit.apply_boss_bar_frame(_boss_banner)
	add_child(_boss_banner)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	_boss_banner.add_child(vb)

	_lbl_boss_name = Label.new()
	_lbl_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_boss_name.add_theme_font_size_override("font_size", 13)
	_lbl_boss_name.add_theme_color_override("font_color", Color("#ffe8c2"))
	_lbl_boss_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_lbl_boss_name)

	_bar_boss_hp = ProgressBar.new()
	_bar_boss_hp.custom_minimum_size = Vector2(0, 14)
	_bar_boss_hp.show_percentage = false
	_bar_boss_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiThemeKit.style_progress_bar(_bar_boss_hp, Color("#2c1215"), Color("#dc2626"), 4)
	vb.add_child(_bar_boss_hp)

	_bar_boss_poise = ProgressBar.new()
	_bar_boss_poise.custom_minimum_size = Vector2(0, 7)
	_bar_boss_poise.show_percentage = false
	_bar_boss_poise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiThemeKit.style_progress_bar(_bar_boss_poise, Color("#23190c"), Color("#f59e0b"), 3)
	vb.add_child(_bar_boss_poise)

	_lbl_boss_alert = Label.new()
	_lbl_boss_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_boss_alert.add_theme_font_size_override("font_size", 12)
	_lbl_boss_alert.add_theme_color_override("font_color", Color("#fbbf24"))
	_lbl_boss_alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_boss_alert.visible = false
	vb.add_child(_lbl_boss_alert)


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


func _build_settings_popup() -> void:
	_settings_popup = PanelContainer.new()
	_settings_popup.z_index = 40
	_settings_popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_settings_popup.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_settings_popup.grow_vertical = Control.GROW_DIRECTION_END
	_settings_popup.offset_left = -256
	_settings_popup.offset_right = -12
	_settings_popup.offset_top = 54
	_settings_popup.offset_bottom = 54
	_settings_popup.visible = false
	UiThemeKit.apply_modal_frame(_settings_popup, 16.0, 14.0)
	add_child(_settings_popup)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_settings_popup.add_child(vb)

	var hdr_panel := PanelContainer.new()
	hdr_panel.add_theme_stylebox_override("panel", UiThemeKit.flat_box(UiThemeKit.BG_CARD, UiThemeKit.BORDER_GOLD_SOFT, 1, 10, 10.0, 6.0, 0))
	vb.add_child(hdr_panel)

	_lbl_set_title = Label.new()
	_lbl_set_title.text = "설정 · 접근성 · 도전"
	_lbl_set_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_set_title.add_theme_font_size_override("font_size", 14)
	_lbl_set_title.add_theme_color_override("font_color", Color("#fff6d1"))
	_lbl_set_title.add_theme_color_override("font_outline_color", Color("#090d16"))
	_lbl_set_title.add_theme_constant_override("outline_size", 3)
	hdr_panel.add_child(_lbl_set_title)

	_btn_set_shake = Button.new()
	_btn_set_shake.custom_minimum_size = Vector2(220, 36)
	_btn_set_shake.pressed.connect(func():
		SaveManager.cycle_screen_shake()
		_refresh_settings_labels()
	)
	vb.add_child(_btn_set_shake)

	_btn_set_flash = Button.new()
	_btn_set_flash.custom_minimum_size = Vector2(220, 32)
	_btn_set_flash.pressed.connect(func():
		SaveManager.toggle_reduce_flashing()
		_refresh_settings_labels()
	)
	vb.add_child(_btn_set_flash)

	_btn_set_bgm = Button.new()
	_btn_set_bgm.custom_minimum_size = Vector2(220, 32)
	_btn_set_bgm.pressed.connect(func():
		SaveManager.cycle_bgm_volume()
		_refresh_settings_labels()
	)
	vb.add_child(_btn_set_bgm)

	_btn_set_sfx = Button.new()
	_btn_set_sfx.custom_minimum_size = Vector2(220, 32)
	_btn_set_sfx.pressed.connect(func():
		SaveManager.cycle_sfx_volume()
		_refresh_settings_labels()
	)
	vb.add_child(_btn_set_sfx)

	_btn_set_asc = Button.new()
	_btn_set_asc.custom_minimum_size = Vector2(220, 36)
	_btn_set_asc.pressed.connect(func():
		var max_u := clampi(int(SaveManager.meta.get("max_ascension_unlocked", 0)), 0, GameCatalog.MAX_ASCENSION)
		if max_u > 0:
			var cur := int(SaveManager.meta.get("selected_ascension", 0))
			SaveManager.set_selected_ascension((cur + 1) % (max_u + 1))
			_refresh_settings_labels()
	)
	vb.add_child(_btn_set_asc)

	_lbl_set_asc_desc = Label.new()
	_lbl_set_asc_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_set_asc_desc.custom_minimum_size = Vector2(220, 0)
	_lbl_set_asc_desc.add_theme_font_size_override("font_size", 12)
	_lbl_set_asc_desc.add_theme_color_override("font_color", Color("#fde68a"))
	vb.add_child(_lbl_set_asc_desc)

	_btn_set_resume = Button.new()
	_btn_set_resume.custom_minimum_size = Vector2(220, 36)
	_btn_set_resume.visible = false
	_btn_set_resume.pressed.connect(func():
		var snap := SaveManager.load_run_snapshot()
		if not snap.is_empty() and RunState.import_run_snapshot(snap):
			_settings_popup.visible = false
			EventBus.phase_requested.emit(String(snap.get("phase", "CLAW")))
			EventBus.toast_requested.emit("이전 런을 이어서 진행합니다!", Color("#34d399"))
	)
	vb.add_child(_btn_set_resume)

	_btn_set_daily = Button.new()
	_btn_set_daily.custom_minimum_size = Vector2(220, 36)
	_btn_set_daily.pressed.connect(func():
		_settings_popup.visible = false
		RunState.queue_next_run_options(int(SaveManager.meta.get("selected_ascension", 0)), true)
		run_restart_requested.emit()
	)
	vb.add_child(_btn_set_daily)

	_btn_set_help = Button.new()
	_btn_set_help.text = "도움말 다시 보기"
	_btn_set_help.custom_minimum_size = Vector2(220, 32)
	_btn_set_help.pressed.connect(func():
		_settings_popup.visible = false
		TutorialManager.replay_help()
	)
	vb.add_child(_btn_set_help)

	_btn_set_title = Button.new()
	_btn_set_title.text = "타이틀 화면"
	_btn_set_title.custom_minimum_size = Vector2(220, 32)
	_btn_set_title.pressed.connect(func():
		_settings_popup.visible = false
		open_title_hub()
	)
	vb.add_child(_btn_set_title)

	_btn_set_close = Button.new()
	_btn_set_close.text = "닫기 X"
	_btn_set_close.custom_minimum_size = Vector2(220, 34)
	UiThemeKit.style_button_quiet(_btn_set_close, 13, 10.0, 6.0)
	_btn_set_close.pressed.connect(func():
		_settings_popup.visible = false
	)
	vb.add_child(_btn_set_close)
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
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(204, 68)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var normal_sb := UiThemeKit.flat_box(UiThemeKit.BG_CARD, UiThemeKit.BORDER_GOLD, 2, 10, 8.0, 6.0, 6, 2.0)
	var flash_sb := UiThemeKit.flat_box(Color("#2a2216f5"), UiThemeKit.BORDER_FOCUS, 2, 10, 8.0, 5.0, 4)
	card.add_theme_stylebox_override("panel", normal_sb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(hb)

	var port_frame := PanelContainer.new()
	port_frame.custom_minimum_size = Vector2(50, 50)
	port_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_frame.add_theme_stylebox_override("panel", UiThemeKit.flat_box(Color("#120d0c"), Color("#c8a258"), 1, 6, 1.0, 1.0, 0))
	hb.add_child(port_frame)

	var port_tex := TextureRect.new()
	port_tex.custom_minimum_size = Vector2(46, 46)
	port_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	port_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_frame.add_child(port_tex)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	var lbl_name := Label.new()
	lbl_name.add_theme_font_size_override("font_size", 12)
	lbl_name.add_theme_color_override("font_color", Color("#fef3c7"))
	lbl_name.clip_text = true
	lbl_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lbl_name)

	var hp_bar := ProgressBar.new()
	hp_bar.min_value = 0.0
	hp_bar.max_value = 1.0
	hp_bar.value = 1.0
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(0, 6)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiThemeKit.style_progress_bar(hp_bar, Color("#271616"), Color("#22c55e"), 3)
	vb.add_child(hp_bar)

	var mana_bar := ProgressBar.new()
	mana_bar.min_value = 0.0
	mana_bar.max_value = 1.0
	mana_bar.value = 0.0
	mana_bar.show_percentage = false
	mana_bar.custom_minimum_size = Vector2(0, 8)
	mana_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mn_fill := UiThemeKit.style_progress_bar(mana_bar, Color("#101b29"), Color("#38bdf8"), 3)
	vb.add_child(mana_bar)

	var lbl_skill := Label.new()
	lbl_skill.add_theme_font_size_override("font_size", 12)
	lbl_skill.add_theme_color_override("font_color", Color("#93c5fd"))
	lbl_skill.clip_text = true
	lbl_skill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lbl_skill)

	_team_mana_row.add_child(card)
	var slot := {
		"uid": uid,
		"id": "",
		"card": card,
		"port_frame": port_frame,
		"normal_sb": normal_sb,
		"flash_sb": flash_sb,
		"lbl_name": lbl_name,
		"hp_bar": hp_bar,
		"mana_bar": mana_bar,
		"mana_fill": mn_fill,
		"lbl_skill": lbl_skill,
		"portrait": port_tex,
	}
	_team_mana_slots[uid] = slot
	var vp_x := get_viewport_rect().size.x if get_viewport() != null else 1280.0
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
	_team_mana_panel.visible = true


func _on_battle_dps_updated(rows: Array) -> void:
	if _dps_panel == null or _lbl_dps == null:
		return
	if _current_phase != "BATTLE" or TutorialManager.is_run_active():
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
	_lbl_summary = Label.new()
	_lbl_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_summary.add_theme_font_size_override("font_size", 13)
	_lbl_summary.add_theme_color_override("font_color", Color("#fff6e0"))
	_lbl_summary.add_theme_color_override("font_outline_color", Color("#120a06"))
	_lbl_summary.add_theme_constant_override("outline_size", 2)
	_summary_panel.add_child(_lbl_summary)


func show_battle_summary(summary: Dictionary) -> void:
	if _summary_panel == null or _lbl_summary == null or summary.is_empty():
		return
	var vic := bool(summary.get("victory", false))
	var dur := float(summary.get("duration", 0.0))
	var hdr := "★ 승리! (%.1f초)" % dur if vic else "◆ 패배... (%.1f초)" % dur
	var body := "%s\nMVP 딜러: %s (%d)\nMVP 탱커: %s (피격 %d)" % [
		hdr,
		String(summary.get("mvp_dealer_name", "-")),
		int(summary.get("mvp_dealer_dmg", 0)),
		String(summary.get("mvp_tank_name", "-")),
		int(summary.get("mvp_tank_dmg", 0)),
	]
	if not vic:
		var fallen := String(summary.get("first_fallen_name", ""))
		var tip := String(summary.get("defeat_tip", ""))
		if fallen != "":
			body += "\n첫 이탈: %s" % fallen
		if tip != "":
			body += "\n%s" % tip
	_lbl_summary.text = body
	_summary_panel.visible = true
	_summary_timer = 5.0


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
