class_name ClawPrizeSpawner
extends RefCounted

## Option A: Unified 4-Variant Transparent Capsule Ecosystem (2-Tier Stacking).
## Every prize shows its 3D hero figurine inside a clear capsule dome, with 4 distinct physics/visual shells:
## 1. capsule_standard (balanced friction, common/all heroes)
## 2. capsule_ring (top physical 'ㄷ' brass keyring loop -> l_hook snag specialty)
## 3. capsule_metal_hex (heavy angled metallic frame + magnetic -> magnet_coil / power_grip specialty)
## 4. capsule_tumbler (eccentric CoM + low-friction roll + magnetic -> rubber_tip specialty)

var _stage: StageBase
var _cap_container: Node3D
var _capsules: Array[Dictionary] = []
var _lod_cache: Dictionary = {}
var _fig_mat: Material = null
var _hero_fig_mats: Dictionary = {}
var _last_contact_sfx_ms: int = 0

# Shared Capsule MultiMeshes
var _cap_bottom_mm: MultiMeshInstance3D
var _cap_seam_mm: MultiMeshInstance3D
var _cap_top_mm: MultiMeshInstance3D
var _ring_loop_mm: MultiMeshInstance3D
var _metal_rib_mm: MultiMeshInstance3D
var _tumbler_weight_mm: MultiMeshInstance3D
var _cap_shadow_mm: MultiMeshInstance3D
var _build_target_ring_mm: MultiMeshInstance3D
var _ring_pulse_t: float = 0.0
var _active_build_rings: int = 0


func _init(stage: StageBase) -> void:
	_stage = stage


func get_capsules() -> Array[Dictionary]:
	return _capsules


func get_prize_counts() -> Dictionary:
	var counts := {
		"capsule_standard": 0,
		"capsule_ring": 0,
		"capsule_metal_hex": 0,
		"capsule_tumbler": 0,
	}
	for entry in _capsules:
		var pk := String(entry.get("phys_key", "capsule_standard"))
		counts[pk] = int(counts.get(pk, 0)) + 1
	return counts


