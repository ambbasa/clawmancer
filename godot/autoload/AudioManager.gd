extends Node

## Lightweight real-asset audio player (OGG BGM + 16-voice pooled WAV SFX + layered impact stacks).

var _bgm_player: AudioStreamPlayer
var _bgm_players: Array[AudioStreamPlayer] = []
var _bgm_active_idx: int = 0
var _bgm_current_key: String = ""
var _bgm_xfade_t: float = 1.0
var _bgm_xfade_dur: float = 0.60
var _bgm_duck_db: float = 0.0
var _bgm_duck_target_db: float = 0.0
var _bgm_duck_hold_t: float = 0.0
var _bgm_duck_release_s: float = 0.45
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _streams: Dictionary = {}
var _last_play_ms: Dictionary = {}
var _delayed_sfx: Array[Dictionary] = []
var muted: bool = false
var bgm_volume_scale: float = 1.0
var sfx_volume_scale: float = 1.0
var _audio_unlocked: bool = true
var _pending_bgm_key: String = ""

const DEFAULT_THROTTLE_MS := {
	"coin_clink": 38,
	"pusher_peg_ping": 52,
	"cascade_chime": 45,
	"wood_clack": 45,
	"pulley_strain": 120,
	"ui_brass_hover": 35,
	"ui_brass_close": 60,
	"hit": 32,
	"crit": 45,
	"skill_fire_boom": 85,
	"skill_volt_zap": 75,
	"skill_frost_shatter": 80,
	"skill_slam_impact": 85,
}

const PAN_BUS_NAMES := ["SFX_L2", "SFX_L1", "SFX_C", "SFX_R1", "SFX_R2"]
const PAN_BUS_VALUES := [-0.55, -0.28, 0.0, 0.28, 0.55]
const PENTATONIC_CASCADE_PITCH := [1.0, 1.122, 1.260, 1.498, 1.682]


func _ready() -> void:
	for _bi in range(2):
		var bp := AudioStreamPlayer.new()
		bp.volume_db = -12.0 if _bi == 0 else -80.0
		add_child(bp)
		_bgm_players.append(bp)
	_bgm_active_idx = 0
	_bgm_player = _bgm_players[0]

	for _i in range(16):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_sfx_pool.append(p)

	_setup_pan_buses()
	_preload_stream("bgm_workshop", "res://assets/audio/bgm_workshop.ogg")
	_preload_stream("bgm_boss", "res://assets/audio/bgm_boss.ogg")
	_preload_stream("bgm_pusher_fever", "res://assets/audio/bgm_pusher_fever.ogg")
	_preload_stream("clamp", "res://assets/audio/sfx_clamp.wav")
	_preload_stream("hit", "res://assets/audio/sfx_paper_hit.wav")
	_preload_stream("crit", "res://assets/audio/sfx_crit_slash.wav")
	_preload_stream("jackpot", "res://assets/audio/sfx_jackpot.wav")
	_preload_stream("motor_hum", "res://assets/audio/sfx_motor_hum.wav")
	_preload_stream("cable_drop", "res://assets/audio/sfx_cable_drop.wav")
	_preload_stream("ceiling_thud", "res://assets/audio/sfx_ceiling_thud.wav")
	_preload_stream("chute_win", "res://assets/audio/sfx_chute_win.wav")
	_preload_stream("coin_clink", "res://assets/audio/sfx_coin_clink.wav")
	_preload_stream("fever_fanfare", "res://assets/audio/sfx_fever_fanfare.wav")
	_preload_stream("merge_chime", "res://assets/audio/sfx_merge_chime.wav")
	_preload_stream("countdown_beep", "res://assets/audio/sfx_countdown_beep.wav")
	_preload_stream("tilt_alarm", "res://assets/audio/sfx_tilt_alarm.wav")
	_preload_stream("joystick_click", "res://assets/audio/sfx_joystick_click.wav")
	_preload_stream("capsule_plastic", "res://assets/audio/sfx_capsule_plastic.wav")
	_preload_stream("capsule_metal", "res://assets/audio/sfx_capsule_metal.wav")
	# v2.4: Mastered skill impact, evolution fanfare & pachinko peg SFX
	_preload_stream("skill_fire_boom", "res://assets/audio/sfx_skill_fire_boom.wav")
	_preload_stream("skill_volt_zap", "res://assets/audio/sfx_skill_volt_zap.wav")
	_preload_stream("skill_frost_shatter", "res://assets/audio/sfx_skill_frost_shatter.wav")
	_preload_stream("skill_slam_impact", "res://assets/audio/sfx_skill_slam_impact.wav")
	_preload_stream("evolve_ascend", "res://assets/audio/sfx_evolve_ascend.wav")
	_preload_stream("pusher_peg_ping", "res://assets/audio/sfx_pusher_peg_ping.wav")
	# v5.6 Pillar 6: 7 mastered mechanical & tactile Foley SFX
	_preload_stream("wood_clack", "res://assets/audio/sfx_wood_clack.wav")
	_preload_stream("cascade_chime", "res://assets/audio/sfx_cascade_chime.wav")
	_preload_stream("pulley_strain", "res://assets/audio/sfx_pulley_strain.wav")
	_preload_stream("ui_brass_hover", "res://assets/audio/sfx_ui_brass_hover.wav")
	_preload_stream("ui_brass_close", "res://assets/audio/sfx_ui_brass_close.wav")
	_preload_stream("tech_grab_bell", "res://assets/audio/sfx_tech_grab_bell.wav")
	_preload_stream("anvil_strike", "res://assets/audio/sfx_anvil_strike.wav")

	_audio_unlocked = not OS.has_feature("web")
	muted = bool(SaveManager.meta.get("muted", false))
	apply_volume_settings()
	_apply_mute()


