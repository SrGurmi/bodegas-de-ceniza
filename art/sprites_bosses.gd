class_name SpritesBosses
extends RefCounted
## Jefes (64-80 px). Cada uno tiene aspecto de fase 1 y de fase 2.

const EYE: Color = Color("1c1426")


static func boss(id: String, phase: int) -> Canvas:
	match id:
		"barrica": return _barrica(phase)
		"barrica_agria": return _barrica(phase, Color("8fc03a"), Color("5e4a3a"))
		"alambique": return _alambique(phase)
		"alambique_verdete": return _alambique(phase, true)
		"maestro": return _maestro(phase)
		"maestro_aureo": return _maestro(phase, true)
		"atanor": return _atanor(phase)
		"atanor_negro": return _atanor(phase, true)
	return _barrica(phase)


static func _angry_eyes(c: Canvas, cx: int, y: int, gap: int, r: int, glow: Color = Color("f4ecdf")) -> void:
	for side: int in [-1, 1]:
		var ex: int = cx + side * gap
		c.ellipse(ex + 0.5, y + 0.5, r + 0.5, r + 1.0, glow)
		c.rect(ex - 1, y - 1, 3, 4, EYE)
		c.px(ex - 1, y - 1, Color.WHITE)
		c.line(ex - r - 2, y - r - 3 + (0 if side < 0 else 2), ex + r + 1, y - r - 3 + (2 if side < 0 else 0), EYE)
		c.line(ex - r - 2, y - r - 2 + (0 if side < 0 else 2), ex + r + 1, y - r - 2 + (2 if side < 0 else 0), EYE)


## Barrica Madre: un barril reventado del que rebosa un limo enorme. Fase 2: el limo sin barril.
## Barrica Madre. La variante agria cambia el limo por vinagre verde y la madera por roble viejo.
static func _barrica(phase: int, slime: Color = Color("9b5cc4"), wood: Color = Color("9a6438")) -> Canvas:
	var c: Canvas = Canvas.new(72, 68)
	if phase == 1:
		c.shaded_box(12, 22, 48, 44, wood, 8)
		for x: int in [20, 28, 36, 44, 52]:
			c.vline(x, 24, 64, Canvas.darker(wood, 0.3))
		for y: int in [30, 54]:
			c.hline(12, 59, y, Color("4f4857"))
			c.hline(12, 59, y + 1, Color("8a8292"))
			c.hline(12, 59, y + 2, Color("4f4857"))
		# Limo que rebosa por arriba y chorrea
		c.shaded_ellipse(36, 20, 26, 14, slime, true)
		for x2: int in [16, 30, 50]:
			c.shaded_box(x2, 22, 6, 14 + (x2 % 7), slime, 3)
		_angry_eyes(c, 36, 16, 9, 3)
		c.shaded_ellipse(36, 26, 7, 3, Canvas.darker(slime, 0.5), false)
	else:
		c.shaded_ellipse(36, 42, 33, 24, slime, true)
		c.shaded_ellipse(36, 26, 20, 16, Canvas.lighter(slime, 0.05), true)
		for p: Vector2 in [Vector2(8, 60), Vector2(22, 64), Vector2(50, 64), Vector2(64, 58)]:
			c.shaded_ellipse(p.x, p.y, 5, 4, Canvas.darker(slime, 0.15), false)
		# Restos de duelas clavadas
		c.shaded_box(6, 34, 5, 18, wood, 2)
		c.shaded_box(60, 38, 5, 16, wood, 2)
		_angry_eyes(c, 36, 30, 10, 4, Color("ffe0f0"))
		# Boca enorme con dientes
		c.shaded_ellipse(36, 46, 14, 7, Color("2a1030"), false)
		for x3: int in range(25, 48, 5):
			c.shaded_polygon(PackedVector2Array([Vector2(x3, 40), Vector2(x3 + 4, 40), Vector2(x3 + 2, 45)]), Color("f4ecdf"))
	c.outline()
	return c


