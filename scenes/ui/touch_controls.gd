class_name TouchControls
extends Control
## Controles táctiles en partida: dos sticks que aparecen donde se apoya el dedo (izquierda
## mueve, derecha dispara) y botones de bomba, objeto activo, reactivo y pausa en el muro derecho.
## En modo zurdo (Settings.left_handed) los sticks y los botones de bomba y objeto cambian de lado.
## Pulsan las mismas acciones del Input Map que el teclado y el mando, así el resto del juego
## no distingue de dónde viene la entrada. Se ven según TouchInput y Settings.

## Radio del stick y lado del botón dibujados, por tamaño (pequeño, normal, grande).
const STICK_RADIUS: Array[int] = [24, 30, 36]
const BUTTON_SIDE: Array[int] = [28, 32, 38]
## Área táctil mínima de un botón (≈ 44 pt en un iPhone con el viewport de 640x360).
const HIT_SIDE: float = 44.0
## Zonas del marcador que los botones no deben tapar (corazones/consumibles y minimapa).
const HUD_RECT: Rect2 = Rect2(0, 0, 170, 110)
const MINIMAP_RECT: Rect2 = Rect2(548, 10, 80, 59)
const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const SHOOT_ACTIONS: Array[StringName] = [&"shoot_left", &"shoot_right", &"shoot_up", &"shoot_down"]
const OUTLINE: Color = Color("140e1a")
## Asistencia de apuntado: cono en el que busca enemigos y cuánto gira hacia ellos.
const ASSIST_ANGLE: float = deg_to_rad(30.0)
const ASSIST_STRENGTH: float = 0.6

var move_stick: TouchStick = TouchStick.new()
var aim_stick: TouchStick = TouchStick.new()
## Zona segura en coordenadas del viewport (la pone Main).
var safe: Rect2 = Rect2(0, 0, 640, 360)
## Dedo -> acción del botón que mantiene pulsado.
var _finger_buttons: Dictionary = {}
## Acciones que tienen pulsadas los sticks (para soltar solo las nuestras).
var _held: Dictionary = {}
## Texturas de los controles, una por tamaño (se generan la primera vez).
static var _textures: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	TouchInput.changed.connect(_refresh)
	Settings.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var size_index: int = clampi(Settings.touch_size, 0, 2)
	move_stick.radius = STICK_RADIUS[size_index]
	aim_stick.radius = STICK_RADIUS[size_index]
	visible = TouchInput.visible_now()
	if not visible:
		release_all()
	queue_redraw()


func _notification(what: int) -> void:
	# En pausa, game over o al salir no deben quedar acciones pulsadas.
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		release_all()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()
	# Los enemigos se mueven aunque el dedo no: la asistencia se recalcula cada fotograma.
	if aim_stick.is_held() and Settings.aim_assist:
		_sync_sticks()


func _input(event: InputEvent) -> void:
	if not TouchInput.enabled():
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if touch != null:
		if touch.pressed:
			TouchInput.set_using_touch(true)
			_on_press(touch.index, touch.position)
		else:
			_on_release(touch.index)
	elif drag != null:
		if move_stick.index == drag.index:
			move_stick.drag(drag.position)
		elif aim_stick.index == drag.index:
			aim_stick.drag(drag.position)
		else:
			return
		_sync_sticks()
	else:
		return
	get_viewport().set_input_as_handled()


func _on_press(finger: int, pos: Vector2) -> void:
	var button: StringName = button_at(pos)
	if button != &"":
		if button == &"pause":
			# El menú de pausa espera un evento; se abre al pulsar y el árbol queda en pausa,
			# así que el soltar va detrás sin esperar al dedo.
			_send_event(&"pause", true)
			_send_event.call_deferred(&"pause", false)
		else:
			# Bomba, objeto y reactivo se leen con Input.is_action_just_pressed: basta el estado.
			_finger_buttons[finger] = button
			Input.action_press(button)
		return
	if (pos.x < safe.get_center().x) != Settings.left_handed:
		if not move_stick.is_held():
			move_stick.press(finger, pos, safe)
	elif not aim_stick.is_held():
		aim_stick.press(finger, pos, safe)
	_sync_sticks()


