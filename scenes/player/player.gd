class_name Player
extends CharacterBody2D
## Nix, aprendiz de alquimista. Movimiento con inercia ligera y disparo en 4/8 direcciones.

const INVULN_TIME: float = 1.0
const KNOCKBACK: float = 320.0
const BLINK_PERIOD: float = 0.08
const HEAD_Y: float = -27.0
const BODY_Y: float = -8.0
## Altura desde la que sale el disparo (a la altura de la cara).
const SHOT_HEIGHT: float = 20.0
## Distancia mínima del origen de una lágrima a los muros (radio de la lágrima + 1).
const SHOT_MARGIN: float = 6.0
## Disparo cargado (regla "charge_shot" de Orso): la carga completa dura tantos intervalos de
## disparo normales; por debajo de CHARGE_MIN no sale nada. Daño = base x CHARGE_DAMAGE x f²
## (f = fracción de carga): cargar del todo rinde lo mismo que la ráfaga de Nix y además
## atraviesa, pero soltarla antes de tiempo sale caro.
const CHARGE_INTERVALS: float = 2.6
const CHARGE_MIN: float = 0.3
const CHARGE_DAMAGE: float = 3.0
const CHARGE_SIZE: float = 0.9
## Respiro tras soltar una gota cargada antes de empezar a cargar la siguiente (s).
const CHARGE_RECOVERY: float = 0.15
## Micro pausa al recibir daño (s).
const HURT_STOP: float = 0.07

var stats: PlayerStats
var pool: ProjectilePool
var shot_mods: Array = []

var _fire_cooldown: float = 0.0
var _invuln_left: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _bob_time: float = 0.0
var _facing: float = 1.0
## Dirección a la que mira la cabeza (disparo manda sobre movimiento).
var _look: Vector2 = Vector2.DOWN
var _blink_timer: float = 2.0
var _shot_squash: float = 0.0
var _shot_alternate: bool = false
var _shield_left: float = 0.0
var _shield_sprite: Sprite2D
var _familiars: Array[Node2D] = []
var _hover: float = 0.0
## Dirección de disparo mientras se mantiene (cero si no dispara). La usan los familiares.
var aiming: Vector2 = Vector2.ZERO
## Prefijo de las texturas del aprendiz elegido (ver Characters.art_prefix).
var _art: String = "player"
## Orso: carga del disparo (s), dirección en la que se carga y brillo que lo muestra.
var _charge_shot: bool = false
var _charge: float = 0.0
var _charge_dir: Vector2 = Vector2.ZERO
var _charge_glow: Sprite2D
var _charge_drop: Sprite2D

@onready var visual: Node2D = $Visual
@onready var head: Sprite2D = $Visual/Head
@onready var body: Sprite2D = $Visual/Body
@onready var shadow: Sprite2D = $Shadow
## Compatibilidad: el resto del juego trata `sprite` como la parte visible del jugador.
@onready var sprite: Node2D = $Visual


func _ready() -> void:
	add_to_group(&"player")
	collision_layer = Layers.PLAYER
	collision_mask = Layers.PLAYER_BODY_MASK
	shadow.texture = Art.tex(&"shadow_m")
	_art = Characters.art_prefix(Game.character)
	_charge_shot = Characters.has_rule(Game.character, "charge_shot")
	head.texture = Art.tex(StringName(_art + "_head_0"))
	body.texture = Art.tex(StringName(_art + "_body_0"))
	if stats == null:
		stats = Game.stats
	Events.player_spawned.emit(self)
	Events.player_health_changed.emit(stats.halves, stats.max_halves)
	Events.player_stats_changed.connect(func(_s: PlayerStats) -> void: _on_build_changed())
	Events.enemy_died.connect(_on_enemy_died)
	_on_build_changed()


func _physics_process(delta: float) -> void:
	_move(delta)
	_shoot(delta)
	_animate(delta)
	if Input.is_action_just_pressed("bomb") and Game.use_bomb():
		Events.bomb_requested.emit(global_position)
	if Input.is_action_just_pressed("use_item"):
		_use_active()
	if Input.is_action_just_pressed("use_consumable"):
		use_reagent()
	if _shield_left > 0.0:
		_shield_left -= delta
		_shield_sprite.visible = _shield_left > 1.0 or fmod(_shield_left, 0.2) > 0.1
		_shield_sprite.scale = Vector2.ONE * (0.9 + sin(_shield_left * 8.0) * 0.05)
		if _shield_left <= 0.0:
			_shield_sprite.visible = false


