class_name Enemy
extends CharacterBody2D
## Enemigo genérico. El comportamiento lo decide `data.behavior` con una máquina de estados
## (enum State + match). Cada comportamiento usa un subconjunto de estados.

enum State { SPAWNING, IDLE, WANDER, CHASE, WINDUP, CHARGE, STUN, JUMP, SHOOT, ORBIT, DASH, BURROWED, EMERGE, SURFACED, SUMMON, PHASED }

const SPAWN_DELAY: float = 0.45
const FLASH_TIME: float = 0.08
const ACCEL: float = 1100.0
const HIT_KNOCKBACK: float = 130.0
const ACCEL_SCALE: float = 1.8
## Micro pausa al morir (s): un poco más larga para los grandes.
const KILL_STOP: float = 0.035
const KILL_STOP_BIG: float = 0.06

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
var _trail_dist: float = 0.0
var _floor_number: int = 1
var _anim_phase: float = 0.0
var _land_squash: float = 0.0
var _shot_squash: float = 0.0
## Estados alterados: nombre -> {time, power, tick}.
var _status: Dictionary = {}
var _dead: bool = false
## Principio del campeón (ver Champions; &"" = enemigo normal).
var champion: StringName = &""
## Escala del cuerpo (las crías de Sal son más pequeñas).
var body_scale: float = 1.0
var _aura: ChampionAura
var _glass_cd: float = 0.0
const STATUS_TINT: Dictionary = {&"burn": Color(1.0, 0.6, 0.35), &"poison": Color(0.6, 1.0, 0.5), &"slow": Color(0.6, 0.8, 1.0), &"confuse": Color(1.0, 0.7, 1.0)}
const STATUS_TICK: Dictionary = {&"burn": 0.5, &"poison": 1.0, &"slow": 99.0, &"confuse": 99.0}

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow
@onready var shape: CollisionShape2D = $Shape
@onready var hitbox: Area2D = $Hitbox
## Zona donde le dan las lágrimas, ajustada al sprite (ver ShotHurtbox).
var shot_hurtbox: ShotHurtbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/Shape


func setup(enemy_data: EnemyData, floor_number: int, rng_seed: int) -> void:
	data = enemy_data
	_rng.seed = rng_seed
	_floor_number = floor_number
	hp = data.max_hp * Difficulty.enemy_hp_scale(floor_number)


func _ready() -> void:
	add_to_group(&"enemies")
	collision_layer = Layers.ENEMY
	collision_mask = (Layers.FLYING_ENEMY_MASK if data.flying else Layers.GROUND_ENEMY_MASK) | Layers.ENEMY
	# El Sudario no choca con otros enemigos: si dos se materializaban uno encima del otro, se
	# empujaban mutuamente a través de los muros y salían de la sala.
	if data.behavior == EnemyData.Behavior.PHASER:
		collision_mask &= ~Layers.ENEMY
	sprite.texture = Art.tex(StringName("enemy_" + data.sprite_id))
	shadow.texture = Art.tex(&"shadow_s" if data.radius < 8.0 else (&"shadow_m" if data.radius < 13.0 else &"shadow_l"))
	if data.flying:
		shadow.modulate.a = 0.6
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = data.radius
	shape.shape = circle
	var hit_circle: CircleShape2D = CircleShape2D.new()
	hit_circle.radius = data.radius + 1.0
	hitbox_shape.shape = hit_circle
	hitbox.collision_layer = 0
	hitbox.collision_mask = Layers.PLAYER
	sprite.offset = Vector2(0.0, -sprite.texture.get_height() * 0.5)
	sprite.position.y = _sprite_base_y()
	shot_hurtbox = ShotHurtbox.new()
	shot_hurtbox.target = self
	shot_hurtbox.fit(sprite.texture.get_size(), _sprite_base_y())
	add_child(shot_hurtbox)
	_anim_phase = _rng.randf_range(0.0, TAU)
	_orbit_angle = _rng.randf_range(0.0, TAU)
	_enter(State.SPAWNING)
	player = get_tree().get_first_node_in_group(&"player") as Player
	if champion != &"":
		_champion_visuals()


