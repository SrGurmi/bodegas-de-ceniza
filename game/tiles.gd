class_name Tiles
extends RefCounted
## Coordenadas del atlas de tiles y constantes de rejilla de sala.
## Todas las plantillas y la sala usan estas constantes; nunca números sueltos.

const SIZE: int = 16
const SOURCE_ID: int = 0

## Sala completa (con muros) en tiles y píxeles.
const ROOM_W: int = 30
const ROOM_H: int = 14
const ROOM_PX: Vector2i = Vector2i(ROOM_W * SIZE, ROOM_H * SIZE)  # 480x224
## Interior jugable (sin muros).
const INNER_W: int = ROOM_W - 2  # 28
const INNER_H: int = ROOM_H - 2  # 12
const INNER_ORIGIN: Vector2i = Vector2i(SIZE, SIZE)

## Atlas
const FLOOR: Vector2i = Vector2i(0, 0)
const FLOOR_ALT: Vector2i = Vector2i(1, 0)
const FLOOR_CRACK: Vector2i = Vector2i(2, 0)
const WALL: Vector2i = Vector2i(0, 1)
const WALL_ALT: Vector2i = Vector2i(1, 1)
const ROCK: Vector2i = Vector2i(0, 2)
const ROCK_ALT: Vector2i = Vector2i(1, 2)
const SPIKES: Vector2i = Vector2i(0, 3)
const PIT: Vector2i = Vector2i(0, 4)
const PIT_EDGE: Vector2i = Vector2i(1, 4)
const DOOR_SLOT: Vector2i = Vector2i(0, 5)

## Capas físicas del TileSet (índice) y bits de colisión del proyecto.
const PHYS_WORLD: int = 0
const PHYS_ROCK: int = 1
const PHYS_PIT: int = 2


static func is_rock(atlas: Vector2i) -> bool:
	return atlas == ROCK or atlas == ROCK_ALT


static func is_pit(atlas: Vector2i) -> bool:
	return atlas == PIT or atlas == PIT_EDGE


static func is_floor(atlas: Vector2i) -> bool:
	return atlas == FLOOR or atlas == FLOOR_ALT or atlas == FLOOR_CRACK or atlas == DOOR_SLOT


static func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell * SIZE) + Vector2(SIZE, SIZE) * 0.5


static func world_to_cell(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / SIZE)), int(floor(pos.y / SIZE)))
