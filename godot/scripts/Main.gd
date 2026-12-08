extends Node3D

const BIN_CX := -2.9

var vp_container: SubViewportContainer
var sub_vp: SubViewport
var _ts_mat: ShaderMaterial = null
var camera: Camera3D
var claw_rig: ClawRig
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
var claw_head_id := "standard"
var prism_pity := 0
var mods: Array[String] = []
var relics: Array[String] = []
var cores: Array[String] = []
var item_bag: Array[String] = []
var frozen_offers: Array[Dictionary] = []
var fail_torque_bonus := 0.0
var _pending_shop_after_core := false
var special_tags: Array[String] = []
var speed_mult := 1.0
var warranty_used := false

var aim_timer := 28.0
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

# Camera state (Front 0° <-> Left -90° snap + subtle mouse parallax)
var cam_mode := "auto" # auto, all
var cam_side_view := false
var cam_yaw := 0.0
var cam_pitch := 0.24
var cam_dist := 5.6
var cam_target_x := BIN_CX
var cam_target_y := 1.55
var cam_target_z := 0.0
var battle_zoom_offset := 0.0
var battle_pan := Vector2.ZERO
var _dps_refresh_t := 0.0
var cam_parallax_yaw := 0.0
var cam_parallax_pitch := 0.0
var dragging_cam := false
var dragging_unit_uid := -1
var _claw_press_active := false
var _claw_press_start := Vector2.ZERO
var _claw_dragged := false
var _claw_touch_pos := Vector2.ZERO

# Game-feel state (trauma-based shake, overlap-safe hit-stop, accessibility toggles)
var cam_trauma := 0.0
var cam_shake_t := 0.0
var cam_zoom_punch := 0.0
var shake_strength := 0.85
var reduce_motion := false
var _hit_stop_id := 0
var _hit_stop_active := false

# 3D Falling Paper Leaves (3d-falling-leaves skill: instanced coupled tumble & sideways drift)
var _leaves_mm: MultiMeshInstance3D
var _leaves_data: Array[Dictionary] = []
var _leaves_t := 0.0

func _ready() -> void:
	_setup_world()
	_setup_nodes()
	_start_new_run()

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
	var ts_sh := load("res://scripts/tilt_shift.gdshader") as Shader
	if ts_sh != null:
		_ts_mat = ShaderMaterial.new()
		_ts_mat.shader = ts_sh
		vp_container.material = _ts_mat
	bg_layer.add_child(vp_container)

	sub_vp = SubViewport.new()
	sub_vp.own_world_3d = true
	sub_vp.handle_input_locally = false
	sub_vp.msaa_3d = Viewport.MSAA_2X
	sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp_container.add_child(sub_vp)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#2d3554")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#6e84b8")
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = false
	env.environment = e
	sub_vp.add_child(env)

	# xikhar/papercraft Law 3: One crisp side-angled cool-neutral key (52 deg side, 48 deg up)
	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color("#dce8ff")
	key_light.light_energy = 1.05
	key_light.shadow_enabled = true
	key_light.shadow_blur = 1.8
	sub_vp.add_child(key_light)
	key_light.look_at_from_position(Vector3(-6.5, 9.5, 6.0), Vector3.ZERO)

	# Subtle frontal fill (~1/3 of key) so camera-facing paper cards never turn grey
	var fill_light := DirectionalLight3D.new()
	fill_light.light_color = Color("#9eb2d8")
	fill_light.light_energy = 0.34
	fill_light.shadow_enabled = false
	sub_vp.add_child(fill_light)
	fill_light.look_at_from_position(Vector3(3.0, 4.0, 9.0), Vector3.ZERO)

	# Focused warm lamp pool inside the claw cabinet (narrow range, zero yellow washout!)
	var cab_lamp := OmniLight3D.new()
	cab_lamp.light_color = Color("#ffd89e")
	cab_lamp.light_energy = 0.88
	cab_lamp.omni_range = 4.6
	cab_lamp.omni_attenuation = 1.5
	cab_lamp.position = Vector3(BIN_CX, 3.35, 0.25)
	sub_vp.add_child(cab_lamp)

	# Endless Printed Navy-Blue Papercraft Factory Floor (xikhar Law 6: ground runs past every frame edge!)
	var table := MeshInstance3D.new()
	var tm := PlaneMesh.new()
	tm.size = Vector2(68.0, 52.0)
	table.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_texture = PixelHeroArt.get_factory_floor_texture()
	tmat.uv1_scale = Vector3(10.0, 8.0, 1.0)
	tmat.roughness = 0.98
	tmat.metallic = 0.0
	tmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	table.material_override = tmat
	table.position = Vector3(3.8, 0.0, 0.0)
	sub_vp.add_child(table)

	_build_workshop_backdrop()
	_build_sky_rays()
	_build_falling_leaves()

	camera = Camera3D.new()
	camera.fov = 34.0
	sub_vp.add_child(camera)