func build_multimeshes() -> void:
	_cap_container = Node3D.new()
	_cap_container.name = "Capsules"
	_stage.add_child(_cap_container)

	var prof := ProfileManager.profile
	var rad_seg := prof.capsule_radial_segments if prof != null else 12
	var rings := prof.capsule_rings if prof != null else 6
	var max_n := prof.max_capsules if prof != null else 18

	var bot_mesh := _build_hollow_hemisphere_mesh(1.0, rad_seg, rings)
	var bot_mat := StandardMaterial3D.new()
	bot_mat.vertex_color_use_as_albedo = true; bot_mat.roughness = 0.09; bot_mat.metallic = 0.06
	bot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var allow_cc := prof != null and prof.enable_clearcoat
	bot_mat.clearcoat_enabled = allow_cc
	bot_mat.clearcoat = 0.85 if allow_cc else 0.0
	bot_mat.clearcoat_roughness = 0.06
	bot_mat.backlight_enabled = true; bot_mat.backlight = Color("#4a3e34")
	bot_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bot_mesh.surface_set_material(0, bot_mat)
	_cap_bottom_mm = _make_mm("CapsuleBottomMM", bot_mesh, max_n, true)

	var seam_mesh := TorusMesh.new()
	seam_mesh.inner_radius = 0.972; seam_mesh.outer_radius = 1.016
	seam_mesh.rings = rad_seg; seam_mesh.ring_segments = 6
	var seam_mat := StandardMaterial3D.new()
	seam_mat.albedo_color = Color("#cfa24c"); seam_mat.metallic = 0.78; seam_mat.roughness = 0.24
	seam_mesh.material = seam_mat
	_cap_seam_mm = _make_mm("CapsuleSeamMM", seam_mesh, max_n, false)

	var top_mesh := _build_hollow_hemisphere_mesh(1.01, rad_seg, rings)
	if ResourceLoader.exists("res://scripts/shaders/capsule_glass_dome.gdshader"):
		var gsm := ShaderMaterial.new()
		gsm.shader = load("res://scripts/shaders/capsule_glass_dome.gdshader")
		top_mesh.surface_set_material(0, gsm)
	else:
		var top_mat := StandardMaterial3D.new()
		top_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.24); top_mat.roughness = 0.05
		top_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		top_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		top_mesh.surface_set_material(0, top_mat)
	_cap_top_mm = _make_mm("CapsuleTopMM", top_mesh, max_n, false)

	# Variant 2 visual: Brass keyring loop on top of capsule_ring
	var loop_mesh := TorusMesh.new()
	loop_mesh.inner_radius = 0.026; loop_mesh.outer_radius = 0.040
	loop_mesh.rings = 10; loop_mesh.ring_segments = 5
	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color("#c89d4c"); brass_mat.roughness = 0.24; brass_mat.metallic = 0.88
	loop_mesh.material = brass_mat
	_ring_loop_mm = _make_mm("CapsuleBrassRingMM", loop_mesh, 8, false)

	# Variant 3 visual: Hexagonal metallic equatorial band on capsule_metal_hex (keeps clear dome visible!)
	var rib_mesh := TorusMesh.new()
	rib_mesh.inner_radius = 0.188; rib_mesh.outer_radius = 0.208
	rib_mesh.rings = 6; rib_mesh.ring_segments = 4
	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color("#b4bac6"); metal_mat.roughness = 0.22; metal_mat.metallic = 0.84
	rib_mesh.material = metal_mat
	_metal_rib_mm = _make_mm("CapsuleMetalHexMM", rib_mesh, 8, false)

	# Variant 4 visual: Weighted brass ballast base on capsule_tumbler
	var weight_mesh := CylinderMesh.new()
	weight_mesh.top_radius = 0.13; weight_mesh.bottom_radius = 0.08; weight_mesh.height = 0.055; weight_mesh.radial_segments = 10
	var weight_mat := StandardMaterial3D.new()
	weight_mat.albedo_color = Color("#b88a56"); weight_mat.roughness = 0.28; weight_mat.metallic = 0.72
	weight_mesh.material = weight_mat
	_tumbler_weight_mm = _make_mm("CapsuleTumblerWeightMM", weight_mesh, 8, false)

	# 1-draw soft radial contact shadow disc under resting capsules on the marble deck
	var sh_quad := QuadMesh.new()
	sh_quad.size = Vector2(2.35, 2.35)
	sh_quad.orientation = PlaneMesh.FACE_Y
	var sh_code := Shader.new()
	sh_code.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_back;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	float a = exp(-r2 * 3.1) * (1.0 - smoothstep(0.58, 1.0, r2)) * 0.44;
	ALBEDO = vec3(0.14, 0.09, 0.06);
	ALPHA = a * COLOR.a;
}
"""
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = sh_code
	sh_quad.material = sh_mat
	_cap_shadow_mm = _make_mm("CapsuleShadowMM", sh_quad, max_n, true)

	# Phase 1: 1-draw Build Target Ring under capsules matching owned hero (Gold) or 1-away synergy (Synergy color)
	var btr_quad := QuadMesh.new()
	btr_quad.size = Vector2(2.75, 2.75)
	btr_quad.orientation = PlaneMesh.FACE_Y
	var btr_code := Shader.new()
	btr_code.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_back;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring = smoothstep(0.60, 0.72, r) * (1.0 - smoothstep(0.84, 0.96, r));
	float inner_glow = (1.0 - smoothstep(0.42, 0.74, r)) * 0.16;
	ALBEDO = COLOR.rgb * 1.25;
	ALPHA = clamp((ring * 0.92 + inner_glow) * COLOR.a, 0.0, 1.0);
}
"""
	var btr_mat := ShaderMaterial.new()
	btr_mat.shader = btr_code
	btr_quad.material = btr_mat
	_build_target_ring_mm = _make_mm("CapsuleBuildTargetRingMM", btr_quad, max_n, true)


func _make_mm(node_name: String, mesh: Mesh, count: int, use_colors: bool) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = use_colors
	mm.mesh = mesh
	mm.instance_count = count
	mmi.multimesh = mm
	_stage.add_child(mmi)
	return mmi


const TUTORIAL_TARGET_XZ := Vector2(0.35, -0.22)


func has_tutorial_target_capsule() -> bool:
	if _capsules.size() != 1:
		return false
	var e: Dictionary = _capsules[0]
	return bool(e.get("tutorial_target", false)) and is_instance_valid(e.get("rb"))


