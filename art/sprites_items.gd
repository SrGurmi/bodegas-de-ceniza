class_name SpritesItems
extends RefCounted
## Recogibles, corazones e iconos de la interfaz.

const GOLD: Color = Color("f0c548")
const RED: Color = Color("e0404f")
const IRON: Color = Color("4f4857")


static func coin(big: bool) -> Canvas:
	var r: float = 7.0 if big else 5.0
	var size: int = int(r * 2) + 3
	var c: Canvas = Canvas.new(size, size)
	var m: float = size * 0.5
	c.shaded_ellipse(m, m, r, r, GOLD, true)
	c.ellipse(m, m, r - 2.5, r - 2.5, Canvas.darker(GOLD, 0.15))
	c.ellipse(m - 0.5, m - 0.5, r - 3.2, r - 3.2, GOLD)
	# Símbolo: sol alquímico (círculo con punto)
	c.px(int(m), int(m), Canvas.darker(GOLD, 0.45))
	if big:
		c.px(int(m) - 1, int(m), Canvas.darker(GOLD, 0.45))
		c.px(int(m), int(m) - 1, Canvas.darker(GOLD, 0.45))
	c.px(int(m - r * 0.5), int(m - r * 0.55), Color.WHITE)
	c.outline(Color("5a3a10"))
	return c


static func bomb(lit: bool) -> Canvas:
	var c: Canvas = Canvas.new(20, 22)
	c.shaded_ellipse(10, 13, 8, 8, Color("4a4458"), true)
	c.shaded_box(7, 3, 6, 4, Color("8a8292"), 1)
	# Mecha
	c.line(10, 3, 13, 0, Color("c8a050"))
	if lit:
		c.shaded_ellipse(14, 1, 2, 2, Color("ffb03a"), true)
		c.px(14, 0, Color.WHITE)
	# Calavera pintada
	c.ellipse(10, 13, 3, 2.6, Color("d8d0c0"))
	c.px(9, 13, Color("1a1420"))
	c.px(11, 13, Color("1a1420"))
	c.outline()
	return c


static func key() -> Canvas:
	var c: Canvas = Canvas.new(12, 22)
	c.shaded_ellipse(6, 5, 4.5, 4.5, GOLD, true)
	c.ellipse(6, 5, 1.8, 1.8, Color(0, 0, 0, 0))
	c.img.fill_rect(Rect2i(5, 4, 2, 2), Color(0, 0, 0, 0))
	c.shaded_box(5, 9, 3, 12, GOLD, 0)
	c.rect(8, 15, 3, 2, Canvas.darker(GOLD, 0.1))
	c.rect(8, 19, 2, 2, Canvas.darker(GOLD, 0.1))
	c.outline(Color("5a3a10"))
	return c


## Cofre: state "closed", "locked" (de hierro, con candado) u "open".
## `padlock` dibuja el arco del candado sobre la cerradura (modo daltonismo).
static func chest(state: String, padlock: bool = false) -> Canvas:
	var c: Canvas = Canvas.new(28, 24)
	var wood: Color = Color("9a6438") if state != "locked" else Color("8a8292")
	var band: Color = GOLD if state != "locked" else Color("5a5468")
	c.ellipse(14, 21, 12, 3, Color(0, 0, 0, 0.3))
	c.shaded_box(2, 10, 24, 12, wood, 1)
	if state == "open":
		# Tapa abierta hacia atrás e interior oscuro
		c.shaded_box(2, 2, 24, 7, Canvas.darker(wood, 0.1), 2)
		c.rect(4, 9, 20, 3, Color("1a1014"))
		c.ellipse(14, 10, 6, 1.5, Color(1.0, 0.85, 0.4, 0.5))
	else:
		c.shaded_box(2, 4, 24, 8, Canvas.lighter(wood, 0.05), 3)
		c.hline(2, 25, 11, Canvas.darker(wood, 0.45))
	for x: int in [6, 20]:
		c.vline(x, 4 if state != "open" else 10, 21, band)
		c.vline(x + 1, 4 if state != "open" else 10, 21, Canvas.darker(band, 0.25))
	if state != "open":
		c.shaded_box(11, 9, 6, 6, band, 1)
		c.rect(13, 11, 2, 3, Color("1a1420"))
	if padlock:
		c.rect(11, 3, 2, 7, Color("e8e8f0"))
		c.rect(15, 3, 2, 7, Color("e8e8f0"))
		c.rect(11, 2, 6, 2, Color("e8e8f0"))
		c.shaded_box(10, 8, 8, 8, Color("e8e8f0"), 1)
		c.rect(13, 10, 2, 4, Color("1a1420"))
	c.outline()
	return c


## Corazón recogible (lleno o medio).
static func heart_pickup(half: bool) -> Canvas:
	var c: Canvas = Canvas.new(18, 16)
	_heart_shape(c, 1, 1, 16, RED)
	if half:
		c.img.fill_rect(Rect2i(9, 0, 9, 16), Color(0, 0, 0, 0))
	c.outline()
	return c


## Corazón del marcador: kind "full", "half", "empty".
static func heart_hud(kind: String) -> Canvas:
	var c: Canvas = Canvas.new(16, 15)
	var empty_col: Color = Color("2a2030")
	if kind == "empty":
		_heart_shape(c, 1, 1, 14, empty_col, false)
	else:
		_heart_shape(c, 1, 1, 14, RED)
		if kind == "half":
			var tmp: Canvas = Canvas.new(16, 15)
			_heart_shape(tmp, 1, 1, 14, empty_col, false)
			for y: int in 15:
				for x: int in range(8, 16):
					if tmp.opaque(x, y):
						c.img.set_pixel(x, y, tmp.get_px(x, y))
	c.outline(Color("0e0810"))
	return c


