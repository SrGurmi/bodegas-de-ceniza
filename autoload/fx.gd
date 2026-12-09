extends Node
## Efectos visuales efímeros: salpicaduras, ráfagas de partículas, manchas en el suelo,
## destellos y explosiones. Los emisores se reutilizan en anillo (sin instanciar por golpe).

const POOL_SIZE: int = 32
const MAX_STAINS: int = 40

var _emitters: Array[CPUParticles2D] = []
var _next: int = 0
var enabled: bool = true
## Opción de accesibilidad: destellos más tenues, pequeños y sin mezcla aditiva.
var reduce_flashes: bool = false
## En móvil (iOS, Android) las ráfagas llevan la mitad de partículas y quedan menos manchas:
## las CPUParticles2D gastan CPU y batería. En escritorio no cambia nada.
var amount_scale: float = 0.5 if OS.has_feature("mobile") else 1.0
var max_stains: int = 20 if OS.has_feature("mobile") else MAX_STAINS


func _ready() -> void:
	for i: int in POOL_SIZE:
		var p: CPUParticles2D = CPUParticles2D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.z_index = 20
		p.texture = Art.tex(&"pixel")
		p.local_coords = false
		add_child(p)
		_emitters.append(p)


func _emitter() -> CPUParticles2D:
	var p: CPUParticles2D = _emitters[_next]
	_next = (_next + 1) % POOL_SIZE
	return p


## Partículas de una ráfaga tras aplicar la escala de la plataforma; nunca menos de una.
static func scaled_amount(amount: int, scale: float) -> int:
	return maxi(1, roundi(amount * scale))


## Ráfaga genérica. `up` > 0 la lanza hacia arriba y la deja caer (gotas, escombros).
func burst(pos: Vector2, color: Color, amount: int, speed: float, size: float = 2.0, life: float = 0.45, up: float = 0.0) -> void:
	if not enabled:
		return
	var p: CPUParticles2D = _emitter()
	p.emitting = false
	p.global_position = pos
	p.amount = scaled_amount(amount, amount_scale)
	p.lifetime = life
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, up * 4.0)
	p.damping_min = speed * 0.8
	p.damping_max = speed * 1.6
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.3
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(Canvas.lighter(color, 0.2), 1.0))
	ramp.set_color(1, Color(Canvas.darker(color, 0.2), 0.0))
	p.color_ramp = ramp
	p.restart()


## Impacto de un proyectil.
func splash(pos: Vector2, color: Color, strength: float = 1.0) -> void:
	burst(pos, color, int(7 * strength), 70.0 * strength, 2.0, 0.3, 40.0)


## Muerte de un enemigo: ráfaga de su color + mancha persistente en el suelo de la sala.
func death(pos: Vector2, color: Color, big: bool = false) -> void:
	burst(pos + Vector2(0, -8), color, 22 if big else 14, 140.0 if big else 100.0, 2.5, 0.55, 60.0)
	burst(pos + Vector2(0, -8), Color(1, 1, 1, 0.9), 6, 60.0, 1.5, 0.25)
	stain(pos, color, 1.4 if big else 1.0)


## Polvo al andar o aterrizar.
func dust(pos: Vector2, amount: int = 4) -> void:
	burst(pos, Color(0.85, 0.8, 0.75, 0.7), amount, 35.0, 2.0, 0.35, -10.0)


## Mancha en el suelo (charco de esencia, sangre de limo...). Se queda en la sala actual.
func stain(pos: Vector2, color: Color, scale_mult: float = 1.0) -> void:
	if not enabled:
		return
	var holder: Node2D = get_tree().get_first_node_in_group(&"room_decals") as Node2D
	if holder == null:
		return
	if holder.get_child_count() > max_stains:
		holder.get_child(0).queue_free()
	var s: Sprite2D = Sprite2D.new()
	s.texture = Art.tex(&"stain")
	s.modulate = Color(color.r * 0.8, color.g * 0.8, color.b * 0.8, 0.55)
	s.rotation = randf() * TAU
	s.scale = Vector2.ONE * scale_mult * randf_range(0.8, 1.2)
	holder.add_child(s)
	s.global_position = pos


## Destello circular que crece y se desvanece (explosiones, aparición de objetos).
func flash(pos: Vector2, color: Color, radius: float, time: float = 0.25) -> void:
	if not enabled:
		return
	var s: Sprite2D = Sprite2D.new()
	s.texture = Art.tex(&"glow")
	s.modulate = color
	s.z_index = 21
	if reduce_flashes:
		s.modulate.a *= 0.3
		radius *= 0.6
	else:
		var mat: CanvasItemMaterial = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = mat
	add_child(s)
	s.global_position = pos
	s.scale = Vector2.ONE * (radius / 32.0) * 0.3
	var tw: Tween = s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2.ONE * (radius / 32.0), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(s, "modulate:a", 0.0, time)
	tw.chain().tween_callback(s.queue_free)


func explosion(pos: Vector2, radius: float) -> void:
	flash(pos, Color(1.0, 0.75, 0.35), radius * 1.6, 0.35)
	flash(pos, Color(1.0, 1.0, 0.85), radius * 0.8, 0.15)
	burst(pos, Color("ff9a3a"), 30, 260.0, 3.0, 0.5)
	burst(pos, Color("4a4458"), 16, 180.0, 3.0, 0.7, 80.0)
	burst(pos, Color(0.6, 0.55, 0.55, 0.6), 14, 90.0, 4.0, 0.9, -20.0)
	stain(pos, Color(0.05, 0.03, 0.03), radius / 22.0)


## Rayo quebrado entre varios puntos (relámpago encadenado).
func lightning(points: PackedVector2Array) -> void:
	if points.size() < 2:
		return
	var line: Line2D = Line2D.new()
	var jagged: PackedVector2Array = PackedVector2Array()
	for i: int in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		jagged.append(a)
		var perp: Vector2 = (b - a).orthogonal().normalized()
		for k: int in range(1, 4):
			jagged.append(a.lerp(b, k / 4.0) + perp * randf_range(-6.0, 6.0))
	jagged.append(points[points.size() - 1])
	line.points = jagged
	line.width = 2.0
	line.default_color = Color(0.75, 0.95, 1.0)
	line.z_index = 22
	var mat: CanvasItemMaterial = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	line.material = mat
	add_child(line)
	for p: Vector2 in points:
		burst(p, Color(0.7, 0.9, 1.0), 4, 60.0, 1.5, 0.2)
	var tw: Tween = line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.25)
	tw.tween_callback(line.queue_free)


## Texto flotante breve (p. ej. "+1" o el nombre de un objeto).
func float_text(pos: Vector2, text: String, color: Color = Color.WHITE) -> void:
	var l: Label = Label.new()
	l.text = text
	l.z_index = 30
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("140e1a"))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(160, 16)
	add_child(l)
	l.global_position = pos - Vector2(80, 8)
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "global_position:y", l.global_position.y - 24.0, 0.9).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.tween_callback(l.queue_free)