func _physics_process(delta: float) -> void:
	shot_hurtbox.follow(sprite)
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
			if champion != &"":
				Fx.float_text(global_position + Vector2(0, -sprite.texture.get_height() - 10.0),
					Champions.display_name(champion, data), Champions.find(champion)["color"])
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group(&"player") as Player
		return
	_tick_status(delta)
	if is_queued_for_deletion():
		return
	if champion == Champions.VITREO and _glass_cd > 0.0:
		_glass_cd -= delta
		if _glass_cd <= 0.0 and _aura != null:
			_aura.shell_up = true
			Audio.play(&"pickup", -16.0, 1.6)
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
		EnemyData.Behavior.PHASER: _phaser()
		EnemyData.Behavior.SLIDER: _slider()
		EnemyData.Behavior.EMBER_TRAIL: _ember_trail(delta)
		EnemyData.Behavior.SLAMMER: _slammer()
	# Confundido: deambula sin rumbo en vez de perseguir.
	if _status.has(&"confuse") and state != State.BURROWED and state != State.PHASED:
		if int(_timer * 2.0) != int((_timer - delta) * 2.0):
			_pick_wander()
		_desired = _wander_dir * data.speed * 0.7
	_apply_motion(delta)
	_contact_damage()
	_animate(delta)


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
				if absf(d.x) < 18.0 or absf(d.y) < 18.0:
					_charge_dir = Vector2(signf(d.x), 0.0) if absf(d.y) < 18.0 else Vector2(0.0, signf(d.y))
					_enter(State.WINDUP)
				else:
					_wanderer_slow()
		State.WINDUP:
			_desired = Vector2.ZERO
			sprite.position.x = sin(_state_time * 60.0) * 2.0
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
			sprite.position.y = _sprite_base_y() - sin(t * PI) * 26.0
			_face(_desired)
			if _state_time >= dur:
				sprite.position.y = _sprite_base_y()
				_land_squash = 1.0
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
			var target: Vector2 = player.global_position + Vector2.from_angle(_orbit_angle) * 100.0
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
			if global_position.distance_to(player.global_position) < 24.0 or _state_time > 3.5:
				_enter(State.EMERGE)
		State.EMERGE:
			_desired = Vector2.ZERO
			shadow.scale = Vector2.ONE * (1.0 + _state_time * 2.0)
			if _state_time >= 0.35:
				shadow.scale = Vector2.ONE
				_set_burrowed(false)
				_enter(State.SURFACED)
		State.SURFACED:
			_desired = _dir_to_player() * data.speed * 0.3
			if _state_time >= 1.3:
				_enter(State.IDLE)


func _summoner() -> void:
	# Se recorre como Variant: un hijo ya liberado no se puede convertir a Node.
	var alive: Array[Node] = []
	for n: Variant in _summoned:
		if is_instance_valid(n):
			alive.append(n)
	_summoned = alive
	match state:
		State.IDLE:
			var d: float = global_position.distance_to(player.global_position)
			if d < 160.0:
				_desired = -_dir_to_player() * data.speed
			else:
				_wanderer_slow()
			_face(_desired)
			if _state_time >= data.attack_interval and _summoned.size() < 3 and data.spawn_child != null:
				_enter(State.SUMMON)
		State.SUMMON:
			_desired = Vector2.ZERO
			sprite.position.x = sin(_state_time * 50.0) * 2.0
			if _state_time >= 0.5:
				sprite.position.x = 0.0
				var offset: Vector2 = Vector2.from_angle(_rng.randf_range(0.0, TAU)) * 34.0
				Events.enemy_spawn_requested.emit(data.spawn_child, global_position + offset, self)
				_enter(State.IDLE)


