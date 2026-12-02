extends Node
## Música con fundido cruzado entre dos reproductores en el bus "Music".
## Pistas en `res://audio/music/` (CC0, ver `CREDITS.md`).

const FADE: float = 1.2
const TRACKS: Dictionary = {
	&"title": "res://audio/music/title.ogg",
	&"floor_a": "res://audio/music/floor_a.ogg",
	&"floor_b": "res://audio/music/floor_b.ogg",
	&"boss": "res://audio/music/boss.ogg",
	&"ambient": "res://audio/music/ambient.ogg",
}
## Volumen base de cada pista (dB) para igualarlas.
const GAIN: Dictionary = {&"title": -2.0, &"floor_a": -9.0, &"floor_b": -9.0, &"boss": -8.0, &"ambient": -3.0}

var current: StringName = &""
var _players: Array[AudioStreamPlayer] = []
var _active: int = 0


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


func play_track(track: StringName) -> void:
	if track == current or not TRACKS.has(track):
		return
	current = track
	var stream: AudioStream = load(TRACKS[track])
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	var old: AudioStreamPlayer = _players[_active]
	_active = 1 - _active
	var new: AudioStreamPlayer = _players[_active]
	new.stream = stream
	new.volume_db = -40.0
	new.play()
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(new, "volume_db", float(GAIN.get(track, -6.0)), FADE)
	if old.playing:
		tw.tween_property(old, "volume_db", -60.0, FADE)
		tw.chain().tween_callback(old.stop)


## Pista de la planta: alterna dos temas para que cada bodega suene distinta.
func play_floor(floor_number: int) -> void:
	play_track(&"floor_a" if floor_number % 2 == 1 else &"floor_b")


func stop(fade: float = FADE) -> void:
	current = &""
	for p: AudioStreamPlayer in _players:
		if p.playing:
			var tw: Tween = create_tween()
			tw.tween_property(p, "volume_db", -60.0, fade)
			tw.tween_callback(p.stop)
