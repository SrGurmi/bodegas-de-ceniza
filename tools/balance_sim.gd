extends Node
## Trabajo de tools/balance_report.gd (se carga cuando los autoloads ya existen).
## Escribe docs/EQUILIBRIO.md: enemigos y jefes por planta, disparos para matarlos, economía
## frente a los precios de la tienda y reparto de calidades. Los números salen de
## BalanceModel; el daño que hace cada enemigo se mide simulándolo contra un Nix quieto.

const OUT: String = "res://docs/EQUILIBRIO.md"
const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
## Segundos simulados por enemigo y por fase de jefe.
const ENEMY_SIM_TIME: float = 15.0
const BOSS_SIM_TIME: float = 20.0
## Acierto supuesto para estimar la duración de los combates.
const ACCURACY: float = 0.6
const POOL_NAMES: Array[String] = ["Tesoro", "Jefe", "Tienda", "Secreta"]
const KIND_NAMES: Dictionary = {Pickup.Kind.HEART_FULL: "corazón", Pickup.Kind.BOMB: "bomba",
	Pickup.Kind.KEY: "llave", Pickup.Kind.CHEST: "cofre", Pickup.Kind.REAGENT: "reactivo"}
const BEHAVIOR_NAMES: Array[String] = ["persigue", "deambula", "torreta", "carga", "salta",
	"se divide", "abanico", "orbita", "se entierra", "invoca", "se desvanece", "se arrastra",
	"deja brasas", "golpea al caer"]


## Pool de disparos enemigos que cuenta cuántos se lanzan.
class CountingPool extends ProjectilePool:
	var fired: int = 0

	func fire(pos: Vector2, vel: Vector2, dmg: float, shot_range: float, size: float, mods: Array = []) -> Projectile:
		fired += 1
		return super.fire(pos, vel, dmg, shot_range, size, mods)


var _world: Node2D
var _pool: CountingPool
var _damage_taken: int = 0
var _hits: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# El tiempo se mide en pasos de física: la micro pausa al golpear (que pausa el árbol)
	# descontaría tiempo de simulación.
	Settings.hit_stop = false
	Game.new_run(4242)
	_world = Node2D.new()
	add_child(_world)
	_pool = CountingPool.new()
	_pool.player_shots = false
	_pool.initial_size = 128
	_pool.add_to_group(&"enemy_shots")
	add_child(_pool)
	Events.player_damaged.connect(func(d: int) -> void:
		_damage_taken += d
		_hits += 1)
	var enemy_sim: Dictionary = {}
	var boss_sim: Dictionary = {}
	var variant_sim: Dictionary = {}
	for f: int in range(1, BalanceModel.FLOORS + 1):
		enemy_sim[f] = {}
		for e: EnemyData in BalanceModel.room_enemies():
			enemy_sim[f][e.id] = await _measure(f, e)
		boss_sim[f] = await _measure_boss(f)
		print("[equilibrio] planta %d simulada" % f)
	# Las variantes, al final: así no cambian el azar de las mediciones de arriba.
	for f: int in range(1, BalanceModel.FLOORS + 1):
		variant_sim[f] = await _measure_boss(f, true)
	var text: String = _report(enemy_sim, boss_sim, variant_sim)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() >= 1 else OUT
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out).get_base_dir())
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("[equilibrio] escrito ", out)
	Music.hard_stop()
	get_tree().quit()


# ---------------------------------------------------------------- simulación

func _advance(seconds: float) -> void:
	var step: float = 1.0 / Engine.physics_ticks_per_second
	var t: float = 0.0
	while t < seconds:
		await get_tree().physics_frame
		t += step


func _make_room(floor_number: int, kind: FloorLayout.RoomKind, template_id: String) -> Room:
	var room: Room = ROOM_SCENE.instantiate()
	room.kind = kind
	_world.add_child(room)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = floor_number
	room.build(ContentDB.template_scene(template_id), rng, floor_number)
	room.build_walls()
	return room


## Nix quieto, sin disparar y con vida de sobra, a la izquierda del centro.
func _make_player(room: Room) -> Player:
	var player: Player = PLAYER_SCENE.instantiate()
	var stats: PlayerStats = PlayerStats.new()
	stats.max_halves = 100000
	stats.halves = 100000
	player.stats = stats
	_world.add_child(player)
	player.global_position = room.to_global(room.center() + Vector2(-120.0, 0.0))
	return player


