class_name ClawPrizeSpawner
extends RefCounted

## Phase 5-3: 4-Type 2-Tier Prize Ecosystem (20~24 total on Steam, 18 on Web Phone).
## 1. Plush (top tier, 8~10): Composite collider (head/body/arms + physical 'ㄷ' paper tag) + jelly squash.
## 2. 3D Figure Box (bottom tier, 4~6): 64x64 pixel-window texture + eccentric center of mass.
## 3. Gacha Capsule (bottom tier, 3~4): Low-friction rolling SphereShape3D + LOD figurine.
## 4. Real Junk Props (bottom tier, 3~4): rock (HP+), can (shield+), rubberduck (APS+).

var _stage: StageBase
var _cap_container: Node3D
var _capsules: Array[Dictionary] = []
var _lod_cache: Dictionary = {}

# Capsule MultiMeshes (3 draws)
var _cap_bottom_mm: MultiMeshInstance3D
var _cap_seam_mm: MultiMeshInstance3D
var _cap_top_mm: MultiMeshInstance3D

# Plush MultiMeshes (4 draws: body, head, limbs, 'ㄷ' paper tag)
var _plush_body_mm: MultiMeshInstance3D
var _plush_head_mm: MultiMeshInstance3D
var _plush_limb_mm: MultiMeshInstance3D
var _plush_tag_mm: MultiMeshInstance3D

# 3D Figure Box MultiMesh (1 draw with 64x64 pixel-art window texture)
var _box_mm: MultiMeshInstance3D

# Junk Props MultiMeshes (4 draws: rock, can, duck body, duck beak)
var _junk_rock_mm: MultiMeshInstance3D
var _junk_can_mm: MultiMeshInstance3D
var _junk_duck_mm: MultiMeshInstance3D
var _junk_beak_mm: MultiMeshInstance3D


func _init(stage: StageBase) -> void:
	_stage = stage


func get_capsules() -> Array[Dictionary]:
	return _capsules


func get_prize_counts() -> Dictionary:
	var counts := {"plush": 0, "box": 0, "capsule": 0, "junk": 0}
	for entry in _capsules:
		var pt := String(entry.get("prize_type", "capsule"))
		counts[pt] = int(counts.get(pt, 0)) + 1
	return counts


