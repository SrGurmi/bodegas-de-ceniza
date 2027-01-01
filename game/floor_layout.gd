class_name FloorLayout
extends RefCounted
## Resultado del generador de plantas: rejilla de salas conectadas.
## Lógica pura (sin nodos) para poder testearla con GUT.

## CRUCIBLE (crisol maldito), LAB (laboratorio del maestro) y TRANSMUTE (pila de transmutación)
## son las salas de alquimia opcionales.
enum RoomKind { START, NORMAL, TREASURE, SHOP, BOSS, SECRET, CHALLENGE, ALTAR, GAMBLE, CRUCIBLE, LAB, TRANSMUTE }

class RoomInfo:
	var cell: Vector2i
	var kind: RoomKind = RoomKind.NORMAL
	var distance: int = 0
	var template_id: String = ""
	var neighbors: Array[Vector2i] = []
	var cleared: bool = false
	var visited: bool = false
	## Estado persistente de la sala (recogibles en el suelo, cofres abiertos...). Hito 4.
	var state: Dictionary = {}

var seed_value: int = 0
var rooms: Dictionary = {}  # Vector2i -> RoomInfo
var start_cell: Vector2i = Vector2i.ZERO
var boss_cell: Vector2i = Vector2i.ZERO
var secret_cell: Vector2i = Vector2i(999, 999)
## Mapa revelado por objetos (lupa, brújula). La sala secreta solo se marca con `secret_shown`.
var map_revealed: bool = false
var secret_shown: bool = false
var secret_revealed: bool = false
## Puertas con llave ya abiertas, por pareja de celdas.
var open_edges: Dictionary = {}


static func edge_key(a: Vector2i, b: Vector2i) -> String:
	var lo: Vector2i = a if (a.x < b.x or (a.x == b.x and a.y < b.y)) else b
	var hi: Vector2i = b if lo == a else a
	return "%d,%d|%d,%d" % [lo.x, lo.y, hi.x, hi.y]


func open_edge(a: Vector2i, b: Vector2i) -> void:
	open_edges[edge_key(a, b)] = true


func is_edge_open(a: Vector2i, b: Vector2i) -> bool:
	return open_edges.has(edge_key(a, b))


func has_room(cell: Vector2i) -> bool:
	return rooms.has(cell)


func get_room(cell: Vector2i) -> RoomInfo:
	return rooms.get(cell)


func room_count() -> int:
	return rooms.size()


func has_secret() -> bool:
	return rooms.has(secret_cell)


func max_distance() -> int:
	var best: int = 0
	for info: RoomInfo in rooms.values():
		if info.kind != RoomKind.SECRET:
			best = maxi(best, info.distance)
	return best


func rooms_of_kind(kind: RoomKind) -> Array[RoomInfo]:
	var out: Array[RoomInfo] = []
	for info: RoomInfo in rooms.values():
		if info.kind == kind:
			out.append(info)
	return out


## Todas las salas alcanzables desde el inicio siguiendo `neighbors`.
func reachable_from_start() -> Array[Vector2i]:
	var seen: Array[Vector2i] = [start_cell]
	var head: int = 0
	while head < seen.size():
		var info: RoomInfo = rooms[seen[head]]
		head += 1
		for n: Vector2i in info.neighbors:
			if not seen.has(n):
				seen.append(n)
	return seen


static func kind_name(kind: RoomKind) -> StringName:
	match kind:
		RoomKind.START: return &"start"
		RoomKind.NORMAL: return &"normal"
		RoomKind.TREASURE: return &"treasure"
		RoomKind.SHOP: return &"shop"
		RoomKind.BOSS: return &"boss"
		RoomKind.SECRET: return &"secret"
		RoomKind.CHALLENGE: return &"challenge"
		RoomKind.ALTAR: return &"altar"
		RoomKind.GAMBLE: return &"gamble"
		RoomKind.CRUCIBLE: return &"crucible"
		RoomKind.LAB: return &"lab"
		RoomKind.TRANSMUTE: return &"transmute"
	return &"normal"