func _move(delta: float) -> void:
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var target: Vector2 = input * stats.move_speed + _knockback
	velocity = velocity.move_toward(target, stats.acceleration * delta)
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK * 4.0 * delta)
	move_and_slide()
	if absf(input.x) > 0.1:
		_facing = signf(input.x)
	if input.length_squared() > 0.01:
		_look = input


func _shoot(delta: float) -> void:
	_fire_cooldown -= delta
	var aim: Vector2 = Input.get_vector("shoot_left", "shoot_right", "shoot_up", "shoot_down")
	if _charge_shot:
		_shoot_charged(delta, aim)
		return
	if aim.length_squared() < 0.1:
		aiming = Vector2.ZERO
		return
	var dir: Vector2 = _snap_aim(aim)
	aiming = dir
	_look = dir
	if absf(dir.x) > 0.1:
		_facing = signf(dir.x)
	if _fire_cooldown > 0.0 or pool == null:
		return
	_fire_cooldown = stats.fire_interval()
	fire_in_direction(dir)


# ---------------------------------------------------------------- disparo cargado (Orso)

## Segundos para cargar del todo: escala con la cadencia, así los objetos de cadencia ayudan.
static func charge_time(s: PlayerStats) -> float:
	return clampf(s.fire_interval() * CHARGE_INTERVALS, 0.3, 2.0)


## Multiplicador de daño de una gota cargada a la fracción `f` (0 si no llega al mínimo).
static func charge_damage_multiplier(f: float) -> float:
	if f < CHARGE_MIN:
		return 0.0
	return CHARGE_DAMAGE * f * f


## Daño por segundo cargando siempre del todo (para comparar con la ráfaga, ver tests).
static func charged_dps(s: PlayerStats) -> float:
	return s.damage * charge_damage_multiplier(1.0) / (charge_time(s) + CHARGE_RECOVERY)


func charge_fraction() -> float:
	return clampf(_charge / charge_time(stats), 0.0, 1.0)


## Mientras se apunta, carga; al soltar, lanza la gota en la última dirección apuntada.
func _shoot_charged(delta: float, aim: Vector2) -> void:
	if aim.length_squared() >= 0.1:
		var dir: Vector2 = _snap_aim(aim)
		aiming = dir
		_look = dir
		_charge_dir = dir
		if absf(dir.x) > 0.1:
			_facing = signf(dir.x)
		if _fire_cooldown <= 0.0:
			var was_full: bool = charge_fraction() >= 1.0
			_charge = minf(_charge + delta, charge_time(stats))
			if not was_full and charge_fraction() >= 1.0:
				Audio.play(&"menu_select", -12.0, 1.6)
		_update_charge_glow()
		return
	aiming = Vector2.ZERO
	if _charge > 0.0 and _charge_dir != Vector2.ZERO:
		release_charge(_charge_dir)
	_charge = 0.0
	_charge_dir = Vector2.ZERO
	_update_charge_glow()


## Lanza la gota cargada (si llega al mínimo) y empieza la recuperación.
func release_charge(dir: Vector2) -> void:
	var f: float = charge_fraction()
	var mult: float = charge_damage_multiplier(f)
	_charge = 0.0
	if mult <= 0.0 or pool == null:
		return
	var extra: Array = []
	# La gota llena atraviesa enemigos.
	if f >= 1.0 and not Game.shot_effects().has(&"piercing"):
		var pierce: ShotModifier = ShotModifier.create(&"piercing")
		if pierce != null:
			extra.append(pierce)
	fire_in_direction(dir, mult, 1.0 + CHARGE_SIZE * f, 1.0 + 0.15 * f, extra)
	_fire_cooldown = CHARGE_RECOVERY
	_shot_squash = 1.0 + f * 0.5


## La gota que se va formando en la mano (crece con la carga) y un brillo que late al estar llena.
func _update_charge_glow() -> void:
	var f: float = charge_fraction()
	if f <= 0.0:
		if _charge_glow != null:
			_charge_glow.visible = false
			_charge_drop.visible = false
		return
	if _charge_glow == null:
		_charge_glow = Sprite2D.new()
		_charge_glow.texture = Art.tex(&"glow")
		var mat: CanvasItemMaterial = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_charge_glow.material = mat
		add_child(_charge_glow)
		_charge_drop = Sprite2D.new()
		add_child(_charge_drop)
	var col: Color = Game.tear_color
	var at: Vector2 = Vector2(0, -SHOT_HEIGHT) + _charge_dir * 12.0
	_charge_drop.texture = Art.tear(col)
	_charge_drop.visible = true
	_charge_drop.position = at
	_charge_drop.scale = Vector2.ONE * (0.3 + (CHARGE_SIZE + 0.1) * f)
	_charge_drop.modulate.a = 0.6 + 0.4 * f
	_charge_glow.visible = f >= CHARGE_MIN
	_charge_glow.position = at
	var pulse: float = 0.0
	if f >= 1.0:
		pulse = (sin(Time.get_ticks_msec() * 0.02) * 0.5 + 0.5) * (0.1 if Settings.reduce_flashes else 0.4)
	_charge_glow.scale = Vector2.ONE * (0.3 + 0.4 * f + pulse * 0.3)
	_charge_glow.modulate = Color(col.r, col.g, col.b, 0.3 + 0.4 * f + pulse)


