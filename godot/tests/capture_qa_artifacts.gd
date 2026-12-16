extends SceneTree

const OUT_DIR := "/opt/cursor/artifacts/"

var _main: Node
var _step := 0
var _wait := 0


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_step = 0
	_wait = 0


func _process(_delta: float) -> bool:
	match _step:
		0:
			var pm := root.get_node("/root/ProfileManager")
			pm.set_dev_phase_shortcuts_override(-1)
			var packed := load("res://scenes/Main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			_step = 1
			_wait = 12
		1:
			_wait -= 1
			if _wait > 0:
				return false
			_main.hud._apply_dev_phase_shortcuts()
			var rs := root.get_node("/root/RunState")
			rs.start_new_run(90909)
			rs.add_unit("hero_warrior")
			rs.move_unit_to_grid(int(rs.roster[0]["uid"]), Vector2i(0, 1))
			_main.set_phase("BATTLE")
			_step = 2
			_wait = 6
		2:
			_wait -= 1
			if _wait > 0:
				return false
			for a in _main.battle_stage._actors:
				if not a["ally"] and bool(a["alive"]):
					_main.battle_stage._damage_actor(a, 9999)
			_step = 3
			_wait = 24
		3:
			_wait -= 1
			if _main.battle_stage._in_battle:
				_main.battle_stage._process(0.05)
			if _wait > 0 and _main.current_phase != "PUSHER":
				return false
			if _main.current_phase != "PUSHER":
				push_error("capture expected PUSHER phase, got %s" % _main.current_phase)
				quit(1)
				return true
			_main.camera_rig.snap_to_phase("PUSHER")
			_step = 4
			_wait = 14
		4:
			_wait -= 1
			if _wait > 0:
				return false
			_save_png(OUT_DIR + "release_pusher_next_wave.png")
			root.get_node("/root/ProfileManager").set_dev_phase_shortcuts_override(0)
			_main.queue_free()
			quit(0)
	return false


func _save_png(path: String) -> void:
	var img: Image = DisplayServer.screen_get_image(DisplayServer.window_get_current_screen())
	if img == null or img.is_empty():
		var tex: Texture2D = _main.sub_vp.get_texture()
		if tex != null:
			img = tex.get_image()
	if img != null and not img.is_empty():
		img.save_png(path)
		print("CAPTURED ", path)
	else:
		push_error("capture failed: %s" % path)