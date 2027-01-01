class_name Champions
extends RefCounted
## Enemigos campeón: un enemigo de sala puede salir "transmutado" por un principio alquímico.
## Tiene más vida, un efecto propio, se distingue por tinte, aura con partículas de forma
## distinta y el símbolo de su principio sobre la cabeza, y suelta una recompensa extra.
## La probabilidad por planta está en `Difficulty.CHAMPION_CHANCE_BY_FLOOR`.

const AZUFRE: StringName = &"azufre"
const MERCURIO: StringName = &"mercurio"
const PLOMO: StringName = &"plomo"
const SAL: StringName = &"sal"
const VITREO: StringName = &"vitreo"
const VOLATIL: StringName = &"volatil"

## id -> nombre (español), color, multiplicador de vida, de velocidad y de intervalo de ataque.
const LIST: Array[Dictionary] = [
	{"id": AZUFRE, "name": "de Azufre", "desc": "Deja un charco de fuego al morir",
		"color": Color("ffc23a"), "hp": 1.6, "speed": 1.0, "interval": 1.0},
	{"id": MERCURIO, "name": "de Mercurio", "desc": "Más rápido y ataca más a menudo",
		"color": Color("c8d4e8"), "hp": 1.4, "speed": 1.4, "interval": 0.7},
	{"id": PLOMO, "name": "de Plomo", "desc": "Blindado: mucha vida, lento y no retrocede",
		"color": Color("6a7890"), "hp": 2.2, "speed": 0.75, "interval": 1.15},
	{"id": SAL, "name": "de Sal", "desc": "Se parte en dos pequeños al morir",
		"color": Color("f4f0ea"), "hp": 1.5, "speed": 1.0, "interval": 1.0},
	{"id": VITREO, "name": "Vítreo", "desc": "Un caparazón de vidrio para un golpe y se rehace",
		"color": Color("7fe0e8"), "hp": 1.4, "speed": 1.0, "interval": 1.0},
	{"id": VOLATIL, "name": "Volátil", "desc": "Estalla poco después de morir",
		"color": Color("ff5a4a"), "hp": 1.5, "speed": 1.1, "interval": 1.0},
]

## Las crías de Sal: vida respecto a la del campeón (sin el extra) y tamaño.
const SALT_CHILD_HP: float = 0.45
const SALT_CHILD_SCALE: float = 0.7
## Caparazón vítreo: segundos que tarda en rehacerse tras parar un golpe.
const GLASS_REGEN: float = 2.5
## Estallido del volátil: retardo, radio y daño (medios corazones, antes del escalado).
const VOLATILE_FUSE: float = 0.8
const VOLATILE_RADIUS: float = 38.0
## Charco de azufre: llamas y duración.
const SULFUR_FLAMES: int = 5
const SULFUR_LIFETIME: float = 3.0
## Sal que mezcla con la semilla del enemigo para la tirada de campeón.
const SEED_SALT: int = 0x5A17C4


static func find(id: StringName) -> Dictionary:
	for def: Dictionary in LIST:
		if def["id"] == id:
			return def
	return {}


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for def: Dictionary in LIST:
		out.append(def["id"])
	return out


## Tipos que puede tomar un enemigo (la Sal no se mezcla con los que ya se dividen).
static func allowed_for(data: EnemyData) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in ids():
		if id == SAL and data.behavior == EnemyData.Behavior.SPLITTER:
			continue
		out.append(id)
	return out


## Tirada de campeón de un enemigo de sala: &"" si sale normal. Depende solo de la planta y de
## la semilla del enemigo (que sale de `Game.rng_enemies`), así la misma partida da los mismos
## campeones y no cambia la secuencia de especies del resto de la planta.
static func roll(data: EnemyData, floor_number: int, enemy_seed: int) -> StringName:
	if data == null or data.tier < 1:
		return &""
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([enemy_seed, SEED_SALT])
	if rng.randf() >= Difficulty.champion_chance(floor_number):
		return &""
	var options: Array[StringName] = allowed_for(data)
	return options[rng.randi_range(0, options.size() - 1)]


## Nombre visible: "Rata de bodega de Azufre" / "Cellar Rat (Sulfur)".
static func display_name(id: StringName, enemy: EnemyData) -> String:
	var def: Dictionary = find(id)
	if def.is_empty():
		return I18n.enemy_name(enemy) if enemy != null else ""
	var base: String = I18n.enemy_name(enemy) if enemy != null else ""
	if I18n.is_spanish():
		return ("%s %s" % [base, def["name"]]).strip_edges()
	var t: String = TranslationServer.translate("CHAMPION_%s_NAME" % String(id).to_upper())
	return "%s (%s)" % [base, t] if base != "" else t
