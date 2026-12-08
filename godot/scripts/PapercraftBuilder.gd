class_name PapercraftBuilder
extends RefCounted

static var _card_shader: Shader = null
static var _ground_shader: Shader = null

static func _get_card_shader() -> Shader:
	if _card_shader == null:
		_card_shader = load("res://scripts/paper_card.gdshader") as Shader
	return _card_shader

static func _get_ground_shader() -> Shader:
	if _ground_shader == null:
		_ground_shader = load("res://scripts/paper_ground.gdshader") as Shader
	return _ground_shader

static func make_card_shader_mat(tex: Texture2D, leak: Color, tint: Color = Color.WHITE) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _get_card_shader()
	sm.set_shader_parameter("albedo_tex", tex)
	sm.set_shader_parameter("leak_color", Vector3(leak.r, leak.g, leak.b))
	sm.set_shader_parameter("tint_color", tint)
	return sm

static func make_ground_shader_mat(tex: Texture2D, uv_scale: Vector2, leak: Color, tint: Color = Color.WHITE) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _get_ground_shader()
	sm.set_shader_parameter("albedo_tex", tex)
	sm.set_shader_parameter("uv_scale", uv_scale)
	sm.set_shader_parameter("leak_color", Vector3(leak.r, leak.g, leak.b))
	sm.set_shader_parameter("tint_color", tint)
	return sm

static func collect_paper_mats(root: Node, out_mats: Array[ShaderMaterial]) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			var sm := mi.material_override as ShaderMaterial
			if sm.shader == _get_card_shader() or sm.shader == _get_ground_shader():
				out_mats.append(sm)
	for c in root.get_children():
		collect_paper_mats(c, out_mats)

static func build_thick_cutout(tex: Texture2D, height_m: float, leak: Color, thickness: float = 0.024) -> Node3D:
	var pivot := Node3D.new()
	if tex == null:
		return pivot
	var aspect := float(maxi(1, tex.get_width())) / float(maxi(1, tex.get_height()))
	var w_m := height_m * aspect
	var qm := QuadMesh.new()
	qm.size = Vector2(w_m, height_m)

	var sync_mats: Array[ShaderMaterial] = []
	var offsets := [0.0, -thickness * 0.5, -thickness]
	var tints := [Color.WHITE, Color("#cbb598"), Color("#bda587")]
	var shadows := [
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
	]
	var front_mesh: MeshInstance3D = null
	var front_mat: ShaderMaterial = null
	for i in range(3):
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		var mat := make_card_shader_mat(tex, leak, tints[i])
		mi.material_override = mat
		mi.position = Vector3(0.0, height_m * 0.5, offsets[i])
		mi.cast_shadow = shadows[i]
		pivot.add_child(mi)
		sync_mats.append(mat)
		if i == 0:
			front_mesh = mi
			front_mat = mat

	pivot.set_meta("front_mesh", front_mesh)
	pivot.set_meta("front_mat", front_mat)
	pivot.set_meta("sync_mats", sync_mats)
	pivot.set_meta("height_m", height_m)
	return pivot

static func build_slotted_cross(tex: Texture2D, height_m: float, leak: Color) -> Node3D:
	var pivot := Node3D.new()
	if tex == null:
		return pivot
	var aspect := float(maxi(1, tex.get_width())) / float(maxi(1, tex.get_height()))
	var w_m := height_m * aspect
	var qm := QuadMesh.new()
	qm.size = Vector2(w_m, height_m)

	var mat_a := make_card_shader_mat(tex, leak, Color.WHITE)
	var mat_b := make_card_shader_mat(tex, leak, Color("#f2ece2"))
	for i in range(2):
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = mat_a if i == 0 else mat_b
		mi.position = Vector3(0.0, height_m * 0.5, 0.0)
		mi.rotation.y = PI * 0.5 * float(i)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pivot.add_child(mi)
	return pivot

