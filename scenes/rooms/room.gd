class_name Room
extends Node2D
## Sala activa: suelo, muros, puertas, plantilla instanciada, enemigos, peligros y recogibles.
## Solo existe una sala instanciada a la vez; el estado persistente se captura con
## `capture_state()` y se restaura con `restore_state()` (vive en FloorLayout.RoomInfo.state).

signal cleared
signal door_entered(direction: Vector2i)
signal door_unlock_requested(direction: Vector2i)
signal secret_door_found(direction: Vector2i)

const TILESET_PATH: String = "res://art/tileset.tres"
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy.tscn")
const DOOR_SCENE: PackedScene = preload("res://scenes/rooms/door.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/pickups/pickup.tscn")
const BOMB_SCENE: PackedScene = preload("res://scenes/pickups/bomb.tscn")

const CLEAR_REWARD_CHANCE: float = 0.4
const SECRET_DOOR_REVEAL_RADIUS: float = 44.0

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

@onready var floor_layer: TileMapLayer = $Floor
@onready var wall_layer: TileMapLayer = $Walls
@onready var contents: Node2D = $Contents
@onready var enemies: Node2D = $Enemies
@onready var hazards: Node2D = $Hazards
@onready var door_container: Node2D = $Doors
@onready var pickups: Node2D = $Pickups
@onready var bombs: Node2D = $Bombs


func _ready() -> void:
	var ts: TileSet = load(TILESET_PATH)
	floor_layer.tile_set = ts
	wall_layer.tile_set = ts
	Events.enemy_died.connect(_on_enemy_died)
	Events.enemy_spawn_requested.connect(_on_spawn_requested)
	Events.bomb_requested.connect(_on_bomb_requested)
	Events.explosion_at.connect(_on_explosion)


## Construye la sala con la plantilla dada. `rng` decide las variantes de suelo.
func build(template_scene: PackedScene, rng: RandomNumberGenerator, floor_num: int = 1) -> void:
	floor_number = floor_num
	_paint_floor(rng)
	_paint_walls()
	template = template_scene.instantiate()
	template.position = Vector2(Tiles.INNER_ORIGIN)
	contents.add_child(template)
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


# ---------------------------------------------------------------- estado persistente

func capture_state() -> Dictionary:
	var items: Array = []
	for p: Node in pickups.get_children():
		var pk: Pickup = p as Pickup
		if pk == null or pk.is_queued_for_deletion():
			continue
		items.append({"kind": pk.kind, "price": pk.price, "pos": pk.position})
	return {
		"pickups": items,
		"rewarded": _rewarded,
		"stocked": _stocked,
		"broken_rocks": _broken_rocks.duplicate(),
	}


func restore_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	_rewarded = bool(state.get("rewarded", false))
	_stocked = bool(state.get("stocked", false))
	for c: Variant in state.get("broken_rocks", []):
		_break_rock(c as Vector2i)
	for item: Dictionary in state.get("pickups", []):
		var p: Pickup = spawn_pickup(item["kind"], item["pos"], item["price"])
		p.velocity = Vector2.ZERO


# ---------------------------------------------------------------- puertas

## Celdas de muro que ocupa la puerta en la dirección dada (2 tiles).
static func door_cells(dir: Vector2i) -> Array[Vector2i]:
	var cx: int = Tiles.ROOM_W / 2
	var cy: int = Tiles.ROOM_H / 2
	match dir:
		Vector2i.UP: return [Vector2i(cx - 1, 0), Vector2i(cx, 0)]
		Vector2i.DOWN: return [Vector2i(cx - 1, Tiles.ROOM_H - 1), Vector2i(cx, Tiles.ROOM_H - 1)]
		Vector2i.LEFT: return [Vector2i(0, cy - 1), Vector2i(0, cy)]
		Vector2i.RIGHT: return [Vector2i(Tiles.ROOM_W - 1, cy - 1), Vector2i(Tiles.ROOM_W - 1, cy)]
	return []


