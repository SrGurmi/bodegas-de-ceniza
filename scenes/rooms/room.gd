class_name Room
extends Node2D
## Sala activa: suelo, muros, puertas, plantilla instanciada, enemigos, peligros y recogibles.
## Solo existe una sala instanciada a la vez; el estado persistente se captura con
## `capture_state()` y se restaura con `restore_state()` (vive en FloorLayout.RoomInfo.state).

signal cleared
signal door_entered(direction: Vector2i)
signal door_unlock_requested(direction: Vector2i)
signal secret_door_found(direction: Vector2i)

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy.tscn")
const DOOR_SCENE: PackedScene = preload("res://scenes/rooms/door.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/pickups/pickup.tscn")
const BOMB_SCENE: PackedScene = preload("res://scenes/pickups/bomb.tscn")

const CLEAR_REWARD_CHANCE: float = 0.55
## Probabilidad de cada recompensa (suman 1). Ver docs/EQUILIBRIO.md.
const REWARD_TABLE: Array = [
	[Pickup.Kind.COIN, 0.24], [Pickup.Kind.COIN_BIG, 0.08], [Pickup.Kind.HEART_HALF, 0.14],
	[Pickup.Kind.BOMB, 0.12], [Pickup.Kind.KEY, 0.24], [Pickup.Kind.CHEST, 0.12],
	[Pickup.Kind.REAGENT, 0.06],
]
## Precio del objeto de la tienda y consumibles a la venta [tipo, precio].
const SHOP_ITEM_PRICE: int = 10
## Hasta esta planta el tesoro no lleva candado.
const FREE_TREASURE_FLOORS: int = 2
## Probabilidad de que un cofre traiga un objeto (del tesoro) en vez de recogibles.
const CHEST_ITEM_CHANCE: float = 0.2
const SHOP_STOCK: Array = [
	[Pickup.Kind.HEART_FULL, 3], [Pickup.Kind.BOMB, 5], [Pickup.Kind.KEY, 5], [Pickup.Kind.CHEST, 8],
	[Pickup.Kind.REAGENT, 4],
]
const BOSS_VARIANT_CHANCE: float = 0.15
## Calidad mínima de los objetos del crisol maldito.
const CRUCIBLE_MIN_QUALITY: int = 3
## Lo que quema la puerta del crisol al entrar (medios corazones).
const CRUCIBLE_TOLL: int = 1
const SECRET_DOOR_REVEAL_RADIUS: float = 72.0
## Grosor del muro físico (más allá del borde interior).
const WALL_THICKNESS: float = 40.0
const DECALS_MIN: int = 4
const DECALS_MAX: int = 9

var template: RoomTemplate
var cell: Vector2i = Vector2i.ZERO
var kind: FloorLayout.RoomKind = FloorLayout.RoomKind.NORMAL
var is_cleared: bool = false
var floor_number: int = 1
var doors: Dictionary = {}  # Vector2i -> Door

var _had_enemies: bool = false
var _rewarded: bool = false
var _stocked: bool = false
var _broken_rocks: Array[Vector2i] = []
var _has_trapdoor: bool = false
## Casillas del interior a las que llega Nix andando (caché; null = hay que recalcularla).
var _reachable: Variant = null

@onready var background: Sprite2D = $Background
@onready var decals: Node2D = $Decals
@onready var walls: StaticBody2D = $Walls
@onready var contents: Node2D = $Contents
@onready var enemies: Node2D = $Enemies
@onready var hazards: Node2D = $Hazards
@onready var door_container: Node2D = $Doors
@onready var pickups: Node2D = $Pickups
@onready var bombs: Node2D = $Bombs


func _ready() -> void:
	walls.collision_layer = Layers.WORLD
	decals.add_to_group(&"room_decals")
	Events.enemy_died.connect(_on_enemy_died)
	# Diferido: estas señales pueden llegar desde una consulta física (una lágrima mata a un
	# enemigo que se divide) y crear cuerpos ahí no está permitido.
	Events.enemy_spawn_requested.connect(_on_spawn_requested, CONNECT_DEFERRED)
	Events.bomb_requested.connect(_on_bomb_requested)
	Events.explosion_at.connect(_on_explosion)