static func _heart_shape(c: Canvas, x: int, y: int, size: int, col: Color, gloss: bool = true) -> void:
	var s: float = size / 14.0
	c.shaded_ellipse(x + 4.0 * s, y + 4.5 * s, 4.0 * s, 4.0 * s, col, false)
	c.shaded_ellipse(x + 10.0 * s, y + 4.5 * s, 4.0 * s, 4.0 * s, col, false)
	c.shaded_polygon(PackedVector2Array([Vector2(x, y + 5 * s), Vector2(x + 14 * s, y + 5 * s), Vector2(x + 7 * s, y + 13 * s)]), col)
	if gloss:
		c.px(x + int(2 * s) + 1, y + int(3 * s), Color.WHITE)
		c.px(x + int(2 * s) + 2, y + int(2 * s), Color.WHITE)


## Iconos pequeños del marcador (12x12).
static func hud_icon(kind: String) -> Canvas:
	var c: Canvas = Canvas.new(14, 14)
	match kind:
		"coin":
			c.shaded_ellipse(7, 7, 5, 5, GOLD, true)
			c.ellipse(7, 7, 2.5, 2.5, Canvas.darker(GOLD, 0.15))
		"bomb":
			c.shaded_ellipse(7, 8, 5, 5, Color("4a4458"), true)
			c.rect(6, 1, 3, 2, Color("8a8292"))
			c.px(9, 0, Color("ffb03a"))
		"key":
			c.shaded_ellipse(4, 4, 3, 3, GOLD, true)
			c.px(4, 4, Color(0, 0, 0, 0))
			c.line(5, 5, 11, 11, GOLD)
			c.line(6, 5, 12, 11, Canvas.darker(GOLD, 0.2))
			c.px(10, 12, GOLD)
			c.px(12, 9, GOLD)
	c.outline()
	return c


# ============================================================================ iconos de objetos

