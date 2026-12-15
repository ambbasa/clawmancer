class_name ClawPrizeSpawner
extends RefCounted

## Manages ClawStage bin prizes (capsule MultiMesh batching, Jolt RigidBody3D spawning, chute capture).

var _stage: StageBase
var _cap_container: Node3D
var _cap_bottom_mm: MultiMeshInstance3D
var _cap_seam_mm: MultiMeshInstance3D
var _cap_top_mm: MultiMeshInstance3D
var _capsules: Array[Dictionary] = []
var _lod_cache: Dictionary = {}


func _init(stage: StageBase) -> void:
	_stage = stage


func get_capsules() -> Array[Dictionary]:
	return _capsules


func build_multimeshes() -> void:
	_cap_container = Node3D.new()
	_cap_container.name = "Capsules"
	_stage.add_child(_cap_container)

	_cap_bottom_mm = MultiMeshInstance3D.new()
	_cap_bottom_mm.name = "CapsuleBottomMultiMesh"
	_cap_bottom_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_cap_bottom_mm)

	_cap_seam_mm = MultiMeshInstance3D.new()
	_cap_seam_mm.name = "CapsuleSeamMultiMesh"
	_cap_seam_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_cap_seam_mm)

	_cap_top_mm = MultiMeshInstance3D.new()
	_cap_top_mm.name = "CapsuleTopMultiMesh"
	_cap_top_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_cap_top_mm)

	var prof := ProfileManager.profile
	var rad_seg := prof.capsule_radial_segments if prof != null else 14
	var rings := prof.capsule_rings if prof != null else 7
	var max_n := prof.max_capsules if prof != null else 24

	var bot_mesh := SphereMesh.new()
	bot_mesh.radius = 1.0; bot_mesh.height = 1.0; bot_mesh.is_hemisphere = true
	bot_mesh.radial_segments = rad_seg; bot_mesh.rings = rings
	var bot_mat := StandardMaterial3D.new()
	bot_mat.vertex_color_use_as_albedo = true
	bot_mat.roughness = 0.22
	bot_mesh.material = bot_mat

	var mm_bot := MultiMesh.new()
	mm_bot.transform_format = MultiMesh.TRANSFORM_3D
	mm_bot.use_colors = true
	mm_bot.mesh = bot_mesh
	mm_bot.instance_count = max_n
	_cap_bottom_mm.multimesh = mm_bot

	var seam_mesh := TorusMesh.new()
	seam_mesh.inner_radius = 0.94; seam_mesh.outer_radius = 1.04
	seam_mesh.rings = rad_seg; seam_mesh.ring_segments = 6
	var seam_mat := StandardMaterial3D.new()
	seam_mat.albedo_color = Color("#fff8ec")
	seam_mat.roughness = 0.16
	seam_mesh.material = seam_mat

	var mm_seam := MultiMesh.new()
	mm_seam.transform_format = MultiMesh.TRANSFORM_3D
	mm_seam.mesh = seam_mesh
	mm_seam.instance_count = max_n
	_cap_seam_mm.multimesh = mm_seam

	var top_mesh := SphereMesh.new()
	top_mesh.radius = 1.01; top_mesh.height = 1.01; top_mesh.is_hemisphere = true
	top_mesh.radial_segments = rad_seg; top_mesh.rings = rings
	var top_mat := StandardMaterial3D.new()
	top_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.24)
	top_mat.roughness = 0.05
	top_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	top_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	top_mesh.material = top_mat

	var mm_top := MultiMesh.new()
	mm_top.transform_format = MultiMesh.TRANSFORM_3D
	mm_top.mesh = top_mesh
	mm_top.instance_count = max_n
	_cap_top_mm.multimesh = mm_top


