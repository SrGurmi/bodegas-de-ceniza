class_name PlayerStats
extends Resource
## Estadísticas del jugador. Los valores finales se recalculan a partir de los objetos
## que lleva (`recalculate`). Las bases nunca se tocan desde fuera; los objetos aportan
## modificadores y la suma se guarda en los campos finales.

# --- Bases (sin objetos) ---
const BASE_MAX_HEARTS: int = 3          # 3 corazones = 6 medios
const BASE_DAMAGE: float = 3.5
const BASE_FIRE_RATE: float = 2.6        # disparos por segundo
const BASE_SHOT_SPEED: float = 170.0     # px/s
const BASE_RANGE: float = 150.0          # px recorridos antes de caer
const BASE_MOVE_SPEED: float = 95.0      # px/s
const BASE_LUCK: float = 0.0
const BASE_SHOT_SIZE: float = 1.0        # escala del proyectil
const MIN_FIRE_RATE: float = 0.4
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
var acceleration: float = 1100.0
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
	var add_shot_speed: float = 0.0
	var add_range: float = 0.0
	var add_move: float = 0.0
	var add_luck: float = 0.0
	var mult_size: float = 1.0
	for item: Variant in items:
		if item == null:
			continue
		add_hearts += int(item.get("hearts"))
		add_damage += float(item.get("damage"))
		mult_damage *= float(item.get("damage_multiplier")) if item.get("damage_multiplier") != null else 1.0
		add_fire_rate += float(item.get("fire_rate"))
		add_shot_speed += float(item.get("shot_speed"))
		add_range += float(item.get("shot_range"))
		add_move += float(item.get("move_speed"))
		add_luck += float(item.get("luck"))
		mult_size *= float(item.get("shot_size_multiplier")) if item.get("shot_size_multiplier") != null else 1.0
	var old_max: int = max_halves
	max_halves = maxi(2, (BASE_MAX_HEARTS + add_hearts) * 2)
	if max_halves > old_max:
		halves += max_halves - old_max
	halves = clampi(halves, 0, max_halves)
	damage = maxf(0.5, (BASE_DAMAGE + add_damage) * mult_damage * damage_multiplier)
	fire_rate = clampf(BASE_FIRE_RATE + add_fire_rate, MIN_FIRE_RATE, MAX_FIRE_RATE)
	shot_speed = maxf(60.0, BASE_SHOT_SPEED + add_shot_speed)
	shot_range = maxf(40.0, BASE_RANGE + add_range)
	move_speed = clampf(BASE_MOVE_SPEED + add_move, 45.0, 200.0)
	luck = BASE_LUCK + add_luck
	shot_size = clampf(BASE_SHOT_SIZE * mult_size, 0.5, 3.0)
	return self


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
