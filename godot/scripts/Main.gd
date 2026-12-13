extends Node3D

const BIN_CX := -1.48
const CLAW_BASE_Y := 0.88
const CLAW_CZ := -1.62
const PUSHER_CZ := 1.72

var vp_container: SubViewportContainer
var sub_vp: SubViewport
var _ts_mat: ShaderMaterial = null
var _env: Environment = null
var _key_light: DirectionalLight3D = null
var _fill_light: DirectionalLight3D = null
var _table_mat: ShaderMaterial = null
var camera: Camera3D
var claw_rig: ClawRig
var pusher_rig: PusherRig
var battle_board: BattleBoard
var audio: AudioSynth
var hud: HUD
var meta: MetaState
var _pending_after_outcome_core := false

var phase := "claw"
var wave := 1
var shop_hp := 3
var coins := 45
var claw_lv := 1
var pusher_lv := 1
var pusher_skill_queue: Array[String] = []
var pusher_free_tokens := 2
var claw_head_id := "standard"
var prism_pity := 0
var mods: Array[String] = []
var relics: Array[String] = []
var cores: Array[String] = []
var item_bag: Array[String] = []
var frozen_offers: Array[Dictionary] = []
var _pending_shop_after_core := false
var special_tags: Array[String] = []
var speed_mult := 1.0
var warranty_used := false

var aim_timer := 45.0
var free_credits := 3
var pusher_nudge_cd := 0.0
var overtime_active := false
var shake_count_wave := 0
var tilt_lock_timer := 0.0
var _last_countdown_sec := -1
var _was_moving_dir := Vector2.ZERO

var bench: Array[Dictionary] = []
var junk_bag: Array[String] = []
var selected_bench_uid := -1
var selected_junk_idx := -1
var inspected_uid := -1
var absorb_mode := false
var pending_evo_uid := -1
var shop_offers: Array[Dictionary] = []
var next_uid := 1

# Camera state (Quarter-View default + Free Orbit/Pan/Zoom for dev & gameplay)
var cam_mode := "front" # front (정면), free (자유), auto (집중)
var cam_side_view := false
var cam_yaw := -0.24
var cam_pitch := 0.54
var cam_dist := 15.2
var cam_target_x := 3.92
var cam_target_y := 0.92
var cam_target_z := -0.10
var battle_zoom_offset := 0.0
var battle_pan := Vector2.ZERO
var _dps_refresh_t := 0.0
var _last_timer_txt := ""
var _last_grabs_txt := ""
var cam_parallax_yaw := 0.0
var cam_parallax_pitch := 0.0
var dragging_cam := false
var cam_orbiting := false
var _cam_rmb_start := Vector2.ZERO
var _cam_rmb_dragged := false
var _cam_pan_left := false
var _touch_points: Dictionary = {}
var _touch_prev_dist := 0.0
var _touch_prev_center := Vector2.ZERO
var _touch_prev_angle := 0.0
var dragging_unit_uid := -1
var _tactical_drag_slow := false
var _tactical_drop_xz := Vector2.ZERO
var _unit_drag_start_screen := Vector2.ZERO
var _unit_drag_moved := false
var _drag_orig_pos := Vector2.ZERO
var _drag_merge_target_uid := -1
var bench_drag_uid := -1
var _bench_drag_start_screen := Vector2.ZERO
var _bench_drag_moved := false
var _suppress_next_bench_click := false
var _bench_hover_uid := -1
var _claw_press_active := false
var _claw_press_start := Vector2.ZERO
var _claw_dragged := false
var _claw_touch_pos := Vector2.ZERO

# Game-feel state (trauma-based shake, overlap-safe hit-stop, accessibility toggles)
var cam_trauma := 0.0
var cam_shake_t := 0.0
var cam_zoom_punch := 0.0
var _claw_focus_spot: SpotLight3D = null
var _hitstop_t: float = 0.0
var claw_fever: float = 0.0
var miss_streak: int = 0
var _emergency_wave_rescue_used: bool = false
var cam_focus_zone: String = "auto" # auto, all, claw, pusher, battle
var _wave_pusher_skills: int = 0
var _guide_dismissed: bool = false
var _guide_s1_claw: bool = false
var _guide_s2_deploy: bool = false
var _guide_s3_battle: bool = false
var _first_pusher_chain_shown: bool = false
var _pusher_chain_count: int = 0
var _pusher_chain_timer: float = 0.0
var shake_strength := 0.85
var reduce_motion := false
var is_paused := false
var _hit_stop_id := 0
var _hit_stop_active := false

# 3D Falling Paper Leaves (3d-falling-leaves skill: instanced coupled tumble & sideways drift)
var diorama: WorkshopDiorama
var current_chapter: int = 1

func _ready() -> void:
	_setup_world()
	_setup_nodes()
	_apply_saved_settings()
	_start_new_run(true)

func _setup_world() -> void:
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = 0
	add_child(bg_layer)

	vp_container = SubViewportContainer.new()
	vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp_container.stretch = true
	vp_container.stretch_shrink = 1
	vp_container.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Tilt-shift distance blur disabled for razor-sharp full-screen visibility
	_ts_mat = null
	vp_container.material = null
	bg_layer.add_child(vp_container)

	sub_vp = SubViewport.new()
	sub_vp.own_world_3d = true
	sub_vp.handle_input_locally = false
	var is_mobile_web := OS.has_feature("web") and DisplayServer.is_touchscreen_available()
	sub_vp.msaa_3d = Viewport.MSAA_2X if is_mobile_web else Viewport.MSAA_4X
	sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp_container.add_child(sub_vp)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#7a5a40")
	sky_mat.sky_horizon_color = Color("#e8be8e")
	sky_mat.ground_bottom_color = Color("#26170e")
	sky_mat.ground_horizon_color = Color("#7d5638")
	sky_mat.sky_energy_multiplier = 0.42
	sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.45
	e.ambient_light_color = Color("#fff3df")
	e.ambient_light_energy = 0.34
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.85
	e.adjustment_enabled = true
	e.adjustment_brightness = 0.97
	e.adjustment_contrast = 1.04
	e.adjustment_saturation = 1.03
	e.glow_enabled = false
	e.glow_intensity = 0.24
	e.glow_bloom = 0.12
	e.glow_hdr_threshold = 1.05
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = false
	env.environment = e
	_env = e
	sub_vp.add_child(env)

	# Studio 3-Point Toy Lighting: Warm Softbox Key + Cool Sky Fill + Golden Rim
	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color("#ffd9a3")
	key_light.light_energy = 1.38
	key_light.shadow_enabled = true
	key_light.light_angular_distance = 2.2
	key_light.shadow_blur = 1.4 if OS.has_feature("web") else 2.2
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key_light.directional_shadow_max_distance = 19.0
	key_light.shadow_bias = 0.035
	key_light.shadow_normal_bias = 1.2
	key_light.directional_shadow_blend_splits = false
	_key_light = key_light
	sub_vp.add_child(key_light)
	key_light.look_at_from_position(Vector3(3.2, 13.5, 13.5), Vector3(3.2, 0.0, -1.5))

	var fill_light := DirectionalLight3D.new()
	fill_light.light_color = Color("#cfe3ff")
	fill_light.light_energy = 0.28
	fill_light.shadow_enabled = false
	_fill_light = fill_light
	sub_vp.add_child(fill_light)
	fill_light.look_at_from_position(Vector3(-4.0, 9.0, 10.5), Vector3(3.2, 0.0, 0.0))

	var shelf_fill := OmniLight3D.new()
	shelf_fill.light_color = Color("#ffe7c2")
	shelf_fill.light_energy = 0.65
	shelf_fill.omni_range = 15.0
	shelf_fill.shadow_enabled = false
	shelf_fill.position = Vector3(3.8, 3.8, -4.3)
	sub_vp.add_child(shelf_fill)

	var rim_light := DirectionalLight3D.new()
	rim_light.light_color = Color("#ffe4ad")
	rim_light.light_energy = 0.32
	rim_light.shadow_enabled = false
	sub_vp.add_child(rim_light)
	rim_light.look_at_from_position(Vector3(-3.0, 8.5, -11.5), Vector3(3.5, 0.5, 0.0))

	# Dedicated warm Claw+Pusher Focus Spotlight (brightens smoothly during claw phase while battlefield dims!)
	_claw_focus_spot = SpotLight3D.new()
	_claw_focus_spot.light_color = Color("#ffebc4")
	_claw_focus_spot.light_energy = 0.0
	_claw_focus_spot.spot_range = 16.0
	_claw_focus_spot.spot_angle = 36.0
	_claw_focus_spot.spot_attenuation = 0.85
	_claw_focus_spot.shadow_enabled = false
	sub_vp.add_child(_claw_focus_spot)
	_claw_focus_spot.look_at_from_position(Vector3(BIN_CX + 0.6, 8.2, 3.2), Vector3(BIN_CX, 1.0, 0.1))

	# Matte printed cobblestone courtyard floor (neutral tint, zero glare)
	var table := MeshInstance3D.new()
	var tm := PlaneMesh.new()
	tm.size = Vector2(84.0, 64.0)
	table.mesh = tm
	var studio_mat := StandardMaterial3D.new()
	studio_mat.albedo_color = Color("#f2e9da")
	studio_mat.roughness = 0.52
	studio_mat.clearcoat_enabled = true
	studio_mat.clearcoat = 0.18
	studio_mat.clearcoat_roughness = 0.35
	table.material_override = studio_mat
	_table_mat = null
	table.position = Vector3(3.8, -0.42, 0.0)
	sub_vp.add_child(table)

	diorama = WorkshopDiorama.new()
	sub_vp.add_child(diorama)

	camera = Camera3D.new()
	camera.fov = 26.0
	sub_vp.add_child(camera)

func _setup_nodes() -> void:
	audio = AudioSynth.new()
	add_child(audio)

	claw_rig = ClawRig.new()
	claw_rig.position = Vector3(BIN_CX, CLAW_BASE_Y, CLAW_CZ)
	claw_rig.prize_collected.connect(_on_prize_collected)
	claw_rig.grab_attempt_finished.connect(_on_grab_finished)
	claw_rig.multi_grab_scored.connect(_on_multi_grab_scored)
	claw_rig.caption_requested.connect(func(m): hud.show_caption(m))
	claw_rig.solenoid_clicked.connect(func(): audio.sfx_solenoid_clamp())
	claw_rig.vr2_dropped.connect(func(): audio.sfx_vr2_drop())
	claw_rig.ceiling_thud.connect(func(intensity): audio.sfx_ceiling_thud(intensity); _add_trauma(0.18 * intensity))
	claw_rig.prize_impacted.connect(func(mk, st): audio.sfx_impact(mk, st))
	claw_rig.chute_flashed.connect(func(): _add_trauma(0.14); audio.sfx_chute_ir_beep())
	claw_rig.pusher_feed_dropped.connect(_on_claw_pusher_feed_dropped)
	claw_rig.perfect_clamp_scored.connect(_on_perfect_clamp_scored)
	claw_rig.target_prize_changed.connect(_on_target_prize_changed)
	claw_rig.prize_grabbed_bite.connect(func(_wp): _add_trauma(0.10); cam_zoom_punch = maxf(cam_zoom_punch, 0.16))
	claw_rig.claw_released.connect(func(): audio.sfx_claw_open())
	claw_rig.prize_slipped_midair.connect(_on_prize_slipped_midair)
	sub_vp.add_child(claw_rig)

	pusher_rig = PusherRig.new()
	pusher_rig.position = Vector3(BIN_CX, 0.0, PUSHER_CZ)
	pusher_rig.item_dropped.connect(_on_pusher_item_dropped)
	pusher_rig.token_dropped.connect(func(_lx): audio.sfx_coin())
	sub_vp.add_child(pusher_rig)

	battle_board = BattleBoard.new()
	battle_board.shop_damaged.connect(_on_shop_damaged)
	battle_board.coins_earned.connect(func(a): coins += a; hud.refresh_fast(coins, shop_hp))
	battle_board.boss_emergency_claw.connect(_start_emergency_claw)
	battle_board.wave_cleared.connect(_on_wave_cleared)
	battle_board.caption_requested.connect(func(m): hud.show_caption(m))
	battle_board.feedback_requested.connect(_on_battle_feedback)
	sub_vp.add_child(battle_board)

	hud = HUD.new()
	hud.layer = 1
	hud.shake_pressed.connect(_trigger_shake)
	hud.reroll_pressed.connect(_trigger_reroll)
	hud.skip_claw_pressed.connect(_finish_claw_phase)
	hud.start_battle_pressed.connect(_start_battle_phase)
	hud.cam_mode_pressed.connect(_cycle_cam_mode)
	hud.chapter_theme_pressed.connect(_cycle_chapter_theme)
	hud.feel_mode_pressed.connect(_toggle_feel_mode)
	hud.speed_pressed.connect(_toggle_speed)
	hud.mute_pressed.connect(_toggle_mute)
	hud.restart_pressed.connect(_start_new_run)
	hud.bench_selected.connect(_on_bench_selected)
	hud.junk_selected.connect(_on_junk_selected)
	hud.shop_buy_pressed.connect(_on_shop_buy)
	hud.shop_next_pressed.connect(_on_shop_next)
	hud.unit_lock_toggled.connect(_on_unit_lock_toggled)
	hud.absorb_mode_toggled.connect(_on_absorb_mode_toggled)
	hud.absorb_all_pressed.connect(_on_absorb_all_pressed)
	hud.bench_drag_started.connect(func(uid: int): bench_drag_uid = uid; _bench_drag_start_screen = get_viewport().get_mouse_position(); _bench_drag_moved = false)
	hud.bench_hover_changed.connect(func(uid: int): _bench_hover_uid = uid)
	hud.inspector_closed.connect(func(): inspected_uid = -1; absorb_mode = false; _refresh_hud())
	hud.evolution_chosen.connect(_on_evolution_chosen)
	hud.core_chosen.connect(_on_core_chosen)
	hud.item_equip_pressed.connect(_on_item_equip_pressed)
	hud.shop_freeze_toggled.connect(_on_shop_freeze_toggled)
	hud.shop_reroll_pressed.connect(_on_shop_reroll)
	meta = MetaState.new()
	hud.drop_claw_pressed.connect(_on_drop_claw_btn)
	hud.side_view_pressed.connect(_on_side_view_btn)
	hud.pusher_nudge_pressed.connect(_on_pusher_nudge_btn)
	hud.early_call_pressed.connect(_on_early_call_btn)
	hud.cam_zone_selected.connect(_set_cam_focus_zone)
	hud.guide_dismissed.connect(_on_guide_dismissed)
	hud.unit_return_bench_pressed.connect(_on_unit_return_bench)
	hud.unit_sell_pressed.connect(_on_unit_sell)
	hud.auto_deploy_pressed.connect(_on_auto_deploy_pressed)
	hud.hub_opened.connect(func(): hud.show_workshop_hub(meta))
	hud.hub_rune_upgrade.connect(_on_hub_rune_upgrade)
	hud.hub_gacha_pull.connect(_on_hub_gacha_pull)
	hud.hub_essence_fuse.connect(_on_hub_essence_fuse)
	hud.hub_quest_claim.connect(_on_hub_quest_claim)
	hud.hub_glory_buy.connect(_on_hub_glory_buy)
	hud.outcome_continue_pressed.connect(_on_outcome_continue)
	hud.claw_head_selected.connect(_on_claw_head_selected)
	hud.menu_pressed.connect(_toggle_pause_menu)
	hud.title_new_run_pressed.connect(_on_title_new_run)
	hud.title_continue_pressed.connect(_on_title_continue)
	hud.pause_resume_pressed.connect(_on_pause_resume)
	hud.settings_changed.connect(_on_settings_changed)
	add_child(hud)

func _get_claw_torque() -> float:
	return float(GameData.CLAW_LEVELS[clampi(claw_lv - 1, 0, 4)]["torque"])

