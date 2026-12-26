extends Node

## Clawmancer 2.0 Orchestrator (<= 210 lines).
## Zero platform `if web` branches — delegates all rendering & physics budgets to ProfileManager.profile.

var sub_vp: SubViewport
var vp_view: WorldView
var world_env: WorldEnvironment
var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var camera_rig: CameraRig
var claw_stage: ClawStage
var pusher_stage: PusherStage
var battle_stage: BattleStage
var workshop_stage: WorkshopStage
var hud: HUD
var current_phase: String = "CLAW"

func _ready() -> void:
	_build_viewport_and_world()
	_build_stages()
	_build_ui()
	_connect_events()

	RunState.start_new_run()
	ProfileManager.apply_to_subviewport(sub_vp, get_viewport())
	_apply_world_profile(ProfileManager.profile)
	var start_p := OS.get_environment("CLAW_QA_PHASE")
	set_phase(start_p if start_p != "" else "CLAW")
	if start_p != "": camera_rig.snap_to_phase(start_p)
	AudioManager.play_bgm("bgm_workshop")
	ShaderWarmup.start(self)

func _build_viewport_and_world() -> void:
	var world_layer := CanvasLayer.new()
	world_layer.name = "WorldLayer"
	world_layer.layer = 0
	add_child(world_layer)

	sub_vp = SubViewport.new()
	sub_vp.name = "WorldSubViewport"
	sub_vp.own_world_3d = true
	sub_vp.handle_input_locally = false
	sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_layer.add_child(sub_vp)

	vp_view = WorldView.new()
	vp_view.name = "WorldTextureRect"
	vp_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vp_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	vp_view.texture = sub_vp.get_texture()
	vp_view.world = sub_vp
	world_layer.add_child(vp_view)

	# Warm D1 Guild AgX Environment (amber workshop warmth vs twilight slate cutaway void)
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.010, 0.014, 0.022, 1.0)
	env.background_energy_multiplier = 0.68
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#5d546a"); sky_mat.sky_horizon_color = Color("#ffe8c2")
	sky_mat.ground_bottom_color = Color("#4a372a"); sky_mat.ground_horizon_color = Color("#d2a874")
	env.sky = Sky.new(); env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.38
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.04; env.adjustment_enabled = true; env.adjustment_brightness = 1.00; env.adjustment_contrast = 1.12; env.adjustment_saturation = 1.14; env.glow_intensity = 0.58; env.glow_strength = 0.98; env.glow_bloom = 0.12; env.glow_hdr_threshold = 1.02; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	world_env.environment = env
	sub_vp.add_child(world_env)

	# 2 crisp lights (Key + Fill) — always within Web & Steam budgets
	key_light = DirectionalLight3D.new()
	key_light.name = "KeyLight"
	key_light.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	key_light.light_color = Color("#ffe0a8")
	key_light.light_energy = 1.18
	key_light.shadow_bias = 0.04
	sub_vp.add_child(key_light)

	fill_light = DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.rotation_degrees = Vector3(-24.0, 148.0, 0.0)
	fill_light.light_color = Color("#7ab8ff")
	fill_light.light_energy = 0.68
	fill_light.shadow_enabled = false
	sub_vp.add_child(fill_light)

	# Exact floor underlay matching D1 Guild 10.2 x 10.2 walnut cutaway footprint (clean twilight void outside!)
	var table := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(10.6, 10.6); table.mesh = pm
	var tm := StandardMaterial3D.new(); tm.albedo_color = Color("#1c130d"); tm.roughness = 0.82
	table.material_override = tm; table.position = Vector3(0.0, -2.295, 0.0); table.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sub_vp.add_child(table)

func _build_stages() -> void:
	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	sub_vp.add_child(camera_rig)

	workshop_stage = WorkshopStage.new()
	workshop_stage.name = "WorkshopStage"
	sub_vp.add_child(workshop_stage)

	# TRUE Layout 09 90-deg L-Corner (Claw on Z=-4.80 facing +Z, Pusher on X=+4.80 facing -X, Battle front-left)
	claw_stage = ClawStage.new()
	claw_stage.name = "ClawStage"
	claw_stage.position = Vector3(-1.95, 0.0, -3.55)
	claw_stage.rotation_degrees = Vector3.ZERO
	sub_vp.add_child(claw_stage)

	pusher_stage = PusherStage.new()
	pusher_stage.name = "PusherStage"
	pusher_stage.position = Vector3(3.75, 0.0, 1.35)
	pusher_stage.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	sub_vp.add_child(pusher_stage)

	battle_stage = BattleStage.new()
	battle_stage.name = "BattleStage"
	battle_stage.position = Vector3(-1.35, 0.0, 2.05)
	battle_stage.scale = Vector3.ONE
	sub_vp.add_child(battle_stage)

