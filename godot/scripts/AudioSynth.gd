class_name AudioSynth
extends Node

const SAMPLE_RATE := 22050.0
const WEB_SAMPLE_RATE := 11025.0
const MAX_VOICES := 8
const WEB_MAX_VOICES := 4

var _is_web := false
var _sample_rate := SAMPLE_RATE
var _max_voices := MAX_VOICES
var muted := false
var bgm_volume := 0.85
var sfx_volume := 0.85
var _player: AudioStreamPlayer
var _pb: AudioStreamGeneratorPlayback
var _bgm_player: AudioStreamPlayer
var _bgm_boss_player: AudioStreamPlayer
var _bgm_started := false
var _boss_bgm_active := false
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_samples: Dictionary = {}
var _sfx_rr := 0

var _voices: Array[Dictionary] = []
var _impact_cd := 0.0
var _hit_cd := 0.0
var _melody_queue: Array[Dictionary] = []
var _melody_timer := 0.0
var _gen_idle_t := 0.0
var _motor_move := 0.0
var _motor_winch := 0.0
var _motor_carrying := false
var _motor_phase_xy := 0.0
var _motor_phase_w := 0.0
var _motor_lfo := 0.0

func _ready() -> void:
	_is_web = OS.has_feature("web")
	_sample_rate = WEB_SAMPLE_RATE if _is_web else SAMPLE_RATE
	_max_voices = WEB_MAX_VOICES if _is_web else MAX_VOICES
	_player = AudioStreamPlayer.new()
	_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = _sample_rate
	gen.buffer_length = 0.05 if _is_web else 0.08
	_player.stream = gen
	add_child(_player)
	_player.play()
	_pb = _player.get_stream_playback()
	_player.stream_paused = true

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_apply_bgm_volume()
	var bgm_path := "res://assets/audio/bgm_workshop.ogg"
	if ResourceLoader.exists(bgm_path):
		var st := ResourceLoader.load(bgm_path) as AudioStream
		if st != null:
			if st is AudioStreamOggVorbis:
				(st as AudioStreamOggVorbis).loop = true
			_bgm_player.stream = st
	add_child(_bgm_player)

	_bgm_boss_player = AudioStreamPlayer.new()
	_bgm_boss_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	var boss_bgm_path := "res://assets/audio/bgm_boss.ogg"
	if ResourceLoader.exists(boss_bgm_path):
		var bst := ResourceLoader.load(boss_bgm_path) as AudioStream
		if bst != null:
			if bst is AudioStreamOggVorbis:
				(bst as AudioStreamOggVorbis).loop = true
			_bgm_boss_player.stream = bst
	add_child(_bgm_boss_player)

	for _i in range(4):
		var sp := AudioStreamPlayer.new()
		add_child(sp)
		_sfx_players.append(sp)
	for sfx_key in ["clamp", "paper_hit", "crit_slash", "jackpot"]:
		var spath := "res://assets/audio/sfx_%s.wav" % sfx_key
		if ResourceLoader.exists(spath):
			var sst := ResourceLoader.load(spath) as AudioStream
			if sst != null:
				_sfx_samples[sfx_key] = sst
	_apply_bgm_volume()

func _apply_bgm_volume() -> void:
	var lin := clampf(bgm_volume, 0.0, 1.0) * 0.42
	var db := -80.0 if (muted or lin <= 0.001) else linear_to_db(lin)
	if _bgm_player != null:
		_bgm_player.volume_db = db
		_bgm_player.stream_paused = muted or _boss_bgm_active
	if _bgm_boss_player != null:
		_bgm_boss_player.volume_db = db
		_bgm_boss_player.stream_paused = muted or (not _boss_bgm_active)

func set_boss_bgm(active: bool) -> void:
	if _boss_bgm_active == active:
		return
	_boss_bgm_active = active
	if _boss_bgm_active and _bgm_boss_player != null and _bgm_boss_player.stream != null:
		if not _bgm_boss_player.playing and not muted:
			_bgm_boss_player.play()
	_apply_bgm_volume()

func _play_sample(key: String, pitch_min: float = 0.96, pitch_max: float = 1.05, gain_db: float = -4.0) -> bool:
	if muted or sfx_volume <= 0.001 or not _sfx_samples.has(key) or _sfx_players.is_empty():
		return false
	var p: AudioStreamPlayer = _sfx_players[_sfx_rr % _sfx_players.size()]
	_sfx_rr += 1
	p.stream = _sfx_samples[key]
	p.pitch_scale = randf_range(pitch_min, pitch_max)
	p.volume_db = linear_to_db(maxf(0.001, sfx_volume)) + gain_db
	p.play()
	return true

