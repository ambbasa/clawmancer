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

# ============================================================================
# TRUE 3D ARTICULATED FOLDED ORIGAMI PUPPETS (Spaceport x Living Origami Style)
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
	# Face right (+X) toward advancing Shredder Corp enemies!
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
			# Living Origami Emerald Dart Paper Airplane (hovers & banks smoothly!)
			body.position = Vector3(0.0, 0.54, 0.0)
			# Pointed folded fuselage
			_add_prism(body, Vector3(0.22, 0.24, 0.68), Vector3(0.0, 0.0, 0.04), m_armor, Vector3(90.0, 0.0, 0.0))
			_add_box(body, Vector3(0.16, 0.14, 0.44), Vector3(0.0, -0.02, -0.04), m_paper)
			# Nose cone with inked origami eyes
			head.position = Vector3(0.0, 0.03, 0.30)
			_add_box(head, Vector3(0.14, 0.12, 0.14), Vector3.ZERO, m_face)
			# Swept delta origami wings (articulated ArmL/ArmR!)
			arm_l.position = Vector3(-0.08, 0.02, -0.02)
			_add_box(arm_l, Vector3(0.46, 0.032, 0.34), Vector3(-0.22, 0.0, -0.04), m_armor, Vector3(0.0, 16.0, -6.0))
			_add_box(arm_l, Vector3(0.46, 0.036, 0.06), Vector3(-0.22, 0.0, 0.11), m_trim, Vector3(0.0, 16.0, -6.0))
			arm_r.position = Vector3(0.08, 0.02, -0.02)
			_add_box(arm_r, Vector3(0.46, 0.032, 0.34), Vector3(0.22, 0.0, -0.04), m_armor, Vector3(0.0, -16.0, 6.0))
			_add_box(arm_r, Vector3(0.46, 0.036, 0.06), Vector3(0.22, 0.0, 0.11), m_trim, Vector3(0.0, -16.0, 6.0))
			# Twin tail rudders + underside paper dart
			back_m.position = Vector3(0.0, 0.08, -0.28)
			_add_box(back_m, Vector3(0.03, 0.24, 0.20), Vector3(-0.08, 0.08, 0.0), m_armor_dk, Vector3(-16.0, 0.0, 10.0))
			_add_box(back_m, Vector3(0.03, 0.24, 0.20), Vector3(0.08, 0.08, 0.0), m_armor_dk, Vector3(-16.0, 0.0, -10.0))
			_add_prism(body, Vector3(0.09, 0.10, 0.32), Vector3(0.0, -0.14, 0.10), m_paper, Vector3(90.0, 0.0, 0.0))

		"cavalry":
			# True 3D Faceted Golden-Ochre Origami Horse with 4 Articulated Legs!
			body.position = Vector3(0.0, 0.44, 0.0)
			_add_box(body, Vector3(0.28, 0.24, 0.56), Vector3(0.0, 0.0, 0.0), m_armor)
			_add_box(body, Vector3(0.31, 0.09, 0.24), Vector3(0.0, 0.12, -0.02), m_cape) # Blue folded saddle
			# Angled origami horse neck & head
			head.position = Vector3(0.0, 0.14, 0.24)
			_add_box(head, Vector3(0.18, 0.30, 0.18), Vector3(0.0, 0.12, 0.06), m_armor, Vector3(24.0, 0.0, 0.0))
			_add_box(head, Vector3(0.16, 0.14, 0.26), Vector3(0.0, 0.24, 0.18), m_armor, Vector3(12.0, 0.0, 0.0))
			_add_box(head, Vector3(0.17, 0.08, 0.08), Vector3(0.0, 0.26, 0.20), m_face)
			_add_prism(head, Vector3(0.05, 0.10, 0.05), Vector3(-0.06, 0.35, 0.10), m_trim)
			_add_prism(head, Vector3(0.05, 0.10, 0.05), Vector3(0.06, 0.35, 0.10), m_trim)
			# Waving saddle pennant + side jousting lance
			back_m.position = Vector3(0.0, 0.16, -0.08)
			_add_box(back_m, Vector3(0.03, 0.42, 0.03), Vector3(0.0, 0.20, 0.0), m_ink)
			_add_box(back_m, Vector3(0.02, 0.16, 0.26), Vector3(0.0, 0.32, -0.14), m_cape)
			_add_prism(body, Vector3(0.07, 0.07, 0.78), Vector3(0.20, 0.04, 0.24), m_paper, Vector3(90.0, 0.0, 0.0))
			# Folded tail
			_add_box(body, Vector3(0.08, 0.22, 0.10), Vector3(0.0, -0.02, -0.32), m_armor_dk, Vector3(-28.0, 0.0, 0.0))
			# 4 Articulated Folded Legs (ArmL/ArmR = Front legs, LegL/LegR = Hind legs!)
			arm_l.position = Vector3(-0.11, -0.10, 0.20)
			_add_box(arm_l, Vector3(0.08, 0.34, 0.09), Vector3(0.0, -0.17, 0.0), m_armor_dk)
			arm_r.position = Vector3(0.11, -0.10, 0.20)
			_add_box(arm_r, Vector3(0.08, 0.34, 0.09), Vector3(0.0, -0.17, 0.0), m_armor_dk)
			leg_l.position = Vector3(-0.11, 0.34, -0.20)
			_add_box(leg_l, Vector3(0.08, 0.34, 0.09), Vector3(0.0, -0.17, 0.0), m_armor_dk)
			leg_r.position = Vector3(0.11, 0.34, -0.20)
			_add_box(leg_r, Vector3(0.08, 0.34, 0.09), Vector3(0.0, -0.17, 0.0), m_armor_dk)

		"mage":
			# Faceted Octagonal Origami Fusen (Paper Balloon) Wizard + Star Wand!
			body.position = Vector3(0.0, 0.40, 0.0)
			_add_cone(body, 0.20, 0.25, 0.36, 6, Vector3(0.0, 0.0, 0.0), m_armor)
			_add_box(body, Vector3(0.16, 0.32, 0.28), Vector3(0.0, -0.02, 0.08), m_paper) # Cream apron fold
			# Head & Tall Tilted Origami Witch Hat
			head.position = Vector3(0.0, 0.24, 0.0)
			_add_box(head, Vector3(0.24, 0.18, 0.22), Vector3(0.0, 0.04, 0.04), m_face)
			_add_cone(head, 0.34, 0.36, 0.04, 6, Vector3(0.0, 0.14, 0.0), m_armor_dk) # Hat brim
			_add_cone(head, 0.02, 0.22, 0.40, 6, Vector3(0.0, 0.34, -0.04), m_armor, Vector3(-12.0, 0.0, 0.0)) # Hat cone
			_add_cone(head, 0.20, 0.22, 0.06, 6, Vector3(0.0, 0.18, -0.01), m_trim) # Gold band
			# Floating sleeves + Lucky-Star Wand
			arm_l.position = Vector3(-0.24, 0.06, 0.04)
			_add_box(arm_l, Vector3(0.11, 0.20, 0.11), Vector3(0.0, -0.06, 0.04), m_armor, Vector3(20.0, 0.0, 18.0))
			arm_r.position = Vector3(0.24, 0.06, 0.06)
			_add_box(arm_r, Vector3(0.11, 0.20, 0.11), Vector3(0.0, -0.04, 0.06), m_armor, Vector3(45.0, 0.0, -14.0))
			_add_box(arm_r, Vector3(0.04, 0.44, 0.04), Vector3(0.04, 0.10, 0.18), m_ink, Vector3(32.0, 0.0, 0.0))
			var star_mat := StandardMaterial3D.new()
			star_mat.albedo_color = Color("#ffd93d")
			star_mat.emission_enabled = true
			star_mat.emission = Color("#ffb703")
			star_mat.emission_energy_multiplier = 1.4
			_add_box(arm_r, Vector3(0.14, 0.14, 0.06), Vector3(0.04, 0.30, 0.30), star_mat, Vector3(0.0, 0.0, 45.0), false)

		"spearman":
			# Cobalt Conical-Hat Origami Lancer with Long Rolled Paper Lance!
			body.position = Vector3(0.0, 0.44, 0.0)
			_add_box(body, Vector3(0.30, 0.34, 0.22), Vector3(0.0, 0.0, 0.0), m_armor)
			_add_box(body, Vector3(0.12, 0.32, 0.24), Vector3(0.0, 0.0, 0.01), m_paper)
			_add_box(body, Vector3(0.34, 0.08, 0.26), Vector3(0.0, 0.16, 0.0), m_trim)
			head.position = Vector3(0.0, 0.26, 0.0)
			_add_box(head, Vector3(0.24, 0.22, 0.22), Vector3(0.0, 0.04, 0.0), m_face)
			_add_cone(head, 0.02, 0.38, 0.26, 4, Vector3(0.0, 0.22, 0.0), m_armor, Vector3(0.0, 45.0, 0.0))
			_add_cone(head, 0.34, 0.40, 0.04, 4, Vector3(0.0, 0.10, 0.0), m_paper, Vector3(0.0, 45.0, 0.0))
			# Legs
			leg_l.position = Vector3(-0.09, 0.26, 0.0)
			_add_box(leg_l, Vector3(0.10, 0.26, 0.11), Vector3(0.0, -0.13, 0.0), m_paper)
			leg_r.position = Vector3(0.09, 0.26, 0.0)
			_add_box(leg_r, Vector3(0.10, 0.26, 0.11), Vector3(0.0, -0.13, 0.0), m_paper)
			# Arms & Long Rolled Paper Lance
			arm_l.position = Vector3(-0.20, 0.08, 0.06)
			_add_box(arm_l, Vector3(0.10, 0.22, 0.10), Vector3(0.0, -0.06, 0.06), m_armor_dk, Vector3(38.0, 0.0, 0.0))
			arm_r.position = Vector3(0.20, 0.08, 0.04)
			_add_box(arm_r, Vector3(0.10, 0.22, 0.10), Vector3(0.0, -0.06, 0.04), m_armor_dk, Vector3(55.0, 0.0, 0.0))
			_add_cone(arm_r, 0.02, 0.045, 0.92, 6, Vector3(0.02, -0.04, 0.34), m_trim, Vector3(90.0, 0.0, 0.0))
			_add_prism(arm_r, Vector3(0.08, 0.08, 0.22), Vector3(0.02, -0.04, 0.84), m_blade, Vector3(90.0, 0.0, 0.0))

		"duelist":
			# Sleek Dark-Slate & Teal Shuriken Origami Ninja with Twin Blades!
			body.position = Vector3(0.0, 0.42, 0.0)
			_add_box(body, Vector3(0.28, 0.32, 0.20), Vector3(0.0, 0.0, 0.0), m_armor)
			_add_box(body, Vector3(0.30, 0.06, 0.22), Vector3(0.0, -0.08, 0.0), m_trim)
			head.position = Vector3(0.0, 0.25, 0.0)
			_add_box(head, Vector3(0.26, 0.24, 0.24), Vector3(0.0, 0.04, 0.0), m_armor)
			_add_box(head, Vector3(0.22, 0.11, 0.04), Vector3(0.0, 0.06, 0.12), m_face)
			_add_box(head, Vector3(0.26, 0.09, 0.25), Vector3(0.0, -0.03, 0.01), m_armor_dk) # Ninja mask
			# Giant 3D 4-Point Teal Origami Shuriken on BackMount!
			back_m.position = Vector3(0.0, 0.12, -0.18)
			for si in range(4):
				_add_prism(back_m, Vector3(0.14, 0.32, 0.04), Vector3(0.0, 0.0, 0.0), m_trim, Vector3(0.0, 0.0, float(si) * 90.0))
			# Legs
			leg_l.position = Vector3(-0.09, 0.25, 0.0)
			_add_box(leg_l, Vector3(0.10, 0.25, 0.11), Vector3(0.0, -0.125, 0.0), m_armor_dk)
			leg_r.position = Vector3(0.09, 0.25, 0.0)
			_add_box(leg_r, Vector3(0.10, 0.25, 0.11), Vector3(0.0, -0.125, 0.0), m_armor_dk)
			# Twin Folded Silver Paper Blades
			arm_l.position = Vector3(-0.20, 0.06, 0.04)
			_add_box(arm_l, Vector3(0.09, 0.20, 0.09), Vector3(0.0, -0.06, 0.04), m_armor, Vector3(42.0, 0.0, 12.0))
			_add_box(arm_l, Vector3(0.04, 0.08, 0.42), Vector3(-0.02, -0.08, 0.24), m_blade, Vector3(-12.0, 0.0, 0.0))
			arm_r.position = Vector3(0.20, 0.06, 0.04)
			_add_box(arm_r, Vector3(0.09, 0.20, 0.09), Vector3(0.0, -0.06, 0.04), m_armor, Vector3(48.0, 0.0, -12.0))
			_add_box(arm_r, Vector3(0.04, 0.08, 0.44), Vector3(0.02, -0.06, 0.26), m_blade, Vector3(10.0, 0.0, 0.0))

		_:
			# Warrior (종이 투구 기사): Kraft Kabuto Samurai Helmet + Folded Shield & Broadsword!
			body.position = Vector3(0.0, 0.44, 0.0)
			_add_box(body, Vector3(0.32, 0.34, 0.24), Vector3(0.0, 0.0, 0.0), m_armor)
			_add_box(body, Vector3(0.34, 0.07, 0.26), Vector3(0.0, -0.08, 0.0), m_trim)
			# Folded Kraft Kabuto Helmet + V-Horns + Red Diamond Crest
			head.position = Vector3(0.0, 0.26, 0.0)
			_add_box(head, Vector3(0.28, 0.24, 0.26), Vector3(0.0, 0.05, 0.0), m_armor)
			_add_box(head, Vector3(0.24, 0.12, 0.04), Vector3(0.0, 0.06, 0.13), m_face)
			_add_box(head, Vector3(0.38, 0.14, 0.26), Vector3(0.0, 0.12, -0.02), m_armor_dk) # Kabuto flaps
			_add_prism(head, Vector3(0.14, 0.14, 0.08), Vector3(0.0, 0.20, 0.12), m_trim) # Red diamond crest
			_add_box(head, Vector3(0.06, 0.24, 0.04), Vector3(-0.14, 0.25, 0.08), m_paper, Vector3(0.0, 0.0, 28.0))
			_add_box(head, Vector3(0.06, 0.24, 0.04), Vector3(0.14, 0.25, 0.08), m_paper, Vector3(0.0, 0.0, -28.0))
			# Back folded red cape
			back_m.position = Vector3(0.0, 0.12, -0.14)
			_add_box(back_m, Vector3(0.30, 0.34, 0.03), Vector3(0.0, -0.14, -0.02), m_cape, Vector3(12.0, 0.0, 0.0))
			# Accordion Legs
			leg_l.position = Vector3(-0.10, 0.26, 0.0)
			_add_box(leg_l, Vector3(0.11, 0.26, 0.12), Vector3(0.0, -0.13, 0.0), m_armor_dk)
			leg_r.position = Vector3(0.10, 0.26, 0.0)
			_add_box(leg_r, Vector3(0.11, 0.26, 0.12), Vector3(0.0, -0.13, 0.0), m_armor_dk)
			# ArmL: Folded Kite Shield | ArmR: Folded Paper Broadsword
			arm_l.position = Vector3(-0.22, 0.06, 0.06)
			_add_box(arm_l, Vector3(0.10, 0.22, 0.10), Vector3(0.0, -0.06, 0.04), m_armor_dk)
			_add_box(arm_l, Vector3(0.05, 0.34, 0.28), Vector3(-0.08, -0.04, 0.12), m_armor)
			_add_box(arm_l, Vector3(0.06, 0.16, 0.12), Vector3(-0.09, -0.04, 0.12), m_trim)
			arm_r.position = Vector3(0.22, 0.06, 0.04)
			_add_box(arm_r, Vector3(0.10, 0.22, 0.10), Vector3(0.0, -0.06, 0.04), m_armor_dk, Vector3(36.0, 0.0, 0.0))
			_add_box(arm_r, Vector3(0.14, 0.04, 0.04), Vector3(0.02, -0.08, 0.16), m_trim) # Crossguard
			_add_box(arm_r, Vector3(0.05, 0.44, 0.09), Vector3(0.02, 0.14, 0.22), m_blade, Vector3(24.0, 0.0, 0.0))

	var pmats: Array[ShaderMaterial] = []
	collect_paper_mats(root, pmats)
	root.set_meta("puppet_mats", pmats)
	root.set_meta("family", fam)
	return root

