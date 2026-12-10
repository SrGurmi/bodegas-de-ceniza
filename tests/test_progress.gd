extends GutTest
## Progreso entre partidas: estadísticas, logros, desbloqueos, aprendices y desafío diario.

var _tmp: String = ""


func before_each() -> void:
	Progress.reset()
	Game.character = Characters.DEFAULT
	_tmp = OS.get_temp_dir().path_join("bdc_progress_test_%d.cfg" % randi())


func after_each() -> void:
	Progress.reset()
	Progress.path = Progress.PATH
	Game.character = Characters.DEFAULT
	if FileAccess.file_exists(_tmp):
		DirAccess.remove_absolute(_tmp)


# ---------------------------------------------------------------- datos y logros

func test_achievements_have_unique_ids_and_texts() -> void:
	var ids: Array[String] = []
	for def: Dictionary in Achievements.LIST:
		assert_false(ids.has(def["id"]), "id repetido %s" % def["id"])
		ids.append(def["id"])
		assert_ne(String(def["name"]), "")
		assert_ne(String(def["desc"]), "")
	assert_between(ids.size(), 10, 14, "unos 12 logros")
	for f: int in Achievements.BOSS_BY_FLOOR:
		assert_false(Achievements.find(Achievements.BOSS_BY_FLOOR[f]).is_empty())


func test_kills_and_bosses() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	for i: int in Achievements.KILLS_GOAL - 1:
		assert_eq(d.on_enemy_killed(false, 1), [] as Array[StringName])
	assert_eq(d.on_enemy_killed(false, 1), [&"matarratas"] as Array[StringName])
	assert_eq(d.enemies_killed, Achievements.KILLS_GOAL)
	assert_eq(d.on_enemy_killed(true, 2), [&"vapor_extinto"] as Array[StringName])
	assert_eq(d.on_enemy_killed(true, 2), [] as Array[StringName], "un logro solo se gana una vez")
	assert_eq(d.bosses_killed, 2)
	assert_eq(d.enemies_killed, Achievements.KILLS_GOAL, "los jefes no cuentan como enemigos")


func test_items_coins_synergy_and_floor() -> void:
	var d: ProgressData = ProgressData.new()
	assert_eq(d.on_item_found(), [] as Array[StringName], "fuera de partida no cuenta")
	d.on_run_started(false)
	for i: int in Achievements.ITEMS_GOAL - 1:
		d.on_item_found()
	assert_eq(d.on_item_found(), [&"estanteria_llena"] as Array[StringName])
	assert_eq(d.items_found, Achievements.ITEMS_GOAL)
	assert_eq(d.on_coins(49), [] as Array[StringName])
	assert_eq(d.on_coins(50), [&"bolsa_pesada"] as Array[StringName])
	assert_eq(d.on_synergy(), [&"reaccion_en_cadena"] as Array[StringName])
	assert_eq(d.on_floor_reached(2), [&"primer_descenso"] as Array[StringName])
	assert_eq(d.best_floor, 2)


func test_items_per_run_reset_between_runs() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	for i: int in Achievements.ITEMS_GOAL - 1:
		d.on_item_found()
	d.on_run_ended(false, 1, 10.0)
	d.on_run_started(false)
	assert_eq(d.on_item_found(), [] as Array[StringName], "el contador es por partida")


func test_run_end_stats() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	d.on_run_ended(false, 3, 100.0)
	d.on_run_started(false)
	d.on_run_ended(false, 3, 120.0)
	d.on_run_started(true)
	var got: Array[StringName] = d.on_run_ended(true, 5, 900.0)
	assert_true(got.has(&"piedra_madre"))
	assert_true(got.has(&"destilacion_rapida"))
	assert_true(got.has(&"ritual_del_dia"))
	d.on_run_started(false)
	d.on_run_ended(true, 5, 1500.0)
	assert_eq(d.runs, 4)
	assert_eq(d.victories, 2)
	assert_eq(d.deaths, 2)
	assert_eq(int(d.deaths_by_floor[3]), 2)
	assert_eq(d.best_time, 900.0, "se queda el mejor tiempo")
	assert_eq(d.on_run_ended(false, 1, 1.0), [] as Array[StringName], "sin partida en curso no hace nada")
	assert_eq(d.deaths, 2)