## Sudario: vaga intangible cerca de Nix, se materializa, dispara un anillo y queda expuesto.
func _phaser() -> void:
	match state:
		State.IDLE:
			_set_phased(true)
			_enter(State.PHASED)
		State.PHASED:
			# Se acerca hasta cierta distancia y luego ronda de lado: no se materializa encima de Nix.
			var to_player: Vector2 = player.global_position - global_position
			_desired = (_dir_to_player() if to_player.length() > 80.0 else _dir_to_player().orthogonal()) * data.speed
			_face(_desired)
			_keep_inside_room()
			if _state_time >= data.attack_interval:
				_set_phased(false)
				_enter(State.WINDUP)
		State.WINDUP:
			_desired = Vector2.ZERO
			sprite.position.x = sin(_state_time * 50.0) * 1.5
			if _state_time >= 0.45:
				sprite.position.x = 0.0
				_enter(State.SHOOT)
		State.SHOOT:
			var base: float = _rng.randf() * TAU
			for i: int in 6:
				_shoot(Vector2.from_angle(base + TAU * i / 6.0))
			_enter(State.SURFACED)
		State.SURFACED:
			_desired = Vector2.ZERO
			if _state_time >= 1.0:
				_enter(State.IDLE)


## Lápida: se alinea con Nix, se arrastra en línea recta y al parar dispara en cruz.
func _slider() -> void:
	match state:
		State.IDLE:
			_desired = Vector2.ZERO
			if _state_time >= data.attack_interval:
				var d: Vector2 = player.global_position - global_position
				_charge_dir = Vector2(signf(d.x), 0.0) if absf(d.x) > absf(d.y) else Vector2(0.0, signf(d.y))
				if _charge_dir == Vector2.ZERO:
					_charge_dir = Vector2.DOWN
				_enter(State.WINDUP)
		State.WINDUP:
			_desired = Vector2.ZERO
			sprite.position.x = sin(_state_time * 60.0) * 1.5
			if _state_time >= 0.3:
				sprite.position.x = 0.0
				_enter(State.CHARGE)
		State.CHARGE:
			_desired = _charge_dir * data.speed
			if (is_on_wall() and _state_time > 0.1) or _state_time > 0.6:
				_land_squash = 1.0
				Fx.dust(global_position, 4)
				_enter(State.SHOOT)
		State.SHOOT:
			_desired = Vector2.ZERO
			for dir: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
				_shoot(dir)
			_enter(State.IDLE)


## Escoria: persigue y deja brasas en el suelo cada pocos píxeles (duran `attack_interval`).
func _ember_trail(delta: float) -> void:
	_chaser()
	_trail_dist += velocity.length() * delta
	if _trail_dist >= 30.0:
		_trail_dist = 0.0
		var room: Room = get_parent().get_parent() as Room
		if room != null:
			var fire: FireHazard = FireHazard.new()
			fire.lifetime = data.attack_interval
			fire.source = data
			room.hazards.add_child(fire)
			fire.global_position = global_position


## Crisol: salto alto hacia Nix; al caer suelta un anillo de 8 gotas de metal fundido.
func _slammer() -> void:
	match state:
		State.IDLE:
			_desired = Vector2.ZERO
			if _state_time >= data.attack_interval:
				_charge_dir = _dir_to_player()
				_enter(State.JUMP)
		State.JUMP:
			var dur: float = 0.6
			var t: float = clampf(_state_time / dur, 0.0, 1.0)
			_desired = _charge_dir * data.speed * 2.0
			sprite.position.y = _sprite_base_y() - sin(t * PI) * 40.0
			_face(_desired)
			if _state_time >= dur:
				sprite.position.y = _sprite_base_y()
				_land_squash = 1.0
				var base: float = _rng.randf() * TAU
				for i: int in 8:
					_shoot(Vector2.from_angle(base + TAU * i / 8.0))
				Fx.dust(global_position, 6)
				Events.camera_shake_requested.emit(2.0)
				_enter(State.IDLE)


