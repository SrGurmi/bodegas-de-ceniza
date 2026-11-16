class_name Enemy
extends CharacterBody2D
## Enemigo genérico. El comportamiento lo decide `data.behavior` con una máquina de estados
## (enum State + match). Cada comportamiento usa un subconjunto de estados.

enum State { SPAWNING, IDLE, WANDER, CHASE, WINDUP, CHARGE, STUN, JUMP, SHOOT, ORBIT, DASH, BURROWED, EMERGE, SURFACED, SUMMON }

const SPAWN_DELAY: float = 0.45
const FLASH_TIME: float = 0.08
const ACCEL: float = 600.0
const HIT_KNOCKBACK: float = 70.0

var data: EnemyData
var hp: float = 10.0
var state: State = State.SPAWNING
var player: Player

var _timer: float = 0.0
var _state_time: float = 0.0
var _desired: Vector2 = Vector2.ZERO
var _knock: Vector2 = Vector2.ZERO
var _flash_left: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _wander_dir: Vector2 = Vector2.ZERO
var _charge_dir: Vector2 = Vector2.ZERO
var _orbit_angle: float = 0.0
var _summoned: Array[Node] = []
var _floor_scale: float = 1.0

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow
@onready var shape: CollisionShape2D = $Shape
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/Shape


func setup(enemy_data: EnemyData, floor_number: int, rng_seed: int) -> void:
	data = enemy_data
	_rng.seed = rng_seed
	_floor_scale = 1.0 + 0.25 * (floor_number - 1)
	hp = data.max_hp * _floor_scale


func _ready() -> void:
	add_to_group(&"enemies")
	collision_layer = Layers.ENEMY
	collision_mask = (Layers.FLYING_ENEMY_MASK if data.flying else Layers.GROUND_ENEMY_MASK) | Layers.ENEMY
	sprite.texture = Art.tex(StringName("enemy_" + data.sprite_id))
	shadow.texture = Art.tex(&"shadow")
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = data.radius
	shape.shape = circle
	var hit_circle: CircleShape2D = CircleShape2D.new()
	hit_circle.radius = data.radius + 1.0
	hitbox_shape.shape = hit_circle
	hitbox.collision_layer = 0
	hitbox.collision_mask = Layers.PLAYER
	sprite.position.y = -data.radius - 2.0
	_orbit_angle = _rng.randf_range(0.0, TAU)
	_enter(State.SPAWNING)
	player = get_tree().get_first_node_in_group(&"player") as Player


func _physics_process(delta: float) -> void:
	_timer += delta
	_state_time += delta
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			sprite.texture = Art.tex(StringName("enemy_" + data.sprite_id))
	if state == State.SPAWNING:
		sprite.modulate.a = _state_time / SPAWN_DELAY
		if _state_time >= SPAWN_DELAY:
			sprite.modulate.a = 1.0
			_enter(State.IDLE)
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group(&"player") as Player
		return
	match data.behavior:
		EnemyData.Behavior.CHASER: _chaser()
		EnemyData.Behavior.WANDERER: _wanderer()
		EnemyData.Behavior.TURRET: _turret()
		EnemyData.Behavior.CHARGER: _charger()
		EnemyData.Behavior.HOPPER: _hopper()
		EnemyData.Behavior.SPLITTER: _chaser()
		EnemyData.Behavior.FAN_SHOOTER: _fan_shooter()
		EnemyData.Behavior.ORBITER: _orbiter(delta)
		EnemyData.Behavior.BURROWER: _burrower()
		EnemyData.Behavior.SUMMONER: _summoner()
	_apply_motion(delta)
	_contact_damage()


func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0


# ---------------------------------------------------------------- comportamientos

func _chaser() -> void:
	_desired = _dir_to_player() * data.speed
	_face(_desired)


func _wanderer() -> void:
	match state:
		State.IDLE:
			_pick_wander()
			_enter(State.WANDER)
		State.WANDER:
			if is_on_wall() or _state_time > _rng.randf_range(0.6, 1.4):
				_enter(State.IDLE)
			_desired = _wander_dir * data.speed
			_face(_desired)


