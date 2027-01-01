class_name GalleryPanel
extends Control
## Galería de objetos: todos los del catálogo en una rejilla. Los recogidos alguna vez se ven
## con su nombre y descripción; los demás salen como silueta (y en rojo si aún los bloquea un
## logro). Detrás van los reactivos, que se apuntan al beberlos. Se abre desde el título.

signal closed

const PANEL_SIZE: Vector2 = Vector2(600, 330)
const CELL: int = 28
const COLS: int = 19

var _panel: PixelPanel
var _grid: Grid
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
	_panel.size = PANEL_SIZE
	_panel.position = (Vector2(640, 360) - PANEL_SIZE) * 0.5
	add_child(_panel)
	_grid = Grid.new()
	_grid.position = Vector2((PANEL_SIZE.x - COLS * CELL) * 0.5, 38)
	_grid.size = Vector2(COLS * CELL, PANEL_SIZE.y - 38 - 40)
	_panel.add_child(_grid)
	_list = MenuList.new()
	_list.row_width = 120
	_list.position = Vector2((PANEL_SIZE.x - 120) * 0.5, PANEL_SIZE.y - 32)
	_list.add_button("MENU_BACK", close)
	_list.cancelled.connect(close)
	_panel.add_child(_list)


func open() -> void:
	_grid.items = ContentDB.items().duplicate()
	_grid.items.append_array(Reagents.gallery_items())
	_grid.selected = clampi(_grid.selected, 0, maxi(0, _grid.items.size() - 1))
	var known: int = discovered_count(Progress.data) + Progress.data.reagents_known.size()
	_panel.title = tr("GALLERY_TITLE") % [known, _grid.items.size()]
	_panel.queue_redraw()
	_grid.queue_redraw()
	visible = true
	_list.active = true
	_grid.active = true


func close() -> void:
	visible = false
	_list.active = false
	_grid.active = false
	closed.emit()


## Objetos del catálogo que ya están en la galería (los ids viejos o desconocidos no cuentan).
static func discovered_count(d: ProgressData) -> int:
	var n: int = 0
	for it: ItemData in ContentDB.items():
		if d.is_discovered(it.id):
			n += 1
	return n


## Qué se sabe de un objeto: "known" (recogido), "locked" (lo bloquea un logro) o "unknown".
static func item_state(it: ItemData, d: ProgressData) -> String:
	var reagent: StringName = Reagents.id_of_item(it)
	if reagent != &"":
		return "known" if d.reagents_known.has(reagent) else "unknown"
	if d.is_discovered(it.id):
		return "known"
	if Unlocks.ITEMS.has(it.id) and not d.has(Unlocks.ITEMS[it.id]):
		return "locked"
	return "unknown"


