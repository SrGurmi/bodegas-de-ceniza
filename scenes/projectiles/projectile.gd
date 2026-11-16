class_name Projectile
extends Area2D
## Proyectil reutilizable (pool). Se lanza con `launch` y vuelve al pool con `release`.
## Los ShotModifier (hito 5) se enganchan en `mods` y reciben los hooks on_physics/on_hit/on_expire.

signal released(projectile: Projectile)

var velocity: Vector2 = Vector2.ZERO
var damage: float = 1.0
var distance_left: float = 0.0
var active: bool = false
var from_player: bool = true
var mods: Array = []
var lifetime: float = 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var shape: CollisionShape2D = $Shape


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_sleep()


func launch(pos: Vector2, vel: Vector2, dmg: float, shot_range: float, size: float, player_shot: bool) -> void:
	global_position = pos
	velocity = vel
	damage = dmg
	distance_left = shot_range
	from_player = player_shot
	lifetime = 0.0
	active = true
	visible = true
	scale = Vector2.ONE * size
	if player_shot:
		collision_layer = Layers.PLAYER_PROJECTILE
		collision_mask = Layers.PLAYER_SHOT_MASK
		sprite.texture = Art.tex(&"shot")
	else:
		collision_layer = Layers.ENEMY_PROJECTILE
		collision_mask = Layers.ENEMY_SHOT_MASK
		sprite.texture = Art.tex(&"enemy_shot")
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not active:
		return
	lifetime += delta
	var step: Vector2 = velocity * delta
	global_position += step
	distance_left -= step.length()
	for mod: Variant in mods:
		mod.on_physics(self, delta)
	if distance_left <= 0.0:
		expire()


func _on_body_entered(body: Node2D) -> void:
	if not active:
		return
	if body.has_method("hurt"):
		if from_player and body.is_in_group(&"enemies"):
			body.hurt(damage, velocity.normalized())
		elif not from_player and body.is_in_group(&"player"):
			body.hurt(1, global_position)
		else:
			return
	hit(body)


func _on_area_entered(area: Area2D) -> void:
	if not active:
		return
	if area.has_method("on_projectile_hit"):
		area.on_projectile_hit(self)


func hit(target: Node2D) -> void:
	var consumed: bool = true
	for mod: Variant in mods:
		if mod.on_hit(self, target) == false:
			consumed = false
	if consumed:
		Audio.play(&"hit", -8.0, randf_range(0.9, 1.1))
		release()


func expire() -> void:
	for mod: Variant in mods:
		mod.on_expire(self)
	release()


func release() -> void:
	if not active:
		return
	_sleep()
	released.emit(self)


func _sleep() -> void:
	active = false
	visible = false
	mods = []
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	set_physics_process(false)
	global_position = Vector2(-4096, -4096)
