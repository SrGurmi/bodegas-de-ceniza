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


## Fila de iconos de los objetos recogidos.
class ItemStrip extends Control:
	func _draw() -> void:
		var all: Array[ItemData] = Game.items.duplicate()
		if Game.active_item != null:
			all.push_front(Game.active_item)
		if all.is_empty():
			var font: Font = get_theme_default_font()
			draw_string(font, Vector2(0, 20), tr("PAUSE_NO_ITEMS"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color("6a6080"))
			return
		var per_row: int = int(size.x / 28)
		for i: int in all.size():
			var pos: Vector2 = Vector2((i % per_row) * 28, (i / per_row) * 28)
			draw_texture(Art.item_icon(all[i]), pos)