## Icono de 26x26 de un objeto: forma + dos colores.
static func item_icon(shape: String, a: Color, b: Color) -> Canvas:
	if shape == "reagent":
		return reagent_flask(a, [], true)
	var c: Canvas = Canvas.new(26, 26)
	var dark: Color = Canvas.darker(a, 0.4)
	match shape:
		"eye":
			c.shaded_ellipse(13, 13, 10, 7, Color("f4ecdf"), false)
			c.shaded_ellipse(13, 13, 5, 5, a, true)
			c.ellipse(13, 13, 2.2, 2.2, Color("140e1a"))
			c.px(11, 11, Color.WHITE)
			c.line(4, 9, 8, 6, b)
			c.line(22, 9, 18, 6, b)
		"root":
			c.shaded_ellipse(13, 10, 6, 7, a, false)
			c.line(10, 16, 6, 24, dark)
			c.line(13, 17, 13, 25, dark)
			c.line(16, 16, 20, 24, dark)
			for i: int in 4:
				c.shaded_ellipse(9 + i * 3, 3, 1.6, 3.5, b, false)
			c.rect(10, 9, 2, 2, Color("140e1a"))
			c.rect(15, 9, 2, 2, Color("140e1a"))
			c.hline(11, 15, 13, Color("140e1a"))
		"crystals":
			c.shaded_polygon(PackedVector2Array([Vector2(13, 2), Vector2(18, 9), Vector2(16, 23), Vector2(10, 23), Vector2(8, 9)]), a)
			c.shaded_polygon(PackedVector2Array([Vector2(6, 10), Vector2(9, 14), Vector2(8, 23), Vector2(3, 23), Vector2(3, 15)]), b)
			c.shaded_polygon(PackedVector2Array([Vector2(20, 11), Vector2(23, 15), Vector2(23, 23), Vector2(18, 23), Vector2(18, 15)]), b)
			c.vline(12, 6, 18, Canvas.lighter(a, 0.5))
		"boot":
			c.shaded_box(7, 3, 9, 15, a, 2)
			c.shaded_box(7, 15, 16, 8, a, 3)
			c.hline(7, 22, 22, b)
			c.hline(7, 15, 6, b)
			c.shaded_polygon(PackedVector2Array([Vector2(4, 5), Vector2(8, 7), Vector2(4, 10)]), Color("e8e8f0"))
		"lens":
			c.shaded_ellipse(11, 11, 8, 8, b, false)
			c.shaded_ellipse(11, 11, 6, 6, a, true)
			c.line(16, 16, 23, 23, Canvas.darker(b, 0.2))
			c.line(17, 16, 24, 23, b)
			c.px(8, 8, Color.WHITE)
			c.px(9, 7, Color.WHITE)
		"horseshoe":
			for i: int in 20:
				var ang: float = PI * 0.95 + PI * 1.1 * i / 19.0
				c.shaded_ellipse(13 + cos(ang) * 8, 14 + sin(ang) * 8, 3, 3, a, false)
			c.px(6, 14, b)
			c.px(20, 14, b)
			c.px(13, 6, b)
		"heart":
			_heart_shape(c, 2, 3, 22, a)
			c.px(8, 9, b)
			c.px(9, 8, b)
		"horn":
			c.shaded_polygon(PackedVector2Array([Vector2(3, 22), Vector2(9, 22), Vector2(20, 8), Vector2(23, 2), Vector2(16, 6)]), a)
			for i: int in 3:
				c.line(6 + i * 4, 21 - i * 4, 10 + i * 4, 18 - i * 4, b)
		"potion", "jar":
			if shape == "jar":
				c.shaded_box(5, 7, 16, 17, Color("bfe9f0"), 3)
				c.shaded_box(6, 12, 14, 11, a, 2)
				c.shaded_box(6, 3, 14, 4, Color("8a5a2e"), 1)
				c.shaded_ellipse(10, 16, 2, 2, b, true)
				c.shaded_ellipse(15, 19, 1.5, 1.5, b, true)
			else:
				c.shaded_ellipse(13, 16, 9, 8, Color("d0f0f8"), true)
				c.shaded_ellipse(13, 18, 7.5, 5.5, a, true)
				c.shaded_box(10, 2, 6, 7, Color("d0f0f8"), 1)
				c.shaded_box(10, 1, 6, 3, Color("8a5a2e"), 1)
				c.px(8, 13, Color.WHITE)
		"vial", "flask_fire":
			c.shaded_box(9, 4, 8, 19, Color("d0f0f8"), 3)
			c.shaded_box(10, 10, 6, 12, a, 2)
			c.shaded_box(9, 1, 8, 4, Color("8a5a2e"), 1)
			c.vline(11, 7, 18, Color(1, 1, 1, 0.8))
			if shape == "flask_fire":
				c.shaded_ellipse(13, 3, 4, 3, b, false)
				c.shaded_ellipse(13, 1, 2, 2, Color("ffd060"), false)
		"feather":
			c.shaded_polygon(PackedVector2Array([Vector2(20, 2), Vector2(23, 5), Vector2(10, 20), Vector2(4, 22), Vector2(6, 16)]), a)
			c.line(4, 23, 21, 4, b)
		"mortar":
			c.shaded_polygon(PackedVector2Array([Vector2(3, 12), Vector2(23, 12), Vector2(19, 23), Vector2(7, 23)]), a)
			c.shaded_ellipse(13, 12, 10, 3, Canvas.darker(a, 0.3), false)
			c.shaded_box(14, 1, 4, 14, b, 2)
		"lamp":
			c.shaded_ellipse(13, 17, 10, 5, a, true)
			c.shaded_polygon(PackedVector2Array([Vector2(20, 15), Vector2(25, 11), Vector2(25, 14), Vector2(21, 18)]), a)
			c.shaded_ellipse(24, 8, 2.5, 4, b, false)
			c.shaded_box(11, 9, 4, 4, Canvas.darker(a, 0.2), 1)
		"berry":
			for p: Vector2 in [Vector2(9, 15), Vector2(16, 14), Vector2(13, 20), Vector2(12, 10)]:
				c.shaded_ellipse(p.x, p.y, 4.5, 4.5, a, true)
			c.shaded_polygon(PackedVector2Array([Vector2(10, 3), Vector2(20, 2), Vector2(14, 7)]), b)
		"snowflake":
			for i: int in 3:
				var ang2: float = PI * i / 3.0
				var d: Vector2 = Vector2.from_angle(ang2) * 10.0
				c.line(int(13 - d.x), int(13 - d.y), int(13 + d.x), int(13 + d.y), a)
				c.line(int(13 - d.x) + 1, int(13 - d.y), int(13 + d.x) + 1, int(13 + d.y), b)
			c.shaded_ellipse(13, 13, 3, 3, b, true)
		"magnet":
			# Herradura imantada: arco arriba, dos brazos con puntas plateadas abajo.
			for i: int in 18:
				var ang3: float = PI + PI * i / 17.0
				c.shaded_ellipse(13 + cos(ang3) * 7, 11 + sin(ang3) * 7, 3.2, 3.2, a, false)
			c.shaded_box(3, 10, 6, 8, a, 1)
			c.shaded_box(17, 10, 6, 8, a, 1)
			c.shaded_box(3, 17, 6, 5, b, 1)
			c.shaded_box(17, 17, 6, 5, b, 1)
		"needle":
			c.line(4, 22, 21, 5, a)
			c.line(5, 22, 22, 5, b)
			c.line(5, 23, 22, 6, Canvas.darker(b, 0.3))
			c.ellipse(21, 5, 2, 2, b)
			c.px(21, 5, Color(0, 0, 0, 0))
		"ghost":
			c.shaded_ellipse(13, 11, 8, 8, a, false)
			c.shaded_box(5, 11, 16, 10, a, 1)
			for x: int in [6, 11, 16]:
				c.shaded_ellipse(x + 2, 21, 2.5, 2, a, false)
			c.rect(9, 9, 2, 3, b)
			c.rect(15, 9, 2, 3, b)
		"ball":
			c.shaded_ellipse(13, 13, 9, 9, a, true)
			c.line(5, 10, 21, 16, b)
			c.line(5, 11, 21, 17, Canvas.darker(b, 0.2))
		"prism":
			c.shaded_polygon(PackedVector2Array([Vector2(13, 2), Vector2(23, 22), Vector2(3, 22)]), a)
			c.line(3, 14, 10, 13, Color.WHITE)
			for i: int in 3:
				c.line(16, 12 + i, 25, 9 + i * 4, [Color("ff6070"), Color("f0d048"), Color("7ad0ff")][i])
			c.line(13, 4, 12, 20, b)
		"powder", "pouch":
			c.shaded_ellipse(13, 16, 9, 8, a, false)
			c.shaded_polygon(PackedVector2Array([Vector2(9, 9), Vector2(17, 9), Vector2(19, 4), Vector2(7, 4)]), a)
			c.hline(8, 18, 9, b)
			c.hline(8, 18, 10, Canvas.darker(b, 0.3))
			if shape == "powder":
				c.shaded_ellipse(13, 16, 3, 3, b, false)
			else:
				c.shaded_ellipse(13, 17, 3, 3, b, true)
		"coil":
			c.shaded_box(11, 2, 4, 22, Color("8a8292"), 1)
			for y: int in range(5, 22, 3):
				c.shaded_ellipse(13, y, 7, 1.6, a, false)
			c.line(20, 3, 24, 1, b)
			c.line(22, 4, 25, 6, b)
		"pendulum":
			c.line(13, 1, 13, 15, b)
			c.shaded_ellipse(13, 18, 6, 6, a, true)
			c.rect(10, 0, 7, 2, b)
		"bone":
			c.shaded_box(6, 11, 14, 5, a, 1)
			for p2: Vector2 in [Vector2(5, 10), Vector2(5, 16), Vector2(21, 10), Vector2(21, 16)]:
				c.shaded_ellipse(p2.x, p2.y, 3, 3, a, false)
		"glasses":
			for x2: float in [7.5, 18.5]:
				c.shaded_ellipse(x2, 14, 5.5, 5, b, false)
				c.shaded_ellipse(x2, 14, 4, 3.5, a, true)
			c.hline(12, 14, 12, b)
			c.line(2, 12, 0, 10, b)
			c.line(24, 12, 25, 10, b)
		"retorts":
			for i: int in 3:
				var x3: float = 5 + i * 8
				c.shaded_ellipse(x3, 18, 4.5, 5, Color("d0f0f8"), true)
				c.shaded_ellipse(x3, 20, 3.5, 3, b, true)
				c.line(int(x3) + 2, 13, int(x3) + 5, 6, Color("d0f0f8"))
		"amulet":
			c.line(5, 2, 13, 12, b)
			c.line(21, 2, 13, 12, b)
			c.shaded_ellipse(13, 17, 7, 7, b, false)
			c.shaded_ellipse(13, 17, 5, 5, a, true)
		"crown":
			c.shaded_polygon(PackedVector2Array([Vector2(3, 20), Vector2(3, 8), Vector2(8, 13), Vector2(13, 5), Vector2(18, 13), Vector2(23, 8), Vector2(23, 20)]), a)
			for x4: int in [5, 13, 21]:
				c.shaded_ellipse(x4, 17, 1.6, 1.6, b, true)
		"keyring":
			c.ellipse(9, 9, 6, 6, b)
			c.ellipse(9, 9, 4, 4, Color(0, 0, 0, 0))
			c.img.fill_rect(Rect2i(6, 6, 7, 7), Color(0, 0, 0, 0))
			for i: int in 3:
				c.shaded_box(12 + i * 3, 10 + i * 2, 3, 12, a, 0)
		"drop":
			c.shaded_ellipse(13, 16, 8, 8, a, true)
			c.shaded_polygon(PackedVector2Array([Vector2(13, 2), Vector2(19, 11), Vector2(7, 11)]), a)
			c.rect(10, 15, 2, 3, Color("140e1a"))
			c.rect(15, 15, 2, 3, Color("140e1a"))
		"homunculus":
			var h: Canvas = SpritesActors.familiar("shooter")
			c.blit(h.img, Vector2i(4, 2))
		"hourglass":
			c.shaded_box(4, 2, 18, 3, b, 1)
			c.shaded_box(4, 21, 18, 3, b, 1)
			c.shaded_polygon(PackedVector2Array([Vector2(6, 5), Vector2(20, 5), Vector2(14, 13), Vector2(20, 21), Vector2(6, 21), Vector2(12, 13)]), Color("d0f0f8"))
			c.shaded_polygon(PackedVector2Array([Vector2(8, 20), Vector2(18, 20), Vector2(13, 15)]), a)
			c.vline(13, 13, 16, a)
		"book":
			c.shaded_box(4, 3, 18, 21, a, 1)
			c.vline(6, 3, 23, Canvas.darker(a, 0.4))
			c.shaded_box(20, 5, 3, 17, Color("e8dcc8"), 0)
			# Círculo con triángulo (símbolo alquímico)
			for i: int in 16:
				var ang4: float = TAU * i / 16.0
				c.px(13 + int(round(cos(ang4) * 5)), 13 + int(round(sin(ang4) * 5)), b)
			c.line(13, 9, 9, 16, b)
			c.line(13, 9, 17, 16, b)
			c.hline(9, 17, 16, b)
		"stone":
			c.shaded_polygon(PackedVector2Array([Vector2(13, 2), Vector2(22, 9), Vector2(19, 22), Vector2(7, 22), Vector2(4, 9)]), a)
			c.line(13, 2, 13, 22, Canvas.lighter(a, 0.3))
			c.line(4, 9, 22, 9, Canvas.lighter(a, 0.2))
			c.px(9, 6, Color.WHITE)
		"shield":
			c.shaded_polygon(PackedVector2Array([Vector2(4, 3), Vector2(22, 3), Vector2(21, 14), Vector2(13, 23), Vector2(5, 14)]), a)
			c.line(13, 4, 13, 21, b)
			c.line(6, 9, 20, 9, b)
			c.px(8, 5, Color.WHITE)
		"compass":
			c.shaded_ellipse(13, 13, 10, 10, a, false)
			c.shaded_ellipse(13, 13, 8, 8, Color("e8dcc8"), false)
			c.polygon(PackedVector2Array([Vector2(13, 6), Vector2(15, 13), Vector2(11, 13)]), b)
			c.polygon(PackedVector2Array([Vector2(13, 20), Vector2(15, 13), Vector2(11, 13)]), Color("4f4857"))
		"comet":
			for i: int in 7:
				c.ellipse(5 + i * 1.6, 21 - i * 1.6, 1.5 + i * 0.35, 1.5 + i * 0.35, Color(b.r, b.g, b.b, 0.35 + i * 0.08))
			c.shaded_ellipse(17, 9, 6, 6, a, true)
			c.px(15, 7, Color.WHITE)
		"seed":
			c.line(13, 24, 13, 13, Color("6f8a3a"))
			c.shaded_ellipse(13, 15, 4, 5, b, false)
			for i: int in 9:
				var ang: float = -PI + PI * i / 8.0
				c.line(13, 11, 13 + int(round(cos(ang) * 10)), 11 + int(round(sin(ang) * 9)), a)
			c.shaded_ellipse(13, 11, 3, 2, Canvas.lighter(a, 0.3), false)
		"fist":
			c.shaded_box(5, 7, 16, 13, a, 4)
			for x: int in [9, 13, 17]:
				c.vline(x, 8, 13, dark)
			c.shaded_box(3, 11, 5, 7, Canvas.lighter(a, 0.1), 2)
			c.shaded_box(7, 19, 12, 5, b, 1)
			c.px(8, 9, Color.WHITE)
		"mushroom":
			c.shaded_box(10, 13, 7, 11, Color("e8dcc8"), 2)
			c.shaded_ellipse(13, 11, 11, 8, a, true)
			c.rect(2, 12, 23, 3, Color(0, 0, 0, 0))
			for d: Vector3 in [Vector3(9, 7, 2), Vector3(17, 8, 2), Vector3(13, 4, 1.5), Vector3(6, 11, 1.2), Vector3(20, 11, 1.2)]:
				c.ellipse(d.x, d.y, d.z, d.z, b)
		"leaf":
			c.shaded_polygon(PackedVector2Array([Vector2(4, 22), Vector2(6, 9), Vector2(14, 3), Vector2(23, 4), Vector2(21, 14), Vector2(12, 21)]), a)
			c.line(5, 21, 19, 6, b)
			c.px(16, 5, Color.WHITE)
			c.px(17, 5, Color.WHITE)
		"fang":
			c.shaded_polygon(PackedVector2Array([Vector2(6, 3), Vector2(20, 3), Vector2(17, 13), Vector2(13, 24), Vector2(9, 13)]), a)
			c.hline(6, 19, 3, b)
			c.hline(6, 19, 4, b)
			c.line(13, 23, 13, 25, Color("d9454f"))
			c.px(10, 7, Color.WHITE)
		"planet":
			c.shaded_ellipse(13, 13, 7, 7, a, true)
			for i: int in 40:
				var ang2: float = TAU * i / 40.0
				var px2: Vector2 = Vector2(cos(ang2) * 12.0, sin(ang2) * 3.5).rotated(-0.35)
				if sin(ang2) > -0.2 or absf(px2.x) > 7.0:
					c.px(13 + int(round(px2.x)), 13 + int(round(px2.y)), b)
		"rose":
			c.shaded_ellipse(13, 13, 7, 7, Color("e8dcc8"), false)
			for d2: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
				var tip: Vector2 = Vector2(13, 13) + d2 * 11.0
				var sd: Vector2 = d2.orthogonal() * 3.0
				c.shaded_polygon(PackedVector2Array([tip, Vector2(13, 13) + sd, Vector2(13, 13) - sd]), a if d2.y == -1 else b)
			c.ellipse(13, 13, 1.5, 1.5, Color("140e1a"))
		"spider":
			c.shaded_ellipse(13, 14, 10, 8, a, false)
			for e: Vector3 in [Vector3(9, 11, 2.5), Vector3(17, 11, 2.5), Vector3(7, 16, 2), Vector3(19, 16, 2)]:
				c.ellipse(e.x, e.y, e.z, e.z, b)
				c.px(int(e.x) - 1, int(e.y) - 1, Color.WHITE)
		"cup":
			c.shaded_box(5, 9, 13, 14, a, 3)
			c.ellipse(11.5, 9.5, 6, 1.6, b)
			for y2: int in range(12, 19):
				c.px(19 + (1 if y2 > 12 and y2 < 18 else 0), y2, a)
			c.vline(21, 13, 17, a)
			for i2: int in 3:
				c.vline(8 + i2 * 3, 2 + (i2 % 2), 6 + (i2 % 2), Color(1, 1, 1, 0.6))
		"flower":
			c.line(13, 13, 13, 25, Color("6f8a3a"))
			for i3: int in 14:
				var ang3: float = TAU * i3 / 14.0
				c.line(13, 10, 13 + int(round(cos(ang3) * 8)), 10 + int(round(sin(ang3) * 8)), a)
			c.shaded_ellipse(13, 10, 2.5, 2.5, b, false)
		"bell":
			c.shaded_polygon(PackedVector2Array([Vector2(13, 3), Vector2(18, 6), Vector2(19, 15), Vector2(23, 20), Vector2(3, 20), Vector2(7, 15), Vector2(8, 6)]), a)
			c.shaded_ellipse(13, 22, 3, 2.5, b, false)
			c.hline(4, 22, 19, dark)
			c.px(10, 7, Color.WHITE)
		"mirror":
			c.shaded_box(11, 18, 4, 7, b, 1)
			c.shaded_ellipse(13, 10, 9, 9, b, false)
			c.shaded_ellipse(13, 10, 7, 7, a, true)
			c.line(9, 8, 12, 5, Color.WHITE)
			c.line(10, 10, 15, 5, Color(1, 1, 1, 0.7))
		"bellows":
			# Fuelle: dos tablas con cuero plegado y boquilla de cobre
			c.shaded_polygon(PackedVector2Array([Vector2(3, 6), Vector2(16, 9), Vector2(16, 17), Vector2(3, 20)]), Canvas.darker(a, 0.15))
			c.shaded_polygon(PackedVector2Array([Vector2(2, 4), Vector2(15, 8), Vector2(5, 10)]), a)
			c.shaded_polygon(PackedVector2Array([Vector2(2, 22), Vector2(15, 18), Vector2(5, 16)]), a)
			for x: int in [6, 9, 12]:
				c.vline(x, 9, 17, dark)
			c.shaded_polygon(PackedVector2Array([Vector2(16, 11), Vector2(24, 12), Vector2(24, 14), Vector2(16, 15)]), b)
			c.shaded_box(0, 11, 3, 4, b, 1)
		"urn":
			c.shaded_ellipse(13, 15, 8, 8, a, true)
			c.shaded_box(9, 3, 8, 5, a, 1)
			c.shaded_ellipse(13, 3, 5, 1.8, b, false)
			c.shaded_box(8, 22, 10, 3, Canvas.darker(a, 0.2), 1)
			c.hline(6, 20, 13, b)
			c.hline(6, 20, 17, b)
		"ember":
			c.shaded_ellipse(13, 16, 9, 7, b, false)
			c.line(6, 16, 11, 18, a)
			c.line(11, 18, 15, 14, a)
			c.line(15, 14, 20, 17, a)
			c.shaded_ellipse(13, 9, 4, 6, a, true)
			c.shaded_ellipse(13, 10, 2, 3.5, Color("fff1a8"), false)
			c.px(8, 4, a)
			c.px(18, 3, Canvas.lighter(a, 0.3))
		"shroud":
			c.shaded_polygon(PackedVector2Array([Vector2(8, 7), Vector2(18, 7), Vector2(23, 23), Vector2(3, 23)]), a)
			c.shaded_ellipse(13, 8, 6.5, 6, Canvas.lighter(a, 0.05), true)
			c.ellipse(10.5, 8.5, 1.6, 2.0, Color("140e1a"))
			c.ellipse(15.5, 8.5, 1.6, 2.0, Color("140e1a"))
			c.px(10, 8, b)
			c.px(15, 8, b)
			c.line(9, 14, 7, 22, Canvas.darker(a, 0.25))
			c.line(17, 14, 19, 22, Canvas.darker(a, 0.25))
		"crucible":
			c.shaded_polygon(PackedVector2Array([Vector2(3, 7), Vector2(23, 7), Vector2(19, 23), Vector2(7, 23)]), a)
			c.shaded_ellipse(13, 7, 10, 3, Canvas.darker(a, 0.2), false)
			c.shaded_ellipse(13, 7, 8, 2, b, true)
			# Grieta con metal que se escapa
			c.line(15, 10, 13, 15, Color("140e1a"))
			c.line(13, 15, 16, 20, Color("140e1a"))
			c.px(14, 13, b)
			c.px(15, 18, b)
		"skull":
			c.shaded_ellipse(13, 11, 9, 8.5, a, true)
			c.shaded_box(8, 16, 10, 7, a, 2)
			c.ellipse(9.5, 11.5, 2.5, 3.0, Color("140e1a"))
			c.ellipse(16.5, 11.5, 2.5, 3.0, Color("140e1a"))
			c.px(9, 11, b)
			c.px(16, 11, b)
			c.px(13, 16, Color("140e1a"))
			for x: int in [10, 13, 16]:
				c.vline(x, 20, 22, dark)
		"ash_pile":
			c.shaded_ellipse(13, 18, 11, 6, a, false)
			c.shaded_ellipse(13, 13, 6, 5, Canvas.lighter(a, 0.1), false)
			c.px(9, 19, b)
			c.px(16, 17, b)
			c.px(19, 20, Canvas.lighter(b, 0.3))
			for i: int in 3:
				c.shaded_box(7 + i * 5, 3 + (i % 2) * 2, 3, 3, Color("e8e8f0"), 1)
		"puff":
			# Nube de ceniza saliendo de una bolsita atada
			c.shaded_ellipse(9, 10, 6, 5, a, false)
			c.shaded_ellipse(16, 8, 6, 5.5, Canvas.lighter(a, 0.1), false)
			c.shaded_ellipse(19, 14, 4.5, 4, a, false)
			c.shaded_ellipse(9, 20, 5, 4.5, Color("7a4a2a"), true)
			c.hline(6, 12, 17, b)
		"flask_belt":
			# Faltriquera: cinto de cuero con dos frascos redondos en sus presillas.
			c.shaded_box(1, 13, 24, 6, a, 2)
			c.hline(2, 23, 15, Canvas.darker(a, 0.3))
			c.shaded_box(11, 12, 4, 8, Color("e0a83a"), 1)
			for fx: int in [6, 19]:
				c.shaded_box(fx - 1, 3, 3, 4, Color("d0f0f8"), 0)
				c.rect(fx - 1, 2, 3, 2, Color("a0704a"))
				c.shaded_ellipse(fx + 0.5, 10, 4.5, 4.5, Color("d0f0f8"), true)
				c.shaded_ellipse(fx + 0.5, 11, 3.5, 3.0, b if fx == 6 else Color("e0a83a"), true)
				c.px(fx - 1, 8, Color.WHITE)
		"chart":
			# Tabla de afinidades: pergamino con una cuadrícula de símbolos.
			c.shaded_box(3, 3, 20, 20, a, 1)
			c.shaded_ellipse(3, 4, 2, 2, Canvas.darker(a, 0.15), false)
			c.shaded_ellipse(23, 22, 2, 2, Canvas.darker(a, 0.15), false)
			for i: int in 3:
				c.hline(5, 21, 9 + i * 5, Canvas.darker(a, 0.35))
				c.vline(9 + i * 5, 5, 21, Canvas.darker(a, 0.35))
			c.hline(5, 21, 5, b)
			c.vline(5, 5, 21, b)
			for p: Vector2i in [Vector2i(7, 7), Vector2i(12, 12), Vector2i(17, 17), Vector2i(12, 7), Vector2i(7, 17), Vector2i(17, 12)]:
				c.px(p.x, p.y, b)
				c.px(p.x + 1, p.y, b)
				c.px(p.x, p.y + 1, Canvas.darker(b, 0.2))
		"double_flask":
			# Matraz de doble fondo: un matraz con un tabique y dos líquidos.
			c.shaded_box(10, 1, 6, 4, Color("a0704a"), 1)
			c.shaded_box(10, 4, 6, 6, Color("d0f0f8"), 1)
			c.shaded_ellipse(13, 16, 9.5, 9, Color("d0f0f8"), true)
			c.shaded_ellipse(9, 18, 4.5, 5.5, a, true)
			c.shaded_ellipse(17, 18, 4.5, 5.5, b, true)
			c.vline(13, 9, 24, Color("8fb8c8"))
			c.px(7, 12, Color.WHITE)
			c.px(8, 11, Color.WHITE)
		_:
			c.shaded_ellipse(13, 13, 9, 9, a, true)
	c.outline()
	return c


