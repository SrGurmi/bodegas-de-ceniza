extends GutTest
## Salas de alquimia opcionales: crisol maldito, laboratorio del maestro y pila de transmutación.
## Generación (nunca bloquean el camino al jefe) y reglas de cada sala.

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")
const ALCHEMY: Array[FloorLayout.RoomKind] = [FloorLayout.RoomKind.CRUCIBLE, FloorLayout.RoomKind.LAB,
	FloorLayout.RoomKind.TRANSMUTE]
const SEEDS: int = 300


func before_each() -> void:
	Game.new_run(777)
	Game.god_mode = false


func after_each() -> void:
	Game.god_mode = false


func _gen(seed_value: int, floor_number: int) -> FloorLayout:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return FloorGenerator.generate(rng, floor_number)


## Salas alcanzables desde el inicio sin pasar por `blocked` (ni por la secreta).
func _reachable_avoiding(layout: FloorLayout, blocked: Array[Vector2i]) -> Array[Vector2i]:
	var seen: Array[Vector2i] = [layout.start_cell]
	var head: int = 0
	while head < seen.size():
		var info: FloorLayout.RoomInfo = layout.get_room(seen[head])
		head += 1
		for n: Vector2i in info.neighbors:
			if seen.has(n) or blocked.has(n) or layout.get_room(n).kind == FloorLayout.RoomKind.SECRET:
				continue
			seen.append(n)
	return seen


# ---------------------------------------------------------------- generación

func test_alchemy_rooms_never_block_the_boss() -> void:
	var counts: Dictionary = {}
	for floor_number: int in range(1, 5):
		for s: int in range(1, SEEDS + 1):
			var layout: FloorLayout = _gen(s * 13 + floor_number, floor_number)
			var where: String = "planta %d semilla %d" % [floor_number, s]
			var alchemy: Array[Vector2i] = []
			for kind: FloorLayout.RoomKind in ALCHEMY:
				var found: Array[FloorLayout.RoomInfo] = layout.rooms_of_kind(kind)
				assert_lte(found.size(), 1, "%s: %s repetida" % [where, FloorLayout.kind_name(kind)])
				for info: FloorLayout.RoomInfo in found:
					alchemy.append(info.cell)
					counts[kind] = int(counts.get(kind, 0)) + 1
					assert_true(FloorGenerator.alchemy_kinds(floor_number).has(kind),
						"%s: %s no toca en esta planta" % [where, FloorLayout.kind_name(kind)])
					var normal_neighbors: int = 0
					for n: Vector2i in info.neighbors:
						if layout.get_room(n).kind != FloorLayout.RoomKind.SECRET:
							normal_neighbors += 1
					assert_eq(normal_neighbors, 1, "%s: %s no es un callejón" % [where, FloorLayout.kind_name(kind)])
					assert_true(info.template_id.begins_with(String(FloorLayout.kind_name(kind))),
						"%s: plantilla %s" % [where, info.template_id])
			# Sin entrar en ninguna sala de alquimia se llega al jefe y a todas las salas normales.
			var reach: Array[Vector2i] = _reachable_avoiding(layout, alchemy)
			assert_true(reach.has(layout.boss_cell), "%s: el jefe queda detrás de una sala de alquimia" % where)
			for info: FloorLayout.RoomInfo in layout.rooms.values():
				if info.kind != FloorLayout.RoomKind.SECRET and not alchemy.has(info.cell):
					assert_true(reach.has(info.cell), "%s: %s detrás de una sala de alquimia" % [where, info.cell])
			# Las garantías de siempre.
			assert_between(layout.room_count(), FloorGenerator.MIN_ROOMS, FloorGenerator.MAX_ROOMS + 1, where)
			assert_eq(layout.reachable_from_start().size(), layout.room_count(), where)
			var boss: FloorLayout.RoomInfo = layout.get_room(layout.boss_cell)
			assert_eq(boss.distance, layout.max_distance(), "%s: el jefe no es la más lejana" % where)
			assert_eq(layout.rooms_of_kind(FloorLayout.RoomKind.TREASURE).size(), 1, where)
			assert_eq(layout.rooms_of_kind(FloorLayout.RoomKind.SHOP).size(), 1, where)
	for kind: FloorLayout.RoomKind in ALCHEMY:
		assert_gt(int(counts.get(kind, 0)), 100, "%s casi nunca sale" % FloorLayout.kind_name(kind))
		assert_lt(int(counts.get(kind, 0)), SEEDS * 3, "%s debería ser opcional" % FloorLayout.kind_name(kind))


func test_alchemy_kinds_by_floor() -> void:
	assert_false(FloorGenerator.alchemy_kinds(1).has(FloorLayout.RoomKind.CRUCIBLE), "sin crisol en la planta 1")
	assert_false(FloorGenerator.alchemy_kinds(4).has(FloorLayout.RoomKind.LAB), "sin laboratorio en la planta 4")
	for f: int in range(1, 5):
		assert_true(FloorGenerator.alchemy_kinds(f).has(FloorLayout.RoomKind.TRANSMUTE), "pila en la planta %d" % f)