func _sync_claw_stats() -> void:
	var fric := (2.35 if mods.has("rubber") else 1.45) * (1.35 if cores.has("magnet_coil") else 1.0)
	var tq := _get_claw_torque()
	claw_rig.set_claw_config({
		"torque": tq,
		"friction": fric,
		"spd_mult": 1.0,
		"laser": mods.has("laser"),
		"vr2_hold": mods.has("vr2_hold"),
		"rubber": mods.has("rubber"),
		"l_hook": mods.has("l_hook"),
		"stopper": mods.has("stopper"),
		"damper": mods.has("damper"),
		"swivel": mods.has("swivel"),
		"drop_brake": mods.has("drop_brake"),
		"head_id": claw_head_id,
	})

func _create_unit(unit_id: String, star: int = 1) -> Dictionary:
	var uid := next_uid
	next_uid += 1
	return UnitOps.create_unit(uid, unit_id, star)

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	PixelHeroArt.clear_cache()

func _start_new_run(show_title_after: bool = false) -> void:
	hud.end_overlay.visible = false
	hud.menu_overlay.visible = false
	is_paused = false
	hud.hide_shop()
	hud.hide_evolution()
	absorb_mode = false
	pending_evo_uid = -1
	wave = 1; shop_hp = 3; coins = 45; claw_lv = 1; claw_head_id = "standard"
	pusher_lv = 1; pusher_skill_queue.clear(); pusher_free_tokens = 2
	if pusher_rig != null:
		pusher_rig.set_pusher_level(1)
		pusher_rig.populate_initial_pile()
	mods.clear(); relics.clear(); cores.clear(); item_bag.clear(); frozen_offers.clear(); bench.clear(); junk_bag.clear()
	_pending_shop_after_core = false
	hud.hide_core_choices()
	battle_board.active_cores = cores
	battle_board.board_units.clear()
	warranty_used = false
	Engine.time_scale = 1.0
	_hit_stop_id += 1
	_hit_stop_active = false
	cam_trauma = 0.0
	cam_zoom_punch = 0.0
	claw_fever = 0.0
	miss_streak = 0
	_emergency_wave_rescue_used = false
	cam_focus_zone = "auto"
	_wave_pusher_skills = 0
	_guide_dismissed = false
	_guide_s1_claw = false
	_guide_s2_deploy = false
	_guide_s3_battle = false
	_first_pusher_chain_shown = false
	_pusher_chain_count = 0
	_pusher_chain_timer = 0.0
	if claw_rig != null:
		claw_rig.fever_claw_active = false
	selected_bench_uid = -1; selected_junk_idx = -1; dragging_unit_uid = -1; battle_board.set_drop_preview(false)
	next_uid = 1

	var shuf := GameData.SYNERGIES.duplicate()
	shuf.shuffle()
	special_tags = [shuf[0]["tag"], shuf[1]["tag"]]

	var starter := _create_unit("warrior", 1)
	inspected_uid = -1
	starter["x"] = 3.2; starter["z"] = 0.0; starter["home_x"] = 3.2; starter["home_z"] = 0.0
	battle_zoom_offset = 0.0; battle_pan = Vector2.ZERO
	battle_board.board_units.append(starter)
	battle_board.rebuild_unit_meshes()
	_apply_wave_mood(wave)
	if diorama != null:
		diorama.trigger_popup_choreography()
	if show_title_after:
		_start_claw_phase(false)
		is_paused = true
		hud.menu_overlay.show_title(RunState.has_saved_run(), RunState.get_saved_wave(), meta)
	else:
		RunState.clear_saved_run()
		_start_claw_phase(true)
		_open_core_selection(false)

func _save_current_run() -> void:
	if phase == "gameover" or phase == "victory":
		return
	RunState.save_run({
		"wave": wave, "shop_hp": shop_hp, "coins": coins, "claw_lv": claw_lv,
		"claw_head_id": claw_head_id, "prism_pity": prism_pity, "claw_fever": claw_fever, "fever_active": (claw_rig != null and claw_rig.fever_claw_active),
		"mods": mods, "relics": relics, "cores": cores, "item_bag": item_bag,
		"frozen_offers": frozen_offers,
		"special_tags": special_tags, "warranty_used": warranty_used,
		"next_uid": next_uid, "junk_bag": junk_bag,
		"bench": bench, "board_units": battle_board.board_units,
	})

func _restore_saved_run() -> bool:
	var d := RunState.load_run()
	if d.is_empty():
		return false
	hud.end_overlay.visible = false
	hud.menu_overlay.visible = false
	hud.hide_shop()
	hud.hide_evolution()
	hud.hide_core_choices()
	is_paused = false
	absorb_mode = false
	pending_evo_uid = -1
	wave = int(d["wave"]); shop_hp = int(d["shop_hp"]); coins = int(d["coins"])
	claw_lv = int(d["claw_lv"]); claw_head_id = str(d["claw_head_id"])
	prism_pity = int(d["prism_pity"])
	mods = d["mods"]; relics = d["relics"]; cores = d["cores"]
	item_bag = d["item_bag"]; frozen_offers = d["frozen_offers"]
	special_tags = d["special_tags"]; warranty_used = bool(d["warranty_used"])
	next_uid = int(d["next_uid"]); junk_bag = d["junk_bag"]
	bench = d["bench"]
	battle_board.active_cores = cores
	battle_board.board_units = d["board_units"]
	if not battle_board.board_units.is_empty():
		inspected_uid = -1
	elif not bench.is_empty():
		inspected_uid = -1
	else:
		inspected_uid = -1
	battle_board.rebuild_unit_meshes()
	_start_claw_phase(false)
	hud.show_caption("저장된 런을 불러왔습니다! (웨이브 %d)" % wave)
	return true

func _apply_saved_settings() -> void:
	if meta == null:
		return
	var s: Dictionary = meta.settings
	var m := bool(s.get("muted", false))
	var bv := float(s.get("bgm_vol", 0.85))
	var sv := float(s.get("sfx_vol", 0.85))
	var rm := bool(s.get("reduce_motion", false))
	speed_mult = 2.0 if float(s.get("speed_mult", 1.0)) >= 1.5 else 1.0
	audio.set_volumes(bv, sv)
	audio.set_muted(m)
	hud.btn_mute.text = "음소거" if m else "소리 ON"
	hud.btn_speed.text = "%dx 배속" % int(speed_mult)
	_apply_feel_mode(rm, false)

func _apply_feel_mode(enabled: bool, show_toast: bool = true) -> void:
	reduce_motion = enabled
	if _ts_mat != null:
		_ts_mat.set_shader_parameter("max_blur_px", 5.5 if enabled else 9.0)
		_ts_mat.set_shader_parameter("grain_strength", 0.0 if enabled else 0.006)
	shake_strength = 0.25 if reduce_motion else 0.85
	battle_board.reduce_flash = reduce_motion
	if vp_container != null:
		vp_container.material = _ts_mat
	if sub_vp != null:
		var is_mobile_web := OS.has_feature("web") and DisplayServer.is_touchscreen_available()
		if is_mobile_web:
			sub_vp.msaa_3d = Viewport.MSAA_DISABLED if reduce_motion else Viewport.MSAA_2X
		else:
			sub_vp.msaa_3d = Viewport.MSAA_2X if reduce_motion else Viewport.MSAA_4X
	hud.btn_feel.text = "연출:약" if reduce_motion else "연출:강"
	if meta != null:
		meta.set_setting("reduce_motion", reduce_motion)
	if show_toast:
		hud.show_caption("저자극·고성능 모드 (블러·MSAA·플래시 완화)" if reduce_motion else "풀 타격감 연출 모드 활성화!")

func _toggle_pause_menu() -> void:
	if hud.menu_overlay.visible:
		if not hud.menu_overlay.is_title_mode():
			_on_pause_resume()
	else:
		is_paused = true
		hud.menu_overlay.show_pause(meta.settings, wave)

func _on_title_new_run() -> void:
	_start_new_run(false)

func _on_title_continue() -> void:
	if not _restore_saved_run():
		_start_new_run(false)

func _on_pause_resume() -> void:
	hud.menu_overlay.visible = false
	is_paused = false

func _on_settings_changed(m: bool, bv: float, sv: float, rm: bool) -> void:
	audio.set_volumes(bv, sv)
	audio.set_muted(m)
	hud.btn_mute.text = "음소거" if m else "소리 ON"
	if meta != null:
		meta.settings["muted"] = m
		meta.settings["bgm_vol"] = bv
		meta.settings["sfx_vol"] = sv
		meta.settings["reduce_motion"] = rm
		meta.save_state()
	if rm != reduce_motion:
		_apply_feel_mode(rm, false)

func _build_bin_specs() -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	var commons := GameData.UNITS.filter(func(u): return u["rarity"] == "common")
	var rares := GameData.UNITS.filter(func(u): return u["rarity"] == "rare")
	var epics := GameData.UNITS.filter(func(u): return u["rarity"] == "epic")

	# Lower Layer (layer_group = 0): 4 Junk + 5-6 Figure Boxes + 3-4 Capsules
	var junk_pool := ["rock", "can", "rubberduck", "rock" if wave >= 3 else "can"]
	for jk in junk_pool:
		var jd: Dictionary = GameData.JUNK_TYPES[jk]
		specs.append({"kind": "junk", "shape_type": "junk", "junk_id": jk, "mass": jd["mass"], "friction": jd["friction"], "layer_group": 0})

	# Rare Boxes: semi-coated paper wrap (heavier 1.08kg, moderately slippery 0.44)
	var rare_n := (7 if wave <= 2 else 8) if cores.has("magnet_coil") else (5 if wave <= 2 else 6)
	for _i in range(rare_n):
		var u: Dictionary = rares[randi() % rares.size()]
		specs.append({"kind": "unit", "shape_type": "box", "unit_id": u["id"], "rarity": "rare", "mass": 1.22, "friction": 0.36, "is_merge": false, "layer_group": 0})

	# Epic Boxes: glossy vinyl shrink-wrap (heavy 1.36kg, very slippery 0.25 -> rewards rubber/VR2/L-hook mods!)
	for _i in range(3):
		var u: Dictionary = epics[randi() % epics.size()]
		specs.append({"kind": "unit", "shape_type": "box", "unit_id": u["id"], "rarity": "epic", "mass": 1.58, "friction": 0.20, "is_merge": false, "layer_group": 1})

	# Faceted Origami Paper Gacha Balls
	var cap_n := 4 if wave <= 2 else 5
	for i in range(cap_n):
		var rty := "legendary" if (i == 0 and wave >= 4) else ("epic" if i == 0 else "rare")
		specs.append({"kind": "capsule", "shape_type": "capsule", "rarity": rty, "mass": 1.20 if rty == "legendary" else 0.96, "friction": 0.26, "layer_group": 1})

	# Common Boxes: raw kraft cardboard (light 0.78kg, high matte friction 0.76 -> easy & satisfying to grab!)
	var common_n := 14 if wave <= 2 else 16
	for pi in range(common_n):
		var u: Dictionary = commons[randi() % commons.size()]
		specs.append({"kind": "unit", "shape_type": "box", "unit_id": u["id"], "rarity": "common", "mass": 0.78, "friction": 0.76, "is_merge": false, "layer_group": 1 if pi < 7 else 2})

	return specs

func _cycle_chapter_theme() -> void:
	current_chapter = (current_chapter % 4) + 1
	if diorama != null:
		diorama.set_chapter(current_chapter, true)
	if hud != null:
		hud.update_chapter_label(current_chapter)
		var names := ["", "1막: 하늘 종이 공방", "2막: 파쇄단 물류장 & 제련소", "3막: 잉크 운하 & 고서 인쇄소", "4막: 문구 제국 중앙 검수실"]
		hud.show_caption("[맵] 맵 테마 전환 — %s" % names[current_chapter])
	_apply_wave_mood(wave)
	if audio != null:
		audio.sfx_pop()

func _apply_wave_mood(wave_num: int) -> void:
	var preset := PaperMotion.get_mood_for_chapter(current_chapter, wave_num)
	if _env != null:
		_env.background_color = preset.get("bg", Color("#d8c8a8"))
		_env.ambient_light_color = preset.get("ambient", Color("#f2e4c8"))
		_env.fog_light_color = preset.get("bg", Color("#d8c8a8"))
	if _key_light != null:
		_key_light.light_color = preset.get("key", Color("#ffe2b8"))
	if _fill_light != null:
		_fill_light.light_color = preset.get("fill", Color("#f5dcba"))
	if _table_mat != null:
		var lk: Color = preset["leak"]
		_table_mat.set_shader_parameter("leak_color", Vector3(lk.r, lk.g, lk.b))
		var ft: Color = preset.get("floor_tint", Color(0.96, 0.95, 0.90, 1.0))
		_table_mat.set_shader_parameter("tint_color", ft)
	if _ts_mat != null:
		_ts_mat.set_shader_parameter("shadow_lift", 0.0)
	if diorama != null:
		diorama.apply_mood(preset)
	if battle_board != null:
		battle_board.apply_mood(preset)

func _start_claw_phase(save_now: bool = true) -> void:
	phase = "claw"
	Engine.physics_ticks_per_second = 120
	_apply_wave_mood(wave)
	if relics.has("piggy") and wave > 1:
		coins += 15
	free_credits = 3 + (1 if relics.has("rail") else 0)
	aim_timer = 45.0
	overtime_active = false
	shake_count_wave = 0
	cam_focus_zone = "auto"
	_emergency_wave_rescue_used = false
	tilt_lock_timer = 0.0
	_last_countdown_sec = -1
	_sync_claw_stats()
	claw_rig.reset_claw(false)
	claw_rig.populate_bin(_build_bin_specs(), false)
	battle_board.highlight_tiles(false)
	hud.show_caption("웨이브 %d — 무료 크레딧 %d회! 각을 재서 다중 포획을 노려보세요 (재클릭=브레이크)" % [wave, free_credits])
	_refresh_hud()
	if save_now:
		_save_current_run()

func _start_emergency_claw() -> void:
	phase = "emergency_claw"
	Engine.physics_ticks_per_second = 120
	free_credits = 2
	aim_timer = 20.0
	overtime_active = false
	tilt_lock_timer = 0.0
	_last_countdown_sec = -1
	claw_rig.reset_claw(false)
	for i in range(3):
		claw_rig.spawn_prize_box({"kind": "tag_hazard", "shape_type": "tag_hazard", "mass": 1.0, "friction": 0.45, "layer_group": 1}, i, true)
	hud.show_caption("[경고] 보스가 검수 태그 투척! 피해가며 15초 긴급 뽑기!")
	_refresh_hud()

