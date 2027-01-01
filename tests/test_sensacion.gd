extends GutTest
## Sensación de juego: micro pausa al golpear, temblor, restos al morir, disparo teledirigido,
## resumen de fin de partida y música por planta.

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const GAME_OVER_SCENE: PackedScene = preload("res://scenes/ui/game_over.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectiles/projectile.tscn")

var _hit_stop: bool
var _locale: String


func before_each() -> void:
	_hit_stop = Settings.hit_stop
	_locale = TranslationServer.get_locale()
	Game.new_run(4242)


func after_each() -> void:
	Settings.hit_stop = _hit_stop
	TranslationServer.set_locale(_locale)
	get_tree().paused = false


## Cuenta los pasos de física en que la partida avanza de verdad (se para con la pausa).
class Ticker extends Node:
	var frames: int = 0

	func _physics_process(_delta: float) -> void:
		frames += 1


## Pide micro pausas desde dentro de un paso de física (como un golpe de verdad), antes de que
## les toque a los enemigos: la pausa no debe dejar a medias ese paso.
class StopTrigger extends Node:
	var active: bool = false
	var frames: int = 0

	func _physics_process(_delta: float) -> void:
		frames += 1
		if active and frames % 17 == 5:
			Fx.hit_stop(0.05)


## Un objetivo de mentira con zona de impacto y velocidad, como un enemigo que salta.
class FakeTarget extends Node2D:
	var shot_hurtbox: ShotHurtbox
	var velocity: Vector2 = Vector2.ZERO


# ---------------------------------------------------------------- micro pausa

## Corre una pelea corta con semilla fija y devuelve el estado al cabo de `frames` pasos de
## partida. Con `stops`, pide micro pausas por el camino (además de las de los golpes).
func _simulate(frames: int, stops: bool) -> Array:
	# Una micro pausa que venga de otro test tiene que acabar antes de empezar a contar.
	while Fx._stopping or get_tree().paused:
		await get_tree().process_frame
	Game.new_run(777)
	Settings.hit_stop = stops
	var world: Node2D = Node2D.new()
	add_child(world)
	var trigger: StopTrigger = StopTrigger.new()
	trigger.active = stops
	world.add_child(trigger)
	var shots: ProjectilePool = ProjectilePool.new()
	shots.player_shots = false
	shots.initial_size = 64
	shots.add_to_group(&"enemy_shots")
	world.add_child(shots)
	var room: Room = ROOM_SCENE.instantiate()
	world.add_child(room)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	room.build(ContentDB.template_scene("start_01"), rng, 1)
	room.build_walls()
	var player: Player = PLAYER_SCENE.instantiate()
	var stats: PlayerStats = PlayerStats.new()
	stats.max_halves = 1000
	stats.halves = 1000
	player.stats = stats
	world.add_child(player)
	player.global_position = room.to_global(room.center() + Vector2(-100, 0))
	var enemies: Array[Enemy] = []
	var kinds: Array[StringName] = [&"limo_de_barril", &"sapo_de_vapor", &"retorta", &"rata_de_bodega"]
	for i: int in kinds.size():
		enemies.append(room.spawn_enemy(ContentDB.enemy(kinds[i]), room.to_global(room.center() + Vector2(60 + 30 * i, -40 + 25 * i)), 10 + i))
	var spawn: Vector2 = enemies[0].global_position
	var ticker: Ticker = Ticker.new()
	world.add_child(ticker)
	var stopped: int = 0
	while ticker.frames < frames:
		if get_tree().paused:
			stopped += 1
		await get_tree().physics_frame
	var out: Array = [player.global_position, stats.halves]
	for e: Enemy in enemies:
		out.append(e.global_position if is_instance_valid(e) else Vector2.INF)
		out.append(e.hp if is_instance_valid(e) else -1.0)
	out.append(enemies[0].global_position.distance_to(spawn) > 5.0)
	out.append(stopped)
	get_tree().paused = false
	world.free()
	return out