func build_multimeshes() -> void:
	_cap_container = Node3D.new()
	_cap_container.name = "Prizes"
	_stage.add_child(_cap_container)

	var prof := ProfileManager.profile
	var rad_seg := prof.capsule_radial_segments if prof != null else 12
	var rings := prof.capsule_rings if prof != null else 6

	# --- 1. Gacha Capsule MultiMeshes (max 6) ---
	var bot_mesh := SphereMesh.new()
	bot_mesh.radius = 1.0; bot_mesh.height = 1.0; bot_mesh.is_hemisphere = true
	bot_mesh.radial_segments = rad_seg; bot_mesh.rings = rings
	var bot_mat := StandardMaterial3D.new()
	bot_mat.vertex_color_use_as_albedo = true; bot_mat.roughness = 0.20
	bot_mesh.material = bot_mat
	_cap_bottom_mm = _make_mm("CapsuleBottomMM", bot_mesh, 6, true)

	var seam_mesh := TorusMesh.new()
	seam_mesh.inner_radius = 0.94; seam_mesh.outer_radius = 1.04
	seam_mesh.rings = rad_seg; seam_mesh.ring_segments = 6
	var seam_mat := StandardMaterial3D.new()
	seam_mat.albedo_color = Color("#fff8ec"); seam_mat.roughness = 0.16
	seam_mesh.material = seam_mat
	_cap_seam_mm = _make_mm("CapsuleSeamMM", seam_mesh, 6, false)

	var top_mesh := SphereMesh.new()
	top_mesh.radius = 1.01; top_mesh.height = 1.01; top_mesh.is_hemisphere = true
	top_mesh.radial_segments = rad_seg; top_mesh.rings = rings
	var top_mat := StandardMaterial3D.new()
	top_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.24); top_mat.roughness = 0.05
	top_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	top_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	top_mesh.material = top_mat
	_cap_top_mm = _make_mm("CapsuleTopMM", top_mesh, 6, false)

	# --- 2. Plush MultiMeshes (max 12) ---
	var fabric_mat := StandardMaterial3D.new()
	fabric_mat.vertex_color_use_as_albedo = true
	fabric_mat.roughness = 0.90
	fabric_mat.metallic = 0.0

	var p_body := CapsuleMesh.new()
	p_body.radius = 0.112; p_body.height = 0.25; p_body.radial_segments = 10; p_body.rings = 4
	p_body.material = fabric_mat
	_plush_body_mm = _make_mm("PlushBodyMM", p_body, 12, true)

	var p_head := SphereMesh.new()
	p_head.radius = 0.102; p_head.height = 0.204; p_head.radial_segments = 10; p_head.rings = 5
	var head_mat := StandardMaterial3D.new()
	head_mat.vertex_color_use_as_albedo = true; head_mat.roughness = 0.88
	p_head.material = head_mat
	_plush_head_mm = _make_mm("PlushHeadMM", p_head, 12, true)

	var p_limb := SphereMesh.new()
	p_limb.radius = 0.052; p_limb.height = 0.104; p_limb.radial_segments = 8; p_limb.rings = 4
	p_limb.material = fabric_mat
	_plush_limb_mm = _make_mm("PlushLimbMM", p_limb, 24, true)

	var p_tag := BoxMesh.new()
	p_tag.size = Vector3(0.084, 0.058, 0.012)
	var tag_mat := StandardMaterial3D.new()
	tag_mat.albedo_color = Color("#f6ecd4"); tag_mat.roughness = 0.72
	p_tag.material = tag_mat
	_plush_tag_mm = _make_mm("PlushTagMM", p_tag, 12, false)

	# --- 3. 3D Figure Box MultiMesh (max 8, crisp 64x64 pixel-art window) ---
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.24, 0.28, 0.19)
	var box_mat := StandardMaterial3D.new()
	box_mat.vertex_color_use_as_albedo = true
	box_mat.albedo_texture = _build_box_pixel_texture()
	box_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	box_mat.roughness = 0.34
	box_mesh.material = box_mat
	_box_mm = _make_mm("FigureBoxMM", box_mesh, 8, true)

	# --- 4. Junk Props MultiMeshes (max 4 each) ---
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.135; rock_mesh.height = 0.23; rock_mesh.radial_segments = 6; rock_mesh.rings = 3
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#7c828d"); rock_mat.roughness = 0.92
	rock_mesh.material = rock_mat
	_junk_rock_mm = _make_mm("JunkRockMM", rock_mesh, 4, false)

	var can_mesh := CylinderMesh.new()
	can_mesh.top_radius = 0.078; can_mesh.bottom_radius = 0.078; can_mesh.height = 0.21; can_mesh.radial_segments = 10
	var can_mat := StandardMaterial3D.new()
	can_mat.albedo_color = Color("#d94848"); can_mat.roughness = 0.28; can_mat.metallic = 0.72
	can_mesh.material = can_mat
	_junk_can_mm = _make_mm("JunkCanMM", can_mesh, 4, false)

	var duck_mesh := SphereMesh.new()
	duck_mesh.radius = 0.105; duck_mesh.height = 0.18; duck_mesh.radial_segments = 10; duck_mesh.rings = 5
	var duck_mat := StandardMaterial3D.new()
	duck_mat.albedo_color = Color("#facc15"); duck_mat.roughness = 0.26
	duck_mesh.material = duck_mat
	_junk_duck_mm = _make_mm("JunkDuckMM", duck_mesh, 4, false)

	var beak_mesh := BoxMesh.new()
	beak_mesh.size = Vector3(0.052, 0.028, 0.068)
	var beak_mat := StandardMaterial3D.new()
	beak_mat.albedo_color = Color("#f97316"); beak_mat.roughness = 0.35
	beak_mesh.material = beak_mat
	_junk_beak_mm = _make_mm("JunkBeakMM", beak_mesh, 4, false)


func _make_mm(node_name: String, mesh: Mesh, count: int, use_colors: bool) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = use_colors
	mm.mesh = mesh
	mm.instance_count = count
	mmi.multimesh = mm
	_stage.add_child(mmi)
	return mmi