# ============================================================================
# COZY BAKER STREET 221B PAPERCRAFT VILLAGE ARCHITECTURE BUILDERS
# ============================================================================
static func build_village_townhouse(size: Vector3, wall_hex: String, roof_hex: String, awning_hex: String, floors: int, leak: Color) -> Node3D:
	var root := Node3D.new()
	var wall_mat := make_ground_shader_mat(PixelHeroArt.get_brick_wall_texture(Color(wall_hex)), Vector2(1.4, float(floors) * 0.85), leak)
	var trim_mat := _paper_mat(Color("#f4ead6"), leak, false)
	var ink_mat := _paper_mat(Color("#3a2a22"), leak, false)
	var roof_mat := make_ground_shader_mat(PixelHeroArt.get_roof_shingle_texture(Color(roof_hex)), Vector2(2.2, 1.4), leak)
	var door_mat := _paper_mat(Color("#5e3c28"), leak, true)

	# Main cardstock facade body + plinth base
	_add_box(root, Vector3(size.x + 0.08, 0.14, size.z + 0.08), Vector3(0.0, 0.07, 0.0), trim_mat)
	_add_box(root, size, Vector3(0.0, size.y * 0.5, 0.0), wall_mat)

	# Cream corner pilasters & eaves cornice
	for sx: float in [-1.0, 1.0]:
		_add_box(root, Vector3(0.10, size.y + 0.02, size.z + 0.04), Vector3(sx * (size.x * 0.5 - 0.02), size.y * 0.5, 0.0), trim_mat, Vector3.ZERO, false)
	_add_box(root, Vector3(size.x + 0.14, 0.09, size.z + 0.14), Vector3(0.0, size.y - 0.01, 0.0), trim_mat)

	# Steep pitched shingle roof + brick chimney + dormer
	var roof_h := size.y * 0.36
	var slope_len := size.z * 0.62 + 0.16
	var tilt := rad_to_deg(atan2(roof_h, size.z * 0.5))
	for side: float in [-1.0, 1.0]:
		_add_box(root, Vector3(size.x + 0.22, 0.06, slope_len), Vector3(0.0, size.y + roof_h * 0.44, side * size.z * 0.25), roof_mat, Vector3(-side * tilt, 0.0, 0.0))
	# Ridge beam & brick chimney
	_add_box(root, Vector3(size.x + 0.22, 0.08, 0.10), Vector3(0.0, size.y + roof_h * 0.88, 0.0), trim_mat, Vector3.ZERO, false)
	_add_box(root, Vector3(0.28, 0.58, 0.28), Vector3(size.x * 0.28, size.y + roof_h * 0.72, -size.z * 0.12), wall_mat)
	_add_box(root, Vector3(0.34, 0.06, 0.34), Vector3(size.x * 0.28, size.y + roof_h * 0.72 + 0.30, -size.z * 0.12), trim_mat, Vector3.ZERO, false)

	# Warm glowing amber mullioned windows across floors!
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color("#fff1bf")
	glow_mat.emission_enabled = true
	glow_mat.emission = Color("#ffd070")
	glow_mat.emission_energy_multiplier = 1.45
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var cols := 3 if size.x >= 1.85 else 2
	var win_w := minf(0.32, (size.x - 0.42) / float(cols) * 0.68)
	var floor_h := size.y / float(maxi(1, floors))
	for fl in range(floors):
		var wy := (float(fl) + 0.54) * floor_h
		for ci in range(cols):
			# Leave ground-floor center/left slot for shopfront door
			if fl == 0 and ci == 0:
				continue
			var frac := (float(ci) + 0.5) / float(cols) - 0.5
			var wx := frac * (size.x - 0.36)
			var fz := size.z * 0.5 + 0.015
			_add_box(root, Vector3(win_w + 0.07, floor_h * 0.52 + 0.07, 0.03), Vector3(wx, wy, fz), trim_mat, Vector3.ZERO, false)
			_add_box(root, Vector3(win_w, floor_h * 0.52, 0.035), Vector3(wx, wy, fz + 0.008), glow_mat, Vector3.ZERO, false)
			# Crisp 4-pane dark-ink window muntin crossbars
			_add_box(root, Vector3(0.022, floor_h * 0.52, 0.042), Vector3(wx, wy, fz + 0.012), ink_mat, Vector3.ZERO, false)
			_add_box(root, Vector3(win_w, 0.022, 0.042), Vector3(wx, wy, fz + 0.012), ink_mat, Vector3.ZERO, false)

	# Ground-floor shopfront door & striped papercraft awning!
	var door_x := -(size.x * 0.25)
	_add_box(root, Vector3(0.34, minf(0.68, floor_h * 0.78), 0.04), Vector3(door_x, minf(0.34, floor_h * 0.39) + 0.08, size.z * 0.5 + 0.016), door_mat, Vector3.ZERO, false)
	if awning_hex != "":
		var awn_mat := make_ground_shader_mat(PixelHeroArt.get_washi_tape_texture(Color(awning_hex), Color("#f8f1e3")), Vector2(3.0, 1.0), leak)
		_add_box(root, Vector3(size.x * 0.68, 0.04, 0.44), Vector3(0.08, floor_h * 0.92, size.z * 0.5 + 0.20), awn_mat, Vector3(24.0, 0.0, 0.0))

	return root

