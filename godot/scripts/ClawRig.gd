class_name ClawRig
extends Node3D

signal prize_collected(spec: Dictionary)
signal grab_attempt_finished(collected_any: bool)
signal caption_requested(msg: String)

const BIN_W := 3.2
const BIN_D := 2.8
const BIN_H := 3.55
const CHUTE_POS := Vector3(1.08, 0.35, 0.90)

var claw_state: String = "idle" # idle, descending, closing, ascending, to_chute, releasing, returning
var claw_pos := Vector3(-0.3, 3.05, 0.0)
var claw_vel := Vector3.ZERO
var state_timer := 0.0
var collected_this_drop := false

var claw_torque := 2.4
var rubber_friction := 1.40
var speed_mult := 1.0
var has_laser := false

var claw_hub: RigidBody3D
var gantry_bar: MeshInstance3D
var cable_mesh: MeshInstance3D
var aim_ring: MeshInstance3D
var laser_beam: MeshInstance3D
var cabinet_visual: Node3D
var boxes_root: Node3D

var prongs: Array[RigidBody3D] = []
var hinges: Array[HingeJoint3D] = []
var rubber_mat_phys: PhysicsMaterial
var prize_boxes: Array[RigidBody3D] = []

var _cabinet_rock := 0.0
var _rock_phase := 0.0

func _ready() -> void:
	_build_cabinet()
	_build_claw_assembly()

func _make_std_mat(col: Color, rough: float = 0.75, metal: float = 0.05, alpha: float = 1.0, emit: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit != Color.BLACK:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = 0.8
	return m

func _add_static_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, layer: int = 1, visible_mesh: bool = true) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = layer
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	if visible_mesh and mat != null:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		sb.add_child(mi)
	parent.add_child(sb)
	return sb

func _build_cabinet() -> void:
	cabinet_visual = Node3D.new()
	add_child(cabinet_visual)

	var wood_mat := _make_std_mat(Color("#38284e"), 0.82)
	var floor_mat := _make_std_mat(Color("#2f2442"), 0.90)
	var amber_mat := _make_std_mat(Color("#f5a623"), 0.45, 0.1, 1.0, Color("#7c4706"))
	var glass_mat := _make_std_mat(Color("#cdeeff"), 0.15, 0.0, 0.14)
	var chute_mat := _make_std_mat(Color("#1f6e73"), 0.35, 0.05, 0.55)

	# Floor (leaving an open drop hole at front-right chute!)
	# Left main floor strip (x: -1.6 .. 0.62)
	_add_static_box(cabinet_visual, Vector3(2.22, 0.16, BIN_D), Vector3(-0.49, 0.08, 0.0), floor_mat)
	# Right-back floor strip (x: 0.62 .. 1.6, z: -1.4 .. 0.46)
	_add_static_box(cabinet_visual, Vector3(0.98, 0.16, 1.86), Vector3(1.11, 0.08, -0.47), floor_mat)

	# 4 Corner Pillars + Top Marquee
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var pil := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.14, BIN_H, 0.14)
			pil.mesh = pm
			pil.material_override = wood_mat
			pil.position = Vector3(sx * (BIN_W * 0.5), BIN_H * 0.5, sz * (BIN_D * 0.5))
			cabinet_visual.add_child(pil)

	var marquee := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(BIN_W + 0.18, 0.36, 0.24)
	marquee.mesh = mm
	marquee.material_override = amber_mat
	marquee.position = Vector3(0, BIN_H + 0.16, BIN_D * 0.5)
	cabinet_visual.add_child(marquee)

	# 4 Invisible/Glass Containment Walls so boxes never escape!
	_add_static_box(cabinet_visual, Vector3(0.10, BIN_H, BIN_D), Vector3(-BIN_W * 0.5, BIN_H * 0.5, 0), glass_mat, 1, false)
	_add_static_box(cabinet_visual, Vector3(0.10, BIN_H, BIN_D), Vector3(BIN_W * 0.5, BIN_H * 0.5, 0), glass_mat, 1, false)
	_add_static_box(cabinet_visual, Vector3(BIN_W, BIN_H, 0.10), Vector3(0, BIN_H * 0.5, -BIN_D * 0.5), glass_mat, 1, true)
	_add_static_box(cabinet_visual, Vector3(BIN_W, BIN_H, 0.10), Vector3(0, BIN_H * 0.5, BIN_D * 0.5), glass_mat, 1, false)

	# Chute Partition Walls (front-right corner box so boxes can't roll in unless lifted over!)
	_add_static_box(cabinet_visual, Vector3(0.08, 0.72, 0.96), Vector3(0.60, 0.44, 0.92), chute_mat, 1, true)
	_add_static_box(cabinet_visual, Vector3(1.00, 0.72, 0.08), Vector3(1.10, 0.44, 0.44), chute_mat, 1, true)

	# Chute Sensor Area3D below the open chute hole!
	var chute_area := Area3D.new()
	chute_area.position = Vector3(1.10, -0.30, 0.92)
	chute_area.collision_layer = 0
	chute_area.collision_mask = 2 # Detects Layer 2 Prize Boxes
	var cshape := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(0.95, 0.80, 0.95)
	cshape.shape = cbox
	chute_area.add_child(cshape)
	chute_area.body_entered.connect(_on_chute_body_entered)
	cabinet_visual.add_child(chute_area)

	# Gantry Bar + Aim Ring + Optional Laser Beam
	gantry_bar = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(BIN_W - 0.1, 0.08, 0.08)
	gantry_bar.mesh = gm
	gantry_bar.material_override = _make_std_mat(Color("#b8a9d1"), 0.3, 0.5)
	gantry_bar.position = Vector3(0, BIN_H - 0.1, 0)
	cabinet_visual.add_child(gantry_bar)

	cable_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.022
	cm.bottom_radius = 0.022
	cm.height = 1.0
	cable_mesh.mesh = cm
	cable_mesh.material_override = _make_std_mat(Color("#e2e8f0"), 0.3, 0.6)
	cabinet_visual.add_child(cable_mesh)

	aim_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.28
	tm.outer_radius = 0.35
	aim_ring.mesh = tm
	aim_ring.material_override = _make_std_mat(Color("#ffd93d"), 0.3, 0.1, 0.85, Color("#ffd93d"))
	aim_ring.position = Vector3(0, 0.18, 0)
	cabinet_visual.add_child(aim_ring)

	laser_beam = MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.015
	lm.bottom_radius = 0.015
	lm.height = 3.0
	laser_beam.mesh = lm
	laser_beam.material_override = _make_std_mat(Color("#ff5252"), 0.2, 0.0, 0.65, Color("#ff5252"))
	laser_beam.visible = false
	cabinet_visual.add_child(laser_beam)

	boxes_root = Node3D.new()
	cabinet_visual.add_child(boxes_root)

