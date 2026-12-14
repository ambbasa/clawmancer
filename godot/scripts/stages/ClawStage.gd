class_name ClawStage
extends StageBase

## Independent 3D Arcade Claw Machine stage:
## - True Jolt 3D articulated claw (3-prong or 4-prong with Chaos Mod)
## - 4 distinct Capsule physics archetypes (Sphere, Rare Box, Magnetic Metal Core, Eccentric Tumbler)
## - 4 Claw Mod builds (Power Grip, Magnet Coil, Precision Laser, Chaos Shockwave)
## - MultiMeshInstance3D batching for all capsule shells (2 draw calls total for 18-24 capsules)
## - Unskinned 1.2K-tri vertex-colored LOD figurines inside capsules (0 Skeleton3Ds)

enum ClawState { IDLE, DESCEND, CLOSE, LIFT, RETURN_HOME, RELEASE }

const BIN_HALF_X := 1.32
const BIN_HALF_Z := 1.08
const FLOOR_Y := 0.0
const CHUTE_MIN_X := -1.32
const CHUTE_MAX_X := -0.68
const CHUTE_MIN_Z := 0.44
const CHUTE_MAX_Z := 1.08
const TOP_Y := 2.25
const DROP_MIN_Y := 0.44

var state: ClawState = ClawState.IDLE
var state_timer: float = 0.0

var gantry_pos := Vector2(0.25, -0.1)
var claw_y: float = TOP_Y
var prong_open_angle: float = 0.30  # radians (0.58 = wide open, 0.08 = gripped)
var input_move := Vector2.ZERO
var _captured_this_turn: bool = false

var _gantry_node: Node3D
var _head_node: Node3D
var _rod_mesh: MeshInstance3D
var _laser_beam: MeshInstance3D
var _laser_ring: MeshInstance3D
var _prong_pivots: Array[Node3D] = []
var _prong_bodies: Array[AnimatableBody3D] = []
var _glass_pane: MeshInstance3D

# MultiMesh batching for capsules (opaque bottom + transparent top = 2 draw calls)
var _cap_bottom_mm: MultiMeshInstance3D
var _cap_top_mm: MultiMeshInstance3D
var _cap_container: Node3D
var _capsules: Array[Dictionary] = []  # {rb, spec, lod_node, slot_idx}
var _lod_cache: Dictionary = {}
var _grabbed_capsule: RigidBody3D = null


func _ready() -> void:
	_build_cabinet()
	_build_claw_mechanism()
	_build_capsule_multimeshes()
	_respawn_bin_capsules()
	EventBus.mods_changed.connect(_sync_claw_mods)
	EventBus.profile_changed.connect(apply_profile)
	apply_profile(ProfileManager.profile)
	_sync_claw_mods()