func prepare_tutorial_grab(pull: int) -> void:
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if is_instance_valid(rb):
			_stage.unregister_body(rb)
			rb.queue_free()
	_capsules.clear()
	var pkey := "capsule_standard"
	var pdef: Dictionary = GameCatalog.CAPSULE_PHYSICS[pkey]
	var hid := "hero_warrior" if pull == 1 else "hero_archer"
	var udef: Dictionary = GameCatalog.UNITS[hid]
	var cap_r := float(pdef["radius"])
	var rb := RigidBody3D.new()
	rb.name = "Cap_Tutorial"
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4
	rb.mass = float(pdef["mass"])
	rb.linear_damp = 4.5
	rb.angular_damp = 4.5
	rb.continuous_cd = true
	var tpm := PhysicsMaterial.new()
	tpm.friction = 0.95
	tpm.bounce = 0.0
	rb.physics_material_override = tpm
	var cs := CollisionShape3D.new()
	var ss := SphereShape3D.new()
	ss.radius = cap_r
	cs.shape = ss
	rb.add_child(cs)
	rb.position = Vector3(TUTORIAL_TARGET_XZ.x, 0.12 + cap_r, TUTORIAL_TARGET_XZ.y)
	_cap_container.add_child(rb)
	_stage.register_body(rb)
	var lod_node := _spawn_lod_figurine(String(udef["lod_glb"]), "hero_warrior", udef)
	if lod_node != null:
		var fig_scale := cap_r * 1.56
		lod_node.scale = Vector3.ONE * fig_scale
		lod_node.position = Vector3(0.0, -0.50 * fig_scale, 0.0)
		rb.add_child(lod_node)
	_capsules.append({
		"rb": rb,
		"unit_id": hid,
		"phys_key": pkey,
		"radius": cap_r,
		"color": Color(0.84, 0.64, 0.16, 0.74),
		"magnetic": true,
		"coins": 0,
		"tutorial_target": true,
	})


