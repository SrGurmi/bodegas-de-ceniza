class_name FloorGenerator
extends RefCounted
## Generador de plantas. Lógica pura: solo depende del RandomNumberGenerator recibido.
##
## Algoritmo:
## 1. Desde la sala inicial se ramifica eligiendo una sala existente al azar y una dirección.
##    Solo se acepta una celda si tiene exactamente un vecino ya generado: el grafo es un árbol
##    (sin bucles). La sala secreta puede añadir bucles al conectarse a varias salas.
## 2. Distancias por BFS desde el inicio. Los callejones sin salida se ordenan por distancia:
##    el más lejano es el jefe; los siguientes, tesoro, tienda y (a veces) desafío. Si sobran
##    callejones, a veces un altar (el más lejano que quede) y una mesa de apuestas (el más cercano).
##    Después, a veces una sala de alquimia (crisol maldito, laboratorio o pila de transmutación)
##    en un callejón que sobre o, si no queda ninguno, en uno nuevo que no pase la distancia del jefe.
## 3. La sala secreta va en una celda vacía con el máximo número de vecinos (3 o más si se puede),
##    nunca junto al jefe.
## 4. A cada sala se le asigna una plantilla por tipo y dificultad (según distancia y planta).

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const BOUNDS: Rect2i = Rect2i(-4, -3, 9, 7)
const MIN_ROOMS: int = 10
const MAX_ROOMS: int = 15
const MAX_ATTEMPTS: int = 2000
const CHALLENGE_CHANCE: float = 0.5
const ALTAR_CHANCE: float = 0.4
const GAMBLE_CHANCE: float = 0.45
## Salas de alquimia opcionales: [tipo, primera planta, última planta, peso].
const ALCHEMY_ROOMS: Array = [
	[FloorLayout.RoomKind.LAB, 1, 3, 1.0],
	[FloorLayout.RoomKind.CRUCIBLE, 2, 4, 1.0],
	[FloorLayout.RoomKind.TRANSMUTE, 1, 4, 1.2],
]
## Probabilidad de una sala de alquimia por planta, y de una segunda desde ALCHEMY_SECOND_FROM_FLOOR.
const ALCHEMY_CHANCE: float = 0.5
const ALCHEMY_SECOND_CHANCE: float = 0.3
const ALCHEMY_SECOND_FROM_FLOOR: int = 3


static func generate(rng: RandomNumberGenerator, floor_number: int,
		min_rooms: int = MIN_ROOMS, max_rooms: int = MAX_ROOMS) -> FloorLayout:
	var layout: FloorLayout = FloorLayout.new()
	# La secreta se suma aparte: el objetivo cuenta inicio, normales y especiales.
	var target: int = rng.randi_range(min_rooms, max_rooms) - 1
	var start: Vector2i = Vector2i.ZERO
	layout.start_cell = start
	_add_room(layout, start, FloorLayout.RoomKind.START)
	var cells: Array[Vector2i] = [start]

	var attempts: int = 0
	while cells.size() < target and attempts < MAX_ATTEMPTS:
		attempts += 1
		var from: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var dir: Vector2i = DIRS[rng.randi_range(0, DIRS.size() - 1)]
		var c: Vector2i = from + dir
		if layout.rooms.has(c) or not BOUNDS.has_point(c):
			continue
		if _occupied_neighbors(layout, c).size() != 1:
			continue
		_add_room(layout, c, FloorLayout.RoomKind.NORMAL)
		_connect(layout, from, c)
		cells.append(c)

	_compute_distances(layout)
	_assign_special_rooms(layout, rng, floor_number)
	_place_secret_room(layout, rng)
	_compute_distances(layout)
	_assign_templates(layout, rng, floor_number)
	return layout


static func _add_room(layout: FloorLayout, cell: Vector2i, kind: FloorLayout.RoomKind) -> FloorLayout.RoomInfo:
	var info: FloorLayout.RoomInfo = FloorLayout.RoomInfo.new()
	info.cell = cell
	info.kind = kind
	layout.rooms[cell] = info
	return info


static func _connect(layout: FloorLayout, a: Vector2i, b: Vector2i) -> void:
	var ra: FloorLayout.RoomInfo = layout.rooms[a]
	var rb: FloorLayout.RoomInfo = layout.rooms[b]
	if not ra.neighbors.has(b):
		ra.neighbors.append(b)
	if not rb.neighbors.has(a):
		rb.neighbors.append(a)


