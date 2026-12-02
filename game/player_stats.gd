class_name PlayerStats
extends Resource
## Estadísticas del jugador. Los valores finales se recalculan a partir de los objetos
## que lleva (`recalculate`). Las bases nunca se tocan desde fuera; los objetos aportan
## modificadores y la suma se guarda en los campos finales.

# --- Bases (sin objetos) ---
const BASE_MAX_HEARTS: int = 3          # 3 corazones = 6 medios
const BASE_DAMAGE: float = 3.5
const BASE_FIRE_RATE: float = 2.6        # disparos por segundo
const BASE_SHOT_SPEED: float = 300.0     # px/s (casillas de 32 px)
const BASE_RANGE: float = 250.0          # px recorridos antes de caer (~8 casillas)
const BASE_MOVE_SPEED: float = 165.0     # px/s
const BASE_LUCK: float = 0.0
const BASE_SHOT_SIZE: float = 1.0        # escala del proyectil
const MIN_FIRE_RATE: float = 0.4
const MAX_HEARTS: int = 12
const MAX_FIRE_RATE: float = 12.0

# --- Vida (en medios corazones) ---
@export var max_halves: int = BASE_MAX_HEARTS * 2
@export var halves: int = BASE_MAX_HEARTS * 2

# --- Finales (recalculadas) ---
@export var damage: float = BASE_DAMAGE
@export var fire_rate: float = BASE_FIRE_RATE
@export var shot_speed: float = BASE_SHOT_SPEED
@export var shot_range: float = BASE_RANGE
@export var move_speed: float = BASE_MOVE_SPEED
@export var luck: float = BASE_LUCK
@export var shot_size: float = BASE_SHOT_SIZE

## Aceleración para la inercia ligera del movimiento (px/s^2).
var acceleration: float = 1900.0
## Fracción de la velocidad del jugador que heredan los proyectiles.
var velocity_inheritance: float = 0.35
## Daño de contacto base de los proyectiles multiplicado por esto (sinergias lo ajustan).
var damage_multiplier: float = 1.0


## Recalcula todo desde las bases más la lista de objetos (ItemData) equipados.
## Devuelve self para encadenar.
func recalculate(items: Array) -> PlayerStats:
	var add_hearts: int = 0
	var add_damage: float = 0.0
	var mult_damage: float = 1.0
	var add_fire_rate: float = 0.0
	var mult_fire_rate: float = 1.0
	var add_shot_speed: float = 0.0
	var add_range: float = 0.0
	var add_move: float = 0.0
	var add_luck: float = 0.0
	var mult_size: float = 1.0
	for item: Variant in items:
		if item == null:
			continue
		add_hearts += int(_num(item, "hearts", 0.0))
		add_damage += _num(item, "damage", 0.0)
		mult_damage *= _num(item, "damage_multiplier", 1.0)
		add_fire_rate += _num(item, "fire_rate", 0.0)
		mult_fire_rate *= _num(item, "fire_rate_multiplier", 1.0)
		add_shot_speed += _num(item, "shot_speed", 0.0)
		add_range += _num(item, "shot_range", 0.0)
		add_move += _num(item, "move_speed", 0.0)
		add_luck += _num(item, "luck", 0.0)
		mult_size *= _num(item, "shot_size_multiplier", 1.0)
	var old_max: int = max_halves
	max_halves = clampi((BASE_MAX_HEARTS + add_hearts) * 2, 2, MAX_HEARTS * 2)
	if max_halves > old_max:
		halves += max_halves - old_max
	halves = clampi(halves, 0, max_halves)
	damage = maxf(0.5, (BASE_DAMAGE + add_damage) * mult_damage * damage_multiplier)
	fire_rate = clampf((BASE_FIRE_RATE + add_fire_rate) * mult_fire_rate, MIN_FIRE_RATE, MAX_FIRE_RATE)
	shot_speed = maxf(110.0, BASE_SHOT_SPEED + add_shot_speed)
	shot_range = maxf(80.0, BASE_RANGE + add_range)
	move_speed = clampf(BASE_MOVE_SPEED + add_move, 80.0, 330.0)
	luck = BASE_LUCK + add_luck
	shot_size = clampf(BASE_SHOT_SIZE * mult_size, 0.5, 3.0)
	return self


## Lee un campo numérico de un objeto (Resource o Dictionary); `fallback` si no existe.
static func _num(item: Variant, key: String, fallback: float) -> float:
	var v: Variant = item.get(key)
	if v == null:
		return fallback
	return float(v)


func fire_interval() -> float:
	return 1.0 / fire_rate


func is_dead() -> bool:
	return halves <= 0


## Quita `amount` medios corazones. Devuelve lo que se quitó de verdad.
func take_damage(amount: int) -> int:
	var before: int = halves
	halves = maxi(0, halves - amount)
	return before - halves


## Cura `amount` medios corazones sin pasar del máximo. Devuelve lo curado.
func heal(amount: int) -> int:
	var before: int = halves
	halves = mini(max_halves, halves + amount)
	return halves - before
