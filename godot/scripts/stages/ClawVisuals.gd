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
	var floor_mat := _make_mat(Color("#f2e6cf"), 0.30, 0.10)
	floor_mat.albedo_texture = _build_inlaid_marble_floor_tex()
	floor_mat.uv1_triplanar = true
	floor_mat.uv1_world_triplanar = true
	floor_mat.uv1_scale = Vector3(1.18, 1.18, 1.18)
	var cream_nrm: Texture2D = load("res://assets/textures/d1_cream_enamel_tile_normal.jpg")
	if cream_nrm != null:
		floor_mat.normal_enabled = true
		floor_mat.normal_texture = cream_nrm
		floor_mat.normal_scale = 0.85

	_mount_stage_glb("res://assets/stage_modular/claw_cabinet_blueprint.glb", Vector3.ZERO, Vector3.ONE)

	# Twin recessed circular showcase ceiling spotlights batched into 1 MultiMesh (-1 draw)
	var ceil_led := _make_emissive_mat(Color("#fff9eb"), Color("#ffe6a3"), 2.2)
	var spot_m := CylinderMesh.new()
	spot_m.top_radius = 0.14; spot_m.bottom_radius = 0.14; spot_m.height = 0.03; spot_m.radial_segments = 10
	var spot_mmi := MultiMeshInstance3D.new()
	spot_mmi.name = "CeilingSpotlightsMM"
	var spot_mm := MultiMesh.new()
	spot_mm.transform_format = MultiMesh.TRANSFORM_3D
	spot_mm.mesh = spot_m
	spot_mm.instance_count = 2
	spot_mm.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(-0.58, 2.78, 0.12)))
	spot_mm.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3(0.58, 2.78, 0.12)))
	spot_mmi.multimesh = spot_mm
	spot_mmi.material_override = ceil_led
	spot_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(spot_mmi)

	# Twin vertical corner warm-amber LED bars batched into 1 MultiMesh (-1 draw)
	_corner_led_mat = _make_emissive_mat(Color("#ffe9b0"), Color("#ffbe55"), 1.45)
	var led_box := BoxMesh.new()
	led_box.size = Vector3(0.036, 2.82 - 0.20, 0.036)
	var led_mmi := MultiMeshInstance3D.new()
	led_mmi.name = "CornerLEDStripsMM"
	var led_mm := MultiMesh.new()
	led_mm.transform_format = MultiMesh.TRANSFORM_3D
	led_mm.mesh = led_box
	led_mm.instance_count = 2
	led_mm.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(-(2.45 * 0.5 - 0.07), 2.82 * 0.5, -(2.20 * 0.5 - 0.07))))
	led_mm.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3((2.45 * 0.5 - 0.07), 2.82 * 0.5, -(2.20 * 0.5 - 0.07))))
	led_mmi.multimesh = led_mm
	led_mmi.material_override = _corner_led_mat
	led_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(led_mmi)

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
	acrylic_mat.albedo_color = Color(0.96, 0.93, 0.86, 0.18)
	acrylic_mat.roughness = 0.05
	acrylic_mat.metallic = 0.08
	acrylic_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Slim vertical acrylic panels + invisible 45-deg top knife-edge bevels (0 extra draw calls; prevents rim perching)
	_add_static_box(acrylic_body, Vector3(-0.44, 0.34, 0.72), Vector3(0.022, 0.48, 0.76), acrylic_mat)
	_add_static_box(acrylic_body, Vector3(-0.44, 0.595, 0.72), Vector3(0.024, 0.024, 0.76), null, Vector3(0.0, 0.0, deg_to_rad(45.0)))
	_add_static_box(acrylic_body, Vector3(-0.84, 0.34, 0.34), Vector3(0.80, 0.48, 0.022), acrylic_mat)
	_add_static_box(acrylic_body, Vector3(-0.84, 0.595, 0.34), Vector3(0.80, 0.024, 0.024), null, Vector3(deg_to_rad(45.0), 0.0, 0.0))

	# Thick invisible containment walls
	_add_static_box(wall_body, Vector3(-2.45 * 0.5 - 0.18, 2.82 * 0.5, 0.0), Vector3(0.36, 2.82 + 0.6, 2.20 + 0.4), null)
	_add_static_box(wall_body, Vector3(2.45 * 0.5 + 0.18, 2.82 * 0.5, 0.0), Vector3(0.36, 2.82 + 0.6, 2.20 + 0.4), null)
	_add_static_box(wall_body, Vector3(0.0, 2.82 * 0.5, -2.20 * 0.5 - 0.18), Vector3(2.45 + 0.4, 2.82 + 0.6, 0.36), null)
	_add_static_box(wall_body, Vector3(0.0, 2.82 * 0.5, 2.20 * 0.5 + 0.18), Vector3(2.45 + 0.4, 2.82 + 0.6, 0.36), null)

	# True recessed deep dark drop-well floor (Y=-0.26, well below Y=0.12 prize deck -> open drop shaft!)
	var well_mat := _make_mat(Color("#080606"), 0.95, 0.0)
	_add_visual_box(_stage, Vector3(-0.84, 0.005, 0.72), Vector3(0.76, 0.015, 0.72), well_mat)
	# Angled smoked-amber acrylic chute flap + brass deck trim
	var flap_mat := StandardMaterial3D.new()
	flap_mat.albedo_color = Color(0.55, 0.34, 0.16, 0.42)
	flap_mat.roughness = 0.12
	flap_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flap_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var flap_mi := MeshInstance3D.new()
	var fqm := QuadMesh.new()
	fqm.size = Vector2(0.70, 0.46)
	flap_mi.mesh = fqm
	flap_mi.material_override = flap_mat
	flap_mi.position = Vector3(-0.84, 0.04, 0.88)
	flap_mi.rotation_degrees = Vector3(-62.0, 0.0, 0.0)
	flap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(flap_mi)
	var lip_brass := _make_mat(Color("#f0c562"), 0.22, 0.74)
	lip_brass.emission_enabled = true
	lip_brass.emission = Color("#6e4c14")
	lip_brass.emission_energy_multiplier = 0.14
	_add_visual_box(_stage, Vector3(0.39, 0.125, 1.09), Vector3(1.68, 0.025, 0.032), lip_brass)

	_chute_led_mat = _make_emissive_mat(Color("#e8b648"), Color("#d4961a"), 0.72)
	_chute_led_mat.metallic = 0.55
	_chute_led_mat.roughness = 0.24
	_add_batched_boxes(_stage, "ChuteLEDBars", [
		[Vector3(-0.44, 0.60, 0.72), Vector3(0.024, 0.022, 0.78)],
		[Vector3(-0.84, 0.60, 0.34), Vector3(0.82, 0.022, 0.024)],
	], _chute_led_mat)

	_ir_beam_mat = _make_emissive_mat(Color(1.0, 0.25, 0.25, 0.65), Color("#ff3b3b"), 2.0)
	_ir_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_visual_box(_stage, Vector3(-0.84, 0.22, 0.72), Vector3(0.74, 0.016, 0.016), _ir_beam_mat)

	_glass_pane = MeshInstance3D.new()
	_glass_pane.name = "FrontGlass"
	var qm := QuadMesh.new()
	qm.size = Vector2(2.84, 2.86)
	_glass_pane.mesh = qm
	_glass_pane.position = Vector3(0.0, 1.40, 1.335)
	_glass_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_glass_pane)