func _on_prize_collected(sp: Dictionary) -> void:
	if meta != null:
		meta.record_quest_progress("grab_6", 1)
	if sp["kind"] == "prism":
		var prism_pool: Array[String] = ["mage", "cavalry", "duelist", "archer"]
		var ek: String = prism_pool[randi() % prism_pool.size()]
		var pu := _create_unit(ek, 2)
		var p_imp := {"id": "prism_aura", "name": "홀로그램 특급 인장", "desc": "모든 스탯 +15%", "lv": 1, "color": "#e879f9"}
		(pu["imprints"] as Array).append(p_imp)
		pu["max_hp"] = int(round(float(pu["max_hp"]) * 1.15))
		pu["hp"] = pu["max_hp"]
		pu["dps"] = int(round(float(pu["dps"]) * 1.15))
		coins += 25
		_deploy_or_bench_from_chute(pu, "epic")
		audio.sfx_merge_3star()
		_add_trauma(0.55)
		hud.show_caption("★ 프리즘 잭팟! 2성 [%s] 전장 출격 + 특급 인장 + 25G!" % str(pu["name"]))
		_rain_pusher_coins(6)
		hud.show_ribbon_banner("PRISM JACKPOT!", "2성 %s + 특급 인장 + 코인 폭포!" % str(pu["name"]), Color("#ffe885"))
		_refresh_hud()
		return
	elif sp["kind"] == "tag_hazard":
		audio.sfx_fail()
		hud.show_caption("[경고] 검수 태그 획득! 아군 1기 5초 봉인!")
		if not battle_board.board_units.is_empty():
			battle_board.board_units[randi() % battle_board.board_units.size()]["sealed_t"] = 5.0
	elif sp["kind"] == "junk":
		junk_bag.append(sp["junk_id"])
		audio.sfx_chute_melody()
		hud.show_caption("꽝 획득: %s (전장 영웅에 보강 테이프로 부착 가능)" % GameData.JUNK_TYPES[sp["junk_id"]]["name"])
	elif sp["kind"] == "unit":
		var nu := _create_unit(str(sp["unit_id"]), 1)
		var is_gold := (str(sp.get("rarity", "")) == "epic" or bool(sp.get("gold_special", false)))
		_deploy_or_bench_from_chute(nu, str(sp.get("rarity", "common")))
		_rain_pusher_coins(4 if is_gold else 2)
		if is_gold:
			hud.show_ribbon_banner("GOLD PRIZE!", "특수 금박 상자 획득 · 푸셔 코인 +4!", Color("#ffe885"))
		audio.sfx_chute_melody()
		var kind_lbl := "비닐 포장 에픽 박스" if str(sp.get("rarity", "")) == "epic" else ("코팅 레어 박스" if str(sp.get("rarity", "")) == "rare" else "골판지 박스")
		hud.show_caption("[출격] %s %s 개봉 → 종이접기 변신 배치!" % [str(nu["name"]), kind_lbl])
	elif sp["kind"] == "capsule":
		var ch: Dictionary = GameData.UNITS[randi() % GameData.UNITS.size()]
		var cu := _create_unit(str(ch["id"]), 1)
		_deploy_or_bench_from_chute(cu, str(ch.get("rarity", "rare")))
		audio.sfx_chute_melody()
		hud.show_caption("[캡슐] 가챠 캡슐 개봉 → %s 전장 출격!" % str(cu["name"]))
	_refresh_hud()

func _get_unlocked_heads() -> Array[String]:
	var res: Array[String] = []
	var plv := meta.player_lv if meta != null else 1
	for hd_def: Dictionary in GameData.CLAW_HEADS:
		if wave >= int(hd_def.get("unlock_wave", 1)) or plv >= int(hd_def.get("unlock_lv", 1)):
			res.append(str(hd_def["id"]))
	return res

func _on_claw_head_selected(head_id: String) -> void:
	if not _get_unlocked_heads().has(head_id):
		audio.sfx_fail()
		for hd_def: Dictionary in GameData.CLAW_HEADS:
			if str(hd_def["id"]) == head_id:
				hud.show_caption("[잠금] %s 헤드는 웨이브 %d 또는 장인 Lv.%d에 해금됩니다!" % [str(hd_def["name"]), int(hd_def.get("unlock_wave", 3)), int(hd_def.get("unlock_lv", 2))])
				break
		return
	claw_head_id = head_id
	_sync_claw_stats()
	audio.sfx_joystick_click()
	for hd_def: Dictionary in GameData.CLAW_HEADS:
		if str(hd_def["id"]) == head_id:
			hud.show_caption("집게 헤드 변경: [%s] — %s" % [str(hd_def["name"]), str(hd_def["desc"])])
			break
	_refresh_hud()

func _on_grab_finished(collected_any: bool) -> void:
	prism_pity += 1
	if claw_rig != null and claw_rig.fever_claw_active:
		claw_rig.fever_claw_active = false
		claw_fever = 0.0
	else:
		_add_claw_fever(24.0 if collected_any else 28.0)
	if prism_pity >= 10 or randf() < 0.06:
		prism_pity = 0
		claw_rig.spawn_prism_capsule()
		audio.sfx_merge_3star()
		_add_trauma(0.45)
		hud.show_caption("★ 프리즘 피버! 홀로그램 프리즘 캡슐이 통에 투하되었습니다!")
	if collected_any:
		miss_streak = 0
	else:
		miss_streak += 1
		var refund := 10 if cores.has("safety_net") else 4
		coins += refund
		if cores.has("safety_net"):
			prism_pity += 2
		audio.sfx_fail()
		if miss_streak >= 3 and claw_rig != null and not claw_rig.fever_claw_active:
			miss_streak = 0
			_add_claw_fever(100.0)
			_add_trauma(0.55)
			cam_zoom_punch = maxf(cam_zoom_punch, 0.42)
			_trigger_hit_stop(0.075, 0.06)
			if battle_board != null and battle_board.has_method("spawn_overcharge_burst"):
				battle_board.spawn_overcharge_burst(Vector3(BIN_CX, CLAW_BASE_Y + 1.8, CLAW_CZ), Color("#ffe066"))
			hud.show_ribbon_banner("★ 솔레노이드 과전압!", "3연속 미스 보정 — 황금 피버 즉시 발동!", Color("#ffe875"))
		else:
			if miss_streak == 2:
				_add_claw_fever(18.0)
			hud.show_caption("아쉽게 미끄러짐! (+%dG%s%s)" % [refund, " · 프리즘 +2" if cores.has("safety_net") else "", " · 다음 미스 시 황금 피버!" if miss_streak == 2 else ""])
	# Pillar 3: Wave 1-2 zero-new-unit emergency rescue (prevents early dead-end)
	if wave <= 2 and not _emergency_wave_rescue_used and free_credits <= 0 and (battle_board.board_units.size() + bench.size()) <= 1 and not collected_any:
		_emergency_wave_rescue_used = true
		free_credits += 1
		aim_timer = maxf(aim_timer, 20.0)
		_add_claw_fever(100.0)
		_add_trauma(0.45)
		cam_zoom_punch = maxf(cam_zoom_punch, 0.35)
		if battle_board != null and battle_board.has_method("spawn_overcharge_burst"):
			battle_board.spawn_overcharge_burst(Vector3(BIN_CX, CLAW_BASE_Y + 1.8, CLAW_CZ), Color("#6ef5a4"))
		hud.show_ribbon_banner("[지원] 공방 긴급 지원!", "초반 영입 보정 — 무료 크레딧 +1 & 황금 피버!", Color("#90ffba"))
	if overtime_active or aim_timer <= 0.0 or (free_credits <= 0 and coins < _extra_credit_cost()):
		_finish_claw_phase()
	_refresh_hud()

func _deploy_or_bench_from_chute(u: Dictionary, rarity: String) -> void:
	var chute_xz := Vector2(BIN_CX + 0.82, -1.62 + 0.70)
	var max_board := 10 if relics.has("shelf") else 8
	if battle_board.board_units.size() < max_board:
		var spot := battle_board.pick_random_open_spot()
		u["x"] = spot.x; u["z"] = spot.y
		u["home_x"] = spot.x; u["home_z"] = spot.y
		u["pop_angle"] = 0.0
		battle_board.spawn_chute_unbox_origami_fx(str(u["id"]), rarity, chute_xz, spot, func():
			var cur_max := 10 if relics.has("shelf") else 8
			if battle_board.board_units.size() < cur_max:
				battle_board.board_units.append(u)
				battle_board.resolve_unit_separation(u)
				battle_board.rebuild_unit_meshes()
			else:
				if bench.size() < 9:
					bench.append(u)
				else:
					coins += 8 * int(u.get("star", 1))
			_refresh_hud())
	else:
		battle_board.spawn_chute_unbox_origami_fx(str(u["id"]), rarity, chute_xz)
		if bench.size() < 9:
			bench.append(u)
		else:
			var refund := 8 * int(u.get("star", 1))
			coins += refund
			hud.show_caption("전장·대기석 만석! 자동 환급 +%dG" % refund)

func _add_to_bench(unit_id: String, star: int) -> void:
	if bench.size() >= 9:
		var refund := 8 * star
		coins += refund
		hud.show_caption("대기석 만석! 자동 환급 +%dG" % refund)
		return
	var u := _create_unit(unit_id, star)
	bench.append(u)

func _finish_claw_phase() -> void:
	overtime_active = false
	audio.set_motor_state(0.0, 0.0)
	if phase == "emergency_claw":
		phase = "battle"
		hud.show_caption("[전투] 보스전 재개!")
		_refresh_hud()
		return
	phase = "deploy"
	cam_focus_zone = "auto"
	if battle_board.board_units.size() >= 2:
		_guide_s2_deploy = true
	Engine.physics_ticks_per_second = 60
	battle_pan = Vector2.ZERO
	PapercraftActor.preload_units_from_dicts(bench, battle_board.board_units)
	battle_board.preview_wave(wave)
	audio.sfx_pop()
	hud.show_caption("[배치] 11m 대형 커팅매트 배치! 우측 진입 화살표를 보고 진형을 짜세요!")
	_refresh_hud()

func _get_synergy_counts() -> Dictionary:
	var out: Dictionary = {}
	for s in GameData.SYNERGIES:
		var t: String = s["tag"]
		var seen: Dictionary = {}
		for u in battle_board.board_units:
			if t in u["tags"]:
				seen[u["id"]] = true
		out[t] = seen.size() + (1 if t in special_tags else 0)
	return out

func _start_battle_phase() -> void:
	if pusher_rig != null:
		pusher_rig.refill_if_low()
		pusher_free_tokens = mini(3, pusher_free_tokens + 1)
	if not pusher_skill_queue.is_empty():
		var q_copy := pusher_skill_queue.duplicate()
		pusher_skill_queue.clear()
		get_tree().create_timer(0.85).timeout.connect(func():
			if phase == "battle":
				for sk_i in range(q_copy.size()):
					var sk: String = q_copy[sk_i]
					var launch_delay := float(sk_i) * 0.22
					get_tree().create_timer(launch_delay).timeout.connect(func():
						if phase != "battle":
							return
						_wave_pusher_skills += 1
						var origin := pusher_rig.global_position + Vector3(0.0, 0.5, 1.05) if pusher_rig != null else Vector3(-0.2, 0.9, 1.0)
						battle_board.spawn_pusher_skill_arc(origin, sk, func():
							if phase != "battle":
								return
							var m: String = battle_board.trigger_pusher_skill(sk)
							audio.sfx_pop()
							_add_trauma(0.32)
							cam_zoom_punch = maxf(cam_zoom_punch, 0.26)
							_trigger_hit_stop(0.042, 0.08)
							if m != "":
								hud.show_caption(m)))
		)
	if battle_board.board_units.is_empty():
		hud.show_caption("진열대에 영웅을 최소 1기 배치하세요!")
		return
	phase = "battle"
	cam_focus_zone = "auto"
	_wave_pusher_skills = 0
	_guide_s3_battle = true
	Engine.physics_ticks_per_second = 60
	PapercraftActor.preload_units_from_dicts(bench, battle_board.board_units)
	selected_bench_uid = -1; selected_junk_idx = -1; dragging_unit_uid = -1; battle_board.set_drop_preview(false)
	battle_board.highlight_tiles(false)
	var m_bon := meta.get_rune_bonuses() if meta != null else {"dps_mult": 1.0, "hp_mult": 1.0, "aspd_mult": 1.0, "reward_mult": 1.0}
	var b_map: Dictionary = {}
	if meta != null:
		for fam: String in ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"]:
			b_map[fam] = meta.get_bond_mult(fam)
	m_bon["bond_mults"] = b_map
	pusher_nudge_cd = 0.0
	battle_board.start_wave(wave, _get_synergy_counts(), m_bon)
	_apply_wave_mood(wave)
	audio.set_boss_bgm(bool(GameData.get_wave(wave).get("boss", false)))
	hud.show_caption("[전투] 웨이브 %d 자동전투!" % wave)
	_refresh_hud()

func _on_shop_damaged(dmg: int) -> void:
	if shop_hp - dmg <= 0 and relics.has("warranty") and not warranty_used:
		warranty_used = true
		hud.show_caption("[보증] 보증서 발동! 치명타 무효!")
		return
	shop_hp = maxi(0, shop_hp - dmg)
	audio.sfx_fail()
	_refresh_hud()
	if shop_hp <= 0:
		phase = "gameover"
		audio.set_boss_bgm(false)
		RunState.clear_saved_run()
		hud.show_end(false, wave)

func _on_early_call_btn() -> void:
	if phase != "battle":
		return
	var bonus := battle_board.trigger_early_call()
	if bonus > 0:
		coins += bonus
		audio.sfx_coin()
		hud.show_caption("[조기 호출] 다음 편대 즉시 돌격! (+%dG · 스킬 쿨 -1.2초)" % bonus)
		_refresh_hud()

func _on_wave_cleared(is_boss_wave: bool) -> void:
	audio.set_boss_bgm(false)
	hud.update_dps_meter(battle_board.get_dps_report())
	var wdef: Dictionary = GameData.WAVES[clampi(wave - 1, 0, GameData.WAVES.size() - 1)]
	var alive_n := 0
	var fams: Array[String] = []
	for u: Dictionary in battle_board.board_units:
		fams.append(str(u.get("family", "warrior")))
		if int(u["hp"]) > 0:
			alive_n += 1
	var stars := 1
	if battle_board.breaches_this_wave == 0:
		stars += 1
	if battle_board.board_units.size() > 0 and alive_n * 2 >= battle_board.board_units.size():
		stars += 1

	var interest := mini(10, int(coins / 10) * 2) if cores.has("golden_gear") else 0
	var r_mult := float(meta.get_rune_bonuses()["reward_mult"]) if meta != null else 1.0
	var base_c := int(round(float(wdef.get("coins", 30 + 5 * wave)) * r_mult))
	var coins_gain := base_c + interest + (35 if is_boss_wave else 0)
	coins += coins_gain
	audio.sfx_coin()

	var out: Dictionary = meta.award_stage_outcome(wdef, stars, fams) if meta != null else {"stage_tag": str(wdef.get("stage_tag", "")), "stage_name": str(wdef.get("name", "")), "stars": stars}
	out["coins_gain"] = coins_gain
	var dps_rows := battle_board.get_dps_report()
	if not dps_rows.is_empty():
		var top_u: Dictionary = dps_rows[0]
		out["mvp_line"] = "%s%s (%d 딜 · %.0f%%)" % ["★".repeat(int(top_u.get("star", 1))), str(top_u.get("name", "영웅")), int(top_u.get("dmg", 0)), float(top_u.get("pct", 0.0)) * 100.0]
	var syn_c := _get_synergy_counts()
	var active_syns: Array[String] = []
	for sdef in GameData.SYNERGIES:
		var stag := str(sdef["tag"])
		var scnt := int(syn_c.get(stag, 0))
		if scnt >= 2:
			active_syns.append("%s(%d)" % [str(sdef["name"]), scnt])
	out["synergy_line"] = ", ".join(active_syns) if not active_syns.is_empty() else "없음"
	out["pusher_skills"] = _wave_pusher_skills

	if wave >= GameData.WAVES.size():
		phase = "victory"
		RunState.clear_saved_run()
		hud.show_end(true, wave)
		_refresh_hud()
		return

	phase = "outcome"
	_pending_after_outcome_core = (wave == 2 or wave == 4 or wave == 5 or wave == 7) and cores.size() < 5
	hud.show_stage_outcome(out)
	_refresh_hud()

func _on_outcome_continue() -> void:
	_save_current_run()
	if _pending_after_outcome_core:
		_open_core_selection(true)
	else:
		_open_shop(true)

func _on_hub_rune_upgrade(rune_id: String) -> void:
	var res := meta.upgrade_rune(rune_id)
	hud.show_caption(str(res["msg"]))
	if bool(res["ok"]): audio.sfx_coin()
	hud.show_workshop_hub(meta)
	_refresh_hud()

