extends Node
## Escena raíz: crea la partida, el jugador, la planta y la interfaz.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
## Banda superior reservada para la interfaz (píxeles de pantalla).
const HUD_BAND: int = 46

var player: Player

@onready var world: Node2D = $World
@onready var shots: ProjectilePool = $PlayerShots
@onready var enemy_shots: ProjectilePool = $EnemyShots
@onready var camera: GameCamera = $Camera
@onready var floor_manager: FloorManager = $FloorManager
@onready var game_over: Control = $UI/GameOver


func _ready() -> void:
	# BDC_SEED fija la semilla desde el entorno (pruebas automáticas y reproducción de partidas).
	var forced_seed: String = OS.get_environment("BDC_SEED")
	Game.new_run(int(forced_seed) if forced_seed.is_valid_int() else 0)
	Events.player_died.connect(_on_player_died)
	Events.room_transition_started.connect(_on_transition)
	game_over.restart_requested.connect(restart)
	player = PLAYER_SCENE.instantiate()
	player.stats = Game.stats
	player.pool = shots
	world.add_child(player)
	floor_manager.setup(world, player, camera, HUD_BAND)
	floor_manager.start_floor()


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


func _on_transition(_from: Vector2i, _to: Vector2i) -> void:
	shots.release_all()
	enemy_shots.release_all()


func _on_player_died() -> void:
	Game.end_run(false)
	game_over.show_summary(false)
	get_tree().paused = true


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