func _build_claw_assembly() -> void:
	# Kinematic Claw Hub (drives the 3 dynamic HingeJoint3D prongs)
	claw_hub = RigidBody3D.new()
	claw_hub.freeze = true
	claw_hub.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	claw_hub.collision_layer = 4
	claw_hub.collision_mask = 2
	claw_hub.position = claw_pos

	var hub_col := CollisionShape3D.new()
	var hub_sh := CylinderShape3D.new()
	hub_sh.radius = 0.13
	hub_sh.height = 0.16
	hub_col.shape = hub_sh
	claw_hub.add_child(hub_col)

	var hub_mi := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.13
	hub_mesh.bottom_radius = 0.15
	hub_mesh.height = 0.16
	hub_mi.mesh = hub_mesh
	hub_mi.material_override = _make_std_mat(Color("#f4ece1"), 0.35, 0.4)
	claw_hub.add_child(hub_mi)
	cabinet_visual.add_child(claw_hub)

	# High-friction Rubber Thimble PhysicsMaterial (rough=true -> uses MAX friction against boxes!)
	rubber_mat_phys = PhysicsMaterial.new()
	rubber_mat_phys.friction = rubber_friction
	rubber_mat_phys.rough = true
	rubber_mat_phys.bounce = 0.04

	var metal_mat := _make_std_mat(Color("#e8dfd2"), 0.30, 0.55)
	var rubber_vis_mat := _make_std_mat(Color("#ff595e"), 0.92, 0.0) # Red rubber thimbles at tips!

	# Create 3 Articulated Dynamic RigidBody3D Prongs with Compound Curved Colliders + Rubber Tips
	for i in range(3):
		var yaw := (float(i) / 3.0) * TAU + 0.3
		var radial := Vector3(cos(yaw), 0.0, sin(yaw))

		var prong := RigidBody3D.new()
		prong.mass = 0.28
		prong.continuous_cd = true
		prong.can_sleep = false
		prong.linear_damp = 1.6
		prong.angular_damp = 2.4
		prong.collision_layer = 4
		prong.collision_mask = 2 # Collides with Layer 2 prize boxes (never self-jams with other prongs!)
		prong.physics_material_override = rubber_mat_phys
		prong.position = claw_pos + radial * 0.13 + Vector3(0, -0.06, 0)
		prong.rotation = Vector3(0, -yaw, deg_to_rad(28.0)) # Start wide open!

		# 1. Upper curved arm (angled outward -> creates the hollow inner pocket!)
		var upper_col := CollisionShape3D.new()
		var upper_sh := BoxShape3D.new()
		upper_sh.size = Vector3(0.055, 0.34, 0.06)
		upper_col.shape = upper_sh
		upper_col.position = Vector3(0.11, -0.14, 0)
		upper_col.rotation.z = deg_to_rad(36.0)
		prong.add_child(upper_col)

		var upper_mi := MeshInstance3D.new()
		var upper_bm := BoxMesh.new()
		upper_bm.size = upper_sh.size
		upper_mi.mesh = upper_bm
		upper_mi.material_override = metal_mat
		upper_mi.transform = upper_col.transform
		prong.add_child(upper_mi)

		# 2. Lower inward hook (angles back inward to cradle boxes inside the cavity!)
		var lower_col := CollisionShape3D.new()
		var lower_sh := BoxShape3D.new()
		lower_sh.size = Vector3(0.05, 0.28, 0.055)
		lower_col.shape = lower_sh
		lower_col.position = Vector3(0.15, -0.39, 0)
		lower_col.rotation.z = deg_to_rad(-28.0)
		prong.add_child(lower_col)

		var lower_mi := MeshInstance3D.new()
		var lower_bm := BoxMesh.new()
		lower_bm.size = lower_sh.size
		lower_mi.mesh = lower_bm
		lower_mi.material_override = metal_mat
		lower_mi.transform = lower_col.transform
		prong.add_child(lower_mi)

		# 3. Rubber Thimble Grip Tip at the very end!
		var tip_col := CollisionShape3D.new()
		var tip_sh := SphereShape3D.new()
		tip_sh.radius = 0.048
		tip_col.shape = tip_sh
		tip_col.position = Vector3(0.09, -0.52, 0)
		prong.add_child(tip_col)

		var tip_mi := MeshInstance3D.new()
		var tip_sm := SphereMesh.new()
		tip_sm.radius = 0.048
		tip_sm.height = 0.096
		tip_mi.mesh = tip_sm
		tip_mi.material_override = rubber_vis_mat
		tip_mi.position = tip_col.position
		prong.add_child(tip_mi)

		cabinet_visual.add_child(prong)
		prongs.append(prong)

		# Real Jolt HingeJoint3D connecting Hub -> Prong (rotates around local Z tangent!)
		var hinge := HingeJoint3D.new()
		hinge.position = prong.position
		hinge.rotation = Vector3(0, -yaw, 0)
		hinge.node_a = claw_hub.get_path()
		hinge.node_b = prong.get_path()
		hinge.exclude_nodes_from_collision = true
		hinge.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		hinge.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(-14.0))
		hinge.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(46.0))
		hinge.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, true)
		hinge.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, -3.6)
		hinge.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, 6.0)
		cabinet_visual.add_child(hinge)
		hinges.append(hinge)

