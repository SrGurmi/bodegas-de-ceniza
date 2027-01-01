class_name SpritesActors
extends RefCounted
## Personajes: Nix (cabeza y cuerpo separados, como en los twin-stick clásicos) y proyectiles.

const SKIN: Color = Color("f0bf9a")
const HAIR: Color = Color("5a3a6e")
const HOOD: Color = Color("6c4bb0")
const ROBE: Color = Color("3f66b8")
const BELT: Color = Color("8a5a2e")
const BRASS: Color = Color("e0a83a")
const GLASS: Color = Color("8fe3ef")
const ESSENCE: Color = Color("7ee08a")
const EYE: Color = Color("1c1426")


## Cabeza de Nix. dir: 0 = abajo, 1 = lado (mira a la derecha), 2 = arriba. blink = ojos cerrados.
## pal cambia colores (skin, hair, hood, belt) y quita las gafas (goggles = false) para otros aprendices.
static func nix_head(dir: int, blink: bool = false, pal: Dictionary = {}) -> Canvas:
	var c: Canvas = Canvas.new(28, 28)
	var skin: Color = _pal(pal, "skin", SKIN)
	var hair: Color = _pal(pal, "hair", HAIR)
	var hood: Color = _pal(pal, "hood", HOOD)
	var belt: Color = _pal(pal, "belt", BELT)
	var goggles: bool = bool(pal.get("goggles", true))
	# Punta de la capucha, caída hacia atrás
	var lean: float = -1.0 if dir == 1 else 1.0
	var tip_x: float = 8.0 if dir == 1 else 19.0
	c.shaded_polygon(PackedVector2Array([Vector2(tip_x - 5, 8), Vector2(tip_x + 5, 7), Vector2(tip_x + lean * 7.0, 0)]), Canvas.darker(hood, 0.08))
	# Capucha (detrás de la cara)
	c.shaded_ellipse(14, 15, 12.5, 11.5, hood)
	if dir != 2:
		# Cara
		var fx: float = 14.0 if dir == 0 else 16.0
		c.shaded_ellipse(fx, 17, 9.5 if dir == 0 else 8.5, 8.5, skin, false, 0.35)
		# Flequillo
		c.ellipse(fx, 10.5, 8.5, 3.2, Canvas.darker(hair, 0.0))
		for i: int in 4:
			c.px(int(fx) - 6 + i * 4, 13, hair)
			c.px(int(fx) - 5 + i * 4, 13, hair)
		# Gafas de alquimista sobre la frente
		var gy: int = 8
		if not goggles:
			# Pañuelo de fundidora atado a la frente
			c.hline(4, 24, gy + 1, belt)
			c.hline(4, 24, gy + 2, Canvas.darker(belt, 0.3))
		elif dir == 0:
			c.hline(3, 24, gy + 1, Canvas.darker(belt, 0.1))
			_goggle(c, 9, gy)
			_goggle(c, 19, gy)
		else:
			c.hline(4, 24, gy + 1, Canvas.darker(belt, 0.1))
			_goggle(c, 21, gy)
		# Ojos
		if dir == 0:
			_eye(c, 10, 17, blink)
			_eye(c, 18, 17, blink)
			# mejillas y boca
			c.px(7, 21, Color("f08a8a"))
			c.px(8, 21, Color("f08a8a"))
			c.px(20, 21, Color("f08a8a"))
			c.px(21, 21, Color("f08a8a"))
			c.hline(13, 15, 22, Canvas.darker(skin, 0.45))
		else:
			_eye(c, 20, 17, blink)
			c.px(23, 21, Color("f08a8a"))
			c.px(21, 22, Canvas.darker(skin, 0.45))
			c.px(22, 22, Canvas.darker(skin, 0.45))
	else:
		# De espaldas: capucha completa con costura y gafas atadas
		c.vline(14, 6, 24, Canvas.darker(hood, 0.3))
		c.hline(2, 25, 9, Canvas.darker(belt, 0.1))
		c.hline(2, 25, 10, Canvas.darker(belt, 0.3))
	# Borde de la capucha alrededor de la cara
	c.outline()
	return c


static func _goggle(c: Canvas, cx: int, cy: int) -> void:
	c.ellipse(cx + 0.5, cy + 0.5, 3.5, 3.0, Canvas.darker(BRASS, 0.2))
	c.ellipse(cx + 0.5, cy + 0.5, 2.3, 1.9, GLASS)
	c.px(cx - 1, cy - 1, Color.WHITE)


static func _eye(c: Canvas, x: int, y: int, blink: bool) -> void:
	if blink:
		c.hline(x - 1, x + 1, y + 1, EYE)
		return
	c.rect(x - 1, y - 2, 3, 5, EYE)
	c.px(x - 2, y - 1, EYE)
	c.px(x - 2, y, EYE)
	c.px(x - 2, y + 1, EYE)
	c.px(x - 1, y - 2, Color.WHITE)
	c.px(x, y - 2, Color.WHITE)
	c.px(x - 1, y - 1, Color.WHITE)
	c.px(x, y + 2, Color("5b7fd6"))
	c.px(x + 1, y + 1, Color("3d5aa8"))


