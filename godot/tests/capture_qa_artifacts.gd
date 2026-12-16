extends SceneTree

const OUT_DIR := "/opt/cursor/artifacts/"

var _main: Node
var _step := 0
var _wait := 0


func _initialize() -> void:
	_step = 0
	_wait = 0


func _process(_delta: float) -> bool:
	match _step:
		0:
			var packed := load("res://scenes/Main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			_step = 1
			_wait = 10
		1:
			_wait -= 1
			if _wait > 0:
				return false
			var rs := root.get_node("/root/RunState")
			rs.start_new_run(90909)
			rs.add_unit("hero_warrior")
			rs.move_unit_to_grid(int(rs.roster[0]["uid"]), Vector2i(0, 1))
			var bus := root.get_node("/root/EventBus")
			if bus.battle_finished.is_connected(_main._on_battle_finished):
				bus.battle_finished.disconnect(_main._on_battle_finished)
			_main.set_phase("BATTLE")
			_step = 2
			_wait = 8
		2:
			_wait -= 1
			if _wait > 0:
				return false
			var enemy: Dictionary = {}
			for a in _main.battle_stage._actors:
				if not a["ally"]:
					enemy = a
					break
			if not enemy.is_empty():
				_main.battle_stage._damage_actor(enemy, int(enemy["hp"]) + 50)
			_step = 3
			_wait = 2
		3:
			_wait -= 1
			if _wait > 0:
				return false
			if _main.battle_stage.get_field_drop_count() > 0:
				var ally: Dictionary = {}
				for a in _main.battle_stage._actors:
					if a["ally"] and a["alive"]:
						ally = a
						break
				if not ally.is_empty():
					var drop_node: Node3D = _main.battle_stage._field_drops[0]["node"]
					(ally["node"] as Node3D).position = drop_node.position + Vector3(0.08, 0.0, 0.0)
					_main.battle_stage._try_auto_pickup_field_drops()
			_main.set_phase("PUSHER")
			_main.camera_rig.snap_to_phase("PUSHER")
			_step = 4
			_wait = 12
		4:
			_wait -= 1
			if _wait > 0:
				return false
			_save_png(_main.sub_vp, OUT_DIR + "battle_drop_to_pusher.png")
			for phase_name in ["CLAW", "PUSHER", "PREP", "BATTLE"]:
				var b: Button = _main.hud._phase_btns[phase_name]
				b.visible = false
				b.disabled = true
			_main.set_phase("CLAW")
			_main.camera_rig.snap_to_phase("CLAW")
			_step = 5
			_wait = 10
		5:
			_wait -= 1
			if _wait > 0:
				return false
			_save_png(_main.sub_vp, OUT_DIR + "release_hud_no_stage_buttons.png")
			_main.queue_free()
			quit(0)
	return false


func _save_png(svp: SubViewport, path: String) -> void:
	var tex: Texture2D = svp.get_texture()
	if tex == null:
		push_error("capture failed: %s" % path)
		return
	var img: Image = tex.get_image()
	if img != null and not img.is_empty():
		img.save_png(path)
		print("CAPTURED ", path)