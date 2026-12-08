class_name MenuList
extends Control
## Lista de menú dibujada a mano (estilo pixel art). Entradas:
##   add_button(texto, acción)
##   add_slider(texto, getter -> float 0..1, setter(float))
##   add_toggle(texto, getter -> bool, setter(bool))
##   add_choice(texto, opciones: Array[String], getter -> int, setter(int))
## Los textos pasan por `tr()` al dibujar (se pueden dar claves de i18n/textos.csv); una opción
## puede ser [clave, argumentos...] para textos con formato.
## Teclado (WASD, flechas), mando y ratón. Izquierda/derecha cambian deslizadores y opciones.

signal cancelled

const ROW_H: int = 20
const COLOR_IDLE: Color = Color("b8aec8")
const COLOR_SELECTED: Color = Color("fff1c8")
const COLOR_ACCENT: Color = Color("7ee08a")
const OUTLINE: Color = Color("140e1a")
const SLIDER_STEPS: int = 10

var entries: Array[Dictionary] = []
var selected: int = 0
var font_size: int = 8
var row_width: float = 260.0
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
	custom_minimum_size = Vector2(row_width, entries.size() * ROW_H)
	size = custom_minimum_size
	queue_redraw()


func _process(delta: float) -> void:
	_anim += delta
	queue_redraw()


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
	if event is InputEventMouseMotion:
		var row: int = int(event.position.y / ROW_H)
		if row >= 0 and row < entries.size() and row != selected:
			selected = row
			Audio.play(&"menu_move", -14.0)
	elif event is InputEventMouseButton and event.pressed:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var e: Dictionary = entries[selected]
			if e["type"] == "slider":
				var frac: float = clampf((mb.position.x - _slider_x()) / (SLIDER_STEPS * 8.0), 0.0, 1.0)
				e["set"].call(frac)
				Audio.play(&"menu_move", -10.0)
			else:
				_activate()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_adjust(1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_adjust(-1)
		accept_event()


func _move(step: int) -> void:
	selected = wrapi(selected + step, 0, entries.size())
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
		var y: float = i * ROW_H
		var sel: bool = i == selected and active
		var col: Color = COLOR_SELECTED if sel else COLOR_IDLE
		var x: float = 16.0 + (3.0 if sel else 0.0)
		if sel:
			# Fondo de la fila y cursor (gota de esencia que palpita)
			draw_rect(Rect2(0, y + 1, row_width, ROW_H - 2), Color(1, 1, 1, 0.06))
			var bob: float = sin(_anim * 6.0) * 1.5
			var shot: Texture2D = Art.tex(&"shot")
			draw_texture(shot, Vector2(2 + bob, y + ROW_H * 0.5 - shot.get_height() * 0.5))
		var baseline: float = y + ROW_H * 0.5 + font_size * 0.5 - 1.0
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
					var r: Rect2 = Rect2(sx + s * 8, y + 6, 6, ROW_H - 12)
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
