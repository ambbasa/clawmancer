extends Node

## Sprint C: Unified 3-Tier Game-Feel FeedbackBus (small / medium / large).
## - Coordinates camera trauma, overlap-safe real-time hit-stop (ignore_time_scale=true),
##   optional SFX, and WCAG 2.3.1 flash-rate capping (<= 3 large flashes per second + reduce_flashing toggle).
## - Guarantees Engine.time_scale always returns to 1.0 even under overlapping triggers or phase switches.

const TIERS := {
	"small": {
		"rank": 1,
		"trauma": 0.12,
		"hit_stop": 0.0,
		"slow_scale": 1.0,
		"flash": false,
	},
	"medium": {
		"rank": 2,
		"trauma": 0.32,
		"hit_stop": 0.045,
		"slow_scale": 0.08,
		"flash": true,
	},
	"large": {
		"rank": 3,
		"trauma": 0.75,
		"hit_stop": 0.105,
		"slow_scale": 0.05,
		"flash": true,
	},
}

const MAX_FLASHES_PER_SECOND := 3

var _hit_stop_id: int = 0
var _active_hit_stop_rank: int = 0
var _active_hit_stop_end_msec: int = 0
var _flash_timestamps_msec: Array[int] = []
var _last_trigger_info: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if EventBus != null and not EventBus.phase_changed.is_connected(_on_phase_changed):
		EventBus.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(_new_phase: String, _prev_phase: String) -> void:
	force_reset_hit_stop()


func get_tier_config(tier: String) -> Dictionary:
	return TIERS.get(tier, TIERS["small"])


func is_hit_stop_active() -> bool:
	return _active_hit_stop_rank > 0 and Engine.time_scale < 0.999


func get_hit_stop_id() -> int:
	return _hit_stop_id


func get_last_trigger_info() -> Dictionary:
	return _last_trigger_info


func trigger(tier: String, world_pos: Vector3 = Vector3.ZERO, opts: Dictionary = {}) -> Dictionary:
	var cfg: Dictionary = TIERS.get(tier, TIERS["small"])
	var tier_key: String = tier if TIERS.has(tier) else "small"
	var rank: int = int(cfg["rank"])
	var trauma_mult: float = float(opts.get("trauma_scale", 1.0))
	var trauma_amt: float = clampf(float(cfg["trauma"]) * trauma_mult, 0.0, 1.0)
	var stop_dur: float = float(opts.get("hit_stop", cfg["hit_stop"]))
	var slow_scale: float = float(opts.get("slow_scale", cfg["slow_scale"]))
	var skip_hit_stop: bool = bool(opts.get("skip_hit_stop", false))
	var allow_flash_req: bool = bool(opts.get("flash", cfg["flash"]))

	if trauma_amt > 0.001 and EventBus != null:
		EventBus.camera_shake_requested.emit(trauma_amt)

	var applied_stop := false
	if not skip_hit_stop and stop_dur > 0.001:
		# Avoid re-locking on equal-or-lower hits during an active freeze (game-feel gotcha);
		# allow a stronger tier (e.g. large over medium) or explicit force to extend cleanly.
		var force_stop := bool(opts.get("force_hit_stop", false))
		if force_stop or not is_hit_stop_active() or rank > _active_hit_stop_rank:
			trigger_hit_stop(stop_dur, slow_scale, rank)
			applied_stop = true

	var flash_granted := false
	if allow_flash_req:
		flash_granted = request_flash_allowed()

	var sfx_key: String = String(opts.get("sfx", ""))
	if sfx_key != "" and AudioManager != null:
		AudioManager.play_sfx(sfx_key, float(opts.get("pitch", 1.0)), float(opts.get("vol_db", 0.0)))
	if tier_key == "large" and not bool(opts.get("skip_duck", false)) and AudioManager != null:
		AudioManager.duck_bgm(-5.2, 0.08, 0.24)

	var info := {
		"tier": tier_key,
		"world_pos": world_pos,
		"trauma": trauma_amt,
		"hit_stop_applied": applied_stop,
		"hit_stop_dur": stop_dur if applied_stop else 0.0,
		"flash_allowed": flash_granted,
		"reduce_flashing": SaveManager.get_reduce_flashing() if SaveManager != null else false,
		"shake_scale": SaveManager.get_screen_shake_scale() if SaveManager != null else 1.0,
		"ult_dim": float(opts.get("ult_dim", 0.0)),
		"chromatic": float(opts.get("chromatic", -1.0)),
		"speedlines": float(opts.get("speedlines", -1.0)),
		"zoom_punch": float(opts.get("zoom_punch", -1.0)),
	}
	if opts.has("flash_color"):
		info["flash_color"] = opts["flash_color"]
	_last_trigger_info = info
	if EventBus != null:
		EventBus.feedback_triggered.emit(tier_key, world_pos, info)
	return info


func trigger_hit_stop(duration: float = 0.08, slow_scale: float = 0.05, rank: int = 2) -> int:
	var dur := clampf(duration, 0.005, 0.18)
	var slow := clampf(slow_scale, 0.02, 1.0)
	_hit_stop_id += 1
	var my_id := _hit_stop_id
	_active_hit_stop_rank = maxi(1, rank)
	var now_ms := Time.get_ticks_msec()
	_active_hit_stop_end_msec = now_ms + int(roundf(dur * 1000.0))
	Engine.time_scale = slow

	var tree := get_tree()
	if tree != null:
		# 4th arg ignore_time_scale=true: timer runs on real time while simulation is slowed.
		var timer := tree.create_timer(dur, true, false, true)
		timer.timeout.connect(_on_hit_stop_timeout.bind(my_id), CONNECT_ONE_SHOT)
	return my_id


func _on_hit_stop_timeout(my_id: int) -> void:
	if my_id == _hit_stop_id:
		Engine.time_scale = 1.0
		_active_hit_stop_rank = 0
		_active_hit_stop_end_msec = 0


func force_reset_hit_stop() -> void:
	_hit_stop_id += 1
	_active_hit_stop_rank = 0
	_active_hit_stop_end_msec = 0
	Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	# Safety wall-clock guard in case SceneTree timer was paused/interrupted
	if _active_hit_stop_rank > 0 and _active_hit_stop_end_msec > 0:
		if Time.get_ticks_msec() >= _active_hit_stop_end_msec + 40:
			Engine.time_scale = 1.0
			_active_hit_stop_rank = 0
			_active_hit_stop_end_msec = 0


func request_flash_allowed(now_ms: int = -1) -> bool:
	if SaveManager != null and SaveManager.get_reduce_flashing():
		return false
	var t_ms := now_ms if now_ms >= 0 else Time.get_ticks_msec()
	_prune_flash_window(t_ms)
	if _flash_timestamps_msec.size() >= MAX_FLASHES_PER_SECOND:
		return false
	_flash_timestamps_msec.append(t_ms)
	return true


func get_recent_flash_count(now_ms: int = -1) -> int:
	var t_ms := now_ms if now_ms >= 0 else Time.get_ticks_msec()
	_prune_flash_window(t_ms)
	return _flash_timestamps_msec.size()


func clear_flash_history() -> void:
	_flash_timestamps_msec.clear()


func _prune_flash_window(t_ms: int) -> void:
	var cutoff := t_ms - 1000
	var kept: Array[int] = []
	for ts in _flash_timestamps_msec:
		if ts > cutoff:
			kept.append(ts)
	_flash_timestamps_msec = kept
