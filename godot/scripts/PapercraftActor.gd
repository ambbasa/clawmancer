class_name PapercraftActor
extends RefCounted

static func _make_net_mat(tex: Texture2D, leak: Color, tint: Color = Color.WHITE) -> ShaderMaterial:
	var sm := PapercraftBuilder.make_ground_shader_mat(tex, Vector2.ONE, leak)
	sm.set_shader_parameter("wrap_amount", 0.44)
	sm.set_shader_parameter("tint_color", Color(tint.r * 1.18, tint.g * 1.14, tint.b * 1.08, tint.a))
	return sm

static func _make_net_box(size: Vector3, tex: Texture2D, leak: Color, tint: Color = Color.WHITE, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PapercraftStructures.make_net_box_mesh(size)
	mi.material_override = _make_net_mat(tex, leak, tint)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _make_tapered_box(bot: Vector2, top: Vector2, h: float, tex: Texture2D, leak: Color, tint: Color = Color.WHITE, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PapercraftStructures.make_tapered_net_box_mesh(bot, top, h)
	mi.material_override = _make_net_mat(tex, leak, tint)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _make_mesh_node(mesh: Mesh, tex: Texture2D, leak: Color, tint: Color = Color.WHITE, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _make_net_mat(tex, leak, tint)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _resolve_helm_style(visual_id: String, family: String) -> String:
	match visual_id:
		"archer", "trapper", "star_archer", "frost_ranger", "tempest_hunter", "assassin", "phantom_blade", "night_reaper", "veil_judge", "necro_lord":
			return "hood"
		"dragoon", "sky_dragoon", "inferno_lancer":
			return "dragon"
		"doom_reaver", "necromancer", "lich_king":
			return "skull"
		"shadowless_sage":
			return "kasa"
		"sentinel", "glacier_warden", "iron_bastion":
			return "turret"
		"marksman", "sniper_lord", "duelist", "blademaster", "celestial_blade":
			return "jet"
		"mage", "pyromancer", "solar_archmage", "meteor_sage":
			return "wizard"
		_:
			if family == "mage":
				return "wizard"
			elif family == "archer":
				return "hood"
			elif family == "duelist":
				return "jet"
			return "knight"

static func _make_wedge(size: Vector3, tex: Texture2D, leak: Color, tint: Color = Color.WHITE, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PapercraftStructures.make_folded_wedge_mesh(size)
	mi.material_override = _make_net_mat(tex, leak, tint)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _net_or_fallback(unit_id: String, part: String, family: String, base_unit_id: String = "") -> Texture2D:
	var p1 := AssetPaths.resolve("nets/%s_%s.png" % [unit_id, part])
	if ResourceLoader.exists(p1):
		return PapercraftStructures.get_net_tex("%s_%s.png" % [unit_id, part])
	if base_unit_id != "" and base_unit_id != unit_id:
		var p2 := AssetPaths.resolve("nets/%s_%s.png" % [base_unit_id, part])
		if ResourceLoader.exists(p2):
			return PapercraftStructures.get_net_tex("%s_%s.png" % [base_unit_id, part])
	return PapercraftStructures.get_net_tex("%s_%s.png" % [family, part])

static func build_actor(_tex: Texture2D, scale_val: float, star_tier: int, unit_id: String, _tier3_id: String, leak: Color, fold_ratio: float, fold_patches: Array, show_pedestal: bool = false) -> Node3D:
	var root := Node3D.new()

	# Soft warm-umber contact shadow on the paper page
	var sh := PapercraftStructures.make_soft_contact_shadow(0.42 if star_tier >= 3 else 0.36)
	sh.position.y = 0.008
	root.add_child(sh)

	# Subtle thin matte paper-brass / sage-teal ring collar (replaces loud yellow solid disc)
	if star_tier >= 2 or (fold_ratio >= 0.80 and star_tier < 3):
		var ring_m := MeshInstance3D.new()
		var tm := TorusMesh.new()
		var rad := 0.33 if star_tier >= 3 else (0.30 if star_tier == 2 else 0.29)
		tm.inner_radius = rad - 0.032
		tm.outer_radius = rad
		tm.rings = 16
		tm.ring_segments = 6
		ring_m.mesh = tm
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color("#c89f52") if (star_tier >= 3 or fold_ratio >= 0.80) else Color("#5e8a84")
		rmat.roughness = 0.92
		rmat.metallic = 0.0
		rmat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		rmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		ring_m.material_override = rmat
		ring_m.position.y = 0.010
		ring_m.scale = Vector3(1.0, 0.35, 1.0)
		ring_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring_m)

	var hinge := Node3D.new()
	hinge.name = "Hinge"

	if unit_id.begins_with("enemy:") or unit_id.begins_with("boss:"):
		_build_enemy_origami(hinge, unit_id, leak)
	else:
		_build_hero_origami(hinge, unit_id if unit_id != "" else "warrior", _tier3_id, star_tier, leak, fold_ratio, fold_patches, show_pedestal)

	var all_mats: Array[ShaderMaterial] = []
	PapercraftBuilder.collect_paper_mats(hinge, all_mats)
	hinge.set_meta("cutout_mats", all_mats)
	if hinge.has_meta("model_root"):
		var mr := hinge.get_meta("model_root") as Node3D
		if mr != null:
			var sp := mr.find_child("SpinProp", true, false)
			if sp != null:
				hinge.set_meta("spin_prop", sp)
			var gw := mr.find_child("GoldWings", true, false)
			if gw != null:
				hinge.set_meta("gold_wings", gw)
	root.add_child(hinge)
	root.scale = Vector3.ONE * (scale_val * 1.15 * (1.0 + clampf(fold_ratio, 0.0, 1.0) * 0.08))
	return root


static var _glb_part_cache: Dictionary = {}
static var _glb_exists_cache: Dictionary = {}

# Family-level default mount presets for 6-part GLB weapon/shield assembly
const FAMILY_MOUNT_PRESETS: Dictionary = {
	"warrior": {
		"weapon": {"scale": 0.52, "pos": Vector3(0.03, -0.32, 0.10), "rot": Vector3(0.72, 0.14, -0.14)},
		"shield": {"attach": "arm_l", "scale": 0.42, "pos": Vector3(-0.06, -0.35, 0.12), "rot": Vector3(0.07, -0.42, 0.06)},
	},
	"archer": {
		"weapon": {"scale": 0.52, "pos": Vector3(0.02, -0.30, 0.15), "rot": Vector3(0.18, 0.10, -0.08)},
		"shield": {"attach": "torso", "scale": 0.42, "pos": Vector3(0.0, 0.08, -0.17), "rot": Vector3(0.0, 0.0, 0.18)},
	},
	"spearman": {
		"weapon": {"scale": 0.64, "pos": Vector3(0.04, -0.30, 0.11), "rot": Vector3(0.85, 0.12, -0.10)},
		"shield": {"attach": "arm_l", "scale": 0.40, "pos": Vector3(-0.06, -0.35, 0.12), "rot": Vector3(0.07, -0.40, 0.06)},
	},
	"mage": {
		"weapon": {"scale": 0.58, "pos": Vector3(0.04, -0.30, 0.11), "rot": Vector3(0.28, 0.10, -0.08)},
		"shield": {"attach": "arm_l", "scale": 0.36, "pos": Vector3(-0.06, -0.32, 0.14), "rot": Vector3(0.12, -0.25, 0.05)},
	},
	"cavalry": {
		"weapon": {"scale": 0.66, "pos": Vector3(0.04, -0.30, 0.12), "rot": Vector3(1.00, 0.12, -0.10)},
		"shield": {"attach": "arm_l", "scale": 0.40, "pos": Vector3(-0.06, -0.35, 0.12), "rot": Vector3(0.08, -0.42, 0.06)},
	},
	"duelist": {
		"weapon": {"scale": 0.48, "pos": Vector3(0.03, -0.32, 0.11), "rot": Vector3(0.88, 0.15, -0.15)},
		"shield": {"attach": "arm_l", "scale": 0.44, "pos": Vector3(-0.04, -0.32, 0.11), "rot": Vector3(0.88, -0.15, 0.15)},
	},
}

# Per-unit overrides where the 6th part (shield.glb) is a back wing, cape, or companion
const UNIT_MOUNT_OVERRIDES: Dictionary = {
	"trapper": {"shield": {"attach": "torso", "scale": 0.32, "pos": Vector3(-0.34, 0.42, -0.04), "rot": Vector3.ZERO}},
	"dragoon": {"shield": {"attach": "torso", "scale": 0.46, "pos": Vector3(0.0, 0.08, -0.17), "rot": Vector3.ZERO}},
	"sky_dragoon": {"shield": {"attach": "torso", "scale": 0.50, "pos": Vector3(0.0, 0.08, -0.17), "rot": Vector3.ZERO}},
	"inferno_lancer": {"shield": {"attach": "torso", "scale": 0.48, "pos": Vector3(0.0, 0.08, -0.17), "rot": Vector3.ZERO}},
	"necro_lord": {"shield": {"attach": "torso", "scale": 0.34, "pos": Vector3(-0.32, 0.38, -0.05), "rot": Vector3.ZERO}},
}

static func _has_glb_part(pack_dir: String, part_name: String) -> bool:
	var path := AssetPaths.resolve("parts3d/%s/%s.glb" % [pack_dir, part_name])
	if _glb_part_cache.has(path):
		return true
	if _glb_exists_cache.has(path):
		return bool(_glb_exists_cache[path])
	var ex := ResourceLoader.exists(path)
	_glb_exists_cache[path] = ex
	return ex

static func preload_unit_glbs(pack_dir: String) -> void:
	if pack_dir == "":
		return
	if TOY_2MV_HERO_UNITS.has(pack_dir):
		var cfg: Dictionary = TOY_2MV_HERO_UNITS[pack_dir]
		for k: String in ["body", "weapon", "offhand"]:
			var nm := str(cfg.get(k, ""))
			if nm != "":
				var p2 := AssetPaths.resolve_character(nm)
				if not _glb_part_cache.has(p2) and ResourceLoader.exists(p2):
					_glb_part_cache[p2] = ResourceLoader.load(p2) as PackedScene
		return
	if not _has_glb_part(pack_dir, "head"):
		return
	for part_name: String in ["head", "torso", "arm", "leg", "arm_l", "arm_r", "leg_l", "leg_r", "weapon", "shield", "offhand", "mount", "wings", "cape", "jetpack", "accessory"]:
		var path := AssetPaths.resolve("parts3d/%s/%s.glb" % [pack_dir, part_name])
		if not _glb_part_cache.has(path) and _has_glb_part(pack_dir, part_name):
			_glb_part_cache[path] = ResourceLoader.load(path) as PackedScene

static func preload_units_from_dicts(list_a: Array, list_b: Array = []) -> void:
	var seen: Dictionary = {}
	for arr: Array in [list_a, list_b]:
		for item in arr:
			if item is Dictionary:
				var uid := str(item.get("id", ""))
				var t3 := str(item.get("tier3_id", ""))
				if uid != "" and not seen.has(uid):
					seen[uid] = true
					preload_unit_glbs(uid)
				if t3 != "" and not seen.has(t3):
					seen[t3] = true
					preload_unit_glbs(t3)

static func _spawn_glb_part(pack_dir: String, part_name: String, scale_val: float, leak: Color, mirror_x: bool = false) -> Node3D:
	var path := AssetPaths.resolve("parts3d/%s/%s.glb" % [pack_dir, part_name])
	var scene: PackedScene = null
	if _glb_part_cache.has(path):
		scene = _glb_part_cache[path] as PackedScene
	elif _has_glb_part(pack_dir, part_name):
		scene = ResourceLoader.load(path) as PackedScene
		_glb_part_cache[path] = scene
	if scene == null:
		return Node3D.new()
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return Node3D.new()
	inst.scale = Vector3(-scale_val if mirror_x else scale_val, scale_val, scale_val)
	_configure_glb_node(inst, leak)
	return inst

static func _configure_glb_node(node: Node, leak: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(si)
				var albedo_tex: Texture2D = null
				var tint := Color.WHITE
				if mat is BaseMaterial3D:
					var bm := mat as BaseMaterial3D
					albedo_tex = bm.albedo_texture
					tint = bm.albedo_color
				var paper_mat := PapercraftBuilder.make_glb_shader_mat(albedo_tex, leak, Color(tint.r * 1.12, tint.g * 1.10, tint.b * 1.06, tint.a))
				mi.set_surface_override_material(si, paper_mat)
	for c in node.get_children():
		_configure_glb_node(c, leak)

static func _resolve_mount_spec(pack_dir: String, family: String, slot: String) -> Dictionary:
	var fam_cfg: Dictionary = FAMILY_MOUNT_PRESETS.get(family, FAMILY_MOUNT_PRESETS["warrior"])
	var base_spec: Dictionary = fam_cfg.get(slot, {}).duplicate()
	if UNIT_MOUNT_OVERRIDES.has(pack_dir):
		var u_ov: Dictionary = UNIT_MOUNT_OVERRIDES[pack_dir]
		if u_ov.has(slot):
			for k in u_ov[slot].keys():
				base_spec[k] = u_ov[slot][k]
	return base_spec

# ==============================================================================
# Toy Figurine Common Base Rig (User-Tuned Humanoid Chibi Preset)
# Matches Three.js 6-part tuner hierarchy & EULER_ORDER_XYZ 1:1
# ==============================================================================
const TOY_FIGURINE_BASE_RIG: Dictionary = {
	"pivots": {
		"leg_l": Vector3(-0.085, 0.21, 0.015),
		"leg_r": Vector3(0.085, 0.21, 0.015),
		"torso": Vector3(0.0, 0.145, 0.0),
		"head": Vector3(0.0, 0.525, 0.005),
		"arm_r": Vector3(-0.145, 0.495, 0.0),
		"arm_l": Vector3(0.145, 0.495, 0.0),
	},
	"parts": {
		"head":  {"pos": Vector3(0.0, -0.025, -0.038),   "rot_deg": Vector3(0.0, 0.0, 0.0),  "scale": 0.49,  "flip_x": false},
		"torso": {"pos": Vector3(0.0, 0.0, 0.0),         "rot_deg": Vector3(0.0, 0.0, 0.0),  "scale": 0.43,  "flip_x": false},
		"arm_r": {"pos": Vector3(-0.019, -0.302, -0.017),"rot_deg": Vector3(0.0, 0.0, -4.1), "scale": 0.32,  "flip_x": false},
		"arm_l": {"pos": Vector3(0.019, -0.302, -0.017), "rot_deg": Vector3(0.0, 0.0, 4.1),  "scale": 0.32,  "flip_x": true},
		"leg_l": {"pos": Vector3(0.0, -0.21, 0.017),     "rot_deg": Vector3(0.0, 0.0, 0.0),  "scale": 0.215, "flip_x": false},
		"leg_r": {"pos": Vector3(0.0, -0.21, 0.017),     "rot_deg": Vector3(0.0, 0.0, 0.0),  "scale": 0.215, "flip_x": true},
	},
}

const TOY_WEAPON_PRESETS: Dictionary = {
	"bow_1h": {
		"pos": Vector3(-0.025, 0.07, 0.055),
		"rot_deg": Vector3(6.0, -10.0, -6.0),
		"scale": 1.45,
		"flip_x": false,
		"inner_offset": Vector3(0.0, -0.50, 0.0),
	},
	"sword_1h": {
		"pos": Vector3(-0.11, 0.123, -0.032),
		"rot_deg": Vector3(4.9, -76.8, -86.0),
		"scale": 1.32,
		"flip_x": false,
		"inner_offset": Vector3(0.0, -0.20, 0.0),
	},
}

const TOY_OFFHAND_PRESETS: Dictionary = {
	"quiver_back": {
		"pos": Vector3(-0.11, 0.26, -0.14),
		"rot_deg": Vector3(-6.0, 0.0, -24.0),
		"scale": 0.92,
		"flip_x": false,
		"inner_offset": Vector3(0.0, -0.45, 0.0),
	},
	"shield_round": {
		"pos": Vector3(-0.19, 0.28, 0.10),
		"rot_deg": Vector3(4.0, -32.0, 5.0),
		"scale": 1.02,
		"flip_x": true,
		"inner_offset": Vector3(0.0, -0.48, 0.06),
	},
}

const TOY_FIGURINE_UNITS: Dictionary = {
	"warrior": {
		"weapon_preset": "sword_1h",
		"offhand_preset": "shield_round",
		"metal_parts": ["head", "weapon", "shield"],
	},
	"archer": {
		"weapon_preset": "bow_1h",
		"offhand_preset": "quiver_back",
		"metal_parts": [],
	},
}

const TOY_2MV_HERO_UNITS: Dictionary = {
	"warrior": {
		"body": "hero_warrior",
		"weapon": "weapon_sword",
		"offhand": "weapon_shield",
		"scale": 1.22,
		"wp_scale": 0.48,
		"wp_pos": Vector3(-0.25, 0.34, 0.14),
		"wp_rot": Vector3(24.0, 0.0, -10.0),
		"sh_scale": 0.36,
		"sh_pos": Vector3(0.24, 0.34, 0.14),
		"sh_rot": Vector3(4.0, 28.0, 4.0),
	},
	"archer": {
		"body": "hero_archer",
		"weapon": "weapon_bow",
		"offhand": "weapon_quiver",
		"scale": 1.22,
		"wp_scale": 0.56,
		"wp_pos": Vector3(-0.24, 0.36, 0.16),
		"wp_rot": Vector3(8.0, -12.0, -8.0),
		"sh_scale": 0.40,
		"sh_pos": Vector3(0.0, 0.42, -0.22),
		"sh_rot": Vector3(0.0, 0.0, 14.0),
	},
	"spearman": {
		"body": "hero_spearman",
		"weapon": "weapon_spear",
		"offhand": "",
		"scale": 1.22,
		"wp_scale": 0.64,
		"wp_pos": Vector3(-0.25, 0.34, 0.14),
		"wp_rot": Vector3(12.0, 0.0, -8.0),
	},
	"mage": {
		"body": "hero_mage",
		"weapon": "weapon_staff",
		"offhand": "",
		"scale": 1.22,
		"wp_scale": 0.56,
		"wp_pos": Vector3(-0.25, 0.32, 0.12),
		"wp_rot": Vector3(8.0, 0.0, -10.0),
	},
	"cavalry": {
		"body": "hero_cavalry",
		"weapon": "weapon_mace",
		"offhand": "weapon_shield",
		"scale": 1.25,
		"wp_scale": 0.44,
		"wp_pos": Vector3(-0.25, 0.34, 0.14),
		"wp_rot": Vector3(18.0, 0.0, -12.0),
		"sh_scale": 0.34,
		"sh_pos": Vector3(0.24, 0.34, 0.14),
		"sh_rot": Vector3(4.0, 28.0, 4.0),
	},
	"duelist": {
		"body": "hero_duelist",
		"weapon": "weapon_rapier",
		"offhand": "",
		"scale": 1.22,
		"wp_scale": 0.52,
		"wp_pos": Vector3(-0.25, 0.32, 0.16),
		"wp_rot": Vector3(42.0, 0.0, -12.0),
	},
}

const TOY_2MV_ENEMY_UNITS: Dictionary = {
	"enemy_dust": {"body": "enemy_dust", "weapon": "", "offhand": "", "scale": 0.88},
	"enemy_mold": {"body": "enemy_mold", "weapon": "", "offhand": "", "scale": 0.96},
	"enemy_screw": {"body": "enemy_screw", "weapon": "weapon_mace", "offhand": "", "scale": 0.94, "wp_scale": 0.38, "wp_pos": Vector3(-0.24, 0.32, 0.12), "wp_rot": Vector3(16.0, 0.0, -10.0)},
	"enemy_vac": {"body": "enemy_vac", "weapon": "weapon_sword", "offhand": "", "scale": 0.98, "wp_scale": 0.44, "wp_pos": Vector3(-0.24, 0.34, 0.14), "wp_rot": Vector3(24.0, 0.0, -10.0)},
	"enemy_collector": {"body": "enemy_collector", "weapon": "weapon_sword", "offhand": "weapon_shield", "scale": 1.02, "wp_scale": 0.44, "wp_pos": Vector3(-0.25, 0.35, 0.14), "wp_rot": Vector3(24.0, 0.0, -10.0), "sh_scale": 0.32, "sh_pos": Vector3(0.24, 0.34, 0.14), "sh_rot": Vector3(4.0, 28.0, 4.0)},
	"boss_red_stamp": {"body": "boss_red_stamp", "weapon": "weapon_sword", "offhand": "weapon_shield", "scale": 1.38, "wp_scale": 0.50, "wp_pos": Vector3(-0.26, 0.36, 0.15), "wp_rot": Vector3(22.0, 0.0, -10.0), "sh_scale": 0.38, "sh_pos": Vector3(0.25, 0.35, 0.15), "sh_rot": Vector3(4.0, 28.0, 4.0)},
	"boss_shred_roller": {"body": "boss_shred_roller", "weapon": "weapon_mace", "offhand": "", "scale": 1.40, "wp_scale": 0.54, "wp_pos": Vector3(-0.28, 0.36, 0.15), "wp_rot": Vector3(18.0, 0.0, -10.0)},
}

static func _spawn_toy_2mv_glb(asset_name: String, is_metal: bool, toy_mats: Array[StandardMaterial3D]) -> Node3D:
	var path := AssetPaths.resolve_character(asset_name)
	var scene: PackedScene = null
	if _glb_part_cache.has(path):
		scene = _glb_part_cache[path] as PackedScene
	elif ResourceLoader.exists(path):
		scene = ResourceLoader.load(path) as PackedScene
		_glb_part_cache[path] = scene
	if scene == null:
		return Node3D.new()
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return Node3D.new()
	if not path.begins_with(AssetPaths.RIGGED_ROOT):
		_configure_toy_glb_node(inst, is_metal, toy_mats)
	else:
		_register_rigged_materials(inst, toy_mats)
	return inst

static func _build_toy_2mv_actor(hinge: Node3D, cfg: Dictionary, family: String, base_yaw: float, show_pedestal: bool = false, star_tier: int = 1) -> void:
	var tier_mult := 1.0 if star_tier <= 1 else (1.08 if star_tier == 2 else 1.18)
	var sc := float(cfg.get("scale", 1.12)) * tier_mult
	var toy_mats: Array[StandardMaterial3D] = []

	var model_root := Node3D.new()
	model_root.name = "ModelRoot"
	model_root.rotation.y = base_yaw
	hinge.add_child(model_root)

	var rig := Node3D.new()
	rig.name = "Toy2mvRig"
	rig.position.y = 0.0
	rig.scale = Vector3.ONE * sc
	model_root.add_child(rig)

	var leg_l := Node3D.new(); leg_l.name = "LegL"
	var leg_r := Node3D.new(); leg_r.name = "LegR"
	var head := Node3D.new(); head.name = "HeadPivot"
	var torso := Node3D.new(); torso.name = "Torso"
	var body_inst := _spawn_toy_2mv_glb(str(cfg.get("body", "")), false, toy_mats)
	torso.add_child(body_inst)
	var rigged := _attach_rig(hinge, body_inst)
	if rigged:
		_attach_rigged_sockets(body_inst, cfg, toy_mats)

	var arm_r := Node3D.new(); arm_r.name = "ArmR"
	arm_r.position = cfg.get("wp_pos", Vector3(-0.24, 0.34, 0.14))
	var wp_name := "" if rigged else str(cfg.get("weapon", ""))
	if wp_name != "":
		var wp_inst := _spawn_toy_2mv_glb(wp_name, true, toy_mats)
		var wp_sc := float(cfg.get("wp_scale", 0.50))
		wp_inst.scale = Vector3.ONE * wp_sc
		var wp_rot: Vector3 = cfg.get("wp_rot", Vector3(18.0, 0.0, -10.0))
		wp_inst.rotation = Vector3(deg_to_rad(wp_rot.x), deg_to_rad(wp_rot.y), deg_to_rad(wp_rot.z))
		wp_inst.position = Vector3(0.0, -wp_sc * 0.18, 0.0)
		arm_r.add_child(wp_inst)

	var arm_l := Node3D.new(); arm_l.name = "ArmL"
	arm_l.position = cfg.get("sh_pos", Vector3(0.24, 0.34, 0.14))
	var sh_name := "" if rigged else str(cfg.get("offhand", ""))
	if sh_name != "":
		var sh_inst := _spawn_toy_2mv_glb(sh_name, true, toy_mats)
		var sh_sc := float(cfg.get("sh_scale", 0.34))
		sh_inst.scale = Vector3.ONE * sh_sc
		var sh_rot: Vector3 = cfg.get("sh_rot", Vector3(4.0, 28.0, 4.0))
		sh_inst.rotation = Vector3(deg_to_rad(sh_rot.x), deg_to_rad(sh_rot.y), deg_to_rad(sh_rot.z))
		sh_inst.position = Vector3(0.0, -sh_sc * 0.48, 0.0)
		arm_l.add_child(sh_inst)

	rig.add_child(leg_l)
	rig.add_child(leg_r)
	rig.add_child(torso)
	rig.add_child(head)
	rig.add_child(arm_l)
	rig.add_child(arm_r)

	if star_tier >= 3 and family != "enemy":
		var halo := MeshInstance3D.new()
		var hm := TorusMesh.new()
		hm.inner_radius = 0.16; hm.outer_radius = 0.20; hm.rings = 18; hm.ring_segments = 8
		halo.mesh = hm
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color("#ffe066")
		hmat.metallic = 0.78; hmat.roughness = 0.18
		hmat.emission_enabled = true; hmat.emission = Color("#ffd166"); hmat.emission_energy_multiplier = 0.55
		halo.material_override = hmat
		halo.position = Vector3(0.0, 0.88, -0.02)
		halo.rotation.x = deg_to_rad(18.0)
		halo.name = "SpinProp"
		rig.add_child(halo)

	hinge.set_meta("is_volumetric", true)
	hinge.set_meta("is_toy_2mv", true)
	hinge.set_meta("toy_mats", toy_mats)
	hinge.set_meta("family", family)
	hinge.set_meta("base_yaw", base_yaw)
	hinge.set_meta("model_root", model_root)
	hinge.set_meta("leg_l", leg_l)
	hinge.set_meta("leg_r", leg_r)
	hinge.set_meta("arm_l", arm_l)
	hinge.set_meta("arm_r", arm_r)
	hinge.set_meta("torso", torso)
	hinge.set_meta("head", head)

const RIG_BLEND := 0.12
const RIG_CLIPS := {
	"idle": {"loop": Animation.LOOP_LINEAR, "then": ""},
	"walk": {"loop": Animation.LOOP_LINEAR, "then": ""},
	"attack": {"loop": Animation.LOOP_NONE, "then": "idle"},
	"hit": {"loop": Animation.LOOP_NONE, "then": "idle"},
	"death": {"loop": Animation.LOOP_NONE, "then": ""},
}

static func _attach_rig(hinge: Node3D, body: Node3D) -> bool:
	var players := body.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return false
	var ap := players[0] as AnimationPlayer
	for clip: String in RIG_CLIPS:
		ap.get_animation(clip).loop_mode = RIG_CLIPS[clip]["loop"]
	ap.animation_finished.connect(func(clip: StringName) -> void:
		var then: String = RIG_CLIPS[String(clip)]["then"]
		if then != "":
			ap.play(then, RIG_BLEND))
	ap.play("idle")
	hinge.set_meta("anim_player", ap)
	return true

static func rig_event(ent: Dictionary, clip: String) -> void:
	var node: Node3D = ent.get("node")
	if not is_instance_valid(node):
		return
	var hinge := node.get_node("Hinge")
	if not hinge.has_meta("anim_player"):
		return
	var ap := hinge.get_meta("anim_player") as AnimationPlayer
	if ap.assigned_animation != "death":
		ap.play(clip, RIG_BLEND)

static func _step_rig_locomotion(ap: AnimationPlayer, walking: bool) -> void:
	var cur := ap.assigned_animation
	if cur == "death" or (ap.is_playing() and RIG_CLIPS[cur]["then"] != ""):
		return
	var want := "walk" if walking else "idle"
	if cur != want:
		ap.play(want, RIG_BLEND)

static func has_rig(ent: Dictionary) -> bool:
	var node: Node3D = ent.get("node")
	if not is_instance_valid(node):
		return false
	var hinge := node.get_node_or_null("Hinge")
	return hinge != null and hinge.has_meta("anim_player")

static func rig_death_duration(ent: Dictionary) -> float:
	var node: Node3D = ent.get("node")
	if not is_instance_valid(node):
		return 0.75
	var hinge := node.get_node_or_null("Hinge")
	if hinge == null or not hinge.has_meta("anim_player"):
		return 0.75
	var ap := hinge.get_meta("anim_player") as AnimationPlayer
	if is_instance_valid(ap) and ap.has_animation("death"):
		return ap.get_animation("death").length
	return 0.75

static func rig_reset(ent: Dictionary) -> void:
	var node: Node3D = ent.get("node")
	if not is_instance_valid(node):
		return
	var hinge := node.get_node_or_null("Hinge")
	if hinge == null or not hinge.has_meta("anim_player"):
		return
	var ap := hinge.get_meta("anim_player") as AnimationPlayer
	if is_instance_valid(ap):
		ap.stop()
		ap.play("idle", 0.0)

static func _register_rigged_materials(node: Node, toy_mats: Array[StandardMaterial3D]) -> void:
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if mi.mesh != null:
				for si in range(mi.mesh.get_surface_count()):
					var src_mat := mi.get_active_material(si)
					if src_mat is StandardMaterial3D:
						var dup := src_mat.duplicate() as StandardMaterial3D
						dup.set_meta("base_albedo", dup.albedo_color)
						dup.set_meta("base_emission_enabled", dup.emission_enabled)
						dup.set_meta("base_emission", dup.emission)
						dup.set_meta("base_emission_energy", dup.emission_energy_multiplier)
						mi.set_surface_override_material(si, dup)
						toy_mats.append(dup)
		stack.append_array(cur.get_children())

# Per-body rigged socket overrides (bone, pos, rot(YXZ deg), scale)
const RIGGED_SOCKET_CFG: Dictionary = {
	"hero_warrior": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.031, -0.086, 0.047), "rot": Vector3(5.0, 77.0, -14.0), "scale": 0.48},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.0, -0.165, -0.141), "rot": Vector3(-6.0, 176.0, -1.0), "scale": 0.36},
	},
	"hero_archer": {
		"weapon": {"bone": "hand.L", "pos": Vector3(-0.078, 0.025, -0.255), "rot": Vector3(66.0, 97.0, 83.0), "scale": 0.56},
		"offhand": {"bone": "chest", "pos": Vector3(0.061, -0.138, -0.302), "rot": Vector3(0.0, 0.0, 41.0), "scale": 0.40},
	},
	"hero_spearman": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.0, -0.12, 0.094), "rot": Vector3(15.0, -109.0, 22.0), "scale": 0.64},
	},
	"hero_mage": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.031, -0.092, 0.051), "rot": Vector3(-5.0, 84.0, -8.0), "scale": 0.56},
	},
	"hero_cavalry": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.026, -0.082, -0.022), "rot": Vector3(5.0, -1.0, 4.0), "scale": 0.44},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.009, -0.138, -0.127), "rot": Vector3(-6.0, 156.0, 1.0), "scale": 0.34},
	},
	"hero_duelist": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.016, -0.091, -0.007), "rot": Vector3(2.0, -97.0, -3.0), "scale": 0.52},
	},
	"enemy_screw": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.0, 0.0, 0.0), "rot": Vector3(0.0, 0.0, 0.0), "scale": 0.38},
	},
	"enemy_vac": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.0, 0.0, 0.0), "rot": Vector3(0.0, 0.0, 0.0), "scale": 0.44},
	},
	"enemy_collector": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.0, 0.0, 0.0), "rot": Vector3(0.0, 0.0, 0.0), "scale": 0.44},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.0, 0.0, 0.0), "rot": Vector3(0.0, 28.0, 0.0), "scale": 0.32},
	},
	"boss_red_stamp": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.0, 0.0, 0.0), "rot": Vector3(0.0, 0.0, 0.0), "scale": 0.50},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.0, 0.0, 0.0), "rot": Vector3(0.0, 28.0, 0.0), "scale": 0.38},
	},
	"boss_shred_roller": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.0, 0.0, 0.0), "rot": Vector3(0.0, 0.0, 0.0), "scale": 0.54},
	},
}

