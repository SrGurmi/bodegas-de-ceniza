class_name FloorLayout
extends RefCounted
## Resultado del generador de plantas: rejilla de salas conectadas.
## Lógica pura (sin nodos) para poder testearla con GUT. Se completa en el hito 3.

enum RoomKind { START, NORMAL, TREASURE, SHOP, BOSS, SECRET, CHALLENGE }

class RoomInfo:
	var cell: Vector2i
	var kind: RoomKind = RoomKind.NORMAL
	var distance: int = 0
	var template_id: String = ""
	var neighbors: Array[Vector2i] = []
	var cleared: bool = false
	var visited: bool = false

var seed_value: int = 0
var rooms: Dictionary = {}  # Vector2i -> RoomInfo
var start_cell: Vector2i = Vector2i.ZERO
var boss_cell: Vector2i = Vector2i.ZERO


func has_room(cell: Vector2i) -> bool:
	return rooms.has(cell)


func get_room(cell: Vector2i) -> RoomInfo:
	return rooms.get(cell)


func room_count() -> int:
	return rooms.size()