## Generates a crisp 64x64 pixel-art display-window texture for 3D Figure Boxes.
func _build_box_pixel_texture() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var c_bg := Color("#233252")
	var c_gold := Color("#e8be66")
	var c_trim := Color("#b07e2e")
	var c_win_bg := Color("#0f172a")
	var c_glass := Color("#7dd3fc")
	var c_sil := Color("#f8fafc")
	var c_star := Color("#fde047")

	img.fill(c_bg)
	for y in range(64):
		for x in range(64):
			# Outer gilded border
			if x < 3 or x >= 61 or y < 3 or y >= 61:
				img.set_pixel(x, y, c_gold)
			elif x == 3 or x == 60 or y == 3 or y == 60:
				img.set_pixel(x, y, c_trim)
			# Display window (x: 10..53, y: 12..49)
			elif x >= 10 and x <= 53 and y >= 12 and y <= 49:
				if x == 10 or x == 53 or y == 12 or y == 49:
					img.set_pixel(x, y, c_gold)
				else:
					img.set_pixel(x, y, c_win_bg)
					# Diagonal glass sheen
					if (x + y) == 34 or (x + y) == 35 or (x + y) == 44:
						img.set_pixel(x, y, c_glass)
	# Cute 8-bit chibi hero silhouette inside display window
	for y in range(19, 29):
		for x in range(26, 38):
			if (x - 32) * (x - 32) + (y - 24) * (y - 24) <= 28:
				img.set_pixel(x, y, c_sil)
	for y in range(29, 43):
		for x in range(24, 40):
			img.set_pixel(x, y, c_sil)
	# Top star badge pixels
	for dx in [-10, 0, 10]:
		for py in range(6, 10):
			for px in range(30 + dx, 34 + dx):
				img.set_pixel(px, py, c_star)
	# Bottom label bar
	for y in range(53, 58):
		for x in range(12, 52):
			if (x / 4) % 2 == 0:
				img.set_pixel(x, y, c_gold)
	return ImageTexture.create_from_image(img)


func respawn_bin_capsules() -> void:
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if is_instance_valid(rb):
			_stage.unregister_body(rb)
			rb.queue_free()
	_capsules.clear()

	var prof := ProfileManager.profile
	var is_light := prof != null and prof.max_capsules <= 18
	var n_box := 4 if is_light else 6
	var n_cap := 3 if is_light else 4
	var n_junk := 3 if is_light else 4
	var n_plush := 8 if is_light else 10

	var common_heroes := GameCatalog.get_heroes_by_rarities(["common"])
	var rare_heroes := GameCatalog.get_heroes_by_rarities(["rare", "epic"])
	var all_heroes := GameCatalog.get_hero_ids()
	var junk_keys := ["rock", "can", "rubberduck"]

	# --- Tier 1 (Bottom layer: boxes, capsules, junk) ---
	var bottom_slots: Array[Vector3] = []
	for idx in range(n_box + n_cap + n_junk):
		var col := idx % 4
		var row := idx / 4
		var sx := -0.78 + float(col) * 0.52 + randf_range(-0.06, 0.06)
		var sz := -0.76 + float(row) * 0.46 + randf_range(-0.05, 0.05)
		if sx < -0.28 and sz > 0.14:
			sx = 0.56 + randf_range(-0.22, 0.28)
			sz = 0.36 + randf_range(-0.24, 0.24)
		bottom_slots.append(Vector3(sx, 0.20 + randf_range(0.0, 0.05), sz))

	var slot_i := 0
	for i in range(n_box):
		var hid: String = rare_heroes[i % rare_heroes.size()]
		_spawn_box(i, hid, bottom_slots[slot_i])
		slot_i += 1
	for i in range(n_cap):
		var hid: String = all_heroes[(i + 2) % all_heroes.size()]
		_spawn_capsule(i, hid, bottom_slots[slot_i])
		slot_i += 1
	for i in range(n_junk):
		var jid: String = junk_keys[i % junk_keys.size()]
		_spawn_junk(i, jid, bottom_slots[slot_i])
		slot_i += 1

	# --- Tier 2 (Top layer: plushies with composite collider + 'ㄷ' paper tag) ---
	for i in range(n_plush):
		var hid: String = common_heroes[i % common_heroes.size()]
		var col := i % 4
		var row := i / 4
		var sx := -0.68 + float(col) * 0.48 + randf_range(-0.07, 0.07)
		var sz := -0.68 + float(row) * 0.50 + randf_range(-0.06, 0.06)
		if sx < -0.28 and sz > 0.14:
			sx = 0.42 + randf_range(-0.18, 0.36)
			sz = 0.28 + randf_range(-0.22, 0.28)
		_spawn_plush(i, hid, Vector3(sx, 0.56 + float(i / 8) * 0.22 + randf_range(0.0, 0.05), sz))


