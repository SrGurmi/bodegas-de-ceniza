class_name SpritesWorld
extends RefCounted
## Escenario: fondo de sala por tema (muros en perspectiva + suelo de losas), tiles de las
## plantillas (rocas, pinchos, fosos), puertas y decoración del suelo.

const T: int = Tiles.SIZE

## Un tema por planta. floor/floor2: losas; wall: ladrillo; mortar: juntas; rock: obstáculos;
## accent: detalles (musgo, ceniza...); decals: decoración que puede aparecer.
const THEMES: Array[Dictionary] = [
	{"name": "Despensa", "floor": Color("6b5546"), "floor2": Color("5d4a3e"), "wall": Color("7a5a48"),
		"mortar": Color("3a2a24"), "rock": Color("8c7a6a"), "accent": Color("6f8a3a"), "pit": Color("120c0a"),
		"rock_style": "barrel", "decals": ["crack", "stain", "straw", "bones", "cobweb", "bottle", "rubble"]},
	{"name": "Laboratorio hundido", "floor": Color("4c6460"), "floor2": Color("3f5552"), "wall": Color("5d6f6a"),
		"mortar": Color("223230"), "rock": Color("7d8f8a"), "accent": Color("5ad19a"), "pit": Color("0a1414"),
		"rock_style": "crate", "decals": ["crack", "puddle", "glass", "bottle", "moss", "stain", "cobweb"]},
	{"name": "Cripta de los maestros", "floor": Color("5a5868"), "floor2": Color("4d4b5a"), "wall": Color("5e5a74"),
		"mortar": Color("25222f"), "rock": Color("8a8698"), "accent": Color("8aa0c8"), "pit": Color("08070d"),
		"rock_style": "rock", "decals": ["crack", "bones", "skull", "cobweb", "candle", "rubble", "moss"]},
	{"name": "Horno frío", "floor": Color("5a3e3a"), "floor2": Color("4b3330"), "wall": Color("7a3e34"),
		"mortar": Color("2a1414"), "rock": Color("6e5a58"), "accent": Color("e07a3a"), "pit": Color("140606"),
		"rock_style": "rock", "decals": ["crack", "ash", "ember", "rubble", "stain", "bones"]},
	{"name": "El Pozo", "floor": Color("3a3346"), "floor2": Color("312b3c"), "wall": Color("4a3f5e"),
		"mortar": Color("16111e"), "rock": Color("6a5e80"), "accent": Color("b07ae0"), "pit": Color("050308"),
		"rock_style": "crystal", "decals": ["crack", "crystal", "puddle", "skull", "rubble", "candle"]},
]


static func theme(floor_number: int) -> Dictionary:
	return THEMES[clampi(floor_number - 1, 0, THEMES.size() - 1)]


# ============================================================================ fondo de sala

## Imagen de 640x360: muros en perspectiva alrededor del interior y suelo de losas.
static func room_background(th: Dictionary) -> Image:
	var size: Vector2i = Tiles.ROOM_PX
	var img: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	_paint_floor(img, th)
	_paint_walls(img, th)
	_paint_floor_shadows(img)
	return img


static func _paint_floor(img: Image, th: Dictionary) -> void:
	var o: Vector2i = Tiles.INNER_ORIGIN
	var base: Color = th["floor"]
	var alt: Color = th["floor2"]
	for cy: int in Tiles.INNER_H:
		for cx: int in Tiles.INNER_W:
			var n: float = PixelArt.hash_noise(cx, cy, 401)
			var stone: Color = base.lerp(alt, n)
			if PixelArt.hash_noise(cx, cy, 402) > 0.85:
				stone = Canvas.darker(stone, 0.08)
			var r: Array[Color] = Canvas.ramp(stone)
			var x0: int = o.x + cx * T
			var y0: int = o.y + cy * T
			# Cada casilla de 32 se divide en losas: una grande o dos medias (variedad).
			var split: bool = PixelArt.hash_noise(cx, cy, 403) > 0.6
			var slabs: Array[Rect2i] = [Rect2i(x0, y0, T, T)]
			if split:
				slabs = [Rect2i(x0, y0, T, T / 2), Rect2i(x0, y0 + T / 2, T, T / 2)]
			for s: Rect2i in slabs:
				var tone: Color = r[2] if PixelArt.hash_noise(s.position.x, s.position.y, 404) > 0.3 else Canvas.darker(r[2], 0.05)
				img.fill_rect(s, tone)
				# Bisel: luz arriba-izquierda, sombra abajo-derecha, junta oscura.
				img.fill_rect(Rect2i(s.position.x, s.position.y, s.size.x, 1), r[3])
				img.fill_rect(Rect2i(s.position.x, s.position.y, 1, s.size.y), r[3])
				img.fill_rect(Rect2i(s.position.x, s.end.y - 2, s.size.x, 1), r[1])
				img.fill_rect(Rect2i(s.end.x - 2, s.position.y, 1, s.size.y), r[1])
				img.fill_rect(Rect2i(s.position.x, s.end.y - 1, s.size.x, 1), r[0])
				img.fill_rect(Rect2i(s.end.x - 1, s.position.y, 1, s.size.y), r[0])
			# Moteado
			for i: int in 14:
				var px: int = x0 + 2 + int(PixelArt.hash_noise(cx * 31 + i, cy, 405) * (T - 5))
				var py: int = y0 + 2 + int(PixelArt.hash_noise(cx, cy * 31 + i, 406) * (T - 5))
				img.set_pixel(px, py, r[1] if i % 3 != 0 else r[3])
			# Grietas ocasionales
			if PixelArt.hash_noise(cx, cy, 407) > 0.86:
				var p: Vector2i = Vector2i(x0 + 6, y0 + 8)
				for i: int in 12:
					img.set_pixel(p.x, p.y, r[0])
					p += Vector2i(1, 1 if PixelArt.hash_noise(i, cx, 408) > 0.45 else 0)