func _build_workshop_backdrop() -> void:
	# 100% Pure Papercraft Miniature Factory Diorama (ZERO generic walls, cones, or primitive shapes!)
	var factory := Node3D.new()
	factory.name = "PapercraftFactoryDiorama"
	sub_vp.add_child(factory)

	var spawn_prop := func(prop_name: String, pos: Vector3, height_m: float, rot_y: float = 0.0, billboard: bool = true) -> void:
		var tex := PixelHeroArt.get_prop_texture(prop_name)
		if tex == null:
			return
		var root := Node3D.new()
		root.position = pos
		root.rotation.y = rot_y
		# Soft contact shadow disc right under the paper cutout
		var sh := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = height_m * 0.34
		cm.bottom_radius = height_m * 0.34
		cm.height = 0.008
		sh.mesh = cm
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.08, 0.10, 0.20, 0.42)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sh.material_override = smat
		sh.position.y = 0.006
		root.add_child(sh)

		var sp := Sprite3D.new()
		sp.texture = tex
		sp.pixel_size = height_m / maxf(64.0, float(tex.get_height()))
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.shaded = false
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if billboard else BaseMaterial3D.BILLBOARD_DISABLED
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		sp.position.y = height_m * 0.48
		root.add_child(sp)
		factory.add_child(root)

	# 1. Curated Miniature Papercraft Town-Factory Skyline (14 unique uncropped props, zero monotony!)
	spawn_prop.call("clocktower", Vector3(-4.9, 0.0, -5.4), 2.95)
	spawn_prop.call("paper_trees", Vector3(-2.3, 0.0, -4.9), 1.65)
	spawn_prop.call("windmill", Vector3(0.8, 0.0, -5.6), 2.85)
	spawn_prop.call("station", Vector3(4.5, 0.0, -5.3), 2.45)
	spawn_prop.call("paper_train", Vector3(7.4, 0.0, -4.9), 1.95)
	spawn_prop.call("paper_mill", Vector3(10.8, 0.0, -5.5), 2.80)

	# 2. West Workshop Yard (beside Claw Machine)
	spawn_prop.call("paper_trees", Vector3(-5.2, 0.0, -2.0), 1.55)
	spawn_prop.call("paper_truck", Vector3(-5.0, 0.0, 0.7), 1.45)
	spawn_prop.call("signs", Vector3(-4.6, 0.0, 2.3), 0.95)

	# 3. North Mat Perimeter (Cozy Craft Street)
	spawn_prop.call("crates", Vector3(2.5, 0.0, -4.25), 1.15)
	spawn_prop.call("conveyor", Vector3(5.9, 0.0, -4.25), 1.85)
	spawn_prop.call("paper_trees", Vector3(9.1, 0.0, -4.20), 1.45)

	# 4. East Logistics Yard (past Enemy Entry Gates)
	spawn_prop.call("conveyor", Vector3(12.2, 0.0, -2.1), 1.95)
	spawn_prop.call("paper_truck", Vector3(12.0, 0.0, 0.5), 1.55)
	spawn_prop.call("paper_trees", Vector3(12.1, 0.0, 2.8), 1.60)

	# 5. Foreground Miniature Edge Accents (framing the macro tilt-shift lens!)
	spawn_prop.call("paper_trees", Vector3(-3.6, 0.0, 3.4), 1.35)
	spawn_prop.call("crates", Vector3(-0.8, 0.0, 3.8), 1.10)
	spawn_prop.call("paper_truck", Vector3(2.4, 0.0, 4.45), 1.35)
	spawn_prop.call("paper_trees", Vector3(6.2, 0.0, 4.45), 1.40)
	spawn_prop.call("signs", Vector3(9.4, 0.0, 4.35), 0.95)

	# 6. Warm Papercraft Streetlamps around the Town-Factory Diorama
	var lamp_spots: Array[Vector3] = [
		Vector3(-4.3, 0.0, -2.7),
		Vector3(1.1, 0.0, -4.0),
		Vector3(5.2, 0.0, -4.0),
		Vector3(10.2, 0.0, -4.0),
		Vector3(11.6, 0.0, 1.7),
	]
	for lp: Vector3 in lamp_spots:
		spawn_prop.call("lamp", lp, 2.05)
		var pl := OmniLight3D.new()
		pl.light_color = Color("#ffd591")
		pl.light_energy = 0.72
		pl.omni_range = 4.8
		pl.omni_attenuation = 1.65
		pl.position = lp + Vector3(0.0, 2.0, 0.2)
		factory.add_child(pl)

