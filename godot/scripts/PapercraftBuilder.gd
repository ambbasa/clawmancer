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

static func apply_tex_region(sm: ShaderMaterial, tex: Texture2D) -> void:
	if sm == null or tex == null:
		return
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		if at.atlas != null:
			var aw := maxf(1.0, float(at.atlas.get_width()))
			var ah := maxf(1.0, float(at.atlas.get_height()))
			var r := at.region
			sm.set_shader_parameter("albedo_tex", at.atlas)
			sm.set_shader_parameter("uv_rect", Vector4(r.position.x / aw, r.position.y / ah, r.size.x / aw, r.size.y / ah))
			return
	sm.set_shader_parameter("albedo_tex", tex)
	sm.set_shader_parameter("uv_rect", Vector4(0.0, 0.0, 1.0, 1.0))

static func make_card_shader_mat(tex: Texture2D, leak: Color, tint: Color = Color.WHITE) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _get_card_shader()
	apply_tex_region(sm, tex)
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
	var mat := make_ground_shader_mat(tex, Vector2.ONE, leak)

	var body := MeshInstance3D.new()
	var bm := PrismMesh.new()
	bm.size = Vector3(0.14, 0.08, 0.34)
	body.mesh = bm
	body.material_override = mat
	body.rotation.x = PI * 0.5
	root.add_child(body)

	for side: float in [-1.0, 1.0]:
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
