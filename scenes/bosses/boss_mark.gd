class_name BossMark
extends Node2D
## Aviso en el suelo de un ataque de jefe: un círculo que se cierra durante `delay` segundos y,
## al acabar, suelta un anillo de disparos (RING) o una llama (FIRE) en ese punto. Si el jefe
## muere antes, el aviso se apaga sin disparar.

enum Kind { RING, FIRE }

var kind: Kind = Kind.RING
var delay: float = 0.7
var radius: float = 14.0
var color: Color = Color("d8c040")
var boss: Boss
## RING: número de disparos, velocidad y giro inicial.
var count: int = 6
var speed: float = 110.0
var offset: float = 0.0
## FIRE: duración y tinte de la llama.
var fire_lifetime: float = 1.6
var fire_tint: Color = Color.WHITE

var _t: float = 0.0


func _ready() -> void:
	z_index = -2


func _physics_process(delta: float) -> void:
	if boss == null or not is_instance_valid(boss) or boss._dying:
		queue_free()
		return
	_t += delta
	queue_redraw()
	if _t >= delay:
		_trigger()


func _draw() -> void:
	var k: float = clampf(_t / delay, 0.0, 1.0)
	var calm: bool = Settings.reduce_flashes
	draw_circle(Vector2.ZERO, radius, Color(color, 0.12 + (0.0 if calm else k * 0.15)))
	draw_arc(Vector2.ZERO, radius * (1.0 - k) + 2.0, 0.0, TAU, 20, Color(color, 0.8), 1.0)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, Color(Color("140e1a"), 0.6), 1.0)


func _trigger() -> void:
	match kind:
		Kind.RING:
			var pool: ProjectilePool = get_tree().get_first_node_in_group(&"enemy_shots") as ProjectilePool
			if pool != null:
				for i: int in count:
					var dir: Vector2 = Vector2.from_angle(offset + TAU * i / count)
					pool.fire(global_position + dir * 4.0, dir * speed, Difficulty.shot_damage(boss.floor_number), 600.0, 1.3)
			Fx.burst(global_position, color, 8, 80.0, 2.0, 0.35, -30.0)
			Audio.play(&"enemy_shoot", -14.0, 1.3)
		Kind.FIRE:
			var fire: FireHazard = FireHazard.new()
			fire.lifetime = fire_lifetime
			fire.tint = fire_tint
			get_parent().add_child(fire)
			fire.global_position = global_position
	queue_free()


## Crea un aviso del jefe `owner_boss` en `world_pos` (en la misma capa que el jefe).
static func place(owner_boss: Boss, world_pos: Vector2, mark_kind: Kind = Kind.RING) -> BossMark:
	var m: BossMark = BossMark.new()
	m.boss = owner_boss
	m.kind = mark_kind
	owner_boss.get_parent().add_child(m)
	m.global_position = world_pos
	return m