## El invocador registra a sus criaturas para limitar cuántas hay a la vez.
func register_summoned(child: Node) -> void:
	_summoned.append(child)


# ---------------------------------------------------------------- utilidades

## El sprite se ancla por los pies (offset) para que el aplastamiento no lo despegue del suelo.
func _sprite_base_y() -> float:
	return data.radius * 0.45 - (12.0 if data.flying else 0.0)


## Animación procedural: respiración en reposo, rebote al andar, aplastamiento al aterrizar o
## disparar y flotación para los voladores. Da vida sin hojas de animación.
func _animate(delta: float) -> void:
	_anim_phase += delta * (9.0 if velocity.length_squared() > 100.0 else 3.0)
	_land_squash = move_toward(_land_squash, 0.0, delta * 5.0)
	_shot_squash = move_toward(_shot_squash, 0.0, delta * 6.0)
	var s: float = sin(_anim_phase) * 0.06
	var squash: float = _land_squash * 0.25 + _shot_squash * 0.15
	sprite.scale = Vector2(1.0 - s + squash, 1.0 + s - squash) * body_scale
	if data.flying and state != State.JUMP:
		sprite.position.y = _sprite_base_y() + sin(_anim_phase * 0.7) * 3.0


func _dir_to_player() -> Vector2:
	var d: Vector2 = player.global_position - global_position
	return d.normalized() if d.length_squared() > 1.0 else Vector2.DOWN


func _pick_wander() -> void:
	_wander_dir = Vector2.from_angle(_rng.randf_range(0.0, TAU))


func _face(dir: Vector2) -> void:
	if absf(dir.x) > 1.0:
		sprite.flip_h = dir.x < 0.0


func _apply_motion(delta: float) -> void:
	var slow: float = float(_status[&"slow"]["power"]) if _status.has(&"slow") else 1.0
	velocity = velocity.move_toward(_desired * slow + _knock, ACCEL * delta)
	_knock = _knock.move_toward(Vector2.ZERO, HIT_KNOCKBACK * 5.0 * delta)
	move_and_slide()


## Empujón externo (lágrimas con retroceso).
func push(impulse: Vector2) -> void:
	if not _is_untouchable() and champion != Champions.PLOMO:
		_knock = impulse


## Sin colisión no le paran los muros: se le mantiene dentro del interior de su sala para que
## no se materialice fuera, donde no se le puede dar.
func _keep_inside_room() -> void:
	var room: Room = get_parent().get_parent() as Room
	if room == null:
		return
	# Margen de unos píxeles: este fotograma aún se mueve tras la comprobación.
	var inner: Rect2 = Tiles.inner_rect().grow(-data.radius - 4.0)
	var local: Vector2 = room.to_local(global_position)
	var inside: Vector2 = local.clamp(inner.position, inner.end)
	if inside != local:
		global_position = room.to_global(inside)


## Intangible: semitransparente, sin colisión ni daño de contacto.
func _set_phased(phased: bool) -> void:
	sprite.modulate.a = 0.35 if phased else 1.0
	shape.set_deferred("disabled", phased)
	hitbox_shape.set_deferred("disabled", phased)
	shot_hurtbox.set_enabled(not phased)


func _set_burrowed(burrowed: bool) -> void:
	sprite.visible = not burrowed
	shape.set_deferred("disabled", burrowed)
	hitbox_shape.set_deferred("disabled", burrowed)
	shot_hurtbox.set_enabled(not burrowed)


## Aplica o renueva un estado alterado (burn, poison, slow).
func apply_status(kind: StringName, duration: float, power: float) -> void:
	if _is_untouchable():
		return
	var cur: Dictionary = _status.get(kind, {})
	_status[kind] = {
		"time": maxf(duration, float(cur.get("time", 0.0))),
		"power": maxf(power, float(cur.get("power", 0.0))) if kind != &"slow" else minf(power, float(cur.get("power", 1.0))),
		"tick": float(cur.get("tick", STATUS_TICK[kind])),
	}
	_refresh_tint()


