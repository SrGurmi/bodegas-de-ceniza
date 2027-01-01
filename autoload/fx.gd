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


## Micro pausa en curso y momento (ms) a partir del cual se admite la siguiente.
var _stopping: bool = false
var _next_stop_ms: int = 0
const HIT_STOP_COOLDOWN_MS: int = 120
const BOSS_STOP: float = 0.16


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
	# El golpe final a un jefe se congela un instante más.
	Events.boss_defeated.connect(func() -> void: hit_stop(BOSS_STOP))


func _emitter() -> CPUParticles2D:
	var p: CPUParticles2D = _emitters[_next]
	_next = (_next + 1) % POOL_SIZE
	return p


## Micro pausa al golpear: congela la partida `seconds` segundos de tiempo real. Pausa el árbol
## (física incluida), así que la lógica solo se retrasa: con la misma semilla la partida es la
## misma. No se encadenan (hay un respiro entre dos) y no se pisa otra pausa (menú, fin).
func hit_stop(seconds: float) -> void:
	var tree: SceneTree = get_tree()
	if not Settings.hit_stop or seconds <= 0.0 or _stopping or tree.paused or not Game.run_active:
		return
	if Time.get_ticks_msec() < _next_stop_ms:
		return
	_stopping = true
	tree.paused = true
	await tree.create_timer(seconds, true, false, true).timeout
	_stopping = false
	_next_stop_ms = Time.get_ticks_msec() + HIT_STOP_COOLDOWN_MS
	# Si entretanto ha acabado la partida, la pausa ya es del fin de partida: no se quita.
	if tree.paused and Game.run_active:
		tree.paused = false


func is_hit_stopped() -> bool:
	return _stopping


## Partículas de una ráfaga tras aplicar la escala de la plataforma; nunca menos de una.
static func scaled_amount(amount: int, scale: float) -> int:
	return maxi(1, roundi(amount * scale))


## Ráfaga genérica. `up` > 0 la lanza hacia arriba y la deja caer (gotas, escombros).
func burst(pos: Vector2, color: Color, amount: int, speed: float, size: float = 2.0, life: float = 0.45, up: float = 0.0) -> void:
	var p: CPUParticles2D = _prepare(pos, color, amount, speed, size, life, up)
	if p != null:
		p.restart()


## Deja listo un emisor del anillo con los valores de una ráfaga (sin lanzarla). Restablece
## también lo que cambian las ráfagas especiales (giro, textura), porque los emisores se reutilizan.
func _prepare(pos: Vector2, color: Color, amount: int, speed: float, size: float, life: float, up: float) -> CPUParticles2D:
	if not enabled:
		return null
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
	p.angle_min = 0.0
	p.angle_max = 0.0
	p.angular_velocity_min = 0.0
	p.angular_velocity_max = 0.0
	p.texture = Art.tex(&"pixel")
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(Canvas.lighter(color, 0.2), 1.0))
	ramp.set_color(1, Color(Canvas.darker(color, 0.2), 0.0))
	p.color_ramp = ramp
	return p


## Esquirlas: trozos alargados que giran, saltan y caen (vidrio, piedra, madera).
func shards(pos: Vector2, color: Color, amount: int, speed: float, size: float = 2.5) -> void:
	var p: CPUParticles2D = _prepare(pos, color, amount, speed, size, 0.6, 90.0)
	if p == null:
		return
	p.damping_min = speed * 0.5
	p.damping_max = speed * 0.9
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.texture = Art.tex(&"shard")
	# La textura ya mide 3x2: se escala menos que un píxel suelto.
	p.scale_amount_min = size * 0.35
	p.scale_amount_max = size * 0.7
	# Las esquirlas no se desvanecen hasta el final: se ven caer enteras.
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(Canvas.lighter(color, 0.25), 1.0))
	ramp.set_color(1, Color(Canvas.darker(color, 0.25), 0.0))
	ramp.add_point(0.7, Color(color, 1.0))
	p.color_ramp = ramp
	p.restart()


## Humo: bocanadas blandas que suben despacio y se deshacen.
func smoke(pos: Vector2, color: Color, amount: int, size: float = 2.5, life: float = 0.9) -> void:
	var p: CPUParticles2D = _prepare(pos, color, amount, 40.0, size, life, -18.0)
	if p == null:
		return
	p.damping_min = 30.0
	p.damping_max = 60.0
	p.texture = Art.tex(&"soft_dot")
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(Canvas.lighter(color, 0.1), 0.8))
	ramp.set_color(1, Color(Canvas.darker(color, 0.3), 0.0))
	p.color_ramp = ramp
	p.restart()