static func _pick_socket_bone(skel: Skeleton3D, preferred: String, fallbacks: Array[String]) -> String:
	if preferred != "" and skel.find_bone(preferred) >= 0:
		return preferred
	for fb: String in fallbacks:
		if skel.find_bone(fb) >= 0:
			return fb
	return ""

static func _attach_rigged_sockets(body: Node3D, cfg: Dictionary, toy_mats: Array[StandardMaterial3D]) -> void:
	var skels := body.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return
	var skel := skels[0] as Skeleton3D
	var body_id := str(cfg.get("body", ""))
	var unit_socks: Dictionary = RIGGED_SOCKET_CFG.get(body_id, {})
	var slots := [
		{"key": "weapon", "asset": str(cfg.get("weapon", "")), "fallbacks": ["weapon_grip.R", "weapon_grip.L", "hand.R", "hand.L"] as Array[String], "default_scale": float(cfg.get("wp_scale", 0.48))},
		{"key": "offhand", "asset": str(cfg.get("offhand", "")), "fallbacks": ["hand.L", "chest", "hand.R"] as Array[String], "default_scale": float(cfg.get("sh_scale", 0.36))},
	]
	for slot: Dictionary in slots:
		var asset_name := str(slot["asset"])
		if asset_name == "":
			continue
		var key := str(slot["key"])
		var scfg: Dictionary = unit_socks.get(key, {})
		var pref_bone := str(scfg.get("bone", "chest" if asset_name == "weapon_quiver" else ""))
		var bone_name := _pick_socket_bone(skel, pref_bone, slot["fallbacks"] as Array[String])
		if bone_name == "":
			continue
		var ba := BoneAttachment3D.new()
		ba.name = "Socket_" + key
		ba.bone_name = bone_name
		skel.add_child(ba)
		var item_inst := _spawn_toy_2mv_glb(asset_name, true, toy_mats)
		var item_sc := float(scfg.get("scale", slot["default_scale"]))
		item_inst.scale = Vector3.ONE * item_sc
		item_inst.position = scfg.get("pos", Vector3.ZERO) as Vector3
		var rot_deg: Vector3 = scfg.get("rot", Vector3.ZERO) as Vector3
		item_inst.rotation_order = EULER_ORDER_YXZ
		item_inst.rotation = Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))
		ba.add_child(item_inst)

