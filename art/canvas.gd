class_name Canvas
extends RefCounted
## Lienzo de pixel art procedural. Formas con sombreado por volumen (luz arriba-izquierda),
## rampas de color con desplazamiento de tono, tramado en las transiciones y contorno selectivo.
## Todo el arte del juego se construye con estas primitivas.

const OUTLINE: Color = Color("140e1a")
## Dirección de la luz (x derecha, y abajo, z hacia la cámara).
const LIGHT: Vector3 = Vector3(-0.45, -0.62, 0.64)

var img: Image
var w: int
var h: int


func _init(width: int, height: int) -> void:
	w = width
	h = height
	img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))


static func from_image(src: Image) -> Canvas:
	var c: Canvas = Canvas.new(src.get_width(), src.get_height())
	c.img.blit_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i.ZERO)
	return c


# ---------------------------------------------------------------- color

## Rampa de 5 tonos: [sombra profunda, sombra, base, luz, brillo]. Las sombras tiran a violeta
## y las luces a amarillo cálido: da un aspecto mucho más rico que oscurecer/aclarar en gris.
static func ramp(base: Color) -> Array[Color]:
	return [
		_shift(base, -0.42, 0.06),
		_shift(base, -0.2, 0.03),
		base,
		_shift(base, 0.18, -0.025),
		_shift(base, 0.42, -0.05),
	]


static func _shift(c: Color, amount: float, hue_shift: float) -> Color:
	var target: Color = Color("2a1638") if amount < 0.0 else Color("fff4d6")
	var out: Color = c.lerp(target, absf(amount))
	var hh: float = fposmod(out.h + hue_shift * (1.0 if c.h > 0.15 and c.h < 0.75 else -1.0), 1.0)
	out = Color.from_hsv(hh, clampf(out.s * (1.0 + absf(amount) * 0.2), 0.0, 1.0), out.v, c.a)
	return out


static func darker(c: Color, amount: float = 0.25) -> Color:
	return _shift(c, -amount, 0.03)


static func lighter(c: Color, amount: float = 0.25) -> Color:
	return _shift(c, amount, -0.02)


# ---------------------------------------------------------------- píxeles

func px(x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= w or y >= h:
		return
	if c.a >= 0.999:
		img.set_pixel(x, y, c)
	elif c.a > 0.0:
		var under: Color = img.get_pixel(x, y)
		if under.a <= 0.0:
			img.set_pixel(x, y, c)
		else:
			var a: float = c.a + under.a * (1.0 - c.a)
			var rgb: Color = (c * c.a + under * under.a * (1.0 - c.a)) / a
			img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, a))


func get_px(x: int, y: int) -> Color:
	if x < 0 or y < 0 or x >= w or y >= h:
		return Color(0, 0, 0, 0)
	return img.get_pixel(x, y)


func opaque(x: int, y: int) -> bool:
	return get_px(x, y).a > 0.5


func rect(x: int, y: int, rw: int, rh: int, c: Color) -> void:
	for yy: int in range(y, y + rh):
		for xx: int in range(x, x + rw):
			px(xx, yy, c)


func hline(x0: int, x1: int, y: int, c: Color) -> void:
	for x: int in range(mini(x0, x1), maxi(x0, x1) + 1):
		px(x, y, c)


func vline(x: int, y0: int, y1: int, c: Color) -> void:
	for y: int in range(mini(y0, y1), maxi(y0, y1) + 1):
		px(x, y, c)


