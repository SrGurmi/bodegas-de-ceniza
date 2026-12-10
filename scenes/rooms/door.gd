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
var floor_number: int = 1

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
	Settings.changed.connect(_refresh)
	_refresh()


func setup(dir: Vector2i, kind: FloorLayout.RoomKind, initial: DoorState, floor_num: int = 1) -> void:
	floor_number = floor_num
	direction = dir
	target_kind = kind
	state = initial


func set_state(new_state: DoorState) -> void:
	if state == new_state:
		return
	var was_locked: bool = state == DoorState.LOCKED
	state = new_state
	_refresh()
	# Al abrir el candado Nix sigue tocando la puerta y body_entered no se repite: pasa ya.
	if was_locked and state == DoorState.OPEN:
		_enter_if_touching.call_deferred()


func _enter_if_touching() -> void:
	if state != DoorState.OPEN or not is_inside_tree():
		return
	for body: Node2D in trigger.get_overlapping_bodies():
		if body is Player:
			entered.emit(direction)
			return


func _refresh() -> void:
	match state:
		DoorState.OPEN:
			sprite.texture = Art.door(floor_number, target_kind, "open")
			sprite.visible = true
			blocker_shape.set_deferred("disabled", true)
		DoorState.CLOSED:
			sprite.texture = Art.door(floor_number, target_kind, "closed")
			sprite.visible = true
			blocker_shape.set_deferred("disabled", false)
		DoorState.LOCKED:
			sprite.texture = Art.door(floor_number, target_kind, "locked")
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