func test_hit_stop_does_not_change_the_outcome() -> void:
	var plain: Array = await _simulate(150, false)
	var with_stops: Array = await _simulate(150, true)
	assert_eq(plain.pop_back(), 0, "sin micro pausa nunca se para")
	assert_gt(with_stops.pop_back(), 0, "con micro pausa la partida se ha parado algún fotograma")
	assert_true(plain.pop_back(), "los enemigos se han movido (la prueba no está vacía)")
	with_stops.pop_back()
	assert_eq(plain.size(), with_stops.size())
	for i: int in plain.size():
		if plain[i] is Vector2:
			assert_almost_eq((plain[i] as Vector2).distance_to(with_stops[i]), 0.0, 0.001, "posición %d" % i)
		else:
			assert_almost_eq(float(plain[i]), float(with_stops[i]), 0.001, "valor %d" % i)


func test_hit_stop_pauses_briefly_and_respects_the_option() -> void:
	Settings.hit_stop = false
	Fx.hit_stop(0.05)
	assert_false(get_tree().paused, "desactivada no para")
	Settings.hit_stop = true
	await wait_seconds(0.2)
	Fx.hit_stop(0.05)
	assert_true(get_tree().paused, "para la partida")
	await get_tree().create_timer(0.15, true, false, true).timeout
	assert_false(get_tree().paused, "y la reanuda sola")


func test_hit_stop_never_lifts_the_game_over_pause() -> void:
	Settings.hit_stop = true
	await wait_seconds(0.2)
	Fx.hit_stop(0.05)
	assert_true(get_tree().paused)
	# La partida acaba durante la micro pausa (Nix muere): la pausa pasa a ser del fin.
	Game.end_run(false)
	await get_tree().create_timer(0.15, true, false, true).timeout
	assert_true(get_tree().paused, "el fin de partida sigue en pausa")


func test_hit_stop_is_off_outside_a_run() -> void:
	Settings.hit_stop = true
	Game.run_active = false
	Fx.hit_stop(0.05)
	assert_false(get_tree().paused, "en el título o los menús no hay micro pausa")


func test_hit_stop_option_is_saved() -> void:
	var tmp: String = "user://test_settings_sensacion.cfg"
	Settings.path = tmp
	Settings.hit_stop = false
	Settings.save_settings()
	Settings.hit_stop = true
	Settings.load_settings()
	assert_false(Settings.hit_stop, "la opción se guarda y se carga")
	Settings.path = Settings.PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func test_options_menu_has_the_hit_stop_toggle() -> void:
	var menu: OptionsMenu = OptionsMenu.new()
	add_child_autofree(menu)
	var texts: Array = []
	for e: Dictionary in menu._list.entries:
		texts.append(e["text"])
	assert_has(texts, "OPT_HIT_STOP")
	assert_has(texts, "OPT_SHAKE")


# ---------------------------------------------------------------- temblor y restos

func test_shake_is_proportional_capped_and_reduced() -> void:
	assert_gt(GameCamera.amplitude(3.0, false), GameCamera.amplitude(1.0, false), "más fuerte, más temblor")
	assert_lte(GameCamera.amplitude(50.0, false), GameCamera.MAX_OFFSET, "con tope")
	assert_almost_eq(GameCamera.amplitude(4.0, true), GameCamera.amplitude(4.0, false) * 0.5, 0.001, "reducir destellos tiembla la mitad")
	assert_eq(GameCamera.amplitude(0.0, false), 0.0)


func test_every_enemy_has_remains() -> void:
	var kinds: Dictionary = {}
	for id: String in Art.ENEMY_IDS:
		kinds[Fx.remains_for(id)] = true
	assert_eq(kinds.size(), 3, "hay esquirlas, gotas y humo")
	assert_eq(Fx.remains_for("retorta"), Fx.Remains.SHARDS, "el vidrio se hace esquirlas")
	assert_eq(Fx.remains_for("limo"), Fx.Remains.DROPS, "el limo revienta en gotas")
	assert_eq(Fx.remains_for("sudario"), Fx.Remains.SMOKE, "el sudario se deshace en humo")
	assert_not_null(Art.tex(&"shard"))
	assert_not_null(Art.tex(&"splat_ring"))


