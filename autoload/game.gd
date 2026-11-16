extends Node
## Estado global de la partida: semilla, generadores aleatorios por sistema,
## estadísticas e inventario del jugador, contador de tiempo.

const RNG_SALT_FLOOR: int = 0x1001
const RNG_SALT_LOOT: int = 0x2002
const RNG_SALT_ENEMIES: int = 0x3003

var seed_value: int = 0
var floor_number: int = 1
var run_time: float = 0.0
var run_active: bool = false
var eight_direction_shooting: bool = false
var debug_enabled: bool = false
var god_mode: bool = false

## Un único RandomNumberGenerator por sistema. La misma semilla da la misma partida.
var rng_floor: RandomNumberGenerator = RandomNumberGenerator.new()
var rng_loot: RandomNumberGenerator = RandomNumberGenerator.new()
var rng_enemies: RandomNumberGenerator = RandomNumberGenerator.new()

var stats: PlayerStats = PlayerStats.new()
var collected_item_ids: Array[StringName] = []


func _process(delta: float) -> void:
	if run_active and not get_tree().paused:
		run_time += delta


func new_run(requested_seed: int = 0) -> void:
	seed_value = requested_seed if requested_seed != 0 else _random_seed()
	floor_number = 1
	run_time = 0.0
	run_active = true
	god_mode = false
	collected_item_ids.clear()
	stats = PlayerStats.new()
	stats.recalculate([])
	_seed_rngs()
	Events.run_started.emit(seed_value)


func end_run(victory: bool) -> void:
	run_active = false
	Events.run_ended.emit(victory)


func _seed_rngs() -> void:
	rng_floor.seed = hash([seed_value, RNG_SALT_FLOOR, floor_number])
	rng_loot.seed = hash([seed_value, RNG_SALT_LOOT, floor_number])
	rng_enemies.seed = hash([seed_value, RNG_SALT_ENEMIES, floor_number])


## Resiembra los generadores de botín y enemigos para una sala concreta: así el contenido
## de cada sala no depende del orden en que se visiten.
func reseed_for_room(cell: Vector2i) -> void:
	rng_loot.seed = hash([seed_value, RNG_SALT_LOOT, floor_number, cell])
	rng_enemies.seed = hash([seed_value, RNG_SALT_ENEMIES, floor_number, cell])


func next_floor() -> void:
	floor_number += 1
	_seed_rngs()
	Events.floor_changed.emit(floor_number)


func _random_seed() -> int:
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.randomize()
	return r.randi_range(1, 999_999_999)


func seed_to_text() -> String:
	return "%09d" % seed_value


func formatted_time() -> String:
	var total: int = int(run_time)
	@warning_ignore("integer_division")
	var minutes: int = total / 60
	var seconds: int = total % 60
	return "%02d:%02d" % [minutes, seconds]