static func build_village_tree(height_m: float, foliage_hex: String, leak: Color) -> Node3D:
	var root := Node3D.new()
	var trunk_mat := _paper_mat(Color("#6b4c37"), leak, true)
	var leaf_a := _paper_mat(Color(foliage_hex), leak, false)
	var leaf_b := _paper_mat(Color(foliage_hex).lightened(0.14), leak, false)
	var trunk_h := height_m * 0.36
	_add_cone(root, height_m * 0.05, height_m * 0.08, trunk_h, 6, Vector3(0.0, trunk_h * 0.5, 0.0), trunk_mat)
	# 3 stacked rotated faceted origami canopies
	_add_cone(root, height_m * 0.06, height_m * 0.34, height_m * 0.38, 6, Vector3(0.0, trunk_h + height_m * 0.16, 0.0), leaf_a, Vector3(0.0, 15.0, 0.0))
	_add_cone(root, height_m * 0.04, height_m * 0.27, height_m * 0.34, 6, Vector3(0.0, trunk_h + height_m * 0.36, 0.0), leaf_b, Vector3(0.0, 45.0, 0.0))
	_add_cone(root, 0.01, height_m * 0.18, height_m * 0.26, 6, Vector3(0.0, trunk_h + height_m * 0.54, 0.0), leaf_a, Vector3(0.0, 25.0, 0.0))
	return root