# ---------------------------------------------------------------- teledirigida

func _target(pos: Vector2, sprite_size: Vector2 = Vector2(20, 20), feet: float = 0.0) -> FakeTarget:
	var t: FakeTarget = FakeTarget.new()
	t.add_to_group(&"enemies")
	t.shot_hurtbox = ShotHurtbox.new()
	t.shot_hurtbox.fit(sprite_size, feet)
	t.add_child(t.shot_hurtbox)
	add_child_autofree(t)
	t.global_position = pos
	return t


func test_homing_picks_the_target_it_is_aimed_at() -> void:
	var behind: FakeTarget = _target(Vector2(960, 200))
	var ahead: FakeTarget = _target(Vector2(1200, 210))
	var side: FakeTarget = _target(Vector2(1000, 330))
	# Disparo hacia la derecha desde (1000, 200): el de detrás y el de abajo están más cerca.
	var got: Node2D = ShotMods.Homing.pick_target(Vector2(1000, 200), Vector2.RIGHT, get_tree())
	assert_eq(got, ahead, "elige el que tiene delante, no el más cercano")
	assert_ne(got, behind)
	assert_ne(got, side)
	assert_null(ShotMods.Homing.pick_target(Vector2(1000, 200), Vector2.UP, get_tree()), "si no hay nadie en el cono, va recta")


func test_homing_aims_at_the_drawn_body_of_a_jumper() -> void:
	var t: FakeTarget = _target(Vector2(1300, 200), Vector2(20, 24), 4.0)
	var low: Vector2 = ShotMods.Homing.body_center(t)
	# El sapo salta: el sprite (y su zona de impacto) sube 26 px.
	t.shot_hurtbox.position = Vector2(0, -26)
	var high: Vector2 = ShotMods.Homing.body_center(t)
	assert_almost_eq(low.y - high.y, 26.0, 0.01, "apunta adonde está el dibujo, no a los pies")


func test_homing_turns_limited_and_never_orbits() -> void:
	var t: FakeTarget = _target(Vector2(1060, 260))
	var p: Projectile = PROJECTILE_SCENE.instantiate()
	add_child_autofree(p)
	p.launch(Vector2(1000, 200), Vector2(300, 0), 1.0, 10000.0, 1.0, true)
	p.set_physics_process(false)
	var homing: ShotModifier = ShotModifier.create(&"homing")
	homing.on_fire(p)
	var dt: float = 1.0 / 60.0
	var last_dir: Vector2 = p.velocity.normalized()
	var max_step: float = 0.0
	for i: int in 240:
		homing.on_physics(p, dt)
		var dir: Vector2 = p.velocity.normalized()
		max_step = maxf(max_step, absf(last_dir.angle_to(dir)))
		last_dir = dir
		p.global_position += p.velocity * dt
	assert_lte(max_step, ShotMods.Homing.TURN * dt + 0.0001, "giro máximo por segundo")
	assert_lte(float(p.data.get("home_turned", 0.0)), ShotMods.Homing.MAX_TOTAL_TURN + 0.1, "giro total limitado")
	assert_gt(p.global_position.distance_to(t.global_position), 300.0, "tras pasar de largo sigue recta: no da vueltas alrededor")
	p.release()


func test_homing_hits_a_target_ahead() -> void:
	var t: FakeTarget = _target(Vector2(1200, 240))
	var p: Projectile = PROJECTILE_SCENE.instantiate()
	add_child_autofree(p)
	p.launch(Vector2(1000, 200), Vector2(300, 0), 1.0, 10000.0, 1.0, true)
	p.set_physics_process(false)
	var homing: ShotModifier = ShotModifier.create(&"homing")
	homing.on_fire(p)
	var closest: float = INF
	for i: int in 120:
		homing.on_physics(p, 1.0 / 60.0)
		p.global_position += p.velocity / 60.0
		closest = minf(closest, p.global_position.distance_to(ShotMods.Homing.body_center(t)))
	assert_lt(closest, 8.0, "se curva hasta darle")
	p.release()


