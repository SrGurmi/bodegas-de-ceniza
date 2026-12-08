class_name Difficulty
extends RefCounted
## Escalado por planta: el único sitio donde se decide cuánto más duros son los enemigos y
## los jefes según la profundidad. Enemigos y jefes leen de aquí; `docs/EQUILIBRIO.md`
## (tools/balance_report.gd) y tests/test_balance.gd lo usan para comprobar la curva.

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


static func enemy_hp_scale(floor_number: int) -> float:
	return ENEMY_HP_BY_FLOOR[clampi(floor_number, 1, ENEMY_HP_BY_FLOOR.size()) - 1]


static func boss_hp_scale(floor_number: int) -> float:
	return 1.0 + BOSS_HP_PER_FLOOR * maxi(0, floor_number - 1)


## Daño de contacto (medios corazones) de un enemigo con daño base `base` en la planta.
static func contact_damage(base: int, floor_number: int) -> int:
	return base + (1 if floor_number >= CONTACT_BONUS_FROM_FLOOR else 0)


## Daño (medios corazones) de un disparo enemigo o de jefe en la planta.
static func shot_damage(floor_number: int) -> int:
	return 2 if floor_number >= SHOT_BONUS_FROM_FLOOR else 1
