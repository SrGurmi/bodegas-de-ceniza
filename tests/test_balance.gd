extends GutTest
## Equilibrio: invariantes de la curva de dificultad, la economía y los objetos.
## Los números salen de BalanceModel (lo mismo que docs/EQUILIBRIO.md).

## Menos partidas que el informe para que los tests vayan rápido.
const SAMPLES: int = 150


func before_each() -> void:
	Game.new_run(4242)


# ---------------------------------------------------------------- escalado por planta

func test_enemy_hp_scale_starts_at_one_and_grows() -> void:
	assert_eq(Difficulty.enemy_hp_scale(1), 1.0)
	for f: int in range(2, BalanceModel.FLOORS + 1):
		assert_gt(Difficulty.enemy_hp_scale(f), Difficulty.enemy_hp_scale(f - 1), "planta %d" % f)
	# Más allá de la tabla se queda en el último valor.
	assert_eq(Difficulty.enemy_hp_scale(9), Difficulty.enemy_hp_scale(BalanceModel.FLOORS))


func test_enemies_use_the_floor_scale() -> void:
	var data: EnemyData = ContentDB.enemy(&"limo_de_barril")
	var e: Enemy = preload("res://scenes/enemies/enemy.tscn").instantiate()
	e.setup(data, 3, 1)
	assert_almost_eq(e.hp, data.max_hp * Difficulty.enemy_hp_scale(3), 0.001)
	e.free()


func test_damage_never_drops_with_depth() -> void:
	for f: int in range(2, BalanceModel.FLOORS + 1):
		assert_true(Difficulty.contact_damage(1, f) >= Difficulty.contact_damage(1, f - 1))
		assert_true(Difficulty.shot_damage(f) >= Difficulty.shot_damage(f - 1))
	assert_eq(Difficulty.contact_damage(1, 1), 1, "la planta 1 quita medio corazón")
	assert_eq(Difficulty.shot_damage(1), 1)


func test_no_enemy_dies_to_one_base_shot_from_floor_3() -> void:
	for f: int in range(3, BalanceModel.FLOORS + 1):
		for e: EnemyData in ContentDB.ENEMIES:
			assert_gt(BalanceModel.enemy_hp(e, f), PlayerStats.BASE_DAMAGE, "%s en la planta %d" % [e.id, f])
		for e: EnemyData in [ContentDB.enemy(&"mercurio").spawn_child]:
			assert_gt(BalanceModel.enemy_hp(e, f), PlayerStats.BASE_DAMAGE, "%s en la planta %d" % [e.id, f])


func test_no_room_enemy_is_a_damage_sponge() -> void:
	# Ni en la planta 4 hace falta más de 9 disparos base para un enemigo de sala.
	for e: EnemyData in BalanceModel.room_enemies():
		assert_lte(BalanceModel.shots_to_kill(BalanceModel.enemy_hp(e, BalanceModel.FLOORS), PlayerStats.BASE_DAMAGE), 9, String(e.id))


# ---------------------------------------------------------------- jefes

func test_deeper_bosses_have_more_hp() -> void:
	for f: int in range(2, BalanceModel.FLOORS + 1):
		assert_gt(BalanceModel.boss_hp(f), BalanceModel.boss_hp(f - 1), "jefe de la planta %d" % f)
		for phase: int in [1, 2]:
			assert_gt(BalanceModel.boss_phase_hp(f, phase), BalanceModel.boss_phase_hp(f - 1, phase))


func test_boss_spawns_with_scaled_hp() -> void:
	var b: Boss = Room.boss_for_floor(3)
	var base: float = b.max_hp
	b.setup(3, 1)
	add_child_autofree(b)
	assert_almost_eq(b.max_hp, base * Difficulty.boss_hp_scale(3), 0.001)
	assert_almost_eq(b.max_hp, BalanceModel.boss_hp(3), 0.001)


func test_boss_fights_get_longer_but_not_endless() -> void:
	var last: float = 0.0
	for f: int in range(1, BalanceModel.FLOORS + 1):
		var dps: float = BalanceModel.typical_build(f, SAMPLES)["dps"]
		var seconds: float = BalanceModel.boss_hp(f) / dps
		assert_gt(seconds, last, "el jefe de la planta %d dura más que el anterior" % f)
		# Con acierto perfecto: entre 15 s y 60 s de disparo continuo.
		assert_between(seconds, 15.0, 60.0, "planta %d" % f)
		last = seconds


func test_room_clear_time_grows_gently() -> void:
	var last: float = 0.0
	for f: int in range(1, BalanceModel.FLOORS + 1):
		var room_hp: float = BalanceModel.floor_economy(f, SAMPLES)["room_hp"]
		var seconds: float = room_hp / BalanceModel.typical_build(f, SAMPLES)["dps"]
		if last > 0.0:
			assert_between(seconds / last, 1.0, 1.3, "salto de la planta %d" % f)
		last = seconds


