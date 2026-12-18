class_name ClawVisuals
extends RefCounted

## Manages ClawStage cabinet, gantry rails, depth ruler ticks, ceiling LED shadow, laser (mod-only), console, and LED FX.

var _stage: StageBase
var _gantry_bar: MeshInstance3D
var _trolley_box: Node3D
var _power_cord_mm: MultiMeshInstance3D
var _rail_ticks_mm: MultiMeshInstance3D
var _interior_light: OmniLight3D
var _console_led_lbl: Label3D
var _push_flap_pivot: Node3D
var _push_flap_t: float = 0.0
var _cable_mesh: MeshInstance3D
var _laser_beam: MeshInstance3D
var _reticle_ring: MeshInstance3D
var _drop_shadow_disc: MeshInstance3D
var _clamp_ring: MeshInstance3D
var _clamp_ring_t: float = 0.0
var _console_stick: Node3D
var _console_btn: MeshInstance3D
var _console_btn_mat: StandardMaterial3D
var _console_btn_shader: ShaderMaterial
var _chute_led_mat: StandardMaterial3D
var _corner_led_mat: StandardMaterial3D
var _ir_beam_mat: StandardMaterial3D
var _chute_flash_t: float = 0.0
var _glass_pane: MeshInstance3D
var _voltage_led_mesh: MeshInstance3D
var _voltage_led_mat: StandardMaterial3D
var _voltage_is_low: bool = false
var _voltage_ratio: float = 1.0
var _voltage_blink_t: float = 0.0


func _init(stage: StageBase) -> void:
	_stage = stage


