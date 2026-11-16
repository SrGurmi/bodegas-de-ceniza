extends GutTest
## Generador de plantas: conectividad, jefe más lejano, tesoro y tienda, determinismo.

const SEEDS: int = 40


func _gen(seed_value: int, floor_number: int = 1) -> FloorLayout:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return FloorGenerator.generate(rng, floor_number)


func test_room_count_in_range() -> void:
	for s: int in range(1, SEEDS + 1):
		var layout: FloorLayout = _gen(s)
		assert_between(layout.room_count(), FloorGenerator.MIN_ROOMS, FloorGenerator.MAX_ROOMS + 1,
			"semilla %d: %d salas" % [s, layout.room_count()])


func test_all_rooms_connected() -> void:
	for s: int in range(1, SEEDS + 1):
		var layout: FloorLayout = _gen(s)
		var reachable: Array[Vector2i] = layout.reachable_from_start()
		assert_eq(reachable.size(), layout.room_count(), "semilla %d: salas inalcanzables" % s)


func test_neighbors_are_adjacent_and_symmetric() -> void:
	for s: int in range(1, SEEDS + 1):
		var layout: FloorLayout = _gen(s)
		for info: FloorLayout.RoomInfo in layout.rooms.values():
			for n: Vector2i in info.neighbors:
				assert_eq((n - info.cell).length_squared(), 1, "semilla %d: vecino no adyacente" % s)
				assert_true(layout.rooms[n].neighbors.has(info.cell), "semilla %d: conexión asimétrica" % s)


func test_boss_is_farthest_room() -> void:
	for s: int in range(1, SEEDS + 1):
		var layout: FloorLayout = _gen(s)
		var boss: FloorLayout.RoomInfo = layout.get_room(layout.boss_cell)
		assert_not_null(boss)
		assert_eq(boss.kind, FloorLayout.RoomKind.BOSS)
		assert_eq(boss.distance, layout.max_distance(), "semilla %d: el jefe no es la sala más lejana" % s)
		assert_eq(boss.neighbors.size(), 1, "semilla %d: la sala del jefe tiene más de una puerta" % s)


func test_has_treasure_and_shop() -> void:
	for s: int in range(1, SEEDS + 1):
		var layout: FloorLayout = _gen(s)
		assert_eq(layout.rooms_of_kind(FloorLayout.RoomKind.TREASURE).size(), 1, "semilla %d: tesoro" % s)
		assert_eq(layout.rooms_of_kind(FloorLayout.RoomKind.SHOP).size(), 1, "semilla %d: tienda" % s)
		assert_eq(layout.rooms_of_kind(FloorLayout.RoomKind.START).size(), 1, "semilla %d: inicio" % s)
		assert_eq(layout.rooms_of_kind(FloorLayout.RoomKind.BOSS).size(), 1, "semilla %d: jefe" % s)


func test_secret_room_is_well_placed() -> void:
	for s: int in range(1, SEEDS + 1):
		var layout: FloorLayout = _gen(s)
		assert_true(layout.has_secret(), "semilla %d: sin sala secreta" % s)
		var secret: FloorLayout.RoomInfo = layout.get_room(layout.secret_cell)
		assert_gt(secret.neighbors.size(), 0)
		assert_false(secret.neighbors.has(layout.boss_cell), "semilla %d: secreta junto al jefe" % s)


func test_every_room_has_template() -> void:
	for s: int in range(1, SEEDS + 1):
		var layout: FloorLayout = _gen(s)
		for info: FloorLayout.RoomInfo in layout.rooms.values():
			assert_ne(info.template_id, "", "semilla %d: sala sin plantilla" % s)


func test_same_seed_same_floor() -> void:
	for s: int in range(1, 10):
		var a: FloorLayout = _gen(s)
		var b: FloorLayout = _gen(s)
		assert_eq(a.room_count(), b.room_count())
		for cell: Vector2i in a.rooms.keys():
			assert_true(b.has_room(cell))
			assert_eq(a.get_room(cell).kind, b.get_room(cell).kind)
			assert_eq(a.get_room(cell).template_id, b.get_room(cell).template_id)
			assert_eq(a.get_room(cell).neighbors, b.get_room(cell).neighbors)


func test_different_seeds_differ() -> void:
	var a: FloorLayout = _gen(1)
	var b: FloorLayout = _gen(2)
	var same: bool = a.room_count() == b.room_count()
	if same:
		for cell: Vector2i in a.rooms.keys():
			if not b.has_room(cell) or a.get_room(cell).kind != b.get_room(cell).kind:
				same = false
				break
	assert_false(same, "dos semillas distintas dieron la misma planta")
