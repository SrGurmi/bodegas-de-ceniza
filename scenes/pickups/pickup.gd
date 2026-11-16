class_name Pickup
extends Area2D
## Recogible: corazones, monedas, bombas, llaves y cofres. Con `price` > 0 es un artículo de tienda.

signal chest_opened(position: Vector2)

enum Kind { HEART_HALF, HEART_FULL, COIN, COIN_BIG, BOMB, KEY, CHEST, CHEST_LOCKED, CHEST_OPEN }

const FRICTION: float = 160.0
const BOUNDS: Rect2 = Rect2(24, 24, 432, 176)

var kind: Kind = Kind.COIN
var price: int = 0
var velocity: Vector2 = Vector2.ZERO
var _bob: float = 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var label: Label = $Price


func setup(new_kind: Kind, new_price: int = 0) -> void:
	kind = new_kind
	price = new_price


func _ready() -> void:
	collision_layer = Layers.PICKUP
	collision_mask = Layers.PLAYER
	body_entered.connect(_on_body_entered)
	_bob = randf() * TAU
	_refresh()


func _refresh() -> void:
	sprite.texture = Art.tex(texture_id(kind))
	label.visible = price > 0
	label.text = "%d" % price
	var collectible: bool = kind != Kind.CHEST_OPEN
	set_deferred("monitoring", collectible)


func _physics_process(delta: float) -> void:
	if velocity.length_squared() > 1.0:
		position += velocity * delta
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
		position.x = clampf(position.x, BOUNDS.position.x, BOUNDS.end.x)
		position.y = clampf(position.y, BOUNDS.position.y, BOUNDS.end.y)
	if kind == Kind.KEY or kind == Kind.COIN or kind == Kind.COIN_BIG:
		_bob += delta * 4.0
		sprite.position.y = -4.0 + sin(_bob) * 1.0


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_try_collect(body as Player)


func _try_collect(player: Player) -> void:
	if kind == Kind.CHEST_OPEN:
		return
	if not _can_take(player):
		return
	if price > 0 and not Game.spend_coins(price):
		return
	match kind:
		Kind.HEART_HALF:
			player.heal(1)
		Kind.HEART_FULL:
			player.heal(2)
		Kind.COIN:
			Game.add_coins(1)
		Kind.COIN_BIG:
			Game.add_coins(5)
		Kind.BOMB:
			Game.add_bombs(1)
		Kind.KEY:
			Game.add_keys(1)
		Kind.CHEST, Kind.CHEST_LOCKED:
			if kind == Kind.CHEST_LOCKED and not Game.use_key():
				return
			kind = Kind.CHEST_OPEN
			price = 0
			_refresh()
			Audio.play(&"door", -8.0, 1.5)
			chest_opened.emit(global_position)
			return
	Events.pickup_collected.emit(kind_name(kind), 1)
	Audio.play(&"pickup", -8.0, 1.0 if kind != Kind.COIN else 1.2)
	queue_free()


func _can_take(player: Player) -> bool:
	match kind:
		Kind.HEART_HALF, Kind.HEART_FULL:
			return player.stats.halves < player.stats.max_halves
		Kind.CHEST_LOCKED:
			return Game.keys > 0 or price > 0
	return true


static func texture_id(k: Kind) -> StringName:
	match k:
		Kind.HEART_HALF: return &"heart_half"
		Kind.HEART_FULL: return &"heart_full"
		Kind.COIN: return &"pickup_coin"
		Kind.COIN_BIG: return &"pickup_coin_big"
		Kind.BOMB: return &"pickup_bomb"
		Kind.KEY: return &"pickup_key"
		Kind.CHEST: return &"pickup_chest"
		Kind.CHEST_LOCKED: return &"pickup_chest_locked"
		Kind.CHEST_OPEN: return &"pickup_chest_open"
	return &"pickup_coin"


static func kind_name(k: Kind) -> StringName:
	return StringName(Kind.keys()[k].to_lower())
