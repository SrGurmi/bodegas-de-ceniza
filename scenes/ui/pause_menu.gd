class_name PauseMenu
extends Control
## Pausa (Esc / Start): continuar, opciones, controles, reiniciar o salir al título.

signal restart_requested
signal quit_requested

var _panel: PixelPanel
var _list: MenuList
var _info: Label
var _options: OptionsMenu
var _controls: ControlsPanel
var _strip: ItemStrip


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.04, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PixelPanel.new()
	_panel.title = "PAUSE_TITLE"
	_panel.size = Vector2(320, 250)
	_panel.position = (Vector2(640, 360) - _panel.size) * 0.5
	add_child(_panel)
	_info = Label.new()
	_info.position = Vector2(0, 40)
	_info.size = Vector2(320, 12)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_theme_color_override("font_color", Color("9a90b0"))
	_panel.add_child(_info)
	_list = MenuList.new()
	_list.row_width = 200
	_list.position = Vector2(60, 62)
	_list.add_button("PAUSE_CONTINUE", resume)
	_list.add_button("MENU_OPTIONS", _open_options)
	_list.add_button("MENU_CONTROLS", _open_controls)
	_list.add_button("PAUSE_RESTART", func() -> void: restart_requested.emit())
	_list.add_button("PAUSE_QUIT_TITLE", func() -> void: quit_requested.emit())
	_list.cancelled.connect(resume)
	_panel.add_child(_list)
	_strip = ItemStrip.new()
	_strip.position = Vector2(16, 170)
	_strip.size = Vector2(288, 70)
	_panel.add_child(_strip)
	_options = OptionsMenu.new()
	_options.visible = false
	_options.closed.connect(_on_sub_closed)
	add_child(_options)
	_controls = ControlsPanel.new()
	_controls.visible = false
	_controls.closed.connect(_on_sub_closed)
	add_child(_controls)
	visible = false
	_list.active = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible and event.is_action_pressed("pause") and _can_pause():
		get_viewport().set_input_as_handled()
		open()


func _can_pause() -> bool:
	return not get_tree().paused


## En móvil, al salir de la app (llamada, centro de control, otra app) se abre la pausa: así al
## volver la partida no sigue con Nix rodeado. Si el sistema pausa la app, se abre siempre.
## En escritorio perder el foco no cambia nada.
func _notification(what: int) -> void:
	var mobile: bool = OS.has_feature("mobile") or TouchInput.mobile
	if what == NOTIFICATION_APPLICATION_PAUSED:
		mobile = true
	elif what != NOTIFICATION_APPLICATION_FOCUS_OUT:
		return
	if pauses_on_focus_out(mobile):
		open()


func pauses_on_focus_out(mobile: bool) -> bool:
	return mobile and is_inside_tree() and not visible and _can_pause()


func open() -> void:
	visible = true
	_list.active = true
	_list.selected = 0
	_strip.hovered = -1
	_strip.pinned = false
	_refresh_info()
	get_tree().paused = true
	Audio.play(&"pause_in", -6.0)


func resume() -> void:
	if not visible:
		return
	visible = false
	_list.active = false
	get_tree().paused = false
	Audio.play(&"pause_out", -6.0)


func _open_options() -> void:
	_list.active = false
	_options.open()


func _open_controls() -> void:
	_list.active = false
	_controls.open()


func _on_sub_closed() -> void:
	_list.active = true
	# El idioma puede haber cambiado en Opciones.
	_refresh_info()


func _refresh_info() -> void:
	_info.text = tr("PAUSE_INFO") % [Game.floor_number, Game.formatted_time(), Game.seed_to_text()]
	_strip.queue_redraw()


