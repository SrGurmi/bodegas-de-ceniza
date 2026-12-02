class_name Ember
extends Node2D
## Brasa lanzada en parábola: una sombra marca dónde caerá; al llegar, salpica fuego.

const FALL_TIME: float = 0.9
const HIT_RADIUS: float = 20.0

var _t: float = 0.0
var _shadow: Sprite2D
var _rock: Sprite2D
var _start_height: float = 220.0


func _ready() -> void:
	_shadow = Sprite2D.new()
	_shadow.texture = Art.tex(&"shadow_m")
	_shadow.modulate = Color(1.0, 0.3, 0.2, 0.8)
	add_child(_shadow)
	_rock = Sprite2D.new()
	_rock.texture = Art.tear(Color("ff8a3a"))
	_rock.scale = Vector2.ONE * 1.6
	add_child(_rock)


func _physics_process(delta: float) -> void:
	_t += delta
	var k: float = clampf(_t / FALL_TIME, 0.0, 1.0)
	_shadow.scale = Vector2.ONE * (0.4 + k * 0.8)
	_rock.position.y = -_start_height * (1.0 - k * k)
	if _t >= FALL_TIME:
		_impact()


func _impact() -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(global_position) <= HIT_RADIUS:
		player.hurt(1, global_position)
	Fx.burst(global_position, Color("ff8a3a"), 14, 110.0, 2.5, 0.45, 60.0)
	Fx.stain(global_position, Color(0.1, 0.04, 0.02), 0.8)
	Audio.play(&"rock_break", -12.0, 1.3)
	var fire: FireHazard = FireHazard.new()
	fire.lifetime = 1.6
	get_parent().add_child(fire)
	fire.global_position = global_position
	queue_free()
