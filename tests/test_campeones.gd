extends GutTest
## Enemigos campeón, variantes de jefe y sus logros.

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
var VARIANTS: Array = [BossBarricaAgria, BossAlambiqueVerdete, BossMaestroAureo, BossAtanorNegro]

var _locale: String


## Pool de disparos enemigos que cuenta cuántos se lanzan.
class CountingPool extends ProjectilePool:
	var fired: int = 0

	func fire(pos: Vector2, vel: Vector2, dmg: float, shot_range: float, size: float, mods: Array = []) -> Projectile:
		fired += 1
		return super.fire(pos, vel, dmg, shot_range, size, mods)


func before_each() -> void:
	Game.new_run(4242)
	_locale = TranslationServer.get_locale()


func after_each() -> void:
	TranslationServer.set_locale(_locale)


func _room(template: String = "start_01", floor_number: int = 4, room_kind: FloorLayout.RoomKind = FloorLayout.RoomKind.NORMAL) -> Room:
	var room: Room = ROOM_SCENE.instantiate()
	room.kind = room_kind
	add_child_autofree(room)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	room.build(ContentDB.template_scene(template), rng, floor_number)
	room.build_walls()
	return room


func _pool() -> CountingPool:
	var pool: CountingPool = CountingPool.new()
	pool.player_shots = false
	pool.initial_size = 64
	pool.add_to_group(&"enemy_shots")
	add_child_autofree(pool)
	return pool


# ---------------------------------------------------------------- probabilidad y semilla

func test_champion_chance_grows_by_floor() -> void:
	assert_almost_eq(Difficulty.champion_chance(1), 0.05, 0.001)
	assert_almost_eq(Difficulty.champion_chance(4), 0.15, 0.001)
	for f: int in range(2, 5):
		assert_gt(Difficulty.champion_chance(f), Difficulty.champion_chance(f - 1), "planta %d" % f)
	assert_eq(Difficulty.champion_chance(9), Difficulty.champion_chance(4), "más allá, el último valor")


func test_roll_frequency_matches_the_floor_chance() -> void:
	var data: EnemyData = ContentDB.enemy(&"limo_de_barril")
	for f: int in range(1, 5):
		var hits: int = 0
		var n: int = 6000
		for s: int in n:
			if Champions.roll(data, f, s * 7919 + 13) != &"":
				hits += 1
		assert_almost_eq(float(hits) / n, Difficulty.champion_chance(f), 0.015, "planta %d" % f)


func test_every_champion_kind_can_come_out() -> void:
	var data: EnemyData = ContentDB.enemy(&"limo_de_barril")
	var seen: Dictionary = {}
	for s: int in 4000:
		var k: StringName = Champions.roll(data, 4, s)
		if k != &"":
			seen[k] = true
	assert_eq(seen.size(), Champions.LIST.size())


func test_salt_is_never_rolled_for_splitters_nor_tier_zero() -> void:
	var splitter: EnemyData = ContentDB.enemy(&"mercurio")
	for s: int in 3000:
		assert_ne(Champions.roll(splitter, 4, s), Champions.SAL)
		if s < 200:
			assert_eq(Champions.roll(splitter.spawn_child, 4, s), &"", "lo que nace de otros no es campeón")


## Misma semilla de partida y misma sala: los mismos campeones en los mismos enemigos.
func test_same_seed_gives_the_same_champions() -> void:
	var first: Array = _champions_for_seeds(4)
	var second: Array = _champions_for_seeds(4)
	assert_eq(first, second)
	var champions: int = 0
	for k: StringName in first:
		if k != &"":
			champions += 1
	assert_gt(champions, 0, "con tantas salas en la planta 4 sale alguno")
	assert_lt(champions, first.size(), "y no todos")


func _champions_for_seeds(floor_number: int) -> Array:
	var out: Array = []
	for s: int in 40:
		var room: Room = _room("normal_01", floor_number)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 1000 + s
		room.spawn_enemies(rng)
		for e: Node in room.enemies.get_children():
			if e is Enemy:
				out.append((e as Enemy).champion)
		room.free()
	return out


