class_name Boss
extends CharacterBody2D
## Base de los jefes. Cada jefe hereda y define `_phase_1(delta)` y `_phase_2(delta)`.
## Pasa a la fase 2 al bajar del 50 % de vida (con un rugido y un destello).
## Está en el grupo "enemies": las lágrimas, bombas y objetos lo tratan como un enemigo.

signal defeated

const INTRO_TIME: float = 1.4
const FLASH_TIME: float = 0.08
const PHASE_TWO_AT: float = 0.5
const CONTACT_DAMAGE: int = 1
const ACCEL: float = 900.0

var boss_name: String = "Jefe"
## Variante rara del jefe de su planta (cuenta para el logro de las cuatro variantes).
var variant: bool = false
var max_hp: float = 300.0
var hp: float = 300.0
var phase: int = 1
var radius: float = 24.0
var flying: bool = false
## Zona donde le dan las lágrimas, ajustada al sprite (ver ShotHurtbox).
var shot_hurtbox: ShotHurtbox
var player: Player
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var floor_number: int = 1
## Nombre del enemigo que invoca (ContentDB) y color de los restos.
var gore: Color = Color("a03040")

var sprite: Sprite2D
var shadow: Sprite2D
var hitbox: Area2D
var desired: Vector2 = Vector2.ZERO
var state_time: float = 0.0
var state: StringName = &"intro"

var _flash_left: float = 0.0
var _anim: float = 0.0
var _squash: float = 0.0
var _dying: bool = false
var _slow_left: float = 0.0
var _burn_left: float = 0.0
var _burn_tick: float = 0.0
var _burn_power: float = 0.0
var _textures: Dictionary = {}


func setup(floor_num: int, rng_seed: int) -> void:
	floor_number = floor_num
	rng.seed = rng_seed


## Cada jefe devuelve sus texturas: {"normal": Texture2D, "flash": Texture2D, ...}.
func _build_textures() -> Dictionary:
	return {}


func _ready() -> void:
	add_to_group(&"enemies")
	add_to_group(&"boss")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = Layers.ENEMY
	collision_mask = Layers.FLYING_ENEMY_MASK if flying else Layers.GROUND_ENEMY_MASK
	max_hp *= Difficulty.boss_hp_scale(floor_number)
	hp = max_hp
	_textures = _build_textures()
	shadow = Sprite2D.new()
	shadow.texture = Art.tex(&"shadow_l")
	shadow.scale = Vector2.ONE * (radius / 16.0)
	shadow.position = Vector2(0, 2)
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture = _textures["normal"]
	sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.5)
	sprite.position = Vector2(0, radius * 0.4)
	add_child(sprite)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)
	hitbox = Area2D.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = Layers.PLAYER
	var hs: CollisionShape2D = CollisionShape2D.new()
	var hc: CircleShape2D = CircleShape2D.new()
	hc.radius = radius + 2.0
	hs.shape = hc
	hitbox.add_child(hs)
	add_child(hitbox)
	shot_hurtbox = ShotHurtbox.new()
	shot_hurtbox.target = self
	shot_hurtbox.fit(sprite.texture.get_size(), sprite.position.y)
	add_child(shot_hurtbox)
	player = get_tree().get_first_node_in_group(&"player") as Player
	Events.boss_spawned.emit(boss_name, max_hp)
	sprite.modulate.a = 0.0
	Music.play_track(&"boss")


func _physics_process(delta: float) -> void:
	shot_hurtbox.follow(sprite)
	state_time += delta
	_anim += delta
	_tick_flash(delta)
	if _dying:
		return
	if state == &"intro":
		sprite.modulate.a = clampf(state_time / (INTRO_TIME * 0.6), 0.0, 1.0)
		if state_time >= INTRO_TIME:
			sprite.modulate.a = 1.0
			enter(&"idle")
		_animate(delta)
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group(&"player") as Player
		return
	_tick_status(delta)
	if phase == 1:
		_phase_1(delta)
	else:
		_phase_2(delta)
	var slow: float = 0.6 if _slow_left > 0.0 else 1.0
	velocity = velocity.move_toward(desired * slow, ACCEL * delta)
	move_and_slide()
	_contact_damage()
	_animate(delta)