func test_alchemy_templates_exist() -> void:
	for kind: FloorLayout.RoomKind in ALCHEMY:
		var ids: Array[String] = ContentDB.template_ids(FloorLayout.kind_name(kind), 0)
		assert_false(ids.is_empty(), "plantilla de %s" % FloorLayout.kind_name(kind))
		assert_not_null(ContentDB.template_scene(ids[0]))


# ---------------------------------------------------------------- salas

func _room(kind: FloorLayout.RoomKind, floor_number: int = 2) -> Room:
	var room: Room = ROOM_SCENE.instantiate()
	room.kind = kind
	add_child_autofree(room)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var id: String = ContentDB.template_ids(FloorLayout.kind_name(kind), 0)[0]
	room.build(ContentDB.template_scene(id), rng, floor_number)
	room.add_door(Vector2i.DOWN, FloorLayout.RoomKind.NORMAL, Door.DoorState.OPEN)
	room.build_walls()
	room.stock(rng)
	return room


func _pedestals(room: Room) -> Array[Pedestal]:
	var out: Array[Pedestal] = []
	for p: Node in room.pickups.get_children():
		if p is Pedestal and not p.is_queued_for_deletion():
			out.append(p)
	return out


## Coge el objeto de un pedestal como lo hace Nix al tocarlo.
func _take(ped: Pedestal) -> void:
	var got: ItemData = ped.item
	ped.item = Game.add_item(got)
	ped.collected.emit(got)


func test_lab_offers_three_and_keeps_one() -> void:
	var room: Room = _room(FloorLayout.RoomKind.LAB)
	var peds: Array[Pedestal] = _pedestals(room)
	assert_eq(peds.size(), 3, "el laboratorio ofrece 3 objetos")
	var ids: Array[StringName] = []
	for p: Pedestal in peds:
		assert_not_null(p.item)
		assert_false(ids.has(p.item.id), "objetos distintos")
		ids.append(p.item.id)
	assert_true(room.has_choice_left())
	_take(peds[1])
	await wait_physics_frames(1)
	var left: Array[Pedestal] = _pedestals(room)
	assert_eq(left.size(), 1, "los otros dos se desvanecen")
	assert_eq(left[0], peds[1])
	assert_false(room.has_choice_left())


func test_crucible_offers_two_high_quality_items() -> void:
	for s: int in range(1, 9):
		Game.new_run(9000 + s)
		var room: Room = _room(FloorLayout.RoomKind.CRUCIBLE, 3)
		var peds: Array[Pedestal] = _pedestals(room)
		assert_eq(peds.size(), 2, "el crisol ofrece 2 objetos")
		for p: Pedestal in peds:
			assert_gte(p.item.quality, Room.CRUCIBLE_MIN_QUALITY, "%s es de calidad alta" % p.item.id)
			assert_eq(p.base_id, &"crucible_pedestal")
		_take(peds[0])
		await wait_physics_frames(1)
		assert_eq(_pedestals(room).size(), 1, "solo te llevas uno")
		room.free()


func test_choice_survives_leaving_and_coming_back() -> void:
	var room: Room = _room(FloorLayout.RoomKind.LAB)
	var state: Dictionary = room.capture_state()
	var again: Room = ROOM_SCENE.instantiate()
	again.kind = FloorLayout.RoomKind.LAB
	add_child_autofree(again)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	again.build(ContentDB.template_scene("lab_01"), rng, 2)
	again.add_door(Vector2i.DOWN, FloorLayout.RoomKind.NORMAL, Door.DoorState.OPEN)
	again.restore_state(state)
	again.stock(rng)
	var peds: Array[Pedestal] = _pedestals(again)
	assert_eq(peds.size(), 3, "los tres siguen al volver")
	_take(peds[2])
	await wait_physics_frames(1)
	assert_eq(_pedestals(again).size(), 1, "y sigue siendo una elección")


func test_crucible_door_burns_half_a_heart_but_never_the_last() -> void:
	var fm: FloorManager = FloorManager.new()
	add_child_autofree(fm)
	var player: Player = preload("res://scenes/player/player.tscn").instantiate()
	player.stats = Game.stats
	add_child_autofree(player)
	player.set_physics_process(false)
	fm._player = player
	var room: Room = _room(FloorLayout.RoomKind.CRUCIBLE, 3)
	player.global_position = room.to_global(Room.door_position(Vector2i.DOWN) + Vector2(0, -30))
	var before: int = Game.stats.halves
	fm._after_transition(room)
	assert_eq(Game.stats.halves, before - Room.CRUCIBLE_TOLL, "la puerta del crisol quema medio corazón")
	player._invuln_left = 0.0
	Game.stats.halves = 1
	fm._crucible_toll(room)
	assert_eq(Game.stats.halves, 1, "nunca quita el último medio corazón")


