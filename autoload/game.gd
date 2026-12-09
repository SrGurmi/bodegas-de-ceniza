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
## Aprendiz con el que se juega (ver game/characters.gd). Lo elige el título.
var character: StringName = Characters.DEFAULT

## Un único RandomNumberGenerator por sistema. La misma semilla da la misma partida.
var rng_floor: RandomNumberGenerator = RandomNumberGenerator.new()
var rng_loot: RandomNumberGenerator = RandomNumberGenerator.new()
var rng_enemies: RandomNumberGenerator = RandomNumberGenerator.new()

var stats: PlayerStats = PlayerStats.new()
var collected_item_ids: Array[StringName] = []
## Pasivos recogidos (en orden) y objeto activo con su carga (en salas).
var items: Array[ItemData] = []
var active_item: ItemData
var active_charge: int = 0
var synergy_ids: Array[StringName] = []
## Objetos que ya han aparecido en esta partida (no se repiten en pedestales).
var seen_item_ids: Array[StringName] = []
## Color actual de las lágrimas (lo cambian algunos objetos).
var tear_color: Color = SpritesActors.ESSENCE
var _flags: Dictionary = {}
## La Pluma de fénix ya se ha gastado en esta partida.
var revive_used: bool = false

# Inventario de consumibles.
const START_BOMBS: int = 1
const START_KEYS: int = 1
var coins: int = 0
var bombs: int = START_BOMBS
var keys: int = START_KEYS


func add_coins(n: int) -> void:
	coins = clampi(coins + n, 0, 99)
	_emit_inventory()


func add_bombs(n: int) -> void:
	bombs = clampi(bombs + n, 0, 99)
	_emit_inventory()


func add_keys(n: int) -> void:
	keys = clampi(keys + n, 0, 99)
	_emit_inventory()


func spend_coins(n: int) -> bool:
	if coins < n:
		return false
	coins -= n
	_emit_inventory()
	return true


func use_key() -> bool:
	if keys <= 0:
		return false
	keys -= 1
	_emit_inventory()
	return true


func use_bomb() -> bool:
	if bombs <= 0:
		return false
	bombs -= 1
	_emit_inventory()
	return true


# ---------------------------------------------------------------- objetos

## Recoge un objeto: pasivo (se suma a la lista) o activo (sustituye al actual, que se devuelve
## para dejarlo en el pedestal). Aplica consumibles, curación y sinergias.
func add_item(item: ItemData) -> ItemData:
	var dropped: ItemData = null
	if not collected_item_ids.has(item.id):
		collected_item_ids.append(item.id)
	if item.active:
		dropped = active_item
		active_item = item
		active_charge = item.charge
		Events.active_item_changed.emit(active_item, active_charge)
	else:
		items.append(item)
	if item.give_coins > 0:
		add_coins(item.give_coins)
	if item.give_bombs > 0:
		add_bombs(item.give_bombs)
	if item.give_keys > 0:
		add_keys(item.give_keys)
	refresh_build()
	if item.heal > 0:
		stats.heal(item.heal)
		Events.player_health_changed.emit(stats.halves, stats.max_halves)
	Events.item_collected.emit(item)
	return dropped


## Recalcula estadísticas, banderas, sinergias y color de lágrima desde los objetos.
func refresh_build() -> void:
	var ids: Array[StringName] = []
	for it: ItemData in items:
		ids.append(it.id)
	var all: Array = items.duplicate()
	# Las estadísticas propias del aprendiz van primero: los objetos mandan sobre su color.
	var innate: ItemData = Characters.bonus_item(character)
	if innate != null:
		all.push_front(innate)
	for def: Dictionary in Synergies.active_for(ids):
		var sid: StringName = StringName(def["id"])
		all.append(Synergies.bonus_item(def))
		if not synergy_ids.has(sid):
			synergy_ids.append(sid)
			Events.synergy_activated.emit(def["name"])
	_flags.clear()
	tear_color = SpritesActors.ESSENCE
	for it: Variant in all:
		var data: ItemData = it as ItemData
		for f: StringName in data.flags:
			_flags[f] = true
		if data.tear_color.a > 0.0:
			tear_color = data.tear_color
		if data.flying:
			_flags[&"flying"] = true
	stats.recalculate(all)
	Events.player_stats_changed.emit(stats)
	Events.player_health_changed.emit(stats.halves, stats.max_halves)


func has_flag(flag: StringName) -> bool:
	return _flags.has(flag)


## Modificadores de disparo de todos los pasivos (sin repetir).
func shot_effects() -> Array[StringName]:
	var out: Array[StringName] = []
	for it: ItemData in items:
		for e: StringName in it.shot_effects:
			if not out.has(e):
				out.append(e)
	return out


func extra_shots() -> int:
	var n: int = 0
	for it: ItemData in items:
		n += it.extra_shots
	for def: Dictionary in Synergies.active_for(collected_item_ids):
		n += int(def.get("extra_shots", 0))
	return n


func familiars() -> Array[StringName]:
	var out: Array[StringName] = []
	for it: ItemData in items:
		if it.familiar != &"":
			out.append(it.familiar)
	return out


## Elige un objeto nuevo para un pedestal y lo marca como visto.
func roll_item(pool: ItemData.Pool, rng: RandomNumberGenerator) -> ItemData:
	var exclude: Array = collected_item_ids.duplicate()
	exclude.append_array(seen_item_ids)
	var it: ItemData = ContentDB.random_item(pool, rng, exclude)
	if it != null:
		seen_item_ids.append(it.id)
	return it


## Suma carga al activo (una por sala limpiada).
func charge_active(amount: int = 1) -> void:
	if active_item == null or active_charge >= active_item.charge:
		return
	active_charge = mini(active_item.charge, active_charge + amount)
	Events.active_item_changed.emit(active_item, active_charge)


func active_ready() -> bool:
	return active_item != null and active_charge >= active_item.charge


func consume_active() -> void:
	active_charge = 0
	Events.active_item_changed.emit(active_item, active_charge)


func _emit_inventory() -> void:
	Events.player_inventory_changed.emit(coins, bombs, keys)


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
	items.clear()
	active_item = null
	active_charge = 0
	synergy_ids.clear()
	seen_item_ids.clear()
	revive_used = false
	_flags.clear()
	tear_color = SpritesActors.ESSENCE
	stats = PlayerStats.new()
	stats.recalculate([])
	coins = 0
	bombs = START_BOMBS
	keys = START_KEYS
	_seed_rngs()
	# El marcador puede conservar el activo de la partida anterior (o de otro aprendiz).
	Events.active_item_changed.emit(active_item, active_charge)
	_apply_character()
	Events.run_started.emit(seed_value)
	_emit_inventory()


## Estadísticas y objeto inicial del aprendiz. Va antes de `run_started` para que el
## objeto inicial no cuente como encontrado.
func _apply_character() -> void:
	var start: ItemData = Characters.start_item(character)
	if start != null:
		add_item(start)
	else:
		refresh_build()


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
