extends GutTest
## Reactivos (frascos de un solo uso sin identificar), sus objetos y Orso, el aprendiz que
## carga el disparo.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")


## Pool que apunta cada disparo (daño, tamaño y modificadores).
class RecordingPool extends ProjectilePool:
	var shots: Array[Dictionary] = []

	func fire(pos: Vector2, vel: Vector2, dmg: float, shot_range: float, size: float, mods: Array = []) -> Projectile:
		shots.append({"damage": dmg, "size": size, "mods": mods.size(), "speed": vel.length()})
		return super.fire(pos, vel, dmg, shot_range, size, mods)


var _locale: String


func before_each() -> void:
	_locale = TranslationServer.get_locale()
	Game.character = Characters.DEFAULT
	Game.new_run(777)


func after_each() -> void:
	TranslationServer.set_locale(_locale)
	InputBindings.reset_all()
	Game.character = Characters.DEFAULT
	Game.new_run(1)
	Game.reagents.clear()


func _player() -> Player:
	var p: Player = PLAYER_SCENE.instantiate()
	add_child_autofree(p)
	p.set_physics_process(false)
	return p


# ---------------------------------------------------------------- aspectos por semilla

func test_looks_are_a_permutation_reproducible_by_seed() -> void:
	var a: Dictionary = Reagents.looks_for_seed(12345)
	var b: Dictionary = Reagents.looks_for_seed(12345)
	assert_eq(a, b, "misma semilla, mismos colores")
	assert_eq(a.size(), Reagents.LIST.size())
	var used: Array = a.values()
	used.sort()
	var expected: Array = range(Reagents.LOOKS.size())
	assert_eq(used, expected, "cada reactivo tiene un aspecto distinto")
	var differ: int = 0
	for s: int in range(1, 11):
		if Reagents.looks_for_seed(s) != a:
			differ += 1
	assert_eq(differ, 10, "otras semillas reparten distinto")


func test_new_run_uses_the_seed_looks_and_forgets_reagents() -> void:
	Game.add_reagent(&"tintura_de_sangre")
	Game.identify_reagent(&"tintura_de_sangre")
	Game.new_run(555)
	assert_eq(Game.reagent_looks, Reagents.looks_for_seed(555))
	assert_true(Game.reagents.is_empty())
	assert_false(Game.is_reagent_identified(&"tintura_de_sangre"))


func test_every_reagent_has_texts_and_every_look_a_name() -> void:
	for lang: String in ["es", "en"]:
		TranslationServer.set_locale(lang)
		for id: StringName in Reagents.ids():
			for text: String in [Reagents.display_name(id), Reagents.description(id), Reagents.effect_text(id)]:
				assert_false(text.begins_with("REAGENT_"), "%s sin texto en %s" % [id, lang])
		for i: int in Reagents.LOOKS.size():
			assert_false(Reagents.unknown_name(i).contains("REAGENT_"), "aspecto %d sin nombre" % i)
	assert_eq(Reagents.LIST.size(), 12)


# ---------------------------------------------------------------- llevar y beber

func test_capacity_is_one_and_two_with_the_satchel() -> void:
	assert_eq(Game.reagent_capacity(), 1)
	assert_true(Game.add_reagent(&"vapor_helado"))
	assert_false(Game.add_reagent(&"tintura_de_sangre"), "con el cupo lleno no cabe")
	Game.add_item(ContentDB.item(&"faltriquera_de_vidrio"))
	assert_eq(Game.reagent_capacity(), 2)
	assert_true(Game.add_reagent(&"tintura_de_sangre"))
	assert_eq(Game.reagents, [&"vapor_helado", &"tintura_de_sangre"] as Array[StringName])


func test_drinking_identifies_and_empties_the_slot() -> void:
	var p: Player = _player()
	Game.add_reagent(&"agua_de_cartografo")
	watch_signals(Events)
	assert_false(Game.is_reagent_identified(&"agua_de_cartografo"))
	assert_eq(Game.use_reagent(p), &"agua_de_cartografo")
	assert_true(Game.is_reagent_identified(&"agua_de_cartografo"))
	assert_true(Game.reagents.is_empty())
	assert_signal_emitted_with_parameters(Events, "map_reveal_requested", [true])
	assert_signal_emitted(Events, "reagent_identified")
	assert_eq(Game.use_reagent(p), &"", "sin frascos no pasa nada")


