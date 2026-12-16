extends Node

const HINT_KEYS := [
	"hint_wave2_timer",
	"hint_first_orb_combat",
	"hint_first_mod_shop",
	"hint_bench_full",
	"hint_first_defeat",
]

var run_active: bool = false
var step: int = 0
var claw_pull_index: int = 0
var claw_captures: int = 0
var claw_failures: int = 0
var placement_moves_done: int = 0
var _pull2_failed: bool = false
var _pull3_failed: bool = false
var _main: Node = null
var _overlay: Control = null

const STEPS := [
	{"id": "opening", "line": "진열장 속 모험가 길드에 온 걸 환영해!", "tap": true},
	{"id": "claw1_intro", "line": "반짝이는 소환석을 집게로 옮겨 봐.", "hud": "dpad", "tap": true},
	{"id": "claw1_drop", "line": "지금 내려!", "hud": "action"},
	{"id": "claw1_done", "line": "첫 동료가 생겼어!", "tap": true},
	{"id": "claw2_intro", "line": "시간 안에 뽑아야 해.", "tap": true},
	{"id": "claw3_intro", "line": "이번엔 직접 도전해 봐!", "tap": true},
	{"id": "place_front", "line": "끌어서 앞줄에 놓아 봐.", "grid": Vector2i(1, 1)},
	{"id": "place_back", "line": "원거리는 뒤에.", "grid": Vector2i(0, 1)},
	{"id": "bench_note", "line": "남는 동료는 여기서 대기.", "tap": true},
	{"id": "battle", "line": "전투 시작!", "hud": "action"},
	{"id": "battle_loot", "line": "떨어진 전리품은 동료가 주워!", "tap": true},
	{"id": "pusher_intro", "line": "금화를 넣어서 밀어 봐!", "hud": "action"},
	{"id": "pusher_next", "line": "준비됐으면 다음 모험으로!", "hud": "next_wave"},
	{"id": "wrap", "line": "튜토리얼 완료! 이제 본격 모험!", "tap": true},
]


func attach_main(main: Node) -> void:
	_main = main
	if _overlay != null and (not is_instance_valid(_overlay) or not _overlay.is_inside_tree()):
		_overlay = null
	if _overlay == null and main.has_node("UILayer"):
		_overlay = TutorialOverlay.new()
		_overlay.name = "TutorialOverlay"
		main.get_node("UILayer").add_child(_overlay)
		(_overlay as TutorialOverlay).bind_hud(main.hud)
	if run_active:
		_apply_step_ui()


func should_play_tutorial() -> bool:
	if bool(SaveManager.meta.get("tutorial_done", false)):
		return false
	if bool(SaveManager.meta.get("tutorial_skipped", false)):
		return false
	return int(SaveManager.meta.get("total_runs", 0)) == 0


func wants_tutorial_run() -> bool:
	return should_play_tutorial()


func begin_run() -> void:
	run_active = should_play_tutorial()
	step = 0
	claw_pull_index = 0
	claw_captures = 0
	claw_failures = 0
	placement_moves_done = 0
	_pull2_failed = false
	_pull3_failed = false
	if run_active:
		_apply_step_ui()


func skip_tutorial() -> void:
	SaveManager.meta["tutorial_skipped"] = true
	_finish_persist()
	run_active = false
	_hide_overlay()
	EventBus.tutorial_completed.emit(true)


func replay_help() -> void:
	SaveManager.meta["tutorial_done"] = false
	SaveManager.meta["tutorial_skipped"] = false
	for k in HINT_KEYS:
		SaveManager.meta[k] = false
	SaveManager.save_meta()
	run_active = true
	step = 0
	claw_pull_index = 0
	claw_captures = 0
	claw_failures = 0
	placement_moves_done = 0
	RunState.start_new_run()
	if _main != null:
		_main.set_phase("CLAW")
	_apply_step_ui()


func is_run_active() -> bool:
	return run_active


func current_step_id() -> String:
	if step < 0 or step >= STEPS.size():
		return ""
	return String(STEPS[step].get("id", ""))


func claw_grabs_done() -> int:
	return claw_captures


func claw_grip_multiplier() -> float:
	if not run_active:
		return 1.0
	if claw_pull_index == 1:
		return 3.5
	return 1.0