func set_claw_stats(torque: float, friction: float, spd_mult: float, laser: bool) -> void:
	claw_torque = torque
	rubber_friction = friction
	speed_mult = spd_mult
	has_laser = laser
	if rubber_mat_phys:
		rubber_mat_phys.friction = rubber_friction

func _set_prongs_motor(closing: bool) -> void:
	for h in hinges:
		if closing:
			h.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, 2.9)
			h.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, claw_torque)
		else:
			h.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, -3.6)
			h.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, 6.0)

func reset_claw() -> void:
	claw_pos = Vector3(-0.3, 3.05, 0.0)
	claw_vel = Vector3.ZERO
	claw_state = "idle"
	state_timer = 0.0
	collected_this_drop = false
	_set_prongs_motor(false)

func populate_bin(specs: Array[Dictionary], is_reroll: bool = false) -> void:
	for b in prize_boxes:
		if is_instance_valid(b):
			b.queue_free()
	prize_boxes.clear()

	for idx in range(specs.size()):
		spawn_prize_box(specs[idx], idx, is_reroll)

	if is_reroll:
		_cabinet_rock = 0.75
		caption_requested.emit("🔄 통 리롤! 새 3D 피규어 박스들이 와르르 쏟아집니다!")

func spawn_prize_box(sp: Dictionary, idx: int, high_drop: bool = false) -> void:
	var rb := RigidBody3D.new()
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4 # Collides with cabinet, other boxes, and claw prongs!
	rb.continuous_cd = true
	rb.mass = float(sp.get("mass", 1.0))
	rb.linear_damp = 0.25
	rb.angular_damp = 0.35

	var pm := PhysicsMaterial.new()
	pm.friction = float(sp.get("friction", 0.46))
	pm.bounce = 0.08
	rb.physics_material_override = pm

	var size := Vector3(0.56, 0.70, 0.32)
	if sp["kind"] == "capsule" or sp["kind"] == "tag_hazard":
		size = Vector3(0.50, 0.50, 0.38)
	elif sp["kind"] == "junk":
		size = Vector3(0.46, 0.40, 0.38)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	rb.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# Clean themed cardboard body (no stretched character texture on side/top faces!)
	var body_mat := StandardMaterial3D.new()
	body_mat.roughness = 0.78
	body_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	body_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var front_tex: Texture2D
	if sp["kind"] == "unit":
		var ud := GameData.get_unit(sp["unit_id"])
		body_mat.albedo_color = Color(ud["pal"]["cape"])
		front_tex = PixelHeroArt.get_box_front_texture(sp["unit_id"], bool(sp.get("is_merge", false)))
	elif sp["kind"] == "capsule":
		var bg := "#e5961c" if sp.get("rarity") == "legendary" else "#7b4bb7"
		body_mat.albedo_color = Color(bg)
		front_tex = PixelHeroArt.get_special_box_texture(sp.get("rarity", "rare"), bg, "#ffd93d")
	elif sp["kind"] == "tag_hazard":
		body_mat.albedo_color = Color("#c92a2a")
		front_tex = PixelHeroArt.get_special_box_texture("hazard", "#c92a2a", "#ffd93d")
	else:
		body_mat.albedo_color = Color("#5a5366")
		front_tex = PixelHeroArt.get_special_box_texture(sp.get("junk_id", "rock"), "#5a5366", "#ffd93d")

	mi.material_override = body_mat
	rb.add_child(mi)

	# Crisp Front & Back Display Window Quads (+Z and -Z faces)
	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_texture = front_tex
	win_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	win_mat.roughness = 0.45
	win_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	win_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var qm := QuadMesh.new()
	qm.size = Vector2(size.x * 0.90, size.y * 0.90)

	var front_quad := MeshInstance3D.new()
	front_quad.mesh = qm
	front_quad.material_override = win_mat
	front_quad.position = Vector3(0, 0, size.z * 0.5 + 0.002)
	front_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(front_quad)

	var back_quad := MeshInstance3D.new()
	back_quad.mesh = qm
	back_quad.material_override = win_mat
	back_quad.position = Vector3(0, 0, -size.z * 0.5 - 0.002)
	back_quad.rotation.y = PI
	back_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(back_quad)

	# Natural piled spawn positions (avoiding the front-right chute!)
	var rx := randf_range(-1.18, 1.05)
	var rz := randf_range(-0.98, 0.92)
	if rx > 0.36 and rz > 0.25:
		rx = randf_range(-1.15, 0.25)
	var layer := idx / 6
	var ry := (2.15 + layer * 0.52 + randf() * 0.25) if high_drop else (0.55 + layer * 0.48 + randf() * 0.16)
	rb.position = Vector3(rx, ry, rz)
	# Lie flat or tilted so boxes stack organically like a real UFO catcher!
	rb.rotation = Vector3(-PI * 0.5 + randf_range(-0.45, 0.45), randf_range(0, TAU), randf_range(-0.45, 0.45))
	rb.set_meta("spec", sp)

	boxes_root.add_child(rb)
	prize_boxes.append(rb)