func respawn_bin_capsules() -> void:
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if is_instance_valid(rb):
			_stage.unregister_body(rb)
			rb.queue_free()
	_capsules.clear()

	var prof := ProfileManager.profile
	var total := prof.max_capsules if prof != null else 16
	var common_heroes := GameCatalog.get_heroes_by_rarities(["common"])
	var rare_only := GameCatalog.get_heroes_by_rarities(["rare"])
	var epic_heroes := GameCatalog.get_heroes_by_rarities(["epic"])
	var rare_plus := GameCatalog.get_heroes_by_rarities(["rare", "epic"])
	var weights: Dictionary = GameCatalog.get_wave_capsule_rarity_weights(RunState.wave)
	var w_common: float = float(weights.get("common", 0.65))
	var w_rare: float = float(weights.get("rare", 0.28))

	# Act-scaled 4-variant mix (guaranteed >= 1 of each variant for physics/mod variety)
	# Heavier/rarer variants are sorted into bottom-tier slots first per act hard_bottom_bias.
	var act_prof: Dictionary = GameCatalog.get_act_claw_profile(RunState.current_act)
	var vw: Dictionary = act_prof.get("variant_weights", {"capsule_standard": 0.68, "capsule_ring": 0.14, "capsule_tumbler": 0.10, "capsule_metal_hex": 0.08})
	var w_std := float(vw.get("capsule_standard", 0.68))
	var w_rng := float(vw.get("capsule_ring", 0.14))
	var w_tmb := float(vw.get("capsule_tumbler", 0.10))
	var planned_variants: Array[String] = [
		"capsule_metal_hex", "capsule_metal_hex", "capsule_metal_hex", "capsule_metal_hex",
		"capsule_tumbler", "capsule_tumbler", "capsule_tumbler", "capsule_tumbler",
		"capsule_ring", "capsule_ring", "capsule_ring", "capsule_ring",
		"capsule_standard", "capsule_standard", "capsule_standard", "capsule_standard",
	]
	while planned_variants.size() < total:
		var vr := RunState.rng.randf()
		if vr < w_std:
			planned_variants.append("capsule_standard")
		elif vr < w_std + w_rng:
			planned_variants.append("capsule_ring")
		elif vr < w_std + w_rng + w_tmb:
			planned_variants.append("capsule_tumbler")
		else:
			planned_variants.append("capsule_metal_hex")
	# Sort heavier variants to lower indices (bottom tier) with act hard_bottom_bias
	var hard_bias := float(act_prof.get("hard_bottom_bias", 0.55))
	var prio_map := {"capsule_metal_hex": 0, "capsule_tumbler": 1, "capsule_ring": 2, "capsule_standard": 3}
	if RunState.rng.randf() <= hard_bias:
		planned_variants.sort_custom(func(a: String, b: String) -> bool: return int(prio_map.get(a, 3)) < int(prio_map.get(b, 3)))
	# D1 Guild antique jewel crystal lower bowls (deep sapphire, emerald, ruby, burnished amber, royal amethyst, smoked teal)
	var cap_palette := [
		Color(0.18, 0.34, 0.56, 0.74), Color(0.18, 0.44, 0.36, 0.74), Color(0.56, 0.18, 0.22, 0.74),
		Color(0.72, 0.52, 0.20, 0.74), Color(0.36, 0.24, 0.50, 0.74), Color(0.22, 0.42, 0.48, 0.74),
	]

	for i in range(total):
		var pkey: String = planned_variants[i]
		var pdef: Dictionary = GameCatalog.CAPSULE_PHYSICS[pkey]
		var hid: String
		var r_roll: float = RunState.rng.randf()
		if pkey == "capsule_metal_hex":
			if r_roll < (1.0 - w_common) * 0.45 and not epic_heroes.is_empty():
				hid = epic_heroes[RunState.rng.randi() % epic_heroes.size()]
			else:
				hid = rare_plus[RunState.rng.randi() % rare_plus.size()]
		elif r_roll < w_common and not common_heroes.is_empty():
			hid = common_heroes[RunState.rng.randi() % common_heroes.size()]
		elif r_roll < w_common + w_rare and not rare_only.is_empty():
			hid = rare_only[RunState.rng.randi() % rare_only.size()]
		elif not epic_heroes.is_empty():
			hid = epic_heroes[RunState.rng.randi() % epic_heroes.size()]
		else:
			hid = rare_plus[i % rare_plus.size()]
		var udef: Dictionary = GameCatalog.UNITS[hid]
		var cap_r := float(pdef["radius"])

		var rb := RigidBody3D.new()
		rb.name = "Cap_%d_%s" % [i, pkey]
		rb.collision_layer = 2
		rb.collision_mask = 1 | 2 | 4
		rb.mass = float(pdef["mass"])
		rb.linear_damp = 0.24
		rb.angular_damp = 0.50
		rb.continuous_cd = true
		if prof != null and prof.enable_capsule_contact_sfx:
			rb.contact_monitor = true
			rb.max_contacts_reported = 2
			rb.body_entered.connect(_on_capsule_contact.bind(rb, pkey))
		rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		rb.center_of_mass = Vector3(0.0, -cap_r * 0.20, 0.0) + (pdef["com_offset"] as Vector3)

		var pm := PhysicsMaterial.new()
		pm.friction = float(pdef["friction"])
		pm.bounce = float(pdef["bounce"])
		rb.physics_material_override = pm

		var cs := CollisionShape3D.new()
		var ss := SphereShape3D.new()
		ss.radius = cap_r
		cs.shape = ss
		rb.add_child(cs)
		if pkey == "capsule_metal_hex":
			var rib_col := CollisionShape3D.new()
			rib_col.shape = _make_hex_capsule_shape(cap_r)
			rb.add_child(rib_col)

		# Variant 2 physical 'ㄷ' brass keyring loop on top (snaggable by l_hook / prong tips)
		if pkey == "capsule_ring":
			for tx in [-0.038, 0.038]:
				var post := CollisionShape3D.new()
				var psh := BoxShape3D.new()
				psh.size = Vector3(0.014, 0.055, 0.014)
				post.shape = psh
				post.position = Vector3(tx, cap_r + 0.025, 0.0)
				rb.add_child(post)
			var bar := CollisionShape3D.new()
			var bsh := BoxShape3D.new()
			bsh.size = Vector3(0.090, 0.014, 0.014)
			bar.shape = bsh
			bar.position = Vector3(0.0, cap_r + 0.052, 0.0)
			rb.add_child(bar)

		# 2-tier layout avoiding the chute corner (x <= -0.28, z >= 0.14)
		var col := i % 4
		var row := (i / 4) % 3
		var tier := i / 12
		var sx := -0.68 + float(col) * 0.48 + randf_range(-0.04, 0.04)
		var sz := -0.68 + float(row) * 0.46 + randf_range(-0.04, 0.04)
		if sx < -0.22 and sz > 0.06:
			sx = 0.46 + randf_range(-0.24, 0.32)
			sz = 0.30 + randf_range(-0.18, 0.22)
		rb.position = Vector3(sx, 0.23 + float(tier) * 0.36 + randf_range(0.0, 0.05), sz)
		rb.rotation = Vector3(randf_range(-0.08, 0.08), randf_range(-0.66, 0.66), randf_range(-0.08, 0.08))
		_cap_container.add_child(rb)
		_stage.register_body(rb)

		var lod_node := _spawn_lod_figurine(String(udef["lod_glb"]), hid, udef)
		if lod_node != null:
			var fig_scale := cap_r * 1.56
			lod_node.scale = Vector3.ONE * fig_scale
			lod_node.position = Vector3(0.0, -0.50 * fig_scale, 0.0)
			rb.add_child(lod_node)

		var variant_pastel := {
			"capsule_ring": [Color(0.74, 0.44, 0.14, 0.72), Color(0.68, 0.16, 0.24, 0.72)],
			"capsule_metal_hex": [Color(0.36, 0.20, 0.58, 0.72), Color(0.14, 0.36, 0.64, 0.72)],
			"capsule_tumbler": [Color(0.12, 0.48, 0.36, 0.72), Color(0.14, 0.44, 0.52, 0.72)],
		}
		var cup_col: Color = (variant_pastel[pkey] as Array)[i % 2] if variant_pastel.has(pkey) else cap_palette[i % cap_palette.size()]
		_capsules.append({
			"rb": rb,
			"unit_id": hid,
			"phys_key": pkey,
			"radius": cap_r,
			"color": cup_col,
			"magnetic": bool(pdef["magnetic"]),
			"coins": int(pdef["coins"]),
		})


