class_name PixelArt
extends RefCounted
## Utilidades para crear pixel art original por código.
## Los sprites se definen como "plantillas" de texto: cada carácter es un color de la paleta.
## Un punto `.` es transparente.


static func image_from_stencil(rows: PackedStringArray, palette: Dictionary) -> Image:
	var h: int = rows.size()
	var w: int = rows[0].length()
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y: int in h:
		var row: String = rows[y]
		for x: int in w:
			var c: String = row[x]
			if palette.has(c):
				img.set_pixel(x, y, palette[c])
	return img


static func from_stencil(rows: PackedStringArray, palette: Dictionary) -> ImageTexture:
	return ImageTexture.create_from_image(image_from_stencil(rows, palette))


## Círculo relleno con contorno de 1 px. Diámetro = radius * 2 + 1.
static func circle(radius: int, fill: Color, outline: Color) -> ImageTexture:
	var size: int = radius * 2 + 1
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(x - radius, y - radius).length()
			if d <= radius - 1.0:
				img.set_pixel(x, y, fill)
			elif d <= radius + 0.3:
				img.set_pixel(x, y, outline)
	return ImageTexture.create_from_image(img)


## Rectángulo relleno con contorno de 1 px.
static func rect(w: int, h: int, fill: Color, outline: Color) -> ImageTexture:
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(outline)
	img.fill_rect(Rect2i(1, 1, w - 2, h - 2), fill)
	return ImageTexture.create_from_image(img)


## Píxel sólido 1x1 (útil para partículas y barras).
static func pixel(color: Color) -> ImageTexture:
	var img: Image = Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(color)
	return ImageTexture.create_from_image(img)


## Ruido determinista por coordenada, en [0, 1). Para moteado de suelos y rocas.
static func hash_noise(x: int, y: int, salt: int = 0) -> float:
	var n: int = x * 374761393 + y * 668265263 + salt * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xFFFF) / 65536.0


## Oscurece o aclara un color por un factor (-1..1).
static func shade(c: Color, amount: float) -> Color:
	if amount >= 0.0:
		return c.lerp(Color.WHITE, amount)
	return c.lerp(Color.BLACK, -amount)


## Silueta: todos los píxeles opacos pasan a `color` (destello al recibir daño).
static func silhouette(src: Image, color: Color) -> ImageTexture:
	var img: Image = Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	for y: int in src.get_height():
		for x: int in src.get_width():
			if src.get_pixel(x, y).a > 0.5:
				img.set_pixel(x, y, color)
	return ImageTexture.create_from_image(img)


## Pega `src` sobre `dst` en la posición dada, respetando el alfa.
static func blit(dst: Image, src: Image, pos: Vector2i) -> void:
	dst.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), pos)
