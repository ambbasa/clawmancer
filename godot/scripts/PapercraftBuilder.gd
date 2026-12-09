class_name PapercraftBuilder
extends RefCounted

static var _card_shader: Shader = null
static var _ground_shader: Shader = null
static var _puppet_tex_cache: Dictionary = {}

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

static func _load_puppet_tex(path: String) -> Texture2D:
	if _puppet_tex_cache.has(path):
		return _puppet_tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		if t != null:
			_puppet_tex_cache[path] = t
			return t
	return null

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
# XIKHAR/PAPERCRAFT SECTION-12 ARTICULATED 3D PRINTED-CARDSTOCK PUPPETS
# Every part is a thick matte die-cut cardstock sheet with T-card profile depth,
# hip/shoulder pivots, zero clipping, and zero bare untextured 3D primitives.
# ============================================================================
static func _add_printed_card(parent: Node3D, tex_front: Texture2D, tex_back: Texture2D, height_m: float, leak: Color, out_mats: Array[ShaderMaterial], pivot_y_ratio: float = 0.5, thickness: float = 0.022, flip_x: bool = false, cast_sh: bool = true, width_scale: float = 1.0) -> Node3D:
	var holder := Node3D.new()
	if tex_front == null:
		parent.add_child(holder)
		return holder
	var aspect := float(maxi(1, tex_front.get_width())) / float(maxi(1, tex_front.get_height()))
	var w_m := height_m * aspect * width_scale
	var qm := QuadMesh.new()
	qm.size = Vector2(w_m, height_m)
	var cy := height_m * (pivot_y_ratio - 0.5)

	# Front printed face
	var mf := MeshInstance3D.new()
	mf.mesh = qm
	var mat_f := make_card_shader_mat(tex_front, leak, Color.WHITE)
	mf.material_override = mat_f
	mf.position = Vector3(0.0, cy, thickness * 0.5)
	if flip_x:
		mf.scale.x = -1.0
	mf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mf)
	out_mats.append(mat_f)

	# Back printed face (dedicated back art if provided, else slightly shaded front)
	var mb := MeshInstance3D.new()
	mb.mesh = qm
	var b_tex := tex_back if tex_back != null else tex_front
	var mat_b := make_card_shader_mat(b_tex, leak, Color("#efe6d8") if tex_back != null else Color("#d8cab4"))
	mb.material_override = mat_b
	mb.position = Vector3(0.0, cy, -thickness * 0.5)
	mb.rotation.y = PI
	if flip_x:
		mb.scale.x = -1.0
	mb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mb)
	out_mats.append(mat_b)

	parent.add_child(holder)
	return holder

static func _add_t_part(parent: Node3D, tex_front: Texture2D, tex_side: Texture2D, tex_back: Texture2D, height_m: float, leak: Color, out_mats: Array[ShaderMaterial], thickness: float = 0.024) -> void:
	# Frontal card (front + back printed)
	_add_printed_card(parent, tex_front, tex_back, height_m, leak, out_mats, 1.0, thickness, false, true)
	# Profile card standing cleanly behind the frontal card (Section 12 T-construction: never slices face!)
	if tex_side != null:
		var side_h := height_m * 0.94
		var side_node := _add_printed_card(parent, tex_side, tex_side, side_h, leak, out_mats, 1.0, thickness * 0.85, false, false)
		side_node.rotation.y = PI * 0.5
		side_node.position = Vector3(0.0, 0.01, -thickness * 0.9 - side_h * 0.16)

static func _resolve_hero_puppet_dir(family: String, unit_id: String, star_tier: int, tier3_id: String) -> Dictionary:
	# Priority: 3★ 3D Laser-Cut Wooden Puzzle -> 2★ Detailed Layered Papercraft -> 1★ Simple Beginner Papercraft
	if star_tier >= 3 and tier3_id != "":
		var d3 := "res://assets/puppets/evo3_%s/" % tier3_id
		if ResourceLoader.exists(d3 + "head_front.png"):
			return {"dir": d3, "key": tier3_id, "tier": 3}
	if star_tier >= 2 and unit_id != "":
		var d2 := "res://assets/puppets/evo2_%s/" % unit_id
		if ResourceLoader.exists(d2 + "head_front.png"):
			return {"dir": d2, "key": unit_id, "tier": 2}
	var fam := family if family in ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"] else "warrior"
	return {"dir": "res://assets/puppets/hero_%s/" % fam, "key": fam, "tier": 1}

