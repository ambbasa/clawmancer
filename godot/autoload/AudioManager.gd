extends Node

## Lightweight real-asset audio player (OGG BGM + pooled WAV SFX) — zero CPU software synthesis.

var _bgm_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _streams: Dictionary = {}
var muted: bool = false


func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -12.0
	add_child(_bgm_player)

	for _i in range(8):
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

	muted = bool(SaveManager.meta.get("muted", false))
	_apply_mute()


func _preload_stream(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		_streams[key] = load(path)


func play_bgm(key: String = "bgm_workshop") -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _streams.get(key, null)
	if stream == null or _bgm_player.stream == stream and _bgm_player.playing:
		return
	_bgm_player.stream = stream
	_bgm_player.play()


func play_sfx(key: String, pitch: float = 1.0) -> void:
	if muted or DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _streams.get(key, null)
	if stream == null:
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = stream
	p.pitch_scale = pitch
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
