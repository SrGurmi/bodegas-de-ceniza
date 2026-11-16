extends Node
## Escena raíz. Hito 1: una sala, el jugador y el pool de proyectiles.

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const FIRST_TEMPLATE: String = "res://content/room_templates/normal_01.tscn"
## Banda superior reservada para la interfaz (píxeles de pantalla).
const HUD_BAND: int = 46

var room: Room
var player: Player

@onready var world: Node2D = $World
@onready var shots: ProjectilePool = $PlayerShots
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	Game.new_run()
	room = ROOM_SCENE.instantiate()
	world.add_child(room)
	room.build(load(FIRST_TEMPLATE), Game.rng_floor)
	player = PLAYER_SCENE.instantiate()
	player.stats = Game.stats
	player.pool = shots
	world.add_child(player)
	player.global_position = room.center()
	_place_camera()


func _place_camera() -> void:
	var viewport_h: float = float(ProjectSettings.get_setting("display/window/size/viewport_height"))
	# La sala queda pegada al borde inferior y la banda superior libre para el HUD.
	var spare: float = viewport_h - Tiles.ROOM_PX.y
	camera.position = room.center() - Vector2(0, HUD_BAND - spare * 0.5)
