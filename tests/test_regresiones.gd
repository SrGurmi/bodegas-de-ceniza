extends GutTest
## Errores de juego encontrados en la revisión de QA. Cada test reproduce uno.

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")


## Sala normal vacía (plantilla de inicio, sin marcadores de enemigo) dentro del árbol.
func _room(room_kind: FloorLayout.RoomKind = FloorLayout.RoomKind.NORMAL) -> Room:
	var room: Room = ROOM_SCENE.instantiate()
	room.kind = room_kind
	add_child_autofree(room)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	room.build(ContentDB.template_scene("start_01"), rng, 4)
	return room


## El Atanor deja fuego y brasas en el contenedor de enemigos. Si moría con fuego en el suelo,
## la sala del jefe no se daba por limpiada nunca: sin trampilla ni recompensa.
func test_fire_left_by_boss_does_not_keep_room_closed() -> void:
	var room: Room = _room()
	var e: Enemy = room.spawn_enemy(ContentDB.enemy(&"rata_de_bodega"), room.to_global(room.center()), 1)
	room._had_enemies = true
	var fire: FireHazard = FireHazard.new()
	fire.lifetime = 30.0
	room.enemies.add_child(fire)
	var ember: Ember = Ember.new()
	room.enemies.add_child(ember)
	assert_eq(room.alive_enemies(), 1, "el fuego y las brasas no son enemigos")
	e.die()
	await wait_physics_frames(2)
	assert_true(room.is_cleared, "la sala se limpia aunque quede fuego en el suelo")