func build_cabinet() -> void:
	# Clean smooth cream-ivory marble playfield deck (matches concept art — zero tiled gold grid!)
	var floor_mat := _make_mat(Color("#f4ece0"), 0.20, 0.06)
	floor_mat.albedo_texture = _build_inlaid_marble_floor_tex()
	floor_mat.uv1_triplanar = true
	floor_mat.uv1_world_triplanar = true
	floor_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	floor_mat.clearcoat_enabled = true
	floor_mat.clearcoat = 0.45
	floor_mat.clearcoat_roughness = 0.16

	_mount_stage_glb("res://assets/stage_modular/claw_cabinet_blueprint.glb", Vector3.ZERO, Vector3.ONE)

	var wall_body := StaticBody3D.new()
	wall_body.name = "CabinetWalls"
	wall_body.collision_layer = 1
	wall_body.collision_mask = 2 | 4
	var wall_pm := PhysicsMaterial.new()
	wall_pm.friction = 0.44
	wall_pm.bounce = 0.12
	wall_body.physics_material_override = wall_pm
	_stage.add_child(wall_body)

	_add_static_box(wall_body, Vector3(0.39, 0.06, 0.0), Vector3(1.68, 0.12, 2.20), floor_mat)
	_add_static_box(wall_body, Vector3(-0.84, 0.06, -0.38), Vector3(0.80, 0.12, 1.44), floor_mat)

	# 45-deg anti-corner-trap floor fillets
	_add_static_box(wall_body, Vector3(-2.45 * 0.5 + 0.05, 0.13, -0.38), Vector3(0.14, 0.14, 1.44), null, Vector3(0.0, 0.0, deg_to_rad(45.0)))
	_add_static_box(wall_body, Vector3(0.0, 0.13, -2.20 * 0.5 + 0.05), Vector3(2.45 - 0.10, 0.14, 0.14), null, Vector3(deg_to_rad(-45.0), 0.0, 0.0))
	_add_static_box(wall_body, Vector3(2.45 * 0.5 - 0.05, 0.13, 0.0), Vector3(0.14, 0.14, 2.20 - 0.10), null, Vector3(0.0, 0.0, deg_to_rad(-45.0)))
	_add_static_box(wall_body, Vector3(0.38, 0.13, 2.20 * 0.5 - 0.05), Vector3(1.64, 0.14, 0.14), null, Vector3(deg_to_rad(45.0), 0.0, 0.0))

	var acrylic_body := StaticBody3D.new()
	acrylic_body.name = "AcrylicDividers"
	acrylic_body.collision_layer = 1
	acrylic_body.collision_mask = 2 | 4
	var acrylic_pm := PhysicsMaterial.new()
	acrylic_pm.friction = 0.08
	acrylic_pm.bounce = 0.05
	acrylic_body.physics_material_override = acrylic_pm
	_stage.add_child(acrylic_body)

	var acrylic_mat := StandardMaterial3D.new()
	acrylic_mat.albedo_color = Color(0.95, 0.97, 0.98, 0.13)
	acrylic_mat.roughness = 0.04
	acrylic_mat.metallic = 0.06
	acrylic_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Slim crystal-clear acrylic chute partition (zero thick yellow LED bars — matches concept art!)
	_add_static_box(acrylic_body, Vector3(-0.44, 0.34, 0.72), Vector3(0.018, 0.48, 0.76), acrylic_mat)
	_add_static_box(acrylic_body, Vector3(-0.44, 0.595, 0.72), Vector3(0.024, 0.024, 0.76), null, Vector3(0.0, 0.0, deg_to_rad(45.0)))
	_add_static_box(acrylic_body, Vector3(-0.84, 0.34, 0.34), Vector3(0.80, 0.48, 0.018), acrylic_mat)
	_add_static_box(acrylic_body, Vector3(-0.84, 0.595, 0.34), Vector3(0.80, 0.024, 0.024), null, Vector3(deg_to_rad(45.0), 0.0, 0.0))

	# Thick invisible containment walls
	_add_static_box(wall_body, Vector3(-2.45 * 0.5 - 0.18, 2.82 * 0.5, 0.0), Vector3(0.36, 2.82 + 0.6, 2.20 + 0.4), null)
	_add_static_box(wall_body, Vector3(2.45 * 0.5 + 0.18, 2.82 * 0.5, 0.0), Vector3(0.36, 2.82 + 0.6, 2.20 + 0.4), null)
	_add_static_box(wall_body, Vector3(0.0, 2.82 * 0.5, -2.20 * 0.5 - 0.18), Vector3(2.45 + 0.4, 2.82 + 0.6, 0.36), null)
	_add_static_box(wall_body, Vector3(0.0, 2.82 * 0.5, 2.20 * 0.5 + 0.18), Vector3(2.45 + 0.4, 2.82 + 0.6, 0.36), null)

	# Deep dark-walnut prize chute drop-well + slim antique-brass deck edge lip
	var well_mat := _make_mat(Color("#120b08"), 0.88, 0.06)
	_add_visual_box(_stage, Vector3(-0.84, 0.005, 0.72), Vector3(0.78, 0.020, 0.74), well_mat)
	# Warm antique-bronze chute inner step surround (matches concept art dark bronze left chute box)
	var chute_trim := _make_mat(Color("#4b3522"), 0.52, 0.25)
	_add_visual_box(_stage, Vector3(-0.84, 0.075, 1.07), Vector3(0.80, 0.11, 0.045), chute_trim)
	# Antique brass front marble deck edge trim (zero neon emission)
	var lip_brass := _make_mat(Color("#b69148"), 0.28, 0.84)
	_add_visual_box(_stage, Vector3(0.39, 0.122, 1.092), Vector3(1.68, 0.022, 0.028), lip_brass)

	# Unified 3-sided showcase glass (Front + Left + Right merged into 1 draw call!)
	_glass_pane = MeshInstance3D.new()
	_glass_pane.name = "ShowcaseGlass3Sides"
	_glass_pane.mesh = _build_showcase_glass_3sides_mesh()
	_glass_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_glass_pane)