## Construye la sala con la plantilla dada. `rng` decide las variantes de suelo.
func build(template_scene: PackedScene, rng: RandomNumberGenerator, floor_num: int = 1) -> void:
	floor_number = floor_num
	background.texture = Art.room_background(floor_number)
	template = template_scene.instantiate()
	template.position = Vector2(Tiles.INNER_ORIGIN)
	contents.add_child(template)
	template.tiles.tile_set = Art.tileset(floor_number)
	_place_decals(rng)
	_place_torches(rng)
	if kind == FloorLayout.RoomKind.START and floor_number == 1:
		_paint_controls_hint()
	_place_alchemy_floor()
	_place_hazards()


## Contenido inicial según el tipo de sala (una sola vez por sala). Usa rng_loot.
func stock(rng: RandomNumberGenerator) -> void:
	if _stocked:
		return
	_stocked = true
	match kind:
		FloorLayout.RoomKind.SHOP:
			_stock_shop(rng)
		FloorLayout.RoomKind.SECRET:
			_stock_secret(rng)
			_stock_pedestals(rng, ItemData.Pool.SECRET)
		FloorLayout.RoomKind.TREASURE:
			_stock_pedestals(rng, ItemData.Pool.TREASURE)
		FloorLayout.RoomKind.ALTAR:
			_stock_altar(rng)
		FloorLayout.RoomKind.GAMBLE:
			for m: Marker2D in template.markers(&"pedestal"):
				spawn_gamble_table(template.position + m.position + Vector2(0, 10))
		FloorLayout.RoomKind.CRUCIBLE:
			_stock_choice(rng, CRUCIBLE_MIN_QUALITY, &"crucible_pedestal")
		FloorLayout.RoomKind.LAB:
			_stock_choice(rng, 0, &"")
		FloorLayout.RoomKind.TRANSMUTE:
			for m: Marker2D in template.markers(&"pedestal"):
				spawn_transmute_pile(template.position + m.position + Vector2(0, 10))
		FloorLayout.RoomKind.START:
			if template.kind == &"final":
				for m: Marker2D in template.markers(&"pedestal"):
					var relic: Relic = Relic.new()
					relic.position = template.position + m.position + Vector2(0, 10)
					pickups.add_child(relic)


# ---------------------------------------------------------------- estado persistente

func capture_state() -> Dictionary:
	var peds: Array = []
	for p: Node in pickups.get_children():
		var ped: Pedestal = p as Pedestal
		if ped != null and not ped.is_queued_for_deletion():
			peds.append({"pos": ped.position, "id": ped.item.id if ped.item != null else &"",
				"price": ped.price, "pool": ped.pool, "hearts": ped.heart_price,
				"group": ped.choice_group, "base": ped.base_id})
	var tables: Array = []
	for p: Node in pickups.get_children():
		var table: GambleTable = p as GambleTable
		if table != null:
			tables.append({"pos": table.position, "plays": table.plays, "broken": table.broken})
	var piles: Array = []
	for p: Node in pickups.get_children():
		var pile: TransmutePile = p as TransmutePile
		if pile != null:
			piles.append({"pos": pile.position, "broken": pile.broken})
	var items: Array = []
	for p: Node in pickups.get_children():
		var pk: Pickup = p as Pickup
		if pk == null or pk.is_queued_for_deletion():
			continue
		items.append({"kind": pk.kind, "price": pk.price, "pos": pk.position, "reagent": pk.reagent})
	return {
		"pickups": items,
		"rewarded": _rewarded,
		"stocked": _stocked,
		"broken_rocks": _broken_rocks.duplicate(),
		"pedestals": peds,
		"tables": tables,
		"piles": piles,
		"trapdoor": _has_trapdoor,
	}


func restore_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	_rewarded = bool(state.get("rewarded", false))
	_stocked = bool(state.get("stocked", false))
	for c: Variant in state.get("broken_rocks", []):
		_break_rock(c as Vector2i)
	for item: Dictionary in state.get("pickups", []):
		var p: Pickup = spawn_pickup(item["kind"], item["pos"], item["price"], false, item.get("reagent", &""))
		p.velocity = Vector2.ZERO
	if bool(state.get("trapdoor", false)):
		spawn_trapdoor()
	for ped: Dictionary in state.get("pedestals", []):
		var id: StringName = ped["id"]
		var restored: Pedestal = spawn_pedestal(ContentDB.item(id) if id != &"" else null, ped["pos"], int(ped["price"]),
			ped["pool"], int(ped.get("hearts", 0)), StringName(ped.get("base", &"")))
		restored.choice_group = int(ped.get("group", 0))
	for t: Dictionary in state.get("tables", []):
		spawn_gamble_table(t["pos"], int(t["plays"]), bool(t["broken"]))
	for pile: Dictionary in state.get("piles", []):
		spawn_transmute_pile(pile["pos"], bool(pile["broken"]))