func hide_claw_timer() -> bool:
	return run_active and claw_captures == 0 and claw_pull_index < 2


func force_claw_success() -> bool:
	return run_active and claw_pull_index == 1 and claw_captures == 0


func on_claw_turn_started() -> void:
	if not run_active:
		return
	claw_pull_index += 1
	if claw_pull_index == 1:
		_advance_to_step_id("claw1_drop")
	elif claw_pull_index == 2:
		_advance_to_step_id("claw2_intro")
	elif claw_pull_index == 3:
		_advance_to_step_id("claw3_intro")


func on_claw_turn_finished(captured: bool) -> void:
	if not run_active:
		return
	if captured:
		claw_captures += 1
	else:
		claw_failures += 1
		if claw_pull_index == 2:
			_pull2_failed = true
		if claw_pull_index == 3:
			_pull3_failed = true
	if claw_pull_index == 1 and captured:
		_advance_to_step_id("claw1_done")
	elif claw_pull_index >= 2 and RunState.grabs_left <= 0:
		_maybe_gift_ranged()
		_advance_to_step_id("place_front")
		call_deferred("_enter_prep")


func on_placement_committed() -> void:
	if not run_active:
		return
	placement_moves_done += 1
	if current_step_id() == "place_front":
		_advance_to_step_id("place_back")
	elif current_step_id() == "place_back":
		_advance_to_step_id("bench_note")


func allowed_grid_pos(pos: Vector2i) -> bool:
	if not run_active:
		return true
	var sid := current_step_id()
	if sid == "place_front":
		return pos == Vector2i(1, 1)
	if sid == "place_back":
		return pos == Vector2i(0, 1)
	return true


func allows_hud_action(action: String) -> bool:
	if not run_active:
		return true
	var sid := current_step_id()
	match action:
		"phase":
			return false
		"dpad", "shake", "side", "mod_shop", "mute", "settings":
			if sid.begins_with("claw1"):
				return action == "dpad" or (sid == "claw1_drop" and action == "action")
			if sid == "pusher_intro":
				return action == "action"
			if sid == "pusher_next":
				return action == "next_wave"
			if sid == "battle":
				return action == "action"
			return sid == "bench_note" or sid.ends_with("_intro") or sid == "opening"
		"action":
			if sid == "claw1_drop" or sid == "claw1_intro" or sid == "claw2_intro" or sid == "claw3_intro":
				return true
			if sid == "battle" or sid == "pusher_intro":
				return true
			if sid == "pusher_next":
				return false
			return false
		"next_wave":
			return sid == "pusher_next"
	return true


func allows_claw_drop() -> bool:
	if not run_active:
		return true
	return current_step_id() in ["claw1_drop", "claw2_intro", "claw3_intro"] or claw_pull_index >= 1


func allows_claw_move() -> bool:
	if not run_active:
		return true
	return current_step_id() in ["claw1_intro", "claw1_drop", "claw2_intro", "claw3_intro"]


func tutorial_wave_rules() -> bool:
	return run_active and RunState.wave == 1


func on_tap_advance() -> void:
	if not run_active or _overlay == null:
		return
	var st: Dictionary = STEPS[step]
	if not bool(st.get("tap", false)):
		return
	_advance_step()


func on_step_action_done() -> void:
	if not run_active:
		return
	_advance_step()


func on_pusher_orb_banked() -> void:
	if run_active and current_step_id() == "pusher_intro":
		_advance_to_step_id("pusher_next")


func on_battle_victory_wave1() -> void:
	if not run_active:
		return
	_advance_to_step_id("battle_loot")


func check_first_encounter_hints() -> void:
	if bool(SaveManager.meta.get("tutorial_done", false)) == false and run_active:
		return
	if RunState.wave == 2 and not bool(SaveManager.meta.get("hint_wave2_timer", false)):
		_show_hint_once("hint_wave2_timer", "시간 안에 못 이기면 진열장이 흔들려!", _main.hud._lbl_hp)
	if not bool(SaveManager.meta.get("hint_first_mod_shop", false)) and RunState.gold >= 20:
		_show_hint_once("hint_first_mod_shop", "골드로 집게 기계를 개조해 봐!", _main.hud._btn_mod_shop)


