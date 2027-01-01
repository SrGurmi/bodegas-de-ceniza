extends Node
## Ajustes del jugador, guardados en `user://settings.cfg` y aplicados al arrancar: audio, vídeo,
## idioma, accesibilidad, controles reasignados y ayudas ya vistas.
## Las pantallas de opciones leen y escriben aquí; nada más toca ProjectSettings en partida.

signal changed

const PATH: String = "user://settings.cfg"

## Las pruebas automáticas cambian opciones, pero no deben pisar las del jugador.
var _testing: bool = OS.get_cmdline_args().has("res://tools/playtest.gd") or DisplayServer.get_name() == "headless"
## Fichero de ajustes; las pruebas lo cambian a una ruta temporal para comprobar el guardado.
var path: String = PATH

## Volúmenes lineales 0..1.
var master_volume: float = 0.8
var sfx_volume: float = 0.9
var music_volume: float = 0.6
var fullscreen: bool = true
## Multiplicador de la ventana sobre 640x360 (2 = 1280x720, 3 = 1920x1080).
var window_scale: int = 2
var eight_direction: bool = false
var screen_shake: bool = true
## Micro pausa de unos fotogramas al matar o al recibir daño (da peso a los golpes).
var hit_stop: bool = true
var particles: bool = true
var show_fps: bool = false
## Idioma ("es", "en"); vacío = el del sistema.
var language: String = ""
## Disparos, puertas y recogibles se distinguen también por forma y contorno.
var colorblind: bool = false
## Multiplicador del texto del HUD (1 normal, 2 grande).
var hud_text_scale: int = 1
var reduce_flashes: bool = false
## Controles cambiados respecto a project.godot (ver InputBindings.to_dict).
var bindings: Dictionary = {}
## Ayudas de primera vez ya mostradas (ids como "active", "bomb").
var hints_seen: Array[String] = []
## Controles táctiles: 0 automático, 1 siempre, 2 nunca (ver TouchInput.Mode).
var touch_controls: int = 0
## Tamaño de los controles táctiles: 0 pequeño, 1 normal, 2 grande.
var touch_size: int = 1
## Opacidad de los controles táctiles (0..1).
var touch_opacity: float = 0.6
## Vibración breve en móvil al recibir daño y al soltar una bomba.
var vibration: bool = true
## El stick táctil de disparo se desvía un poco hacia el enemigo más cercano.
var aim_assist: bool = false
## Modo zurdo: el stick de disparo va a la izquierda y el de movimiento a la derecha.
var left_handed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	InputBindings.apply_dict(bindings)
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
	if cfg.load(path) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master", master_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	music_volume = float(cfg.get_value("audio", "music", music_volume))
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	window_scale = int(cfg.get_value("video", "window_scale", window_scale))
	eight_direction = bool(cfg.get_value("game", "eight_direction", eight_direction))
	screen_shake = bool(cfg.get_value("game", "screen_shake", screen_shake))
	hit_stop = bool(cfg.get_value("game", "hit_stop", hit_stop))
	particles = bool(cfg.get_value("video", "particles", particles))
	show_fps = bool(cfg.get_value("video", "show_fps", show_fps))
	language = str(cfg.get_value("game", "language", language))
	colorblind = bool(cfg.get_value("access", "colorblind", colorblind))
	hud_text_scale = clampi(int(cfg.get_value("access", "hud_text_scale", hud_text_scale)), 1, 2)
	reduce_flashes = bool(cfg.get_value("access", "reduce_flashes", reduce_flashes))
	var saved_bindings: Variant = cfg.get_value("controls", "bindings", {})
	bindings = saved_bindings if saved_bindings is Dictionary else {}
	touch_controls = clampi(int(cfg.get_value("touch", "mode", touch_controls)), 0, 2)
	touch_size = clampi(int(cfg.get_value("touch", "size", touch_size)), 0, 2)
	touch_opacity = clampf(float(cfg.get_value("touch", "opacity", touch_opacity)), 0.0, 1.0)
	vibration = bool(cfg.get_value("touch", "vibration", vibration))
	aim_assist = bool(cfg.get_value("touch", "aim_assist", aim_assist))
	left_handed = bool(cfg.get_value("touch", "left_handed", left_handed))
	hints_seen.clear()
	for h: Variant in cfg.get_value("access", "hints_seen", []):
		hints_seen.append(str(h))


func save_settings() -> void:
	if _testing and path == PATH:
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
	cfg.set_value("game", "hit_stop", hit_stop)
	cfg.set_value("game", "language", language)
	cfg.set_value("access", "colorblind", colorblind)
	cfg.set_value("access", "hud_text_scale", hud_text_scale)
	cfg.set_value("access", "reduce_flashes", reduce_flashes)
	cfg.set_value("access", "hints_seen", hints_seen)
	cfg.set_value("controls", "bindings", bindings)
	cfg.set_value("touch", "mode", touch_controls)
	cfg.set_value("touch", "size", touch_size)
	cfg.set_value("touch", "opacity", touch_opacity)
	cfg.set_value("touch", "vibration", vibration)
	cfg.set_value("touch", "aim_assist", aim_assist)
	cfg.set_value("touch", "left_handed", left_handed)
	cfg.save(path)


## Aplica todo y guarda.
func apply() -> void:
	_set_bus("Master", master_volume)
	_set_bus("SFX", sfx_volume)
	_set_bus("Music", music_volume)
	Game.eight_direction_shooting = eight_direction
	Fx.enabled = particles
	Fx.reduce_flashes = reduce_flashes
	TranslationServer.set_locale(current_language())
	_apply_window()
	save_settings()
	changed.emit()


## Idioma en uso: el elegido o, si no hay, el del sistema.
func current_language() -> String:
	return language if I18n.LANGUAGES.has(language) else I18n.system_language()


## Guarda los controles actuales (tras reasignar o restaurar en el panel de controles).
func store_bindings() -> void:
	bindings = InputBindings.to_dict()
	save_settings()
	changed.emit()


## Devuelve true solo la primera vez que se pide una ayuda; queda guardada.
func take_hint(id: String) -> bool:
	if hints_seen.has(id):
		return false
	hints_seen.append(id)
	save_settings()
	return true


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
	# En móvil siempre a pantalla completa y sin redondear la escala: el 16:9 ocupa todo el alto
	# y las bandas laterales de las pantallas alargadas caen donde está la muesca.
	if OS.has_feature("mobile"):
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		return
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
