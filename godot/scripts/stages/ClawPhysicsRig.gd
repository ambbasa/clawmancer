class_name ClawPhysicsRig
extends RefCounted

## Manages Jolt 3D dynamic claw assembly (claw_hub pendulum, HingeJoint3D prongs, cradle grip,
## magnet, shockwave, L-hook tips, and long-wire swivel).

var _stage: StageBase
var claw_hub: RigidBody3D
var prongs: Array[RigidBody3D] = []
var hinges: Array[HingeJoint3D] = []
var tip_meshes: Array[MeshInstance3D] = []
var hook_meshes: Array[MeshInstance3D] = []
var hook_cols: Array[CollisionShape3D] = []
var weak_prong_markers: Array[MeshInstance3D] = []
var _mod_magnet_ring: MeshInstance3D
var _mod_torque_collar: MeshInstance3D
var _stock_tip_mat: StandardMaterial3D
var _rubber_tip_mat: StandardMaterial3D
var _hook_mat: StandardMaterial3D
var _prong_phys_mat: PhysicsMaterial
var _grip_friction: float = 0.30


func _init(stage: StageBase) -> void:
	_stage = stage


func build_assembly(prong_count: int) -> void:
	for h in hinges:
		if is_instance_valid(h):
			h.queue_free()
	hinges.clear()
	for pr in prongs:
		if is_instance_valid(pr):
			_stage.unregister_body(pr)
			pr.queue_free()
	prongs.clear()
	tip_meshes.clear()
	hook_meshes.clear()
	hook_cols.clear()
	weak_prong_markers.clear()
	if is_instance_valid(claw_hub):
		_stage.unregister_body(claw_hub)
		claw_hub.queue_free()

	claw_hub = RigidBody3D.new()
	claw_hub.name = "ClawHub"
	claw_hub.mass = 1.60
	claw_hub.continuous_cd = true
	claw_hub.can_sleep = false
	claw_hub.linear_damp = 0.42
	claw_hub.angular_damp = 6.5
	claw_hub.axis_lock_angular_y = (RunState.get_mod_level("swivel") <= 0)
	claw_hub.contact_monitor = true
	claw_hub.max_contacts_reported = 4
	claw_hub.collision_layer = 4
	claw_hub.collision_mask = 1 | 2
	claw_hub.position = _stage.get("trolley_pos") - Vector3(0.0, float(_stage.get("cable_len")) + 0.12, 0.0)

	var hub_col := CollisionShape3D.new()
	var hub_sh := CylinderShape3D.new()
	hub_sh.radius = 0.125; hub_sh.height = 0.16
	hub_col.shape = hub_sh
	claw_hub.add_child(hub_col)

	var chrome_mat := _make_mat(Color("#eef4ff"), 0.18, 0.94)
	_stock_tip_mat = _make_mat(Color("#8c2832"), 0.36, 0.05)
	_rubber_tip_mat = _make_mat(Color("#ff3548"), 0.22, 0.04)
	_hook_mat = _make_mat(Color("#f59e0b"), 0.24, 0.88)

	var brass_hub_mat := _make_mat(Color("#c89d4c"), 0.30, 0.84)
	var spring_mat := _make_mat(Color("#252830"), 0.45, 0.60)

	var head_scn: PackedScene = load("res://assets/stage_modular/claw_head_solenoid.glb")
	if head_scn != null:
		var hi := head_scn.instantiate()
		hi.name = "MechanicalClawHead"
		for ch in hi.find_children("*", "GeometryInstance3D", true, false):
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		claw_hub.add_child(hi)
	else:
		var hub_mi := MeshInstance3D.new()
		hub_mi.name = "MechanicalClawHead"
		hub_mi.mesh = _build_claw_head_assembly_mesh(prong_count)
		hub_mi.material_override = brass_hub_mat
		hub_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		claw_hub.add_child(hub_mi)

	_mod_magnet_ring = MeshInstance3D.new()
	var mrm := TorusMesh.new()
	mrm.inner_radius = 0.125; mrm.outer_radius = 0.165; mrm.rings = 16; mrm.ring_segments = 6
	_mod_magnet_ring.mesh = mrm
	_mod_magnet_ring.position = Vector3(0.0, -0.02, 0.0)
	_mod_magnet_ring.material_override = _make_emissive_mat(Color("#7dd3fc"), Color("#38bdf8"), 2.2)
	_mod_magnet_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mod_magnet_ring.visible = RunState.get_mod_level("magnet_coil") >= 1
	claw_hub.add_child(_mod_magnet_ring)

	_mod_torque_collar = MeshInstance3D.new()
	var tcm := CylinderMesh.new()
	tcm.top_radius = 0.145; tcm.bottom_radius = 0.145; tcm.height = 0.07; tcm.radial_segments = 14
	_mod_torque_collar.mesh = tcm
	_mod_torque_collar.position = Vector3(0.0, 0.15, 0.0)
	_mod_torque_collar.material_override = _make_emissive_mat(Color("#e8be66"), Color("#d97706"), 0.55)
	_mod_torque_collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mod_torque_collar.visible = RunState.get_mod_level("power_grip") >= 1
	claw_hub.add_child(_mod_torque_collar)

	_stage.add_child(claw_hub)
	_stage.register_body(claw_hub)

	_prong_phys_mat = PhysicsMaterial.new()
	_prong_phys_mat.friction = _grip_friction
	_prong_phys_mat.rough = false
	_prong_phys_mat.bounce = 0.03

	var upper_cm := CylinderMesh.new()
	upper_cm.top_radius = 0.028; upper_cm.bottom_radius = 0.032; upper_cm.height = 0.36; upper_cm.radial_segments = 12
	var tip_sm := CapsuleMesh.new()
	tip_sm.radius = 0.019; tip_sm.height = 0.088; tip_sm.radial_segments = 10; tip_sm.rings = 4
	var prong_tube_mesh := _build_tubular_prong_mesh()
	# 3d-metal-material brushed gunmetal-chrome (zero white emission -> sleek dark steel!)
	var prong_steel := _make_mat(Color("#dce3ec"), 0.19, 0.92)
	var hook_bm := BoxMesh.new()
	hook_bm.size = Vector3(0.085, 0.026, 0.034)

	var hub_pos := claw_hub.position
	for i in range(prong_count):
		var yaw := (float(i) / float(prong_count)) * TAU + 0.3
		var radial := Vector3(cos(yaw), 0.0, sin(yaw))

		var prong := RigidBody3D.new()
		prong.name = "Prong_%d" % i
		prong.mass = 0.34
		prong.continuous_cd = true
		prong.can_sleep = false
		prong.linear_damp = 0.50
		prong.angular_damp = 2.4
		prong.contact_monitor = true
		prong.max_contacts_reported = 4
		prong.collision_layer = 4
		prong.collision_mask = 1 | 2
		prong.physics_material_override = _prong_phys_mat
		prong.position = hub_pos + radial * 0.115 + Vector3(0.0, -0.055, 0.0)
		prong.rotation = Vector3(0.0, -yaw, deg_to_rad(18.0))

		var upper_col := CollisionShape3D.new()
		var upper_sh := CapsuleShape3D.new()
		upper_sh.radius = 0.018; upper_sh.height = 0.27
		upper_col.shape = upper_sh
		upper_col.position = Vector3(0.088, -0.125, 0.0)
		upper_col.rotation.z = deg_to_rad(32.0)
		prong.add_child(upper_col)

		var lower_col := CollisionShape3D.new()
		var lower_sh := CapsuleShape3D.new()
		lower_sh.radius = 0.020; lower_sh.height = 0.23
		lower_col.shape = lower_sh
		lower_col.position = Vector3(0.114, -0.340, 0.0)
		lower_col.rotation.z = deg_to_rad(-24.0)
		prong.add_child(lower_col)

		var arm_mi := MeshInstance3D.new()
		arm_mi.name = "TubularProngArm"
		arm_mi.mesh = prong_tube_mesh
		arm_mi.material_override = prong_steel
		arm_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prong.add_child(arm_mi)

		var tip_col := CollisionShape3D.new()
		var tip_sh := SphereShape3D.new()
		tip_sh.radius = 0.034
		tip_col.shape = tip_sh
		tip_col.position = Vector3(0.044, -0.456, 0.0)
		prong.add_child(tip_col)

		var tip_mi := MeshInstance3D.new()
		tip_mi.mesh = tip_sm; tip_mi.position = Vector3(0.058, -0.440, 0.0); tip_mi.rotation.z = deg_to_rad(-30.0); tip_mi.material_override = _stock_tip_mat
		tip_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prong.add_child(tip_mi)
		tip_meshes.append(tip_mi)

		# Phase 5-5: L-Hook inward bracket collider + visual (enabled when l_hook >= 1)
		var h_col := CollisionShape3D.new()
		var h_sh := BoxShape3D.new()
		h_sh.size = Vector3(0.052, 0.016, 0.024)
		h_col.shape = h_sh
		h_col.position = Vector3(0.032, -0.464, 0.0)
		h_col.disabled = (RunState.get_mod_level("l_hook") <= 0)
		prong.add_child(h_col)
		hook_cols.append(h_col)

		var h_mi := MeshInstance3D.new()
		h_mi.mesh = hook_bm; h_mi.position = h_col.position; h_mi.material_override = _hook_mat
		h_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h_mi.visible = (RunState.get_mod_level("l_hook") >= 1)
		prong.add_child(h_mi)
		hook_meshes.append(h_mi)

		# Weak-prong worn-linkage indicator ring at upper knuckle (visible when this prong is weakened)
		var w_mi := MeshInstance3D.new()
		var w_tm := TorusMesh.new()
		w_tm.inner_radius = 0.017
		w_tm.outer_radius = 0.025
		w_tm.rings = 10
		w_tm.ring_segments = 6
		w_mi.mesh = w_tm
		w_mi.position = Vector3(0.086, -0.128, 0.0)
		w_mi.rotation.z = deg_to_rad(32.0)
		w_mi.material_override = _make_emissive_mat(Color("#d97736"), Color("#c2410c"), 0.85)
		w_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w_mi.visible = false
		prong.add_child(w_mi)
		weak_prong_markers.append(w_mi)

		_stage.add_child(prong)
		_stage.register_body(prong)
		prongs.append(prong)

		var hinge := HingeJoint3D.new()
		hinge.position = prong.position
		hinge.rotation = Vector3(0.0, -yaw, 0.0)
		hinge.node_a = claw_hub.get_path()
		hinge.node_b = prong.get_path()
		hinge.exclude_nodes_from_collision = true
		hinge.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		hinge.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(6.5 if RunState.get_mod_level("l_hook") >= 1 else 8.0))
		hinge.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(31.5))
		hinge.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, true)
		hinge.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, -2.4)
		hinge.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, 0.14)
		_stage.add_child(hinge)
		hinges.append(hinge)


