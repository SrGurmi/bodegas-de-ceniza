class_name FloorManager
extends Node
## Gestiona la planta actual: genera el FloorLayout, instancia solo la sala activa,
## mueve al jugador y la cámara entre salas y guarda el estado de cada sala en el layout.

signal transition_finished(cell: Vector2i)

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")
const DOOR_INSET: float = 22.0

var layout: FloorLayout
var current: Room
var current_cell: Vector2i = Vector2i.ZERO
var transitioning: bool = false

var _world: Node2D
var _player: Player
var _camera: GameCamera
var _hud_band: int = 46


func setup(world: Node2D, player: Player, camera: GameCamera, hud_band: int) -> void:
	_world = world
	_player = player
	_camera = camera
	_hud_band = hud_band


func start_floor() -> void:
	if current != null:
		current.queue_free()
		current = null
	layout = FloorGenerator.generate(Game.rng_floor, Game.floor_number)
	layout.seed_value = Game.seed_value
	Events.floor_generated.emit(layout)
	_enter_room(layout.start_cell, Vector2i.ZERO)


func room_world_origin(cell: Vector2i) -> Vector2:
	return Vector2(cell * Tiles.ROOM_PX)


func camera_target(cell: Vector2i) -> Vector2:
	var viewport_h: float = float(ProjectSettings.get_setting("display/window/size/viewport_height"))
	var spare: float = viewport_h - Tiles.ROOM_PX.y
	return room_world_origin(cell) + Vector2(Tiles.ROOM_PX) * 0.5 - Vector2(0, _hud_band - spare * 0.5)


## Posición del jugador al entrar por el muro `from_dir` (dirección por la que se ha movido).
func entry_position(cell: Vector2i, from_dir: Vector2i) -> Vector2:
	var center: Vector2 = room_world_origin(cell) + Vector2(Tiles.ROOM_PX) * 0.5
	if from_dir == Vector2i.ZERO:
		return center
	var half: Vector2 = Vector2(Tiles.ROOM_PX) * 0.5
	# Entramos por el muro opuesto a la dirección del movimiento.
	var wall: Vector2 = -Vector2(from_dir)
	return center + wall * (half - Vector2(Tiles.SIZE, Tiles.SIZE) - Vector2(DOOR_INSET, DOOR_INSET)) * wall.abs()


func _build_room(cell: Vector2i) -> Room:
	var info: FloorLayout.RoomInfo = layout.get_room(cell)
	var room: Room = ROOM_SCENE.instantiate()
	room.cell = cell
	room.position = room_world_origin(cell)
	_world.add_child(room)
	Game.reseed_for_room(cell)
	room.build(ContentDB.template_scene(info.template_id), Game.rng_floor, Game.floor_number)
	room.is_cleared = info.cleared
	for n: Vector2i in info.neighbors:
		var ninfo: FloorLayout.RoomInfo = layout.get_room(n)
		var dir: Vector2i = n - cell
		var state: Door.DoorState = Door.DoorState.OPEN
		var hidden: bool = (ninfo.kind == FloorLayout.RoomKind.SECRET or info.kind == FloorLayout.RoomKind.SECRET) \
			and not layout.secret_revealed
		if hidden:
			state = Door.DoorState.HIDDEN
		room.add_door(dir, ninfo.kind, state)
	room.door_entered.connect(_on_door_entered)
	room.cleared.connect(func() -> void: _on_room_cleared(cell))
	return room


func _enter_room(cell: Vector2i, from_dir: Vector2i) -> void:
	var info: FloorLayout.RoomInfo = layout.get_room(cell)
	var previous: Room = current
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
	Audio.play(&"door", -10.0)
	var tween: Tween = _camera.slide_to(camera_target(cell))
	await tween.finished
	previous.queue_free()
	_player.set_physics_process(true)
	transitioning = false
	_after_transition(room)


func _after_transition(room: Room) -> void:
	room.spawn_enemies(Game.rng_enemies)
	if room.alive_enemies() > 0:
		room.set_doors_closed(true)
	transition_finished.emit(room.cell)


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
	old.queue_free()
	current = null
	_enter_room(target, Vector2i.ZERO)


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