func _build_cabinet() -> void:
	var red_mat := _make_mat(Color("#c9382c"), 0.32, 0.08)
	var cream_mat := _make_mat(Color("#f2e6cf"), 0.42, 0.0)
	var floor_mat := _make_mat(Color("#e8d4b0"), 0.55, 0.0)
	var chute_mat := _make_mat(Color("#3a2820"), 0.65, 0.0)

	# Static collision body for bin floor & 4 walls (Layer 1)
	var wall_body := StaticBody3D.new()
	wall_body.name = "CabinetWalls"
	wall_body.collision_layer = 1
	wall_body.collision_mask = 2 | 4
	var wall_pm := PhysicsMaterial.new()
	wall_pm.friction = 0.45
	wall_pm.bounce = 0.12
	wall_body.physics_material_override = wall_pm
	add_child(wall_body)

	# Main bin floor (excluding chute corner on front-left)
	_add_static_box(wall_body, Vector3(0.32, -0.06, 0.0), Vector3(2.04, 0.12, 2.20), floor_mat)
	_add_static_box(wall_body, Vector3(-1.00, -0.06, -0.34), Vector3(0.66, 0.12, 1.52), floor_mat)
	# Chute divider walls (short lip around front-left chute)
	_add_static_box(wall_body, Vector3(-0.66, 0.22, 0.76), Vector3(0.06, 0.44, 0.66), cream_mat)
	_add_static_box(wall_body, Vector3(-1.00, 0.22, 0.42), Vector3(0.68, 0.44, 0.06), cream_mat)
	# Outer cabinet boundary walls (invisible physics + clean corner posts)
	_add_static_box(wall_body, Vector3(-BIN_HALF_X - 0.06, 1.25, 0.0), Vector3(0.12, 2.5, 2.30), null)
	_add_static_box(wall_body, Vector3(BIN_HALF_X + 0.06, 1.25, 0.0), Vector3(0.12, 2.5, 2.30), null)
	_add_static_box(wall_body, Vector3(0.0, 1.25, -BIN_HALF_Z - 0.06), Vector3(2.80, 2.5, 0.12), cream_mat)
	_add_static_box(wall_body, Vector3(0.0, 1.25, BIN_HALF_Z + 0.06), Vector3(2.80, 2.5, 0.12), null)

	# Real 3D arcade cabinet pedestal & marquee canopy GLBs
	_mount_stage_glb("res://assets/stage_modular/claw_pedestal_base.glb", Vector3.ZERO, Vector3.ONE)
	_mount_stage_glb("res://assets/stage_modular/claw_canopy_marquee.glb", Vector3(0.0, 2.44, 0.0), Vector3.ONE)
	# 4 corner pillars
	for sx in [-1.34, 1.34]:
		for sz in [-1.10, 1.10]:
			_add_visual_box(self, Vector3(sx, 1.22, sz), Vector3(0.11, 2.44, 0.11), cream_mat, false)
	# Chute dark floor visual
	_add_visual_box(self, Vector3(-1.00, -0.35, 0.76), Vector3(0.62, 0.06, 0.62), chute_mat, false)

	# Single front glass pane (1 draw call instead of 4 overlapping panes)
	_glass_pane = MeshInstance3D.new()
	_glass_pane.name = "FrontGlass"
	var qm := QuadMesh.new()
	qm.size = Vector2(2.60, 2.30)
	_glass_pane.mesh = qm
	_glass_pane.position = Vector3(0.0, 1.22, BIN_HALF_Z + 0.02)
	_glass_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass_pane)


func _build_claw_mechanism() -> void:
	_gantry_node = Node3D.new()
	_gantry_node.name = "ClawGantry"
	add_child(_gantry_node)

	var metal_mat := _make_mat(Color("#c6ccd4"), 0.24, 0.75)
	var accent_mat := _make_mat(Color("#e8a838"), 0.30, 0.45)

	# Top carriage
	_add_visual_box(_gantry_node, Vector3(0.0, TOP_Y + 0.12, 0.0), Vector3(0.36, 0.12, 0.36), accent_mat, false)

	# Telescoping rod
	_rod_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.028
	cyl.bottom_radius = 0.028
	cyl.height = 1.0
	cyl.radial_segments = 10
	_rod_mesh.mesh = cyl
	_rod_mesh.material_override = metal_mat
	_rod_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gantry_node.add_child(_rod_mesh)

	# Claw head
	_head_node = Node3D.new()
	_head_node.name = "ClawHead"
	_gantry_node.add_child(_head_node)
	var hub := MeshInstance3D.new()
	var hub_m := CylinderMesh.new()
	hub_m.top_radius = 0.11
	hub_m.bottom_radius = 0.13
	hub_m.height = 0.14
	hub_m.radial_segments = 12
	hub.mesh = hub_m
	hub.material_override = accent_mat
	_head_node.add_child(hub)

	# Precision Laser Sight (visible when precision_laser mod >= 1, or faint guide at lv 0)
	var laser_mat := StandardMaterial3D.new()
	laser_mat.albedo_color = Color(0.28, 0.85, 1.0, 0.32)
	laser_mat.emission_enabled = true
	laser_mat.emission = Color("#48d8ff")
	laser_mat.emission_energy_multiplier = 1.4
	laser_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_laser_beam = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.012
	bm.bottom_radius = 0.012
	bm.height = 2.0
	bm.radial_segments = 8
	_laser_beam.mesh = bm
	_laser_beam.material_override = laser_mat
	_laser_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head_node.add_child(_laser_beam)

	_laser_ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.18
	rm.outer_radius = 0.22
	rm.rings = 16
	rm.ring_segments = 6
	_laser_ring.mesh = rm
	_laser_ring.material_override = laser_mat
	_laser_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_laser_ring)

	_rebuild_prongs(3)


