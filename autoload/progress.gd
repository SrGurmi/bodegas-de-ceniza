extends Node
## Progreso entre partidas (estadísticas, logros, desbloqueos y desafío diario), guardado en
## `user://progress.cfg`. Escucha los eventos de la partida; nadie tiene que llamarlo.
## Los datos y las reglas están en `ProgressData`; aquí solo el disco, los eventos y el aviso.

const PATH: String = "user://progress.cfg"
const DAILY_SALT: String = "bodegas-diario-"

## Las pruebas automáticas juegan partidas, pero no deben tocar el progreso del jugador:
## no se lee ni se guarda nada salvo que cambien `path` a una ruta temporal.
var _testing: bool = OS.get_cmdline_args().has("res://tools/playtest.gd") or DisplayServer.get_name() == "headless"
var path: String = PATH
var data: ProgressData = ProgressData.new()
## La próxima partida es el desafío diario (lo elige el título).
var daily_mode: bool = false
## Fecha del desafío de la partida en curso ("" si no es diario).
var _run_date: String = ""
var _toast: AchievementToast


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _testing:
		load_progress()
	Events.run_started.connect(_on_run_started)
	Events.run_ended.connect(_on_run_ended)
	Events.floor_changed.connect(func(n: int) -> void: _notify(data.on_floor_reached(n)))
	Events.enemy_died.connect(_on_enemy_died)
	Events.item_collected.connect(_on_item)
	Events.reagent_identified.connect(func(id: StringName) -> void:
		if data.in_run:
			_notify(data.on_reagent_identified(id)))
	Events.synergy_activated.connect(func(_n: String) -> void: _notify(data.on_synergy()))
	Events.player_inventory_changed.connect(func(c: int, _b: int, _k: int) -> void: _notify(data.on_coins(c)))
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_toast = AchievementToast.new()
	layer.add_child(_toast)


func _exit_tree() -> void:
	save_progress()


## En móvil el sistema puede cerrar la app en segundo plano sin avisar (no llega `_exit_tree`):
## se guarda al pasar a segundo plano para no perder lo jugado desde el último guardado.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		save_progress()


func load_progress() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	data = ProgressData.new()
	if cfg.load(path) == OK:
		data.from_config(cfg)


func save_progress() -> void:
	if _testing and path == PATH:
		return
	data.to_config().save(path)


## Empieza de cero en memoria (pruebas).
func reset() -> void:
	data = ProgressData.new()
	daily_mode = false
	_run_date = ""


# ---------------------------------------------------------------- consultas

func has_achievement(id: StringName) -> bool:
	return data.has(id)


## Objetos que aún no pueden salir en los grupos (los usa ContentDB.random_item).
func locked_item_ids() -> Array[StringName]:
	return Unlocks.locked_items(data.achievements)


func ash_mode_unlocked() -> bool:
	return Unlocks.ash_mode_unlocked(data.achievements)


func character_unlocked(id: StringName) -> bool:
	return Unlocks.character_unlocked(id, data.achievements)


static func today() -> String:
	return Time.get_date_string_from_system()


## Semilla del desafío de una fecha ("AAAA-MM-DD"): la misma para todos los jugadores.
static func daily_seed(date: String) -> int:
	return posmod(hash(DAILY_SALT + date), 999_999_999) + 1


## Semilla para la próxima partida: la del día en modo diario; 0 (aleatoria) si no.
func run_seed() -> int:
	return daily_seed(today()) if daily_mode else 0


func daily_best_today() -> Dictionary:
	return data.daily_best(today())


# ---------------------------------------------------------------- eventos

func _on_run_started(seed_value: int) -> void:
	var date: String = today()
	_run_date = date if daily_mode and seed_value == daily_seed(date) else ""
	_notify(data.on_run_started(_run_date != ""))
	save_progress()


func _on_run_ended(victory: bool) -> void:
	_notify(data.on_run_ended(victory, Game.floor_number, Game.run_time, Difficulty.mode_id()))
	if _run_date != "":
		data.record_daily(_run_date, victory, Game.floor_number, Game.run_time, Game.character)
		_run_date = ""
	save_progress()


func _on_enemy_died(enemy: Node2D, _pos: Vector2) -> void:
	var is_boss: bool = is_instance_valid(enemy) and enemy.is_in_group(&"boss")
	_notify(data.on_enemy_killed(is_boss, Game.floor_number))
	if is_boss and enemy is Boss and (enemy as Boss).variant:
		_notify(data.on_boss_variant_defeated((enemy as Boss).boss_name))
	elif not is_boss and is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_champion():
		_notify(data.on_champion_killed())


func _on_item(item: Resource) -> void:
	# El objeto inicial del aprendiz no cuenta como encontrado.
	var start: Dictionary = Characters.find(Game.character)
	if item is ItemData and String((item as ItemData).id) == String(start.get("start_item", "")):
		data.discover((item as ItemData).id)  # sí entra en la galería
		return
	_notify(data.on_item_found((item as ItemData).id if item is ItemData else &""))


## Avisa de los logros nuevos y guarda.
func _notify(new_ids: Array[StringName]) -> void:
	if new_ids.is_empty():
		return
	for id: StringName in new_ids:
		Events.achievement_unlocked.emit(id)
		_toast.push(id)
	save_progress()


## Atajo de pruebas con ventana (`call:Progress.debug_unlock_all`): desbloquea todo. En pruebas no se guarda.
func debug_unlock_all() -> void:
	for def: Dictionary in Achievements.LIST:
		data.unlock(StringName(def["id"]))