func trim_to_profile(profile: RenderProfile) -> void:
	if profile == null:
		return
	while _capsules.size() > profile.max_capsules:
		var entry: Dictionary = _capsules.pop_back()
		var rb: RigidBody3D = entry["rb"]
		if is_instance_valid(rb):
			_stage.unregister_body(rb)
			rb.queue_free()


## Phase 5-4: Physical cabinet shake nudge applied to all bin capsules.
func apply_cabinet_shake(strength: float = 1.0) -> void:
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			continue
		rb.sleeping = false
		var imp := Vector3(randf_range(-1.1, 1.1), randf_range(0.55, 1.15), randf_range(-1.1, 1.1)) * strength * clampf(rb.mass, 0.6, 1.35)
		rb.apply_central_impulse(imp)


var last_capture_batch: Array[Dictionary] = []


func check_chute_captures() -> bool:
	var any_captured := false
	last_capture_batch.clear()
	for i in range(_capsules.size() - 1, -1, -1):
		var entry: Dictionary = _capsules[i]
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			_capsules.remove_at(i)
			continue
		if rb.position.y < -0.05 and rb.position.x <= -0.44 + 0.06 and rb.position.z >= 0.34 - 0.06:
			any_captured = true
			var unit_id: String = entry["unit_id"]
			var pkey: String = entry["phys_key"]
			var bonus_coins: int = int(entry["coins"]) + RunState.get_mod_level("chaos_shockwave") * 2
			_stage.unregister_body(rb)
			rb.queue_free()
			_capsules.remove_at(i)

			var merged := RunState.add_unit(unit_id)
			RunState.on_claw_capsule_captured(unit_id)
			var golden_bonus := false
			if RunState.golden_stone_charges > 0:
				golden_bonus = RunState.grant_golden_stone_hero()
			SaveManager.meta["total_grabs"] = int(SaveManager.meta.get("total_grabs", 0)) + 1
			FeedbackBus.trigger("large" if merged else "medium", Vector3.ZERO, {"sfx": "jackpot" if merged else "chute_win", "pitch": 1.08 if merged else 1.0, "trauma_scale": 0.65 if merged else 1.0, "skip_hit_stop": true})
			last_capture_batch.append({"phys_key": pkey, "unit_id": unit_id, "merged": merged, "coins": bonus_coins})
			EventBus.prize_captured.emit({"phys_key": pkey, "unit_id": unit_id, "merged": merged, "coins": bonus_coins})
			var uname: String = GameCatalog.UNITS[unit_id]["name"]
			var plabel: String = GameCatalog.CAPSULE_PHYSICS[pkey]["label"]
			var msg := "★ %s 2성/3성 합성!" % uname if merged else "★ [%s] %s 획득!" % [plabel, uname]
			if golden_bonus:
				msg += " (+황금석 보너스 영웅!)"
			EventBus.toast_requested.emit(msg, Color("#fde047"))
	return any_captured


func get_active_build_ring_count() -> int:
	return _active_build_rings