func _rebuild_prongs(count: int) -> void:
	for p in _prong_pivots:
		if is_instance_valid(p):
			p.queue_free()
	_prong_pivots.clear()
	_prong_bodies.clear()

	var metal_mat := _make_mat(Color("#d8dde6"), 0.22, 0.80)
	var grip_lv := RunState.get_mod_level("power_grip")
	var prong_pm := PhysicsMaterial.new()
	prong_pm.friction = 0.68 + grip_lv * 0.22
	prong_pm.bounce = 0.04

	for i in range(count):
		var angle := (TAU / float(count)) * float(i)
		var pivot := Node3D.new()
		pivot.rotation.y = angle
		pivot.position = Vector3(cos(angle) * 0.09, -0.04, sin(angle) * 0.09)
		_head_node.add_child(pivot)
		_prong_pivots.append(pivot)

		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.collision_layer = 4  # Layer 3: Claw_Prongs
		body.collision_mask = 2   # Layer 2: Capsules
		body.physics_material_override = prong_pm
		pivot.add_child(body)
		_prong_bodies.append(body)

		# Seamless 3-segment curved pincer arm anchored directly to hub
		_add_prong_segment(body, Vector3(0.04, -0.08, 0.0), Vector3(0.036, 0.18, 0.044), -0.45, metal_mat)
		_add_prong_segment(body, Vector3(0.11, -0.22, 0.0), Vector3(0.034, 0.18, 0.044), 0.18, metal_mat)
		_add_prong_segment(body, Vector3(0.06, -0.35, 0.0), Vector3(0.032, 0.14, 0.048), 0.68, metal_mat)


func _add_prong_segment(parent: Node3D, pos: Vector3, sz: Vector3, rot_z: float, mat: Material) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = pos
	cs.rotation.z = rot_z
	parent.add_child(cs)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.z = rot_z
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _build_capsule_multimeshes() -> void:
	_cap_container = Node3D.new()
	_cap_container.name = "Capsules"
	add_child(_cap_container)

	_cap_bottom_mm = MultiMeshInstance3D.new()
	_cap_bottom_mm.name = "CapsuleBottomMultiMesh"
	_cap_bottom_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cap_bottom_mm)

	_cap_top_mm = MultiMeshInstance3D.new()
	_cap_top_mm.name = "CapsuleTopMultiMesh"
	_cap_top_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cap_top_mm)

	_rebuild_capsule_shell_meshes()


func _rebuild_capsule_shell_meshes() -> void:
	var prof := ProfileManager.profile
	var rad_seg := prof.capsule_radial_segments if prof != null else 14
	var rings := prof.capsule_rings if prof != null else 7
	var max_n := prof.max_capsules if prof != null else 24

	var bot_mesh := SphereMesh.new()
	bot_mesh.radius = 0.225
	bot_mesh.height = 0.225
	bot_mesh.is_hemisphere = true
	bot_mesh.radial_segments = rad_seg
	bot_mesh.rings = rings
	var bot_mat := StandardMaterial3D.new()
	bot_mat.vertex_color_use_as_albedo = true
	bot_mat.roughness = 0.35
	bot_mesh.material = bot_mat

	var mm_bot := MultiMesh.new()
	mm_bot.transform_format = MultiMesh.TRANSFORM_3D
	mm_bot.use_colors = true
	mm_bot.mesh = bot_mesh
	mm_bot.instance_count = max_n
	_cap_bottom_mm.multimesh = mm_bot

	var top_mesh := SphereMesh.new()
	top_mesh.radius = 0.228
	top_mesh.height = 0.228
	top_mesh.is_hemisphere = true
	top_mesh.radial_segments = rad_seg
	top_mesh.rings = rings
	var top_mat := StandardMaterial3D.new()
	top_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.26)
	top_mat.roughness = 0.08
	top_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	top_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	top_mesh.material = top_mat

	var mm_top := MultiMesh.new()
	mm_top.transform_format = MultiMesh.TRANSFORM_3D
	mm_top.use_colors = false
	mm_top.mesh = top_mesh
	mm_top.instance_count = max_n
	_cap_top_mm.multimesh = mm_top