static func build_folded_box(size: Vector3, body_hex: String, trim_hex: String, roof_style: String, window_glow: bool, leak: Color) -> Node3D:
	var root := Node3D.new()
	var body_tex := PixelHeroArt.get_kraft_cardboard_texture(Color(body_hex))
	var body_mat := make_ground_shader_mat(body_tex, Vector2(1.5, 1.5), leak)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	body.mesh = bm
	body.material_override = body_mat
	body.position = Vector3(0.0, size.y * 0.5, 0.0)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(body)

	var trim_tex := PixelHeroArt.get_washi_paper_texture(Color(trim_hex))
	var trim_mat := make_ground_shader_mat(trim_tex, Vector2(1.0, 1.0), leak)
	var rim := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(size.x + 0.06, 0.07, size.z + 0.06)
	rim.mesh = rm
	rim.material_override = trim_mat
	rim.position = Vector3(0.0, size.y - 0.02, 0.0)
	root.add_child(rim)

	if roof_style == "gable":
		var roof_mat := make_ground_shader_mat(PixelHeroArt.get_kraft_cardboard_texture(Color(trim_hex).darkened(0.28)), Vector2(2.0, 1.0), leak)
		var slope_w := size.z * 0.58 + 0.12
		var roof_h := size.y * 0.34
		var tilt := atan2(roof_h, size.z * 0.5)
		for side in [-1.0, 1.0]:
			var flap := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(size.x + 0.14, 0.04, slope_w)
			flap.mesh = fm
			flap.material_override = roof_mat
			flap.position = Vector3(0.0, size.y + roof_h * 0.45, side * size.z * 0.25)
			flap.rotation.x = -side * tilt
			flap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(flap)
	elif roof_style == "spire":
		var spire := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = minf(size.x, size.z) * 0.62
		cm.height = size.y * 0.48
		cm.radial_segments = 4
		spire.mesh = cm
		spire.material_override = trim_mat
		spire.position = Vector3(0.0, size.y + cm.height * 0.5, 0.0)
		spire.rotation.y = PI * 0.25
		spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(spire)

	if window_glow:
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color("#fff0b5")
		wmat.emission_enabled = true
		wmat.emission = Color("#ffcf6e")
		wmat.emission_energy_multiplier = 1.35
		wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for wx in [-size.x * 0.22, size.x * 0.22]:
			var win := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(minf(0.18, size.x * 0.24), minf(0.24, size.y * 0.26), 0.03)
			win.mesh = wm
			win.material_override = wmat
			win.position = Vector3(wx, size.y * 0.56, size.z * 0.5 + 0.01)
			root.add_child(win)

	return root

static func build_gantry_arch(span_w: float, height_h: float, leak: Color) -> Node3D:
	var root := Node3D.new()
	var kraft_mat := make_ground_shader_mat(PixelHeroArt.get_kraft_cardboard_texture(Color("#b6895a")), Vector2(1.5, 1.5), leak)
	var stripe_mat := make_ground_shader_mat(PixelHeroArt.get_washi_tape_texture(Color("#d95b43"), Color("#f4ead5")), Vector2(4.0, 1.0), leak)

	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.18, height_h, 0.20)
		leg.mesh = lm
		leg.material_override = kraft_mat
		leg.position = Vector3(0.0, height_h * 0.5, side * span_w * 0.5)
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(leg)

		var brace := MeshInstance3D.new()
		var brm := BoxMesh.new()
		brm.size = Vector3(0.10, 0.10, 0.52)
		brace.mesh = brm
		brace.material_override = kraft_mat
		brace.position = Vector3(0.0, height_h * 0.78, side * (span_w * 0.5 - 0.16))
		brace.rotation.x = side * 0.78
		root.add_child(brace)

	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 0.24, span_w + 0.42)
	beam.mesh = bm
	beam.material_override = stripe_mat
	beam.position = Vector3(0.0, height_h + 0.08, 0.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(beam)

	var lantern := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.14, 0.16, 0.14)
	lantern.mesh = pm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("#fff2bd")
	lmat.emission_enabled = true
	lmat.emission = Color("#ffd166")
	lmat.emission_energy_multiplier = 1.6
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lantern.material_override = lmat
	lantern.position = Vector3(0.0, height_h - 0.12, 0.0)
	root.add_child(lantern)

	return root

static func build_paper_flame(scale_val: float = 1.0) -> Node3D:
	var root := Node3D.new()
	var specs := [
		[Color("#e8532a"), Vector3(0.28, 0.46, 0.02), 0.0],
		[Color("#ff9f2e"), Vector3(0.20, 0.36, 0.02), 0.7],
		[Color("#fff1b8"), Vector3(0.12, 0.24, 0.02), 1.4],
	]
	for i in range(specs.size()):
		var sp: Array = specs[i]
		var pm := PrismMesh.new()
		pm.size = sp[1]
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = sp[0]
		mat.emission_enabled = true
		mat.emission = sp[0]
		mat.emission_energy_multiplier = 1.15 + float(i) * 0.25
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		mi.position = Vector3(0.0, (sp[1] as Vector3).y * 0.45, float(i) * 0.014)
		mi.rotation.y = float(sp[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	root.scale = Vector3.ONE * scale_val
	return root

static func build_origami_bird(color_hex: String, leak: Color) -> Node3D:
	var root := Node3D.new()
	var tex := PixelHeroArt.get_washi_paper_texture(Color(color_hex))
	var mat := make_ground_shader_mat(tex, Vector2(1.0, 1.0), leak)

	var body := MeshInstance3D.new()
	var bm := PrismMesh.new()
	bm.size = Vector3(0.14, 0.08, 0.34)
	body.mesh = bm
	body.material_override = mat
	body.rotation.x = PI * 0.5
	root.add_child(body)

	for side in [-1.0, 1.0]:
		var wing_pivot := Node3D.new()
		wing_pivot.name = "WingL" if side < 0.0 else "WingR"
		wing_pivot.position = Vector3(side * 0.04, 0.01, 0.0)
		var wing := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(0.24, 0.012, 0.16)
		wing.mesh = wm
		wing.material_override = mat
		wing.position = Vector3(side * 0.12, 0.0, 0.02)
		wing_pivot.add_child(wing)
		root.add_child(wing_pivot)

	return root