func sync_mods() -> void:
	var want_prongs := 4 if RunState.get_mod_level("chaos_shockwave") >= 1 else 3
	if prongs.size() != want_prongs:
		build_assembly(want_prongs)
	var grip_lv := RunState.get_mod_level("power_grip")
	var hook_lv := RunState.get_mod_level("l_hook")
	var swivel_lv := RunState.get_mod_level("swivel")

	if is_instance_valid(claw_hub):
		claw_hub.axis_lock_angular_y = (swivel_lv <= 0)
	_grip_friction = 0.30 + float(grip_lv) * 0.10
	if _prong_phys_mat != null:
		_prong_phys_mat.friction = _grip_friction
		_prong_phys_mat.rough = (_grip_friction >= 0.60)
	for tm in tip_meshes:
		if is_instance_valid(tm):
			tm.material_override = _rubber_tip_mat if grip_lv >= 1 else _stock_tip_mat
	for hm in hook_meshes:
		if is_instance_valid(hm):
			hm.visible = hook_lv >= 1
	for hc in hook_cols:
		if is_instance_valid(hc):
			hc.disabled = hook_lv <= 0
	if is_instance_valid(_mod_magnet_ring):
		_mod_magnet_ring.visible = RunState.get_mod_level("magnet_coil") >= 1
	if is_instance_valid(_mod_torque_collar):
		_mod_torque_collar.visible = grip_lv >= 1
	var wide := RunState.get_mod_level("chaos_shockwave") >= 2
	for h in hinges:
		if is_instance_valid(h):
			var lower_deg := 6.2 if wide else (6.8 if hook_lv >= 1 else 8.0)
			h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(lower_deg))
			h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(34.0 if wide else 31.5))


