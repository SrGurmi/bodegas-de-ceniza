class_name Pedestal
extends Area2D
## Pedestal con un objeto flotando. Al tocarlo, Nix lo recoge (pagando si tiene precio).
## Si era un activo y ya llevaba otro, el viejo se queda en el pedestal.
## En el altar se paga con vida (`heart_price`, en medios corazones) en vez de monedas.
## Los pedestales con el mismo `choice_group` (> 0) son una elección: la sala hace desaparecer
## los demás cuando se recoge uno (crisol maldito, laboratorio del maestro).

signal collected(item: ItemData)

var item: ItemData
var price: int = 0
var pool: ItemData.Pool = ItemData.Pool.TREASURE
var heart_price: int = 0
var choice_group: int = 0
## Textura de la base si no es la normal (p. ej. &"crucible_pedestal").
var base_id: StringName = &""

var _icon: Sprite2D
var _glow: Sprite2D
var _label: Label
var _hearts: Node2D
var _t: float = 0.0
## Tras soltar un activo, hay que salir del pedestal antes de poder recoger otra vez.
var _armed: bool = true


func _ready() -> void:
	add_to_group(&"pedestals")
	collision_layer = Layers.PICKUP
	collision_mask = Layers.PLAYER
	var base: Sprite2D = Sprite2D.new()
	base.texture = Art.tex(base_id if base_id != &"" else (&"altar" if heart_price > 0 else &"pedestal"))
	base.position = Vector2(0, -8)
	add_child(base)
	_glow = Sprite2D.new()
	_glow.texture = Art.tex(&"glow")
	var mat: CanvasItemMaterial = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.position = Vector2(0, -34)
	_glow.scale = Vector2.ONE * 0.9
	add_child(_glow)
	_icon = Sprite2D.new()
	_icon.position = Vector2(0, -34)
	add_child(_icon)
	_label = Label.new()
	_label.position = Vector2(-20, 6)
	_label.size = Vector2(40, 12)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", Color("f0c548"))
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)
	# Precio en vida: un corazón pequeño por cada corazón que cuesta.
	_hearts = Node2D.new()
	_hearts.position = Vector2(0, 14)
	add_child(_hearts)
	for i: int in ceili(heart_price / 2.0):
		var h: Sprite2D = Sprite2D.new()
		h.texture = Art.tex(&"hud_heart_full")
		h.position = Vector2((i - (ceili(heart_price / 2.0) - 1) * 0.5) * 14.0, 0)
		_hearts.add_child(h)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(26, 16)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	add_child(shape)
	# Bloquea el paso como un obstáculo bajo (cuerpo estático aparte).
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = Layers.ROCK
	var bshape: CollisionShape2D = CollisionShape2D.new()
	var brect: RectangleShape2D = RectangleShape2D.new()
	brect.size = Vector2(20, 8)
	bshape.shape = brect
	bshape.position = Vector2(0, -2)
	body.add_child(bshape)
	add_child(body)
	body_entered.connect(_on_body_entered)
	body_exited.connect(func(b: Node2D) -> void:
		if b is Player:
			_armed = true)
	_refresh()


func setup(new_item: ItemData, new_price: int = 0, new_pool: ItemData.Pool = ItemData.Pool.TREASURE,
		new_heart_price: int = 0) -> void:
	item = new_item
	price = new_price
	pool = new_pool
	heart_price = new_heart_price


func _refresh() -> void:
	_icon.visible = item != null
	_glow.visible = item != null
	_label.visible = item != null and price > 0
	_label.text = "%d" % price
	_hearts.visible = item != null and heart_price > 0
	if item != null:
		_icon.texture = Art.item_icon(item)
		_glow.modulate = Color(item.icon_color.r, item.icon_color.g, item.icon_color.b, 0.35)


func _process(delta: float) -> void:
	_t += delta
	if item != null:
		_icon.position.y = -36 + sin(_t * 2.5) * 2.5
		_glow.scale = Vector2.ONE * (0.85 + sin(_t * 3.0) * 0.08)


func _on_body_entered(body: Node2D) -> void:
	if not body is Player or item == null or not _armed:
		return
	if price > 0 and not Game.spend_coins(price):
		Audio.play(&"menu_move", -6.0, 0.5)
		return
	if heart_price > 0 and not _pay_with_life():
		return
	var got: ItemData = item
	var dropped: ItemData = Game.add_item(got)
	price = 0
	heart_price = 0
	item = dropped
	_armed = dropped == null
	_refresh()
	Audio.play(&"item", -2.0)
	Fx.flash(global_position + Vector2(0, -34), Color(1.0, 0.95, 0.7), 90.0, 0.4)
	Fx.burst(global_position + Vector2(0, -34), got.icon_color, 18, 120.0, 2.0, 0.6)
	collected.emit(got)


## Pago del altar: quita la vida pedida, pero nunca el último corazón.
func _pay_with_life() -> bool:
	if not Game.god_mode and Game.stats.halves <= heart_price:
		Audio.play(&"menu_move", -6.0, 0.5)
		Fx.float_text(global_position + Vector2(0, -60), tr("FLOAT_NEED_LIFE"), Color("e0404f"))
		return false
	if not Game.god_mode:
		Game.stats.take_damage(heart_price)
		Events.player_health_changed.emit(Game.stats.halves, Game.stats.max_halves)
	Audio.play(&"hurt", -6.0, 0.7)
	Fx.burst(global_position + Vector2(0, -20), Color("e0404f"), 16, 90.0, 2.0, 0.5, -40.0)
	return true


## Cambia el objeto por otro del mismo grupo (libro de transmutación). Devuelve si cambió.
func reroll() -> bool:
	if item == null:
		return false
	var exclude: Array = Game.collected_item_ids.duplicate()
	exclude.append_array(Game.seen_item_ids)
	var next: ItemData = ContentDB.random_item(pool, Game.rng_loot, exclude)
	if next == null:
		return false
	item = next
	Game.seen_item_ids.append(next.id)
	Fx.flash(global_position + Vector2(0, -34), Color(0.8, 0.5, 1.0), 70.0, 0.35)
	_refresh()
	return true
