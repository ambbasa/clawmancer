class_name AudioSynth
extends Node

var muted := false
var _player: AudioStreamPlayer
var _pb: AudioStreamGeneratorPlayback
var _phase := 0.0
var _freq := 440.0
var _env := 0.0
var _decay := 8.0

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.12
	_player.stream = gen
	add_child(_player)
	_player.play()
	_pb = _player.get_stream_playback()

func play_tone(freq: float, decay_rate: float = 10.0) -> void:
	if muted:
		return
	_freq = freq * randf_range(0.97, 1.03)
	_env = 0.25
	_decay = decay_rate

func sfx_pop() -> void: play_tone(520.0, 14.0)
func sfx_coin() -> void: play_tone(988.0, 12.0)
func sfx_shake() -> void: play_tone(120.0, 7.0)
func sfx_fail() -> void: play_tone(185.0, 6.0)
func sfx_merge() -> void: play_tone(660.0, 6.5)

func _process(delta: float) -> void:
	if _pb == null:
		return
	var frames := _pb.get_frames_available()
	var rate := 22050.0
	for _i in range(frames):
		var s := sin(_phase * TAU) * _env
		_pb.push_frame(Vector2(s, s))
		_phase = fmod(_phase + _freq / rate, 1.0)
		_env = maxf(0.0, _env - _decay * (1.0 / rate))
