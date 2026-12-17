extends Node

## Lightweight real-asset audio player (OGG BGM + pooled WAV SFX) — zero CPU software synthesis.

var _bgm_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _streams: Dictionary = {}
var muted: bool = false
var bgm_volume_scale: float = 1.0
var sfx_volume_scale: float = 1.0
var _audio_unlocked: bool = true
var _pending_bgm_key: String = ""


func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -12.0
	add_child(_bgm_player)

	for _i in range(10):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_sfx_pool.append(p)

	_preload_stream("bgm_workshop", "res://assets/audio/bgm_workshop.ogg")
	_preload_stream("bgm_boss", "res://assets/audio/bgm_boss.ogg")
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
	# Phase 6-1: Material collision, countdown, tilt alarm, and joystick microswitch SFX
	_preload_stream("countdown_beep", "res://assets/audio/sfx_countdown_beep.wav")
	_preload_stream("tilt_alarm", "res://assets/audio/sfx_tilt_alarm.wav")
	_preload_stream("joystick_click", "res://assets/audio/sfx_joystick_click.wav")
	_preload_stream("capsule_plastic", "res://assets/audio/sfx_capsule_plastic.wav")
	_preload_stream("capsule_metal", "res://assets/audio/sfx_capsule_metal.wav")

	_audio_unlocked = not OS.has_feature("web")
	muted = bool(SaveManager.meta.get("muted", false))
	apply_volume_settings()
	_apply_mute()


func _preload_stream(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		_streams[key] = load(path)


func has_sfx(key: String) -> bool:
	return _streams.has(key) and _streams[key] != null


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


func play_bgm(key: String = "bgm_workshop") -> void:
	_pending_bgm_key = key
	if DisplayServer.get_name() == "headless" or not _audio_unlocked:
		return
	var stream: AudioStream = _streams.get(key, null)
	if stream == null or (_bgm_player.stream == stream and _bgm_player.playing):
		return
	_bgm_player.stream = stream
	_bgm_player.play()


func apply_volume_settings() -> void:
	bgm_volume_scale = clampf(float(SaveManager.meta.get("bgm_volume_scale", 1.0)), 0.0, 1.0)
	sfx_volume_scale = clampf(float(SaveManager.meta.get("sfx_volume_scale", 1.0)), 0.0, 1.0)
	if _bgm_player != null:
		_bgm_player.volume_db = -80.0 if bgm_volume_scale <= 0.001 else (-12.0 + linear_to_db(bgm_volume_scale))


func play_sfx(key: String, pitch: float = 1.0, volume_offset_db: float = 0.0) -> void:
	if muted or sfx_volume_scale <= 0.001 or not _audio_unlocked or DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _streams.get(key, null)
	if stream == null:
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = -6.0 + volume_offset_db + linear_to_db(sfx_volume_scale)
	p.play()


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