func build_gantry_and_console() -> void:
	var rail_mat := _make_mat(Color("#9aa3b0"), 0.24, 0.88)
	var gold_mat := _make_mat(Color("#b69148"), 0.28, 0.84)
	var red_mat := _make_mat(Color("#c8222a"), 0.07, 0.06)
	red_mat.clearcoat_enabled = true
	red_mat.clearcoat = 0.94
	red_mat.clearcoat_roughness = 0.05

	# Slim cylindrical brushed-steel side rails (matches concept art twin precision rods)
	_add_batched_boxes(_stage, "GantrySideRails", [
		[Vector3(-(2.45 * 0.5 - 0.08), 2.68 + 0.10, 0.0), Vector3(0.032, 0.032, 2.20 - 0.12)],
		[Vector3(+(2.45 * 0.5 - 0.08), 2.68 + 0.10, 0.0), Vector3(0.032, 0.032, 2.20 - 0.12)],
	], rail_mat)

	# Sleek twin-feel horizontal bridge rod riding along Z
	_gantry_bar = MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = 0.022; gm.bottom_radius = 0.022; gm.height = 2.45 - 0.12; gm.radial_segments = 10
	_gantry_bar.mesh = gm
	_gantry_bar.rotation.z = PI * 0.5
	_gantry_bar.material_override = rail_mat
	_gantry_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_gantry_bar)

	_trolley_box = Node3D.new()
	_trolley_box.name = "BrassTrolley"
	_stage.add_child(_trolley_box)
	var trolley_scn: PackedScene = load("res://assets/stage_modular/claw_trolley_brass.glb")
	if trolley_scn != null:
		var ti := trolley_scn.instantiate()
		for ch in ti.find_children("*", "GeometryInstance3D", true, false):
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_trolley_box.add_child(ti)
	else:
		_add_visual_box(_trolley_box, Vector3.ZERO, Vector3(0.28, 0.18, 0.22), gold_mat)

	# Compact refined solenoid voltage indicator jewel on brass trolley front plate
	_voltage_led_mesh = MeshInstance3D.new()
	_voltage_led_mesh.name = "VoltageStatusLED"
	var vlm := CylinderMesh.new()
	vlm.top_radius = 0.018
	vlm.bottom_radius = 0.018
	vlm.height = 0.014
	vlm.radial_segments = 8
	_voltage_led_mesh.mesh = vlm
	_voltage_led_mat = _make_emissive_mat(Color("#5eead4"), Color("#14b8a6"), 1.05)
	_voltage_led_mesh.material_override = _voltage_led_mat
	_voltage_led_mesh.position = Vector3(0.0, 0.008, 0.124)
	_voltage_led_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_voltage_led_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trolley_box.add_child(_voltage_led_mesh)
	apply_guild_skin_tint()

	# 26-segment dark rubber coiled helical power cord (matches concept art hanging coiled cord!)
	_power_cord_mm = MultiMeshInstance3D.new()
	_power_cord_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_power_cord_mm.name = "PowerCordMultiMesh"
	_power_cord_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cord_mesh := TorusMesh.new()
	cord_mesh.inner_radius = 0.010; cord_mesh.outer_radius = 0.027; cord_mesh.rings = 7; cord_mesh.ring_segments = 4
	cord_mesh.material = _make_mat(Color("#1b1d24"), 0.58, 0.18)
	var cord_mm := MultiMesh.new()
	cord_mm.transform_format = MultiMesh.TRANSFORM_3D
	cord_mm.mesh = cord_mesh
	cord_mm.instance_count = 34
	_power_cord_mm.multimesh = cord_mm
	_stage.add_child(_power_cord_mm)

	_interior_light = OmniLight3D.new()
	_interior_light.position = Vector3(0.0, 2.55, 0.12)
	_interior_light.light_color = Color("#ffe4b8")
	_interior_light.light_energy = 1.65
	_interior_light.omni_range = 4.8
	_interior_light.shadow_enabled = false
	_stage.add_child(_interior_light)

	_cable_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.011; cm.bottom_radius = 0.011; cm.height = 1.0; cm.radial_segments = 8
	_cable_mesh.mesh = cm
	_cable_mesh.material_override = _make_mat(Color("#474d59"), 0.32, 0.85)
	_cable_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_cable_mesh)

	# Ceiling LED projected drop shadow disc (always visible in IDLE/DESCEND for natural depth cue!)
	_drop_shadow_disc = MeshInstance3D.new()
	var sm_disc := CylinderMesh.new()
	sm_disc.top_radius = 0.22; sm_disc.bottom_radius = 0.22; sm_disc.height = 0.008; sm_disc.radial_segments = 12
	_drop_shadow_disc.mesh = sm_disc
	var shad_mat := StandardMaterial3D.new()
	shad_mat.albedo_color = Color(0.04, 0.02, 0.01, 0.42)
	shad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drop_shadow_disc.material_override = shad_mat
	_drop_shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_drop_shadow_disc)

	# Precision laser beam + spinning aiming reticle (HIDDEN in stock mode; enabled only with precision_laser mod!)
	var laser_mat := StandardMaterial3D.new()
	laser_mat.albedo_color = Color(0.28, 0.90, 1.0, 0.38)
	laser_mat.emission_enabled = true
	laser_mat.emission = Color("#38bdf8")
	laser_mat.emission_energy_multiplier = 1.8
	laser_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_laser_beam = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.009; bm.bottom_radius = 0.009; bm.height = 1.0; bm.radial_segments = 8
	_laser_beam.mesh = bm
	_laser_beam.material_override = laser_mat
	_laser_beam.visible = false
	_laser_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_laser_beam)

	_reticle_ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.15; rm.outer_radius = 0.195; rm.rings = 14; rm.ring_segments = 5
	_reticle_ring.mesh = rm
	_reticle_ring.material_override = laser_mat
	_reticle_ring.visible = false
	_reticle_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_reticle_ring)

	_clamp_ring = MeshInstance3D.new()
	var crm := TorusMesh.new()
	crm.inner_radius = 0.14; crm.outer_radius = 0.19; crm.rings = 12; crm.ring_segments = 5
	_clamp_ring.mesh = crm
	_clamp_ring.material_override = _make_emissive_mat(Color("#fde047"), Color("#facc15"), 2.4)
	_clamp_ring.visible = false
	_clamp_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_clamp_ring)

	# Interactive front arcade joystick & amber DROP button
	_console_stick = Node3D.new()
	_console_stick.position = Vector3(-0.425, -0.172, 1.582)
	_stage.add_child(_console_stick)
	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.018; sm.bottom_radius = 0.018; sm.height = 0.20; sm.radial_segments = 10
	shaft.mesh = sm
	shaft.position.y = 0.10
	shaft.material_override = rail_mat
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_console_stick.add_child(shaft)
	var ball := MeshInstance3D.new()
	var sball := SphereMesh.new()
	sball.radius = 0.068; sball.height = 0.136; sball.radial_segments = 12; sball.rings = 6
	ball.mesh = sball
	ball.position.y = 0.22
	ball.material_override = red_mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_console_stick.add_child(ball)

	# Convex translucent internal-LED glowing amber dome DROP button (Concept Art Zone 6!)
	_console_btn = MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.104; bsm.height = 0.132; bsm.radial_segments = 14; bsm.rings = 7
	_console_btn.mesh = bsm
	_console_btn.scale = Vector3(1.0, 0.72, 1.0)
	if ResourceLoader.exists("res://scripts/shaders/amber_dome_button.gdshader"):
		_console_btn_shader = ShaderMaterial.new()
		_console_btn_shader.shader = load("res://scripts/shaders/amber_dome_button.gdshader")
		_console_btn_shader.set_shader_parameter("glow_boost", 0.85)
		_console_btn.material_override = _console_btn_shader
	else:
		_console_btn_mat = _make_emissive_mat(Color("#f5a524"), Color("#f59e0b"), 0.85)
		_console_btn.material_override = _console_btn_mat
	_console_btn.position = Vector3(0.425, -0.148, 1.584)
	_console_btn.rotation.x = deg_to_rad(27.5)
	_console_btn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_console_btn)

	# 7-segment console display seated cleanly inside blanked obsidian window of ConsolePlateMat
	_console_led_lbl = Label3D.new()
	_console_led_lbl.text = "%02d" % int(RunState.get_turn_time_limit())
	_console_led_lbl.font_size = 76
	_console_led_lbl.pixel_size = 0.00175
	_console_led_lbl.modulate = Color("#ff3528")
	_console_led_lbl.outline_size = 6
	_console_led_lbl.outline_modulate = Color("#4a0805")
	_console_led_lbl.shaded = false
	_console_led_lbl.position = Vector3(0.0, -0.153, 1.594)
	_console_led_lbl.rotation_degrees = Vector3(-62.5, 0.0, 0.0)
	_stage.add_child(_console_led_lbl)

	# Hinged PUSH prize flap pivot (reparents real embossed PushPrizeFlap from cabinet GLB — zero hazy overlay!)
	_push_flap_pivot = Node3D.new()
	_push_flap_pivot.position = Vector3(-0.74, -0.925, 1.340)
	_stage.add_child(_push_flap_pivot)
	var real_push := _stage.find_child("PushPrizeFlap", true, false) as Node3D
	if real_push != null:
		real_push.reparent(_push_flap_pivot, true)