func set_weak_prong_indicator(weak_idx: int, weak_scale: float) -> void:
	var show_weak := weak_idx >= 0 and weak_scale < 0.92
	for i in range(weak_prong_markers.size()):
		var wm := weak_prong_markers[i]
		if is_instance_valid(wm):
			wm.visible = show_weak and (i == weak_idx)


func set_free_open_limit(free_open: bool) -> void:
	var wide := RunState.get_mod_level("chaos_shockwave") >= 2
	var hook_lv := RunState.get_mod_level("l_hook")
	var lower_deg := 1.0 if free_open else (6.2 if wide else (6.8 if hook_lv >= 1 else 8.0))
	for h in hinges:
		if is_instance_valid(h):
			h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(lower_deg))


func set_descend_slip_mode(descending: bool) -> void:
	if _prong_phys_mat == null:
		return
	if descending:
		_prong_phys_mat.friction = 0.08
		_prong_phys_mat.rough = false
	else:
		_prong_phys_mat.friction = _grip_friction
		_prong_phys_mat.rough = (_grip_friction >= 0.68)


func set_hinge_motor(vel: float, torque_nm: float, delta: float = 0.0083333, prong_scales: Array = []) -> void:
	# Godot Jolt HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE is per-step angular impulse (torque_nm * dt).
	var dt_clamped := clampf(delta, 0.004, 0.035)
	for i in range(hinges.size()):
		var h := hinges[i]
		if is_instance_valid(h):
			var sc := float(prong_scales[i]) if i < prong_scales.size() else 1.0
			h.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, vel)
			h.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, torque_nm * sc * dt_clamped)


