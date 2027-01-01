class_name BalanceModel
extends RefCounted
## Modelo numérico del equilibrio. Lógica pura (sin escena) que usan
## `tools/balance_report.gd` para escribir docs/EQUILIBRIO.md y tests/test_balance.gd para
## vigilar la curva de dificultad y la economía. Todo sale de los datos reales del juego
## (EnemyData, jefes, ItemTable, FloorGenerator, Room); aquí no hay números de equilibrio propios.

const FLOORS: int = 4
## Partidas simuladas para el build típico y la economía.
const SAMPLES: int = 400


# ---------------------------------------------------------------- jugador

## DPS sobre un solo objetivo: daño × cadencia × lágrimas por ráfaga que van al frente.
static func dps(stats: PlayerStats, extra_shots: int = 0) -> float:
	return stats.damage * stats.fire_rate * (1 + extra_shots)


## Disparos para bajar `hp` con lágrimas de `damage`.
static func shots_to_kill(hp: float, damage: float) -> int:
	return ceili(hp / damage - 0.0001)


static func base_stats() -> PlayerStats:
	return PlayerStats.new().recalculate([])


## Estadísticas de una lista de objetos, con las sinergias que formen.
static func stats_for(items: Array[ItemData]) -> PlayerStats:
	var ids: Array[StringName] = []
	for it: ItemData in items:
		ids.append(it.id)
	var all: Array = items.duplicate()
	for def: Dictionary in Synergies.active_for(ids):
		all.append(Synergies.bonus_item(def))
	return PlayerStats.new().recalculate(all)


static func extra_shots_for(items: Array[ItemData]) -> int:
	var ids: Array[StringName] = []
	var n: int = 0
	for it: ItemData in items:
		ids.append(it.id)
		n += it.extra_shots
	for def: Dictionary in Synergies.active_for(ids):
		n += int(def.get("extra_shots", 0))
	return n


## Objetos con los que se llega a pelear en la planta `floor_number`: el tesoro de cada planta
## hasta esta, el objeto de jefe de las anteriores y el de las salas de elección (laboratorio y
## crisol) cuando salen, con la frecuencia con que las pone el generador (se supone que hay llave
## para el laboratorio y vida para el crisol). Los activos ocupan su sitio pero no suman.
static func sample_build(floor_number: int, rng: RandomNumberGenerator) -> Array[ItemData]:
	var items: Array[ItemData] = []
	var seen: Array = []
	for f: int in range(1, floor_number + 1):
		# [grupo, calidad mínima]
		var picks: Array = [[ItemData.Pool.TREASURE, 0]]
		var odds: Dictionary = room_kind_odds(f)
		if rng.randf() < float(odds.get(FloorLayout.RoomKind.LAB, 0.0)):
			picks.append([ItemData.Pool.TREASURE, 0])
		if rng.randf() < float(odds.get(FloorLayout.RoomKind.CRUCIBLE, 0.0)):
			picks.append([ItemData.Pool.TREASURE, Room.CRUCIBLE_MIN_QUALITY])
		if f < floor_number:
			picks.append([ItemData.Pool.BOSS, 0])
		for pick: Array in picks:
			var it: ItemData = ContentDB.random_item(pick[0], rng, seen, int(pick[1]))
			if it == null:
				continue
			seen.append(it.id)
			if not it.active:
				items.append(it)
	return items


static var _odds_cache: Dictionary = {}


## Fracción de plantas generadas que tienen cada tipo de sala: {RoomKind: 0..1}. Se calcula una
## vez por planta con semillas fijas.
static func room_kind_odds(floor_number: int, samples: int = SAMPLES) -> Dictionary:
	var key: Vector2i = Vector2i(floor_number, samples)
	if _odds_cache.has(key):
		return _odds_cache[key]
	var counts: Dictionary = {}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for s: int in samples:
		rng.seed = hash([s, floor_number, 0x0DD5])
		var layout: FloorLayout = FloorGenerator.generate(rng, floor_number)
		var kinds: Dictionary = {}
		for info: FloorLayout.RoomInfo in layout.rooms.values():
			kinds[info.kind] = true
		for k: int in kinds:
			counts[k] = int(counts.get(k, 0)) + 1
	var out: Dictionary = {}
	for k: int in counts:
		out[k] = float(counts[k]) / samples
	_odds_cache[key] = out
	return out