## Rejilla de iconos con la ficha del seleccionado debajo. Flechas, stick o cruceta mueven
## la selección; el ratón y el dedo la eligen tocando.
class Grid extends Control:
	const OUTLINE: Color = Color("140e1a")
	const GOLD: Color = Color("f0c548")

	var items: Array[ItemData] = []
	var selected: int = 0
	var active: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func rows() -> int:
		@warning_ignore("integer_division")
		return (items.size() + COLS - 1) / COLS

	func cell_at(pos: Vector2) -> int:
		if pos.x < 0 or pos.y < 0:
			return -1
		@warning_ignore("integer_division")
		var col: int = int(pos.x) / CELL
		@warning_ignore("integer_division")
		var row: int = int(pos.y) / CELL
		var i: int = row * COLS + col
		return i if col < COLS and row < rows() and i < items.size() else -1

	func move(dx: int, dy: int) -> void:
		if items.is_empty():
			return
		var col: int = selected % COLS
		@warning_ignore("integer_division")
		var row: int = selected / COLS
		col = wrapi(col + dx, 0, COLS)
		row = wrapi(row + dy, 0, rows())
		var i: int = mini(row * COLS + col, items.size() - 1)
		if i != selected:
			selected = i
			Audio.play(&"menu_move", -14.0)
			queue_redraw()

	func _input(event: InputEvent) -> void:
		if not active or not is_visible_in_tree():
			return
		if _pressed(event, ["ui_left", "move_left", "shoot_left"]):
			move(-1, 0)
		elif _pressed(event, ["ui_right", "move_right", "shoot_right"]):
			move(1, 0)
		elif _pressed(event, ["ui_up", "move_up", "shoot_up"]):
			move(0, -1)
		elif _pressed(event, ["ui_down", "move_down", "shoot_down"]):
			move(0, 1)
		else:
			return
		get_viewport().set_input_as_handled()

	func _pressed(event: InputEvent, actions: Array) -> bool:
		for a: String in actions:
			if InputMap.has_action(a) and event.is_action_pressed(a, true):
				return true
		return false

	func _gui_input(event: InputEvent) -> void:
		if not active:
			return
		var pos: Vector2 = Vector2(-1, -1)
		if event is InputEventMouseMotion:
			pos = (event as InputEventMouseMotion).position
		elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			pos = (event as InputEventMouseButton).position
		var i: int = cell_at(pos)
		if i >= 0 and i != selected:
			selected = i
			Audio.play(&"menu_move", -14.0)
			queue_redraw()

	func _draw() -> void:
		var d: ProgressData = Progress.data
		for i: int in items.size():
			var it: ItemData = items[i]
			@warning_ignore("integer_division")
			var pos: Vector2 = Vector2((i % COLS) * CELL, (i / COLS) * CELL)
			var state: String = GalleryPanel.item_state(it, d)
			draw_rect(Rect2(pos + Vector2.ONE, Vector2(CELL - 2, CELL - 2)), Color(1, 1, 1, 0.06 if state == "known" else 0.025))
			draw_texture(Art.item_icon(it), pos + Vector2.ONE, _tint(state))
			if i == selected:
				draw_rect(Rect2(pos, Vector2(CELL, CELL)), GOLD, false, 1.0)
		if items.is_empty():
			return
		_draw_detail(items[selected], GalleryPanel.item_state(items[selected], d))

	func _tint(state: String) -> Color:
		match state:
			"known":
				return Color.WHITE
			"locked":
				return Color(0.35, 0.06, 0.1, 0.9)
		return Color(0, 0, 0, 0.75)

	## Ficha: icono grande, nombre, tipo y descripción (o cómo conseguirlo).
	func _draw_detail(it: ItemData, state: String) -> void:
		var top: float = rows() * CELL + 10.0
		var box: Rect2 = Rect2(0, top, size.x, 70)
		draw_rect(box, Color(1, 1, 1, 0.04))
		draw_texture_rect(Art.item_icon(it), Rect2(Vector2(6, top + 9), Vector2(52, 52)), false, _tint(state))
		var font: Font = get_theme_default_font()
		var x: float = 68.0
		var reagent: StringName = Reagents.id_of_item(it)
		if reagent != &"":
			if state == "known":
				_text(font, Vector2(x, top + 16), Reagents.display_name(reagent), GOLD)
				_text(font, Vector2(x, top + 30), tr("PAUSE_REAGENT_KIND"), Color("e07080") if Reagents.is_bad(reagent) else Color("f0a0d0"))
				_text(font, Vector2(x, top + 44), Reagents.effect_text(reagent), Color("7ee08a"))
				_text(font, Vector2(x, top + 58), Reagents.description(reagent), Color("9a90b0"))
			else:
				_text(font, Vector2(x, top + 16), tr("GALLERY_REAGENT_UNKNOWN"), Color("9a90b0"))
				_text(font, Vector2(x, top + 30), tr("GALLERY_REAGENT_UNKNOWN_DESC"), Color("6a6080"))
			return
		if state == "known":
			_text(font, Vector2(x, top + 16), I18n.item_name(it), GOLD)
			var kind: String = tr("GALLERY_ACTIVE") % it.charge if it.active else tr("GALLERY_PASSIVE")
			_text(font, Vector2(x, top + 30), kind, Color("9ad0ff") if it.active else Color("c8bce0"))
			_text(font, Vector2(x, top + 44), ItemEffects.summary(it.id), Color("7ee08a"))
			_text(font, Vector2(x, top + 58), I18n.item_description(it), Color("9a90b0"))
		elif state == "locked":
			_text(font, Vector2(x, top + 16), "???", Color("e07080"))
			var ach: Dictionary = Achievements.find(Unlocks.ITEMS[it.id])
			_text(font, Vector2(x, top + 30), tr("GALLERY_LOCKED") % I18n.achievement_name(ach), Color("e07080"))
			_text(font, Vector2(x, top + 44), I18n.achievement_desc(ach), Color("9a90b0"))
		else:
			_text(font, Vector2(x, top + 16), tr("GALLERY_UNKNOWN"), Color("9a90b0"))
			_text(font, Vector2(x, top + 30), tr("GALLERY_UNKNOWN_DESC"), Color("6a6080"))

	func _text(font: Font, pos: Vector2, t: String, col: Color) -> void:
		draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, size.x - pos.x - 4, 8, 4, OUTLINE)
		draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, size.x - pos.x - 4, 8, col)