func test_slow_win_is_not_fast() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	var got: Array[StringName] = d.on_run_ended(true, 5, Achievements.FAST_WIN_SECONDS + 1.0)
	assert_false(got.has(&"destilacion_rapida"))
	assert_false(got.has(&"ritual_del_dia"))


func test_config_round_trip() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(true)
	d.on_enemy_killed(true, 1)
	d.on_item_found()
	d.on_run_ended(false, 2, 75.0)
	d.record_daily("2026-12-03", false, 2, 75.0, &"vela")
	var e: ProgressData = ProgressData.new()
	e.from_config(d.to_config())
	assert_eq(e.runs, 1)
	assert_eq(e.deaths, 1)
	assert_eq(int(e.deaths_by_floor[2]), 1)
	assert_eq(e.bosses_killed, 1)
	assert_eq(e.items_found, 1)
	assert_eq(e.achievements, d.achievements)
	assert_true(e.has(&"tapon_de_corcho"))
	assert_eq(int(e.daily_best("2026-12-03")["floor"]), 2)


func test_unknown_achievements_in_file_are_ignored() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("achievements", "earned", PackedStringArray(["piedra_madre", "inventado", "piedra_madre"]))
	var d: ProgressData = ProgressData.new()
	d.from_config(cfg)
	assert_eq(d.achievements, [&"piedra_madre"] as Array[StringName])


# ---------------------------------------------------------------- desafío diario

func test_daily_seed_is_stable_and_in_range() -> void:
	var a: int = Progress.daily_seed("2026-12-03")
	assert_eq(a, Progress.daily_seed("2026-12-03"))
	assert_ne(a, Progress.daily_seed("2026-12-04"))
	assert_between(a, 1, 999_999_999)
	assert_eq(Progress.run_seed(), 0, "fuera del modo diario la semilla es aleatoria")
	Progress.daily_mode = true
	assert_eq(Progress.run_seed(), Progress.daily_seed(Progress.today()))


func test_daily_keeps_best_result() -> void:
	var d: ProgressData = ProgressData.new()
	assert_true(d.record_daily("2026-12-03", false, 2, 300.0, &"nix"))
	assert_false(d.record_daily("2026-12-03", false, 1, 100.0, &"nix"), "menos hondo es peor")
	assert_true(d.record_daily("2026-12-03", false, 2, 200.0, &"nix"), "igual de hondo pero antes")
	assert_true(d.record_daily("2026-12-03", true, 5, 2000.0, &"nix"), "ganar siempre es mejor")
	assert_false(d.record_daily("2026-12-03", false, 4, 50.0, &"nix"))
	assert_true(bool(d.daily_best("2026-12-03")["victory"]))
	assert_true(d.daily_best("2026-12-04").is_empty())


func test_daily_run_through_events() -> void:
	Progress.daily_mode = true
	Game.new_run(Progress.run_seed())
	Game.floor_number = 3
	Game.end_run(false)
	var best: Dictionary = Progress.daily_best_today()
	assert_eq(int(best["floor"]), 3)
	assert_true(Progress.has_achievement(&"ritual_del_dia"))
	Progress.daily_mode = false
	Game.new_run(777)
	Game.end_run(false)
	assert_eq(Progress.data.daily.size(), 1, "una partida normal no cuenta como diaria")


# ---------------------------------------------------------------- autoload y eventos