## La tirada de campeón no gasta números del RNG de enemigos: las especies salen igual.
func test_champion_roll_does_not_shift_the_enemy_sequence() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	var room: Room = _room("normal_01", 4)
	room.spawn_enemies(rng)
	var after: int = rng.randi()
	var rng2: RandomNumberGenerator = RandomNumberGenerator.new()
	rng2.seed = 77
	var room2: Room = _room("normal_01", 4)
	var markers: int = room2.template.markers(&"enemy").size()
	for m: int in markers:
		var tier: int = int(room2.template.markers(&"enemy")[m].get_meta("tier", 1))
		var options: Array[EnemyData] = ContentDB.enemies_for(tier, 4)
		if options.is_empty():
			continue
		rng2.randi_range(0, options.size() - 1)
		rng2.randi()
	assert_eq(after, rng2.randi(), "dos números por enemigo, como antes")


# ---------------------------------------------------------------- efectos

func test_champion_has_more_hp_aura_and_is_flagged() -> void:
	var room: Room = _room()
	var data: EnemyData = ContentDB.enemy(&"limo_de_barril")
	var normal: Enemy = room.spawn_enemy(data, room.to_global(room.center()), 1)
	var champ: Enemy = room.spawn_enemy(data, room.to_global(room.center() + Vector2(40, 0)), 1)
	champ.make_champion(Champions.PLOMO)
	assert_true(champ.is_champion())
	assert_false(normal.is_champion())
	assert_almost_eq(champ.hp, normal.hp * 2.2, 0.01)
	assert_lt(champ.data.speed, data.speed, "el plomo es más lento")
	assert_eq(data.speed, ContentDB.enemy(&"limo_de_barril").speed, "no toca el recurso compartido")
	assert_eq(champ.find_children("*", "ChampionAura", false, false).size(), 1)
	assert_ne(champ.sprite.modulate, Color.WHITE, "lleva tinte")
	champ.push(Vector2(500, 0))
	assert_eq(champ._knock, Vector2.ZERO, "el plomo no retrocede")


func test_champion_drops_a_guaranteed_reward() -> void:
	var room: Room = _room()
	var keep: Enemy = room.spawn_enemy(ContentDB.enemy(&"retorta"), room.to_global(room.center() + Vector2(-80, 0)), 2)
	keep.set_physics_process(false)
	var champ: Enemy = room.spawn_enemy(ContentDB.enemy(&"rata_de_bodega"), room.to_global(room.center()), 1)
	champ.make_champion(Champions.MERCURIO)
	var before: int = room.pickups.get_child_count()
	champ.die()
	await wait_physics_frames(2)
	assert_eq(room.pickups.get_child_count(), before + 1, "recompensa extra al morir")


func test_salt_champion_splits_in_two_small_ones() -> void:
	var room: Room = _room()
	var champ: Enemy = room.spawn_enemy(ContentDB.enemy(&"limo_de_barril"), room.to_global(room.center()), 1)
	champ.make_champion(Champions.SAL)
	var full_hp: float = champ.data.max_hp * Difficulty.enemy_hp_scale(4)
	champ.die()
	await wait_physics_frames(2)
	var kids: Array[Enemy] = []
	for e: Node in room.enemies.get_children():
		if e is Enemy and not e.is_queued_for_deletion():
			kids.append(e)
	assert_eq(kids.size(), 2)
	for k: Enemy in kids:
		assert_false(k.is_champion(), "las crías no son campeones")
		assert_lt(k.body_scale, 1.0)
		assert_lt(k.hp, full_hp)


