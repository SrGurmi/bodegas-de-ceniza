class_name ChampionAura
extends Node2D
## Aura de un enemigo campeón: anillo a los pies, partículas con la forma de su principio
## (llamas, gotas, placas, cristales, caparazón o chispas) y su símbolo alquímico sobre la
## cabeza. Así se distingue sin depender del color. Va detrás del sprite.

const OUTLINE: Color = Color("140e1a")

var kind: StringName = &""
var color: Color = Color.WHITE
## Radio del cuerpo del enemigo y alto del sprite (para colocar el aura y el símbolo).
var body_radius: float = 10.0
var sprite_height: float = 16.0
## Vítreo: ¿está entero el caparazón?
var shell_up: bool = true

var _t: float = 0.0
var _sprite: Sprite2D


func _ready() -> void:
	_sprite = get_parent().get_node_or_null(^"Sprite") as Sprite2D
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	if _sprite != null:
		visible = _sprite.visible
		modulate.a = _sprite.modulate.a
	queue_redraw()


func _draw() -> void:
	var calm: bool = Settings.reduce_flashes
	var pulse: float = 0.0 if calm else sin(_t * 4.0) * 0.5 + 0.5
	var r: float = body_radius + 4.0
	var center_y: float = (_sprite.position.y if _sprite != null else 0.0) - sprite_height * 0.5
	# Anillo a los pies (elipse aplastada) en dos tonos.
	_ellipse(Vector2(0, 2), r + 1.0, (r + 1.0) * 0.45, Color(OUTLINE, 0.6), 3.0)
	_ellipse(Vector2(0, 2), r, r * 0.45, Color(color, 0.55 + pulse * 0.3), 1.0)
	match kind:
		Champions.AZUFRE: _draw_flames(r, center_y)
		Champions.MERCURIO: _draw_drops(r, center_y)
		Champions.PLOMO: _draw_plates(r)
		Champions.SAL: _draw_crystals(r, center_y)
		Champions.VITREO: _draw_shell(r, center_y)
		Champions.VOLATIL: _draw_sparks(r, center_y, pulse)
	_draw_glyph(Vector2(0, center_y - sprite_height * 0.5 - 9.0))


# ---------------------------------------------------------------- partículas por tipo

## Azufre: llamitas triangulares que suben y se apagan.
func _draw_flames(r: float, cy: float) -> void:
	for i: int in 4:
		var k: float = fmod(_t * 0.9 + i * 0.25, 1.0)
		var x: float = sin(i * 2.4 + _t) * r * 0.9
		var p: Vector2 = Vector2(x, cy + sprite_height * 0.4 - k * sprite_height)
		var s: float = 3.0 * (1.0 - k) + 1.0
		var tri: PackedVector2Array = [p + Vector2(0, -s * 1.6), p + Vector2(s, s * 0.6), p + Vector2(-s, s * 0.6)]
		draw_colored_polygon(tri, Color(OUTLINE, 0.7 * (1.0 - k)))
		var inner: PackedVector2Array = [p + Vector2(0, -s * 1.2), p + Vector2(s * 0.6, s * 0.4), p + Vector2(-s * 0.6, s * 0.4)]
		draw_colored_polygon(inner, Color(color, 1.0 - k))


## Mercurio: gotas que orbitan deprisa con estela.
func _draw_drops(r: float, cy: float) -> void:
	for i: int in 3:
		var a: float = _t * 5.0 + TAU * i / 3.0
		for k: int in 3:
			var aa: float = a - k * 0.25
			var p: Vector2 = Vector2(cos(aa) * (r + 2.0), cy + sin(aa) * (r + 2.0) * 0.55)
			var rad: float = 2.2 - k * 0.6
			if k == 0:
				draw_circle(p, rad + 1.0, Color(OUTLINE, 0.7))
			draw_circle(p, rad, Color(color, 1.0 - k * 0.35))


## Plomo: cuatro placas cuadradas que giran despacio alrededor de los pies.
func _draw_plates(r: float) -> void:
	for i: int in 4:
		var a: float = _t * 0.8 + TAU * i / 4.0
		var p: Vector2 = Vector2(cos(a) * (r + 1.0), 2.0 + sin(a) * (r + 1.0) * 0.45)
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), OUTLINE)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), color)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(2, 1)), Color(1, 1, 1, 0.5))


## Sal: seis cristales en rombo que flotan en anillo.
func _draw_crystals(r: float, cy: float) -> void:
	for i: int in 6:
		var a: float = _t * 0.5 + TAU * i / 6.0
		var p: Vector2 = Vector2(cos(a) * (r + 3.0), cy + sin(a) * (r + 3.0) * 0.6 + sin(_t * 3.0 + i) * 1.0)
		var d: PackedVector2Array = [p + Vector2(0, -3), p + Vector2(2, 0), p + Vector2(0, 3), p + Vector2(-2, 0)]
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -4), p + Vector2(3, 0), p + Vector2(0, 4), p + Vector2(-3, 0)]), OUTLINE)
		draw_colored_polygon(d, color)


