class_name FloorManager
extends Node
## Gestiona la planta actual: genera el FloorLayout, instancia solo la sala activa,
## mueve al jugador y la cámara entre salas y guarda el estado de cada sala en el layout.

signal transition_finished(cell: Vector2i)

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")
## Planta final (El Pozo): una sola sala con la Piedra Madre.
const FINAL_FLOOR: int = 5
## Distancia desde el borde del interior a la que aparece el jugador al cruzar una puerta.
const ENTRY_INSET: float = 30.0

var layout: FloorLayout
var current: Room
var current_cell: Vector2i = Vector2i.ZERO
var transitioning: bool = false

var _world: Node2D
var _player: Player
var _camera: GameCamera


func setup(world: Node2D, player: Player, camera: GameCamera) -> void:
	_world = world
	_player = player
	_camera = camera
	Events.return_to_start_requested.connect(return_to_start)


func start_floor() -> void:
	if current != null:
		current.queue_free()
		current = null
	if Game.floor_number >= FINAL_FLOOR:
		layout = _final_layout()
	else:
		layout = FloorGenerator.generate(Game.rng_floor, Game.floor_number)
	layout.seed_value = Game.seed_value
	Events.floor_generated.emit(layout)
	_enter_room(layout.start_cell, Vector2i.ZERO)


func _final_layout() -> FloorLayout:
	var l: FloorLayout = FloorLayout.new()
	var info: FloorLayout.RoomInfo = FloorLayout.RoomInfo.new()
	info.cell = Vector2i.ZERO
	info.kind = FloorLayout.RoomKind.START
	info.template_id = "final_01"
	l.rooms[info.cell] = info
	l.start_cell = info.cell
	l.boss_cell = info.cell
	return l


func room_world_origin(cell: Vector2i) -> Vector2:
	return Vector2(cell * Tiles.ROOM_PX)


## La sala ocupa toda la pantalla: la cámara apunta a su centro.
func camera_target(cell: Vector2i) -> Vector2:
	return room_world_origin(cell) + Vector2(Tiles.ROOM_PX) * 0.5


## Posición del jugador al entrar por el muro `from_dir` (dirección por la que se ha movido).
func entry_position(cell: Vector2i, from_dir: Vector2i) -> Vector2:
	var origin: Vector2 = room_world_origin(cell)
	if from_dir == Vector2i.ZERO:
		return origin + Tiles.inner_rect().get_center()
	# Entramos por el muro opuesto a la dirección del movimiento.
	var wall: Vector2i = -from_dir
	return origin + Room.door_position(wall) - Vector2(wall) * ENTRY_INSET


func _build_room(cell: Vector2i) -> Room:
	var info: FloorLayout.RoomInfo = layout.get_room(cell)
	var room: Room = ROOM_SCENE.instantiate()
	room.cell = cell
	room.kind = info.kind
	room.position = room_world_origin(cell)
	_world.add_child(room)
	Game.reseed_for_room(cell)
	room.build(ContentDB.template_scene(info.template_id), Game.rng_floor, Game.floor_number)
	room.is_cleared = info.cleared
	var any_locked: bool = false
	for n: Vector2i in info.neighbors:
		var ninfo: FloorLayout.RoomInfo = layout.get_room(n)
		var dir: Vector2i = n - cell
		var state: Door.DoorState = _door_state_for(info, ninfo)
		any_locked = any_locked or state == Door.DoorState.LOCKED
		room.add_door(dir, ninfo.kind, state)
	if any_locked:
		Events.locked_door_seen.emit.call_deferred()
	# Contenido después de las puertas: así se sabe a qué casillas se llega andando y nada se
	# coloca en un foso o detrás de rocas (ver Room.reachable_point).
	room.restore_state(info.state)
	room.stock(Game.rng_loot)
	room.build_walls()
	room.door_entered.connect(_on_door_entered)
	room.door_unlock_requested.connect(_on_unlock_requested)
	room.secret_door_found.connect(_on_secret_door_found)
	room.cleared.connect(func() -> void: _on_room_cleared(cell))
	return room


## Estado inicial de la puerta entre dos salas: oculta (secreta sin revelar), con llave
## (tienda y laboratorio siempre; tesoro pasada la planta Room.FREE_TREASURE_FLOORS) o abierta.
func _door_state_for(from: FloorLayout.RoomInfo, to: FloorLayout.RoomInfo) -> Door.DoorState:
	var secret: bool = from.kind == FloorLayout.RoomKind.SECRET or to.kind == FloorLayout.RoomKind.SECRET
	if secret and not layout.secret_revealed:
		return Door.DoorState.HIDDEN
	if layout.is_edge_open(from.cell, to.cell):
		return Door.DoorState.OPEN
	var needs_key: bool = to.kind == FloorLayout.RoomKind.SHOP or to.kind == FloorLayout.RoomKind.LAB \
		or (to.kind == FloorLayout.RoomKind.TREASURE and Game.floor_number > Room.FREE_TREASURE_FLOORS)
	return Door.DoorState.LOCKED if needs_key else Door.DoorState.OPEN


func _on_unlock_requested(dir: Vector2i) -> void:
	if not Game.use_key():
		Events.key_needed.emit(_player.global_position)
		return
	layout.open_edge(current_cell, current_cell + dir)
	current.unlock_door(dir)
	Audio.play(&"unlock", -4.0)


func _on_secret_door_found(dir: Vector2i) -> void:
	layout.secret_revealed = true
	current.reveal_door(dir)
	Events.secret_revealed.emit()


