extends GutTest
## Objetos: catálogo, modificadores de disparo, estadísticas, sinergias, grupos y activos.


func before_each() -> void:
	Game.new_run(12345)


func test_catalog_has_67_passives_and_12_actives() -> void:
	var passives: int = 0
	var actives: int = 0
	var ids: Array[StringName] = []
	for it: ItemData in ContentDB.items():
		assert_false(ids.has(it.id), "id repetido %s" % it.id)
		ids.append(it.id)
		assert_ne(it.display_name, "", "%s sin nombre" % it.id)
		assert_ne(it.description, "", "%s sin descripción" % it.id)
		assert_false(it.pools.is_empty(), "%s sin grupo" % it.id)
		if it.active:
			actives += 1
			assert_gt(it.charge, 0, "%s activo sin carga" % it.id)
		else:
			passives += 1
	assert_eq(passives, 67)
	assert_eq(actives, 12)


func test_every_shot_effect_builds_a_modifier() -> void:
	for it: ItemData in ContentDB.items():
		for e: StringName in it.shot_effects:
			assert_not_null(ShotModifier.create(e), "%s: efecto %s" % [it.id, e])
	for n: StringName in ShotMods.NAMES:
		assert_not_null(ShotModifier.create(n))


func test_every_item_has_an_icon() -> void:
	for it: ItemData in ContentDB.items():
		var c: Canvas = SpritesItems.item_icon(String(it.icon_shape), it.icon_color, it.icon_color2)
		var opaque: int = 0
		for y: int in c.h:
			for x: int in c.w:
				if c.opaque(x, y):
					opaque += 1
		assert_gt(opaque, 40, "%s: icono casi vacío" % it.id)


func test_damage_item_changes_stats() -> void:
	var before: float = Game.stats.damage
	Game.add_item(ContentDB.item(&"azufre_puro"))
	assert_almost_eq(Game.stats.damage, before * 1.5, 0.01)
	assert_lt(Game.stats.fire_rate, PlayerStats.BASE_FIRE_RATE)


func test_heart_item_raises_max_and_heals() -> void:
	Game.stats.take_damage(3)
	Game.add_item(ContentDB.item(&"corazon_de_piedra"))
	assert_eq(Game.stats.max_halves, (PlayerStats.BASE_MAX_HEARTS + 2) * 2)
	# 3/6 -> el máximo sube a 10 (+4 medios) y cura 4: 3 + 4 + 4 = 11, recortado a 10.
	assert_eq(Game.stats.halves, Game.stats.max_halves)


func test_synergy_activates_with_both_items() -> void:
	watch_signals(Events)
	Game.add_item(ContentDB.item(&"aceite_de_lampara"))
	assert_false(Game.has_flag(&"napalm"))
	Game.add_item(ContentDB.item(&"polvora_humeda"))
	assert_true(Game.has_flag(&"napalm"))
	assert_signal_emitted(Events, "synergy_activated")
	assert_true(Game.synergy_ids.has(&"napalm"))


func test_multishot_counts_with_synergy() -> void:
	Game.add_item(ContentDB.item(&"lentes_gemelas"))
	assert_eq(Game.extra_shots(), 1)
	Game.add_item(ContentDB.item(&"tres_retortas"))
	assert_eq(Game.extra_shots(), 4, "1 + 2 + 1 de la sinergia Mirada de Argos")


func test_random_item_respects_pool_and_exclusions() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 99
	var exclude: Array = []
	for i: int in 30:
		var it: ItemData = ContentDB.random_item(ItemData.Pool.SHOP, rng, exclude)
		if it == null:
			break
		assert_false(exclude.has(it.id), "repetido %s" % it.id)
		exclude.append(it.id)
	var shop_count: int = 0
	for it: ItemData in ContentDB.items():
		if it.pools.has(ItemData.Pool.SHOP):
			shop_count += 1
	assert_gte(exclude.size(), shop_count, "agota la tienda antes de caer a otros grupos")


func test_roll_item_never_repeats_in_a_run() -> void:
	var seen: Array[StringName] = []
	for i: int in 20:
		var it: ItemData = Game.roll_item(ItemData.Pool.TREASURE, Game.rng_loot)
		assert_not_null(it)
		assert_false(seen.has(it.id))
		seen.append(it.id)


func test_active_item_charge_cycle() -> void:
	var it: ItemData = ContentDB.item(&"reloj_de_arena")
	var dropped: ItemData = Game.add_item(it)
	assert_null(dropped)
	assert_true(Game.active_ready(), "llega cargado")
	Game.consume_active()
	assert_false(Game.active_ready())
	for i: int in it.charge:
		Game.charge_active()
	assert_true(Game.active_ready())
	Game.charge_active()
	assert_eq(Game.active_charge, it.charge, "no pasa del máximo")
	var other: ItemData = ContentDB.item(&"escudo_de_vidrio")
	assert_eq(Game.add_item(other), it, "el activo viejo se suelta")


func test_piercing_keeps_projectile_on_enemy() -> void:
	var m: ShotModifier = ShotModifier.create(&"piercing")
	var enemy: Node2D = Node2D.new()
	enemy.add_to_group(&"enemies")
	var wall: Node2D = Node2D.new()
	assert_false(m.on_hit(null, enemy))
	assert_true(m.on_hit(null, wall))
	enemy.free()
	wall.free()


func test_synergies_reference_existing_passives() -> void:
	for def: Dictionary in ItemTable.SYNERGIES:
		for id: String in def["ids"]:
			var it: ItemData = ContentDB.item(StringName(id))
			assert_not_null(it, "%s: falta %s" % [def["id"], id])
			if it != null:
				assert_false(it.active, "%s: %s es activo" % [def["id"], id])