## Gran Alambique: caldera de vidrio enorme con cúpula de cobre y tubos. Fase 2: agrietado y hirviendo.
## La variante de verdete tiene el cobre cubierto de pátina, condensado amarillo y goteo.
static func _alambique(phase: int, verdete: bool = false) -> Canvas:
	var c: Canvas = Canvas.new(76, 80)
	var copper: Color = Color("4f9a7a") if verdete else Color("c2743a")
	var potion: Color
	if verdete:
		potion = Color("d8c040") if phase == 1 else Color("e06a2a")
	else:
		potion = Color("9b5cc4") if phase == 1 else Color("d9454f")
	# Tubos
	c.shaded_polygon(PackedVector2Array([Vector2(46, 12), Vector2(74, 22), Vector2(74, 28), Vector2(46, 18)]), copper)
	c.shaded_polygon(PackedVector2Array([Vector2(30, 12), Vector2(2, 22), Vector2(2, 28), Vector2(30, 18)]), copper)
	c.shaded_ellipse(38, 14, 14, 12, copper, true)
	c.shaded_box(34, 0, 8, 6, Canvas.darker(copper, 0.2), 1)
	# Caldera
	c.shaded_ellipse(38, 48, 30, 26, Color("bfe9f0"), true)
	c.shaded_ellipse(38, 52, 26, 20, potion, true)
	c.vline(16, 36, 50, Color(1, 1, 1, 0.85))
	c.vline(17, 34, 40, Color(1, 1, 1, 0.85))
	for b: Vector3 in [Vector3(26, 58, 3), Vector3(48, 62, 2), Vector3(44, 46, 2)]:
		c.shaded_ellipse(b.x, b.y, b.z, b.z, Canvas.lighter(potion, 0.4), true)
	_angry_eyes(c, 38, 50, 10, 4)
	if verdete:
		# Pátina: manchas y chorretones de cobre viejo en la cúpula y los tubos.
		var old: Color = Color("c2743a")
		for spot: Vector3 in [Vector3(32, 10, 2), Vector3(45, 16, 1.5), Vector3(14, 22, 1.5), Vector3(62, 22, 1.5)]:
			c.shaded_ellipse(spot.x, spot.y, spot.z, spot.z, old, false)
		for x4: int in [30, 38, 46]:
			c.vline(x4, 20, 23 + (x4 % 5), Canvas.darker(copper, 0.35))
		# Gotas de condensado colgando de los extremos de los tubos.
		for drop: Vector2 in [Vector2(3, 31), Vector2(73, 31)]:
			c.shaded_ellipse(drop.x, drop.y, 2, 3, potion, true)
	if phase == 2:
		c.line(52, 30, 58, 44, Color.WHITE)
		c.line(58, 44, 54, 52, Color.WHITE)
		c.line(22, 34, 18, 46, Color.WHITE)
	# Patas
	c.shaded_box(14, 66, 8, 14, Canvas.darker(copper, 0.2), 2)
	c.shaded_box(54, 66, 8, 14, Canvas.darker(copper, 0.2), 2)
	c.shaded_box(34, 70, 8, 10, Canvas.darker(copper, 0.2), 2)
	c.outline()
	return c


## Maestro Hueco: alquimista esquelético encapuchado que flota. Fase 2: túnica en llamas.
## La variante áurea viste de oro, con halo de transmutación y un sol en el bastón.
static func _maestro(phase: int, aureo: bool = false) -> Canvas:
	var c: Canvas = Canvas.new(64, 80)
	var robe: Color = Color("3a2f5a") if phase == 1 else Color("5a2030")
	var bone: Color = Color("e8dcc8")
	var glow: Color = Color("7ee08a") if phase == 1 else Color("ff7a3a")
	if aureo:
		robe = Color("b08a2a") if phase == 1 else Color("d8a030")
		bone = Color("f4ecdf")
		glow = Color("7fe0ff") if phase == 1 else Color("ffffff")
	# Túnica flotante con jirones
	c.shaded_polygon(PackedVector2Array([Vector2(18, 26), Vector2(46, 26), Vector2(58, 72), Vector2(50, 66), Vector2(42, 76), Vector2(32, 68), Vector2(22, 76), Vector2(14, 66), Vector2(6, 72)]), robe)
	c.line(32, 30, 32, 66, Canvas.darker(robe, 0.4))
	# Capucha y calavera
	c.shaded_ellipse(32, 20, 16, 17, robe, false)
	c.shaded_ellipse(32, 23, 10, 11, bone, false, 0.3)
	c.ellipse(28, 22, 3, 3.5, EYE)
	c.ellipse(36, 22, 3, 3.5, EYE)
	c.px(28, 22, glow)
	c.px(36, 22, glow)
	c.px(27, 21, glow)
	c.px(35, 21, glow)
	c.rect(30, 27, 4, 2, EYE)
	for x: int in range(28, 37, 2):
		c.vline(x, 30, 31, EYE)
	# Manos huesudas y bastón con matraz
	c.shaded_ellipse(10, 40, 4, 4, bone, false)
	c.shaded_ellipse(54, 40, 4, 4, bone, false)
	c.line(56, 10, 56, 74, Color("7a4a2a"))
	c.line(57, 10, 57, 74, Color("5a3a20"))
	if aureo:
		# Sol en el bastón y halo sobre la capucha; ribete claro en la túnica.
		c.shaded_ellipse(56, 8, 6, 6, Color("f0c548"), true)
		for ray: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]:
			c.px(56 + int(ray.x * 8.0), 8 + int(ray.y * 8.0), Color("fff0a0"))
		c.hline(22, 42, 3, Color("fff0a0"))
		c.hline(20, 44, 4, Color("f0c548"))
		c.px(21, 3, Color("f0c548"))
		c.px(43, 3, Color("f0c548"))
		c.line(14, 66, 50, 66, Canvas.lighter(robe, 0.35))
		for y5: int in [40, 50, 60]:
			c.px(32, y5, Color("f0c548"))
	else:
		c.shaded_ellipse(56, 8, 6, 6, Color("bfe9f0"), true)
		c.shaded_ellipse(56, 10, 4.5, 3.5, glow, true)
	if phase == 2:
		for f: Vector2 in [Vector2(10, 68), Vector2(24, 74), Vector2(40, 74), Vector2(54, 68)]:
			c.shaded_ellipse(f.x, f.y - 4, 3, 6, Color("ff8a3a"), false)
			c.shaded_ellipse(f.x, f.y - 3, 1.5, 3, Color("ffd060"), false)
	c.outline()
	return c


