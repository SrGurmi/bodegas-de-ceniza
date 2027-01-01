class_name Hazard
extends Area2D
## Zona que daña al jugador mientras está dentro (pinchos). Creada por Room sobre tiles de pinchos.

@export var damage_halves: int = 1


func _ready() -> void:
	collision_layer = Layers.HAZARD
	collision_mask = Layers.PLAYER


func _physics_process(_delta: float) -> void:
	for body: Node2D in get_overlapping_bodies():
		if body is Player:
			(body as Player).hurt(damage_halves, global_position + Vector2(0, 8), &"spikes")