## Posición local del centro de la puerta.
static func door_position(dir: Vector2i) -> Vector2:
	var half: Vector2 = Vector2(Tiles.ROOM_PX) * 0.5
	var d: Vector2 = Vector2(dir)
	return half + d * (half - Vector2(Tiles.SIZE, Tiles.SIZE) * 0.5)


func add_door(dir: Vector2i, target_kind: FloorLayout.RoomKind, state: Door.DoorState) -> Door:
	var door: Door = DOOR_SCENE.instantiate()
	door.setup(dir, target_kind, state)
	door.position = door_position(dir)
	door_container.add_child(door)
	door.entered.connect(func(d: Vector2i) -> void: door_entered.emit(d))
	door.unlock_requested.connect(func(d: Vector2i) -> void: door_unlock_requested.emit(d))
	doors[dir] = door
	if state != Door.DoorState.HIDDEN:
		_carve_door(dir)
	return door


func _carve_door(dir: Vector2i) -> void:
	for c: Vector2i in door_cells(dir):
		wall_layer.erase_cell(c)
		floor_layer.set_cell(c, Tiles.SOURCE_ID, Tiles.DOOR_SLOT)


## Revela una puerta oculta (sala secreta).
func reveal_door(dir: Vector2i) -> void:
	if not doors.has(dir):
		return
	var door: Door = doors[dir]
	if door.state != Door.DoorState.HIDDEN:
		return
	_carve_door(dir)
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
	for m: Marker2D in template.markers(&"enemy"):
		var tier: int = int(m.get_meta("tier", 1))
		var options: Array[EnemyData] = ContentDB.enemies_for(tier, floor_number)
		if options.is_empty():
			continue
		var data: EnemyData = options[rng.randi_range(0, options.size() - 1)]
		spawn_enemy(data, template.to_global(m.position), rng.randi())
	_had_enemies = enemies.get_child_count() > 0
	if not _had_enemies:
		_mark_cleared()


func spawn_enemy(data: EnemyData, world_pos: Vector2, rng_seed: int) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.setup(data, floor_number, rng_seed)
	# Primero al árbol: global_position fuera del árbol se guarda como posición local.
	enemies.add_child(e)
	e.global_position = world_pos
	return e


func alive_enemies() -> int:
	var n: int = 0
	for c: Node in enemies.get_children():
		if not c.is_queued_for_deletion():
			n += 1
	return n


func center() -> Vector2:
	return Vector2(Tiles.ROOM_PX) * 0.5


func _on_enemy_died(_enemy: Node2D, _pos: Vector2) -> void:
	_check_cleared.call_deferred()


func _on_spawn_requested(data: EnemyData, world_pos: Vector2, summoner: Node2D) -> void:
	if is_cleared and summoner == null:
		return
	var e: Enemy = spawn_enemy(data, world_pos, Game.rng_enemies.randi())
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
		Audio.play(&"door", -12.0, 1.3)
		_drop_clear_reward()
	cleared.emit()
	Events.room_cleared.emit(cell)


# ---------------------------------------------------------------- recogibles

func spawn_pickup(pickup_kind: Pickup.Kind, local_pos: Vector2, price: int = 0, scatter: bool = false) -> Pickup:
	var p: Pickup = PICKUP_SCENE.instantiate()
	p.setup(pickup_kind, price)
	p.position = local_pos
	if scatter:
		p.velocity = Vector2.from_angle(Game.rng_loot.randf_range(0.0, TAU)) * Game.rng_loot.randf_range(40.0, 90.0)
	p.chest_opened.connect(_on_chest_opened)
	pickups.add_child(p)
	return p


## Recompensa aleatoria al limpiar una sala con enemigos (una vez).
func _drop_clear_reward() -> void:
	if _rewarded:
		return
	_rewarded = true
	var rng: RandomNumberGenerator = Game.rng_loot
	var chance: float = CLEAR_REWARD_CHANCE + Game.stats.luck * 0.05
	if rng.randf() > chance:
		return
	spawn_pickup(random_reward(rng), center(), 0, true)


