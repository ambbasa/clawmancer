extends SceneTree

const OUT_DIR := "res://../docs/shots-pusher-items/"

func _initialize() -> void:
	await process_frame
	await process_frame
	var packed := load("res://scenes/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var rs := root.get_node("/root/RunState")
	rs.start_new_run(991122)
	main.set_phase("PUSHER")
	await process_frame
	await process_frame
	main.pusher_stage._on_drop_requested({
		"coins": 4,
		"gems": ["fire", "frost", "volt"],
		"fragments": 2,
		"claw_parts": 1,
		"mini_figures": 1,
	})
	await process_frame
	for _i in 8:
		main.pusher_stage._physics_process(0.05)
		await process_frame
	await _save_viewport(main, "pusher_board_items.png")
	var eb := root.get_node("/root/EventBus")
	for ot in ["fire", "frost"]:
		rs.add_orb_buff(ot)
		eb.pusher_orb_scored.emit(ot)
	rs.add_summon_fragment()
	eb.pusher_fragment_scored.emit()
	main.hud._refresh_labels()
	await process_frame
	await _save_viewport(main, "hud_counts_after_collection.png")
	main.queue_free()
	quit(0)


func _save_viewport(main: Node, filename: String) -> void:
	var vp: SubViewport = main.sub_vp
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await process_frame
	await process_frame
	await process_frame
	var img: Image = vp.get_texture().get_image()
	var path := ProjectSettings.globalize_path(OUT_DIR + filename)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)
	print("saved ", path)