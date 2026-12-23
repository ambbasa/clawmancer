extends SceneTree

## Phase 3 Suite 8: Tutorial 1st-Pull Guarantee Verification (120Hz Jolt 3D, n=20)
## Confirms that a brand-new player (tutorial_done=false, total_runs=0, Wave 1) ALWAYS captures the tutorial target capsule.

var _main: Node
var _claw: Node
var _rs: Node
var _tm: Node
var _sm: Node
var _pm: Node
var _eb: Node
var _captured := 0
var _turn_done := false


func _initialize() -> void:
	await process_frame
	Engine.physics_ticks_per_second = 120
	Engine.max_physics_steps_per_frame = 4
	ProjectSettings.set_setting("physics/jolt_physics_3d/simulation/velocity_steps", 10)
	ProjectSettings.set_setting("physics/jolt_physics_3d/simulation/position_steps", 4)

	_rs = root.get_node("/root/RunState")
	_tm = root.get_node("/root/TutorialManager")
	_sm = root.get_node("/root/SaveManager")
	_pm = root.get_node("/root/ProfileManager")
	_eb = root.get_node("/root/EventBus")

	_sm.meta["tutorial_done"] = false
	_sm.meta["tutorial_completed"] = false
	_sm.meta["tutorial_skipped"] = false
	_sm.meta["total_runs"] = 0
	_pm.select_by_id("steam")

	var packed := load("res://scenes/Main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	await process_frame
	await process_frame
	_claw = _main.claw_stage

	_eb.prize_captured.connect(func(_info: Dictionary): _captured += 1)
	_eb.claw_turn_finished.connect(func(_cap: bool): _turn_done = true)

	var n_trials := 20
	var wins := 0
	for i in range(n_trials):
		_sm.meta["tutorial_done"] = false
		_sm.meta["tutorial_completed"] = false
		_sm.meta["tutorial_skipped"] = false
		_sm.meta["total_runs"] = 0
		_rs.start_new_run(9900 + i * 17, 0, false, 1)
		_tm.begin_run()
		_main.set_phase("CLAW")
		await physics_frame
		await physics_frame
		while _tm.is_run_active() and not _tm.allows_claw_drop():
			_tm.on_tap_advance()
		await physics_frame
		_claw.align_to_tutorial_target()
		for _s in range(20):
			await physics_frame
		_captured = 0
		_turn_done = false
		_claw.trigger_drop(false)
		var guard := 0
		while not _turn_done and guard < 1800:
			await physics_frame
			guard += 1
		if _captured >= 1:
			wins += 1

	var rate := 100.0 * float(wins) / float(n_trials)
	print("SUITE8_TUTORIAL_GUARANTEE n=%d wins=%d rate=%.1f%% PASS=%s" % [n_trials, wins, rate, str(wins == n_trials)])
	_main.queue_free()
	await process_frame
	quit(0)