static func _occupied_neighbors(layout: FloorLayout, cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in DIRS:
		if layout.rooms.has(cell + d):
			out.append(cell + d)
	return out


## Distancias por BFS. La sala secreta no cuenta como atajo: está oculta y no debe acercar al jefe.
static func _compute_distances(layout: FloorLayout) -> void:
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		info.distance = -1
	var queue: Array[Vector2i] = [layout.start_cell]
	layout.rooms[layout.start_cell].distance = 0
	var head: int = 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		var info: FloorLayout.RoomInfo = layout.rooms[c]
		for n: Vector2i in info.neighbors:
			var ni: FloorLayout.RoomInfo = layout.rooms[n]
			if ni.kind == FloorLayout.RoomKind.SECRET:
				continue
			if ni.distance == -1:
				ni.distance = info.distance + 1
				queue.append(n)
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		if info.kind == FloorLayout.RoomKind.SECRET:
			var best: int = 999
			for n: Vector2i in info.neighbors:
				best = mini(best, layout.rooms[n].distance + 1)
			info.distance = best


## Callejones sin salida (una sola conexión) que no sean el inicio, del más lejano al más cercano.
static func _dead_ends(layout: FloorLayout) -> Array[FloorLayout.RoomInfo]:
	var out: Array[FloorLayout.RoomInfo] = []
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		if info.kind == FloorLayout.RoomKind.NORMAL and info.neighbors.size() == 1:
			out.append(info)
	out.sort_custom(func(a: FloorLayout.RoomInfo, b: FloorLayout.RoomInfo) -> bool:
		if a.distance != b.distance:
			return a.distance > b.distance
		return a.cell.x < b.cell.x or (a.cell.x == b.cell.x and a.cell.y < b.cell.y))
	return out


static func _assign_special_rooms(layout: FloorLayout, rng: RandomNumberGenerator, floor_number: int = 1) -> void:
	var dead_ends: Array[FloorLayout.RoomInfo] = _dead_ends(layout)
	# Jefe: siempre la sala más lejana. Preferimos callejón; si no, cualquier sala a distancia máxima.
	var boss: FloorLayout.RoomInfo = null
	if not dead_ends.is_empty():
		boss = dead_ends[0]
		dead_ends.remove_at(0)
	else:
		boss = _farthest_normal(layout)
	boss.kind = FloorLayout.RoomKind.BOSS
	layout.boss_cell = boss.cell

	var wanted: Array[FloorLayout.RoomKind] = [FloorLayout.RoomKind.TREASURE, FloorLayout.RoomKind.SHOP]
	if dead_ends.size() >= 3 and rng.randf() < CHALLENGE_CHANCE:
		wanted.append(FloorLayout.RoomKind.CHALLENGE)
	# Tesoro y tienda prefieren callejones cercanos al inicio (los más lejanos quedan para explorar).
	# Si faltan callejones, nunca en el camino al jefe: sus puertas pueden ir con llave.
	var boss_path: Array[Vector2i] = _path_to_start(layout, boss)
	dead_ends.reverse()
	for kind: FloorLayout.RoomKind in wanted:
		var pick: FloorLayout.RoomInfo = null
		if not dead_ends.is_empty():
			pick = dead_ends.pop_front()
		else:
			pick = _farthest_normal(layout, boss_path)
			if pick == null:
				pick = _new_dead_end(layout, boss.distance)
			if pick == null:
				pick = _farthest_normal(layout)
		if pick != null:
			pick.kind = kind
	# Salas opcionales: solo en callejones que sobren, nunca a costa de las garantizadas.
	if not dead_ends.is_empty() and rng.randf() < ALTAR_CHANCE:
		var altar: FloorLayout.RoomInfo = dead_ends.pop_back()
		altar.kind = FloorLayout.RoomKind.ALTAR
	if not dead_ends.is_empty() and rng.randf() < GAMBLE_CHANCE:
		var gamble: FloorLayout.RoomInfo = dead_ends.pop_front()
		gamble.kind = FloorLayout.RoomKind.GAMBLE
	_place_alchemy_rooms(layout, rng, floor_number, dead_ends, boss.distance)


## Tipos de sala de alquimia que pueden salir en la planta.
static func alchemy_kinds(floor_number: int) -> Array[FloorLayout.RoomKind]:
	var out: Array[FloorLayout.RoomKind] = []
	for def: Array in ALCHEMY_ROOMS:
		if floor_number >= int(def[1]) and floor_number <= int(def[2]):
			out.append(def[0])
	return out


## Salas de alquimia: siempre en callejones (nunca en el camino al jefe), sin repetir tipo.
## Si no sobra ningún callejón se crea uno, mientras la planta no pase de MAX_ROOMS con la secreta.
static func _place_alchemy_rooms(layout: FloorLayout, rng: RandomNumberGenerator, floor_number: int,
		dead_ends: Array[FloorLayout.RoomInfo], boss_distance: int) -> void:
	var rolls: int = 1 if rng.randf() < ALCHEMY_CHANCE else 0
	if floor_number >= ALCHEMY_SECOND_FROM_FLOOR and rng.randf() < ALCHEMY_SECOND_CHANCE:
		rolls += 1
	var used: Array[FloorLayout.RoomKind] = []
	for i: int in rolls:
		var kind: int = _pick_alchemy_kind(rng, floor_number, used)
		if kind < 0:
			return
		var pick: FloorLayout.RoomInfo = null
		if not dead_ends.is_empty():
			pick = dead_ends.pop_back()
		elif layout.room_count() < MAX_ROOMS - 1:
			pick = _new_dead_end(layout, boss_distance)
		if pick == null:
			return
		pick.kind = kind as FloorLayout.RoomKind
		used.append(pick.kind)


static func _pick_alchemy_kind(rng: RandomNumberGenerator, floor_number: int, used: Array[FloorLayout.RoomKind]) -> int:
	var total: float = 0.0
	var options: Array = []
	for def: Array in ALCHEMY_ROOMS:
		if floor_number < int(def[1]) or floor_number > int(def[2]) or used.has(def[0]):
			continue
		options.append(def)
		total += float(def[3])
	if options.is_empty():
		return -1
	var roll: float = rng.randf() * total
	for def: Array in options:
		roll -= float(def[3])
		if roll <= 0.0:
			return int(def[0])
	return int(options[-1][0])


static func _farthest_normal(layout: FloorLayout, exclude: Array[Vector2i] = []) -> FloorLayout.RoomInfo:
	var best: FloorLayout.RoomInfo = null
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		if info.kind != FloorLayout.RoomKind.NORMAL or exclude.has(info.cell):
			continue
		if best == null or info.distance > best.distance:
			best = info
	return best


## Planta en cadena (todas las normales llevan al jefe): añade un callejón nuevo junto a la
## sala más honda posible sin pasar la distancia del jefe. Null si no cabe en ningún sitio.
static func _new_dead_end(layout: FloorLayout, boss_distance: int) -> FloorLayout.RoomInfo:
	var parent: FloorLayout.RoomInfo = null
	var cell: Vector2i = Vector2i.ZERO
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		if info.kind != FloorLayout.RoomKind.NORMAL and info.kind != FloorLayout.RoomKind.START:
			continue
		if info.distance >= boss_distance or (parent != null and info.distance <= parent.distance):
			continue
		for d: Vector2i in DIRS:
			var c: Vector2i = info.cell + d
			if not layout.rooms.has(c) and BOUNDS.has_point(c) and _occupied_neighbors(layout, c).size() == 1:
				parent = info
				cell = c
				break
	if parent == null:
		return null
	var room: FloorLayout.RoomInfo = _add_room(layout, cell, FloorLayout.RoomKind.NORMAL)
	room.distance = parent.distance + 1
	_connect(layout, parent.cell, cell)
	return room


## Salas entre `room` y el inicio (el grafo aún es un árbol: se baja por distancias).
static func _path_to_start(layout: FloorLayout, room: FloorLayout.RoomInfo) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var c: FloorLayout.RoomInfo = room
	while c != null and c.distance > 0:
		out.append(c.cell)
		var parent: FloorLayout.RoomInfo = null
		for n: Vector2i in c.neighbors:
			if layout.rooms[n].distance == c.distance - 1:
				parent = layout.rooms[n]
		c = parent
	return out


static func _place_secret_room(layout: FloorLayout, rng: RandomNumberGenerator) -> void:
	var best_count: int = 0
	var candidates: Array[Vector2i] = []
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		for d: Vector2i in DIRS:
			var c: Vector2i = info.cell + d
			if layout.rooms.has(c) or not BOUNDS.has_point(c):
				continue
			var around: Array[Vector2i] = _occupied_neighbors(layout, c)
			var touches_boss: bool = false
			for n: Vector2i in around:
				if layout.rooms[n].kind == FloorLayout.RoomKind.BOSS:
					touches_boss = true
			if touches_boss:
				continue
			if around.size() > best_count:
				best_count = around.size()
				candidates = [c]
			elif around.size() == best_count and not candidates.has(c):
				candidates.append(c)
	if candidates.is_empty():
		return
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x < b.x or (a.x == b.x and a.y < b.y))
	var cell: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
	_add_room(layout, cell, FloorLayout.RoomKind.SECRET)
	for n: Vector2i in _occupied_neighbors(layout, cell):
		_connect(layout, cell, n)
	layout.secret_cell = cell


static func _assign_templates(layout: FloorLayout, rng: RandomNumberGenerator, floor_number: int) -> void:
	var used: Array[String] = []
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		var kind_name: StringName = FloorLayout.kind_name(info.kind)
		var difficulty: int = 0
		if info.kind == FloorLayout.RoomKind.NORMAL or info.kind == FloorLayout.RoomKind.CHALLENGE:
			difficulty = clampi(1 + (info.distance - 1) / 2 + (floor_number - 1) / 2, 1, 3)
			if info.kind == FloorLayout.RoomKind.CHALLENGE:
				difficulty = 3
				kind_name = &"normal"
		var options: Array[String] = ContentDB.template_ids(kind_name, difficulty, floor_number)
		if options.is_empty():
			options = ContentDB.template_ids(kind_name, 3, floor_number)
		if options.is_empty():
			info.template_id = "start_01"
			continue
		# Evitar repetir plantilla en la misma planta mientras haya alternativas.
		var fresh: Array[String] = options.filter(func(id: String) -> bool: return not used.has(id))
		var pool: Array[String] = fresh if not fresh.is_empty() else options
		info.template_id = pool[rng.randi_range(0, pool.size() - 1)]
		used.append(info.template_id)