func _preload_stream(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		_streams[key] = load(path)


func has_sfx(key: String) -> bool:
	return _streams.has(key) and _streams[key] != null


func get_sfx_pool_size() -> int:
	return _sfx_pool.size()


func _input(event: InputEvent) -> void:
	if _audio_unlocked:
		return
	var gesture := (
		(event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
		or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
		or (event is InputEventKey and (event as InputEventKey).pressed)
	)
	if gesture:
		unlock_audio_from_gesture()


func unlock_audio_from_gesture() -> void:
	if _audio_unlocked:
		return
	_audio_unlocked = true
	if _pending_bgm_key != "":
		play_bgm(_pending_bgm_key)


func is_audio_unlocked() -> bool:
	return _audio_unlocked


func play_bgm(key: String = "bgm_workshop", fade_s: float = 0.60) -> void:
	_pending_bgm_key = key
	_bgm_current_key = key
	if DisplayServer.get_name() == "headless" or not _audio_unlocked:
		return
	var stream: AudioStream = _streams.get(key, null)
	if stream == null or _bgm_players.size() < 2:
		return
	var cur_p: AudioStreamPlayer = _bgm_players[_bgm_active_idx]
	if cur_p.stream == stream and cur_p.playing:
		return
	var had_prev := cur_p.playing and cur_p.stream != null
	_bgm_active_idx = 1 - _bgm_active_idx
	var next_p: AudioStreamPlayer = _bgm_players[_bgm_active_idx]
	_bgm_player = next_p
	next_p.stream = stream
	if fade_s <= 0.01 or not had_prev:
		_bgm_xfade_dur = 0.05
		_bgm_xfade_t = 1.0
		cur_p.stop()
	else:
		_bgm_xfade_dur = maxf(0.05, fade_s)
		_bgm_xfade_t = 0.0
	_apply_bgm_volumes()
	next_p.play()


func duck_bgm(drop_db: float = -5.5, hold_s: float = 0.22, release_s: float = 0.55) -> void:
	_bgm_duck_target_db = clampf(drop_db, -14.0, 0.0)
	_bgm_duck_db = minf(_bgm_duck_db, _bgm_duck_target_db)
	_bgm_duck_hold_t = maxf(_bgm_duck_hold_t, hold_s)
	_bgm_duck_release_s = maxf(0.10, release_s)
	_apply_bgm_volumes()


func get_bgm_duck_db() -> float:
	return _bgm_duck_db


func get_bgm_crossfade_progress() -> float:
	return _bgm_xfade_t


func get_bgm_current_key() -> String:
	return _bgm_current_key


func _setup_pan_buses() -> void:
	for i in range(PAN_BUS_NAMES.size()):
		var bname: String = PAN_BUS_NAMES[i]
		var idx := AudioServer.get_bus_index(bname)
		if idx < 0:
			idx = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bname)
			AudioServer.set_bus_send(idx, "Master")
			var pan_fx := AudioEffectPanner.new()
			pan_fx.pan = float(PAN_BUS_VALUES[i])
			AudioServer.add_bus_effect(idx, pan_fx)


func get_pan_bus_for_norm(pan: float) -> String:
	var clamped := clampf(pan, -0.55, 0.55)
	var best_idx := 2
	var best_dist := 999.0
	for i in range(PAN_BUS_VALUES.size()):
		var d := absf(clamped - float(PAN_BUS_VALUES[i]))
		if d < best_dist:
			best_dist = d
			best_idx = i
	var bname: String = PAN_BUS_NAMES[best_idx]
	return bname if AudioServer.get_bus_index(bname) >= 0 else "Master"


func _apply_bgm_volumes() -> void:
	if _bgm_players.size() < 2:
		return
	var base_db := -80.0 if bgm_volume_scale <= 0.001 else (-12.0 + linear_to_db(bgm_volume_scale) + _bgm_duck_db)
	var active_p: AudioStreamPlayer = _bgm_players[_bgm_active_idx]
	var prev_p: AudioStreamPlayer = _bgm_players[1 - _bgm_active_idx]
	if bgm_volume_scale <= 0.001:
		active_p.volume_db = -80.0
		prev_p.volume_db = -80.0
		return
	var t := clampf(_bgm_xfade_t, 0.0, 1.0)
	active_p.volume_db = lerpf(-36.0, base_db, sqrt(t)) if t < 1.0 else base_db
	prev_p.volume_db = lerpf(base_db, -42.0, t * t) if t < 1.0 else -80.0


func apply_volume_settings() -> void:
	bgm_volume_scale = clampf(float(SaveManager.meta.get("bgm_volume_scale", 1.0)), 0.0, 1.0)
	sfx_volume_scale = clampf(float(SaveManager.meta.get("sfx_volume_scale", 1.0)), 0.0, 1.0)
	_apply_bgm_volumes()


func play_sfx(key: String, pitch: float = 1.0, volume_offset_db: float = 0.0, min_interval_ms: int = -1) -> void:
	play_sfx_panned(key, 0.0, pitch, volume_offset_db, min_interval_ms)


func play_sfx_panned(key: String, pan: float = 0.0, pitch: float = 1.0, volume_offset_db: float = 0.0, min_interval_ms: int = -1) -> void:
	if muted or sfx_volume_scale <= 0.001 or not _audio_unlocked or DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _streams.get(key, null)
	if stream == null:
		return
	var throttle := min_interval_ms if min_interval_ms >= 0 else int(DEFAULT_THROTTLE_MS.get(key, 0))
	if throttle > 0:
		var now_ms := Time.get_ticks_msec()
		var prev_ms := int(_last_play_ms.get(key, -9999))
		if now_ms - prev_ms < throttle:
			return
		_last_play_ms[key] = now_ms
	_dispatch_sfx(stream, pitch, volume_offset_db, pan)


func play_sfx_at_world_x(key: String, world_x: float, half_span: float = 1.2, pitch: float = 1.0, volume_offset_db: float = 0.0, min_interval_ms: int = -1) -> void:
	var pan := clampf(world_x / maxf(0.1, half_span), -1.0, 1.0) * 0.55
	play_sfx_panned(key, pan, pitch, volume_offset_db, min_interval_ms)


func _dispatch_sfx(stream: AudioStream, pitch: float, volume_offset_db: float, pan: float = 0.0) -> void:
	if _sfx_pool.is_empty():
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.bus = get_pan_bus_for_norm(pan)
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.45, 2.2)
	p.volume_db = -6.0 + volume_offset_db + linear_to_db(sfx_volume_scale)
	p.play()