# ---------------------------------------------------------------- puertas

## Posición local del centro de la puerta: en el borde del interior, a mitad del muro.
static func door_position(dir: Vector2i) -> Vector2:
	var inner: Rect2 = Tiles.inner_rect()
	return inner.get_center() + Vector2(dir) * inner.size * 0.5


func add_door(dir: Vector2i, target_kind: FloorLayout.RoomKind, state: Door.DoorState) -> Door:
	var door: Door = DOOR_SCENE.instantiate()
	door.setup(dir, target_kind, state, floor_number)
	door.position = door_position(dir)
	door_container.add_child(door)
	door.entered.connect(func(d: Vector2i) -> void: door_entered.emit(d))
	door.unlock_requested.connect(func(d: Vector2i) -> void: door_unlock_requested.emit(d))
	doors[dir] = door
	_reachable = null
	return door


## Crea la colisión de los muros, con un hueco en cada lado que tiene puerta (la puerta
## pone su propio bloqueo cuando está cerrada u oculta). Llamar tras añadir las puertas.
func build_walls() -> void:
	for c: Node in walls.get_children():
		c.queue_free()
	var inner: Rect2 = Tiles.inner_rect()
	var gap: float = Tiles.SIZE
	var t: float = WALL_THICKNESS
	for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var horizontal: bool = dir.y != 0
		var length: float = (inner.size.x if horizontal else inner.size.y) + t * 2.0
		var center: Vector2 = door_position(dir) + Vector2(dir) * t * 0.5
		var segments: Array[Vector2] = []  # (offset a lo largo, longitud)
		if doors.has(dir):
			var half: float = (length - gap) * 0.5
			segments = [Vector2(-(gap + half) * 0.5, half), Vector2((gap + half) * 0.5, half)]
		else:
			segments = [Vector2(0.0, length)]
		for seg: Vector2 in segments:
			var shape: CollisionShape2D = CollisionShape2D.new()
			var rect: RectangleShape2D = RectangleShape2D.new()
			rect.size = Vector2(seg.y, t) if horizontal else Vector2(t, seg.y)
			shape.shape = rect
			shape.position = center + (Vector2(seg.x, 0.0) if horizontal else Vector2(0.0, seg.x))
			walls.add_child(shape)


## Revela una puerta oculta (sala secreta).
func reveal_door(dir: Vector2i) -> void:
	if not doors.has(dir):
		return
	var door: Door = doors[dir]
	if door.state != Door.DoorState.HIDDEN:
		return
	door.set_state(Door.DoorState.CLOSED if alive_enemies() > 0 else Door.DoorState.OPEN)


func unlock_door(dir: Vector2i) -> void:
	if doors.has(dir):
		(doors[dir] as Door).set_state(Door.DoorState.OPEN)


func set_doors_closed(closed: bool) -> void:
	for door: Door in doors.values():
		if door.state == Door.DoorState.HIDDEN or door.state == Door.DoorState.LOCKED:
			continue
		door.set_state(Door.DoorState.CLOSED if closed else Door.DoorState.OPEN)


# ---------------------------------------------------------------- enemigos

## Instancia los enemigos de los marcadores. Usa `rng` (rng_enemies) para elegir especie.
func spawn_enemies(rng: RandomNumberGenerator) -> void:
	if is_cleared or template == null:
		return
	if kind == FloorLayout.RoomKind.BOSS:
		for m: Marker2D in template.markers(&"boss"):
			var boss: Boss = boss_for_floor(floor_number, rng.randf())
			boss.setup(floor_number, rng.randi())
			enemies.add_child(boss)
			boss.global_position = template.to_global(m.position)
	for m: Marker2D in template.markers(&"enemy"):
		var tier: int = int(m.get_meta("tier", 1))
		var options: Array[EnemyData] = ContentDB.enemies_for(tier, floor_number)
		if options.is_empty():
			continue
		var data: EnemyData = options[rng.randi_range(0, options.size() - 1)]
		var enemy_seed: int = rng.randi()
		var e: Enemy = spawn_enemy(data, template.to_global(m.position), enemy_seed)
		var champ: StringName = Champions.roll(data, floor_number, enemy_seed)
		if champ != &"":
			e.make_champion(champ)
	_had_enemies = enemies.get_child_count() > 0
	if not _had_enemies:
		_mark_cleared()


