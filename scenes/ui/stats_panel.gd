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
	_panel.title = "STATS_TITLE"
	_panel.size = PANEL_SIZE
	_panel.position = (Vector2(640, 360) - PANEL_SIZE) * 0.5
	add_child(_panel)
	_rows = Control.new()
	_panel.add_child(_rows)
	_list = MenuList.new()
	_list.row_width = 120
	_list.position = Vector2((PANEL_SIZE.x - 120) * 0.5, PANEL_SIZE.y - 32)
	_list.add_button("MENU_BACK", close)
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
		[_t("STATS_RUNS"), str(d.runs)],
		[_t("STATS_VICTORIES"), str(d.victories)],
		[_t("STATS_DEATHS"), str(d.deaths)],
		[_t("STATS_KILLS"), str(d.enemies_killed)],
		[_t("STATS_BOSSES"), str(d.bosses_killed)],
		[_t("STATS_ITEMS"), str(d.items_found)],
		[_t("STATS_BEST_FLOOR"), str(d.best_floor) if d.best_floor > 0 else "-"],
		[_t("STATS_BEST_TIME"), format_time(d.best_time) if d.best_time > 0.0 else "-"],
		[_t("STATS_ACHIEVEMENTS"), "%d/%d" % [d.achievements.size(), Achievements.LIST.size()]],
		[_t("STATS_BEST_NORMAL"), mode_text(d.best_for_mode("normal"))],
		[_t("STATS_BEST_ASH"), mode_text(d.best_for_mode("ash"))],
	]
	var right: Array = [[_t("STATS_DEATHS_BY_FLOOR"), ""]]
	for f: int in range(1, ProgressData.FLOORS + 1):
		right.append(["  " + I18n.floor_name(f), str(int(d.deaths_by_floor.get(f, 0)))])
	right.append(["", ""])
	right.append([_t("STATS_DAILY"), ""])
	right.append(["  " + daily_text(today_best), ""])
	return [left, right]


## Mejor resultado de un modo, corto: el tiempo si se ganó, la planta si no.
static func mode_text(best: Dictionary) -> String:
	if best.is_empty():
		return "-"
	if bool(best["victory"]):
		return _t("STATS_DAILY_WIN") % format_time(float(best["time"]))
	return _t("STATS_DAILY_FLOOR") % int(best["floor"])


static func daily_text(best: Dictionary) -> String:
	if best.is_empty():
		return _t("STATS_DAILY_NONE")
	if bool(best["victory"]):
		return _t("STATS_DAILY_WIN") % format_time(float(best["time"]))
	return _t("STATS_DAILY_FLOOR") % int(best["floor"])


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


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