func _build_rail_depth_ticks() -> void:
	_rail_ticks_mm = MultiMeshInstance3D.new()
	_rail_ticks_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rail_ticks_mm.name = "RailDepthTicksMultiMesh"
	_rail_ticks_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tm := BoxMesh.new()
	tm.size = Vector3(0.072, 0.072, 0.016)
	tm.material = _make_emissive_mat(Color("#facc15"), Color("#eab308"), 0.75)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tm
	# 9 ticks along left rail + 9 ticks along right rail = 18 ticks (1 draw call, 216 tris)
	mm.instance_count = 18
	var idx := 0
	for sx in [-1.0, 1.0]:
		var rx: float = float(sx) * (2.45 * 0.5 - 0.10)
		for ti in range(9):
			var tz := lerpf(-2.20 * 0.5 + 0.26, 2.20 * 0.5 - 0.26, float(ti) / 8.0)
			var major := (ti % 2 == 0)
			var scl := Vector3(1.15, 1.25, 1.35) if major else Vector3(0.95, 0.85, 0.85)
			mm.set_instance_transform(idx, Transform3D(Basis().scaled(scl), Vector3(rx, 2.68 + 0.12, tz)))
			idx += 1
	_rail_ticks_mm.multimesh = mm
	_stage.add_child(_rail_ticks_mm)