func test_sulfur_leaves_fire_and_volatile_explodes() -> void:
	var room: Room = _room()
	var sulfur: Enemy = room.spawn_enemy(ContentDB.enemy(&"limo_de_barril"), room.to_global(room.center()), 1)
	sulfur.make_champion(Champions.AZUFRE)
	var volatile: Enemy = room.spawn_enemy(ContentDB.enemy(&"limo_de_barril"), room.to_global(room.center() + Vector2(60, 0)), 2)
	volatile.make_champion(Champions.VOLATIL)
	sulfur.die()
	volatile.die()
	await wait_physics_frames(2)
	assert_eq(room.hazards.find_children("*", "FireHazard", false, false).size(), Champions.SULFUR_FLAMES)
	assert_eq(room.hazards.find_children("*", "VolatileCore", false, false).size(), 1)
	var player: Player = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false)
	player.global_position = room.to_global(room.center() + Vector2(60, 10))
	var hp: int = player.stats.halves
	await wait_seconds(Champions.VOLATILE_FUSE + 0.2)
	assert_eq(room.hazards.find_children("*", "VolatileCore", false, false).size(), 0, "estalla")
	assert_lt(player.stats.halves, hp, "a Nix dentro del círculo le daña")


func test_glass_shell_stops_one_hit_and_regrows() -> void:
	var room: Room = _room()
	var e: Enemy = room.spawn_enemy(ContentDB.enemy(&"retorta"), room.to_global(room.center()), 1)
	e.make_champion(Champions.VITREO)
	e.state = Enemy.State.IDLE
	var hp: float = e.hp
	e.hurt(3.0)
	assert_eq(e.hp, hp, "el caparazón para el primer golpe")
	e.hurt(3.0)
	assert_almost_eq(e.hp, hp - 3.0, 0.001, "el segundo entra")
	e.hurt(1.0, Vector2.ZERO, false)
	assert_almost_eq(e.hp, hp - 4.0, 0.001, "los estados no rompen ni se paran con el caparazón")


func test_summoned_enemies_are_never_champions() -> void:
	var room: Room = _room()
	room._on_spawn_requested(ContentDB.enemy(&"rata_de_bodega"), room.to_global(room.center()), null)
	for e: Node in room.enemies.get_children():
		assert_false((e as Enemy).is_champion())


func test_champion_name_is_translated() -> void:
	var data: EnemyData = ContentDB.enemy(&"rata_de_bodega")
	TranslationServer.set_locale("es")
	assert_eq(Champions.display_name(Champions.AZUFRE, data), "Rata de bodega de Azufre")
	TranslationServer.set_locale("en")
	assert_eq(Champions.display_name(Champions.AZUFRE, data), "Cellar Rat (Sulfur)")


# ---------------------------------------------------------------- variantes de jefe

func test_each_floor_has_a_variant_boss() -> void:
	var names: Array[String] = []
	for f: int in range(1, 5):
		var normal: Boss = Room.boss_for_floor(f)
		var variant: Boss = Room.boss_for_floor(f, 0.0)
		assert_true(variant.variant, "planta %d" % f)
		assert_false(normal.variant)
		assert_true(is_instance_of(variant, VARIANTS[f - 1]), "planta %d" % f)
		assert_ne(variant.boss_name, normal.boss_name)
		assert_false(names.has(variant.boss_name))
		names.append(variant.boss_name)
		assert_true(Achievements.BOSS_VARIANTS.has(variant.boss_name), "cuenta para el logro")
		var tex: Dictionary = variant._build_textures()
		assert_true(tex.has("normal") and tex.has("phase2") and tex.has("flash"))
		normal.free()
		variant.free()


func test_variant_sprites_differ_from_the_normal_boss() -> void:
	for pair: Array in [["alambique", "alambique_verdete"], ["maestro", "maestro_aureo"], ["atanor", "atanor_negro"]]:
		for phase: int in [1, 2]:
			var a: Image = SpritesBosses.boss(pair[0], phase).img
			var b: Image = SpritesBosses.boss(pair[1], phase).img
			assert_eq(a.get_size(), b.get_size())
			assert_ne(a.get_data(), b.get_data(), "%s fase %d" % [pair[1], phase])


func test_variant_names_are_translated() -> void:
	TranslationServer.set_locale("en")
	assert_eq(I18n.boss_name("Alambique de Verdete"), "Verdigris Alembic")
	assert_eq(I18n.boss_name("Maestro Áureo"), "Gilded Master")
	assert_eq(I18n.boss_name("Atanor Negro"), "Black Athanor")
	TranslationServer.set_locale("es")
	assert_eq(I18n.boss_name("Maestro Áureo"), "Maestro Áureo")