# ============================================================================ reactivos

## Frasco de reactivo: matraz redondo con tapón de corcho, líquido `liquid` y la marca de su
## aspecto (5x5, ver Reagents.LOOKS) pintada en el cristal. big = 26x26 (pausa y galería);
## si no, 16x20 (suelo y marcador). Sin marca, una etiqueta de papel en blanco.
static func reagent_flask(liquid: Color, mark: Array, big: bool) -> Canvas:
	var w: int = 26 if big else 16
	var h: int = 26 if big else 20
	var c: Canvas = Canvas.new(w, h)
	var glass: Color = Color("d0f0f8")
	var cork: Color = Color("a0704a")
	var cx: float = w * 0.5
	var r: float = 10.0 if big else 6.5
	var cy: float = h - r - 1.5
	var neck_w: int = 6 if big else 4
	var neck_x: int = int(cx) - (neck_w >> 1)
	# Cuello y tapón
	c.shaded_box(neck_x, int(cy - r) - (5 if big else 4), neck_w, (7 if big else 5), glass, 1)
	c.shaded_box(neck_x - 1, int(cy - r) - (8 if big else 6), neck_w + 2, (4 if big else 3), cork, 1)
	c.hline(neck_x - 1, neck_x + neck_w, int(cy - r) - (5 if big else 4), Canvas.darker(cork, 0.3))
	# Cuerpo de cristal y líquido (con su superficie más clara)
	c.shaded_ellipse(cx, cy, r, r, glass, true)
	c.shaded_ellipse(cx, cy + r * 0.18, r - 1.2, r * 0.78, liquid, true)
	c.hline(int(cx - r * 0.7), int(cx + r * 0.7), int(cy - r * 0.5), Canvas.lighter(liquid, 0.35))
	# Burbujas
	c.px(int(cx + r * 0.35), int(cy + r * 0.1), Canvas.lighter(liquid, 0.5))
	c.px(int(cx - r * 0.45), int(cy + r * 0.45), Canvas.lighter(liquid, 0.4))
	# Brillo del cristal
	c.px(int(cx - r * 0.55), int(cy - r * 0.35), Color.WHITE)
	c.px(int(cx - r * 0.45), int(cy - r * 0.5), Color(1, 1, 1, 0.8))
	if mark.is_empty():
		if big:
			c.shaded_box(int(cx) - 4, int(cy) - 2, 8, 6, Color("e8dcc8"), 1)
			c.hline(int(cx) - 2, int(cx) + 1, int(cy), Color("8a5a2e"))
			c.hline(int(cx) - 2, int(cx) + 2, int(cy) + 2, Color("8a5a2e"))
	else:
		# La marca, clara sobre líquidos oscuros y oscura sobre los claros.
		var ink: Color = Color("140e1a") if liquid.get_luminance() > 0.45 else Color("f4ecdf")
		var at: Vector2i = Vector2i(int(cx) - 2, int(cy + r * 0.18) - 2)
		if big:
			c.shaded_box(at.x - 2, at.y - 2, 9, 9, Color("e8dcc8"), 1)
			ink = Color("3a2418")
		c.stencil(PackedStringArray(mark), {"#": ink}, at)
	c.outline()
	return c