func apply_profile(profile: RenderProfile) -> void:
	if profile == null or _glass_pane == null:
		return
	if ResourceLoader.exists("res://scripts/shaders/arcade_glass_fresnel.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/shaders/arcade_glass_fresnel.gdshader")
		sm.set_shader_parameter("glare_strength", 0.16 if profile.enable_custom_glass_shader else 0.10)
		_glass_pane.material_override = sm
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.92, 0.96, 1.0, 0.08)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_glass_pane.material_override = m


func trigger_clamp_fx(hub_pos: Vector3) -> void:
	_clamp_ring_t = 0.38
	_clamp_ring.position = hub_pos + Vector3(0.0, -0.44, 0.0)
	_clamp_ring.visible = true


func trigger_capture_fx() -> void:
	_chute_flash_t = 1.6
	_push_flap_t = 1.1


func is_laser_visible() -> bool:
	return _laser_beam != null and _laser_beam.visible


func is_reticle_visible() -> bool:
	return _reticle_ring != null and _reticle_ring.visible


func set_voltage_state(is_low: bool, voltage_ratio: float) -> void:
	_voltage_is_low = is_low
	_voltage_ratio = voltage_ratio
	if _voltage_led_mat != null:
		if is_low:
			_voltage_led_mat.albedo_color = Color("#ef4444")
			_voltage_led_mat.emission = Color("#ef4444")
			_voltage_led_mat.emission_energy_multiplier = 2.6
		else:
			_voltage_led_mat.albedo_color = Color("#34d399")
			_voltage_led_mat.emission = Color("#10b981")
			_voltage_led_mat.emission_energy_multiplier = 1.7


