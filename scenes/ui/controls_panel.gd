class_name ControlsPanel
extends Control
## Controles: tabla con la tecla y el botón de mando reales de cada acción. Se puede elegir
## una casilla y pulsar la tecla o botón nuevo; si otra acción ya lo usaba, se intercambian.
## Al final, restaurar los valores por defecto y volver. Se abre desde el título, la pausa
## y Opciones › Controles. Con los dedos no se reasigna nada: lo dice y solo sirve Volver.

signal closed

const PANEL_SIZE: Vector2 = Vector2(460, 320)
const ROW_H: int = 16
const TOP: float = 58.0
const COL_ACTION: float = 24.0
const COL_KEY: float = 196.0
const COL_PAD: float = 316.0
const COL_W: float = 116.0
## Segundos que espera una tecla antes de cancelar.
const CAPTURE_TIME: float = 6.0
const COLOR_IDLE: Color = Color("b8aec8")
const COLOR_SELECTED: Color = Color("fff1c8")
const COLOR_LABEL: Color = Color("f0c548")
const COLOR_STATUS: Color = Color("9a90b0")
const OUTLINE: Color = Color("140e1a")

## Fila seleccionada: acciones, luego "restaurar" y "volver".
var selected: int = 0
## Columna: 0 teclado, 1 mando.
var column: int = 0
var active: bool = false
var _capturing: bool = false
var _capture_left: float = 0.0
## Tras capturar se ignora la entrada un instante (el stick o la tecla siguen pulsados).
var _cooldown: float = 0.0
var _status: String = ""
var _panel: PixelPanel
var _table: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.04, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PixelPanel.new()
	_panel.title = "CONTROLS_TITLE"
	_panel.size = PANEL_SIZE
	_panel.position = (Vector2(640, 360) - PANEL_SIZE) * 0.5
	add_child(_panel)
	_table = Control.new()
	_table.size = PANEL_SIZE
	_table.mouse_filter = Control.MOUSE_FILTER_STOP
	_table.draw.connect(_draw_table)
	_table.gui_input.connect(_on_table_input)
	_panel.add_child(_table)


func _row_count() -> int:
	return InputBindings.ACTIONS.size() + 2


func _reset_row() -> int:
	return InputBindings.ACTIONS.size()


func _back_row() -> int:
	return InputBindings.ACTIONS.size() + 1


func open() -> void:
	visible = true
	active = true
	selected = 0
	column = 0
	_capturing = false
	_status = ""
	_cooldown = 0.15
	_table.queue_redraw()


func close() -> void:
	visible = false
	active = false
	_capturing = false
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if _capturing:
		_capture_left -= delta
		if _capture_left <= 0.0:
			_capturing = false
			_status = tr("CONTROLS_CANCELLED")
	_table.queue_redraw()


## Durante la captura se lee todo aquí antes que nadie (los menús no deben reaccionar).
func _input(event: InputEvent) -> void:
	if not _capturing or not is_visible_in_tree():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null:
		if not key.pressed or key.echo:
			get_viewport().set_input_as_handled()
			return
		var action: StringName = InputBindings.ACTIONS[selected]
		# Esc cancela, salvo cuando se está asignando la propia pausa en el teclado.
		if key.keycode == KEY_ESCAPE and not (action == &"pause" and column == 0):
			_finish_capture(null, tr("CONTROLS_CANCELLED"))
		elif column == 0:
			if InputBindings.RESERVED_KEYS.has(key.keycode) or InputBindings.RESERVED_KEYS.has(key.physical_keycode):
				_status = tr("CONTROLS_RESERVED")
			else:
				var k: InputEventKey = InputEventKey.new()
				k.physical_keycode = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
				_finish_capture(k, "")
		get_viewport().set_input_as_handled()
		return
	if column != 1:
		if event is InputEventJoypadButton or event is InputEventJoypadMotion:
			get_viewport().set_input_as_handled()
		return
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button != null:
		if button.pressed:
			var b: InputEventJoypadButton = InputEventJoypadButton.new()
			b.button_index = button.button_index
			_finish_capture(b, "")
		get_viewport().set_input_as_handled()
		return
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null:
		if absf(motion.axis_value) >= InputBindings.AXIS_THRESHOLD:
			var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
			m.axis = motion.axis
			m.axis_value = signf(motion.axis_value)
			_finish_capture(m, "")
		get_viewport().set_input_as_handled()


func _finish_capture(ev: InputEvent, message: String) -> void:
	_capturing = false
	_cooldown = 0.25
	_status = message
	if ev == null:
		return
	var action: StringName = InputBindings.ACTIONS[selected]
	var other: StringName = InputBindings.assign(action, ev)
	if other != &"":
		_status = tr("CONTROLS_SWAPPED") % tr(InputBindings.label_key(other))
	Settings.store_bindings()
	Audio.play(&"menu_select", -8.0)


func _unhandled_input(event: InputEvent) -> void:
	if not active or _capturing or not is_visible_in_tree() or _cooldown > 0.0:
		return
	if event.is_echo() and not (event.is_action("ui_up") or event.is_action("ui_down")):
		return
	if _pressed(event, ["ui_up", "move_up", "shoot_up"]):
		_move(-1)
	elif _pressed(event, ["ui_down", "move_down", "shoot_down"]):
		_move(1)
	elif _pressed(event, ["ui_left", "move_left", "shoot_left", "ui_right", "move_right", "shoot_right"]):
		column = 1 - column
		Audio.play(&"menu_move", -12.0)
	elif _pressed(event, ["ui_accept", "confirm"]):
		_activate()
	elif _pressed(event, ["ui_cancel", "pause"]):
		close()
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _pressed(event: InputEvent, actions: Array) -> bool:
	for a: String in actions:
		if InputMap.has_action(a) and event.is_action_pressed(a, true):
			return true
	return false