## Pedestal de piedra (32x26) sobre el que flotan los objetos.
static func pedestal(top: Color) -> Canvas:
	var c: Canvas = Canvas.new(32, 26)
	c.ellipse(16, 23, 14, 3, Color(0, 0, 0, 0.35))
	c.shaded_box(6, 8, 20, 16, Color("8a8698"), 1)
	c.shaded_box(3, 4, 26, 6, Canvas.lighter(Color("8a8698"), 0.08), 2)
	c.shaded_box(4, 20, 24, 4, Color("6a6678"), 1)
	c.hline(8, 23, 13, Color("5e5a74"))
	c.ellipse(16, 6, 9, 1.6, top)
	c.outline()
	return c



## Altar de basalto (32x26) con paño rojo y dos velas: los objetos se pagan con vida.
static func altar() -> Canvas:
	var c: Canvas = Canvas.new(32, 26)
	var basalt: Color = Color("4a4058")
	c.ellipse(16, 23, 14, 3, Color(0, 0, 0, 0.35))
	c.shaded_box(6, 9, 20, 15, basalt, 1)
	c.shaded_box(2, 5, 28, 6, Canvas.lighter(basalt, 0.08), 2)
	c.shaded_box(4, 20, 24, 4, Canvas.darker(basalt, 0.2), 1)
	# Paño rojo con el triángulo del fuego bordado
	c.shaded_polygon(PackedVector2Array([Vector2(10, 10), Vector2(22, 10), Vector2(21, 19), Vector2(16, 21), Vector2(11, 19)]), Color("8f2731"))
	c.line(16, 12, 13, 17, Color("f0c548"))
	c.line(16, 12, 19, 17, Color("f0c548"))
	c.hline(13, 19, 17, Color("f0c548"))
	# Velas en las esquinas
	for x: int in [3, 27]:
		c.shaded_box(x, 0, 3, 6, Color("e8dcc8"), 1)
		c.px(x + 1, 0, Color("ffb03a"))
	c.ellipse(16, 6, 9, 1.6, Color("d9454f"))
	c.outline()
	return c


