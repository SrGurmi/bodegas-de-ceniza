extends Node
## Escena raíz: crea la partida, el jugador, la planta y la interfaz.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const TITLE_SCENE: String = "res://scenes/ui/title_screen.tscn"
var player: Player

@onready var world: Node2D = $World
@onready var shots: ProjectilePool = $PlayerShots
@onready var enemy_shots: ProjectilePool = $EnemyShots
@onready var camera: GameCamera = $Camera
@onready var floor_manager: FloorManager = $FloorManager
@onready var game_over: Control = $UI/GameOver
@onready var ui: CanvasLayer = $UI

var pause_menu: PauseMenu


func _ready() -> void:
	# BDC_SEED fija la semilla desde el entorno (pruebas automáticas y reproducción de partidas).
	# Si no, la pone Progress: la del día en el desafío diario o aleatoria.
	var forced_seed: String = OS.get_environment("BDC_SEED")
	Game.new_run(int(forced_seed) if forced_seed.is_valid_int() else Progress.run_seed())
	Events.player_died.connect(_on_player_died)
	Events.room_transition_started.connect(_on_transition)
	Events.trapdoor_entered.connect(_on_trapdoor)
	Events.relic_taken.connect(_on_relic)
	game_over.restart_requested.connect(restart)
	game_over.quit_requested.connect(quit_to_title)
	pause_menu = PauseMenu.new()
	ui.add_child(pause_menu)
	pause_menu.restart_requested.connect(restart)
	pause_menu.quit_requested.connect(quit_to_title)
	player = PLAYER_SCENE.instantiate()
	player.stats = Game.stats
	player.pool = shots
	world.add_child(player)
	floor_manager.setup(world, player, camera)
	floor_manager.start_floor()
	Music.play_floor(Game.floor_number)


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event.is_action_pressed("debug_toggle"):
		Game.debug_enabled = not Game.debug_enabled
		Events.debug_toggled.emit(Game.debug_enabled)
		return
	if not Game.debug_enabled:
		return
	if event.is_action_pressed("debug_god"):
		Game.god_mode = not Game.god_mode
	elif event.is_action_pressed("debug_clear_room"):
		floor_manager.debug_clear_room()
	elif event.is_action_pressed("debug_skip_room"):
		floor_manager.debug_skip_room()
	elif event.is_action_pressed("debug_give_item"):
		var it: ItemData = Game.roll_item(ItemData.Pool.TREASURE, Game.rng_loot)
		if it != null:
			Game.add_item(it)
			Audio.play(&"item", -4.0)


func _on_transition(_from: Vector2i, _to: Vector2i) -> void:
	shots.release_all()
	enemy_shots.release_all()


func _on_player_died() -> void:
	Game.end_run(false)
	Music.stop(2.0)
	game_over.show_summary(false)
	get_tree().paused = true


## Baja por la trampilla: fundido a negro, planta nueva, fundido de vuelta.
func _on_trapdoor() -> void:
	var fade: ColorRect = _fade_rect()
	player.set_physics_process(false)
	var tw: Tween = create_tween()
	tw.tween_property(player.visual, "scale", Vector2(0.2, 0.2), 0.4)
	tw.parallel().tween_property(fade, "color:a", 1.0, 0.5)
	await tw.finished
	shots.release_all()
	enemy_shots.release_all()
	Game.next_floor()
	floor_manager.start_floor()
	Music.play_floor(Game.floor_number)
	player.visual.scale = Vector2.ONE
	player.set_physics_process(true)
	var back: Tween = create_tween()
	back.tween_property(fade, "color:a", 0.0, 0.6)
	back.tween_callback(fade.queue_free)


func _on_relic() -> void:
	Game.end_run(true)
	Music.stop(3.0)
	await get_tree().create_timer(1.5).timeout
	game_over.show_summary(true)
	get_tree().paused = true


func _fade_rect() -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.color = Color(0, 0, 0, 0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(r)
	return r


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func quit_to_title() -> void:
	get_tree().paused = false
	Game.run_active = false
	get_tree().change_scene_to_file(TITLE_SCENE)