func _on_release(finger: int) -> void:
	if _finger_buttons.has(finger):
		Input.action_release(_finger_buttons[finger])
		_finger_buttons.erase(finger)
	if move_stick.index == finger:
		move_stick.release()
	if aim_stick.index == finger:
		aim_stick.release()
	_sync_sticks()


## Suelta todo lo que estuviera pulsado desde la pantalla.
func release_all() -> void:
	for finger: int in _finger_buttons:
		Input.action_release(_finger_buttons[finger])
	_finger_buttons.clear()
	move_stick.release()
	aim_stick.release()
	_sync_sticks()


func _send_event(action: StringName, pressed: bool) -> void:
	var ev: InputEventAction = InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


## Pasa los sticks a las acciones de movimiento y disparo.
func _sync_sticks() -> void:
	_apply_axes(MOVE_ACTIONS, move_stick.vector())
	# El disparo siempre a plena fuerza: el jugador ajusta la dirección a 4 u 8.
	_apply_axes(SHOOT_ACTIONS, _assisted(aim_stick.vector().normalized()))


func _assisted(dir: Vector2) -> Vector2:
	if not Settings.aim_assist or dir == Vector2.ZERO:
		return dir
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null:
		return dir
	var targets: Array[Vector2] = []
	for e: Node in get_tree().get_nodes_in_group(&"enemies"):
		if e is Node2D and not e.is_queued_for_deletion():
			targets.append((e as Node2D).global_position)
	return TouchStick.assist(dir, player.global_position, targets, ASSIST_ANGLE, ASSIST_STRENGTH)


func _apply_axes(actions: Array[StringName], v: Vector2) -> void:
	var strengths: Array[float] = [maxf(0.0, -v.x), maxf(0.0, v.x), maxf(0.0, -v.y), maxf(0.0, v.y)]
	for i: int in actions.size():
		var action: StringName = actions[i]
		if strengths[i] > 0.0:
			Input.action_press(action, strengths[i])
			_held[action] = true
		elif _held.has(action):
			Input.action_release(action)
			_held.erase(action)


# ---------------------------------------------------------------- botones

## Rectángulos táctiles de los botones visibles (acción -> Rect2).
func button_rects() -> Dictionary:
	var side: float = maxf(HIT_SIDE, BUTTON_SIDE[clampi(Settings.touch_size, 0, 2)])
	var half: Vector2 = Vector2(side, side) * 0.5
	# Columna del muro lateral del lado del disparo (derecho, o izquierdo en modo zurdo).
	var right: float = safe.position.x + 40.0 if Settings.left_handed else safe.end.x - 40.0
	var out: Dictionary = {}
	# Pausa arriba, a la izquierda del minimapa; bomba y objeto en el muro derecho.
	out[&"pause"] = Rect2(Vector2(safe.end.x - 118.0 - half.x, safe.position.y + 30.0 - half.y), half * 2.0)
	if Game.active_item != null:
		out[&"use_item"] = Rect2(Vector2(right, safe.position.y + 150.0) - half, half * 2.0)
	out[&"bomb"] = Rect2(Vector2(right, safe.position.y + 206.0) - half, half * 2.0)
	if not Game.reagents.is_empty():
		out[&"use_consumable"] = Rect2(Vector2(right, safe.position.y + 262.0) - half, half * 2.0)
	return out


func button_at(pos: Vector2) -> StringName:
	var rects: Dictionary = button_rects()
	for action: StringName in rects:
		if (rects[action] as Rect2).has_point(pos):
			return action
	return &""


# ---------------------------------------------------------------- dibujo