func apply_cable_pendulum(delta: float, trolley_pos: Vector3, trolley_vel: Vector3, cable_len: float, carrying_or_clamping: bool = false, descending: bool = false, in_chute_settle: bool = false) -> void:
	if claw_hub == null:
		return
	if descending:
		claw_hub.apply_central_force(Vector3(0.0, -claw_hub.mass * 16.0, 0.0))
		if claw_hub.linear_velocity.y < -2.35:
			claw_hub.linear_velocity.y = -2.35
	var anchor := _stage.to_global(trolley_pos)
	var eyebolt := claw_hub.to_global(Vector3(0.0, 0.14, 0.0))
	var offset := eyebolt - anchor
	var dist := offset.length()

	if dist > cable_len and dist > 0.001:
		var dir := offset / dist
		var stretch := dist - cable_len
		var rel_vel := claw_hub.linear_velocity - trolley_vel
		var radial_vel := rel_vel.dot(dir)
		if radial_vel > 0.0:
			claw_hub.linear_velocity -= dir * radial_vel
		# Exact frame-rate-invariant exponential cable relaxation (identical decay at 60Hz & 120Hz, safe under fast-forward)
		var relax := 1.0 - exp(-18.0 * delta)
		claw_hub.linear_velocity -= dir * minf((stretch * relax) / maxf(delta, 0.004), 3.4)
		if stretch > 0.10:
			claw_hub.global_position -= dir * (stretch - 0.10)
		var arm := eyebolt - claw_hub.global_position
		claw_hub.apply_torque(arm.cross(-dir * (claw_hub.mass * 9.8)))

	var has_damper := RunState.get_mod_level("precision_laser") >= 1
	var swivel_lv := RunState.get_mod_level("swivel")
	var is_tut := TutorialManager.force_claw_success()
	var sway_damp := (18.5 if has_damper else 15.0) if cable_len < 0.48 else (9.5 if has_damper else 6.8)
	if descending and swivel_lv <= 0:
		if is_tut:
			sway_damp = maxf(sway_damp, 21.0)
		else:
			sway_damp = maxf(sway_damp, 10.5 if has_damper else 8.8)
	var act_prof: Dictionary = GameCatalog.get_act_claw_profile(RunState.current_act)
	var act_sway_mult := float(act_prof.get("sway_mult", 1.0))
	if carrying_or_clamping:
		var carry_sw_k := (1.0 + float(swivel_lv) * 0.28) / act_sway_mult
		sway_damp = maxf(5.2, maxf(sway_damp, 8.8 * carry_sw_k))
	elif swivel_lv >= 1 and not in_chute_settle and not descending:
		# Preserve IDLE stability while swivel adds carry damping & ceiling-thud absorption
		sway_damp = maxf(sway_damp, 15.0)
	if in_chute_settle:
		sway_damp = maxf(sway_damp, 15.0)
	var k_sway := 1.0 - exp(-sway_damp * delta)
	claw_hub.linear_velocity.x -= (claw_hub.linear_velocity.x - trolley_vel.x) * k_sway
	claw_hub.linear_velocity.z -= (claw_hub.linear_velocity.z - trolley_vel.z) * k_sway

	# Arcade upper cable collar (empty IDLE) & plumb-line lateral guide (DESCEND); zero horizontal yank while carrying
	var lat_err := Vector2(claw_hub.position.x - trolley_pos.x, claw_hub.position.z - trolley_pos.z)
	var lat_d := lat_err.length()
	if lat_d > 0.008:
		var guide_k := 0.0
		var guide_cap := 0.0
		if in_chute_settle:
			guide_k = 30.0; guide_cap = 5.5
		elif carrying_or_clamping:
			guide_k = 0.0; guide_cap = 0.0
		elif descending:
			guide_k = 240.0 if is_tut else 115.0
			guide_cap = 72.0 if is_tut else 32.0
		elif cable_len < 0.48:
			guide_k = 125.0 if is_tut else 55.0
			guide_cap = 34.0 if is_tut else 18.0
		if guide_k > 0.0:
			var pull_mag := minf(lat_d * guide_k, guide_cap) * claw_hub.mass
			claw_hub.apply_central_force(Vector3(-lat_err.x / lat_d * pull_mag, 0.0, -lat_err.y / lat_d * pull_mag))

	# Torque & velocity-based upright stabilization (never overwrite RigidBody3D.rotation directly,
	# which fights Jolt HingeJoint3D constraints and causes asymmetric prong twist/kicks).
	var up_dir := claw_hub.global_transform.basis.y.normalized()
	var tilt_axis := up_dir.cross(Vector3.UP)
	var tilt_angle := acos(clampf(up_dir.dot(Vector3.UP), -1.0, 1.0))
	var max_tilt := deg_to_rad(maxf(5.5, 8.0 - float(swivel_lv) * 1.1) if carrying_or_clamping else ((10.5 if descending else (18.0 if swivel_lv >= 1 else 15.0))))
	var stiff := (98.0 + float(swivel_lv) * 14.0) if carrying_or_clamping else (78.0 if descending else (38.0 if (swivel_lv >= 1 and not in_chute_settle) else 48.0))
	var ang_damp_k := (15.0 + float(swivel_lv) * 2.8) if carrying_or_clamping else (12.0 if descending else (7.5 if (swivel_lv >= 1 and not in_chute_settle) else 9.0))
	if in_chute_settle:
		ang_damp_k = maxf(ang_damp_k, 18.0)
	if tilt_axis.length_squared() > 0.000001:
		var restore_dir := tilt_axis.normalized()
		var restore_mag := claw_hub.mass * stiff * tilt_angle
		if tilt_angle > max_tilt * 0.7:
			restore_mag += claw_hub.mass * stiff * 2.2 * (tilt_angle - max_tilt * 0.7)
		claw_hub.apply_torque(restore_dir * restore_mag)
		if tilt_angle >= max_tilt:
			# Kill outward-tilting angular velocity and add gentle corrective angular speed
			var w_out := claw_hub.angular_velocity.dot(-restore_dir)
			if w_out > 0.0:
				claw_hub.angular_velocity += restore_dir * w_out
			claw_hub.angular_velocity += restore_dir * minf((tilt_angle - max_tilt) * 8.0, 1.8)

	var ang_keep := exp(-ang_damp_k * delta)
	claw_hub.angular_velocity.x *= ang_keep
	claw_hub.angular_velocity.z *= ang_keep
	if swivel_lv >= 1:
		if in_chute_settle or carrying_or_clamping:
			claw_hub.angular_velocity.y *= exp(-(12.0 if in_chute_settle else 7.5) * delta)
		else:
			# Free swivel spin coupled gently to lateral trolley motion (visual/empty-claw only)
			claw_hub.angular_velocity.y = clampf(claw_hub.angular_velocity.y * exp(-1.8 * delta) + (trolley_vel.x - trolley_vel.z) * 0.45 * delta, -4.5, 4.5)
	else:
		claw_hub.angular_velocity.y = 0.0

	var spd := claw_hub.linear_velocity.length()
	if spd > 8.5:
		claw_hub.linear_velocity = claw_hub.linear_velocity * (8.5 / spd)
	var bx_min := -2.45 * 0.5 + 0.18
	var bx_max := 2.45 * 0.5 - 0.18
	var bz_min := -2.20 * 0.5 + 0.18
	var bz_max := 2.20 * 0.5 - 0.18
	if claw_hub.position.x < bx_min or claw_hub.position.x > bx_max:
		claw_hub.position.x = clampf(claw_hub.position.x, bx_min, bx_max)
		claw_hub.linear_velocity.x *= 0.15
	if claw_hub.position.z < bz_min or claw_hub.position.z > bz_max:
		claw_hub.position.z = clampf(claw_hub.position.z, bz_min, bz_max)
		claw_hub.linear_velocity.z *= 0.15
	if claw_hub.position.y < 0.28 or claw_hub.position.y > 2.68 - 0.08:
		claw_hub.position.y = clampf(claw_hub.position.y, 0.28, 2.68 - 0.08)


