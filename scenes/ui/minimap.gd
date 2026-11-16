extends Control
## Minimapa: solo salas visitadas o adyacentes a una visitada, con iconos por tipo.

const CELL: Vector2 = Vector2(7, 5)
const PITCH: Vector2 = Vector2(8, 6)
const COLS: int = 9
const ROWS: int = 7

var _layout: FloorLayout
var _current: Vector2i = Vector2i.ZERO


func _ready() -> void:
	Events.floor_generated.connect(_on_floor)
	Events.room_entered.connect(_on_room_entered)
	Events.room_cleared.connect(func(_c: Vector2i) -> void: queue_redraw())
	Events.secret_revealed.connect(queue_redraw)


func _on_floor(layout: FloorLayout) -> void:
	_layout = layout
	queue_redraw()


func _on_room_entered(cell: Vector2i) -> void:
	_current = cell
	queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	var origin: Vector2 = Vector2(0, 0)
	var center_offset: Vector2 = Vector2(COLS / 2, ROWS / 2)
	draw_rect(Rect2(Vector2.ZERO, Vector2(COLS, ROWS) * PITCH + Vector2(1, 1)), Color(0, 0, 0, 0.45))
	for info: FloorLayout.RoomInfo in _layout.rooms.values():
		if not _is_known(info):
			continue
		var rel: Vector2 = Vector2(info.cell - _current) + center_offset
		if rel.x < 0 or rel.y < 0 or rel.x >= COLS or rel.y >= ROWS:
			continue
		var pos: Vector2 = origin + rel * PITCH + Vector2(1, 1)
		var fill: Color = Color(0.55, 0.5, 0.6) if info.visited else Color(0.28, 0.25, 0.32)
		if info.cell == _current:
			fill = Color(0.95, 0.92, 0.85)
		draw_rect(Rect2(pos, CELL), fill)
		var icon: Color = _icon_color(info)
		if icon.a > 0.0:
			draw_rect(Rect2(pos + Vector2(2, 1), Vector2(3, 3)), icon)


func _is_known(info: FloorLayout.RoomInfo) -> bool:
	if info.kind == FloorLayout.RoomKind.SECRET and not _layout.secret_revealed:
		return false
	if info.visited:
		return true
	for n: Vector2i in info.neighbors:
		var ni: FloorLayout.RoomInfo = _layout.get_room(n)
		if ni != null and ni.visited and ni.kind != FloorLayout.RoomKind.SECRET:
			return true
	return false


func _icon_color(info: FloorLayout.RoomInfo) -> Color:
	match info.kind:
		FloorLayout.RoomKind.BOSS: return Sprites.PAL["r"]
		FloorLayout.RoomKind.TREASURE: return Sprites.PAL["y"]
		FloorLayout.RoomKind.SHOP: return Sprites.PAL["g"]
		FloorLayout.RoomKind.SECRET: return Sprites.PAL["c"]
		FloorLayout.RoomKind.CHALLENGE: return Sprites.PAL["p"]
	return Color(0, 0, 0, 0)