static func _spawn_toy_glb_raw(pack_dir: String, part_name: String, is_metal: bool, toy_mats: Array[StandardMaterial3D]) -> Node3D:
	var path := AssetPaths.resolve("parts3d/%s/%s.glb" % [pack_dir, part_name])
	var scene: PackedScene = null
	if _glb_part_cache.has(path):
		scene = _glb_part_cache[path] as PackedScene
	elif _has_glb_part(pack_dir, part_name):
		scene = ResourceLoader.load(path) as PackedScene
		_glb_part_cache[path] = scene
	if scene == null:
		return Node3D.new()
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return Node3D.new()
	_configure_toy_glb_node(inst, is_metal, toy_mats)
	return inst

static func _configure_toy_glb_node(node: Node, is_metal: bool, toy_mats: Array[StandardMaterial3D]) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(si)
				var albedo_tex: Texture2D = null
				var tint := Color.WHITE
				if mat is BaseMaterial3D:
					var bm := mat as BaseMaterial3D
					albedo_tex = bm.albedo_texture
					tint = bm.albedo_color
				if is_metal:
					var sm := StandardMaterial3D.new()
					sm.albedo_texture = albedo_tex
					sm.albedo_color = tint
					if albedo_tex == null:
						sm.vertex_color_use_as_albedo = true
					sm.roughness = 0.24
					sm.metallic = 0.28
					sm.clearcoat_enabled = true
					sm.clearcoat = 0.65
					sm.clearcoat_roughness = 0.16
					sm.cull_mode = BaseMaterial3D.CULL_DISABLED
					mi.set_surface_override_material(si, sm)
					toy_mats.append(sm)
				else:
					var vmat := PapercraftBuilder.make_glb_shader_mat(albedo_tex, Color("#7a7066"), tint, albedo_tex == null)
					mi.set_surface_override_material(si, vmat)
	for c in node.get_children():
		_configure_toy_glb_node(c, is_metal, toy_mats)