func sync_multimeshes(_delta: float = 0.016) -> void:
	if _cap_bottom_mm == null or _cap_seam_mm == null or _cap_top_mm == null:
		return
	_ring_pulse_t += _delta
	_active_build_rings = 0
	var owned_xp := {}
	var near_syns := {}
	var show_build_rings := not TutorialManager.is_run_active()
	if show_build_rings:
		for ru in RunState.roster:
			var ruid := String(ru.get("unit_id", ""))
			var rxp := int(ru.get("xp", 0))
			if not owned_xp.has(ruid) or rxp > int(owned_xp[ruid]):
				owned_xp[ruid] = rxp
		var scounts := RunState.compute_active_synergies()
		for sk in ["iron", "fire", "frost", "volt"]:
			var c := int(scounts.get(sk, 0))
			if c == 1 or c == 3:
				near_syns[sk] = GameCatalog.SYNERGIES.get(sk, {}).get("color", Color("#38bdf8"))
	var mm_bot := _cap_bottom_mm.multimesh
	var mm_seam := _cap_seam_mm.multimesh
	var mm_top := _cap_top_mm.multimesh
	var cap_count := mini(_capsules.size(), mm_bot.instance_count)
	var flip_bot := Basis(Vector3.RIGHT, PI)
	var hide_xf := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))

	var ring_i := 0
	var metal_i := 0
	var tumbler_i := 0
	var inv_stage := _stage.global_transform.affine_inverse() if _stage.is_inside_tree() else Transform3D.IDENTITY

	for i in range(mm_bot.instance_count):
		if i < cap_count:
			var entry := _capsules[i]
			var rb: RigidBody3D = entry["rb"]
			if is_instance_valid(rb):
				var rb_xf := (inv_stage * rb.get_global_transform_interpolated()) if rb.is_inside_tree() else rb.transform
				var r: float = float(entry["radius"])
				var scaled_basis := rb_xf.basis.scaled(Vector3.ONE * r)
				var xf := Transform3D(scaled_basis, rb_xf.origin)
				mm_top.set_instance_transform(i, xf)
				mm_seam.set_instance_transform(i, xf)
				mm_bot.set_instance_transform(i, Transform3D(scaled_basis * flip_bot, rb_xf.origin))
				var col: Color = Color("#ffd859") if (i == 0 and RunState.golden_stone_charges > 0) else entry["color"]
				mm_bot.set_instance_color(i, col)
				if _cap_shadow_mm != null:
					var bp := rb_xf.origin
					var in_chute_hole := (bp.x < -0.34 and bp.z > 0.22)
					var lift_h := maxf(0.0, bp.y - r)
					if in_chute_hole or lift_h > 0.65:
						_cap_shadow_mm.multimesh.set_instance_transform(i, hide_xf)
					else:
						var fade := clampf(1.0 - lift_h / 0.65, 0.0, 1.0)
						var srad := r * (0.96 + lift_h * 0.45)
						_cap_shadow_mm.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(srad, 1.0, srad)), Vector3(bp.x, 0.016, bp.z)))
						_cap_shadow_mm.multimesh.set_instance_color(i, Color(1.0, 1.0, 1.0, fade))
				if _build_target_ring_mm != null:
					var bp2 := rb_xf.origin
					var in_chute2 := (bp2.x < -0.34 and bp2.z > 0.22)
					var lift_h2 := maxf(0.0, bp2.y - r)
					var uid_cap := String(entry.get("unit_id", ""))
					var ring_col := Color(0, 0, 0, 0)
					var ring_scale := 1.0
					if show_build_rings and not in_chute2 and lift_h2 <= 0.55 and uid_cap != "":
						if owned_xp.has(uid_cap):
							var evo_near := int(owned_xp[uid_cap]) >= 6
							var pulse := 0.78 + 0.22 * sin(_ring_pulse_t * (5.2 if evo_near else 3.4) + float(i))
							ring_col = Color(1.0, 0.85, 0.22, pulse)
							ring_scale = 1.12 if evo_near else 1.02
						else:
							var udef_c: Dictionary = GameCatalog.UNITS.get(uid_cap, {})
							for sk2 in udef_c.get("synergies", []):
								var sks := String(sk2)
								if near_syns.has(sks):
									var sc2: Color = near_syns[sks]
									var pulse2 := 0.68 + 0.22 * sin(_ring_pulse_t * 3.0 + float(i))
									ring_col = Color(sc2.r, sc2.g, sc2.b, pulse2)
									ring_scale = 0.98
									break
					if ring_col.a > 0.05:
						var fade2 := clampf(1.0 - lift_h2 / 0.55, 0.0, 1.0)
						var brad := r * ring_scale
						_build_target_ring_mm.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(brad, 1.0, brad)), Vector3(bp2.x, 0.022, bp2.z)))
						_build_target_ring_mm.multimesh.set_instance_color(i, Color(ring_col.r, ring_col.g, ring_col.b, ring_col.a * fade2))
						_active_build_rings += 1
					else:
						_build_target_ring_mm.multimesh.set_instance_transform(i, hide_xf)

				var pkey := String(entry["phys_key"])
				if pkey == "capsule_ring" and ring_i < _ring_loop_mm.multimesh.instance_count:
					_ring_loop_mm.multimesh.set_instance_transform(ring_i, Transform3D(rb_xf.basis.rotated(rb_xf.basis.x, PI * 0.5), rb_xf * Vector3(0.0, r + 0.032, 0.0)))
					ring_i += 1
				elif pkey == "capsule_metal_hex" and metal_i < _metal_rib_mm.multimesh.instance_count:
					_metal_rib_mm.multimesh.set_instance_transform(metal_i, rb_xf)
					metal_i += 1
				elif pkey == "capsule_tumbler" and tumbler_i < _tumbler_weight_mm.multimesh.instance_count:
					_tumbler_weight_mm.multimesh.set_instance_transform(tumbler_i, Transform3D(rb_xf.basis, rb_xf * Vector3(0.0, -r * 0.72, 0.0)))
					tumbler_i += 1
				continue
		mm_top.set_instance_transform(i, hide_xf)
		mm_seam.set_instance_transform(i, hide_xf)
		mm_bot.set_instance_transform(i, hide_xf)
		if _cap_shadow_mm != null:
			_cap_shadow_mm.multimesh.set_instance_transform(i, hide_xf)
		if _build_target_ring_mm != null:
			_build_target_ring_mm.multimesh.set_instance_transform(i, hide_xf)

	for i in range(ring_i, _ring_loop_mm.multimesh.instance_count):
		_ring_loop_mm.multimesh.set_instance_transform(i, hide_xf)
	for i in range(metal_i, _metal_rib_mm.multimesh.instance_count):
		_metal_rib_mm.multimesh.set_instance_transform(i, hide_xf)
	for i in range(tumbler_i, _tumbler_weight_mm.multimesh.instance_count):
		_tumbler_weight_mm.multimesh.set_instance_transform(i, hide_xf)


