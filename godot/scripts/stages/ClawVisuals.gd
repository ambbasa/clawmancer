class_name ClawVisuals
extends RefCounted

## Manages ClawStage cabinet, dual-rail chrome gantry, continuous coiled power cord tube,
## volumetric downlight cones, 7-segment arcade LED, amber dome button, and glass shaders.

var _stage: StageBase
var _gantry_bar: MeshInstance3D
var _trolley_box: Node3D
var _power_cord_mesh: MeshInstance3D
var _power_cord_mat: ShaderMaterial
var _power_cord_last_b: Vector3 = Vector3(999.0, 999.0, 999.0)
var _aim_ray_query: PhysicsRayQueryParameters3D = null
var _last_ray_pos: Vector3 = Vector3(999.0, 999.0, 999.0)
var _last_ray_surface_y: float = 0.14
var _ray_tick: int = 0
var _rail_ticks_mm: MultiMeshInstance3D
var _interior_light: OmniLight3D
var _console_led_mesh: MeshInstance3D
var _console_led_mat: ShaderMaterial
var _console_led_val: int = -1
var _console_led_urgent: int = -1
var _push_flap_pivot: Node3D
var _push_flap_t: float = 0.0
var _cable_mesh: MeshInstance3D
var _laser_beam: MeshInstance3D
var _reticle_ring: MeshInstance3D
var _com_lock_ring: MeshInstance3D
var _com_lock_mat: StandardMaterial3D
var _com_lock_pulse_t: float = 0.0
var _drop_shadow_disc: MeshInstance3D
var _drop_shadow_mat: ShaderMaterial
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
	# Smooth warm cream-ivory Italian marble plinth with clear organic light-brown veins
	var floor_mat := _make_mat(Color("#efe6d6"), 0.22, 0.04)
	floor_mat.albedo_texture = _build_inlaid_marble_floor_tex()
	floor_mat.uv1_triplanar = true
	floor_mat.uv1_world_triplanar = true
	floor_mat.uv1_scale = Vector3(0.46, 0.74, 0.46)
	var allow_cc := ProfileManager != null and ProfileManager.profile != null and ProfileManager.profile.enable_clearcoat
	floor_mat.clearcoat_enabled = allow_cc
	floor_mat.clearcoat = 0.42 if allow_cc else 0.0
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

	# Crisp smoked bronze-green edge transparent acrylic chute partition (Concept Art Zone 5!)
	var acrylic_mat: Material
	if ResourceLoader.exists("res://scripts/shaders/arcade_glass_fresnel.gdshader"):
		var asm := ShaderMaterial.new()
		asm.shader = load("res://scripts/shaders/arcade_glass_fresnel.gdshader")
		asm.set_shader_parameter("tint_color", Color(0.18, 0.22, 0.18, 0.06))
		asm.set_shader_parameter("edge_glass_color", Color(0.16, 0.22, 0.15, 0.68))
		asm.set_shader_parameter("rim_color", Color(0.95, 0.88, 0.74, 0.26))
		asm.set_shader_parameter("glare_strength", 0.04)
		acrylic_mat = asm
	else:
		var fallback_am := StandardMaterial3D.new()
		fallback_am.albedo_color = Color(0.88, 0.90, 0.86, 0.16)
		fallback_am.roughness = 0.05
		fallback_am.metallic = 0.06
		fallback_am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		acrylic_mat = fallback_am
	_add_static_box(acrylic_body, Vector3(-0.44, 0.34, 0.72), Vector3(0.018, 0.48, 0.76), acrylic_mat)
	_add_static_box(acrylic_body, Vector3(-0.44, 0.595, 0.72), Vector3(0.024, 0.024, 0.76), null, Vector3(0.0, 0.0, deg_to_rad(45.0)))
	_add_static_box(acrylic_body, Vector3(-0.84, 0.34, 0.34), Vector3(0.80, 0.48, 0.018), acrylic_mat)
	_add_static_box(acrylic_body, Vector3(-0.84, 0.595, 0.34), Vector3(0.80, 0.024, 0.024), null, Vector3(deg_to_rad(45.0), 0.0, 0.0))

	# Thick invisible containment walls
	_add_static_box(wall_body, Vector3(-2.45 * 0.5 - 0.18, 2.82 * 0.5, 0.0), Vector3(0.36, 2.82 + 0.6, 2.20 + 0.4), null)
	_add_static_box(wall_body, Vector3(2.45 * 0.5 + 0.18, 2.82 * 0.5, 0.0), Vector3(0.36, 2.82 + 0.6, 2.20 + 0.4), null)
	_add_static_box(wall_body, Vector3(0.0, 2.82 * 0.5, -2.20 * 0.5 - 0.18), Vector3(2.45 + 0.4, 2.82 + 0.6, 0.36), null)
	_add_static_box(wall_body, Vector3(0.0, 2.82 * 0.5, 2.20 * 0.5 + 0.18), Vector3(2.45 + 0.4, 2.82 + 0.6, 0.36), null)

	# Unified 1-draw 2-tier dark walnut chute surround & drop well (saves 2 draws vs separate boxes!)
	var chute_mi := MeshInstance3D.new()
	chute_mi.name = "WalnutChuteSurround"
	chute_mi.mesh = _build_walnut_chute_surround_mesh()
	var chute_vmat := StandardMaterial3D.new()
	chute_vmat.vertex_color_use_as_albedo = true
	chute_vmat.roughness = 0.52
	chute_vmat.metallic = 0.14
	chute_mi.material_override = chute_vmat
	chute_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(chute_mi)

	# Unified 1-draw volumetric warm twin downlight haze cones under ceiling recessed lamps
	var cones_mi := MeshInstance3D.new()
	cones_mi.name = "DownlightCones"
	cones_mi.mesh = _build_downlight_cones_mesh()
	if ResourceLoader.exists("res://scripts/shaders/downlight_cone.gdshader"):
		var dsm := ShaderMaterial.new()
		dsm.shader = load("res://scripts/shaders/downlight_cone.gdshader")
		cones_mi.material_override = dsm
	cones_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(cones_mi)

	# 1-draw subtle drifting golden dust motes illuminated inside the twin volumetric downlight cones
	var dust_mmi := MultiMeshInstance3D.new()
	dust_mmi.name = "DownlightDustMM"
	dust_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust_mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var dust_q := QuadMesh.new()
	dust_q.size = Vector2(0.042, 0.042)
	var dust_sh := Shader.new()
	dust_sh.code = """shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled;
varying float v_twinkle;
void vertex() {
	float seed = float(INSTANCE_ID) * 1.731;
	vec3 drift = vec3(sin(TIME * 0.45 + seed) * 0.09, mod(TIME * 0.055 + fract(seed * 0.37), 1.0) * 1.15 - 0.58, cos(TIME * 0.38 + seed * 1.3) * 0.07);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3] + vec4(drift, 0.0));
	v_twinkle = 0.45 + 0.55 * sin(TIME * 1.9 + seed * 3.1);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	float a = exp(-r2 * 4.0) * (1.0 - smoothstep(0.68, 1.0, r2)) * 0.72 * v_twinkle;
	ALBEDO = vec3(1.0, 0.88, 0.56) * a;
	ALPHA = a;
}
"""
	var dust_mat := ShaderMaterial.new()
	dust_mat.shader = dust_sh
	dust_q.material = dust_mat
	var dust_mm := MultiMesh.new()
	dust_mm.transform_format = MultiMesh.TRANSFORM_3D
	dust_mm.mesh = dust_q
	dust_mm.instance_count = 24
	for di in range(24):
		var side_x := -0.50 if (di % 2 == 0) else 0.50
		var ang := float(di) * 2.39996
		var rad := 0.08 + fmod(float(di) * 0.137, 0.42)
		var py := 1.48 + fmod(float(di) * 0.293, 1.05)
		dust_mm.set_instance_transform(di, Transform3D(Basis(), Vector3(side_x + cos(ang) * rad, py, -0.10 + sin(ang) * rad * 0.85)))
	dust_mmi.multimesh = dust_mm
	_stage.add_child(dust_mmi)

	# Unified 3-sided showcase glass (Front + Left + Right merged into 1 draw call!)
	_glass_pane = MeshInstance3D.new()
	_glass_pane.name = "ShowcaseGlass3Sides"
	_glass_pane.mesh = _build_showcase_glass_3sides_mesh()
	_glass_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_glass_pane)