func _on_hub_gacha_pull() -> void:
	var res := meta.pull_special_box()
	hud.show_caption(str(res["msg"]))
	if bool(res["ok"]): audio.sfx_pop()
	hud.show_workshop_hub(meta)
	_refresh_hud()

func _on_hub_essence_fuse() -> void:
	var res := meta.fuse_essence()
	hud.show_caption(str(res["msg"]))
	if bool(res["ok"]): audio.sfx_coin()
	hud.show_workshop_hub(meta)
	_refresh_hud()

func _on_hub_quest_claim(q_id: String) -> void:
	var res := meta.claim_quest(q_id)
	hud.show_caption(str(res["msg"]))
	if bool(res["ok"]): audio.sfx_coin()
	hud.show_workshop_hub(meta)
	_refresh_hud()

func _on_hub_glory_buy(offer_id: String) -> void:
	var res := meta.buy_glory_shop(offer_id)
	hud.show_caption(str(res["msg"]))
	if bool(res["ok"]): audio.sfx_coin()
	hud.show_workshop_hub(meta)
	_refresh_hud()

func _shop_price(base_cost: int) -> int:
	return maxi(5, int(round(float(base_cost) * (0.75 if cores.has("discount_coupon") else 1.0))))

func _open_core_selection(open_shop_after: bool) -> void:
	phase = "core_select"
	_pending_shop_after_core = open_shop_after
	var avail: Array[Dictionary] = []
	for c: Dictionary in GameData.CORES:
		if not cores.has(str(c["id"])):
			avail.append(c)
	avail.shuffle()
	var picks: Array[Dictionary] = []
	for i in range(mini(3, avail.size())):
		picks.append(avail[i])
	if picks.is_empty():
		if open_shop_after:
			_open_shop(true)
		return
	hud.show_core_choices(picks)

func _on_core_chosen(core_id: String) -> void:
	hud.hide_core_choices()
	if not cores.has(core_id) and cores.size() < 5:
		cores.append(core_id)
	battle_board.active_cores = cores
	_sync_claw_stats()
	audio.sfx_merge()
	var cd := GameData.get_core(core_id)
	hud.show_caption("[코어] 코어 장착: %s %s!" % [str(cd["icon"]), str(cd["name"])])
	if _pending_shop_after_core:
		_pending_shop_after_core = false
		_open_shop(true)
	else:
		phase = "claw"
		_refresh_hud()

func _on_item_equip_pressed(item_idx: int) -> void:
	if item_idx < 0 or item_idx >= item_bag.size():
		return
	var target := _find_unit_by_uid(inspected_uid)
	if target.is_empty():
		hud.show_caption("장비를 장착할 영웅을 먼저 선택하세요!")
		return
	var eqs: Array = target.get("items", [])
	if eqs.size() >= 3:
		hud.show_caption("이 영웅의 장비 슬롯(3/3)이 가득 찼습니다!")
		return
	var iid: String = item_bag.pop_at(item_idx)
	var idf := UnitOps.apply_item_stats(target, iid)
	audio.sfx_pop()
	if battle_board.board_units.has(target):
		var tpos := Vector3(float(target["x"]), 0.55, float(target["z"]))
		battle_board.spawn_damage_popup(tpos, "[장비] %s!" % str(idf["name"]), Color("#93c5fd"), false)
		target["sq_scale"] = Vector3(1.22, 0.80, 1.0)
	hud.show_caption("[장비] %s에게 [%s] 장착!" % [str(target["name"]), str(idf["name"])])
	_refresh_hud()

func _open_shop(regenerate: bool = true) -> void:
	phase = "shop"
	Engine.physics_ticks_per_second = 60
	if regenerate:
		var kept: Array[Dictionary] = []
		for fo: Dictionary in frozen_offers:
			kept.append(fo)
		frozen_offers.clear()
		shop_offers = kept
		if shop_offers.size() < 6 and claw_lv < 5:
			var nl: Dictionary = GameData.CLAW_LEVELS[claw_lv]
			shop_offers.append({"type": "claw", "title": "집게 솔레노이드 Lv.%d" % int(nl["lv"]), "desc": "닫힘 토크 %.1f로 강화" % float(nl["torque"]), "cost": _shop_price(int(nl["cost"])), "frozen": false})
		if shop_offers.size() < 6 and pusher_lv < 5:
			var next_plv := pusher_lv + 1
			var pcost := _shop_price(18 + pusher_lv * 14)
			shop_offers.append({"type": "pusher", "title": "푸셔 확장 개조 Lv.%d" % next_plv, "desc": "푸셔 바 폭 & 밀기 범위 대폭 확대!", "cost": pcost, "frozen": false})
		var am := GameData.CLAW_MODS.filter(func(m): return not mods.has(m["id"]))
		am.shuffle()
		if shop_offers.size() < 6 and not am.is_empty() and mods.size() < 5:
			var m: Dictionary = am[0]
			shop_offers.append({"type": "mod", "id": m["id"], "title": "[개조] " + m["name"], "desc": m["desc"], "cost": _shop_price(int(m["cost"])), "frozen": false})
		var ar := GameData.RELICS.filter(func(r): return not relics.has(r["id"]))
		ar.shuffle()
		if shop_offers.size() < 6 and not ar.is_empty():
			var r: Dictionary = ar[0]
			shop_offers.append({"type": "relic", "id": r["id"], "title": "[유물] " + r["name"], "desc": r["desc"], "cost": _shop_price(int(r["cost"])), "frozen": false})
		var it_pool := GameData.ITEMS.duplicate()
		it_pool.shuffle()
		var it_i := 0
		# Guarantee at least 1 equipment item slot even when claw/pusher/mod/relic are all present
		while shop_offers.size() < 5 and it_i < it_pool.size():
			var it: Dictionary = it_pool[it_i]
			it_i += 1
			shop_offers.append({"type": "item", "id": it["id"], "title": "[장비] " + it["name"], "desc": it["desc"], "cost": _shop_price(int(it["cost"])), "frozen": false})
		if shop_offers.size() < 6:
			var uo: Dictionary = GameData.UNITS[randi() % GameData.UNITS.size()]
			shop_offers.append({"type": "unit", "id": uo["id"], "title": "[특가] " + uo["name"], "desc": "즉시 대기석 영입", "cost": _shop_price(18), "frozen": false})
	hud.show_shop(coins, shop_offers, _shop_price(10))
	_refresh_hud()

func _on_shop_freeze_toggled(idx: int) -> void:
	if idx < 0 or idx >= shop_offers.size():
		return
	shop_offers[idx]["frozen"] = not bool(shop_offers[idx].get("frozen", false))
	audio.sfx_joystick_click()
	hud.show_shop(coins, shop_offers, _shop_price(10))

func _on_shop_reroll() -> void:
	var rcost := _shop_price(10)
	if coins < rcost:
		return
	coins -= rcost
	frozen_offers.clear()
	for o: Dictionary in shop_offers:
		if bool(o.get("frozen", false)):
			frozen_offers.append(o)
	audio.sfx_pop()
	_open_shop(true)

func _on_shop_buy(idx: int) -> void:
	if idx < 0 or idx >= shop_offers.size():
		return
	var o: Dictionary = shop_offers[idx]
	if coins < int(o["cost"]):
		return
	coins -= int(o["cost"])
	match o["type"]:
		"claw": claw_lv += 1; audio.sfx_merge()
		"pusher":
			pusher_lv = mini(5, pusher_lv + 1)
			if pusher_rig != null:
				pusher_rig.set_pusher_level(pusher_lv)
			audio.sfx_merge()
			hud.show_caption("[개조] 푸셔 확장 개조 Lv.%d! 미는 폭 %d%%로 확대!" % [pusher_lv, pusher_rig.get_pusher_width_ratio()])
		"mod": mods.append(o["id"]); audio.sfx_coin()
		"relic": relics.append(o["id"]); audio.sfx_coin()
		"item": item_bag.append(o["id"]); audio.sfx_coin()
		"unit": _add_to_bench(o["id"], 1); audio.sfx_pop()
	shop_offers.remove_at(idx)
	_open_shop(false)

func _on_shop_next() -> void:
	frozen_offers.clear()
	for o: Dictionary in shop_offers:
		if bool(o.get("frozen", false)):
			frozen_offers.append(o)
	hud.hide_shop()
	wave += 1
	_start_claw_phase()

func _trigger_shake() -> void:
	if phase != "claw" or tilt_lock_timer > 0.0:
		return
	shake_count_wave += 1
	if shake_count_wave == 1:
		audio.sfx_shake()
		claw_rig.shake_bin()
		_add_trauma(0.45)
		hud.show_caption("[경고] 틸트 센서 경고! 한 번 더 흔들면 크레인이 잠깁니다!")
	else:
		audio.sfx_tilt_alarm()
		tilt_lock_timer = 3.0
		claw_rig.shake_bin()
		_add_trauma(0.75)
		hud.show_caption("[TILT] 과도한 흔들기로 크레인 3초 잠금!")
	_refresh_hud()

func _trigger_reroll() -> void:
	var cost := 10 if cores.has("discount_coupon") else 20
	if coins < cost or phase != "claw":
		return
	coins -= cost
	audio.sfx_pop()
	claw_rig.populate_bin(_build_bin_specs(), true)
	_refresh_hud()

func _find_unit_by_uid(uid: int) -> Dictionary:
	for u in battle_board.board_units:
		if int(u["uid"]) == uid:
			return u
	for u in bench:
		if int(u["uid"]) == uid:
			return u
	return {}

func _on_unit_lock_toggled(uid: int) -> void:
	var u := _find_unit_by_uid(uid)
	if not u.is_empty():
		u["locked"] = not bool(u.get("locked", false))
		audio.sfx_joystick_click()
		_refresh_hud()

func _on_absorb_mode_toggled() -> void:
	if inspected_uid == -1:
		return
	absorb_mode = not absorb_mode
	if absorb_mode:
		selected_bench_uid = -1
		selected_junk_idx = -1
		battle_board.highlight_tiles(false)
		hud.show_caption("[덧접기] 덧접기 모드! 대기석에서 합칠 제물 유닛을 클릭하세요 (1회 후 자동 해제)")
	_refresh_hud()

func _grant_xp_and_check_evo(target: Dictionary, raw_xp: int) -> void:
	var gain := UnitOps.calc_xp_gain(target, raw_xp, cores)
	target["xp"] = int(target.get("xp", 0)) + gain
	var tpos := Vector3(float(target.get("x", 1.8)), 0.50, float(target.get("z", 0.0)))
	if battle_board.board_units.has(target):
		battle_board.spawn_ring_fx(Vector3(tpos.x, 0.32, tpos.z), Color(0.65, 0.92, 1.0, 0.85), 0.3, 1.5, 0.30, 0.4)
		battle_board.spawn_damage_popup(tpos, "덧접기 +%d겹!" % gain, Color("#ffe66d"), false)
		target["sq_scale"] = Vector3(1.26, 0.76, 1.0)
	audio.sfx_pop()

	var star := int(target["star"])
	var xp_need := int(target.get("xp_next", 20 if star == 2 else 10))
	if int(target["xp"]) >= xp_need:
		if star == 1:
			target["xp"] = int(target["xp"]) - xp_need
			_open_evolution_modal(target, 2)
		elif star == 2:
			target["xp"] = int(target["xp"]) - xp_need
			_open_evolution_modal(target, 3)
		else:
			# 3-star Overfeed (초월 무한 성장!)
			while int(target["xp"]) >= xp_need:
				target["xp"] = int(target["xp"]) - xp_need
				target["overfeed"] = int(target.get("overfeed", 0)) + 1
				target["max_hp"] = int(round(float(target["max_hp"]) * 1.12))
				target["hp"] = target["max_hp"]
				target["dps"] = int(round(float(target["dps"]) * 1.12))
				audio.sfx_merge()
				if battle_board.board_units.has(target):
					battle_board.spawn_damage_popup(tpos + Vector3(0, 0.3, 0), "★ 초월 +%d!" % int(target["overfeed"]), Color("#ffd93d"), true)
				hud.show_caption("★ %s 초월 +%d! 전 스탯 +12%%!" % [str(target["name"]), int(target["overfeed"])])
	battle_board.rebuild_unit_meshes()

func _inherit_imprints(target: Dictionary, sac: Dictionary) -> String:
	return UnitOps.inherit_imprints(target, sac)

func _absorb_sacrifice(target: Dictionary, sac: Dictionary) -> bool:
	if target.is_empty() or sac.is_empty() or int(target["uid"]) == int(sac["uid"]):
		return false
	if bool(sac.get("locked", false)):
		hud.show_caption("[잠금] 잠긴 유닛은 제물로 덧접기할 수 없습니다!")
		return false
	bench.erase(sac)
	battle_board.board_units.erase(sac)
	# Auto-return equipped items from sacrificed unit (zero loss!)
	for eq_id: String in sac.get("items", []):
		item_bag.append(eq_id)
	sac["items"] = []
	if cores.has("devour_heart"):
		target["max_hp"] = int(target["max_hp"]) + 45
		target["hp"] = int(target["max_hp"])
		target["dps"] = int(target["dps"]) + 4
	var sac_from := Vector2(float(sac.get("x", float(target.get("x", 2.0)) - 0.85)), float(sac.get("z", float(target.get("z", 0.0)) + 0.30)))
	if not battle_board.board_units.has(sac):
		sac_from = Vector2(float(target.get("x", 2.0)) - 0.85, float(target.get("z", 0.0)) + 0.30)
	var sac_to := Vector2(float(target.get("x", 2.0)), float(target.get("z", 0.0)))
	var sac_fam := str(sac.get("family", "warrior"))
	var sac_pal_c := str((UnitOps.FAMILY_FOLD_TRAITS.get(sac_fam, {}) as Dictionary).get("color", "#f4b942"))
	if battle_board.board_units.has(target):
		battle_board.spawn_unfold_sacrifice_fx(sac_from, sac_to, str(sac["id"]), int(sac.get("star", 1)), sac_pal_c)
	var base_fold := UnitOps.calc_base_fold_value(target, sac)
	var real_fold := UnitOps.calc_xp_gain(target, base_fold, cores)
	var trait_msg := UnitOps.apply_fold_growth(target, sac, real_fold)
	var imp_msg := _inherit_imprints(target, sac)
	_grant_xp_and_check_evo(target, base_fold)
	var extra := (" · " + trait_msg) if trait_msg != "" else ""
	if imp_msg != "":
		extra += " · " + imp_msg
	hud.show_caption("[덧접기] %s + %s (+%d겹%s)" % [str(target["name"]), str(sac["name"]), real_fold, extra])
	return true

func _get_unit_sell_value(u: Dictionary) -> int:
	if u.is_empty():
		return 6
	var star := int(u.get("star", 1))
	var base_v := 6 if star == 1 else (15 if star == 2 else 32)
	var rar: String = str(u.get("rarity", "common"))
	if rar == "epic" or rar == "prism":
		base_v += 4
	elif rar == "rare":
		base_v += 2
	return base_v

func _on_unit_return_bench(uid: int) -> void:
	if phase != "deploy" and phase != "claw":
		return
	if bench.size() >= 9:
		hud.show_caption("대기석(9/9)이 가득 차서 회수할 수 없습니다!")
		return
	for i in range(battle_board.board_units.size()):
		if int(battle_board.board_units[i]["uid"]) == uid:
			var u: Dictionary = battle_board.board_units.pop_at(i)
			bench.append(u)
			inspected_uid = -1
			absorb_mode = false
			audio.sfx_pop()
			battle_board.rebuild_unit_meshes()
			hud.show_caption("↩ %s을(를) 대기석으로 회수했습니다." % str(u["name"]))
			_refresh_hud()
			return