func _enter_room(cell: Vector2i, from_dir: Vector2i) -> void:
	var info: FloorLayout.RoomInfo = layout.get_room(cell)
	var previous: Room = current
	if previous != null:
		layout.get_room(previous.cell).state = previous.capture_state()
	var room: Room = _build_room(cell)
	current = room
	current_cell = cell
	info.visited = true
	Events.room_entered.emit(cell)
	if previous == null:
		_player.global_position = entry_position(cell, from_dir)
		_camera.position = camera_target(cell)
		_after_transition(room)
		return
	transitioning = true
	_player.set_physics_process(false)
	_player.velocity = Vector2.ZERO
	_player.global_position = entry_position(cell, from_dir)
	Events.room_transition_started.emit(previous.cell, cell)
	Audio.play(&"room_enter", -14.0)
	var tween: Tween = _camera.slide_to(camera_target(cell))
	await tween.finished
	previous.queue_free()
	_player.set_physics_process(true)
	transitioning = false
	_after_transition(room)


func _after_transition(room: Room) -> void:
	if room.kind == FloorLayout.RoomKind.CRUCIBLE and room.has_choice_left():
		_crucible_toll(room)
	room.spawn_enemies(Game.rng_enemies)
	if room.alive_enemies() > 0:
		room.set_doors_closed(true)
		Audio.play(&"door_close", -6.0)
	transition_finished.emit(room.cell)


## Crisol maldito: cruzar su puerta quema medio corazón mientras quede algo que elegir.
## Nunca quita el último medio corazón.
func _crucible_toll(room: Room) -> void:
	var top: Vector2 = _player.global_position + Vector2(0, -48)
	if Game.god_mode or Game.stats.halves <= Room.CRUCIBLE_TOLL:
		Fx.float_text(top, tr("FLOAT_CRUCIBLE_SPARED"), Color("aab4c8"))
		return
	var from: Vector2 = _player.global_position + Vector2.UP
	var best: float = INF
	for door: Door in room.doors.values():
		var d: float = door.global_position.distance_squared_to(_player.global_position)
		if d < best:
			best = d
			from = door.global_position
	_player.hurt(Room.CRUCIBLE_TOLL, from)
	Fx.float_text(top, tr("FLOAT_CRUCIBLE_TOLL"), Color("e0404f"))


func _on_door_entered(dir: Vector2i) -> void:
	if transitioning:
		return
	var target: Vector2i = current_cell + dir
	if not layout.has_room(target):
		return
	# La señal llega desde una consulta física: construir la sala ahí tocaría el servidor de física.
	transitioning = true
	_enter_room.call_deferred(target, dir)


func _on_room_cleared(cell: Vector2i) -> void:
	var info: FloorLayout.RoomInfo = layout.get_room(cell)
	if info != null:
		info.cleared = true


## Esencia de retorno: vuelve a la sala inicial de la planta (sin transición de puerta).
func return_to_start() -> void:
	if transitioning or layout == null or current == null or current_cell == layout.start_cell:
		return
	var old: Room = current
	layout.get_room(old.cell).state = old.capture_state()
	old.queue_free()
	current = null
	_enter_room(layout.start_cell, Vector2i.ZERO)


## Atajo de depuración: salta a la siguiente sala no visitada (o al jefe si ya están todas).
func debug_skip_room() -> void:
	if transitioning:
		return
	var target: Vector2i = layout.boss_cell
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		if not info.visited and info.kind != FloorLayout.RoomKind.SECRET:
			target = info.cell
			break
	if target == current_cell:
		return
	var old: Room = current
	layout.get_room(old.cell).state = old.capture_state()
	old.queue_free()
	current = null
	_enter_room(target, Vector2i.ZERO)


## Atajo de depuración: salta a la primera sala del tipo dado ("treasure", "shop", "boss"...).
func debug_goto(kind_name: String) -> void:
	if transitioning:
		return
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		if String(FloorLayout.kind_name(info.kind)) == kind_name and info.cell != current_cell:
			var old: Room = current
			layout.get_room(old.cell).state = old.capture_state()
			old.queue_free()
			current = null
			_enter_room(info.cell, Vector2i.ZERO)
			return


func debug_goto_treasure() -> void:
	debug_goto("treasure")


func debug_goto_shop() -> void:
	debug_goto("shop")


func debug_goto_boss() -> void:
	debug_goto("boss")


func debug_goto_altar() -> void:
	debug_goto("altar")


func debug_goto_gamble() -> void:
	debug_goto("gamble")


func debug_goto_crucible() -> void:
	debug_goto("crucible")


func debug_goto_lab() -> void:
	debug_goto("lab")


func debug_goto_transmute() -> void:
	debug_goto("transmute")


## Atajo de depuración: mata a todos los enemigos de la sala (incluidos los que nacen al morir otros).
func debug_clear_room() -> void:
	if current == null:
		return
	for _pass: int in 6:
		var any: bool = false
		for e: Node in current.enemies.get_children():
			if e is Enemy and not e.is_queued_for_deletion():
				(e as Enemy).die()
				any = true
		if not any:
			break


## Atajo de depuración: cruza la primera puerta disponible (misma ruta que el jugador).
func debug_enter_door() -> void:
	var info: FloorLayout.RoomInfo = layout.get_room(current_cell)
	if info == null or info.neighbors.is_empty():
		return
	_on_door_entered(info.neighbors[0] - current_cell)


## Atajo de depuración: imprime la planta por consola.
func debug_print_layout() -> void:
	print("[planta] semilla=%s salas=%d actual=%s" % [Game.seed_to_text(), layout.room_count(), current_cell])
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		print("  %s %s d=%d plantilla=%s vecinos=%s" % [
			info.cell, FloorLayout.kind_name(info.kind), info.distance, info.template_id, info.neighbors])