func test_events_feed_progress() -> void:
	Game.new_run(4242)
	assert_eq(Progress.data.runs, 1)
	var boss: Node2D = Node2D.new()
	boss.add_to_group(&"boss")
	var rat: Node2D = Node2D.new()
	Events.enemy_died.emit(rat, Vector2.ZERO)
	Events.enemy_died.emit(boss, Vector2.ZERO)
	Game.add_item(ContentDB.item(&"ojo_de_triton"))
	Game.next_floor()
	assert_eq(Progress.data.enemies_killed, 1)
	assert_eq(Progress.data.bosses_killed, 1)
	assert_eq(Progress.data.items_found, 1)
	assert_true(Progress.has_achievement(&"tapon_de_corcho"))
	assert_true(Progress.has_achievement(&"primer_descenso"))
	Game.end_run(true)
	assert_eq(Progress.data.victories, 1)
	assert_true(Progress.character_unlocked(&"vela"))
	boss.free()
	rat.free()


func test_save_and_load_with_temp_path() -> void:
	Progress.path = _tmp
	Progress.data.on_run_started(false)
	Progress.data.unlock(&"bolsa_pesada")
	Progress.save_progress()
	assert_true(FileAccess.file_exists(_tmp))
	Progress.reset()
	assert_false(Progress.has_achievement(&"bolsa_pesada"))
	Progress.load_progress()
	assert_true(Progress.has_achievement(&"bolsa_pesada"))
	assert_eq(Progress.data.runs, 1)


func test_no_save_to_player_file_while_testing() -> void:
	# En headless el progreso nunca se escribe en la ruta real del jugador.
	assert_true(Progress._testing)
	assert_eq(Progress.path, Progress.PATH)


# ---------------------------------------------------------------- desbloqueos

func test_unlock_list_references_real_content() -> void:
	for id: StringName in Unlocks.ITEMS:
		assert_not_null(ContentDB.item(id), "objeto %s" % id)
		assert_false(Achievements.find(Unlocks.ITEMS[id]).is_empty(), "logro de %s" % id)
	for id: StringName in Unlocks.CHARACTERS:
		assert_true(Characters.ids().has(id))
		assert_false(Achievements.find(Unlocks.CHARACTERS[id]).is_empty())
		var start: Dictionary = Characters.find(id)
		if start.has("start_item"):
			assert_false(Unlocks.ITEMS.has(StringName(start["start_item"])), "el objeto inicial no puede estar bloqueado")


func test_locked_items_never_roll() -> void:
	var locked: Array[StringName] = Progress.locked_item_ids()
	assert_eq(locked.size(), Unlocks.ITEMS.size(), "sin logros, todo lo de la lista está bloqueado")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for pool: int in [ItemData.Pool.TREASURE, ItemData.Pool.BOSS, ItemData.Pool.SHOP, ItemData.Pool.SECRET]:
		rng.seed = 7 + pool
		var exclude: Array = []
		for i: int in 120:
			var it: ItemData = ContentDB.random_item(pool, rng, exclude)
			if it == null:
				break
			assert_false(locked.has(it.id), "%s está bloqueado" % it.id)
			exclude.append(it.id)
		assert_eq(exclude.size(), ContentDB.items().size() - locked.size(), "salen todos los demás")


