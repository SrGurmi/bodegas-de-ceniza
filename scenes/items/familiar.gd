class_name Familiar
extends Area2D
## Familiar de Nix. "orbital": gira alrededor, bloquea disparos enemigos y daña al contacto.
## "shooter": sigue a Nix y dispara lágrimas pequeñas hacia donde ella apunta.

const ORBIT_RADIUS: float = 34.0
const ORBIT_SPEED: float = 3.2
const CONTACT_DAMAGE: float = 3.0
const SHOOT_INTERVAL: float = 0.75

var kind: StringName = &"orbital"
var player: Player
var index: int = 0

var _angle: float = 0.0
var _cooldown: float = 0.0
var _hit_cooldown: float = 0.0
var _t: float = 0.0
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group(&"familiars")
	_sprite = Sprite2D.new()
	_sprite.texture = Art.tex(StringName("familiar_" + String(kind)))
	add_child(_sprite)
	var shadow: Sprite2D = Sprite2D.new()
	shadow.texture = Art.tex(&"shadow_s")
	shadow.position = Vector2(0, 14)
	shadow.z_index = -1
	add_child(shadow)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 8.0
	shape.shape = circle
	add_child(shape)
	collision_layer = 0
	collision_mask = (Layers.ENEMY_PROJECTILE | Layers.ENEMY) if kind == &"orbital" else 0
	monitoring = kind == &"orbital"
	_angle = index * PI
	if player != null:
		global_position = player.global_position


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		queue_free()
		return
	_t += delta
	if kind == &"orbital":
		_angle += ORBIT_SPEED * delta
		global_position = player.global_position + Vector2(0, -14) + Vector2.from_angle(_angle) * ORBIT_RADIUS
		_hit_cooldown -= delta
		for area: Area2D in get_overlapping_areas():
			if area is Projectile and (area as Projectile).active and not (area as Projectile).from_player:
				(area as Projectile).release()
				Fx.splash(global_position, Color("e0404f"), 0.7)
		if _hit_cooldown <= 0.0:
			for body: Node2D in get_overlapping_bodies():
				if body is Enemy:
					(body as Enemy).hurt(CONTACT_DAMAGE, (body.global_position - global_position).normalized())
					_hit_cooldown = 0.25
	else:
		var behind: Vector2 = player.global_position + Vector2(-22 - index * 14, -12)
		global_position = global_position.lerp(behind, minf(1.0, 6.0 * delta))
		_sprite.position.y = sin(_t * 4.0) * 1.5
		_cooldown -= delta
		if player.aiming != Vector2.ZERO and _cooldown <= 0.0 and player.pool != null:
			_cooldown = SHOOT_INTERVAL
			_sprite.flip_h = player.aiming.x < 0.0
			player.pool.fire(global_position + Vector2(0, -6), player.aiming * player.stats.shot_speed * 0.9,
				maxf(2.0, player.stats.damage * 0.5), player.stats.shot_range * 0.8, 0.65, [])