## Muros: cuatro trapecios (unidos en diagonal en las esquinas) con ladrillos.
## El brillo crece hacia el interior y el borde exterior se pierde en negro.
static func _paint_walls(img: Image, th: Dictionary) -> void:
	var size: Vector2i = Tiles.ROOM_PX
	var o: Vector2i = Tiles.INNER_ORIGIN
	var inner_end: Vector2i = o + Tiles.INNER_PX
	var wall: Color = th["wall"]
	var mortar: Color = th["mortar"]
	var r: Array[Color] = Canvas.ramp(wall)
	for y: int in size.y:
		for x: int in size.x:
			if x >= o.x and x < inner_end.x and y >= o.y and y < inner_end.y:
				continue
			# Profundidad normalizada hacia el interior (0 = borde de pantalla, 1 = borde interior)
			var dl: float = float(x) / o.x
			var dr: float = float(size.x - 1 - x) / o.x
			var dt: float = float(y) / o.y
			var db: float = float(size.y - 1 - y) / o.y
			var side: int = 0  # 0 arriba, 1 abajo, 2 izquierda, 3 derecha
			var depth: float = dt
			var m: float = minf(minf(dl, dr), minf(dt, db))
			if m == dl:
				side = 2
				depth = dl
			elif m == dr:
				side = 3
				depth = dr
			elif m == db:
				side = 1
				depth = db
			else:
				side = 0
				depth = dt
			depth = clampf(depth, 0.0, 1.0)
			# Ladrillos: filas paralelas al borde interior.
			var along: int = x if side < 2 else y
			var across: int = y if side < 2 else x
			var brick_h: int = 11 if side < 2 else 13
			var brick_w: int = 24
			var row: int = across / brick_h
			var shifted: int = (along + (brick_w / 2 if row % 2 == 1 else 0)) % brick_w
			var in_row: int = across % brick_h
			var c: Color = r[2]
			# Cara de muro más iluminada en el superior (mira a la cámara) que en el inferior.
			var face_light: float = 0.12 if side == 0 else (-0.08 if side == 1 else 0.0)
			var brick_n: float = PixelArt.hash_noise(row, (along + (brick_w / 2 if row % 2 == 1 else 0)) / brick_w, 451 + side)
			c = r[2].lerp(r[3] if brick_n > 0.5 else r[1], absf(brick_n - 0.5) * 0.9)
			if in_row == brick_h - 1 or shifted == brick_w - 1:
				c = mortar
			elif in_row == 0 or shifted == 0:
				c = c.lerp(r[4], 0.35)
			elif in_row == brick_h - 2 or shifted == brick_w - 2:
				c = c.lerp(r[0], 0.35)
			if PixelArt.hash_noise(x, y, 452) > 0.93:
				c = c.lerp(r[0], 0.4)
			# Iluminación por profundidad + oscuridad exterior
			var light: float = clampf(depth * 1.25 - 0.25, 0.0, 1.0)
			c = c.lerp(Color("07050a"), (1.0 - light) * 0.85)
			c = Canvas.lighter(c, maxf(0.0, face_light * light)) if face_light > 0.0 else c.lerp(Color.BLACK, -face_light * light)
			# Diagonal de esquina un poco más oscura (une los muros)
			var corner_d: float = absf(min(dl, dr) - min(dt, db))
			if corner_d < 0.03 and depth < 1.0:
				c = c.lerp(Color.BLACK, 0.35)
			img.set_pixel(x, y, c)
	# Remate del borde interior: cornisa clara y línea de sombra.
	var lip: Color = Canvas.lighter(wall, 0.25)
	var lip_dark: Color = Canvas.darker(wall, 0.5)
	img.fill_rect(Rect2i(o.x - 3, o.y - 3, Tiles.INNER_PX.x + 6, 2), lip)
	img.fill_rect(Rect2i(o.x - 3, inner_end.y + 1, Tiles.INNER_PX.x + 6, 2), lip_dark)
	img.fill_rect(Rect2i(o.x - 3, o.y - 3, 2, Tiles.INNER_PX.y + 6), Canvas.lighter(wall, 0.1))
	img.fill_rect(Rect2i(inner_end.x + 1, o.y - 3, 2, Tiles.INNER_PX.y + 6), lip_dark)
	img.fill_rect(Rect2i(o.x - 1, o.y - 1, Tiles.INNER_PX.x + 2, 1), Canvas.OUTLINE)
	img.fill_rect(Rect2i(o.x - 1, inner_end.y, Tiles.INNER_PX.x + 2, 1), Canvas.OUTLINE)
	img.fill_rect(Rect2i(o.x - 1, o.y - 1, 1, Tiles.INNER_PX.y + 2), Canvas.OUTLINE)
	img.fill_rect(Rect2i(inner_end.x, o.y - 1, 1, Tiles.INNER_PX.y + 2), Canvas.OUTLINE)