## Color de la paleta de un aprendiz (hex) o el de Nix si no lo cambia.
static func _pal(pal: Dictionary, key: String, fallback: Color) -> Color:
	return Color(pal[key]) if pal.has(key) else fallback


## Cuerpo: frame 0 quieto, 1 y 2 pasos. side = de perfil.
static func nix_body(frame: int, side: bool, pal: Dictionary = {}) -> Canvas:
	var c: Canvas = Canvas.new(20, 16)
	var skin: Color = _pal(pal, "skin", SKIN)
	var robe_color: Color = _pal(pal, "robe", ROBE)
	var belt: Color = _pal(pal, "belt", BELT)
	var flask: Color = _pal(pal, "flask", ESSENCE)
	# Piernas
	var l_off: int = 0
	var r_off: int = 0
	if frame == 1:
		l_off = -2
		r_off = 1
	elif frame == 2:
		l_off = 1
		r_off = -2
	var boot: Color = Color("4a2f2a")
	if side:
		c.shaded_box(7 + l_off, 11, 4, 5, boot, 1)
		c.shaded_box(9 + r_off, 11, 4, 5, Canvas.darker(boot, 0.15), 1)
	else:
		c.shaded_box(6, 11 + mini(l_off, 0), 4, 5 - mini(l_off, 0), boot, 1)
		c.shaded_box(10, 11 + mini(r_off, 0), 4, 5 - mini(r_off, 0), boot, 1)
	# Túnica
	var robe: PackedVector2Array = PackedVector2Array([Vector2(5, 1), Vector2(15, 1), Vector2(17, 13), Vector2(3, 13)])
	c.shaded_polygon(robe, robe_color)
	c.hline(4, 16, 12, Canvas.darker(robe_color, 0.35))
	# Cinturón y frasco
	c.hline(4, 15, 7, belt)
	c.hline(4, 15, 8, Canvas.darker(belt, 0.3))
	if side:
		c.shaded_ellipse(14, 9, 2.2, 2.6, flask)
	else:
		c.px(10, 7, BRASS)
		c.shaded_ellipse(14.5, 10, 2.0, 2.4, flask)
	# Brazos
	if side:
		c.shaded_ellipse(9, 6, 2.2, 3.5, Canvas.darker(robe_color, 0.1))
		c.shaded_ellipse(9.5, 9.5, 1.6, 1.4, skin, false)
	else:
		c.shaded_ellipse(3.5, 6, 2.0, 3.5, Canvas.darker(robe_color, 0.1))
		c.shaded_ellipse(16.5, 6, 2.0, 3.5, Canvas.darker(robe_color, 0.1))
		c.shaded_ellipse(3.5, 9.5, 1.6, 1.4, skin, false)
		c.shaded_ellipse(16.5, 9.5, 1.6, 1.4, skin, false)
	c.outline()
	return c


# ============================================================================ Orso

const ORSO_SKIN: Color = Color("d9a27a")
const ORSO_HAIR: Color = Color("b0562a")
const ORSO_CAP: Color = Color("2f6a52")
const ORSO_SHIRT: Color = Color("c8a050")
const ORSO_APRON: Color = Color("6a4228")
const COPPER: Color = Color("c2743a")


## Cabeza de un aprendiz con dibujo propio (Characters: "drawn").
static func head_for(art: String, dir: int, blink: bool) -> Canvas:
	match art:
		"orso": return orso_head(dir, blink)
	return nix_head(dir, blink)


static func body_for(art: String, frame: int, side: bool) -> Canvas:
	match art:
		"orso": return orso_body(frame, side)
	return nix_body(frame, side)