func _build_ui() -> void:
	var ui_layer := CanvasLayer.new()
	ui_layer.name = "UILayer"
	ui_layer.layer = 10
	add_child(ui_layer)
	hud = HUD.new()
	hud.name = "HUD"
	ui_layer.add_child(hud)

func _connect_events() -> void:
	get_viewport().size_changed.connect(func(): ProfileManager.apply_to_subviewport(sub_vp, get_viewport()))
	EventBus.profile_changed.connect(_apply_world_profile)
	EventBus.phase_requested.connect(_on_phase_requested)
	EventBus.battle_finished.connect(_on_battle_finished)
	EventBus.run_over.connect(_on_run_over)
	hud.drop_pressed.connect(claw_stage.trigger_drop)
	hud.coin_drop_pressed.connect(pusher_stage.drop_manual_coin)
	hud.side_view_toggled.connect(func(_s): camera_rig.cycle_claw_view())
	hud.virtual_move_changed.connect(claw_stage.set_virtual_move)
	hud.speed_toggled.connect(battle_stage.set_speed_multiplier); hud.speed_toggled.connect(pusher_stage.set_speed_multiplier)
	hud.next_wave_pressed.connect(func(): set_phase("CLAW"))
	hud.run_restart_requested.connect(_on_run_restart_confirmed)
	TutorialManager.attach_main(self)

func _apply_world_profile(profile: RenderProfile) -> void:
	if profile == null:
		return
	ProfileManager.apply_to_subviewport(sub_vp, get_viewport())
	key_light.shadow_enabled = profile.enable_shadows
	var env := world_env.environment
	env.ssao_enabled = profile.enable_postfx
	env.ssil_enabled = false
	env.glow_enabled = profile.enable_postfx
	if profile.enable_postfx and ResourceLoader.exists("res://scripts/shaders/tilt_shift.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/shaders/tilt_shift.gdshader")
		vp_view.material = sm
	else:
		vp_view.material = null

func _on_phase_requested(next_phase: String) -> void:
	if current_phase == "CLAW" and next_phase != "CLAW" and claw_stage.is_busy():
		return
	set_phase(next_phase)

func set_phase(next_phase: String) -> void:
	var prev := current_phase
	current_phase = next_phase
	var cull := ProfileManager.profile.cull_inactive_stages if ProfileManager.profile != null else false
	claw_stage.set_stage_active(next_phase == "CLAW", cull)
	pusher_stage.set_stage_active(next_phase == "PUSHER", cull)
	battle_stage.set_stage_active(next_phase in ["PREP", "BATTLE"], cull or next_phase in ["CLAW", "PUSHER"])
	if next_phase == "PUSHER": pusher_stage.ensure_wave_floor_bed()
	EventBus.phase_changed.emit(next_phase, prev)
	if next_phase == "BATTLE": EventBus.battle_start_requested.emit()

func _on_battle_finished(victory: bool, _dmg: int) -> void:
	if RunState.is_run_ending_result(victory):
		return
	if hud != null and battle_stage != null:
		hud.show_battle_summary(battle_stage.get_last_battle_summary())
	EventBus.toast_requested.emit("웨이브 승리! 푸셔에서 전리품을 밀어 보세요" if victory else "웨이브 패배... 부스 HP -1", Color("#8fe4ff") if victory else Color("#ff7a7a"))
	set_phase("PUSHER")

func _on_run_over(victory: bool) -> void:
	SaveManager.record_current_run(victory)
	EventBus.toast_requested.emit("★ 클로맨서 클리어!" if victory else "게임 오버 — 부스 내구도 소진", Color("#ffe040") if victory else Color("#ff6a6a"))
func _on_run_restart_confirmed() -> void:
	RunState.start_new_run(); set_phase("CLAW")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4:
				if ProfileManager.dev_phase_shortcuts_enabled():
					set_phase((["CLAW", "PUSHER", "PREP", "BATTLE"] as Array)[event.keycode - KEY_1])
			KEY_SPACE:
				if current_phase == "CLAW": claw_stage.trigger_drop()
				elif current_phase == "PUSHER" and TutorialManager.allows_hud_action("action"): pusher_stage.drop_manual_coin()
				elif current_phase == "PREP" and TutorialManager.allows_hud_action("action"):
					TutorialManager.on_battle_started(); set_phase("BATTLE")
				elif current_phase == "BATTLE": EventBus.battle_orbs_trigger_requested.emit()