## El Sudario errante es intangible mientras ronda a Nix y no chocaba con los muros: con Nix
## junto a una pared se metía en ella y se materializaba fuera de la sala, donde no se le
## puede dar.
func test_phased_wraith_stays_inside_the_room() -> void:
	var room: Room = _room()
	var player: Player = preload("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	player.set_physics_process(false)
	# Nix pegado al muro izquierdo y el Sudario debajo: al rondarlo de lado va hacia el muro.
	player.global_position = room.to_global(Vector2(92, 110))
	var e: Enemy = room.spawn_enemy(ContentDB.enemy(&"sudario_errante"), room.to_global(Vector2(92, 170)), 1)
	await wait_physics_frames(90)
	assert_eq(e.state, Enemy.State.PHASED, "sigue intangible")
	var inner: Rect2 = Tiles.inner_rect()
	assert_true(inner.has_point(room.to_local(e.global_position)),
		"el Sudario sigue dentro del interior: %s" % room.to_local(e.global_position))


## Al cambiar de objeto activo en un pedestal, el viejo se queda en él: ir y volver contaba
## cada vez como objeto encontrado (estadística inflada y "Estantería llena" regalado).
func test_swapping_actives_does_not_count_as_new_items() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	d.on_item_found(&"reloj_de_arena")
	for i: int in 12:
		d.on_item_found(&"frasco_de_fuego" if i % 2 == 0 else &"reloj_de_arena")
	assert_eq(d.items_found, 2)
	assert_eq(d.run_items, 2)
	assert_false(d.has(&"estanteria_llena"))
	d.on_run_ended(false, 1, 10.0)
	d.on_run_started(false)
	d.on_item_found(&"reloj_de_arena")
	assert_eq(d.run_items, 1, "en otra partida vuelve a contar")


## El Homúnculo invoca ratas a 34 px en una dirección al azar, sin mirar los muros: pegado a
## una pared, la rata nacía dentro del muro y la física podía sacarla por fuera de la sala.
## Una sala con un enemigo fuera no se limpia nunca y sus puertas no se abren.
func test_summoned_enemy_never_spawns_inside_a_wall() -> void:
	var room: Room = _room()
	var rat: EnemyData = ContentDB.enemy(&"rata_de_bodega")
	for wall_point: Vector2 in [Vector2(50, 180), Vector2(320, 40), Vector2(600, 300), Vector2(320, 330)]:
		room._on_spawn_requested(rat, room.to_global(wall_point), null)
	var inner: Rect2 = Tiles.inner_rect()
	assert_eq(room.alive_enemies(), 4)
	for e: Node in room.enemies.get_children():
		var local: Vector2 = room.to_local((e as Node2D).global_position)
		assert_true(inner.grow(-rat.radius).has_point(local), "la rata nace dentro del interior: %s" % local)


## Dos Sudarios que rondan a Nix acaban en el mismo punto (por ejemplo, en una esquina). Al
## materializarse a la vez, uno encima del otro, la física los empujaba juntos a través del
## muro y salían disparados de la sala.
func test_stacked_wraiths_do_not_launch_each_other_out() -> void:
	var room: Room = _room()
	var player: Player = preload("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	player.set_physics_process(false)
	player.global_position = room.to_global(Vector2(100, 250))
	var wraiths: Array[Enemy] = []
	for i: int in 2:
		wraiths.append(room.spawn_enemy(ContentDB.enemy(&"sudario_errante"), room.to_global(Vector2(94, 286)), 7))
	await wait_physics_frames(240)
	var inner: Rect2 = Tiles.inner_rect()
	for e: Enemy in wraiths:
		assert_true(inner.has_point(room.to_local(e.global_position)),
			"el Sudario sigue dentro: %s (estado %d)" % [room.to_local(e.global_position), e.state])


## Si no hay callejones suficientes, la tienda o el tesoro caían en la sala normal más lejana,
## que suele ser la anterior al jefe: su puerta va con llave (la tienda siempre; el tesoro desde
## la planta 2) y sin llave no se podía llegar al jefe (semilla 99, planta 1).
func test_boss_reachable_without_keys_or_secret() -> void:
	var blocked: Array[String] = []
	for s: int in 400:
		for floor_number: int in [1, 2, 3, 4]:
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = hash([s, floor_number])
			var layout: FloorLayout = FloorGenerator.generate(rng, floor_number)
			if not _reachable_without_locks(layout, layout.start_cell, layout.boss_cell, floor_number):
				blocked.append("%d/%d" % [s, floor_number])
	assert_eq(blocked, [] as Array[String], "plantas con el jefe tras una puerta con llave")


## Camino entre dos salas sin llaves ni bombas: sin cruzar la tienda, la sala secreta ni (desde
## la planta 2) el tesoro.
func _reachable_without_locks(layout: FloorLayout, from: Vector2i, to: Vector2i, floor_number: int) -> bool:
	var locked: Array = [FloorLayout.RoomKind.SHOP, FloorLayout.RoomKind.SECRET]
	if floor_number >= 2:
		locked.append(FloorLayout.RoomKind.TREASURE)
	var seen: Dictionary = {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == to:
			return true
		for n: Vector2i in layout.get_room(c).neighbors:
			var k: FloorLayout.RoomKind = layout.get_room(n).kind
			if seen.has(n) or (n != to and locked.has(k)):
				continue
			seen[n] = true
			queue.append(n)
	return false


## Pegado al muro de arriba, la cabeza (de donde salen las lágrimas) queda dentro de la pared y
## las lágrimas se rompían nada más salir: el origen se mete en el interior de la sala.
func test_shot_origin_is_moved_out_of_the_walls() -> void:
	var inner: Rect2 = Tiles.inner_rect()
	var room: Vector2 = Vector2(Tiles.ROOM_PX) * Vector2(2, -1)  # una sala cualquiera, no la (0,0)
	var head_in_top_wall: Vector2 = room + Vector2(300, inner.position.y - 14)
	var fixed: Vector2 = Player.shot_origin_inside_room(head_in_top_wall)
	assert_eq(fixed.x, head_in_top_wall.x, "solo se baja, no se mueve de lado")
	assert_gte(fixed.y - room.y, inner.position.y + Player.SHOT_MARGIN)
	var in_left_wall: Vector2 = room + Vector2(inner.position.x - 3, 150)
	assert_gte(Player.shot_origin_inside_room(in_left_wall).x - room.x, inner.position.x + Player.SHOT_MARGIN)
	var middle: Vector2 = room + inner.get_center()
	assert_eq(Player.shot_origin_inside_room(middle), middle, "en mitad de la sala no cambia")


func test_inherited_velocity_into_the_wall_is_dropped() -> void:
	# Origen bajado 20 px (estaba en el muro de arriba) y el jugador empuja hacia arriba y a la derecha.
	var v: Vector2 = Player.inherited_velocity_off_wall(Vector2(0, 20), Vector2(30, -50))
	assert_eq(v, Vector2(30, 0), "se quita solo lo que va hacia el muro")
	assert_eq(Player.inherited_velocity_off_wall(Vector2.ZERO, Vector2(30, -50)), Vector2(30, -50))


func _room_with_doors(template: String) -> Room:
	var room: Room = ROOM_SCENE.instantiate()
	add_child_autofree(room)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	room.build(load("res://content/room_templates/%s.tscn" % template), rng, 3)
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		room.add_door(d, FloorLayout.RoomKind.NORMAL, Door.DoorState.OPEN)
	return room


## En varias salas el centro es un foso o una roca: la recompensa de limpiar la sala (cofre,
## corazón...) aparecía ahí y no se podía coger. Ahora va a la casilla alcanzable más cercana.
func test_clear_reward_never_lands_in_a_pit_or_rock() -> void:
	for t: String in ["normal_03", "normal_10", "normal_15", "normal_19", "normal_23"]:
		var room: Room = _room_with_doors(t)
		assert_false(room.is_reachable(room.center()), "%s: el centro está bloqueado" % t)
		var p: Pickup = room.spawn_pickup(Pickup.Kind.CHEST, room.center())
		assert_true(room.is_reachable(p.position), "%s: el cofre queda donde se puede coger" % t)
		assert_lt(p.position.distance_to(room.center()), 80.0, "%s: cerca del centro" % t)


## Al salir disparados (cofres abiertos, monedas de Midas) los recogibles cruzaban fosos y rocas
## y se quedaban encima.
func test_scattered_pickups_stay_reachable() -> void:
	var room: Room = _room_with_doors("normal_10")
	var spot: Vector2 = room.reachable_point(room.center())
	var spawned: Array[Pickup] = []
	for i: int in 24:
		spawned.append(room.spawn_pickup(Pickup.Kind.COIN, spot, 0, true))
	await wait_physics_frames(90)
	for p: Pickup in spawned:
		assert_true(room.is_reachable(p.position), "moneda en %s" % p.position)


## Ninguna plantilla deja un pedestal, puesto de tienda, mesa o reliquia donde no se llega.
func test_every_template_spawn_spot_is_reachable() -> void:
	for f: String in DirAccess.get_files_at("res://content/room_templates"):
		f = f.trim_suffix(".remap")
		if not f.ends_with(".tscn"):
			continue
		var room: Room = _room_with_doors(f.get_basename())
		assert_true(room.is_reachable(room.reachable_point(room.center())), f)
		for role: StringName in [&"pedestal", &"shop", &"gamble", &"relic"]:
			for m: Marker2D in room.template.markers(role):
				var p: Vector2 = room.reachable_point(room.template.position + m.position + Vector2(0, 10))
				assert_true(room.is_reachable(p), "%s: %s" % [f, role])
		room.free()


## La zona que gasta la llave quedaba detrás del bloqueo de la puerta: Nix chocaba con el
## candado y nunca la tocaba, así que ninguna puerta con llave se abría.
func test_locked_door_opens_when_walked_into() -> void:
	var actions: Dictionary = {Vector2i.DOWN: "move_down", Vector2i.UP: "move_up",
		Vector2i.LEFT: "move_left", Vector2i.RIGHT: "move_right"}
	for dir: Vector2i in actions:
		var room: Room = _room()
		var door: Door = room.add_door(dir, FloorLayout.RoomKind.TREASURE, Door.DoorState.LOCKED)
		room.build_walls()
		var asked: Array[bool] = [false]
		var entered: Array[bool] = [false]
		door.unlock_requested.connect(func(_d: Vector2i) -> void:
			asked[0] = true
			room.unlock_door(dir))
		door.entered.connect(func(_d: Vector2i) -> void: entered[0] = true)
		var player: Player = preload("res://scenes/player/player.tscn").instantiate()
		add_child_autofree(player)
		player.global_position = room.to_global(Room.door_position(dir) - Vector2(dir) * 40.0)
		Input.action_press(actions[dir])
		await wait_physics_frames(60)
		Input.action_release(actions[dir])
		assert_true(asked[0], "tocar la puerta %s pide la llave" % dir)
		assert_true(entered[0], "abierta la puerta %s, Nix pasa sin retroceder" % dir)
		room.queue_free()
		player.queue_free()
		await wait_physics_frames(1)