func _spawn_plush(idx: int, unit_id: String, pos: Vector3) -> void:
	var pdef: Dictionary = GameCatalog.PRIZE_ECOSYSTEM["plush"]
	var udef: Dictionary = GameCatalog.UNITS[unit_id]
	var rb := RigidBody3D.new()
	rb.name = "Plush_%d" % idx
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4
	rb.mass = float(pdef["mass"])
	rb.linear_damp = 0.45
	rb.angular_damp = 0.65
	rb.continuous_cd = true
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	rb.center_of_mass = Vector3(0.0, -0.04, 0.0)
	var pm := PhysicsMaterial.new()
	pm.friction = float(pdef["friction"]); pm.bounce = float(pdef["bounce"])
	rb.physics_material_override = pm

	# Composite collider: Body + Head (neck groove) + Left/Right Arms (armpit groove)
	var body_cs := CollisionShape3D.new()
	var body_sh := CapsuleShape3D.new()
	body_sh.radius = 0.112; body_sh.height = 0.25
	body_cs.shape = body_sh
	rb.add_child(body_cs)

	var head_cs := CollisionShape3D.new()
	var head_sh := SphereShape3D.new()
	head_sh.radius = 0.102
	head_cs.shape = head_sh
	head_cs.position = Vector3(0.0, 0.155, 0.0)
	rb.add_child(head_cs)

	for sx in [-0.115, 0.115]:
		var arm_cs := CollisionShape3D.new()
		var arm_sh := SphereShape3D.new()
		arm_sh.radius = 0.052
		arm_cs.shape = arm_sh
		arm_cs.position = Vector3(sx, 0.025, 0.0)
		rb.add_child(arm_cs)

	# Physical 'ㄷ' paper tag loop on upper back (snaggable by prong tip / l_hook!)
	for tx in [-0.036, 0.036]:
		var post := CollisionShape3D.new()
		var psh := BoxShape3D.new()
		psh.size = Vector3(0.014, 0.056, 0.014)
		post.shape = psh
		post.position = Vector3(tx, 0.19, -0.095)
		rb.add_child(post)
	var top_bar := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(0.086, 0.014, 0.014)
	top_bar.shape = bsh
	top_bar.position = Vector3(0.0, 0.218, -0.095)
	rb.add_child(top_bar)

	rb.position = pos
	rb.rotation = Vector3(randf_range(-1.15, 1.15), randf_range(0.0, TAU), randf_range(-1.15, 1.15))
	_cap_container.add_child(rb)
	_stage.register_body(rb)

	var col: Color = udef["color"]
	_capsules.append({
		"rb": rb, "prize_type": "plush", "unit_id": unit_id, "junk_id": "",
		"radius": 0.17, "color": col, "head_color": col.lightened(0.32),
		"magnetic": false, "coins": int(pdef["coins"]),
		"squash": 0.0, "squash_vel": 0.0, "prev_vel": Vector3.ZERO,
	})


func _spawn_box(idx: int, unit_id: String, pos: Vector3) -> void:
	var pdef: Dictionary = GameCatalog.PRIZE_ECOSYSTEM["box"]
	var udef: Dictionary = GameCatalog.UNITS[unit_id]
	var sz: Vector3 = pdef["size"]
	var rb := RigidBody3D.new()
	rb.name = "Box_%d" % idx
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4
	rb.mass = float(pdef["mass"])
	rb.linear_damp = 0.22
	rb.angular_damp = 0.38
	rb.continuous_cd = true
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	rb.center_of_mass = pdef["com_offset"] as Vector3
	var pm := PhysicsMaterial.new()
	pm.friction = float(pdef["friction"]); pm.bounce = float(pdef["bounce"])
	rb.physics_material_override = pm

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	rb.add_child(cs)

	rb.position = pos
	rb.rotation = Vector3(0.0, randf_range(0.0, TAU), 0.0)
	_cap_container.add_child(rb)
	_stage.register_body(rb)

	var tint: Color = (udef["color"] as Color).lerp(Color.WHITE, 0.45)
	_capsules.append({
		"rb": rb, "prize_type": "box", "unit_id": unit_id, "junk_id": "",
		"radius": 0.18, "color": tint, "magnetic": true, "coins": int(pdef["coins"]),
	})


