class_name Bomb
extends Node2D
## Bomba colocada: mecha de 1.5 s y explosión que daña, rompe rocas y revela puertas secretas.

const FUSE: float = 1.5
const RADIUS: float = 38.0
const ENEMY_DAMAGE: float = 40.0
const PLAYER_DAMAGE_HALVES: int = 2

var _time: float = 0.0
var _exploded: bool = false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	sprite.texture = Art.tex(&"pickup_bomb")


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_time += delta
	var blink: float = 0.25 if _time < 1.0 else 0.08
	sprite.texture = Art.tex(&"pickup_bomb_lit" if fmod(_time, blink * 2.0) > blink else &"pickup_bomb")
	if _time >= FUSE:
		explode()


func explode() -> void:
	if _exploded:
		return
	_exploded = true
	var origin: Vector2 = global_position
	for e: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = e as Enemy
		if enemy != null and enemy.global_position.distance_to(origin) <= RADIUS + enemy.data.radius:
			enemy.hurt(ENEMY_DAMAGE, (enemy.global_position - origin).normalized())
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(origin) <= RADIUS:
		player.hurt(PLAYER_DAMAGE_HALVES, origin)
	Events.explosion_at.emit(origin, RADIUS)
	Events.camera_shake_requested.emit(6.0)
	Audio.play(&"explosion", -2.0)
	sprite.texture = Art.tex(&"explosion")
	sprite.position = Vector2.ZERO
	sprite.scale = Vector2.ONE * 0.2
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2.ONE * 1.1, 0.12)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
