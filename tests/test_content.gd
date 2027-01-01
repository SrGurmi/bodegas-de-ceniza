extends GutTest
## Contenido de las plantas profundas: enemigos nuevos, plantillas y mesa de apuestas.

const DEEP_ENEMIES: Dictionary = {
	&"sudario_errante": 3, &"lapida_errante": 3, &"escoria_ardiente": 4, &"crisol_rabioso": 4,
}


func test_deep_enemies_registered_with_sprite() -> void:
	for id: StringName in DEEP_ENEMIES:
		var e: EnemyData = ContentDB.enemy(id)
		assert_not_null(e, "%s no está en ContentDB" % id)
		if e == null:
			continue
		assert_eq(e.min_floor, DEEP_ENEMIES[id], "%s: planta mínima" % id)
		assert_true(Art.ENEMY_IDS.has(String(e.sprite_id)), "%s: sprite sin registrar" % id)
		assert_not_null(Art.tex(StringName("enemy_" + e.sprite_id)))
		assert_not_null(Art.tex(StringName("enemy_" + e.sprite_id + "_flash")))
		assert_true(SpritesActors.ENEMY_GORE.has(String(e.sprite_id)), "%s: sin color de restos" % id)


func test_deep_enemies_have_their_own_behaviors() -> void:
	var behaviors: Array[int] = []
	for id: StringName in DEEP_ENEMIES:
		var b: int = ContentDB.enemy(id).behavior
		assert_false(behaviors.has(b), "%s repite comportamiento" % id)
		behaviors.append(b)
		assert_gte(b, EnemyData.Behavior.PHASER, "%s debería usar un comportamiento nuevo" % id)


func test_deep_enemies_only_spawn_deep() -> void:
	for tier: int in [1, 2]:
		for floor_number: int in [1, 2]:
			for e: EnemyData in ContentDB.enemies_for(tier, floor_number):
				assert_false(DEEP_ENEMIES.has(e.id), "%s en la planta %d" % [e.id, floor_number])
	var crypt: Array[StringName] = []
	for tier: int in [1, 2]:
		for e: EnemyData in ContentDB.enemies_for(tier, 3):
			crypt.append(e.id)
	assert_true(crypt.has(&"sudario_errante"))
	assert_true(crypt.has(&"lapida_errante"))
	assert_false(crypt.has(&"escoria_ardiente"))
	var oven: Array[StringName] = []
	for tier: int in [1, 2]:
		for e: EnemyData in ContentDB.enemies_for(tier, 4):
			oven.append(e.id)
	for id: StringName in DEEP_ENEMIES:
		assert_true(oven.has(id), "%s debería salir en el Horno frío" % id)


func test_every_template_scene_exists() -> void:
	for def: Dictionary in RoomLayouts.LAYOUTS:
		var scene: PackedScene = ContentDB.template_scene(def["id"])
		assert_not_null(scene, "falta la escena de %s (ejecuta tools/gen_content.sh)" % def["id"])


func test_template_ids_respect_min_floor() -> void:
	var shallow: Array[String] = ContentDB.template_ids(&"normal", 3, 2)
	var deep: Array[String] = ContentDB.template_ids(&"normal", 3, 4)
	assert_false(shallow.has("cripta_03"))
	assert_false(shallow.has("horno_03"))
	assert_true(deep.has("cripta_03"))
	assert_true(deep.has("horno_03"))
	assert_true(ContentDB.template_ids(&"normal", 3).has("horno_03"), "sin planta: todas")
	assert_eq(ContentDB.template_ids(&"altar", 0), ["altar_01"] as Array[String])
	assert_eq(ContentDB.template_ids(&"gamble", 0), ["gamble_01"] as Array[String])


func test_gamble_roll_gives_every_prize() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var counts: Dictionary = {}
	for i: int in 4000:
		var p: int = GambleTable.roll(rng)
		counts[p] = int(counts.get(p, 0)) + 1
	for p: int in GambleTable.Prize.values():
		assert_true(counts.has(p), "premio %d nunca sale" % p)
	var nothing: float = float(counts[GambleTable.Prize.NOTHING]) / 4000.0
	assert_almost_eq(nothing, 0.40, 0.04)
	assert_lt(float(counts[GambleTable.Prize.ITEM]) / 4000.0, 0.08, "el objeto debe ser raro")


