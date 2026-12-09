extends Control
## Fin de partida (muerte o victoria): resumen con semilla, planta, tiempo y objetos.
## Mantener R reinicia; Esc vuelve al título. Con los dedos, dos botones hacen lo mismo.

signal restart_requested
signal quit_requested

const HOLD_TIME: float = 0.8
const PANEL_SIZE: Vector2 = Vector2(400, 230)

var _hold: float = 0.0
var _panel: PixelPanel
var _title: Label
var _summary: Label
var _hint: Label
var _bar: ColorRect
var _icons: Control
## Botones para jugar con los dedos (en lugar de la ayuda de teclado).
var _touch_list: MenuList


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	for c: Node in get_children():
		c.queue_free()
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = PixelPanel.new()
	_panel.size = PANEL_SIZE
	_panel.position = (Vector2(640, 360) - PANEL_SIZE) * 0.5
	add_child(_panel)
	_title = _label(Vector2(0, 16), Vector2(PANEL_SIZE.x, 44), 16, Color("f0c548"))
	_title.add_theme_constant_override("outline_size", 6)
	_title.add_theme_constant_override("line_spacing", 4)
	_summary = _label(Vector2(0, 70), Vector2(PANEL_SIZE.x, 50), 8, Color("e8e0f0"))
	_summary.add_theme_constant_override("line_spacing", 4)
	_icons = IconRow.new()
	_icons.position = Vector2(20, 124)
	_icons.size = Vector2(PANEL_SIZE.x - 40, 56)
	_panel.add_child(_icons)
	_hint = _label(Vector2(0, 190), Vector2(PANEL_SIZE.x, 12), 8, Color("9a90b0"))
	_bar = ColorRect.new()
	_bar.color = Color("7ee08a")
	_bar.position = Vector2(PANEL_SIZE.x * 0.5 - 60, 206)
	_bar.size = Vector2(0, 4)
	_panel.add_child(_bar)
	_touch_list = MenuList.new()
	_touch_list.row_width = 200
	_touch_list.position = Vector2((PANEL_SIZE.x - 200) * 0.5, 186)
	_touch_list.add_button("GAMEOVER_RESTART", func() -> void: restart_requested.emit())
	_touch_list.add_button("PAUSE_QUIT_TITLE", func() -> void: quit_requested.emit())
	_panel.add_child(_touch_list)
	TouchInput.changed.connect(_sync_touch)
	Settings.changed.connect(_sync_touch)
	_sync_touch()


## Con controles táctiles se ven los botones; si no, la ayuda de teclado y la barra de R.
func _sync_touch() -> void:
	var touch: bool = TouchInput.visible_now()
	_touch_list.visible = touch
	_touch_list.active = touch and visible
	_hint.visible = not touch
	_bar.visible = not touch


func _label(pos: Vector2, size_: Vector2, font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.position = pos
	l.size = size_
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 4)
	_panel.add_child(l)
	return l


func show_summary(victory: bool) -> void:
	visible = true
	_title.text = tr("GAMEOVER_VICTORY") if victory else tr("GAMEOVER_DEATH") % Characters.find(Game.character)["name"]
	if not victory:
		_title.position.y = 26
	_summary.text = tr("GAMEOVER_SUMMARY") % [
		Game.floor_number, I18n.floor_name(Game.floor_number), Game.formatted_time(),
		Game.seed_to_text(), Game.items.size() + (1 if Game.active_item != null else 0)]
	_hint.text = tr("GAMEOVER_HINT") % [InputBindings.key_name(&"restart"), InputBindings.key_name(&"pause")]
	_icons.queue_redraw()
	_hold = 0.0
	_bar.size.x = 0.0
	_sync_touch()
	_touch_list.selected = 0
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.6)


func _process(delta: float) -> void:
	if not visible:
		return
	if Input.is_action_just_pressed("pause"):
		quit_requested.emit()
		return
	if Input.is_action_pressed("restart"):
		_hold += delta
		_bar.size.x = 120.0 * clampf(_hold / HOLD_TIME, 0.0, 1.0)
		if _hold >= HOLD_TIME:
			_hold = -10.0
			restart_requested.emit()
	else:
		_hold = 0.0
		_bar.size.x = 0.0


## Iconos de los objetos de la partida, centrados.
class IconRow extends Control:
	func _draw() -> void:
		var all: Array[ItemData] = Game.items.duplicate()
		if Game.active_item != null:
			all.push_front(Game.active_item)
		if all.is_empty():
			draw_string(get_theme_default_font(), Vector2(0, 24), tr("GAMEOVER_NO_ITEMS"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color("6a6080"))
			return
		var per_row: int = int(size.x / 28)
		var rows: int = ceili(all.size() / float(per_row))
		for i: int in all.size():
			@warning_ignore("integer_division")
			var row: int = i / per_row
			var in_row: int = per_row if row < rows - 1 else all.size() - row * per_row
			var x0: float = (size.x - in_row * 28) * 0.5
			draw_texture(Art.item_icon(all[i]), Vector2(x0 + (i % per_row) * 28, row * 28))