## Oclusión ambiental: el suelo se oscurece junto a los muros (más bajo el muro superior).
static func _paint_floor_shadows(img: Image) -> void:
	var o: Vector2i = Tiles.INNER_ORIGIN
	var e: Vector2i = o + Tiles.INNER_PX
	for y: int in range(o.y, e.y):
		for x: int in range(o.x, e.x):
			var d_top: float = float(y - o.y)
			var d_side: float = minf(float(x - o.x), float(e.x - 1 - x))
			var d_bot: float = float(e.y - 1 - y)
			var shade: float = 0.0
			shade = maxf(shade, (1.0 - d_top / 22.0) * 0.55)
			shade = maxf(shade, (1.0 - d_side / 14.0) * 0.4)
			shade = maxf(shade, (1.0 - d_bot / 8.0) * 0.25)
			# Viñeta suave hacia las esquinas
			var cx: float = (x - (o.x + e.x) * 0.5) / (Tiles.INNER_PX.x * 0.5)
			var cy: float = (y - (o.y + e.y) * 0.5) / (Tiles.INNER_PX.y * 0.5)
			shade = maxf(shade, clampf((cx * cx + cy * cy - 0.75) * 0.35, 0.0, 0.3))
			if shade <= 0.01:
				continue
			# Tramado en vez de degradado continuo: mantiene el look pixel art.
			var q: float = snappedf(shade, 0.08)
			if (x + y) % 2 == 0 and shade - q > 0.0:
				q += 0.08
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color("0b0710"), q))


# ============================================================================ tiles de plantilla