# ---------------------------------------------------------------- resumen

func test_cause_of_death_from_each_source() -> void:
	TranslationServer.set_locale("en")
	var slime: EnemyData = ContentDB.enemy(&"limo_de_barril")
	var c: Dictionary = RunSummary.cause_from(slime, get_tree())
	assert_eq(c["kind"], "enemy")
	assert_eq(RunSummary.cause_name(c), I18n.enemy_name(slime))
	assert_not_null(RunSummary.cause_icon(c), "con el icono del enemigo")
	assert_eq(RunSummary.cause_name(RunSummary.cause_from(&"spikes", get_tree())), "Spikes")
	assert_eq(RunSummary.cause_name(RunSummary.cause_from(&"bomb", get_tree())), "A bomb")
	assert_eq(RunSummary.cause_from(null, get_tree())["kind"], "unknown", "sin autor ni jefe")
	assert_eq(RunSummary.cause_name(RunSummary.cause_from(null, get_tree())), "The cellars")
	# Sin autor pero con un jefe en la sala: el golpe es del jefe (brasas, embestidas...).
	var boss: Boss = Room.boss_for_floor(3)
	boss.setup(3, 1)
	add_child_autofree(boss)
	var bc: Dictionary = RunSummary.cause_from(null, get_tree())
	assert_eq(bc["kind"], "boss")
	assert_eq(RunSummary.cause_name(bc), I18n.boss_name(boss.boss_name))
	assert_not_null(RunSummary.cause_icon(bc), "con el dibujo del jefe")


func test_player_hurt_remembers_who_hit() -> void:
	Settings.hit_stop = false
	var player: Player = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var rat: EnemyData = ContentDB.enemy(&"rata_de_bodega")
	player.hurt(1, player.global_position + Vector2(10, 0), rat)
	assert_eq(Game.last_hit.get("kind"), "enemy")
	assert_eq(Game.last_hit.get("data"), rat)


func test_run_counters() -> void:
	Game.add_coins(20)
	assert_true(Game.spend_coins(7))
	assert_true(Game.spend_coins(5))
	assert_false(Game.spend_coins(50), "lo que no se puede pagar no cuenta")
	assert_eq(Game.run_coins_spent, 12)
	for i: int in 3:
		Events.enemy_died.emit(null, Vector2.ZERO)
	assert_eq(Game.run_kills, 3)
	Game.new_run(1)
	assert_eq(Game.run_kills, 0, "cada partida empieza de cero")
	assert_eq(Game.run_coins_spent, 0)
	assert_true(Game.last_hit.is_empty())


func test_summary_shows_the_run() -> void:
	TranslationServer.set_locale("en")
	Game.new_run(123456)
	Game.add_item(ContentDB.item(&"iman_de_magnetita"))
	Game.add_coins(10)
	Game.spend_coins(4)
	for i: int in 5:
		Events.enemy_died.emit(null, Vector2.ZERO)
	var slime: EnemyData = ContentDB.enemy(&"limo_de_barril")
	Game.last_hit = RunSummary.cause_from(slime, get_tree())
	var go: Control = GAME_OVER_SCENE.instantiate()
	add_child_autofree(go)
	go.call("show_summary", false)
	var summary: String = (go.get("_summary") as Label).text
	assert_string_contains(summary, "Floor 1")
	assert_string_contains(summary, "Enemies defeated 5")
	assert_string_contains(summary, "Coins spent 4")
	assert_string_contains((go.get("_seed") as Label).text, "000123456")
	assert_string_contains((go.get("_items_label") as Label).text, "%d" % Game.items.size())
	var cause_row: Control = go.get("_cause")
	assert_true(cause_row.visible, "al morir se dice quién dio el último golpe")
	assert_eq((cause_row.get("cause") as Dictionary).get("data"), slime)
	assert_eq(go.call("run_items").size(), Game.items.size())
	# Menú navegable: volver a empezar, copiar semilla y título.
	var list: MenuList = go.get("_list")
	assert_true(list.active)
	assert_eq(list.entries.size(), 3)
	go.call("show_summary", true)
	assert_false(cause_row.visible, "al ganar no hay causa de muerte")


