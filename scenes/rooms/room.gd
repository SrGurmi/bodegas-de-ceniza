class_name Room
extends Node2D
## Sala activa: suelo, muros, puertas, plantilla instanciada, enemigos y peligros.
## Solo existe una sala instanciada a la vez; el estado persistente vive en FloorLayout.RoomInfo.

signal cleared
signal door_entered(direction: Vector2i)

const TILESET_PATH: String = "res://art/tileset.tres"
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy.tscn")
const DOOR_SCENE: PackedScene = preload("res://scenes/rooms/door.tscn")

var template: RoomTemplate
var cell: Vector2i = Vector2i.ZERO
var is_cleared: bool = false
var floor_number: int = 1
var doors: Dictionary = {}  # Vector2i -> Door
var _had_enemies: bool = false

@onready var floor_layer: TileMapLayer = $Floor
@onready var wall_layer: TileMapLayer = $Walls
@onready var contents: Node2D = $Contents
@onready var enemies: Node2D = $Enemies
@onready var hazards: Node2D = $Hazards
@onready var door_container: Node2D = $Doors


func _ready() -> void:
	var ts: TileSet = load(TILESET_PATH)
	floor_layer.tile_set = ts
	wall_layer.tile_set = ts
	Events.enemy_died.connect(_on_enemy_died)
	Events.enemy_spawn_requested.connect(_on_spawn_requested)


## Construye la sala con la plantilla dada. `rng` decide las variantes de suelo.
func build(template_scene: PackedScene, rng: RandomNumberGenerator, floor_num: int = 1) -> void:
	floor_number = floor_num
	_paint_floor(rng)
	_paint_walls()
	template = template_scene.instantiate()
	template.position = Vector2(Tiles.INNER_ORIGIN)
	contents.add_child(template)
	_place_hazards()


# ---------------------------------------------------------------- puertas

## Celdas de muro que ocupa la puerta en la dirección dada (2 tiles).
static func door_cells(dir: Vector2i) -> Array[Vector2i]:
	var cx: int = Tiles.ROOM_W / 2
	var cy: int = Tiles.ROOM_H / 2
	match dir:
		Vector2i.UP: return [Vector2i(cx - 1, 0), Vector2i(cx, 0)]
		Vector2i.DOWN: return [Vector2i(cx - 1, Tiles.ROOM_H - 1), Vector2i(cx, Tiles.ROOM_H - 1)]
		Vector2i.LEFT: return [Vector2i(0, cy - 1), Vector2i(0, cy)]
		Vector2i.RIGHT: return [Vector2i(Tiles.ROOM_W - 1, cy - 1), Vector2i(Tiles.ROOM_W - 1, cy)]
	return []


## Posición local del centro de la puerta.
static func door_position(dir: Vector2i) -> Vector2:
	var half: Vector2 = Vector2(Tiles.ROOM_PX) * 0.5
	var d: Vector2 = Vector2(dir)
	return half + d * (half - Vector2(Tiles.SIZE, Tiles.SIZE) * 0.5)


func add_door(dir: Vector2i, target_kind: FloorLayout.RoomKind, state: Door.DoorState) -> Door:
	var door: Door = DOOR_SCENE.instantiate()
	door.setup(dir, target_kind, state)
	door.position = door_position(dir)
	door_container.add_child(door)
	door.entered.connect(func(d: Vector2i) -> void: door_entered.emit(d))
	doors[dir] = door
	if state != Door.DoorState.HIDDEN:
		_carve_door(dir)
	return door


func _carve_door(dir: Vector2i) -> void:
	for c: Vector2i in door_cells(dir):
		wall_layer.erase_cell(c)
		floor_layer.set_cell(c, Tiles.SOURCE_ID, Tiles.DOOR_SLOT)


## Revela una puerta oculta (sala secreta).
func reveal_door(dir: Vector2i) -> void:
	if not doors.has(dir):
		return
	var door: Door = doors[dir]
	if door.state != Door.DoorState.HIDDEN:
		return
	_carve_door(dir)
	door.set_state(Door.DoorState.CLOSED if alive_enemies() > 0 else Door.DoorState.OPEN)


func set_doors_closed(closed: bool) -> void:
	for door: Door in doors.values():
		if door.state == Door.DoorState.HIDDEN or door.state == Door.DoorState.LOCKED:
			continue
		door.set_state(Door.DoorState.CLOSED if closed else Door.DoorState.OPEN)