func _draw() -> void:
	var alpha: float = clampf(Settings.touch_opacity, 0.1, 1.0)
	var size_index: int = clampi(Settings.touch_size, 0, 2)
	var r: int = STICK_RADIUS[size_index]
	var ghost: Color = Color(1, 1, 1, alpha * 0.35)
	var solid: Color = Color(1, 1, 1, alpha)
	# Sticks: donde está el dedo o, si no, una sombra que indica dónde tocar.
	var spots: Array[Vector2] = ghost_spots(r)
	var sticks: Array[TouchStick] = [move_stick, aim_stick]
	for i: int in 2:
		var st: TouchStick = sticks[i]
		var center: Vector2 = st.origin if st.is_held() else spots[i]
		var knob: Vector2 = st.knob() if st.is_held() else spots[i]
		_draw_centered(_tex("touch_base_%d" % r, SpritesTouch.stick_base.bind(r)), center, solid if st.is_held() else ghost)
		var kr: int = int(r * 0.45)
		_draw_centered(_tex("touch_knob_%d" % kr, SpritesTouch.stick_knob.bind(kr)), knob, solid if st.is_held() else ghost)
	var side: int = BUTTON_SIDE[size_index]
	var frame: Texture2D = _tex("touch_button_%d" % side, SpritesTouch.button.bind(side))
	var rects: Dictionary = button_rects()
	for action: StringName in rects:
		var c: Vector2 = (rects[action] as Rect2).get_center()
		var down: bool = _finger_buttons.values().has(action)
		var tint: Color = Color(0.8, 1.0, 0.85, alpha) if down else solid
		_draw_centered(frame, c + (Vector2(0, 1) if down else Vector2.ZERO), tint)
		match action:
			&"pause":
				_draw_centered(_tex("touch_pause", SpritesTouch.pause_icon), c, solid)
			&"bomb":
				var has: bool = Game.bombs > 0
				_draw_centered(Art.tex(&"hud_bomb"), c - Vector2(0, 3), solid if has else Color(0.5, 0.5, 0.55, alpha))
				_draw_count(c + Vector2(0, side * 0.5 - 4.0), Game.bombs, alpha)
			&"use_item":
				var ready: bool = Game.active_ready()
				var icon: Texture2D = Art.item_icon(Game.active_item)
				var scale_icon: float = minf(1.0, (side - 8.0) / icon.get_width())
				var isize: Vector2 = icon.get_size() * scale_icon
				draw_texture_rect(icon, Rect2(c - isize * 0.5, isize), false, solid if ready else Color(0.5, 0.5, 0.55, alpha))
			&"use_consumable":
				_draw_centered(Art.reagent_icon(Game.reagent_look(Game.reagents[0])), c, solid)


## Dónde se dibujan los sticks en reposo: [movimiento, disparo]. El del lado de los botones se
## aparta un poco más del muro.
func ghost_spots(r: float) -> Array[Vector2]:
	var bottom: float = safe.end.y - r - 18.0
	var near_wall: Array[Vector2] = [Vector2(safe.position.x + r + 40.0, bottom), Vector2(safe.end.x - r - 40.0, bottom)]
	var near_buttons: Array[Vector2] = [Vector2(safe.position.x + r + 110.0, bottom), Vector2(safe.end.x - r - 110.0, bottom)]
	if Settings.left_handed:
		return [near_wall[1], near_buttons[0]]
	return [near_wall[0], near_buttons[1]]


func _draw_centered(tex: Texture2D, center: Vector2, tint: Color) -> void:
	draw_texture(tex, (center - tex.get_size() * 0.5).round(), tint)


func _draw_count(pos: Vector2, value: int, alpha: float) -> void:
	var font: Font = get_theme_default_font()
	var t: String = str(value)
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var p: Vector2 = pos - Vector2(w * 0.5, 0)
	draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color(OUTLINE, alpha))
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, alpha))


## Textura de los controles con caché (una por tamaño).
func _tex(id: String, builder: Callable) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = (builder.call() as Canvas).texture()
	return _textures[id]
