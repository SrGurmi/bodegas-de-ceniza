class_name Sprites
extends RefCounted
## Definiciones de todo el pixel art original del juego.
## Personajes y objetos como plantillas de texto; tiles del escenario de forma procedural.

const TILE: int = 16

# Paleta general de las bodegas: piedra fría, madera vieja y luz de alquimia.
const PAL: Dictionary = {
	"k": Color("1a1420"),  # contorno
	"w": Color("f2e9d8"),  # blanco hueso
	"s": Color("e8b596"),  # piel
	"S": Color("c47d5e"),  # piel sombra
	"b": Color("4a6fb5"),  # túnica azul
	"B": Color("2f4a85"),  # túnica sombra
	"g": Color("7bd389"),  # esencia verde
	"G": Color("3f8f52"),  # esencia sombra
	"y": Color("f0c548"),  # oro
	"Y": Color("b58a1c"),  # oro sombra
	"r": Color("d9454f"),  # rojo
	"R": Color("8f2731"),  # rojo sombra
	"p": Color("9b5cc4"),  # violeta
	"P": Color("5d3380"),  # violeta sombra
	"c": Color("7fd7e8"),  # cian cristal
	"m": Color("8a8292"),  # metal / piedra clara
	"M": Color("4f4857"),  # piedra oscura
	"o": Color("c2743a"),  # madera
	"O": Color("7a4522"),  # madera sombra
	"n": Color("8c6b4f"),  # marrón hueso
}

# ----------------------------------------------------------------------------
# Jugador: Nix, aprendiz de alquimista (12x14).
# ----------------------------------------------------------------------------
const PLAYER: PackedStringArray = [
	"....kkkk....",
	"...kppppk...",
	"..kpppppkk..",
	"..kPPPPPPk..",
	"..kssssssk..",
	".kskwkkwksk.",
	".ksskssksSk.",
	"..kssSSsSk..",
	"..kbbbbbbk..",
	".kbbbyybbBk.",
	".kbbbbbbBBk.",
	"..kBBkkBBk..",
	"..kSk..kSk..",
	"..kkk..kkk..",
]

const SHOT: PackedStringArray = [
	".kkk.",
	"kcggk",
	"kgggk",
	"kgGGk",
	".kkk.",
]

# ----------------------------------------------------------------------------
# Interfaz: corazones (7x6).
# ----------------------------------------------------------------------------
const HEART_FULL: PackedStringArray = [
	".kk.kk.",
	"krrkrrk",
	"krwrrrk",
	".krrrk.",
	"..krk..",
	"...k...",
]
const HEART_HALF: PackedStringArray = [
	".kk.kk.",
	"krrkMMk",
	"krwkMMk",
	".krkMk.",
	"..krk..",
	"...k...",
]
const HEART_EMPTY: PackedStringArray = [
	".kk.kk.",
	"kMMkMMk",
	"kMMMMMk",
	".kMMMk.",
	"..kMk..",
	"...k...",
]

# ----------------------------------------------------------------------------
# Recogibles.
# ----------------------------------------------------------------------------
const PICKUPS: Dictionary = {
	"coin": [
		".kkk.",
		"kyYyk",
		"kyyyk",
		"kYwyk",
		"kyYyk",
		".kkk.",
	],
	"coin_big": [
		"..kkk..",
		".kyyyk.",
		"kyYwYyk",
		"kyyyyyk",
		"kyYyYyk",
		".kyyyk.",
		"..kkk..",
	],
	"bomb": [
		"....kk.",
		"...kok.",
		"..kkk..",
		".kMMMk.",
		"kMmMMMk",
		"kMMMMMk",
		".kMMMk.",
		"..kkk..",
	],
	"key": [
		".kkk.",
		"kyyyk",
		"kykyk",
		".kyk.",
		"..ky.",
		"..kyk",
		"..ky.",
		"..kyk",
	],
	"chest": [
		".kkkkkkkk.",
		"koooooook.",
		"kOOOOOOOOk",
		"kooooyoook",
		"kooooyoook",
		"kOOOOOOOOk",
		".kkkkkkkk.",
	],
	"chest_locked": [
		".kkkkkkkk.",
		"kmmmmmmmmk",
		"kMMMMMMMMk",
		"kmmmkykmmk",
		"kmmmkkkmmk",
		"kMMMMMMMMk",
		".kkkkkkkk.",
	],
	"chest_open": [
		"kkkkkkkkkk",
		"kOOOOOOOOk",
		"kkkkkkkkkk",
		"kooooooook",
		"kOOOOOOOOk",
		".kkkkkkkk.",
	],
	"bomb_lit": [
		"....kk.",
		"...krk.",
		"..kkk..",
		".kMMMk.",
		"kMmMMMk",
		"kMMMMMk",
		".kMMMk.",
		"..kkk..",
	],
}

