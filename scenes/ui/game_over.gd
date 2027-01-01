extends Control
## Fin de partida (muerte o victoria): resumen de la partida contado como una historia.
## Planta alcanzada y tiempo, quién dio el último golpe (con su icono), enemigos derrotados y
## monedas gastadas, objetos recogidos en fila, semilla (se puede copiar) y aviso de récord.
## Menú con teclado, mando, ratón y dedos (MenuList); mantener R reinicia y Esc vuelve al título.

signal restart_requested
signal quit_requested

const HOLD_TIME: float = 0.8
const PANEL_SIZE: Vector2 = Vector2(460, 304)
const ICON: int = 28
## Filas de iconos de objetos como mucho (el resto se resume con "+N").
const ITEM_ROWS: int = 2

var _hold: float = 0.0
var _panel: PixelPanel
var _title: Label
var _summary: Label
var _cause: CauseRow
var _items_label: Label
var _icons: IconRow
var _seed: Label
var _record: Label
var _hint: Label
var _bar: ColorRect
var _list: MenuList
var _victory: bool = false
var _anim: float = 0.0


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	for c: Node in get_children():
		c.queue_free()
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = PixelPanel.new()
	_panel.size = PANEL_SIZE
	_panel.position = (Vector2(640, 360) - PANEL_SIZE) * 0.5
	add_child(_panel)
	_title = _label(Vector2(0, 12), Vector2(PANEL_SIZE.x, 44), 16, Color("f0c548"))
	_title.add_theme_constant_override("outline_size", 6)
	_title.add_theme_constant_override("line_spacing", 4)
	_summary = _label(Vector2(0, 60), Vector2(PANEL_SIZE.x, 28), 8, Color("e8e0f0"))
	_summary.add_theme_constant_override("line_spacing", 4)
	_cause = CauseRow.new()
	_cause.position = Vector2(20, 90)
	_cause.size = Vector2(PANEL_SIZE.x - 40, 26)
	_panel.add_child(_cause)
	_items_label = _label(Vector2(0, 118), Vector2(PANEL_SIZE.x, 12), 8, Color("9a90b0"))
	_icons = IconRow.new()
	_icons.position = Vector2(20, 132)
	_icons.size = Vector2(PANEL_SIZE.x - 40, ICON * ITEM_ROWS)
	_panel.add_child(_icons)
	_seed = _label(Vector2(0, 190), Vector2(PANEL_SIZE.x, 12), 8, Color("b8aec8"))
	_record = _label(Vector2(0, 204), Vector2(PANEL_SIZE.x, 14), 8, Color("7ee08a"))
	_list = MenuList.new()
	_list.row_width = 200
	_list.position = Vector2((PANEL_SIZE.x - 200) * 0.5, 220)
	_list.add_button("GAMEOVER_RESTART", func() -> void: restart_requested.emit())
	_list.add_button("GAMEOVER_COPY_SEED", copy_seed)
	_list.add_button("PAUSE_QUIT_TITLE", func() -> void: quit_requested.emit())
	_list.cancelled.connect(func() -> void: quit_requested.emit())
	_list.active = false
	_panel.add_child(_list)
	_hint = _label(Vector2(0, 282), Vector2(PANEL_SIZE.x, 12), 8, Color("6a6080"))
	_bar = ColorRect.new()
	_bar.color = Color("7ee08a")
	_bar.position = Vector2(PANEL_SIZE.x * 0.5 - 60, 295)
	_bar.size = Vector2(0, 3)
	_panel.add_child(_bar)
	TouchInput.changed.connect(_sync_touch)
	Settings.changed.connect(_sync_touch)
	_sync_touch()


## Con controles táctiles sobra la ayuda de teclado y la barra de R: los botones bastan.
func _sync_touch() -> void:
	var touch: bool = TouchInput.visible_now()
	_hint.visible = not touch
	_bar.visible = not touch


func _label(pos: Vector2, size_: Vector2, font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.position = pos
	l.size = size_
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 4)
	_panel.add_child(l)
	return l