func _spawn_lod_figurine(path: String, hero_id: String = "", udef: Dictionary = {}) -> Node3D:
	if not _lod_cache.has(path):
		_lod_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var ps: PackedScene = _lod_cache[path]
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	if inst != null:
		var mat := _get_figurine_mat_for_hero(hero_id, udef)
		_disable_shadows_and_apply_vcol(inst, mat)
	return inst


func _get_figurine_mat_for_hero(hero_id: String, udef: Dictionary) -> Material:
	var key := hero_id if hero_id != "" else "_default"
	if _hero_fig_mats.has(key):
		return _hero_fig_mats[key] as Material
	if ResourceLoader.exists("res://scripts/shaders/capsule_figurine.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/shaders/capsule_figurine.gdshader")
		var base_col: Color = udef.get("color", Color("#d8b06a"))
		var syns: Array = udef.get("synergies", [])
		if not syns.is_empty() and GameCatalog.SYNERGIES.has(String(syns[0])):
			var scol: Color = GameCatalog.SYNERGIES[String(syns[0])].get("color", base_col)
			base_col = base_col.lerp(scol, 0.55)
		var rarity := String(udef.get("rarity", "common"))
		var rim_col := Color("#f5d482") if rarity == "common" else (Color("#7dd3fc") if rarity == "rare" else Color("#e879f9"))
		var rim_str := 0.22 if rarity == "common" else (0.36 if rarity == "rare" else 0.52)
		sm.set_shader_parameter("hero_tint", Vector3(base_col.r, base_col.g, base_col.b))
		var acc := base_col.darkened(0.58)
		sm.set_shader_parameter("hero_accent", Vector3(acc.r, acc.g, acc.b))
		sm.set_shader_parameter("rim_color", Vector3(rim_col.r, rim_col.g, rim_col.b))
		sm.set_shader_parameter("rim_strength", rim_str)
		sm.set_shader_parameter("metallic_val", 0.34 if ("warrior" in hero_id or "spear" in hero_id or "cavalry" in hero_id) else 0.18)
		_hero_fig_mats[key] = sm
		return sm
	return _get_figurine_mat()