func fire_in_direction(dir: Vector2, damage_mult: float = 1.0, size_mult: float = 1.0, speed_mult: float = 1.0,
		extra_mods: Array = []) -> void:
	var base_vel: Vector2 = velocity * stats.velocity_inheritance
	var count: int = 1 + Game.extra_shots()
	var head_pos: Vector2 = global_position + Vector2(0, -SHOT_HEIGHT) + dir * 8.0
	if count == 1:
		var side: Vector2 = dir.orthogonal() * (4.0 if _shot_alternate else -4.0)
		_shot_alternate = not _shot_alternate
		_fire_one(head_pos + side, dir, base_vel, damage_mult, size_mult, speed_mult, extra_mods)
	elif count == 2:
		for s: float in [-5.0, 5.0]:
			_fire_one(head_pos + dir.orthogonal() * s, dir, base_vel, damage_mult, size_mult, speed_mult, extra_mods)
	else:
		var spread: float = deg_to_rad(9.0)
		for i: int in count:
			var ang: float = (i - (count - 1) * 0.5) * spread
			_fire_one(head_pos, dir.rotated(ang), base_vel, damage_mult, size_mult, speed_mult, extra_mods)
	# Disparos extra en otras direcciones (Ojo en la nuca, Rosa de los vientos).
	if Game.has_flag(&"rear_shot") or Game.has_flag(&"four_way"):
		_fire_one(head_pos - dir * 16.0, -dir, base_vel, damage_mult, size_mult, speed_mult, extra_mods)
	if Game.has_flag(&"four_way"):
		for side: Vector2 in [dir.orthogonal(), -dir.orthogonal()]:
			_fire_one(head_pos - dir * 8.0 + side * 8.0, side, base_vel, damage_mult, size_mult, speed_mult, extra_mods)
	_shot_squash = 1.0
	Audio.play(&"shoot", -10.0, randf_range(0.95, 1.05))


func _fire_one(origin: Vector2, dir: Vector2, base_vel: Vector2, damage_mult: float = 1.0, size_mult: float = 1.0,
		speed_mult: float = 1.0, extra_mods: Array = []) -> void:
	var size: float = minf(stats.shot_size * size_mult, 3.0)
	var start: Vector2 = shot_origin_inside_room(origin, size)
	base_vel = inherited_velocity_off_wall(start - origin, base_vel)
	var mods: Array = shot_mods.duplicate()
	mods.append_array(extra_mods)
	pool.fire(start, dir * stats.shot_speed * speed_mult + base_vel, stats.damage * damage_mult, stats.shot_range, size, mods)


## Las lágrimas salen a la altura de la cabeza (SHOT_HEIGHT por encima de los pies). Pegado
## a un muro, sobre todo al de arriba, ese punto cae dentro de la pared y la lágrima se rompía
## nada más salir. Se mete el origen en el interior de la sala, con margen para su radio.
static func shot_origin_inside_room(origin: Vector2, shot_size: float = 1.0) -> Vector2:
	var room_px: Vector2 = Vector2(Tiles.ROOM_PX)
	var room_origin: Vector2 = (origin / room_px).floor() * room_px
	var inner: Rect2 = Tiles.inner_rect().grow(-(SHOT_MARGIN * maxf(shot_size, 1.0) + 2.0))
	var local: Vector2 = origin - room_origin
	return room_origin + local.clamp(inner.position, inner.end)


## Si el origen se ha sacado de un muro (`pushed` != 0), la velocidad heredada del jugador que
## empuja contra ese muro metería la lágrima en él en el primer fotograma: se quita ese componente.
static func inherited_velocity_off_wall(pushed: Vector2, base_vel: Vector2) -> Vector2:
	if pushed.x != 0.0 and signf(base_vel.x) == -signf(pushed.x):
		base_vel.x = 0.0
	if pushed.y != 0.0 and signf(base_vel.y) == -signf(pushed.y):
		base_vel.y = 0.0
	return base_vel