static func build_tile_atlas(th: Dictionary) -> Image:
	var img: Image = Image.create(Tiles.ATLAS_COLUMNS * T, Tiles.ATLAS_ROWS * T, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_put(img, Tiles.ROCK, obstacle(th, 0))
	_put(img, Tiles.ROCK_ALT, obstacle(th, 1))
	_put(img, Tiles.ROCK_ALT2, obstacle(th, 2))
	_put(img, Tiles.SPIKES, _spikes(th))
	_put(img, Tiles.PIT, _pit(th, false))
	_put(img, Tiles.PIT_EDGE, _pit(th, true))
	return img


static func _put(atlas: Image, cell: Vector2i, tile: Canvas) -> void:
	atlas.blend_rect(tile.img, Rect2i(Vector2i.ZERO, tile.img.get_size()), cell * T)


## Obstáculo de 32x32 según el estilo del tema (roca, barril, caja, cristal).
static func obstacle(th: Dictionary, variant: int) -> Canvas:
	var c: Canvas = Canvas.new(T, T)
	var col: Color = th["rock"]
	# Sombra proyectada
	c.ellipse(16.5, 26.5, 13, 4.5, Color(0, 0, 0, 0.35))
	var style: String = th["rock_style"]
	if variant == 2:
		style = "rock"
	match style:
		"barrel":
			if variant == 0:
				var wood: Color = Color("9a6438")
				c.shaded_box(5, 4, 22, 24, wood, 5)
				for x: int in [10, 16, 22]:
					c.vline(x, 6, 26, Canvas.darker(wood, 0.3))
				for y: int in [8, 22]:
					c.hline(5, 26, y, Color("4f4857"))
					c.hline(5, 26, y + 1, Color("8a8292"))
				c.ellipse(16, 5, 10, 2.5, Canvas.lighter(wood, 0.15))
			else:
				_crate(c, Color("9a6c42"))
		"crate":
			if variant == 0:
				_crate(c, Color("7a7064"))
			else:
				# Garrafa de vidrio rota
				c.shaded_ellipse(16, 17, 11, 10, Color("9fd8c8"), true)
				c.shaded_box(12, 3, 8, 6, Color("9fd8c8"), 2)
				c.shaded_ellipse(16, 21, 8, 5, th["accent"], true)
		"crystal":
			if variant == 0:
				var cr: Color = th["accent"]
				c.shaded_polygon(PackedVector2Array([Vector2(16, 1), Vector2(23, 10), Vector2(21, 27), Vector2(11, 27), Vector2(9, 10)]), cr)
				c.shaded_polygon(PackedVector2Array([Vector2(7, 12), Vector2(11, 16), Vector2(10, 27), Vector2(4, 27), Vector2(3, 18)]), Canvas.darker(cr, 0.15))
				c.vline(14, 6, 20, Canvas.lighter(cr, 0.45))
			else:
				_boulder(c, col, variant)
		_:
			_boulder(c, col, variant)
	c.outline()
	return c


static func _boulder(c: Canvas, col: Color, variant: int) -> void:
	c.shaded_ellipse(16, 17, 13, 11, col, false)
	c.shaded_ellipse(11 + variant * 6, 12, 7, 6, Canvas.lighter(col, 0.05), false)
	# Vetas y grietas
	c.line(8, 18, 13, 22, Canvas.darker(col, 0.4))
	c.line(19, 9, 22, 14, Canvas.darker(col, 0.4))
	c.px(10, 10, Canvas.lighter(col, 0.4))
	c.px(11, 10, Canvas.lighter(col, 0.4))


static func _crate(c: Canvas, wood: Color) -> void:
	c.shaded_box(4, 5, 24, 23, wood, 1)
	var dark: Color = Canvas.darker(wood, 0.35)
	c.hline(4, 27, 5, Canvas.lighter(wood, 0.2))
	for y: int in [11, 17, 23]:
		c.hline(5, 26, y, dark)
	c.line(6, 7, 25, 26, dark)
	c.line(7, 7, 26, 26, Canvas.lighter(wood, 0.15))
	for p: Vector2i in [Vector2i(6, 7), Vector2i(25, 7), Vector2i(6, 25), Vector2i(25, 25)]:
		c.px(p.x, p.y, Color("c8c0d0"))


static func _spikes(th: Dictionary) -> Canvas:
	var c: Canvas = Canvas.new(T, T)
	# Placa base
	c.shaded_box(2, 3, 28, 27, Color("3a3442"), 2)
	var steel: Color = Color("b9b2bf")
	for row: int in 2:
		for col: int in 3:
			var bx: float = 7 + col * 9 + (4.5 if row == 1 else 0.0) - (4.5 if row == 1 and col == 2 else 0.0)
			var by: float = 13 + row * 11
			if row == 1 and col == 2:
				continue
			c.ellipse(bx, by + 1, 4, 1.5, Color(0, 0, 0, 0.5))
			c.shaded_polygon(PackedVector2Array([Vector2(bx - 3.5, by), Vector2(bx + 3.5, by), Vector2(bx, by - 9)]), steel)
			c.px(int(bx) - 1, int(by) - 6, Color.WHITE)
	c.outline()
	return c


static func _pit(th: Dictionary, edge: bool) -> Canvas:
	var c: Canvas = Canvas.new(T, T)
	var col: Color = th["pit"]
	c.rect(0, 0, T, T, col)
	for i: int in 10:
		var x: int = int(PixelArt.hash_noise(i, 3, 461) * T)
		var y: int = int(PixelArt.hash_noise(i, 7, 462) * T)
		c.px(x, y, Canvas.lighter(col, 0.08))
	if edge:
		# Borde del suelo cortado: se ve la pared interior del foso.
		var wall: Color = th["floor"]
		var r: Array[Color] = Canvas.ramp(wall)
		c.rect(0, 0, T, 2, r[3])
		c.rect(0, 2, T, 6, r[1])
		c.rect(0, 8, T, 3, r[0])
		for x: int in range(0, T, 6):
			c.vline(x + 2, 2, 7, r[0])
		for y: int in range(11, 20):
			for x: int in T:
				if (x + y) % (y - 9) == 0:
					c.px(x, y, r[0].lerp(col, float(y - 11) / 9.0))
	return c


# ============================================================================ puertas

## Puerta orientada hacia arriba (el nodo la rota). 64x48: marco de piedra que invade el muro
## y hueco que da al interior en el borde inferior. state: "open", "closed", "locked".
## `marked` (modo daltonismo) añade un emblema claro con el símbolo del tipo de sala.
static func door(th: Dictionary, accent: Color, state: String, kind: int, marked: bool = false) -> Canvas:
	var c: Canvas = Canvas.new(64, 48)
	var stone: Color = Canvas.lighter(th["wall"], 0.12)
	var is_boss: bool = kind == FloorLayout.RoomKind.BOSS
	var is_treasure: bool = kind == FloorLayout.RoomKind.TREASURE
	if is_treasure:
		stone = Color("c8a048")
	elif is_boss:
		stone = Color("7a3038")
	elif kind == FloorLayout.RoomKind.ALTAR:
		stone = Color("4a4058")
	elif kind == FloorLayout.RoomKind.GAMBLE:
		stone = Color("8a5a2e")
	elif kind == FloorLayout.RoomKind.CRUCIBLE:
		stone = Color("4a2a3a")
	elif kind == FloorLayout.RoomKind.LAB:
		stone = Color("4a7a68")
	elif kind == FloorLayout.RoomKind.TRANSMUTE:
		stone = Color("4a5478")
	# Marco: arco de piedra
	c.shaded_box(4, 6, 56, 42, stone, 3)
	c.shaded_ellipse(32, 12, 26, 10, stone, false)
	# Dovelas del arco
	for i: int in 7:
		var a: float = PI + PI * (i + 0.5) / 7.0
		c.line(32 + int(cos(a) * 18), 16 + int(sin(a) * 9), 32 + int(cos(a) * 25), 13 + int(sin(a) * 11), Canvas.darker(stone, 0.4))
	# Piedra clave con color de acento
	c.shaded_box(27, 0, 10, 9, accent, 1)
	# Hueco
	var hole: PackedVector2Array = PackedVector2Array()
	for i: int in 13:
		var a2: float = PI + PI * i / 12.0
		hole.append(Vector2(32 + cos(a2) * 15, 22 + sin(a2) * 11))
	hole.append(Vector2(47, 48))
	hole.append(Vector2(17, 48))
	c.polygon(hole, Color("0a070e"))
	# Luz que sale del otro lado
	c.ellipse(32, 46, 12, 4, Color(1.0, 0.9, 0.7, 0.08))
	if state != "open":
		# Hojas de madera con herrajes
		var wood: Color = Color("7a4a2a")
		var leaf: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in hole:
			leaf.append(p)
		c.shaded_polygon(leaf, wood)
		c.vline(32, 12, 47, Canvas.darker(wood, 0.5))
		for x: int in [22, 27, 37, 42]:
			c.vline(x, 14, 47, Canvas.darker(wood, 0.25))
		for y: int in [20, 38]:
			c.hline(18, 46, y, Color("4f4857"))
			c.hline(18, 46, y + 1, Color("8a8292"))
		if state == "locked":
			c.shaded_box(28, 26, 9, 9, Color("f0c548"), 2)
			c.rect(31, 29, 3, 4, Color("3a2a10"))
			c.ellipse(32.5, 26, 3, 3, Color("b58a1c"))
			c.ellipse(32.5, 26, 1.5, 1.5, Color("0a070e"))
	if is_boss:
		# Cuernos y calavera sobre la puerta de jefe
		for side: int in [-1, 1]:
			c.shaded_polygon(PackedVector2Array([Vector2(32 + side * 14, 8), Vector2(32 + side * 22, 6), Vector2(32 + side * 30, -2)]), Color("e8dcc8"))
		c.shaded_ellipse(32, 4, 5, 4.5, Color("e8dcc8"), false)
		c.rect(29, 3, 2, 2, Color("0a070e"))
		c.rect(34, 3, 2, 2, Color("0a070e"))
	elif kind == FloorLayout.RoomKind.ALTAR:
		# Velas encendidas a los lados del arco
		for x: int in [8, 53]:
			c.shaded_box(x, 2, 3, 7, Color("e8dcc8"), 1)
			c.px(x + 1, 1, Color("ffb03a"))
			c.px(x + 1, 0, Color("fff1a8"))
	elif kind == FloorLayout.RoomKind.GAMBLE:
		# Dos monedas sobre la piedra clave
		for x: int in [21, 40]:
			c.shaded_ellipse(x + 0.5, 4.5, 3.0, 3.0, Color("f0c548"), true)
	elif kind == FloorLayout.RoomKind.CRUCIBLE:
		# Braseros a los lados y gotas de metal fundido que caen del arco
		for x: int in [7, 52]:
			c.shaded_box(x, 4, 5, 4, Color("3a3040"), 1)
			c.shaded_ellipse(x + 2.5, 2.0, 2.5, 2.5, Color("ff8a3a"), false)
			c.px(x + 2, 1, Color("fff1a8"))
		for x: int in [22, 42]:
			c.vline(x, 9, 12, Color("e0404f"))
			c.px(x, 13, Color("ff8a3a"))
	elif kind == FloorLayout.RoomKind.LAB:
		# Dos matraces de cristal con reactivo verde
		for x: int in [10, 54]:
			c.shaded_box(x - 1, 0, 3, 3, Color("c8d8e0"), 0)
			c.shaded_ellipse(x + 0.5, 6.0, 3.5, 3.0, Color("9fd8e8"), true)
			c.ellipse(x + 0.5, 7.0, 2.5, 1.6, Color("7bd389"))
	elif kind == FloorLayout.RoomKind.TRANSMUTE:
		# Anillos de transmutación con un triángulo dentro
		for x: int in [10, 54]:
			for i: int in 16:
				var a3: float = TAU * i / 16.0
				c.px(x + roundi(cos(a3) * 4.0), 5 + roundi(sin(a3) * 4.0), Color("9fb4ff"))
			c.line(x, 2, x - 3, 7, Color("dfe6ff"))
			c.line(x, 2, x + 3, 7, Color("dfe6ff"))
			c.hline(x - 3, x + 3, 7, Color("dfe6ff"))
	if marked:
		_door_emblem(c, kind)
	c.outline()
	return c


## Emblema sobre la clave del arco: corona (tesoro), moneda (tienda), espadas cruzadas
## (desafío), rombo (secreta). La de jefe ya se distingue por los cuernos y la calavera.
static func _door_emblem(c: Canvas, kind: int) -> void:
	var ink: Color = Color("1a1420")
	match kind:
		FloorLayout.RoomKind.TREASURE:
			c.shaded_box(24, 0, 16, 11, Color("f2e9d8"), 1)
			c.polygon(PackedVector2Array([Vector2(27, 9), Vector2(27, 3), Vector2(29.5, 6), Vector2(32, 1.5),
				Vector2(34.5, 6), Vector2(37, 3), Vector2(37, 9)]), ink)
		FloorLayout.RoomKind.SHOP:
			c.shaded_box(24, 0, 16, 11, Color("f2e9d8"), 1)
			c.ellipse(32, 5.5, 4, 4, ink)
			c.ellipse(32, 5.5, 2, 2, Color("f2e9d8"))
			c.px(32, 5, ink)
		FloorLayout.RoomKind.CHALLENGE:
			c.shaded_box(24, 0, 16, 11, Color("f2e9d8"), 1)
			c.line(27, 1, 36, 9, ink)
			c.line(28, 1, 37, 9, ink)
			c.line(36, 1, 27, 9, ink)
			c.line(37, 1, 28, 9, ink)
		FloorLayout.RoomKind.SECRET:
			c.shaded_box(24, 0, 16, 11, Color("f2e9d8"), 1)
			c.polygon(PackedVector2Array([Vector2(32, 1), Vector2(37, 5.5), Vector2(32, 10), Vector2(27, 5.5)]), ink)
			c.polygon(PackedVector2Array([Vector2(32, 4), Vector2(33.5, 5.5), Vector2(32, 7), Vector2(30.5, 5.5)]), Color("f2e9d8"))
		FloorLayout.RoomKind.CRUCIBLE:
			# Caldero con una gota encima
			c.shaded_box(24, 0, 16, 11, Color("f2e9d8"), 1)
			c.polygon(PackedVector2Array([Vector2(27, 5), Vector2(37, 5), Vector2(35, 10), Vector2(29, 10)]), ink)
			c.px(32, 1, ink)
			c.rect(31, 2, 3, 2, ink)
		FloorLayout.RoomKind.LAB:
			# Matraz
			c.shaded_box(24, 0, 16, 11, Color("f2e9d8"), 1)
			c.rect(31, 1, 3, 4, ink)
			c.polygon(PackedVector2Array([Vector2(30, 5), Vector2(34, 5), Vector2(37, 10), Vector2(27, 10)]), ink)
		FloorLayout.RoomKind.TRANSMUTE:
			# Círculo con un punto (anillo de transmutación)
			c.shaded_box(24, 0, 16, 11, Color("f2e9d8"), 1)
			c.ellipse(32, 5.5, 4.5, 4.5, ink)
			c.ellipse(32, 5.5, 3, 3, Color("f2e9d8"))
			c.rect(31, 4, 2, 3, ink)


# ============================================================================ decoración

## Dibujo en el suelo de una sala de alquimia, bajo sus pedestales o su pila.
## Crisol: anillo chamuscado con grietas de brasa que une los dos pedestales (160x72).
## Laboratorio: alfombra de trabajo con símbolos bajo los tres pedestales (300x60).
## Pila: círculo de transmutación con triángulo y cuadrado inscritos (128x84).
static func alchemy_floor(kind: int, _th: Dictionary) -> Canvas:
	match kind:
		FloorLayout.RoomKind.CRUCIBLE:
			var c: Canvas = Canvas.new(160, 72)
			var scorch: Color = Color(0.08, 0.03, 0.04, 0.45)
			c.ellipse(80, 36, 78, 34, scorch)
			c.ellipse(80, 36, 70, 28, Color(0.1, 0.04, 0.05, 0.25))
			_ring(c, 80, 36, 74, 31, Color(0.75, 0.2, 0.25, 0.55))
			_ring(c, 80, 36, 62, 25, Color(0.75, 0.2, 0.25, 0.35))
			# Grietas de brasa entre los dos pedestales
			var p: Vector2i = Vector2i(24, 34)
			for i: int in 112:
				c.px(p.x, p.y, Color(1.0, 0.45, 0.2, 0.55) if i % 3 != 0 else Color(1.0, 0.75, 0.3, 0.6))
				p.x += 1
				if PixelArt.hash_noise(i, 5, 611) > 0.7:
					p.y = clampi(p.y + (1 if PixelArt.hash_noise(i, 6, 612) > 0.5 else -1), 30, 42)
			for x: int in [44, 116]:
				c.line(x, 22, x + 6, 30, Color(1.0, 0.45, 0.2, 0.4))
				c.line(x, 50, x - 5, 42, Color(1.0, 0.45, 0.2, 0.4))
			return c
		FloorLayout.RoomKind.LAB:
			var c2: Canvas = Canvas.new(300, 60)
			var cloth: Color = Color(0.22, 0.32, 0.3, 0.55)
			c2.rect(4, 6, 292, 48, cloth)
			c2.rect(8, 10, 284, 40, Color(0.28, 0.42, 0.38, 0.45))
			for x: int in range(4, 296, 2):
				c2.px(x, 6, Color(0.78, 0.66, 0.35, 0.6))
				c2.px(x, 53, Color(0.78, 0.66, 0.35, 0.6))
			# Flecos
			for x2: int in range(6, 296, 4):
				c2.vline(x2, 54, 57, Color(0.78, 0.66, 0.35, 0.45))
				c2.vline(x2, 2, 5, Color(0.78, 0.66, 0.35, 0.45))
			# Símbolos de los cuatro elementos entre los pedestales
			var ink: Color = Color(0.85, 0.8, 0.6, 0.5)
			for cx: int in [86, 214]:
				c2.line(cx - 6, 36, cx, 24, ink)
				c2.line(cx + 6, 36, cx, 24, ink)
				c2.hline(cx - 6, cx + 6, 36, ink)
				c2.hline(cx - 4, cx + 4, 31, ink)
			for cx2: int in [22, 278]:
				_ring(c2, cx2, 30, 7, 7, ink)
				c2.px(cx2, 30, ink)
			return c2
		FloorLayout.RoomKind.TRANSMUTE:
			var c3: Canvas = Canvas.new(128, 84)
			var glow: Color = Color(0.45, 0.6, 1.0, 0.18)
			c3.ellipse(64, 42, 62, 40, glow)
			var line_col: Color = Color(0.62, 0.74, 1.0, 0.6)
			_ring(c3, 64, 42, 60, 38, line_col)
			_ring(c3, 64, 42, 52, 32, Color(0.62, 0.74, 1.0, 0.4))
			# Triángulo y cuadrado inscritos
			var tri: Array[Vector2i] = [Vector2i(64, 10), Vector2i(109, 58), Vector2i(19, 58)]
			for i: int in 3:
				c3.line(tri[i].x, tri[i].y, tri[(i + 1) % 3].x, tri[(i + 1) % 3].y, line_col)
			var sq: Array[Vector2i] = [Vector2i(37, 25), Vector2i(91, 25), Vector2i(91, 59), Vector2i(37, 59)]
			for i2: int in 4:
				c3.line(sq[i2].x, sq[i2].y, sq[(i2 + 1) % 4].x, sq[(i2 + 1) % 4].y, Color(0.62, 0.74, 1.0, 0.35))
			# Marcas en el anillo
			for i3: int in 12:
				var a: float = TAU * i3 / 12.0
				c3.rect(64 + roundi(cos(a) * 56) - 1, 42 + roundi(sin(a) * 35) - 1, 2, 2, Color(0.85, 0.9, 1.0, 0.55))
			return c3
	return Canvas.new(1, 1)


## Anillo de 1 px (elipse sin relleno).
static func _ring(c: Canvas, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	var steps: int = int(maxf(rx, ry) * 7.0)
	var done: Dictionary = {}
	for i: int in steps:
		var a: float = TAU * i / steps
		var p: Vector2i = Vector2i(roundi(cx + cos(a) * rx), roundi(cy + sin(a) * ry))
		if not done.has(p):
			done[p] = true
			c.px(p.x, p.y, col)

static func decal(kind: String, th: Dictionary, variant: int) -> Canvas:
	var c: Canvas = Canvas.new(T, T)
	var floor_col: Color = th["floor"]
	var dark: Color = Canvas.darker(floor_col, 0.45)
	var accent: Color = th["accent"]
	match kind:
		"crack":
			var p: Vector2i = Vector2i(4 + variant * 3, 6)
			for i: int in 22:
				c.px(p.x, p.y, dark)
				if i % 4 == 0:
					c.px(p.x + 1, p.y, Canvas.lighter(floor_col, 0.15))
				p += Vector2i(1, 1 if PixelArt.hash_noise(i, variant, 471) > 0.4 else 0)
				if i == 10:
					var q: Vector2i = p
					for j: int in 6:
						c.px(q.x, q.y, dark)
						q += Vector2i(-1, 1)
		"stain", "puddle", "ash":
			var col: Color = Color(0, 0, 0, 0.22)
			if kind == "puddle":
				col = Color(accent.r, accent.g, accent.b, 0.35)
			elif kind == "ash":
				col = Color(0.75, 0.72, 0.7, 0.25)
			c.ellipse(16, 18, 12 - variant, 6, col)
			c.ellipse(9, 15, 5, 3, col)
			c.ellipse(23, 21, 4, 2.5, col)
			if kind == "puddle":
				c.hline(10, 14, 16, Color(1, 1, 1, 0.35))
		"straw":
			for i: int in 9:
				var x: int = 6 + int(PixelArt.hash_noise(i, variant, 472) * 20)
				var y: int = 10 + int(PixelArt.hash_noise(variant, i, 473) * 14)
				c.line(x, y, x + 5, y - 2 + i % 3, Color("c8a050") if i % 2 == 0 else Color("9a7a3a"))
		"bones":
			var bone: Color = Color("e0d6c4")
			c.line(8, 20, 22, 12, bone)
			c.line(8, 21, 22, 13, Canvas.darker(bone, 0.2))
			c.shaded_ellipse(7.5, 20.5, 2, 2, bone, false)
			c.shaded_ellipse(22.5, 12.5, 2, 2, bone, false)
			c.line(12, 24, 20, 24, bone)
			c.outline(Color(0, 0, 0, 0.5), false)
		"skull":
			var bone2: Color = Color("e0d6c4")
			c.shaded_ellipse(16, 15, 7, 6.5, bone2, false)
			c.shaded_box(12, 18, 8, 5, bone2, 1)
			c.rect(12, 14, 3, 3, Color("1a1420"))
			c.rect(17, 14, 3, 3, Color("1a1420"))
			c.px(16, 18, Color("1a1420"))
			c.outline(Color(0, 0, 0, 0.6), false)
		"cobweb":
			var web: Color = Color(0.9, 0.9, 0.95, 0.45)
			for i: int in 5:
				var a: float = PI * 0.5 * i / 4.0
				c.line(0, 0, int(cos(a) * 30), int(sin(a) * 30), web)
			for rr: int in [8, 15, 22]:
				for i: int in 20:
					var a3: float = PI * 0.5 * i / 19.0
					c.px(int(cos(a3) * rr), int(sin(a3) * rr), web)
		"bottle", "glass":
			var g: Color = Color("8fd0c0") if kind == "glass" else Color("6a8a4a")
			if kind == "bottle":
				c.shaded_ellipse(16, 18, 9, 4.5, g, true)
				c.shaded_box(23, 16, 6, 4, g, 1)
				c.ellipse(13, 21, 6, 2, Color(accent.r, accent.g, accent.b, 0.4))
			else:
				for i: int in 5:
					var x2: int = 6 + i * 5
					var y2: int = 12 + (i * 7) % 12
					c.polygon(PackedVector2Array([Vector2(x2, y2), Vector2(x2 + 4, y2 + 1), Vector2(x2 + 1, y2 + 4)]), g)
					c.px(x2 + 1, y2 + 1, Color.WHITE)
			c.outline(Color(0, 0, 0, 0.6), false)
		"moss":
			for i: int in 26:
				var x3: int = 4 + int(PixelArt.hash_noise(i, variant, 474) * 24)
				var y3: int = 8 + int(PixelArt.hash_noise(variant, i, 475) * 18)
				c.ellipse(x3, y3, 2.5, 1.8, Color(accent.r * 0.7, accent.g * 0.8, accent.b * 0.6, 0.55))
		"rubble":
			for i: int in 5:
				var x4: float = 6 + PixelArt.hash_noise(i, variant, 476) * 20
				var y4: float = 10 + PixelArt.hash_noise(variant, i, 477) * 14
				c.shaded_ellipse(x4, y4, 2.5 + i % 2, 2.0, th["rock"], false)
			c.outline(Color(0, 0, 0, 0.6), false)
		"candle":
			c.ellipse(16, 26, 6, 2, Color(0, 0, 0, 0.35))
			c.shaded_box(13, 14, 6, 12, Color("e8dcc8"), 1)
			c.vline(16, 11, 13, Color("1a1420"))
			c.shaded_ellipse(16, 8, 2.5, 4, Color("f0c548"), true)
			c.px(16, 7, Color.WHITE)
			c.outline(Color(0, 0, 0, 0.6), false)
		"ember":
			c.ellipse(16, 18, 7, 4, Color(0.1, 0.05, 0.05, 0.5))
			for i: int in 4:
				c.px(12 + i * 3, 17 + i % 2, Color("ff8a3a"))
				c.px(13 + i * 2, 19, Color("e85a3a"))
		"crystal":
			var cr: Color = accent
			c.shaded_polygon(PackedVector2Array([Vector2(14, 8), Vector2(18, 12), Vector2(17, 24), Vector2(12, 24), Vector2(11, 12)]), cr)
			c.shaded_polygon(PackedVector2Array([Vector2(20, 14), Vector2(23, 17), Vector2(22, 25), Vector2(18, 25)]), Canvas.darker(cr, 0.2))
			c.outline()
	return c


static func shadow(rx: int, ry: int) -> Canvas:
	var c: Canvas = Canvas.new(rx * 2 + 1, ry * 2 + 1)
	c.ellipse(rx + 0.5, ry + 0.5, rx + 0.5, ry + 0.5, Color(0, 0, 0, 0.22))
	c.ellipse(rx + 0.5, ry + 0.5, rx * 0.7, ry * 0.7, Color(0, 0, 0, 0.18))
	return c


## Mancha irregular blanca (se tiñe con modulate): charcos al morir, quemaduras.
static func splat() -> Canvas:
	var c: Canvas = Canvas.new(28, 28)
	c.ellipse(14, 14, 8, 7, Color.WHITE)
	for i: int in 7:
		var a: float = TAU * i / 7.0 + PixelArt.hash_noise(i, 1, 481)
		var d: float = 7.0 + PixelArt.hash_noise(i, 2, 482) * 5.0
		var r: float = 1.5 + PixelArt.hash_noise(i, 3, 483) * 2.5
		c.ellipse(14 + cos(a) * d, 14 + sin(a) * d * 0.8, r, r * 0.8, Color.WHITE)
	return c


## Antorcha de pared (soporte de hierro y llama). frame 0..2 cambia la forma de la llama.
static func torch(frame: int) -> Canvas:
	var c: Canvas = Canvas.new(14, 24)
	var iron: Color = Color("4f4857")
	c.shaded_box(4, 14, 6, 4, iron, 1)
	c.shaded_box(6, 18, 2, 5, Canvas.darker(iron, 0.2), 0)
	c.shaded_box(3, 12, 8, 3, Color("7a4a2a"), 1)
	var h: float = [7.0, 8.5, 6.5][frame]
	var lean: float = [0.0, 0.8, -0.8][frame]
	c.shaded_ellipse(7 + lean * 0.5, 12 - h * 0.45, 3.4, h * 0.6, Color("ff8a2a"), false)
	c.shaded_ellipse(7 + lean, 11 - h * 0.4, 2.0, h * 0.4, Color("ffd060"), false)
	c.px(int(7 + lean), int(10 - h * 0.3), Color("fffbe6"))
	c.outline()
	return c


## Trampilla hacia la planta siguiente (40x34). open = hueco abierto con escalones.
static func trapdoor(th: Dictionary, open: bool) -> Canvas:
	var c: Canvas = Canvas.new(40, 34)
	var wood: Color = Color("7a4a2a")
	c.shaded_box(0, 0, 40, 34, Canvas.darker(th["floor"], 0.2), 3)
	c.shaded_box(3, 3, 34, 28, Color("4f4857"), 2)
	if open:
		c.rect(6, 6, 28, 22, Color("07050a"))
		for i: int in 3:
			c.shaded_box(8, 8 + i * 6, 24, 4, Canvas.darker(th["floor"], 0.5 + i * 0.1), 1)
		c.ellipse(20, 26, 10, 3, Color(1.0, 0.6, 0.3, 0.15))
	else:
		c.shaded_box(6, 6, 28, 22, wood, 1)
		c.vline(20, 6, 27, Canvas.darker(wood, 0.5))
		for y: int in [10, 23]:
			c.hline(6, 33, y, Color("8a8292"))
		c.shaded_ellipse(16, 17, 2, 2, Color("c8c0d0"), true)
		c.shaded_ellipse(24, 17, 2, 2, Color("c8c0d0"), true)
	c.outline()
	return c
