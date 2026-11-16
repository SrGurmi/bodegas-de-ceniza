class_name Door
extends Node2D
## Puerta en el centro de un muro. Rotada según la dirección (UP = 0).
## Estados: abierta, cerrada (enemigos), con llave, oculta (secreta sin revelar).

signal entered(direction: Vector2i)
signal unlock_requested(direction: Vector2i)

enum DoorState { OPEN, CLOSED, LOCKED, HIDDEN }

var direction: Vector2i = Vector2i.UP
var target_kind: FloorLayout.RoomKind = FloorLayout.RoomKind.NORMAL
var state: DoorState = DoorState.OPEN

@onready var sprite: Sprite2D = $Sprite
@onready var blocker: StaticBody2D = $Blocker
@onready var blocker_shape: CollisionShape2D = $Blocker/Shape
@onready var trigger: Area2D = $Trigger


func _ready() -> void:
	blocker.collision_layer = Layers.DOOR
	blocker.collision_mask = 0
	trigger.collision_layer = 0
	trigger.collision_mask = Layers.PLAYER
	trigger.body_entered.connect(_on_body_entered)
	rotation = Vector2(direction).angle() + PI * 0.5
	_refresh()


func setup(dir: Vector2i, kind: FloorLayout.RoomKind, initial: DoorState) -> void:
	direction = dir
	target_kind = kind
	state = initial


func set_state(new_state: DoorState) -> void:
	if state == new_state:
		return
	state = new_state
	_refresh()


func _refresh() -> void:
	var accent: Color = accent_for(target_kind)
	match state:
		DoorState.OPEN:
			sprite.texture = Art.door_texture(accent, false)
			sprite.visible = true
			blocker_shape.set_deferred("disabled", true)
		DoorState.CLOSED:
			sprite.texture = Art.door_texture(accent, true)
			sprite.visible = true
			blocker_shape.set_deferred("disabled", false)
		DoorState.LOCKED:
			sprite.texture = Art.door_texture(Sprites.PAL["y"], true)
			sprite.visible = true
			blocker_shape.set_deferred("disabled", false)
		DoorState.HIDDEN:
			sprite.visible = false
			blocker_shape.set_deferred("disabled", false)


func _on_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	if state == DoorState.OPEN:
		entered.emit(direction)
	elif state == DoorState.LOCKED:
		unlock_requested.emit(direction)


static func accent_for(kind: FloorLayout.RoomKind) -> Color:
	match kind:
		FloorLayout.RoomKind.BOSS: return Sprites.PAL["r"]
		FloorLayout.RoomKind.TREASURE: return Sprites.PAL["y"]
		FloorLayout.RoomKind.SHOP: return Sprites.PAL["g"]
		FloorLayout.RoomKind.SECRET: return Sprites.PAL["c"]
		FloorLayout.RoomKind.CHALLENGE: return Sprites.PAL["p"]
	return Sprites.WALL_BASE