static func random_reward(rng: RandomNumberGenerator) -> Pickup.Kind:
	var roll: float = rng.randf()
	if roll < 0.40:
		return Pickup.Kind.COIN
	if roll < 0.60:
		return Pickup.Kind.HEART_HALF
	if roll < 0.75:
		return Pickup.Kind.BOMB
	if roll < 0.90:
		return Pickup.Kind.KEY
	return Pickup.Kind.CHEST


func _on_chest_opened(world_pos: Vector2) -> void:
	var rng: RandomNumberGenerator = Game.rng_loot
	var n: int = rng.randi_range(2, 3)
	for i: int in n:
		var k: Pickup.Kind = random_reward(rng)
		if k == Pickup.Kind.CHEST:
			k = Pickup.Kind.COIN_BIG
		spawn_pickup(k, to_local(world_pos), 0, true)


func _stock_shop(rng: RandomNumberGenerator) -> void:
	var stock_options: Array = [
		[Pickup.Kind.HEART_FULL, 3], [Pickup.Kind.BOMB, 5], [Pickup.Kind.KEY, 5],
		[Pickup.Kind.CHEST, 8], [Pickup.Kind.COIN_BIG, 0],
	]
	for m: Marker2D in template.markers(&"shop"):
		var pick: Array = stock_options[rng.randi_range(0, stock_options.size() - 2)]
		spawn_pickup(pick[0], template.position + m.position, pick[1])


func _stock_secret(rng: RandomNumberGenerator) -> void:
	var n: int = rng.randi_range(2, 4)
	for i: int in n:
		var k: Pickup.Kind = random_reward(rng)
		spawn_pickup(k, center() + Vector2(-24 + 16 * i, 20), 0, true)


# ---------------------------------------------------------------- bombas

func _on_bomb_requested(world_pos: Vector2) -> void:
	var b: Bomb = BOMB_SCENE.instantiate()
	bombs.add_child(b)
	b.global_position = world_pos


func _on_explosion(world_pos: Vector2, radius: float) -> void:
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
		Audio.play(&"rock_break", -6.0)


func _break_rock(inner_cell: Vector2i) -> void:
	if template == null:
		return
	template.tiles.erase_cell(inner_cell)
	if not _broken_rocks.has(inner_cell):
		_broken_rocks.append(inner_cell)


# ---------------------------------------------------------------- escenario

func _paint_floor(rng: RandomNumberGenerator) -> void:
	for y: int in Tiles.ROOM_H:
		for x: int in Tiles.ROOM_W:
			var r: float = rng.randf()
			var atlas: Vector2i = Tiles.FLOOR
			if r > 0.92:
				atlas = Tiles.FLOOR_ALT
			elif r > 0.88:
				atlas = Tiles.FLOOR_CRACK
			floor_layer.set_cell(Vector2i(x, y), Tiles.SOURCE_ID, atlas)


func _paint_walls() -> void:
	for x: int in Tiles.ROOM_W:
		wall_layer.set_cell(Vector2i(x, 0), Tiles.SOURCE_ID, Tiles.WALL)
		wall_layer.set_cell(Vector2i(x, Tiles.ROOM_H - 1), Tiles.SOURCE_ID, Tiles.WALL)
	for y: int in Tiles.ROOM_H:
		wall_layer.set_cell(Vector2i(0, y), Tiles.SOURCE_ID, Tiles.WALL_ALT)
		wall_layer.set_cell(Vector2i(Tiles.ROOM_W - 1, y), Tiles.SOURCE_ID, Tiles.WALL_ALT)


## Crea un Hazard por cada tile de pinchos de la plantilla.
func _place_hazards() -> void:
	for c: Vector2i in template.tiles.get_used_cells():
		if template.tiles.get_cell_atlas_coords(c) != Tiles.SPIKES:
			continue
		var h: Hazard = Hazard.new()
		var shape: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(10, 10)
		shape.shape = rect
		h.add_child(shape)
		h.position = template.position + Tiles.cell_to_world(c)
		hazards.add_child(h)


func template_cell_at(world_pos: Vector2) -> Vector2i:
	return Tiles.world_to_cell(to_local(world_pos) - Vector2(Tiles.INNER_ORIGIN))
