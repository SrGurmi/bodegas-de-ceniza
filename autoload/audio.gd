extends Node
## Sonido sintetizado. Los efectos se generan como AudioStreamWAV en tiempo de carga.
## Se amplía en el hito 7; por ahora solo registra y reproduce efectos sencillos.

const SAMPLE_RATE: int = 22050
const MAX_PLAYERS: int = 12

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	for i: int in MAX_PLAYERS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_build_sounds()


func _exit_tree() -> void:
	# Parar las reproducciones en curso evita instancias huérfanas al cerrar.
	for p: AudioStreamPlayer in _players:
		p.stop()
		p.stream = null


func play(sound_name: StringName, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if not _streams.has(sound_name):
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % MAX_PLAYERS
	p.stream = _streams[sound_name]
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()


func _build_sounds() -> void:
	_streams[&"shoot"] = _synth(0.08, func(t: float, p: float) -> float:
		return sin(TAU * (700.0 - 500.0 * p) * t) * (1.0 - p) * 0.5)
	_streams[&"hit"] = _synth(0.06, func(t: float, p: float) -> float:
		return (_noise(t) * 0.6 + sin(TAU * 200.0 * t) * 0.4) * (1.0 - p))
	_streams[&"hurt"] = _synth(0.25, func(t: float, p: float) -> float:
		return sin(TAU * (220.0 - 120.0 * p) * t) * (1.0 - p) * 0.8)
	_streams[&"enemy_die"] = _synth(0.2, func(t: float, p: float) -> float:
		return _noise(t) * (1.0 - p) * (1.0 - p) * 0.7)
	_streams[&"pickup"] = _synth(0.15, func(t: float, p: float) -> float:
		var f: float = 600.0 if p < 0.5 else 900.0
		return sin(TAU * f * t) * (1.0 - p) * 0.5)
	_streams[&"door"] = _synth(0.2, func(t: float, p: float) -> float:
		return sin(TAU * (120.0 + 60.0 * p) * t) * (1.0 - p) * 0.6)
	_streams[&"explosion"] = _synth(0.45, func(t: float, p: float) -> float:
		return (_noise(t) * 0.7 + sin(TAU * 60.0 * t) * 0.5) * (1.0 - p) * (1.0 - p))
	_streams[&"item"] = _synth(0.5, func(t: float, p: float) -> float:
		var step: int = int(p * 4.0)
		var f: float = [440.0, 554.0, 659.0, 880.0][step]
		return sin(TAU * f * t) * 0.5 * (1.0 - fmod(p * 4.0, 1.0) * 0.5))
	_streams[&"rock_break"] = _synth(0.15, func(t: float, p: float) -> float:
		return _noise(t) * (1.0 - p) * 0.5)


## Genera un AudioStreamWAV de `duration` segundos. `generator(t, progress)` devuelve [-1, 1].
func _synth(duration: float, generator: Callable) -> AudioStreamWAV:
	var frames: int = int(duration * SAMPLE_RATE)
	var data: PackedByteArray = PackedByteArray()
	data.resize(frames * 2)
	for i: int in frames:
		var t: float = float(i) / SAMPLE_RATE
		var p: float = float(i) / frames
		var v: float = clampf(generator.call(t, p), -1.0, 1.0)
		var s: int = int(v * 32767.0)
		data.encode_s16(i * 2, s)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


## Ruido determinista barato (hash del tiempo), suficiente para percusión.
func _noise(t: float) -> float:
	var x: float = sin(t * 12345.678) * 43758.5453
	return (x - floor(x)) * 2.0 - 1.0