func _reset_counters() -> void:
	_damage_taken = 0
	_hits = 0
	_pool.fired = 0


func _sample(seconds: float) -> Dictionary:
	return {"dps": _damage_taken / seconds, "hits": _hits / seconds, "shots": _pool.fired / seconds}


func _cleanup(nodes: Array[Node]) -> void:
	for n: Node in nodes:
		n.queue_free()
	_pool.release_all()
	await get_tree().process_frame
	await get_tree().process_frame


func _measure(floor_number: int, data: EnemyData) -> Dictionary:
	var room: Room = _make_room(floor_number, FloorLayout.RoomKind.NORMAL, "start_01")
	var player: Player = _make_player(room)
	room.spawn_enemy(data, room.to_global(room.center() + Vector2(120.0, 0.0)), 7)
	await _advance(Enemy.SPAWN_DELAY)
	_reset_counters()
	await _advance(ENEMY_SIM_TIME)
	var out: Dictionary = _sample(ENEMY_SIM_TIME)
	await _cleanup([room, player])
	return out


## Jefe de la planta (o su variante rara) frente a Nix quieto, 20 s por fase.
func _measure_boss(floor_number: int, variant: bool = false) -> Dictionary:
	var room: Room = _make_room(floor_number, FloorLayout.RoomKind.BOSS, "boss_01")
	var player: Player = _make_player(room)
	# Mismo azar y sitio que Room.spawn_enemies, pero eligiendo a mano el jefe o su variante.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = floor_number
	rng.randf()
	var boss: Boss = Room.boss_for_floor(floor_number, 0.0 if variant else 1.0)
	boss.setup(floor_number, rng.randi())
	room.enemies.add_child(boss)
	boss.global_position = room.template.to_global(room.template.markers(&"boss")[0].position)
	await _advance(Boss.INTRO_TIME + 0.1)
	_reset_counters()
	await _advance(BOSS_SIM_TIME)
	var p1: Dictionary = _sample(BOSS_SIM_TIME)
	boss.hurt(boss.hp - boss.max_hp * (Boss.PHASE_TWO_AT - 0.01))
	await _advance(0.8)
	_reset_counters()
	await _advance(BOSS_SIM_TIME)
	var p2: Dictionary = _sample(BOSS_SIM_TIME)
	await _cleanup([room, player])
	return {1: p1, 2: p2}


# ---------------------------------------------------------------- informe

