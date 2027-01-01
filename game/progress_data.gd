class_name ProgressData
extends RefCounted
## Progreso entre partidas: estadísticas, logros y desafíos diarios. Sin nodos ni ficheros:
## el autoload `Progress` lo alimenta con los eventos y lo guarda en disco.
## Los métodos `on_*` devuelven los logros que se acaban de conseguir.

const FLOORS: int = 5

# --- Estadísticas acumuladas ---
var runs: int = 0
var victories: int = 0
var deaths: int = 0
## Muertes por planta (1..FLOORS).
var deaths_by_floor: Dictionary = {}
var enemies_killed: int = 0
var bosses_killed: int = 0
var champions_killed: int = 0
## Variantes de jefe vencidas alguna vez (nombre original del jefe).
var variants_defeated: Array[String] = []
var items_found: int = 0
## Mejor tiempo de victoria en segundos (0 = sin victorias).
var best_time: float = 0.0
var best_floor: int = 0

## Logros conseguidos, en el orden en que se consiguieron.
var achievements: Array[StringName] = []
## Mejor resultado de cada desafío diario: "AAAA-MM-DD" -> {victory, floor, time, character}.
var daily: Dictionary = {}
## Objetos recogidos alguna vez (galería), en el orden en que se descubrieron.
var discovered: Array[StringName] = []
## Mejor resultado por modo: "normal"/"ash" -> {victory, floor, time} (ver better_result).
var best_by_mode: Dictionary = {}
## Reactivos bebidos alguna vez (galería y logro), en el orden en que se identificaron.
var reagents_known: Array[StringName] = []

# --- Partida en curso (no se guarda) ---
var in_run: bool = false
var run_daily: bool = false
var run_items: int = 0
## Objetos ya contados en esta partida (un activo que se cambia y se recoge otra vez no suma).
var run_item_ids: Array[StringName] = []
## Récords de antes de la partida en curso, para avisar de un récord nuevo en el resumen.
var run_prev_runs: int = 0
var run_prev_best_floor: int = 0
var run_prev_best_time: float = 0.0

enum Record { NONE, FLOOR, TIME }


func has(id: StringName) -> bool:
	return achievements.has(id)


## Marca un logro. Devuelve true si es nuevo.
func unlock(id: StringName) -> bool:
	if achievements.has(id) or Achievements.find(id).is_empty():
		return false
	achievements.append(id)
	return true


func on_run_started(is_daily: bool) -> Array[StringName]:
	run_prev_runs = runs
	run_prev_best_floor = best_floor
	run_prev_best_time = best_time
	runs += 1
	in_run = true
	run_daily = is_daily
	run_items = 0
	run_item_ids.clear()
	best_floor = maxi(best_floor, 1)
	return []


func on_floor_reached(floor_number: int) -> Array[StringName]:
	best_floor = maxi(best_floor, floor_number)
	return _check(&"primer_descenso", floor_number >= 2)


func on_enemy_killed(is_boss: bool, floor_number: int) -> Array[StringName]:
	if is_boss:
		bosses_killed += 1
		return _check(Achievements.BOSS_BY_FLOOR.get(floor_number, &""), true)
	enemies_killed += 1
	return _check(&"matarratas", enemies_killed >= Achievements.KILLS_GOAL)


## Campeón vencido (además de contar como enemigo).
func on_champion_killed() -> Array[StringName]:
	champions_killed += 1
	return _check(&"piedra_de_toque", champions_killed >= Achievements.CHAMPIONS_GOAL)


## Variante rara de jefe vencida (por su nombre original).
func on_boss_variant_defeated(boss_name: String) -> Array[StringName]:
	if Achievements.BOSS_VARIANTS.has(boss_name) and not variants_defeated.has(boss_name):
		variants_defeated.append(boss_name)
	var all: bool = true
	for n: String in Achievements.BOSS_VARIANTS:
		all = all and variants_defeated.has(n)
	return _check(&"cuatro_rarezas", all)


func on_item_found(id: StringName = &"") -> Array[StringName]:
	if not in_run or run_item_ids.has(id):
		return []
	if id != &"":
		run_item_ids.append(id)
		discover(id)
	items_found += 1
	run_items += 1
	return _check(&"estanteria_llena", run_items >= Achievements.ITEMS_GOAL)


## Apunta un objeto en la galería. Devuelve true si es nuevo.
func discover(id: StringName) -> bool:
	if id == &"" or discovered.has(id):
		return false
	discovered.append(id)
	return true


func is_discovered(id: StringName) -> bool:
	return discovered.has(id)


## Se ha bebido un reactivo: se apunta en la galería y cuenta para el logro.
func on_reagent_identified(id: StringName) -> Array[StringName]:
	if id == &"" or Reagents.find(id).is_empty():
		return []
	if not reagents_known.has(id):
		reagents_known.append(id)
	return _check(&"cuaderno_de_campo", reagents_known.size() >= Achievements.REAGENTS_GOAL)


func on_synergy() -> Array[StringName]:
	return _check(&"reaccion_en_cadena", in_run)


func on_coins(coins: int) -> Array[StringName]:
	return _check(&"bolsa_pesada", in_run and coins >= Achievements.COINS_GOAL)


func on_run_ended(victory: bool, floor_number: int, time: float, mode: String = "normal") -> Array[StringName]:
	if not in_run:
		return []
	in_run = false
	var out: Array[StringName] = []
	record_mode(mode, victory, floor_number, time)
	if victory:
		victories += 1
		best_time = time if best_time <= 0.0 else minf(best_time, time)
		out.append_array(_check(&"piedra_madre", true))
		out.append_array(_check(&"destilacion_rapida", time < Achievements.FAST_WIN_SECONDS))
		out.append_array(_check(&"corazon_de_ceniza", mode == "ash"))
	else:
		deaths += 1
		deaths_by_floor[floor_number] = int(deaths_by_floor.get(floor_number, 0)) + 1
	out.append_array(_check(&"ritual_del_dia", run_daily))
	return out