func respawn_bin_capsules() -> void:
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if is_instance_valid(rb):
			_stage.unregister_body(rb)
			rb.queue_free()
	_capsules.clear()

	var prof := ProfileManager.profile
	var total := prof.max_capsules if prof != null else 18
	var hero_ids := GameCatalog.get_hero_ids()
	var phys_keys := ["sphere_common", "sphere_common", "box_rare", "tumbler_eccentric", "metal_epic"]
	var cap_palette := [
		Color("#a78bfa"), Color("#34d399"), Color("#38bdf8"),
		Color("#fb7185"), Color("#facc15"), Color("#fb923c"),
	]

	for i in range(total):
		var hid: String = hero_ids[i % hero_ids.size()]
		var pkey: String = phys_keys[i % phys_keys.size()]
		var pdef: Dictionary = GameCatalog.CAPSULE_PHYSICS[pkey]
		var udef: Dictionary = GameCatalog.UNITS[hid]

		var cap_r := 0.185
		if pkey == "box_rare":
			cap_r = 0.195
		elif pkey == "metal_epic" or pkey == "tumbler_eccentric":
			cap_r = 0.205

		var rb := RigidBody3D.new()
		rb.name = "Cap_%d" % i
		rb.collision_layer = 2
		rb.collision_mask = 1 | 2 | 4
		rb.mass = float(pdef["mass"])
		rb.linear_damp = 0.26
		rb.angular_damp = 0.42
		rb.continuous_cd = true
		rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		rb.center_of_mass = Vector3(0.0, -cap_r * 0.24, 0.0) + (pdef["com_offset"] as Vector3) * 0.5

		var pm := PhysicsMaterial.new()
		pm.friction = float(pdef["friction"])
		pm.bounce = float(pdef["bounce"])
		rb.physics_material_override = pm

		var cs := CollisionShape3D.new()
		var ss := SphereShape3D.new()
		ss.radius = cap_r
		cs.shape = ss
		rb.add_child(cs)

		var col := i % 5
		var row := (i / 5) % 4
		var layer := i / 20
		var sx := -0.82 + float(col) * 0.42 + randf_range(-0.04, 0.04)
		var sz := -0.78 + float(row) * 0.45 + randf_range(-0.04, 0.04)
		if sx < -0.44 + 0.20 and sz > 0.34 - 0.20:
			sx = 0.72 + randf_range(-0.12, 0.12)
		rb.position = Vector3(sx, 0.24 + float(layer) * 0.36 + randf_range(0.0, 0.06), sz)
		_cap_container.add_child(rb)
		_stage.register_body(rb)

		var lod_node := _spawn_lod_figurine(String(udef["lod_glb"]))
		if lod_node != null:
			lod_node.scale = Vector3.ONE * (cap_r * 1.18)
			lod_node.position = Vector3(0.0, -cap_r * 0.46, 0.0)
			rb.add_child(lod_node)

		var cup_col: Color = Color("#fbbf24") if pkey == "metal_epic" else cap_palette[i % cap_palette.size()]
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


func check_chute_captures() -> bool:
	var any_captured := false
	for i in range(_capsules.size() - 1, -1, -1):
		var entry: Dictionary = _capsules[i]
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			_capsules.remove_at(i)
			continue
		if rb.position.y < -0.05 and rb.position.x <= -0.44 + 0.06 and rb.position.z >= 0.34 - 0.06:
			any_captured = true
			var unit_id: String = entry["unit_id"]
			var bonus_coins: int = int(entry["coins"]) + RunState.get_mod_level("chaos_shockwave") * 2
			_stage.unregister_body(rb)
			rb.queue_free()
			_capsules.remove_at(i)

			var merged := RunState.add_unit(unit_id)
			SaveManager.meta["total_grabs"] = int(SaveManager.meta.get("total_grabs", 0)) + 1
			AudioManager.play_sfx("jackpot", 1.08 if merged else 1.0)
			EventBus.camera_shake_requested.emit(0.38)
			EventBus.prize_captured.emit({"unit_id": unit_id, "merged": merged, "coins": bonus_coins})
			var orb_pool := ["fire", "frost", "volt", "heal"]
			var orb_pick: String = orb_pool[RunState.rng.randi() % orb_pool.size()]
			EventBus.pusher_drop_requested.emit(bonus_coins, [orb_pick])
			var uname: String = GameCatalog.UNITS[unit_id]["name"]
			var msg := "★ %s 2성/3성 합성!" % uname if merged else "🎉 %s 뽑기 성공! (+코인 %d & 오브 투하)" % [uname, bonus_coins]
			EventBus.toast_requested.emit(msg, Color("#fde047"))
	return any_captured


func sync_multimeshes() -> void:
	if _cap_bottom_mm == null or _cap_seam_mm == null or _cap_top_mm == null:
		return
	var mm_bot := _cap_bottom_mm.multimesh
	var mm_seam := _cap_seam_mm.multimesh
	var mm_top := _cap_top_mm.multimesh
	if mm_bot == null or mm_seam == null or mm_top == null:
		return
	var cap_count := mini(_capsules.size(), mm_bot.instance_count)
	var flip_bot := Basis(Vector3.RIGHT, PI)
	var hide_xf := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))

	for i in range(mm_bot.instance_count):
		if i < cap_count:
			var rb: RigidBody3D = _capsules[i]["rb"]
			if is_instance_valid(rb):
				var r: float = float(_capsules[i]["radius"])
				var scaled_basis := rb.transform.basis.scaled(Vector3.ONE * r)
				var xf := Transform3D(scaled_basis, rb.transform.origin)
				mm_top.set_instance_transform(i, xf)
				mm_seam.set_instance_transform(i, xf)
				mm_bot.set_instance_transform(i, Transform3D(scaled_basis * flip_bot, rb.transform.origin))
				mm_bot.set_instance_color(i, _capsules[i]["color"])
				continue
		mm_top.set_instance_transform(i, hide_xf)
		mm_seam.set_instance_transform(i, hide_xf)
		mm_bot.set_instance_transform(i, hide_xf)


func _spawn_lod_figurine(path: String) -> Node3D:
	if not _lod_cache.has(path):
		_lod_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var ps: PackedScene = _lod_cache[path]
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	if inst != null:
		_disable_shadows_and_apply_vcol(inst)
	return inst


func _disable_shadows_and_apply_vcol(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.44
		mi.material_override = m
	for c in node.get_children():
		_disable_shadows_and_apply_vcol(c)