func _tick_status(delta: float) -> void:
	if _status.is_empty():
		return
	for kind: StringName in _status.keys():
		var st: Dictionary = _status[kind]
		st["time"] = float(st["time"]) - delta
		st["tick"] = float(st["tick"]) - delta
		if float(st["tick"]) <= 0.0:
			st["tick"] = STATUS_TICK[kind]
			var col: Color = STATUS_TINT[kind]
			Fx.burst(global_position + Vector2(0, -data.radius), col, 3, 30.0, 1.5, 0.4, -40.0)
			hurt(float(st["power"]), Vector2.ZERO, false)
			if is_queued_for_deletion():
				return
		if float(st["time"]) <= 0.0:
			_status.erase(kind)
			_refresh_tint()


func _refresh_tint() -> void:
	var c: Color = Color.WHITE
	for kind: StringName in _status.keys():
		c = c * STATUS_TINT[kind]
	sprite.self_modulate = c


func is_targetable() -> bool:
	return not _is_untouchable()


func _is_untouchable() -> bool:
	return state == State.BURROWED or state == State.EMERGE or state == State.SPAWNING or state == State.PHASED


func _contact_damage() -> void:
	if _is_untouchable():
		return
	for body: Node2D in hitbox.get_overlapping_bodies():
		if body is Player:
			(body as Player).hurt(Difficulty.contact_damage(data.contact_damage, _floor_number), global_position, data)


func _shoot(dir: Vector2) -> void:
	var pool: ProjectilePool = get_tree().get_first_node_in_group(&"enemy_shots") as ProjectilePool
	if pool == null:
		return
	var shot: Projectile = pool.fire(global_position + Vector2(0, -data.radius - 4.0), dir * data.shot_speed, Difficulty.shot_damage(_floor_number), 480.0, 1.0)
	shot.source = data
	_shot_squash = 1.0
	Audio.play(&"enemy_shoot", -12.0, _rng.randf_range(0.85, 1.1))


## Daño recibido. `dir` es la dirección del impacto (para el retroceso).
func hurt(amount: float, dir: Vector2 = Vector2.ZERO, flash: bool = true) -> void:
	if _is_untouchable() or hp <= 0.0:
		return
	# Vítreo: el caparazón para un golpe directo (no los estados) y se rehace al rato.
	if champion == Champions.VITREO and flash and _glass_cd <= 0.0 and amount > 0.0:
		_glass_cd = Champions.GLASS_REGEN
		if _aura != null:
			_aura.shell_up = false
		Fx.burst(global_position + Vector2(0, -data.radius), Champions.find(champion)["color"], 10, 120.0, 2.0, 0.4, 30.0)
		Audio.play(&"rock_break", -10.0, 1.8)
		return
	hp -= amount
	if flash:
		# Con "reducir destellos" no se pone blanco: el golpe se nota en el aplastamiento.
		if not Settings.reduce_flashes:
			_flash_left = FLASH_TIME
			sprite.texture = Art.tex(StringName("enemy_" + data.sprite_id + "_flash"))
		# Aplastamiento breve: el golpe se nota en el cuerpo, no solo en el color.
		_land_squash = maxf(_land_squash, 0.5)
	_knock = dir * HIT_KNOCKBACK if champion != Champions.PLOMO else Vector2.ZERO
	if hp <= 0.0:
		die()