func test_crucible_stops_burning_once_chosen() -> void:
	var fm: FloorManager = FloorManager.new()
	add_child_autofree(fm)
	var player: Player = preload("res://scenes/player/player.tscn").instantiate()
	player.stats = Game.stats
	add_child_autofree(player)
	player.set_physics_process(false)
	fm._player = player
	var room: Room = _room(FloorLayout.RoomKind.CRUCIBLE, 3)
	_take(_pedestals(room)[0])
	await wait_physics_frames(1)
	var before: int = Game.stats.halves
	fm._after_transition(room)
	assert_eq(Game.stats.halves, before, "sin nada que elegir ya no quema")


func test_lab_door_needs_a_key() -> void:
	var fm: FloorManager = FloorManager.new()
	add_child_autofree(fm)
	fm.layout = FloorLayout.new()
	var from: FloorLayout.RoomInfo = FloorLayout.RoomInfo.new()
	var to: FloorLayout.RoomInfo = FloorLayout.RoomInfo.new()
	to.cell = Vector2i.RIGHT
	to.kind = FloorLayout.RoomKind.LAB
	assert_eq(fm._door_state_for(from, to), Door.DoorState.LOCKED)
	to.kind = FloorLayout.RoomKind.CRUCIBLE
	assert_eq(fm._door_state_for(from, to), Door.DoorState.OPEN)
	to.kind = FloorLayout.RoomKind.TRANSMUTE
	assert_eq(fm._door_state_for(from, to), Door.DoorState.OPEN)


# ---------------------------------------------------------------- pila de transmutación

func _pile(room: Room) -> TransmutePile:
	for p: Node in room.pickups.get_children():
		if p is TransmutePile:
			return p
	return null


func test_transmute_ladder() -> void:
	var ok: float = 0.99
	assert_eq(TransmutePile.prize_for(0, ok), TransmutePile.Prize.COINS)
	assert_eq(TransmutePile.prize_for(1, ok), TransmutePile.Prize.KEY)
	assert_eq(TransmutePile.prize_for(2, ok), TransmutePile.Prize.CHEST)
	assert_eq(TransmutePile.prize_for(3, ok), TransmutePile.Prize.ITEM)
	assert_eq(TransmutePile.prize_for(9, ok), TransmutePile.Prize.ITEM)
	assert_eq(TransmutePile.prize_for(3, 0.0), TransmutePile.Prize.FIZZLE, "con riesgo")
	assert_eq(TransmutePile.next_level(0, TransmutePile.Prize.COINS), 1)
	assert_eq(TransmutePile.next_level(2, TransmutePile.Prize.CHEST), 3)
	assert_eq(TransmutePile.next_level(2, TransmutePile.Prize.FIZZLE), 2, "fallar no sube")
	assert_eq(TransmutePile.next_level(3, TransmutePile.Prize.ITEM), 0, "tras el objeto vuelve a empezar")
	assert_lt(TransmutePile.fail_chance(5.0), TransmutePile.fail_chance(0.0), "la suerte baja el riesgo")
	assert_gte(TransmutePile.fail_chance(99.0), TransmutePile.FAIL_MIN)


func test_transmute_pile_costs_life_and_climbs() -> void:
	var room: Room = _room(FloorLayout.RoomKind.TRANSMUTE)
	var pile: TransmutePile = _pile(room)
	assert_not_null(pile, "la sala tiene su pila")
	Game.stats.max_halves = 24
	Game.stats.halves = 24
	var uses: int = 0
	while not pile.broken and uses < 60:
		var before_halves: int = Game.stats.halves
		pile._use()
		uses += 1
		assert_eq(Game.stats.halves, before_halves - TransmutePile.COST, "cada uso cuesta medio corazón")
	assert_true(pile.broken, "acaba dando un objeto y se agrieta")
	assert_eq(Game.transmute_level, 0, "la escalera vuelve a empezar")
	assert_gte(uses, TransmutePile.LADDER.size(), "hacen falta al menos cuatro usos")
	var got_item: bool = false
	for p: Node in room.pickups.get_children():
		if p is Pedestal:
			got_item = true
	assert_true(got_item, "el último premio es un objeto")
	# Agrietada no hace nada.
	var h: int = Game.stats.halves
	pile._armed = true
	pile._physics_process(0.016)
	assert_eq(Game.stats.halves, h)


func test_transmute_pile_never_takes_the_last_half_heart() -> void:
	var pile: TransmutePile = _pile(_room(FloorLayout.RoomKind.TRANSMUTE))
	Game.stats.halves = 1
	pile._use()
	assert_eq(Game.stats.halves, 1)
	assert_eq(Game.transmute_level, 0, "sin pagar no hay premio")


func test_transmute_level_resets_each_run() -> void:
	Game.transmute_level = 2
	Game.new_run(1)
	assert_eq(Game.transmute_level, 0)


func test_transmute_pile_state_is_saved() -> void:
	var room: Room = _room(FloorLayout.RoomKind.TRANSMUTE)
	var pile: TransmutePile = _pile(room)
	pile.broken = true
	var state: Dictionary = room.capture_state()
	assert_eq(state["piles"].size(), 1)
	assert_true(bool(state["piles"][0]["broken"]))