## Orso, aprendiz de destilador: gorro de lana con borla de corcho, rizos cobrizos que asoman,
## anteojos redondos de latón y pecas. dir: 0 abajo, 1 lado (derecha), 2 arriba.
static func orso_head(dir: int, blink: bool = false) -> Canvas:
	var c: Canvas = Canvas.new(28, 28)
	var fx: float = 14.0 if dir != 1 else 16.0
	# Rizos detrás de la cara (asoman por los lados y la nuca)
	for p: Vector2 in [Vector2(5, 16), Vector2(23, 16), Vector2(6, 20), Vector2(22, 20)]:
		if dir == 1 and p.x > 14.0:
			continue
		c.shaded_ellipse(p.x, p.y, 3.2, 3.0, ORSO_HAIR, false)
	if dir == 2:
		# De espaldas: nuca llena de rizos bajo el gorro
		c.shaded_ellipse(14, 18, 10, 7, ORSO_HAIR, false)
		for i: int in 4:
			c.px(8 + i * 4, 21, Canvas.darker(ORSO_HAIR, 0.3))
			c.px(9 + i * 4, 23, Canvas.darker(ORSO_HAIR, 0.3))
	else:
		# Cara
		c.shaded_ellipse(fx, 17, 9.0 if dir == 0 else 8.0, 8.5, ORSO_SKIN, false, 0.35)
	# Gorro de lana: copa, vuelta con canalé y borla de corcho
	c.shaded_ellipse(14, 9, 11, 7.5, ORSO_CAP, false)
	c.shaded_box(3, 10, 22, 4, Canvas.darker(ORSO_CAP, 0.12), 2)
	for x: int in range(4, 25, 2):
		c.vline(x, 11, 12, Canvas.darker(ORSO_CAP, 0.32))
	var tassel_x: float = 9.0 if dir == 1 else 14.0
	c.shaded_ellipse(tassel_x, 2.5, 2.6, 2.4, Color("c9a77c"), true)
	if dir != 2:
		# Mechón bajo el gorro
		c.px(int(fx) - 4, 14, ORSO_HAIR)
		c.px(int(fx) - 3, 14, ORSO_HAIR)
		c.px(int(fx) + 3, 14, ORSO_HAIR)
		if dir == 0:
			_orso_lens(c, 10, 17, blink)
			_orso_lens(c, 18, 17, blink)
			c.hline(12, 16, 16, Canvas.darker(BRASS, 0.2))
			# Pecas y boca
			for p2: Vector2i in [Vector2i(7, 20), Vector2i(9, 21), Vector2i(19, 21), Vector2i(21, 20)]:
				c.px(p2.x, p2.y, Color("b86a48"))
			c.hline(13, 15, 23, Canvas.darker(ORSO_SKIN, 0.45))
			c.px(16, 22, Canvas.darker(ORSO_SKIN, 0.45))
		else:
			_orso_lens(c, 20, 17, blink)
			c.hline(10, 16, 16, Canvas.darker(BRASS, 0.2))
			c.px(22, 21, Color("b86a48"))
			c.px(21, 23, Canvas.darker(ORSO_SKIN, 0.45))
			c.px(22, 23, Canvas.darker(ORSO_SKIN, 0.45))
			# Oreja
			c.shaded_ellipse(11, 18, 1.8, 2.4, Canvas.darker(ORSO_SKIN, 0.08), false)
	c.outline()
	return c


## Anteojo redondo de latón con el ojo detrás.
static func _orso_lens(c: Canvas, x: int, y: int, blink: bool) -> void:
	c.ellipse(x + 0.5, y + 0.5, 3.6, 3.6, Canvas.darker(BRASS, 0.15))
	c.ellipse(x + 0.5, y + 0.5, 2.6, 2.6, Color("e8f4f0"))
	if blink:
		c.hline(x - 1, x + 1, y + 1, EYE)
	else:
		c.rect(x, y - 1, 2, 3, EYE)
		c.px(x, y - 1, Color.WHITE)
	c.px(x - 2, y - 2, Color.WHITE)


## Cuerpo de Orso: camisa mostaza, mandil de cuero, serpentín de cobre en bandolera y un
## alambique pequeño a la espalda. frame 0 quieto, 1 y 2 pasos; side = de perfil.
static func orso_body(frame: int, side: bool) -> Canvas:
	var c: Canvas = Canvas.new(20, 16)
	var l_off: int = 0
	var r_off: int = 0
	if frame == 1:
		l_off = -2
		r_off = 1
	elif frame == 2:
		l_off = 1
		r_off = -2
	var boot: Color = Color("3a2a26")
	# Alambique a la espalda (asoma por arriba y, de perfil, por detrás)
	if side:
		c.shaded_ellipse(4.5, 6, 3.5, 4.5, COPPER, true)
		c.rect(3, 1, 3, 2, Canvas.darker(COPPER, 0.25))
	else:
		c.shaded_ellipse(10, 3, 6, 3, COPPER, true)
	if side:
		c.shaded_box(7 + l_off, 11, 4, 5, boot, 1)
		c.shaded_box(9 + r_off, 11, 4, 5, Canvas.darker(boot, 0.15), 1)
	else:
		c.shaded_box(6, 11 + mini(l_off, 0), 4, 5 - mini(l_off, 0), boot, 1)
		c.shaded_box(10, 11 + mini(r_off, 0), 4, 5 - mini(r_off, 0), boot, 1)
	# Camisa
	c.shaded_polygon(PackedVector2Array([Vector2(5, 1), Vector2(15, 1), Vector2(16, 13), Vector2(4, 13)]), ORSO_SHIRT)
	# Mandil de cuero con bolsillo
	if side:
		c.shaded_polygon(PackedVector2Array([Vector2(11, 4), Vector2(15, 4), Vector2(16, 13), Vector2(11, 13)]), ORSO_APRON)
	else:
		c.shaded_polygon(PackedVector2Array([Vector2(7, 4), Vector2(13, 4), Vector2(14, 13), Vector2(6, 13)]), ORSO_APRON)
		c.rect(8, 9, 4, 2, Canvas.darker(ORSO_APRON, 0.3))
	c.hline(4, 15, 12, Canvas.darker(ORSO_APRON, 0.35))
	# Serpentín de cobre en bandolera, con su espiral en la cadera
	if side:
		c.line(6, 2, 12, 8, COPPER)
		c.line(6, 1, 12, 7, Canvas.lighter(COPPER, 0.3))
		c.shaded_ellipse(13, 9, 2.0, 2.0, COPPER, true)
	else:
		c.line(5, 1, 14, 8, COPPER)
		c.line(6, 1, 15, 8, Canvas.lighter(COPPER, 0.3))
		c.shaded_ellipse(15, 9.5, 2.2, 2.2, COPPER, true)
		c.px(15, 9, Canvas.darker(COPPER, 0.4))
	# Brazos
	if side:
		c.shaded_ellipse(9, 6, 2.2, 3.5, Canvas.darker(ORSO_SHIRT, 0.1))
		c.shaded_ellipse(9.5, 9.5, 1.6, 1.4, ORSO_SKIN, false)
	else:
		c.shaded_ellipse(3.5, 6, 2.0, 3.5, Canvas.darker(ORSO_SHIRT, 0.1))
		c.shaded_ellipse(16.5, 6, 2.0, 3.5, Canvas.darker(ORSO_SHIRT, 0.1))
		c.shaded_ellipse(3.5, 9.5, 1.6, 1.4, ORSO_SKIN, false)
		c.shaded_ellipse(16.5, 9.5, 1.6, 1.4, ORSO_SKIN, false)
	c.outline()
	return c


