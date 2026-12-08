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

static func _unwrap_atlas_tex(tex: Texture2D) -> Texture2D:
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		if at.atlas != null:
			var full := at.atlas.get_image()
			if full != null and not full.is_empty():
				var sub := full.get_region(Rect2i(at.region.position, at.region.size))
				return ImageTexture.create_from_image(sub)
	return tex

static func make_card_shader_mat(tex: Texture2D, leak: Color, tint: Color = Color.WHITE) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _get_card_shader()
	sm.set_shader_parameter("albedo_tex", _unwrap_atlas_tex(tex))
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

static func _paper_mat(col: Color, leak: Color, kraft: bool = false, uv_sc: Vector2 = Vector2.ONE) -> ShaderMaterial:
	var tex: Texture2D = PixelHeroArt.get_kraft_cardboard_texture(col) if kraft else PixelHeroArt.get_washi_paper_texture(col)
	return make_ground_shader_mat(tex, uv_sc, leak)

static func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_sh: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _add_capsule(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_sh: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = maxf(height, radius * 2.02)
	cm.radial_segments = 10
	cm.rings = 4
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _add_prism(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = sz
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

static func _add_cone(parent: Node3D, top_r: float, bot_r: float, h: float, segs: int, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

static func collect_paper_mats(root: Node, out_mats: Array[ShaderMaterial]) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			var sm := mi.material_override as ShaderMaterial
			if sm.shader == _get_card_shader() or sm.shader == _get_ground_shader():
				out_mats.append(sm)
	for c in root.get_children():
		collect_paper_mats(c, out_mats)

static func build_thick_cutout(tex: Texture2D, height_m: float, leak: Color, thickness: float = 0.026) -> Node3D:
	var pivot := Node3D.new()
	if tex == null:
		return pivot
	var clean_tex := _unwrap_atlas_tex(tex)
	var aspect := float(maxi(1, clean_tex.get_width())) / float(maxi(1, clean_tex.get_height()))
	var w_m := height_m * aspect
	var qm := QuadMesh.new()
	qm.size = Vector2(w_m, height_m)

	var sync_mats: Array[ShaderMaterial] = []
	var offsets := [0.0, -thickness * 0.5, -thickness]
	var tints := [Color.WHITE, Color("#d4c3ab"), Color("#c3b096")]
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
		var mat := make_card_shader_mat(clean_tex, leak, tints[i])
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

# ============================================================================
# 1. SOFT-BEVELED 3D ARTICULATED FOLDED ORIGAMI HERO PUPPETS (6 Families)
# ============================================================================
static func build_origami_puppet(unit_id: String, star_tier: int, leak: Color) -> Node3D:
	var udef := GameData.get_unit(unit_id)
	var fam := str(udef.get("family", unit_id))
	var pal: Dictionary = udef.get("pal", {})
	var c_armor := Color(str(pal.get("armor", "#c89f72")))
	var c_trim := Color(str(pal.get("trim", "#ffd166")))
	var c_cape := Color(str(pal.get("cape", "#b94a3e")))
	var c_paper := Color(str(pal.get("skin", "#f6efe2")))
	if star_tier >= 3:
		c_trim = Color("#ffd93d")
	elif star_tier == 2:
		c_armor = c_armor.lightened(0.06)

	var m_armor := _paper_mat(c_armor, leak, fam == "warrior")
	var m_armor_dk := _paper_mat(c_armor.darkened(0.18), leak, fam == "warrior")
	var m_trim := _paper_mat(c_trim, leak, false)
	var m_cape := _paper_mat(c_cape, leak, false)
	var m_paper := _paper_mat(c_paper, leak, false)
	var m_ink := _paper_mat(Color("#36261d"), leak, false)
	var m_blade := _paper_mat(Color("#edf2f7"), leak, false)
	var m_face := make_ground_shader_mat(PixelHeroArt.get_origami_face_texture(c_paper, fam != "mage"), Vector2.ONE, leak)

	var root := Node3D.new()
	root.name = "OrigamiPuppet"
	root.rotation.y = PI * 0.5

	var body := Node3D.new(); body.name = "Body"
	var head := Node3D.new(); head.name = "Head"
	var arm_l := Node3D.new(); arm_l.name = "ArmL"
	var arm_r := Node3D.new(); arm_r.name = "ArmR"
	var leg_l := Node3D.new(); leg_l.name = "LegL"
	var leg_r := Node3D.new(); leg_r.name = "LegR"
	var back_m := Node3D.new(); back_m.name = "BackMount"
	root.add_child(body)
	body.add_child(head)
	body.add_child(arm_l)
	body.add_child(arm_r)
	body.add_child(back_m)
	root.add_child(leg_l)
	root.add_child(leg_r)

	match fam:
		"archer":
			body.position = Vector3(0.0, 0.54, 0.0)
			_add_cone(body, 0.02, 0.14, 0.66, 8, Vector3(0.0, 0.0, 0.04), m_armor, Vector3(90.0, 0.0, 0.0))
			_add_capsule(body, 0.09, 0.44, Vector3(0.0, -0.03, -0.04), m_paper, Vector3(90.0, 0.0, 0.0))
			head.position = Vector3(0.0, 0.03, 0.28)
			_add_capsule(head, 0.08, 0.18, Vector3.ZERO, m_face, Vector3(90.0, 0.0, 0.0))
			arm_l.position = Vector3(-0.08, 0.02, -0.02)
			_add_box(arm_l, Vector3(0.46, 0.03, 0.34), Vector3(-0.22, 0.0, -0.04), m_armor, Vector3(0.0, 16.0, -6.0))
			_add_box(arm_l, Vector3(0.46, 0.034, 0.06), Vector3(-0.22, 0.0, 0.11), m_trim, Vector3(0.0, 16.0, -6.0))
			arm_r.position = Vector3(0.08, 0.02, -0.02)
			_add_box(arm_r, Vector3(0.46, 0.03, 0.34), Vector3(0.22, 0.0, -0.04), m_armor, Vector3(0.0, -16.0, 6.0))
			_add_box(arm_r, Vector3(0.46, 0.034, 0.06), Vector3(0.22, 0.0, 0.11), m_trim, Vector3(0.0, -16.0, 6.0))
			back_m.position = Vector3(0.0, 0.08, -0.28)
			_add_box(back_m, Vector3(0.03, 0.24, 0.20), Vector3(-0.08, 0.08, 0.0), m_armor_dk, Vector3(-16.0, 0.0, 10.0))
			_add_box(back_m, Vector3(0.03, 0.24, 0.20), Vector3(0.08, 0.08, 0.0), m_armor_dk, Vector3(-16.0, 0.0, -10.0))
			_add_cone(body, 0.01, 0.05, 0.32, 6, Vector3(0.0, -0.14, 0.10), m_paper, Vector3(90.0, 0.0, 0.0))

		"cavalry":
			body.position = Vector3(0.0, 0.44, 0.0)
			_add_capsule(body, 0.14, 0.56, Vector3(0.0, 0.0, 0.0), m_armor, Vector3(90.0, 0.0, 0.0))
			_add_cone(body, 0.16, 0.16, 0.22, 8, Vector3(0.0, 0.04, -0.02), m_cape, Vector3(90.0, 0.0, 0.0))
			head.position = Vector3(0.0, 0.12, 0.22)
			_add_capsule(head, 0.095, 0.32, Vector3(0.0, 0.12, 0.06), m_armor, Vector3(24.0, 0.0, 0.0))
			_add_capsule(head, 0.085, 0.26, Vector3(0.0, 0.24, 0.18), m_armor, Vector3(78.0, 0.0, 0.0))
			_add_box(head, Vector3(0.16, 0.08, 0.08), Vector3(0.0, 0.25, 0.20), m_face)
			_add_prism(head, Vector3(0.05, 0.10, 0.05), Vector3(-0.06, 0.34, 0.10), m_trim)
			_add_prism(head, Vector3(0.05, 0.10, 0.05), Vector3(0.06, 0.34, 0.10), m_trim)
			back_m.position = Vector3(0.0, 0.16, -0.08)
			_add_cone(back_m, 0.015, 0.018, 0.42, 6, Vector3(0.0, 0.20, 0.0), m_ink)
			_add_box(back_m, Vector3(0.02, 0.16, 0.26), Vector3(0.0, 0.32, -0.14), m_cape)
			_add_cone(body, 0.01, 0.04, 0.78, 6, Vector3(0.20, 0.04, 0.24), m_paper, Vector3(90.0, 0.0, 0.0))
			_add_capsule(body, 0.05, 0.22, Vector3(0.0, -0.02, -0.32), m_armor_dk, Vector3(-28.0, 0.0, 0.0))
			arm_l.position = Vector3(-0.11, -0.10, 0.20)
			_add_capsule(arm_l, 0.045, 0.34, Vector3(0.0, -0.16, 0.0), m_armor_dk)
			arm_r.position = Vector3(0.11, -0.10, 0.20)
			_add_capsule(arm_r, 0.045, 0.34, Vector3(0.0, -0.16, 0.0), m_armor_dk)
			leg_l.position = Vector3(-0.11, 0.34, -0.20)
			_add_capsule(leg_l, 0.045, 0.34, Vector3(0.0, -0.16, 0.0), m_armor_dk)
			leg_r.position = Vector3(0.11, 0.34, -0.20)
			_add_capsule(leg_r, 0.045, 0.34, Vector3(0.0, -0.16, 0.0), m_armor_dk)

		"mage":
			body.position = Vector3(0.0, 0.40, 0.0)
			_add_cone(body, 0.19, 0.25, 0.36, 8, Vector3(0.0, 0.0, 0.0), m_armor)
			_add_capsule(body, 0.11, 0.32, Vector3(0.0, -0.02, 0.10), m_paper)
			head.position = Vector3(0.0, 0.24, 0.0)
			_add_capsule(head, 0.13, 0.26, Vector3(0.0, 0.04, 0.02), m_face)
			_add_cone(head, 0.34, 0.36, 0.04, 10, Vector3(0.0, 0.14, 0.0), m_armor_dk)
			_add_cone(head, 0.02, 0.22, 0.40, 8, Vector3(0.0, 0.34, -0.04), m_armor, Vector3(-12.0, 0.0, 0.0))
			_add_cone(head, 0.20, 0.22, 0.06, 10, Vector3(0.0, 0.18, -0.01), m_trim)
			arm_l.position = Vector3(-0.23, 0.06, 0.04)
			_add_capsule(arm_l, 0.055, 0.20, Vector3(0.0, -0.06, 0.04), m_armor, Vector3(20.0, 0.0, 18.0))
			arm_r.position = Vector3(0.23, 0.06, 0.06)
			_add_capsule(arm_r, 0.055, 0.20, Vector3(0.0, -0.04, 0.06), m_armor, Vector3(45.0, 0.0, -14.0))
			_add_cone(arm_r, 0.02, 0.024, 0.44, 6, Vector3(0.04, 0.10, 0.18), m_ink, Vector3(32.0, 0.0, 0.0))
			var star_mat := StandardMaterial3D.new()
			star_mat.albedo_color = Color("#ffd93d")
			star_mat.emission_enabled = true
			star_mat.emission = Color("#ffb703")
			star_mat.emission_energy_multiplier = 1.2
			_add_box(arm_r, Vector3(0.14, 0.14, 0.06), Vector3(0.04, 0.30, 0.30), star_mat, Vector3(0.0, 0.0, 45.0), false)

		"spearman":
			body.position = Vector3(0.0, 0.44, 0.0)
			_add_cone(body, 0.15, 0.19, 0.34, 8, Vector3(0.0, 0.0, 0.0), m_armor)
			_add_capsule(body, 0.08, 0.30, Vector3(0.0, 0.0, 0.07), m_paper)
			_add_cone(body, 0.18, 0.20, 0.07, 8, Vector3(0.0, 0.16, 0.0), m_trim)
			head.position = Vector3(0.0, 0.26, 0.0)
			_add_capsule(head, 0.13, 0.26, Vector3(0.0, 0.04, 0.0), m_face)
			_add_cone(head, 0.02, 0.38, 0.26, 8, Vector3(0.0, 0.22, 0.0), m_armor)
			_add_cone(head, 0.34, 0.40, 0.04, 8, Vector3(0.0, 0.10, 0.0), m_paper)
			leg_l.position = Vector3(-0.09, 0.26, 0.0)
			_add_capsule(leg_l, 0.055, 0.26, Vector3(0.0, -0.13, 0.0), m_paper)
			leg_r.position = Vector3(0.09, 0.26, 0.0)
			_add_capsule(leg_r, 0.055, 0.26, Vector3(0.0, -0.13, 0.0), m_paper)
			arm_l.position = Vector3(-0.19, 0.08, 0.06)
			_add_capsule(arm_l, 0.05, 0.22, Vector3(0.0, -0.06, 0.06), m_armor_dk, Vector3(38.0, 0.0, 0.0))
			arm_r.position = Vector3(0.19, 0.08, 0.04)
			_add_capsule(arm_r, 0.05, 0.22, Vector3(0.0, -0.06, 0.04), m_armor_dk, Vector3(55.0, 0.0, 0.0))
			_add_cone(arm_r, 0.02, 0.045, 0.92, 8, Vector3(0.02, -0.04, 0.34), m_trim, Vector3(90.0, 0.0, 0.0))
			_add_cone(arm_r, 0.005, 0.05, 0.22, 6, Vector3(0.02, -0.04, 0.84), m_blade, Vector3(90.0, 0.0, 0.0))

		"duelist":
			body.position = Vector3(0.0, 0.42, 0.0)
			_add_cone(body, 0.14, 0.17, 0.32, 8, Vector3(0.0, 0.0, 0.0), m_armor)
			_add_cone(body, 0.16, 0.17, 0.06, 8, Vector3(0.0, -0.08, 0.0), m_trim)
			head.position = Vector3(0.0, 0.25, 0.0)
			_add_capsule(head, 0.14, 0.28, Vector3(0.0, 0.04, 0.0), m_armor)
			_add_box(head, Vector3(0.20, 0.10, 0.05), Vector3(0.0, 0.06, 0.12), m_face)
			back_m.position = Vector3(0.0, 0.12, -0.18)
			for si in range(4):
				_add_prism(back_m, Vector3(0.14, 0.32, 0.04), Vector3(0.0, 0.0, 0.0), m_trim, Vector3(0.0, 0.0, float(si) * 90.0))
			leg_l.position = Vector3(-0.09, 0.25, 0.0)
			_add_capsule(leg_l, 0.052, 0.25, Vector3(0.0, -0.125, 0.0), m_armor_dk)
			leg_r.position = Vector3(0.09, 0.25, 0.0)
			_add_capsule(leg_r, 0.052, 0.25, Vector3(0.0, -0.125, 0.0), m_armor_dk)
			arm_l.position = Vector3(-0.19, 0.06, 0.04)
			_add_capsule(arm_l, 0.048, 0.20, Vector3(0.0, -0.06, 0.04), m_armor, Vector3(42.0, 0.0, 12.0))
			_add_box(arm_l, Vector3(0.04, 0.075, 0.42), Vector3(-0.02, -0.08, 0.24), m_blade, Vector3(-12.0, 0.0, 0.0))
			arm_r.position = Vector3(0.19, 0.06, 0.04)
			_add_capsule(arm_r, 0.048, 0.20, Vector3(0.0, -0.06, 0.04), m_armor, Vector3(48.0, 0.0, -12.0))
			_add_box(arm_r, Vector3(0.04, 0.075, 0.44), Vector3(0.02, -0.06, 0.26), m_blade, Vector3(10.0, 0.0, 0.0))

		_:
			# Warrior (종이 투구 기사): Soft-Beveled Rounded Kraft Kabuto Knight!
			body.position = Vector3(0.0, 0.44, 0.0)
			_add_cone(body, 0.16, 0.19, 0.34, 8, Vector3(0.0, 0.0, 0.0), m_armor)
			_add_cone(body, 0.19, 0.20, 0.07, 8, Vector3(0.0, -0.08, 0.0), m_trim)
			# Rounded beveled Kabuto dome + side ear-flaps + V-horns + red diamond crest
			head.position = Vector3(0.0, 0.26, 0.0)
			_add_capsule(head, 0.15, 0.30, Vector3(0.0, 0.05, 0.0), m_armor)
			_add_box(head, Vector3(0.21, 0.11, 0.05), Vector3(0.0, 0.06, 0.13), m_face)
			_add_cone(head, 0.14, 0.22, 0.14, 8, Vector3(0.0, 0.14, -0.01), m_armor_dk)
			_add_prism(head, Vector3(0.13, 0.13, 0.07), Vector3(0.0, 0.21, 0.12), m_trim)
			_add_capsule(head, 0.032, 0.22, Vector3(-0.13, 0.24, 0.08), m_paper, Vector3(0.0, 0.0, 28.0))
			_add_capsule(head, 0.032, 0.22, Vector3(0.13, 0.24, 0.08), m_paper, Vector3(0.0, 0.0, -28.0))
			back_m.position = Vector3(0.0, 0.12, -0.15)
			_add_box(back_m, Vector3(0.28, 0.34, 0.03), Vector3(0.0, -0.14, -0.02), m_cape, Vector3(12.0, 0.0, 0.0))
			leg_l.position = Vector3(-0.095, 0.26, 0.0)
			_add_capsule(leg_l, 0.058, 0.26, Vector3(0.0, -0.13, 0.0), m_armor_dk)
			leg_r.position = Vector3(0.095, 0.26, 0.0)
			_add_capsule(leg_r, 0.058, 0.26, Vector3(0.0, -0.13, 0.0), m_armor_dk)
			arm_l.position = Vector3(-0.21, 0.06, 0.06)
			_add_capsule(arm_l, 0.052, 0.22, Vector3(0.0, -0.06, 0.04), m_armor_dk)
			_add_cone(arm_l, 0.16, 0.16, 0.045, 8, Vector3(-0.08, -0.04, 0.12), m_armor, Vector3(0.0, 0.0, 90.0))
			_add_cone(arm_l, 0.08, 0.08, 0.055, 8, Vector3(-0.09, -0.04, 0.12), m_trim, Vector3(0.0, 0.0, 90.0))
			arm_r.position = Vector3(0.21, 0.06, 0.04)
			_add_capsule(arm_r, 0.052, 0.22, Vector3(0.0, -0.06, 0.04), m_armor_dk, Vector3(36.0, 0.0, 0.0))
			_add_capsule(arm_r, 0.025, 0.14, Vector3(0.02, -0.08, 0.16), m_trim, Vector3(0.0, 0.0, 90.0))
			_add_box(arm_r, Vector3(0.048, 0.44, 0.085), Vector3(0.02, 0.14, 0.22), m_blade, Vector3(24.0, 0.0, 0.0))

	var pmats: Array[ShaderMaterial] = []
	collect_paper_mats(root, pmats)
	root.set_meta("puppet_mats", pmats)
	root.set_meta("family", fam)
	return root

# ============================================================================
# 2. SOFT-BEVELED 3D ARTICULATED SHREDDER CORP ENEMY & BOSS PUPPETS (5 + 2)
# ============================================================================
static func build_enemy_puppet(enemy_type: String, is_boss: bool, leak: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "OrigamiPuppet"
	# Enemies face left (-X) toward the player's heroes!
	root.rotation.y = -PI * 0.5

	var body := Node3D.new(); body.name = "Body"
	var head := Node3D.new(); head.name = "Head"
	var arm_l := Node3D.new(); arm_l.name = "ArmL"
	var arm_r := Node3D.new(); arm_r.name = "ArmR"
	var leg_l := Node3D.new(); leg_l.name = "LegL"
	var leg_r := Node3D.new(); leg_r.name = "LegR"
	var back_m := Node3D.new(); back_m.name = "BackMount"
	root.add_child(body)
	body.add_child(head)
	body.add_child(arm_l)
	body.add_child(arm_r)
	body.add_child(back_m)
	root.add_child(leg_l)
	root.add_child(leg_r)

	var m_face := make_ground_shader_mat(PixelHeroArt.get_origami_face_texture(Color("#f4ece2"), true), Vector2.ONE, leak)
	var m_steel := _paper_mat(Color("#5a6578"), leak, false)
	var m_silver := _paper_mat(Color("#cbd5e1"), leak, false)
	var m_red := _paper_mat(Color("#c94646"), leak, false)
	var m_brass := _paper_mat(Color("#d9a94e"), leak, false)
	var m_kraft := _paper_mat(Color("#b58454"), leak, true)
	var m_dark := _paper_mat(Color("#323846"), leak, false)

	var et := enemy_type
	if is_boss and et != "shred_roller":
		et = "red_stamp"

	match et:
		"dust":
			# 지우개 찌꺼기: Soft rounded pink/white rubber eraser in blue paper sleeve!
			var m_pink := _paper_mat(Color("#e89ca8"), leak, false)
			var m_sleeve := _paper_mat(Color("#4a78a8"), leak, false)
			body.position = Vector3(0.0, 0.36, 0.0)
			_add_capsule(body, 0.16, 0.34, Vector3(0.0, 0.0, 0.0), m_sleeve)
			head.position = Vector3(0.0, 0.18, 0.0)
			_add_capsule(head, 0.15, 0.24, Vector3(0.0, 0.05, 0.0), m_pink)
			_add_box(head, Vector3(0.18, 0.10, 0.04), Vector3(0.0, 0.05, 0.14), m_face)
			leg_l.position = Vector3(-0.08, 0.20, 0.0); _add_capsule(leg_l, 0.045, 0.20, Vector3(0.0, -0.10, 0.0), m_pink)
			leg_r.position = Vector3(0.08, 0.20, 0.0); _add_capsule(leg_r, 0.045, 0.20, Vector3(0.0, -0.10, 0.0), m_pink)
			arm_l.position = Vector3(-0.17, 0.04, 0.0); _add_capsule(arm_l, 0.04, 0.16, Vector3(0.0, -0.05, 0.0), m_pink)
			arm_r.position = Vector3(0.17, 0.04, 0.0); _add_capsule(arm_r, 0.04, 0.16, Vector3(0.0, -0.05, 0.0), m_pink)

		"mold":
			# 박스테이프 병정: Rounded kraft packing-tape roll tank soldier!
			body.position = Vector3(0.0, 0.44, 0.0)
			_add_cone(body, 0.23, 0.23, 0.28, 12, Vector3(0.0, 0.0, 0.0), m_kraft, Vector3(90.0, 0.0, 0.0))
			head.position = Vector3(0.0, 0.24, 0.02)
			_add_capsule(head, 0.13, 0.24, Vector3(0.0, 0.02, 0.0), m_kraft)
			_add_box(head, Vector3(0.18, 0.10, 0.04), Vector3(0.0, 0.03, 0.12), m_face)
			leg_l.position = Vector3(-0.10, 0.24, 0.0); _add_capsule(leg_l, 0.055, 0.24, Vector3(0.0, -0.12, 0.0), m_dark)
			leg_r.position = Vector3(0.10, 0.24, 0.0); _add_capsule(leg_r, 0.055, 0.24, Vector3(0.0, -0.12, 0.0), m_dark)
			arm_l.position = Vector3(-0.24, 0.04, 0.06)
			_add_cone(arm_l, 0.18, 0.18, 0.05, 10, Vector3(-0.05, -0.02, 0.10), m_kraft, Vector3(0.0, 0.0, 90.0))
			arm_r.position = Vector3(0.24, 0.04, 0.04)
			_add_capsule(arm_r, 0.05, 0.24, Vector3(0.0, -0.06, 0.08), m_silver, Vector3(45.0, 0.0, 0.0))

		"screw":
			# 스테이플러 궁수: Hinged crimson office stapler archer!
			body.position = Vector3(0.0, 0.36, 0.0)
			_add_capsule(body, 0.11, 0.48, Vector3(0.0, -0.04, 0.04), m_steel, Vector3(90.0, 0.0, 0.0))
			head.position = Vector3(0.0, 0.08, 0.18)
			_add_box(head, Vector3(0.16, 0.09, 0.06), Vector3(0.0, 0.02, 0.06), m_face)
			arm_r.position = Vector3(0.0, 0.06, -0.16)
			_add_capsule(arm_r, 0.10, 0.50, Vector3(0.0, 0.06, 0.22), m_red, Vector3(82.0, 0.0, 0.0))
			arm_l.position = Vector3(-0.14, 0.0, 0.0)
			leg_l.position = Vector3(-0.09, 0.22, -0.06); _add_capsule(leg_l, 0.045, 0.22, Vector3(0.0, -0.11, 0.0), m_dark)
			leg_r.position = Vector3(0.09, 0.22, 0.08); _add_capsule(leg_r, 0.045, 0.22, Vector3(0.0, -0.11, 0.0), m_dark)

		"vac":
			# 쇠 문진 기사: Heavy beveled steel paperweight knight with brass knob helm!
			body.position = Vector3(0.0, 0.44, 0.0)
			_add_cone(body, 0.18, 0.24, 0.38, 10, Vector3(0.0, 0.0, 0.0), m_steel)
			head.position = Vector3(0.0, 0.24, 0.0)
			_add_capsule(head, 0.13, 0.26, Vector3(0.0, 0.04, 0.0), m_steel)
			_add_capsule(head, 0.075, 0.16, Vector3(0.0, 0.20, 0.0), m_brass)
			_add_box(head, Vector3(0.18, 0.10, 0.04), Vector3(0.0, 0.04, 0.12), m_face)
			leg_l.position = Vector3(-0.11, 0.24, 0.0); _add_capsule(leg_l, 0.06, 0.24, Vector3(0.0, -0.12, 0.0), m_dark)
			leg_r.position = Vector3(0.11, 0.24, 0.0); _add_capsule(leg_r, 0.06, 0.24, Vector3(0.0, -0.12, 0.0), m_dark)
			arm_l.position = Vector3(-0.23, 0.06, 0.04); _add_capsule(arm_l, 0.06, 0.26, Vector3(0.0, -0.08, 0.06), m_steel)
			arm_r.position = Vector3(0.23, 0.06, 0.04)
			_add_capsule(arm_r, 0.06, 0.26, Vector3(0.0, -0.08, 0.06), m_steel)
			_add_cone(arm_r, 0.10, 0.10, 0.26, 8, Vector3(0.02, -0.12, 0.22), m_brass, Vector3(90.0, 0.0, 0.0))

		"collector":
			# 불독클립 수거원: Matte-black binder clip with twin silver wire handles!
			body.position = Vector3(0.0, 0.42, 0.0)
			_add_cone(body, 0.10, 0.22, 0.36, 6, Vector3(0.0, 0.0, 0.0), m_dark)
			head.position = Vector3(0.0, 0.16, 0.06)
			_add_box(head, Vector3(0.20, 0.11, 0.05), Vector3(0.0, 0.0, 0.10), m_face)
			back_m.position = Vector3(0.0, 0.22, 0.0)
			_add_capsule(back_m, 0.024, 0.34, Vector3(-0.08, 0.14, 0.0), m_silver, Vector3(0.0, 0.0, 22.0))
			_add_capsule(back_m, 0.024, 0.34, Vector3(0.08, 0.14, 0.0), m_silver, Vector3(0.0, 0.0, -22.0))
			leg_l.position = Vector3(-0.09, 0.24, 0.0); _add_capsule(leg_l, 0.048, 0.24, Vector3(0.0, -0.12, 0.0), m_silver)
			leg_r.position = Vector3(0.09, 0.24, 0.0); _add_capsule(leg_r, 0.048, 0.24, Vector3(0.0, -0.12, 0.0), m_silver)
			arm_l.position = Vector3(-0.20, 0.04, 0.06); _add_capsule(arm_l, 0.042, 0.24, Vector3(0.0, -0.06, 0.10), m_silver, Vector3(55.0, 0.0, 0.0))
			arm_r.position = Vector3(0.20, 0.04, 0.06); _add_capsule(arm_r, 0.042, 0.24, Vector3(0.0, -0.06, 0.10), m_silver, Vector3(55.0, 0.0, 0.0))

		"shred_roller":
			# 최종 보스: 대형 파쇄 롤러!
			body.position = Vector3(0.0, 0.50, 0.0)
			_add_cone(body, 0.26, 0.28, 0.44, 12, Vector3(0.0, 0.04, 0.0), m_dark)
			_add_cone(body, 0.28, 0.28, 0.09, 12, Vector3(0.0, 0.22, 0.0), m_red)
			head.position = Vector3(0.0, 0.28, 0.06)
			_add_box(head, Vector3(0.26, 0.13, 0.06), Vector3(0.0, 0.02, 0.18), m_face)
			back_m.position = Vector3(0.0, -0.18, 0.22)
			_add_cone(back_m, 0.18, 0.18, 0.62, 10, Vector3.ZERO, m_silver, Vector3(0.0, 0.0, 90.0))
			leg_l.position = Vector3(-0.18, 0.26, -0.04); _add_capsule(leg_l, 0.08, 0.26, Vector3(0.0, -0.13, 0.0), m_steel)
			leg_r.position = Vector3(0.18, 0.26, -0.04); _add_capsule(leg_r, 0.08, 0.26, Vector3(0.0, -0.13, 0.0), m_steel)
			arm_l.position = Vector3(-0.32, 0.06, 0.06); _add_capsule(arm_l, 0.08, 0.34, Vector3(0.0, -0.10, 0.08), m_red)
			arm_r.position = Vector3(0.32, 0.06, 0.06); _add_capsule(arm_r, 0.08, 0.34, Vector3(0.0, -0.10, 0.08), m_red)

		_:
			# 챕터 보스: 붉은 검수 도장!
			body.position = Vector3(0.0, 0.46, 0.0)
			_add_cone(body, 0.28, 0.30, 0.24, 12, Vector3(0.0, -0.10, 0.0), m_red)
			_add_cone(body, 0.22, 0.26, 0.12, 12, Vector3(0.0, 0.06, 0.0), m_brass)
			head.position = Vector3(0.0, 0.24, 0.0)
			_add_capsule(head, 0.16, 0.38, Vector3(0.0, 0.10, 0.0), m_kraft)
			_add_box(head, Vector3(0.22, 0.12, 0.05), Vector3(0.0, -0.10, 0.24), m_face)
			leg_l.position = Vector3(-0.14, 0.22, 0.0); _add_capsule(leg_l, 0.07, 0.22, Vector3(0.0, -0.11, 0.0), m_red)
			leg_r.position = Vector3(0.14, 0.22, 0.0); _add_capsule(leg_r, 0.07, 0.22, Vector3(0.0, -0.11, 0.0), m_red)
			arm_l.position = Vector3(-0.28, 0.02, 0.06); _add_capsule(arm_l, 0.065, 0.28, Vector3(0.0, -0.08, 0.06), m_brass)
			arm_r.position = Vector3(0.28, 0.02, 0.06); _add_capsule(arm_r, 0.065, 0.28, Vector3(0.0, -0.08, 0.06), m_brass)

	var pmats: Array[ShaderMaterial] = []
	collect_paper_mats(root, pmats)
	root.set_meta("puppet_mats", pmats)
	root.set_meta("family", et)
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
		mat.emission_energy_multiplier = 1.0 + float(i) * 0.2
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