func update_console_controls(delta: float, move: Vector2, state: int) -> void:
	if _console_stick != null:
		_console_stick.rotation.z = lerpf(_console_stick.rotation.z, -move.x * 0.38, clampf(14.0 * delta, 0.0, 1.0))
		_console_stick.rotation.x = lerpf(_console_stick.rotation.x, move.y * 0.38, clampf(14.0 * delta, 0.0, 1.0))
	if _console_btn != null:
		var pressed := (state == 1 or state == 2)
		_console_btn.position.y = lerpf(_console_btn.position.y, -0.168 if pressed else -0.148, clampf(16.0 * delta, 0.0, 1.0))
		if _console_btn_shader != null:
			_console_btn_shader.set_shader_parameter("glow_boost", 1.35 if state == 1 else (0.85 if state == 0 else 0.55))
		elif _console_btn_mat != null:
			_console_btn_mat.emission_energy_multiplier = 1.25 if state == 1 else (0.75 if state == 0 else 0.35)


func sync_gantry_and_aim(delta: float, state: int, trolley_pos: Vector3, claw_hub: RigidBody3D, carrying_prize: bool, turn_time_left: float, turn_timer_active: bool) -> void:
	_gantry_bar.position = Vector3(0.0, 2.68 + 0.08, trolley_pos.z)
	_trolley_box.position = trolley_pos + Vector3(0.0, 0.04, 0.0)
	if _power_cord_mm != null and _power_cord_mm.multimesh != null:
		var cord_a := Vector3(-2.45 * 0.5 + 0.09, 2.68 + 0.06, -0.18)
		var cord_b := Vector3(trolley_pos.x - 0.13, 2.68 + 0.02, trolley_pos.z)
		var sag := clampf(0.72 - cord_a.distance_to(cord_b) * 0.14, 0.26, 0.64)
		var mm := _power_cord_mm.multimesh
		var n_seg := mm.instance_count
		for si in range(n_seg):
			var t := (float(si) + 0.5) / float(n_seg)
			var t0 := maxf(0.0, t - 0.02)
			var t1 := minf(1.0, t + 0.02)
			var p := cord_a.lerp(cord_b, t) - Vector3(0.0, 4.0 * sag * t * (1.0 - t), 0.0)
			var p0 := cord_a.lerp(cord_b, t0) - Vector3(0.0, 4.0 * sag * t0 * (1.0 - t0), 0.0)
			var p1 := cord_a.lerp(cord_b, t1) - Vector3(0.0, 4.0 * sag * t1 * (1.0 - t1), 0.0)
			var tang := (p1 - p0).normalized()
			if tang.length_squared() < 0.001:
				tang = Vector3.RIGHT
			var ref_v := Vector3.FORWARD if absf(tang.y) > 0.9 else Vector3.UP
			var x_dir := tang.cross(ref_v).normalized()
			var z_dir := x_dir.cross(tang).normalized()
			# Tilt each torus ring slightly along tangent so 26 coils read as a continuous coiled arcade cord!
			var b_ring := Basis(x_dir, tang * 1.32, z_dir).rotated(x_dir, 0.36)
			mm.set_instance_transform(si, Transform3D(b_ring, p))

	if claw_hub != null:
		var a := trolley_pos
		var b := claw_hub.position + Vector3(0.0, 0.14, 0.0)
		var diff := b - a
		var length := maxf(0.05, diff.length())
		_cable_mesh.position = (a + b) * 0.5
		if length > 0.01:
			var up_dir := diff.normalized()
			var axis := Vector3.UP.cross(up_dir)
			if axis.length_squared() > 0.0001:
				_cable_mesh.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up_dir))
			else:
				_cable_mesh.basis = Basis()
		_cable_mesh.scale = Vector3(1.0, length, 1.0)

		# Jolt Raycast downward from claw_hub onto capsule pile / floor for ceiling LED drop shadow
		var surface_y := 0.14
		var space := _stage.get_world_3d().direct_space_state
		if space != null:
			var ray_from := claw_hub.global_position + Vector3(0.0, -0.45, 0.0)
			var ray_to := ray_from + Vector3(0.0, -3.2, 0.0)
			var q := PhysicsRayQueryParameters3D.create(ray_from, ray_to, 1 | 2)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				surface_y = _stage.to_local(hit["position"]).y + 0.015

		var aiming := (state == 0 or state == 1)
		var has_laser := RunState.get_mod_level("precision_laser") >= 1
		var beam_h := maxf(0.08, claw_hub.position.y - 0.12 - surface_y)

		_drop_shadow_disc.position = Vector3(claw_hub.position.x, surface_y, claw_hub.position.z)
		_drop_shadow_disc.visible = aiming

		_laser_beam.position = Vector3(claw_hub.position.x, surface_y + beam_h * 0.5, claw_hub.position.z)
		_laser_beam.scale = Vector3(1.0, beam_h, 1.0)
		_laser_beam.visible = aiming and has_laser

		_reticle_ring.position = Vector3(claw_hub.position.x, surface_y + 0.01, claw_hub.position.z)
		_reticle_ring.rotation.y += delta * 2.1
		_reticle_ring.visible = aiming and has_laser

	if _clamp_ring_t > 0.0:
		_clamp_ring_t = maxf(0.0, _clamp_ring_t - delta)
		var p := 1.0 - (_clamp_ring_t / 0.38)
		_clamp_ring.scale = Vector3.ONE * lerpf(0.85, 2.35, p)
		_clamp_ring.visible = (_clamp_ring_t > 0.0)

	if _console_led_lbl != null:
		if turn_timer_active and state == 0 and RunState.grabs_left > 0:
			_console_led_lbl.text = "%02d" % int(ceilf(turn_time_left))
			_console_led_lbl.modulate = Color("#ff2222") if turn_time_left <= 5.0 else Color("#ff5b32")
		else:
			_console_led_lbl.text = "%02d" % maxi(0, RunState.grabs_left)
			_console_led_lbl.modulate = Color("#ffb347")

	if _push_flap_pivot != null:
		if _push_flap_t > 0.0:
			_push_flap_t = maxf(0.0, _push_flap_t - delta)
			var swing := sin(_push_flap_t * 14.0) * _push_flap_t * 0.65
			_push_flap_pivot.rotation.x = -absf(swing)
		else:
			_push_flap_pivot.rotation.x = lerpf(_push_flap_pivot.rotation.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))

	if _voltage_led_mat != null:
		_voltage_blink_t += delta
		if _voltage_is_low:
			var blink_on := sin(_voltage_blink_t * TAU * 3.2) >= 0.0
			var col := Color("#ef4444") if blink_on else Color("#f97316")
			_voltage_led_mat.albedo_color = col
			_voltage_led_mat.emission = col
			_voltage_led_mat.emission_energy_multiplier = 3.0 if blink_on else 0.9
		else:
			_voltage_led_mat.albedo_color = Color("#34d399")
			_voltage_led_mat.emission = Color("#10b981")
			_voltage_led_mat.emission_energy_multiplier = 1.6 + 0.25 * sin(_voltage_blink_t * 2.5)

	if _chute_flash_t > 0.0:
		_chute_flash_t = maxf(0.0, _chute_flash_t - delta)
		if _interior_light != null:
			_interior_light.light_energy = 2.25 if int(_chute_flash_t * 12.0) % 2 == 0 else 1.75
			_interior_light.light_color = Color("#fff0b8")
	elif _interior_light != null:
		_interior_light.light_energy = 1.72 if carrying_prize else 1.65
		_interior_light.light_color = Color("#ffe4b8")