func _move(step: int) -> void:
	selected = wrapi(selected + step, 0, _row_count())
	Audio.play(&"menu_move", -12.0)


func _activate() -> void:
	Audio.play(&"menu_select", -8.0)
	if selected == _back_row():
		close()
	elif selected == _reset_row():
		InputBindings.reset_all()
		Settings.store_bindings()
		_status = tr("CONTROLS_RESET_DONE")
	elif TouchInput.using_touch:
		_status = tr("CONTROLS_TOUCH_NA")
	else:
		start_capture()


## Espera la tecla (columna 0) o el botón (columna 1) de la acción seleccionada.
func start_capture() -> void:
	if selected >= InputBindings.ACTIONS.size():
		return
	_capturing = true
	_capture_left = CAPTURE_TIME
	var name_: String = tr(InputBindings.label_key(InputBindings.ACTIONS[selected]))
	_status = tr("CONTROLS_PRESS_KEY" if column == 0 else "CONTROLS_PRESS_PAD") % name_


func is_capturing() -> bool:
	return _capturing


func _row_y(row: int) -> float:
	# Las dos filas de botones van separadas de la tabla.
	return TOP + row * ROW_H + (6.0 if row >= _reset_row() else 0.0)


func _on_table_input(event: InputEvent) -> void:
	if not active or _capturing:
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	var pos: Vector2 = Vector2.ZERO
	if mb != null:
		pos = mb.position
	elif motion != null:
		pos = motion.position
	else:
		return
	var row: int = -1
	for r: int in _row_count():
		if pos.y >= _row_y(r) and pos.y < _row_y(r) + ROW_H:
			row = r
	if row < 0:
		return
	if row != selected:
		selected = row
		Audio.play(&"menu_move", -14.0)
	if row < _reset_row():
		if pos.x >= COL_PAD:
			column = 1
		elif pos.x >= COL_KEY:
			column = 0
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_activate()
		_table.accept_event()


func _draw_table() -> void:
	var font: Font = get_theme_default_font()
	_text(font, Vector2(COL_KEY + 6, TOP - 6), tr("CONTROLS_KEYBOARD"), COLOR_LABEL)
	_text(font, Vector2(COL_PAD + 6, TOP - 6), tr("CONTROLS_GAMEPAD"), COLOR_LABEL)
	for i: int in InputBindings.ACTIONS.size():
		var action: StringName = InputBindings.ACTIONS[i]
		var y: float = _row_y(i)
		var base: float = y + ROW_H * 0.5 + 3.0
		var sel: bool = i == selected and active
		_text(font, Vector2(COL_ACTION, base), tr(InputBindings.label_key(action)), COLOR_SELECTED if sel else COLOR_IDLE)
		for c: int in 2:
			var x: float = COL_KEY if c == 0 else COL_PAD
			var cell: Rect2 = Rect2(x, y + 1, COL_W, ROW_H - 2)
			var on: bool = sel and c == column
			draw_cell(cell, on)
			var t: String = InputBindings.key_name(action) if c == 0 else InputBindings.pad_name(action)
			if on and _capturing:
				t = "..." if fmod(_capture_left, 0.6) > 0.3 else ""
			_text(font, Vector2(x + 6, base), t, COLOR_SELECTED if on else Color("e8e0f0"))
	for row: int in [_reset_row(), _back_row()]:
		var y2: float = _row_y(row)
		var label: String = tr("CONTROLS_RESET") if row == _reset_row() else tr("MENU_BACK")
		var sel2: bool = row == selected and active
		if sel2:
			_table.draw_rect(Rect2(COL_ACTION - 8, y2 + 1, PANEL_SIZE.x - 2 * (COL_ACTION - 8), ROW_H - 2), Color(1, 1, 1, 0.06))
			_table.draw_texture(Art.tex(&"shot"), Vector2(COL_ACTION - 16, y2 + 2))
		_text(font, Vector2(COL_ACTION, y2 + ROW_H * 0.5 + 3.0), label, COLOR_SELECTED if sel2 else COLOR_IDLE)
	var help: String = tr("CONTROLS_TOUCH_HELP") if TouchInput.using_touch else tr("CONTROLS_HELP")
	var status: String = _status if _status != "" else help
	var w: float = font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	_text(font, Vector2((PANEL_SIZE.x - w) * 0.5, PANEL_SIZE.y - 14), status, COLOR_STATUS if _status == "" else COLOR_SELECTED)


func draw_cell(r: Rect2, on: bool) -> void:
	_table.draw_rect(r.grow(1), OUTLINE)
	_table.draw_rect(r, Color(1, 1, 1, 0.14) if on else Color(1, 1, 1, 0.04))
	if on:
		_table.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color("7ee08a"))
		_table.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), Color("7ee08a"))


func _text(font: Font, pos: Vector2, t: String, col: Color) -> void:
	_table.draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, OUTLINE)
	_table.draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
