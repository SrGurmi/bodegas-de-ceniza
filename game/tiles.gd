class_name Tiles
extends RefCounted
## Coordenadas del atlas de tiles y constantes de geometría de sala.
## Todas las plantillas y la sala usan estas constantes; nunca números sueltos.
##
## La sala ocupa la pantalla entera (640x360): un interior jugable de 15x7 casillas de 32 px
## rodeado de muros gruesos en perspectiva. La interfaz se dibuja encima del muro superior.

const SIZE: int = 32
const SOURCE_ID: int = 0

## Interior jugable en casillas y su tamaño en píxeles.
const INNER_W: int = 15
const INNER_H: int = 7
const INNER_PX: Vector2i = Vector2i(INNER_W * SIZE, INNER_H * SIZE)  # 480x224
## Grosor visual de los muros (laterales y superior/inferior).
const WALL_SIDE: int = 80
const WALL_TOP: int = 68
## Sala completa con muros (= pantalla).
const ROOM_PX: Vector2i = Vector2i(INNER_PX.x + WALL_SIDE * 2, INNER_PX.y + WALL_TOP * 2)  # 640x360
## Esquina superior izquierda del interior, en coordenadas locales de la sala.
const INNER_ORIGIN: Vector2i = Vector2i(WALL_SIDE, WALL_TOP)

## Atlas (contenido de las plantillas: el suelo y los muros son una imagen de fondo).
const ROCK: Vector2i = Vector2i(0, 0)
const ROCK_ALT: Vector2i = Vector2i(1, 0)
const ROCK_ALT2: Vector2i = Vector2i(2, 0)
const SPIKES: Vector2i = Vector2i(0, 1)
const PIT: Vector2i = Vector2i(0, 2)
const PIT_EDGE: Vector2i = Vector2i(1, 2)
const ATLAS_COLUMNS: int = 3
const ATLAS_ROWS: int = 3

## Capas físicas del TileSet (índice) y bits de colisión del proyecto.
const PHYS_WORLD: int = 0
const PHYS_ROCK: int = 1
const PHYS_PIT: int = 2


static func is_rock(atlas: Vector2i) -> bool:
	return atlas == ROCK or atlas == ROCK_ALT or atlas == ROCK_ALT2


static func is_pit(atlas: Vector2i) -> bool:
	return atlas == PIT or atlas == PIT_EDGE


## Centro de una casilla del interior, relativo al origen del interior.
static func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell * SIZE) + Vector2(SIZE, SIZE) * 0.5


static func world_to_cell(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / SIZE)), int(floor(pos.y / SIZE)))


## Rectángulo del interior en coordenadas locales de la sala.
static func inner_rect() -> Rect2:
	return Rect2(Vector2(INNER_ORIGIN), Vector2(INNER_PX))
