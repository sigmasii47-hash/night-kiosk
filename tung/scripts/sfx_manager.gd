extends Node

const MIX_RATE: float = 22050.0
const BUFFER_LENGTH: float = 0.5

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _hum_enabled: bool = false
var _hum_phase: float = 0.0
var _voices: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_player = AudioStreamPlayer.new()
	var generator: AudioStreamGenerator = AudioStreamGenerator.new()
	generator.mix_rate = MIX_RATE
	generator.buffer_length = BUFFER_LENGTH
	_player.stream = generator
	_player.volume_db = -6.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func _exit_tree() -> void:
	_hum_enabled = false
	_playback = null
	if _player != null:
		_player.stop()
		_player.stream = null


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames_available: int = _playback.get_frames_available()
	if frames_available <= 0:
		return

	var dt: float = 1.0 / MIX_RATE
	for _i: int in range(frames_available):
		var sample: float = 0.0
		if _hum_enabled:
			_hum_phase = fmod(_hum_phase + 100.0 * dt, 1.0)
			var hum: float = sin(_hum_phase * TAU) * 0.016 + sin(_hum_phase * 2.0 * TAU) * 0.006
			sample += hum

		var idx: int = _voices.size() - 1
		while idx >= 0:
			var v: Dictionary = _voices[idx]
			var t: float = float(v["time"])
			var dur: float = float(v["duration"])
			if t >= dur:
				_voices.remove_at(idx)
				idx -= 1
				continue
			sample += _sample_voice(v, t, dur, dt)
			v["time"] = t + dt
			idx -= 1

		sample = clampf(sample, -0.95, 0.95)
		_playback.push_frame(Vector2(sample, sample))


func _sample_voice(v: Dictionary, t: float, dur: float, dt: float) -> float:
	var kind: String = String(v["type"])
	var phase: float = float(v["phase"])
	match kind:
		"bell":
			var env: float = exp(-9.0 * t)
			phase = fmod(phase + 920.0 * dt, 1.0)
			v["phase"] = phase
			var tone: float = sin(phase * TAU) + 0.35 * sin(phase * 2.0 * TAU)
			return tone * env * 0.28
		"paper":
			var env: float = sin(PI * (t / dur))
			var white: float = _rng.randf_range(-1.0, 1.0)
			var lp: float = float(v["lp"])
			lp = lerpf(lp, white, 0.25)
			v["lp"] = lp
			var hp: float = white - lp
			return clampf(hp * 0.35, -0.4, 0.4) * env
		"cash":
			var freq: float = 587.33 if t < 0.09 else 987.77
			var local_t: float = t if t < 0.09 else (t - 0.09)
			var env: float = exp(-12.0 * local_t)
			phase = fmod(phase + freq * dt, 1.0)
			v["phase"] = phase
			var tone: float = sin(phase * TAU) + 0.25 * sin(phase * 3.0 * TAU)
			return tone * env * 0.28
		"buzzer":
			var fade: float = minf(1.0, t / 0.02) * minf(1.0, (dur - t) / 0.04)
			phase = fmod(phase + 135.0 * dt, 1.0)
			v["phase"] = phase
			var square: float = 1.0 if phase < 0.5 else -1.0
			var saw: float = 2.0 * phase - 1.0
			return (0.55 * saw + 0.45 * square) * fade * 0.20
	return 0.0


func play_bell() -> void:
	_voices.append({
		"type": "bell",
		"time": 0.0,
		"duration": 0.45,
		"phase": 0.0,
		"lp": 0.0,
	})


func play_paper() -> void:
	_voices.append({
		"type": "paper",
		"time": 0.0,
		"duration": 0.16,
		"phase": 0.0,
		"lp": 0.0,
	})


func play_cash() -> void:
	_voices.append({
		"type": "cash",
		"time": 0.0,
		"duration": 0.28,
		"phase": 0.0,
		"lp": 0.0,
	})


func play_buzzer() -> void:
	_voices.append({
		"type": "buzzer",
		"time": 0.0,
		"duration": 0.40,
		"phase": 0.0,
		"lp": 0.0,
	})


func start_lamp_hum() -> void:
	_hum_enabled = true


func stop_lamp_hum() -> void:
	_hum_enabled = false