func notify_orb_used_in_battle() -> void:
	if bool(SaveManager.meta.get("hint_first_orb_combat", false)):
		return
	if int(SaveManager.meta.get("total_runs", 0)) > 0 or bool(SaveManager.meta.get("tutorial_done", false)):
		_show_hint_once("hint_first_orb_combat", "오브는 다음 전투 시작 때 자동으로 발동돼!")


func notify_bench_full() -> void:
	_show_hint_once("hint_bench_full", "대기석이 가득 차면 드래그로 교체해!")


func notify_defeat(reason: String) -> void:
	if bool(SaveManager.meta.get("hint_first_defeat", false)):
		return
	var tip := "다음엔 전열 탱커를 먼저 배치해 봐!"
	if reason == "timeout":
		tip = "32초 안에 적을 모두 쓰러뜨려야 해!"
	_show_hint_once("hint_first_defeat", "패배 원인: %s · %s" % [reason, tip])


func _ready() -> void:
	call_deferred("_attach_when_main_ready")
	EventBus.claw_drop_started.connect(func(): on_claw_turn_started())
	EventBus.claw_turn_finished.connect(on_claw_turn_finished)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.battle_finished.connect(_on_battle_finished)
	EventBus.pusher_orb_scored.connect(func(_t): on_pusher_orb_banked())
	EventBus.unit_acquired.connect(func(_id, _m):
		if run_active and current_step_id() == "claw1_done":
			pass
	)
	EventBus.roster_changed.connect(func():
		if run_active and RunState.get_bench_units().size() >= RunState.MAX_BENCH_SLOTS:
			notify_bench_full()
	)


func _on_battle_finished(victory: bool, _dmg: int) -> void:
	if victory and run_active and RunState.wave == 1:
		on_battle_victory_wave1()
		if _main != null:
			_main.set_phase("PUSHER")


func _on_phase_changed(phase: String, _prev: String) -> void:
	if not run_active:
		return
	if phase == "PUSHER" and current_step_id() == "battle_loot":
		_advance_to_step_id("pusher_intro")
	if phase == "BATTLE" and RunState.wave == 2:
		call_deferred("check_first_encounter_hints")


func _advance_step() -> void:
	step += 1
	if step >= STEPS.size():
		_finish_persist()
		run_active = false
		_hide_overlay()
		EventBus.tutorial_completed.emit(false)
		return
	_apply_step_ui()


func _advance_to_step_id(id: String) -> void:
	for i in STEPS.size():
		if String(STEPS[i].get("id", "")) == id:
			step = i
			_apply_step_ui()
			return


func _apply_step_ui() -> void:
	if _overlay == null:
		return
	if not run_active:
		_hide_overlay()
		return
	var sid := String(STEPS[step].get("id", ""))
	var scene: Node = _main if is_instance_valid(_main) else get_tree().current_scene
	if sid == "claw1_intro" and scene != null and scene.get("claw_stage") != null:
		scene.claw_stage.spawner.prepare_tutorial_grab(1)
	if sid == "claw2_intro" and scene != null and scene.get("claw_stage") != null:
		scene.claw_stage.spawner.ensure_min_capsules(6)
	(_overlay as TutorialOverlay).show_step(STEPS[step], STEPS[step].get("grid", Vector2i(-9, -9)))


func _hide_overlay() -> void:
	if _overlay != null:
		(_overlay as TutorialOverlay).hide_step()


func _finish_persist() -> void:
	SaveManager.meta["tutorial_done"] = true
	SaveManager.save_meta()


func _maybe_gift_ranged() -> void:
	if _pull2_failed and _pull3_failed:
		RunState.add_unit("hero_archer")
		EventBus.toast_requested.emit("길드 지원 도착!", Color("#7dd3fc"))


func _enter_prep() -> void:
	EventBus.phase_requested.emit("PREP")


func _show_hint_once(key: String, line: String, highlight: Control = null) -> void:
	SaveManager.meta[key] = true
	SaveManager.save_meta()
	if _overlay != null:
		(_overlay as TutorialOverlay).show_hint(line, highlight)


func _attach_when_main_ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var cs: Node = get_tree().current_scene
	if cs != null and cs.has_method("set_phase") and cs.get("claw_stage") != null:
		attach_main(cs)