func play_sfx_layered(layers: Array, throttle_tag: String = "", min_interval_ms: int = 0) -> void:
	## Composable multi-layer SFX stack (Sub + Body + Transient/Sweetener) with real-time micro-delays.
	if muted or sfx_volume_scale <= 0.001 or not _audio_unlocked or DisplayServer.get_name() == "headless":
		return
	if throttle_tag != "" and min_interval_ms > 0:
		var now_ms := Time.get_ticks_msec()
		var prev_ms := int(_last_play_ms.get(throttle_tag, -9999))
		if now_ms - prev_ms < min_interval_ms:
			return
		_last_play_ms[throttle_tag] = now_ms
	for layer_v in layers:
		if not (layer_v is Dictionary):
			continue
		var layer: Dictionary = layer_v
		var key := String(layer.get("key", ""))
		var stream: AudioStream = _streams.get(key, null)
		if stream == null:
			continue
		var base_p := float(layer.get("pitch", 1.0))
		var jitter := float(layer.get("jitter", 0.04))
		var pitch := base_p + (randf_range(-jitter, jitter) if jitter > 0.0 else 0.0)
		var vol_db := float(layer.get("vol_db", 0.0))
		var pan := float(layer.get("pan", 0.0))
		var delay := float(layer.get("delay", 0.0))
		if delay <= 0.001 or not is_inside_tree():
			_dispatch_sfx(stream, pitch, vol_db, pan)
		else:
			_delayed_sfx.append({
				"due_ms": Time.get_ticks_msec() + int(roundf(delay * 1000.0)),
				"stream": stream,
				"pitch": pitch,
				"vol_db": vol_db,
				"pan": pan,
			})