## Build típico de la planta: medianas de daño, cadencia y DPS de `samples` partidas.
## Devuelve {damage, fire_rate, dps, dps_low (percentil 25), items (media de pasivos), max_halves}.
static func typical_build(floor_number: int, samples: int = SAMPLES) -> Dictionary:
	var damages: Array[float] = []
	var rates: Array[float] = []
	var dpss: Array[float] = []
	var halves: Array[float] = []
	var item_count: int = 0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for s: int in samples:
		rng.seed = hash([s, floor_number, 0xB11D])
		var items: Array[ItemData] = sample_build(floor_number, rng)
		item_count += items.size()
		var st: PlayerStats = stats_for(items)
		damages.append(st.damage)
		rates.append(st.fire_rate)
		dpss.append(dps(st, extra_shots_for(items)))
		halves.append(st.max_halves)
	return {
		"damage": _percentile(damages, 0.5),
		"fire_rate": _percentile(rates, 0.5),
		"dps": _percentile(dpss, 0.5),
		"dps_low": _percentile(dpss, 0.25),
		"items": float(item_count) / samples,
		"max_halves": _percentile(halves, 0.5),
	}


static func _percentile(values: Array[float], p: float) -> float:
	var v: Array[float] = values.duplicate()
	v.sort()
	return v[clampi(int(round(p * (v.size() - 1))), 0, v.size() - 1)]


## Cuánto multiplica un pasivo el DPS de Nix sin objetos (solo estadísticas y lágrimas extra).
static func item_dps_factor(item: ItemData) -> float:
	var items: Array[ItemData] = [item]
	return dps(stats_for(items), extra_shots_for(items)) / dps(base_stats())


# ---------------------------------------------------------------- enemigos y jefes

## Enemigos que pueden salir en las salas (los de nivel 0 solo nacen de otros).
static func room_enemies() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for e: EnemyData in ContentDB.ENEMIES:
		if e.tier >= 1:
			out.append(e)
	return out


static func enemy_hp(data: EnemyData, floor_number: int) -> float:
	return data.max_hp * Difficulty.enemy_hp_scale(floor_number)


## Vida que hay que quitar para acabar con el enemigo, incluidas las crías al dividirse.
static func enemy_total_hp(data: EnemyData, floor_number: int) -> float:
	var hp: float = enemy_hp(data, floor_number)
	if data.behavior == EnemyData.Behavior.SPLITTER and data.spawn_child != null:
		hp += data.spawn_count * enemy_hp(data.spawn_child, floor_number)
	return hp


## Vida media de un enemigo de un nivel en la planta (contando las crías de los que se dividen).
static func tier_mean_hp(tier: int, floor_number: int) -> float:
	var options: Array[EnemyData] = ContentDB.enemies_for(tier, floor_number)
	var total: float = 0.0
	for e: EnemyData in options:
		total += enemy_total_hp(e, floor_number)
	return total / maxf(1.0, options.size())


## Vida base de cada jefe (planta 1..4) antes del escalado. `variant`: su variante rara.
static func boss_base_hp(floor_number: int, variant: bool = false) -> float:
	var b: Boss = Room.boss_for_floor(floor_number, 0.0 if variant else 1.0)
	var hp: float = b.max_hp
	b.free()
	return hp


static func boss_name(floor_number: int, variant: bool = false) -> String:
	var b: Boss = Room.boss_for_floor(floor_number, 0.0 if variant else 1.0)
	var n: String = b.boss_name
	b.free()
	return n


## Vida real del jefe de la planta (con el escalado de Difficulty). Cada fase es la mitad.
static func boss_hp(floor_number: int, variant: bool = false) -> float:
	return boss_base_hp(floor_number, variant) * Difficulty.boss_hp_scale(floor_number)