func set_muted(v: bool) -> void:
	if muted == v:
		return
	muted = v
	_apply_bgm_volume()
	if not muted and not _bgm_started:
		ensure_bgm_started()

func set_volumes(bgm_v: float, sfx_v: float) -> void:
	bgm_volume = clampf(bgm_v, 0.0, 1.0)
	sfx_volume = clampf(sfx_v, 0.0, 1.0)
	_apply_bgm_volume()

func is_bgm_started() -> bool:
	return _bgm_started

func ensure_bgm_started() -> void:
	if _bgm_started or muted:
		return
	if _boss_bgm_active:
		if _bgm_boss_player != null and _bgm_boss_player.stream != null:
			_bgm_boss_player.stream_paused = false
			if not _bgm_boss_player.playing:
				_bgm_boss_player.play()
			_bgm_started = true
		return
	if _bgm_player == null or _bgm_player.stream == null:
		return
	_bgm_player.stream_paused = false
	if not _bgm_player.playing:
		_bgm_player.play()
	_bgm_started = true

func set_motor_state(move_ratio: float, winch_ratio: float, carrying: bool = false) -> void:
	_motor_move = clampf(move_ratio, 0.0, 1.0)
	_motor_winch = clampf(winch_ratio, 0.0, 1.0)
	_motor_carrying = carrying
	if not muted and sfx_volume > 0.001 and (_motor_move > 0.03 or _motor_winch > 0.03):
		_gen_idle_t = 0.18
		if _player != null and _player.stream_paused:
			_player.stream_paused = false

func _spawn_voice(wave: String, freq: float, end_freq: float, env: float, decay: float) -> void:
	if muted or sfx_volume <= 0.001:
		return
	_gen_idle_t = 0.22
	if _player != null and _player.stream_paused:
		_player.stream_paused = false
	if _voices.size() >= _max_voices:
		_voices.remove_at(0)
	_voices.append({
		"wave": wave,
		"freq": freq * randf_range(0.99, 1.01),
		"end_freq": end_freq,
		"phase": 0.0,
		"env": env * sfx_volume,
		"decay": decay
	})

func sfx_pop() -> void:
	_spawn_voice("sine", 540.0, 760.0, 0.20, 14.0)

func sfx_coin() -> void:
	_spawn_voice("triangle", 988.0, 1318.0, 0.18, 13.0)
	_spawn_voice("sine", 1976.0, 2637.0, 0.07, 16.0)

func sfx_shake() -> void:
	_spawn_voice("sine", 190.0, 110.0, 0.22, 8.5)
	_spawn_voice("triangle", 285.0, 165.0, 0.10, 10.0)

func sfx_fail() -> void:
	_spawn_voice("triangle", 330.0, 220.0, 0.18, 7.5)

func sfx_merge() -> void:
	_spawn_voice("triangle", 523.25, 783.99, 0.19, 7.0)
	_spawn_voice("sine", 1046.50, 1567.98, 0.11, 8.0)

func sfx_merge_3star() -> void:
	if muted:
		return
	_play_sample("jackpot", 0.99, 1.02, -3.5)
	_spawn_voice("sine", 261.63, 523.25, 0.22, 4.5)
	_melody_queue = [
		{"delay": 0.00, "freq": 523.25},
		{"delay": 0.055, "freq": 659.25},
		{"delay": 0.11, "freq": 783.99},
		{"delay": 0.165, "freq": 1046.50},
		{"delay": 0.23, "freq": 1318.51},
		{"delay": 0.30, "freq": 1567.98},
	]
	_melody_timer = 0.0

func sfx_hit(heavy: bool = false) -> void:
	if muted or _hit_cd > 0.0:
		return
	_hit_cd = 0.045
	if _play_sample("paper_hit", 0.86 if heavy else 0.98, 0.96 if heavy else 1.12, -5.0 if heavy else -8.5):
		return
	if heavy:
		_spawn_voice("sine", 210.0, 82.0, 0.22, 16.0)
		_spawn_voice("triangle", 620.0, 280.0, 0.14, 22.0)
	else:
		_spawn_voice("triangle", 460.0, 220.0, 0.12, 26.0)
		_spawn_voice("sine", 290.0, 140.0, 0.10, 22.0)

