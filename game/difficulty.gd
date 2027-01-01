class_name Difficulty
extends RefCounted
## Escalado por planta: el único sitio donde se decide cuánto más duros son los enemigos y
## los jefes según la profundidad. Enemigos y jefes leen de aquí; `docs/EQUILIBRIO.md`
## (tools/balance_report.gd) y tests/test_balance.gd lo usan para comprobar la curva.
##
## Modo Ceniza (difícil): se desbloquea al vencer a la Piedra Madre y se elige en el título.
## Sube la vida y el daño de enemigos y jefes, quita un corazón al empezar y da menos
## recompensas. Quien quiera endurecer algo más en este modo consulta `is_ash_mode()` o
## `ash_scale()` en vez de leer la bandera.

## Multiplicador de vida de los enemigos en las plantas 1..4 (más allá se usa el último).
## No es lineal: las plantas 3 y 4 ya traen salas de más dificultad (más enemigos de nivel 2),
## así el tiempo por sala con el build típico crece ~12 % por planta (ver docs/EQUILIBRIO.md).
const ENEMY_HP_BY_FLOOR: Array[float] = [1.0, 1.25, 1.3, 1.65]
## Vida extra de los jefes por planta (se suma a la vida base propia de cada jefe).
const BOSS_HP_PER_FLOOR: float = 0.20
## Planta a partir de la cual el contacto con enemigos y jefes quita un medio corazón más.
const CONTACT_BONUS_FROM_FLOOR: int = 4
## Planta a partir de la cual los disparos enemigos y de jefe quitan un corazón entero
## (5 = nunca: en El Pozo no hay enemigos).
const SHOT_BONUS_FROM_FLOOR: int = 5
## Probabilidad de que un enemigo de sala salga como campeón en las plantas 1..4 (ver
## `game/champions.gd`; los jefes y lo que nace de otros enemigos nunca lo son).
const CHAMPION_CHANCE_BY_FLOOR: Array[float] = [0.05, 0.08, 0.12, 0.15]

## --- Modo Ceniza ---
## Multiplicador de vida de enemigos y de jefes.
const ASH_ENEMY_HP: float = 1.3
const ASH_BOSS_HP: float = 1.25
## En Ceniza el contacto quita medio corazón más desde esta planta y los disparos, un corazón
## entero desde esta otra.
const ASH_CONTACT_BONUS_FROM_FLOOR: int = 2
const ASH_SHOT_BONUS_FROM_FLOOR: int = 3
## Corazones de menos al empezar.
const ASH_HEART_PENALTY: int = 1
## Multiplicador de la probabilidad de recompensa al limpiar una sala.
const ASH_REWARD_SCALE: float = 0.7
## Multiplicador general de dureza que pueden usar otras partes (campeones, etc.): 1 en Normal.
const ASH_SCALE: float = 1.3

## Modo de la partida: lo fija el título al empezar (el desafío diario siempre es Normal).
static var ash_mode: bool = false


static func is_ash_mode() -> bool:
	return ash_mode


## 1.0 en Normal, ASH_SCALE en Ceniza: para escalar cualquier cosa según el modo.
static func ash_scale() -> float:
	return ASH_SCALE if ash_mode else 1.0


## Nombre corto del modo para guardar resultados ("normal" o "ash").
static func mode_id() -> String:
	return "ash" if ash_mode else "normal"


## Multiplicador de recompensas al limpiar salas.
static func reward_scale() -> float:
	return ASH_REWARD_SCALE if ash_mode else 1.0


## Objeto virtual con el corazón de menos del modo Ceniza (null en Normal).
static func ash_penalty_item() -> ItemData:
	if not ash_mode:
		return null
	var it: ItemData = ItemData.new()
	it.id = &"modo_ceniza"
	it.hearts = -ASH_HEART_PENALTY
	return it


static func enemy_hp_scale(floor_number: int) -> float:
	var scale: float = ENEMY_HP_BY_FLOOR[clampi(floor_number, 1, ENEMY_HP_BY_FLOOR.size()) - 1]
	return scale * (ASH_ENEMY_HP if ash_mode else 1.0)


static func boss_hp_scale(floor_number: int) -> float:
	return (1.0 + BOSS_HP_PER_FLOOR * maxi(0, floor_number - 1)) * (ASH_BOSS_HP if ash_mode else 1.0)


## Daño de contacto (medios corazones) de un enemigo con daño base `base` en la planta.
static func contact_damage(base: int, floor_number: int) -> int:
	var from: int = ASH_CONTACT_BONUS_FROM_FLOOR if ash_mode else CONTACT_BONUS_FROM_FLOOR
	return base + (1 if floor_number >= from else 0)


## Daño (medios corazones) de un disparo enemigo o de jefe en la planta.
static func shot_damage(floor_number: int) -> int:
	var from: int = ASH_SHOT_BONUS_FROM_FLOOR if ash_mode else SHOT_BONUS_FROM_FLOOR
	return 2 if floor_number >= from else 1


## Probabilidad de campeón de un enemigo de sala en la planta.
static func champion_chance(floor_number: int) -> float:
	return CHAMPION_CHANCE_BY_FLOOR[clampi(floor_number, 1, CHAMPION_CHANCE_BY_FLOOR.size()) - 1]