## Jefe de cada planta (la 5, El Pozo, no tiene jefe). Con `variant_roll` bajo sale la
## variante rara del jefe de la planta.
static func boss_for_floor(n: int, variant_roll: float = 1.0) -> Boss:
	var variant: bool = variant_roll < BOSS_VARIANT_CHANCE
	match clampi(n, 1, 4):
		1: return BossBarricaAgria.new() if variant else BossBarrica.new()
		2: return BossAlambiqueVerdete.new() if variant else BossAlambique.new()
		3: return BossMaestroAureo.new() if variant else BossMaestro.new()
	return BossAtanorNegro.new() if variant else BossAtanor.new()


func spawn_enemy(data: EnemyData, world_pos: Vector2, rng_seed: int) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.setup(data, floor_number, rng_seed)
	# Primero al árbol: global_position fuera del árbol se guarda como posición local.
	enemies.add_child(e)
	e.global_position = world_pos
	return e


func alive_enemies() -> int:
	var n: int = 0
	# Solo enemigos y jefes: el Atanor deja aquí también fuego y brasas, que no cuentan.
	for c: Node in enemies.get_children():
		if c.is_in_group(&"enemies") and not c.is_queued_for_deletion():
			n += 1
	return n


func center() -> Vector2:
	return Vector2(Tiles.ROOM_PX) * 0.5


func _on_enemy_died(enemy: Node2D, pos: Vector2) -> void:
	# Lágrimas de Midas: el enemigo marcado puede soltar una moneda.
	if enemy != null and enemy.has_meta(&"midas") and enemy.get_parent() == enemies \
			and Game.rng_loot.randf() < 0.35 + Game.stats.luck * 0.03:
		spawn_pickup.call_deferred(Pickup.Kind.COIN, to_local(pos), 0, true)
	# Los campeones sueltan siempre una recompensa extra.
	if enemy is Enemy and (enemy as Enemy).is_champion() and enemy.get_parent() == enemies:
		spawn_pickup.call_deferred(random_reward(Game.rng_loot), to_local(pos), 0, true)
	_check_cleared.call_deferred()


func _on_spawn_requested(data: EnemyData, world_pos: Vector2, summoner: Node2D) -> void:
	if is_cleared and summoner == null:
		return
	if summoner != null and not is_instance_valid(summoner):
		return
	# Siempre dentro del interior: quien invoca o se divide puede estar pegado a un muro.
	var inner: Rect2 = Tiles.inner_rect().grow(-data.radius - 2.0)
	var local: Vector2 = to_local(world_pos).clamp(inner.position, inner.end)
	var e: Enemy = spawn_enemy(data, to_global(local), Game.rng_enemies.randi())
	if summoner != null and summoner.has_method("register_summoned"):
		summoner.register_summoned(e)


func _check_cleared() -> void:
	if is_cleared:
		return
	if alive_enemies() == 0:
		_mark_cleared()


func _mark_cleared() -> void:
	is_cleared = true
	set_doors_closed(false)
	if _had_enemies:
		Audio.play(&"door_open", -6.0)
		Game.charge_active(1)
		if kind == FloorLayout.RoomKind.BOSS:
			_boss_rewards()
		else:
			_drop_clear_reward()
	cleared.emit()
	Events.room_cleared.emit(cell)


# ---------------------------------------------------------------- recogibles

## ¿Bloquea el paso esta casilla del interior? (rocas y fosos; los pinchos se pueden pisar).
func _cell_blocked(c: Vector2i) -> bool:
	if template == null:
		return false
	var atlas: Vector2i = template.tiles.get_cell_atlas_coords(c)
	return Tiles.is_rock(atlas) or Tiles.is_pit(atlas)