func show_summary(victory: bool) -> void:
	visible = true
	_victory = victory
	_title.text = tr("GAMEOVER_VICTORY") if victory else tr("GAMEOVER_DEATH") % Characters.find(Game.character)["name"]
	_title.position.y = 12 if victory else 22
	_summary.text = "%s\n%s" % [
		tr("GAMEOVER_FLOOR_TIME") % [Game.floor_number, I18n.floor_name(Game.floor_number), Game.formatted_time()],
		tr("GAMEOVER_KILLS_COINS") % [Game.run_kills, Game.run_coins_spent]]
	_cause.cause = {} if victory else Game.last_hit
	_cause.visible = not victory
	_cause.queue_redraw()
	_items_label.text = tr("GAMEOVER_ITEMS") % run_items().size()
	_icons.items = run_items()
	_icons.queue_redraw()
	_seed.text = tr("GAMEOVER_SEED") % Game.seed_to_text()
	_record.text = record_text(Progress.data.run_record(victory, Game.floor_number, Game.run_time), Game.floor_number)
	_record.modulate.a = 1.0
	_hint.text = tr("GAMEOVER_HINT") % [InputBindings.key_name(&"restart"), InputBindings.key_name(&"pause")]
	_hold = 0.0
	_bar.size.x = 0.0
	_sync_touch()
	_list.selected = 0
	_list.active = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.6)


## Objetos de la partida en el orden en que se recogieron (el activo, delante).
static func run_items() -> Array[ItemData]:
	var all: Array[ItemData] = Game.items.duplicate()
	if Game.active_item != null:
		all.push_front(Game.active_item)
	return all


## Texto del aviso de récord ("" si no lo hay).
static func record_text(record: ProgressData.Record, floor_number: int) -> String:
	match record:
		ProgressData.Record.TIME:
			return TranslationServer.translate("GAMEOVER_RECORD_TIME")
		ProgressData.Record.FLOOR:
			return TranslationServer.translate("GAMEOVER_RECORD_FLOOR") % floor_number
	return ""


## Copia la semilla al portapapeles para compartir o repetir la partida.
func copy_seed() -> void:
	DisplayServer.clipboard_set(Game.seed_to_text())
	_seed.text = tr("GAMEOVER_SEED_COPIED") % Game.seed_to_text()


func _process(delta: float) -> void:
	if not visible:
		return
	_anim += delta
	# El récord palpita suave (quieto con "reducir destellos").
	if _record.text != "" and not Settings.reduce_flashes:
		_record.modulate.a = 0.75 + 0.25 * sin(_anim * 4.0)
	if Input.is_action_pressed("restart"):
		_hold += delta
		_bar.size.x = 120.0 * clampf(_hold / HOLD_TIME, 0.0, 1.0)
		if _hold >= HOLD_TIME:
			_hold = -10.0
			restart_requested.emit()
	else:
		_hold = 0.0
		_bar.size.x = 0.0


## Quién dio el último golpe: icono y nombre, centrados.
class CauseRow extends Control:
	var cause: Dictionary = {}

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var label: String = tr("GAMEOVER_KILLED_BY") % RunSummary.cause_name(cause)
		var icon: Texture2D = RunSummary.cause_icon(cause)
		var fs: int = 8
		var text_w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var icon_w: float = 0.0
		var icon_scale: float = 1.0
		if icon != null:
			icon_scale = minf(1.0, size.y / float(icon.get_height()))
			icon_w = icon.get_width() * icon_scale + 6.0
		var x: float = (size.x - text_w - icon_w) * 0.5
		if icon != null:
			var s: Vector2 = icon.get_size() * icon_scale
			draw_texture_rect(icon, Rect2(Vector2(x, (size.y - s.y) * 0.5), s), false)
			x += icon_w
		var y: float = size.y * 0.5 + fs * 0.5 - 1.0
		draw_string_outline(font, Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color("140e1a"))
		draw_string(font, Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("e07080"))


## Iconos de los objetos de la partida en filas centradas; si no caben, el último hueco dice "+N".
class IconRow extends Control:
	var items: Array[ItemData] = []

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		if items.is_empty():
			draw_string(font, Vector2(0, 18), tr("GAMEOVER_NO_ITEMS"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color("6a6080"))
			return
		var cell: int = 28
		var per_row: int = int(size.x / cell)
		var max_rows: int = maxi(1, int(size.y / cell))
		var capacity: int = per_row * max_rows
		var shown: int = items.size() if items.size() <= capacity else capacity - 1
		var total: int = shown + (1 if shown < items.size() else 0)
		var rows: int = ceili(total / float(per_row))
		for i: int in total:
			@warning_ignore("integer_division")
			var row: int = i / per_row
			var in_row: int = per_row if row < rows - 1 else total - row * per_row
			var pos: Vector2 = Vector2((size.x - in_row * cell) * 0.5 + (i % per_row) * cell, row * cell)
			if i < shown:
				draw_texture(Art.item_icon(items[i]), pos)
			else:
				draw_string(font, pos + Vector2(0, 17), "+%d" % (items.size() - shown), HORIZONTAL_ALIGNMENT_CENTER, cell, 8, Color("b8aec8"))