func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.0001)
	var bgm_dirty := false
	if _bgm_xfade_t < 1.0:
		_bgm_xfade_t = minf(1.0, _bgm_xfade_t + real_dt / maxf(0.05, _bgm_xfade_dur))
		bgm_dirty = true
		if _bgm_xfade_t >= 1.0 and _bgm_players.size() >= 2:
			_bgm_players[1 - _bgm_active_idx].stop()
	if _bgm_duck_hold_t > 0.0:
		_bgm_duck_hold_t = maxf(0.0, _bgm_duck_hold_t - real_dt)
		bgm_dirty = true
	elif _bgm_duck_db < -0.01:
		var release_rate := maxf(4.0, absf(_bgm_duck_target_db) / maxf(0.10, _bgm_duck_release_s))
		_bgm_duck_db = move_toward(_bgm_duck_db, 0.0, release_rate * real_dt)
		if _bgm_duck_db >= -0.01:
			_bgm_duck_db = 0.0
		bgm_dirty = true
	if bgm_dirty:
		_apply_bgm_volumes()
	if _delayed_sfx.is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	var i := _delayed_sfx.size() - 1
	while i >= 0:
		var item: Dictionary = _delayed_sfx[i]
		if now_ms >= int(item["due_ms"]):
			_delayed_sfx.remove_at(i)
			if not muted and sfx_volume_scale > 0.001 and _audio_unlocked:
				_dispatch_sfx(item["stream"] as AudioStream, float(item["pitch"]), float(item["vol_db"]), float(item.get("pan", 0.0)))
		i -= 1