# ---------------------------------------------------------------- enemigos

## Instancia los enemigos de los marcadores. Usa `rng` (rng_enemies) para elegir especie.
func spawn_enemies(rng: RandomNumberGenerator) -> void:
	if is_cleared or template == null:
		return
	for m: Marker2D in template.markers(&"enemy"):
		var tier: int = int(m.get_meta("tier", 1))
		var options: Array[EnemyData] = ContentDB.enemies_for(tier, floor_number)
		if options.is_empty():
			continue
		var data: EnemyData = options[rng.randi_range(0, options.size() - 1)]
		spawn_enemy(data, template.to_global(m.position), rng.randi())
	_had_enemies = enemies.get_child_count() > 0
	if not _had_enemies:
		_mark_cleared()


func spawn_enemy(data: EnemyData, world_pos: Vector2, rng_seed: int) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.setup(data, floor_number, rng_seed)
	# Primero al árbol: global_position fuera del árbol se guarda como posición local.
	enemies.add_child(e)
	e.global_position = world_pos
	return e


func alive_enemies() -> int:
	var n: int = 0
	for c: Node in enemies.get_children():
		if not c.is_queued_for_deletion():
			n += 1
	return n


func center() -> Vector2:
	return Vector2(Tiles.ROOM_PX) * 0.5


func _on_enemy_died(_enemy: Node2D, _pos: Vector2) -> void:
	_check_cleared.call_deferred()


func _on_spawn_requested(data: EnemyData, world_pos: Vector2, summoner: Node2D) -> void:
	if is_cleared and summoner == null:
		return
	var e: Enemy = spawn_enemy(data, world_pos, Game.rng_enemies.randi())
	if summoner != null and summoner.has_method("register_summoned"):
		summoner.register_summoned(e)


func _check_cleared() -> void:
	if is_cleared:
		return
	if alive_enemies() == 0:
		_mark_cleared()


func _mark_cleared() -> void:
	is_cleared = true
	set_doors_closed(false)
	if _had_enemies:
		Audio.play(&"door", -12.0, 1.3)
	cleared.emit()
	Events.room_cleared.emit(cell)


# ---------------------------------------------------------------- escenario

func _paint_floor(rng: RandomNumberGenerator) -> void:
	for y: int in Tiles.ROOM_H:
		for x: int in Tiles.ROOM_W:
			var r: float = rng.randf()
			var atlas: Vector2i = Tiles.FLOOR
			if r > 0.92:
				atlas = Tiles.FLOOR_ALT
			elif r > 0.88:
				atlas = Tiles.FLOOR_CRACK
			floor_layer.set_cell(Vector2i(x, y), Tiles.SOURCE_ID, atlas)


func _paint_walls() -> void:
	for x: int in Tiles.ROOM_W:
		wall_layer.set_cell(Vector2i(x, 0), Tiles.SOURCE_ID, Tiles.WALL)
		wall_layer.set_cell(Vector2i(x, Tiles.ROOM_H - 1), Tiles.SOURCE_ID, Tiles.WALL)
	for y: int in Tiles.ROOM_H:
		wall_layer.set_cell(Vector2i(0, y), Tiles.SOURCE_ID, Tiles.WALL_ALT)
		wall_layer.set_cell(Vector2i(Tiles.ROOM_W - 1, y), Tiles.SOURCE_ID, Tiles.WALL_ALT)


## Crea un Hazard por cada tile de pinchos de la plantilla.
func _place_hazards() -> void:
	for c: Vector2i in template.tiles.get_used_cells():
		if template.tiles.get_cell_atlas_coords(c) != Tiles.SPIKES:
			continue
		var h: Hazard = Hazard.new()
		var shape: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(10, 10)
		shape.shape = rect
		h.add_child(shape)
		h.position = template.position + Tiles.cell_to_world(c)
		hazards.add_child(h)


## Convierte una celda interior de la plantilla en suelo (para romper rocas con bombas).
func clear_template_cell(inner_cell: Vector2i) -> void:
	if template == null:
		return
	template.tiles.erase_cell(inner_cell)


func template_cell_at(world_pos: Vector2) -> Vector2i:
	return Tiles.world_to_cell(to_local(world_pos) - Vector2(Tiles.INNER_ORIGIN))
