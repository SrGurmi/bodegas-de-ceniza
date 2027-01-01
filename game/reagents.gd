class_name Reagents
extends RefCounted
## Reactivos: frascos de un solo uso con efecto inmediato (acción `use_consumable`).
## Aparecen sin identificar: cada partida reparte por semilla un aspecto (color y marca de la
## etiqueta) a cada reactivo, y solo se sabe qué es al beberlo o con un objeto (Tabla de
## afinidades). El estado de la partida (frascos que se llevan, identificados) vive en Game;
## lo bebido alguna vez, en ProgressData (galería y logro). Los efectos están en
## `ReagentEffects` (aquí no se nombran autoloads, para que compilen los scripts de `tools/`).
## Textos: REAGENT_<ID>_NAME / _DESC / _EFFECT y REAGENT_LOOK_<n> en i18n/textos.csv.

## Orden fijo (galería, cuaderno de la pausa). `bad` = efecto negativo (arriesgado).
## `color` es el de la galería, que no depende de la partida.
const LIST: Array[Dictionary] = [
	{"id": "tintura_de_sangre", "color": "d9454f"},
	{"id": "agua_de_cartografo", "color": "8fe3ef"},
	{"id": "polvora_liquida", "color": "5e5a74"},
	{"id": "vidrio_fundido", "color": "bfe9f0"},
	{"id": "esencia_de_retorno", "color": "9b5cc4"},
	{"id": "balsamo_de_oro", "color": "f0c548"},
	{"id": "furia_destilada", "color": "ff6a2a"},
	{"id": "vapor_helado", "color": "9fe0ff"},
	{"id": "aceite_de_llamarada", "color": "ffb03a"},
	{"id": "purgante_amargo", "color": "6f9a3a", "bad": true},
	{"id": "acido_voraz", "color": "c8e040", "bad": true},
	{"id": "lastre_de_plomo", "color": "8a8698", "bad": true},
]

## Aspectos posibles: color del líquido y marca de la etiqueta (5x5). La marca hace que no
## dependan solo del color (daltonismo).
const LOOKS: Array[Dictionary] = [
	{"color": "d9454f", "mark": [".###.", "#...#", "#...#", "#...#", ".###."]},
	{"color": "e0a83a", "mark": ["..#..", "..#..", "#####", "..#..", "..#.."]},
	{"color": "6f9a3a", "mark": ["..#..", ".#.#.", ".#.#.", "#...#", "#####"]},
	{"color": "3f66d8", "mark": ["#####", "#...#", ".#.#.", ".#.#.", "..#.."]},
	{"color": "9b5cc4", "mark": ["#####", "#...#", "#...#", "#...#", "#####"]},
	{"color": "f08ab0", "mark": ["..#..", ".#.#.", "#...#", ".#.#.", "..#.."]},
	{"color": "3ac0b0", "mark": ["#...#", ".#.#.", "..#..", ".#.#.", "#...#"]},
	{"color": "e8e4d8", "mark": [".....", "#####", ".....", "#####", "....."]},
	{"color": "4a4458", "mark": [".##..", "#....", "#....", "#....", ".##.."]},
	{"color": "f0d048", "mark": ["#.#.#", ".###.", "#####", ".###.", "#.#.#"]},
	{"color": "ff8a3a", "mark": [".....", "##..#", "#.#.#", "#..##", "....."]},
	{"color": "8fe3ef", "mark": [".....", ".###.", ".#.#.", ".###.", "....."]},
]

## Sal de la semilla del reparto de aspectos.
const RNG_SALT: int = 0x4004
## Monedas por medio corazón del Bálsamo de oro.
const GOLD_PER_HALF: int = 3
const SHIELD_TIME: float = 4.0
const FREEZE_TIME: float = 5.0
const FLARE_DAMAGE: float = 15.0
## Multiplicador de daño de la Furia destilada (hasta salir de la sala).
const FURY_DAMAGE: float = 1.5
## Velocidad que quita el Lastre de plomo (hasta salir de la sala).
const LEAD_SPEED: float = -40.0


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for def: Dictionary in LIST:
		out.append(StringName(def["id"]))
	return out


static func find(id: StringName) -> Dictionary:
	for def: Dictionary in LIST:
		if StringName(def["id"]) == id:
			return def
	return {}


static func is_bad(id: StringName) -> bool:
	return bool(find(id).get("bad", false))


## Reparto de aspectos de una partida: id -> índice de LOOKS. Solo depende de la semilla.
static func looks_for_seed(seed_value: int) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([seed_value, RNG_SALT])
	var order: Array[int] = []
	for i: int in LOOKS.size():
		order.append(i)
	# Fisher-Yates con el generador propio (shuffle() usaría el global).
	for i: int in range(order.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	var out: Dictionary = {}
	var list: Array[StringName] = ids()
	for i: int in list.size():
		out[list[i]] = order[i]
	return out


## Reactivo al azar para un recogible (con el generador de botín de la sala).
static func random_id(rng: RandomNumberGenerator) -> StringName:
	return StringName(LIST[rng.randi_range(0, LIST.size() - 1)]["id"])


static func look_color(look: int) -> Color:
	return Color(LOOKS[clampi(look, 0, LOOKS.size() - 1)]["color"])


# ---------------------------------------------------------------- textos

static func display_name(id: StringName) -> String:
	return _t("REAGENT_%s_NAME" % String(id).to_upper())


## Frase corta del reactivo (como la descripción de los objetos).
static func description(id: StringName) -> String:
	return _t("REAGENT_%s_DESC" % String(id).to_upper())


## Qué hace, en una línea (ficha de la pausa y la galería).
static func effect_text(id: StringName) -> String:
	return _t("REAGENT_%s_EFFECT" % String(id).to_upper())


## "Reactivo carmesí": nombre de un frasco sin identificar.
static func unknown_name(look: int) -> String:
	return _t("REAGENT_UNKNOWN") % _t("REAGENT_LOOK_%d" % look)


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


# ---------------------------------------------------------------- galería

static var _gallery_items: Dictionary = {}


## Prefijo de los ItemData virtuales con que la galería muestra los reactivos.
const ITEM_PREFIX: String = "reactivo_"


## ItemData virtual de un reactivo (solo para la rejilla de la galería).
static func as_item(id: StringName) -> ItemData:
	if not _gallery_items.has(id):
		var it: ItemData = ItemData.new()
		it.id = StringName(ITEM_PREFIX + String(id))
		it.icon_shape = &"reagent"
		it.icon_color = Color(find(id).get("color", "ffffff"))
		it.icon_color2 = Color("e8dcc8")
		_gallery_items[id] = it
	return _gallery_items[id]


static func gallery_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for id: StringName in ids():
		out.append(as_item(id))
	return out


## id del reactivo de un ItemData de la galería (&"" si es un objeto normal).
static func id_of_item(it: ItemData) -> StringName:
	var s: String = String(it.id)
	return StringName(s.substr(ITEM_PREFIX.length())) if s.begins_with(ITEM_PREFIX) else &""