func sfx_crit() -> void:
	if muted:
		return
	if _play_sample("crit_slash", 0.96, 1.06, -4.5):
		return
	_spawn_voice("triangle", 880.0, 1320.0, 0.18, 15.0)
	_spawn_voice("sine", 240.0, 95.0, 0.22, 14.0)

func sfx_enemy_die() -> void:
	if muted:
		return
	_spawn_voice("sine", 420.0, 840.0, 0.14, 18.0)
	_spawn_voice("triangle", 640.0, 320.0, 0.08, 16.0)

func sfx_tell_warning() -> void:
	if muted:
		return
	_spawn_voice("triangle", 740.0, 988.0, 0.15, 11.0)
	_spawn_voice("sine", 370.0, 494.0, 0.11, 10.0)

func sfx_skill(skill_id: String) -> void:
	if muted:
		return
	match skill_id:
		"taunt":
			_spawn_voice("sine", 260.0, 420.0, 0.18, 10.0)
		"shield":
			_spawn_voice("sine", 587.33, 880.0, 0.16, 12.0)
			_spawn_voice("triangle", 1174.66, 1318.51, 0.08, 14.0)
		"buff":
			_spawn_voice("triangle", 659.25, 987.77, 0.15, 10.0)
			_spawn_voice("sine", 1318.51, 1567.98, 0.08, 11.0)
		"aoe":
			_spawn_voice("sine", 180.0, 68.0, 0.24, 9.0)
			_spawn_voice("triangle", 480.0, 160.0, 0.14, 12.0)
		"triple", "pierce":
			_spawn_voice("triangle", 920.0, 520.0, 0.13, 24.0)
		"knockback", "reflect":
			_spawn_voice("triangle", 740.0, 1180.0, 0.15, 18.0)
			_spawn_voice("sine", 320.0, 160.0, 0.14, 16.0)
		_:
			_spawn_voice("sine", 520.0, 740.0, 0.13, 16.0)

func sfx_joystick_click() -> void:
	_spawn_voice("sine", 780.0, 620.0, 0.08, 36.0)

func sfx_solenoid_clamp() -> void:
	if _play_sample("clamp", 0.96, 1.05, -4.5):
		return
	_spawn_voice("sine", 420.0, 640.0, 0.17, 18.0)
	_spawn_voice("triangle", 840.0, 960.0, 0.07, 22.0)

func sfx_vr2_drop() -> void:
	# Authentic arcade solenoid relay click (VR1 -> VR2 voltage drop)
	_spawn_voice("triangle", 1520.0, 680.0, 0.13, 46.0)
	_spawn_voice("sine", 420.0, 260.0, 0.09, 26.0)

func sfx_claw_open() -> void:
	_spawn_voice("triangle", 520.0, 340.0, 0.09, 24.0)
	_spawn_voice("sine", 880.0, 620.0, 0.05, 30.0)

func sfx_chute_ir_beep() -> void:
	# Arcade optical IR beam break double-chime
	_spawn_voice("sine", 1318.5, 1760.0, 0.14, 18.0)
	_spawn_voice("triangle", 2637.0, 2637.0, 0.05, 22.0)

func sfx_ceiling_thud(intensity: float = 1.0) -> void:
	var amp := clampf(0.11 + 0.10 * intensity, 0.09, 0.21)
	_spawn_voice("sine", 240.0, 130.0, amp, 14.0)

func sfx_impact(mat_kind: String, strength: float = 1.0) -> void:
	if muted or _impact_cd > 0.0:
		return
	_impact_cd = 0.08
	var s := clampf(strength, 0.25, 1.2)
	match mat_kind:
		"plush":
			_spawn_voice("sine", 220.0, 150.0, 0.08 * s, 18.0)
		"can":
			_spawn_voice("triangle", 1180.0, 880.0, 0.10 * s, 18.0)
		"rock":
			_spawn_voice("sine", 180.0, 105.0, 0.13 * s, 14.0)
		"capsule":
			_spawn_voice("sine", 780.0, 940.0, 0.10 * s, 20.0)
		"duck":
			_spawn_voice("sine", 540.0, 760.0, 0.12 * s, 14.0)
			_spawn_voice("triangle", 1080.0, 1320.0, 0.05 * s, 16.0)
		_:
			_spawn_voice("sine", 340.0, 230.0, 0.10 * s, 18.0)

