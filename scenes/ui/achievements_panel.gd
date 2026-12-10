class_name AchievementsPanel
extends Control
## Logros: medalla, nombre, cómo se consigue y qué desbloquea. Se abre desde el título.

signal closed

const PANEL_SIZE: Vector2 = Vector2(600, 330)
const CELL: Vector2 = Vector2(280, 40)

var _panel: PixelPanel
var _grid: Grid
var _list: MenuList


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.04, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PixelPanel.new()
	_panel.size = PANEL_SIZE
	_panel.position = (Vector2(640, 360) - PANEL_SIZE) * 0.5
	add_child(_panel)
	_grid = Grid.new()
	_grid.position = Vector2(16, 38)
	_grid.size = Vector2(CELL.x * 2 + 8, CELL.y * 6)
	_panel.add_child(_grid)
	_list = MenuList.new()
	_list.row_width = 120
	_list.position = Vector2((PANEL_SIZE.x - 120) * 0.5, PANEL_SIZE.y - 32)
	_list.add_button("MENU_BACK", close)
	_list.cancelled.connect(close)
	_panel.add_child(_list)


func open() -> void:
	_panel.title = tr("ACH_TITLE") % [Progress.data.achievements.size(), Achievements.LIST.size()]
	_panel.queue_redraw()
	_grid.queue_redraw()
	visible = true
	_list.active = true


func close() -> void:
	visible = false
	_list.active = false
	closed.emit()


## Rejilla de dos columnas; los logros sin conseguir salen apagados.
class Grid extends Control:
	const OUTLINE: Color = Color("140e1a")

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		for i: int in Achievements.LIST.size():
			var def: Dictionary = Achievements.LIST[i]
			var id: StringName = StringName(def["id"])
			var got: bool = Progress.has_achievement(id)
			@warning_ignore("integer_division")
			var pos: Vector2 = Vector2((i / 6) * (CELL.x + 8), (i % 6) * CELL.y)
			draw_rect(Rect2(pos, CELL - Vector2(0, 3)), Color(1, 1, 1, 0.05 if got else 0.02))
			draw_texture(Art.tex(&"badge" if got else &"badge_locked"), pos + Vector2(4, 7))
			_text(font, pos + Vector2(30, 12), I18n.achievement_name(def), Color("f0c548") if got else Color("9a90b0"))
			_text(font, pos + Vector2(30, 23), I18n.achievement_desc(def), Color("e8e0f0") if got else Color("6a6080"))
			var reward: String = AchievementsPanel.reward_text(id)
			if reward != "":
				_text(font, pos + Vector2(30, 34), reward, Color("7ee08a") if got else Color("4f6a58"))

	func _text(font: Font, pos: Vector2, t: String, col: Color) -> void:
		draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, CELL.x - 32, 8, 4, OUTLINE)
		draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, CELL.x - 32, 8, col)


## "+ ..." con los objetos y aprendices que desbloquea un logro ("" si nada).
static func reward_text(id: StringName) -> String:
	var names: PackedStringArray = PackedStringArray()
	for ch: StringName in Unlocks.characters_for(id):
		names.append(TranslationServer.translate("ACH_REWARD_CHARACTER") % Characters.find(ch)["name"])
	for item_id: StringName in Unlocks.items_for(id):
		var it: ItemData = ContentDB.item(item_id)
		if it != null:
			names.append(I18n.item_name(it))
	return "" if names.is_empty() else "+ " + ", ".join(names)
