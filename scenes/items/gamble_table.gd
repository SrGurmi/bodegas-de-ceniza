class_name GambleTable
extends Area2D
## Mesa de apuestas: al tocarla Nix paga `PRICE` monedas y los cubiletes sueltan un premio
## al azar (o nada). Hay que apartarse para volver a apostar. Se rompe al dar un objeto o
## tras `MAX_PLAYS` apuestas.

enum Prize { NOTHING, COINS, HEART, BOMB, KEY, CHEST, ITEM }

const PRICE: int = 3
const MAX_PLAYS: int = 6
## Probabilidad acumulada de cada premio (en el orden de Prize). La suerte desplaza la tirada
## hacia los premios buenos.
const ODDS: Array[float] = [0.40, 0.62, 0.74, 0.83, 0.91, 0.96, 1.0]

var plays: int = 0
var broken: bool = false

var _sprite: Sprite2D
var _label: Label
var _armed: bool = true
var _shake: float = 0.0


func _ready() -> void:
	collision_layer = Layers.PICKUP
	collision_mask = Layers.PLAYER
	_sprite = Sprite2D.new()
	_sprite.position = Vector2(0, -12)
	add_child(_sprite)
	_label = Label.new()
	_label.position = Vector2(-20, 8)
	_label.size = Vector2(40, 12)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", Color("f0c548"))
	_label.add_theme_constant_override("outline_size", 4)
	_label.text = "%d" % PRICE
	add_child(_label)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(46, 22)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	add_child(shape)
	# Bloquea el paso como un pedestal.
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = Layers.ROCK
	var bshape: CollisionShape2D = CollisionShape2D.new()
	var brect: RectangleShape2D = RectangleShape2D.new()
	brect.size = Vector2(38, 10)
	bshape.shape = brect
	bshape.position = Vector2(0, -2)
	body.add_child(bshape)
	add_child(body)
	_refresh()


func _refresh() -> void:
	_sprite.texture = Art.tex(&"gamble_table_broken" if broken else &"gamble_table")
	_label.visible = not broken


func _physics_process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 4.0)
	_sprite.position.x = sin(_shake * 40.0) * 2.0 * _shake
	var touching: bool = false
	for b: Node2D in get_overlapping_bodies():
		if b is Player:
			touching = true
	if not touching:
		_armed = true
		return
	if _armed and not broken:
		_armed = false
		_play()


func _play() -> void:
	if not Game.spend_coins(PRICE):
		Audio.play(&"menu_move", -6.0, 0.5)
		return
	plays += 1
	_shake = 1.0
	Audio.play(&"coin", -4.0, 0.8)
	var prize: Prize = roll(Game.rng_loot, Game.stats.luck)
	_give(prize)
	if prize == Prize.ITEM or plays >= MAX_PLAYS:
		broken = true
		Audio.play(&"rock_break", -6.0, 1.2)
		Fx.burst(global_position + Vector2(0, -12), Color("7a4a2a"), 14, 110.0, 2.5, 0.5, -30.0)
		_refresh()


## Premio al azar; pura para poder testearla.
static func roll(rng: RandomNumberGenerator, luck: float = 0.0) -> Prize:
	var r: float = minf(rng.randf() + maxf(luck, 0.0) * 0.02, 0.999)
	for i: int in ODDS.size():
		if r < ODDS[i]:
			return i as Prize
	return Prize.NOTHING


func _give(prize: Prize) -> void:
	var room: Room = get_parent().get_parent() as Room
	var top: Vector2 = global_position + Vector2(0, -30)
	if prize == Prize.NOTHING:
		Fx.burst(top, Color("8a8292"), 8, 50.0, 2.0, 0.5, -30.0)
		Fx.float_text(top + Vector2(0, -14), tr("FLOAT_NOTHING"), Color("aab4c8"))
		return
	Fx.flash(top, Color(1.0, 0.85, 0.4), 60.0, 0.3)
	if room == null:
		return
	var drop: Vector2 = position + Vector2(0, 26)
	match prize:
		Prize.COINS: room.spawn_pickup(Pickup.Kind.COIN_BIG, drop, 0, true)
		Prize.HEART: room.spawn_pickup(Pickup.Kind.HEART_FULL, drop, 0, true)
		Prize.BOMB: room.spawn_pickup(Pickup.Kind.BOMB, drop, 0, true)
		Prize.KEY: room.spawn_pickup(Pickup.Kind.KEY, drop, 0, true)
		Prize.CHEST: room.spawn_pickup(Pickup.Kind.CHEST, drop, 0, true)
		Prize.ITEM:
			var it: ItemData = Game.roll_item(ItemData.Pool.TREASURE, Game.rng_loot)
			if it != null:
				room.spawn_pedestal(it, position + Vector2(0, 56), 0, ItemData.Pool.TREASURE)
				Fx.float_text(top + Vector2(0, -14), tr("FLOAT_JACKPOT"), Color("f0c548"))
