extends Node
## Ajustes del jugador, guardados en `user://settings.cfg` y aplicados al arrancar.
## Las pantallas de opciones leen y escriben aquí; nada más toca ProjectSettings en partida.

signal changed

const PATH: String = "user://settings.cfg"

## Las pruebas automáticas cambian opciones, pero no deben pisar las del jugador.
var _testing: bool = OS.get_cmdline_args().has("res://tools/playtest.gd") or DisplayServer.get_name() == "headless"

## Volúmenes lineales 0..1.
var master_volume: float = 0.8
var sfx_volume: float = 0.9
var music_volume: float = 0.6
var fullscreen: bool = true
## Multiplicador de la ventana sobre 640x360 (2 = 1280x720, 3 = 1920x1080).
var window_scale: int = 2
var eight_direction: bool = false
var screen_shake: bool = true
var particles: bool = true
var show_fps: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply()


## F11 o Alt+Intro cambian entre ventana y pantalla completa en cualquier momento.
func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		fullscreen = not fullscreen
		apply()
		get_viewport().set_input_as_handled()


func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master", master_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	music_volume = float(cfg.get_value("audio", "music", music_volume))
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	window_scale = int(cfg.get_value("video", "window_scale", window_scale))
	eight_direction = bool(cfg.get_value("game", "eight_direction", eight_direction))
	screen_shake = bool(cfg.get_value("game", "screen_shake", screen_shake))
	particles = bool(cfg.get_value("video", "particles", particles))
	show_fps = bool(cfg.get_value("video", "show_fps", show_fps))


func save_settings() -> void:
	if _testing:
		return
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "window_scale", window_scale)
	cfg.set_value("video", "particles", particles)
	cfg.set_value("video", "show_fps", show_fps)
	cfg.set_value("game", "eight_direction", eight_direction)
	cfg.set_value("game", "screen_shake", screen_shake)
	cfg.save(PATH)


## Aplica todo y guarda.
func apply() -> void:
	_set_bus("Master", master_volume)
	_set_bus("SFX", sfx_volume)
	_set_bus("Music", music_volume)
	Game.eight_direction_shooting = eight_direction
	Fx.enabled = particles
	_apply_window()
	save_settings()
	changed.emit()


func _set_bus(bus_name: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)


func _apply_window() -> void:
	# Sin ventana real (pruebas headless) no hay nada que cambiar.
	if DisplayServer.get_name() == "headless":
		return
	# En pantalla completa se escala sin redondear para llenar pantallas que no son
	# múltiplo de 640x360 (p. ej. 16:10 del portátil); en ventana, escala entera nítida.
	var root: Window = get_tree().root
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL if fullscreen else Window.CONTENT_SCALE_STRETCH_INTEGER
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var screen: Vector2i = DisplayServer.screen_get_usable_rect().size
	# Se limita al tamaño de la pantalla actual sin tocar el valor guardado.
	var size: Vector2i = Vector2i(640, 360) * clampi(window_scale, 1, max_window_scale())
	if DisplayServer.window_get_size() != size:
		DisplayServer.window_set_size(size)
		var origin: Vector2i = DisplayServer.screen_get_usable_rect().position
		DisplayServer.window_set_position(origin + (screen - size) / 2)


func max_window_scale() -> int:
	if DisplayServer.get_name() == "headless":
		return 4
	var screen: Vector2i = DisplayServer.screen_get_usable_rect().size
	return maxi(1, mini(screen.x / 640, screen.y / 360))