func _phase_1(_delta: float) -> void:
	pass


func _phase_2(_delta: float) -> void:
	pass


## Al cambiar de fase (para que cada jefe cambie su aspecto o invoque).
func _on_phase_two() -> void:
	pass


func enter(new_state: StringName) -> void:
	state = new_state
	state_time = 0.0


# ---------------------------------------------------------------- daño

func hurt(amount: float, _dir: Vector2 = Vector2.ZERO, flash: bool = true) -> void:
	if not is_targetable():
		return
	hp -= amount
	if flash:
		_flash_left = FLASH_TIME
		sprite.texture = _textures["flash"]
	Events.boss_health_changed.emit(maxf(hp, 0.0), max_hp)
	if phase == 1 and hp <= max_hp * PHASE_TWO_AT:
		_start_phase_two()
	if hp <= 0.0:
		die()


func _start_phase_two() -> void:
	phase = 2
	enter(&"roar")
	Events.camera_shake_requested.emit(6.0)
	Fx.flash(global_position + Vector2(0, -radius), Color(1.0, 0.4, 0.3), radius * 5.0, 0.5)
	Audio.play(&"enemy_die", -2.0, 0.5)
	_on_phase_two()


func is_targetable() -> bool:
	return state != &"intro" and not _dying


## Los jefes resisten: estados más cortos.
func apply_status(kind: StringName, duration: float, power: float) -> void:
	if not is_targetable():
		return
	match kind:
		&"slow":
			_slow_left = maxf(_slow_left, duration * 0.5)
		&"burn", &"poison":
			_burn_left = maxf(_burn_left, duration * 0.6)
			_burn_power = maxf(_burn_power, power)


func _tick_status(delta: float) -> void:
	_slow_left = maxf(0.0, _slow_left - delta)
	if _burn_left > 0.0:
		_burn_left -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			hurt(_burn_power, Vector2.ZERO, false)
			Fx.burst(global_position + Vector2(0, -radius), Color("ff8a3a"), 4, 40.0, 2.0, 0.4, -40.0)
	sprite.self_modulate = Color(0.7, 0.85, 1.0) if _slow_left > 0.0 else (Color(1.0, 0.75, 0.6) if _burn_left > 0.0 else Color.WHITE)


