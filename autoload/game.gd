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
## Peldaño de las pilas de transmutación en esta partida (ver TransmutePile).
var transmute_level: int = 0

# Reactivos (ver game/reagents.gd).
## Frascos que se llevan, en orden (el primero es el que se bebe).
var reagents: Array[StringName] = []
## Aspecto de cada reactivo en esta partida (id -> índice de Reagents.LOOKS).
var reagent_looks: Dictionary = {}
## Reactivos identificados en esta partida.
var identified_reagents: Array[StringName] = []
## Bonos que duran hasta salir de la sala (Furia destilada, Lastre de plomo): campo -> valor.
var _room_bonus: Dictionary = {}
## Para el resumen final: enemigos derrotados, monedas gastadas y el último golpe recibido
## (ver RunSummary.cause_from), que es la causa de la muerte.
var run_kills: int = 0
var run_coins_spent: int = 0
var last_hit: Dictionary = {}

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
	run_coins_spent += n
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


# ---------------------------------------------------------------- reactivos

## Frascos que caben: 1, o 2 con la Faltriquera de vidrio.
func reagent_capacity() -> int:
	return 2 if has_flag(&"reagent_pouch") else 1


func can_take_reagent() -> bool:
	return reagents.size() < reagent_capacity()


## Guarda un frasco si cabe. Con la Tabla de afinidades se identifica al cogerlo.
func add_reagent(id: StringName) -> bool:
	if not can_take_reagent() or Reagents.find(id).is_empty():
		return false
	reagents.append(id)
	if has_flag(&"identify_reagents"):
		identify_reagent(id, false)
	Events.reagents_changed.emit()
	return true


func reagent_look(id: StringName) -> int:
	return int(reagent_looks.get(id, 0))


func is_reagent_identified(id: StringName) -> bool:
	return identified_reagents.has(id)


## Marca un reactivo como conocido en esta partida. `drunk` = se ha bebido (cuenta para la
## galería y el logro; identificarlo con un objeto no).
func identify_reagent(id: StringName, drunk: bool = true) -> void:
	if not identified_reagents.has(id):
		identified_reagents.append(id)
	if drunk:
		Events.reagent_identified.emit(id)
	else:
		Events.reagents_changed.emit()


## Bebe el primer frasco: aplica su efecto y lo identifica. Devuelve su id (&"" si no hay).
func use_reagent(player: Player) -> StringName:
	if reagents.is_empty():
		return &""
	var id: StringName = reagents.pop_front()
	identify_reagent(id, true)
	ReagentEffects.apply(id, player, 2 if has_flag(&"reagent_double") else 1)
	Events.reagent_used.emit(id)
	Events.reagents_changed.emit()
	return id


## Bono temporal hasta salir de la sala: un multiplicador o una suma de estadística.
func set_room_bonus(field: StringName, value: float) -> void:
	if field.ends_with("multiplier"):
		_room_bonus[field] = float(_room_bonus.get(field, 1.0)) * value
	else:
		_room_bonus[field] = float(_room_bonus.get(field, 0.0)) + value
	refresh_build()


func clear_room_bonus() -> void:
	if _room_bonus.is_empty():
		return
	_room_bonus.clear()
	refresh_build()


func room_bonus(field: StringName) -> float:
	return float(_room_bonus.get(field, 1.0 if field.ends_with("multiplier") else 0.0))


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
	if has_flag(&"identify_reagents"):
		for id: StringName in Reagents.ids():
			if not identified_reagents.has(id):
				identify_reagent(id, false)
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
	# Modo Ceniza: un corazón menos.
	var ash: ItemData = Difficulty.ash_penalty_item()
	if ash != null:
		all.push_front(ash)
	if not _room_bonus.is_empty():
		var bonus: ItemData = ItemData.new()
		bonus.id = &"room_bonus"
		for field: StringName in _room_bonus:
			bonus.set(field, _room_bonus[field])
		all.append(bonus)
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


func _ready() -> void:
	Events.room_entered.connect(func(_c: Vector2i) -> void: clear_room_bonus())
	Events.enemy_died.connect(func(_e: Node2D, _p: Vector2) -> void:
		if run_active:
			run_kills += 1)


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
	transmute_level = 0
	reagents.clear()
	identified_reagents.clear()
	_room_bonus.clear()
	run_kills = 0
	run_coins_spent = 0
	last_hit = {}
	_flags.clear()
	tear_color = SpritesActors.ESSENCE
	stats = PlayerStats.new()
	stats.recalculate([])
	coins = 0
	bombs = START_BOMBS
	keys = START_KEYS
	_seed_rngs()
	reagent_looks = Reagents.looks_for_seed(seed_value)
	Events.reagents_changed.emit()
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