static func _apply_toy_part_transform(node: Node3D, spec: Dictionary) -> void:
	node.position = spec.get("pos", Vector3.ZERO)
	node.rotation_order = EULER_ORDER_XYZ
	var rd: Vector3 = spec.get("rot_deg", Vector3.ZERO)
	node.rotation = Vector3(deg_to_rad(rd.x), deg_to_rad(rd.y), deg_to_rad(rd.z))
	var sc: float = float(spec.get("scale", 1.0))
	var flip_x: bool = bool(spec.get("flip_x", false))
	node.scale = Vector3(-sc if flip_x else sc, sc, sc)

static func _build_toy_figurine_hero(hinge: Node3D, pack_dir: String, family: String, _star_tier: int, show_pedestal: bool = false) -> void:
	var cfg: Dictionary = TOY_FIGURINE_UNITS[pack_dir]
	var metal_parts: Array = cfg.get("metal_parts", ["head", "weapon", "shield"])
	var pivots_cfg: Dictionary = TOY_FIGURINE_BASE_RIG["pivots"]
	var parts_cfg: Dictionary = TOY_FIGURINE_BASE_RIG["parts"]
	var overrides: Dictionary = cfg.get("overrides", {})
	var toy_mats: Array[StandardMaterial3D] = []

	var model_root := Node3D.new()
	model_root.name = "ModelRoot"
	model_root.rotation.y = 0.52
	hinge.add_child(model_root)

	var y_base := 0.0

	# Helper to resolve per-unit overrides on top of common humanoid base
	var _part_spec := func(slot: String) -> Dictionary:
		var sp: Dictionary = parts_cfg[slot].duplicate()
		if overrides.has(slot):
			for k in overrides[slot].keys():
				sp[k] = overrides[slot][k]
		return sp

	# Legs (mirrored single leg.glb)
	var leg_l := Node3D.new()
	leg_l.name = "LegL"
	leg_l.position = pivots_cfg["leg_l"] + Vector3(0.0, y_base, 0.0)
	var leg_l_mesh := _spawn_toy_glb_raw(pack_dir, "leg", "leg" in metal_parts, toy_mats)
	_apply_toy_part_transform(leg_l_mesh, _part_spec.call("leg_l"))
	leg_l.add_child(leg_l_mesh)
	model_root.add_child(leg_l)

	var leg_r := Node3D.new()
	leg_r.name = "LegR"
	leg_r.position = pivots_cfg["leg_r"] + Vector3(0.0, y_base, 0.0)
	var leg_r_mesh := _spawn_toy_glb_raw(pack_dir, "leg", "leg" in metal_parts, toy_mats)
	_apply_toy_part_transform(leg_r_mesh, _part_spec.call("leg_r"))
	leg_r.add_child(leg_r_mesh)
	model_root.add_child(leg_r)

	# Torso
	var torso := Node3D.new()
	torso.name = "Torso"
	torso.position = pivots_cfg["torso"] + Vector3(0.0, y_base, 0.0)
	var torso_mesh := _spawn_toy_glb_raw(pack_dir, "torso", "torso" in metal_parts, toy_mats)
	_apply_toy_part_transform(torso_mesh, _part_spec.call("torso"))
	torso.add_child(torso_mesh)
	model_root.add_child(torso)

	# Head
	var head := Node3D.new()
	head.name = "HeadPivot"
	head.position = pivots_cfg["head"] + Vector3(0.0, y_base, 0.0)
	var head_mesh := _spawn_toy_glb_raw(pack_dir, "head", "head" in metal_parts, toy_mats)
	_apply_toy_part_transform(head_mesh, _part_spec.call("head"))
	head.add_child(head_mesh)
	model_root.add_child(head)

	# Right Arm (Weapon Hand, X = -0.145) + Weapon Socket
	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	arm_r.position = pivots_cfg["arm_r"] + Vector3(0.0, y_base, 0.0)
	var arm_r_mesh := _spawn_toy_glb_raw(pack_dir, "arm", "arm" in metal_parts, toy_mats)
	_apply_toy_part_transform(arm_r_mesh, _part_spec.call("arm_r"))
	arm_r.add_child(arm_r_mesh)
	if _has_glb_part(pack_dir, "weapon"):
		var wp_key: String = str(cfg.get("weapon_preset", "sword_1h"))
		var wp_spec: Dictionary = TOY_WEAPON_PRESETS.get(wp_key, TOY_WEAPON_PRESETS["sword_1h"])
		var wep_pivot := Node3D.new()
		wep_pivot.name = "WeaponSocket"
		_apply_toy_part_transform(wep_pivot, wp_spec)
		var weapon_mesh := _spawn_toy_glb_raw(pack_dir, "weapon", "weapon" in metal_parts, toy_mats)
		weapon_mesh.position = wp_spec.get("inner_offset", Vector3.ZERO)
		wep_pivot.add_child(weapon_mesh)
		arm_r_mesh.add_child(wep_pivot)
	model_root.add_child(arm_r)

	# Left Arm (Offhand/Shield Hand, X = +0.145) + Shield Socket
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	arm_l.position = pivots_cfg["arm_l"] + Vector3(0.0, y_base, 0.0)
	var arm_l_mesh := _spawn_toy_glb_raw(pack_dir, "arm", "arm" in metal_parts, toy_mats)
	_apply_toy_part_transform(arm_l_mesh, _part_spec.call("arm_l"))
	arm_l.add_child(arm_l_mesh)
	if _has_glb_part(pack_dir, "shield"):
		var sh_key: String = str(cfg.get("offhand_preset", "shield_round"))
		var sh_spec: Dictionary = TOY_OFFHAND_PRESETS.get(sh_key, TOY_OFFHAND_PRESETS["shield_round"])
		var shd_pivot := Node3D.new()
		shd_pivot.name = "ShieldSocket"
		_apply_toy_part_transform(shd_pivot, sh_spec)
		var shield_mesh := _spawn_toy_glb_raw(pack_dir, "shield", "shield" in metal_parts, toy_mats)
		shield_mesh.position = sh_spec.get("inner_offset", Vector3.ZERO)
		shd_pivot.add_child(shield_mesh)
		arm_l_mesh.add_child(shd_pivot)
	model_root.add_child(arm_l)

	hinge.set_meta("is_volumetric", true)
	hinge.set_meta("is_toy_figurine", true)
	hinge.set_meta("toy_mats", toy_mats)
	hinge.set_meta("family", family)
	hinge.set_meta("base_yaw", 0.52)
	hinge.set_meta("model_root", model_root)
	hinge.set_meta("leg_l", leg_l)
	hinge.set_meta("leg_r", leg_r)
	hinge.set_meta("arm_l", arm_l)
	hinge.set_meta("arm_r", arm_r)
	hinge.set_meta("torso", torso)
	hinge.set_meta("head", head)

static func _build_glb_8part_hero(hinge: Node3D, pack_dir: String, family: String, _star_tier: int, leak: Color, show_pedestal: bool = false) -> void:
	if TOY_2MV_HERO_UNITS.has(pack_dir):
		_build_toy_2mv_actor(hinge, TOY_2MV_HERO_UNITS[pack_dir], family, 0.52, show_pedestal, _star_tier)
		return
	if TOY_FIGURINE_UNITS.has(pack_dir):
		_build_toy_figurine_hero(hinge, pack_dir, family, _star_tier, show_pedestal)
		return
	var model_root := Node3D.new()
	model_root.name = "ModelRoot"
	model_root.rotation.y = 0.52
	hinge.add_child(model_root)

	var has_mount := _has_glb_part(pack_dir, "mount")
	var y_off := 0.28 if has_mount else 0.0
	if has_mount:
		var mount_inst := _spawn_glb_part(pack_dir, "mount", 0.66, leak)
		mount_inst.position = Vector3(0.0, 0.0, 0.0)
		model_root.add_child(mount_inst)

	# Legs: support both dedicated leg_l/leg_r (legacy) and mirrored single leg.glb (42-unit GPU pipeline)
	var leg_l_name := "leg_l" if _has_glb_part(pack_dir, "leg_l") else "leg"
	var leg_r_name := "leg_r" if _has_glb_part(pack_dir, "leg_r") else "leg"
	var leg_r_mirror := (leg_r_name == "leg")

	var leg_l := Node3D.new()
	leg_l.name = "LegL"
	leg_l.position = Vector3(-0.085, 0.36 + y_off, 0.0)
	var ll_inst := _spawn_glb_part(pack_dir, leg_l_name, 0.36, leak, false)
	ll_inst.position.y = -0.36
	leg_l.add_child(ll_inst)
	model_root.add_child(leg_l)

	var leg_r := Node3D.new()
	leg_r.name = "LegR"
	leg_r.position = Vector3(0.085, 0.36 + y_off, 0.0)
	var lr_inst := _spawn_glb_part(pack_dir, leg_r_name, 0.36, leak, leg_r_mirror)
	lr_inst.position.y = -0.36
	leg_r.add_child(lr_inst)
	model_root.add_child(leg_r)

	# Torso (bottom at waist Y=0.33)
	var torso := Node3D.new()
	torso.name = "Torso"
	torso.position = Vector3(0.0, 0.33 + y_off, 0.0)
	var torso_inst := _spawn_glb_part(pack_dir, "torso", 0.42, leak)
	torso.add_child(torso_inst)

	# Back-mounted optional parts (wings, cape, jetpack)
	if _has_glb_part(pack_dir, "wings"):
		var wings_inst := _spawn_glb_part(pack_dir, "wings", 0.50, leak)
		wings_inst.position = Vector3(0.0, 0.06, -0.17)
		torso.add_child(wings_inst)
	elif _has_glb_part(pack_dir, "cape"):
		var cape_inst := _spawn_glb_part(pack_dir, "cape", 0.52, leak)
		cape_inst.position = Vector3(0.0, -0.08, -0.16)
		torso.add_child(cape_inst)
	elif _has_glb_part(pack_dir, "jetpack"):
		var jp_inst := _spawn_glb_part(pack_dir, "jetpack", 0.42, leak)
		jp_inst.position = Vector3(0.0, 0.06, -0.17)
		torso.add_child(jp_inst)

	# Accessories mounted on torso / neck / waist / companion
	if _has_glb_part(pack_dir, "accessory"):
		if pack_dir == "assassin" or pack_dir == "phantom_blade":
			var scarf := _spawn_glb_part(pack_dir, "accessory", 0.28, leak)
			scarf.position = Vector3(0.0, 0.32, -0.02)
			torso.add_child(scarf)
		elif pack_dir == "blood_warlord":
			var belt := _spawn_glb_part(pack_dir, "accessory", 0.22, leak)
			belt.position = Vector3(0.0, 0.04, 0.04)
			torso.add_child(belt)
		elif pack_dir == "necro_lord":
			var bat := _spawn_glb_part(pack_dir, "accessory", 0.32, leak)
			bat.position = Vector3(-0.34, 0.42, -0.05)
			torso.add_child(bat)
		elif pack_dir != "chrono_knight":
			var halo := _spawn_glb_part(pack_dir, "accessory", 0.50, leak)
			halo.position = Vector3(0.0, 0.18, -0.18)
			torso.add_child(halo)

	model_root.add_child(torso)

	# Head (neck pivot at Y=0.71)
	var head := Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0.0, 0.71 + y_off, 0.01)
	var head_inst := _spawn_glb_part(pack_dir, "head", 0.46, leak)
	head_inst.position.y = -0.02
	head.add_child(head_inst)
	model_root.add_child(head)

	# Arms: support both arm_l/arm_r (legacy) and mirrored single arm.glb
	var arm_l_name := "arm_l" if _has_glb_part(pack_dir, "arm_l") else "arm"
	var arm_r_name := "arm_r" if _has_glb_part(pack_dir, "arm_r") else "arm"
	var arm_r_mirror := (arm_r_name == "arm")

	# Left Arm + Shield / Offhand
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	arm_l.position = Vector3(-0.20, 0.68 + y_off, 0.01)
	arm_l.rotation.z = -0.18
	var al_inst := _spawn_glb_part(pack_dir, arm_l_name, 0.35, leak, false)
	al_inst.position.y = -0.33
	arm_l.add_child(al_inst)
	if _has_glb_part(pack_dir, "shield"):
		var sh_spec := _resolve_mount_spec(pack_dir, family, "shield")
		var shield := _spawn_glb_part(pack_dir, "shield", float(sh_spec.get("scale", 0.40)), leak)
		shield.position = sh_spec.get("pos", Vector3(-0.06, -0.36, 0.11))
		shield.rotation = sh_spec.get("rot", Vector3(0.07, -0.42, 0.06))
		if str(sh_spec.get("attach", "arm_l")) == "torso":
			torso.add_child(shield)
		else:
			arm_l.add_child(shield)
	elif _has_glb_part(pack_dir, "offhand"):
		var offhand := _spawn_glb_part(pack_dir, "offhand", 0.42, leak)
		offhand.position = Vector3(-0.05, -0.38, 0.10)
		offhand.rotation = Vector3(0.25, -0.25, 0.10)
		arm_l.add_child(offhand)
	model_root.add_child(arm_l)

	# Right Arm + Weapon
	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	arm_r.position = Vector3(0.20, 0.68 + y_off, 0.01)
	arm_r.rotation.z = 0.18
	var ar_inst := _spawn_glb_part(pack_dir, arm_r_name, 0.35, leak, arm_r_mirror)
	ar_inst.position.y = -0.33
	arm_r.add_child(ar_inst)
	var wp_spec := _resolve_mount_spec(pack_dir, family, "weapon")
	if _has_glb_part(pack_dir, "weapon"):
		var weapon := _spawn_glb_part(pack_dir, "weapon", float(wp_spec.get("scale", 0.50)), leak)
		weapon.position = wp_spec.get("pos", Vector3(0.03, -0.32, 0.10))
		weapon.rotation = wp_spec.get("rot", Vector3(0.75, 0.15, -0.15))
		arm_r.add_child(weapon)
	elif pack_dir == "chrono_knight" and _has_glb_part(pack_dir, "accessory"):
		var ck_wpn := _spawn_glb_part(pack_dir, "accessory", float(wp_spec.get("scale", 0.48)), leak)
		ck_wpn.position = wp_spec.get("pos", Vector3(0.03, -0.32, 0.10))
		ck_wpn.rotation = wp_spec.get("rot", Vector3(0.75, 0.15, -0.15))
		arm_r.add_child(ck_wpn)
	model_root.add_child(arm_r)

	hinge.set_meta("is_volumetric", true)
	hinge.set_meta("family", family)
	hinge.set_meta("base_yaw", 0.52)
	hinge.set_meta("model_root", model_root)
	hinge.set_meta("leg_l", leg_l)
	hinge.set_meta("leg_r", leg_r)
	hinge.set_meta("arm_l", arm_l)
	hinge.set_meta("arm_r", arm_r)
	hinge.set_meta("torso", torso)
	hinge.set_meta("head", head)