## Gota de esencia (proyectil del jugador).
static func tear(base: Color = ESSENCE, size: int = 10) -> Canvas:
	var c: Canvas = Canvas.new(size + 2, size + 2)
	var r: float = size * 0.5
	c.shaded_ellipse(r + 1.0, r + 1.0, r - 0.5, r - 0.5, base, true)
	c.px(int(r) - 1, int(r) - 2, Color(1, 1, 1, 0.95))
	c.px(int(r), int(r) - 2, Color(1, 1, 1, 0.7))
	c.outline()
	return c


# ============================================================================ enemigos

## Color de los restos de cada enemigo (partículas y mancha al morir).
const ENEMY_GORE: Dictionary = {
	"limo": Color("9b5cc4"), "rata": Color("a03040"), "retorta": Color("d9454f"),
	"carnero": Color("c9a77c"), "sapo": Color("5aa86a"), "mercurio": Color("aab4c8"),
	"mercurio_small": Color("aab4c8"), "alambique": Color("9b5cc4"), "chispa": Color("f0c548"),
	"gusano": Color("6e6670"), "homunculo": Color("a03040"), "sudario": Color("c8d0e0"),
	"lapida": Color("8a8698"), "escoria": Color("ff8a3a"), "crisol": Color("f0c548"),
}


static func gore_color(id: String) -> Color:
	return ENEMY_GORE.get(id, Color("a03040"))


static func enemy(id: String) -> Canvas:
	match id:
		"limo": return _limo()
		"rata": return _rata()
		"retorta": return _retorta()
		"carnero": return _carnero()
		"sapo": return _sapo()
		"mercurio": return _mercurio(false)
		"mercurio_small": return _mercurio(true)
		"alambique": return _alambique()
		"chispa": return _chispa()
		"gusano": return _gusano()
		"homunculo": return _homunculo()
		"sudario": return _sudario()
		"lapida": return _lapida()
		"escoria": return _escoria()
		"crisol": return _crisol()
	push_warning("SpritesActors: enemigo sin sprite '%s'" % id)
	return _limo()


## Ojos de criatura: blanco con pupila; `angry` añade ceja inclinada.
static func _eyes(c: Canvas, cx: int, y: int, gap: int, r: int, angry: bool, pupil_dx: int = 0) -> void:
	for side: int in [-1, 1]:
		var ex: int = cx + side * gap
		c.ellipse(ex + 0.5, y + 0.5, r + 0.5, r + 1.0, Color("f4ecdf"))
		c.rect(ex + pupil_dx - (1 if r > 1 else 0), y - (1 if r > 2 else 0), 2 if r > 1 else 1, 2 + (1 if r > 2 else 0), EYE)
		if angry:
			c.line(ex - r - 1, y - r - 2 + (0 if side < 0 else 1), ex + r, y - r - 2 + (1 if side < 0 else 0), EYE)


