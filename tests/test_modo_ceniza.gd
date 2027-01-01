extends GutTest
## Modo Ceniza: desbloqueo, efecto en enemigos, jefes, vida y recompensas, logro y mejor
## resultado por modo.

var _locale: String


func before_each() -> void:
	_locale = TranslationServer.get_locale()
	Difficulty.ash_mode = false
	Progress.reset()
	Game.character = Characters.DEFAULT


func after_each() -> void:
	TranslationServer.set_locale(_locale)
	Difficulty.ash_mode = false
	Progress.reset()
	Game.character = Characters.DEFAULT
	Game.new_run(1)


func test_normal_mode_is_the_default() -> void:
	assert_false(Difficulty.is_ash_mode())
	assert_eq(Difficulty.ash_scale(), 1.0)
	assert_eq(Difficulty.reward_scale(), 1.0)
	assert_null(Difficulty.ash_penalty_item())
	assert_eq(Difficulty.mode_id(), "normal")


func test_ash_mode_toughens_enemies_and_bosses() -> void:
	var hp: Array[float] = []
	var boss: Array[float] = []
	var contact: Array[int] = []
	var shot: Array[int] = []
	for f: int in range(1, 5):
		hp.append(Difficulty.enemy_hp_scale(f))
		boss.append(Difficulty.boss_hp_scale(f))
		contact.append(Difficulty.contact_damage(1, f))
		shot.append(Difficulty.shot_damage(f))
	Difficulty.ash_mode = true
	assert_true(Difficulty.is_ash_mode())
	assert_gt(Difficulty.ash_scale(), 1.0)
	assert_eq(Difficulty.mode_id(), "ash")
	for f: int in range(1, 5):
		assert_almost_eq(Difficulty.enemy_hp_scale(f), hp[f - 1] * Difficulty.ASH_ENEMY_HP, 0.0001, "planta %d" % f)
		assert_almost_eq(Difficulty.boss_hp_scale(f), boss[f - 1] * Difficulty.ASH_BOSS_HP, 0.0001, "planta %d" % f)
		assert_gte(Difficulty.contact_damage(1, f), contact[f - 1])
		assert_gte(Difficulty.shot_damage(f), shot[f - 1])
	assert_gt(Difficulty.contact_damage(1, 2), contact[1], "más daño de contacto desde la planta 2")
	assert_gt(Difficulty.shot_damage(3), shot[2], "disparos más fuertes desde la planta 3")


func test_ash_mode_spawns_tougher_enemies() -> void:
	var data: EnemyData = ContentDB.enemy(&"limo_de_barril")
	var e: Enemy = preload("res://scenes/enemies/enemy.tscn").instantiate()
	e.setup(data, 2, 1)
	var normal_hp: float = e.hp
	e.free()
	Difficulty.ash_mode = true
	e = preload("res://scenes/enemies/enemy.tscn").instantiate()
	e.setup(data, 2, 1)
	assert_almost_eq(e.hp, normal_hp * Difficulty.ASH_ENEMY_HP, 0.001)
	e.free()


func test_ash_mode_starts_with_one_heart_less() -> void:
	Game.new_run(55)
	var normal_max: int = Game.stats.max_halves
	Difficulty.ash_mode = true
	Game.new_run(55)
	assert_eq(Game.stats.max_halves, normal_max - Difficulty.ASH_HEART_PENALTY * 2)
	assert_eq(Game.stats.halves, Game.stats.max_halves, "empieza con la vida llena")


func test_ash_mode_gives_fewer_rewards() -> void:
	var normal: float = Room.clear_reward_chance()
	Difficulty.ash_mode = true
	assert_almost_eq(Room.clear_reward_chance(), normal * Difficulty.ASH_REWARD_SCALE, 0.0001)
	assert_lt(Room.clear_reward_chance(), normal)


func test_ash_mode_unlocks_by_winning() -> void:
	assert_false(Unlocks.ash_mode_unlocked([]))
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	d.on_run_ended(false, 3, 600.0)
	assert_false(Unlocks.ash_mode_unlocked(d.achievements), "perder no lo desbloquea")
	d.on_run_started(false)
	d.on_run_ended(true, 5, 1500.0)
	assert_true(Unlocks.ash_mode_unlocked(d.achievements), "vencer a la Piedra Madre lo desbloquea")
	Progress.data = d
	assert_true(Progress.ash_mode_unlocked())


func test_ash_achievement_only_in_ash_mode() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	var got: Array[StringName] = d.on_run_ended(true, 5, 1500.0, "normal")
	assert_false(got.has(&"corazon_de_ceniza"))
	d.on_run_started(false)
	d.on_run_ended(false, 4, 900.0, "ash")
	assert_false(d.has(&"corazon_de_ceniza"), "hay que ganar")
	d.on_run_started(false)
	got = d.on_run_ended(true, 5, 1700.0, "ash")
	assert_true(got.has(&"corazon_de_ceniza"))
	assert_false(Achievements.find(&"corazon_de_ceniza").is_empty())


func test_best_result_is_kept_per_mode() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	d.on_run_ended(false, 3, 600.0, "normal")
	d.on_run_started(false)
	d.on_run_ended(false, 2, 300.0, "ash")
	d.on_run_started(false)
	d.on_run_ended(false, 2, 100.0, "normal")
	assert_eq(int(d.best_for_mode("normal")["floor"]), 3, "se queda el mejor")
	assert_eq(int(d.best_for_mode("ash")["floor"]), 2)
	d.on_run_started(false)
	d.on_run_ended(true, 5, 1200.0, "ash")
	assert_true(bool(d.best_for_mode("ash")["victory"]))
	assert_false(bool(d.best_for_mode("normal")["victory"]), "cada modo por separado")
	# Se guarda y se carga.
	var loaded: ProgressData = ProgressData.new()
	loaded.from_config(d.to_config())
	assert_eq(loaded.best_for_mode("ash"), d.best_for_mode("ash"))
	assert_eq(loaded.best_for_mode("normal"), d.best_for_mode("normal"))


func test_run_end_records_current_mode() -> void:
	Difficulty.ash_mode = true
	Game.new_run(77)
	Game.floor_number = 3
	Game.end_run(false)
	assert_eq(int(Progress.data.best_for_mode("ash").get("floor", 0)), 3)
	assert_true(Progress.data.best_for_mode("normal").is_empty())


func test_stats_panel_shows_best_per_mode() -> void:
	TranslationServer.set_locale("en")
	var d: ProgressData = ProgressData.new()
	d.record_mode("ash", false, 4, 500.0)
	var left: Array = StatsPanel.lines(d, {})[0]
	var texts: Array[String] = []
	for pair: Array in left:
		texts.append("%s=%s" % [pair[0], pair[1]])
	assert_has(texts, "Best (Normal)=-")
	assert_has(texts, "Best (Ash)=floor 4")


func test_ash_mode_reward_mentions_the_mode() -> void:
	TranslationServer.set_locale("en")
	assert_string_contains(AchievementsPanel.reward_text(Unlocks.ASH_MODE), "Ash mode")
