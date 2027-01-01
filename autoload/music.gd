extends Node
## Música con fundido cruzado entre dos reproductores en el bus "Music".
## Pistas en `res://audio/music/` (CC0, ver `CREDITS.md`): una por planta, dos de jefe (las
## dos primeras plantas y las dos hondas) y una de victoria.
## Los fundidos van en amplitud con curva de potencia constante (sin bache a mitad del cruce) y
## la pista de la planta sigue por donde iba al volver de la pelea con el jefe.

const FADE: float = 1.2
## Fundido más lento al salir de un combate de jefe (la planta vuelve con calma).
const FADE_AFTER_BOSS: float = 2.4
## Fundido de entrada de la pista de jefe: rápido, la pelea empieza ya.
const FADE_BOSS: float = 0.6
const SILENT_DB: float = -60.0
const TRACKS: Dictionary = {
	&"title": "res://audio/music/title.ogg",
	&"floor_a": "res://audio/music/floor_a.ogg",
	&"floor_b": "res://audio/music/floor_b.ogg",
	&"floor_c": "res://audio/music/floor_c.ogg",
	&"floor_d": "res://audio/music/floor_d.ogg",
	&"boss": "res://audio/music/boss.ogg",
	&"boss_b": "res://audio/music/boss_b.ogg",
	&"ambient": "res://audio/music/ambient.ogg",
	&"victory": "res://audio/music/victory.ogg",
}
## Pista de cada planta (1..5); la 5, El Pozo, es solo ambiente.
const FLOOR_TRACKS: Array[StringName] = [&"floor_a", &"floor_b", &"floor_c", &"floor_d", &"ambient"]
## Las pistas que no se repiten en bucle.
const ONE_SHOT: Array[StringName] = [&"victory"]
## Volumen base de cada pista (dB) para igualarlas (las nuevas suenan unos 5 dB más fuerte).
const GAIN: Dictionary = {&"title": -2.0, &"floor_a": -9.0, &"floor_b": -9.0, &"floor_c": -14.0,
	&"floor_d": -14.0, &"boss": -8.0, &"boss_b": -13.0, &"ambient": -3.0, &"victory": -10.0}

var current: StringName = &""
var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
## Fundido en curso de cada reproductor (para cortarlo si llega otro cambio a medias).
var _tweens: Array[Tween] = [null, null]
## Por dónde iba cada pista de planta al dejarla (segundos), para retomarla.
var _resume_at: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Cerrar la ventana pasa por quit_game para soltar el audio antes de salir.
	get_tree().set_auto_accept_quit(false)
	for i: int in 2:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
	# Cada partida empieza sus pistas desde el principio.
	Events.run_started.connect(func(_s: int) -> void: _resume_at.clear())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func _exit_tree() -> void:
	for p: AudioStreamPlayer in _players:
		p.stop()
		p.stream = null


## Corta la música al instante (antes de salir del juego, para que el servidor de audio
## libere la reproducción a tiempo).
func hard_stop() -> void:
	current = &""
	for p: AudioStreamPlayer in _players:
		p.stop()
		p.stream = null


## Sale del juego limpiamente: corta el audio y espera un par de fotogramas.
func quit_game() -> void:
	hard_stop()
	Audio.stop_all()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()


## Cambia de pista con fundido cruzado. `fade` < 0 elige la duración según el cambio.
func play_track(track: StringName, fade: float = -1.0) -> void:
	# Los jefes piden "boss": cada pareja de plantas tiene su pista de jefe.
	if track == &"boss":
		track = boss_track(Game.floor_number)
	if track == current or not TRACKS.has(track):
		return
	if fade < 0.0:
		fade = fade_between(current, track)
	var previous: StringName = current
	current = track
	var stream: AudioStream = load(TRACKS[track])
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = not ONE_SHOT.has(track)
	var old_index: int = _active
	var old: AudioStreamPlayer = _players[old_index]
	if old.playing and FLOOR_TRACKS.has(previous):
		_resume_at[previous] = old.get_playback_position()
	_active = 1 - _active
	var new: AudioStreamPlayer = _players[_active]
	new.stream = stream
	new.volume_db = SILENT_DB
	new.play(float(_resume_at.get(track, 0.0)) if FLOOR_TRACKS.has(track) else 0.0)
	_fade(_active, SILENT_DB, float(GAIN.get(track, -6.0)), fade, false)
	if old.playing:
		_fade(old_index, old.volume_db, SILENT_DB, fade * 1.3, true)


## Pista de jefe de una planta: la primera para las dos primeras, la segunda para las hondas.
static func boss_track(floor_number: int) -> StringName:
	return &"boss" if floor_number <= 2 else &"boss_b"


## Pista de una planta (1..5).
static func floor_track(floor_number: int) -> StringName:
	return FLOOR_TRACKS[clampi(floor_number, 1, FLOOR_TRACKS.size()) - 1]


## Duración del fundido entre dos pistas: entrar a un jefe es rápido y salir, lento.
static func fade_between(from: StringName, to: StringName) -> float:
	if to == &"boss" or to == &"boss_b":
		return FADE_BOSS
	if from == &"boss" or from == &"boss_b":
		return FADE_AFTER_BOSS
	return FADE


## Volumen (dB) a una altura `t` (0..1) de un fundido entre `from_db` y `to_db`, con curva de
## potencia constante: a mitad del cruce las dos pistas suman lo mismo que una entera.
static func fade_db(from_db: float, to_db: float, t: float) -> float:
	var a: float = db_to_linear(from_db)
	var b: float = db_to_linear(to_db)
	var x: float = clampf(t, 0.0, 1.0) * PI * 0.5
	# Entrada: sube como un seno; salida: baja como un coseno.
	var k: float = sin(x) if b > a else 1.0 - cos(x)
	return linear_to_db(maxf(lerpf(a, b, k), 0.00001))


func _fade(index: int, from_db: float, to_db: float, time: float, stop_after: bool) -> void:
	if _tweens[index] != null and _tweens[index].is_valid():
		_tweens[index].kill()
	var p: AudioStreamPlayer = _players[index]
	var tw: Tween = create_tween()
	tw.tween_method(func(t: float) -> void: p.volume_db = fade_db(from_db, to_db, t), 0.0, 1.0, maxf(time, 0.01))
	if stop_after:
		tw.tween_callback(p.stop)
	_tweens[index] = tw


## Pista de la planta: cada bodega suena distinta.
func play_floor(floor_number: int) -> void:
	play_track(floor_track(floor_number))


## Fanfarria de victoria (no se repite).
func play_victory() -> void:
	play_track(&"victory", 1.0)


func stop(fade: float = FADE) -> void:
	current = &""
	for i: int in _players.size():
		if _players[i].playing:
			_fade(i, _players[i].volume_db, SILENT_DB, fade, true)
