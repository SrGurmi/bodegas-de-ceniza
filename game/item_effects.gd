class_name ItemEffects
extends RefCounted
## Qué hace un objeto, en el idioma del juego: modos de lágrima, cambios de estadísticas,
## banderas, familiares y, para los activos, su efecto al usarlo. Se calcula desde la entrada de
## `ItemTable.ITEMS`, así que no hay que escribirlo a mano para cada objeto.
## (Lo usan la pausa y la galería; `tools/generate_docs.gd` hace lo mismo en español para
## docs/OBJETOS.md.)

## Estadísticas en el orden en que se muestran. true = multiplicador ("daño x1,25").
const STATS: Array[Array] = [
	["hearts", false], ["heal", false], ["damage", false], ["damage_multiplier", true],
	["fire_rate", false], ["fire_rate_multiplier", true], ["shot_speed", false], ["shot_range", false],
	["move_speed", false], ["luck", false], ["shot_size_multiplier", true], ["extra_shots", false],
	["give_coins", false], ["give_bombs", false], ["give_keys", false],
]

const SHOT_MODES: Array[String] = [
	"homing", "piercing", "spectral", "bounce", "split", "burn", "poison", "slow", "confuse",
	"explode", "chain", "ricochet", "wave", "boomerang", "orbit", "grow", "accelerate", "mine",
	"crit", "knockback", "midas", "leech",
]

const FLAGS: Array[String] = [
	"rear_shot", "four_way", "block_chance", "thorns", "heal_on_kill", "second_life", "map",
	"more_drops", "big_bombs", "reagent_pouch", "identify_reagents", "reagent_double",
]


## Entrada de ItemTable de un objeto ({} si no está).
static func entry(id: StringName) -> Dictionary:
	for e: Dictionary in ItemTable.ITEMS:
		if StringName(e["id"]) == id:
			return e
	return {}


## Líneas cortas con lo que hace el objeto (vacío si no hace nada especial).
static func lines(id: StringName) -> PackedStringArray:
	var e: Dictionary = entry(id)
	var out: PackedStringArray = PackedStringArray()
	if e.is_empty():
		return out
	if e.get("active", false):
		var key: String = "EFFECT_ACTIVE_" + String(id).to_upper()
		if _t(key) != key:
			out.append(_t(key))
	var modes: PackedStringArray = PackedStringArray()
	for m: String in SHOT_MODES:
		if e.get("shot_effects", []).has(m):
			modes.append(_t("EFFECT_SHOT_" + m.to_upper()))
	if not modes.is_empty():
		out.append(_t("EFFECT_TEARS") % ", ".join(modes))
	var stats: PackedStringArray = PackedStringArray()
	for st: Array in STATS:
		if e.has(st[0]):
			stats.append(_t("EFFECT_STAT_" + String(st[0]).to_upper()) % _value(float(e[st[0]]), st[1]))
	if not stats.is_empty():
		out.append(", ".join(stats))
	for fl: String in FLAGS:
		if e.get("flags", []).has(fl):
			out.append(_t("EFFECT_FLAG_" + fl.to_upper()))
	if e.has("familiar"):
		out.append(_t("EFFECT_FAMILIAR_ORBITAL") if e["familiar"] == "orbital" else _t("EFFECT_FAMILIAR_SHOOTER"))
	if e.get("flying", false):
		out.append(_t("EFFECT_FLYING"))
	return out


## Todo en una línea ("—" traducido si no hace nada especial).
static func summary(id: StringName) -> String:
	var l: PackedStringArray = lines(id)
	return _t("EFFECT_NONE") if l.is_empty() else ". ".join(l)


## "+1", "-0,5" o, para multiplicadores, "1,25" (coma decimal en español).
static func _value(v: float, multiplier: bool) -> String:
	var s: String = str(int(v)) if is_equal_approx(v, roundf(v)) else ("%.2f" % v).rstrip("0")
	if I18n.is_spanish():
		s = s.replace(".", ",")
	if multiplier:
		return s
	return ("+" + s) if v > 0 else s


static func _t(key: String) -> String:
	return TranslationServer.translate(key)