## Recalcula lo que depende de los objetos: modificadores, vuelo y familiares.
func _on_build_changed() -> void:
	shot_mods.clear()
	for effect: StringName in Game.shot_effects():
		var m: ShotModifier = ShotModifier.create(effect)
		if m != null:
			shot_mods.append(m)
	collision_mask = Layers.PLAYER_BODY_MASK & ~Layers.PIT if Game.has_flag(&"flying") else Layers.PLAYER_BODY_MASK
	_sync_familiars()


func _sync_familiars() -> void:
	var wanted: Array[StringName] = Game.familiars()
	for f: Node2D in _familiars:
		if is_instance_valid(f):
			f.queue_free()
	_familiars.clear()
	var world: Node = get_parent()
	if world == null:
		return
	var index: int = 0
	for kind: StringName in wanted:
		var fam: Familiar = Familiar.new()
		fam.kind = kind
		fam.player = self
		fam.index = index
		index += 1
		world.add_child.call_deferred(fam)
		_familiars.append(fam)


func _use_active() -> void:
	if not Game.active_ready():
		if Game.active_item != null:
			Audio.play(&"menu_move", -8.0, 0.6)
		return
	if ActiveItems.use(Game.active_item, self):
		Game.consume_active()


## Bebe el primer reactivo que se lleve (acción use_consumable).
func use_reagent() -> void:
	if Game.reagents.is_empty():
		Audio.play(&"menu_move", -10.0, 0.6)
		return
	Game.use_reagent(self)


## Escudo temporal (objeto activo): invulnerable mientras dure.
func grant_shield(seconds: float) -> void:
	_shield_left = seconds
	if _shield_sprite == null:
		_shield_sprite = Sprite2D.new()
		_shield_sprite.texture = Art.tex(&"glow")
		_shield_sprite.modulate = Color(0.6, 0.9, 1.0, 0.45)
		_shield_sprite.position = Vector2(0, -16)
		var mat: CanvasItemMaterial = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_shield_sprite.material = mat
		add_child(_shield_sprite)
	_shield_sprite.visible = true


func _on_enemy_died(_enemy: Node2D, _pos: Vector2) -> void:
	if Game.has_flag(&"heal_on_kill") and stats.halves < stats.max_halves and randf() < 0.08:
		heal(1)
		Fx.float_text(global_position + Vector2(0, -44), "+", Color("ff6070"))


## 4 direcciones por defecto; 8 si está activado en Game.
func _snap_aim(aim: Vector2) -> Vector2:
	return snap_aim(aim, Game.eight_direction_shooting)


## Ajusta una dirección de disparo (teclado, mando o stick táctil) a 4 u 8 direcciones.
static func snap_aim(aim: Vector2, eight: bool) -> Vector2:
	if eight:
		var angle: float = snappedf(aim.angle(), PI / 4.0)
		return Vector2.from_angle(angle)
	if absf(aim.x) >= absf(aim.y):
		return Vector2(signf(aim.x), 0.0)
	return Vector2(0.0, signf(aim.y))


func _animate(delta: float) -> void:
	var moving: bool = velocity.length_squared() > 400.0
	# Cabeza: abajo / lado / arriba según hacia dónde mira.
	var head_dir: int = 0
	if absf(_look.x) > absf(_look.y) + 0.01:
		head_dir = 1
	elif _look.y < 0.0:
		head_dir = 2
	_blink_timer -= delta
	var blinking: bool = _blink_timer < 0.12 or _shot_squash > 0.6
	if _blink_timer < 0.0:
		_blink_timer = randf_range(2.0, 4.5)
	var head_id: String = "%s_head_%d" % [_art, head_dir]
	if blinking and head_dir != 2:
		head_id += "_blink"
	head.texture = Art.tex(StringName(head_id))
	head.flip_h = head_dir == 1 and _look.x < 0.0
	# Cuerpo: de perfil si se mueve en horizontal; pasos alternos al andar.
	var side: bool = moving and absf(velocity.x) > absf(velocity.y)
	var frame: int = 0
	if moving:
		_bob_time += delta * 10.0
		frame = 1 + (int(_bob_time) % 2)
	body.texture = Art.tex(StringName("%s_body_%s%d" % [_art, "side_" if side else "", frame]))
	body.flip_h = velocity.x < 0.0 if side else false
	var bob: float = -1.0 if moving and frame == 1 else 0.0
	body.position.y = BODY_Y
	# Disparo: la cabeza se aplasta un instante (da peso a cada lágrima).
	_shot_squash = move_toward(_shot_squash, 0.0, delta * 7.0)
	head.scale = Vector2(1.0 + 0.12 * _shot_squash, 1.0 - 0.12 * _shot_squash)
	var fly: float = 0.0
	if Game.has_flag(&"flying"):
		_hover += delta * 3.0
		fly = -6.0 + sin(_hover) * 2.0
	visual.position.y = fly
	head.position.y = HEAD_Y + bob + 2.0 * _shot_squash
	if _invuln_left > 0.0:
		_invuln_left -= delta
		visual.visible = fmod(_invuln_left, BLINK_PERIOD * 2.0) > BLINK_PERIOD
		visual.modulate = Color(1.0, 0.55, 0.55) if _invuln_left > INVULN_TIME - 0.25 else Color.WHITE
		if _invuln_left <= 0.0:
			visual.visible = true
			visual.modulate = Color.WHITE