func test_affinity_table_identifies_everything_without_counting_as_drunk() -> void:
	watch_signals(Events)
	Game.add_item(ContentDB.item(&"tabla_de_afinidades"))
	for id: StringName in Reagents.ids():
		assert_true(Game.is_reagent_identified(id), "%s identificado" % id)
	assert_signal_not_emitted(Events, "reagent_identified", "identificar con el objeto no es beber")


func test_healing_and_shield_reagents() -> void:
	var p: Player = _player()
	Game.stats.take_damage(4)
	Game.add_reagent(&"tintura_de_sangre")
	Game.use_reagent(p)
	assert_eq(Game.stats.halves, Game.stats.max_halves - 2, "cura un corazón")
	Game.add_reagent(&"vidrio_fundido")
	Game.use_reagent(p)
	assert_true(p.is_invulnerable(), "invulnerable un rato")


func test_gold_balm_turns_coins_into_life() -> void:
	var p: Player = _player()
	Game.stats.take_damage(3)
	Game.add_coins(10)
	Game.add_reagent(&"balsamo_de_oro")
	Game.use_reagent(p)
	assert_eq(Game.stats.halves, Game.stats.max_halves, "llena la vida")
	assert_eq(Game.coins, 1, "3 monedas por medio corazón")


func test_bomb_and_return_reagents_ask_the_world() -> void:
	var p: Player = _player()
	watch_signals(Events)
	Game.add_reagent(&"polvora_liquida")
	Game.use_reagent(p)
	assert_signal_emitted(Events, "bomb_requested")
	Game.add_reagent(&"esencia_de_retorno")
	Game.use_reagent(p)
	assert_signal_emitted(Events, "return_to_start_requested")


func test_fury_and_lead_last_until_leaving_the_room() -> void:
	var p: Player = _player()
	var damage: float = Game.stats.damage
	var speed: float = Game.stats.move_speed
	Game.add_reagent(&"furia_destilada")
	Game.use_reagent(p)
	assert_almost_eq(Game.stats.damage, damage * Reagents.FURY_DAMAGE, 0.01)
	Game.add_reagent(&"lastre_de_plomo")
	Game.use_reagent(p)
	assert_almost_eq(Game.stats.move_speed, speed + Reagents.LEAD_SPEED, 0.01)
	Events.room_entered.emit(Vector2i(1, 0))
	assert_almost_eq(Game.stats.damage, damage, 0.01, "la furia se acaba al cambiar de sala")
	assert_almost_eq(Game.stats.move_speed, speed, 0.01)


func test_room_reagents_hit_every_enemy() -> void:
	var p: Player = _player()
	var room: Room = (preload("res://scenes/rooms/room.tscn") as PackedScene).instantiate()
	add_child_autofree(room)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	room.build(ContentDB.template_scene("start_01"), rng, 1)
	var e: Enemy = room.spawn_enemy(ContentDB.enemy(&"carnero_de_corcho"), room.to_global(room.center()), 1)
	e.hp = 100.0
	await wait_physics_frames(40)
	assert_true(e.is_targetable(), "ya ha aparecido")
	var hp: float = e.hp
	Game.add_reagent(&"vapor_helado")
	Game.use_reagent(p)
	assert_true(e._status.has(&"slow"), "frenado")
	Game.add_reagent(&"aceite_de_llamarada")
	Game.use_reagent(p)
	assert_almost_eq(e.hp, hp - Reagents.FLARE_DAMAGE, 0.01, "15 de daño")
	assert_true(e._status.has(&"burn"), "quemado")


func test_bad_reagents_never_kill_and_eat_coins() -> void:
	var p: Player = _player()
	Game.stats.take_damage(Game.stats.halves - 1)
	Game.add_reagent(&"purgante_amargo")
	Game.use_reagent(p)
	assert_eq(Game.stats.halves, 1, "no quita el último medio corazón")
	Game.stats.heal(4)
	Game.add_reagent(&"purgante_amargo")
	Game.use_reagent(p)
	assert_eq(Game.stats.halves, 4, "si no, quita medio corazón")
	Game.add_coins(9)
	Game.add_reagent(&"acido_voraz")
	Game.use_reagent(p)
	assert_eq(Game.coins, 4, "se come la mitad (redondeando a su favor)")


