# Clawmancer Automated Headless Regression Suite (Godot 4.7.2 + Jolt Physics)
# Run: godot --headless --path godot --script res://tests/run_clawmancer_tests.gd
extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	await _run_all()
	print("=== CLAWMANCER HEADLESS SUITE: %d passed, %d failed ===" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		failed += 1
		push_error("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])

func _run_all() -> void:
	await process_frame
	_test_shaders()
	_test_rigged_assets()
	_test_atomic_save_roundtrip()
	await _test_jolt_3d_ccd_tunnel()
	await _test_claw_geometry_and_boot()

func _test_shaders() -> void:
	var shaders: Array[String] = [
		"res://scripts/capsule_dome.gdshader",
		"res://scripts/glass_fresnel.gdshader",
		"res://scripts/paper_card.gdshader",
		"res://scripts/paper_ground.gdshader",
		"res://scripts/tilt_shift.gdshader",
		"res://scripts/toy_vinyl.gdshader",
	]
	for p: String in shaders:
		var sh := load(p) as Shader
		_check(sh != null and sh.get_code().length() > 20, "shader_load:" + p.get_file())

func _test_rigged_assets() -> void:
	var chars: Array[String] = [
		"hero_warrior", "hero_archer", "hero_spearman", "hero_mage", "hero_cavalry", "hero_duelist",
		"enemy_screw", "enemy_vac", "enemy_collector", "boss_red_stamp", "boss_shred_roller",
	]
	var missing := 0
	for nm: String in chars:
		var path := AssetPaths.resolve_character(nm)
		if not ResourceLoader.exists(path):
			missing += 1
	_check(missing == 0, "rigged_characters_resolve", "%d/%d found" % [chars.size() - missing, chars.size()])

func _test_atomic_save_roundtrip() -> void:
	var meta := MetaState.new()
	var test_path := "user://clawmancer_test_save.json"
	var first := {"version": MetaState.SAVE_VERSION, "player_lv": 7, "paper_dust": 120}
	var second := {"version": MetaState.SAVE_VERSION, "player_lv": 9, "paper_dust": 250}
	var e1: Error = meta._save_atomic(test_path, first)
	var e2: Error = meta._save_atomic(test_path, second)
	var loaded: Dictionary = meta._load_verified_dict(test_path)
	_check(e1 == OK and e2 == OK and int(loaded.get("player_lv", 0)) == 9 and int(loaded.get("version", 0)) == MetaState.SAVE_VERSION,
		"save_atomic_roundtrip")
	# Simulate crash-truncated primary file -> must recover from .bak!
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	if f != null:
		f.store_string("{\"version\": 1, \"player_lv\": ")
		f.close()
	var recovered: Dictionary = meta._load_verified_dict(test_path)
	_check(int(recovered.get("player_lv", 0)) == 7 and int(recovered.get("paper_dust", 0)) == 120,
		"save_corruption_bak_recovery")
	# Refuse save from future schema version
	var future := {"version": MetaState.SAVE_VERSION + 99, "player_lv": 999}
	meta._save_atomic(test_path, future)
	var future_loaded: Dictionary = meta._load_verified_dict(test_path)
	_check(int(future_loaded.get("player_lv", 0)) != 999, "save_refuse_future_version")
	for suffix: String in ["", ".bak", ".tmp"]:
		var abs_p := ProjectSettings.globalize_path(test_path + suffix)
		if FileAccess.file_exists(test_path + suffix):
			DirAccess.remove_absolute(abs_p)

func _test_jolt_3d_ccd_tunnel() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var wall := StaticBody3D.new()
	var wcol := CollisionShape3D.new()
	var wsh := BoxShape3D.new()
	wsh.size = Vector3(0.06, 2.0, 2.0)
	wcol.shape = wsh
	wall.add_child(wcol)
	wall.position = Vector3(2.0, 0.0, 0.0)
	holder.add_child(wall)

	var ball := RigidBody3D.new()
	var bcol := CollisionShape3D.new()
	var bsh := SphereShape3D.new()
	bsh.radius = 0.185
	bcol.shape = bsh
	ball.add_child(bcol)
	ball.gravity_scale = 0.0
	ball.continuous_cd = true
	ball.position = Vector3(0.0, 0.0, 0.0)
	ball.linear_velocity = Vector3(12.0, 0.0, 0.0)
	holder.add_child(ball)

	for _i in range(40):
		await physics_frame
	var crossed := ball.position.x > wall.position.x
	_check(not crossed, "jolt_3d_ccd_no_tunnel", "ball_x=%.3f wall_x=%.3f" % [ball.position.x, wall.position.x])
	holder.queue_free()
	await process_frame

func _test_claw_geometry_and_boot() -> void:
	var packed := load("res://scenes/Main.tscn") as PackedScene
	_check(packed != null, "main_scene_load")
	if packed == null:
		return
	var main := packed.instantiate()
	root.add_child(main)
	for _i in range(30):
		await physics_frame
	var rig: Node3D = main.get("claw_rig")
	_check(rig != null, "claw_rig_ready")
	if rig != null:
		var hub: RigidBody3D = rig.get("claw_hub")
		var prongs: Array = rig.get("prongs")
		var pr0: RigidBody3D = prongs[0]
		var tip_w := pr0.to_global(Vector3(0.10, -0.56, 0.0))
		var tip_in_diam := (Vector2(tip_w.x - hub.global_position.x, tip_w.z - hub.global_position.z).length() - 0.042) * 2.0
		_check(tip_in_diam >= 0.58 and tip_in_diam <= 0.80, "claw_open_inner_diameter", "%.3fm" % tip_in_diam)
		var sphere_caps := 0
		for b: RigidBody3D in rig.get("prize_boxes"):
			if not is_instance_valid(b): continue
			for c in b.get_children():
				if c is CollisionShape3D and (c as CollisionShape3D).shape is SphereShape3D:
					sphere_caps += 1
		_check(sphere_caps >= 15, "gacha_capsules_1to1_sphere_colliders", "%d spheres" % sphere_caps)
	_check(root.gui_get_focus_owner() != null, "ui_modal_initial_focus", str(root.gui_get_focus_owner()))
	# Pass-2 Gardening Regression Gates: active AnimationPlayers & shadow caster budget
	var active_aps := 0
	var shadow_casters := 0
	var zero_energy_lights := 0
	var unique_meshes := {}
	var skel_count := 0
	var total_tris := 0
	var q: Array[Node] = [main]
	while not q.is_empty():
		var nd: Node = q.pop_back()
		if nd is AnimationPlayer:
			var ap := nd as AnimationPlayer
			if ap.active and ap.process_mode != Node.PROCESS_MODE_DISABLED:
				active_aps += 1
		elif nd is MeshInstance3D:
			var mi := nd as MeshInstance3D
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				shadow_casters += 1
			if mi.mesh != null:
				unique_meshes[mi.mesh.get_instance_id()] = true
				for si in range(mi.mesh.get_surface_count()):
					var arrs: Array = mi.mesh.surface_get_arrays(si)
					if arrs.size() > Mesh.ARRAY_INDEX and arrs[Mesh.ARRAY_INDEX] != null and (arrs[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
						total_tris += (arrs[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
					elif arrs.size() > Mesh.ARRAY_VERTEX and arrs[Mesh.ARRAY_VERTEX] != null:
						total_tris += (arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		elif nd is Skeleton3D:
			skel_count += 1
		elif nd is Light3D:
			var lt := nd as Light3D
			if lt.visible and lt.light_energy <= 0.001:
				zero_energy_lights += 1
		q.append_array(nd.get_children())
	_check(active_aps <= 2, "frozen_anim_players_disabled", "%d active" % active_aps)
	_check(shadow_casters <= 130, "shadow_caster_budget", "%d shadow casters" % shadow_casters)
	_check(zero_energy_lights == 0, "zero_energy_lights_hidden", "%d wasted lights" % zero_energy_lights)
	_check(unique_meshes.size() <= 165, "unique_mesh_budget", "%d unique meshes" % unique_meshes.size())
	_check(skel_count <= 4, "active_skeleton_budget", "%d skeletons" % skel_count)
	_check(total_tris <= 265000, "scene_triangle_budget", "%d tris" % total_tris)
	# Web Performance Guard: ensure single-threaded WASM physics & WebGL2 overrides stay intact
	var cfg := ConfigFile.new()
	var cfg_ok := (cfg.load("res://project.godot") == OK)
	var web_tps := int(cfg.get_value("physics", "common/physics_ticks_per_second.web", 120))
	var web_max_steps := int(cfg.get_value("physics", "common/max_physics_steps_per_frame.web", 8))
	var web_msaa := int(cfg.get_value("rendering", "anti_aliasing/quality/msaa_3d.web", 2))
	var web_shadow_q := int(cfg.get_value("rendering", "lights_and_shadows/directional_shadow/soft_shadow_filter_quality.web", 2))
	var web_shadow_sz := int(cfg.get_value("rendering", "lights_and_shadows/directional_shadow/size.web", 4096))
	_check(cfg_ok and web_tps <= 60 and web_max_steps <= 2 and web_msaa == 0 and web_shadow_q == 0 and web_shadow_sz <= 1024, "web_perf_overrides", "tps=%d max=%d msaa=%d sq=%d ssz=%d" % [web_tps, web_max_steps, web_msaa, web_shadow_q, web_shadow_sz])
	main.queue_free()
	await process_frame
