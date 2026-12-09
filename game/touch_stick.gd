class_name TouchStick
extends RefCounted
## Stick virtual: nace donde se apoya el dedo y da un vector de -1..1 según lo que se aleja.
## Lógica pura (sin nodos) para poder probarla; `TouchControls` lo dibuja y pulsa las acciones.

## Fracción del radio en la que el stick no hace nada.
const DEADZONE: float = 0.2

var radius: float = 28.0
## Dedo que lo controla (-1 = suelto).
var index: int = -1
var origin: Vector2 = Vector2.ZERO
var finger: Vector2 = Vector2.ZERO
## Desplazamiento entre el dedo y la base cuando la base se tuvo que meter en pantalla.
var _shift: Vector2 = Vector2.ZERO


func is_held() -> bool:
	return index >= 0


## Apoya el dedo. `bounds` es la zona donde cabe la base dibujada (se mete dentro si hace falta).
func press(finger_index: int, pos: Vector2, bounds: Rect2) -> void:
	index = finger_index
	origin = clamp_to(pos, bounds.grow(-radius))
	# El dedo empieza en el centro aunque la base se haya movido: no arranca ya inclinado.
	_shift = origin - pos
	finger = origin


func drag(pos: Vector2) -> void:
	finger = pos + _shift


func release() -> void:
	index = -1
	finger = origin


## Vector actual (cero dentro de la zona muerta, largo máximo 1).
func vector() -> Vector2:
	return vector_for(origin, finger, radius, DEADZONE) if is_held() else Vector2.ZERO


## Posición del pomo, siempre dentro del radio.
func knob() -> Vector2:
	return origin + (finger - origin).limit_length(radius)


static func vector_for(from: Vector2, to: Vector2, r: float, deadzone: float) -> Vector2:
	var v: Vector2 = (to - from) / maxf(r, 1.0)
	if v.length() <= deadzone:
		return Vector2.ZERO
	return v.limit_length(1.0)


## Asistencia de apuntado: gira `dir` una fracción (`strength`) hacia el blanco más cercano que
## esté a menos de `max_angle` radianes de ella. Sin blanco en ese cono, `dir` no cambia.
static func assist(dir: Vector2, from: Vector2, targets: Array[Vector2], max_angle: float, strength: float) -> Vector2:
	if dir == Vector2.ZERO:
		return dir
	var best: Vector2 = Vector2.ZERO
	var best_dist: float = INF
	for t: Vector2 in targets:
		var to: Vector2 = t - from
		var dist: float = to.length()
		if dist < 1.0 or dist >= best_dist or absf(dir.angle_to(to)) > max_angle:
			continue
		best = to
		best_dist = dist
	if best == Vector2.ZERO:
		return dir
	return dir.normalized().rotated(dir.angle_to(best) * strength)


static func clamp_to(pos: Vector2, area: Rect2) -> Vector2:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return pos
	return pos.clamp(area.position, area.end)
