class_name SpritesTouch
extends RefCounted
## Controles táctiles: base y pomo de los sticks y marco de los botones (piedra y latón,
## como los paneles de los menús). Se tiñen con `modulate` para la opacidad.

const STONE: Color = Color("5e5a74")
const BRASS: Color = Color("c8a048")
const ESSENCE: Color = Color("7ee08a")


## Aro de piedra de radio `r` con el interior oscuro y translúcido.
static func stick_base(r: int) -> Canvas:
	var size: int = r * 2 + 4
	var c: Canvas = Canvas.new(size, size)
	var center: float = size * 0.5
	# Anillos por distancia al centro; el interior queda translúcido (no se mezcla con nada).
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(x + 0.5 - center, y + 0.5 - center).length()
			if d > r + 1.0:
				continue
			var col: Color = Color(0.06, 0.04, 0.09, 0.45)
			if d > r or (d > r - 3.0 and d <= r - 2.0):
				col = Canvas.OUTLINE
			elif d > r - 2.0:
				col = STONE if y > center else Color("8a86a0")
			c.img.set_pixel(x, y, col)
	# Muescas de latón en las cuatro direcciones.
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var p: Vector2 = Vector2(center, center) + d * (r - 1.0)
		c.rect(int(p.x) - 1, int(p.y) - 1, 2, 2, BRASS)
	return c


## Pomo: gota de esencia sombreada.
static func stick_knob(r: int) -> Canvas:
	var size: int = r * 2 + 4
	var c: Canvas = Canvas.new(size, size)
	c.shaded_ellipse(size * 0.5, size * 0.5, r, r, ESSENCE, true)
	c.outline()
	return c


## Botón cuadrado de `s` px con marco de piedra; `icon` se dibuja encima aparte.
static func button(s: int) -> Canvas:
	var c: Canvas = Canvas.new(s, s)
	c.rect(0, 0, s, s, Canvas.OUTLINE)
	c.rect(1, 1, s - 2, s - 2, STONE)
	c.rect(1, 1, s - 2, 1, Color("8a86a0"))
	c.rect(1, s - 2, s - 2, 1, Color("25222f"))
	c.rect(3, 3, s - 6, s - 6, Canvas.OUTLINE)
	c.rect(4, 4, s - 8, s - 8, Color(0.06, 0.04, 0.09, 0.85))
	for p: Vector2i in [Vector2i(1, 1), Vector2i(s - 3, 1), Vector2i(1, s - 3), Vector2i(s - 3, s - 3)]:
		c.rect(p.x, p.y, 2, 2, BRASS)
	return c


## Icono de pausa (dos barras) de 12x12.
static func pause_icon() -> Canvas:
	var c: Canvas = Canvas.new(12, 12)
	c.rect(2, 1, 3, 10, Color("f4ecdf"))
	c.rect(7, 1, 3, 10, Color("f4ecdf"))
	c.outline()
	return c
