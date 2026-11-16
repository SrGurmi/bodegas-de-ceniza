class_name Layers
extends RefCounted
## Bits de las capas físicas 2D con nombre (ver Project Settings > Layer Names).
## Usar siempre estas constantes en vez de números sueltos.

const PLAYER: int = 1 << 0
const ENEMY: int = 1 << 1
const PLAYER_PROJECTILE: int = 1 << 2
const ENEMY_PROJECTILE: int = 1 << 3
const WORLD: int = 1 << 4
const PICKUP: int = 1 << 5
const ROCK: int = 1 << 6
const PIT: int = 1 << 7
const DOOR: int = 1 << 8
const HAZARD: int = 1 << 9

## Lo que frena al jugador al andar.
const PLAYER_BODY_MASK: int = WORLD | ROCK | PIT | DOOR
## Lo que frena a un enemigo terrestre.
const GROUND_ENEMY_MASK: int = WORLD | ROCK | PIT | DOOR
## Lo que frena a un enemigo volador.
const FLYING_ENEMY_MASK: int = WORLD | DOOR
## Contra qué chocan los proyectiles del jugador.
const PLAYER_SHOT_MASK: int = ENEMY | WORLD | ROCK
## Contra qué chocan los proyectiles enemigos.
const ENEMY_SHOT_MASK: int = PLAYER | WORLD | ROCK