func test_double_flask_doubles_the_effect() -> void:
	var p: Player = _player()
	Game.add_item(ContentDB.item(&"matraz_de_doble_fondo"))
	Game.stats.take_damage(6)
	var before: int = Game.stats.halves
	Game.add_reagent(&"tintura_de_sangre")
	Game.use_reagent(p)
	assert_eq(Game.stats.halves, before + 4, "dos corazones")


func test_reagent_pickup_is_saved_with_the_room() -> void:
	var room: Room = (preload("res://scenes/rooms/room.tscn") as PackedScene).instantiate()
	add_child_autofree(room)
	room.build(ContentDB.template_scene("start_01"), RandomNumberGenerator.new(), 1)
	var pk: Pickup = room.spawn_pickup(Pickup.Kind.REAGENT, room.center(), 4)
	assert_ne(pk.reagent, &"", "elige un reactivo")
	var state: Dictionary = room.capture_state()
	var copy: Room = (preload("res://scenes/rooms/room.tscn") as PackedScene).instantiate()
	add_child_autofree(copy)
	copy.build(ContentDB.template_scene("start_01"), RandomNumberGenerator.new(), 1)
	copy.restore_state(state)
	var found: Pickup = null
	for n: Node in copy.pickups.get_children():
		if n is Pickup:
			found = n
	assert_not_null(found)
	if found != null:
		assert_eq(found.reagent, pk.reagent)
		assert_eq(found.price, 4)


func test_reagents_are_in_rewards_and_shop() -> void:
	var in_rewards: bool = false
	for entry: Array in Room.REWARD_TABLE:
		if entry[0] == Pickup.Kind.REAGENT:
			in_rewards = true
			assert_lte(float(entry[1]), 0.08, "probabilidad baja")
	assert_true(in_rewards)
	var in_shop: bool = false
	for entry: Array in Room.SHOP_STOCK:
		in_shop = in_shop or entry[0] == Pickup.Kind.REAGENT
	assert_true(in_shop)


func test_pause_shows_held_and_identified_reagents() -> void:
	TranslationServer.set_locale("es")
	Game.add_reagent(&"vapor_helado")
	var strip: PauseMenu.ItemStrip = PauseMenu.ItemStrip.new()
	add_child_autofree(strip)
	var entries: Array[Dictionary] = strip.entries()
	assert_eq(entries.size(), 1)
	assert_eq(entries[0]["effect"], "???", "sin identificar no se sabe qué hace")
	assert_string_contains(entries[0]["name"], "Reactivo ")
	Game.identify_reagent(&"vapor_helado")
	assert_eq(strip.entries()[0]["name"], Reagents.display_name(&"vapor_helado"))
	var book: PauseMenu.ReagentNotebook = PauseMenu.ReagentNotebook.new()
	add_child_autofree(book)
	assert_eq(book.entries().size(), Reagents.LIST.size())
	var known: int = 0
	for e: Dictionary in book.entries():
		if e["effect"] != "???":
			known += 1
	assert_eq(known, 1)


# ---------------------------------------------------------------- galería y logro

func test_drinking_six_different_reagents_unlocks_orso() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	var ids: Array[StringName] = Reagents.ids()
	for i: int in 5:
		assert_eq(d.on_reagent_identified(ids[i]), [] as Array[StringName])
	d.on_reagent_identified(ids[0])
	assert_false(d.has(&"cuaderno_de_campo"), "repetir no cuenta")
	assert_eq(d.on_reagent_identified(ids[5]), [&"cuaderno_de_campo"] as Array[StringName])
	assert_true(Unlocks.character_unlocked(&"orso", d.achievements))
	var loaded: ProgressData = ProgressData.new()
	loaded.from_config(d.to_config())
	assert_eq(loaded.reagents_known, d.reagents_known, "se guarda")


func test_gallery_lists_reagents_known_once_drunk() -> void:
	var d: ProgressData = ProgressData.new()
	var it: ItemData = Reagents.as_item(&"vapor_helado")
	assert_eq(Reagents.id_of_item(it), &"vapor_helado")
	assert_eq(GalleryPanel.item_state(it, d), "unknown")
	d.on_reagent_identified(&"vapor_helado")
	assert_eq(GalleryPanel.item_state(it, d), "known")


# ---------------------------------------------------------------- controles