func _respawn_bin_capsules() -> void:
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if is_instance_valid(rb):
			unregister_body(rb)
			rb.queue_free()
	_capsules.clear()

	var prof := ProfileManager.profile
	var total := prof.max_capsules if prof != null else 20
	var hero_ids := GameCatalog.get_hero_ids()
	var phys_keys := ["sphere_common", "sphere_common", "box_rare", "tumbler_eccentric", "metal_epic"]

	for i in range(total):
		var hid: String = hero_ids[i % hero_ids.size()]
		var pkey: String = phys_keys[i % phys_keys.size()]
		var pdef: Dictionary = GameCatalog.CAPSULE_PHYSICS[pkey]
		var udef: Dictionary = GameCatalog.UNITS[hid]

		var rb := RigidBody3D.new()
		rb.name = "Cap_%d" % i
		rb.collision_layer = 2   # Layer 2: Capsules
		rb.collision_mask = 1 | 2 | 4
		rb.mass = float(pdef["mass"])
		rb.linear_damp = 0.28
		rb.angular_damp = 0.45
		rb.continuous_cd = true
		var com: Vector3 = pdef["com_offset"]
		if com != Vector3.ZERO:
			rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
			rb.center_of_mass = com

		var pm := PhysicsMaterial.new()
		pm.friction = float(pdef["friction"])
		pm.bounce = float(pdef["bounce"])
		rb.physics_material_override = pm

		var cs := CollisionShape3D.new()
		if String(pdef["shape"]) == "box":
			var bs := BoxShape3D.new()
			bs.size = Vector3.ONE * (float(pdef["radius"]) * 1.85)
			cs.shape = bs
		else:
			var ss := SphereShape3D.new()
			ss.radius = float(pdef["radius"])
			cs.shape = ss
		rb.add_child(cs)

		# Spawn in clean layered grid avoiding chute corner
		var col := i % 5
		var row := (i / 5) % 4
		var layer := i / 20
		var sx := -0.45 + float(col) * 0.41 + randf_range(-0.04, 0.04)
		var sz := -0.78 + float(row) * 0.46 + randf_range(-0.04, 0.04)
		if sx < CHUTE_MAX_X + 0.16 and sz > CHUTE_MIN_Z - 0.16:
			sx = 0.85
		rb.position = Vector3(sx, 0.28 + float(layer) * 0.48 + randf_range(0.0, 0.12), sz)
		_cap_container.add_child(rb)
		register_body(rb)

		# Unskinned 1.2K-tri LOD figurine inside capsule (0 skeletons)
		var lod_node := _spawn_lod_figurine(String(udef["lod_glb"]))
		if lod_node != null:
			lod_node.scale = Vector3.ONE * 0.26
			lod_node.position = Vector3(0.0, -0.11, 0.0)
			rb.add_child(lod_node)

		_capsules.append({
			"rb": rb,
			"unit_id": hid,
			"phys_key": pkey,
			"color": udef["color"],
			"magnetic": bool(pdef["magnetic"]),
			"coins": int(pdef["coins"]),
		})


func _spawn_lod_figurine(path: String) -> Node3D:
	if not _lod_cache.has(path):
		if ResourceLoader.exists(path):
			_lod_cache[path] = load(path)
		else:
			_lod_cache[path] = null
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
		m.roughness = 0.48
		mi.material_override = m
	for c in node.get_children():
		_disable_shadows_and_apply_vcol(c)


