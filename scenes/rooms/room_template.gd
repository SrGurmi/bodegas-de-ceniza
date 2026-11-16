class_name RoomTemplate
extends Node2D
## Plantilla de sala: un TileMapLayer con el interior (rocas, pinchos, fosos) y
## Marker2D en `Spawns` con `meta.role` (enemy, pedestal, boss, shop) y `meta.tier`.
## Las escenas se generan con `tools/generate_content.gd`, pero se pueden editar a mano.

@export var template_id: String = ""
@export var kind: StringName = &"normal"
@export var difficulty: int = 1

@onready var tiles: TileMapLayer = $Tiles
@onready var spawns: Node2D = $Spawns


func markers(role: StringName) -> Array[Marker2D]:
	var out: Array[Marker2D] = []
	for child: Node in spawns.get_children():
		var m: Marker2D = child as Marker2D
		if m != null and m.get_meta("role", &"none") == role:
			out.append(m)
	return out