func snap_to_trolley(trolley_pos: Vector3, cable_len: float) -> void:
	if claw_hub == null:
		return
	var hub_pos := trolley_pos - Vector3(0.0, cable_len + 0.12, 0.0)
	claw_hub.position = hub_pos
	claw_hub.rotation = Vector3.ZERO
	claw_hub.linear_velocity = Vector3.ZERO
	claw_hub.angular_velocity = Vector3.ZERO
	claw_hub.sleeping = false
	var prong_count := prongs.size()
	for i in range(prong_count):
		var pr := prongs[i]
		if not is_instance_valid(pr):
			continue
		var yaw := (float(i) / float(prong_count)) * TAU + 0.3
		var radial := Vector3(cos(yaw), 0.0, sin(yaw))
		pr.position = hub_pos + radial * 0.115 + Vector3(0.0, -0.055, 0.0)
		pr.rotation = Vector3(0.0, -yaw, deg_to_rad(18.0))
		pr.linear_velocity = Vector3.ZERO
		pr.angular_velocity = Vector3.ZERO
		pr.sleeping = false


func step_cradle_grip(delta: float, active_carry_state: bool, lifting_or_chute: bool, vr2_switched: bool, capsules: Array[Dictionary], _trolley_pos: Vector3, tutorial_release_drop: bool, release_elapsed: float = 0.0) -> bool:
	if claw_hub == null or not (active_carry_state or tutorial_release_drop):
		return false
	var pocket_center := claw_hub.to_global(Vector3(0.0, -0.335, 0.0))
	var hub_cols := claw_hub.get_colliding_bodies()
	var grip_lv := RunState.get_mod_level("power_grip")
	var hook_lv := RunState.get_mod_level("l_hook")
	var grip_mult := TutorialManager.claw_grip_multiplier()
	var any_carried := false

	for entry in capsules:
		var b: RigidBody3D = entry["rb"]
		if not is_instance_valid(b):
			continue
		var tutorial_force := TutorialManager.force_claw_success() and bool(entry.get("tutorial_target", false))
		if tutorial_force and tutorial_release_drop:
			# Let gravity drop naturally from the open prongs directly into the chute below
			b.collision_mask = 1 | 2 | 4
			b.sleeping = false
			b.linear_damp = 0.12
			b.angular_damp = 0.20
			if release_elapsed >= 0.48 and b.position.y > -0.02:
				b.linear_velocity = Vector3(0.0, minf(b.linear_velocity.y, -4.8), 0.0)
			continue
		if tutorial_force and active_carry_state:
			var d_pocket := b.global_position.distance_to(pocket_center)
			if d_pocket <= 0.65:
				any_carried = true
				b.collision_mask = 1
				b.sleeping = false
				var max_step := maxf(0.08, claw_hub.linear_velocity.length() * delta + 0.04)
				var step_dist := max_step if lifting_or_chute else minf(max_step, d_pocket * clampf(16.0 * delta, 0.0, 1.0))
				b.global_position = b.global_position.move_toward(pocket_center, step_dist)
				b.linear_velocity = claw_hub.linear_velocity
				b.angular_velocity = Vector3.ZERO
			continue
		var rel_p := claw_hub.to_local(b.global_position)
		var xz_dist := Vector2(rel_p.x, rel_p.z).length()
		var vr2_slip_active := vr2_switched and grip_mult <= 1.1
		var max_xz := 0.21 + minf(float(grip_lv), 2.0) * 0.008
		if xz_dist > max_xz or rel_p.y > -0.13 or rel_p.y < -0.60:
			continue
		var contacts := 0
		for pr in prongs:
			if is_instance_valid(pr) and pr.get_colliding_bodies().has(b):
				contacts += 1
		if hub_cols.has(b):
			contacts += 1
		var pkey := String(entry.get("phys_key", "capsule_standard"))
		var min_contacts := 1 if (hook_lv >= 1 and pkey == "capsule_ring") else 2
		if contacts < min_contacts:
			continue
		if not lifting_or_chute and not entry.has("_lift_ecc"):
			entry["_lift_ecc"] = Vector2(b.position.x - _trolley_pos.x, b.position.z - _trolley_pos.z).length()
		any_carried = true
		var rel_v := b.linear_velocity - claw_hub.linear_velocity
		var to_p := pocket_center - b.global_position
		b.sleeping = false

		# v5.5: Continuous slip attenuation across power_grip Lv0..Lv3 (removes Lv1 cliff jump!)
		if vr2_slip_active:
			var act_prof_s: Dictionary = GameCatalog.get_act_claw_profile(RunState.current_act)
			var act_slip_mult := float(act_prof_s.get("slip_mult", 1.0))
			var slip_scale := (1.00 if grip_lv == 0 else (0.68 if grip_lv == 1 else (0.44 if grip_lv == 2 else 0.28))) * act_slip_mult
			var t_grade := String(_stage.call("get_clamp_timing_grade")) if _stage.has_method("get_clamp_timing_grade") else ""
			if t_grade == "perfect":
				slip_scale *= 0.45
			elif t_grade == "good":
				slip_scale *= 0.78
			if hook_lv >= 1 and pkey == "capsule_ring":
				slip_scale *= (0.55 if hook_lv == 1 else 0.22)
			elif hook_lv >= 1 and pkey == "capsule_metal_hex":
				slip_scale *= (0.88 if hook_lv == 1 else 0.78)
			var laser_lv_s := RunState.get_mod_level("precision_laser")
			if laser_lv_s >= 1:
				slip_scale *= maxf(0.84, 1.0 - float(laser_lv_s) * 0.05)
			var mag_lv_s := RunState.get_mod_level("magnet_coil")
			var is_mag_cap := bool(entry.get("magnetic", false))
			if mag_lv_s >= 1 and is_mag_cap:
				slip_scale *= maxf(0.46, 1.0 - float(mag_lv_s) * 0.18)
			var is_hard_cap := pkey in ["capsule_metal_hex", "capsule_tumbler"]
			var metal_floor := 0.50 if (mag_lv_s >= 1 and prongs.size() <= 3) else 0.68
			var min_slip_floor := (metal_floor if pkey == "capsule_metal_hex" else (0.54 if pkey == "capsule_tumbler" else 0.42)) * act_slip_mult
			slip_scale = maxf(min_slip_floor, slip_scale)
			var is_low_v := _stage.has_method("is_voltage_low") and bool(_stage.call("is_voltage_low"))
			var ecc := maxf(xz_dist, float(entry.get("_lift_ecc", xz_dist)))
			var is_tumbler := pkey == "capsule_tumbler"
			var full_contacts := maxi(3, prongs.size())
			if ecc <= 0.045 and contacts >= full_contacts and not is_low_v:
				var perf_pull := 7.5 if t_grade == "perfect" else 0.0
				var grip_pull := float(grip_lv) * 2.0
				var center_pull := maxf(perf_pull, grip_pull)
				if center_pull > 0.0:
					b.apply_central_force(to_p * (b.mass * center_pull))
			var base_vr2_slip := 5.45 if t_grade == "" else (3.55 if t_grade == "good" else 2.05)
			if base_vr2_slip > 0.0 or b.mass >= 0.84 or ecc >= 0.060 or contacts < full_contacts or is_low_v or is_tumbler:
				var center_damp := 0.68 if ecc <= 0.045 else 1.0
				var raw_slip := base_vr2_slip + (maxf(0.0, b.mass - 0.80) * 12.5 + maxf(0.0, ecc - 0.052) * 32.0 + (2.1 if is_low_v else 0.0) + (5.40 if is_tumbler else 0.0) + (1.6 if contacts < full_contacts else 0.0)) * center_damp
				var slip_pull := raw_slip * slip_scale
				var out_xz := Vector3(rel_p.x, 0.0, rel_p.z)
				var slip_dir := out_xz.normalized() if out_xz.length_squared() > 0.0001 else Vector3.ZERO
				b.apply_central_force(Vector3(slip_dir.x * slip_pull * 0.42, -slip_pull, slip_dir.z * slip_pull * 0.42))
				if prongs.size() >= 4 and lifting_or_chute:
					# 4-prong outward pry-load scales with capsule type and aim eccentricity so 4-prong still requires aim/timing
					var pry := 0.0
					if pkey == "capsule_metal_hex":
						pry = ((0.68 if t_grade == "perfect" else 0.66) + ecc * (34.0 if t_grade == "perfect" else 33.0)) * act_slip_mult
					elif pkey == "capsule_tumbler":
						pry = ((0.40 if t_grade == "perfect" else 0.44) + ecc * 26.0) * act_slip_mult
					else:
						pry = ((0.22 if t_grade == "perfect" else 0.28) + ecc * 22.0) * act_slip_mult
					for pr_i in prongs:
						if is_instance_valid(pr_i):
							var rad_v := Vector3(pr_i.global_position.x - claw_hub.global_position.x, 0.0, pr_i.global_position.z - claw_hub.global_position.z)
							if rad_v.length_squared() > 0.0001:
								pr_i.apply_central_force(rad_v.normalized() * pry)

		var stock_damp := 0.12 if vr2_switched else 1.12
		var grip_vr2_bonus := float(grip_lv) * (0.28 if vr2_switched else 0.18)
		var hook_bonus := float(hook_lv) * (0.55 if pkey == "capsule_ring" else (0.15 if pkey == "capsule_metal_hex" else 0.0))
		var raw_damp := stock_damp + grip_vr2_bonus + hook_bonus
		if vr2_switched and grip_mult <= 1.1:
			raw_damp = minf(raw_damp, 0.78)
		var base_damp := raw_damp * grip_mult
		# Cap mass factor at 0.85 so heavy metal_hex truly resists lifting without upgrades
		var damp_f := -rel_v * (base_damp * clampf(b.mass, 0.65, 0.85))
		if lifting_or_chute and (not vr2_slip_active or grip_lv >= 1):
			var center_k := (0.25 + float(grip_lv) * 0.20) if contacts >= 3 else 0.12
			damp_f += Vector3(to_p.x, 0.0, to_p.z) * center_k
		b.apply_central_force(damp_f)
		var cap_ang_k := (2.4 + float(grip_lv) * 1.1) if contacts >= 3 else 1.8
		b.angular_velocity *= exp(-cap_ang_k * delta)
	return any_carried