## Fila de iconos de los objetos recogidos. Al pasar el ratón (o tocar) por encima de uno sale
## una ficha con lo que hace.
class ItemStrip extends Control:
	const CELL: int = 28
	const TIP_WIDTH: float = 230.0
	const FONT_SIZE: int = 8
	const OUTLINE: Color = Color("0c0812")

	var hovered: int = -1
	## Elegido con un clic o un toque: la ficha se queda aunque el puntero salga (con el dedo,
	## al levantarlo Godot avisa de que el ratón ha salido).
	var pinned: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	## El activo primero y después los pasivos, en el orden en que se cogieron.
	func items() -> Array[ItemData]:
		var all: Array[ItemData] = Game.items.duplicate()
		if Game.active_item != null:
			all.push_front(Game.active_item)
		return all

	func per_row() -> int:
		return maxi(1, int(size.x / CELL))

	func index_at(pos: Vector2) -> int:
		if pos.x < 0 or pos.y < 0:
			return -1
		var i: int = int(pos.y / CELL) * per_row() + int(pos.x / CELL)
		return i if int(pos.x / CELL) < per_row() and i < items().size() else -1

	func _gui_input(event: InputEvent) -> void:
		var pos: Vector2 = Vector2(-1, -1)
		if event is InputEventMouseMotion:
			if pinned:
				return
			pos = (event as InputEventMouseMotion).position
		elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			pos = (event as InputEventMouseButton).position
			pinned = index_at(pos) >= 0
		else:
			return
		var i: int = index_at(pos)
		if i != hovered:
			hovered = i
			if i >= 0:
				Audio.play(&"menu_move", -16.0)
			queue_redraw()

	func _notification(what: int) -> void:
		if (what == NOTIFICATION_MOUSE_EXIT and not pinned) or what == NOTIFICATION_VISIBILITY_CHANGED:
			hovered = -1
			pinned = false
			queue_redraw()

	func icon_pos(i: int) -> Vector2:
		@warning_ignore("integer_division")
		return Vector2((i % per_row()) * CELL, (i / per_row()) * CELL)

	func _draw() -> void:
		var all: Array[ItemData] = items()
		if all.is_empty():
			var font: Font = get_theme_default_font()
			draw_string(font, Vector2(0, 20), tr("PAUSE_NO_ITEMS"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color("6a6080"))
			return
		for i: int in all.size():
			if i == hovered:
				draw_rect(Rect2(icon_pos(i) - Vector2.ONE, Vector2(CELL, CELL)), Color(1, 1, 1, 0.1))
				draw_rect(Rect2(icon_pos(i) - Vector2.ONE, Vector2(CELL, CELL)), Color("f0c548"), false, 1.0)
			draw_texture(Art.item_icon(all[i]), icon_pos(i))
		if hovered >= 0 and hovered < all.size():
			_draw_tip(all[hovered], icon_pos(hovered))

	## Ficha encima del icono: nombre, tipo, qué hace y la descripción del objeto.
	func _draw_tip(it: ItemData, at: Vector2) -> void:
		var font: Font = get_theme_default_font()
		var inner: float = TIP_WIDTH - 12.0
		var kind: String = tr("GALLERY_ACTIVE") % it.charge if it.active else tr("GALLERY_PASSIVE")
		var effect: String = ItemEffects.summary(it.id)
		var desc: String = I18n.item_description(it)
		var line_h: float = font.get_height(FONT_SIZE) + 2.0
		var effect_h: float = font.get_multiline_string_size(effect, HORIZONTAL_ALIGNMENT_LEFT, inner, FONT_SIZE).y
		var h: float = 8.0 + line_h * 2.0 + effect_h + 4.0 + line_h + 6.0
		var x: float = clampf(at.x + CELL * 0.5 - TIP_WIDTH * 0.5, -12.0, size.x + 12.0 - TIP_WIDTH)
		var box: Rect2 = Rect2(x, at.y - h - 4.0, TIP_WIDTH, h)
		draw_rect(box, OUTLINE)
		draw_rect(box.grow(-1), Color("c8a048"))
		draw_rect(box.grow(-2), Color(0.06, 0.04, 0.09, 0.97))
		var y: float = box.position.y + 6.0 + font.get_ascent(FONT_SIZE)
		var left: float = box.position.x + 6.0
		_line(font, Vector2(left, y), I18n.item_name(it), Color("f0c548"), inner)
		y += line_h
		_line(font, Vector2(left, y), kind, Color("9ad0ff") if it.active else Color("c8bce0"), inner)
		y += line_h
		draw_multiline_string_outline(font, Vector2(left, y), effect, HORIZONTAL_ALIGNMENT_LEFT, inner, FONT_SIZE, -1, 4, OUTLINE)
		draw_multiline_string(font, Vector2(left, y), effect, HORIZONTAL_ALIGNMENT_LEFT, inner, FONT_SIZE, -1, Color("7ee08a"))
		y += effect_h + 4.0
		_line(font, Vector2(left, y), desc, Color("9a90b0"), inner)

	func _line(font: Font, pos: Vector2, text: String, col: Color, width: float) -> void:
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, FONT_SIZE, 4, OUTLINE)
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, FONT_SIZE, col)
