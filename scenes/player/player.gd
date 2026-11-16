class_name Player
extends CharacterBody2D
## Nix, aprendiz de alquimista. Movimiento con inercia ligera y disparo en 4/8 direcciones.

const INVULN_TIME: float = 1.0
const KNOCKBACK: float = 180.0
const BLINK_PERIOD: float = 0.08

var stats: PlayerStats
var pool: ProjectilePool
var shot_mods: Array = []

var _fire_cooldown: float = 0.0
var _invuln_left: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _bob_time: float = 0.0
var _facing: float = 1.0

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow


func _ready() -> void:
	add_to_group(&"player")
	collision_layer = Layers.PLAYER
	collision_mask = Layers.PLAYER_BODY_MASK
	sprite.texture = Art.tex(&"player")
	shadow.texture = Art.tex(&"shadow")
	if stats == null:
		stats = Game.stats
	Events.player_spawned.emit(self)
	Events.player_health_changed.emit(stats.halves, stats.max_halves)


func _physics_process(delta: float) -> void:
	_move(delta)
	_shoot(delta)
	_animate(delta)
	if Input.is_action_just_pressed("bomb") and Game.use_bomb():
		Events.bomb_requested.emit(global_position)


func _move(delta: float) -> void:
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var target: Vector2 = input * stats.move_speed + _knockback
	velocity = velocity.move_toward(target, stats.acceleration * delta)
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK * 4.0 * delta)
	move_and_slide()
	if absf(input.x) > 0.1:
		_facing = signf(input.x)


func _shoot(delta: float) -> void:
	_fire_cooldown -= delta
	var aim: Vector2 = Input.get_vector("shoot_left", "shoot_right", "shoot_up", "shoot_down")
	if aim.length_squared() < 0.1:
		return
	var dir: Vector2 = _snap_aim(aim)
	if absf(dir.x) > 0.1:
		_facing = signf(dir.x)
	if _fire_cooldown > 0.0 or pool == null:
		return
	_fire_cooldown = stats.fire_interval()
	fire_in_direction(dir)


func fire_in_direction(dir: Vector2) -> void:
	var vel: Vector2 = dir * stats.shot_speed + velocity * stats.velocity_inheritance
	var origin: Vector2 = global_position + dir * 4.0 + Vector2(0, -4)
	pool.fire(origin, vel, stats.damage, stats.shot_range, stats.shot_size, shot_mods.duplicate())
	Audio.play(&"shoot", -10.0, randf_range(0.95, 1.05))


## 4 direcciones por defecto; 8 si está activado en Game.
func _snap_aim(aim: Vector2) -> Vector2:
	if Game.eight_direction_shooting:
		var angle: float = snappedf(aim.angle(), PI / 4.0)
		return Vector2.from_angle(angle)
	if absf(aim.x) >= absf(aim.y):
		return Vector2(signf(aim.x), 0.0)
	return Vector2(0.0, signf(aim.y))


func _animate(delta: float) -> void:
	sprite.flip_h = _facing < 0.0
	var moving: bool = velocity.length_squared() > 100.0
	if moving:
		_bob_time += delta * 14.0
		sprite.position.y = -8.0 + (-1.0 if fmod(_bob_time, TAU) < PI else 0.0)
	else:
		sprite.position.y = -8.0
	if _invuln_left > 0.0:
		_invuln_left -= delta
		sprite.visible = fmod(_invuln_left, BLINK_PERIOD * 2.0) > BLINK_PERIOD
		if _invuln_left <= 0.0:
			sprite.visible = true


## Daño en medios corazones desde una posición de origen (para el retroceso).
func hurt(halves: int, from: Vector2) -> void:
	if _invuln_left > 0.0 or Game.god_mode or stats.is_dead():
		return
	var dealt: int = stats.take_damage(halves)
	if dealt <= 0:
		return
	_invuln_left = INVULN_TIME
	var away: Vector2 = (global_position - from).normalized()
	if away.length_squared() < 0.01:
		away = Vector2.DOWN
	_knockback = away * KNOCKBACK
	Audio.play(&"hurt", -4.0)
	Events.camera_shake_requested.emit(3.0)
	Events.player_damaged.emit(dealt)
	Events.player_health_changed.emit(stats.halves, stats.max_halves)
	if stats.is_dead():
		die()


func heal(halves: int) -> void:
	if stats.heal(halves) > 0:
		Events.player_health_changed.emit(stats.halves, stats.max_halves)


func die() -> void:
	set_physics_process(false)
	sprite.visible = true
	sprite.rotation = PI * 0.5
	Events.player_died.emit()


func is_invulnerable() -> bool:
	return _invuln_left > 0.0
