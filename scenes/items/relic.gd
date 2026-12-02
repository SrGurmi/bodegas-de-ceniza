class_name Relic
extends Area2D
## La Piedra Madre, al fondo de El Pozo. Tocarla gana la partida.

var _t: float = 0.0
var _taken: bool = false
var _stone: Sprite2D
var _glow: Sprite2D


func _ready() -> void:
	collision_layer = Layers.PICKUP
	collision_mask = Layers.PLAYER
	var base: Sprite2D = Sprite2D.new()
	base.texture = Art.tex(&"pedestal")
	base.position = Vector2(0, -8)
	add_child(base)
	_glow = Sprite2D.new()
	_glow.texture = Art.tex(&"glow")
	_glow.modulate = Color(1.0, 0.3, 0.3, 0.5)
	var mat: CanvasItemMaterial = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.position = Vector2(0, -38)
	_glow.scale = Vector2.ONE * 1.8
	add_child(_glow)
	_stone = Sprite2D.new()
	_stone.texture = Art.tex(&"philosopher_stone")
	_stone.position = Vector2(0, -38)
	add_child(_stone)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(26, 18)
	shape.shape = rect
	shape.position = Vector2(0, -4)
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	_stone.position.y = -40 + sin(_t * 2.0) * 3.0
	_glow.scale = Vector2.ONE * (1.7 + sin(_t * 3.0) * 0.15)
	if fmod(_t, 0.3) < delta:
		Fx.burst(global_position + Vector2(0, -40), Color(1.0, 0.5, 0.4), 2, 30.0, 1.5, 0.8, -30.0)


func _on_body_entered(body: Node2D) -> void:
	if _taken or not body is Player:
		return
	_taken = true
	_stone.visible = false
	Fx.flash(global_position + Vector2(0, -40), Color(1.0, 0.8, 0.6), 400.0, 1.2)
	Fx.burst(global_position + Vector2(0, -40), Color("e0303f"), 40, 220.0, 3.0, 1.0)
	Audio.play(&"item", 0.0, 0.8)
	Events.relic_taken.emit()