func line(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	while true:
		px(x0, y0, c)
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy


# ---------------------------------------------------------------- formas

func ellipse(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y: int in range(int(floor(cy - ry)), int(ceil(cy + ry)) + 1):
		for x: int in range(int(floor(cx - rx)), int(ceil(cx + rx)) + 1):
			var nx: float = (x + 0.5 - cx) / rx
			var ny: float = (y + 0.5 - cy) / ry
			if nx * nx + ny * ny <= 1.0:
				px(x, y, c)


## Elipse con volumen: se ilumina como una esfera. `gloss` añade un brillo especular.
func shaded_ellipse(cx: float, cy: float, rx: float, ry: float, base: Color, gloss: bool = true, flat: float = 0.0) -> void:
	var r: Array[Color] = ramp(base)
	var light: Vector3 = LIGHT.normalized()
	for y: int in range(int(floor(cy - ry)), int(ceil(cy + ry)) + 1):
		for x: int in range(int(floor(cx - rx)), int(ceil(cx + rx)) + 1):
			var nx: float = (x + 0.5 - cx) / rx
			var ny: float = (y + 0.5 - cy) / ry
			var d2: float = nx * nx + ny * ny
			if d2 > 1.0:
				continue
			var n: Vector3 = Vector3(nx, ny, sqrt(1.0 - d2)).lerp(Vector3(0, 0, 1), flat).normalized()
			var l: float = n.dot(light)
			px(x, y, _tone(r, l, x, y, gloss))


## Caja redondeada con volumen (cara superior iluminada, inferior en sombra, bordes con rampa).
func shaded_box(x: int, y: int, bw: int, bh: int, base: Color, radius: int = 2, top_light: bool = true) -> void:
	var r: Array[Color] = ramp(base)
	for yy: int in range(y, y + bh):
		for xx: int in range(x, x + bw):
			if not _in_round_rect(xx, yy, x, y, bw, bh, radius):
				continue
			var fx: float = (xx + 0.5 - x) / bw * 2.0 - 1.0
			var fy: float = (yy + 0.5 - y) / bh * 2.0 - 1.0
			var l: float = -fx * 0.35 - fy * (0.55 if top_light else 0.2) + 0.2
			# Bordes: rim de luz arriba-izquierda, sombra abajo-derecha.
			if yy == y + bh - 1 or xx == x + bw - 1:
				l -= 0.6
			elif yy == y or xx == x:
				l += 0.35
			px(xx, yy, _tone(r, l, xx, yy, false))


func _in_round_rect(xx: int, yy: int, x: int, y: int, bw: int, bh: int, radius: int) -> bool:
	if radius <= 0:
		return true
	var cx: float = clampf(xx + 0.5, x + radius, x + bw - radius)
	var cy: float = clampf(yy + 0.5, y + radius, y + bh - radius)
	return Vector2(xx + 0.5 - cx, yy + 0.5 - cy).length() <= radius + 0.01


## Polígono relleno (puntos en píxeles).
func polygon(points: PackedVector2Array, c: Color) -> void:
	var bb: Rect2 = Rect2(points[0], Vector2.ZERO)
	for p: Vector2 in points:
		bb = bb.expand(p)
	for y: int in range(int(floor(bb.position.y)), int(ceil(bb.end.y)) + 1):
		for x: int in range(int(floor(bb.position.x)), int(ceil(bb.end.x)) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), points):
				px(x, y, c)


## Polígono con degradado vertical de la rampa (arriba claro, abajo oscuro).
func shaded_polygon(points: PackedVector2Array, base: Color) -> void:
	var r: Array[Color] = ramp(base)
	var bb: Rect2 = Rect2(points[0], Vector2.ZERO)
	for p: Vector2 in points:
		bb = bb.expand(p)
	for y: int in range(int(floor(bb.position.y)), int(ceil(bb.end.y)) + 1):
		for x: int in range(int(floor(bb.position.x)), int(ceil(bb.end.x)) + 1):
			if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), points):
				continue
			var fx: float = (x - bb.position.x) / maxf(1.0, bb.size.x) * 2.0 - 1.0
			var fy: float = (y - bb.position.y) / maxf(1.0, bb.size.y) * 2.0 - 1.0
			px(x, y, _tone(r, -fx * 0.3 - fy * 0.6 + 0.15, x, y, false))


## Valor de luz -> tono de la rampa, con tramado de tablero en las fronteras.
func _tone(r: Array[Color], l: float, x: int, y: int, gloss: bool) -> Color:
	var checker: bool = (x + y) % 2 == 0
	if gloss and l > 0.9:
		return r[4]
	if l > 0.55:
		return r[3] if not (l < 0.6 and checker) else r[2]
	if l > 0.05:
		return r[2] if not (l < 0.1 and checker) else r[1]
	if l > -0.45:
		return r[1] if not (l < -0.4 and checker) else r[0]
	return r[0]


# ---------------------------------------------------------------- acabados

## Contorno exterior de 1 px. Con `selective`, el color sale del píxel vecino oscurecido
## (contorno "sel-out"): más suave arriba-izquierda y más duro abajo-derecha.
func outline(color: Color = OUTLINE, selective: bool = true) -> void:
	var src: Image = img.duplicate()
	for y: int in h:
		for x: int in w:
			if src.get_pixel(x, y).a > 0.5:
				continue
			var neighbor: Color = Color(0, 0, 0, 0)
			var found: bool = false
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var c: Color = src.get_pixel(nx, ny)
				if c.a > 0.5:
					neighbor = c
					found = true
					break
			if not found:
				continue
			var out: Color = color
			if selective:
				var soft: bool = y < h / 2 and x < w / 2
				out = color.lerp(darker(neighbor, 0.6), 0.35 if soft else 0.15)
			img.set_pixel(x, y, out)


## Sombra interior en la parte inferior de cada columna opaca (da peso a la figura).
func bottom_shade(rows: int = 1, amount: float = 0.2) -> void:
	for x: int in w:
		var count: int = 0
		for y: int in range(h - 1, -1, -1):
			var c: Color = img.get_pixel(x, y)
			if c.a <= 0.5:
				count = 0
				continue
			if count < rows and (y + 1 >= h or img.get_pixel(x, y + 1).a <= 0.5 or count > 0):
				img.set_pixel(x, y, darker(c, amount))
				count += 1


func blit(src: Image, at: Vector2i) -> void:
	img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at)


func blit_canvas(src: Canvas, at: Vector2i) -> void:
	blit(src.img, at)


func flipped() -> Canvas:
	var c: Canvas = Canvas.from_image(img)
	c.img.flip_x()
	return c


func stencil(rows: PackedStringArray, palette: Dictionary, at: Vector2i) -> void:
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			var ch: String = row[x]
			if palette.has(ch):
				px(at.x + x, at.y + y, palette[ch])


func texture() -> ImageTexture:
	return ImageTexture.create_from_image(img)