func apply_magnet_pull(_delta: float, capsules: Array[Dictionary]) -> void:
	var mag_lv := RunState.get_mod_level("magnet_coil")
	if mag_lv <= 0 or claw_hub == null:
		return
	var pocket := claw_hub.global_position + Vector3(0.0, -0.34, 0.0)
	var radius := 0.40 + float(mag_lv) * 0.05
	var force_mag := 1.85 + float(mag_lv) * 0.85
	for entry in capsules:
		var is_mag := bool(entry["magnetic"])
		if not is_mag and mag_lv < 3:
			continue
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			continue
		var d := pocket - rb.global_position
		var dist := d.length()
		if dist > 0.03 and dist < radius:
			rb.sleeping = false
			var non_mag_scale := 1.0 if is_mag else 0.24
			var taper := clampf((dist - 0.04) / maxf(radius - 0.04, 0.1), 0.30, 1.0)
			var pull := d.normalized() * (force_mag * taper * non_mag_scale)
			if dist < 0.26:
				# Calibrated electromagnetic assist stabilizes magnetic/tumbler capsules without anti-gravity vacuuming
				pull.y += (0.55 + float(mag_lv) * 0.35) * clampf(rb.mass, 0.8, 1.25) * non_mag_scale
				pull -= (rb.linear_velocity - claw_hub.linear_velocity) * (1.05 + float(mag_lv) * 0.35) * non_mag_scale
			rb.apply_central_force(pull)


