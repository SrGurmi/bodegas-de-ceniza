extends Node
## Escena raíz. Hito 2: una sala con enemigos, HUD, daño y game over.

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const FIRST_TEMPLATE: String = "res://content/room_templates/normal_02.tscn"
## Banda superior reservada para la interfaz (píxeles de pantalla).
const HUD_BAND: int = 46

var room: Room
var player: Player

@onready var world: Node2D = $World
@onready var shots: ProjectilePool = $PlayerShots
@onready var enemy_shots: ProjectilePool = $EnemyShots
@onready var camera: GameCamera = $Camera
@onready var game_over: Control = $UI/GameOver


func _ready() -> void:
	Game.new_run()
	Events.player_died.connect(_on_player_died)
	game_over.restart_requested.connect(restart)
	room = ROOM_SCENE.instantiate()
	world.add_child(room)
	room.build(load(FIRST_TEMPLATE), Game.rng_floor, Game.floor_number)
	player = PLAYER_SCENE.instantiate()
	player.stats = Game.stats
	player.pool = shots
	world.add_child(player)
	player.global_position = room.center() + Vector2(0, 40)
	_place_camera()
	room.spawn_enemies(Game.rng_enemies)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_toggle") and OS.is_debug_build():
		Game.debug_enabled = not Game.debug_enabled
		Events.debug_toggled.emit(Game.debug_enabled)


func _place_camera() -> void:
	var viewport_h: float = float(ProjectSettings.get_setting("display/window/size/viewport_height"))
	# La sala queda pegada al borde inferior y la banda superior libre para el HUD.
	var spare: float = viewport_h - Tiles.ROOM_PX.y
	camera.position = room.center() - Vector2(0, HUD_BAND - spare * 0.5)


func _on_player_died() -> void:
	Game.end_run(false)
	game_over.show_summary(false)
	get_tree().paused = true


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