## Casillas del interior a las que se llega andando desde alguna puerta, sin volar ni romper
## rocas. Sin puertas (salas de prueba), todas las que no están bloqueadas.
func reachable_cells() -> Dictionary:
	if _reachable != null:
		return _reachable
	var out: Dictionary = {}
	var queue: Array[Vector2i] = []
	for dir: Vector2i in doors:
		var c: Vector2i = Tiles.world_to_cell(door_position(dir) - Vector2(dir) * 4.0 - Vector2(Tiles.INNER_ORIGIN))
		queue.append(c)
	if queue.is_empty():
		for y: int in Tiles.INNER_H:
			for x: int in Tiles.INNER_W:
				if not _cell_blocked(Vector2i(x, y)):
					out[Vector2i(x, y)] = true
		_reachable = out
		return out
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		if out.has(c) or c.x < 0 or c.y < 0 or c.x >= Tiles.INNER_W or c.y >= Tiles.INNER_H or _cell_blocked(c):
			continue
		out[c] = true
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			queue.append(c + d)
	_reachable = out
	return out


func is_reachable(local_pos: Vector2) -> bool:
	return reachable_cells().has(Tiles.world_to_cell(local_pos - Vector2(Tiles.INNER_ORIGIN)))


## El punto si se llega a él andando; si no (foso, roca, zona cerrada), el centro de la casilla
## alcanzable más cercana. Así ningún recogible ni objeto queda donde no se puede coger.
func reachable_point(local_pos: Vector2) -> Vector2:
	var cells: Dictionary = reachable_cells()
	if cells.is_empty() or is_reachable(local_pos):
		return local_pos
	var best: Vector2 = local_pos
	var best_d: float = INF
	for c: Vector2i in cells:
		var p: Vector2 = Vector2(Tiles.INNER_ORIGIN) + Tiles.cell_to_world(c)
		var d: float = p.distance_squared_to(local_pos)
		if d < best_d:
			best_d = d
			best = p
	return best


## Un reactivo sin `reagent` elige cuál con rng_loot.
func spawn_pickup(pickup_kind: Pickup.Kind, local_pos: Vector2, price: int = 0, scatter: bool = false,
		reagent: StringName = &"") -> Pickup:
	var p: Pickup = PICKUP_SCENE.instantiate()
	p.setup(pickup_kind, price)
	if pickup_kind == Pickup.Kind.REAGENT:
		p.reagent = reagent if reagent != &"" else Reagents.random_id(Game.rng_loot)
	p.position = reachable_point(local_pos)
	if scatter:
		p.velocity = Vector2.from_angle(Game.rng_loot.randf_range(0.0, TAU)) * Game.rng_loot.randf_range(40.0, 90.0)
	p.chest_opened.connect(_on_chest_opened, CONNECT_DEFERRED)
	pickups.add_child(p)
	return p


## Al vencer al jefe: objeto de jefe, un corazón y la trampilla a la siguiente planta.
func _boss_rewards() -> void:
	if _rewarded:
		return
	_rewarded = true
	var c: Vector2 = center()
	var it: ItemData = Game.roll_item(ItemData.Pool.BOSS, Game.rng_loot)
	if it != null:
		spawn_pedestal(it, c + Vector2(-64, 8), 0, ItemData.Pool.BOSS)
	spawn_pickup(Pickup.Kind.HEART_FULL, c + Vector2(0, 60), 0, true)
	spawn_trapdoor()
	Music.play_floor(floor_number)


func spawn_trapdoor() -> void:
	if _has_trapdoor:
		return
	_has_trapdoor = true
	var t: Trapdoor = Trapdoor.new()
	t.floor_number = floor_number
	t.position = reachable_point(center() + Vector2(64, 8))
	t.z_index = -5
	pickups.add_child(t)


## Recompensa aleatoria al limpiar una sala con enemigos (una vez).
func _drop_clear_reward() -> void:
	if _rewarded:
		return
	_rewarded = true
	var rng: RandomNumberGenerator = Game.rng_loot
	var chance: float = clear_reward_chance(Game.stats.luck, Game.has_flag(&"more_drops"))
	if rng.randf() > chance:
		return
	spawn_pickup(random_reward(rng), center(), 0, true)


## Probabilidad de recompensa al limpiar una sala (en modo Ceniza, menor; ver Difficulty).
static func clear_reward_chance(luck: float = 0.0, more_drops: bool = false) -> float:
	return (CLEAR_REWARD_CHANCE + luck * 0.05 + (0.2 if more_drops else 0.0)) * Difficulty.reward_scale()