func _on_unit_sell(uid: int) -> void:
	if phase != "deploy" and phase != "claw":
		return
	var u := _find_unit_by_uid(uid)
	if u.is_empty():
		return
	if bool(u.get("locked", false)):
		hud.show_caption("잠금된 유닛은 매각할 수 없습니다!")
		return
	var val := _get_unit_sell_value(u)
	for iid: String in u.get("items", []):
		item_bag.append(iid)
	var removed := false
	for i in range(battle_board.board_units.size()):
		if int(battle_board.board_units[i]["uid"]) == uid:
			battle_board.board_units.remove_at(i)
			removed = true
			break
	if not removed:
		for i in range(bench.size()):
			if int(bench[i]["uid"]) == uid:
				bench.remove_at(i)
				removed = true
				break
	if removed:
		coins += val
		inspected_uid = -1
		selected_bench_uid = -1
		absorb_mode = false
		audio.sfx_coin()
		battle_board.rebuild_unit_meshes()
		hud.show_caption("[골드] %s 매각! +%dG 획득 (장비는 가방으로 반환)" % [str(u["name"]), val])
		_refresh_hud()

func _on_auto_deploy_pressed() -> void:
	_guide_s2_deploy = true
	if phase != "deploy" and phase != "claw":
		return
	var max_board := 10 if relics.has("shelf") else 8
	if bench.is_empty() or battle_board.board_units.size() >= max_board:
		return
	var wdef: Dictionary = GameData.WAVES[clampi(wave - 1, 0, GameData.WAVES.size() - 1)]
	var active_lanes: Array = wdef.get("lanes", [1])
	if active_lanes.is_empty():
		active_lanes = [1]
	bench.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["star"]) != int(b["star"]):
			return int(a["star"]) > int(b["star"])
		return int(a["dps"]) + int(a["max_hp"]) / 10 > int(b["dps"]) + int(b["max_hp"]) / 10)
	var deployed := 0
	var slot_i := battle_board.board_units.size()
	while not bench.is_empty() and battle_board.board_units.size() < max_board:
		var u: Dictionary = bench.pop_at(0)
		var is_ranged := float(u.get("range", 1.1)) > 1.65
		var li := int(active_lanes[slot_i % active_lanes.size()])
		var lz: float = BattleBoard.LANE_ZS[clampi(li, 0, 2)] + randf_range(-0.42, 0.42)
		var lx: float = randf_range(1.65, 2.55) if is_ranged else randf_range(4.25, 5.15)
		var clamped := battle_board.clamp_arena_pos(Vector2(lx, lz))
		u["x"] = clamped.x; u["z"] = clamped.y
		u["home_x"] = clamped.x; u["home_z"] = clamped.y
		u["pop_angle"] = -PI * 0.5
		battle_board.board_units.append(u)
		battle_board.resolve_unit_separation(u)
		battle_board.spawn_unbox_burst_at(Vector2(float(u["x"]), float(u["z"])))
		deployed += 1
		slot_i += 1
	if deployed > 0:
		selected_bench_uid = -1
		inspected_uid = -1
		audio.sfx_pop()
		battle_board.rebuild_unit_meshes()
		hud.show_caption("[배치] 자동 배치 완료! %d기 전열/후열 포진" % deployed)
		_refresh_hud()

func _on_absorb_all_pressed(target_uid: int) -> void:
	var target := _find_unit_by_uid(target_uid)
	if target.is_empty():
		return
	absorb_mode = false
	var sacs: Array[Dictionary] = []
	for u: Dictionary in bench:
		if int(u["uid"]) != target_uid and int(u["star"]) == 1 and not bool(u.get("locked", false)):
			sacs.append(u)
	if sacs.is_empty():
		hud.show_caption("대기석에 덧접기할 잠금 해제된 1성 유닛이 없습니다.")
		return
	var total_xp := 0
	var last_imp := ""
	for s: Dictionary in sacs:
		bench.erase(s)
		for eq_id: String in s.get("items", []):
			item_bag.append(eq_id)
		s["items"] = []
		if cores.has("devour_heart"):
			target["max_hp"] = int(target["max_hp"]) + 45
			target["hp"] = int(target["max_hp"])
			target["dps"] = int(target["dps"]) + 4
		var bf := UnitOps.calc_base_fold_value(target, s)
		var rf := UnitOps.calc_xp_gain(target, bf, cores)
		UnitOps.apply_fold_growth(target, s, rf)
		total_xp += bf
		var im := _inherit_imprints(target, s)
		if im != "":
			last_imp = im
	_grant_xp_and_check_evo(target, total_xp)
	var extra := (" · " + last_imp) if last_imp != "" else ""
	hud.show_caption("[일괄 덧접기] 1성 %d기 합침! (+%d겹%s)" % [sacs.size(), UnitOps.calc_xp_gain(target, total_xp, cores), extra])
	_refresh_hud()

func _open_evolution_modal(target: Dictionary, next_star: int) -> void:
	pending_evo_uid = int(target["uid"])
	var choices := UnitOps.build_evo_choices(target, next_star)
	if choices.is_empty():
		pending_evo_uid = -1
		return
	hud.show_evolution(str(target["name"]), next_star, choices)

func _on_evolution_chosen(choice_id: String) -> void:
	hud.hide_evolution()
	var target := _find_unit_by_uid(pending_evo_uid)
	pending_evo_uid = -1
	if target.is_empty():
		return
	UnitOps.apply_evolution(target, choice_id)

	battle_board.rebuild_unit_meshes()
	battle_board.spawn_merge_effect_at(Vector2(float(target.get("x", 2.0)), float(target.get("z", 0.0))), int(target["star"]), str(target["name"]))
	hud.show_caption("★ %s %d성 전직 완료!" % [str(target["name"]), int(target["star"])])
	_refresh_hud()

func _on_bench_selected(uid: int) -> void:
	if _suppress_next_bench_click:
		_suppress_next_bench_click = false
		return
	selected_junk_idx = -1
	if absorb_mode and inspected_uid != -1 and inspected_uid != uid:
		var target := _find_unit_by_uid(inspected_uid)
		var sac := _find_unit_by_uid(uid)
		absorb_mode = false
		_absorb_sacrifice(target, sac)
		_refresh_hud()
		return
	absorb_mode = false
	var toggling_off := (inspected_uid == uid and selected_bench_uid == uid)
	inspected_uid = -1 if toggling_off else uid
	selected_bench_uid = -1 if selected_bench_uid == uid else uid
	battle_board.highlight_tiles((phase == "deploy" or phase == "claw") and selected_bench_uid != -1)
	_refresh_hud()

func _on_junk_selected(idx: int) -> void:
	selected_bench_uid = -1
	selected_junk_idx = -1 if selected_junk_idx == idx else idx
	battle_board.highlight_tiles(false)
	_refresh_hud()

func _reset_quarter_camera() -> void:
	cam_mode = "front"
	cam_side_view = false
	cam_yaw = 0.0
	cam_pitch = 0.78
	cam_dist = 21.0
	cam_target_x = 3.92
	cam_target_y = 0.55
	cam_target_z = -0.55
	battle_pan = Vector2.ZERO
	battle_zoom_offset = 0.0
	if hud != null and hud.btn_cam != null:
		hud.btn_cam.text = "시점:정면"

func _enter_free_cam() -> void:
	if cam_mode != "free":
		cam_mode = "free"
		cam_side_view = false
		if hud != null and hud.btn_cam != null:
			hud.btn_cam.text = "시점:자유"

func _cycle_cam_mode() -> void:
	match cam_mode:
		"front":
			cam_mode = "free"
			hud.btn_cam.text = "시점:자유"
			hud.show_caption("[시점] 자유 카메라 — 우클릭:회전 · 중클릭/빈바닥:이동 · 휠:줌 · R:초기화")
		"free":
			cam_mode = "auto"
			hud.btn_cam.text = "시점:집중"
		_:
			_reset_quarter_camera()

func _toggle_feel_mode() -> void:
	_apply_feel_mode(not reduce_motion, true)

func _add_trauma(amount: float) -> void:
	cam_trauma = clampf(cam_trauma + amount, 0.0, 1.0)

func _trigger_hit_stop(duration: float, slow: float = 0.06) -> void:
	if reduce_motion or _hit_stop_active:
		return
	_hit_stop_active = true
	_hit_stop_id += 1
	var my_id := _hit_stop_id
	Engine.time_scale = slow
	await get_tree().create_timer(duration, true, false, true).timeout
	if my_id == _hit_stop_id:
		Engine.time_scale = 1.0
		_hit_stop_active = false

func _on_battle_feedback(tier: String, pos: Vector3, sfx_tag: String) -> void:
	match sfx_tag:
		"hit": audio.sfx_hit(false)
		"hit_heavy": audio.sfx_hit(true)
		"crit": audio.sfx_crit()
		"enemy_die":
			audio.sfx_enemy_die()
			_feed_battle_loot_to_pusher(pos, false)
		"boss_die":
			audio.sfx_merge_3star()
			_feed_battle_loot_to_pusher(pos, true)
		"tell": audio.sfx_tell_warning()
		"boss_spawn": audio.sfx_tell_warning()
		"wave_finish": audio.sfx_merge()
		"merge2": audio.sfx_merge()
		"merge3": audio.sfx_merge_3star()
		"shop_hit": audio.sfx_fail()
		"skill_taunt": audio.sfx_skill("taunt")
		"skill_shield": audio.sfx_skill("shield")
		"skill_buff": audio.sfx_skill("buff")
		"skill_aoe": audio.sfx_skill("aoe")
		"skill_triple": audio.sfx_skill("triple")
		"skill_reflect": audio.sfx_skill("reflect")
		"skill_knockback": audio.sfx_skill("knockback")
	match tier:
		"small":
			_add_trauma(0.18 if sfx_tag == "hit" else 0.24)
			if sfx_tag == "enemy_die":
				_trigger_hit_stop(0.032, 0.12)
				if not reduce_motion:
					cam_zoom_punch = minf(cam_zoom_punch + 0.22, 0.65)
		"medium":
			_add_trauma(0.46)
			if not reduce_motion:
				cam_zoom_punch = minf(cam_zoom_punch + 0.38, 0.72)
			_trigger_hit_stop(0.050, 0.07)
		"large":
			_add_trauma(0.76)
			if not reduce_motion:
				cam_zoom_punch = minf(cam_zoom_punch + 0.60, 0.85)
			_trigger_hit_stop(0.090, 0.05)
		"wave_finish":
			_add_trauma(0.42)
			if not reduce_motion:
				cam_zoom_punch = minf(cam_zoom_punch + 0.50, 0.80)
			_trigger_hit_stop(0.18, 0.22)

func _toggle_speed() -> void:
	speed_mult = 2.0 if speed_mult == 1.0 else 1.0
	hud.btn_speed.text = "%dx 배속" % int(speed_mult)
	if meta != null:
		meta.set_setting("speed_mult", speed_mult)

func _toggle_mute() -> void:
	audio.set_muted(not audio.muted)
	hud.btn_mute.text = "음소거" if audio.muted else "소리 ON"
	if meta != null:
		meta.set_setting("muted", audio.muted)

func _extra_credit_cost() -> int:
	return 9 if cores.has("discount_coupon") else 12

func _try_claw_drop_or_brake() -> bool:
	_guide_s1_claw = true
	if claw_rig.claw_state == "descending":
		if claw_rig.request_drop_or_brake():
			audio.sfx_joystick_click()
			return true
		return false
	if claw_rig.claw_state != "idle":
		return false
	if free_credits > 0:
		free_credits -= 1
		if claw_rig.request_drop_or_brake():
			audio.sfx_joystick_click()
			_refresh_hud()
			return true
		free_credits += 1
		return false
	var ex_cost := _extra_credit_cost()
	if coins >= ex_cost:
		coins -= ex_cost
		if claw_rig.request_drop_or_brake():
			audio.sfx_joystick_click()
			hud.show_caption("추가 크레딧 투입! (-%dG)" % ex_cost)
			_refresh_hud()
			return true
		coins += ex_cost
		return false
	audio.sfx_fail()
	hud.show_caption("크레딧 소진! [배치로 ▶]를 눌러 전투를 준비하세요.")
	return false

func _on_multi_grab_scored(cnt: int) -> void:
	var tag := "TRIPLE JACKPOT!" if cnt >= 3 else "DOUBLE GRAB!"
	audio.sfx_merge_3star()
	_add_trauma(0.42 if cnt >= 3 else 0.30)
	cam_zoom_punch = maxf(cam_zoom_punch, 0.95 if cnt >= 3 else 0.70)
	_hitstop_t = 0.075 if cnt >= 3 else 0.055
	_add_claw_fever(45.0 if cnt >= 3 else 32.0)
	_rain_pusher_coins(8 if cnt >= 3 else 5)
	hud.show_ribbon_banner(tag, "동시 %d개 포획 · 푸셔 코인 폭포 투하!" % cnt, Color("#fff2b2"))
	hud.show_caption("★ %s (+%d 동시 인양 · 푸셔 코인 폭포!)" % [tag, cnt])

func _on_pusher_nudge_btn() -> void:
	if phase != "battle" or pusher_nudge_cd > 0.05 or pusher_rig == null:
		return
	pusher_rig.trigger_manual_nudge()
	pusher_nudge_cd = 10.0
	_add_trauma(0.18)
	audio.sfx_ceiling_thud(0.85)
	hud.show_caption("[강타] 푸셔 강타! 앞줄 스킬 구슬·상자를 강하게 밀어냅니다!")
	_refresh_hud()

func _on_drop_claw_btn() -> void:
	var in_claw := (phase == "claw" or phase == "emergency_claw")
	if in_claw and tilt_lock_timer <= 0.0 and not overtime_active:
		_try_claw_drop_or_brake()

func _on_side_view_btn() -> void:
	var in_claw := (phase == "claw" or phase == "emergency_claw")
	if in_claw:
		cam_side_view = not cam_side_view
		if hud != null and hud.btn_side_quick != null:
			hud.btn_side_quick.text = "정면 시점" if cam_side_view else "측면 조준"
		audio.sfx_joystick_click()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and hud != null and not hud.show_touch_pad:
		hud.set_touch_pad(true)
	if audio != null and not audio.is_bgm_started():
		if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey or event is InputEventJoypadButton:
			audio.ensure_bgm_started()
	if event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		_toggle_pause_menu()
		return
	if is_paused:
		return
	if event.is_action_pressed("claw_drop"):
		var in_claw := (phase == "claw" or phase == "emergency_claw")
		if in_claw and not hud.shop_overlay.visible and not hud.evo_overlay.visible and not hud.core_overlay.visible and not hud.end_overlay.visible and not hud.menu_overlay.visible:
			get_viewport().set_input_as_handled()
			if tilt_lock_timer <= 0.0 and not overtime_active:
				_try_claw_drop_or_brake()
	# Handle active board/bench unit drag in _input so GUI buttons & mobile touch never swallow drag motion or release!
	if dragging_unit_uid != -1 or bench_drag_uid != -1:
		if event is InputEventMouseMotion:
			_handle_active_drag_motion(event.position)
			if _unit_drag_moved or _bench_drag_moved:
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventScreenDrag and _touch_points.size() <= 1:
			_touch_points[event.index] = event.position
			_handle_active_drag_motion(event.position)
			if _unit_drag_moved or _bench_drag_moved:
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			var did_drag := _handle_active_drag_release(event.position)
			if did_drag:
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventScreenTouch and not event.pressed:
			_touch_points.erase(event.index)
			if _touch_points.is_empty():
				var did_drag := _handle_active_drag_release(event.position)
				if did_drag:
					get_viewport().set_input_as_handled()
					return

func _pan_camera_screen_delta(dx: float, dy: float) -> void:
	var scale := maxf(0.008, cam_dist * 0.0011)
	var forward := Vector2(-sin(cam_yaw), -cos(cam_yaw))
	var right := Vector2(cos(cam_yaw), -sin(cam_yaw))
	var delta_xz := right * (-dx * scale) + forward * (dy * scale)
	cam_target_x = clampf(cam_target_x + delta_xz.x, -14.0, 22.0)
	cam_target_z = clampf(cam_target_z + delta_xz.y, -14.0, 14.0)

