class_name AchievementToast
extends Control
## Aviso de logro conseguido: una placa baja desde arriba, se queda un momento y se va.
## Si llegan varios a la vez, salen de uno en uno.

const SIZE: Vector2 = Vector2(236, 36)
const TOP: float = 8.0
const SHOW_TIME: float = 2.6
const OUTLINE: Color = Color("140e1a")

var _queue: Array[StringName] = []
var _current: Dictionary = {}
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	position = Vector2((640.0 - SIZE.x) * 0.5, -SIZE.y - 4.0)
	visible = false


func push(id: StringName) -> void:
	_queue.append(id)
	if not _busy:
		_next()


func _next() -> void:
	if _queue.is_empty():
		_busy = false
		visible = false
		return
	_busy = true
	_current = Achievements.find(_queue.pop_front())
	visible = true
	queue_redraw()
	Audio.play(&"unlock", -4.0)
	var tw: Tween = create_tween()
	tw.tween_property(self, "position:y", TOP, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(SHOW_TIME)
	tw.tween_property(self, "position:y", -SIZE.y - 4.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(_next)


func _draw() -> void:
	if _current.is_empty():
		return
	var r: Rect2 = Rect2(Vector2.ZERO, SIZE)
	draw_rect(r, OUTLINE)
	draw_rect(r.grow(-1), Color("5e5a74"))
	draw_rect(r.grow(-2), Color(0.06, 0.04, 0.09, 0.95))
	draw_rect(Rect2(2, 2, SIZE.x - 4, 1), Color("c8a048"))
	var badge: Texture2D = Art.tex(&"badge")
	draw_texture(badge, Vector2(8, (SIZE.y - badge.get_height()) * 0.5))
	var font: Font = get_theme_default_font()
	_text(font, Vector2(34, 15), tr("ACH_TOAST"), Color("7ee08a"))
	_text(font, Vector2(34, 28), I18n.achievement_name(_current), Color("fff1c8"))


func _text(font: Font, pos: Vector2, t: String, col: Color) -> void:
	draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - 40, 8, 4, OUTLINE)
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - 40, 8, col)