func _sync_claw_mods() -> void:
	var want_prongs := 4 if RunState.get_mod_level("chaos_shockwave") >= 1 else 3
	if _prong_pivots.size() != want_prongs:
		_rebuild_prongs(want_prongs)
	else:
		var grip_lv := RunState.get_mod_level("power_grip")
		for b in _prong_bodies:
			if b.physics_material_override != null:
				b.physics_material_override.friction = 0.68 + grip_lv * 0.22
	var laser_lv := RunState.get_mod_level("precision_laser")
	if _laser_beam != null:
		_laser_beam.visible = true
		_laser_ring.scale = Vector3.ONE * (1.15 if laser_lv >= 1 else 0.85)


func apply_profile(profile: RenderProfile) -> void:
	if profile == null or _glass_pane == null:
		return
	if _capsules.size() > profile.max_capsules:
		while _capsules.size() > profile.max_capsules:
			var entry: Dictionary = _capsules.pop_back()
			var rb: RigidBody3D = entry["rb"]
			if is_instance_valid(rb):
				unregister_body(rb)
				rb.queue_free()
	if profile.enable_custom_glass_shader and ResourceLoader.exists("res://scripts/shaders/glass_fresnel.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/shaders/glass_fresnel.gdshader")
		_glass_pane.material_override = sm
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.92, 0.96, 1.0, 0.10)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_glass_pane.material_override = m


func trigger_drop() -> void:
	if not stage_active or state != ClawState.IDLE:
		return
	if RunState.grabs_left <= 0:
		EventBus.toast_requested.emit("이번 라운드 뽑기 횟수를 모두 사용했습니다!", Color("#f0c438"))
		return
	RunState.grabs_left -= 1
	_captured_this_turn = false
	_grabbed_capsule = null
	state = ClawState.DESCEND
	state_timer = 0.0
	AudioManager.play_sfx("clamp", 0.95)
	EventBus.claw_drop_started.emit()


func set_virtual_move(vec: Vector2) -> void:
	input_move = vec


func _physics_process(delta: float) -> void:
	if not stage_active:
		return
	_step_claw_state(delta)
	_check_chute_captures()
	_sync_claw_transforms()


func _process(_delta: float) -> void:
	if not visible:
		return
	_sync_capsule_multimeshes()


func _step_claw_state(delta: float) -> void:
	var move := input_move
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move.y += 1.0
	if move.length() > 1.0:
		move = move.normalized()

	var speed := 1.85 + float(RunState.get_mod_level("precision_laser")) * 0.25
	state_timer += delta

	match state:
		ClawState.IDLE:
			gantry_pos.x = clampf(gantry_pos.x + move.x * speed * delta, -BIN_HALF_X + 0.24, BIN_HALF_X - 0.24)
			gantry_pos.y = clampf(gantry_pos.y + move.y * speed * delta, -BIN_HALF_Z + 0.24, BIN_HALF_Z - 0.24)
			claw_y = lerpf(claw_y, TOP_Y, clampf(8.0 * delta, 0.0, 1.0))
			prong_open_angle = lerpf(prong_open_angle, 0.30, clampf(7.0 * delta, 0.0, 1.0))

		ClawState.DESCEND:
			claw_y = maxf(DROP_MIN_Y, claw_y - 1.75 * delta)
			prong_open_angle = lerpf(prong_open_angle, 0.38, clampf(8.0 * delta, 0.0, 1.0))
			_apply_magnet_pull(delta)
			if claw_y <= DROP_MIN_Y + 0.01 or state_timer > 1.25:
				_apply_chaos_shockwave()
				state = ClawState.CLOSE
				state_timer = 0.0
				AudioManager.play_sfx("clamp", 1.15)

		ClawState.CLOSE:
			prong_open_angle = lerpf(prong_open_angle, -0.06, clampf(6.5 * delta, 0.0, 1.0))
			_apply_magnet_pull(delta)
			if state_timer >= 0.42:
				_lock_best_capsule()
				state = ClawState.LIFT
				state_timer = 0.0

		ClawState.LIFT:
			claw_y = minf(TOP_Y, claw_y + 1.45 * delta)
			_assist_grabbed_capsule(delta)
			if claw_y >= TOP_Y - 0.02:
				state = ClawState.RETURN_HOME
				state_timer = 0.0

		ClawState.RETURN_HOME:
			var target := Vector2(-1.00, 0.76)  # Directly over chute
			var diff := target - gantry_pos
			if diff.length() <= 0.04:
				gantry_pos = target
				_grabbed_capsule = null
				state = ClawState.RELEASE
				state_timer = 0.0
			else:
				gantry_pos += diff.normalized() * minf(diff.length(), 1.95 * delta)
				_assist_grabbed_capsule(delta)

		ClawState.RELEASE:
			prong_open_angle = lerpf(prong_open_angle, 0.34, clampf(9.0 * delta, 0.0, 1.0))
			if state_timer >= 0.75:
				state = ClawState.IDLE
				state_timer = 0.0
				EventBus.claw_turn_finished.emit(_captured_this_turn)


