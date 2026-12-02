class_name Torch
extends Node2D
## Antorcha de pared: llama animada y un halo de luz aditivo que parpadea.

var _t: float = 0.0
var _frame_time: float = 0.0
var _frame: int = 0
var _flame: Sprite2D
var _glow: Sprite2D


func _ready() -> void:
	_t = randf() * 10.0
	_glow = Sprite2D.new()
	_glow.texture = Art.tex(&"glow")
	_glow.modulate = Color(1.0, 0.6, 0.25, 0.32)
	_glow.position = Vector2(0, -6)
	var mat: CanvasItemMaterial = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	add_child(_glow)
	_flame = Sprite2D.new()
	_flame.texture = Art.tex(&"torch_0")
	add_child(_flame)


func _process(delta: float) -> void:
	_t += delta
	_frame_time -= delta
	if _frame_time <= 0.0:
		_frame_time = randf_range(0.08, 0.16)
		_frame = (_frame + 1 + randi() % 2) % 3
		_flame.texture = Art.tex(StringName("torch_%d" % _frame))
	var flicker: float = 0.85 + sin(_t * 9.0) * 0.06 + sin(_t * 23.0) * 0.04 + randf() * 0.05
	_glow.scale = Vector2.ONE * 2.6 * flicker
	_glow.modulate.a = 0.3 * flicker