static func _limo() -> Canvas:
	var c: Canvas = Canvas.new(26, 22)
	var col: Color = Color("9b5cc4")
	c.shaded_ellipse(13, 13, 11.5, 8.5, col, true)
	c.shaded_ellipse(13, 8, 7, 5.5, Canvas.lighter(col, 0.05), true)
	# Goterones en la base
	for x: int in [5, 11, 18]:
		c.shaded_ellipse(x + 0.5, 19.5, 2.2, 2.0, Canvas.darker(col, 0.15), false)
	# Duelas de barril pegadas
	c.shaded_box(2, 10, 3, 7, Color("8a5a2e"), 1)
	c.shaded_box(21, 11, 3, 6, Color("8a5a2e"), 1)
	_eyes(c, 13, 11, 4, 2, false)
	c.hline(11, 15, 16, Canvas.darker(col, 0.5))
	c.px(12, 17, Color("f4ecdf"))
	c.outline()
	return c


static func _rata() -> Canvas:
	var c: Canvas = Canvas.new(28, 18)
	var fur: Color = Color("8a8292")
	# Cola
	for i: int in 8:
		c.px(i, 12 - int(sin(i * 0.6) * 2.0), Color("d99aa5"))
		c.px(i, 13 - int(sin(i * 0.6) * 2.0), Canvas.darker(Color("d99aa5"), 0.3))
	c.shaded_ellipse(15, 11, 9, 6, fur, true)
	c.shaded_ellipse(22, 9, 5.5, 4.5, Canvas.lighter(fur, 0.05), true)
	# Hocico y orejas
	c.shaded_ellipse(26, 10, 2, 1.8, Color("d99aa5"), false)
	c.shaded_ellipse(19, 4, 2.6, 2.6, Color("d99aa5"), false)
	c.px(19, 4, Canvas.darker(Color("d99aa5"), 0.3))
	c.rect(22, 7, 2, 2, Color("e0303f"))
	c.px(22, 7, Color.WHITE)
	# Patas
	for x: int in [10, 14, 19]:
		c.rect(x, 16, 2, 2, Canvas.darker(fur, 0.4))
	c.outline()
	return c


static func _retorta() -> Canvas:
	var c: Canvas = Canvas.new(26, 30)
	var glass: Color = Color("bfe9f0")
	var liquid: Color = Color("d9454f")
	# Cuello inclinado
	c.shaded_polygon(PackedVector2Array([Vector2(13, 8), Vector2(17, 6), Vector2(25, 1), Vector2(25, 4), Vector2(18, 11)]), glass)
	# Cuerpo de vidrio
	c.shaded_ellipse(12, 19, 10.5, 10, glass, true)
	# Líquido (mitad inferior) con burbujas
	for y: int in range(17, 30):
		for x: int in 26:
			var nx: float = (x + 0.5 - 12.0) / 9.0
			var ny: float = (y + 0.5 - 19.0) / 8.5
			if nx * nx + ny * ny <= 1.0:
				var l: float = -nx * 0.4 - (y - 17) / 13.0
				c.px(x, y, liquid if l > -0.45 else Canvas.darker(liquid, 0.3))
	c.hline(4, 20, 17, Canvas.lighter(liquid, 0.3))
	c.shaded_ellipse(9, 23, 1.6, 1.6, Canvas.lighter(liquid, 0.4), true)
	c.shaded_ellipse(15, 21, 1.1, 1.1, Canvas.lighter(liquid, 0.4), true)
	# Reflejo del vidrio
	c.vline(5, 13, 16, Color(1, 1, 1, 0.9))
	c.px(6, 12, Color(1, 1, 1, 0.9))
	# Ojos dentro del líquido
	_eyes(c, 12, 24, 3, 1, true)
	c.outline()
	return c


static func _carnero() -> Canvas:
	var c: Canvas = Canvas.new(30, 26)
	var wool: Color = Color("c9a77c")
	var horn: Color = Color("7a4522")
	# Lana: varias bolas
	for p: Vector3 in [Vector3(9, 14, 6), Vector3(16, 12, 7), Vector3(22, 15, 6), Vector3(14, 18, 6), Vector3(20, 19, 5)]:
		c.shaded_ellipse(p.x, p.y, p.z, p.z * 0.9, wool, false)
	# Cabeza
	c.shaded_ellipse(15, 11, 6, 6.5, Color("8c6b4f"), false)
	# Cuernos en espiral
	for side: int in [-1, 1]:
		var hx: float = 15 + side * 7
		c.shaded_ellipse(hx, 8, 4.5, 4.5, horn, false)
		c.ellipse(hx, 8, 2.2, 2.2, Canvas.darker(horn, 0.3))
		c.ellipse(hx + side * 0.5, 8, 1.0, 1.0, Canvas.lighter(horn, 0.2))
	_eyes(c, 15, 11, 3, 1, true)
	c.rect(13, 15, 4, 2, Canvas.darker(Color("8c6b4f"), 0.4))
	# Pezuñas de corcho
	for x: int in [8, 13, 18, 23]:
		c.shaded_box(x - 1, 22, 3, 4, Color("b08050"), 1)
	c.outline()
	return c