static func _build_hero_origami(hinge: Node3D, unit_id: String, tier3_id: String, star_tier: int, leak: Color, fold_ratio: float, fold_patches: Array, show_pedestal: bool = false) -> void:
	var u_def := GameData.get_unit(unit_id)
	var family := str(u_def.get("family", unit_id))
	if family == "":
		family = "warrior"
	var visual_id := tier3_id if (star_tier >= 3 and tier3_id != "") else unit_id
	if _has_glb_part(visual_id, "head"):
		_build_glb_8part_hero(hinge, visual_id, family, star_tier, leak, show_pedestal)
		return
	elif _has_glb_part(unit_id, "head"):
		_build_glb_8part_hero(hinge, unit_id, family, star_tier, leak, show_pedestal)
		return
	elif TOY_2MV_HERO_UNITS.has(family):
		_build_toy_2mv_actor(hinge, TOY_2MV_HERO_UNITS[family], family, 0.52, show_pedestal, star_tier)
		return
	var head_tex := _net_or_fallback(visual_id, "head", family, unit_id)
	var torso_tex := _net_or_fallback(visual_id, "torso", family, unit_id)
	var limb_tex := _net_or_fallback(visual_id, "limb", family, unit_id)
	var equip_tex := _net_or_fallback(visual_id, "equip", family, unit_id)
	var gold_tex := PapercraftStructures.get_net_tex("prop_gold_foil.png")
	var blade_tex := PapercraftStructures.get_net_tex("prop_blade_silver.png")
	var horse_tex := PapercraftStructures.get_net_tex("prop_origami_horse.png")

	var model_root := Node3D.new()
	model_root.name = "ModelRoot"
	model_root.rotation.y = 0.52
	hinge.add_child(model_root)

	var is_cavalry := (family == "cavalry")
	var y_off := 0.16 if is_cavalry else 0.0

	# Legs
	var leg_l := Node3D.new()
	leg_l.name = "LegL"
	leg_l.position = Vector3(-0.10, 0.28 + y_off, 0.0)
	var ll_mesh := PapercraftStructures.make_faceted_limb_mesh(0.072, 0.058, 0.27)
	var ll_m := _make_mesh_node(ll_mesh, limb_tex, leak)
	ll_m.position.y = -0.135
	leg_l.add_child(ll_m)
	model_root.add_child(leg_l)

	var leg_r := Node3D.new()
	leg_r.name = "LegR"
	leg_r.position = Vector3(0.10, 0.28 + y_off, 0.0)
	var lr_m := _make_mesh_node(ll_mesh, limb_tex, leak, Color("#f2ece2"))
	lr_m.position.y = -0.135
	leg_r.add_child(lr_m)
	model_root.add_child(leg_r)

	# Cavalry 3D Folded Origami Horse or Clockwork Tank Mount
	var mount_node: Node3D = null
	if is_cavalry:
		var mount := Node3D.new()
		mount.position = Vector3(0.0, 0.22, 0.04)
		if unit_id == "clockwork" or visual_id in ["iron_chariot", "chrono_knight"]:
			var hull := _make_mesh_node(PapercraftStructures.make_origami_tank_mesh(), equip_tex, leak)
			mount.add_child(hull)
			var cannon := _make_mesh_node(PapercraftStructures.make_origami_spear_mesh(0.36, 0.06, false), blade_tex, leak)
			cannon.position = Vector3(0.0, 0.10, 0.24)
			cannon.rotation.x = PI * 0.5
			mount.add_child(cannon)
			var wkey := _make_mesh_node(PapercraftStructures.make_origami_halo_mesh(0.12, 6), gold_tex, leak)
			wkey.name = "SpinProp"
			wkey.position = Vector3(0.0, 0.06, -0.36)
			mount.add_child(wkey)
		else:
			var hbody := _make_mesh_node(PapercraftStructures.make_origami_horse_mesh(), horse_tex, leak)
			mount.add_child(hbody)
			var hneck := _make_wedge(Vector3(0.16, 0.28, 0.26), horse_tex, leak)
			hneck.position = Vector3(0.0, 0.20, 0.28)
			hneck.rotation.x = -0.35
			mount.add_child(hneck)
			var htail := _make_wedge(Vector3(0.10, 0.14, 0.24), equip_tex, leak)
			htail.position = Vector3(0.0, 0.08, -0.34)
			htail.rotation.x = 0.45
			mount.add_child(htail)
		model_root.add_child(mount)
		mount_node = mount

	# Torso + Tiered Pleated Origami Cape (no box backpack)
	var torso := Node3D.new()
	torso.name = "Torso"
	torso.position = Vector3(0.0, 0.44 + y_off, 0.0)
	torso.add_child(_make_mesh_node(PapercraftStructures.make_faceted_armor_torso_mesh(0.40 if star_tier >= 2 else 0.36, 0.34 if star_tier >= 2 else 0.31, 0.28 if star_tier >= 2 else 0.25, star_tier >= 2), torso_tex, leak))
	var cape_w_top := 0.38 if star_tier >= 3 else (0.32 if star_tier >= 2 else 0.24)
	var cape_w_bot := 0.56 if star_tier >= 3 else (0.48 if star_tier >= 2 else 0.34)
	var cape_len := 0.52 if star_tier >= 3 else (0.44 if star_tier >= 2 else 0.28)
	var cape := _make_mesh_node(PapercraftStructures.make_origami_cape_mesh(cape_w_top, cape_w_bot, cape_len), torso_tex, leak, Color("#efe7dc"))
	cape.position = Vector3(0.0, 0.14, -0.14)
	torso.add_child(cape)

	# Sculpted Origami Pauldrons (base + Fold-Merge layers)
	var p_scale := 1.18 if star_tier >= 3 else (1.06 if star_tier >= 2 else 0.90)
	var p_mesh := PapercraftStructures.make_origami_pauldron_mesh(0.18 * p_scale, 0.13 * p_scale, 0.22 * p_scale)
	for side: float in [-1.0, 1.0]:
		var pauldron := _make_mesh_node(p_mesh, equip_tex, leak)
		pauldron.position = Vector3(side * 0.22, 0.14, 0.0)
		pauldron.rotation.z = side * -0.26
		torso.add_child(pauldron)

	for pi in range(mini(fold_patches.size(), 4)):
		var p_tex := PixelHeroArt.get_washi_paper_texture(Color(str(fold_patches[pi])))
		if pi < 2:
			var sx := -0.24 if pi == 0 else 0.24
			var pauldron := _make_mesh_node(PapercraftStructures.make_origami_pauldron_mesh(0.14, 0.10, 0.18), p_tex, leak)
			pauldron.position = Vector3(sx, 0.17, 0.0)
			pauldron.rotation.z = 0.28 if pi == 0 else -0.28
			torso.add_child(pauldron)
		else:
			var fin := _make_wedge(Vector3(0.12, 0.18, 0.22), p_tex, leak)
			fin.position = Vector3(-0.08 if pi == 2 else 0.08, 0.12, -0.26)
			fin.rotation.x = -0.35
			torso.add_child(fin)
	if fold_ratio >= 0.5:
		var wax := _make_mesh_node(PapercraftStructures.make_origami_halo_mesh(0.08, 6), PixelHeroArt.get_washi_paper_texture(Color("#d94e4e")), leak)
		wax.position = Vector3(0.0, 0.04, -0.25)
		torso.add_child(wax)

	if family == "archer":
		var quiver := _make_wedge(Vector3(0.12, 0.30, 0.12), equip_tex, leak)
		quiver.position = Vector3(-0.10, 0.10, -0.20)
		quiver.rotation.z = 0.28
		torso.add_child(quiver)

	# 3-Star Gold Foil Origami Wings
	if star_tier >= 3:
		var gw := Node3D.new()
		gw.name = "GoldWings"
		gw.position = Vector3(0.0, 0.10, -0.20)
		var wing_mesh := PapercraftStructures.make_origami_wing_mesh(0.54, 0.44, 3)
		for side: float in [-1.0, 1.0]:
			var wm := _make_mesh_node(wing_mesh, gold_tex, leak)
			wm.position = Vector3(side * 0.12, 0.06, 0.0)
			wm.scale.x = side
			wm.rotation.y = side * -0.24
			gw.add_child(wm)
		torso.add_child(gw)
	model_root.add_child(torso)

	# Head + Sculpted Faceted Pepakura Helm
	var head := Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0.0, 0.65 + y_off, 0.02)
	var hstyle := _resolve_helm_style(visual_id, family)
	var hmesh := PapercraftStructures.make_faceted_helm_mesh(0.23, 0.42, hstyle)
	head.add_child(_make_mesh_node(hmesh, head_tex, leak))

	match family:
		"warrior":
			if unit_id == "berserker":
				for side: float in [-1.0, 1.0]:
					var horn := _make_wedge(Vector3(0.11, 0.26, 0.14), equip_tex, leak)
					horn.position = Vector3(side * 0.22, 0.42, 0.02)
					horn.rotation.z = side * -0.45
					head.add_child(horn)
			else:
				var crest := _make_wedge(Vector3(0.08, 0.16, 0.28), equip_tex, leak)
				crest.position = Vector3(0.0, 0.45, -0.02)
				head.add_child(crest)
		"archer":
			var hood_tail := _make_wedge(Vector3(0.16, 0.14, 0.28), equip_tex, leak)
			hood_tail.position = Vector3(0.0, 0.34, -0.22)
			hood_tail.rotation.x = 0.35
			head.add_child(hood_tail)
		"spearman":
			for side: float in [-1.0, 1.0]:
				var crest := _make_wedge(Vector3(0.10, 0.24, 0.16), equip_tex, leak)
				crest.position = Vector3(side * 0.16, 0.43, 0.08)
				crest.rotation.z = side * -0.52
				head.add_child(crest)
		"mage":
			var fin := _make_wedge(Vector3(0.08, 0.18, 0.18), equip_tex, leak)
			fin.position = Vector3(0.0, 0.56, -0.06)
			head.add_child(fin)
		"cavalry":
			var plume := _make_wedge(Vector3(0.12, 0.22, 0.32), equip_tex, leak)
			plume.position = Vector3(0.0, 0.45, -0.04)
			plume.rotation.x = -0.25
			head.add_child(plume)
		"duelist":
			for side: float in [-1.0, 1.0]:
				var scarf := _make_wedge(Vector3(0.10, 0.08, 0.34), equip_tex, leak)
				scarf.position = Vector3(side * 0.10, 0.10, -0.26)
				scarf.rotation.y = side * -0.28
				head.add_child(scarf)
	model_root.add_child(head)

	# ArmL + Sculpted Origami Off-hand
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	arm_l.position = Vector3(-0.24, 0.56 + y_off, 0.02)
	var arm_mesh := PapercraftStructures.make_faceted_limb_mesh(0.065, 0.052, 0.24)
	var al_m := _make_mesh_node(arm_mesh, limb_tex, leak, Color("#ebe2d2"))
	al_m.position = Vector3(-0.02, -0.10, 0.0)
	arm_l.add_child(al_m)
	if family == "warrior":
		var sh_style := "tower" if (unit_id == "paladin" or star_tier >= 3) else "kite"
		var sh := _make_mesh_node(PapercraftStructures.make_origami_shield_mesh(0.28, 0.36, sh_style), equip_tex, leak)
		sh.position = Vector3(-0.08, -0.12, 0.12)
		sh.rotation.y = -0.75
		arm_l.add_child(sh)
	elif family == "archer":
		var bow := _make_mesh_node(PapercraftStructures.make_origami_bow_mesh(0.58, 0.20), equip_tex, leak)
		bow.position = Vector3(-0.04, -0.12, 0.18)
		arm_l.add_child(bow)
	elif family == "spearman":
		var sp_sh := "tower" if unit_id in ["sentinel", "glacier_warden", "iron_bastion"] else "buckler"
		var buck := _make_mesh_node(PapercraftStructures.make_origami_shield_mesh(0.24, 0.28, sp_sh), equip_tex, leak)
		buck.position = Vector3(-0.07, -0.10, 0.10)
		buck.rotation.y = -0.70
		arm_l.add_child(buck)
	elif family == "mage":
		var focus := _make_mesh_node(PapercraftStructures.make_origami_halo_mesh(0.11, 6), equip_tex, leak)
		focus.position = Vector3(-0.06, -0.14, 0.14)
		arm_l.add_child(focus)
	elif family == "cavalry":
		var csh := _make_mesh_node(PapercraftStructures.make_origami_shield_mesh(0.24, 0.30, "kite"), equip_tex, leak)
		csh.position = Vector3(-0.08, -0.10, 0.12)
		csh.rotation.y = -0.70
		arm_l.add_child(csh)
	elif family == "duelist":
		var off_style := "katana" if unit_id == "blademaster" or star_tier >= 3 else "twin"
		var off_b := _make_mesh_node(PapercraftStructures.make_origami_sword_mesh(0.36, 0.08, off_style), equip_tex, leak)
		off_b.position = Vector3(-0.05, -0.18, 0.14)
		off_b.rotation.x = 1.05
		arm_l.add_child(off_b)
	model_root.add_child(arm_l)

	# ArmR + Sculpted Origami Primary Weapon
	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	arm_r.position = Vector3(0.24, 0.56 + y_off, 0.02)
	var ar_m := _make_mesh_node(arm_mesh, limb_tex, leak)
	ar_m.position = Vector3(0.02, -0.10, 0.0)
	arm_r.add_child(ar_m)

	var weap := Node3D.new()
	weap.position = Vector3(0.04, -0.18, 0.10)
	match family:
		"warrior":
			var sw_style := "scythe" if visual_id == "doom_reaver" else ("great" if (unit_id == "berserker" or visual_id == "blood_warlord" or star_tier >= 3) else "standard")
			var sw := _make_mesh_node(PapercraftStructures.make_origami_sword_mesh(0.56, 0.11, sw_style), equip_tex, leak)
			weap.add_child(sw)
			weap.rotation.x = 0.65
		"archer":
			var arrow := _make_mesh_node(PapercraftStructures.make_origami_spear_mesh(0.32, 0.09, false), equip_tex, leak)
			arrow.rotation.x = PI * 0.5
			weap.add_child(arrow)
		"spearman":
			var is_halb := unit_id in ["dragoon", "sky_dragoon", "inferno_lancer"] or visual_id in ["sky_dragoon", "inferno_lancer"]
			var sp := _make_mesh_node(PapercraftStructures.make_origami_spear_mesh(0.72, 0.22, is_halb), equip_tex, leak)
			weap.add_child(sp)
			weap.rotation.x = 0.85
		"mage":
			var st_style := "skull" if visual_id in ["necromancer", "necro_lord", "lich_king"] else ("sun" if visual_id in ["pyromancer", "solar_archmage", "meteor_sage"] else "crystal")
			var st := _make_mesh_node(PapercraftStructures.make_origami_staff_mesh(0.62, st_style), equip_tex, leak)
			weap.add_child(st)
			weap.rotation.x = 0.35
		"cavalry":
			var lance := _make_mesh_node(PapercraftStructures.make_origami_spear_mesh(0.76, 0.24, false), equip_tex, leak)
			weap.add_child(lance)
			weap.rotation.x = 0.95
		"duelist":
			if unit_id == "blademaster" or visual_id == "celestial_blade":
				var pw := Node3D.new()
				pw.name = "SpinProp"
				pw.position = Vector3(0.0, 0.16, 0.12)
				for wi in range(4):
					var fblade := _make_wedge(Vector3(0.09, 0.24, 0.03), equip_tex, leak)
					fblade.rotation.z = float(wi) * PI * 0.5
					fblade.position = Vector3(cos(float(wi) * PI * 0.5) * 0.10, sin(float(wi) * PI * 0.5) * 0.10, 0.0)
					pw.add_child(fblade)
				weap.add_child(pw)
			else:
				var d_style := "katana" if star_tier >= 3 else "twin"
				var sb := _make_mesh_node(PapercraftStructures.make_origami_sword_mesh(0.42, 0.09, d_style), equip_tex, leak)
				weap.add_child(sb)
				weap.rotation.x = 0.85
	arm_r.add_child(weap)
	model_root.add_child(arm_r)

	if star_tier == 2:
		_apply_tier2_3d_parts(unit_id, head, torso, arm_l, arm_r, mount_node, equip_tex, leak)
	elif star_tier >= 3 and tier3_id != "":
		_apply_tier3_3d_parts(tier3_id, head, torso, arm_l, arm_r, mount_node, equip_tex, leak)

	hinge.set_meta("is_volumetric", true)
	hinge.set_meta("family", family)
	hinge.set_meta("base_yaw", 0.52)
	hinge.set_meta("model_root", model_root)
	hinge.set_meta("leg_l", leg_l)
	hinge.set_meta("leg_r", leg_r)
	hinge.set_meta("arm_l", arm_l)
	hinge.set_meta("arm_r", arm_r)
	hinge.set_meta("torso", torso)
	hinge.set_meta("head", head)

