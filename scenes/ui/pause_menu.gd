class_name PauseMenu
extends Control
## Pausa (Esc / Start): continuar, opciones, controles, reiniciar o salir al título.

signal restart_requested
signal quit_requested

var _panel: PixelPanel
var _list: MenuList
var _info: Label
var _options: OptionsMenu
var _controls: ControlsPanel
var _strip: ItemStrip
var _notebook: ReagentNotebook
var _notebook_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.04, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PixelPanel.new()
	_panel.title = "PAUSE_TITLE"
	_panel.size = Vector2(320, 290)
	_panel.position = (Vector2(640, 360) - _panel.size) * 0.5
	add_child(_panel)
	_info = Label.new()
	_info.position = Vector2(0, 40)
	_info.size = Vector2(320, 12)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_theme_color_override("font_color", Color("9a90b0"))
	_panel.add_child(_info)
	_list = MenuList.new()
	_list.row_width = 200
	_list.position = Vector2(60, 62)
	_list.add_button("PAUSE_CONTINUE", resume)
	_list.add_button("MENU_OPTIONS", _open_options)
	_list.add_button("MENU_CONTROLS", _open_controls)
	_list.add_button("PAUSE_RESTART", func() -> void: restart_requested.emit())
	_list.add_button("PAUSE_QUIT_TITLE", func() -> void: quit_requested.emit())
	_list.cancelled.connect(resume)
	_panel.add_child(_list)
	_strip = ItemStrip.new()
	_strip.position = Vector2(16, 170)
	_strip.size = Vector2(288, 70)
	_panel.add_child(_strip)
	_notebook_label = Label.new()
	_notebook_label.text = "PAUSE_NOTEBOOK"
	_notebook_label.position = Vector2(16, 240)
	_notebook_label.size = Vector2(288, 10)
	_notebook_label.add_theme_color_override("font_color", Color("9a90b0"))
	_panel.add_child(_notebook_label)
	_notebook = ReagentNotebook.new()
	_notebook.position = Vector2(16, 254)
	_notebook.size = Vector2(288, 26)
	_panel.add_child(_notebook)
	_options = OptionsMenu.new()
	_options.visible = false
	_options.closed.connect(_on_sub_closed)
	add_child(_options)
	_controls = ControlsPanel.new()
	_controls.visible = false
	_controls.closed.connect(_on_sub_closed)
	add_child(_controls)
	visible = false
	_list.active = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible and event.is_action_pressed("pause") and _can_pause():
		get_viewport().set_input_as_handled()
		open()


func _can_pause() -> bool:
	return not get_tree().paused


## En móvil, al salir de la app (llamada, centro de control, otra app) se abre la pausa: así al
## volver la partida no sigue con Nix rodeado. Si el sistema pausa la app, se abre siempre.
## En escritorio perder el foco no cambia nada.
func _notification(what: int) -> void:
	var mobile: bool = OS.has_feature("mobile") or TouchInput.mobile
	if what == NOTIFICATION_APPLICATION_PAUSED:
		mobile = true
	elif what != NOTIFICATION_APPLICATION_FOCUS_OUT:
		return
	if pauses_on_focus_out(mobile):
		open()


func pauses_on_focus_out(mobile: bool) -> bool:
	return mobile and is_inside_tree() and not visible and _can_pause()


func open() -> void:
	visible = true
	_list.active = true
	_list.selected = 0
	for strip: ItemStrip in [_strip, _notebook]:
		strip.hovered = -1
		strip.pinned = false
	_refresh_info()
	get_tree().paused = true
	Audio.play(&"pause_in", -6.0)


func resume() -> void:
	if not visible:
		return
	visible = false
	_list.active = false
	get_tree().paused = false
	Audio.play(&"pause_out", -6.0)


func _open_options() -> void:
	_list.active = false
	_options.open()


func _open_controls() -> void:
	_list.active = false
	_controls.open()


func _on_sub_closed() -> void:
	_list.active = true
	# El idioma puede haber cambiado en Opciones.
	_refresh_info()