func test_summary_menu_works_with_keys() -> void:
	var go: Control = GAME_OVER_SCENE.instantiate()
	add_child_autofree(go)
	go.call("show_summary", false)
	watch_signals(go)
	var list: MenuList = go.get("_list")
	list.selected = 0
	var ev: InputEventAction = InputEventAction.new()
	ev.action = "ui_accept"
	ev.pressed = true
	list._unhandled_input(ev)
	assert_signal_emitted(go, "restart_requested")
	var cancel: InputEventAction = InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	list._unhandled_input(cancel)
	assert_signal_emitted(go, "quit_requested")


func test_new_record_detection() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	assert_eq(d.run_record(false, 3, 100.0), ProgressData.Record.NONE, "la primera partida no es récord")
	d.on_floor_reached(3)
	d.on_run_ended(false, 3, 100.0)
	d.on_run_started(false)
	assert_eq(d.run_record(false, 2, 100.0), ProgressData.Record.NONE)
	assert_eq(d.run_record(false, 4, 100.0), ProgressData.Record.FLOOR, "más honda que nunca")
	d.on_floor_reached(5)
	assert_eq(d.run_record(true, 5, 900.0), ProgressData.Record.TIME, "la primera victoria es récord de tiempo")
	d.on_run_ended(true, 5, 900.0)
	d.on_run_started(false)
	assert_eq(d.run_record(true, 5, 950.0), ProgressData.Record.NONE, "más lenta no")
	assert_eq(d.run_record(true, 5, 800.0), ProgressData.Record.TIME, "más rápida sí")
	TranslationServer.set_locale("en")
	assert_string_contains(load("res://scenes/ui/game_over.gd").record_text(ProgressData.Record.FLOOR, 4), "floor 4")
	assert_eq(load("res://scenes/ui/game_over.gd").record_text(ProgressData.Record.NONE, 4), "")


# ---------------------------------------------------------------- música

func test_each_floor_and_boss_pair_has_its_own_track() -> void:
	var seen: Array[StringName] = []
	for f: int in range(1, 6):
		var t: StringName = Music.floor_track(f)
		assert_false(seen.has(t), "la planta %d tiene pista propia" % f)
		seen.append(t)
	assert_ne(Music.boss_track(1), Music.boss_track(4), "los jefes hondos suenan distinto")
	for t: StringName in Music.TRACKS:
		assert_true(ResourceLoader.exists(Music.TRACKS[t]), "existe %s" % t)
		assert_true(Music.GAIN.has(t), "%s tiene volumen" % t)
	assert_false(seen.has(Music.boss_track(1)) or seen.has(Music.boss_track(4)), "jefe y planta no comparten pista")


func test_new_tracks_are_credited() -> void:
	var credits: String = FileAccess.get_file_as_string("res://CREDITS.md")
	for name: String in ["floor_c", "floor_d", "boss_b", "victory"]:
		assert_string_contains(credits, name)


func test_crossfade_curve() -> void:
	assert_almost_eq(Music.fade_db(-60.0, -9.0, 0.0), -60.0, 0.5)
	assert_almost_eq(Music.fade_db(-60.0, -9.0, 1.0), -9.0, 0.01)
	assert_almost_eq(Music.fade_db(-9.0, -60.0, 1.0), -60.0, 0.5)
	# Potencia constante: a mitad del cruce cada pista va a unos -3 dB, no a -6.
	var mid_in: float = db_to_linear(Music.fade_db(-60.0, 0.0, 0.5))
	var mid_out: float = db_to_linear(Music.fade_db(0.0, -60.0, 0.5))
	assert_almost_eq(mid_in * mid_in + mid_out * mid_out, 1.0, 0.02)
	assert_lt(Music.fade_between(&"floor_a", &"boss"), Music.fade_between(&"boss", &"floor_a"), "al jefe se entra rápido y se sale despacio")