## Vítreo: hexágono de vidrio alrededor del cuerpo; roto, solo quedan esquirlas tenues.
func _draw_shell(r: float, cy: float) -> void:
	var pts: PackedVector2Array = []
	var rr: float = r + 3.0
	for i: int in 7:
		var a: float = TAU * i / 6.0 + PI / 6.0 + _t * 0.3
		pts.append(Vector2(cos(a) * rr, cy + sin(a) * rr * 0.9))
	if shell_up:
		draw_polyline(pts, Color(OUTLINE, 0.8), 3.0)
		draw_polyline(pts, Color(color, 0.9), 1.0)
		draw_line(pts[0].lerp(pts[1], 0.3), pts[0].lerp(pts[1], 0.6), Color(1, 1, 1, 0.9), 1.0)
	else:
		for i: int in range(0, 6, 2):
			draw_line(pts[i], pts[i].lerp(pts[i + 1], 0.35), Color(color, 0.35), 1.0)


## Volátil: chispas en estrella que parpadean y un anillo que late.
func _draw_sparks(r: float, cy: float, pulse: float) -> void:
	for i: int in 4:
		var seed_t: int = int(_t * 6.0) + i * 7
		var a: float = float((seed_t * 37) % 360) * PI / 180.0
		var p: Vector2 = Vector2(cos(a) * r, cy + sin(a) * r * 0.8)
		var s: float = 3.0
		draw_line(p + Vector2(-s, 0), p + Vector2(s, 0), OUTLINE, 3.0)
		draw_line(p + Vector2(0, -s), p + Vector2(0, s), OUTLINE, 3.0)
		draw_line(p + Vector2(-s, 0), p + Vector2(s, 0), color, 1.0)
		draw_line(p + Vector2(0, -s), p + Vector2(0, s), color, 1.0)
	_ellipse(Vector2(0, cy), r + 2.0 + pulse * 2.0, (r + 2.0 + pulse * 2.0) * 0.9, Color(color, 0.35), 1.0)


# ---------------------------------------------------------------- símbolo

## Símbolo alquímico (simplificado) del principio, con contorno oscuro.
func _draw_glyph(at: Vector2) -> void:
	for pass_i: int in 2:
		var col: Color = OUTLINE if pass_i == 0 else color
		var wdt: float = 3.0 if pass_i == 0 else 1.0
		match kind:
			Champions.AZUFRE:  # triángulo sobre una cruz
				draw_polyline(PackedVector2Array([at + Vector2(0, -5), at + Vector2(3, 0), at + Vector2(-3, 0), at + Vector2(0, -5)]), col, wdt)
				draw_line(at + Vector2(0, 0), at + Vector2(0, 5), col, wdt)
				draw_line(at + Vector2(-2, 3), at + Vector2(2, 3), col, wdt)
			Champions.MERCURIO:  # cuernos, círculo y cruz
				draw_arc(at + Vector2(0, -6), 2.5, 0.0, PI, 6, col, wdt)
				draw_arc(at + Vector2(0, -1), 2.5, 0.0, TAU, 10, col, wdt)
				draw_line(at + Vector2(0, 1.5), at + Vector2(0, 6), col, wdt)
				draw_line(at + Vector2(-2, 4), at + Vector2(2, 4), col, wdt)
			Champions.PLOMO:  # hoz de Saturno: cruz con gancho
				draw_line(at + Vector2(-1, -6), at + Vector2(-1, 5), col, wdt)
				draw_line(at + Vector2(-3, -4), at + Vector2(1, -4), col, wdt)
				draw_polyline(PackedVector2Array([at + Vector2(-1, -1), at + Vector2(2, -1), at + Vector2(3, 2), at + Vector2(1, 5)]), col, wdt)
			Champions.SAL:  # círculo partido por una línea
				draw_arc(at, 4.0, 0.0, TAU, 12, col, wdt)
				draw_line(at + Vector2(-4, 0), at + Vector2(4, 0), col, wdt)
			Champions.VITREO:  # rombo con brillo
				draw_polyline(PackedVector2Array([at + Vector2(0, -5), at + Vector2(4, 0), at + Vector2(0, 5), at + Vector2(-4, 0), at + Vector2(0, -5)]), col, wdt)
				draw_line(at + Vector2(-1, -2), at + Vector2(1, 2), col, wdt)
			Champions.VOLATIL:  # triángulo hacia arriba atravesado (aire)
				draw_polyline(PackedVector2Array([at + Vector2(0, -5), at + Vector2(4, 3), at + Vector2(-4, 3), at + Vector2(0, -5)]), col, wdt)
				draw_line(at + Vector2(-5, -1), at + Vector2(5, -1), col, wdt)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, wdt: float) -> void:
	var pts: PackedVector2Array = []
	for i: int in 25:
		var a: float = TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, wdt)
