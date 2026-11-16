class_name Room
extends Node2D
## Sala activa: suelo, muros, plantilla instanciada, enemigos y peligros.
## Las puertas y recompensas llegan en los hitos 3-4.

signal cleared

const TILESET_PATH: String = "res://art/tileset.tres"
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy.tscn")

var template: RoomTemplate
var cell: Vector2i = Vector2i.ZERO
var is_cleared: bool = false
var floor_number: int = 1

@onready var floor_layer: TileMapLayer = $Floor
@onready var wall_layer: TileMapLayer = $Walls
@onready var contents: Node2D = $Contents
@onready var enemies: Node2D = $Enemies
@onready var hazards: Node2D = $Hazards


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
	if enemies.get_child_count() == 0:
		_mark_cleared()


func spawn_enemy(data: EnemyData, world_pos: Vector2, rng_seed: int) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.setup(data, floor_number, rng_seed)
	e.global_position = world_pos
	enemies.add_child(e)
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
	cleared.emit()
	Events.room_cleared.emit(cell)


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
	return Tiles.world_to_cell(world_pos - Vector2(Tiles.INNER_ORIGIN))