func _spawn_capsule(idx: int, unit_id: String, pos: Vector3) -> void:
	var pdef: Dictionary = GameCatalog.PRIZE_ECOSYSTEM["capsule"]
	var udef: Dictionary = GameCatalog.UNITS[unit_id]
	var cap_r := float(pdef["radius"])
	var rb := RigidBody3D.new()
	rb.name = "Cap_%d" % idx
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4
	rb.mass = float(pdef["mass"])
	rb.linear_damp = 0.14
	rb.angular_damp = 0.24
	rb.continuous_cd = true
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	rb.center_of_mass = Vector3(0.0, -cap_r * 0.22, 0.0)
	var pm := PhysicsMaterial.new()
	pm.friction = float(pdef["friction"]); pm.bounce = float(pdef["bounce"])
	rb.physics_material_override = pm

	var cs := CollisionShape3D.new()
	var ss := SphereShape3D.new()
	ss.radius = cap_r
	cs.shape = ss
	rb.add_child(cs)

	rb.position = pos
	_cap_container.add_child(rb)
	_stage.register_body(rb)

	var lod_node := _spawn_lod_figurine(String(udef["lod_glb"]))
	if lod_node != null:
		lod_node.scale = Vector3.ONE * (cap_r * 1.15)
		lod_node.position = Vector3(0.0, -cap_r * 0.44, 0.0)
		rb.add_child(lod_node)

	var cap_palette := [Color("#a78bfa"), Color("#34d399"), Color("#38bdf8"), Color("#fb7185")]
	_capsules.append({
		"rb": rb, "prize_type": "capsule", "unit_id": unit_id, "junk_id": "",
		"radius": cap_r, "color": cap_palette[idx % cap_palette.size()],
		"magnetic": true, "coins": int(pdef["coins"]),
	})