func test_gamble_luck_improves_odds() -> void:
	var a: RandomNumberGenerator = RandomNumberGenerator.new()
	var b: RandomNumberGenerator = RandomNumberGenerator.new()
	a.seed = 3
	b.seed = 3
	var nothing_plain: int = 0
	var nothing_lucky: int = 0
	for i: int in 2000:
		if GambleTable.roll(a, 0.0) == GambleTable.Prize.NOTHING:
			nothing_plain += 1
		if GambleTable.roll(b, 5.0) == GambleTable.Prize.NOTHING:
			nothing_lucky += 1
	assert_lt(nothing_lucky, nothing_plain)


# ---------------------------------------------------------------- objetos de la cripta y el horno

const NEW_ITEMS: Array[StringName] = [&"fuelle_de_forja", &"urna_funeraria", &"brasa_eterna",
	&"mortaja_del_maestro", &"crisol_agrietado", &"calavera_de_alquimista", &"sal_de_ceniza", &"soplo_de_ceniza"]


func test_new_items_exist_with_their_own_icon() -> void:
	var fallback: Image = SpritesItems.item_icon("__ninguna__", Color.WHITE, Color.WHITE).img
	for id: StringName in NEW_ITEMS:
		var it: ItemData = ContentDB.item(id)
		assert_not_null(it, "%s no está generado (ejecuta tools/gen_content.sh)" % id)
		if it == null:
			continue
		var icon: Image = SpritesItems.item_icon(String(it.icon_shape), Color.WHITE, Color.WHITE).img
		assert_ne(icon.get_data(), fallback.get_data(), "%s usa el icono por defecto" % id)


## Van juntos y en orden (detrás pueden venir otras ampliaciones, como los de reactivos).
func test_new_items_are_together_in_the_table() -> void:
	var first: int = -1
	for i: int in ItemTable.ITEMS.size():
		if StringName(ItemTable.ITEMS[i]["id"]) == NEW_ITEMS[0]:
			first = i
	assert_gt(first, 0)
	for i: int in NEW_ITEMS.size():
		assert_eq(StringName(ItemTable.ITEMS[first + i]["id"]), NEW_ITEMS[i])


func test_new_synergies_activate() -> void:
	Game.new_run(4242)
	Game.add_item(ContentDB.item(&"brasa_eterna"))
	Game.add_item(ContentDB.item(&"fuelle_de_forja"))
	assert_true(Game.synergy_ids.has(&"forja_viva"))
	var hearts_before: int = Game.stats.max_halves
	Game.add_item(ContentDB.item(&"urna_funeraria"))
	Game.add_item(ContentDB.item(&"mortaja_del_maestro"))
	assert_true(Game.synergy_ids.has(&"rito_funerario"))
	assert_eq(Game.stats.max_halves, hearts_before + 4, "urna +1 y sinergia +1 corazón")
	Game.add_item(ContentDB.item(&"crisol_agrietado"))
	Game.add_item(ContentDB.item(&"mortero_y_mazo"))
	assert_true(Game.synergy_ids.has(&"fundicion"))


func test_crucible_multiplies_damage() -> void:
	Game.new_run(4243)
	var before: float = Game.stats.damage
	Game.add_item(ContentDB.item(&"crisol_agrietado"))
	assert_almost_eq(Game.stats.damage, before * 1.3, 0.01)


# ---------------------------------------------------------------- variante de jefe

func test_boss_variant_is_rare_and_different() -> void:
	var normal: Boss = Room.boss_for_floor(1)
	var sour: Boss = Room.boss_for_floor(1, 0.0)
	assert_true(sour is BossBarricaAgria)
	assert_false(normal is BossBarricaAgria, "sin tirada sale el jefe normal")
	assert_ne(sour.boss_name, normal.boss_name)
	assert_eq(sour.radius, normal.radius, "hereda el cuerpo de la Barrica")
	var tex: Dictionary = sour._build_textures()
	assert_true(tex.has("normal") and tex.has("phase2") and tex.has("flash") and tex.has("flash2"))
	var a: Image = SpritesBosses.boss("barrica", 1).img
	var b: Image = SpritesBosses.boss("barrica_agria", 1).img
	assert_ne(a.get_data(), b.get_data(), "la variante tiene otra paleta")
	var above: Boss = Room.boss_for_floor(1, Room.BOSS_VARIANT_CHANCE + 0.01)
	var other_floor: Boss = Room.boss_for_floor(2, 0.0)
	assert_false(above is BossBarricaAgria)
	assert_false(other_floor is BossBarricaAgria, "solo en la planta 1")
	for b2: Boss in [normal, sour, above, other_floor]:
		b2.free()