func test_unlocked_items_can_roll() -> void:
	Progress.debug_unlock_all()
	assert_eq(Progress.locked_item_ids().size(), 0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var exclude: Array = []
	for i: int in ContentDB.items().size():
		var it: ItemData = ContentDB.random_item(ItemData.Pool.TREASURE, rng, exclude)
		exclude.append(it.id)
	for id: StringName in Unlocks.ITEMS:
		assert_true(exclude.has(id), "%s ya sale" % id)


## Los textos dependen del idioma: se fija aquí para no depender del sistema (en el CI de
## GitHub es inglés).
func _with_locale(locale: String, body: Callable) -> void:
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale(locale)
	body.call()
	TranslationServer.set_locale(before)


func test_reward_text() -> void:
	_with_locale("es", func() -> void:
		assert_string_contains(AchievementsPanel.reward_text(&"piedra_madre"), "Vela (aprendiz)")
		assert_string_contains(AchievementsPanel.reward_text(&"primer_descenso"), "Lentes gemelas"))
	_with_locale("en", func() -> void:
		assert_string_contains(AchievementsPanel.reward_text(&"piedra_madre"), "Vela (apprentice)")
		assert_string_contains(AchievementsPanel.reward_text(&"primer_descenso"), "Twin Lenses"))
	assert_eq(AchievementsPanel.reward_text(&"ninguno"), "")


# ---------------------------------------------------------------- aprendices

func test_second_character_is_locked_until_a_win() -> void:
	assert_true(Progress.character_unlocked(&"nix"))
	assert_false(Progress.character_unlocked(&"vela"))
	Progress.data.unlock(&"piedra_madre")
	assert_true(Progress.character_unlocked(&"vela"))


func test_nix_starts_as_before() -> void:
	Game.new_run(123)
	assert_eq(Game.stats.max_halves, PlayerStats.BASE_MAX_HEARTS * 2)
	assert_eq(Game.stats.damage, PlayerStats.BASE_DAMAGE)
	assert_null(Game.active_item)
	assert_eq(Game.tear_color, SpritesActors.ESSENCE)


func test_vela_stats_art_and_start_item() -> void:
	Game.character = &"vela"
	Game.new_run(123)
	var def: Dictionary = Characters.find(&"vela")
	assert_eq(Game.stats.max_halves, (PlayerStats.BASE_MAX_HEARTS + int(def["hearts"])) * 2)
	assert_eq(Game.stats.halves, Game.stats.max_halves, "empieza con la vida llena")
	assert_gt(Game.stats.damage, PlayerStats.BASE_DAMAGE)
	assert_lt(Game.stats.fire_rate, PlayerStats.BASE_FIRE_RATE)
	assert_lt(Game.stats.move_speed, PlayerStats.BASE_MOVE_SPEED)
	assert_eq(Game.tear_color, Color(def["tear_color"]))
	assert_not_null(Game.active_item)
	assert_eq(Game.active_item.id, StringName(def["start_item"]))
	assert_eq(Progress.data.items_found, 0, "el objeto inicial no cuenta como encontrado")
	# Un objeto con color de lágrima manda sobre el del aprendiz.
	Game.add_item(ContentDB.item(&"belladona"))
	assert_eq(Game.tear_color, Color("7ad03a"))
	for k: String in ["_head_0", "_head_1_blink", "_head_2", "_body_0", "_body_side_2"]:
		assert_not_null(Art.tex(StringName(Characters.art_prefix(&"vela") + k)), k)


func test_character_art_differs_from_nix() -> void:
	var pal: Dictionary = Characters.find(&"vela")["palette"]
	var a: Image = SpritesActors.nix_head(0, false).img
	var b: Image = SpritesActors.nix_head(0, false, pal).img
	assert_ne(a.get_data(), b.get_data())
	assert_eq(SpritesActors.nix_body(1, true).img.get_data(), SpritesActors.nix_body(1, true, {}).img.get_data(),
		"sin paleta, Nix queda igual")


func test_stats_lines() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	d.on_run_ended(true, 5, 754.0)
	_with_locale("es", func() -> void:
		var cols: Array = StatsPanel.lines(d, {})
		assert_eq(cols.size(), 2)
		var left: Array = cols[0]
		assert_eq(left[0][0], "Partidas")
		assert_eq(left[0][1], "1")
		assert_eq(left[7][1], "12:34")
		assert_eq(StatsPanel.daily_text({}), "sin jugar")
		var right: Array = cols[1]
		assert_string_contains(right[-1][0], "sin jugar")
		assert_eq(StatsPanel.daily_text({"victory": false, "floor": 3, "time": 1.0}), "planta 3"))
	_with_locale("en", func() -> void:
		var cols: Array = StatsPanel.lines(d, {})
		assert_eq(cols[0][0][0], "Runs")
		assert_eq(StatsPanel.daily_text({}), "not played")
		assert_eq(StatsPanel.daily_text({"victory": false, "floor": 3, "time": 1.0}), "floor 3"))