static func _apply_tier2_3d_parts(unit_id: String, head: Node3D, torso: Node3D, arm_l: Node3D, _arm_r: Node3D, mount_node: Node3D, equip_tex: Texture2D, leak: Color) -> void:
	match unit_id:
		"paladin":
			var halo := _make_mesh_node(PapercraftStructures.make_origami_halo_mesh(0.20, 6), equip_tex, leak)
			halo.position = Vector3(0.0, 0.50, -0.06)
			head.add_child(halo)
		"berserker":
			for side: float in [-1.0, 1.0]:
				var spk := _make_wedge(Vector3(0.14, 0.22, 0.14), equip_tex, leak)
				spk.position = Vector3(side * 0.26, 0.22, 0.0)
				spk.rotation.z = side * -0.45
				torso.add_child(spk)
		"marksman", "trapper":
			var wing := PapercraftStructures.make_origami_wing_mesh(0.32, 0.24, 2)
			for side: float in [-1.0, 1.0]:
				var wm := _make_mesh_node(wing, equip_tex, leak)
				wm.position = Vector3(side * 0.14, 0.10, -0.18)
				wm.scale.x = side
				wm.rotation.y = side * -0.25
				torso.add_child(wm)
		"dragoon", "sentinel":
			for side: float in [-1.0, 1.0]:
				var fin := _make_wedge(Vector3(0.10, 0.26, 0.16), equip_tex, leak)
				fin.position = Vector3(side * 0.18, 0.45, 0.02)
				fin.rotation.z = side * -0.45
				head.add_child(fin)
		"pyromancer", "necromancer":
			var crown := _make_mesh_node(PapercraftStructures.make_origami_crown_mesh(0.16, 0.14, 5), equip_tex, leak)
			crown.position = Vector3(0.0, 0.46, 0.0)
			head.add_child(crown)
		"lancer_knight":
			if mount_node != null:
				var crest := _make_wedge(Vector3(0.12, 0.18, 0.24), equip_tex, leak)
				crest.position = Vector3(0.0, 0.28, 0.30)
				mount_node.add_child(crest)
		"clockwork":
			if mount_node != null:
				for side: float in [-1.0, 1.0]:
					var side_p := _make_mesh_node(PapercraftStructures.make_origami_pauldron_mesh(0.14, 0.14, 0.42), equip_tex, leak)
					side_p.position = Vector3(side * 0.28, -0.02, 0.0)
					mount_node.add_child(side_p)
		"assassin", "blademaster":
			for side: float in [-1.0, 1.0]:
				var tail := _make_wedge(Vector3(0.08, 0.10, 0.36), equip_tex, leak)
				tail.position = Vector3(side * 0.12, 0.14, -0.28)
				tail.rotation.y = side * -0.22
				head.add_child(tail)
		_:
			var sh := _make_mesh_node(PapercraftStructures.make_origami_pauldron_mesh(0.14, 0.10, 0.14), equip_tex, leak)
			sh.position = Vector3(-0.08, -0.06, 0.08)
			arm_l.add_child(sh)

