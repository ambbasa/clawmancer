extends SceneTree

const OUT_DIR := "res://../docs/shots-pusher-items/"
const MAX_W := 1280


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await process_frame
	await _shot_board_labeled()
	await _shot_hud_before_after()
	quit(0)


func _spawn_main() -> Node:
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	for _i in 40:
		if main.get("pusher_stage") != null and main.get("battle_stage") != null and main.hud != null:
			break
		await process_frame
	return main


func _shot_board_labeled() -> void:
	var main := await _spawn_main()
	var rs := root.get_node("/root/RunState")
	var eb := root.get_node("/root/EventBus")
	rs.start_new_run(991122)
	main.set_phase("PUSHER")
	await process_frame
	var ps = main.pusher_stage
	_clear_pusher_bed(ps)
	eb.pusher_drop_requested.emit({
		"coins": 0,
		"gems": ["fire"],
		"fragments": 1,
		"claw_parts": 1,
		"mini_figures": 1,
	})
	await process_frame
	if ps._orbs.size() > 0:
		var orb_rb: RigidBody3D = ps._orbs[0]["rb"]
		orb_rb.position = Vector3(-0.55, 0.14, 0.38)
		orb_rb.linear_velocity = Vector3.ZERO
		orb_rb.angular_velocity = Vector3.ZERO
	if ps._misc_items.size() > 0:
		var kinds := {"fragment": Vector3(-0.08, 0.14, 0.42), "claw_part": Vector3(0.42, 0.14, 0.36), "mini_figure": Vector3(0.58, 0.14, 0.50)}
		for entry in ps._misc_items:
			var k: String = entry["kind"]
			if kinds.has(k):
				var mrb: RigidBody3D = entry["rb"]
				mrb.position = kinds[k]
				mrb.linear_velocity = Vector3.ZERO
				mrb.angular_velocity = Vector3.ZERO
	for _i in 10:
		ps._physics_process(0.04)
		await process_frame
	_save_img(await _capture_root(main), "pusher_board_items.png")
	main.queue_free()
	await process_frame


func _shot_hud_before_after() -> void:
	var main := await _spawn_main()
	var rs := root.get_node("/root/RunState")
	var eb := root.get_node("/root/EventBus")
	rs.start_new_run(991223)
	rs.gold = 30
	main.set_phase("PUSHER")
	await process_frame
	main.hud._refresh_labels()
	await process_frame

	eb.pusher_drop_requested.emit({
		"coins": 2,
		"gems": ["volt", "heal", "frost"],
		"fragments": 2,
		"claw_parts": 0,
		"mini_figures": 0,
	})
	await process_frame
	var ps = main.pusher_stage
	await _stage_items_for_hud_before(ps)

	var hud_before := await _capture_root(main)
	var crop_before := _crop_side_panel(main, hud_before)
	_save_img(hud_before, "hud_before_collection.png")

	await _push_collectibles_through_tray(ps)
	main.hud._refresh_labels()
	await process_frame

	var hud_after := await _capture_root(main)
	var crop_after := _crop_side_panel(main, hud_after)
	_save_img(hud_after, "hud_after_collection.png")
	_save_img(_hud_side_by_side(crop_before, crop_after), "hud_counters_before_after.png")
	main.queue_free()


func _clear_pusher_bed(ps) -> void:
	for i in range(ps._coins.size() - 1, -1, -1):
		var crb: RigidBody3D = ps._coins[i]
		if is_instance_valid(crb):
			ps.unregister_body(crb)
			crb.queue_free()
		ps._coins.remove_at(i)
	for i in range(ps._orbs.size() - 1, -1, -1):
		var orb: RigidBody3D = ps._orbs[i]["rb"]
		if is_instance_valid(orb):
			ps.unregister_body(orb)
			orb.queue_free()
		ps._orbs.remove_at(i)
	for i in range(ps._misc_items.size() - 1, -1, -1):
		var mrb: RigidBody3D = ps._misc_items[i]["rb"]
		if is_instance_valid(mrb):
			ps.unregister_body(mrb)
			mrb.queue_free()
		ps._misc_items.remove_at(i)


