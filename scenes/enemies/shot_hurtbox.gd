class_name ShotHurtbox
extends Area2D
## Zona donde las lágrimas del jugador dan a un enemigo, ajustada a su sprite.
## El cuerpo del enemigo es un círculo en los pies (para moverse y chocar con muros), pero el
## sprite se dibuja hacia arriba desde ahí, y el de los voladores aún más alto: con el círculo,
## una lágrima podía atravesar el dibujo sin dar y dar pasando por el suelo bajo el enemigo.
## Las lágrimas la encuentran con `area_entered` y llaman a `on_projectile_hit`.

## Parte del sprite que cuenta: un poco menos que el dibujo, que tiene bordes transparentes.
const WIDTH_FRACTION: float = 0.8
const HEIGHT_FRACTION: float = 0.85

var target: Node2D
var _shape: CollisionShape2D
var _feet_y: float = 0.0


func _init() -> void:
	collision_layer = Layers.ENEMY
	collision_mask = 0
	monitoring = false
	monitorable = true
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)


## Rectángulo para un sprite de `sprite_size` cuyos pies están en `feet_y` (coordenadas del enemigo).
func fit(sprite_size: Vector2, feet_y: float) -> void:
	(_shape.shape as RectangleShape2D).size = Vector2(sprite_size.x * WIDTH_FRACTION, sprite_size.y * HEIGHT_FRACTION)
	_shape.position = Vector2(0.0, feet_y - sprite_size.y * 0.5)
	_feet_y = feet_y


## Sigue al sprite cuando se separa de su sitio (saltos, vuelo con vaivén).
func follow(sprite: Node2D) -> void:
	position = Vector2(0.0, sprite.position.y - _feet_y)


func rect() -> Rect2:
	var size: Vector2 = (_shape.shape as RectangleShape2D).size
	return Rect2(position + _shape.position - size * 0.5, size)


func set_enabled(enabled: bool) -> void:
	_shape.set_deferred("disabled", not enabled)


func on_projectile_hit(p: Projectile) -> void:
	if is_instance_valid(target):
		p.strike(target)