func apply_chaos_shockwave(capsules: Array[Dictionary]) -> void:
	var chaos_lv := RunState.get_mod_level("chaos_shockwave")
	if chaos_lv <= 0 or claw_hub == null:
		return
	var origin := claw_hub.global_position + Vector3(0.0, -0.42, 0.0)
	var hub_xz := Vector2(claw_hub.global_position.x, claw_hub.global_position.z)
	var chute_dir := _stage.to_global(Vector3(-0.84, 0.45, 0.72)) - origin
	for entry in capsules:
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			continue
		# Never blast the target capsule directly inside the claw pocket (XZ < 0.28m)
		var xz_d := Vector2(rb.global_position.x - hub_xz.x, rb.global_position.z - hub_xz.y).length()
		if xz_d < 0.28:
			continue
		if rb.global_position.distance_to(origin) < 0.88:
			rb.sleeping = false
			rb.apply_central_impulse(chute_dir.normalized() * (0.75 + float(chaos_lv) * 0.35))
	EventBus.camera_shake_requested.emit(0.28)


func _make_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _make_emissive_mat(albedo: Color, emit: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emit
	m.emission_energy_multiplier = energy
	m.roughness = 0.2
	return m


func _build_tubular_prong_mesh() -> ArrayMesh:
	# Smooth 3D swept stainless-steel tubular arcade claw arm (1 draw call, round cross-section + elbow bulge)
	var pts: Array[Vector3] = [
		Vector3(0.000,  0.000, 0.0),
		Vector3(0.052, -0.042, 0.0),
		Vector3(0.106, -0.105, 0.0),
		Vector3(0.142, -0.185, 0.0),
		Vector3(0.146, -0.255, 0.0),
		Vector3(0.126, -0.330, 0.0),
		Vector3(0.095, -0.395, 0.0),
		Vector3(0.062, -0.440, 0.0),
	]
	var radii: Array[float] = [0.018, 0.016, 0.014, 0.016, 0.019, 0.014, 0.012, 0.010]
	var segs := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in range(pts.size()):
		var p0 := pts[i]
		var tang: Vector3
		if i == 0:
			tang = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			tang = (pts[i] - pts[i - 1]).normalized()
		else:
			tang = (pts[i + 1] - pts[i - 1]).normalized()
		var binorm := Vector3(0.0, 0.0, 1.0)
		var norm := binorm.cross(tang).normalized()
		var ring: Array[Vector3] = []
		var r := radii[i]
		for j in range(segs):
			var a := (float(j) / float(segs)) * TAU
			ring.append(p0 + (norm * cos(a) + binorm * sin(a)) * r)
		rings.append(ring)
	for i in range(rings.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for j in range(segs):
			var jn := (j + 1) % segs
			var v00: Vector3 = r0[j]
			var v01: Vector3 = r0[jn]
			var v10: Vector3 = r1[j]
			var v11: Vector3 = r1[jn]
			st.add_vertex(v00); st.add_vertex(v10); st.add_vertex(v11)
			st.add_vertex(v00); st.add_vertex(v11); st.add_vertex(v01)
	st.generate_normals()
	return st.commit()


func _build_claw_head_assembly_mesh(prong_count: int) -> ArrayMesh:
	# Unified single-draw-call mechanical claw head: stepped brass housing + upper shaft + lower solenoid plunger + 3 linkage struts
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add_cyl := func(y0: float, y1: float, r0: float, r1: float, segs: int):
		for i in range(segs):
			var a0 := (float(i) / float(segs)) * TAU
			var a1 := (float(i + 1) / float(segs)) * TAU
			var c0 := cos(a0); var s0 := sin(a0)
			var c1 := cos(a1); var s1 := sin(a1)
			var b0 := Vector3(c0 * r0, y0, s0 * r0); var b1 := Vector3(c1 * r0, y0, s1 * r0)
			var t0 := Vector3(c0 * r1, y1, s0 * r1); var t1 := Vector3(c1 * r1, y1, s1 * r1)
			st.add_vertex(b0); st.add_vertex(t0); st.add_vertex(t1)
			st.add_vertex(b0); st.add_vertex(t1); st.add_vertex(b1)
			st.add_vertex(Vector3(0.0, y1, 0.0)); st.add_vertex(t1); st.add_vertex(t0)
			st.add_vertex(Vector3(0.0, y0, 0.0)); st.add_vertex(b0); st.add_vertex(b1)
	# Upper cable collar & stepped brass solenoid housing
	add_cyl.call(0.14, 0.34, 0.042, 0.042, 8)
	add_cyl.call(0.06, 0.15, 0.105, 0.088, 10)
	add_cyl.call(-0.07, 0.06, 0.138, 0.118, 10)
	# Central lower solenoid plunger + compact actuator collar (clears tightly-clamped capsule top)
	add_cyl.call(-0.15, -0.07, 0.042, 0.042, 8)
	add_cyl.call(-0.18, -0.14, 0.064, 0.064, 8)
	# 3 angled mechanical linkage struts connecting plunger collar to prong shoulders
	for k in range(prong_count):
		var yaw := (float(k) / float(prong_count)) * TAU + 0.3
		var dir := Vector3(cos(yaw), 0.0, sin(yaw))
		var p_in := Vector3(0.0, -0.16, 0.0) + dir * 0.050
		var p_out := Vector3(0.0, -0.08, 0.0) + dir * 0.150
		var side := Vector3(-dir.z, 0.0, dir.x) * 0.014
		var up := Vector3(0.0, 0.014, 0.0)
		var v0 := p_in - side - up; var v1 := p_in + side - up; var v2 := p_in + side + up; var v3 := p_in - side + up
		var u0 := p_out - side - up; var u1 := p_out + side - up; var u2 := p_out + side + up; var u3 := p_out - side + up
		st.add_vertex(v0); st.add_vertex(u0); st.add_vertex(u1); st.add_vertex(v0); st.add_vertex(u1); st.add_vertex(v1)
		st.add_vertex(v3); st.add_vertex(v2); st.add_vertex(u2); st.add_vertex(v3); st.add_vertex(u2); st.add_vertex(u3)
		st.add_vertex(v0); st.add_vertex(v3); st.add_vertex(u3); st.add_vertex(v0); st.add_vertex(u3); st.add_vertex(u0)
		st.add_vertex(v1); st.add_vertex(u1); st.add_vertex(u2); st.add_vertex(v1); st.add_vertex(u2); st.add_vertex(v2)
	st.generate_normals()
	return st.commit()