func _build_sky_rays() -> void:
	# Volumetric crepuscular sun shafts (3d-sky-rays skill) angled from upper-left workshop skylight
	var sh := load("res://scripts/sun_shaft.gdshader") as Shader
	if sh == null:
		return
	var rays_root := Node3D.new()
	rays_root.name = "VolumetricSunShafts"
	sub_vp.add_child(rays_root)

	var ray_specs: Array[Array] = [
		[Vector3(-3.0, 3.6, -1.6), Vector2(2.6, 8.2), Color(1.0, 0.93, 0.76, 0.13)],
		[Vector3(1.2, 4.0, -2.0), Vector2(3.4, 9.2), Color(1.0, 0.94, 0.78, 0.11)],
		[Vector3(5.4, 4.2, -1.8), Vector2(3.8, 9.6), Color(1.0, 0.92, 0.74, 0.12)],
		[Vector3(9.2, 3.9, -1.5), Vector2(3.0, 8.8), Color(1.0, 0.94, 0.80, 0.10)],
		[Vector3(3.4, 3.8, 1.4), Vector2(2.8, 8.4), Color(0.95, 0.95, 1.0, 0.08)],
	]
	for spec: Array in ray_specs:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = spec[1]
		mi.mesh = qm
		var smat := ShaderMaterial.new()
		smat.shader = sh
		smat.set_shader_parameter("ray_color", spec[2])
		smat.set_shader_parameter("shimmer_speed", randf_range(0.35, 0.65))
		mi.material_override = smat
		mi.position = spec[0]
		mi.rotation = Vector3(deg_to_rad(-16.0), deg_to_rad(18.0), deg_to_rad(-34.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rays_root.add_child(mi)

func _build_falling_leaves() -> void:
	# 48-instance 3D tumbling paper leaves & craft confetti (3d-falling-leaves skill: 1 draw call!)
	var count := 48
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = count

	var qm := QuadMesh.new()
	qm.size = Vector2(0.18, 0.12)
	mm.mesh = qm

	var lmat := StandardMaterial3D.new()
	lmat.vertex_color_use_as_albedo = true
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lmat.roughness = 0.94
	lmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	_leaves_mm = MultiMeshInstance3D.new()
	_leaves_mm.multimesh = mm
	_leaves_mm.material_override = lmat
	_leaves_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sub_vp.add_child(_leaves_mm)

	var palette: Array[Color] = [
		Color("#d96b43"), Color("#e8a848"), Color("#6d9f71"),
		Color("#f3e7cf"), Color("#c94e4e"), Color("#8fb996")
	]
	_leaves_data.clear()
	for i: int in range(count):
		var col: Color = palette[i % palette.size()]
		mm.set_instance_color(i, col)
		_leaves_data.append({
			"base_x": randf_range(-5.5, 12.0),
			"y": randf_range(0.4, 6.2),
			"base_z": randf_range(-4.5, 4.2),
			"fall_spd": randf_range(0.32, 0.62),
			"phase": randf() * TAU,
			"omega": randf_range(1.6, 3.2),
			"slip": randf_range(0.45, 0.95),
			"roll_spd": randf_range(0.9, 2.2),
			"sc": randf_range(0.75, 1.35),
		})

func _step_falling_leaves(delta: float) -> void:
	if _leaves_mm == null or _leaves_data.is_empty():
		return
	_leaves_t += delta
	var mm := _leaves_mm.multimesh
	var wind_x := sin(_leaves_t * 0.35) * 0.25
	for i: int in range(_leaves_data.size()):
		var lf: Dictionary = _leaves_data[i]
		lf["y"] = float(lf["y"]) - float(lf["fall_spd"]) * delta
		if float(lf["y"]) < 0.30:
			lf["y"] = randf_range(5.4, 6.6)
			lf["base_x"] = randf_range(-5.5, 12.0)
			lf["base_z"] = randf_range(-4.5, 4.2)
		var omega := float(lf["omega"])
		var angle := float(lf["phase"]) + omega * _leaves_t
		var side_off := -(float(lf["slip"]) / omega) * cos(angle)
		var pos := Vector3(
			float(lf["base_x"]) + side_off + wind_x * (6.2 - float(lf["y"])) * 0.18,
			float(lf["y"]),
			float(lf["base_z"]) + sin(angle * 0.65) * 0.35
		)
		var b := Basis.from_euler(Vector3(angle, _leaves_t * float(lf["roll_spd"]), sin(angle) * 0.85))
		b = b.scaled(Vector3.ONE * float(lf["sc"]))
		mm.set_instance_transform(i, Transform3D(b, pos))

func _setup_nodes() -> void:
	audio = AudioSynth.new()
	add_child(audio)

	claw_rig = ClawRig.new()
	claw_rig.position = Vector3(BIN_CX, 0, 0)
	claw_rig.prize_collected.connect(_on_prize_collected)
	claw_rig.grab_attempt_finished.connect(_on_grab_finished)
	claw_rig.caption_requested.connect(func(m): hud.show_caption(m))
	claw_rig.solenoid_clicked.connect(func(): audio.sfx_solenoid_clamp())
	claw_rig.vr2_dropped.connect(func(): audio.sfx_vr2_drop())
	claw_rig.ceiling_thud.connect(func(intensity): audio.sfx_ceiling_thud(intensity); _add_trauma(0.18 * intensity))
	claw_rig.prize_impacted.connect(func(mk, st): audio.sfx_impact(mk, st))
	claw_rig.chute_flashed.connect(func(): _add_trauma(0.14); audio.sfx_pop())
	sub_vp.add_child(claw_rig)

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
	hud.evolution_chosen.connect(_on_evolution_chosen)
	hud.core_chosen.connect(_on_core_chosen)
	hud.item_equip_pressed.connect(_on_item_equip_pressed)
	hud.shop_freeze_toggled.connect(_on_shop_freeze_toggled)
	hud.shop_reroll_pressed.connect(_on_shop_reroll)
	meta = MetaState.new()
	hud.drop_claw_pressed.connect(_on_drop_claw_btn)
	hud.side_view_pressed.connect(_on_side_view_btn)
	hud.hub_opened.connect(func(): hud.show_workshop_hub(meta))
	hud.hub_rune_upgrade.connect(_on_hub_rune_upgrade)
	hud.hub_gacha_pull.connect(_on_hub_gacha_pull)
	hud.hub_essence_fuse.connect(_on_hub_essence_fuse)
	hud.hub_quest_claim.connect(_on_hub_quest_claim)
	hud.hub_glory_buy.connect(_on_hub_glory_buy)
	hud.outcome_continue_pressed.connect(_on_outcome_continue)
	hud.claw_head_selected.connect(_on_claw_head_selected)
	add_child(hud)

func _get_claw_torque() -> float:
	return float(GameData.CLAW_LEVELS[clampi(claw_lv - 1, 0, 4)]["torque"])

func _sync_claw_stats() -> void:
	var fric := (2.35 if mods.has("rubber") else 1.45) * (1.35 if cores.has("magnet_coil") else 1.0)
	var tq := _get_claw_torque() * (1.0 + fail_torque_bonus)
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
	var d := GameData.get_unit(unit_id)
	var rarity := str(d.get("rarity", "common"))
	var rstats := GameData.roll_random_stats(rarity)
	var imp := GameData.roll_imprint(rarity)
	var mult := 5.0 if star == 3 else (2.2 if star == 2 else 1.0)
	var hp_f := float(d["hp"]) * mult
	var dps_f := float(d["dps"]) * mult
	var armor := 0
	var atk_spd := 1.0
	var crit_ch := 0.10
	var crit_m := 1.55
	var lifesteal := 0.0
	var cdr := 0.0
	var start_sh := 0
	for rs: Dictionary in rstats:
		var v := float(rs["val"])
		match str(rs["id"]):
			"atk_pct": dps_f *= (1.0 + v * 0.01)
			"aspd_pct": atk_spd += v * 0.01
			"hp_pct": hp_f *= (1.0 + v * 0.01)
			"armor_flat": armor += int(v)
			"crit_pct": crit_ch += v * 0.01
			"crit_dmg": crit_m += v * 0.01
			"lifesteal": lifesteal += v * 0.01
			"cdr_pct": cdr = minf(0.45, cdr + v * 0.01)
			"start_shield": start_sh += int(v)
	if str(imp["id"]) == "prism_aura":
		hp_f *= 1.15
		dps_f *= 1.15
		atk_spd *= 1.15
	var hp := int(round(hp_f))
	return {
		"uid": next_uid, "id": d["id"], "family": str(d.get("family", d["id"])),
		"name": d["name"], "star": star, "rarity": rarity,
		"max_hp": hp, "hp": hp, "dps": int(round(dps_f)),
		"range": float(d["range"]), "cd": float(d["cd"]), "skill": d["skill"],
		"tags": d["tags"], "armor": armor, "atk_spd": atk_spd,
		"crit_chance": crit_ch, "crit_mult": crit_m, "lifesteal": lifesteal,
		"cdr": cdr, "start_shield": start_sh,
		"random_stats": rstats, "imprints": [imp], "items": [],
		"xp": 0, "xp_next": 80 if star == 2 else 30, "locked": false,
		"col": -1, "row": -1, "x": 2.2, "z": 0.0, "home_x": 2.2, "home_z": 0.0,
		"atk_t": 0.0, "skill_t": float(d["cd"]) * 0.5,
		"shield": 0, "taunt_t": 0.0, "sealed_t": 0.0, "buff_t": 0.0,
		"pop_angle": -PI * 0.5, "node": null
	}

func _start_new_run() -> void:
	hud.end_overlay.visible = false
	hud.hide_shop()
	hud.hide_evolution()
	absorb_mode = false
	pending_evo_uid = -1
	wave = 1; shop_hp = 3; coins = 45; claw_lv = 1; claw_head_id = "standard"
	mods.clear(); relics.clear(); cores.clear(); item_bag.clear(); frozen_offers.clear(); bench.clear(); junk_bag.clear()
	fail_torque_bonus = 0.0
	_pending_shop_after_core = false
	hud.hide_core_choices()
	battle_board.active_cores = cores
	battle_board.board_units.clear()
	warranty_used = false
	Engine.time_scale = 1.0
	_hit_stop_active = false
	cam_trauma = 0.0
	cam_zoom_punch = 0.0
	selected_bench_uid = -1; selected_junk_idx = -1; dragging_unit_uid = -1; battle_board.set_drop_preview(false)
	next_uid = 1

	var shuf := GameData.SYNERGIES.duplicate()
	shuf.shuffle()
	special_tags = [shuf[0]["tag"], shuf[1]["tag"]]

	var starter := _create_unit("warrior", 1)
	inspected_uid = int(starter["uid"])
	next_uid += 1
	starter["x"] = 3.2; starter["z"] = 0.0; starter["home_x"] = 3.2; starter["home_z"] = 0.0
	battle_zoom_offset = 0.0; battle_pan = Vector2.ZERO
	battle_board.board_units.append(starter)
	battle_board.rebuild_unit_meshes()
	_start_claw_phase()
	_open_core_selection(false)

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

func _count_1star(unit_id: String) -> int:
	var n := 0
	for u in battle_board.board_units:
		if u["id"] == unit_id and int(u["star"]) == 1:
			n += 1
	for u in bench:
		if u["id"] == unit_id and int(u["star"]) == 1:
			n += 1
	return n

func _start_claw_phase() -> void:
	phase = "claw"
	if relics.has("piggy") and wave > 1:
		coins += 15
	aim_timer = 28.0 + (4.0 if relics.has("rail") else 0.0)
	overtime_active = false
	shake_count_wave = 0
	tilt_lock_timer = 0.0
	_last_countdown_sec = -1
	_sync_claw_stats()
	claw_rig.reset_claw(false)
	claw_rig.populate_bin(_build_bin_specs(), false)
	battle_board.highlight_tiles(false)
	hud.show_caption("웨이브 %d — 통 위에 마우스 이동·클릭으로 바로 뽑기! (WASD·Space 병행)" % wave)
	_refresh_hud()

func _start_emergency_claw() -> void:
	phase = "emergency_claw"
	aim_timer = 15.0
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
		if bench.size() < 9:
			bench.append(pu)
			inspected_uid = int(pu["uid"])
		else:
			coins += 40
		audio.sfx_merge_3star()
		_add_trauma(0.55)
		hud.show_caption("★ 프리즘 잭팟! 2성 [%s] + 특급 인장 + 25G 획득!" % str(pu["name"]))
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
		hud.show_caption("꽝 획득: %s (진열대 영웅에 흡수 가능)" % GameData.JUNK_TYPES[sp["junk_id"]]["name"])
	elif sp["kind"] == "unit":
		_add_to_bench(sp["unit_id"], 1)
		audio.sfx_chute_melody()
		var kind_lbl := "비닐 포장 에픽 박스" if str(sp.get("rarity", "")) == "epic" else ("코팅 레어 박스" if str(sp.get("rarity", "")) == "rare" else "골판지 박스")
		hud.show_caption("[회수] %s %s 회수!" % [GameData.get_unit(sp["unit_id"])["name"], kind_lbl])
	elif sp["kind"] == "capsule":
		var ch: Dictionary = GameData.UNITS[randi() % GameData.UNITS.size()]
		_add_to_bench(ch["id"], 1)
		audio.sfx_chute_melody()
		hud.show_caption("[캡슐] 가챠 캡슐 대박! %s 영입!" % ch["name"])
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
	if prism_pity >= 10 or randf() < 0.06:
		prism_pity = 0
		claw_rig.spawn_prism_capsule()
		audio.sfx_merge_3star()
		_add_trauma(0.45)
		hud.show_caption("★ 프리즘 피버! 홀로그램 프리즘 캡슐이 통에 투하되었습니다!")
	if not collected_any:
		var refund := 10 if cores.has("safety_net") else 3
		coins += refund
		if cores.has("safety_net"):
			fail_torque_bonus = minf(0.40, fail_torque_bonus + 0.20)
			_sync_claw_stats()
		audio.sfx_fail()
		hud.show_caption("아쉽게 미끄러짐! (+%dG)" % refund)
	else:
		if fail_torque_bonus > 0.0:
			fail_torque_bonus = 0.0
			_sync_claw_stats()
	if overtime_active or aim_timer <= 0.0:
		_finish_claw_phase()
	_refresh_hud()

func _can_auto_merge_with(unit_id: String, star: int) -> bool:
	var matches := 0
	for u in battle_board.board_units:
		if u["id"] == unit_id and int(u["star"]) == star:
			matches += 1
	for u in bench:
		if u["id"] == unit_id and int(u["star"]) == star:
			matches += 1
	return matches >= 2

func _add_to_bench(unit_id: String, star: int) -> void:
	if bench.size() >= 9:
		var refund := 8 * star
		coins += refund
		hud.show_caption("대기석 만석! 자동 환급 +%dG" % refund)
		return
	var u := _create_unit(unit_id, star)
	next_uid += 1
	bench.append(u)

func _check_auto_merge() -> void:
	var merged := true
	while merged:
		merged = false
		var all_u: Array[Dictionary] = []
		all_u.append_array(battle_board.board_units)
		all_u.append_array(bench)
		for st in [1, 2]:
			var groups: Dictionary = {}
			for u in all_u:
				if int(u["star"]) != st:
					continue
				if not groups.has(u["id"]):
					groups[u["id"]] = []
				groups[u["id"]].append(u)
			for uid_key in groups.keys():
				var lst: Array = groups[uid_key]
				if lst.size() >= 3:
					var keep: Dictionary = lst[0]
					for sac in [lst[1], lst[2]]:
						battle_board.board_units.erase(sac)
						bench.erase(sac)
					var ns: int = int(st) + 1
					var def := GameData.get_unit(uid_key)
					var m := 5.0 if ns == 3 else 2.2
					keep["star"] = ns
					keep["max_hp"] = int(round(float(def["hp"]) * m))
					keep["hp"] = keep["max_hp"]
					keep["dps"] = int(round(float(def["dps"]) * m))
					keep["pop_angle"] = -PI * 0.5
					var mcol := int(keep.get("col", -1))
					var mrow := int(keep.get("row", -1))
					battle_board.rebuild_unit_meshes()
					battle_board.spawn_merge_effect(mcol, mrow, ns, str(keep["name"]))
					hud.show_caption("★ %s %d성 금박 팝업 합성!" % [keep["name"], ns])
					merged = true
					break
			if merged:
				break

func _finish_claw_phase() -> void:
	overtime_active = false
	audio.set_motor_state(0.0, 0.0)
	if phase == "emergency_claw":
		phase = "battle"
		hud.show_caption("[전투] 보스전 재개!")
		_refresh_hud()
		return
	phase = "deploy"
	battle_pan = Vector2.ZERO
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
	if battle_board.board_units.is_empty():
		hud.show_caption("진열대에 영웅을 최소 1기 배치하세요!")
		return
	phase = "battle"
	selected_bench_uid = -1; selected_junk_idx = -1; dragging_unit_uid = -1; battle_board.set_drop_preview(false)
	battle_board.highlight_tiles(false)
	var m_bon := meta.get_rune_bonuses() if meta != null else {"dps_mult": 1.0, "hp_mult": 1.0, "aspd_mult": 1.0, "reward_mult": 1.0}
	var b_map: Dictionary = {}
	if meta != null:
		for fam: String in ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"]:
			b_map[fam] = meta.get_bond_mult(fam)
	m_bon["bond_mults"] = b_map
	battle_board.start_wave(wave, _get_synergy_counts(), m_bon)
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
		hud.show_end(false, wave)

func _on_wave_cleared(is_boss_wave: bool) -> void:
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

	if wave >= GameData.WAVES.size():
		phase = "victory"
		hud.show_end(true, wave)
		_refresh_hud()
		return

	phase = "outcome"
	_pending_after_outcome_core = (wave == 2 or wave == 4 or wave == 5 or wave == 7) and cores.size() < 5
	hud.show_stage_outcome(out)
	_refresh_hud()

func _on_outcome_continue() -> void:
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
	eqs.append(iid)
	target["items"] = eqs
	var idf := GameData.get_item(iid)
	target["max_hp"] = int(target["max_hp"]) + int(idf.get("hp", 0))
	target["hp"] = int(target["max_hp"])
	target["dps"] = int(target["dps"]) + int(idf.get("dps", 0))
	target["armor"] = int(target.get("armor", 0)) + int(idf.get("armor", 0))
	target["atk_spd"] = float(target.get("atk_spd", 1.0)) + float(idf.get("aspd", 0.0))
	target["crit_chance"] = float(target.get("crit_chance", 0.10)) + float(idf.get("crit", 0.0))
	target["crit_mult"] = float(target.get("crit_mult", 1.55)) + float(idf.get("crit_dmg", 0.0))
	target["lifesteal"] = float(target.get("lifesteal", 0.0)) + float(idf.get("lifesteal", 0.0))
	target["cdr"] = minf(0.55, float(target.get("cdr", 0.0)) + float(idf.get("cdr", 0.0)))
	target["start_shield"] = int(target.get("start_shield", 0)) + int(idf.get("shield", 0))
	audio.sfx_pop()
	if battle_board.board_units.has(target):
		var tpos := Vector3(float(target["x"]), 0.55, float(target["z"]))
		battle_board.spawn_damage_popup(tpos, "[장비] %s!" % str(idf["name"]), Color("#93c5fd"), false)
		target["sq_scale"] = Vector3(1.22, 0.80, 1.0)
	hud.show_caption("[장비] %s에게 [%s] 장착!" % [str(target["name"]), str(idf["name"])])
	_refresh_hud()

func _open_shop(regenerate: bool = true) -> void:
	phase = "shop"
	if regenerate:
		var kept: Array[Dictionary] = []
		for fo: Dictionary in frozen_offers:
			kept.append(fo)
		frozen_offers.clear()
		shop_offers = kept
		if shop_offers.size() < 5 and claw_lv < 5:
			var nl: Dictionary = GameData.CLAW_LEVELS[claw_lv]
			shop_offers.append({"type": "claw", "title": "집게 솔레노이드 Lv.%d" % int(nl["lv"]), "desc": "닫힘 토크 %.1f로 강화" % float(nl["torque"]), "cost": _shop_price(int(nl["cost"])), "frozen": false})
		var am := GameData.CLAW_MODS.filter(func(m): return not mods.has(m["id"]))
		am.shuffle()
		if shop_offers.size() < 5 and not am.is_empty() and mods.size() < 5:
			var m: Dictionary = am[0]
			shop_offers.append({"type": "mod", "id": m["id"], "title": "[개조] " + m["name"], "desc": m["desc"], "cost": _shop_price(int(m["cost"])), "frozen": false})
		var it_pool := GameData.ITEMS.duplicate()
		it_pool.shuffle()
		var it_i := 0
		while shop_offers.size() < 4 and it_i < it_pool.size():
			var it: Dictionary = it_pool[it_i]
			it_i += 1
			shop_offers.append({"type": "item", "id": it["id"], "title": "[장비] " + it["name"], "desc": it["desc"], "cost": _shop_price(int(it["cost"])), "frozen": false})
		if shop_offers.size() < 5:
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
		hud.show_caption("[흡수] 흡수 모드! 대기석에서 먹일 제물 유닛을 클릭하세요 (1회 후 자동 해제)")
	_refresh_hud()

func _grant_xp_and_check_evo(target: Dictionary, raw_xp: int) -> void:
	var xp_bonus := 1.40 if cores.has("double_fold") else 1.0
	for rs: Dictionary in target.get("random_stats", []):
		if str(rs["id"]) == "xp_gain":
			xp_bonus += float(rs["val"]) * 0.01
	for iid: String in target.get("items", []):
		xp_bonus += float(GameData.get_item(iid).get("xp_gain", 0)) * 0.01
	var gain := maxi(1, int(round(float(raw_xp) * xp_bonus)))
	target["xp"] = int(target.get("xp", 0)) + gain
	var tpos := Vector3(float(target.get("x", 1.8)), 0.50, float(target.get("z", 0.0)))
	if battle_board.board_units.has(target):
		battle_board.spawn_ring_fx(Vector3(tpos.x, 0.32, tpos.z), Color(0.65, 0.92, 1.0, 0.85), 0.3, 1.5, 0.30, 0.4)
		battle_board.spawn_damage_popup(tpos, "흡수! +%d XP" % gain, Color("#a5f3fc"), false)
		target["sq_scale"] = Vector3(1.26, 0.76, 1.0)
	audio.sfx_pop()

	var star := int(target["star"])
	var xp_need := int(target.get("xp_next", 30))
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

func _inherit_imprints(target: Dictionary, sac: Dictionary) -> String:
	var max_slots := 4 if int(target["star"]) >= 3 else 3
	var t_imps: Array = target.get("imprints", [])
	var msg := ""
	for s_imp: Dictionary in sac.get("imprints", []):
		var sid := str(s_imp["id"])
		var merged_imp := false
		for ti: Dictionary in t_imps:
			if str(ti["id"]) == sid:
				if int(ti.get("lv", 1)) < 3:
					ti["lv"] = int(ti.get("lv", 1)) + 1
					msg = "각인 강화 [%s Lv.%d]" % [str(ti["name"]), int(ti["lv"])]
				merged_imp = true
				break
		if not merged_imp and t_imps.size() < max_slots:
			t_imps.append(s_imp.duplicate())
			msg = "각인 계승 [%s]" % str(s_imp["name"])
	target["imprints"] = t_imps
	return msg

func _absorb_sacrifice(target: Dictionary, sac: Dictionary) -> bool:
	if target.is_empty() or sac.is_empty() or int(target["uid"]) == int(sac["uid"]):
		return false
	if bool(sac.get("locked", false)):
		hud.show_caption("[잠금] 잠긴 유닛은 제물로 흡수할 수 없습니다!")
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
	var same_fam := str(target.get("family", "")) == str(sac.get("family", ""))
	var base_xp := 35 if int(sac["star"]) >= 2 else (15 if same_fam else 10)
	var imp_msg := _inherit_imprints(target, sac)
	_grant_xp_and_check_evo(target, base_xp)
	var extra := (" · " + imp_msg) if imp_msg != "" else ""
	hud.show_caption("[흡수] %s이(가) %s 흡수! (+%d XP%s)" % [str(target["name"]), str(sac["name"]), base_xp, extra])
	return true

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
		hud.show_caption("대기석에 흡수할 잠금 해제된 1성 유닛이 없습니다.")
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
		var same_fam := str(target.get("family", "")) == str(s.get("family", ""))
		total_xp += 15 if same_fam else 10
		var im := _inherit_imprints(target, s)
		if im != "":
			last_imp = im
	_grant_xp_and_check_evo(target, total_xp)
	var extra := (" · " + last_imp) if last_imp != "" else ""
	hud.show_caption("[일괄] 1성 %d기 일괄 흡수! (+%d XP%s)" % [sacs.size(), total_xp, extra])
	_refresh_hud()

func _open_evolution_modal(target: Dictionary, next_star: int) -> void:
	pending_evo_uid = int(target["uid"])
	var d := GameData.get_unit(str(target["id"]))
	var choices: Array[Dictionary] = []
	if next_star == 2:
		var b2: Array = d.get("branches_2", [])
		for cid: String in b2:
			var cd := GameData.get_unit(cid)
			choices.append({
				"id": cid, "name": str(cd["name"]),
				"tags_str": "/".join(cd["tags"]),
				"desc": "%s (HP×%.1f · DPS×%.1f)" % [str(cd["desc"]), float(cd["hp_mult"]), float(cd["dps_mult"])]
			})
	else:
		var b3: Array = d.get("branches_3", [])
		for t3_id: String in b3:
			var td := GameData.get_tier3_def(t3_id)
			choices.append({
				"id": t3_id, "name": str(td["name"]),
				"tags_str": "/".join(target["tags"]),
				"desc": "%s (HP×%.1f · DPS×%.1f)" % [str(td["desc"]), float(td["hp_mult"]), float(td["dps_mult"])]
			})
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
	var cur_star := int(target["star"])
	if cur_star == 1:
		var cd := GameData.get_unit(choice_id)
		target["id"] = choice_id
		target["name"] = str(cd["name"])
		target["tags"] = cd["tags"]
		target["skill"] = str(cd["skill"])
		target["star"] = 2
		target["xp_next"] = 80
		target["max_hp"] = int(round(float(target["max_hp"]) * float(cd.get("hp_mult", 2.2))))
		target["hp"] = target["max_hp"]
		target["dps"] = int(round(float(target["dps"]) * float(cd.get("dps_mult", 2.2))))
		target["pop_angle"] = -PI * 0.5
	else:
		var td := GameData.get_tier3_def(choice_id)
		target["name"] = str(td["name"])
		target["star"] = 3
		target["xp_next"] = 50
		target["max_hp"] = int(round(float(target["max_hp"]) * float(td.get("hp_mult", 2.3))))
		target["hp"] = target["max_hp"]
		target["dps"] = int(round(float(target["dps"]) * float(td.get("dps_mult", 2.3))))
		target["crit_chance"] = float(target.get("crit_chance", 0.10)) + float(td.get("crit_bonus", 0.0))
		target["lifesteal"] = float(target.get("lifesteal", 0.0)) + float(td.get("ls_bonus", 0.0))
		target["atk_spd"] = float(target.get("atk_spd", 1.0)) + float(td.get("aspd_bonus", 0.0))
		target["armor"] = int(target.get("armor", 0)) + int(td.get("armor_bonus", 0))
		target["pop_angle"] = -PI * 0.5

	battle_board.rebuild_unit_meshes()
	battle_board.spawn_merge_effect_at(Vector2(float(target.get("x", 2.0)), float(target.get("z", 0.0))), int(target["star"]), str(target["name"]))
	hud.show_caption("★ %s %d성 전직 완료!" % [str(target["name"]), int(target["star"])])
	_refresh_hud()

func _on_bench_selected(uid: int) -> void:
	selected_junk_idx = -1
	if absorb_mode and inspected_uid != -1 and inspected_uid != uid:
		var target := _find_unit_by_uid(inspected_uid)
		var sac := _find_unit_by_uid(uid)
		absorb_mode = false
		_absorb_sacrifice(target, sac)
		_refresh_hud()
		return
	absorb_mode = false
	inspected_uid = uid
	selected_bench_uid = -1 if selected_bench_uid == uid else uid
	battle_board.highlight_tiles(phase == "deploy" and selected_bench_uid != -1)
	_refresh_hud()

func _on_junk_selected(idx: int) -> void:
	selected_bench_uid = -1
	selected_junk_idx = -1 if selected_junk_idx == idx else idx
	battle_board.highlight_tiles(false)
	_refresh_hud()

func _cycle_cam_mode() -> void:
	cam_mode = "all" if cam_mode == "auto" else "auto"
	hud.btn_cam.text = "시점:전체" if cam_mode == "all" else "시점:자동"

func _toggle_feel_mode() -> void:
	reduce_motion = not reduce_motion
	shake_strength = 0.25 if reduce_motion else 0.85
	battle_board.reduce_flash = reduce_motion
	if vp_container != null:
		vp_container.material = null if reduce_motion else _ts_mat
	if sub_vp != null:
		sub_vp.msaa_3d = Viewport.MSAA_DISABLED if reduce_motion else Viewport.MSAA_2X
	hud.btn_feel.text = "연출:약" if reduce_motion else "연출:강"
	hud.show_caption("저자극·고성능 모드 (블러·MSAA·플래시 완화)" if reduce_motion else "풀 타격감 연출 모드 활성화!")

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

func _on_battle_feedback(tier: String, _pos: Vector3, sfx_tag: String) -> void:
	match sfx_tag:
		"hit": audio.sfx_hit(false)
		"hit_heavy": audio.sfx_hit(true)
		"crit": audio.sfx_crit()
		"enemy_die": audio.sfx_enemy_die()
		"tell": audio.sfx_tell_warning()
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

func _toggle_speed() -> void:
	speed_mult = 2.0 if speed_mult == 1.0 else 1.0
	hud.btn_speed.text = "%d× 배속" % int(speed_mult)

func _toggle_mute() -> void:
	audio.muted = not audio.muted
	hud.btn_mute.text = "음소거" if audio.muted else "소리 ON"

func _on_drop_claw_btn() -> void:
	var in_claw := (phase == "claw" or phase == "emergency_claw")
	if in_claw and tilt_lock_timer <= 0.0 and not overtime_active:
		if claw_rig.request_drop_or_brake():
			audio.sfx_joystick_click()

func _on_side_view_btn() -> void:
	var in_claw := (phase == "claw" or phase == "emergency_claw")
	if in_claw:
		cam_side_view = not cam_side_view
		audio.sfx_joystick_click()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and hud != null and not hud.show_touch_pad:
		hud.set_touch_pad(true)
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		if audio != null:
			audio.ensure_bgm_started()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		var in_claw := (phase == "claw" or phase == "emergency_claw")
		if in_claw and not hud.shop_overlay.visible and not hud.evo_overlay.visible and not hud.core_overlay.visible and not hud.end_overlay.visible:
			get_viewport().set_input_as_handled()
			if tilt_lock_timer <= 0.0 and not overtime_active:
				if claw_rig.request_drop_or_brake():
					audio.sfx_joystick_click()

func _unhandled_input(event: InputEvent) -> void:
	var in_claw := (phase == "claw" or phase == "emergency_claw")
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.meta_pressed or event.alt_pressed:
			return
		if event.keycode == KEY_R:
			_trigger_shake()
		elif in_claw and (event.keycode == KEY_Q or event.keycode == KEY_E or event.keycode == KEY_TAB):
			cam_side_view = not cam_side_view
			audio.sfx_joystick_click()
		elif in_claw and event.keycode == KEY_SPACE:
			if tilt_lock_timer <= 0.0 and not overtime_active:
				if claw_rig.request_drop_or_brake():
					audio.sfx_joystick_click()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if in_claw:
				cam_dist = clampf(cam_dist - 0.45, 4.4, 13.0)
			else:
				battle_zoom_offset = clampf(battle_zoom_offset - 0.85, -5.5, 4.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if in_claw:
				cam_dist = clampf(cam_dist + 0.45, 4.4, 13.0)
			else:
				battle_zoom_offset = clampf(battle_zoom_offset + 0.85, -5.5, 4.5)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if in_claw and event.pressed:
				cam_side_view = not cam_side_view
				audio.sfx_joystick_click()
			elif not in_claw:
				dragging_cam = event.pressed
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if in_claw:
					var m_hit := _raycast_claw_bin_plane(event.position)
					if bool(m_hit["inside"]) and tilt_lock_timer <= 0.0 and not overtime_active:
						_claw_press_active = true
						_claw_press_start = event.position
						_claw_touch_pos = event.position
						_claw_dragged = false
				elif phase == "deploy" or phase == "battle":
					_try_raycast_deploy(event.position)
			else:
				if _claw_press_active:
					_claw_press_active = false
					if in_claw and not _claw_dragged and tilt_lock_timer <= 0.0 and not overtime_active:
						if claw_rig.request_drop_or_brake():
							audio.sfx_joystick_click()
				if dragging_unit_uid != -1:
					var du := _find_unit_by_uid(dragging_unit_uid)
					if not du.is_empty():
						battle_board.resolve_unit_separation(du)
						audio.sfx_joystick_click()
					dragging_unit_uid = -1
					battle_board.set_drop_preview(false)
	elif event is InputEventMouseMotion:
		if _claw_press_active:
			_claw_touch_pos = event.position
			if event.position.distance_to(_claw_press_start) > 16.0:
				_claw_dragged = true
		if dragging_cam:
			battle_pan.x = clampf(battle_pan.x - event.relative.x * 0.015, -3.5, 3.8)
			battle_pan.y = clampf(battle_pan.y - event.relative.y * 0.015, -2.4, 2.4)
		elif dragging_unit_uid != -1 and phase == "deploy":
			var mpos := _raycast_cutting_mat(event.position)
			if bool(mpos["hit"]):
				var du := _find_unit_by_uid(dragging_unit_uid)
				if not du.is_empty():
					var p := battle_board.clamp_arena_pos(mpos["pos_xz"])
					du["x"] = p.x; du["z"] = p.y
					du["home_x"] = p.x; du["home_z"] = p.y
					battle_board.set_drop_preview(true, p)
		elif phase == "deploy" and selected_bench_uid != -1:
			var mpos := _raycast_cutting_mat(event.position)
			battle_board.set_drop_preview(bool(mpos["hit"]), mpos["pos_xz"])

func _raycast_claw_bin_plane(screen_pos: Vector2) -> Dictionary:
	var vp_pos := screen_pos
	var from := camera.project_ray_origin(vp_pos)
	var dir := camera.project_ray_normal(vp_pos)
	if absf(dir.y) < 0.001:
		return {"inside": false, "local_xz": Vector2.ZERO}
	var plane_y := 0.85
	var t := (plane_y - from.y) / dir.y
	if t <= 0.0:
		return {"inside": false, "local_xz": Vector2.ZERO}
	var hit := from + dir * t
	var lx := hit.x - BIN_CX
	var lz := hit.z
	var inside := absf(lx) <= (ClawRig.BIN_W * 0.5 + 0.12) and absf(lz) <= (ClawRig.BIN_D * 0.5 + 0.12)
	return {"inside": inside, "local_xz": Vector2(lx, lz)}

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

func _try_raycast_deploy(screen_pos: Vector2) -> void:
	var mhit := _raycast_cutting_mat(screen_pos)
	if not bool(mhit["hit"]):
		return
	var click_xz: Vector2 = battle_board.clamp_arena_pos(mhit["pos_xz"])
	var existing: Dictionary = battle_board.find_unit_near(click_xz, 0.56)

	if not existing.is_empty():
		inspected_uid = int(existing["uid"])
	if phase != "deploy":
		_refresh_hud()
		return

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
		_grant_xp_and_check_evo(existing, 6)
		hud.show_caption("[덧대기] %s에게 %s!" % [existing["name"], GameData.JUNK_TYPES[jk]["stat_text"]])
		_refresh_hud()
		return

	if selected_bench_uid != -1:
		var bidx := -1
		for i in range(bench.size()):
			if int(bench[i]["uid"]) == selected_bench_uid:
				bidx = i
				break
		if bidx == -1:
			return
		var max_board := 10 if relics.has("shelf") else 8
		if battle_board.board_units.size() >= max_board:
			hud.show_caption("최대 배치(%d기) 도달!" % max_board)
			return
		var u: Dictionary = bench.pop_at(bidx)
		u["x"] = click_xz.x; u["z"] = click_xz.y
		u["home_x"] = click_xz.x; u["home_z"] = click_xz.y
		u["pop_angle"] = -PI * 0.5
		battle_board.board_units.append(u)
		battle_board.resolve_unit_separation(u)
		inspected_uid = int(u["uid"])
		selected_bench_uid = -1
		battle_board.highlight_tiles(false)
		battle_board.set_drop_preview(false)
		audio.sfx_pop()
		battle_board.spawn_unbox_burst_at(Vector2(float(u["x"]), float(u["z"])))
		hud.show_caption("[배치] %s 언박싱! 종이 인형 팝업!" % u["name"])
		battle_board.rebuild_unit_meshes()
		_refresh_hud()
		return

	if not existing.is_empty():
		dragging_unit_uid = int(existing["uid"])
		battle_board.set_drop_preview(true, Vector2(float(existing["x"]), float(existing["z"])))
		_refresh_hud()

func _physics_process(delta: float) -> void:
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

		var raw_x := (1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0) - (1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0)
		var raw_z := (1.0 if (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) else 0.0) - (1.0 if (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) else 0.0)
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

		var fine := mods.has("fine_gear") and Input.is_key_pressed(KEY_SHIFT)
		var aim_screen := _claw_touch_pos if _claw_press_active else get_viewport().get_mouse_position()
		var m_aim := _raycast_claw_bin_plane(aim_screen)
		var use_mouse := (tilt_lock_timer <= 0.0 and not overtime_active and raw_dir == Vector2.ZERO and bool(m_aim["inside"]))
		claw_rig.step_claw(delta, move_dir, fine, use_mouse, m_aim["local_xz"])
		audio.set_motor_state(claw_rig.current_move_ratio, claw_rig.current_winch_ratio)
		hud.lbl_timer.text = "%.1fs" % aim_timer
		if overtime_active:
			hud.lbl_grabs.text = "[!] 오버타임 인양 중!"
		elif tilt_lock_timer > 0.0:
			hud.lbl_grabs.text = "[TILT] 잠금 %.1fs" % tilt_lock_timer
		else:
			hud.lbl_grabs.text = "무제한 스피드 뽑기"
	elif phase == "battle":
		battle_board.step_battle(delta, _get_synergy_counts(), speed_mult)
		hud.lbl_timer.text = "%ds" % int(battle_board.battle_timer)
		_dps_refresh_t -= delta
		if _dps_refresh_t <= 0.0:
			_dps_refresh_t = 0.25
			hud.update_dps_meter(battle_board.get_dps_report())
		if not battle_board.boss.is_empty() and int(battle_board.boss["hp"]) > 0:
			hud.lbl_boss.visible = true
			hud.lbl_boss.text = "[보스] %s  HP %d / %d" % [battle_board.boss["name"], int(battle_board.boss["hp"]), int(battle_board.boss["max_hp"])]
		else:
			hud.lbl_boss.visible = false
	else:
		hud.lbl_timer.text = "배치"

func _process(delta: float) -> void:
	battle_board.step_visuals(delta)
	_step_falling_leaves(delta)

	var vp_size := get_viewport().get_visible_rect().size
	var mpos := get_viewport().get_mouse_position()
	var nx := clampf((mpos.x / maxf(1.0, vp_size.x)) * 2.0 - 1.0, -1.0, 1.0)
	var ny := clampf((mpos.y / maxf(1.0, vp_size.y)) * 2.0 - 1.0, -1.0, 1.0)
	cam_parallax_yaw = lerpf(cam_parallax_yaw, -nx * deg_to_rad(10.0), clampf(8.0 * delta, 0.0, 1.0))
	cam_parallax_pitch = lerpf(cam_parallax_pitch, ny * deg_to_rad(4.0), clampf(8.0 * delta, 0.0, 1.0))

	var in_claw := (phase == "claw" or phase == "emergency_claw")
	var want_x := 3.2
	var want_y := 0.85
	var want_z := 0.0
	var want_dist := 16.5
	if cam_mode == "all":
		want_x = 3.2; want_y = 0.85; want_z = 0.0; want_dist = 20.5
		cam_yaw = lerpf(cam_yaw, 0.0, clampf(6.0 * delta, 0.0, 1.0))
		cam_pitch = lerpf(cam_pitch, 0.72, clampf(6.0 * delta, 0.0, 1.0))
	elif in_claw:
		want_x = BIN_CX; want_y = 1.42; want_z = 0.0; want_dist = 7.45
		var target_yaw := -PI * 0.5 if cam_side_view else 0.28
		var target_pitch := 0.26 if cam_side_view else 0.44
		cam_yaw = lerpf(cam_yaw, target_yaw, clampf(14.0 * delta, 0.0, 1.0))
		cam_pitch = lerpf(cam_pitch, target_pitch, clampf(12.0 * delta, 0.0, 1.0))
	else:
		want_x = 5.25 + battle_pan.x; want_y = 0.55; want_z = battle_pan.y
		want_dist = clampf(16.2 + battle_zoom_offset, 9.0, 22.0)
		cam_yaw = lerpf(cam_yaw, 0.0, clampf(6.0 * delta, 0.0, 1.0))
		cam_pitch = lerpf(cam_pitch, 0.78, clampf(6.0 * delta, 0.0, 1.0))

	cam_target_x = lerpf(cam_target_x, want_x, clampf(7.5 * delta, 0.0, 1.0))
	cam_target_y = lerpf(cam_target_y, want_y, clampf(7.5 * delta, 0.0, 1.0))
	cam_target_z = lerpf(cam_target_z, want_z, clampf(7.5 * delta, 0.0, 1.0))
	if cam_mode == "auto" or not in_claw:
		cam_dist = lerpf(cam_dist, want_dist, clampf(7.0 * delta, 0.0, 1.0))

	var real_dt := delta / maxf(Engine.time_scale, 0.0001)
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
	hud.refresh({
		"wave": wave, "phase": phase, "shop_hp": shop_hp, "coins": coins,
		"claw_lv": claw_lv, "torque": _get_claw_torque(),
		"overtime": overtime_active, "tilt_locked": tilt_lock_timer > 0.0,
		"bench": bench, "junk_bag": junk_bag,
		"selected_bench_uid": selected_bench_uid, "selected_junk_idx": selected_junk_idx,
		"syn_counts": _get_synergy_counts(), "upgrades": ups,
		"inspected_unit": _find_unit_by_uid(inspected_uid), "absorb_mode": absorb_mode, "cores": cores, "item_bag": item_bag, "meta": meta, "claw_head": claw_head_id, "unlocked_heads": _get_unlocked_heads(), "prism_pity": prism_pity
	})
