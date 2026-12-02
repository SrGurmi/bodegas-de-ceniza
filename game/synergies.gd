class_name Synergies
extends RefCounted
## Sinergias entre objetos (definidas en ItemTable.SYNERGIES). Cada sinergia activa se
## traduce en un ItemData "virtual" con sus bonos, que se suma al recalcular estadísticas.


## Definiciones activas para la lista de ids de objetos que se tienen.
static func active_for(ids: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for def: Dictionary in ItemTable.SYNERGIES:
		var ok: bool = true
		for need: String in def["ids"]:
			if not ids.has(StringName(need)):
				ok = false
				break
		if ok:
			out.append(def)
	return out


static func bonus_item(def: Dictionary) -> ItemData:
	var it: ItemData = ItemData.new()
	it.id = StringName("synergy_" + String(def["id"]))
	it.display_name = def["name"]
	for key: String in ["hearts", "damage", "damage_multiplier", "fire_rate", "fire_rate_multiplier",
			"shot_speed", "shot_range", "move_speed", "luck", "extra_shots"]:
		if def.has(key):
			it.set(key, def[key])
	var flags: Array[StringName] = []
	for f: String in def.get("flags", []):
		flags.append(StringName(f))
	it.flags = flags
	return it
