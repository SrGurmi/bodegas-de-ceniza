class_name StatsPanel
extends Control
## Estadísticas de todas las partidas. Se abre desde el título.

signal closed

const PANEL_SIZE: Vector2 = Vector2(600, 300)
const LABEL_COLOR: Color = Color("f0c548")
const VALUE_COLOR: Color = Color("e8e0f0")

var _panel: PixelPanel
var _rows: Control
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
	_panel = PixelPanel.new()
	_panel.title = "Estadísticas"
	_panel.size = PANEL_SIZE
	_panel.position = (Vector2(640, 360) - PANEL_SIZE) * 0.5
	add_child(_panel)
	_rows = Control.new()
	_panel.add_child(_rows)
	_list = MenuList.new()
	_list.row_width = 120
	_list.position = Vector2((PANEL_SIZE.x - 120) * 0.5, PANEL_SIZE.y - 32)
	_list.add_button("Volver", close)
	_list.cancelled.connect(close)
	_panel.add_child(_list)


func open() -> void:
	_fill()
	visible = true
	_list.active = true


func close() -> void:
	visible = false
	_list.active = false
	closed.emit()


## Filas de texto (etiqueta, valor) en dos columnas: totales a la izquierda, muertes por planta
## y desafío diario a la derecha.
static func lines(d: ProgressData, today_best: Dictionary) -> Array:
	var left: Array = [
		["Partidas", str(d.runs)],
		["Victorias", str(d.victories)],
		["Muertes", str(d.deaths)],
		["Enemigos vencidos", str(d.enemies_killed)],
		["Jefes vencidos", str(d.bosses_killed)],
		["Objetos encontrados", str(d.items_found)],
		["Planta más honda", str(d.best_floor) if d.best_floor > 0 else "-"],
		["Mejor tiempo", format_time(d.best_time) if d.best_time > 0.0 else "-"],
		["Logros", "%d/%d" % [d.achievements.size(), Achievements.LIST.size()]],
	]
	var right: Array = [["Muertes por planta", ""]]
	for f: int in range(1, ProgressData.FLOORS + 1):
		right.append(["  " + String(SpritesWorld.theme(f)["name"]), str(int(d.deaths_by_floor.get(f, 0)))])
	right.append(["", ""])
	right.append(["Desafío de hoy", ""])
	right.append(["  " + daily_text(today_best), ""])
	return [left, right]


static func daily_text(best: Dictionary) -> String:
	if best.is_empty():
		return "sin jugar"
	if bool(best["victory"]):
		return "victoria %s" % format_time(float(best["time"]))
	return "planta %d" % int(best["floor"])


static func format_time(seconds: float) -> String:
	var total: int = int(seconds)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [total / 60, total % 60]


func _fill() -> void:
	for c: Node in _rows.get_children():
		c.queue_free()
	var cols: Array = lines(Progress.data, Progress.daily_best_today())
	var x0: Array[float] = [28.0, 316.0]
	var value_x: Array[float] = [216.0, 520.0]
	for ci: int in cols.size():
		var y: float = 46.0
		for pair: Array in cols[ci]:
			if pair[0] != "":
				var heading: bool = ci == 0 or not String(pair[0]).begins_with(" ")
				_label(pair[0], Vector2(x0[ci], y), LABEL_COLOR if heading else Color("c8bce0"))
			if pair[1] != "":
				_label(pair[1], Vector2(value_x[ci], y), VALUE_COLOR)
			y += 18.0


func _label(text: String, pos: Vector2, color: Color) -> void:
	var l: Label = Label.new()
	l.text = text
	l.position = pos
	l.add_theme_color_override("font_color", color)
	_rows.add_child(l)