func build_gantry_and_console() -> void:
	var rail_mat := _make_mat(Color("#dce4f0"), 0.22, 0.85)
	var gold_mat := _make_mat(Color("#f5b82e"), 0.22, 0.70)
	var red_mat := _make_mat(Color("#d92638"), 0.08, 0.06)
	red_mat.clearcoat_enabled = true
	red_mat.clearcoat = 0.92
	red_mat.clearcoat_roughness = 0.06

	_add_batched_boxes(_stage, "GantrySideRails", [
		[Vector3(-(2.45 * 0.5 - 0.10), 2.68 + 0.12, 0.0), Vector3(0.055, 0.055, 2.20 - 0.14)],
		[Vector3(+(2.45 * 0.5 - 0.10), 2.68 + 0.12, 0.0), Vector3(0.055, 0.055, 2.20 - 0.14)],
	], rail_mat)

	# Brass depth-ruler tick marks along both Z side rails (1 batched MultiMesh draw call for stock depth aiming!)
	_build_rail_depth_ticks()

	_gantry_bar = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(2.45 - 0.14, 0.065, 0.08)
	_gantry_bar.mesh = gm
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
		_add_visual_box(_trolley_box, Vector3.ZERO, Vector3(0.32, 0.20, 0.26), gold_mat)

	# Front-facing solenoid voltage status LED on brass trolley (emerald = normal, flashing red/amber = low voltage)
	_voltage_led_mesh = MeshInstance3D.new()
	_voltage_led_mesh.name = "VoltageStatusLED"
	var vlm := CylinderMesh.new()
	vlm.top_radius = 0.052
	vlm.bottom_radius = 0.052
	vlm.height = 0.024
	vlm.radial_segments = 14
	_voltage_led_mesh.mesh = vlm
	_voltage_led_mat = _make_emissive_mat(Color("#34d399"), Color("#10b981"), 1.8)
	_voltage_led_mesh.material_override = _voltage_led_mat
	_voltage_led_mesh.position = Vector3(0.0, -0.01, 0.145)
	_voltage_led_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_voltage_led_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trolley_box.add_child(_voltage_led_mesh)
	apply_guild_skin_tint()

	_power_cord_mm = MultiMeshInstance3D.new()
	_power_cord_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_power_cord_mm.name = "PowerCordMultiMesh"
	_power_cord_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cord_mesh := CylinderMesh.new()
	cord_mesh.top_radius = 0.014; cord_mesh.bottom_radius = 0.014; cord_mesh.height = 1.0; cord_mesh.radial_segments = 6
	cord_mesh.material = _make_mat(Color("#5a606c"), 0.55, 0.25)
	var cord_mm := MultiMesh.new()
	cord_mm.transform_format = MultiMesh.TRANSFORM_3D
	cord_mm.mesh = cord_mesh
	cord_mm.instance_count = 10
	_power_cord_mm.multimesh = cord_mm
	_stage.add_child(_power_cord_mm)

	_interior_light = OmniLight3D.new()
	_interior_light.position = Vector3(0.0, 2.82 - 0.35, 0.15)
	_interior_light.light_color = Color("#ffebca")
	_interior_light.light_energy = 1.82
	_interior_light.omni_range = 5.2
	_interior_light.shadow_enabled = false
	_stage.add_child(_interior_light)

	_cable_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.014; cm.bottom_radius = 0.014; cm.height = 1.0; cm.radial_segments = 8
	_cable_mesh.mesh = cm
	_cable_mesh.material_override = rail_mat
	_cable_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_cable_mesh)

	# Ceiling LED projected drop shadow disc (always visible in IDLE/DESCEND for natural depth cue!)
	_drop_shadow_disc = MeshInstance3D.new()
	var sm_disc := CylinderMesh.new()
	sm_disc.top_radius = 0.22; sm_disc.bottom_radius = 0.22; sm_disc.height = 0.008; sm_disc.radial_segments = 16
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
	rm.inner_radius = 0.15; rm.outer_radius = 0.195; rm.rings = 18; rm.ring_segments = 6
	_reticle_ring.mesh = rm
	_reticle_ring.material_override = laser_mat
	_reticle_ring.visible = false
	_reticle_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_reticle_ring)

	_clamp_ring = MeshInstance3D.new()
	var crm := TorusMesh.new()
	crm.inner_radius = 0.14; crm.outer_radius = 0.19; crm.rings = 16; crm.ring_segments = 6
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
	sball.radius = 0.068; sball.height = 0.136; sball.radial_segments = 14; sball.rings = 8
	ball.mesh = sball
	ball.position.y = 0.22
	ball.material_override = red_mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_console_stick.add_child(ball)

	_console_btn = MeshInstance3D.new()
	var bcm := CylinderMesh.new()
	bcm.top_radius = 0.086; bcm.bottom_radius = 0.106; bcm.height = 0.062; bcm.radial_segments = 16
	_console_btn.mesh = bcm
	_console_btn_mat = _make_emissive_mat(Color("#d48212"), Color("#b45309"), 0.18)
	_console_btn_mat.roughness = 0.14
	_console_btn_mat.metallic = 0.14
	_console_btn_mat.clearcoat_enabled = true
	_console_btn_mat.clearcoat = 0.85
	_console_btn_mat.clearcoat_roughness = 0.08
	_console_btn.material_override = _console_btn_mat
	_console_btn.position = Vector3(0.425, -0.142, 1.582)
	_console_btn.rotation.x = deg_to_rad(28.0)
	_console_btn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_console_btn)

	# 7-segment console display (live turn timer / grabs readout)
	var led_bg := MeshInstance3D.new()
	var led_bm := BoxMesh.new()
	led_bm.size = Vector3(0.40, 0.175, 0.016)
	led_bg.mesh = led_bm
	var led_mat := StandardMaterial3D.new()
	led_mat.albedo_color = Color("#08070a")
	led_mat.roughness = 0.16
	led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	led_bg.material_override = led_mat
	led_bg.position = Vector3(0.0, -0.150, 1.589)
	led_bg.rotation_degrees = Vector3(-62.5, 0.0, 0.0)
	_stage.add_child(led_bg)

	_console_led_lbl = Label3D.new()
	_console_led_lbl.text = "%02d" % int(RunState.get_turn_time_limit())
	_console_led_lbl.font_size = 64
	_console_led_lbl.pixel_size = 0.0023
	_console_led_lbl.modulate = Color("#ff3b2a")
	_console_led_lbl.outline_size = 8
	_console_led_lbl.outline_modulate = Color("#5a0b07")
	_console_led_lbl.shaded = false
	_console_led_lbl.position = Vector3(0.0, -0.140, 1.597)
	_console_led_lbl.rotation_degrees = Vector3(-62.5, 0.0, 0.0)
	_stage.add_child(_console_led_lbl)

	# Hinged PUSH prize flap pivot
	_push_flap_pivot = Node3D.new()
	_push_flap_pivot.position = Vector3(-0.74, -0.94, 1.295)
	_stage.add_child(_push_flap_pivot)
	var flap_mi := MeshInstance3D.new()
	var flap_bm := BoxMesh.new()
	flap_bm.size = Vector3(0.82, 0.70, 0.025)
	flap_mi.mesh = flap_bm
	flap_mi.position = Vector3(0.0, -0.35, 0.0)
	var flap_mat := StandardMaterial3D.new()
	flap_mat.albedo_color = Color(0.18, 0.20, 0.24, 0.35)
	flap_mat.roughness = 0.16
	flap_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flap_mi.material_override = flap_mat
	flap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_push_flap_pivot.add_child(flap_mi)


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
		_console_btn.position.y = lerpf(_console_btn.position.y, -0.168 if pressed else -0.142, clampf(16.0 * delta, 0.0, 1.0))
		_console_btn_mat.emission_energy_multiplier = 0.85 if state == 1 else (0.18 if state == 0 else 0.10)


