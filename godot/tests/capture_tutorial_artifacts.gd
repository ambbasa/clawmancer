extends SceneTree

const OUT_DIR := "/opt/cursor/artifacts/tutorial/"

var _main: Node
var _step_save := 0


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(OUT_DIR)


func _process(_delta: float) -> bool:
	if _main == null:
		var sm := root.get_node("/root/SaveManager")
		sm.meta["tutorial_done"] = false
		sm.meta["tutorial_skipped"] = false
		sm.meta["total_runs"] = 0
		var packed := load("res://scenes/Main.tscn") as PackedScene
		_main = packed.instantiate()
		root.add_child(_main)
		await process_frame
		await process_frame
		await process_frame
		return false
	var tm: Node = root.get_node("/root/TutorialManager")
	if _step_save >= tm.get("step"):
		_step_save = int(tm.get("step")) + 1
		var sid := String(tm.call("current_step_id"))
		if sid != "":
			_save_png(OUT_DIR + sid + ".png")
	if not bool(tm.get("run_active")) and _step_save > 3:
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