# ---------------------------------------------------------------- economía

func test_reward_table_is_a_distribution() -> void:
	var total: float = 0.0
	for entry: Array in Room.REWARD_TABLE:
		assert_gt(float(entry[1]), 0.0)
		total += float(entry[1])
	assert_almost_eq(total, 1.0, 0.0001)
	assert_between(Room.CLEAR_REWARD_CHANCE, 0.0, 1.0)


func test_shop_prices_are_sane() -> void:
	for entry: Array in Room.SHOP_STOCK:
		assert_gt(int(entry[1]), 0, "nada gratis en la tienda")
		assert_lt(int(entry[1]), Room.SHOP_ITEM_PRICE, "el objeto es lo más caro")


func test_treasure_and_shop_are_reachable() -> void:
	var run: Dictionary = BalanceModel.run_economy(SAMPLES)
	var bought: float = 0.0
	for f: int in range(1, BalanceModel.FLOORS + 1):
		assert_gte(run[f]["treasure"], 0.75, "tesoro abierto en la planta %d" % f)
		assert_gte(run[f]["shop"], 0.4, "tienda abierta en la planta %d" % f)
		bought += run[f]["buy"]
	assert_gte(run[1]["shop"], 0.95, "con la llave inicial la primera tienda siempre se abre")
	# Alrededor de un objeto de tienda por partida (sin contar suerte ni sala secreta).
	assert_between(bought, 0.5, 2.0)


func test_coins_per_floor_cover_a_shop_item_in_three_floors() -> void:
	var coins: float = 0.0
	for f: int in range(1, 4):
		coins += BalanceModel.floor_economy(f, SAMPLES)["coins"]
	assert_gte(coins, float(Room.SHOP_ITEM_PRICE))


# ---------------------------------------------------------------- objetos

func test_quality_weights_make_better_items_rarer() -> void:
	var w: Array[float] = ContentDB.QUALITY_WEIGHTS
	assert_eq(w.size(), 5)
	for q: int in range(1, w.size()):
		assert_true(w[q] <= w[q - 1], "calidad %d" % q)
		assert_gt(w[q], 0.0)


func test_every_pool_has_several_qualities() -> void:
	for pool: int in [ItemData.Pool.TREASURE, ItemData.Pool.BOSS, ItemData.Pool.SHOP, ItemData.Pool.SECRET]:
		var dist: Dictionary = BalanceModel.quality_distribution(pool as ItemData.Pool)
		assert_gte(dist.size(), 2, "grupo %d" % pool)
	# El grupo del jefe premia: más calidad alta (3-4) que el del tesoro.
	var boss: Dictionary = BalanceModel.quality_distribution(ItemData.Pool.BOSS)
	var treasure: Dictionary = BalanceModel.quality_distribution(ItemData.Pool.TREASURE)
	assert_gt(_high_quality_share(boss), _high_quality_share(treasure))


func test_passive_power_matches_quality() -> void:
	for it: ItemData in ContentDB.items():
		if it.active:
			continue
		var factor: float = BalanceModel.item_dps_factor(it)
		assert_lte(factor, 2.5, "%s demasiado fuerte" % it.id)
		if it.quality <= 1:
			assert_lte(factor, 1.3, "%s es de calidad %d y multiplica el DPS ×%.2f" % [it.id, it.quality, factor])
		# Si baja el DPS de frente tiene que compensarlo con un efecto.
		if factor < 0.95:
			assert_false(it.shot_effects.is_empty() and it.flags.is_empty(), "%s solo empeora" % it.id)
	# Más lágrimas por ráfaga: a más calidad, más DPS.
	var twin: float = BalanceModel.item_dps_factor(ContentDB.item(&"lentes_gemelas"))
	var spider: float = BalanceModel.item_dps_factor(ContentDB.item(&"ojos_de_arana"))
	assert_gt(spider, twin, "Ojos de araña (calidad 4) supera a Lentes gemelas (calidad 3)")


func test_item_resources_match_the_table() -> void:
	# Los .tres se editan a mano (no se regeneran): deben coincidir con ItemTable.
	for entry: Dictionary in ItemTable.ITEMS:
		var it: ItemData = ContentDB.item(StringName(entry["id"]))
		assert_not_null(it, entry["id"])
		if it == null:
			continue
		for key: String in ["hearts", "heal", "damage", "damage_multiplier", "fire_rate", "fire_rate_multiplier",
				"shot_speed", "shot_range", "move_speed", "luck", "shot_size_multiplier", "extra_shots",
				"charge", "quality", "give_coins", "give_bombs", "give_keys"]:
			if entry.has(key):
				assert_almost_eq(float(it.get(key)), float(entry[key]), 0.0001, "%s.%s" % [it.id, key])


func _high_quality_share(dist: Dictionary) -> float:
	var share: float = 0.0
	for q: int in [3, 4]:
		if dist.has(q):
			share += float(dist[q][1])
	return share
