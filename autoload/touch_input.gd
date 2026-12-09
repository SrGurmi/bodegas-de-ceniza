extends Node
## Dispositivo en uso (táctil o teclado/mando) y zona segura de la pantalla en móvil.
## Al tocar la pantalla se pasa a táctil; con una tecla o el mando se vuelve a teclado/mando.
## Los controles en pantalla (`TouchControls`) se ven según esto y la opción de Settings.

signal changed

## Valores de Settings.touch_controls.
enum Mode { AUTO, ON, OFF }

## Movimiento mínimo de un stick del mando para contar como «usar el mando».
const PAD_THRESHOLD: float = 0.5
## Duración de las vibraciones (ms).
const VIBRATE_HURT_MS: int = 70
const VIBRATE_BOMB_MS: int = 35

## ¿Es un móvil (iOS/Android)? Variable y no OS.has_feature directo para poder probar los
## menús de móvil en el Mac. (Settings la consulta a OS: se carga antes que este autoload.)
var mobile: bool = OS.has_feature("mobile")
## Último dispositivo usado: true si fue la pantalla táctil.
var using_touch: bool = mobile or DisplayServer.is_touchscreen_available()
## Última vibración pedida en ms (para las pruebas; 0 = ninguna).
var last_vibration_ms: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.player_damaged.connect(func(_halves: int) -> void: vibrate(VIBRATE_HURT_MS))
	Events.bomb_requested.connect(func(_pos: Vector2) -> void: vibrate(VIBRATE_BOMB_MS))
	# Un mando conectado (también en el iPhone) manda sobre la pantalla táctil.
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	if not Input.get_connected_joypads().is_empty():
		set_using_touch(false)


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if connected:
		set_using_touch(false)


## Vibración corta del móvil si está activada (en escritorio no hace nada).
func vibrate(ms: int) -> void:
	if not Settings.vibration:
		return
	last_vibration_ms = ms
	if mobile:
		Input.vibrate_handheld(ms)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		set_using_touch(true)
	elif event is InputEventKey and (event as InputEventKey).pressed:
		set_using_touch(false)
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		set_using_touch(false)
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) >= PAD_THRESHOLD:
		set_using_touch(false)


func set_using_touch(value: bool) -> void:
	if using_touch == value:
		return
	using_touch = value
	changed.emit()


## ¿Se dibujan ahora los controles táctiles?
func visible_now() -> bool:
	return should_show(Settings.touch_controls, using_touch)


## Texto de ayuda táctil; en modo zurdo, su versión con los lados cambiados (clave + "_LEFTY").
func side_text(key: String) -> String:
	return tr(key + "_LEFTY") if Settings.left_handed else tr(key)


## ¿Se atienden los toques en partida? (todo salvo «No»).
func enabled() -> bool:
	return Settings.touch_controls != Mode.OFF


## Auto: solo si lo último fue un toque. Sí / No: siempre / nunca.
static func should_show(mode: int, last_was_touch: bool) -> bool:
	match mode:
		Mode.ON:
			return true
		Mode.OFF:
			return false
	return last_was_touch


## Zona segura (sin muesca ni barra de inicio) en coordenadas del viewport de 640x360.
## Fuera de móvil es el viewport entero.
func safe_rect() -> Rect2:
	var full: Rect2 = Rect2(Vector2.ZERO, Vector2(640, 360))
	if not mobile or DisplayServer.get_name() == "headless":
		return full
	var root: Window = get_tree().root
	var integer: bool = root.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_INTEGER
	return safe_rect_in_viewport(Rect2(DisplayServer.get_display_safe_area()), Vector2(root.size), full.size, integer)


## Pasa la zona segura de la pantalla (en píxeles reales) a coordenadas del viewport, que se
## dibuja centrado y escalado (entero o no) dentro de la ventana. Solo recorta lo que la zona
## insegura invade del juego: las bandas negras laterales ya quedan fuera.
static func safe_rect_in_viewport(screen_safe: Rect2, window: Vector2, viewport: Vector2, integer: bool) -> Rect2:
	var s: float = minf(window.x / viewport.x, window.y / viewport.y)
	if integer:
		s = maxf(1.0, floorf(s))
	var content: Rect2 = Rect2((window - viewport * s) * 0.5, viewport * s)
	var left: float = maxf(0.0, screen_safe.position.x - content.position.x) / s
	var top: float = maxf(0.0, screen_safe.position.y - content.position.y) / s
	var right: float = maxf(0.0, content.end.x - screen_safe.end.x) / s
	var bottom: float = maxf(0.0, content.end.y - screen_safe.end.y) / s
	return Rect2(left, top, viewport.x - left - right, viewport.y - top - bottom)