## Impacto de un proyectil: gotitas y un pequeño anillo del color de la lágrima.
func splash(pos: Vector2, color: Color, strength: float = 1.0) -> void:
	burst(pos, color, int(7 * strength), 70.0 * strength, 2.0, 0.3, 40.0)
	if strength >= 1.0:
		splat_ring(pos, color, 9.0 * strength)


## Anillo breve que se abre donde revienta una lágrima. Con "reducir destellos" no se dibuja.
func splat_ring(pos: Vector2, color: Color, radius: float) -> void:
	if not enabled or reduce_flashes:
		return
	var s: Sprite2D = Sprite2D.new()
	s.texture = Art.tex(&"splat_ring")
	s.modulate = Color(Canvas.lighter(color, 0.3), 0.9)
	s.z_index = 20
	add_child(s)
	s.global_position = pos
	s.scale = Vector2.ONE * (radius / 8.0) * 0.4
	var tw: Tween = s.create_tween().set_parallel(true)
	tw.tween_property(s, "scale", Vector2.ONE * (radius / 8.0), 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(s.queue_free)


## Restos de un enemigo al morir, según de qué está hecho (ver `remains_for`).
enum Remains { DROPS, SHARDS, SMOKE }
const REMAINS: Dictionary = {
	"retorta": Remains.SHARDS, "alambique": Remains.SHARDS, "lapida": Remains.SHARDS,
	"crisol": Remains.SHARDS, "carnero": Remains.SHARDS,
	"sudario": Remains.SMOKE, "chispa": Remains.SMOKE, "escoria": Remains.SMOKE, "gusano": Remains.SMOKE,
}


static func remains_for(sprite_id: String) -> Remains:
	return REMAINS.get(sprite_id, Remains.DROPS)


## Muerte de un enemigo: ráfaga de su color + mancha persistente en el suelo de la sala.
## Los de vidrio, piedra o corcho saltan en esquirlas; los de ceniza o espíritu se deshacen en
## humo; los de carne o líquido revientan en gotas.
func death(pos: Vector2, color: Color, big: bool = false, remains: Remains = Remains.DROPS) -> void:
	var at: Vector2 = pos + Vector2(0, -8)
	match remains:
		Remains.SHARDS:
			shards(at, color, 16 if big else 11, 170.0 if big else 130.0, 3.0 if big else 2.5)
			burst(at, Color(0.85, 0.8, 0.75, 0.7), 6, 50.0, 2.0, 0.35, -10.0)
			stain(pos, Canvas.darker(color, 0.4), 0.7 if big else 0.5)
		Remains.SMOKE:
			smoke(at, Color(0.45, 0.42, 0.5).lerp(color, 0.35), 12 if big else 8, 3.5 if big else 2.8)
			burst(at, color, 10 if big else 7, 90.0, 1.5, 0.4, -30.0)
		_:
			burst(at, color, 22 if big else 14, 140.0 if big else 100.0, 2.5, 0.55, 60.0)
			stain(pos, color, 1.4 if big else 1.0)
	burst(at, Color(1, 1, 1, 0.9), 6, 60.0, 1.5, 0.25)
	flash(at, Color(1.0, 0.95, 0.85, 0.7), 26.0 if big else 18.0, 0.12)


## Una roca, barril, caja o cristal que se rompe: astillas o piedras según el estilo del tema.
func debris(pos: Vector2, color: Color, style: String) -> void:
	match style:
		"barrel", "crate":
			shards(pos, Color("9a6438") if style == "barrel" else color, 14, 160.0, 3.0)
			burst(pos, Color("4f4857"), 4, 120.0, 2.0, 0.5, 60.0)
		"crystal":
			shards(pos, color, 16, 180.0, 2.5)
			flash(pos, Canvas.lighter(color, 0.4), 30.0, 0.15)
		_:
			shards(pos, color, 12, 150.0, 3.5)
			burst(pos, color, 8, 110.0, 2.5, 0.5, 60.0)
	smoke(pos, Color(0.7, 0.65, 0.6), 6, 3.0, 0.7)
	stain(pos, Color(0.1, 0.08, 0.08), 0.9)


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