func _get_figurine_mat() -> Material:
	if _fig_mat != null:
		return _fig_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.36
	m.metallic = 0.14
	_fig_mat = m
	return _fig_mat


func _disable_shadows_and_apply_vcol(node: Node, mat: Material = null) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var has_tex := false
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var orig := mi.get_active_material(0)
			if orig is StandardMaterial3D and (orig as StandardMaterial3D).albedo_texture != null:
				has_tex = true
		if not has_tex:
			mi.material_override = mat if mat != null else _get_figurine_mat()
	for c in node.get_children():
		_disable_shadows_and_apply_vcol(c, mat)

func _on_capsule_contact(_other: Node, rb: RigidBody3D, pkey: String) -> void:
	if not is_instance_valid(rb):
		return
	var prof := ProfileManager.profile
	if prof == null or not prof.enable_capsule_contact_sfx:
		return
	var spd := rb.linear_velocity.length()
	if spd < 0.72:
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_contact_sfx_ms < 85:
		return
	_last_contact_sfx_ms = now_ms
	var sfx_key := "capsule_metal" if pkey in ["capsule_metal_hex", "capsule_ring"] else "capsule_plastic"
	var vol_db := clampf((spd - 1.5) * 2.5, -10.0, -2.0)
	AudioManager.play_sfx(sfx_key, randf_range(0.92, 1.10), vol_db)


func ensure_min_capsules(min_count: int = 8) -> void:
	if _capsules.size() < min_count:
		respawn_bin_capsules()


func _make_hex_capsule_shape(cap_r: float) -> ConvexPolygonShape3D:
	var pts := PackedVector3Array()
	var r_eq := cap_r * 1.03
	var y_eq := cap_r * 0.20
	for i in range(6):
		var a := float(i) * TAU / 6.0
		var c := cos(a)
		var sv := sin(a)
		pts.append(Vector3(c * r_eq, y_eq, sv * r_eq))
		pts.append(Vector3(c * r_eq, -y_eq, sv * r_eq))
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	return sh

func _build_hollow_hemisphere_mesh(radius: float, radial_segments: int, rings: int) -> ArrayMesh:
	# Open-bottom hollow hemisphere shell (no flat equatorial cap) so figurines sit inside a true bowl
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r_steps := maxi(3, rings)
	var s_steps := maxi(8, radial_segments)
	for ri in range(r_steps):
		var t0 := (float(ri) / float(r_steps)) * (PI * 0.5)
		var t1 := (float(ri + 1) / float(r_steps)) * (PI * 0.5)
		var y0 := cos(t0) * radius
		var y1 := cos(t1) * radius
		var rr0 := sin(t0) * radius
		var rr1 := sin(t1) * radius
		for si in range(s_steps):
			var a0 := (float(si) / float(s_steps)) * TAU
			var a1 := (float(si + 1) / float(s_steps)) * TAU
			var p00 := Vector3(rr0 * cos(a0), y0, rr0 * sin(a0))
			var p10 := Vector3(rr1 * cos(a0), y1, rr1 * sin(a0))
			var p11 := Vector3(rr1 * cos(a1), y1, rr1 * sin(a1))
			var p01 := Vector3(rr0 * cos(a1), y0, rr0 * sin(a1))
			if ri > 0:
				st.set_color(Color.WHITE); st.set_normal(p00.normalized()); st.add_vertex(p00)
				st.set_color(Color.WHITE); st.set_normal(p10.normalized()); st.add_vertex(p10)
				st.set_color(Color.WHITE); st.set_normal(p11.normalized()); st.add_vertex(p11)
				st.set_color(Color.WHITE); st.set_normal(p00.normalized()); st.add_vertex(p00)
				st.set_color(Color.WHITE); st.set_normal(p11.normalized()); st.add_vertex(p11)
				st.set_color(Color.WHITE); st.set_normal(p01.normalized()); st.add_vertex(p01)
			else:
				st.set_color(Color.WHITE); st.set_normal(Vector3.UP); st.add_vertex(p00)
				st.set_color(Color.WHITE); st.set_normal(p10.normalized()); st.add_vertex(p10)
				st.set_color(Color.WHITE); st.set_normal(p11.normalized()); st.add_vertex(p11)
	return st.commit()