func shake_bin() -> void:
	_cabinet_rock = 1.0
	for b in prize_boxes:
		if not is_instance_valid(b):
			continue
		var up_boost := 4.8 if b.position.y < 0.65 else 2.6
		b.apply_central_impulse(Vector3(randf_range(-2.6, 2.6), up_boost + randf() * 1.4, randf_range(-2.4, 2.4)) * b.mass)
		b.apply_torque_impulse(Vector3(randf_range(-0.7, 0.7), randf_range(-0.6, 0.6), randf_range(-0.7, 0.7)) * b.mass)
	caption_requested.emit("🫨 기계 흔들기! 아래 깔린 피규어 박스가 뒤집혀 올라옵니다!")

func _on_chute_body_entered(body: Node3D) -> void:
	if body is RigidBody3D and body.has_meta("spec"):
		var spec: Dictionary = body.get_meta("spec")
		body.remove_meta("spec")
		prize_boxes.erase(body)
		body.queue_free()
		collected_this_drop = true
		prize_collected.emit(spec)

func step_claw(delta: float, move_dir: Vector2, fine: bool, drop_held: bool, can_drop: bool) -> void:
	if _cabinet_rock > 0.0:
		_cabinet_rock = maxf(0.0, _cabinet_rock - 2.4 * delta)
		_rock_phase += delta * 42.0
		cabinet_visual.position.x = sin(_rock_phase) * _cabinet_rock * 0.12
	else:
		cabinet_visual.position.x = 0.0

	match claw_state:
		"idle":
			_set_prongs_motor(false)
			var spd := 2.2 * speed_mult * (0.38 if fine else 1.0)
			claw_vel.x = move_toward(claw_vel.x, move_dir.x * spd, 12.0 * delta)
			claw_vel.z = move_toward(claw_vel.z, move_dir.y * spd, 12.0 * delta)
			claw_pos.x = clampf(claw_pos.x + claw_vel.x * delta, -1.28, 1.28)
			claw_pos.z = clampf(claw_pos.z + claw_vel.z * delta, -1.08, 1.08)
			claw_pos.y = move_toward(claw_pos.y, 3.05, 3.0 * delta)
			if drop_held and can_drop:
				claw_state = "descending"
				collected_this_drop = false
				claw_vel = Vector3.ZERO
		"descending":
			claw_pos.y -= 1.85 * delta
			# Stop when reaching bin floor height or player releases Space!
			if not drop_held or claw_pos.y <= 0.76:
				claw_state = "closing"
				state_timer = 0.42
				_set_prongs_motor(true)
		"closing":
			state_timer -= delta
			if state_timer <= 0.0:
				claw_state = "ascending"
		"ascending":
			claw_pos.y += 1.35 * speed_mult * delta
			if claw_pos.y >= 3.05:
				claw_pos.y = 3.05
				claw_state = "to_chute"
		"to_chute":
			var target := Vector3(1.10, 3.05, 0.92)
			var diff := target - claw_pos
			diff.y = 0.0
			if diff.length() > 0.06:
				claw_pos += diff.normalized() * minf(diff.length(), 2.2 * delta)
			else:
				claw_state = "releasing"
				state_timer = 0.72
				_set_prongs_motor(false)
		"releasing":
			state_timer -= delta
			if state_timer <= 0.0:
				claw_state = "returning"
				grab_attempt_finished.emit(collected_this_drop)
		"returning":
			var home := Vector3(-0.3, 3.05, 0.0)
			claw_pos = claw_pos.move_toward(home, 2.8 * delta)
			if claw_pos.distance_to(home) < 0.06:
				claw_state = "idle"

	# Sync kinematic hub + visual gantry/cable/aim ring
	claw_hub.position = claw_pos
	gantry_bar.position.z = claw_pos.z
	var cable_len := maxf(0.15, (BIN_H - 0.1) - claw_pos.y)
	cable_mesh.scale.y = cable_len
	cable_mesh.position = Vector3(claw_pos.x, claw_pos.y + cable_len * 0.5, claw_pos.z)
	aim_ring.position = Vector3(claw_pos.x, 0.18, claw_pos.z)
	aim_ring.visible = (claw_state == "idle")
	laser_beam.visible = has_laser and claw_state == "idle"
	if laser_beam.visible:
		laser_beam.position = Vector3(claw_pos.x, claw_pos.y * 0.5, claw_pos.z)
		laser_beam.scale.y = claw_pos.y / 3.0