func _mount_stage_glb(path: String, pos: Vector3, scl: Vector3) -> void:
	if not ResourceLoader.exists(path):
		return
	var ps := load(path) as PackedScene
	if ps == null:
		return
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return
	inst.position = pos
	inst.scale = scl
	_strip_glb_shadows(inst)
	_stage.add_child(inst)


func _strip_glb_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_strip_glb_shadows(c)


func _make_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _make_emissive_mat(albedo: Color, emit: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emit
	m.emission_energy_multiplier = energy
	m.roughness = 0.2
	return m


func _add_static_box(parent: StaticBody3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = pos
	cs.rotation = rot
	parent.add_child(cs)
	if mat != null:
		_add_visual_box(parent, pos, sz, mat, rot)


func _add_visual_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _add_batched_boxes(parent: Node3D, node_name: String, specs: Array, mat: Material) -> void:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	bm.material = mat
	mm.mesh = bm
	mm.instance_count = specs.size()
	for i in range(specs.size()):
		var pos: Vector3 = specs[i][0]
		var sz: Vector3 = specs[i][1]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(sz), pos))
	mmi.multimesh = mm
	parent.add_child(mmi)


func apply_guild_skin_tint() -> void:
	if _trolley_box == null or not is_instance_valid(_trolley_box):
		return
	var unlocked := bool(SaveManager.meta.get("ach_synergy4", false))
	var gold_mat: StandardMaterial3D = null
	if unlocked:
		gold_mat = _make_mat(Color("#ffd54a"), 0.16, 0.88)
		gold_mat.emission_enabled = true
		gold_mat.emission = Color("#f59e0b")
		gold_mat.emission_energy_multiplier = 0.28
	for child in _trolley_box.get_children():
		if child == _voltage_led_mesh:
			continue
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_override = gold_mat
		else:
			for sub in child.find_children("*", "MeshInstance3D", true, false):
				(sub as MeshInstance3D).material_override = gold_mat