func die() -> void:
	if _dead:
		return
	_dead = true
	if data.behavior == EnemyData.Behavior.SPLITTER and data.spawn_child != null:
		for i: int in data.spawn_count:
			var offset: Vector2 = Vector2.from_angle(TAU * i / data.spawn_count + _rng.randf()) * 14.0
			Events.enemy_spawn_requested.emit(data.spawn_child, global_position + offset, null)
	if champion != &"":
		_champion_death()
	Audio.play(&"enemy_die", -8.0, _rng.randf_range(0.9, 1.2))
	var big: bool = data.radius >= 12.0
	Fx.death(global_position, SpritesActors.gore_color(data.sprite_id), big, Fx.remains_for(data.sprite_id))
	Events.camera_shake_requested.emit(1.8 if big else 1.1)
	Fx.hit_stop(KILL_STOP_BIG if big else KILL_STOP)
	Events.enemy_died.emit(self, global_position)
	queue_free()


# ---------------------------------------------------------------- campeones

## Convierte al enemigo en campeón del principio `kind` (antes o después de entrar al árbol).
## Copia sus datos para cambiar velocidad e intervalo sin tocar el recurso compartido.
func make_champion(kind: StringName) -> void:
	var def: Dictionary = Champions.find(kind)
	if def.is_empty() or champion != &"":
		return
	champion = kind
	data = data.duplicate()
	data.speed *= float(def["speed"])
	data.attack_interval *= float(def["interval"])
	hp *= float(def["hp"])
	if is_node_ready():
		_champion_visuals()


func is_champion() -> bool:
	return champion != &""


func _champion_visuals() -> void:
	if _aura != null:
		return
	var def: Dictionary = Champions.find(champion)
	var col: Color = def["color"]
	# Tinte suave: se mantiene el detalle del sprite.
	sprite.modulate = Color(Color.WHITE.lerp(col, 0.45), sprite.modulate.a)
	_aura = ChampionAura.new()
	_aura.kind = champion
	_aura.color = col
	_aura.body_radius = data.radius
	_aura.sprite_height = sprite.texture.get_height()
	add_child(_aura)
	move_child(_aura, shadow.get_index() + 1)


## Efecto al morir según el principio.
func _champion_death() -> void:
	var room: Room = get_parent().get_parent() as Room
	match champion:
		Champions.AZUFRE:
			if room != null:
				for i: int in Champions.SULFUR_FLAMES:
					var off: Vector2 = Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / (Champions.SULFUR_FLAMES - 1) + _rng.randf()) * 16.0
					var fire: FireHazard = FireHazard.new()
					fire.lifetime = Champions.SULFUR_LIFETIME
					room.hazards.add_child.call_deferred(fire)
					fire.set_deferred(&"global_position", global_position + off)
		Champions.SAL:
			if room != null:
				var base_hp: float = data.max_hp * Difficulty.enemy_hp_scale(_floor_number) * Champions.SALT_CHILD_HP
				for i: int in 2:
					var off2: Vector2 = Vector2(-12.0 if i == 0 else 12.0, _rng.randf_range(-4.0, 4.0))
					_spawn_salt_child.call_deferred(room, data, global_position + off2, base_hp, _rng.randi())
		Champions.VOLATIL:
			if room != null:
				var core: VolatileCore = VolatileCore.new()
				core.damage = Difficulty.contact_damage(1, _floor_number)
				core.color = Champions.find(champion)["color"]
				core.position = room.hazards.to_local(global_position)
				room.hazards.add_child.call_deferred(core)


## Cría de un campeón de Sal: misma especie, sin campeón, más pequeña y con menos vida.
static func _spawn_salt_child(room: Room, from_data: EnemyData, world_pos: Vector2, child_hp: float, rng_seed: int) -> void:
	if not is_instance_valid(room):
		return
	var inner: Rect2 = Tiles.inner_rect().grow(-from_data.radius - 2.0)
	var local: Vector2 = room.to_local(world_pos).clamp(inner.position, inner.end)
	var base: EnemyData = ContentDB.enemy(from_data.id)
	var e: Enemy = room.spawn_enemy(base if base != null else from_data, room.to_global(local), rng_seed)
	e.hp = child_hp
	e.body_scale = Champions.SALT_CHILD_SCALE
	Fx.burst(e.global_position, Color("f4f0ea"), 8, 70.0, 2.0, 0.4)
