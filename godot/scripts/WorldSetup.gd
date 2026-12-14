class_name WorldSetup
extends RefCounted

static func is_high_quality() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

static func setup_world(main: Variant, bin_cx: float) -> void:
	var high := is_high_quality()
	main._high_quality = high

	var bg_layer := CanvasLayer.new()
	bg_layer.layer = 0
	main.add_child(bg_layer)

	main.sub_vp = SubViewport.new()
	main.sub_vp.own_world_3d = true
	main.sub_vp.handle_input_locally = false
	var is_web := OS.has_feature("web")
	main.sub_vp.msaa_3d = Viewport.MSAA_DISABLED if is_web else Viewport.MSAA_4X
	main.sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	bg_layer.add_child(main.sub_vp)
	main._sync_sub_vp_size()
	if high:
		main.get_viewport().size_changed.connect(main._sync_sub_vp_size)

	main.vp_view = TextureRect.new()
	main.vp_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.vp_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	main.vp_view.stretch_mode = TextureRect.STRETCH_SCALE
	main.vp_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	main.vp_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.vp_view.texture = main.sub_vp.get_texture()
	main.vp_view.material = null
	if high:
		var ts_shader := load("res://scripts/tilt_shift.gdshader") as Shader
		if ts_shader != null:
			var ts_mat := ShaderMaterial.new()
			ts_mat.shader = ts_shader
			main.vp_view.material = ts_mat
			main.vp_view.set_meta("tilt_shift_mat", ts_mat)
	bg_layer.add_child(main.vp_view)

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
	if high:
		e.ambient_light_sky_contribution = 0.30
		e.ambient_light_color = Color("#d9b48c")
		e.ambient_light_energy = 0.32
		e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		e.tonemap_mode = Environment.TONE_MAPPER_AGX
		e.tonemap_exposure = 0.95
		e.tonemap_white = 6.0
		e.ssao_enabled = true
		e.ssao_radius = 0.6
		e.ssao_intensity = 1.8
		e.ssao_power = 1.5
		e.ssao_detail = 0.5
		e.ssao_horizon = 0.06
		e.ssil_enabled = true
		e.ssil_radius = 2.5
		e.ssil_intensity = 0.7
		e.ssil_normal_rejection = 1.0
		e.glow_enabled = true
		e.glow_intensity = 0.25
		e.glow_bloom = 0.04
		e.glow_hdr_threshold = 1.2
		e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		for gi in range(7):
			e.set_glow_level(gi, 1.0 if (gi >= 1 and gi <= 3) else 0.0)
		e.fog_enabled = true
		e.fog_mode = Environment.FOG_MODE_DEPTH
		e.fog_density = 0.003
		e.fog_light_color = Color("#d8b48a")
		e.fog_sky_affect = 0.0
		e.fog_depth_begin = 14.0
		e.fog_depth_end = 42.0
	else:
		e.ambient_light_sky_contribution = 0.30
		e.ambient_light_color = Color("#d9b48c")
		e.ambient_light_energy = 0.33 if is_web else 0.28
		e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		e.tonemap_mode = Environment.TONE_MAPPER_AGX
		e.tonemap_exposure = 0.90
		e.tonemap_white = 6.0
		e.glow_enabled = false
		e.glow_intensity = 0.24
		e.glow_bloom = 0.12
		e.glow_hdr_threshold = 1.05
		e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		e.fog_enabled = false
	e.adjustment_enabled = true
	e.adjustment_brightness = 0.97
	e.adjustment_contrast = 1.04
	e.adjustment_saturation = 1.03
	env.environment = e
	main._env = e
	main.sub_vp.add_child(env)

	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color("#ffc98a")
	key_light.light_energy = 1.30 if high else 1.24
	key_light.shadow_enabled = true
	key_light.light_angular_distance = 1.5 if high else 2.2
	key_light.shadow_blur = 0.0 if is_web else (1.6 if high else 2.2)
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if is_web else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key_light.directional_shadow_max_distance = 19.0
	key_light.shadow_bias = 0.035
	key_light.shadow_normal_bias = 1.2
	key_light.directional_shadow_blend_splits = false
	main._key_light = key_light
	main.sub_vp.add_child(key_light)
	key_light.look_at_from_position(Vector3(3.2, 13.5, 13.5), Vector3(3.2, 0.0, -1.5))

	var fill_light := DirectionalLight3D.new()
	fill_light.light_color = Color("#cfe3ff")
	fill_light.light_energy = 0.36 if is_web else 0.28
	fill_light.shadow_enabled = false
	main._fill_light = fill_light
	main.sub_vp.add_child(fill_light)
	fill_light.look_at_from_position(Vector3(-4.0, 9.0, 10.5), Vector3(3.2, 0.0, 0.0))

	var shelf_fill := OmniLight3D.new()
	shelf_fill.light_color = Color("#ffe7c2")
	shelf_fill.light_energy = 0.65
	shelf_fill.omni_range = 15.0
	shelf_fill.shadow_enabled = false
	shelf_fill.position = Vector3(3.8, 3.8, -4.3)
	main.sub_vp.add_child(shelf_fill)

	if not is_web:
		var rim_light := DirectionalLight3D.new()
		rim_light.light_color = Color("#6fd3dc") if high else Color("#ffe4ad")
		rim_light.light_energy = 0.6 if high else 0.32
		rim_light.shadow_enabled = false
		main.sub_vp.add_child(rim_light)
		if high:
			rim_light.look_at_from_position(Vector3(9.5, 9.0, -12.5), Vector3(3.2, 0.5, 0.0))
		else:
			rim_light.look_at_from_position(Vector3(-3.0, 8.5, -11.5), Vector3(3.5, 0.5, 0.0))

	main._claw_focus_spot = SpotLight3D.new()
	main._claw_focus_spot.light_color = Color("#ffebc4")
	main._claw_focus_spot.light_energy = 0.0
	main._claw_focus_spot.visible = false
	main._claw_focus_spot.spot_range = 16.0
	main._claw_focus_spot.spot_angle = 36.0
	main._claw_focus_spot.spot_attenuation = 0.85
	main._claw_focus_spot.shadow_enabled = false
	main.sub_vp.add_child(main._claw_focus_spot)
	main._claw_focus_spot.look_at_from_position(Vector3(bin_cx + 0.6, 8.2, 3.2), Vector3(bin_cx, 1.0, 0.1))

	var table := MeshInstance3D.new()
	var tm := PlaneMesh.new()
	tm.size = Vector2(84.0, 64.0)
	table.mesh = tm
	var studio_mat := StandardMaterial3D.new()
	studio_mat.albedo_color = Color("#f2e9da")
	studio_mat.roughness = 0.52
	studio_mat.clearcoat_enabled = high
	studio_mat.clearcoat = 0.18
	studio_mat.clearcoat_roughness = 0.35
	table.material_override = studio_mat
	table.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	table.position = Vector3(3.8, -0.42, 0.0)
	main.sub_vp.add_child(table)

	main.diorama = WorkshopDiorama.new()
	main.sub_vp.add_child(main.diorama)

	main.camera = Camera3D.new()
	main.camera.fov = 26.0
	if high:
		var ca := CameraAttributesPractical.new()
		var d := 18.6
		ca.dof_blur_far_enabled = true
		ca.dof_blur_far_distance = d + 3.0
		ca.dof_blur_far_transition = 4.0
		ca.dof_blur_near_enabled = true
		ca.dof_blur_near_distance = maxf(1.0, d - 7.0)
		ca.dof_blur_near_transition = 2.0
		ca.dof_blur_amount = 0.05
		main.camera.attributes = ca
	main.sub_vp.add_child(main.camera)

static func apply_graphics_settings(main: Variant, settings: Dictionary) -> void:
	var high := is_high_quality()
	if high:
		var want_ts := bool(settings.get("tilt_shift", true))
		var want_post := bool(settings.get("high_postfx", true))
		if main.vp_view != null and main.vp_view.has_meta("tilt_shift_mat"):
			main.vp_view.material = (main.vp_view.get_meta("tilt_shift_mat") as ShaderMaterial) if want_ts else null
		if main.camera != null and main.camera.attributes is CameraAttributesPractical:
			var ca := main.camera.attributes as CameraAttributesPractical
			ca.dof_blur_far_enabled = want_ts
			ca.dof_blur_near_enabled = want_ts
		if main._env != null:
			var e: Environment = main._env
			e.ssao_enabled = want_post
			e.ssil_enabled = want_post
			e.glow_enabled = want_post
			e.fog_enabled = want_post
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		var want_fs := bool(settings.get("fullscreen", false))
		var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if want_fs else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != target_mode:
			DisplayServer.window_set_mode(target_mode)
		var want_vsync := bool(settings.get("vsync", true))
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if want_vsync else DisplayServer.VSYNC_DISABLED)