func play_combat_sfx(kind: String, streak: int = 1) -> void:
	match kind:
		"parry_clang":
			play_sfx_layered([
				{"key": "capsule_metal", "pitch": 1.38, "jitter": 0.03, "vol_db": 1.4},
				{"key": "pusher_peg_ping", "pitch": 1.48, "jitter": 0.03, "vol_db": -3.5, "delay": 0.018},
				{"key": "crit", "pitch": 1.18, "jitter": 0.04, "vol_db": -5.5, "delay": 0.03},
			], "combat_parry", 90)
		"poise_break":
			duck_bgm(-6.0, 0.28, 0.65)
			play_sfx_layered([
				{"key": "skill_frost_shatter", "pitch": 0.72, "jitter": 0.02, "vol_db": 2.0},
				{"key": "skill_slam_impact", "pitch": 0.86, "jitter": 0.02, "vol_db": 1.5, "delay": 0.02},
				{"key": "ceiling_thud", "pitch": 0.68, "jitter": 0.02, "vol_db": -2.5, "delay": 0.04},
			], "combat_poise_break", 180)
		"boss_phase2_roar":
			duck_bgm(-6.5, 0.32, 0.70)
			play_sfx_layered([
				{"key": "tilt_alarm", "pitch": 1.12, "jitter": 0.02, "vol_db": 1.5},
				{"key": "skill_slam_impact", "pitch": 0.74, "jitter": 0.02, "vol_db": 1.8, "delay": 0.03},
				{"key": "ceiling_thud", "pitch": 0.62, "jitter": 0.02, "vol_db": -2.0, "delay": 0.06},
			], "combat_boss_p2", 250)
		"finisher_impact":
			duck_bgm(-5.8, 0.14, 0.34)
			play_sfx_layered([
				{"key": "skill_slam_impact", "pitch": 0.76, "jitter": 0.02, "vol_db": 2.4},
				{"key": "ceiling_thud", "pitch": 0.58, "jitter": 0.02, "vol_db": 0.5, "delay": 0.015},
				{"key": "crit", "pitch": 1.24, "jitter": 0.02, "vol_db": -1.5, "delay": 0.045},
			], "combat_finisher", 240)
		"smash_impact":
			duck_bgm(-4.0, 0.16, 0.40)
			play_sfx_layered([
				{"key": "skill_slam_impact", "pitch": 0.90, "jitter": 0.03, "vol_db": 2.0},
				{"key": "ceiling_thud", "pitch": 0.78, "jitter": 0.02, "vol_db": -2.0},
				{"key": "skill_volt_zap", "pitch": 1.08, "jitter": 0.04, "vol_db": -4.5, "delay": 0.025},
			], "combat_smash", 120)
		"smash_counter":
			duck_bgm(-6.0, 0.28, 0.60)
			play_sfx_layered([
				{"key": "skill_slam_impact", "pitch": 0.82, "jitter": 0.02, "vol_db": 2.5},
				{"key": "skill_frost_shatter", "pitch": 0.96, "jitter": 0.02, "vol_db": 1.2, "delay": 0.02},
				{"key": "fever_fanfare", "pitch": 1.16, "jitter": 0.0, "vol_db": -2.5, "delay": 0.045},
			], "combat_smash_counter", 120)
		"combo_kill":
			var st := clampi(streak, 1, 6)
			var layers: Array = [
				{"key": "merge_chime", "pitch": 1.0 + float(st) * 0.08, "jitter": 0.02, "vol_db": -1.5},
			]
			if st >= 3:
				layers.append({"key": "pusher_peg_ping", "pitch": 1.25 + float(st) * 0.05, "jitter": 0.02, "vol_db": -5.0, "delay": 0.025})
			play_sfx_layered(layers, "combat_combo", 75)
		"ui_click":
			play_sfx("joystick_click", 1.15, -5.0, 45)
		"ui_hover":
			play_sfx("ui_brass_hover", randf_range(0.96, 1.06), -6.5, 35)
		"ui_close":
			play_sfx("ui_brass_close", 1.0, -4.0, 60)
		"wood_clack":
			play_sfx("wood_clack", randf_range(0.94, 1.08), -2.0, 45)
		"tech_grab":
			play_sfx_layered([
				{"key": "tech_grab_bell", "pitch": 1.0, "jitter": 0.02, "vol_db": 1.2},
				{"key": "coin_clink", "pitch": 1.25, "jitter": 0.03, "vol_db": -4.0, "delay": 0.05},
			], "claw_tech_grab", 120)
		"anvil_strike":
			play_sfx_layered([
				{"key": "anvil_strike", "pitch": 1.0, "jitter": 0.03, "vol_db": 1.4},
				{"key": "merge_chime", "pitch": 1.18, "jitter": 0.02, "vol_db": -4.5, "delay": 0.055},
			], "golden_anvil", 120)
		_:
			play_sfx("crit", randf_range(0.95, 1.10))


