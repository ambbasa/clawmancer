extends SceneTree

const OUT_DIR := "/opt/cursor/artifacts/tutorial/"

const STEP_IDS := [
	"opening", "claw1_intro", "claw1_drop", "claw1_done", "claw2_intro", "claw3_intro",
	"place_front", "place_back", "bench_note", "battle", "battle_loot",
	"pusher_intro", "pusher_next", "wrap",
]

var _main: Node
var _shot_i := 0
var _wait := 0
var _pending_path := ""


func _initialize() -> void:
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
		_wait = 16
		return false
	if _pending_path != "":
		if _wait > 0:
			_wait -= 1
			return false
		_save_png(_pending_path)
		_pending_path = ""
		_shot_i += 1
		if _shot_i >= STEP_IDS.size():
			quit(0)
		return false
	if _shot_i >= STEP_IDS.size():
		quit(0)
		return true
	var sid: String = STEP_IDS[_shot_i]
	var tm: Node = root.get_node("/root/TutorialManager")
	tm.set("run_active", true)
	tm.call("_advance_to_step_id", sid)
	if sid.begins_with("place") or sid == "battle":
		_main.set_phase("PREP")
	elif sid.begins_with("pusher") or sid == "battle_loot":
		_main.set_phase("PUSHER")
	else:
		_main.set_phase("CLAW")
	_pending_path = OUT_DIR + sid + ".png"
	_wait = 10
	return false


func _save_png(path: String) -> void:
	var vp: Viewport = get_root().get_viewport()
	var tex: ViewportTexture = vp.get_texture() if vp != null else null
	var img: Image = tex.get_image() if tex != null else null
	if img != null and not img.is_empty():
		img.save_png(path)
		print("CAPTURED ", path)
	else:
		push_error("capture failed: %s" % path)