## Vida de una fase concreta (la fase 2 empieza al PHASE_TWO_AT de la vida).
static func boss_phase_hp(floor_number: int, phase: int) -> float:
	var total: float = boss_hp(floor_number)
	return total * (1.0 - Boss.PHASE_TWO_AT) if phase == 1 else total * Boss.PHASE_TWO_AT


# ---------------------------------------------------------------- salas y economía

## Enemigos por nivel de una plantilla: {1: n, 2: n}.
static func template_enemies(template_id: String) -> Dictionary:
	var out: Dictionary = {1: 0, 2: 0}
	for layout: Dictionary in RoomLayouts.LAYOUTS:
		if layout["id"] != template_id:
			continue
		for row: String in layout["rows"]:
			out[1] += row.count("e")
			out[2] += row.count("E")
	return out


## Simula `samples` plantas sueltas: salas, vida enemiga por sala y botín de las recompensas.
## Devuelve medias por planta y percentiles de monedas.
static func floor_economy(floor_number: int, samples: int = SAMPLES) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var coins: Array[float] = []
	var sums: Dictionary = {"rooms": 0.0, "fights": 0.0, "room_hp": 0.0, "keys": 0.0, "bombs": 0.0,
		"hearts": 0.0, "coins_secret": 0.0, "reagents": 0.0, "enemies": 0.0}
	for s: int in samples:
		rng.seed = hash([s, floor_number, 0xF100])
		var loot: Dictionary = floor_loot(floor_number, rng)
		coins.append(loot["coins"])
		for k: String in ["rooms", "fights", "room_hp", "keys", "bombs", "hearts", "reagents", "enemies"]:
			sums[k] += loot[k]
		sums["coins_secret"] += loot["coins"] + secret_loot(rng)["coins"]
	var out: Dictionary = {}
	for k: String in sums.keys():
		out[k] = sums[k] / samples
	out["room_hp"] = sums["room_hp"] / maxf(1.0, sums["fights"])
	out["room_enemies"] = sums["enemies"] / maxf(1.0, sums["fights"])
	out["coins"] = _mean(coins)
	out["coins_p10"] = _percentile(coins, 0.1)
	out["coins_p90"] = _percentile(coins, 0.9)
	return out


## Genera una planta con `rng` y reparte las recompensas de sus combates como lo hace Room
## (sin suerte). Devuelve {rooms, fights, room_hp (suma), coins, keys, bombs, hearts, items}
## (items: objetos salidos de cofres).
static func floor_loot(floor_number: int, rng: RandomNumberGenerator) -> Dictionary:
	var layout: FloorLayout = FloorGenerator.generate(rng, floor_number)
	var loot: Dictionary = {"rooms": layout.room_count(), "fights": 0, "room_hp": 0.0,
		"coins": 0, "keys": 0, "bombs": 0, "hearts": 0, "items": 0, "reagents": 0, "enemies": 0}
	var mean1: float = tier_mean_hp(1, floor_number)
	var mean2: float = tier_mean_hp(2, floor_number)
	for info: FloorLayout.RoomInfo in layout.rooms.values():
		if info.kind != FloorLayout.RoomKind.NORMAL and info.kind != FloorLayout.RoomKind.CHALLENGE:
			continue
		var count: Dictionary = template_enemies(info.template_id)
		if count[1] + count[2] == 0:
			continue
		loot["fights"] += 1
		loot["room_hp"] += count[1] * mean1 + count[2] * mean2
		loot["enemies"] += count[1] + count[2]
		if rng.randf() <= Room.CLEAR_REWARD_CHANCE:
			_add_reward(loot, Room.random_reward(rng), rng)
	return loot


## Lo que suelta la sala secreta (2-4 recompensas, como Room._stock_secret).
static func secret_loot(rng: RandomNumberGenerator) -> Dictionary:
	var loot: Dictionary = {"coins": 0, "keys": 0, "bombs": 0, "hearts": 0, "items": 0}
	for i: int in rng.randi_range(2, 4):
		_add_reward(loot, Room.random_reward(rng), rng)
	return loot