static func build_hero_card_puppet(family: String, leak: Color, unit_id: String = "", star_tier: int = 1, tier3_id: String = "") -> Node3D:
	var fam := family if family in ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"] else "warrior"
	var resolved := _resolve_hero_puppet_dir(fam, unit_id, star_tier, tier3_id)
	var dir: String = str(resolved.get("dir", "res://assets/puppets/hero_%s/" % fam))
	var key: String = str(resolved.get("key", fam))
	var visual_tier: int = int(resolved.get("tier", 1))

	var hf := _load_puppet_tex(dir + "head_front.png")
	var hs := _load_puppet_tex(dir + "head_side.png")
	var hb := _load_puppet_tex(dir + "head_back.png")
	var tf := _load_puppet_tex(dir + "torso_front.png")
	var ts := _load_puppet_tex(dir + "torso_side.png")
	var tb := _load_puppet_tex(dir + "torso_back.png")
	var arm_t := _load_puppet_tex(dir + "arm.png")
	var leg_t := _load_puppet_tex(dir + "leg.png")
	var wep_t := _load_puppet_tex(dir + "weapon.png")
	var shd_t := _load_puppet_tex(dir + "shield.png")

	var root := Node3D.new()
	root.name = "OrigamiPuppet"
	root.set_meta("family", fam)
	root.set_meta("puppet_key", key)
	root.set_meta("visual_tier", visual_tier)
	var mats: Array[ShaderMaterial] = []

	var body := Node3D.new()
	body.name = "Body"
	var head := Node3D.new()
	head.name = "Head"
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	var leg_l := Node3D.new()
	leg_l.name = "LegL"
	var leg_r := Node3D.new()
	leg_r.name = "LegR"
	var back_m := Node3D.new()
	back_m.name = "BackMount"

	root.add_child(leg_l)
	root.add_child(leg_r)
	root.add_child(body)
	body.add_child(head)
	body.add_child(arm_l)
	body.add_child(arm_r)
	body.add_child(back_m)

	var is_tank_rig := key in ["clockwork", "iron_chariot", "chrono_knight"]
	var is_horse_rig := key in ["cavalry", "lancer_knight", "sun_cavalier", "dawn_breaker"]
	var is_jet_rig := key in ["archer", "marksman", "sniper_lord", "star_archer"]

	if is_tank_rig:
		# Articulated Wind-Up Tank / Wooden Dreadnought Chariot Rig (flush treads -> hull -> turret -> cannon)
		leg_l.position = Vector3(0.0, 0.14, -0.14)
		_add_printed_card(leg_l, leg_t, leg_t, 0.26, leak, mats, 0.5, 0.022, false, true)
		leg_r.position = Vector3(0.0, 0.14, 0.14)
		_add_printed_card(leg_r, leg_t, leg_t, 0.26, leak, mats, 0.5, 0.022, false, true)

		body.position = Vector3(0.0, 0.17, 0.0)
		_add_printed_card(body, ts, ts, 0.34, leak, mats, 1.0, 0.036, false, true)
		if tf != null:
			var hull_f := _add_printed_card(body, tf, tb, 0.32, leak, mats, 1.0, 0.024, false, false)
			hull_f.rotation.y = PI * 0.5
			hull_f.position = Vector3(0.18, 0.0, 0.0)

		head.position = Vector3(0.0, 0.27, 0.02)
		_add_printed_card(head, hs, hs, 0.30, leak, mats, 1.0, 0.028, false, true)
		if hf != null:
			var tur_f := _add_printed_card(head, hf, hb, 0.28, leak, mats, 1.0, 0.020, false, false)
			tur_f.rotation.y = PI * 0.5
			tur_f.position = Vector3(0.10, 0.0, 0.0)

		if key != "clockwork":
			arm_r.position = Vector3(0.24, 0.42, 0.03)
			_add_printed_card(arm_r, arm_t, arm_t, 0.20, leak, mats, 0.5, 0.020, false, true)

		if wep_t != null:
			back_m.position = Vector3(-0.22, 0.34, -0.02)
			var wkey := _add_printed_card(back_m, wep_t, wep_t, 0.30, leak, mats, 0.5, 0.020, false, true)
			wkey.rotation.z = 0.24
	elif is_jet_rig:
		# Unified Symmetrical Paper-Jet Rig (all 4 match star_archer modular symmetry!)
		body.position = Vector3(0.0, 0.34, 0.0)
		_add_t_part(body, tf, ts, tb, 0.48, leak, mats, 0.024)
		head.position = Vector3(0.0, 0.35, 0.032)
		_add_t_part(head, hf, hs, hb, 0.42, leak, mats, 0.022)
		arm_l.position = Vector3(-0.18, 0.24, -0.01)
		var wl := _add_printed_card(arm_l, arm_t, arm_t, 0.38, leak, mats, 0.5, 0.018, true, true)
		wl.position = Vector3(-0.12, 0.0, 0.0)
		arm_r.position = Vector3(0.18, 0.24, -0.01)
		var wr := _add_printed_card(arm_r, arm_t, arm_t, 0.38, leak, mats, 0.5, 0.018, false, true)
		wr.position = Vector3(0.12, 0.0, 0.0)
		back_m.position = Vector3(0.0, 0.20, -0.12)
		var tail := _add_printed_card(back_m, leg_t, leg_t, 0.30, leak, mats, 0.5, 0.018, false, false)
		tail.rotation.y = PI * 0.5
		if wep_t != null:
			var gun := _add_printed_card(body, wep_t, wep_t, 0.22, leak, mats, 0.5, 0.018, false, false)
			gun.position = Vector3(0.14, 0.14, 0.06)
	elif is_horse_rig:
		# 4-Legged Articulated Origami / Wooden Clockwork Horse Cavalry (seamless neck & saddle lance)
		body.position = Vector3(0.0, 0.36, 0.0)
		_add_printed_card(body, ts, ts, 0.44, leak, mats, 1.0, 0.032, false, true)
		if tf != null:
			var bf := _add_printed_card(body, tf, tb, 0.42, leak, mats, 1.0, 0.020, false, false)
			bf.rotation.y = PI * 0.5
			bf.position = Vector3(0.20, 0.0, 0.0)
		head.position = Vector3(0.10, 0.20, 0.032) if key == "dawn_breaker" else Vector3(0.12, 0.22, 0.032)
		_add_printed_card(head, hs, hs, 0.46, leak, mats, 1.0, 0.024, false, true)
		if hf != null:
			var hfc := _add_printed_card(head, hf, hb, 0.42, leak, mats, 1.0, 0.018, false, false)
			hfc.rotation.y = PI * 0.5
			hfc.position = Vector3(0.08, 0.0, 0.0)
		arm_l.position = Vector3(0.18, 0.06, -0.045)
		_add_printed_card(arm_l, arm_t, arm_t, 0.40, leak, mats, 0.12, 0.018, false, true)
		arm_r.position = Vector3(0.20, 0.06, 0.045)
		_add_printed_card(arm_r, arm_t, arm_t, 0.40, leak, mats, 0.12, 0.018, false, true)
		leg_l.position = Vector3(-0.20, 0.40, -0.045)
		_add_printed_card(leg_l, leg_t, leg_t, 0.40, leak, mats, 0.12, 0.018, false, true)
		leg_r.position = Vector3(-0.18, 0.40, 0.045)
		_add_printed_card(leg_r, leg_t, leg_t, 0.40, leak, mats, 0.12, 0.018, false, true)
		if wep_t != null:
			var lance := _add_printed_card(body, wep_t, wep_t, 0.52, leak, mats, 0.5, 0.018, false, true)
			lance.position = Vector3(0.10, 0.42, 0.055)
			lance.rotation.z = -0.14 if key == "sun_cavalier" else -0.95
	else:
		# Bipedal Articulated Paper-Doll & 3D Wooden-Puzzle Heroes (dynamic texture-width socket locking!)
		var is_mage_fam := fam == "mage"
		var hip_y := 0.18 if is_mage_fam else 0.32
		var leg_h := 0.18 if is_mage_fam else 0.34
		var torso_h := 0.51 if is_mage_fam else 0.46
		var torso_aspect := float(maxi(1, tf.get_width())) / float(maxi(1, tf.get_height())) if tf != null else 0.80
		var torso_w := torso_h * torso_aspect
		var head_h := 0.46 if visual_tier >= 3 else (0.48 if fam != "warrior" else 0.46)
		var sh_mult := 0.44 if key in ["blood_warlord", "celestial_blade", "dragoon", "paladin", "necro_lord", "frost_ranger"] else 0.50
		var shoulder_x := clampf(torso_w * sh_mult, 0.180, 0.235)
		var leg_x := clampf(torso_w * 0.22, 0.075, 0.115)
		var shoulder_y := torso_h * 0.80
		var arm_h := 0.38 if key in ["trapper", "frost_ranger", "tempest_hunter"] else 0.34
		var neck_drop := 0.085 if key in ["tempest_hunter", "night_reaper", "blademaster", "shadowless_sage", "duelist"] else 0.055
		var leg_w_scale := (0.34 / leg_h) if is_mage_fam else 1.0

		# Legs snugly tucked behind torso hem (mages = half-length legs, full original thickness)
		leg_l.position = Vector3(-leg_x, hip_y, -0.032)
		_add_printed_card(leg_l, leg_t, leg_t, leg_h, leak, mats, 0.10, 0.018, true, true, leg_w_scale)
		leg_r.position = Vector3(leg_x, hip_y, -0.032)
		_add_printed_card(leg_r, leg_t, leg_t, leg_h, leak, mats, 0.10, 0.018, false, true, leg_w_scale)

		# Torso T-card
		body.position = Vector3(0.0, hip_y - 0.05, 0.0)
		_add_t_part(body, tf, ts, tb, torso_h, leak, mats, 0.024)

		# Head T-card seated naturally at neckline (zero buried neck!)
		head.position = Vector3(0.0, torso_h - neck_drop, 0.034)
		_add_t_part(head, hf, hs, hb, head_h, leak, mats, 0.022)

		# arm.png is Character's LEFT arm (shoulder TOP-LEFT, Viewer's RIGHT):
		# Viewer's LEFT (-shoulder_x = Character's RIGHT) -> flip_x = true; Viewer's RIGHT (+shoulder_x = Character's LEFT) -> flip_x = false
		arm_l.position = Vector3(-shoulder_x, shoulder_y, 0.034)
		_add_printed_card(arm_l, arm_t, arm_t, arm_h, leak, mats, 0.14, 0.018, true, true)
		arm_r.position = Vector3(shoulder_x, shoulder_y, 0.034)
		_add_printed_card(arm_r, arm_t, arm_t, arm_h, leak, mats, 0.14, 0.018, false, true)

		# Weapon locked directly into right hand (except celestial_blade golden halo on back)
		if wep_t != null:
			if key == "celestial_blade":
				back_m.position = Vector3(0.0, torso_h * 0.72, -0.10)
				_add_printed_card(back_m, wep_t, wep_t, 0.62, leak, mats, 0.5, 0.020, false, true)
			elif fam == "spearman":
				var sp_h := 0.54 if visual_tier >= 2 else 0.50
				var sp := _add_printed_card(arm_r, wep_t, wep_t, sp_h, leak, mats, 0.68, 0.018, false, true)
				sp.position = Vector3(0.08, -0.22, 0.028)
				sp.rotation.z = -0.16
			elif fam == "mage":
				var wand := _add_printed_card(arm_r, wep_t, wep_t, 0.52, leak, mats, 0.68, 0.018, false, true)
				wand.position = Vector3(0.08, -0.20, 0.028)
				wand.rotation.z = -0.18
			elif fam == "duelist":
				var sc := _add_printed_card(arm_r, wep_t, wep_t, 0.50, leak, mats, 0.68, 0.018, false, true)
				sc.position = Vector3(0.07, -0.22, 0.028)
				sc.rotation.z = -0.20
			else:
				var sw := _add_printed_card(arm_r, wep_t, wep_t, 0.50, leak, mats, 0.64, 0.018, false, true)
				sw.position = Vector3(0.07, -0.22, 0.028)
				sw.rotation.z = -0.18

		if shd_t != null:
			if fam == "warrior" or key in ["iron_bastion", "tempest_hunter"]:
				var shd := _add_printed_card(arm_l, shd_t, shd_t, 0.42, leak, mats, 0.5, 0.022, false, true)
				shd.position = Vector3(-0.08, -0.20, 0.034)
			elif fam == "duelist":
				back_m.position = Vector3(0.0, torso_h * 0.62, -0.12)
				_add_printed_card(back_m, shd_t, shd_t, 0.46, leak, mats, 0.5, 0.018, false, true)

	var tier_sc := 1.12 if visual_tier == 1 else (1.18 if visual_tier == 2 else 1.24)
	root.scale = Vector3.ONE * tier_sc
	root.set_meta("puppet_mats", mats)
	return root