## Mesa de apuestas (48x34): tablero de paño verde con tres cubiletes y un dado.
## broken = patas rotas y cubiletes volcados.
static func gamble_table(broken: bool) -> Canvas:
	var c: Canvas = Canvas.new(48, 34)
	var wood: Color = Color("7a4a2a")
	var felt: Color = Color("3f7a4a")
	var cup: Color = Color("c2743a")
	c.ellipse(24, 31, 22, 3, Color(0, 0, 0, 0.35))
	if broken:
		# Tablero caído e inclinado
		c.shaded_polygon(PackedVector2Array([Vector2(2, 22), Vector2(44, 16), Vector2(46, 24), Vector2(4, 30)]), wood)
		c.shaded_polygon(PackedVector2Array([Vector2(6, 22), Vector2(41, 17), Vector2(42, 21), Vector2(7, 26)]), felt)
		c.line(8, 28, 4, 33, Canvas.darker(wood, 0.3))
		c.shaded_ellipse(12, 15, 4, 3, cup, false)
		c.shaded_ellipse(34, 12, 3, 4, cup, false)
		c.outline()
		return c
	# Patas
	for x: int in [6, 39]:
		c.shaded_box(x, 18, 4, 14, Canvas.darker(wood, 0.25), 1)
	# Tablero
	c.shaded_box(1, 12, 46, 9, wood, 2)
	c.shaded_box(4, 13, 40, 5, felt, 1)
	c.hline(2, 45, 20, Canvas.darker(wood, 0.4))
	# Cubiletes de cobre boca abajo
	for x: int in [12, 24, 36]:
		c.shaded_polygon(PackedVector2Array([Vector2(x - 4, 4), Vector2(x + 4, 4), Vector2(x + 5, 15), Vector2(x - 5, 15)]), cup)
		c.hline(x - 5, x + 5, 14, Canvas.darker(cup, 0.35))
		c.hline(x - 3, x + 3, 4, Canvas.lighter(cup, 0.3))
	# Dado de hueso
	c.shaded_box(29, 0, 6, 6, Color("f4ecdf"), 1)
	c.px(31, 2, Color("140e1a"))
	c.px(33, 4, Color("140e1a"))
	c.outline()
	return c