func _turret() -> void:
	_desired = Vector2.ZERO
	match state:
		State.IDLE:
			if _state_time >= data.attack_interval:
				_enter(State.SHOOT)
		State.SHOOT:
			_shoot(_dir_to_player())
			_enter(State.IDLE)


func _charger() -> void:
	match state:
		State.IDLE:
			if _state_time > 0.3:
				var d: Vector2 = player.global_position - global_position
				if absf(d.x) < 10.0 or absf(d.y) < 10.0:
					_charge_dir = Vector2(signf(d.x), 0.0) if absf(d.y) < 10.0 else Vector2(0.0, signf(d.y))
					_enter(State.WINDUP)
				else:
					_wanderer_slow()
		State.WINDUP:
			_desired = Vector2.ZERO
			sprite.position.x = sin(_state_time * 60.0) * 1.0
			if _state_time >= 0.4:
				sprite.position.x = 0.0
				_enter(State.CHARGE)
		State.CHARGE:
			_desired = _charge_dir * data.speed * 3.2
			_face(_desired)
			if (is_on_wall() and _state_time > 0.1) or _state_time > 2.0:
				_enter(State.STUN)
		State.STUN:
			_desired = Vector2.ZERO
			if _state_time >= 0.7:
				_enter(State.IDLE)


func _wanderer_slow() -> void:
	if _wander_dir == Vector2.ZERO or fmod(_timer, 1.0) < 0.02:
		_pick_wander()
	_desired = _wander_dir * data.speed * 0.5


func _hopper() -> void:
	match state:
		State.IDLE:
			_desired = Vector2.ZERO
			if _state_time >= 0.75:
				_charge_dir = _dir_to_player()
				_enter(State.JUMP)
		State.JUMP:
			var dur: float = 0.4
			var t: float = clampf(_state_time / dur, 0.0, 1.0)
			_desired = _charge_dir * data.speed * 2.2
			sprite.position.y = -data.radius - 2.0 - sin(t * PI) * 14.0
			_face(_desired)
			if _state_time >= dur:
				sprite.position.y = -data.radius - 2.0
				_enter(State.IDLE)


func _fan_shooter() -> void:
	match state:
		State.IDLE:
			_desired = _dir_to_player() * data.speed
			_face(_desired)
			if _state_time >= data.attack_interval:
				_enter(State.WINDUP)
		State.WINDUP:
			_desired = Vector2.ZERO
			if _state_time >= 0.35:
				_enter(State.SHOOT)
		State.SHOOT:
			var base: Vector2 = _dir_to_player()
			for i: int in 5:
				var ang: float = deg_to_rad(-40.0 + 20.0 * i)
				_shoot(base.rotated(ang))
			_enter(State.IDLE)


func _orbiter(delta: float) -> void:
	match state:
		State.IDLE:
			_enter(State.ORBIT)
		State.ORBIT:
			_orbit_angle += 1.7 * delta
			var target: Vector2 = player.global_position + Vector2.from_angle(_orbit_angle) * 56.0
			_desired = (target - global_position).limit_length(data.speed)
			_face(_desired)
			if _state_time >= data.attack_interval:
				_charge_dir = _dir_to_player()
				_enter(State.DASH)
		State.DASH:
			_desired = _charge_dir * data.speed * 2.5
			if _state_time >= 0.4:
				_enter(State.ORBIT)


func _burrower() -> void:
	match state:
		State.IDLE:
			_set_burrowed(true)
			_enter(State.BURROWED)
		State.BURROWED:
			_desired = _dir_to_player() * data.speed
			if global_position.distance_to(player.global_position) < 14.0 or _state_time > 3.5:
				_enter(State.EMERGE)
		State.EMERGE:
			_desired = Vector2.ZERO
			shadow.scale = Vector2(1.0, 0.5) * (1.0 + _state_time * 2.0)
			if _state_time >= 0.35:
				shadow.scale = Vector2(1.0, 0.5)
				_set_burrowed(false)
				_enter(State.SURFACED)
		State.SURFACED:
			_desired = _dir_to_player() * data.speed * 0.3
			if _state_time >= 1.3:
				_enter(State.IDLE)