func _spawn_junk(idx: int, junk_id: String, pos: Vector3) -> void:
	var jdef: Dictionary = GameCatalog.JUNK_PROPS[junk_id]
	var rb := RigidBody3D.new()
	rb.name = "Junk_%s_%d" % [junk_id, idx]
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4
	rb.mass = float(jdef["mass"])
	rb.linear_damp = 0.24
	rb.angular_damp = 0.35
	rb.continuous_cd = true
	var pm := PhysicsMaterial.new()
	pm.friction = float(jdef["friction"]); pm.bounce = float(jdef["bounce"])
	rb.physics_material_override = pm

	var cs := CollisionShape3D.new()
	if junk_id == "can":
		var cy := CylinderShape3D.new()
		cy.radius = 0.078; cy.height = 0.21
		cs.shape = cy
	elif junk_id == "rock":
		var rs := SphereShape3D.new()
		rs.radius = 0.13
		cs.shape = rs
	else:
		var ds := SphereShape3D.new()
		ds.radius = 0.105
		cs.shape = ds
	rb.add_child(cs)

	rb.position = pos
	rb.rotation = Vector3(randf_range(-0.2, 0.2), randf_range(0.0, TAU), randf_range(-0.2, 0.2))
	_cap_container.add_child(rb)
	_stage.register_body(rb)

	_capsules.append({
		"rb": rb, "prize_type": "junk", "unit_id": "", "junk_id": junk_id,
		"radius": 0.13, "color": jdef["color"], "magnetic": (junk_id == "can"),
		"coins": int(jdef["coins"]),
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


## Phase 5-4: Physical cabinet shake nudge applied to all bin prizes.
func apply_cabinet_shake(strength: float = 1.0) -> void:
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			continue
		rb.sleeping = false
		var imp := Vector3(randf_range(-1.1, 1.1), randf_range(0.55, 1.15), randf_range(-1.1, 1.1)) * strength * clampf(rb.mass, 0.5, 1.35)
		rb.apply_central_impulse(imp)
		if entry.get("prize_type") == "plush":
			entry["squash_vel"] = float(entry.get("squash_vel", 0.0)) + 4.8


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
			var ptype: String = String(entry.get("prize_type", "capsule"))
			var bonus_coins: int = int(entry["coins"]) + RunState.get_mod_level("chaos_shockwave") * 2
			_stage.unregister_body(rb)
			rb.queue_free()
			_capsules.remove_at(i)

			SaveManager.meta["total_grabs"] = int(SaveManager.meta.get("total_grabs", 0)) + 1
			EventBus.camera_shake_requested.emit(0.38)

			if ptype == "junk":
				var jid: String = String(entry["junk_id"])
				var jdef: Dictionary = GameCatalog.JUNK_PROPS[jid]
				RunState.add_junk_buff(jid)
				AudioManager.play_sfx("coin_clink", 1.15)
				EventBus.prize_captured.emit({"prize_type": "junk", "junk_id": jid, "coins": bonus_coins})
				EventBus.pusher_drop_requested.emit(bonus_coins, [])
				EventBus.toast_requested.emit("실물 소품 [%s] 획득! (%s · 코인 +%d)" % [String(jdef["name"]), String(jdef["desc"]), bonus_coins], Color("#94a3b8"))
			else:
				var unit_id: String = String(entry["unit_id"])
				var merged := RunState.add_unit(unit_id)
				AudioManager.play_sfx("jackpot", 1.08 if merged else 1.0)
				EventBus.prize_captured.emit({"prize_type": ptype, "unit_id": unit_id, "merged": merged, "coins": bonus_coins})
				var orb_pool := ["fire", "frost", "volt", "heal"]
				var orb_pick: String = orb_pool[RunState.rng.randi() % orb_pool.size()]
				EventBus.pusher_drop_requested.emit(bonus_coins, [orb_pick])
				var uname: String = GameCatalog.UNITS[unit_id]["name"]
				var plabel: String = GameCatalog.PRIZE_ECOSYSTEM[ptype]["label"]
				var msg := "★ %s 2성/3성 합성!" % uname if merged else "🎉 [%s] %s 획득! (+코인 %d & 오브)" % [plabel, uname, bonus_coins]
				EventBus.toast_requested.emit(msg, Color("#fde047"))
	return any_captured


func sync_multimeshes(delta: float = 0.016) -> void:
	var hide_xf := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
	var flip_bot := Basis(Vector3.RIGHT, PI)

	var cap_i := 0
	var plush_i := 0
	var box_i := 0
	var rock_i := 0
	var can_i := 0
	var duck_i := 0

	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			continue
		var pt := String(entry.get("prize_type", "capsule"))
		match pt:
			"capsule":
				if cap_i < _cap_bottom_mm.multimesh.instance_count:
					var r: float = float(entry["radius"])
					var sb := rb.transform.basis.scaled(Vector3.ONE * r)
					var xf := Transform3D(sb, rb.transform.origin)
					_cap_top_mm.multimesh.set_instance_transform(cap_i, xf)
					_cap_seam_mm.multimesh.set_instance_transform(cap_i, xf)
					_cap_bottom_mm.multimesh.set_instance_transform(cap_i, Transform3D(sb * flip_bot, rb.transform.origin))
					_cap_bottom_mm.multimesh.set_instance_color(cap_i, entry["color"])
					cap_i += 1
			"plush":
				if plush_i < _plush_body_mm.multimesh.instance_count:
					# Visual jelly squash-and-stretch spring oscillator
					var dv := (rb.linear_velocity - (entry["prev_vel"] as Vector3)).length()
					entry["prev_vel"] = rb.linear_velocity
					var sq: float = float(entry["squash"])
					var sqv: float = float(entry["squash_vel"])
					if dv > 0.65:
						sqv += clampf(dv * 1.4, 0.0, 5.5)
					sqv += (-95.0 * sq - 11.0 * sqv) * minf(delta, 0.05)
					sq = clampf(sq + sqv * minf(delta, 0.05), -0.45, 0.65)
					entry["squash"] = sq
					entry["squash_vel"] = sqv

					var jelly := Vector3(1.0 + sq * 0.18, 1.0 - sq * 0.22, 1.0 + sq * 0.18)
					var xf := rb.transform
					_plush_body_mm.multimesh.set_instance_transform(plush_i, Transform3D(xf.basis.scaled(jelly), xf.origin))
					_plush_body_mm.multimesh.set_instance_color(plush_i, entry["color"])
					_plush_head_mm.multimesh.set_instance_transform(plush_i, Transform3D(xf.basis.scaled(jelly), xf * Vector3(0.0, 0.155 * jelly.y, 0.0)))
					_plush_head_mm.multimesh.set_instance_color(plush_i, entry["head_color"])
					_plush_limb_mm.multimesh.set_instance_transform(plush_i * 2, Transform3D(xf.basis, xf * Vector3(-0.115 * jelly.x, 0.025, 0.0)))
					_plush_limb_mm.multimesh.set_instance_color(plush_i * 2, entry["color"])
					_plush_limb_mm.multimesh.set_instance_transform(plush_i * 2 + 1, Transform3D(xf.basis, xf * Vector3(0.115 * jelly.x, 0.025, 0.0)))
					_plush_limb_mm.multimesh.set_instance_color(plush_i * 2 + 1, entry["color"])
					_plush_tag_mm.multimesh.set_instance_transform(plush_i, Transform3D(xf.basis, xf * Vector3(0.0, 0.195, -0.095)))
					plush_i += 1
			"box":
				if box_i < _box_mm.multimesh.instance_count:
					_box_mm.multimesh.set_instance_transform(box_i, rb.transform)
					_box_mm.multimesh.set_instance_color(box_i, entry["color"])
					box_i += 1
			"junk":
				var jid := String(entry["junk_id"])
				if jid == "rock" and rock_i < _junk_rock_mm.multimesh.instance_count:
					_junk_rock_mm.multimesh.set_instance_transform(rock_i, rb.transform)
					rock_i += 1
				elif jid == "can" and can_i < _junk_can_mm.multimesh.instance_count:
					_junk_can_mm.multimesh.set_instance_transform(can_i, rb.transform)
					can_i += 1
				elif jid == "rubberduck" and duck_i < _junk_duck_mm.multimesh.instance_count:
					_junk_duck_mm.multimesh.set_instance_transform(duck_i, rb.transform)
					_junk_beak_mm.multimesh.set_instance_transform(duck_i, Transform3D(rb.transform.basis, rb.transform * Vector3(0.0, 0.015, 0.105)))
					duck_i += 1

	for i in range(cap_i, _cap_bottom_mm.multimesh.instance_count):
		_cap_top_mm.multimesh.set_instance_transform(i, hide_xf)
		_cap_seam_mm.multimesh.set_instance_transform(i, hide_xf)
		_cap_bottom_mm.multimesh.set_instance_transform(i, hide_xf)
	for i in range(plush_i, _plush_body_mm.multimesh.instance_count):
		_plush_body_mm.multimesh.set_instance_transform(i, hide_xf)
		_plush_head_mm.multimesh.set_instance_transform(i, hide_xf)
		_plush_limb_mm.multimesh.set_instance_transform(i * 2, hide_xf)
		_plush_limb_mm.multimesh.set_instance_transform(i * 2 + 1, hide_xf)
		_plush_tag_mm.multimesh.set_instance_transform(i, hide_xf)
	for i in range(box_i, _box_mm.multimesh.instance_count):
		_box_mm.multimesh.set_instance_transform(i, hide_xf)
	for i in range(rock_i, _junk_rock_mm.multimesh.instance_count):
		_junk_rock_mm.multimesh.set_instance_transform(i, hide_xf)
	for i in range(can_i, _junk_can_mm.multimesh.instance_count):
		_junk_can_mm.multimesh.set_instance_transform(i, hide_xf)
	for i in range(duck_i, _junk_duck_mm.multimesh.instance_count):
		_junk_duck_mm.multimesh.set_instance_transform(i, hide_xf)
		_junk_beak_mm.multimesh.set_instance_transform(i, hide_xf)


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