static func _apply_tier3_3d_parts(tier3_id: String, head: Node3D, torso: Node3D, arm_l: Node3D, arm_r: Node3D, mount_node: Node3D, equip_tex: Texture2D, leak: Color) -> void:
	var gold_tex := PapercraftStructures.get_net_tex("prop_gold_foil.png")
	var blade_tex := PapercraftStructures.get_net_tex("prop_blade_silver.png")
	var crim_tex := PixelHeroArt.get_washi_paper_texture(Color("#a83c36"))
	var ice_tex := PixelHeroArt.get_washi_paper_texture(Color("#9ec8d0"))

	match tier3_id:
		"seraph_guard", "veil_judge":
			var halo := _make_mesh_node(PapercraftStructures.make_origami_halo_mesh(0.28, 8), gold_tex, leak)
			halo.position = Vector3(0.0, 0.56, -0.06)
			halo.rotation.z = 0.14 if tier3_id == "veil_judge" else 0.0
			head.add_child(halo)
			var crown := _make_mesh_node(PapercraftStructures.make_origami_crown_mesh(0.16, 0.14, 5), gold_tex, leak)
			crown.position = Vector3(0.0, 0.43, 0.0)
			head.add_child(crown)
			var big_sh := _make_mesh_node(PapercraftStructures.make_origami_shield_mesh(0.34, 0.46, "tower"), equip_tex, leak)
			big_sh.position = Vector3(-0.10, -0.10, 0.14)
			big_sh.rotation.y = -0.75
			arm_l.add_child(big_sh)
		"blood_warlord", "doom_reaver":
			var h_tex := crim_tex if tier3_id == "blood_warlord" else blade_tex
			for side: float in [-1.0, 1.0]:
				var horn := _make_wedge(Vector3(0.12, 0.34, 0.14), h_tex, leak)
				horn.position = Vector3(side * 0.25, 0.46, 0.04)
				horn.rotation.z = side * -0.58
				head.add_child(horn)
				var spk := _make_wedge(Vector3(0.16, 0.24, 0.18), equip_tex, leak)
				spk.position = Vector3(side * 0.28, 0.20, 0.0)
				spk.rotation.z = side * -0.45
				torso.add_child(spk)
			if tier3_id == "doom_reaver":
				var scythe := _make_mesh_node(PapercraftStructures.make_origami_sword_mesh(0.56, 0.14, "scythe"), equip_tex, leak)
				scythe.position = Vector3(0.04, 0.12, 0.14)
				scythe.rotation.x = 0.55
				arm_r.add_child(scythe)
		"sniper_lord", "star_archer":
			var jmesh := PapercraftStructures.make_origami_wing_mesh(0.46, 0.34, 2)
			for side: float in [-1.0, 1.0]:
				var dwing := _make_mesh_node(jmesh, gold_tex if tier3_id == "star_archer" else equip_tex, leak)
				dwing.position = Vector3(side * 0.14, 0.10, -0.22)
				dwing.scale.x = side
				dwing.rotation.y = side * -0.28
				torso.add_child(dwing)
			var crown := _make_mesh_node(PapercraftStructures.make_origami_crown_mesh(0.15, 0.12, 5), gold_tex, leak)
			crown.position = Vector3(0.0, 0.44, 0.0)
			head.add_child(crown)
		"frost_ranger", "tempest_hunter":
			var wtex := ice_tex if tier3_id == "frost_ranger" else equip_tex
			var cmesh := PapercraftStructures.make_origami_wing_mesh(0.42, 0.36, 3)
			for side: float in [-1.0, 1.0]:
				var cw := _make_mesh_node(cmesh, wtex, leak)
				cw.position = Vector3(side * 0.16, 0.12, -0.18)
				cw.scale.x = side
				cw.rotation.y = side * -0.20
				torso.add_child(cw)
		"sky_dragoon", "inferno_lancer":
			var dtex := gold_tex if tier3_id == "sky_dragoon" else crim_tex
			var dwmesh := PapercraftStructures.make_origami_wing_mesh(0.56, 0.42, 3)
			for side: float in [-1.0, 1.0]:
				var plume := _make_wedge(Vector3(0.12, 0.32, 0.22), dtex, leak)
				plume.position = Vector3(side * 0.20, 0.46, 0.04)
				plume.rotation.z = side * -0.48
				head.add_child(plume)
				var dw := _make_mesh_node(dwmesh, dtex, leak)
				dw.position = Vector3(side * 0.14, 0.14, -0.20)
				dw.scale.x = side
				dw.rotation.y = side * -0.22
				torso.add_child(dw)
		"glacier_warden", "iron_bastion":
			var btex := ice_tex if tier3_id == "glacier_warden" else equip_tex
			var crown := _make_mesh_node(PapercraftStructures.make_origami_crown_mesh(0.20, 0.15, 6), btex, leak)
			crown.position = Vector3(0.0, 0.44, 0.0)
			head.add_child(crown)
			var fort_sh := _make_mesh_node(PapercraftStructures.make_origami_shield_mesh(0.38, 0.48, "tower"), btex, leak)
			fort_sh.position = Vector3(-0.08, -0.10, 0.14)
			fort_sh.rotation.y = -0.75
			arm_l.add_child(fort_sh)
		"solar_archmage", "meteor_sage":
			var orbit := Node3D.new()
			orbit.name = "SpinProp"
			orbit.position = Vector3(0.0, 0.28, -0.18)
			var sun_tex := gold_tex if tier3_id == "solar_archmage" else crim_tex
			var sun_ring := _make_mesh_node(PapercraftStructures.make_origami_halo_mesh(0.36, 8), sun_tex, leak)
			orbit.add_child(sun_ring)
			torso.add_child(orbit)
		"necro_lord", "lich_king":
			var crown := _make_mesh_node(PapercraftStructures.make_origami_crown_mesh(0.18, 0.18, 6), gold_tex, leak)
			crown.position = Vector3(0.0, 0.44, 0.0)
			head.add_child(crown)
			for side: float in [-1.0, 1.0]:
				var grim := _make_mesh_node(PapercraftStructures.make_origami_shield_mesh(0.16, 0.20, "kite"), equip_tex, leak)
				grim.position = Vector3(side * 0.30, 0.22, -0.10)
				grim.rotation.y = side * 0.45
				torso.add_child(grim)
		"sun_cavalier", "dawn_breaker":
			var halo := _make_mesh_node(PapercraftStructures.make_origami_halo_mesh(0.24, 8), gold_tex, leak)
			halo.position = Vector3(0.0, 0.54, -0.06)
			head.add_child(halo)
			if mount_node != null:
				for side: float in [-1.0, 1.0]:
					var pw := _make_mesh_node(PapercraftStructures.make_origami_wing_mesh(0.42, 0.32, 3), gold_tex, leak)
					pw.position = Vector3(side * 0.22, 0.14, 0.0)
					pw.scale.x = side
					pw.rotation.y = side * -0.25
					mount_node.add_child(pw)
		"iron_chariot", "chrono_knight":
			if mount_node != null:
				for side: float in [-1.0, 1.0]:
					var tread := _make_mesh_node(PapercraftStructures.make_origami_pauldron_mesh(0.16, 0.18, 0.58), equip_tex, leak)
					tread.position = Vector3(side * 0.28, -0.04, 0.0)
					mount_node.add_child(tread)
			if tier3_id == "chrono_knight":
				var gear := _make_mesh_node(PapercraftStructures.make_origami_halo_mesh(0.32, 8), gold_tex, leak)
				gear.name = "SpinProp"
				gear.position = Vector3(0.0, 0.14, -0.30)
				torso.add_child(gear)
		"phantom_blade", "night_reaper":
			for side: float in [-1.0, 1.0]:
				var tail := _make_wedge(Vector3(0.10, 0.10, 0.46), crim_tex if tier3_id == "night_reaper" else equip_tex, leak)
				tail.position = Vector3(side * 0.14, 0.08, -0.32)
				tail.rotation.y = side * -0.25
				head.add_child(tail)
		"shadowless_sage", "celestial_blade":
			var halo_sw := Node3D.new()
			halo_sw.name = "SpinProp"
			halo_sw.position = Vector3(0.0, 0.16, -0.28)
			var btex := gold_tex if tier3_id == "celestial_blade" else blade_tex
			for si in range(6):
				var ang := float(si) * (TAU / 6.0)
				var b := _make_mesh_node(PapercraftStructures.make_origami_sword_mesh(0.28, 0.06, "twin"), btex, leak)
				b.position = Vector3(cos(ang) * 0.24, sin(ang) * 0.24, 0.0)
				b.rotation.z = ang - PI * 0.5
				halo_sw.add_child(b)
			torso.add_child(halo_sw)

static func _build_enemy_origami(hinge: Node3D, unit_id: String, leak: Color) -> void:
	var is_boss := unit_id.begins_with("boss:")
	var key := unit_id.replace("enemy:", "").replace("boss:", "")
	var pack_dir := ("boss_%s" % key) if is_boss else ("enemy_%s" % key)
	if TOY_2MV_ENEMY_UNITS.has(pack_dir):
		_build_toy_2mv_actor(hinge, TOY_2MV_ENEMY_UNITS[pack_dir], "enemy", -0.52, false)
		return
	var sc := 1.38 if is_boss else 1.0

	var model_root := Node3D.new()
	model_root.name = "ModelRoot"
	model_root.rotation.y = -0.52
	hinge.add_child(model_root)

	var leg_l := Node3D.new(); leg_l.name = "LegL"; leg_l.position = Vector3(-0.13 * sc, 0.28 * sc, 0.0)
	var leg_r := Node3D.new(); leg_r.name = "LegR"; leg_r.position = Vector3(0.13 * sc, 0.28 * sc, 0.0)
	var torso := Node3D.new(); torso.name = "Torso"; torso.position = Vector3(0.0, 0.28 * sc, 0.0)
	var head := Node3D.new(); head.name = "HeadPivot"; head.position = Vector3(0.0, 0.68 * sc, 0.0)
	var arm_l := Node3D.new(); arm_l.name = "ArmL"; arm_l.position = Vector3(-0.28 * sc, 0.60 * sc, 0.0)
	var arm_r := Node3D.new(); arm_r.name = "ArmR"; arm_r.position = Vector3(0.28 * sc, 0.60 * sc, 0.0)

	if _has_glb_part(pack_dir, "head") and _has_glb_part(pack_dir, "torso"):
		var ll_m := _spawn_glb_part(pack_dir, "leg", 0.28 * sc, leak, true)
		ll_m.position.y = -0.28 * sc
		leg_l.add_child(ll_m)
		var lr_m := _spawn_glb_part(pack_dir, "leg", 0.28 * sc, leak, false)
		lr_m.position.y = -0.28 * sc
		leg_r.add_child(lr_m)

		var t_m := _spawn_glb_part(pack_dir, "torso", 0.44 * sc, leak, false)
		torso.add_child(t_m)
		var h_m := _spawn_glb_part(pack_dir, "head", 0.36 * sc, leak, false)
		head.add_child(h_m)

		var al_m := _spawn_glb_part(pack_dir, "arm", 0.34 * sc, leak, true)
		al_m.position.y = -0.26 * sc
		arm_l.add_child(al_m)
		var ar_m := _spawn_glb_part(pack_dir, "arm", 0.34 * sc, leak, false)
		ar_m.position.y = -0.26 * sc
		arm_r.add_child(ar_m)

		if _has_glb_part(pack_dir, "weapon"):
			var wp_m := _spawn_glb_part(pack_dir, "weapon", 0.48 * sc, leak, false)
			wp_m.position = Vector3(0.04 * sc, -0.24 * sc, 0.14 * sc)
			wp_m.rotation = Vector3(0.45, 0.0, -0.18)
			arm_r.add_child(wp_m)
		if _has_glb_part(pack_dir, "shield") and key in ["mold", "collector", "red_stamp", "shred_roller"]:
			var sh_m := _spawn_glb_part(pack_dir, "shield", 0.36 * sc, leak, false)
			sh_m.position = Vector3(-0.08 * sc, -0.18 * sc, 0.14 * sc)
			arm_l.add_child(sh_m)
		if key == "shred_roller":
			var blade_tex := PapercraftStructures.get_net_tex("prop_blade_silver.png")
			var drum := MeshInstance3D.new()
			drum.name = "SpinProp"
			var dcm := CylinderMesh.new()
			dcm.top_radius = 0.20 * sc; dcm.bottom_radius = 0.20 * sc; dcm.height = 0.68 * sc; dcm.radial_segments = 10
			drum.mesh = dcm
			drum.material_override = _make_net_mat(blade_tex, leak)
			drum.rotation.z = PI * 0.5
			drum.position = Vector3(0.0, 0.18 * sc, 0.30 * sc)
			torso.add_child(drum)
	else:
		var tex_name := "boss_%s.png" % key if is_boss else "enemy_%s.png" % key
		var etex := PapercraftStructures.get_net_tex(tex_name)
		var ll := _make_net_box(Vector3(0.13, 0.22, 0.14), etex, leak, Color("#e8e0d5"))
		ll.position.y = -0.11; leg_l.add_child(ll)
		var lr := _make_net_box(Vector3(0.13, 0.22, 0.14), etex, leak)
		lr.position.y = -0.11; leg_r.add_child(lr)
		torso.add_child(_make_net_box(Vector3(0.42, 0.44, 0.32), etex, leak))

	model_root.add_child(leg_l)
	model_root.add_child(leg_r)
	model_root.add_child(torso)
	model_root.add_child(head)
	model_root.add_child(arm_l)
	model_root.add_child(arm_r)

	hinge.set_meta("is_volumetric", true)
	hinge.set_meta("base_yaw", -0.52)
	hinge.set_meta("model_root", model_root)
	hinge.set_meta("leg_l", leg_l)
	hinge.set_meta("leg_r", leg_r)
	hinge.set_meta("arm_l", arm_l)
	hinge.set_meta("arm_r", arm_r)
	hinge.set_meta("torso", torso)
	hinge.set_meta("head", head)

