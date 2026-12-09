class_name MenuList
extends Control
## Lista de menú dibujada a mano (estilo pixel art). Entradas:
##   add_button(texto, acción)
##   add_slider(texto, getter -> float 0..1, setter(float))
##   add_toggle(texto, getter -> bool, setter(bool))
##   add_choice(texto, opciones: Array[String], getter -> int, setter(int))
## Los textos pasan por `tr()` al dibujar (se pueden dar claves de i18n/textos.csv); una opción
## puede ser [clave, argumentos...] para textos con formato.
## Teclado (WASD, flechas), mando, ratón y toques (llegan como clics: tocar una fila la elige
## y la activa; arrastrar sobre un deslizador lo mueve). Izquierda/derecha cambian valores.
## Con `view_height` la lista muestra solo esa altura y se desplaza: arrastrando (con inercia),
## con la rueda o siguiendo a la fila elegida con teclado y mando.

signal cancelled

const ROW_H: int = 20
const COLOR_IDLE: Color = Color("b8aec8")
const COLOR_SELECTED: Color = Color("fff1c8")
const COLOR_ACCENT: Color = Color("7ee08a")
const OUTLINE: Color = Color("140e1a")
const SLIDER_STEPS: int = 10
## Píxeles que hay que mover el dedo en vertical para que un toque pase a ser un arrastre.
const DRAG_THRESHOLD: float = 6.0
## Frenado de la inercia (px/s²) y paso de la rueda (px).
const SCROLL_FRICTION: float = 900.0
const WHEEL_STEP: float = 20.0

var entries: Array[Dictionary] = []
var selected: int = 0
var font_size: int = 8
var row_width: float = 260.0
var row_h: int = ROW_H
## Alto visible (0 = toda la lista). Si las filas no caben, la lista se desplaza.
var view_height: float = 0.0
## Desplazamiento vertical actual (px).
var scroll: float = 0.0
var _scroll_vel: float = 0.0
var _touching: bool = false
var _dragged: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _last_y: float = 0.0
var active: bool = true
var _anim: float = 0.0


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


func clear() -> void:
	entries.clear()
	selected = 0
	queue_redraw()


func add_button(text: String, action: Callable) -> void:
	entries.append({"type": "button", "text": text, "action": action})
	_resize()


func add_slider(text: String, getter: Callable, setter: Callable) -> void:
	entries.append({"type": "slider", "text": text, "get": getter, "set": setter})
	_resize()


func add_toggle(text: String, getter: Callable, setter: Callable) -> void:
	entries.append({"type": "toggle", "text": text, "get": getter, "set": setter})
	_resize()


func add_choice(text: String, options: Array, getter: Callable, setter: Callable) -> void:
	entries.append({"type": "choice", "text": text, "options": options, "get": getter, "set": setter})
	_resize()


func _resize() -> void:
	var content: float = entries.size() * row_h
	custom_minimum_size = Vector2(row_width, minf(content, view_height) if view_height > 0.0 else content)
	size = custom_minimum_size
	clip_contents = scrollable()
	scroll = clampf(scroll, 0.0, max_scroll())
	queue_redraw()


## Muestra solo `height` px de la lista; el resto se alcanza desplazándola.
func set_view_height(height: float) -> void:
	view_height = height
	_resize()


func scrollable() -> bool:
	return view_height > 0.0 and entries.size() * row_h > view_height


func max_scroll() -> float:
	return maxf(0.0, entries.size() * row_h - view_height) if scrollable() else 0.0


func _process(delta: float) -> void:
	_anim += delta
	# Inercia tras soltar un arrastre.
	if not _touching and _scroll_vel != 0.0:
		var step: float = minf(delta, 1.0 / 30.0)
		_scroll_to(scroll + _scroll_vel * step)
		_scroll_vel = move_toward(_scroll_vel, 0.0, SCROLL_FRICTION * step)
		if scroll <= 0.0 or scroll >= max_scroll():
			_scroll_vel = 0.0
	queue_redraw()


func _scroll_to(value: float) -> void:
	scroll = clampf(value, 0.0, max_scroll())


## Desplaza lo justo para que se vea la fila `row`.
func _ensure_visible(row: int) -> void:
	if not scrollable():
		return
	var top: float = row * row_h
	if top < scroll:
		_scroll_to(top)
	elif top + row_h > scroll + view_height:
		_scroll_to(top + row_h - view_height)


