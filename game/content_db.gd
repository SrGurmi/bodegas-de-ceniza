class_name ContentDB
extends RefCounted
## Registro de contenido (enemigos, objetos). Listas explícitas de preload para que
## funcionen igual en el editor y en exportaciones Web.

const ENEMIES: Array[EnemyData] = [
	preload("res://content/enemies/limo_de_barril.tres"),
	preload("res://content/enemies/rata_de_bodega.tres"),
	preload("res://content/enemies/retorta.tres"),
	preload("res://content/enemies/carnero_de_corcho.tres"),
	preload("res://content/enemies/sapo_de_vapor.tres"),
	preload("res://content/enemies/mercurio.tres"),
	preload("res://content/enemies/alambique.tres"),
	preload("res://content/enemies/chispa_errante.tres"),
	preload("res://content/enemies/gusano_de_ceniza.tres"),
	preload("res://content/enemies/homunculo.tres"),
	preload("res://content/enemies/sudario_errante.tres"),
	preload("res://content/enemies/lapida_errante.tres"),
	preload("res://content/enemies/escoria_ardiente.tres"),
	preload("res://content/enemies/crisol_rabioso.tres"),
]


## Peso de aparición de cada calidad (0..4) dentro de un grupo de objetos.
const QUALITY_WEIGHTS: Array[float] = [1.0, 1.0, 0.8, 0.55, 0.35]

const TEMPLATE_DIR: String = "res://content/room_templates/"
const ITEM_DIR: String = "res://content/items/"

static var _items: Array[ItemData] = []


## Todos los objetos del catálogo (cargados una vez, en el orden de ItemTable).
static func items() -> Array[ItemData]:
	if _items.is_empty():
		for entry: Dictionary in ItemTable.ITEMS:
			var item: ItemData = load(ITEM_DIR + String(entry["id"]) + ".tres") as ItemData
			if item != null:
				_items.append(item)
	return _items


static func item(id: StringName) -> ItemData:
	for it: ItemData in items():
		if it.id == id:
			return it
	return null


## Objeto aleatorio del grupo `pool`, sin repetir los de `exclude` (ids). La calidad alta
## pesa menos. Si el grupo se agota, cae al tesoro y luego a cualquiera.
## Aquí, y solo aquí, se quitan los objetos que aún no se han desbloqueado (ver Unlocks).
## Con `min_quality` solo valen objetos de esa calidad o más (si no queda ninguno, cualquiera).
static func random_item(pool: ItemData.Pool, rng: RandomNumberGenerator, exclude: Array, min_quality: int = 0) -> ItemData:
	var locked: Array[StringName] = Unlocks.locked_now()
	for attempt_pool: int in [pool, ItemData.Pool.TREASURE, -1]:
		var options: Array[ItemData] = []
		var weights: Array[float] = []
		var total: float = 0.0
		for it: ItemData in items():
			if exclude.has(it.id) or locked.has(it.id) or it.quality < min_quality:
				continue
			if attempt_pool >= 0 and not it.pools.has(attempt_pool):
				continue
			var w: float = QUALITY_WEIGHTS[clampi(it.quality, 0, 4)]
			options.append(it)
			weights.append(w)
			total += w
		if options.is_empty():
			continue
		var roll: float = rng.randf() * total
		for i: int in options.size():
			roll -= weights[i]
			if roll <= 0.0:
				return options[i]
		return options[-1]
	if min_quality > 0:
		return random_item(pool, rng, exclude)
	return null


## Identificadores de plantilla por tipo con dificultad <= `max_difficulty` (0 = cualquiera).
## Para salas normales prefiere la dificultad exacta y cae a menores si no hay.
## Las plantillas con "min_floor" solo salen desde esa planta.
static func template_ids(kind: StringName, difficulty: int, floor_number: int = 99) -> Array[String]:
	var exact: Array[String] = []
	var lower: Array[String] = []
	for layout: Dictionary in RoomLayouts.LAYOUTS:
		if StringName(layout["kind"]) != kind:
			continue
		if int(layout.get("min_floor", 1)) > floor_number:
			continue
		var d: int = int(layout["difficulty"])
		if d == difficulty or kind != &"normal":
			exact.append(layout["id"])
		elif d < difficulty:
			lower.append(layout["id"])
	return exact if not exact.is_empty() else lower


static func template_scene(id: String) -> PackedScene:
	return load(TEMPLATE_DIR + id + ".tscn")


static func enemy(id: StringName) -> EnemyData:
	for e: EnemyData in ENEMIES:
		if e.id == id:
			return e
	return null


## Enemigos elegibles para un marcador de nivel `tier` en la planta `floor_number`.
static func enemies_for(tier: int, floor_number: int) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for e: EnemyData in ENEMIES:
		if e.tier == tier and e.min_floor <= floor_number:
			out.append(e)
	if out.is_empty():
		for e: EnemyData in ENEMIES:
			if e.min_floor <= floor_number:
				out.append(e)
	return out