## Pedestal del crisol maldito (32x26): brasero de hierro negro con brasas y cadenas.
static func crucible_pedestal() -> Canvas:
	var c: Canvas = Canvas.new(32, 26)
	var iron: Color = Color("3a3040")
	c.ellipse(16, 23, 14, 3, Color(0, 0, 0, 0.4))
	# Patas en garra
	for x: int in [7, 22]:
		c.shaded_polygon(PackedVector2Array([Vector2(x, 14), Vector2(x + 3, 14), Vector2(x + 4, 24), Vector2(x - 1, 24)]), Canvas.darker(iron, 0.15))
	# Cuenco del brasero
	c.shaded_polygon(PackedVector2Array([Vector2(2, 5), Vector2(30, 5), Vector2(25, 16), Vector2(7, 16)]), iron)
	c.hline(4, 27, 9, Canvas.lighter(iron, 0.2))
	# Brasas al rojo en el borde
	for i: int in 7:
		var x2: int = 5 + i * 4
		c.px(x2, 5, Color("ff8a3a"))
		c.px(x2 + 1, 6, Color("e0404f"))
	c.ellipse(16, 5, 12, 1.6, Color("b8323c"))
	c.hline(8, 24, 5, Color("ffb03a"))
	# Cadenas que cuelgan
	for x3: int in [4, 27]:
		for y: int in range(8, 18, 3):
			c.px(x3, y, Color("8a8292"))
			c.px(x3, y + 1, Color("5a5468"))
	c.outline()
	return c