func _stage_items_for_hud_before(ps) -> void:
	var deck_z := 0.32
	for rb in ps._coins:
		if is_instance_valid(rb):
			rb.position = Vector3(-0.20, 0.12, deck_z)
			rb.linear_velocity = Vector3.ZERO
			rb.angular_velocity = Vector3.ZERO
	var offs := [-0.35, 0.0, 0.35]
	for i in range(ps._orbs.size()):
		var orb_rb: RigidBody3D = ps._orbs[i]["rb"]
		if is_instance_valid(orb_rb):
			orb_rb.position = Vector3(offs[i % offs.size()], 0.14, deck_z + 0.06)
			orb_rb.linear_velocity = Vector3.ZERO
			orb_rb.angular_velocity = Vector3.ZERO
	var misc_z := [0.28, 0.38]
	for i in range(ps._misc_items.size()):
		var mi_rb: RigidBody3D = ps._misc_items[i]["rb"]
		if is_instance_valid(mi_rb):
			mi_rb.position = Vector3(-0.55 + float(i) * 0.22, 0.14, misc_z[i % misc_z.size()])
			mi_rb.linear_velocity = Vector3.ZERO
			mi_rb.angular_velocity = Vector3.ZERO
	for _i in 8:
		ps._physics_process(0.04)
		await process_frame


func _push_collectibles_through_tray(ps) -> void:
	var lip := Vector3(0.05, 0.06, 0.95)
	for rb in ps._coins:
		if is_instance_valid(rb):
			rb.position = lip + Vector3(randf_range(-0.15, 0.15), 0.02, 0.0)
			rb.linear_velocity = Vector3(0.0, -0.4, 1.6)
	for entry in ps._orbs:
		var orb_rb: RigidBody3D = entry["rb"]
		if is_instance_valid(orb_rb):
			orb_rb.position = lip + Vector3(-0.12, 0.04, 0.0)
			orb_rb.linear_velocity = Vector3(0.0, -0.35, 1.5)
	for entry in ps._misc_items:
		var mrb: RigidBody3D = entry["rb"]
		if is_instance_valid(mrb):
			mrb.position = lip + Vector3(0.14, 0.04, 0.0)
			mrb.linear_velocity = Vector3(0.0, -0.35, 1.5)
	for _i in 90:
		ps._physics_process(1.0 / 60.0)
		await process_frame


func _sleep_board_settle(ps) -> void:
	for _i in 25:
		ps._physics_process(0.05)
		await process_frame


func _capture_root(main: Node) -> Image:
	await process_frame
	await process_frame
	await process_frame
	return main.get_viewport().get_texture().get_image()


func _crop_side_panel(main: Node, full: Image) -> Image:
	var panel: PanelContainer = main.hud._side_panel
	var r: Rect2 = panel.get_global_rect()
	var x := clampi(int(r.position.x), 0, full.get_width() - 1)
	var y := clampi(int(r.position.y), 0, full.get_height() - 1)
	var w := clampi(int(r.size.x), 1, full.get_width() - x)
	var h := clampi(int(r.size.y), 1, full.get_height() - y)
	return full.get_region(Rect2i(x, y, w, h))


func _hud_side_by_side(left: Image, right: Image) -> Image:
	var gap := 6
	var out_h := maxi(left.get_height(), right.get_height())
	var out_w := left.get_width() + gap + right.get_width()
	var out := Image.create(out_w, out_h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.12, 0.08, 0.06, 1.0))
	out.blit_rect(left, Rect2i(0, 0, left.get_width(), left.get_height()), Vector2i(0, 0))
	out.blit_rect(right, Rect2i(0, 0, right.get_width(), right.get_height()), Vector2i(left.get_width() + gap, 0))
	return out


func _save_img(img: Image, filename: String) -> void:
	var copy := img.duplicate()
	if copy.get_width() > MAX_W:
		var nh := int(round(float(copy.get_height()) * (float(MAX_W) / float(copy.get_width()))))
		copy.resize(MAX_W, nh, Image.INTERPOLATE_LANCZOS)
	var path := ProjectSettings.globalize_path(OUT_DIR + filename)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	copy.save_png(path)
	print("saved ", path, " ", copy.get_width(), "x", copy.get_height())