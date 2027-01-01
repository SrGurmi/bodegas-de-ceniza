class_name Bomb
extends Node2D
## Bomba colocada: mecha de 1.5 s y explosión que daña, rompe rocas y revela puertas secretas.

const FUSE: float = 1.5
const RADIUS: float = 64.0
const ENEMY_DAMAGE: float = 40.0
const PLAYER_DAMAGE_HALVES: int = 2

var _time: float = 0.0
var _exploded: bool = false

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow


func _ready() -> void:
	sprite.texture = Art.tex(&"pickup_bomb")
	shadow.texture = Art.tex(&"shadow_s")


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_time += delta
	var blink: float = 0.25 if _time < 1.0 else 0.08
	var on: bool = fmod(_time, blink * 2.0) > blink
	sprite.texture = Art.tex(&"pickup_bomb_lit" if on else &"pickup_bomb")
	# Se hincha antes de estallar
	var swell: float = 1.0 + (_time / FUSE) * 0.25 + (0.08 if on else 0.0)
	sprite.scale = Vector2(swell, 2.0 - swell)
	sprite.modulate = Color(1.0, 0.6, 0.6) if on and _time > 1.0 else Color.WHITE
	if _time >= FUSE:
		explode()


func explode() -> void:
	if _exploded:
		return
	_exploded = true
	var origin: Vector2 = global_position
	var radius: float = RADIUS * (1.35 if Game.has_flag(&"big_bombs") else 1.0)
	for e: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = e as Enemy
		if enemy != null and enemy.global_position.distance_to(origin) <= radius + enemy.data.radius:
			enemy.hurt(ENEMY_DAMAGE, (enemy.global_position - origin).normalized())
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(origin) <= radius:
		player.hurt(PLAYER_DAMAGE_HALVES, origin, &"bomb")
	Events.explosion_at.emit(origin, radius)
	Events.camera_shake_requested.emit(6.0)
	Audio.play(&"explosion", -2.0)
	queue_free()