## Daño en medios corazones desde una posición de origen (para el retroceso). `source` dice
## quién lo hace (EnemyData, Enemy, Boss o un peligro como &"spikes"): es la causa de la muerte
## del resumen final (ver RunSummary).
func hurt(halves: int, from: Vector2, source: Variant = null) -> void:
	if _invuln_left > 0.0 or _shield_left > 0.0 or Game.god_mode or stats.is_dead():
		return
	if Game.has_flag(&"block_chance") and randf() < 0.15 + stats.luck * 0.02:
		_invuln_left = 0.5
		Fx.flash(global_position + Vector2(0, -16), Color(1.0, 0.8, 0.3), 50.0, 0.25)
		Fx.float_text(global_position + Vector2(0, -44), tr("FLOAT_BLOCK"), Color("f0c548"))
		return
	var dealt: int = stats.take_damage(halves)
	if dealt <= 0:
		return
	_invuln_left = INVULN_TIME
	Game.last_hit = RunSummary.cause_from(source, get_tree())
	var away: Vector2 = (global_position - from).normalized()
	if away.length_squared() < 0.01:
		away = Vector2.DOWN
	_knockback = away * KNOCKBACK
	Audio.play(&"hurt", -6.0, randf_range(0.95, 1.05))
	Fx.burst(global_position + Vector2(0, -16), Color("e0404f"), 10, 90.0, 2.0, 0.4, 40.0)
	if Game.has_flag(&"thorns") and pool != null:
		for i: int in 8:
			_fire_one(global_position + Vector2(0, -SHOT_HEIGHT), Vector2.from_angle(TAU * i / 8.0), Vector2.ZERO)
	# Temblor y micro pausa según el daño: medio corazón se nota; uno entero, más.
	Events.camera_shake_requested.emit(2.5 + 1.5 * dealt)
	Fx.hit_stop(HURT_STOP + 0.02 * (dealt - 1))
	Events.player_damaged.emit(dealt)
	Events.player_health_changed.emit(stats.halves, stats.max_halves)
	if stats.is_dead():
		if _try_revive():
			return
		die()


## Pluma de fénix: la primera muerte de la partida revive con un corazón y se consume.
func _try_revive() -> bool:
	if not Game.has_flag(&"second_life") or Game.revive_used:
		return false
	Game.revive_used = true
	stats.heal(2)
	_invuln_left = 2.0
	Fx.flash(global_position + Vector2(0, -16), Color(1.0, 0.6, 0.2), 160.0, 0.6)
	Fx.burst(global_position + Vector2(0, -16), Color("ffb03a"), 30, 160.0, 3.0, 0.8, -60.0)
	Fx.float_text(global_position + Vector2(0, -44), tr("FLOAT_REVIVE"), Color("ffb03a"))
	Audio.play(&"item", -2.0, 0.7)
	Events.player_health_changed.emit(stats.halves, stats.max_halves)
	return true


func heal(halves: int) -> void:
	if stats.heal(halves) > 0:
		Events.player_health_changed.emit(stats.halves, stats.max_halves)


func die() -> void:
	set_physics_process(false)
	visual.visible = true
	visual.modulate = Color.WHITE
	visual.rotation = PI * 0.5
	visual.position = Vector2(-10, -4)
	Audio.play(&"player_die", -4.0)
	Events.player_died.emit()


func is_invulnerable() -> bool:
	return _invuln_left > 0.0 or _shield_left > 0.0