func _unhandled_input(event: InputEvent) -> void:
	if not active or not is_visible_in_tree() or entries.is_empty():
		return
	if event.is_echo() and not (event.is_action("ui_left") or event.is_action("ui_right") or event.is_action("move_left") or event.is_action("move_right")):
		return
	if _pressed(event, ["ui_up", "move_up", "shoot_up"]):
		_move(-1)
	elif _pressed(event, ["ui_down", "move_down", "shoot_down"]):
		_move(1)
	elif _pressed(event, ["ui_left", "move_left", "shoot_left"]):
		_adjust(-1)
	elif _pressed(event, ["ui_right", "move_right", "shoot_right"]):
		_adjust(1)
	elif _pressed(event, ["ui_accept", "confirm"]):
		_activate()
	elif _pressed(event, ["ui_cancel", "pause"]):
		cancelled.emit()
	else:
		return
	# La acción puede haber cambiado de escena y sacado este nodo del árbol.
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _pressed(event: InputEvent, actions: Array) -> bool:
	for a: String in actions:
		if InputMap.has_action(a) and event.is_action_pressed(a, true):
			return true
	return false


func _gui_input(event: InputEvent) -> void:
	if not active:
		return
	if scrollable():
		_scroll_input(event)
		return
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		var row: int = row_at(motion.position)
		if row >= 0 and row != selected:
			selected = row
			Audio.play(&"menu_move", -14.0)
		# Arrastrar con el botón (o el dedo) sobre un deslizador cambia el valor.
		if row >= 0 and motion.button_mask & MOUSE_BUTTON_MASK_LEFT and entries[row]["type"] == "slider":
			_set_slider(entries[row], motion.position.x)
	elif event is InputEventMouseButton and event.pressed:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			# Con un toque no hay movimiento previo: la fila sale de la posición del clic.
			var row: int = row_at(mb.position)
			if row < 0:
				return
			selected = row
			var e: Dictionary = entries[selected]
			if e["type"] == "slider":
				_set_slider(e, mb.position.x)
				Audio.play(&"menu_move", -10.0)
			else:
				_activate()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_adjust(1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_adjust(-1)
		accept_event()


## Ratón y dedo en una lista que se desplaza: la fila se activa al soltar si no se ha
## arrastrado (así arrastrar para desplazar no pulsa nada) y la rueda desplaza.
func _scroll_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_touching = true
			_dragged = false
			_press_pos = mb.position
			_last_y = mb.position.y
			_scroll_vel = 0.0
		elif _touching:
			_touching = false
			var row: int = row_at(mb.position)
			if not _dragged and row >= 0:
				selected = row
				if entries[row]["type"] == "slider":
					_set_slider(entries[row], mb.position.x)
					Audio.play(&"menu_move", -10.0)
				else:
					_activate()
	elif mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll_to(scroll + (WHEEL_STEP if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -WHEEL_STEP))
	elif motion != null:
		# Solo cuenta como arrastre el movimiento con el botón o el dedo apoyado (un ratón que
		# pasa por encima no debe convertir un toque en arrastre).
		var holding: bool = _touching and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if holding and not _dragged and absf(motion.position.y - _press_pos.y) > DRAG_THRESHOLD:
			_dragged = true
		# Con posiciones y no con `relative`: no todos los eventos táctiles traen el relativo.
		var dy: float = motion.position.y - _last_y
		if holding:
			_last_y = motion.position.y
		if holding and _dragged:
			_scroll_to(scroll - dy)
			_scroll_vel = -dy / maxf(get_process_delta_time(), 1.0 / 120.0)
		else:
			var row: int = row_at(motion.position)
			if row >= 0 and row != selected:
				selected = row
				Audio.play(&"menu_move", -14.0)
			if holding and row >= 0 and entries[row]["type"] == "slider":
				_set_slider(entries[row], motion.position.x)
	else:
		return
	accept_event()


## Fila bajo un punto en coordenadas locales (-1 si no hay ninguna).
func row_at(pos: Vector2) -> int:
	if pos.y < 0.0 or pos.y >= size.y:
		return -1
	var row: int = int((pos.y + scroll) / row_h)
	return row if row < entries.size() else -1


func _set_slider(e: Dictionary, x: float) -> void:
	e["set"].call(clampf((x - _slider_x()) / (SLIDER_STEPS * 8.0), 0.0, 1.0))


func _move(step: int) -> void:
	selected = wrapi(selected + step, 0, entries.size())
	_ensure_visible(selected)
	Audio.play(&"menu_move", -12.0)


func _adjust(step: int) -> void:
	var e: Dictionary = entries[selected]
	match e["type"]:
		"slider":
			var v: float = clampf(snappedf(float(e["get"].call()) + step / float(SLIDER_STEPS), 1.0 / SLIDER_STEPS), 0.0, 1.0)
			e["set"].call(v)
			Audio.play(&"menu_move", -10.0)
		"toggle":
			e["set"].call(not bool(e["get"].call()))
			Audio.play(&"menu_select", -10.0)
		"choice":
			var n: int = (e["options"] as Array).size()
			e["set"].call(wrapi(int(e["get"].call()) + step, 0, n))
			Audio.play(&"menu_move", -10.0)


func _activate() -> void:
	var e: Dictionary = entries[selected]
	match e["type"]:
		"button":
			Audio.play(&"menu_select", -8.0)
			e["action"].call()
		"toggle":
			_adjust(1)
		"choice":
			_adjust(1)
		"slider":
			pass


func _slider_x() -> float:
	return row_width - SLIDER_STEPS * 8.0 - 4.0


func _draw() -> void:
	var font: Font = get_theme_default_font()
	for i: int in entries.size():
		var e: Dictionary = entries[i]
		var y: float = i * row_h - scroll
		if y + row_h < 0.0 or y > size.y:
			continue
		var sel: bool = i == selected and active
		var col: Color = COLOR_SELECTED if sel else COLOR_IDLE
		var x: float = 16.0 + (3.0 if sel else 0.0)
		if sel:
			# Fondo de la fila y cursor (gota de esencia que palpita)
			draw_rect(Rect2(0, y + 1, row_width, row_h - 2), Color(1, 1, 1, 0.06))
			var bob: float = sin(_anim * 6.0) * 1.5
			var shot: Texture2D = Art.tex(&"shot")
			draw_texture(shot, Vector2(2 + bob, y + row_h * 0.5 - shot.get_height() * 0.5))
		var baseline: float = y + row_h * 0.5 + font_size * 0.5 - 1.0
		var label: String = tr(e["text"])
		if e["type"] == "button":
			_text(font, Vector2(x, baseline), label, col)
			continue
		_text(font, Vector2(x, baseline), label, col)
		match e["type"]:
			"slider":
				var v: float = float(e["get"].call())
				var sx: float = _slider_x()
				var filled: int = int(round(v * SLIDER_STEPS))
				for s: int in SLIDER_STEPS:
					var r: Rect2 = Rect2(sx + s * 8, y + 6, 6, row_h - 12)
					draw_rect(r.grow(1), OUTLINE)
					draw_rect(r, COLOR_ACCENT if s < filled else Color("3a3346"))
					if s < filled:
						draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color("c8f5c8"))
			"toggle":
				var on: bool = bool(e["get"].call())
				_text_right(font, baseline, tr("MENU_YES") if on else tr("MENU_NO"), COLOR_ACCENT if on else Color("e07080"))
			"choice":
				var opts: Array = e["options"]
				var idx: int = clampi(int(e["get"].call()), 0, opts.size() - 1)
				var t: String = "< %s >" % _option_text(opts[idx]) if sel else _option_text(opts[idx])
				_text_right(font, baseline, t, col)
	# Barra de desplazamiento fina a la derecha (solo si la lista no cabe).
	if scrollable():
		var content: float = entries.size() * row_h
		var track: Rect2 = Rect2(row_width - 2.0, 0.0, 2.0, size.y)
		draw_rect(track, Color(1, 1, 1, 0.08))
		var thumb_h: float = maxf(8.0, size.y * size.y / content)
		var thumb_y: float = (size.y - thumb_h) * (scroll / max_scroll())
		draw_rect(Rect2(track.position.x, thumb_y, 2.0, thumb_h), COLOR_ACCENT)


func _option_text(opt: Variant) -> String:
	if opt is Array:
		var parts: Array = opt
		return tr(str(parts[0])) % parts.slice(1)
	return tr(str(opt))


func _text(font: Font, pos: Vector2, t: String, col: Color) -> void:
	draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, OUTLINE)
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


func _text_right(font: Font, baseline: float, t: String, col: Color) -> void:
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(font, Vector2(row_width - w - 6.0, baseline), t, col)
