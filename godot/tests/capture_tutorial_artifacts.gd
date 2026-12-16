extends SceneTree

const OUT_DIR := "/opt/cursor/artifacts/tutorial/"

const STEP_IDS := [
	"opening", "claw1_intro", "claw1_drop", "claw1_done", "claw2_intro", "claw3_intro",
	"place_front", "place_back", "bench_note", "battle", "battle_loot",
	"pusher_intro", "pusher_next", "wrap",
]

var _shot_i := 0
var _warmup := 0
var _pending_save := false


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_boot")


func _boot() -> void:
	var sm := root.get_node("/root/SaveManager")
	sm.meta["tutorial_done"] = false
	sm.meta["tutorial_skipped"] = false
	sm.meta["total_runs"] = 0
	change_scene_to_packed(load("res://scenes/Main.tscn") as PackedScene)
	_warmup = 20
	_pending_save = false


func _process(_delta: float) -> bool:
	if _warmup > 0:
		_warmup -= 1
		if _warmup == 0 and current_scene == null:
			push_error("capture failed: main scene did not load")
			quit(1)
		return false
	if _pending_save:
		if _warmup > 0:
			_warmup -= 1
			return false
		var captured: String = STEP_IDS[_shot_i]
		_save_png(OUT_DIR + captured + ".png")
		_shot_i += 1
		_pending_save = false
		if _shot_i >= STEP_IDS.size():
			quit(0)
			return true
		call_deferred("_advance_after_capture", captured)
		return false
	if _shot_i >= STEP_IDS.size():
		quit(0)
		return true
	var want: String = STEP_IDS[_shot_i]
	if not _step_ready(want):
		_nudge_tutorial_progress(want)
		return false
	_warmup = 12
	_pending_save = true
	return false


func _step_ready(step_id: String) -> bool:
	var main: Node = current_scene
	var tm: Node = root.get_node("/root/TutorialManager")
	if main == null or not bool(tm.call("is_run_active")):
		return false
	if tm.call("current_step_id") != step_id:
		return false
	var ov: Node = main.get_node_or_null("UILayer/TutorialOverlay")
	if ov == null or not ov.visible:
		return false
	return _line_for_step(step_id) != ""


func _nudge_tutorial_progress(want: String) -> void:
	var main: Node = current_scene
	if main == null:
		return
	var tm: Node = root.get_node("/root/TutorialManager")
	var cur: String = String(tm.call("current_step_id"))
	var rs: Node = root.get_node("/root/RunState")
	var claw: Node = main.claw_stage
	if want == "claw3_intro" and cur == "claw2_intro" and claw.state == claw.ClawState.IDLE and int(rs.grabs_left) > 0:
		claw.trigger_drop()


func _line_for_step(step_id: String) -> String:
	var tm: Node = root.get_node("/root/TutorialManager")
	for st in tm.STEPS:
		if String(st.get("id", "")) == step_id:
			return String(st.get("line", ""))
	return ""


func _advance_after_capture(sid: String) -> void:
	var main: Node = current_scene
	match sid:
		"opening", "claw1_intro", "claw1_done", "bench_note", "battle_loot", "wrap":
			root.get_node("/root/TutorialManager").call("on_tap_advance")
		"claw1_drop":
			await _run_claw_drop(main, true)
		"claw2_intro", "claw3_intro":
			await _run_claw_drop(main, false)
		"place_front":
			await _prep_place_tutorial_unit(main, "hero_warrior", Vector2i(1, 1))
		"place_back":
			await _prep_place_tutorial_unit(main, "hero_archer", Vector2i(0, 1))
		"battle":
			main.hud._on_action_pressed()
			await _run_battle_to_victory(main)
		"pusher_intro":
			main.hud._on_action_pressed()
		"pusher_next":
			main.hud._btn_next_wave.emit_signal("pressed")


func _run_claw_drop(main: Node, use_hud_action: bool) -> void:
	var rs: Node = root.get_node("/root/RunState")
	if int(rs.get("grabs_left")) <= 0:
		return
	if use_hud_action:
		main.hud._on_action_pressed()
	else:
		main.claw_stage.trigger_drop()
	var done := false
	var hook := func(_c: bool): done = true
	root.get_node("/root/EventBus").claw_turn_finished.connect(hook, CONNECT_ONE_SHOT)
	var frames := 0
	while not done and frames < 2400:
		main.claw_stage._physics_process(1.0 / 120.0)
		await process_frame
		frames += 1


func _prep_place_tutorial_unit(main: Node, unit_id: String, grid: Vector2i) -> void:
	if main.current_phase != "PREP":
		await _wait_phase(main, "PREP")
	var rs: Node = root.get_node("/root/RunState")
	var uid := -1
	for u in rs.roster:
		if String(u["unit_id"]) == unit_id:
			uid = int(u["uid"])
			break
	if uid >= 0:
		main.battle_stage.prep_place_unit(uid, grid)
	await process_frame


func _wait_phase(main: Node, phase: String) -> void:
	var frames := 0
	while main.current_phase != phase and frames < 400:
		await process_frame
		frames += 1


func _run_battle_to_victory(main: Node) -> void:
	await process_frame
	await process_frame
	var frames := 0
	while root.get_node("/root/TutorialManager").call("current_step_id") != "battle_loot" and frames < 4800:
		if main.battle_stage._in_battle:
			main.battle_stage._process(0.05)
		await process_frame
		frames += 1


func _save_png(path: String) -> void:
	var vp: Viewport = get_root().get_viewport()
	var tex: ViewportTexture = vp.get_texture() if vp != null else null
	var img: Image = tex.get_image() if tex != null else null
	if img == null or img.is_empty():
		push_error("capture failed: %s" % path)
		return
	img.save_png(path)
	var sid := path.get_file().get_basename()
	print("CAPTURED ", path, " line=", _line_for_step(sid))