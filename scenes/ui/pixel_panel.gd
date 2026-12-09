class_name PixelPanel
extends Control
## Panel con marco de piedra y esquinas remachadas, para menús.

@export var title: String = ""
@export var fill: Color = Color(0.06, 0.04, 0.09, 0.92)
const EDGE: Color = Color("5e5a74")
const EDGE_LIGHT: Color = Color("8a86a0")
const EDGE_DARK: Color = Color("25222f")
const OUTLINE: Color = Color("0c0812")


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(r, OUTLINE)
	draw_rect(r.grow(-1), EDGE)
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), EDGE_LIGHT)
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(1, r.size.y - 2)), EDGE_LIGHT)
	draw_rect(Rect2(Vector2(1, r.size.y - 2), Vector2(r.size.x - 2, 1)), EDGE_DARK)
	draw_rect(Rect2(Vector2(r.size.x - 2, 1), Vector2(1, r.size.y - 2)), EDGE_DARK)
	draw_rect(r.grow(-4), OUTLINE)
	draw_rect(r.grow(-5), fill)
	for c: Vector2 in [Vector2(2, 2), Vector2(r.size.x - 5, 2), Vector2(2, r.size.y - 5), Vector2(r.size.x - 5, r.size.y - 5)]:
		draw_rect(Rect2(c, Vector2(3, 3)), Color("c8a048"))
		draw_rect(Rect2(c, Vector2(1, 1)), Color("fff1a8"))
	if title != "":
		var font: Font = get_theme_default_font()
		var fs: int = 16
		var text: String = tr(title)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos: Vector2 = Vector2((size.x - w) * 0.5, 26)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, OUTLINE)
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f0c548"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()