static func _sapo() -> Canvas:
	var c: Canvas = Canvas.new(28, 24)
	var skin: Color = Color("5aa86a")
	# Patas traseras
	c.shaded_ellipse(5, 18, 4, 3.5, Canvas.darker(skin, 0.1), false)
	c.shaded_ellipse(23, 18, 4, 3.5, Canvas.darker(skin, 0.1), false)
	c.shaded_ellipse(14, 15, 10.5, 7.5, skin, true)
	# Barriga
	c.shaded_ellipse(14, 18, 6.5, 3.5, Color("d6e3a0"), false, 0.5)
	# Ojos saltones
	for side: int in [-1, 1]:
		c.shaded_ellipse(14 + side * 6, 7, 3.6, 3.6, skin, true)
		c.ellipse(14 + side * 6, 7, 2.3, 2.3, Color("f2d24a"))
		c.rect(13 + side * 6, 6, 2, 3, EYE)
	c.hline(8, 20, 13, Canvas.darker(skin, 0.5))
	# Manchas
	c.shaded_ellipse(9, 14, 1.5, 1.2, Canvas.darker(skin, 0.3), false)
	c.shaded_ellipse(20, 12, 1.2, 1.0, Canvas.darker(skin, 0.3), false)
	c.outline()
	return c


static func _mercurio(small: bool) -> Canvas:
	var s: float = 0.55 if small else 1.0
	var size: Vector2i = Vector2i(int(28 * s) + 2, int(24 * s) + 2)
	var c: Canvas = Canvas.new(size.x, size.y)
	var metal: Color = Color("aab4c8")
	var cx: float = size.x * 0.5
	c.shaded_ellipse(cx, size.y * 0.58, 12.5 * s, 9.5 * s, metal, true)
	c.shaded_ellipse(cx - 2 * s, size.y * 0.4, 7.5 * s, 6 * s, Canvas.lighter(metal, 0.1), true)
	if not small:
		# Reflejos fuertes de metal líquido
		c.hline(7, 11, 7, Color.WHITE)
		c.hline(6, 8, 8, Color.WHITE)
		c.shaded_ellipse(23, 21, 2, 1.6, metal, true)
		c.shaded_ellipse(4, 20, 1.6, 1.3, metal, true)
	_eyes(c, int(cx), int(size.y * 0.56), int(4 * s) + 1, 2 if not small else 1, not small)
	c.outline()
	return c


static func _alambique() -> Canvas:
	var c: Canvas = Canvas.new(28, 32)
	var copper: Color = Color("c2743a")
	var potion: Color = Color("9b5cc4")
	# Tubo de cobre
	c.shaded_polygon(PackedVector2Array([Vector2(16, 5), Vector2(26, 9), Vector2(26, 12), Vector2(16, 8)]), copper)
	# Cúpula
	c.shaded_ellipse(13, 7, 5.5, 5, copper, true)
	c.rect(12, 1, 2, 2, Canvas.darker(copper, 0.2))
	# Caldera de vidrio con poción
	c.shaded_ellipse(13, 19, 11, 9.5, Color("bfe9f0"), true)
	c.shaded_ellipse(13, 21, 9.5, 7.5, potion, true)
	c.vline(5, 15, 18, Color(1, 1, 1, 0.9))
	_eyes(c, 13, 21, 4, 2, true)
	# Patas de trípode
	c.line(6, 27, 3, 31, Canvas.darker(copper, 0.3))
	c.line(20, 27, 23, 31, Canvas.darker(copper, 0.3))
	c.line(13, 28, 13, 31, Canvas.darker(copper, 0.3))
	c.outline()
	return c


static func _chispa() -> Canvas:
	var c: Canvas = Canvas.new(20, 20)
	var core: Color = Color("f0c548")
	# Rayos
	for i: int in 8:
		var a: float = TAU * i / 8.0
		var len_: float = 9.0 if i % 2 == 0 else 6.0
		c.line(10, 10, 10 + int(cos(a) * len_), 10 + int(sin(a) * len_), Color("fff1a8") if i % 2 == 0 else core)
	c.shaded_ellipse(10, 10, 5, 5, core, true)
	c.shaded_ellipse(10, 10, 2.5, 2.5, Color("fffbe6"), false)
	c.rect(8, 9, 1, 2, EYE)
	c.rect(11, 9, 1, 2, EYE)
	c.outline(Color("5a3a10"))
	return c