## Pila de transmutación (44x40): pila de piedra con un líquido azul que burbujea y un anillo
## de latón con las cuatro marcas de la escalera. broken = pila partida y seca.
static func transmute_pile(broken: bool) -> Canvas:
	var c: Canvas = Canvas.new(44, 40)
	var stone: Color = Color("6a6a7e")
	var brass: Color = Color("c8a048")
	var fluid: Color = Color("4fb8e0")
	c.ellipse(22, 36, 19, 3.5, Color(0, 0, 0, 0.4))
	# Pie
	c.shaded_box(15, 22, 14, 13, Canvas.darker(stone, 0.1), 1)
	c.shaded_box(11, 31, 22, 5, Canvas.darker(stone, 0.25), 1)
	if broken:
		c.shaded_polygon(PackedVector2Array([Vector2(3, 12), Vector2(20, 10), Vector2(18, 24), Vector2(6, 22)]), stone)
		c.shaded_polygon(PackedVector2Array([Vector2(24, 11), Vector2(41, 13), Vector2(38, 23), Vector2(25, 25)]), Canvas.darker(stone, 0.1))
		c.line(20, 10, 23, 26, Color("1a1420"))
		c.ellipse(13, 15, 5, 1.5, Color("2a3a48"))
		c.shaded_ellipse(36, 30, 3, 2, Color("8a8292"), false)
		c.outline()
		return c
	# Cuenco
	c.shaded_ellipse(22, 15, 19, 9, stone, false)
	c.ellipse(22, 12, 16, 5.5, Canvas.darker(stone, 0.45))
	# Líquido con burbujas
	c.ellipse(22, 12.5, 14, 4.5, fluid)
	c.ellipse(19, 11.5, 7, 2, Canvas.lighter(fluid, 0.3))
	for b: Vector2i in [Vector2i(15, 12), Vector2i(26, 11), Vector2i(29, 14), Vector2i(21, 14)]:
		c.px(b.x, b.y, Color("e8fbff"))
	# Anillo de latón con runas
	c.hline(5, 38, 19, brass)
	c.hline(6, 37, 20, Canvas.darker(brass, 0.3))
	for x: int in [9, 17, 26, 34]:
		c.px(x, 19, Color("fff1a8"))
	# Vapor
	c.px(18, 4, Color(0.8, 0.95, 1.0, 0.6))
	c.px(19, 2, Color(0.8, 0.95, 1.0, 0.4))
	c.px(26, 5, Color(0.8, 0.95, 1.0, 0.5))
	c.outline()
	return c


## La Piedra Madre (32x32): gema roja facetada con brillo dorado.
static func philosopher_stone() -> Canvas:
	var c: Canvas = Canvas.new(32, 32)
	var red: Color = Color("e0303f")
	c.shaded_polygon(PackedVector2Array([Vector2(16, 1), Vector2(28, 10), Vector2(25, 27), Vector2(7, 27), Vector2(4, 10)]), red)
	c.shaded_polygon(PackedVector2Array([Vector2(16, 6), Vector2(23, 11), Vector2(21, 21), Vector2(11, 21), Vector2(9, 11)]), Canvas.lighter(red, 0.2))
	c.line(16, 1, 16, 27, Canvas.lighter(red, 0.45))
	c.line(4, 10, 28, 10, Canvas.lighter(red, 0.3))
	c.px(11, 8, Color.WHITE)
	c.px(12, 7, Color.WHITE)
	c.px(12, 8, Color.WHITE)
	c.outline(Color("4a0a12"))
	return c