func _unhandled_input(event: InputEvent) -> void:
	if is_paused:
		return
	var in_claw := (phase == "claw" or phase == "emergency_claw")
	if event.is_action_pressed("claw_shake"):
		_trigger_shake()
		return
	if in_claw and event.is_action_pressed("claw_side_view"):
		cam_side_view = not cam_side_view
		audio.sfx_joystick_click()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.meta_pressed or event.alt_pressed:
			return
		if event.keycode == KEY_R:
			cam_focus_zone = "auto"
			_reset_quarter_camera()
			hud.show_caption("[시점] 정면 팝업북 시점으로 초기화")
			return
		if event.keycode == KEY_1:
			_set_cam_focus_zone("all"); return
		if event.keycode == KEY_2:
			_set_cam_focus_zone("claw"); return
		if event.keycode == KEY_3:
			_set_cam_focus_zone("pusher"); return
		if event.keycode == KEY_4:
			_set_cam_focus_zone("battle"); return
		if in_claw and event.keycode == KEY_SPACE:
			if tilt_lock_timer <= 0.0 and not overtime_active:
				_try_claw_drop_or_brake()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch_points[event.index] = event.position
			if _touch_points.size() == 2:
				var pts := _touch_points.values()
				var p0: Vector2 = pts[0]
				var p1: Vector2 = pts[1]
				_touch_prev_dist = p0.distance_to(p1)
				_touch_prev_center = (p0 + p1) * 0.5
				_touch_prev_angle = (p1 - p0).angle()
		else:
			_touch_points.erase(event.index)
	elif event is InputEventScreenDrag:
		_touch_points[event.index] = event.position
		if _touch_points.size() >= 2:
			_enter_free_cam()
			var pts := _touch_points.values()
			var p0: Vector2 = pts[0]
			var p1: Vector2 = pts[1]
			var cur_dist := p0.distance_to(p1)
			var cur_center := (p0 + p1) * 0.5
			var cur_angle := (p1 - p0).angle()
			if _touch_prev_dist > 10.0:
				cam_dist = clampf(cam_dist - (cur_dist - _touch_prev_dist) * 0.035, 5.0, 38.0)
			var ang_diff := wrapf(cur_angle - _touch_prev_angle, -PI, PI)
			cam_yaw -= ang_diff * 0.85
			var c_delta := cur_center - _touch_prev_center
			_pan_camera_screen_delta(c_delta.x, c_delta.y)
			_touch_prev_dist = cur_dist
			_touch_prev_center = cur_center
			_touch_prev_angle = cur_angle
			return
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if cam_mode == "free":
				cam_dist = clampf(cam_dist - 1.15, 5.0, 38.0)
			else:
				battle_zoom_offset = clampf(battle_zoom_offset - 1.15, -14.0, 16.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if cam_mode == "free":
				cam_dist = clampf(cam_dist + 1.15, 5.0, 38.0)
			else:
				battle_zoom_offset = clampf(battle_zoom_offset + 1.15, -14.0, 16.0)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			dragging_cam = event.pressed
			if event.pressed:
				_enter_free_cam()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_cam_rmb_start = event.position
				_cam_rmb_dragged = false
				if Input.is_key_pressed(KEY_SHIFT):
					dragging_cam = true
					cam_orbiting = false
					_enter_free_cam()
				else:
					cam_orbiting = true
					dragging_cam = false
			else:
				var was_click := (not _cam_rmb_dragged)
				cam_orbiting = false
				dragging_cam = false
				if in_claw and was_click:
					cam_side_view = not cam_side_view
					audio.sfx_joystick_click()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_cam_pan_left = false
				if in_claw:
					var m_hit := _raycast_claw_bin_plane(event.position)
					if bool(m_hit["inside"]) and tilt_lock_timer <= 0.0 and not overtime_active:
						_claw_press_active = true
						_claw_press_start = event.position
						_claw_touch_pos = event.position
						_claw_dragged = false
					elif not _try_tap_pusher(event.position):
						var handled := _try_raycast_deploy(event.position)
						if not handled:
							_cam_pan_left = true
				elif phase == "deploy" or phase == "battle":
					if not _try_tap_pusher(event.position):
						var handled := _try_raycast_deploy(event.position)
						if not handled:
							_cam_pan_left = true
			else:
				_cam_pan_left = false
				if _claw_press_active:
					_claw_press_active = false
					if in_claw and not _claw_dragged and tilt_lock_timer <= 0.0 and not overtime_active:
						if claw_rig.request_drop_or_brake():
							audio.sfx_joystick_click()
				_handle_active_drag_release(event.position)
	elif event is InputEventMouseMotion:
		if _claw_press_active:
			_claw_touch_pos = event.position
			if event.position.distance_to(_claw_press_start) > 16.0:
				_claw_dragged = true
		if cam_orbiting:
			if event.position.distance_to(_cam_rmb_start) > 5.0:
				_cam_rmb_dragged = true
				_enter_free_cam()
			if _cam_rmb_dragged:
				cam_yaw -= event.relative.x * 0.0065
				cam_pitch = clampf(cam_pitch + event.relative.y * 0.0055, 0.16, 1.42)
		elif dragging_cam or _cam_pan_left:
			_enter_free_cam()
			_pan_camera_screen_delta(event.relative.x, event.relative.y)
		elif (phase == "deploy" or phase == "claw") and selected_bench_uid != -1:
			var mpos := _raycast_cutting_mat(event.position)
			battle_board.set_drop_preview(bool(mpos["hit"]), mpos["pos_xz"])

func _handle_active_drag_motion(screen_pos: Vector2) -> void:
	var can_arrange := (phase == "deploy" or phase == "claw")
	if dragging_unit_uid != -1 and can_arrange:
		if not _unit_drag_moved and screen_pos.distance_to(_unit_drag_start_screen) > 7.0:
			_unit_drag_moved = true
			battle_board.dragged_unit_uid = dragging_unit_uid
			if inspected_uid != -1:
				inspected_uid = -1
				_refresh_hud()
		if _unit_drag_moved:
			var mpos := _raycast_cutting_mat(screen_pos)
			if bool(mpos["hit"]):
				var du := _find_unit_by_uid(dragging_unit_uid)
				if not du.is_empty():
					var p := battle_board.clamp_arena_pos(mpos["pos_xz"])
					if phase == "battle":
						_tactical_drop_xz = p
						battle_board.set_merge_preview(false)
						battle_board.set_drop_preview(true, p)
					else:
						du["x"] = p.x; du["z"] = p.y
						du["home_x"] = p.x; du["home_z"] = p.y
						var mtgt := battle_board.find_unit_near(p, 0.78, dragging_unit_uid)
						if not mtgt.is_empty() and not bool(du.get("locked", false)):
							_drag_merge_target_uid = int(mtgt["uid"])
							battle_board.set_merge_preview(true, Vector2(float(mtgt["x"]), float(mtgt["z"])))
							battle_board.set_drop_preview(false)
						else:
							_drag_merge_target_uid = -1
							battle_board.set_merge_preview(false)
							battle_board.set_drop_preview(true, p)
	elif bench_drag_uid != -1:
		if not _bench_drag_moved and screen_pos.distance_to(_bench_drag_start_screen) > 7.0:
			_bench_drag_moved = true
			if inspected_uid != -1:
				inspected_uid = -1
				_refresh_hud()
		if _bench_drag_moved:
			var bu_g := _find_unit_by_uid(bench_drag_uid)
			var b_label := "%s %s" % ["★".repeat(int(bu_g.get("star", 1))), str(bu_g.get("name", ""))] if not bu_g.is_empty() else ""
			var mpos := _raycast_cutting_mat(screen_pos)
			if bool(mpos["hit"]):
				var p := battle_board.clamp_arena_pos(mpos["pos_xz"])
				var mtgt := battle_board.find_unit_near(p, 0.82)
				if not mtgt.is_empty():
					battle_board.set_merge_preview(true, Vector2(float(mtgt["x"]), float(mtgt["z"])))
					battle_board.set_drop_preview(false)
					hud.set_drag_ghost(true, "★ " + b_label + " → 덧접기!", screen_pos, true)
				elif can_arrange:
					battle_board.set_merge_preview(false)
					battle_board.set_drop_preview(true, p)
					hud.set_drag_ghost(true, b_label + " (배치)", screen_pos, false)
			else:
				battle_board.set_merge_preview(false)
				battle_board.set_drop_preview(false)
				hud.set_drag_ghost(true, b_label, screen_pos, false)

func _handle_active_drag_release(screen_pos: Vector2) -> bool:
	var did_drag := false
	var can_arrange := (phase == "deploy" or phase == "claw")
	if dragging_unit_uid != -1:
		var du := _find_unit_by_uid(dragging_unit_uid)
		var released_uid := dragging_unit_uid
		var was_drag := _unit_drag_moved
		if was_drag:
			did_drag = true
			if phase == "battle" and not du.is_empty():
				if battle_board.execute_tactical_redeploy(du, _tactical_drop_xz):
					audio.sfx_joystick_click()
					hud.show_caption("[전술 이동] %s 재배치 완료! (쿨타임 6초)" % str(du.get("name", "영웅")))
			elif _drag_merge_target_uid != -1 and not du.is_empty():
				var tgt := _find_unit_by_uid(_drag_merge_target_uid)
				if not tgt.is_empty() and _absorb_sacrifice(tgt, du):
					inspected_uid = -1
					battle_board.rebuild_unit_meshes()
				else:
					du["x"] = _drag_orig_pos.x; du["z"] = _drag_orig_pos.y
					du["home_x"] = _drag_orig_pos.x; du["home_z"] = _drag_orig_pos.y
			elif not du.is_empty():
				var vp_h := get_viewport().get_visible_rect().size.y
				if screen_pos.y >= vp_h - 86.0 and bench.size() < 9:
					_on_unit_return_bench(released_uid)
				else:
					battle_board.resolve_unit_separation(du)
					audio.sfx_joystick_click()
					inspected_uid = -1
		else:
			# Clean tap without dragging -> toggle unit inspector popup
			inspected_uid = -1 if inspected_uid == released_uid else released_uid
		dragging_unit_uid = -1
		_tactical_drag_slow = false
		battle_board.dragged_unit_uid = -1
		_unit_drag_moved = false
		_drag_merge_target_uid = -1
		battle_board.set_drop_preview(false)
		battle_board.set_merge_preview(false)
		_refresh_hud()
	if bench_drag_uid != -1:
		var bu := _find_unit_by_uid(bench_drag_uid)
		var b_uid_cur := bench_drag_uid
		var was_b_drag := _bench_drag_moved
		bench_drag_uid = -1
		_bench_drag_moved = false
		hud.set_drag_ghost(false)
		battle_board.set_drop_preview(false)
		battle_board.set_merge_preview(false)
		if was_b_drag:
			did_drag = true
			_suppress_next_bench_click = true
			inspected_uid = -1
			if not bu.is_empty():
				if _bench_hover_uid != -1 and _bench_hover_uid != b_uid_cur:
					var btgt := _find_unit_by_uid(_bench_hover_uid)
					if not btgt.is_empty() and _absorb_sacrifice(btgt, bu):
						selected_bench_uid = -1
						_refresh_hud()
				else:
					var bmhit := _raycast_cutting_mat(screen_pos)
					if bool(bmhit["hit"]):
						var bp := battle_board.clamp_arena_pos(bmhit["pos_xz"])
						var mtgt := battle_board.find_unit_near(bp, 0.82)
						if not mtgt.is_empty():
							if _absorb_sacrifice(mtgt, bu):
								selected_bench_uid = -1
								battle_board.rebuild_unit_meshes()
								_refresh_hud()
						elif can_arrange:
							selected_bench_uid = b_uid_cur
							_try_raycast_deploy(screen_pos)
	return did_drag

func _raycast_claw_bin_plane(screen_pos: Vector2) -> Dictionary:
	var vp_pos := screen_pos
	var from := camera.project_ray_origin(vp_pos)
	var dir := camera.project_ray_normal(vp_pos)
	if absf(dir.y) < 0.001:
		return {"inside": false, "local_xz": Vector2.ZERO}
	var plane_y := CLAW_BASE_Y + 0.85
	var t := (plane_y - from.y) / dir.y
	if t <= 0.0:
		return {"inside": false, "local_xz": Vector2.ZERO}
	var hit := from + dir * t
	var lx := hit.x - BIN_CX
	var lz := hit.z - CLAW_CZ
	var inside := absf(lx) <= (ClawRig.BIN_W * 0.5 + 0.12) and absf(lz) <= (ClawRig.BIN_D * 0.5 + 0.12)
	return {"inside": inside, "local_xz": Vector2(lx, lz)}

func _raycast_pusher_plane(screen_pos: Vector2) -> Dictionary:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return {"inside": false, "local_x": 0.0}
	var t := (0.45 - from.y) / dir.y
	if t <= 0.0:
		return {"inside": false, "local_x": 0.0}
	var hit := from + dir * t
	var lx := hit.x - BIN_CX
	var lz := hit.z - PUSHER_CZ
	var inside := absf(lx) <= (PusherRig.DECK_W * 0.5 + 0.10) and absf(lz) <= (PusherRig.DECK_D * 0.5 + 0.10)
	return {"inside": inside, "local_x": lx}

func _try_tap_pusher(screen_pos: Vector2) -> bool:
	if pusher_rig == null:
		return false
	var phit := _raycast_pusher_plane(screen_pos)
	if not bool(phit["inside"]):
		return false
	if pusher_free_tokens > 0:
		pusher_free_tokens -= 1
		pusher_rig.drop_pusher_token(float(phit["local_x"]), 1)
		hud.show_caption("[코인] 무료 푸셔 추 투하! (남은 무료 %d개)" % pusher_free_tokens)
		return true
	if coins >= 5:
		coins -= 5
		pusher_rig.drop_pusher_token(float(phit["local_x"]), 1)
		hud.refresh_fast(coins, shop_hp)
		return true
	hud.show_caption("[코인] 푸셔 투하에는 5G가 필요합니다!")
	return true

func _on_claw_pusher_feed_dropped(_spec: Dictionary) -> void:
	if pusher_rig != null:
		pusher_rig.feed_from_left_chute()
	audio.sfx_coin()
	_add_trauma(0.10)
	hud.show_caption("[코인] 출구 낙하 → 푸셔 머신으로 직행 투입!")

func _on_perfect_clamp_scored(_wpos: Vector3) -> void:
	audio.sfx_merge()
	_add_trauma(0.22)
	cam_zoom_punch = maxf(cam_zoom_punch, 0.55)
	_hitstop_t = 0.045
	_add_claw_fever(25.0)
	hud.show_ribbon_banner("PERFECT CLAMP!", "타이밍 포획! 집게 악력 +16%", Color("#ffe799"))

func _on_prize_slipped_midair(_wpos: Vector3) -> void:
	audio.sfx_fail()
	_add_trauma(0.12)
	_add_claw_fever(14.0)
	hud.show_caption("앗! 들어올리다 미끄러졌다! 아깝다! (피버 +14%)")

func _on_target_prize_changed(spec: Dictionary, world_pos: Vector3) -> void:
	if hud == null:
		return
	var in_claw := (phase == "claw" or phase == "emergency_claw")
	if not in_claw or spec.is_empty():
		hud.set_target_prize_tag("")
		return
	var kind: String = str(spec.get("kind", ""))
	var txt := ""
	if kind == "prism":
		txt = "★ 프리즘 캡슐 · 2성+25G"
	elif kind == "tag_hazard":
		txt = "⚠ 검수 태그 (피하세요!)"
	elif kind == "junk":
		var jn: String = str(GameData.JUNK_TYPES.get(str(spec.get("junk_id", "")), {}).get("name", "보강 부품"))
		txt = "[부품] %s · 강화 부품" % jn
	elif kind == "capsule":
		txt = "[캡슐] 가챠 캡슐 · 랜덤 영웅"
	elif kind == "unit":
		var uid: String = str(spec.get("unit_id", "warrior"))
		var uname := uid
		for ud: Dictionary in GameData.UNITS:
			if str(ud["id"]) == uid:
				uname = str(ud["name"])
				break
		var rar := str(spec.get("rarity", "common"))
		if rar == "epic" or bool(spec.get("gold_special", false)):
			txt = "★ 금박 %s · 코인 +4" % uname
		else:
			txt = "[영웅] %s ★1 · 코인 +2" % uname
	var spos := Vector2(-1, -1)
	if camera != null and not camera.is_position_behind(world_pos):
		spos = camera.unproject_position(world_pos + Vector3(0.45, 0.25, 0.0))
	hud.set_target_prize_tag(txt, spos)

func _add_claw_fever(amount: float) -> void:
	if claw_rig == null or claw_rig.fever_claw_active:
		return
	claw_fever = clampf(claw_fever + amount, 0.0, 100.0)
	if claw_fever >= 100.0:
		claw_rig.fever_claw_active = true
		audio.sfx_merge_3star()
		_add_trauma(0.26)
		hud.show_ribbon_banner("GOLDEN FEVER!", "다음 1회 초강력 황금 집게 발동!", Color("#ffe875"))

func _feed_battle_loot_to_pusher(world_pos: Vector3, is_boss: bool) -> void:
	if pusher_rig == null:
		return
	var orbs: Array[String] = ["fire", "lightning", "frost", "heal"]
	if is_boss:
		var drops: Array[String] = ["coin_weight", "coin_weight", "coin_weight", "coin_weight", "coin_weight", "coin_weight", orbs[randi() % orbs.size()], orbs[randi() % orbs.size()], "jackpot_gear"]
		for i in range(drops.size()):
			var k: String = drops[i]
			var d := float(i) * 0.06
			if d <= 0.01:
				pusher_rig.launch_loot_from_world(world_pos, k)
			else:
				get_tree().create_timer(d).timeout.connect(func():
					if is_instance_valid(pusher_rig):
						pusher_rig.launch_loot_from_world(world_pos, k))
	else:
		var coin_cnt := 2 if randf() < 0.45 else 1
		for i in range(coin_cnt):
			if i == 0:
				pusher_rig.launch_loot_from_world(world_pos, "coin_weight")
			else:
				get_tree().create_timer(0.08).timeout.connect(func():
					if is_instance_valid(pusher_rig):
						pusher_rig.launch_loot_from_world(world_pos, "coin_weight"))
		if randf() < 0.30:
			var orb_k: String = orbs[randi() % orbs.size()]
			get_tree().create_timer(0.14).timeout.connect(func():
				if is_instance_valid(pusher_rig):
					pusher_rig.launch_loot_from_world(world_pos, orb_k))

func _rain_pusher_coins(count: int) -> void:
	if pusher_rig == null:
		return
	for i in range(count):
		var delay := float(i) * 0.09
		if delay <= 0.01:
			pusher_rig.spawn_item_from_chute("coin_weight")
		else:
			get_tree().create_timer(delay).timeout.connect(func():
				if is_instance_valid(pusher_rig):
					pusher_rig.spawn_item_from_chute("coin_weight"))

func _register_pusher_chain(is_big: bool) -> void:
	_pusher_chain_count += 1
	_pusher_chain_timer = 2.6
	audio.sfx_coin()
	_add_trauma(0.14 if is_big else 0.06)
	if _pusher_chain_count >= 2:
		cam_zoom_punch = maxf(cam_zoom_punch, 0.25 + minf(0.45, float(_pusher_chain_count) * 0.08))
		hud.show_chain_badge("CHAIN ×%d!" % _pusher_chain_count)
		if _pusher_chain_count >= 3:
			coins += 2
			hud.refresh_fast(coins, shop_hp)

func _on_pusher_item_dropped(kind: String, _world_pos: Vector3) -> void:
	if kind == "coin_weight":
		coins += 1
		_register_pusher_chain(false)
		hud.refresh_fast(coins, shop_hp)
		return
	_register_pusher_chain(true)
	if not _first_pusher_chain_shown:
		_first_pusher_chain_shown = true
		hud.show_ribbon_banner("3단 연쇄 발동!", "뽑기 → 푸셔 낙하 → 전장 지원!", Color("#80f0ff"))
	if kind == "jackpot_gear":
		var it: Dictionary = GameData.ITEMS[randi() % GameData.ITEMS.size()]
		item_bag.append(String(it["id"]))
		if battle_board != null and battle_board.has_method("spawn_pusher_skill_arc"):
			battle_board.spawn_pusher_skill_arc(_world_pos, kind)
		audio.sfx_merge()
		_add_trauma(0.42)
		cam_zoom_punch = maxf(cam_zoom_punch, 0.34)
		_trigger_hit_stop(0.055, 0.08)
		hud.show_caption("★ 푸셔 잭팟! 황금 장비 [%s] 획득!" % String(it["name"]))
		_refresh_hud()
		return
	if phase == "battle":
		_wave_pusher_skills += 1
		if battle_board != null and battle_board.has_method("spawn_pusher_skill_arc"):
			battle_board.spawn_pusher_skill_arc(_world_pos, kind, func():
				if phase != "battle":
					return
				var msg: String = battle_board.trigger_pusher_skill(kind)
				audio.sfx_pop()
				_add_trauma(0.32)
				cam_zoom_punch = maxf(cam_zoom_punch, 0.28)
				_trigger_hit_stop(0.045, 0.08)
				if msg != "":
					hud.show_caption(msg))
		else:
			var msg: String = battle_board.trigger_pusher_skill(kind)
			audio.sfx_pop()
			_add_trauma(0.28)
			if msg != "":
				hud.show_caption(msg)
	else:
		if pusher_skill_queue.size() < 3:
			pusher_skill_queue.append(kind)
			audio.sfx_coin()
			hud.show_caption("★ 전투 스킬 충전 (%d/3)! 전투 시작 시 자동 발동!" % pusher_skill_queue.size())
		else:
			coins += 4
			audio.sfx_coin()
			hud.refresh_fast(coins, shop_hp)
			hud.show_caption("★ 스킬 슬롯 가득 참 → +4G 환전!")

func _raycast_cutting_mat(screen_pos: Vector2) -> Dictionary:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return {"hit": false, "pos_xz": Vector2.ZERO}
	var t := (0.27 - from.y) / dir.y
	if t <= 0.0:
		return {"hit": false, "pos_xz": Vector2.ZERO}
	var hp := from + dir * t
	var inside := hp.x >= (BattleBoard.ARENA_MIN_X - 0.35) and hp.x <= (BattleBoard.ARENA_MAX_X + 0.35) and hp.z >= (BattleBoard.ARENA_MIN_Z - 0.25) and hp.z <= (BattleBoard.ARENA_MAX_Z + 0.25)
	return {"hit": inside, "pos_xz": Vector2(hp.x, hp.z)}

func _try_raycast_deploy(screen_pos: Vector2) -> bool:
	var mhit := _raycast_cutting_mat(screen_pos)
	if not bool(mhit["hit"]):
		if inspected_uid != -1:
			inspected_uid = -1
			absorb_mode = false
			_refresh_hud()
		return false
	var click_xz: Vector2 = battle_board.clamp_arena_pos(mhit["pos_xz"])
	var existing: Dictionary = battle_board.find_unit_near(click_xz, 0.68)

	if phase != "deploy" and phase != "claw":
		if not existing.is_empty():
			if phase == "battle" and battle_board.redeploy_cd <= 0.0 and int(existing.get("hp", 0)) > 0:
				dragging_unit_uid = int(existing["uid"])
				_tactical_drag_slow = true
				_unit_drag_start_screen = screen_pos
				_unit_drag_moved = false
				_drag_orig_pos = Vector2(float(existing["x"]), float(existing["z"]))
				_tactical_drop_xz = _drag_orig_pos
				_drag_merge_target_uid = -1
				battle_board.set_drop_preview(true, _drag_orig_pos)
				return true
			var clicked_uid := int(existing["uid"])
			inspected_uid = -1 if inspected_uid == clicked_uid else clicked_uid
			_refresh_hud()
			return true
		if inspected_uid != -1:
			inspected_uid = -1
			absorb_mode = false
			_refresh_hud()
		return false

	if selected_junk_idx != -1 and not existing.is_empty():
		var jk: String = junk_bag.pop_at(selected_junk_idx)
		selected_junk_idx = -1
		match jk:
			"rock": existing["max_hp"] = int(existing["max_hp"]) + 55; existing["hp"] = existing["max_hp"]
			"can": existing["armor"] = int(existing["armor"]) + 4
			"rubberduck": existing["atk_spd"] = float(existing["atk_spd"]) + 0.06
		existing["pop_angle"] = -0.6
		if cores.has("alchemy_bin") and randf() < 0.45:
			var bonus_imp := GameData.roll_imprint("rare")
			var im_msg := _inherit_imprints(existing, {"imprints": [bonus_imp]})
			if im_msg != "":
				hud.show_caption("[연금] 연금술 공방 발동! %s" % im_msg)
		if relics.has("sawdust"):
			existing["max_hp"] = int(existing["max_hp"]) + 35
			existing["hp"] = existing["max_hp"]
			existing["dps"] = int(existing["dps"]) + 3
		hud.show_caption("[보강] %s에게 %s!" % [existing["name"], GameData.JUNK_TYPES[jk]["stat_text"]])
		_refresh_hud()
		return true

	if selected_bench_uid != -1:
		var bidx := -1
		for i in range(bench.size()):
			if int(bench[i]["uid"]) == selected_bench_uid:
				bidx = i
				break
		if bidx == -1:
			return false
		var max_board := 10 if relics.has("shelf") else 8
		if battle_board.board_units.size() >= max_board:
			hud.show_caption("최대 배치(%d기) 도달!" % max_board)
			return true
		var u: Dictionary = bench.pop_at(bidx)
		u["x"] = click_xz.x; u["z"] = click_xz.y
		u["home_x"] = click_xz.x; u["home_z"] = click_xz.y
		u["pop_angle"] = -PI * 0.5
		battle_board.board_units.append(u)
		battle_board.resolve_unit_separation(u)
		inspected_uid = -1
		selected_bench_uid = -1
		battle_board.highlight_tiles(false)
		battle_board.set_drop_preview(false)
		audio.sfx_pop()
		battle_board.spawn_unbox_burst_at(Vector2(float(u["x"]), float(u["z"])))
		hud.show_caption("[배치] %s 언박싱! 종이 인형 팝업!" % u["name"])
		battle_board.rebuild_unit_meshes()
		_refresh_hud()
		return true

	if not existing.is_empty():
		# Start potential drag; ONLY open inspector on release if mouse did NOT drag!
		dragging_unit_uid = int(existing["uid"])
		_unit_drag_start_screen = screen_pos
		_unit_drag_moved = false
		_drag_orig_pos = Vector2(float(existing["x"]), float(existing["z"]))
		_drag_merge_target_uid = -1
		battle_board.set_drop_preview(true, _drag_orig_pos)
		return true

	if inspected_uid != -1:
		inspected_uid = -1
		absorb_mode = false
		_refresh_hud()
	return false

func _physics_process(delta: float) -> void:
	if is_paused:
		return
	if phase == "claw" or phase == "emergency_claw":
		if tilt_lock_timer > 0.0:
			tilt_lock_timer = maxf(0.0, tilt_lock_timer - delta)
		if not overtime_active:
			aim_timer = maxf(0.0, aim_timer - delta)
			if aim_timer <= 5.0 and aim_timer > 0.0:
				var sec := int(ceil(aim_timer))
				if sec != _last_countdown_sec:
					_last_countdown_sec = sec
					audio.sfx_countdown_tick(sec <= 2)
			if aim_timer <= 0.0:
				if claw_rig.claw_state == "idle":
					_finish_claw_phase()
					return
				else:
					overtime_active = true
					hud.show_caption("[!] 시간 종료! 현재 인양 중인 경품까지 완료!")

		var act_vec := Input.get_vector("claw_left", "claw_right", "claw_up", "claw_down")
		var raw_x := act_vec.x
		var raw_z := act_vec.y
		if hud.joy_vec.length() > 0.08:
			raw_x = clampf(raw_x + hud.joy_vec.x, -1.0, 1.0)
			raw_z = clampf(raw_z + hud.joy_vec.y, -1.0, 1.0)
		var raw_dir := Vector2(raw_x, raw_z)
		if tilt_lock_timer <= 0.0 and raw_dir != Vector2.ZERO and _was_moving_dir == Vector2.ZERO and claw_rig.claw_state == "idle":
			audio.sfx_joystick_click()
		_was_moving_dir = raw_dir

		var move_dir := Vector2.ZERO
		if tilt_lock_timer <= 0.0 and not overtime_active and raw_dir != Vector2.ZERO:
			var cam_right := camera.global_basis.x
			cam_right.y = 0.0
			cam_right = cam_right.normalized()
			var cam_back := camera.global_basis.z
			cam_back.y = 0.0
			cam_back = cam_back.normalized()
			var world_v := cam_right * raw_x + cam_back * raw_z
			move_dir = Vector2(world_v.x, world_v.z).normalized() * minf(1.0, raw_dir.length())

		var fine := mods.has("fine_gear") and Input.is_action_pressed("claw_fine")
		var aim_screen := _claw_touch_pos if _claw_press_active else get_viewport().get_mouse_position()
		var m_aim := _raycast_claw_bin_plane(aim_screen)
		var use_mouse := (tilt_lock_timer <= 0.0 and not overtime_active and raw_dir == Vector2.ZERO and bool(m_aim["inside"]))
		claw_rig.step_claw(delta, move_dir, fine, use_mouse, m_aim["local_xz"])
		audio.set_motor_state(claw_rig.current_move_ratio, claw_rig.current_winch_ratio, claw_rig.carrying_prize)
		var t_txt := "%.1fs" % aim_timer
		if t_txt != _last_timer_txt:
			_last_timer_txt = t_txt
			hud.lbl_timer.text = t_txt
		var g_txt := ""
		if overtime_active:
			g_txt = "[!] 오버타임 인양 중!"
		elif tilt_lock_timer > 0.0:
			g_txt = "[TILT] 잠금 %.1fs" % tilt_lock_timer
		else:
			g_txt = ("무료 크레딧 %d회 (추가 %dG)" % [free_credits, _extra_credit_cost()]) if free_credits > 0 else ("추가 크레딧 %dG · 배치 가능" % _extra_credit_cost())
		if g_txt != _last_grabs_txt:
			_last_grabs_txt = g_txt
			hud.lbl_grabs.text = g_txt
	elif phase == "battle":
		if pusher_nudge_cd > 0.0:
			var prev_s := int(ceil(pusher_nudge_cd))
			pusher_nudge_cd = maxf(0.0, pusher_nudge_cd - delta)
			if int(ceil(pusher_nudge_cd)) != prev_s:
				_refresh_hud()
		var eff_spd := speed_mult * (0.35 if _tactical_drag_slow else 1.0)
		battle_board.step_battle(delta, _get_synergy_counts(), eff_spd)
		var bt_txt := "%ds" % int(battle_board.battle_timer)
		if bt_txt != _last_timer_txt:
			_last_timer_txt = bt_txt
			hud.lbl_timer.text = bt_txt
		_dps_refresh_t -= delta
		if _dps_refresh_t <= 0.0:
			_dps_refresh_t = 0.25
			hud.update_dps_meter(battle_board.get_dps_report())
			hud.update_battle_tactics_ui(
				battle_board.get_squad_progress(),
				battle_board.can_early_call(),
				pusher_nudge_cd,
				pusher_rig.get_cliff_ready_count() if pusher_rig != null else 0
			)
		hud.lbl_boss.visible = false
	else:
		if _last_timer_txt != "배치":
			_last_timer_txt = "배치"
			hud.lbl_timer.text = "배치"

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if meta != null:
			meta.flush_save()

func _process(delta: float) -> void:
	if meta != null:
		meta.tick_save(delta / maxf(Engine.time_scale, 0.0001))
	battle_board.step_visuals(delta)
	if diorama != null:
		pass

	var in_claw := (phase == "claw" or phase == "emergency_claw")
	# Keyboard camera pan & orbit (Arrow keys & Q/E always; WASD also pans when not in claw phase)
	var k_pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or (not in_claw and Input.is_key_pressed(KEY_A)):
		k_pan.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or (not in_claw and Input.is_key_pressed(KEY_D)):
		k_pan.x += 1.0
	if Input.is_key_pressed(KEY_UP) or (not in_claw and Input.is_key_pressed(KEY_W)):
		k_pan.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or (not in_claw and Input.is_key_pressed(KEY_S)):
		k_pan.y += 1.0
	var k_rot := 0.0
	if Input.is_key_pressed(KEY_Q):
		k_rot -= 1.0
	if Input.is_key_pressed(KEY_E):
		k_rot += 1.0
	if k_pan != Vector2.ZERO or k_rot != 0.0:
		_enter_free_cam()
		var real_dt_k := delta / maxf(Engine.time_scale, 0.0001)
		cam_yaw += k_rot * 1.45 * real_dt_k
		var fwd := Vector2(-sin(cam_yaw), -cos(cam_yaw))
		var rgt := Vector2(cos(cam_yaw), -sin(cam_yaw))
		var mv := (rgt * k_pan.x - fwd * k_pan.y) * (9.5 * real_dt_k)
		cam_target_x = clampf(cam_target_x + mv.x, -14.0, 22.0)
		cam_target_z = clampf(cam_target_z + mv.y, -14.0, 14.0)

	var vp_size := get_viewport().get_visible_rect().size
	var mpos := get_viewport().get_mouse_position()
	var nx := clampf((mpos.x / maxf(1.0, vp_size.x)) * 2.0 - 1.0, -1.0, 1.0)
	var ny := clampf((mpos.y / maxf(1.0, vp_size.y)) * 2.0 - 1.0, -1.0, 1.0)
	if cam_mode == "free":
		cam_parallax_yaw = lerpf(cam_parallax_yaw, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		cam_parallax_pitch = lerpf(cam_parallax_pitch, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	else:
		var p_yaw_deg := 1.6 if cam_mode == "front" else 7.0
		var p_pitch_deg := 0.8 if cam_mode == "front" else 3.2
		cam_parallax_yaw = lerpf(cam_parallax_yaw, -nx * deg_to_rad(p_yaw_deg), clampf(8.0 * delta, 0.0, 1.0))
		cam_parallax_pitch = lerpf(cam_parallax_pitch, ny * deg_to_rad(p_pitch_deg), clampf(8.0 * delta, 0.0, 1.0))

	if cam_mode != "free":
		var want_x := 3.45
		var want_y := 0.72
		var want_z := -0.25
		var want_dist := 20.5
		if cam_focus_zone == "all":
			want_x = 3.05 + battle_pan.x * 0.5; want_y = 1.30; want_z = 0.08 + battle_pan.y * 0.5
			want_dist = clampf(19.4 + battle_zoom_offset, 6.5, 32.0)
			cam_yaw = lerpf(cam_yaw, -0.35, clampf(8.0 * delta, 0.0, 1.0))
			cam_pitch = lerpf(cam_pitch, 0.46, clampf(8.0 * delta, 0.0, 1.0))
		elif cam_focus_zone == "claw":
			want_x = BIN_CX + 2.55; want_y = 1.45; want_z = 0.20
			want_dist = clampf(17.6 + battle_zoom_offset * 0.4, 6.5, 24.0)
			cam_yaw = lerpf(cam_yaw, -0.34, clampf(8.5 * delta, 0.0, 1.0))
			cam_pitch = lerpf(cam_pitch, 0.44, clampf(8.5 * delta, 0.0, 1.0))
		elif cam_focus_zone == "pusher":
			var pp := pusher_rig.global_position if pusher_rig != null else Vector3(-0.2, 0.45, 0.4)
			want_x = pp.x; want_y = pp.y + 0.72; want_z = pp.z + 0.35
			want_dist = clampf(7.6 + battle_zoom_offset * 0.35, 4.5, 16.0)
			cam_yaw = lerpf(cam_yaw, 0.08, clampf(8.5 * delta, 0.0, 1.0))
			cam_pitch = lerpf(cam_pitch, 0.62, clampf(8.5 * delta, 0.0, 1.0))
		elif cam_focus_zone == "battle":
			want_x = 4.55 + battle_pan.x * 0.5; want_y = 0.82; want_z = -0.05 + battle_pan.y * 0.5
			want_dist = clampf(16.8 + battle_zoom_offset, 6.5, 30.0)
			cam_yaw = lerpf(cam_yaw, -0.24, clampf(8.0 * delta, 0.0, 1.0))
			cam_pitch = lerpf(cam_pitch, 0.54, clampf(8.0 * delta, 0.0, 1.0))
		elif cam_mode == "quarter":
			if in_claw and cam_side_view:
				want_x = BIN_CX; want_y = CLAW_BASE_Y + 1.38; want_z = CLAW_CZ; want_dist = 9.8
				cam_yaw = lerpf(cam_yaw, -PI * 0.5, clampf(14.0 * delta, 0.0, 1.0))
				cam_pitch = lerpf(cam_pitch, 0.25, clampf(12.0 * delta, 0.0, 1.0))
			else:
				want_x = 3.20 + battle_pan.x * 0.5; want_y = 0.95; want_z = -0.15 + battle_pan.y * 0.5
				want_dist = clampf(19.5 + battle_zoom_offset, 7.0, 38.0)
				cam_yaw = lerpf(cam_yaw, -0.38, clampf(7.0 * delta, 0.0, 1.0))
				cam_pitch = lerpf(cam_pitch, 0.46, clampf(7.0 * delta, 0.0, 1.0))
		elif cam_mode == "front":
			if in_claw and cam_side_view:
				want_x = BIN_CX + 0.55; want_y = CLAW_BASE_Y + 1.15; want_z = -0.30; want_dist = 10.6
				cam_yaw = lerpf(cam_yaw, 0.68, clampf(12.0 * delta, 0.0, 1.0))
				cam_pitch = lerpf(cam_pitch, 0.40, clampf(10.0 * delta, 0.0, 1.0))
			elif in_claw:
				var grabbing_now := (claw_rig != null and (claw_rig.claw_state == "closing" or claw_rig.claw_state == "ascending"))
				var carrying_now := (claw_rig != null and claw_rig.carrying_prize and (claw_rig.claw_state == "ascending" or claw_rig.claw_state == "to_chute"))
				want_x = BIN_CX + 2.55; want_y = 1.45; want_z = 0.20
				var base_d := 15.6 if carrying_now else (16.4 if grabbing_now else 17.6)
				want_dist = base_d + battle_zoom_offset * 0.35
				cam_yaw = lerpf(cam_yaw, -0.34, clampf(7.5 * delta, 0.0, 1.0))
				cam_pitch = lerpf(cam_pitch, 0.44, clampf(7.5 * delta, 0.0, 1.0))
			else:
				want_x = 3.35 + battle_pan.x * 0.5; want_y = 0.95; want_z = -0.10 + battle_pan.y * 0.5
				want_dist = clampf(18.6 + battle_zoom_offset, 6.5, 34.0)
				cam_yaw = lerpf(cam_yaw, -0.34, clampf(7.0 * delta, 0.0, 1.0))
				cam_pitch = lerpf(cam_pitch, 0.48, clampf(7.0 * delta, 0.0, 1.0))
		elif in_claw:
			want_x = BIN_CX; want_y = CLAW_BASE_Y + 1.42; want_z = CLAW_CZ; want_dist = 9.6
			var target_yaw := -PI * 0.5 if cam_side_view else 0.28
			var target_pitch := 0.26 if cam_side_view else 0.44
			cam_yaw = lerpf(cam_yaw, target_yaw, clampf(14.0 * delta, 0.0, 1.0))
			cam_pitch = lerpf(cam_pitch, target_pitch, clampf(12.0 * delta, 0.0, 1.0))
		else:
			want_x = 3.35 + battle_pan.x; want_y = 0.95; want_z = -0.10 + battle_pan.y
			want_dist = clampf(18.6 + battle_zoom_offset, 7.0, 36.0)
			cam_yaw = lerpf(cam_yaw, -0.34, clampf(6.0 * delta, 0.0, 1.0))
			cam_pitch = lerpf(cam_pitch, 0.48, clampf(6.0 * delta, 0.0, 1.0))

		cam_target_x = lerpf(cam_target_x, want_x, clampf(7.5 * delta, 0.0, 1.0))
		cam_target_y = lerpf(cam_target_y, want_y, clampf(7.5 * delta, 0.0, 1.0))
		cam_target_z = lerpf(cam_target_z, want_z, clampf(7.5 * delta, 0.0, 1.0))
		cam_dist = lerpf(cam_dist, want_dist, clampf(7.5 * delta, 0.0, 1.0))

	var real_dt := delta / maxf(Engine.time_scale, 0.0001)
	if _hitstop_t > 0.0:
		_hitstop_t = maxf(0.0, _hitstop_t - real_dt)
		Engine.time_scale = 0.14 if _hitstop_t > 0.0 else (speed_mult if phase == "battle" else 1.0)
	if _pusher_chain_timer > 0.0:
		_pusher_chain_timer = maxf(0.0, _pusher_chain_timer - real_dt)
		if _pusher_chain_timer <= 0.0:
			_pusher_chain_count = 0
	if _claw_focus_spot != null and _key_light != null:
		var want_spot := 0.24 if in_claw else 0.0
		var want_key := 0.74 if in_claw else 0.82
		_claw_focus_spot.light_energy = lerpf(_claw_focus_spot.light_energy, want_spot, clampf(6.0 * real_dt, 0.0, 1.0))
		_key_light.light_energy = lerpf(_key_light.light_energy, want_key, clampf(6.0 * real_dt, 0.0, 1.0))
	var shake_off := Vector3.ZERO
	var shake_roll := 0.0
	if cam_trauma > 0.0:
		cam_trauma = maxf(0.0, cam_trauma - 1.35 * real_dt)
		var sh := cam_trauma * cam_trauma * shake_strength
		cam_shake_t += real_dt * 32.0
		shake_off = Vector3(
			0.34 * sh * (0.6 * sin(cam_shake_t * 1.7) + 0.4 * sin(cam_shake_t * 2.9)),
			0.26 * sh * (0.6 * sin(cam_shake_t * 2.3) + 0.4 * sin(cam_shake_t * 3.7)),
			0.0
		)
		if not reduce_motion:
			shake_roll = 0.045 * sh * sin(cam_shake_t * 1.1)
	if cam_zoom_punch > 0.0:
		cam_zoom_punch = maxf(0.0, cam_zoom_punch - 3.2 * real_dt)

	var eff_dist := maxf(3.8, cam_dist - cam_zoom_punch)
	var eff_yaw := cam_yaw + cam_parallax_yaw
	var eff_pitch := clampf(cam_pitch + cam_parallax_pitch, 0.12, 1.25)
	camera.position = Vector3(
		cam_target_x + sin(eff_yaw) * cos(eff_pitch) * eff_dist,
		cam_target_y + sin(eff_pitch) * eff_dist,
		cam_target_z + cos(eff_yaw) * cos(eff_pitch) * eff_dist
	) + shake_off
	camera.look_at(Vector3(cam_target_x, cam_target_y, cam_target_z) + shake_off * 0.35)
	if shake_roll != 0.0:
		camera.rotate_object_local(Vector3.FORWARD, shake_roll)

func _refresh_hud() -> void:
	var ups: Array[String] = []
	for m in mods:
		ups.append("[개조]" + m)
	for r in relics:
		ups.append("[유물]" + r)
	if battle_board != null and battle_board.has_method("sync_bench_balcony_units"):
		battle_board.sync_bench_balcony_units(bench)
	hud.refresh({
		"wave": wave, "phase": phase, "shop_hp": shop_hp, "coins": coins, "free_credits": free_credits, "extra_credit_cost": _extra_credit_cost(), "pusher_nudge_cd": pusher_nudge_cd,
		"claw_lv": claw_lv, "torque": _get_claw_torque(),
		"overtime": overtime_active, "tilt_locked": tilt_lock_timer > 0.0,
		"bench": bench, "junk_bag": junk_bag,
		"selected_bench_uid": selected_bench_uid, "selected_junk_idx": selected_junk_idx,
		"syn_counts": _get_synergy_counts(), "upgrades": ups,
		"inspected_unit": _find_unit_by_uid(inspected_uid), "insp_screen_pos": _get_inspected_screen_pos(),
		"insp_on_board": battle_board.board_units.any(func(bu): return int(bu["uid"]) == inspected_uid),
		"insp_sell_val": _get_unit_sell_value(_find_unit_by_uid(inspected_uid)),
		"board_count": battle_board.board_units.size(),
		"boss_info": ({"name": str(battle_board.boss.get("name", "보스")), "hp": int(battle_board.boss.get("hp", 0)), "max_hp": int(battle_board.boss.get("max_hp", 1)), "tell_t": float(battle_board.boss.get("tell_t", 0.0))} if (not battle_board.boss.is_empty() and int(battle_board.boss.get("hp", 0)) > 0) else {}), "absorb_mode": absorb_mode, "cores": cores, "item_bag": item_bag, "meta": meta, "claw_head": claw_head_id, "unlocked_heads": _get_unlocked_heads(), "prism_pity": prism_pity,
		"claw_fever": claw_fever, "fever_active": (claw_rig != null and claw_rig.fever_claw_active), "miss_streak": miss_streak,
		"pusher_cliff_ready": (pusher_rig.get_cliff_ready_count() if pusher_rig != null else 0),
		"cam_focus_zone": cam_focus_zone
	})
	if hud != null and hud.has_method("update_guide_state"):
		var show_g := (wave == 1 and not _guide_dismissed and phase != "shop" and phase != "outcome" and phase != "ended" and phase != "gameover" and phase != "victory")
		hud.update_guide_state(show_g, _guide_s1_claw, _guide_s2_deploy, _guide_s3_battle)

func _get_inspected_screen_pos() -> Vector2:
	var vp_sz := get_viewport().get_visible_rect().size
	var iu := _find_unit_by_uid(inspected_uid)
	if iu.is_empty() or camera == null:
		return Vector2(vp_sz.x * 0.5, vp_sz.y * 0.45)
	if battle_board.board_units.has(iu):
		var wp := Vector3(float(iu.get("x", 2.0)), 0.85, float(iu.get("z", 0.0)))
		return camera.unproject_position(wp)
	return Vector2(vp_sz.x * 0.5, vp_sz.y - 260.0)

func _set_cam_focus_zone(zone: String) -> void:
	cam_focus_zone = zone
	cam_mode = "front"
	cam_side_view = false
	battle_pan = Vector2.ZERO
	battle_zoom_offset = 0.0
	if audio != null:
		audio.sfx_joystick_click()
	var zlabels := {"all": "전체 공방", "claw": "뽑기 기계", "pusher": "코인 푸셔", "battle": "전투 보드"}
	hud.show_caption("[시점] 시점 전환: %s" % str(zlabels.get(zone, zone)))
	_refresh_hud()

func _on_guide_dismissed() -> void:
	_guide_dismissed = true
	_refresh_hud()