func _tick_flash(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			sprite.texture = _current_texture()


## Textura según la fase (los jefes pueden sobrescribirlo).
func _current_texture() -> Texture2D:
	return _textures.get("phase2", _textures["normal"]) if phase == 2 else _textures["normal"]


func _contact_damage() -> void:
	for body: Node2D in hitbox.get_overlapping_bodies():
		if body is Player:
			(body as Player).hurt(Difficulty.contact_damage(CONTACT_DAMAGE, floor_number), global_position)


func die() -> void:
	if _dying:
		return
	_dying = true
	desired = Vector2.ZERO
	velocity = Vector2.ZERO
	set_deferred("collision_layer", 0)
	Events.boss_health_changed.emit(0.0, max_hp)
	# Los esbirros mueren con su amo.
	for e: Node in get_tree().get_nodes_in_group(&"enemies"):
		if e != self and e.has_method("die"):
			e.call_deferred("die")
	var tw: Tween = create_tween()
	for i: int in 8:
		tw.tween_callback(func() -> void:
			var off: Vector2 = Vector2(rng.randf_range(-radius, radius), rng.randf_range(-radius * 2.0, 0.0))
			Fx.burst(global_position + off, gore, 16, 160.0, 3.0, 0.6, 60.0)
			Fx.flash(global_position + off, Color(1.0, 0.8, 0.5), 50.0, 0.2)
			Audio.play(&"explosion", -8.0, rng.randf_range(0.8, 1.3))
			Events.camera_shake_requested.emit(3.0)
			sprite.position.x = rng.randf_range(-3, 3))
		tw.tween_interval(0.16)
	tw.tween_callback(func() -> void:
		Fx.death(global_position, gore, true)
		Fx.explosion(global_position + Vector2(0, -radius), radius * 2.0)
		Fx.stain(global_position, gore, 3.0)
		Audio.play(&"explosion", 0.0, 0.7)
		Events.camera_shake_requested.emit(10.0)
		Events.boss_defeated.emit()
		Events.enemy_died.emit(self, global_position)
		defeated.emit()
		queue_free())


# ---------------------------------------------------------------- utilidades de patrones

func dir_to_player() -> Vector2:
	var d: Vector2 = player.global_position - global_position
	return d.normalized() if d.length_squared() > 1.0 else Vector2.DOWN


func shot_origin() -> Vector2:
	return global_position + Vector2(0, -radius * 0.9)


func shoot(dir: Vector2, speed: float, size: float = 1.4, mods: Array = [], from: Vector2 = Vector2.INF) -> void:
	var pool: ProjectilePool = get_tree().get_first_node_in_group(&"enemy_shots") as ProjectilePool
	if pool == null:
		return
	var origin: Vector2 = shot_origin() if from == Vector2.INF else from
	pool.fire(origin, dir * speed, Difficulty.shot_damage(floor_number), 700.0, size, mods)


func ring(count: int, speed: float, offset: float = 0.0, size: float = 1.4) -> void:
	for i: int in count:
		shoot(Vector2.from_angle(offset + TAU * i / count), speed, size)
	Audio.play(&"enemy_shoot", -6.0, 0.7)
	_squash = 1.0


func fan(count: int, spread_deg: float, speed: float, size: float = 1.4) -> void:
	var base: Vector2 = dir_to_player()
	for i: int in count:
		var a: float = deg_to_rad(-spread_deg * 0.5 + spread_deg * i / maxf(1.0, count - 1))
		shoot(base.rotated(a), speed, size)
	Audio.play(&"enemy_shoot", -6.0, 0.8)
	_squash = 1.0


func summon(enemy_id: StringName, count: int) -> void:
	var data: EnemyData = ContentDB.enemy(enemy_id)
	if data == null:
		return
	for i: int in count:
		var off: Vector2 = Vector2.from_angle(rng.randf_range(0.0, TAU)) * (radius + 26.0)
		var pos: Vector2 = _clamp_to_room(global_position + off)
		Events.enemy_spawn_requested.emit(data, pos, self)
		Fx.flash(pos, Color(0.8, 0.5, 1.0), 40.0, 0.3)


func register_summoned(_child: Node) -> void:
	pass


## Número de esbirros vivos (para no llenar la sala).
func minions() -> int:
	return get_tree().get_nodes_in_group(&"enemies").size() - 1


## Mantiene una posición dentro del interior de la sala actual.
func _clamp_to_room(pos: Vector2) -> Vector2:
	var room: Node2D = get_parent().get_parent() as Node2D
	if room == null:
		return pos
	var inner: Rect2 = Tiles.inner_rect().grow(-radius - 6.0)
	var local: Vector2 = room.to_local(pos)
	local.x = clampf(local.x, inner.position.x, inner.end.x)
	local.y = clampf(local.y, inner.position.y, inner.end.y)
	return room.to_global(local)


func room_point(fx: float, fy: float) -> Vector2:
	var room: Node2D = get_parent().get_parent() as Node2D
	var inner: Rect2 = Tiles.inner_rect().grow(-radius - 8.0)
	return room.to_global(inner.position + inner.size * Vector2(fx, fy))


func _animate(delta: float) -> void:
	_squash = move_toward(_squash, 0.0, delta * 4.0)
	var breathe: float = sin(_anim * (5.0 if phase == 2 else 3.0)) * 0.04
	sprite.scale = Vector2(1.0 - breathe + _squash * 0.15, 1.0 + breathe - _squash * 0.15)
	if flying:
		sprite.position.y = radius * 0.4 - 14.0 + sin(_anim * 2.0) * 4.0
