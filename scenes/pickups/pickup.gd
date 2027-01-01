class_name Pickup
extends Area2D
## Recogible: corazones, monedas, bombas, llaves, cofres y reactivos. Con `price` > 0 es un
## artículo de tienda.

signal chest_opened(position: Vector2)

enum Kind { HEART_HALF, HEART_FULL, COIN, COIN_BIG, BOMB, KEY, CHEST, CHEST_LOCKED, CHEST_OPEN, REAGENT }

const FRICTION: float = 300.0
## Zona en la que pueden quedar los recogibles (interior de la sala con margen).
const MARGIN: float = 14.0

var kind: Kind = Kind.COIN
var price: int = 0
## Reactivo que contiene (solo Kind.REAGENT; ver game/reagents.gd).
var reagent: StringName = &""
var velocity: Vector2 = Vector2.ZERO
var _bob: float = 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var label: Label = $Price
@onready var shadow: Sprite2D = $Shadow


func setup(new_kind: Kind, new_price: int = 0) -> void:
	kind = new_kind
	price = new_price


func _ready() -> void:
	collision_layer = Layers.PICKUP
	collision_mask = Layers.PLAYER
	body_entered.connect(_on_body_entered)
	_bob = randf() * TAU
	Settings.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if kind == Kind.REAGENT:
		# Frasco con el aspecto que tiene en esta partida (la marca ya lo distingue sin color).
		sprite.texture = Art.reagent_icon(Game.reagent_look(reagent))
		shadow.texture = Art.tex(&"shadow_s")
		label.visible = price > 0
		label.text = "%d" % price
		set_deferred("monitoring", true)
		return
	sprite.texture = Art.tex(texture_id(kind))
	if Settings.colorblind:
		# Contorno claro y candado visible: no dependen solo del color.
		sprite.texture = Art.marked(&"pickup_chest_locked_padlock" if kind == Kind.CHEST_LOCKED else texture_id(kind))
	shadow.texture = Art.tex(&"shadow_m" if kind >= Kind.CHEST else &"shadow_s")
	label.visible = price > 0
	label.text = "%d" % price
	var collectible: bool = kind != Kind.CHEST_OPEN
	set_deferred("monitoring", collectible)


func _physics_process(delta: float) -> void:
	if velocity.length_squared() > 1.0:
		var before: Vector2 = position
		position += velocity * delta
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
		# Al salir disparado no cruza fosos ni rocas: rebota y se queda donde se puede coger.
		var room: Room = _room()
		if room != null and not room.is_reachable(position):
			position = before
			velocity = -velocity * 0.4
		var bounds: Rect2 = Tiles.inner_rect().grow(-MARGIN)
		position.x = clampf(position.x, bounds.position.x, bounds.end.x)
		position.y = clampf(position.y, bounds.position.y, bounds.end.y)
	if kind == Kind.KEY or kind == Kind.COIN or kind == Kind.COIN_BIG or kind == Kind.HEART_FULL or kind == Kind.HEART_HALF \
			or kind == Kind.REAGENT:
		_bob += delta * 4.0
		sprite.position.y = -8.0 + sin(_bob) * 1.5
		# Brillo periódico de las monedas
		if kind != Kind.HEART_FULL and kind != Kind.HEART_HALF and kind != Kind.REAGENT:
			sprite.modulate = Color.WHITE * (1.0 + maxf(0.0, sin(_bob * 1.5) - 0.85) * 3.0)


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
		Kind.REAGENT:
			Game.add_reagent(reagent)
		Kind.CHEST, Kind.CHEST_LOCKED:
			if kind == Kind.CHEST_LOCKED and not Game.use_key():
				Events.key_needed.emit(global_position)
				return
			kind = Kind.CHEST_OPEN
			price = 0
			_refresh()
			Audio.play(&"chest_open", -4.0)
			chest_opened.emit(global_position)
			return
	Events.pickup_collected.emit(kind_name(kind), 1)
	_play_collect_sound()
	Fx.burst(global_position + Vector2(0, -8), _sparkle_color(), 8, 70.0, 2.0, 0.35)
	queue_free()


func _play_collect_sound() -> void:
	match kind:
		Kind.HEART_HALF, Kind.HEART_FULL:
			Audio.play(&"heart", -6.0, randf_range(0.95, 1.1))
		Kind.COIN:
			Audio.play(&"coin", -6.0, randf_range(0.95, 1.1))
		Kind.COIN_BIG:
			Audio.play(&"coin_big", -6.0)
		Kind.BOMB:
			Audio.play(&"bomb_pickup", -4.0)
		Kind.KEY:
			Audio.play(&"key", -4.0)
		Kind.REAGENT:
			Audio.play(&"item", -8.0, 1.5)
		_:
			Audio.play(&"pickup", -10.0)


func _sparkle_color() -> Color:
	match kind:
		Kind.HEART_HALF, Kind.HEART_FULL: return Color("ff6070")
		Kind.KEY, Kind.COIN, Kind.COIN_BIG: return Color("ffe080")
		Kind.REAGENT: return Reagents.look_color(Game.reagent_look(reagent))
	return Color(0.9, 0.9, 1.0)


func _can_take(player: Player) -> bool:
	match kind:
		Kind.HEART_HALF, Kind.HEART_FULL:
			return player.stats.halves < player.stats.max_halves
		Kind.CHEST_LOCKED:
			return Game.keys > 0 or price > 0
		Kind.REAGENT:
			return Game.can_take_reagent()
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
		Kind.REAGENT: return &"hud_reagent"
	return &"pickup_coin"


static func kind_name(k: Kind) -> StringName:
	return StringName(Kind.keys()[k].to_lower())


func _room() -> Room:
	var parent: Node = get_parent()
	return parent.get_parent() as Room if parent != null else null