func play_skill_sfx(skill_kind: String) -> void:
	match skill_kind:
		"taunt_slam":
			play_sfx_layered([
				{"key": "skill_slam_impact", "pitch": 0.96, "jitter": 0.04, "vol_db": 1.2},
				{"key": "capsule_metal", "pitch": 0.78, "jitter": 0.05, "vol_db": -5.5, "delay": 0.025},
			], "layer_taunt", 110)
		"meteor_ignition":
			play_sfx_layered([
				{"key": "skill_fire_boom", "pitch": 0.96, "jitter": 0.05, "vol_db": 1.8},
				{"key": "ceiling_thud", "pitch": 0.72, "jitter": 0.04, "vol_db": -4.0},
				{"key": "crit", "pitch": 0.85, "jitter": 0.05, "vol_db": -7.0, "delay": 0.035},
			], "layer_meteor", 120)
		"volt_charge":
			play_sfx_layered([
				{"key": "skill_volt_zap", "pitch": 1.02, "jitter": 0.06, "vol_db": 1.2},
				{"key": "crit", "pitch": 1.24, "jitter": 0.06, "vol_db": -6.5, "delay": 0.028},
			], "layer_volt", 100)
		"frost_volley":
			play_sfx_layered([
				{"key": "skill_frost_shatter", "pitch": 1.12, "jitter": 0.05, "vol_db": -0.5},
				{"key": "hit", "pitch": 1.26, "jitter": 0.06, "vol_db": -6.0},
			], "layer_frost_v", 95)
		"glacial_thrust":
			play_sfx_layered([
				{"key": "skill_frost_shatter", "pitch": 0.94, "jitter": 0.04, "vol_db": 1.0},
				{"key": "crit", "pitch": 1.15, "jitter": 0.05, "vol_db": -4.5},
			], "layer_glacial", 105)
		"flash_execute":
			play_sfx_layered([
				{"key": "crit", "pitch": 1.16, "jitter": 0.05, "vol_db": 1.4},
				{"key": "skill_slam_impact", "pitch": 1.28, "jitter": 0.05, "vol_db": -4.5, "delay": 0.04},
			], "layer_execute", 105)
		"fire_detonate", "oil_ignite", "magma_splash":
			play_sfx_layered([
				{"key": "skill_fire_boom", "pitch": 1.08, "jitter": 0.06, "vol_db": 0.4},
			], "layer_fire_proc", 95)
		"frost_shatter":
			play_sfx_layered([
				{"key": "skill_frost_shatter", "pitch": 1.04, "jitter": 0.05, "vol_db": 1.0},
				{"key": "capsule_metal", "pitch": 1.38, "jitter": 0.05, "vol_db": -6.0, "delay": 0.02},
			], "layer_frost_proc", 95)
		"overclock_overtime":
			play_sfx_layered([
				{"key": "skill_slam_impact", "pitch": 0.84, "jitter": 0.02, "vol_db": 2.0},
				{"key": "skill_volt_zap", "pitch": 0.92, "jitter": 0.03, "vol_db": -1.5, "delay": 0.045},
				{"key": "fever_fanfare", "pitch": 1.15, "jitter": 0.0, "vol_db": -3.5, "delay": 0.07},
			], "layer_overclock", 250)
		"medic_repair":
			play_sfx_layered([
				{"key": "merge_chime", "pitch": 1.22, "jitter": 0.04, "vol_db": -4.0},
			], "layer_medic", 140)
		_:
			play_sfx("crit", randf_range(0.95, 1.12))