func _report(enemy_sim: Dictionary, boss_sim: Dictionary, variant_sim: Dictionary) -> String:
	var builds: Dictionary = {}
	var economy: Dictionary = {}
	for f: int in range(1, BalanceModel.FLOORS + 1):
		builds[f] = BalanceModel.typical_build(f)
		economy[f] = BalanceModel.floor_economy(f)
	var base: PlayerStats = BalanceModel.base_stats()
	var base_dps: float = BalanceModel.dps(base)
	var l: PackedStringArray = []
	l.append("# Equilibrio")
	l.append("")
	l.append("Generado por `tools/balance_report.gd` (no editar a mano). Para regenerarlo:")
	l.append("")
	l.append("```sh")
	l.append("godot --headless --fixed-fps 60 -s res://tools/balance_report.gd")
	l.append("```")
	l.append("")
	l.append("- Vida y daño en **medios corazones** (½♥). Nix empieza con %d (%d corazones)." % [base.max_halves, base.max_halves / 2])
	l.append("- Escalado por planta (`game/difficulty.gd`): vida de enemigos ×%s en las plantas 1..%d, vida de jefes +%d %% por planta, contacto +½♥ desde la planta %d, disparos de 1 ♥ desde la planta %d (la 5 es El Pozo, sin enemigos)." % [
		", ×".join(Difficulty.ENEMY_HP_BY_FLOOR.map(func(v: float) -> String: return "%.2f" % v)), Difficulty.ENEMY_HP_BY_FLOOR.size(),
		roundi(Difficulty.BOSS_HP_PER_FLOOR * 100.0), Difficulty.CONTACT_BONUS_FROM_FLOOR, Difficulty.SHOT_BONUS_FROM_FLOOR])
	l.append("- **Build típico**: mediana de %d partidas simuladas con el objeto del tesoro de cada planta hasta la actual, el del jefe de las anteriores y el del laboratorio o el crisol cuando salen (ver «Salas opcionales»; sinergias incluidas; sin tienda, secreta, altar ni pila)." % BalanceModel.SAMPLES)
	l.append("- **DPS aprox.** de un enemigo: ½♥ por segundo que recibe un Nix quieto y sin disparar durante %d s de simulación (%d s por fase en los jefes). Mide la presión sobre un blanco fijo, no el daño de una partida real: moviéndose se recibe mucho menos y los patrones en espiral apenas tocan un punto fijo (por eso cuentan también los proyectiles por segundo). Los golpes dejan a Nix %.1f s invulnerable." % [
		int(ENEMY_SIM_TIME), int(BOSS_SIM_TIME), Player.INVULN_TIME])
	l.append("- **Duración** de un combate: vida ÷ (DPS del build × %d %% de acierto)." % roundi(ACCURACY * 100.0))
	l.append("")

	l.append("## Nix")
	l.append("")
	l.append("| Planta | Pasivos | Vida máx. | Daño | Cadencia | DPS (mediana) | DPS (percentil 25) |")
	l.append("|---|---|---|---|---|---|---|")
	l.append("| sin objetos | 0 | %d | %.2f | %.2f/s | %.1f | %.1f |" % [base.max_halves, base.damage, base.fire_rate, base_dps, base_dps])
	for f: int in range(1, BalanceModel.FLOORS + 1):
		var b: Dictionary = builds[f]
		l.append("| %d | %.1f | %d | %.2f | %.2f/s | %.1f | %.1f |" % [f, b["items"], int(b["max_halves"]), b["damage"], b["fire_rate"], b["dps"], b["dps_low"]])
	l.append("")

	l.append("## Curva de dificultad")
	l.append("")
	l.append("| Planta | Vida enemiga por sala | s por sala (build típico) | Jefe | Vida del jefe | s contra el jefe (build típico) | s contra el jefe (sin objetos) |")
	l.append("|---|---|---|---|---|---|---|")
	for f: int in range(1, BalanceModel.FLOORS + 1):
		var e: Dictionary = economy[f]
		var b: Dictionary = builds[f]
		var bhp: float = BalanceModel.boss_hp(f)
		l.append("| %d | %.0f | %.1f | %s | %.0f | %.0f | %.0f |" % [f, e["room_hp"], _fight_time(e["room_hp"], b["dps"]),
			BalanceModel.boss_name(f), bhp, _fight_time(bhp, b["dps"]), _fight_time(bhp, base_dps)])
	l.append("")
	l.append("Objetivo: con el build típico, cada planta entre un 0 y un 30 % más larga que la anterior, tanto por sala como contra el jefe; los jefes de plantas más profundas tienen más vida; desde la planta 3 ningún enemigo muere de un disparo base. Lo vigila `tests/test_balance.gd`.")
	l.append("")
	l.append("### Variantes de jefe")
	l.append("")
	l.append("Cada jefe tiene una variante rara (%d %% por planta, `Room.BOSS_VARIANT_CHANCE`) con patrones propios y dos fases. Su combate debe durar como el del jefe normal (±15 %%), así no rompe la curva." % roundi(Room.BOSS_VARIANT_CHANCE * 100.0))
	l.append("")
	l.append("| Planta | Variante | Vida | s contra la variante (build típico) | vs. jefe normal | Proyectiles/s (fase 1 / fase 2) | DPS aprox. (fase 1 / fase 2) |")
	l.append("|---|---|---|---|---|---|---|")
	for f: int in range(1, BalanceModel.FLOORS + 1):
		var vb: Dictionary = builds[f]
		var vhp: float = BalanceModel.boss_hp(f, true)
		var ratio: float = vhp / BalanceModel.boss_hp(f)
		l.append("| %d | %s | %.0f | %.0f | %+d %% | %.2f / %.2f | %.2f / %.2f |" % [f, BalanceModel.boss_name(f, true), vhp,
			_fight_time(vhp, vb["dps"]), roundi((ratio - 1.0) * 100.0), variant_sim[f][1]["shots"], variant_sim[f][2]["shots"],
			variant_sim[f][1]["dps"], variant_sim[f][2]["dps"]])
	l.append("")
	l.append("### Campeones")
	l.append("")
	l.append("Un enemigo de sala sale como campeón con un %s de probabilidad en las plantas 1..%d (`Difficulty.CHAMPION_CHANCE_BY_FLOOR`); nunca los jefes ni lo que nace de otros enemigos. Más vida, un efecto propio y una recompensa extra garantizada al morir." % [
		", ".join(Difficulty.CHAMPION_CHANCE_BY_FLOOR.map(func(v: float) -> String: return "%d %%" % roundi(v * 100.0))), Difficulty.CHAMPION_CHANCE_BY_FLOOR.size()])
	l.append("")
	l.append("| Campeón | Vida | Velocidad | Intervalo de ataque | Efecto |")
	l.append("|---|---|---|---|---|")
	for def: Dictionary in Champions.LIST:
		l.append("| %s | ×%.2f | ×%.2f | ×%.2f | %s |" % ["Campeón " + String(def["name"]),
			def["hp"], def["speed"], def["interval"], def["desc"]])
	l.append("")
	l.append("Campeones esperados por planta (combates × enemigos por sala × probabilidad):")
	l.append("")
	l.append("| Planta | Enemigos de sala | Campeones esperados |")
	l.append("|---|---|---|")
	for f: int in range(1, BalanceModel.FLOORS + 1):
		var e2: Dictionary = economy[f]
		var count: float = float(e2.get("room_enemies", 0.0)) * float(e2["fights"])
		l.append("| %d | %.1f | %.2f |" % [f, count, count * Difficulty.champion_chance(f)])
	l.append("")

	for f: int in range(1, BalanceModel.FLOORS + 1):
		var b: Dictionary = builds[f]
		l.append("## Planta %d" % f)
		l.append("")
		l.append("| Enemigo | Nivel | Tipo | Vida | Contacto | Disparo | Velocidad | Proyectiles/s | DPS aprox. | Disparos (base) | Disparos (build típico) |")
		l.append("|---|---|---|---|---|---|---|---|---|---|---|")
		for e: EnemyData in BalanceModel.room_enemies():
			var sim: Dictionary = enemy_sim[f][e.id]
			var hp: float = BalanceModel.enemy_hp(e, f)
			var shoots: bool = e.behavior in [EnemyData.Behavior.TURRET, EnemyData.Behavior.FAN_SHOOTER,
				EnemyData.Behavior.PHASER, EnemyData.Behavior.SLIDER, EnemyData.Behavior.SLAMMER]
			var kill: String = "%d" % BalanceModel.shots_to_kill(hp, base.damage)
			var kill_typ: String = "%d" % BalanceModel.shots_to_kill(hp, b["damage"])
			if e.behavior == EnemyData.Behavior.SPLITTER and e.spawn_child != null:
				var child_hp: float = BalanceModel.enemy_hp(e.spawn_child, f)
				kill += " + %d×%d" % [e.spawn_count, BalanceModel.shots_to_kill(child_hp, base.damage)]
				kill_typ += " + %d×%d" % [e.spawn_count, BalanceModel.shots_to_kill(child_hp, b["damage"])]
			l.append("| %s | %d | %s | %.1f | %d | %s | %.0f | %.2f | %.2f | %s | %s |" % [e.display_name, e.tier,
				BEHAVIOR_NAMES[e.behavior], hp, Difficulty.contact_damage(e.contact_damage, f),
				("%d" % Difficulty.shot_damage(f)) if shoots else "—", e.speed, sim["shots"], sim["dps"], kill, kill_typ])
		for phase: int in [1, 2]:
			var sim: Dictionary = boss_sim[f][phase]
			var hp: float = BalanceModel.boss_phase_hp(f, phase)
			l.append("| **%s** (fase %d) | jefe | jefe | %.0f | %d | %d | — | %.2f | %.2f | %d | %d |" % [BalanceModel.boss_name(f), phase,
				hp, Difficulty.contact_damage(Boss.CONTACT_DAMAGE, f), Difficulty.shot_damage(f), sim["shots"], sim["dps"],
				BalanceModel.shots_to_kill(hp, base.damage), BalanceModel.shots_to_kill(hp, b["damage"])])
		l.append("")

	l.append("## Economía")
	l.append("")
	l.append("Recompensa al limpiar una sala: %d %% de probabilidad (más con suerte). Media de %d plantas simuladas por planta; la sala secreta se cuenta aparte porque hace falta una bomba para encontrarla." % [
		roundi(Room.CLEAR_REWARD_CHANCE * 100.0), BalanceModel.SAMPLES])
	l.append("")
	l.append("| Planta | Salas | Combates | Monedas (p10–p90) | Con la secreta | Llaves | Llaves que pide | Bombas | ½♥ (más 2 del jefe) |")
	l.append("|---|---|---|---|---|---|---|---|---|")
	for f: int in range(1, BalanceModel.FLOORS + 1):
		var e: Dictionary = economy[f]
		l.append("| %d | %.1f | %.1f | %.1f (%d–%d) | %.1f | %.2f | %d | %.2f | %.2f |" % [f, e["rooms"], e["fights"],
			e["coins"], int(e["coins_p10"]), int(e["coins_p90"]), e["coins_secret"], e["keys"],
			BalanceModel.keys_needed(f), e["bombs"], e["hearts"]])
	l.append("")
	var reagent_line: PackedStringArray = PackedStringArray()
	for f: int in range(1, BalanceModel.FLOORS + 1):
		reagent_line.append("%.2f" % economy[f]["reagents"])
	l.append("Reactivos que dan las recompensas y los cofres por planta (sin tienda ni secreta): %s." % ", ".join(reagent_line))
	l.append("")
	l.append("Partida completa (%d simulaciones, se arrastran monedas y llaves; llaves al empezar: %d). Nix abre primero el tesoro (con llave pasada la planta %d), luego la tienda si le queda llave, y compra el objeto si le llega. Los cofres traen un objeto del tesoro el %d %% de las veces. Sin sala secreta ni suerte." % [
		BalanceModel.SAMPLES, Game.START_KEYS, Room.FREE_TREASURE_FLOORS, roundi(Room.CHEST_ITEM_CHANCE * 100)])
	l.append("")
	l.append("| Planta | Monedas al llegar a la tienda | Abre el tesoro | Abre la tienda | Compra el objeto |")
	l.append("|---|---|---|---|---|")
	var run: Dictionary = BalanceModel.run_economy()
	for f: int in range(1, BalanceModel.FLOORS + 1):
		var r: Dictionary = run[f]
		l.append("| %d | %.1f | %d %% | %d %% | %d %% |" % [f, r["coins"], roundi(r["treasure"] * 100.0),
			roundi(r["shop"] * 100.0), roundi(r["buy"] * 100.0)])
	l.append("")
	l.append("Precios de la tienda (`Room.SHOP_ITEM_PRICE` y `Room.SHOP_STOCK`): objeto %d" % Room.SHOP_ITEM_PRICE)
	for entry: Array in Room.SHOP_STOCK:
		l[l.size() - 1] += ", %s %d" % [KIND_NAMES.get(entry[0], String(Pickup.kind_name(entry[0]))), entry[1]]
	l[l.size() - 1] += "."
	l.append("")

	l.append("## Salas opcionales")
	l.append("")
	l.append("Fracción de %d plantas generadas por planta que tienen cada sala opcional (todas van en callejones, fuera del camino al jefe). **Laboratorio del maestro** (puerta con llave): 1 de 3 objetos del tesoro. **Crisol maldito** (su puerta quema ½♥ al entrar mientras quede objeto): 1 de 2 objetos de calidad %d o más. **Pila de transmutación**: ½♥ por uso; premio de la escalera de la partida (%d monedas → llave → cofre → objeto) o nada el %d %% de las veces. Ninguna quita el último medio corazón." % [
		BalanceModel.SAMPLES, Room.CRUCIBLE_MIN_QUALITY, TransmutePile.COINS_PRIZE, roundi(TransmutePile.FAIL_CHANCE * 100.0)])
	l.append("")
	l.append("| Planta | Altar | Mesa de apuestas | Laboratorio | Crisol maldito | Pila de transmutación | Objetos extra (laboratorio + crisol) |")
	l.append("|---|---|---|---|---|---|---|")
	for f: int in range(1, BalanceModel.FLOORS + 1):
		var odds: Dictionary = BalanceModel.room_kind_odds(f)
		var pct: Callable = func(k: FloorLayout.RoomKind) -> String: return "%d %%" % roundi(float(odds.get(k, 0.0)) * 100.0)
		l.append("| %d | %s | %s | %s | %s | %s | %.2f |" % [f, pct.call(FloorLayout.RoomKind.ALTAR), pct.call(FloorLayout.RoomKind.GAMBLE),
			pct.call(FloorLayout.RoomKind.LAB), pct.call(FloorLayout.RoomKind.CRUCIBLE), pct.call(FloorLayout.RoomKind.TRANSMUTE),
			float(odds.get(FloorLayout.RoomKind.LAB, 0.0)) + float(odds.get(FloorLayout.RoomKind.CRUCIBLE, 0.0))])
	l.append("")

	l.append("## Modo Ceniza")
	l.append("")
	l.append("Se desbloquea al recuperar la Piedra Madre y se elige en el título (el desafío diario es siempre Normal). Respecto a Normal (`game/difficulty.gd`): vida de enemigos ×%.2f y de jefes ×%.2f, contacto +½♥ desde la planta %d, disparos de 1 ♥ desde la planta %d, %d corazón menos al empezar (%d ½♥) y recompensas al limpiar salas ×%.2f (%d %% en vez de %d %%). Las tablas de arriba son del modo Normal." % [
		Difficulty.ASH_ENEMY_HP, Difficulty.ASH_BOSS_HP, Difficulty.ASH_CONTACT_BONUS_FROM_FLOOR, Difficulty.ASH_SHOT_BONUS_FROM_FLOOR,
		Difficulty.ASH_HEART_PENALTY, base.max_halves - Difficulty.ASH_HEART_PENALTY * 2, Difficulty.ASH_REWARD_SCALE,
		roundi(Room.CLEAR_REWARD_CHANCE * Difficulty.ASH_REWARD_SCALE * 100.0), roundi(Room.CLEAR_REWARD_CHANCE * 100.0)])
	l.append("")

	l.append("## Calidad de los objetos por grupo")
	l.append("")
	l.append("Pesos por calidad 0..4 (`ContentDB.QUALITY_WEIGHTS`): %s." % str(ContentDB.QUALITY_WEIGHTS))
	l.append("")
	l.append("| Grupo | Calidad 0 | Calidad 1 | Calidad 2 | Calidad 3 | Calidad 4 |")
	l.append("|---|---|---|---|---|---|")
	for pool: int in POOL_NAMES.size():
		var dist: Dictionary = BalanceModel.quality_distribution(pool as ItemData.Pool)
		var row: String = "| %s |" % POOL_NAMES[pool]
		for q: int in range(0, 5):
			row += (" %d (%d %%) |" % [dist[q][0], roundi(dist[q][1] * 100.0)]) if dist.has(q) else " — |"
		l.append(row)
	l.append("")

	l.append("## Poder de los pasivos")
	l.append("")
	l.append("Multiplicador del DPS de Nix sin objetos sobre un solo objetivo (solo estadísticas y lágrimas extra; los efectos de disparo no se cuentan).")
	l.append("")
	l.append("| Objeto | Calidad | Grupos | ×DPS | Corazones | Efectos |")
	l.append("|---|---|---|---|---|---|")
	for it: ItemData in ContentDB.items():
		if it.active:
			continue
		var pools: PackedStringArray = []
		for p: int in it.pools:
			pools.append(POOL_NAMES[p])
		var fx: PackedStringArray = []
		for s: StringName in it.shot_effects:
			fx.append(String(s))
		for fl: StringName in it.flags:
			fx.append(String(fl))
		if it.familiar != &"":
			fx.append("familiar " + String(it.familiar))
		l.append("| %s | %d | %s | %.2f | %s | %s |" % [it.display_name, it.quality, ", ".join(pools),
			BalanceModel.item_dps_factor(it), ("+%d" % it.hearts) if it.hearts > 0 else "—", ", ".join(fx) if not fx.is_empty() else "—"])
	l.append("")
	return "\n".join(l)


func _fight_time(hp: float, dps: float) -> float:
	return hp / maxf(0.01, dps * ACCURACY)