func build_gantry_and_console() -> void:
	var rail_mat := _make_mat(Color("#cad2de"), 0.17, 0.92)
	var allow_cc_g := ProfileManager != null and ProfileManager.profile != null and ProfileManager.profile.enable_clearcoat
	var chrome_shaft_mat := _make_mat(Color("#e6edf6"), 0.16, 0.76); chrome_shaft_mat.clearcoat_enabled = allow_cc_g; chrome_shaft_mat.clearcoat = 0.75 if allow_cc_g else 0.0
	var gold_mat := _make_mat(Color("#aa823c"), 0.28, 0.84)
	var red_mat := _make_mat(Color("#c41e26"), 0.06, 0.06)
	red_mat.clearcoat_enabled = allow_cc_g
	red_mat.clearcoat = 0.96 if allow_cc_g else 0.0
	red_mat.clearcoat_roughness = 0.04

	# Slim brushed-chrome side rails (1 draw)
	_add_batched_boxes(_stage, "GantrySideRails", [
		[Vector3(-(2.45 * 0.5 - 0.08), 2.68 + 0.10, 0.0), Vector3(0.030, 0.030, 2.20 - 0.12)],
		[Vector3(+(2.45 * 0.5 - 0.08), 2.68 + 0.10, 0.0), Vector3(0.030, 0.030, 2.20 - 0.12)],
	], rail_mat)

	# Antique-brass gantry rail end brackets (4x) + thin marble plinth base shadow trim (1 draw!)
	_add_batched_boxes(_stage, "AntiqueBrassTrimMM", [
		[Vector3(-(2.45 * 0.5 - 0.07), 2.68 + 0.10, -1.03), Vector3(0.082, 0.076, 0.072)],
		[Vector3(+(2.45 * 0.5 - 0.07), 2.68 + 0.10, -1.03), Vector3(0.082, 0.076, 0.072)],
		[Vector3(-(2.45 * 0.5 - 0.07), 2.68 + 0.10, +1.03), Vector3(0.082, 0.076, 0.072)],
		[Vector3(+(2.45 * 0.5 - 0.07), 2.68 + 0.10, +1.03), Vector3(0.082, 0.076, 0.072)],
		[Vector3(0.39, 0.008, 1.096), Vector3(1.68, 0.014, 0.022)],
	], gold_mat)

	# Dual parallel bright-chrome horizontal gantry bridge rails (1 draw, Concept Art Zone 3!)
	_gantry_bar = MeshInstance3D.new()
	_gantry_bar.name = "DualChromeGantryBar"
	_gantry_bar.mesh = _build_dual_gantry_rail_mesh(2.45 - 0.14)
	_gantry_bar.material_override = rail_mat
	_gantry_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gantry_bar.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_stage.add_child(_gantry_bar)

	_trolley_box = Node3D.new()
	_trolley_box.name = "BrassTrolley"
	_trolley_box.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_stage.add_child(_trolley_box)
	var trolley_scn: PackedScene = load("res://assets/stage_modular/claw_trolley_brass.glb")
	if trolley_scn != null:
		var ti := trolley_scn.instantiate()
		for ch in ti.find_children("*", "GeometryInstance3D", true, false):
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_trolley_box.add_child(ti)
	else:
		_add_visual_box(_trolley_box, Vector3.ZERO, Vector3(0.28, 0.18, 0.22), gold_mat)

	# Subtle corner solenoid voltage indicator jewel (keeps trolley faceplate clean antique brass!)
	_voltage_led_mesh = MeshInstance3D.new()
	_voltage_led_mesh.name = "VoltageStatusLED"
	var vlm := CylinderMesh.new()
	vlm.top_radius = 0.011
	vlm.bottom_radius = 0.011
	vlm.height = 0.010
	vlm.radial_segments = 8
	_voltage_led_mesh.mesh = vlm
	_voltage_led_mat = _make_emissive_mat(Color("#7bcfa6"), Color("#3fa87a"), 0.55)
	_voltage_led_mesh.material_override = _voltage_led_mat
	_voltage_led_mesh.position = Vector3(0.092, -0.052, 0.118)
	_voltage_led_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_voltage_led_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trolley_box.add_child(_voltage_led_mesh)
	apply_guild_skin_tint()

	# Continuous ribbed helical coiled rubber power cord tube (GPU catenary vertex shader, 0 VBO rebuilds!)
	_power_cord_mesh = MeshInstance3D.new()
	_power_cord_mesh.name = "PowerCordTube"
	_power_cord_mesh.mesh = _build_unit_power_cord_tube()
	_power_cord_mesh.extra_cull_margin = 2.0
	_power_cord_mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_power_cord_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ResourceLoader.exists("res://scripts/shaders/helical_cord_tube.gdshader"):
		_power_cord_mat = ShaderMaterial.new()
		_power_cord_mat.shader = load("res://scripts/shaders/helical_cord_tube.gdshader")
		_power_cord_mat.set_shader_parameter("u_dynamic", 1.0)
		_power_cord_mat.set_shader_parameter("u_radius", 0.025)
		_power_cord_mesh.material_override = _power_cord_mat
	else:
		_power_cord_mesh.material_override = _make_mat(Color("#1b1d24"), 0.52, 0.20)
	_stage.add_child(_power_cord_mesh)

	_interior_light = OmniLight3D.new()
	_interior_light.position = Vector3(0.0, 2.55, 0.12)
	_interior_light.light_color = Color("#fff0d4")
	_interior_light.light_energy = 2.35
	_interior_light.omni_range = 5.6
	_interior_light.shadow_enabled = false
	_stage.add_child(_interior_light)

	_cable_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.010; cm.bottom_radius = 0.010; cm.height = 1.0; cm.radial_segments = 8
	_cable_mesh.mesh = cm
	_cable_mesh.material_override = _make_mat(Color("#545b68"), 0.28, 0.88)
	_cable_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cable_mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_stage.add_child(_cable_mesh)

	# Ceiling LED diffused floor shadow disc (anchored to floor & scales softly by height; laser stays exclusive to mod!)
	_drop_shadow_disc = MeshInstance3D.new()
	var sm_disc := QuadMesh.new()
	sm_disc.size = Vector2(0.56, 0.56)
	sm_disc.orientation = PlaneMesh.FACE_Y
	_drop_shadow_disc.mesh = sm_disc
	var shad_sh := Shader.new()
	shad_sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_back;