static func random_reward(rng: RandomNumberGenerator) -> Pickup.Kind:
	var roll: float = rng.randf()
	for entry: Array in REWARD_TABLE:
		roll -= float(entry[1])
		if roll < 0.0:
			return entry[0]
	return Pickup.Kind.CHEST


func _on_chest_opened(world_pos: Vector2) -> void:
	var rng: RandomNumberGenerator = Game.rng_loot
	if rng.randf() < CHEST_ITEM_CHANCE:
		var it: ItemData = Game.roll_item(ItemData.Pool.TREASURE, rng)
		if it != null:
			spawn_pedestal(it, to_local(world_pos) + Vector2(0, 32), 0, ItemData.Pool.TREASURE)
			return
	var n: int = rng.randi_range(2, 3)
	for i: int in n:
		var k: Pickup.Kind = random_reward(rng)
		if k == Pickup.Kind.CHEST:
			k = Pickup.Kind.COIN_BIG
		spawn_pickup(k, to_local(world_pos), 0, true)


func spawn_pedestal(item: ItemData, local_pos: Vector2, price: int = 0, pool: ItemData.Pool = ItemData.Pool.TREASURE,
		heart_price: int = 0, base_id: StringName = &"") -> Pedestal:
	var ped: Pedestal = Pedestal.new()
	ped.setup(item, price, pool, heart_price)
	ped.base_id = base_id
	ped.position = reachable_point(local_pos)
	ped.collected.connect(_on_pedestal_collected.bind(ped))
	pickups.add_child(ped)
	return ped


## Sala de elección (crisol, laboratorio): un objeto por pedestal, todos del mismo grupo.
func _stock_choice(rng: RandomNumberGenerator, min_quality: int, base_id: StringName) -> void:
	for m: Marker2D in template.markers(&"pedestal"):
		var exclude: Array = Game.collected_item_ids.duplicate()
		exclude.append_array(Game.seen_item_ids)
		var it: ItemData = ContentDB.random_item(ItemData.Pool.TREASURE, rng, exclude, min_quality)
		if it == null:
			continue
		Game.seen_item_ids.append(it.id)
		var ped: Pedestal = spawn_pedestal(it, template.position + m.position + Vector2(0, 10), 0,
			ItemData.Pool.TREASURE, 0, base_id)
		ped.choice_group = 1


## Al coger un objeto de una elección, los demás pedestales del grupo se desvanecen.
func _on_pedestal_collected(_item: ItemData, ped: Pedestal) -> void:
	var group: int = ped.choice_group
	if group <= 0:
		return
	ped.choice_group = 0
	for p: Node in pickups.get_children():
		var other: Pedestal = p as Pedestal
		if other == null or other == ped or other.choice_group != group or other.is_queued_for_deletion():
			continue
		Fx.burst(other.global_position + Vector2(0, -30), Color("8a8292"), 14, 60.0, 2.5, 0.7, -50.0)
		other.queue_free()


## ¿Quedan objetos por elegir? (el crisol deja de quemar al entrar cuando ya no).
func has_choice_left() -> bool:
	for p: Node in pickups.get_children():
		var ped: Pedestal = p as Pedestal
		if ped != null and ped.choice_group > 0 and ped.item != null and not ped.is_queued_for_deletion():
			return true
	return false


func _stock_pedestals(rng: RandomNumberGenerator, pool: ItemData.Pool) -> void:
	for m: Marker2D in template.markers(&"pedestal"):
		var it: ItemData = Game.roll_item(pool, rng)
		if it != null:
			spawn_pedestal(it, template.position + m.position + Vector2(0, 10), 0, pool)


## Altar: un objeto de jefe que se paga con vida (1 corazón; 2 si es de calidad alta).
func _stock_altar(rng: RandomNumberGenerator) -> void:
	for m: Marker2D in template.markers(&"pedestal"):
		var it: ItemData = Game.roll_item(ItemData.Pool.BOSS, rng)
		if it != null:
			spawn_pedestal(it, template.position + m.position + Vector2(0, 10), 0, ItemData.Pool.BOSS,
				4 if it.quality >= 3 else 2)


