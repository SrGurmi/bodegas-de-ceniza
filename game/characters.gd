class_name Characters
extends RefCounted
## Aprendices jugables. Cada uno cambia las estadísticas con un ItemData "virtual" (como las
## sinergias), el aspecto con una paleta (ver `SpritesActors.nix_head`) o un dibujo propio
## (`"drawn": true`, ver `SpritesActors.head_for`), puede empezar con un objeto del catálogo y
## puede tener reglas propias (`"rules"`):
## - "charge_shot": no dispara en ráfaga; mantener el disparo carga una sola gota y soltarlo
##   la lanza (ver `Player._shoot_charged`).

const LIST: Array[Dictionary] = [
	{"id": "nix", "name": "Nix", "title": "Aprendiz de alquimista",
		"desc": "Equilibrada. Empieza con las manos vacías.", "art": "player"},
	{"id": "vela", "name": "Vela", "title": "Aprendiz de fundidora",
		"desc": "Más vida y golpes de horno, pero lenta.", "art": "vela",
		"start_item": "frasco_de_fuego", "tear_color": "ffa040",
		"hearts": 1, "damage": 1.2, "fire_rate": -0.6, "move_speed": -15.0, "shot_speed": -20.0,
		"shot_size_multiplier": 1.15,
		"palette": {"skin": "c98a64", "hair": "e8dcc8", "hood": "8f2731", "robe": "a8582a",
			"belt": "3a2a26", "flask": "ffa040", "goggles": false}},
	{"id": "orso", "name": "Orso", "title": "Aprendiz de destilador",
		"desc": "Mantén el disparo para cargar y suéltalo",
		"story": "Bajó al pozo con el serpentín de su padre", "art": "orso", "drawn": true,
		"rules": ["charge_shot"], "tear_color": "e8b860", "shot_range": 40.0, "move_speed": 10.0},
]

const DEFAULT: StringName = &"nix"


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for def: Dictionary in LIST:
		out.append(StringName(def["id"]))
	return out


static func find(id: StringName) -> Dictionary:
	for def: Dictionary in LIST:
		if StringName(def["id"]) == id:
			return def
	return LIST[0]


## ¿Tiene el aprendiz esta regla propia? (ver la cabecera).
static func has_rule(id: StringName, rule: String) -> bool:
	return (find(id).get("rules", []) as Array).has(rule)


## Prefijo de las texturas del aprendiz en `Art` ("player_head_0", "vela_body_1"...).
static func art_prefix(id: StringName) -> String:
	return String(find(id)["art"])


## Modificadores de estadísticas del aprendiz como objeto virtual; null si no cambia nada.
static func bonus_item(id: StringName) -> ItemData:
	var def: Dictionary = find(id)
	var it: ItemData = ItemData.new()
	it.id = StringName("character_" + String(def["id"]))
	it.display_name = def["name"]
	var changed: bool = false
	for key: String in ["hearts", "damage", "damage_multiplier", "fire_rate", "fire_rate_multiplier",
			"shot_speed", "shot_range", "move_speed", "luck", "shot_size_multiplier"]:
		if def.has(key):
			it.set(key, def[key])
			changed = true
	if def.has("tear_color"):
		it.tear_color = Color(def["tear_color"])
		changed = true
	return it if changed else null


## Objeto con el que empieza; null si ninguno.
static func start_item(id: StringName) -> ItemData:
	var def: Dictionary = find(id)
	if not def.has("start_item"):
		return null
	return ContentDB.item(StringName(def["start_item"]))