static func _gusano() -> Canvas:
	var c: Canvas = Canvas.new(30, 22)
	var ash: Color = Color("6e6670")
	# Segmentos del cuerpo
	for i: int in 4:
		c.shaded_ellipse(5 + i * 5, 14 - (i % 2), 4.5 - i * 0.2, 4.2, Canvas.darker(ash, 0.05 * (3 - i)), false)
		c.px(5 + i * 5, 10 - (i % 2), Color("e85a3a"))
	# Cabeza con mandíbulas
	c.shaded_ellipse(23, 10, 6.5, 6.5, ash, true)
	c.shaded_polygon(PackedVector2Array([Vector2(26, 12), Vector2(30, 14), Vector2(26, 16)]), Color("e8dcc8"))
	c.shaded_polygon(PackedVector2Array([Vector2(26, 7), Vector2(30, 6), Vector2(27, 10)]), Color("e8dcc8"))
	# Brasas
	c.rect(21, 8, 2, 2, Color("ff8a3a"))
	c.px(21, 8, Color("fff1a8"))
	c.px(18, 13, Color("e85a3a"))
	c.outline()
	return c


static func _homunculo() -> Canvas:
	var c: Canvas = Canvas.new(24, 30)
	var flesh: Color = Color("e09a8a")
	var robe: Color = Color("7a3a8a")
	# Túnica
	c.shaded_polygon(PackedVector2Array([Vector2(7, 14), Vector2(17, 14), Vector2(21, 28), Vector2(3, 28)]), robe)
	c.hline(3, 21, 27, Canvas.darker(robe, 0.4))
	# Brazos alzados (invoca)
	c.shaded_ellipse(3, 13, 2.2, 3.5, flesh, false)
	c.shaded_ellipse(21, 13, 2.2, 3.5, flesh, false)
	# Cabeza grande y calva con venas
	c.shaded_ellipse(12, 9, 8, 8, flesh, true)
	c.line(7, 4, 9, 6, Canvas.darker(flesh, 0.3))
	c.line(15, 3, 14, 6, Canvas.darker(flesh, 0.3))
	# Ojos vacíos brillantes
	c.rect(8, 9, 3, 3, EYE)
	c.rect(14, 9, 3, 3, EYE)
	c.px(9, 10, Color("7bd389"))
	c.px(15, 10, Color("7bd389"))
	c.hline(10, 14, 14, Canvas.darker(flesh, 0.5))
	# Símbolo alquímico (triángulo de fuego) en la túnica
	c.line(12, 18, 9, 24, Color("f0c548"))
	c.line(12, 18, 15, 24, Color("f0c548"))
	c.hline(9, 15, 24, Color("f0c548"))
	c.outline()
	return c


## Sudario de un alquimista enterrado: tela pálida con el borde deshilachado.
static func _sudario() -> Canvas:
	var c: Canvas = Canvas.new(24, 28)
	var cloth: Color = Color("c8d0e0")
	# Cuerpo de tela que se ensancha hacia abajo
	c.shaded_polygon(PackedVector2Array([Vector2(7, 8), Vector2(17, 8), Vector2(22, 24), Vector2(2, 24)]), cloth)
	c.shaded_ellipse(12, 8, 7, 7, Canvas.lighter(cloth, 0.05), true)
	# Borde deshilachado
	for i: int in 5:
		var x: int = 3 + i * 4
		c.shaded_polygon(PackedVector2Array([Vector2(x, 23), Vector2(x + 4, 23), Vector2(x + 2, 27 - (i % 2))]), Canvas.darker(cloth, 0.1))
	# Pliegues
	c.line(9, 14, 7, 23, Canvas.darker(cloth, 0.25))
	c.line(15, 14, 17, 23, Canvas.darker(cloth, 0.25))
	# Cuencas vacías con brillo verdoso
	c.ellipse(9.5, 8.5, 2.0, 2.5, EYE)
	c.ellipse(15.5, 8.5, 2.0, 2.5, EYE)
	c.px(9, 8, Color("7bd389"))
	c.px(15, 8, Color("7bd389"))
	c.hline(10, 14, 13, Canvas.darker(cloth, 0.45))
	# Cordón con un frasquito colgando
	c.hline(6, 18, 16, Color("8a5a2e"))
	c.shaded_ellipse(17, 19, 1.8, 2.2, Color("9b5cc4"), true)
	c.outline(Color("3a3346"))
	return c


## Lápida de un maestro que se arrastra: piedra con el símbolo del oro grabado.
static func _lapida() -> Canvas:
	var c: Canvas = Canvas.new(26, 30)
	var stone: Color = Color("8a8698")
	c.shaded_box(3, 9, 20, 20, stone, 1)
	c.shaded_ellipse(13, 10, 10, 8, stone, false)
	# Base hundida en tierra
	c.shaded_box(1, 25, 24, 5, Color("5a4a3a"), 1)
	# Grietas y musgo
	c.line(6, 6, 8, 12, Canvas.darker(stone, 0.35))
	c.line(19, 14, 21, 19, Canvas.darker(stone, 0.35))
	c.shaded_ellipse(5, 24, 3, 1.5, Color("6f8a3a"), false)
	c.shaded_ellipse(20, 8, 2, 1.2, Color("6f8a3a"), false)
	# Símbolo del oro (círculo con punto) que brilla
	c.ellipse(13, 18, 4.5, 4.5, Color("f0c548"))
	c.ellipse(13, 18, 3.2, 3.2, Canvas.darker(stone, 0.2))
	c.rect(12, 17, 2, 2, Color("fff1a8"))
	# Ojos tallados, enfadados
	_eyes(c, 13, 10, 4, 1, true)
	c.outline()
	return c