func spawn_gamble_table(local_pos: Vector2, plays: int = 0, broken: bool = false) -> GambleTable:
	var table: GambleTable = GambleTable.new()
	table.position = local_pos
	table.plays = plays
	table.broken = broken
	pickups.add_child(table)
	return table


func spawn_transmute_pile(local_pos: Vector2, broken: bool = false) -> TransmutePile:
	var pile: TransmutePile = TransmutePile.new()
	pile.position = local_pos
	pile.broken = broken
	pickups.add_child(pile)
	return pile


func _stock_shop(rng: RandomNumberGenerator) -> void:
	var stock_options: Array = SHOP_STOCK
	var slots: Array[Marker2D] = template.markers(&"shop")
	for i: int in slots.size():
		var m: Marker2D = slots[i]
		# El hueco central vende un objeto; el resto, consumibles.
		if i == slots.size() / 2:
			var it: ItemData = Game.roll_item(ItemData.Pool.SHOP, rng)
			if it != null:
				spawn_pedestal(it, template.position + m.position + Vector2(0, 10), SHOP_ITEM_PRICE, ItemData.Pool.SHOP)
				continue
		var pick: Array = stock_options[rng.randi_range(0, stock_options.size() - 1)]
		spawn_pickup(pick[0], template.position + m.position, pick[1])


func _stock_secret(rng: RandomNumberGenerator) -> void:
	var n: int = rng.randi_range(2, 4)
	for i: int in n:
		var k: Pickup.Kind = random_reward(rng)
		spawn_pickup(k, center() + Vector2(-48 + 32 * i, 40), 0, true)


# ---------------------------------------------------------------- bombas

func _on_bomb_requested(world_pos: Vector2) -> void:
	var b: Bomb = BOMB_SCENE.instantiate()
	bombs.add_child(b)
	b.global_position = world_pos


func _on_explosion(world_pos: Vector2, radius: float) -> void:
	Fx.explosion(world_pos, radius)
	destroy_rocks_near(world_pos, radius)
	for dir: Vector2i in doors.keys():
		var door: Door = doors[dir]
		if door.state != Door.DoorState.HIDDEN:
			continue
		if to_local(world_pos).distance_to(door.position) <= SECRET_DOOR_REVEAL_RADIUS:
			secret_door_found.emit(dir)


func destroy_rocks_near(world_pos: Vector2, radius: float) -> void:
	if template == null:
		return
	var local: Vector2 = to_local(world_pos) - template.position
	var any: bool = false
	for c: Vector2i in template.tiles.get_used_cells():
		if not Tiles.is_rock(template.tiles.get_cell_atlas_coords(c)):
			continue
		if Tiles.cell_to_world(c).distance_to(local) <= radius:
			_break_rock(c)
			any = true
	if any:
		Audio.play(&"rock_break", -8.0, randf_range(0.8, 1.0))


func _break_rock(inner_cell: Vector2i) -> void:
	if template == null:
		return
	if template.tiles.get_cell_source_id(inner_cell) != -1 and is_inside_tree():
		var pos: Vector2 = template.to_global(Tiles.cell_to_world(inner_cell))
		var th: Dictionary = SpritesWorld.theme(floor_number)
		Fx.debris(pos, th["rock"], th["rock_style"])
	template.tiles.erase_cell(inner_cell)
	_reachable = null
	if not _broken_rocks.has(inner_cell):
		_broken_rocks.append(inner_cell)


# ---------------------------------------------------------------- escenario

## Instrucciones pintadas en el suelo de la primera sala (como tiza vieja).
func _paint_controls_hint() -> void:
	# Con las teclas asignadas de verdad (Opciones › Controles).
	var lines: Array[String] = [
		tr("ROOM_HINT_MOVE") % [InputBindings.keys_text([&"move_up", &"move_left", &"move_down", &"move_right"]),
			InputBindings.keys_text([&"shoot_up", &"shoot_left", &"shoot_down", &"shoot_right"])],
		tr("ROOM_HINT_ACTIONS") % [InputBindings.key_name(&"bomb"), InputBindings.key_name(&"use_item"), InputBindings.key_name(&"pause")]]
	# Jugando con los dedos se explican los controles táctiles.
	if TouchInput.visible_now():
		lines = [TouchInput.side_text("ROOM_HINT_TOUCH_MOVE"), TouchInput.side_text("ROOM_HINT_TOUCH_ACTIONS")]
	var y: float = Tiles.inner_rect().end.y - 54.0
	for t: String in lines:
		var l: Label = Label.new()
		l.text = t
		l.size = Vector2(Tiles.INNER_PX.x, 12)
		l.position = Vector2(Tiles.INNER_ORIGIN.x, y)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8, 0.28))
		decals.add_child(l)
		y += 18.0


