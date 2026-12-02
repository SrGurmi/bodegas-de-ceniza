class_name Trapdoor
extends Area2D
## Trampilla que aparece al vencer al jefe. Se abre tras un instante; al pisarla se baja.

const OPEN_DELAY: float = 0.8

var floor_number: int = 1
var _t: float = 0.0
var _open: bool = false
var _used: bool = false
var _sprite: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	_sprite = Sprite2D.new()
	_sprite.texture = Art.trapdoor(floor_number, false)
	add_child(_sprite)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(18, 14)
	shape.shape = rect
	add_child(shape)
	Fx.flash(global_position, Color(1.0, 0.9, 0.6), 60.0, 0.4)


func _physics_process(delta: float) -> void:
	_t += delta
	if not _open and _t >= OPEN_DELAY:
		_open = true
		_sprite.texture = Art.trapdoor(floor_number, true)
		Audio.play(&"door_open", -6.0, 0.7)
		Fx.dust(global_position, 10)
	if _open and not _used:
		for body: Node2D in get_overlapping_bodies():
			if body is Player:
				_used = true
				Audio.play(&"room_enter", -4.0, 0.6)
				Events.trapdoor_entered.emit()
				return