func test_use_consumable_is_rebindable() -> void:
	assert_has(InputBindings.ACTIONS, &"use_consumable")
	var def: InputEventKey = InputBindings.get_event(&"use_consumable", InputBindings.Slot.KEY) as InputEventKey
	assert_eq(def.physical_keycode, KEY_Q)
	assert_not_null(InputBindings.get_event(&"use_consumable", InputBindings.Slot.PAD))
	var k: InputEventKey = InputEventKey.new()
	k.physical_keycode = KEY_Z
	InputBindings.assign(&"use_consumable", k)
	var saved: Dictionary = InputBindings.to_dict()
	InputBindings.reset_all()
	InputBindings.apply_dict(saved)
	var now: InputEventKey = InputBindings.get_event(&"use_consumable", InputBindings.Slot.KEY) as InputEventKey
	assert_eq(now.physical_keycode, KEY_Z, "se guarda y se carga")


func test_touch_button_appears_with_a_reagent() -> void:
	var tc: TouchControls = TouchControls.new()
	add_child_autofree(tc)
	assert_false(tc.button_rects().has(&"use_consumable"))
	Game.add_reagent(&"vapor_helado")
	var rects: Dictionary = tc.button_rects()
	assert_true(rects.has(&"use_consumable"))
	for a: StringName in rects:
		if a != &"use_consumable":
			assert_false((rects[a] as Rect2).intersects(rects[&"use_consumable"]), "no pisa a %s" % a)
	assert_false((rects[&"use_consumable"] as Rect2).intersects(TouchControls.HUD_RECT))


# ---------------------------------------------------------------- Orso

func test_orso_starts_with_his_rules() -> void:
	Game.character = &"orso"
	Game.new_run(42)
	assert_true(Characters.has_rule(&"orso", "charge_shot"))
	assert_false(Characters.has_rule(&"nix", "charge_shot"))
	assert_eq(Game.tear_color, Color("e8b860"))
	assert_almost_eq(Game.stats.move_speed, PlayerStats.BASE_MOVE_SPEED + 10.0, 0.01)
	assert_true(Game.items.is_empty(), "sin objeto inicial")
	assert_eq(Unlocks.CHARACTERS[&"orso"], &"cuaderno_de_campo")
	var p: Player = _player()
	assert_true(p._charge_shot)


func test_orso_charges_and_releases_one_piercing_drop() -> void:
	Game.character = &"orso"
	Game.new_run(42)
	var p: Player = _player()
	var pool: RecordingPool = RecordingPool.new()
	pool.initial_size = 8
	add_child_autofree(pool)
	p.pool = pool
	var full: float = Player.charge_time(p.stats)
	# Mantener el disparo no dispara nada
	for i: int in 10:
		p._shoot_charged(full / 8.0, Vector2.RIGHT)
	assert_eq(pool.shots.size(), 0, "cargando no dispara")
	assert_almost_eq(p.charge_fraction(), 1.0, 0.001)
	p._shoot_charged(0.016, Vector2.ZERO)
	assert_eq(pool.shots.size(), 1, "al soltar sale una gota")
	assert_almost_eq(pool.shots[0]["damage"], p.stats.damage * Player.CHARGE_DAMAGE, 0.01)
	assert_gt(pool.shots[0]["size"], p.stats.shot_size * 1.5, "más grande")
	assert_eq(pool.shots[0]["mods"], 1, "la gota llena atraviesa")
	# Un toque corto no llega al mínimo
	p._fire_cooldown = 0.0
	p._shoot_charged(full * 0.1, Vector2.RIGHT)
	p._shoot_charged(0.016, Vector2.ZERO)
	assert_eq(pool.shots.size(), 1, "un toque no dispara")


func test_orso_full_charge_matches_nix_stream() -> void:
	var s: PlayerStats = PlayerStats.new().recalculate([])
	var nix_dps: float = s.damage * s.fire_rate
	var ratio: float = Player.charged_dps(s) / nix_dps
	assert_between(ratio, 0.9, 1.15, "cargar del todo rinde como la ráfaga (%.2f)" % ratio)
	# Soltar a medias rinde menos por segundo: compensa cargar del todo.
	var half_dps: float = s.damage * Player.charge_damage_multiplier(0.5) / (Player.charge_time(s) * 0.5 + Player.CHARGE_RECOVERY)
	assert_lt(half_dps, Player.charged_dps(s))