## Salas de alquimia: dibujo en el suelo centrado bajo sus pedestales (o su pila).
func _place_alchemy_floor() -> void:
	if kind != FloorLayout.RoomKind.CRUCIBLE and kind != FloorLayout.RoomKind.LAB \
			and kind != FloorLayout.RoomKind.TRANSMUTE:
		return
	var spots: Array[Marker2D] = template.markers(&"pedestal")
	if spots.is_empty():
		return
	var at: Vector2 = Vector2.ZERO
	for m: Marker2D in spots:
		at += m.position
	var spr: Sprite2D = Sprite2D.new()
	spr.texture = Art.alchemy_floor(floor_number, kind)
	spr.position = template.position + at / spots.size() + Vector2(0, 4)
	decals.add_child(spr)


## Antorchas en el muro superior (y a veces en los laterales), lejos de las puertas.
func _place_torches(rng: RandomNumberGenerator) -> void:
	var inner: Rect2 = Tiles.inner_rect()
	var spots: Array[Vector2] = [
		Vector2(inner.position.x + 96, inner.position.y - 26),
		Vector2(inner.end.x - 96, inner.position.y - 26),
	]
	if rng.randf() < 0.5:
		spots.append(Vector2(inner.position.x - 28, inner.position.y + 44))
		spots.append(Vector2(inner.end.x + 28, inner.position.y + 44))
	for p: Vector2 in spots:
		var t: Torch = Torch.new()
		t.position = p
		t.z_index = -18
		add_child(t)


## Decoración del suelo: manchas, huesos, grietas... según el tema de la planta.
## Solo en casillas libres de la plantilla; las telarañas van a las esquinas.
func _place_decals(rng: RandomNumberGenerator) -> void:
	var th: Dictionary = SpritesWorld.theme(floor_number)
	var kinds: Array = th["decals"]
	var n: int = rng.randi_range(DECALS_MIN, DECALS_MAX)
	for i: int in n:
		var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
		var variant: int = rng.randi_range(0, 2)
		var pos: Vector2 = Vector2.ZERO
		var flip: Vector2i = Vector2i.ZERO
		var centered: bool = true
		if kind == "cobweb":
			flip = Vector2i(rng.randi_range(0, 1), rng.randi_range(0, 1))
			centered = false
			var inner: Rect2 = Tiles.inner_rect()
			pos = Vector2(inner.position.x if flip.x == 0 else inner.end.x - Tiles.SIZE,
				inner.position.y if flip.y == 0 else inner.end.y - Tiles.SIZE)
		else:
			var cell: Vector2i = Vector2i(rng.randi_range(0, Tiles.INNER_W - 1), rng.randi_range(0, Tiles.INNER_H - 1))
			var jitter: Vector2 = Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))
			flip.x = 1 if rng.randf() < 0.5 else 0
			if template.tiles.get_cell_source_id(cell) != -1:
				continue
			pos = Vector2(Tiles.INNER_ORIGIN) + Tiles.cell_to_world(cell) + jitter
		var spr: Sprite2D = Sprite2D.new()
		spr.texture = Art.decal(floor_number, kind, variant)
		spr.centered = centered
		spr.flip_h = flip.x == 1
		spr.flip_v = flip.y == 1
		spr.position = pos
		decals.add_child(spr)


## Crea un Hazard por cada tile de pinchos de la plantilla.
func _place_hazards() -> void:
	for c: Vector2i in template.tiles.get_used_cells():
		if template.tiles.get_cell_atlas_coords(c) != Tiles.SPIKES:
			continue
		var h: Hazard = Hazard.new()
		var shape: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(22, 22)
		shape.shape = rect
		h.add_child(shape)
		h.position = template.position + Tiles.cell_to_world(c)
		hazards.add_child(h)


func template_cell_at(world_pos: Vector2) -> Vector2i:
	return Tiles.world_to_cell(to_local(world_pos) - Vector2(Tiles.INNER_ORIGIN))