## Escoria fundida: costra oscura con grietas al rojo.
static func _escoria() -> Canvas:
	var c: Canvas = Canvas.new(22, 18)
	var crust: Color = Color("3a3038")
	var glow: Color = Color("ff8a3a")
	c.shaded_ellipse(11, 11, 9.5, 6.5, crust, false)
	c.shaded_ellipse(9, 8, 5.5, 4, Canvas.lighter(crust, 0.08), false)
	# Grietas incandescentes
	c.line(3, 11, 8, 13, glow)
	c.line(8, 13, 12, 10, glow)
	c.line(12, 10, 18, 12, glow)
	c.line(14, 6, 12, 10, Color("ffb03a"))
	c.px(10, 15, glow)
	c.px(16, 15, glow)
	# Ojos de brasa
	c.rect(7, 7, 2, 2, Color("fff1a8"))
	c.rect(12, 7, 2, 2, Color("fff1a8"))
	c.px(8, 8, Color("e85a3a"))
	c.px(13, 8, Color("e85a3a"))
	c.outline()
	return c


## Crisol rabioso: vaso de barro refractario lleno de metal fundido, sobre tres patas.
static func _crisol() -> Canvas:
	var c: Canvas = Canvas.new(28, 28)
	var clay: Color = Color("a0705a")
	var molten: Color = Color("f0c548")
	# Patas
	for x: int in [7, 14, 21]:
		c.shaded_box(x - 1, 22, 3, 6, Canvas.darker(clay, 0.3), 1)
	# Vaso: más ancho arriba
	c.shaded_polygon(PackedVector2Array([Vector2(2, 6), Vector2(26, 6), Vector2(21, 24), Vector2(7, 24)]), clay)
	c.hline(3, 25, 9, Canvas.darker(clay, 0.3))
	# Boca con metal fundido
	c.shaded_ellipse(14, 6, 12, 3.5, Canvas.darker(clay, 0.2), false)
	c.shaded_ellipse(14, 6, 10, 2.5, molten, true)
	c.hline(9, 13, 5, Color("fffbe6"))
	# Goterón que rebosa
	c.vline(5, 7, 11, molten)
	c.px(5, 12, Color("ff8a3a"))
	# Cara furiosa en el barro
	_eyes(c, 14, 15, 4, 1, true)
	c.hline(11, 17, 20, Canvas.darker(clay, 0.5))
	c.outline()
	return c


## Proyectil enemigo: gota de reactivo rojo.
static func enemy_shot() -> Canvas:
	return tear(Color("e0404f"), 10)


## Proyectil enemigo en modo daltonismo: rombo con púas y centro oscuro, para que no se
## confunda con las gotas redondas de Nix aunque los colores se parezcan.
static func enemy_shot_marked() -> Canvas:
	var c: Canvas = Canvas.new(16, 16)
	var red: Color = Color("e0404f")
	c.shaded_polygon(PackedVector2Array([Vector2(8, 1), Vector2(15, 8), Vector2(8, 15), Vector2(1, 8)]), red)
	c.polygon(PackedVector2Array([Vector2(8, 5), Vector2(11, 8), Vector2(8, 11), Vector2(5, 8)]), Color("2a0a10"))
	c.px(8, 8, Color("ffe0e0"))
	c.outline(Color("fff1c8"), false)
	return c



# ============================================================================ familiares

static func familiar(kind: String) -> Canvas:
	if kind == "orbital":
		var c: Canvas = Canvas.new(18, 18)
		c.shaded_ellipse(9, 10, 7, 6.5, ESSENCE, true)
		c.shaded_ellipse(9, 5, 3, 3.5, ESSENCE, true)
		c.rect(6, 9, 2, 3, EYE)
		c.rect(11, 9, 2, 3, EYE)
		c.px(6, 9, Color.WHITE)
		c.px(11, 9, Color.WHITE)
		c.outline()
		return c
	var h: Canvas = Canvas.new(18, 22)
	var flesh: Color = Color("e09a8a")
	h.shaded_polygon(PackedVector2Array([Vector2(5, 11), Vector2(13, 11), Vector2(15, 21), Vector2(3, 21)]), Color("7a3a8a"))
	h.shaded_ellipse(9, 7, 6, 6, flesh, true)
	h.rect(6, 6, 2, 2, EYE)
	h.rect(10, 6, 2, 2, EYE)
	h.px(6, 6, Color("7bd389"))
	h.px(10, 6, Color("7bd389"))
	h.outline()
	return h
