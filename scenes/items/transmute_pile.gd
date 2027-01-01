class_name TransmutePile
extends Area2D
## Pila de transmutación: al tocarla, Nix ofrece medio corazón y la pila devuelve un premio que
## mejora con cada uso en la partida (monedas → llave → cofre → objeto; ver `Game.transmute_level`).
## A veces la mezcla se echa a perder y no da nada. Al dar un objeto se agrieta y la escalera de
## la partida vuelve a empezar. Nunca quita el último medio corazón. Hay que apartarse para repetir.

enum Prize { FIZZLE, COINS, KEY, CHEST, ITEM }

## Precio de cada uso, en medios corazones.
const COST: int = 1
## Premio de cada peldaño de la escalera.
const LADDER: Array[Prize] = [Prize.COINS, Prize.KEY, Prize.CHEST, Prize.ITEM]
## Probabilidad de que la mezcla se eche a perder (la suerte la baja hasta FAIL_MIN).
const FAIL_CHANCE: float = 0.25
const FAIL_MIN: float = 0.08
const COINS_PRIZE: int = 3

var broken: bool = false

var _sprite: Sprite2D
var _cost: Sprite2D
var _armed: bool = true
var _t: float = 0.0
var _pulse: float = 0.0


func _ready() -> void:
	add_to_group(&"transmute_piles")
	collision_layer = Layers.PICKUP
	collision_mask = Layers.PLAYER
	_sprite = Sprite2D.new()
	_sprite.position = Vector2(0, -14)
	add_child(_sprite)
	_cost = Sprite2D.new()
	_cost.texture = Art.tex(&"hud_heart_half")
	_cost.position = Vector2(0, 14)
	add_child(_cost)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(40, 22)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	add_child(shape)
	# Bloquea el paso como un pedestal.
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = Layers.ROCK
	var bshape: CollisionShape2D = CollisionShape2D.new()
	var brect: RectangleShape2D = RectangleShape2D.new()
	brect.size = Vector2(32, 10)
	bshape.shape = brect
	bshape.position = Vector2(0, -2)
	body.add_child(bshape)
	add_child(body)
	_refresh()


func _refresh() -> void:
	_sprite.texture = Art.tex(&"transmute_pile_broken" if broken else &"transmute_pile")
	_cost.visible = not broken
	queue_redraw()


## Peldaños encendidos alrededor de la pila: cuánto ha subido la transmutación en la partida.
func _draw() -> void:
	if broken:
		return
	for i: int in LADDER.size():
		var lit: bool = i < Game.transmute_level
		var next: bool = i == Game.transmute_level
		var p: Vector2 = Vector2(-21 + i * 14, 4)
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color("140e1a"))
		var col: Color = Color("7fd7e8") if lit else Color("3a3448")
		if next:
			col = Color("3a3448").lerp(Color("7fd7e8"), 0.35 + 0.25 * _pulse)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), col)


func _physics_process(delta: float) -> void:
	_t += delta
	# Pulso suave del siguiente peldaño (sin destellos: cambia poco y despacio).
	var reduce: bool = Settings.reduce_flashes
	var target: float = 0.0 if reduce else 0.5 + 0.5 * sin(_t * 3.0)
	if not is_equal_approx(target, _pulse):
		_pulse = target
		queue_redraw()
	var touching: bool = false
	for b: Node2D in get_overlapping_bodies():
		if b is Player:
			touching = true
	if not touching:
		_armed = true
		return
	if _armed and not broken:
		_armed = false
		_use()


## Premio para un peldaño y una tirada 0..1. Pura para poder testearla.
static func prize_for(level: int, roll: float, luck: float = 0.0) -> Prize:
	if roll < fail_chance(luck):
		return Prize.FIZZLE
	return LADDER[clampi(level, 0, LADDER.size() - 1)]


static func fail_chance(luck: float = 0.0) -> float:
	return maxf(FAIL_MIN, FAIL_CHANCE - maxf(luck, 0.0) * 0.03)


## Peldaño tras un premio: sube con cada acierto, se queda si falla y vuelve a 0 tras un objeto.
static func next_level(level: int, prize: Prize) -> int:
	match prize:
		Prize.FIZZLE:
			return level
		Prize.ITEM:
			return 0
	return mini(level + 1, LADDER.size() - 1)


func _use() -> void:
	if not Game.god_mode and Game.stats.halves <= COST:
		Audio.play(&"menu_move", -6.0, 0.5)
		Fx.float_text(global_position + Vector2(0, -50), tr("FLOAT_NEED_LIFE"), Color("e0404f"))
		return
	if not Game.god_mode:
		Game.stats.take_damage(COST)
		Events.player_health_changed.emit(Game.stats.halves, Game.stats.max_halves)
	Audio.play(&"hurt", -8.0, 0.8)
	Fx.burst(global_position + Vector2(0, -24), Color("e0404f"), 10, 70.0, 2.0, 0.4, -40.0)
	var prize: Prize = prize_for(Game.transmute_level, Game.rng_loot.randf(), Game.stats.luck)
	Game.transmute_level = next_level(Game.transmute_level, prize)
	_give(prize)
	if prize == Prize.ITEM:
		broken = true
		Audio.play(&"rock_break", -6.0, 1.3)
		Fx.burst(global_position + Vector2(0, -14), Color("5a6478"), 14, 110.0, 2.5, 0.5, -30.0)
	_refresh()


func _give(prize: Prize) -> void:
	var room: Room = get_parent().get_parent() as Room
	var top: Vector2 = global_position + Vector2(0, -34)
	if prize == Prize.FIZZLE:
		Audio.play(&"menu_move", -6.0, 0.4)
		Fx.burst(top, Color("6a6478"), 10, 50.0, 2.5, 0.6, -40.0)
		Fx.float_text(top + Vector2(0, -12), tr("FLOAT_TRANSMUTE_FAIL"), Color("aab4c8"))
		return
	Audio.play(&"coin", -4.0, 0.7)
	Fx.flash(top, Color(0.5, 0.85, 1.0), 60.0, 0.3)
	if room == null:
		return
	var drop: Vector2 = position + Vector2(0, 28)
	match prize:
		Prize.COINS:
			for i: int in COINS_PRIZE:
				room.spawn_pickup(Pickup.Kind.COIN, drop, 0, true)
		Prize.KEY:
			room.spawn_pickup(Pickup.Kind.KEY, drop, 0, true)
		Prize.CHEST:
			room.spawn_pickup(Pickup.Kind.CHEST, drop, 0, true)
		Prize.ITEM:
			var it: ItemData = Game.roll_item(ItemData.Pool.TREASURE, Game.rng_loot)
			if it != null:
				room.spawn_pedestal(it, position + Vector2(0, 58), 0, ItemData.Pool.TREASURE)
				Fx.float_text(top + Vector2(0, -12), tr("FLOAT_TRANSMUTE_ITEM"), Color("7fd7e8"))
