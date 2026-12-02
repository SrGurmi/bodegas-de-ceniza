class_name ControlsPanel
extends Control
## Panel informativo con los controles. Cualquier botón de aceptar o cancelar lo cierra.

signal closed

const LINES: Array = [
	["Moverse", "WASD / stick izq."],
	["Disparar", "Flechas / stick der."],
	["Bomba", "E / A (mando)"],
	["Objeto activo", "Espacio / X (mando)"],
	["Mapa", "Tab / Y (mando)"],
	["Pausa", "Esc / Start"],
	["Reiniciar", "Mantener R"],
]

var _list: MenuList


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.04, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel: PixelPanel = PixelPanel.new()
	panel.title = "Controles"
	panel.size = Vector2(340, 230)
	panel.position = (Vector2(640, 360) - panel.size) * 0.5
	add_child(panel)
	var y: float = 52.0
	for pair: Array in LINES:
		var l: Label = Label.new()
		l.text = pair[0]
		l.position = Vector2(24, y)
		l.add_theme_color_override("font_color", Color("f0c548"))
		panel.add_child(l)
		var r: Label = Label.new()
		r.text = pair[1]
		r.position = Vector2(150, y)
		r.add_theme_color_override("font_color", Color("e8e0f0"))
		panel.add_child(r)
		y += 18.0
	_list = MenuList.new()
	_list.row_width = 120
	_list.position = Vector2((panel.size.x - 120) * 0.5, panel.size.y - 34)
	_list.add_button("Volver", close)
	_list.cancelled.connect(close)
	panel.add_child(_list)


func open() -> void:
	visible = true
	_list.active = true


func close() -> void:
	visible = false
	_list.active = false
	closed.emit()