# ----------------------------------------------------------------------------
# Enemigos. Clave = sprite_id de EnemyData.
# ----------------------------------------------------------------------------
const ENEMIES: Dictionary = {
	"limo": [
		"...kkkk...",
		"..kPppPk..",
		".kppppppk.",
		"kpwkppkwpk",
		"kpkkppkkpk",
		"kppppppppk",
		".kPpppPPk.",
		"..kkkkkk..",
	],
	"rata": [
		"........kk",
		".kk....kMk",
		"kmMk..kMk.",
		"kmmmkkmk..",
		"kmrmmmmk..",
		".kmmmmmk..",
		"..kkkkk...",
	],
	"retorta": [
		"...kk.....",
		"..kckk....",
		"..kck.....",
		".kcccckk..",
		"kcccccrck.",
		"kccrrrrck.",
		"kcrrrrrck.",
		".krrrrrk..",
		"..kkkkk...",
	],
	"carnero": [
		".kk....kk.",
		"koOk..kOok",
		"kOOnnnnOOk",
		".knnnnnnk.",
		".knwnnwnk.",
		".knnnnnnk.",
		".knnkknnk.",
		"..kk..kk..",
	],
	"sapo": [
		"...kk..kk.",
		"..kwkkkwk.",
		".kGgggggGk",
		"kggggggggk",
		"kGggggggGk",
		".kGGggGGk.",
		"kkk.kk.kkk",
	],
	"mercurio": [
		"...kkkk...",
		"..kmwmmk..",
		".kmwmmmmk.",
		"kmmmmmmmMk",
		"kmmmmmmMMk",
		"kMmmmMMMMk",
		".kMMMMMMk.",
		"..kkkkkk..",
	],
	"mercurio_small": [
		".kkk.",
		"kmwmk",
		"kmmMk",
		"kMMMk",
		".kkk.",
	],
	"alambique": [
		"...kkk....",
		"..kcckk...",
		"..kccck...",
		".kccccck..",
		"kcpppppck.",
		"kppppppck.",
		"kPpppppPk.",
		".kOoooOk..",
		"..kkkkk...",
	],
	"chispa": [
		"..kyk..",
		".kyyyk.",
		"kyywyyk",
		".kyyyk.",
		"..kyk..",
		"...k...",
	],
	"gusano": [
		"..kkkk....",
		".kmmmmk...",
		"kmwkmwkk..",
		"kmmmmmmmk.",
		".kMmmmmmmk",
		"..kkMMMMk.",
		"....kkkk..",
	],
	"homunculo": [
		"...kkkk...",
		"..ksssk...",
		"..kskksk..",
		"..kssssk..",
		".kkpppkk..",
		"kskppppks.",
		".kkpppkk..",
		"..kk.kk...",
	],
}

# ----------------------------------------------------------------------------
# Tiles del escenario (procedurales). Posiciones en el atlas (columna, fila).
# ----------------------------------------------------------------------------
const ATLAS_COLUMNS: int = 4
const ATLAS_ROWS: int = 6

const FLOOR_BASE: Color = Color("3a3340")
const WALL_BASE: Color = Color("5c4f66")
const ROCK_BASE: Color = Color("857a8a")
const PIT_BASE: Color = Color("0d0a12")
const SPIKE_BASE: Color = Color("b9b2bf")


static func build_tile_atlas() -> Image:
	var img: Image = Image.create(ATLAS_COLUMNS * TILE, ATLAS_ROWS * TILE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_put(img, Vector2i(0, 0), _floor_tile(0))
	_put(img, Vector2i(1, 0), _floor_tile(1))
	_put(img, Vector2i(2, 0), _floor_tile(2, true))
	_put(img, Vector2i(0, 1), _wall_tile(0))
	_put(img, Vector2i(1, 1), _wall_tile(1))
	_put(img, Vector2i(0, 2), _rock_tile(0))
	_put(img, Vector2i(1, 2), _rock_tile(1))
	_put(img, Vector2i(0, 3), _spike_tile())
	_put(img, Vector2i(0, 4), _pit_tile())
	_put(img, Vector2i(1, 4), _pit_edge_tile())
	_put(img, Vector2i(0, 5), _door_slot_tile())
	return img


static func _put(atlas: Image, cell: Vector2i, tile: Image) -> void:
	PixelArt.blit(atlas, tile, cell * TILE)


static func _floor_tile(variant: int, cracked: bool = false) -> Image:
	var img: Image = Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	for y: int in TILE:
		for x: int in TILE:
			var n: float = PixelArt.hash_noise(x, y, 11 + variant)
			var c: Color = FLOOR_BASE
			if n > 0.93:
				c = PixelArt.shade(c, 0.08)
			elif n < 0.06:
				c = PixelArt.shade(c, -0.12)
			# Líneas de losa: borde inferior y derecho un poco más oscuros.
			if x == TILE - 1 or y == TILE - 1:
				c = PixelArt.shade(c, -0.18)
			img.set_pixel(x, y, c)
	if cracked:
		var crack: Color = PixelArt.shade(FLOOR_BASE, -0.35)
		var points: Array[Vector2i] = [Vector2i(3, 4), Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 6),
			Vector2i(7, 7), Vector2i(7, 8), Vector2i(8, 9), Vector2i(9, 9), Vector2i(10, 10), Vector2i(11, 12)]
		for p: Vector2i in points:
			img.set_pixel(p.x, p.y, crack)
	return img


