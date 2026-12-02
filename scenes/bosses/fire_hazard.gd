class_name FireHazard
extends Area2D
## Llamas temporales en el suelo (rastro del Atanor, brasas). Dañan a Nix mientras las pisa.

var lifetime: float = 2.5
var _t: float = 0.0
var _flame: Sprite2D
var _glow: Sprite2D


func _ready() -> void:
	collision_layer = Layers.HAZARD
	collision_mask = Layers.PLAYER
	var shape: CollisionShape2D = CollisionShape2D.new()
	var c: CircleShape2D = CircleShape2D.new()
	c.radius = 9.0
	shape.shape = c
	add_child(shape)
	_glow = Sprite2D.new()
	_glow.texture = Art.tex(&"glow")
	_glow.modulate = Color(1.0, 0.5, 0.2, 0.35)
	_glow.scale = Vector2.ONE * 0.9
	var mat: CanvasItemMaterial = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	add_child(_glow)
	_flame = Sprite2D.new()
	_flame.texture = Art.tex(&"torch_0")
	_flame.region_enabled = true
	_flame.region_rect = Rect2(0, 0, 14, 13)
	_flame.scale = Vector2(1.4, 1.4)
	_flame.position = Vector2(0, -6)
	add_child(_flame)


func _physics_process(delta: float) -> void:
	_t += delta
	_flame.texture = Art.tex(StringName("torch_%d" % (int(_t * 10.0) % 3)))
	var fade: float = clampf((lifetime - _t) / 0.5, 0.0, 1.0)
	modulate.a = fade
	_glow.scale = Vector2.ONE * (0.8 + sin(_t * 20.0) * 0.08)
	if _t > 0.2 and fade > 0.3:
		for body: Node2D in get_overlapping_bodies():
			if body is Player:
				(body as Player).hurt(1, global_position)
	if _t >= lifetime:
		queue_free()