## Atanor: el horno alquímico hecho gólem. Fase 2: grietas al rojo vivo.
## La variante negra (nigredo) es de obsidiana, con fuego frío violeta y runas grabadas.
static func _atanor(phase: int, negro: bool = false) -> Canvas:
	var c: Canvas = Canvas.new(80, 80)
	var brick: Color = Color("2e2a36") if negro else Color("7a3e34")
	var hot: Color = Color("8a6aff") if negro else Color("ff8a3a")
	var core: Color = Color("d0c0ff") if negro else Color("ffd060")
	var crack_hi: Color = Color("c0a0ff") if negro else Color("ffb03a")
	# Brazos de piedra
	c.shaded_ellipse(10, 46, 9, 14, Color("6e5a58"), false)
	c.shaded_ellipse(70, 46, 9, 14, Color("6e5a58"), false)
	c.shaded_ellipse(8, 60, 8, 7, Color("5a4a48"), false)
	c.shaded_ellipse(72, 60, 8, 7, Color("5a4a48"), false)
	# Cuerpo de ladrillo
	c.shaded_box(16, 18, 48, 58, brick, 6)
	for y: int in range(22, 74, 7):
		c.hline(17, 62, y, Canvas.darker(brick, 0.4))
		var off: int = 0 if (y / 7) % 2 == 0 else 6
		for x: int in range(18 + off, 62, 12):
			c.vline(x, y - 6, y, Canvas.darker(brick, 0.4))
	# Chimenea (cabeza)
	c.shaded_box(30, 0, 20, 20, Canvas.darker(brick, 0.1), 3)
	c.shaded_box(28, 0, 24, 5, Color("4f4857"), 1)
	# Rejilla-boca con fuego
	c.shaded_box(24, 40, 32, 24, Color("2a1414"), 4)
	c.shaded_ellipse(40, 56, 13, 8, hot, true)
	c.shaded_ellipse(40, 58, 8, 5, core, true)
	for x2: int in range(27, 56, 6):
		c.vline(x2, 40, 63, Color("4f4857"))
	# Ojos en la chimenea
	c.rect(34, 8, 4, 4, core if phase == 2 else hot)
	c.rect(43, 8, 4, 4, core if phase == 2 else hot)
	if negro:
		# Runas del nigredo grabadas en el ladrillo (círculo con cruz, triángulo, media luna).
		c.ellipse(24, 30, 3, 3, hot)
		c.ellipse(24, 30, 1.5, 1.5, brick)
		c.vline(24, 26, 34, hot)
		c.line(53, 33, 56, 27, hot)
		c.line(56, 27, 59, 33, hot)
		c.hline(53, 59, 33, hot)
		c.ellipse(40, 32, 3, 3, hot)
		c.ellipse(41, 31, 2.5, 2.5, brick)
		# Ceniza en la boca de la chimenea.
		for x6: int in [31, 36, 44, 49]:
			c.px(x6, 1, Color("8a8292"))
	c.px(34, 8, Color.WHITE)
	c.px(43, 8, Color.WHITE)
	if phase == 2:
		for crack: Array in [[20, 24, 28, 34], [56, 22, 50, 32], [22, 66, 30, 72], [58, 64, 52, 72]]:
			c.line(crack[0], crack[1], crack[2], crack[3], crack_hi)
			c.line(crack[0] + 1, crack[1], crack[2] + 1, crack[3], hot)
	c.outline()
	return c