func _apply_magnet_pull(delta: float) -> void:
	var mag_lv := RunState.get_mod_level("magnet_coil")
	if mag_lv <= 0:
		return
	var head_world := Vector3(gantry_pos.x, claw_y - 0.24, gantry_pos.y)
	var radius := 0.55 + float(mag_lv) * 0.16
	var force_mag := 16.0 + float(mag_lv) * 8.0
	for entry in _capsules:
		if not bool(entry["magnetic"]) and mag_lv < 3:
			continue
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			continue
		var d := head_world - rb.position
		var dist := d.length()
		if dist > 0.05 and dist < radius:
			rb.sleeping = false
			rb.apply_central_force(d.normalized() * force_mag * delta * 60.0)


func _apply_chaos_shockwave() -> void:
	var chaos_lv := RunState.get_mod_level("chaos_shockwave")
	if chaos_lv <= 0:
		return
	var origin := Vector3(gantry_pos.x, claw_y - 0.25, gantry_pos.y)
	var chute_dir := Vector3(-1.0, 0.25, 0.76) - origin
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			continue
		var dist := rb.position.distance_to(origin)
		if dist < 0.85:
			rb.sleeping = false
			rb.apply_central_impulse(chute_dir.normalized() * (1.2 + float(chaos_lv) * 0.65))
	EventBus.camera_shake_requested.emit(0.28)


func _lock_best_capsule() -> void:
	var pocket := Vector3(gantry_pos.x, claw_y - 0.26, gantry_pos.y)
	var grip_lv := RunState.get_mod_level("power_grip")
	var best_rb: RigidBody3D = null
	var best_d := 0.34 + float(grip_lv) * 0.04
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			continue
		var d := rb.position.distance_to(pocket)
		if d < best_d:
			best_d = d
			best_rb = rb
	_grabbed_capsule = best_rb
	if _grabbed_capsule != null:
		EventBus.claw_grab_feedback.emit(1.0, pocket)
		EventBus.camera_shake_requested.emit(0.18)


func _assist_grabbed_capsule(delta: float) -> void:
	if _grabbed_capsule == null or not is_instance_valid(_grabbed_capsule):
		return
	var pocket := Vector3(gantry_pos.x, claw_y - 0.27, gantry_pos.y)
	var grip_lv := RunState.get_mod_level("power_grip")
	# Heavier capsules can slip unless Power Grip is upgraded!
	var lift_capacity := 1.15 + float(grip_lv) * 0.32
	if _grabbed_capsule.mass > lift_capacity and state == ClawState.LIFT and claw_y > 1.35:
		if randf() < delta * 1.1:
			_grabbed_capsule = null
			return
	var to_pocket := pocket - _grabbed_capsule.position
	if to_pocket.length() > 0.48:
		_grabbed_capsule = null
		return
	_grabbed_capsule.sleeping = false
	_grabbed_capsule.linear_velocity = to_pocket * 14.0