func _build_inlaid_marble_floor_tex() -> ImageTexture:
	# Smooth warm cream-ivory Italian marble with delicate organic diagonal veins (no tile squares!)
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var base := Color("#f4ecdd")
	var warm := Color("#ebe0cb")
	var vein := Color("#d2c2a8")
	for y in range(s):
		for x in range(s):
			var u := float(x) / float(s)
			var v := float(y) / float(s)
			var w1 := sin((u * 1.0 + v * 1.0) * TAU + sin((u * 2.0 - v * 2.0) * TAU) * 0.65)
			var w2 := sin((u * 2.0 - v * 1.0) * TAU + cos((u * 3.0 + v * 2.0) * TAU) * 0.45)
			var cloud := clampf(0.5 + 0.5 * w1, 0.0, 1.0) * 0.22
			var fine_vein := pow(maxf(0.0, 1.0 - absf(w2) * 3.8), 2.4) * 0.45
			var col := base.lerp(warm, cloud).lerp(vein, fine_vein)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _build_showcase_glass_3sides_mesh() -> ArrayMesh:
	# Single draw call 3-sided showcase glass (Front + Left + Right) with per-pane 0..1 UVs for cut-glass edge tint
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add_quad := func(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nrm: Vector3):
		st.set_normal(nrm); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
		st.set_normal(nrm); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p1)
		st.set_normal(nrm); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p2)
		st.set_normal(nrm); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
		st.set_normal(nrm); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p2)
		st.set_normal(nrm); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p3)
	var y0 := -0.02
	var y1 := 2.82
	var xw := 1.402
	var zf := 1.335
	var zb := -1.115
	# Front pane (+Z)
	add_quad.call(Vector3(-xw, y0, zf), Vector3(xw, y0, zf), Vector3(xw, y1, zf), Vector3(-xw, y1, zf), Vector3(0.0, 0.0, 1.0))
	# Left pane (-X outward + visible from oblique front-left)
	add_quad.call(Vector3(-xw, y0, zb), Vector3(-xw, y0, zf), Vector3(-xw, y1, zf), Vector3(-xw, y1, zb), Vector3(-1.0, 0.0, 0.0))
	# Right pane (+X outward + visible from oblique front-right)
	add_quad.call(Vector3(xw, y0, zf), Vector3(xw, y0, zb), Vector3(xw, y1, zb), Vector3(xw, y1, zf), Vector3(1.0, 0.0, 0.0))
	return st.commit()