static func _linear_leg_angle(phase: float, amp: float) -> float:
	var u := fmod(phase / PI, 2.0)
	if u < 0.0:
		u += 2.0
	if u >= 1.0:
		return amp * (3.0 - 2.0 * u)
	var e := u * u * (3.0 - 2.0 * u)
	return amp * (2.0 * e - 1.0)

static func step_actor_anim(hinge: Node3D, ent: Dictionary, real_dt: float, base_x: float, base_z: float, reduce_flash: bool) -> float:
	var state: String = str(ent.get("anim_state", "idle"))
	var fam := str(hinge.get_meta("family", ""))
	var atk_pitch := 0.0
	var atk_swing := 0.0
	var arm_l_atk := 0.0
	var torso_atk_yaw := 0.0
	var is_attacking := false
	if state == "attack":
		is_attacking = true
		ent["anim_t"] = float(ent.get("anim_t", 0.0)) + real_dt
		var at := float(ent["anim_t"])
		if at < 0.095:
			var p := at / 0.095
			match fam:
				"archer":
					atk_pitch = 0.05 * p
					arm_l_atk = lerpf(0.0, -1.35, p)
					atk_swing = lerpf(0.0, -0.95, p)
					torso_atk_yaw = lerpf(0.0, -0.38, p)
				"spearman":
					atk_pitch = 0.10 * p
					atk_swing = lerpf(0.0, 0.45, p)
					torso_atk_yaw = lerpf(0.0, -0.22, p)
				"mage":
					atk_pitch = 0.12 * p
					atk_swing = lerpf(0.0, -1.40, p)
					arm_l_atk = lerpf(0.0, -0.95, p)
				"cavalry":
					atk_pitch = -0.14 * p
					atk_swing = lerpf(0.0, -0.95, p)
				"duelist":
					atk_pitch = 0.08 * p
					atk_swing = lerpf(0.0, -1.35, p)
					arm_l_atk = lerpf(0.0, 1.10, p)
					torso_atk_yaw = lerpf(0.0, -0.42, p)
				_:
					atk_pitch = 0.14 * p
					atk_swing = lerpf(0.0, -1.55, p)
					arm_l_atk = lerpf(0.0, -0.55, p)
					torso_atk_yaw = lerpf(0.0, -0.25, p)
		elif at < 0.28:
			var p := (at - 0.095) / 0.185
			match fam:
				"archer":
					atk_pitch = lerpf(0.05, -0.06, p)
					arm_l_atk = -1.35
					atk_swing = lerpf(-0.95, 0.25, p)
					torso_atk_yaw = -0.38
				"spearman":
					atk_pitch = lerpf(0.10, -0.24, p)
					atk_swing = lerpf(0.45, -1.25, p)
					torso_atk_yaw = lerpf(-0.22, 0.24, p)
				"mage":
					atk_pitch = lerpf(0.12, -0.14, p)
					atk_swing = lerpf(-1.40, -0.65, p)
					arm_l_atk = -0.95
				"cavalry":
					atk_pitch = lerpf(-0.14, -0.28, p)
					atk_swing = lerpf(-0.95, -1.35, p)
				"duelist":
					atk_pitch = lerpf(0.08, -0.18, p)
					atk_swing = lerpf(-1.35, 1.25, p)
					arm_l_atk = lerpf(1.10, -1.25, p)
					torso_atk_yaw = lerpf(-0.42, 0.42, p)
				_:
					atk_pitch = lerpf(0.14, -0.24, p)
					atk_swing = lerpf(-1.55, 1.45, p)
					arm_l_atk = -0.55
					torso_atk_yaw = lerpf(-0.25, 0.32, p)
		else:
			ent["anim_state"] = "idle"
			ent["anim_t"] = 0.0
			is_attacking = false

	var ft := float(ent.get("flash_t", 0.0))
	if ft > 0.0:
		ft = maxf(0.0, ft - real_dt)
		ent["flash_t"] = ft
	var flash_v := clampf(ft / 0.13, 0.0, 1.0) * (0.55 if reduce_flash else 1.0)
	var tint := Color.WHITE
	if float(ent.get("buff_t", 0.0)) > 0.0:
		tint = Color(1.08, 1.05, 0.88, 1.0)
	elif float(ent.get("sealed_t", 0.0)) > 0.0:
		tint = Color(0.62, 0.58, 0.72, 1.0)
	if hinge.has_meta("cutout_mats"):
		for sm: ShaderMaterial in hinge.get_meta("cutout_mats"):
			if is_instance_valid(sm):
				sm.set_shader_parameter("flash_amount", flash_v)
				sm.set_shader_parameter("tint_color", tint)
	if hinge.has_meta("toy_mats"):
		for tm: StandardMaterial3D in hinge.get_meta("toy_mats"):
			if is_instance_valid(tm):
				var base_c: Color = tm.get_meta("base_albedo", Color.WHITE)
				tm.albedo_color = Color(base_c.r * tint.r, base_c.g * tint.g, base_c.b * tint.b, base_c.a * tint.a)
				if flash_v > 0.01:
					tm.emission_enabled = true
					tm.emission = Color.WHITE
					tm.emission_energy_multiplier = flash_v * 1.4
				else:
					tm.emission_enabled = bool(tm.get_meta("base_emission_enabled", false))
					tm.emission = tm.get_meta("base_emission", Color.BLACK)
					tm.emission_energy_multiplier = float(tm.get_meta("base_emission_energy", 1.0))

	var px := float(ent.get("prev_x", base_x))
	var pz := float(ent.get("prev_z", base_z))
	var moved := Vector2(base_x - px, base_z - pz).length()
	ent["prev_x"] = base_x
	ent["prev_z"] = base_z
	var wp := float(ent.get("walk_phase", 0.0))
	if moved > 0.0005:
		wp += moved / 0.54 * PI
		ent["walk_phase"] = wp

	var f: PaperMotion.FlapSpring = ent.get("flap")
	var flap_fold := 0.0
	var flap_twist := 0.0
	if f != null:
		f.step_dt(real_dt)
		flap_fold = f.get_fold_angle(-PI * 0.48)
		flap_twist = f.get_twist_angle(0.08)

	var walking := bool(ent.get("is_walking", false))
	var lean_res := PaperMotion.step_lean_spring(float(ent.get("lean", 0.0)), float(ent.get("lean_vel", 0.0)), -0.075 if walking else 0.0, real_dt)
	ent["lean"] = lean_res.x
	ent["lean_vel"] = lean_res.y

	var bt := float(ent.get("breath_t", 0.0)) + real_dt * 2.0
	ent["breath_t"] = bt
	var hpitch := float(ent.get("hit_pitch", 0.0))
	if absf(hpitch) > 0.002:
		hpitch = lerpf(hpitch, 0.0, clampf(13.0 * real_dt, 0.0, 1.0))
		ent["hit_pitch"] = hpitch

	var skill_y := 0.0
	var skill_yaw := 0.0
	var sk_t := float(ent.get("skill_anim_t", 0.0))
	if sk_t > 0.0:
		sk_t = maxf(0.0, sk_t - real_dt)
		ent["skill_anim_t"] = sk_t
		var prog := 1.0 - (sk_t / 0.44)
		skill_y = sin(prog * PI) * 0.36
		skill_yaw = prog * TAU

	var cheer_y := 0.0
	var cheer_yaw := 0.0
	var ch_t := float(ent.get("cheer_t", 0.0))
	if ch_t > 0.0:
		ch_t = maxf(0.0, ch_t - real_dt)
		ent["cheer_t"] = ch_t
		var cp := 1.0 - (ch_t / 0.55)
		cheer_y = absf(sin(cp * PI * 2.0)) * 0.24
		cheer_yaw = cp * TAU

	if hinge.has_meta("anim_player"):
		_step_rig_locomotion(hinge.get_meta("anim_player") as AnimationPlayer, walking)
		var rig_root := hinge.get_meta("model_root") as Node3D
		rig_root.rotation.y = float(hinge.get_meta("base_yaw", 0.52)) + skill_yaw + cheer_yaw
		hinge.scale = Vector3.ONE
		return skill_y + cheer_y

	var w_bob := 0.0
	if hinge.has_meta("is_volumetric"):
		var model_root: Node3D = hinge.get_meta("model_root") as Node3D
		var leg_l: Node3D = hinge.get_meta("leg_l") as Node3D
		var leg_r: Node3D = hinge.get_meta("leg_r") as Node3D
		var arm_l: Node3D = hinge.get_meta("arm_l") as Node3D
		var arm_r: Node3D = hinge.get_meta("arm_r") as Node3D
		var torso: Node3D = hinge.get_meta("torso") as Node3D
		var head: Node3D = hinge.get_meta("head") as Node3D
		var base_yaw := float(hinge.get_meta("base_yaw", 0.52))

		if walking:
			w_bob += absf(sin(wp)) * (0.09 if hinge.has_meta("is_toy_2mv") else (0.072 if fam == "cavalry" else 0.048))
			leg_l.rotation.x = _linear_leg_angle(wp, 0.52)
			leg_r.rotation.x = _linear_leg_angle(wp + PI, 0.52)
			arm_l.rotation.x = (-cos(wp) * 0.42) + arm_l_atk
			arm_r.rotation.x = cos(wp) * 0.36 + atk_swing
			torso.rotation.y = sin(wp) * 0.08 + torso_atk_yaw
			head.rotation.z = sin(wp * 2.0) * 0.04
		else:
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, clampf(16.0 * real_dt, 0.0, 1.0))
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, clampf(16.0 * real_dt, 0.0, 1.0))
			arm_l.rotation.x = lerpf(arm_l.rotation.x, arm_l_atk + sin(bt * 0.8) * 0.06, clampf(18.0 * real_dt, 0.0, 1.0))
			arm_r.rotation.x = lerpf(arm_r.rotation.x, atk_swing + cos(bt * 0.8) * 0.06, clampf(22.0 * real_dt, 0.0, 1.0))
			torso.rotation.y = lerpf(torso.rotation.y, torso_atk_yaw, clampf(16.0 * real_dt, 0.0, 1.0))
			head.rotation.z = sin(bt * 0.63) * 0.03
		if is_instance_valid(model_root):
			model_root.rotation.y = base_yaw + skill_yaw + cheer_yaw + flap_twist
			if hinge.has_meta("spin_prop"):
				var sp_node := hinge.get_meta("spin_prop") as Node3D
				if is_instance_valid(sp_node):
					sp_node.rotation.z += real_dt * (15.6 if (is_attacking and fam == "mage") else 5.2)
			if hinge.has_meta("gold_wings"):
				var gw_node := hinge.get_meta("gold_wings") as Node3D
				if is_instance_valid(gw_node):
					gw_node.rotation.x = sin(bt * 2.2) * 0.08

	var breath_fold := sin(bt) * 0.015
	hinge.rotation.x = flap_fold + lean_res.x + hpitch + atk_pitch + breath_fold
	hinge.rotation.z = sin(wp) * (0.075 if hinge.has_meta("is_toy_2mv") else 0.045) if walking else sin(bt * 0.7) * 0.018
	if hinge.has_meta("is_toy_2mv"):
		var sq := 1.0 + (absf(sin(wp)) * 0.055 if walking else sin(bt) * 0.014) + (0.04 if is_attacking else 0.0)
		var inv_sq := 1.0 / sqrt(maxf(sq, 0.85))
		hinge.scale = Vector3(inv_sq, sq, inv_sq)
	else:
		hinge.scale = Vector3.ONE
	return w_bob + skill_y + cheer_y