static func build_enemy_card_puppet(enemy_type: String, is_boss: bool, leak: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "OrigamiPuppet"
	var et := enemy_type
	if et == "" or et == "boss":
		et = "red_stamp" if is_boss else "dust"
	root.set_meta("family", et)
	var mats: Array[ShaderMaterial] = []

	var body := Node3D.new()
	body.name = "Body"
	var head := Node3D.new()
	head.name = "Head"
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	var leg_l := Node3D.new()
	leg_l.name = "LegL"
	var leg_r := Node3D.new()
	leg_r.name = "LegR"
	var back_m := Node3D.new()
	back_m.name = "BackMount"

	root.add_child(leg_l)
	root.add_child(leg_r)
	root.add_child(body)
	body.add_child(head)
	body.add_child(arm_l)
	body.add_child(arm_r)
	body.add_child(back_m)

	if et == "shred_roller":
		# Full 9-part Giant Paper-Shredder Boss Mech!
		var dir := "res://assets/puppets/boss_shred_roller/"
		var hf := _load_puppet_tex(dir + "head_front.png")
		var hs := _load_puppet_tex(dir + "head_side.png")
		var hb := _load_puppet_tex(dir + "head_back.png")
		var tf := _load_puppet_tex(dir + "torso_front.png")
		var ts := _load_puppet_tex(dir + "torso_side.png")
		var tb := _load_puppet_tex(dir + "torso_back.png")
		var arm_t := _load_puppet_tex(dir + "arm.png")
		var leg_t := _load_puppet_tex(dir + "leg.png")
		var shd_t := _load_puppet_tex(dir + "weapon.png")

		leg_l.position = Vector3(-0.18, 0.40, -0.036)
		_add_printed_card(leg_l, leg_t, leg_t, 0.42, leak, mats, 0.10, 0.024, true, true)
		leg_r.position = Vector3(0.18, 0.40, -0.036)
		_add_printed_card(leg_r, leg_t, leg_t, 0.42, leak, mats, 0.10, 0.024, false, true)
		body.position = Vector3(0.0, 0.36, 0.0)
		_add_t_part(body, tf, ts, tb, 0.56, leak, mats, 0.030)
		head.position = Vector3(0.0, 0.52, 0.042)
		_add_t_part(head, hf, hs, hb, 0.48, leak, mats, 0.026)
		arm_l.position = Vector3(-0.34, 0.44, 0.040)
		_add_printed_card(arm_l, arm_t, arm_t, 0.48, leak, mats, 0.14, 0.022, true, true)
		if shd_t != null:
			var shd := _add_printed_card(arm_l, shd_t, shd_t, 0.52, leak, mats, 0.5, 0.024, false, true)
			shd.position = Vector3(-0.12, -0.20, 0.036)
		arm_r.position = Vector3(0.34, 0.44, 0.044)
		_add_printed_card(arm_r, arm_t, arm_t, 0.50, leak, mats, 0.14, 0.022, false, true)
	else:
		# 3-part Articulated Stationery Enemies: dust, mold, screw, vac, collector, red_stamp
		var safe_et := et if et in ["dust", "mold", "screw", "vac", "collector", "red_stamp"] else "dust"
		var dir := "res://assets/puppets/enemy_%s/" % safe_et
		var f_tex := _load_puppet_tex(dir + "front.png")
		var s_tex := _load_puppet_tex(dir + "side.png")
		var l_tex := _load_puppet_tex(dir + "limb.png")

		var body_h := 0.92 if safe_et == "red_stamp" else (0.78 if safe_et in ["vac", "collector"] else 0.72)
		body.position = Vector3(0.0, 0.02, 0.0)
		_add_t_part(body, f_tex, s_tex, f_tex, body_h, leak, mats, 0.026)

		var sx := 0.34 if safe_et in ["vac", "red_stamp"] else 0.27
		var sy := body_h * 0.56
		if safe_et == "collector":
			# Bulldog clip has wire-handle wings on BackMount!
			back_m.position = Vector3(0.0, body_h * 0.78, -0.09)
			_add_printed_card(back_m, l_tex, l_tex, 0.54, leak, mats, 0.5, 0.018, false, true)
		else:
			var limb_h := 0.48 if safe_et in ["vac", "red_stamp"] else 0.40
			arm_l.position = Vector3(-sx, sy, 0.034)
			_add_printed_card(arm_l, l_tex, l_tex, limb_h, leak, mats, 0.18, 0.018, true, true)
			arm_r.position = Vector3(sx, sy, 0.038)
			_add_printed_card(arm_r, l_tex, l_tex, limb_h, leak, mats, 0.18, 0.018, false, true)

	root.scale = Vector3.ONE * 1.14
	root.set_meta("puppet_mats", mats)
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