func _check_chute_captures() -> void:
	for i in range(_capsules.size() - 1, -1, -1):
		var entry: Dictionary = _capsules[i]
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			_capsules.remove_at(i)
			continue
		if rb.position.y < -0.18 and rb.position.x <= CHUTE_MAX_X + 0.08 and rb.position.z >= CHUTE_MIN_Z - 0.08:
			_captured_this_turn = true
			var unit_id: String = entry["unit_id"]
			var bonus_coins: int = int(entry["coins"]) + RunState.get_mod_level("chaos_shockwave") * 2
			unregister_body(rb)
			rb.queue_free()
			_capsules.remove_at(i)

			var merged := RunState.add_unit(unit_id)
			SaveManager.meta["total_grabs"] = int(SaveManager.meta.get("total_grabs", 0)) + 1
			AudioManager.play_sfx("jackpot", 1.05 if merged else 1.0)
			EventBus.camera_shake_requested.emit(0.35)
			EventBus.prize_captured.emit({"unit_id": unit_id, "merged": merged, "coins": bonus_coins})
			var orb_pool := ["fire", "frost", "volt", "heal"]
			var orb_pick: String = orb_pool[RunState.rng.randi() % orb_pool.size()]
			EventBus.pusher_drop_requested.emit(bonus_coins, [orb_pick])
			var uname: String = GameCatalog.UNITS[unit_id]["name"]
			var msg := "★ %s 2성/3성 합성!" % uname if merged else "%s 획득! (+코인 %d & 오브 투하)" % [uname, bonus_coins]
			EventBus.toast_requested.emit(msg, Color("#f0c438"))


func _sync_claw_transforms() -> void:
	_gantry_node.position = Vector3(gantry_pos.x, 0.0, gantry_pos.y)
	_head_node.position = Vector3(0.0, claw_y, 0.0)
	var rod_len := maxf(0.12, (TOP_Y + 0.10) - claw_y)
	_rod_mesh.scale = Vector3(1.0, rod_len, 1.0)
	_rod_mesh.position = Vector3(0.0, claw_y + rod_len * 0.5, 0.0)

	for p in _prong_pivots:
		p.rotation.z = prong_open_angle

	if _laser_beam != null:
		var beam_h := maxf(0.1, claw_y - 0.05)
		_laser_beam.scale = Vector3(1.0, beam_h * 0.5, 1.0)
		_laser_beam.position = Vector3(0.0, -beam_h * 0.5, 0.0)
		_laser_ring.position = Vector3(gantry_pos.x, 0.03, gantry_pos.y)


func _sync_capsule_multimeshes() -> void:
	var mm_bot := _cap_bottom_mm.multimesh
	var mm_top := _cap_top_mm.multimesh
	if mm_bot == null or mm_top == null:
		return
	var cap_count := mini(_capsules.size(), mm_bot.instance_count)
	var flip_bot := Basis(Vector3.RIGHT, PI)
	var hide_xform := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -50, 0))

	for i in range(mm_bot.instance_count):
		if i < cap_count:
			var rb: RigidBody3D = _capsules[i]["rb"]
			if is_instance_valid(rb):
				var xf := rb.transform
				mm_top.set_instance_transform(i, xf)
				mm_bot.set_instance_transform(i, Transform3D(xf.basis * flip_bot, xf.origin))
				mm_bot.set_instance_color(i, _capsules[i]["color"])
				continue
		mm_top.set_instance_transform(i, hide_xform)
		mm_bot.set_instance_transform(i, hide_xform)


func _make_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _add_static_box(parent: StaticBody3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = pos
	parent.add_child(cs)
	if mat != null:
		_add_visual_box(parent, pos, sz, mat, false)


func _add_visual_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, cast_sh: bool) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _mount_stage_glb(path: String, pos: Vector3, scl: Vector3) -> void:
	if not ResourceLoader.exists(path):
		return
	var ps := load(path) as PackedScene
	if ps == null:
		return
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return
	inst.position = pos
	inst.scale = scl
	_strip_glb_shadows(inst)
	add_child(inst)


func _strip_glb_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_strip_glb_shadows(c)