uniform float u_alpha = 0.24;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	float a = exp(-r2 * 2.6) * (1.0 - smoothstep(0.55, 1.0, r2)) * u_alpha;
	ALBEDO = vec3(0.05, 0.03, 0.015);
	ALPHA = a;
}
"""
	_drop_shadow_mat = ShaderMaterial.new()
	_drop_shadow_mat.shader = shad_sh
	_drop_shadow_mat.set_shader_parameter("u_alpha", 0.24)
	_drop_shadow_disc.material_override = _drop_shadow_mat
	_drop_shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drop_shadow_disc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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
	_laser_beam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_stage.add_child(_laser_beam)

	_reticle_ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.15; rm.outer_radius = 0.195; rm.rings = 14; rm.ring_segments = 5
	_reticle_ring.mesh = rm
	_reticle_ring.material_override = laser_mat
	_reticle_ring.visible = false
	_reticle_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reticle_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_stage.add_child(_reticle_ring)

	# v5.2 CoM Precision Shadow Lock ring (always visible while aiming: amber -> crisp emerald lock-on)
	_com_lock_mat = StandardMaterial3D.new()
	_com_lock_mat.albedo_color = Color(0.96, 0.65, 0.14, 0.36)
	_com_lock_mat.emission_enabled = true
	_com_lock_mat.emission = Color("#f59e0b")
	_com_lock_mat.emission_energy_multiplier = 1.1
	_com_lock_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_com_lock_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_com_lock_ring = MeshInstance3D.new()
	var clm := TorusMesh.new()
	clm.inner_radius = 0.115; clm.outer_radius = 0.145; clm.rings = 16; clm.ring_segments = 6
	_com_lock_ring.mesh = clm
	_com_lock_ring.material_override = _com_lock_mat
	_com_lock_ring.visible = false
	_com_lock_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_com_lock_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_stage.add_child(_com_lock_ring)

	_clamp_ring = MeshInstance3D.new()
	var crm := TorusMesh.new()
	crm.inner_radius = 0.14; crm.outer_radius = 0.19; crm.rings = 12; crm.ring_segments = 5
	_clamp_ring.mesh = crm
	_clamp_ring.material_override = _make_emissive_mat(Color("#fde047"), Color("#facc15"), 2.4)
	_clamp_ring.visible = false
	_clamp_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clamp_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_stage.add_child(_clamp_ring)

	# Interactive front arcade joystick (mirror-chrome shaft + glossy crimson ball top)
	_console_stick = Node3D.new()
	_console_stick.position = Vector3(-0.425, -0.172, 1.582)
	_stage.add_child(_console_stick)
	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.0145; sm.bottom_radius = 0.0145; sm.height = 0.22; sm.radial_segments = 10
	shaft.mesh = sm
	shaft.position.y = 0.11
	shaft.material_override = chrome_shaft_mat
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_console_stick.add_child(shaft)
	var ball := MeshInstance3D.new()
	var sball := SphereMesh.new()
	sball.radius = 0.056; sball.height = 0.112; sball.radial_segments = 12; sball.rings = 6
	ball.mesh = sball
	ball.position.y = 0.218
	ball.material_override = red_mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_console_stick.add_child(ball)

	# Convex translucent internal-LED glowing honey-amber dome DROP button (Concept Art Zone 6!)
	_console_btn = MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.104; bsm.height = 0.132; bsm.radial_segments = 14; bsm.rings = 7
	_console_btn.mesh = bsm
	_console_btn.scale = Vector3(1.0, 0.72, 1.0)
	if ResourceLoader.exists("res://scripts/shaders/amber_dome_button.gdshader"):
		_console_btn_shader = ShaderMaterial.new()
		_console_btn_shader.shader = load("res://scripts/shaders/amber_dome_button.gdshader")
		_console_btn_shader.set_shader_parameter("glow_boost", 0.78)
		_console_btn.material_override = _console_btn_shader
	else:
		_console_btn_mat = _make_emissive_mat(Color("#f5a524"), Color("#f59e0b"), 0.75)
		_console_btn.material_override = _console_btn_mat
	_console_btn.position = Vector3(0.425, -0.148, 1.584)
	_console_btn.rotation.x = deg_to_rad(27.5)
	_console_btn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_console_btn)

	# True razor-sharp procedural 7-segment red arcade LED inside 3D brass LED window frame!
	_console_led_mesh = MeshInstance3D.new()
	_console_led_mesh.name = "ConsoleSevenSegLED"
	var led_qm := QuadMesh.new()
	led_qm.size = Vector2(0.314, 0.202)
	_console_led_mesh.mesh = led_qm
	if ResourceLoader.exists("res://scripts/shaders/seven_seg_led.gdshader"):
		_console_led_mat = ShaderMaterial.new()
		_console_led_mat.shader = load("res://scripts/shaders/seven_seg_led.gdshader")
		_console_led_mat.set_shader_parameter("display_value", int(RunState.get_turn_time_limit()))
		_console_led_mesh.material_override = _console_led_mat
	_console_led_mesh.position = Vector3(0.0, -0.151, 1.592)
	_console_led_mesh.rotation_degrees = Vector3(-62.53, 0.0, 0.0)
	_console_led_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_console_led_mesh)

	# Hinged PUSH prize flap pivot (reparents real embossed PushPrizeFlap from cabinet GLB — zero hazy overlay!)
	_push_flap_pivot = Node3D.new()
	_push_flap_pivot.position = Vector3(-0.74, -0.925, 1.340)
	_stage.add_child(_push_flap_pivot)
	var real_push := _stage.find_child("PushPrizeFlap", true, false) as Node3D
	if real_push != null:
		real_push.reparent(_push_flap_pivot, true)


func apply_profile(profile: RenderProfile) -> void:
	if profile == null or _glass_pane == null:
		return
	if ResourceLoader.exists("res://scripts/shaders/arcade_glass_fresnel.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/shaders/arcade_glass_fresnel.gdshader")
		sm.set_shader_parameter("tint_color", Color(0.94, 0.98, 1.0, 0.012))
		sm.set_shader_parameter("rim_color", Color(1.0, 0.97, 0.90, 0.26))
		sm.set_shader_parameter("glare_strength", 0.07 if profile.enable_custom_glass_shader else 0.05)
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
			_voltage_led_mat.emission_energy_multiplier = 2.2
		else:
			_voltage_led_mat.albedo_color = Color("#7bcfa6")
			_voltage_led_mat.emission = Color("#3fa87a")
			_voltage_led_mat.emission_energy_multiplier = 0.55


func update_console_controls(delta: float, move: Vector2, state: int) -> void:
	if _console_stick != null:
		_console_stick.rotation.z = lerpf(_console_stick.rotation.z, -move.x * 0.38, clampf(14.0 * delta, 0.0, 1.0))
		_console_stick.rotation.x = lerpf(_console_stick.rotation.x, move.y * 0.38, clampf(14.0 * delta, 0.0, 1.0))
	if _console_btn != null:
		var pressed := (state == 1 or state == 2)
		_console_btn.position.y = lerpf(_console_btn.position.y, -0.168 if pressed else -0.148, clampf(16.0 * delta, 0.0, 1.0))
		if _console_btn_shader != null:
			_console_btn_shader.set_shader_parameter("glow_boost", 1.22 if state == 1 else (0.78 if state == 0 else 0.50))
		elif _console_btn_mat != null:
			_console_btn_mat.emission_energy_multiplier = 1.15 if state == 1 else (0.70 if state == 0 else 0.32)


func sync_gantry_and_aim(delta: float, state: int, trolley_pos: Vector3, claw_hub: RigidBody3D, carrying_prize: bool, turn_time_left: float, turn_timer_active: bool, com_locked: bool = false, timing_progress: float = -1.0, timing_perfect: bool = false) -> void:
	_gantry_bar.position = Vector3(0.0, 2.68 + 0.08, trolley_pos.z)
	_trolley_box.position = trolley_pos + Vector3(0.0, 0.04, 0.0)
	if _power_cord_mesh != null:
		var cord_a := Vector3(-2.45 * 0.5 + 0.08, 2.68 + 0.07, -0.14)
		var cord_b := Vector3(trolley_pos.x - 0.13, 2.68 + 0.02, trolley_pos.z)
		if cord_b.distance_squared_to(_power_cord_last_b) > 0.000004:
			_power_cord_last_b = cord_b
			if _power_cord_mat != null:
				var sag := clampf(0.72 - cord_a.distance_to(cord_b) * 0.14, 0.26, 0.64)
				_power_cord_mat.set_shader_parameter("u_cord_a", cord_a)
				_power_cord_mat.set_shader_parameter("u_cord_b", cord_b)
				_power_cord_mat.set_shader_parameter("u_sag", sag)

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

		# Throttled Jolt Raycast downward from claw_hub (reuses query object, 0 allocs)
		_ray_tick += 1
		if claw_hub.position.distance_squared_to(_last_ray_pos) > 0.000064 or _ray_tick >= 4:
			_ray_tick = 0
			_last_ray_pos = claw_hub.position
			var space := _stage.get_world_3d().direct_space_state
			if space != null:
				if _aim_ray_query == null:
					_aim_ray_query = PhysicsRayQueryParameters3D.new()
					_aim_ray_query.collision_mask = 1 | 2
				var ray_from := claw_hub.global_position + Vector3(0.0, -0.45, 0.0)
				_aim_ray_query.from = ray_from
				_aim_ray_query.to = ray_from + Vector3(0.0, -3.2, 0.0)
				var hit := space.intersect_ray(_aim_ray_query)
				_last_ray_surface_y = (_stage.to_local(hit["position"]).y + 0.015) if not hit.is_empty() else 0.14
		var surface_y := _last_ray_surface_y

		var aiming := (state == 0 or state == 1)
		var has_laser := RunState.get_mod_level("precision_laser") >= 1
		var beam_h := maxf(0.08, claw_hub.position.y - 0.12 - surface_y)

		var h_above := clampf((claw_hub.position.y - 0.55) / 2.0, 0.0, 1.0)
		var sh_s := lerpf(0.88, 1.48, h_above)
		_drop_shadow_disc.position = Vector3(claw_hub.position.x, 0.136, claw_hub.position.z)
		_drop_shadow_disc.scale = Vector3(sh_s, 1.0, sh_s)
		if _drop_shadow_mat != null:
			_drop_shadow_mat.set_shader_parameter("u_alpha", lerpf(0.32, 0.16, h_above))
		_drop_shadow_disc.visible = aiming

		_laser_beam.position = Vector3(claw_hub.position.x, surface_y + beam_h * 0.5, claw_hub.position.z)
		_laser_beam.scale = Vector3(1.0, beam_h, 1.0)
		_laser_beam.visible = aiming and has_laser

		_reticle_ring.position = Vector3(claw_hub.position.x, surface_y + 0.01, claw_hub.position.z)
		_reticle_ring.rotation.y += delta * 2.1
		_reticle_ring.visible = aiming and has_laser

		if _com_lock_ring != null and _com_lock_mat != null:
			_com_lock_ring.position = Vector3(claw_hub.position.x, surface_y + 0.014, claw_hub.position.z)
			_com_lock_ring.visible = aiming
			if state == 1 and timing_progress >= 0.0:
				if timing_perfect:
					_com_lock_pulse_t += delta * 18.0
					var ps_t := 1.06 + 0.08 * sin(_com_lock_pulse_t)
					_com_lock_ring.scale = Vector3(ps_t, 1.0, ps_t)
					_com_lock_mat.albedo_color = Color(1.0, 0.90, 0.25, 0.96)
					_com_lock_mat.emission = Color("#fde047")
					_com_lock_mat.emission_energy_multiplier = 3.4
				else:
					var ring_s := lerpf(1.80, 1.02, clampf(timing_progress, 0.0, 1.0))
					_com_lock_ring.scale = Vector3(ring_s, 1.0, ring_s)
					_com_lock_mat.albedo_color = Color(0.49, 0.83, 0.99, 0.72)
					_com_lock_mat.emission = Color("#38bdf8")
					_com_lock_mat.emission_energy_multiplier = 1.8
			elif com_locked:
				_com_lock_pulse_t += delta * 8.5
				var ps := 1.0 + 0.08 * sin(_com_lock_pulse_t)
				_com_lock_ring.scale = Vector3(ps, 1.0, ps)
				_com_lock_mat.albedo_color = Color(0.20, 0.88, 0.58, 0.88)
				_com_lock_mat.emission = Color("#34d399")
				_com_lock_mat.emission_energy_multiplier = 2.4
			else:
				_com_lock_ring.scale = Vector3.ONE
				_com_lock_mat.albedo_color = Color(0.96, 0.65, 0.14, 0.34)
				_com_lock_mat.emission = Color("#f59e0b")
				_com_lock_mat.emission_energy_multiplier = 1.05

	if _clamp_ring_t > 0.0:
		_clamp_ring_t = maxf(0.0, _clamp_ring_t - delta)
		var p := 1.0 - (_clamp_ring_t / 0.38)
		_clamp_ring.scale = Vector3.ONE * lerpf(0.85, 2.35, p)
		_clamp_ring.visible = (_clamp_ring_t > 0.0)

	if _console_led_mat != null:
		var show_timer := turn_timer_active and state == 0 and RunState.grabs_left > 0
		var next_val := int(ceilf(turn_time_left)) if show_timer else maxi(0, RunState.grabs_left)
		var urgent_mode := 2 if (show_timer and turn_time_left <= 5.0) else (1 if show_timer else 0)
		if next_val != _console_led_val:
			_console_led_val = next_val
			_console_led_mat.set_shader_parameter("display_value", clampi(next_val, 0, 99))
		if urgent_mode != _console_led_urgent:
			_console_led_urgent = urgent_mode
			if urgent_mode == 2:
				_console_led_mat.set_shader_parameter("on_color", Color("#ff1410"))
				_console_led_mat.set_shader_parameter("led_energy", 1.45)
			elif urgent_mode == 1:
				_console_led_mat.set_shader_parameter("on_color", Color("#ff2418"))
				_console_led_mat.set_shader_parameter("led_energy", 1.48)
			else:
				_console_led_mat.set_shader_parameter("on_color", Color("#ff4c1e"))
				_console_led_mat.set_shader_parameter("led_energy", 1.38)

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
			_voltage_led_mat.emission_energy_multiplier = 2.4 if blink_on else 0.7
		else:
			_voltage_led_mat.albedo_color = Color("#7bcfa6")
			_voltage_led_mat.emission = Color("#3fa87a")
			_voltage_led_mat.emission_energy_multiplier = 0.55 + 0.12 * sin(_voltage_blink_t * 2.5)

	if _chute_flash_t > 0.0:
		_chute_flash_t = maxf(0.0, _chute_flash_t - delta)
		if _interior_light != null:
			_interior_light.light_energy = 3.00 if int(_chute_flash_t * 12.0) % 2 == 0 else 2.40
			_interior_light.light_color = Color("#fff3cc")
	elif _interior_light != null:
		_interior_light.light_energy = 2.55 if carrying_prize else 2.35
		_interior_light.light_color = Color("#fff0d4")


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
	# Smooth cream-ivory Italian marble with clear organic light-brown veins (top + vertical front edge!)
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var base := Color("#efe5d4")
	var warm := Color("#dfd0b6")
	var vein := Color("#ae916b")
	var vein_soft := Color("#c9b392")
	for y in range(s):
		for x in range(s):
			var u := float(x) / float(s)
			var v := float(y) / float(s)
			var w1 := sin((u * 1.0 + v * 1.0) * TAU + sin((u * 2.0 - v * 2.0) * TAU) * 0.70)
			var w2 := sin((u * 2.0 - v * 1.0) * TAU + cos((u * 3.0 + v * 2.0) * TAU) * 0.55)
			var w3 := sin((u * 1.0 - v * 3.0) * TAU + sin((u * 2.0 + v * 2.0) * TAU) * 0.45)
			var cloud := clampf(0.5 + 0.5 * w1, 0.0, 1.0) * 0.30
			var main_vein := pow(maxf(0.0, 1.0 - absf(w2) * 3.6), 2.2) * 0.65
			var sub_vein := pow(maxf(0.0, 1.0 - absf(w3) * 4.4), 2.5) * 0.36
			var col := base.lerp(warm, cloud).lerp(vein_soft, sub_vein).lerp(vein, main_vein)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _build_dual_gantry_rail_mesh(length: float) -> ArrayMesh:
	# Dual parallel horizontal satin-chrome cylinders (z = -0.058 and +0.058) merged in 1 draw
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 8
	var r := 0.017
	var hx := length * 0.5
	for z_off in [-0.058, 0.058]:
		for i in range(segs):
			var a0 := (float(i) / float(segs)) * TAU
			var a1 := (float(i + 1) / float(segs)) * TAU
			var n0 := Vector3(0.0, cos(a0), sin(a0))
			var n1 := Vector3(0.0, cos(a1), sin(a1))
			var p00 := Vector3(-hx, r * cos(a0), z_off + r * sin(a0))
			var p01 := Vector3( hx, r * cos(a0), z_off + r * sin(a0))
			var p10 := Vector3(-hx, r * cos(a1), z_off + r * sin(a1))
			var p11 := Vector3( hx, r * cos(a1), z_off + r * sin(a1))
			st.set_normal(n0); st.add_vertex(p00)
			st.set_normal(n0); st.add_vertex(p01)
			st.set_normal(n1); st.add_vertex(p11)
			st.set_normal(n0); st.add_vertex(p00)
			st.set_normal(n1); st.add_vertex(p11)
			st.set_normal(n1); st.add_vertex(p10)
	return st.commit()


func _build_unit_power_cord_tube() -> ArrayMesh:
	# Static unit tube deformed dynamically by helical_cord_tube.gdshader vertex() — built ONCE at boot.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_rings := 22
	var n_sides := 7
	var rad := 0.025
	for i in range(n_rings):
		var v0 := float(i) / float(n_rings)
		var v1 := float(i + 1) / float(n_rings)
		for j in range(n_sides):
			var u0 := float(j) / float(n_sides)
			var u1 := float(j + 1) / float(n_sides)
			var a0 := u0 * TAU
			var a1 := u1 * TAU
			var p00 := Vector3(v0, cos(a0) * rad, sin(a0) * rad)
			var p01 := Vector3(v0, cos(a1) * rad, sin(a1) * rad)
			var p10 := Vector3(v1, cos(a0) * rad, sin(a0) * rad)
			var p11 := Vector3(v1, cos(a1) * rad, sin(a1) * rad)
			var n0 := Vector3(0.0, cos(a0), sin(a0))
			var n1 := Vector3(0.0, cos(a1), sin(a1))
			st.set_normal(n0); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_normal(n0); st.set_uv(Vector2(u0, v1)); st.add_vertex(p10)
			st.set_normal(n1); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_normal(n0); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_normal(n1); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_normal(n1); st.set_uv(Vector2(u1, v0)); st.add_vertex(p01)
	return st.commit()


func _build_coiled_power_cord_tube(cord_a: Vector3, cord_b: Vector3) -> ArrayMesh:
	# Smooth continuous catenary tube (26 rings x 8 sides = 416 tris) with UV for helical coil shader
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_rings := 22
	var n_sides := 7
	var rad := 0.025
	var sag := clampf(0.72 - cord_a.distance_to(cord_b) * 0.14, 0.26, 0.64)

	var pts: Array[Vector3] = []
	var tangs: Array[Vector3] = []
	for i in range(n_rings + 1):
		var t := float(i) / float(n_rings)
		var p := cord_a.lerp(cord_b, t) - Vector3(0.0, 4.0 * sag * t * (1.0 - t), 0.0)
		pts.append(p)
	for i in range(n_rings + 1):
		var prev_p := pts[maxi(0, i - 1)]
		var next_p := pts[mini(n_rings, i + 1)]
		var tg := (next_p - prev_p).normalized()
		if tg.length_squared() < 0.0001:
			tg = Vector3.RIGHT
		tangs.append(tg)

	# Parallel transport frame along catenary for zero twist/pinch
	var ref_u := Vector3.FORWARD if absf(tangs[0].y) > 0.9 else Vector3.UP
	var norm_u := tangs[0].cross(ref_u).normalized()
	var norm_v := tangs[0].cross(norm_u).normalized()
	var rings_v: Array = []
	var rings_n: Array = []
	for i in range(n_rings + 1):
		if i > 0:
			var t0 := tangs[i - 1]
			var t1 := tangs[i]
			var rot_ax := t0.cross(t1)
			if rot_ax.length_squared() > 1e-8:
				var ang := t0.angle_to(t1)
				var q := Quaternion(rot_ax.normalized(), ang)
				norm_u = (q * norm_u).normalized()
				norm_v = t1.cross(norm_u).normalized()
		var rv: Array[Vector3] = []
		var rn: Array[Vector3] = []
		for j in range(n_sides + 1):
			var ang := (float(j) / float(n_sides)) * TAU
			var dir := norm_u * cos(ang) + norm_v * sin(ang)
			rn.append(dir)
			rv.append(pts[i] + dir * rad)
		rings_v.append(rv)
		rings_n.append(rn)

	for i in range(n_rings):
		var v0 := float(i) / float(n_rings)
		var v1 := float(i + 1) / float(n_rings)
		for j in range(n_sides):
			var u0 := float(j) / float(n_sides)
			var u1 := float(j + 1) / float(n_sides)
			var p00: Vector3 = rings_v[i][j]
			var p01: Vector3 = rings_v[i][j + 1]
			var p10: Vector3 = rings_v[i + 1][j]
			var p11: Vector3 = rings_v[i + 1][j + 1]
			var n00: Vector3 = rings_n[i][j]
			var n01: Vector3 = rings_n[i][j + 1]
			var n10: Vector3 = rings_n[i + 1][j]
			var n11: Vector3 = rings_n[i + 1][j + 1]
			st.set_normal(n00); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_normal(n10); st.set_uv(Vector2(u0, v1)); st.add_vertex(p10)
			st.set_normal(n11); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_normal(n00); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_normal(n11); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_normal(n01); st.set_uv(Vector2(u1, v0)); st.add_vertex(p01)
	st.generate_tangents()
	return st.commit()


func _build_downlight_cones_mesh() -> ArrayMesh:
	# Twin soft tapered light cones under recessed ceiling downlights at x = ±0.56, z = 0.10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 10
	var y_top := 2.80
	var y_bot := 1.10
	var r_top := 0.155
	var r_bot := 0.78
	for dlx in [-0.56, 0.56]:
		for i in range(segs):
			var a0 := (float(i) / float(segs)) * TAU
			var a1 := (float(i + 1) / float(segs)) * TAU
			var n0 := Vector3(cos(a0), 0.36, sin(a0)).normalized()
			var n1 := Vector3(cos(a1), 0.36, sin(a1)).normalized()
			var t0 := Vector3(dlx + r_top * cos(a0), y_top, 0.10 + r_top * sin(a0))
			var t1 := Vector3(dlx + r_top * cos(a1), y_top, 0.10 + r_top * sin(a1))
			var b0 := Vector3(dlx + r_bot * cos(a0), y_bot, 0.10 + r_bot * sin(a0))
			var b1 := Vector3(dlx + r_bot * cos(a1), y_bot, 0.10 + r_bot * sin(a1))
			var u0 := float(i) / float(segs)
			var u1 := float(i + 1) / float(segs)
			st.set_normal(n0); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t0)
			st.set_normal(n0); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(b0)
			st.set_normal(n1); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b1)
			st.set_normal(n0); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t0)
			st.set_normal(n1); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b1)
			st.set_normal(n1); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(t1)
	return st.commit()


func _build_walnut_chute_surround_mesh() -> ArrayMesh:
	# 1-draw vertex-colored 2-tier warm dark walnut prize chute box + obsidian drop well
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add_box := func(center: Vector3, sz: Vector3, col: Color):
		var hx := sz.x * 0.5; var hy := sz.y * 0.5; var hz := sz.z * 0.5
		var c := center
		var faces := [
			[Vector3(0,0,1), [Vector3(-hx,-hy,hz), Vector3(hx,-hy,hz), Vector3(hx,hy,hz), Vector3(-hx,hy,hz)]],
			[Vector3(0,0,-1), [Vector3(hx,-hy,-hz), Vector3(-hx,-hy,-hz), Vector3(-hx,hy,-hz), Vector3(hx,hy,-hz)]],
			[Vector3(0,1,0), [Vector3(-hx,hy,hz), Vector3(hx,hy,hz), Vector3(hx,hy,-hz), Vector3(-hx,hy,-hz)]],
			[Vector3(1,0,0), [Vector3(hx,-hy,hz), Vector3(hx,-hy,-hz), Vector3(hx,hy,-hz), Vector3(hx,hy,hz)]],
			[Vector3(-1,0,0), [Vector3(-hx,-hy,-hz), Vector3(-hx,-hy,hz), Vector3(-hx,hy,hz), Vector3(-hx,hy,-hz)]],
		]
		for f in faces:
			var n: Vector3 = f[0]
			var v: Array = f[1]
			st.set_color(col); st.set_normal(n); st.add_vertex(c + v[0])
			st.set_color(col); st.set_normal(n); st.add_vertex(c + v[1])
			st.set_color(col); st.set_normal(n); st.add_vertex(c + v[2])
			st.set_color(col); st.set_normal(n); st.add_vertex(c + v[0])
			st.set_color(col); st.set_normal(n); st.add_vertex(c + v[2])
			st.set_color(col); st.set_normal(n); st.add_vertex(c + v[3])
	# Deep drop well base
	add_box.call(Vector3(-0.84, 0.005, 0.72), Vector3(0.78, 0.020, 0.74), Color("#140d09"))
	# 2-tier warm walnut front + left surround matching concept art stepped left chute plinth
	add_box.call(Vector3(-0.84, 0.055, 1.072), Vector3(0.80, 0.110, 0.052), Color("#3c2716"))
	add_box.call(Vector3(-0.84, 0.120, 1.060), Vector3(0.78, 0.030, 0.072), Color("#5c3f26"))
	add_box.call(Vector3(-1.212, 0.065, 0.72), Vector3(0.056, 0.130, 0.74), Color("#472f1c"))
	return st.commit()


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
