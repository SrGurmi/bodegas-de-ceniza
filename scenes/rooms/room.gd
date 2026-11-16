class_name Room
extends Node2D
## Sala activa: suelo, muros y una plantilla instanciada en el interior.
## Las puertas, enemigos y recompensas llegan en los hitos 2-4.

const TILESET_PATH: String = "res://art/tileset.tres"

var template: RoomTemplate
var cell: Vector2i = Vector2i.ZERO

@onready var floor_layer: TileMapLayer = $Floor
@onready var wall_layer: TileMapLayer = $Walls
@onready var contents: Node2D = $Contents


func _ready() -> void:
	var ts: TileSet = load(TILESET_PATH)
	floor_layer.tile_set = ts
	wall_layer.tile_set = ts


## Construye la sala con la plantilla dada. `rng` decide las variantes de suelo.
func build(template_scene: PackedScene, rng: RandomNumberGenerator) -> void:
	_paint_floor(rng)
	_paint_walls()
	template = template_scene.instantiate()
	template.position = Vector2(Tiles.INNER_ORIGIN)
	contents.add_child(template)


func center() -> Vector2:
	return Vector2(Tiles.ROOM_PX) * 0.5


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


## Convierte una celda interior de la plantilla en suelo (para romper rocas con bombas).
func clear_template_cell(inner_cell: Vector2i) -> void:
	if template == null:
		return
	template.tiles.erase_cell(inner_cell)


func template_cell_at(world_pos: Vector2) -> Vector2i:
	return Tiles.world_to_cell(world_pos - Vector2(Tiles.INNER_ORIGIN))