func sfx_chute_melody() -> void:
	if muted:
		return
	_melody_queue = [
		{"delay": 0.00, "freq": 523.25},
		{"delay": 0.065, "freq": 659.25},
		{"delay": 0.13, "freq": 783.99},
		{"delay": 0.195, "freq": 1046.50},
	]
	_melody_timer = 0.0

func sfx_countdown_tick(urgent: bool = false) -> void:
	var f := 1046.5 if urgent else 880.0
	_spawn_voice("sine", f, f * 0.96, 0.11, 22.0)

func sfx_tilt_alarm() -> void:
	_spawn_voice("triangle", 587.33, 440.0, 0.17, 7.0)
	_spawn_voice("sine", 880.0, 659.25, 0.10, 7.5)

func _osc(wave: String, phase: float) -> float:
	if wave == "triangle":
		return 1.0 - 4.0 * absf(phase - 0.5)
	return sin(phase * TAU)

func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.0001)
	if _impact_cd > 0.0:
		_impact_cd = maxf(0.0, _impact_cd - real_dt)
	if _hit_cd > 0.0:
		_hit_cd = maxf(0.0, _hit_cd - real_dt)

	if not _melody_queue.is_empty():
		_melody_timer += real_dt
		while not _melody_queue.is_empty() and _melody_timer >= float(_melody_queue[0]["delay"]):
			var note: Dictionary = _melody_queue.pop_front()
			var nf := float(note["freq"])
			_spawn_voice("sine", nf, nf * 1.01, 0.16, 11.0)
			_spawn_voice("triangle", nf * 2.0, nf * 2.0, 0.05, 14.0)

	# Skip continuous per-sample GDScript motor hum on single-threaded WASM to avoid main-thread stalls.
	var motor_active := (not _is_web) and (_motor_move > 0.03 or _motor_winch > 0.03) and not muted and sfx_volume > 0.001
	if _voices.is_empty() and _melody_queue.is_empty() and not motor_active:
		if _gen_idle_t > 0.0:
			_gen_idle_t = maxf(0.0, _gen_idle_t - real_dt)
		else:
			if _player != null and not _player.stream_paused:
				_player.stream_paused = true
			return

	if _pb == null:
		return
	var frames := _pb.get_frames_available()
	if frames <= 0:
		return
	if _is_web and frames > 256:
		frames = 256

	var dt := 1.0 / _sample_rate
	for _i in range(frames):
		var mix := 0.0
		if not muted:
			for vi in range(_voices.size() - 1, -1, -1):
				var v: Dictionary = _voices[vi]
				var env := float(v["env"])
				if env <= 0.002:
					_voices.remove_at(vi)
					continue
				var freq := lerpf(float(v["freq"]), float(v["end_freq"]), minf(1.0, dt * 16.0))
				v["freq"] = freq
				var ph := fmod(float(v["phase"]) + freq * dt, 1.0)
				v["phase"] = ph
				mix += _osc(v["wave"], ph) * env
				v["env"] = maxf(0.0, env - float(v["decay"]) * dt)
			if motor_active and _motor_move > 0.03:
				_motor_lfo = fmod(_motor_lfo + 26.0 * dt, 1.0)
				var xy_f := lerpf(118.0, 154.0, _motor_move)
				_motor_phase_xy = fmod(_motor_phase_xy + xy_f * dt, 1.0)
				var chatter := 0.78 + 0.22 * sin(_motor_lfo * TAU)
				mix += _osc("triangle", _motor_phase_xy) * (0.042 * _motor_move * sfx_volume * chatter)
			if motor_active and _motor_winch > 0.03:
				var w_f := (218.0 if _motor_carrying else 276.0) + _motor_winch * (42.0 if _motor_carrying else 24.0)
				_motor_phase_w = fmod(_motor_phase_w + w_f * dt, 1.0)
				mix += (_osc("sine", _motor_phase_w) * 0.65 + _osc("triangle", fmod(_motor_phase_w * 2.0, 1.0)) * 0.35) * (0.048 * _motor_winch * sfx_volume)

		mix = clampf(mix, -0.70, 0.70)
		_pb.push_frame(Vector2(mix, mix))

func _exit_tree() -> void:
	_pb = null
	if _player != null:
		_player.stop()
		_player.stream = null
	if _bgm_player != null:
		_bgm_player.stop()
	if _bgm_boss_player != null:
		_bgm_boss_player.stop()