## Simula `samples` partidas de la planta 1 a la 4 arrastrando monedas y llaves. Nix abre
## primero el tesoro (gratis hasta Room.FREE_TREASURE_FLOORS, con llave después), luego la
## tienda si le queda llave, y compra el objeto si le llega. No cuenta la sala secreta ni la suerte.
## Devuelve por planta: {coins (al llegar a la tienda), treasure, shop, buy (fracciones 0..1),
## chest_items (objetos de cofres por planta, de media)}.
static func run_economy(samples: int = SAMPLES) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var out: Dictionary = {}
	for f: int in range(1, FLOORS + 1):
		out[f] = {"coins": 0.0, "treasure": 0.0, "shop": 0.0, "buy": 0.0, "chest_items": 0.0}
	for s: int in samples:
		rng.seed = hash([s, 0xEC0])
		var coins: int = 0
		var keys: int = Game.START_KEYS
		for f: int in range(1, FLOORS + 1):
			var loot: Dictionary = floor_loot(f, rng)
			coins = mini(99, coins + int(loot["coins"]))
			keys += int(loot["keys"])
			var row: Dictionary = out[f]
			row["chest_items"] += float(loot["items"])
			if f <= Room.FREE_TREASURE_FLOORS or keys > 0:
				if f > Room.FREE_TREASURE_FLOORS:
					keys -= 1
				row["treasure"] += 1.0
			row["coins"] += coins
			if keys > 0:
				keys -= 1
				row["shop"] += 1.0
				if coins >= Room.SHOP_ITEM_PRICE:
					coins -= Room.SHOP_ITEM_PRICE
					row["buy"] += 1.0
	for f: int in out.keys():
		for k: String in out[f].keys():
			out[f][k] /= samples
	return out


## Llaves que pide la planta: la tienda siempre está cerrada y el tesoro pasada la planta
## Room.FREE_TREASURE_FLOORS.
static func keys_needed(floor_number: int) -> int:
	return 2 if floor_number > Room.FREE_TREASURE_FLOORS else 1


static func _add_reward(loot: Dictionary, kind: Pickup.Kind, rng: RandomNumberGenerator) -> void:
	match kind:
		Pickup.Kind.COIN:
			loot["coins"] += 1
		Pickup.Kind.COIN_BIG:
			loot["coins"] += 5
		Pickup.Kind.KEY:
			loot["keys"] += 1
		Pickup.Kind.BOMB:
			loot["bombs"] += 1
		Pickup.Kind.HEART_HALF:
			loot["hearts"] += 1
		Pickup.Kind.HEART_FULL:
			loot["hearts"] += 2
		Pickup.Kind.REAGENT:
			loot["reagents"] = int(loot.get("reagents", 0)) + 1
		Pickup.Kind.CHEST:
			# Igual que Room._on_chest_opened: a veces un objeto; si no, 2-3 recompensas y los
			# cofres pasan a moneda grande.
			if rng.randf() < Room.CHEST_ITEM_CHANCE:
				loot["items"] += 1
				return
			for i: int in rng.randi_range(2, 3):
				var k: Pickup.Kind = Room.random_reward(rng)
				_add_reward(loot, Pickup.Kind.COIN_BIG if k == Pickup.Kind.CHEST else k, rng)


static func _mean(values: Array[float]) -> float:
	var t: float = 0.0
	for v: float in values:
		t += v
	return t / maxf(1.0, values.size())


# ---------------------------------------------------------------- objetos

## Reparto de calidades de un grupo: {calidad: [objetos, probabilidad]}.
static func quality_distribution(pool: ItemData.Pool) -> Dictionary:
	var counts: Dictionary = {}
	var weight: Dictionary = {}
	var total: float = 0.0
	for it: ItemData in ContentDB.items():
		if not it.pools.has(pool):
			continue
		var q: int = clampi(it.quality, 0, 4)
		var w: float = ContentDB.QUALITY_WEIGHTS[q]
		counts[q] = int(counts.get(q, 0)) + 1
		weight[q] = float(weight.get(q, 0.0)) + w
		total += w
	var out: Dictionary = {}
	for q: int in range(0, 5):
		if counts.has(q):
			out[q] = [counts[q], weight[q] / total]
	return out
