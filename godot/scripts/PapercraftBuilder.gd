class_name PapercraftBuilder
extends RefCounted

const USER_POSE_DELTAS: Dictionary = {
	"warrior": {"arm_l": {"x": 83, "y": 141, "dx": 1, "dy": -4}, "arm_r": {"x": 174, "y": 141, "dx": -1, "dy": -4}, "head": {"x": 128, "y": 76, "dx": 0, "dy": -4}, "weapon": {"x": 47, "y": 146, "dx": -146, "dy": -17, "rot": 39}, "shield": {"x": 196, "y": 162, "dx": 130, "dy": -5, "rot": -11}},
	"paladin": {"arm_l": {"x": 95, "y": 145, "dx": 6, "dy": 0, "rot": -30}, "arm_r": {"x": 161, "y": 145, "dx": -6, "dy": 0, "rot": 30}, "weapon": {"x": 110, "y": 146, "dx": -63, "dy": -17, "rot": -36}, "shield": {"x": 163, "y": 172, "dx": 77, "dy": 5}},
	"seraph_guard": {"leg_l": {"x": 114, "y": 199, "dx": 4, "dy": -4}, "leg_r": {"x": 143, "y": 199, "dx": -4, "dy": -4}, "arm_l": {"x": 90, "y": 148, "dx": 3, "dy": 3, "rot": -15}, "arm_r": {"x": 166, "y": 148, "dx": -3, "dy": 3, "rot": 15}, "head": {"x": 128, "y": 76, "dx": 0, "dy": -4}, "weapon": {"x": 91, "y": 166, "dx": -95, "dy": 2, "rot": 9}},
	"veil_judge": {"arm_l": {"x": 89, "y": 145, "dx": 2, "dy": 0, "rot": -15}, "arm_r": {"x": 168, "y": 145, "dx": -2, "dy": 0, "rot": 15}, "head": {"x": 128, "y": 77, "dx": 0, "dy": -5}, "weapon": {"x": 117, "y": 144, "dx": -64, "dy": -4, "rot": -40}},
	"berserker": {"arm_l": {"x": 97, "y": 147, "dx": 5, "dy": 2, "rot": -30}, "arm_r": {"x": 159, "y": 147, "dx": -5, "dy": 2, "rot": 30}, "weapon": {"x": 129, "y": 161, "dx": -45, "dy": 13, "rot": -70}},
	"blood_warlord": {"arm_l": {"x": 84, "y": 150, "dx": 5, "dy": 5}, "arm_r": {"x": 172, "y": 150, "dx": -5, "dy": 5}, "weapon": {"x": 121, "y": 154, "dx": -66, "dy": 6, "rot": -55}},
	"doom_reaver": {"arm_l": {"x": 94, "y": 145, "dx": 6, "dy": 0}, "arm_r": {"x": 162, "y": 145, "dx": -6, "dy": 0}, "weapon": {"x": 120, "y": 150, "dx": -60, "dy": -2, "rot": -40}},
	"archer": {"leg": {"x": 128, "y": 199, "dx": 0, "dy": 27}, "arm_r": {"x": 187, "y": 165, "dx": -2, "dy": 16}, "arm_l": {"x": 70, "y": 165, "dx": 4, "dy": 16}, "torso": {"x": 128, "y": 158, "dx": 0, "dy": 10}, "head": {"x": 128, "y": 98, "dx": 0, "dy": 5}, "weapon": {"x": 180, "y": 160, "dx": 26, "dy": -14}},
	"marksman": {"leg": {"x": 128, "y": 181, "dx": 0, "dy": 9}, "weapon": {"x": 175, "y": 121, "dx": 21, "dy": -53}},
	"sniper_lord": {"leg": {"x": 128, "y": 179, "dx": 0, "dy": 7}, "arm_r": {"x": 180, "y": 149, "dx": -8, "dy": 0}, "arm_l": {"x": 76, "y": 149, "dx": 8, "dy": 0}, "weapon": {"x": 172, "y": 126, "dx": 18, "dy": -48}},
	"star_archer": {"leg": {"x": 128, "y": 196, "dx": 0, "dy": 24}, "arm_r": {"x": 183, "y": 165, "dx": -18, "dy": 16}, "arm_l": {"x": 73, "y": 165, "dx": 18, "dy": 16}, "torso": {"x": 128, "y": 152, "dx": 0, "dy": 4}, "weapon": {"x": 168, "y": 139, "dx": 14, "dy": -35}},
	"trapper": {"arm_l": {"x": 70, "y": 154, "dx": -1, "dy": 6}, "arm_r": {"x": 189, "y": 154, "dx": 3, "dy": 6}, "weapon": {"x": 49, "y": 174, "dx": -151, "dy": 3, "rot": 9}},
	"frost_ranger": {"leg_l": {"x": 114, "y": 202, "dx": 6, "dy": -1}, "leg_r": {"x": 143, "y": 202, "dx": -6, "dy": -1}, "arm_l": {"x": 93, "y": 157, "dx": 13, "dy": 9}, "arm_r": {"x": 164, "y": 157, "dx": -11, "dy": 9}, "weapon": {"x": 86, "y": 141, "dx": -102, "dy": -31, "rot": 69}},
	"tempest_hunter": {"arm_l": {"x": 95, "y": 159, "dx": 8, "dy": 11}, "arm_r": {"x": 161, "y": 159, "dx": -8, "dy": 11}, "head": {"x": 128, "y": 89, "dx": 0, "dy": 2}, "weapon": {"x": 162, "y": 172, "dx": -11, "dy": 1, "rot": 174}, "shield": {"x": 181, "y": 177, "dx": 97, "dy": 5, "rot": -105}},
	"spearman": {"arm_l": {"x": 80, "y": 147, "dx": -1, "dy": 2}, "arm_r": {"x": 176, "y": 147, "dx": 1, "dy": 2}, "head": {"x": 128, "y": 74, "dx": 0, "dy": -6}, "weapon": {"x": 60, "y": 146, "dx": -134, "dy": -2, "rot": 50}},
	"dragoon": {"arm_l": {"x": 94, "y": 148, "dx": 8, "dy": 3, "rot": -15}, "arm_r": {"x": 162, "y": 148, "dx": -8, "dy": 3, "rot": 15}, "weapon": {"x": 124, "y": 148, "dx": -52, "dy": 1, "rot": -40}},
	"sky_dragoon": {"arm_l": {"x": 92, "y": 146, "dx": 6, "dy": 1}, "arm_r": {"x": 164, "y": 146, "dx": -6, "dy": 1}, "weapon": {"x": 127, "y": 156, "dx": -49, "dy": 9, "rot": -55}},
	"inferno_lancer": {"arm_l": {"x": 97, "y": 143, "dx": 0, "dy": -2}, "arm_r": {"x": 159, "y": 143, "dx": 0, "dy": -2}, "weapon": {"x": 127, "y": 134, "dx": -38, "dy": -14, "rot": -40}},
	"sentinel": {"arm_l": {"x": 86, "y": 145, "dx": -9, "dy": 0, "rot": -45}, "arm_r": {"x": 170, "y": 145, "dx": 9, "dy": 0, "rot": 45}, "head": {"x": 128, "y": 94, "dx": 0, "dy": 14}, "weapon": {"x": 117, "y": 166, "dx": -52, "dy": 19, "rot": -85}},
	"glacier_warden": {"arm_l": {"x": 92, "y": 150, "dx": 8, "dy": 5}, "arm_r": {"x": 164, "y": 150, "dx": -8, "dy": 5}, "weapon": {"x": 129, "y": 148, "dx": -54, "dy": 0, "rot": -40}},
	"iron_bastion": {"arm_l": {"x": 88, "y": 148, "dx": 2, "dy": 3, "rot": -15}, "arm_r": {"x": 168, "y": 148, "dx": -2, "dy": 3, "rot": 15}, "weapon": {"x": 151, "y": 151, "dx": -22, "dy": -12, "rot": 39}, "shield": {"x": 91, "y": 175, "dx": 8, "dy": 8}},
	"mage": {"arm_l": {"x": 87, "y": 160, "dx": 16, "dy": 6}, "arm_r": {"x": 168, "y": 160, "dx": -16, "dy": 6}, "weapon": {"x": 212, "y": 155, "dx": 12, "dy": -1, "rot": -40}},
	"necromancer": {"arm_l": {"x": 98, "y": 163, "dx": -1, "dy": 9, "rot": -30}, "arm_r": {"x": 157, "y": 163, "dx": 1, "dy": 9, "rot": 30}, "head": {"x": 128, "y": 91, "dx": 0, "dy": 7}, "weapon": {"x": 123, "y": 160, "dx": -38, "dy": 4, "rot": -40}},
	"necro_lord": {"leg_l": {"x": 115, "y": 208, "dx": 9, "dy": 0}, "leg_r": {"x": 142, "y": 208, "dx": -9, "dy": 0}, "arm_l": {"x": 88, "y": 167, "dx": 11, "dy": 13, "rot": -15}, "arm_r": {"x": 168, "y": 167, "dx": -11, "dy": 13, "rot": 15}, "weapon": {"x": 136, "y": 180, "dx": -56, "dy": 19, "rot": 110}},
	"lich_king": {"leg_l": {"x": 113, "y": 208, "dx": 7, "dy": 0}, "leg_r": {"x": 145, "y": 208, "dx": -5, "dy": 0}, "arm_l": {"x": 90, "y": 156, "dx": 7, "dy": 2}, "arm_r": {"x": 166, "y": 156, "dx": -7, "dy": 2}, "head": {"x": 128, "y": 88, "dx": 0, "dy": -2}, "weapon": {"x": 118, "y": 158, "dx": -62, "dy": 2, "rot": -40}},
	"cavalry": {"head": {"x": 177, "y": 119, "dx": 1, "dy": 9}, "weapon": {"x": 196, "y": 165, "dx": 60, "dy": 53, "rot": -73}},
	"lancer_knight": {"torso": {"x": 117, "y": 172, "dx": 3, "dy": 24}, "head": {"x": 170, "y": 128, "dx": -10, "dy": 29}, "weapon": {"x": 191, "y": 178, "dx": 55, "dy": 66, "rot": -73}},
	"sun_cavalier": {"head": {"x": 174, "y": 108, "dx": -15, "dy": -5}, "weapon": {"x": 190, "y": 155, "dx": 56, "dy": 41, "rot": -36}},
	"dawn_breaker": {"head": {"x": 168, "y": 105, "dx": -15, "dy": -4}, "weapon": {"x": 195, "y": 161, "dx": 59, "dy": 49, "rot": -73}},
	"clockwork": {"torso": {"x": 121, "y": 175, "dx": 1, "dy": 4}, "head": {"x": 138, "y": 124, "dx": 14, "dy": -9}},
	"duelist": {"arm_l": {"x": 90, "y": 150, "dx": 6, "dy": 5}, "arm_r": {"x": 166, "y": 150, "dx": -6, "dy": 5}, "head": {"x": 128, "y": 77, "dx": 0, "dy": -7}, "weapon": {"x": 56, "y": 154, "dx": -134, "dy": 6, "rot": -130}},
	"assassin": {"arm_l": {"x": 91, "y": 150, "dx": -2, "dy": 5, "rot": -30}, "arm_r": {"x": 165, "y": 150, "dx": 2, "dy": 5, "rot": 30}, "head": {"x": 128, "y": 88, "dx": 0, "dy": 8}, "weapon": {"x": 102, "y": 146, "dx": -70, "dy": -6}},
	"phantom_blade": {"arm_l": {"x": 90, "y": 149, "dx": -1, "dy": 4, "rot": -15}, "arm_r": {"x": 166, "y": 149, "dx": 1, "dy": 4, "rot": 15}, "weapon": {"x": 97, "y": 151, "dx": -80, "dy": -1}},
	"night_reaper": {"torso": {"x": 128, "y": 144, "dx": 0, "dy": -4}, "arm_l": {"x": 90, "y": 147, "dx": 3, "dy": 2, "rot": -15}, "arm_r": {"x": 166, "y": 147, "dx": -3, "dy": 2, "rot": 15}, "weapon": {"x": 99, "y": 160, "dx": -83, "dy": 8, "rot": 35}},
	"blademaster": {"arm_l": {"x": 100, "y": 164, "dx": -2, "dy": 19, "rot": -30}, "arm_r": {"x": 156, "y": 164, "dx": 2, "dy": 19, "rot": 30}, "head": {"x": 128, "y": 103, "dx": 0, "dy": 19}, "weapon": {"x": 120, "y": 165, "dx": -40, "dy": 18, "rot": -40}},
	"shadowless_sage": {"arm_l": {"x": 93, "y": 144, "dx": 1, "dy": -1, "rot": -15}, "arm_r": {"x": 163, "y": 144, "dx": -1, "dy": -1, "rot": 15}, "weapon": {"x": 120, "y": 142, "dx": -51, "dy": -5, "rot": -40}},
	"celestial_blade": {"leg_l": {"x": 113, "y": 197, "dx": 0, "dy": -6}, "leg_r": {"x": 144, "y": 197, "dx": 0, "dy": -6}, "arm_l": {"x": 92, "y": 147, "dx": 17, "dy": 2}, "arm_r": {"x": 164, "y": 147, "dx": -17, "dy": 2}, "head": {"x": 128, "y": 84, "dx": 0, "dy": 4}},
	"meteor_sage": {"leg_l": {"x": 112, "y": 205, "dx": 5, "dy": -3}, "leg_r": {"x": 145, "y": 205, "dx": -5, "dy": -3}, "arm_l": {"x": 90, "y": 153, "dx": 8, "dy": -1}, "arm_r": {"x": 166, "y": 153, "dx": -8, "dy": -1}, "head": {"x": 128, "y": 85, "dx": 0, "dy": -5}, "weapon": {"x": 121, "y": 149, "dx": -62, "dy": -8, "rot": -40}},
	"solar_archmage": {"leg_l": {"x": 113, "y": 207, "dx": 6, "dy": -1}, "leg_r": {"x": 144, "y": 207, "dx": -6, "dy": -1}, "arm_l": {"x": 90, "y": 160, "dx": 8, "dy": 6}, "arm_r": {"x": 167, "y": 160, "dx": -8, "dy": 6}, "head": {"x": 128, "y": 81, "dx": 0, "dy": -7}, "weapon": {"x": 122, "y": 156, "dx": -63, "dy": -1, "rot": -40}},
	"pyromancer": {"leg_l": {"x": 107, "y": 210, "dx": 3, "dy": 2}, "leg_r": {"x": 150, "y": 210, "dx": -3, "dy": 2}, "arm_l": {"x": 83, "y": 158, "dx": 10, "dy": 4}, "arm_r": {"x": 175, "y": 158, "dx": -8, "dy": 4}, "head": {"x": 128, "y": 84, "dx": 0, "dy": -4}, "weapon": {"x": 43, "y": 153, "dx": -158, "dy": -3, "rot": 35}},
}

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
		tail.rotation.y = 0.0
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

	# Apply user hand-tuned 2D-board pose overrides (40 units) into 3D puppet coordinates
	if USER_POSE_DELTAS.has(key):
		var ov: Dictionary = USER_POSE_DELTAS[key]
		var px_to_m := 0.0058
		if ov.has("torso"):
			var td: Dictionary = ov["torso"]
			body.position += Vector3(float(td["dx"]) * px_to_m, -float(td["dy"]) * px_to_m, 0.0)
		if ov.has("head"):
			var hd: Dictionary = ov["head"]
			head.position += Vector3(float(hd["dx"]) * px_to_m, -float(hd["dy"]) * px_to_m, 0.0)
		if ov.has("leg_l"):
			var ld: Dictionary = ov["leg_l"]
			leg_l.position += Vector3(float(ld["dx"]) * px_to_m, -float(ld["dy"]) * px_to_m, 0.0)
		if ov.has("leg_r"):
			var rd: Dictionary = ov["leg_r"]
			leg_r.position += Vector3(float(rd["dx"]) * px_to_m, -float(rd["dy"]) * px_to_m, 0.0)
		if ov.has("leg") and is_jet_rig:
			var jd: Dictionary = ov["leg"]
			back_m.position += Vector3(float(jd["dx"]) * px_to_m, -float(jd["dy"]) * px_to_m, 0.0)
		if ov.has("arm_l"):
			var al: Dictionary = ov["arm_l"]
			arm_l.position += Vector3(float(al["dx"]) * px_to_m, -float(al["dy"]) * px_to_m, 0.0)
			if al.has("rot"):
				arm_l.rotation.z = deg_to_rad(float(al["rot"]))
		if ov.has("arm_r"):
			var ar: Dictionary = ov["arm_r"]
			arm_r.position += Vector3(float(ar["dx"]) * px_to_m, -float(ar["dy"]) * px_to_m, 0.0)
			if ar.has("rot"):
				arm_r.rotation.z = deg_to_rad(float(ar["rot"]))
		if ov.has("weapon") and key != "celestial_blade":
			var wd: Dictionary = ov["weapon"]
			var wx_m := (float(wd["x"]) - 128.0) * px_to_m
			var wy_m := (148.0 - float(wd["y"])) * px_to_m
			for ch in arm_r.get_children():
				if ch is Node3D and ch.position.z > 0.02 and not is_jet_rig and not is_horse_rig and not is_tank_rig:
					var ch3 := ch as Node3D
					var target_arm := arm_l if float(wd["x"]) < 128.0 else arm_r
					if target_arm != arm_r:
						arm_r.remove_child(ch3)
						target_arm.add_child(ch3)
					ch3.position = Vector3(wx_m - target_arm.position.x, wy_m - target_arm.position.y + 0.16, 0.036)
					if wd.has("rot"):
						ch3.rotation.z = deg_to_rad(float(wd["rot"]))
					break
		if ov.has("shield") and not is_jet_rig and not is_horse_rig and not is_tank_rig:
			var sd: Dictionary = ov["shield"]
			var sx_m := (float(sd["x"]) - 128.0) * px_to_m
			var sy_m := (148.0 - float(sd["y"])) * px_to_m
			for ch in arm_l.get_children():
				if ch is Node3D and ch.position.z > 0.03:
					var ch3 := ch as Node3D
					var target_s_arm := arm_r if float(sd["x"]) >= 128.0 else arm_l
					if target_s_arm != arm_l:
						arm_l.remove_child(ch3)
						target_s_arm.add_child(ch3)
					ch3.position = Vector3(sx_m - target_s_arm.position.x, sy_m - target_s_arm.position.y + 0.16, 0.038)
					if sd.has("rot"):
						ch3.rotation.z = deg_to_rad(float(sd["rot"]))
					break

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
