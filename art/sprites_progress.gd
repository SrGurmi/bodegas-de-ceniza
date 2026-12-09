class_name SpritesProgress
extends RefCounted
## Arte de la progresión entre partidas: medallas de logro y candado.


## Medalla de latón con una gota de esencia. locked = apagada y en gris.
static func badge(locked: bool) -> Canvas:
	var c: Canvas = Canvas.new(20, 22)
	var ribbon: Color = Color("4a4458") if locked else Color("8f2731")
	var brass: Color = Color("5e5a74") if locked else SpritesActors.BRASS
	var gem: Color = Color("3a3346") if locked else SpritesActors.ESSENCE
	# Cintas
	c.shaded_polygon(PackedVector2Array([Vector2(4, 0), Vector2(9, 0), Vector2(11, 9), Vector2(6, 9)]), ribbon)
	c.shaded_polygon(PackedVector2Array([Vector2(11, 0), Vector2(16, 0), Vector2(14, 9), Vector2(9, 9)]), Canvas.darker(ribbon, 0.15))
	# Disco y gota
	c.shaded_ellipse(10, 14, 7.5, 7.0, brass)
	c.ellipse(10, 14, 5.0, 4.6, Canvas.darker(brass, 0.25))
	c.shaded_polygon(PackedVector2Array([Vector2(10, 9), Vector2(13, 14), Vector2(12, 17), Vector2(8, 17), Vector2(7, 14)]), gem)
	if not locked:
		c.px(9, 12, Color.WHITE)
	c.outline()
	return c


## Candado pequeño para lo que aún no se ha ganado.
static func padlock() -> Canvas:
	var c: Canvas = Canvas.new(12, 14)
	var metal: Color = Color("8a86a0")
	c.rect(3, 1, 6, 1, metal)
	c.vline(2, 2, 6, metal)
	c.vline(9, 2, 6, metal)
	c.shaded_box(1, 6, 10, 7, Color("c8a048"), 1)
	c.px(5, 8, Color("3a2a26"))
	c.px(6, 8, Color("3a2a26"))
	c.vline(5, 9, 10, Color("3a2a26"))
	c.outline()
	return c
