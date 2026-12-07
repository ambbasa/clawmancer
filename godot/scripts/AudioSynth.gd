class_name AudioSynth
extends Node

const SAMPLE_RATE := 22050.0
const MAX_VOICES := 6

var muted := false
var _player: AudioStreamPlayer
var _pb: AudioStreamGeneratorPlayback

var _voices: Array[Dictionary] = []
var _motor_move := 0.0
var _motor_winch := 0.0
var _motor_phase_x := 0.0
var _motor_phase_w := 0.0
var _noise_seed := 1337
var _impact_cd := 0.0
var _melody_queue: Array[Dictionary] = []
var _melody_timer := 0.0

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.08
	_player.stream = gen
	add_child(_player)
	_player.play()
	_pb = _player.get_stream_playback()

func set_motor_state(move_ratio: float, winch_ratio: float) -> void:
	_motor_move = clampf(move_ratio, 0.0, 1.0)
	_motor_winch = clampf(winch_ratio, 0.0, 1.0)

func _spawn_voice(wave: String, freq: float, end_freq: float, env: float, decay: float, noise_mix: float = 0.0) -> void:
	if muted:
		return
	if _voices.size() >= MAX_VOICES:
		_voices.remove_at(0)
	_voices.append({
		"wave": wave,
		"freq": freq * randf_range(0.985, 1.015),
		"end_freq": end_freq,
		"phase": 0.0,
		"env": env,
		"decay": decay,
		"noise": noise_mix
	})

func play_tone(freq: float, decay_rate: float = 10.0) -> void:
	_spawn_voice("sine", freq, freq, 0.24, decay_rate, 0.0)

func sfx_pop() -> void:
	_spawn_voice("sine", 520.0, 680.0, 0.22, 14.0, 0.05)

func sfx_coin() -> void:
	_spawn_voice("triangle", 988.0, 1318.0, 0.22, 12.0, 0.0)

func sfx_shake() -> void:
	_spawn_voice("triangle", 125.0, 65.0, 0.30, 6.5, 0.35)

func sfx_fail() -> void:
	_spawn_voice("saw", 210.0, 135.0, 0.20, 6.0, 0.05)

func sfx_merge() -> void:
	_spawn_voice("triangle", 523.0, 784.0, 0.22, 6.5, 0.0)
	_spawn_voice("sine", 784.0, 1046.0, 0.18, 5.5, 0.0)

func sfx_joystick_click() -> void:
	_spawn_voice("square", 1450.0, 700.0, 0.10, 48.0, 0.35)

func sfx_solenoid_clamp() -> void:
	_spawn_voice("square", 260.0, 90.0, 0.28, 24.0, 0.45)
	_spawn_voice("sine", 920.0, 380.0, 0.14, 28.0, 0.0)

func sfx_vr2_drop() -> void:
	_spawn_voice("square", 640.0, 310.0, 0.11, 36.0, 0.15)

func sfx_ceiling_thud(intensity: float = 1.0) -> void:
	var amp := clampf(0.14 + 0.22 * intensity, 0.10, 0.36)
	_spawn_voice("triangle", 135.0, 48.0, amp, 9.5, 0.45)

func sfx_impact(mat_kind: String, strength: float = 1.0) -> void:
	if muted or _impact_cd > 0.0:
		return
	_impact_cd = 0.06
	var s := clampf(strength, 0.2, 1.4)
	match mat_kind:
		"plush":
			_spawn_voice("sine", 160.0, 95.0, 0.09 * s, 18.0, 0.25)
		"can":
			_spawn_voice("triangle", 1120.0, 760.0, 0.15 * s, 16.0, 0.20)
		"rock":
			_spawn_voice("triangle", 145.0, 60.0, 0.20 * s, 14.0, 0.40)
		"capsule":
			_spawn_voice("sine", 680.0, 460.0, 0.13 * s, 22.0, 0.10)
		"duck":
			_spawn_voice("sine", 420.0, 560.0, 0.14 * s, 15.0, 0.10)
		_: # box / tag_hazard
			_spawn_voice("triangle", 260.0, 140.0, 0.13 * s, 20.0, 0.35)

func sfx_chute_melody() -> void:
	if muted:
		return
	_melody_queue = [
		{"delay": 0.00, "freq": 523.25},
		{"delay": 0.07, "freq": 659.25},
		{"delay": 0.14, "freq": 783.99},
		{"delay": 0.21, "freq": 1046.50},
	]
	_melody_timer = 0.0

func sfx_countdown_tick(urgent: bool = false) -> void:
	var f := 1180.0 if urgent else 880.0
	_spawn_voice("square", f, f * 0.92, 0.15, 22.0, 0.0)

func sfx_tilt_alarm() -> void:
	_spawn_voice("square", 440.0, 290.0, 0.24, 5.5, 0.10)
	_spawn_voice("saw", 310.0, 210.0, 0.18, 5.0, 0.0)

func _next_noise() -> float:
	_noise_seed = (_noise_seed * 1103515245 + 12345) & 0x7fffffff
	return (float(_noise_seed) / 1073741823.5) - 1.0

func _osc(wave: String, phase: float) -> float:
	match wave:
		"square":
			return 1.0 if phase < 0.5 else -1.0
		"triangle":
			return 1.0 - 4.0 * absf(phase - 0.5)
		"saw":
			return 2.0 * phase - 1.0
		_:
			return sin(phase * TAU)

func _process(delta: float) -> void:
	if _impact_cd > 0.0:
		_impact_cd = maxf(0.0, _impact_cd - delta)

	if not _melody_queue.is_empty():
		_melody_timer += delta
		while not _melody_queue.is_empty() and _melody_timer >= float(_melody_queue[0]["delay"]):
			var note: Dictionary = _melody_queue.pop_front()
			_spawn_voice("triangle", float(note["freq"]), float(note["freq"]) * 1.01, 0.20, 11.0, 0.0)

	if _pb == null:
		return
	var frames := _pb.get_frames_available()
	if frames <= 0:
		return

	var dt := 1.0 / SAMPLE_RATE
	for _i in range(frames):
		var mix := 0.0
		if not muted:
			if _motor_move > 0.02:
				var f_x := 115.0 + _motor_move * 95.0
				_motor_phase_x = fmod(_motor_phase_x + f_x * dt, 1.0)
				mix += _osc("triangle", _motor_phase_x) * (0.045 * _motor_move)
			if _motor_winch > 0.02:
				var f_w := 175.0 + _motor_winch * 130.0
				_motor_phase_w = fmod(_motor_phase_w + f_w * dt, 1.0)
				mix += _osc("saw", _motor_phase_w) * (0.032 * _motor_winch)

			for vi in range(_voices.size() - 1, -1, -1):
				var v: Dictionary = _voices[vi]
				var env := float(v["env"])
				if env <= 0.002:
					_voices.remove_at(vi)
					continue
				var freq := float(v["freq"])
				var end_f := float(v["end_freq"])
				freq = lerpf(freq, end_f, minf(1.0, dt * 16.0))
				v["freq"] = freq
				var ph := fmod(float(v["phase"]) + freq * dt, 1.0)
				v["phase"] = ph
				var nm := float(v["noise"])
				var sig := _osc(v["wave"], ph) * (1.0 - nm) + _next_noise() * nm
				mix += sig * env
				v["env"] = maxf(0.0, env - float(v["decay"]) * dt)

		mix = clampf(mix, -0.75, 0.75)
		_pb.push_frame(Vector2(mix, mix))