## Cada variante entra, ataca en las dos fases sin errores, escala con la planta y muere.
func test_each_variant_fights_both_phases_and_dies() -> void:
	for f: int in range(1, 5):
		var room: Room = _room("boss_01", f, FloorLayout.RoomKind.BOSS)
		var pool: CountingPool = _pool()
		var player: Player = PLAYER_SCENE.instantiate()
		add_child_autofree(player)
		player.set_physics_process(false)
		Game.god_mode = true
		player.global_position = room.to_global(room.center() + Vector2(-120, 20))
		var boss: Boss = Room.boss_for_floor(f, 0.0)
		var base_hp: float = boss.max_hp
		boss.setup(f, 3)
		room.enemies.add_child(boss)
		boss.global_position = room.to_global(room.center() + Vector2(60, -20))
		assert_almost_eq(boss.max_hp, base_hp * Difficulty.boss_hp_scale(f), 0.01)
		var boss_name: String = boss.boss_name
		var done: Array[bool] = [false]
		boss.defeated.connect(func() -> void: done[0] = true)
		await wait_seconds(Boss.INTRO_TIME + 3.0)
		var marks: int = room.enemies.find_children("*", "BossMark", false, false).size() \
			+ room.enemies.find_children("*", "FireHazard", false, false).size()
		assert_gt(pool.fired + marks, 0, "%s ataca en la fase 1" % boss_name)
		boss.hurt(boss.hp - boss.max_hp * (Boss.PHASE_TWO_AT - 0.01))
		assert_eq(boss.phase, 2, boss_name)
		var before: int = pool.fired
		await wait_seconds(3.5)
		assert_gt(pool.fired, before, "%s ataca en la fase 2" % boss_name)
		boss.hurt(boss.hp + 1.0)
		await wait_seconds(1.8)
		assert_true(done[0], "%s muere" % boss_name)
		Game.god_mode = false
		pool.release_all()
		pool.remove_from_group(&"enemy_shots")
		player.remove_from_group(&"player")
		room.free()


func test_variant_fight_lasts_like_the_normal_boss() -> void:
	for f: int in range(1, 5):
		var ratio: float = BalanceModel.boss_hp(f, true) / BalanceModel.boss_hp(f)
		assert_between(ratio, 1.0, 1.15, "planta %d" % f)
		if f > 1:
			assert_gt(BalanceModel.boss_hp(f, true), BalanceModel.boss_hp(f - 1, true), "variantes más hondas, más vida")


# ---------------------------------------------------------------- logros

func test_champion_achievement_after_twenty() -> void:
	var d: ProgressData = ProgressData.new()
	for i: int in Achievements.CHAMPIONS_GOAL - 1:
		assert_eq(d.on_champion_killed(), [] as Array[StringName])
	assert_eq(d.on_champion_killed(), [&"piedra_de_toque"] as Array[StringName])


func test_four_variants_achievement_and_save() -> void:
	var d: ProgressData = ProgressData.new()
	for n: String in ["Barrica Agria", "Alambique de Verdete", "Maestro Áureo"]:
		assert_eq(d.on_boss_variant_defeated(n), [] as Array[StringName])
	assert_eq(d.on_boss_variant_defeated("Barrica Agria"), [] as Array[StringName], "repetir no cuenta")
	assert_eq(d.on_boss_variant_defeated("Atanor Negro"), [&"cuatro_rarezas"] as Array[StringName])
	d.on_champion_killed()
	var loaded: ProgressData = ProgressData.new()
	loaded.from_config(d.to_config())
	assert_eq(loaded.variants_defeated.size(), 4)
	assert_eq(loaded.champions_killed, 1)
	assert_true(loaded.has(&"cuatro_rarezas"))


func test_progress_counts_champion_kills_from_events() -> void:
	Progress.reset()
	Progress.data.on_run_started(false)
	var room: Room = _room()
	var champ: Enemy = room.spawn_enemy(ContentDB.enemy(&"rata_de_bodega"), room.to_global(room.center()), 1)
	champ.make_champion(Champions.SAL)
	champ.die()
	await wait_physics_frames(2)
	assert_eq(Progress.data.champions_killed, 1)
	Progress.reset()
