extends Node
## Efectos de sonido cargados desde `res://audio/sfx/` (todos CC0, ver `audio/CREDITS.md`).
## Cada nombre puede tener varias variantes; `play` elige una al azar para evitar repetición.

const SFX_DIR: String = "res://audio/sfx/"
const MAX_PLAYERS: int = 16

## nombre lógico -> archivos (sin carpeta). Varias entradas = variantes aleatorias.
const SOUNDS: Dictionary = {
	&"shoot": ["shoot_1.ogg", "shoot_2.ogg"],
	&"hit": ["hit_1.wav", "hit_2.wav", "hit_3.wav"],
	&"hurt": ["hurt_1.wav", "hurt_2.wav"],
	&"player_die": ["player_die.wav"],
	&"enemy_die": ["enemy_die_1.wav", "enemy_die_2.wav", "enemy_die_3.wav"],
	&"enemy_shoot": ["enemy_shoot_1.wav", "enemy_shoot_2.wav"],
	&"pickup": ["pickup.wav"],
	&"coin": ["coin_1.wav"],
	&"coin_big": ["coin_big.wav"],
	&"heart": ["heart.wav"],
	&"key": ["key.wav"],
	&"bomb_pickup": ["bomb_pickup.wav"],
	&"unlock": ["unlock.ogg"],
	&"chest_open": ["chest_open.ogg"],
	&"door_open": ["door_open.ogg"],
	&"door_close": ["door_close.ogg"],
	&"room_enter": ["room_enter.wav"],
	&"explosion": ["explosion_1.wav", "explosion_2.wav"],
	&"item": ["item.wav"],
	&"rock_break": ["rock_break_1.wav", "rock_break_2.wav"],
	&"menu_move": ["menu_move.wav"],
	&"menu_select": ["menu_select.wav"],
	&"pause_in": ["pause_in.wav"],
	&"pause_out": ["pause_out.wav"],
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i: int in MAX_PLAYERS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "SFX"
		# Los sonidos de menú deben oírse con el juego en pausa.
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players.append(p)
	for sound_name: StringName in SOUNDS:
		var variants: Array[AudioStream] = []
		for file: String in SOUNDS[sound_name]:
			var stream: AudioStream = load(SFX_DIR + file) as AudioStream
			if stream == null:
				push_warning("Audio: no se pudo cargar %s" % file)
				continue
			variants.append(stream)
		_streams[sound_name] = variants


func _exit_tree() -> void:
	# Parar las reproducciones en curso evita instancias huérfanas al cerrar.
	for p: AudioStreamPlayer in _players:
		p.stop()
		p.stream = null


func stop_all() -> void:
	for p: AudioStreamPlayer in _players:
		p.stop()
		p.stream = null


func has_sound(sound_name: StringName) -> bool:
	return _streams.has(sound_name) and not (_streams[sound_name] as Array).is_empty()


func play(sound_name: StringName, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if not has_sound(sound_name):
		return
	var variants: Array = _streams[sound_name]
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % MAX_PLAYERS
	p.stream = variants[_rng.randi() % variants.size()]
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()
