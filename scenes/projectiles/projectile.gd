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
## Estado propio de esta lágrima para los modificadores (rebotes, fase de onda...).
var data: Dictionary = {}
## Color base de la lágrima (para salpicaduras y esquirlas).
var sprite_color: Color = SpritesActors.ESSENCE
## Quién disparó (EnemyData en los disparos enemigos), para la causa de la muerte del resumen.
var source: Variant = null

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow
@onready var shape: CollisionShape2D = $Shape


func _ready() -> void:
	shadow.texture = Art.tex(&"shadow_s")
	shadow.modulate.a = 0.7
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
	data = {}
	source = null
	active = true
	visible = true
	scale = Vector2.ONE * size
	sprite.modulate = Color.WHITE
	sprite.position = Vector2.ZERO
	if player_shot:
		collision_layer = Layers.PLAYER_PROJECTILE
		collision_mask = Layers.PLAYER_SHOT_MASK
		tint(Game.tear_color)
	else:
		collision_layer = Layers.ENEMY_PROJECTILE
		collision_mask = Layers.ENEMY_SHOT_MASK
		sprite_color = Color("e0404f")
		sprite.texture = Art.tex(&"enemy_shot_marked" if Settings.colorblind else &"enemy_shot")
	z_index = 2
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
	# Al final del recorrido la lágrima cae: baja hacia su sombra.
	var fall: float = clampf(1.0 - distance_left / 50.0, 0.0, 1.0) if from_player else 0.0
	sprite.position.y = fall * 12.0
	shadow.scale = Vector2.ONE * (0.7 + fall * 0.3)
	if distance_left <= 0.0:
		expire()


func _on_body_entered(body: Node2D) -> void:
	if not active:
		return
	# Los enemigos con ShotHurtbox reciben las lágrimas por esa zona (ajustada al sprite), no
	# por el círculo de los pies.
	if from_player and body.get("shot_hurtbox") != null:
		return
	strike(body)


## Impacto contra un cuerpo: daña si es un objetivo válido y aplica los modificadores.
func strike(body: Node2D) -> void:
	if not active:
		return
	if body.has_method("hurt"):
		if from_player and body.is_in_group(&"enemies"):
			body.hurt(damage, velocity.normalized())
		elif not from_player and body.is_in_group(&"player"):
			body.hurt(maxi(1, int(damage)), global_position, source)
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
		Fx.splash(global_position + Vector2(0, sprite.position.y), _splash_color(), 1.0)
		release()


func expire() -> void:
	for mod: Variant in mods:
		mod.on_expire(self)
	if active:
		Fx.splash(global_position + Vector2(0, sprite.position.y), _splash_color(), 0.7)
	release()


func _splash_color() -> Color:
	return sprite_color


## Cambia el color de la lágrima (textura sombreada generada para ese color).
func tint(color: Color) -> void:
	sprite_color = color
	sprite.texture = Art.tear(color)


## Rebota contra un muro, una roca o una puerta (para el modificador de rebote).
func reflect_off(target: Node2D) -> void:
	var n: Vector2 = Vector2.ZERO
	if target is TileMapLayer:
		var tl: TileMapLayer = target
		var probe: Vector2 = global_position + velocity.normalized() * 6.0
		var cell: Vector2i = tl.local_to_map(tl.to_local(probe))
		var center: Vector2 = tl.to_global(tl.map_to_local(cell))
		var d: Vector2 = global_position - center
		n = Vector2(signf(d.x), 0.0) if absf(d.x) > absf(d.y) else Vector2(0.0, signf(d.y))
	elif target.get_parent() is Door:
		n = -Vector2((target.get_parent() as Door).direction)
	else:
		var room: Node2D = target.get_parent() as Node2D
		var local: Vector2 = room.to_local(global_position) if room != null else global_position
		var inner: Rect2 = Tiles.inner_rect()
		if local.x <= inner.position.x + 6.0:
			n = Vector2.RIGHT
		elif local.x >= inner.end.x - 6.0:
			n = Vector2.LEFT
		elif local.y <= inner.position.y + 6.0:
			n = Vector2.DOWN
		else:
			n = Vector2.UP
	if n == Vector2.ZERO:
		n = -velocity.normalized()
	velocity = velocity.bounce(n)
	global_position += n * 4.0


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
