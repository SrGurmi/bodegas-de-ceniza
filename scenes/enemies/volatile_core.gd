class_name VolatileCore
extends Node2D
## Lo que queda de un campeón volátil: un núcleo que parpadea con un círculo de aviso del
## alcance y estalla al acabarse la mecha. Daña a Nix si está dentro; no rompe rocas.

var fuse: float = Champions.VOLATILE_FUSE
var radius: float = Champions.VOLATILE_RADIUS
var damage: int = 1
var color: Color = Color("ff5a4a")

var _t: float = 0.0


func _ready() -> void:
	z_index = -1


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= fuse:
		_explode()


func _draw() -> void:
	var k: float = clampf(_t / fuse, 0.0, 1.0)
	var blink: bool = Settings.reduce_flashes or int(_t * (6.0 + k * 14.0)) % 2 == 0
	# Círculo de aviso: borde fijo con el alcance real y relleno que crece hasta él.
	draw_circle(Vector2.ZERO, radius * k, Color(color, 0.18))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color, 0.7), 1.0)
	draw_circle(Vector2(0, -4), 4.0, Color("140e1a"))
	draw_circle(Vector2(0, -4), 3.0, color if blink else Color("ffe0a0"))


func _explode() -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(global_position) <= radius:
		player.hurt(damage, global_position)
	Fx.explosion(global_position, radius * 0.8)
	Events.camera_shake_requested.emit(4.0)
	Audio.play(&"explosion", -6.0, 1.2)
	queue_free()