static func build_village_carriage(leak: Color) -> Node3D:
	var root := Node3D.new()
	var cab_mat := _paper_mat(Color("#3b5249"), leak, true)
	var trim_mat := _paper_mat(Color("#d9b466"), leak, false)
	var wheel_mat := _paper_mat(Color("#4a3426"), leak, true)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color("#fff2be")
	glow_mat.emission_enabled = true
	glow_mat.emission = Color("#ffd166")
	glow_mat.emission_energy_multiplier = 1.5
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Carriage cabin + curved paper roof + glowing side windows
	_add_box(root, Vector3(0.95, 0.62, 0.66), Vector3(0.0, 0.54, 0.0), cab_mat)
	_add_box(root, Vector3(1.04, 0.08, 0.74), Vector3(0.0, 0.88, 0.0), trim_mat)
	_add_box(root, Vector3(0.42, 0.26, 0.68), Vector3(0.0, 0.58, 0.0), glow_mat, Vector3.ZERO, false)
	# 4 folded wheels
	for sx: float in [-0.36, 0.36]:
		for sz: float in [-0.36, 0.36]:
			_add_cone(root, 0.20, 0.20, 0.05, 8, Vector3(sx, 0.20, sz), wheel_mat, Vector3(90.0, 0.0, 0.0))
	return root

static func build_village_lamp(leak: Color) -> Node3D:
	var root := Node3D.new()
	var iron_mat := _paper_mat(Color("#38312e"), leak, true)
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color("#fff3bd")
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color("#ffc857")
	bulb_mat.emission_energy_multiplier = 2.0
	bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_cone(root, 0.045, 0.09, 0.22, 6, Vector3(0.0, 0.11, 0.0), iron_mat)
	_add_cone(root, 0.028, 0.042, 1.55, 6, Vector3(0.0, 0.98, 0.0), iron_mat)
	_add_box(root, Vector3(0.18, 0.24, 0.18), Vector3(0.0, 1.84, 0.0), bulb_mat, Vector3.ZERO, false)
	_add_cone(root, 0.01, 0.16, 0.14, 4, Vector3(0.0, 2.02, 0.0), iron_mat, Vector3(0.0, 45.0, 0.0))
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