func sync_gantry_and_aim(delta: float, state: int, trolley_pos: Vector3, claw_hub: RigidBody3D, carrying_prize: bool, turn_time_left: float, turn_timer_active: bool) -> void:
	_gantry_bar.position = Vector3(0.0, 2.68 + 0.08, trolley_pos.z)
	_trolley_box.position = trolley_pos + Vector3(0.0, 0.04, 0.0)
	if _power_cord_mm != null and _power_cord_mm.multimesh != null:
		var cord_a := Vector3(-2.45 * 0.5 + 0.08, 2.68 + 0.04, -0.32)
		var cord_b := Vector3(trolley_pos.x - 0.14, 2.68 + 0.02, trolley_pos.z)
		var sag := clampf(0.76 - cord_a.distance_to(cord_b) * 0.14, 0.28, 0.70)
		var mm := _power_cord_mm.multimesh
		var n_seg := mm.instance_count
		for si in range(n_seg):
			var t0 := float(si) / float(n_seg)
			var t1 := float(si + 1) / float(n_seg)
			var p0 := cord_a.lerp(cord_b, t0) - Vector3(0.0, 4.0 * sag * t0 * (1.0 - t0), 0.0)
			var p1 := cord_a.lerp(cord_b, t1) - Vector3(0.0, 4.0 * sag * t1 * (1.0 - t1), 0.0)
			var seg_v := p1 - p0
			var seg_l := maxf(seg_v.length(), 0.01)
			var up_dir := seg_v / seg_l
			var ref_v := Vector3.FORWARD if absf(up_dir.y) > 0.9 else Vector3.UP
			var x_dir := up_dir.cross(ref_v).normalized()
			var z_dir := x_dir.cross(up_dir).normalized()
			var b_seg := Basis(x_dir, up_dir * seg_l, z_dir)
			mm.set_instance_transform(si, Transform3D(b_seg, (p0 + p1) * 0.5))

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
		var strobe := Color("#fde047") if int(_chute_flash_t * 14.0) % 2 == 0 else Color("#f5c249")
		_chute_led_mat.albedo_color = strobe
		_chute_led_mat.emission = strobe
		_chute_led_mat.emission_energy_multiplier = 1.95
		_corner_led_mat.albedo_color = strobe
		_corner_led_mat.emission = strobe
		_ir_beam_mat.emission = Color("#fde047")
	elif carrying_prize:
		var pulse := Color("#38bdf8")
		_corner_led_mat.albedo_color = pulse
		_corner_led_mat.emission = pulse
	else:
		_chute_led_mat.albedo_color = Color("#e8b648")
		_chute_led_mat.emission = Color("#d4961a")
		_chute_led_mat.emission_energy_multiplier = 0.72
		_corner_led_mat.albedo_color = Color("#ffe9b0")
		_corner_led_mat.emission = Color("#ffbe55")
		_ir_beam_mat.emission = Color("#ff3b3b")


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
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var base := Color("#e9dcc2")
	var vein := Color("#d3bfa0")
	var gold := Color("#d7a645")
	var gold_hi := Color("#f2d07a")
	for y in range(s):
		for x in range(s):
			var u := float(x) / float(s)
			var v := float(y) / float(s)
			var wave := sin((u * 2.0 + v * 1.4) * TAU) * 0.5 + sin((u * 5.0 - v * 3.0) * TAU) * 0.25
			var t := clampf(absf(wave) * 0.22, 0.0, 0.28)
			var col := base.lerp(vein, t)
			var d_edge := mini(mini(x, s - 1 - x), mini(y, s - 1 - y))
			if d_edge <= 1 or d_edge == 6:
				col = gold
			elif d_edge == 2 or d_edge == 7:
				col = gold_hi
			else:
				var dx := absf(float(x) - float(s) * 0.5)
				var dy := absf(float(y) - float(s) * 0.5)
				var diamond := absf(dx + dy - float(s) * 0.34)
				if diamond < 1.2:
					col = gold.lerp(base, 0.35)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