static func _wall_tile(variant: int) -> Image:
	var img: Image = Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	var mortar: Color = PixelArt.shade(WALL_BASE, -0.4)
	for y: int in TILE:
		for x: int in TILE:
			var row: int = y / 8
			var shifted: int = (x + (4 if row % 2 == 1 else 0)) % 8
			var c: Color = WALL_BASE
			var n: float = PixelArt.hash_noise(x, y, 31 + variant)
			if n > 0.9:
				c = PixelArt.shade(c, 0.07)
			if y % 8 == 7 or shifted == 7:
				c = mortar
			elif y % 8 == 0 or shifted == 0:
				c = PixelArt.shade(WALL_BASE, 0.12)
			img.set_pixel(x, y, c)
	return img


static func _rock_tile(variant: int) -> Image:
	var img: Image = _floor_tile(variant)
	var outline: Color = PAL["k"]
	var light: Color = PixelArt.shade(ROCK_BASE, 0.25)
	var dark: Color = PixelArt.shade(ROCK_BASE, -0.3)
	var center: Vector2 = Vector2(7.5, 8.0)
	for y: int in TILE:
		for x: int in TILE:
			var d: float = (Vector2(x, y) - center).length()
			var wobble: float = PixelArt.hash_noise(x, y, 77 + variant) * 1.2
			if d <= 5.4 + wobble * 0.4:
				var c: Color = ROCK_BASE
				if y < 6 and x < 9:
					c = light
				elif y > 9 or x > 11:
					c = dark
				if PixelArt.hash_noise(x, y, 99 + variant) > 0.88:
					c = PixelArt.shade(c, -0.15)
				img.set_pixel(x, y, c)
			elif d <= 6.4 + wobble * 0.4:
				img.set_pixel(x, y, outline)
	return img


static func _spike_tile() -> Image:
	var img: Image = _floor_tile(0)
	var base: Color = PixelArt.shade(SPIKE_BASE, -0.4)
	var tip: Color = Color.WHITE
	for sx: int in 3:
		var cx: int = 3 + sx * 5
		for h: int in 6:
			var y: int = 13 - h
			var half: int = 2 - h / 3
			for x: int in range(cx - half, cx + half + 1):
				img.set_pixel(x, y, SPIKE_BASE if h < 4 else tip)
			if h == 0:
				for x: int in range(cx - 2, cx + 3):
					img.set_pixel(x, 14, base)
	return img


static func _pit_tile() -> Image:
	var img: Image = Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	for y: int in TILE:
		for x: int in TILE:
			var n: float = PixelArt.hash_noise(x, y, 55)
			var c: Color = PIT_BASE
			if n > 0.96:
				c = PixelArt.shade(c, 0.1)
			img.set_pixel(x, y, c)
	return img


static func _pit_edge_tile() -> Image:
	var img: Image = _pit_tile()
	var edge: Color = PixelArt.shade(FLOOR_BASE, -0.25)
	for x: int in TILE:
		img.set_pixel(x, 0, edge)
		img.set_pixel(x, 1, PixelArt.shade(edge, -0.3))
	return img


static func _door_slot_tile() -> Image:
	var img: Image = _floor_tile(0)
	var c: Color = PixelArt.shade(FLOOR_BASE, -0.3)
	for x: int in TILE:
		img.set_pixel(x, 0, c)
	return img


# ----------------------------------------------------------------------------
# Puertas (32x16). Marco de piedra con hueco; variantes por tipo de sala.
# ----------------------------------------------------------------------------
static func door_frame(accent: Color, closed: bool) -> Image:
	var w: int = 32
	var h: int = 16
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var stone: Color = PixelArt.shade(WALL_BASE, 0.1)
	var dark: Color = PAL["k"]
	for y: int in h:
		for x: int in w:
			var c: Color = Color(0, 0, 0, 0)
			var inner: bool = x >= 4 and x < w - 4 and y >= 3
			if inner:
				c = PixelArt.shade(PIT_BASE, 0.05)
				if closed:
					c = PAL["O"] if (x + y) % 2 == 0 else PAL["o"]
					if y % 5 == 0:
						c = PAL["O"]
			else:
				c = stone
				if x == 3 or x == w - 4 or y == 2:
					c = dark
				if y == 0 or (y < 3 and (x < 3 or x > w - 4)):
					c = accent
			img.set_pixel(x, y, c)
	return img