## Récord de una partida que acaba: victoria más rápida (o la primera) o planta más honda que
## nunca. La primera partida de todas no cuenta como récord.
func run_record(victory: bool, floor_number: int, time: float) -> Record:
	if run_prev_runs == 0:
		return Record.NONE
	if victory and (run_prev_best_time <= 0.0 or time < run_prev_best_time):
		return Record.TIME
	if floor_number > run_prev_best_floor:
		return Record.FLOOR
	return Record.NONE


func _check(id: StringName, condition: bool) -> Array[StringName]:
	var out: Array[StringName] = []
	if condition and id != &"" and unlock(id):
		out.append(id)
	return out


## Guarda el resultado de una partida en su modo si mejora el mejor. Devuelve true si mejora.
func record_mode(mode: String, victory: bool, floor_number: int, time: float) -> bool:
	var result: Dictionary = {"victory": victory, "floor": floor_number, "time": time}
	if best_by_mode.has(mode) and not better_result(result, best_by_mode[mode]):
		return false
	best_by_mode[mode] = result
	return true


func best_for_mode(mode: String) -> Dictionary:
	return best_by_mode.get(mode, {})


# ---------------------------------------------------------------- desafío diario

## Guarda el resultado si mejora el del día. Devuelve true si es el nuevo mejor.
func record_daily(date: String, victory: bool, floor_number: int, time: float, character: StringName) -> bool:
	var result: Dictionary = {"victory": victory, "floor": floor_number, "time": time, "character": String(character)}
	if daily.has(date) and not better_result(result, daily[date]):
		return false
	daily[date] = result
	return true


## Ganar es mejor que no ganar; luego, llegar más hondo; luego, tardar menos.
static func better_result(a: Dictionary, b: Dictionary) -> bool:
	if bool(a["victory"]) != bool(b["victory"]):
		return bool(a["victory"])
	if int(a["floor"]) != int(b["floor"]):
		return int(a["floor"]) > int(b["floor"])
	return float(a["time"]) < float(b["time"])


func daily_best(date: String) -> Dictionary:
	return daily.get(date, {})


# ---------------------------------------------------------------- disco

func to_config() -> ConfigFile:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("stats", "runs", runs)
	cfg.set_value("stats", "victories", victories)
	cfg.set_value("stats", "deaths", deaths)
	cfg.set_value("stats", "deaths_by_floor", deaths_by_floor)
	cfg.set_value("stats", "enemies_killed", enemies_killed)
	cfg.set_value("stats", "bosses_killed", bosses_killed)
	cfg.set_value("stats", "champions_killed", champions_killed)
	cfg.set_value("stats", "variants_defeated", PackedStringArray(variants_defeated))
	cfg.set_value("stats", "items_found", items_found)
	cfg.set_value("stats", "best_time", best_time)
	cfg.set_value("stats", "best_floor", best_floor)
	var ach: PackedStringArray = PackedStringArray()
	for id: StringName in achievements:
		ach.append(String(id))
	cfg.set_value("achievements", "earned", ach)
	cfg.set_value("daily", "results", daily)
	cfg.set_value("stats", "best_by_mode", best_by_mode)
	var found: PackedStringArray = PackedStringArray()
	for id: StringName in discovered:
		found.append(String(id))
	cfg.set_value("gallery", "items", found)
	var known: PackedStringArray = PackedStringArray()
	for id: StringName in reagents_known:
		known.append(String(id))
	cfg.set_value("gallery", "reagents", known)
	return cfg


func from_config(cfg: ConfigFile) -> void:
	runs = int(cfg.get_value("stats", "runs", 0))
	victories = int(cfg.get_value("stats", "victories", 0))
	deaths = int(cfg.get_value("stats", "deaths", 0))
	deaths_by_floor = {}
	var dbf: Variant = cfg.get_value("stats", "deaths_by_floor", {})
	if dbf is Dictionary:
		for k: Variant in dbf:
			deaths_by_floor[int(k)] = int(dbf[k])
	enemies_killed = int(cfg.get_value("stats", "enemies_killed", 0))
	bosses_killed = int(cfg.get_value("stats", "bosses_killed", 0))
	champions_killed = int(cfg.get_value("stats", "champions_killed", 0))
	variants_defeated.clear()
	for n: Variant in cfg.get_value("stats", "variants_defeated", PackedStringArray()):
		if not variants_defeated.has(str(n)):
			variants_defeated.append(str(n))
	items_found = int(cfg.get_value("stats", "items_found", 0))
	best_time = float(cfg.get_value("stats", "best_time", 0.0))
	best_floor = int(cfg.get_value("stats", "best_floor", 0))
	achievements.clear()
	for id: Variant in cfg.get_value("achievements", "earned", PackedStringArray()):
		if not Achievements.find(StringName(id)).is_empty() and not achievements.has(StringName(id)):
			achievements.append(StringName(id))
	var d: Variant = cfg.get_value("daily", "results", {})
	daily = d if d is Dictionary else {}
	var bm: Variant = cfg.get_value("stats", "best_by_mode", {})
	best_by_mode = bm if bm is Dictionary else {}
	discovered.clear()
	for id: Variant in cfg.get_value("gallery", "items", PackedStringArray()):
		discover(StringName(str(id)))
	reagents_known.clear()
	for id: Variant in cfg.get_value("gallery", "reagents", PackedStringArray()):
		var rid: StringName = StringName(str(id))
		if not Reagents.find(rid).is_empty() and not reagents_known.has(rid):
			reagents_known.append(rid)