func _summoner() -> void:
	_summoned = _summoned.filter(func(n: Node) -> bool: return is_instance_valid(n))
	match state:
		State.IDLE:
			var d: float = global_position.distance_to(player.global_position)
			if d < 90.0:
				_desired = -_dir_to_player() * data.speed
			else:
				_wanderer_slow()
			_face(_desired)
			if _state_time >= data.attack_interval and _summoned.size() < 3 and data.spawn_child != null:
				_enter(State.SUMMON)
		State.SUMMON:
			_desired = Vector2.ZERO
			sprite.position.x = sin(_state_time * 50.0) * 1.0
			if _state_time >= 0.5:
				sprite.position.x = 0.0
				var offset: Vector2 = Vector2.from_angle(_rng.randf_range(0.0, TAU)) * 18.0
				Events.enemy_spawn_requested.emit(data.spawn_child, global_position + offset, self)
				_enter(State.IDLE)


## El invocador registra a sus criaturas para limitar cuántas hay a la vez.
func register_summoned(child: Node) -> void:
	_summoned.append(child)


# ---------------------------------------------------------------- utilidades

func _dir_to_player() -> Vector2:
	var d: Vector2 = player.global_position - global_position
	return d.normalized() if d.length_squared() > 1.0 else Vector2.DOWN


func _pick_wander() -> void:
	_wander_dir = Vector2.from_angle(_rng.randf_range(0.0, TAU))


func _face(dir: Vector2) -> void:
	if absf(dir.x) > 1.0:
		sprite.flip_h = dir.x < 0.0


func _apply_motion(delta: float) -> void:
	velocity = velocity.move_toward(_desired + _knock, ACCEL * delta)
	_knock = _knock.move_toward(Vector2.ZERO, HIT_KNOCKBACK * 5.0 * delta)
	move_and_slide()


func _set_burrowed(burrowed: bool) -> void:
	sprite.visible = not burrowed
	shape.set_deferred("disabled", burrowed)
	hitbox_shape.set_deferred("disabled", burrowed)


func _is_untouchable() -> bool:
	return state == State.BURROWED or state == State.EMERGE or state == State.SPAWNING


func _contact_damage() -> void:
	if _is_untouchable():
		return
	for body: Node2D in hitbox.get_overlapping_bodies():
		if body is Player:
			(body as Player).hurt(data.contact_damage, global_position)


func _shoot(dir: Vector2) -> void:
	var pool: ProjectilePool = get_tree().get_first_node_in_group(&"enemy_shots") as ProjectilePool
	if pool == null:
		return
	pool.fire(global_position + Vector2(0, -data.radius), dir * data.shot_speed, 1.0, 260.0, 1.0)
	Audio.play(&"shoot", -14.0, 0.7)


## Daño recibido. `dir` es la dirección del impacto (para el retroceso).
func hurt(amount: float, dir: Vector2 = Vector2.ZERO) -> void:
	if _is_untouchable():
		return
	hp -= amount
	_flash_left = FLASH_TIME
	sprite.texture = Art.tex(StringName("enemy_" + data.sprite_id + "_flash"))
	_knock = dir * HIT_KNOCKBACK
	if hp <= 0.0:
		die()


func die() -> void:
	if data.behavior == EnemyData.Behavior.SPLITTER and data.spawn_child != null:
		for i: int in data.spawn_count:
			var offset: Vector2 = Vector2.from_angle(TAU * i / data.spawn_count + _rng.randf()) * 8.0
			Events.enemy_spawn_requested.emit(data.spawn_child, global_position + offset, null)
	Audio.play(&"enemy_die", -8.0, _rng.randf_range(0.9, 1.2))
	Events.enemy_died.emit(self, global_position)
	queue_free()