func play_pusher_coin_combo(streak: int, world_x: float = 0.0) -> void:
	# Pentatonic escalating coin cascade pitch ladder + spatial X stereo panning
	var step := clampi(streak - 1, 0, 9)
	var pitch := 1.04 + float(step) * 0.045
	var pan := clampf(world_x / 0.95, -1.0, 1.0) * 0.55
	var penta_pitch: float = float(PENTATONIC_CASCADE_PITCH[step % PENTATONIC_CASCADE_PITCH.size()]) * (1.25 if step >= 5 else 1.0)
	var layers: Array = [
		{"key": "coin_clink", "pitch": pitch, "jitter": 0.025, "vol_db": -0.5, "pan": pan},
	]
	if streak >= 2:
		layers.append({"key": "cascade_chime", "pitch": penta_pitch, "jitter": 0.015, "vol_db": -3.2, "delay": 0.018, "pan": pan})
	if streak >= 4:
		layers.append({"key": "pusher_peg_ping", "pitch": pitch * 1.18, "jitter": 0.03, "vol_db": -7.5, "delay": 0.032, "pan": pan})
	play_sfx_layered(layers, "pusher_coin_score", 40)


func play_pusher_item_score(kind: String) -> void:
	match kind:
		"relic_choice":
			play_sfx_layered([
				{"key": "jackpot", "pitch": 1.12, "jitter": 0.02, "vol_db": 1.2},
				{"key": "evolve_ascend", "pitch": 1.04, "jitter": 0.02, "vol_db": -1.5, "delay": 0.045},
				{"key": "coin_clink", "pitch": 1.28, "jitter": 0.03, "vol_db": -5.0, "delay": 0.085},
			], "pusher_relic_choice", 120)
		"relic_random":
			play_sfx_layered([
				{"key": "jackpot", "pitch": 1.18, "jitter": 0.03, "vol_db": 0.8},
				{"key": "merge_chime", "pitch": 1.22, "jitter": 0.03, "vol_db": -3.5, "delay": 0.04},
			], "pusher_relic_rand", 120)
		"claw_part":
			play_sfx_layered([
				{"key": "capsule_metal", "pitch": 1.05, "jitter": 0.04, "vol_db": 0.5},
				{"key": "jackpot", "pitch": 1.08, "jitter": 0.03, "vol_db": -1.5, "delay": 0.03},
			], "pusher_part", 100)
		"fragment", "mini_figure":
			play_sfx_layered([
				{"key": "merge_chime", "pitch": 1.12, "jitter": 0.03, "vol_db": 0.6},
				{"key": "pusher_peg_ping", "pitch": 1.35, "jitter": 0.03, "vol_db": -5.5, "delay": 0.035},
			], "pusher_frag", 100)
		_:
			play_sfx_layered([
				{"key": "jackpot", "pitch": 1.14, "jitter": 0.04, "vol_db": 0.0},
				{"key": "pusher_peg_ping", "pitch": 1.25, "jitter": 0.04, "vol_db": -6.0, "delay": 0.025},
			], "pusher_orb", 90)


func play_evolution_sfx(star_level: int = 2, is_absorb_only: bool = false) -> void:
	if is_absorb_only:
		play_sfx_layered([
			{"key": "merge_chime", "pitch": 1.08, "jitter": 0.04, "vol_db": 0.0},
			{"key": "pusher_peg_ping", "pitch": 1.32, "jitter": 0.04, "vol_db": -5.0, "delay": 0.04},
		], "absorb_sfx", 90)
	else:
		var boost := 1.10 if star_level >= 3 else 1.0
		play_sfx_layered([
			{"key": "evolve_ascend", "pitch": boost, "jitter": 0.02, "vol_db": 1.5},
			{"key": "skill_slam_impact", "pitch": 1.15 * boost, "jitter": 0.03, "vol_db": -5.5},
			{"key": "jackpot", "pitch": 1.16 * boost, "jitter": 0.02, "vol_db": -3.5, "delay": 0.075},
		], "evolve_sfx", 150)


func toggle_mute() -> bool:
	muted = not muted
	SaveManager.meta["muted"] = muted
	SaveManager.save_meta()
	_apply_mute()
	return muted


func _apply_mute() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_mute(bus_idx, muted)
