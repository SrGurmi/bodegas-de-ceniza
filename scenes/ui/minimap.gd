extends Control
## Minimapa: solo salas visitadas o adyacentes a una visitada, con iconos por tipo.

const CELL: Vector2 = Vector2(10, 7)
const PITCH: Vector2 = Vector2(11, 8)
const COLS: int = 7
const ROWS: int = 7
const FRAME: Color = Color("140e1a")

var _layout: FloorLayout
var _current: Vector2i = Vector2i.ZERO


func _ready() -> void:
	Events.floor_generated.connect(_on_floor)
	Events.room_entered.connect(_on_room_entered)
	Events.room_cleared.connect(func(_c: Vector2i) -> void: queue_redraw())
	Events.secret_revealed.connect(queue_redraw)
	Events.map_reveal_requested.connect(_on_reveal)
	Events.item_collected.connect(func(_i: Resource) -> void:
		if Game.has_flag(&"map"):
			_on_reveal(false))


func _on_floor(layout: FloorLayout) -> void:
	_layout = layout
	if Game.has_flag(&"map"):
		_layout.map_revealed = true
	queue_redraw()


func _on_reveal(include_secret: bool) -> void:
	if _layout == null:
		return
	_layout.map_revealed = true
	if include_secret:
		_layout.secret_shown = true
	queue_redraw()


func _on_room_entered(cell: Vector2i) -> void:
	_current = cell
	queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	var center_offset: Vector2 = Vector2(COLS / 2, ROWS / 2)
	var area: Vector2 = Vector2(COLS, ROWS) * PITCH + Vector2(3, 3)
	draw_rect(Rect2(Vector2.ZERO, area), Color(0.03, 0.02, 0.05, 0.55))
	draw_rect(Rect2(Vector2.ZERO, area), Color(0.6, 0.55, 0.65, 0.5), false, 1.0)
	for info: FloorLayout.RoomInfo in _layout.rooms.values():
		if not _is_known(info):
			continue
		var rel: Vector2 = Vector2(info.cell - _current) + center_offset
		if rel.x < 0 or rel.y < 0 or rel.x >= COLS or rel.y >= ROWS:
			continue
		var pos: Vector2 = rel * PITCH + Vector2(2, 2)
		var fill: Color = Color(0.62, 0.58, 0.68) if info.visited else Color(0.3, 0.27, 0.35)
		if info.cell == _current:
			fill = Color(0.98, 0.95, 0.88)
		draw_rect(Rect2(pos - Vector2(1, 1), CELL + Vector2(2, 2)), FRAME)
		draw_rect(Rect2(pos, CELL), fill)
		draw_rect(Rect2(pos, Vector2(CELL.x, 1)), fill.lightened(0.2))
		var icon: Color = _icon_color(info)
		if info.kind == FloorLayout.RoomKind.ALTAR:
			# Vela encendida
			draw_rect(Rect2(pos + Vector2(3, 0), Vector2(4, 6)), FRAME)
			draw_rect(Rect2(pos + Vector2(4, 2), Vector2(2, 3)), icon)
			draw_rect(Rect2(pos + Vector2(4, 1), Vector2(2, 1)), Color("ffb03a"))
		elif info.kind == FloorLayout.RoomKind.GAMBLE:
			# Dado con dos puntos
			draw_rect(Rect2(pos + Vector2(2, 1), Vector2(7, 4)), FRAME)
			draw_rect(Rect2(pos + Vector2(3, 2), Vector2(2, 2)), icon)
			draw_rect(Rect2(pos + Vector2(6, 2), Vector2(2, 2)), icon)
		elif info.kind == FloorLayout.RoomKind.CRUCIBLE:
			# Caldero
			draw_rect(Rect2(pos + Vector2(2, 1), Vector2(6, 5)), FRAME)
			draw_rect(Rect2(pos + Vector2(3, 2), Vector2(4, 2)), icon)
			draw_rect(Rect2(pos + Vector2(4, 4), Vector2(2, 1)), icon)
		elif info.kind == FloorLayout.RoomKind.LAB:
			# Matraz
			draw_rect(Rect2(pos + Vector2(3, 0), Vector2(4, 6)), FRAME)
			draw_rect(Rect2(pos + Vector2(4, 1), Vector2(2, 2)), icon)
			draw_rect(Rect2(pos + Vector2(3, 3), Vector2(4, 2)), icon)
		elif info.kind == FloorLayout.RoomKind.TRANSMUTE:
			# Anillo
			draw_rect(Rect2(pos + Vector2(2, 0), Vector2(6, 6)), FRAME)
			draw_rect(Rect2(pos + Vector2(3, 1), Vector2(4, 4)), icon)
			draw_rect(Rect2(pos + Vector2(4, 2), Vector2(2, 2)), FRAME)
		elif icon.a > 0.0:
			draw_rect(Rect2(pos + Vector2(3, 1), Vector2(4, 4)), FRAME)
			draw_rect(Rect2(pos + Vector2(4, 2), Vector2(2, 2)), icon)


func _is_known(info: FloorLayout.RoomInfo) -> bool:
	if info.kind == FloorLayout.RoomKind.SECRET:
		if _layout.secret_shown:
			return true
		if not _layout.secret_revealed:
			return false
	if info.visited or _layout.map_revealed:
		return true
	for n: Vector2i in info.neighbors:
		var ni: FloorLayout.RoomInfo = _layout.get_room(n)
		if ni != null and ni.visited and ni.kind != FloorLayout.RoomKind.SECRET:
			return true
	return false


func _icon_color(info: FloorLayout.RoomInfo) -> Color:
	if info.kind == FloorLayout.RoomKind.NORMAL or info.kind == FloorLayout.RoomKind.START:
		return Color(0, 0, 0, 0)
	return Sprites.room_accent(info.kind)