func _refresh_info() -> void:
	_info.text = tr("PAUSE_INFO") % [Game.floor_number, Game.formatted_time(), Game.seed_to_text()]
	_strip.queue_redraw()
	_notebook.queue_redraw()


## Fila de iconos de los objetos recogidos (y los reactivos que se llevan). Al pasar el ratón
## (o tocar) por encima de uno sale una ficha con lo que hace.
class ItemStrip extends Control:
	const TIP_WIDTH: float = 230.0
	const FONT_SIZE: int = 8
	const OUTLINE: Color = Color("0c0812")

	## Lado de cada casilla; los iconos (26 px) se encogen si es menor.
	var cell: int = 28
	var hovered: int = -1
	## Elegido con un clic o un toque: la ficha se queda aunque el puntero salga (con el dedo,
	## al levantarlo Godot avisa de que el ratón ha salido).
	var pinned: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	## El activo primero y después los pasivos, en el orden en que se cogieron.
	func items() -> Array[ItemData]:
		var all: Array[ItemData] = Game.items.duplicate()
		if Game.active_item != null:
			all.push_front(Game.active_item)
		return all

	## Lo que se muestra: {icon, name, kind, kind_color, effect, desc}. Los reactivos que se
	## llevan van detrás del activo.
	func entries() -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for it: ItemData in items():
			out.append({"icon": Art.item_icon(it), "name": I18n.item_name(it),
				"kind": tr("GALLERY_ACTIVE") % it.charge if it.active else tr("GALLERY_PASSIVE"),
				"kind_color": Color("9ad0ff") if it.active else Color("c8bce0"),
				"effect": ItemEffects.summary(it.id), "desc": I18n.item_description(it)})
		var at: int = 1 if Game.active_item != null else 0
		for id: StringName in Game.reagents:
			out.insert(at, reagent_entry(id))
			at += 1
		return out

	## Ficha de un reactivo: lo que se sabe de él en esta partida.
	static func reagent_entry(id: StringName) -> Dictionary:
		var look: int = Game.reagent_look(id)
		if Game.is_reagent_identified(id):
			return {"icon": Art.reagent_icon(look, true), "name": Reagents.display_name(id),
				"kind": TranslationServer.translate("PAUSE_REAGENT_KIND"),
				"kind_color": Color("e07080") if Reagents.is_bad(id) else Color("f0a0d0"),
				"effect": Reagents.effect_text(id), "desc": Reagents.description(id)}
		return {"icon": Art.reagent_icon(look, true), "name": Reagents.unknown_name(look),
			"kind": TranslationServer.translate("PAUSE_REAGENT_UNKNOWN"), "kind_color": Color("9a90b0"),
			"effect": "???", "desc": TranslationServer.translate("PAUSE_REAGENT_UNKNOWN_DESC")}

	func per_row() -> int:
		return maxi(1, int(size.x / cell))

	func index_at(pos: Vector2) -> int:
		if pos.x < 0 or pos.y < 0:
			return -1
		var i: int = int(pos.y / cell) * per_row() + int(pos.x / cell)
		return i if int(pos.x / cell) < per_row() and i < entries().size() else -1

	func _gui_input(event: InputEvent) -> void:
		var pos: Vector2 = Vector2(-1, -1)
		if event is InputEventMouseMotion:
			if pinned:
				return
			pos = (event as InputEventMouseMotion).position
		elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			pos = (event as InputEventMouseButton).position
			pinned = index_at(pos) >= 0
		else:
			return
		var i: int = index_at(pos)
		if i != hovered:
			hovered = i
			if i >= 0:
				Audio.play(&"menu_move", -16.0)
			queue_redraw()

	func _notification(what: int) -> void:
		if (what == NOTIFICATION_MOUSE_EXIT and not pinned) or what == NOTIFICATION_VISIBILITY_CHANGED:
			hovered = -1
			pinned = false
			queue_redraw()

	func icon_pos(i: int) -> Vector2:
		@warning_ignore("integer_division")
		return Vector2((i % per_row()) * cell, (i / per_row()) * cell)

	func empty_text() -> String:
		return tr("PAUSE_NO_ITEMS")

	func _draw() -> void:
		var all: Array[Dictionary] = entries()
		if all.is_empty():
			var font: Font = get_theme_default_font()
			draw_string(font, Vector2(0, 20), empty_text(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color("6a6080"))
			return
		for i: int in all.size():
			if i == hovered:
				draw_rect(Rect2(icon_pos(i) - Vector2.ONE, Vector2(cell, cell)), Color(1, 1, 1, 0.1))
				draw_rect(Rect2(icon_pos(i) - Vector2.ONE, Vector2(cell, cell)), Color("f0c548"), false, 1.0)
			_draw_icon(all[i], icon_pos(i))
		if hovered >= 0 and hovered < all.size():
			_draw_tip(all[hovered], icon_pos(hovered))

	func _draw_icon(e: Dictionary, at: Vector2) -> void:
		var tex: Texture2D = e["icon"]
		var side: float = minf(tex.get_width(), cell - 2.0)
		draw_texture_rect(tex, Rect2(at, Vector2(side, side)), false, e.get("tint", Color.WHITE))

	## Ficha encima del icono: nombre, tipo, qué hace y la descripción.
	func _draw_tip(e: Dictionary, at: Vector2) -> void:
		var font: Font = get_theme_default_font()
		var inner: float = TIP_WIDTH - 12.0
		var effect: String = e["effect"]
		var line_h: float = font.get_height(FONT_SIZE) + 2.0
		var effect_h: float = font.get_multiline_string_size(effect, HORIZONTAL_ALIGNMENT_LEFT, inner, FONT_SIZE).y
		var h: float = 8.0 + line_h * 2.0 + effect_h + 4.0 + line_h + 6.0
		var x: float = clampf(at.x + cell * 0.5 - TIP_WIDTH * 0.5, -12.0, size.x + 12.0 - TIP_WIDTH)
		var box: Rect2 = Rect2(x, at.y - h - 4.0, TIP_WIDTH, h)
		draw_rect(box, OUTLINE)
		draw_rect(box.grow(-1), Color("c8a048"))
		draw_rect(box.grow(-2), Color(0.06, 0.04, 0.09, 0.97))
		var y: float = box.position.y + 6.0 + font.get_ascent(FONT_SIZE)
		var left: float = box.position.x + 6.0
		_line(font, Vector2(left, y), e["name"], Color("f0c548"), inner)
		y += line_h
		_line(font, Vector2(left, y), e["kind"], e["kind_color"], inner)
		y += line_h
		draw_multiline_string_outline(font, Vector2(left, y), effect, HORIZONTAL_ALIGNMENT_LEFT, inner, FONT_SIZE, -1, 4, OUTLINE)
		draw_multiline_string(font, Vector2(left, y), effect, HORIZONTAL_ALIGNMENT_LEFT, inner, FONT_SIZE, -1, Color("7ee08a"))
		y += effect_h + 4.0
		_line(font, Vector2(left, y), e["desc"], Color("9a90b0"), inner)

	func _line(font: Font, pos: Vector2, text: String, col: Color, width: float) -> void:
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, FONT_SIZE, 4, OUTLINE)
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, FONT_SIZE, col)


## Cuaderno de reactivos de la partida: los 12 frascos con el color que tienen en esta partida,
## en el orden de sus colores (la posición no delata qué son). Los identificados se ven con
## brillo y su ficha dice qué hacen; los demás, apagados y con "???".
class ReagentNotebook extends ItemStrip:
	func _init() -> void:
		cell = 24

	## Ids de los reactivos ordenados por su aspecto en esta partida.
	static func ordered_ids() -> Array[StringName]:
		var list: Array[StringName] = Reagents.ids()
		list.sort_custom(func(a: StringName, b: StringName) -> bool: return Game.reagent_look(a) < Game.reagent_look(b))
		return list

	func entries() -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for id: StringName in ordered_ids():
			var e: Dictionary = ItemStrip.reagent_entry(id)
			if not Game.is_reagent_identified(id):
				e["tint"] = Color(0.45, 0.42, 0.5)
			out.append(e)
		return out
