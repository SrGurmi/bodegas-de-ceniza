extends GutTest
## Controles táctiles: sticks virtuales, cuándo se ven, botones y zona segura.

const BOUNDS: Rect2 = Rect2(0, 0, 640, 360)

var _saved: Array = []


func before_each() -> void:
	_saved = [Settings.touch_controls, Settings.touch_size, TouchInput.using_touch, Game.active_item, Settings.left_handed]
	Settings.touch_controls = TouchInput.Mode.AUTO
	Settings.touch_size = 1


func after_each() -> void:
	Settings.touch_controls = _saved[0]
	Settings.touch_size = _saved[1]
	TouchInput.using_touch = _saved[2]
	Game.active_item = _saved[3]
	Settings.left_handed = _saved[4]
	for a: StringName in TouchControls.MOVE_ACTIONS + TouchControls.SHOOT_ACTIONS + [&"bomb", &"use_item"]:
		Input.action_release(a)


# ---------------------------------------------------------------- stick

func test_vector_zero_in_deadzone() -> void:
	var o: Vector2 = Vector2(100, 100)
	assert_eq(TouchStick.vector_for(o, o, 30.0, 0.2), Vector2.ZERO)
	assert_eq(TouchStick.vector_for(o, o + Vector2(5, 0), 30.0, 0.2), Vector2.ZERO, "5/30 < zona muerta")
	assert_ne(TouchStick.vector_for(o, o + Vector2(7, 0), 30.0, 0.2), Vector2.ZERO, "7/30 > zona muerta")


func test_vector_direction_and_clamp() -> void:
	var o: Vector2 = Vector2(100, 100)
	assert_almost_eq(TouchStick.vector_for(o, o + Vector2(15, 0), 30.0, 0.2), Vector2(0.5, 0), Vector2(0.001, 0.001))
	assert_almost_eq(TouchStick.vector_for(o, o + Vector2(0, -30), 30.0, 0.2), Vector2(0, -1), Vector2(0.001, 0.001))
	var far: Vector2 = TouchStick.vector_for(o, o + Vector2(200, 200), 30.0, 0.2)
	assert_almost_eq(far.length(), 1.0, 0.001, "más allá del radio se queda en 1")
	assert_almost_eq(far.angle(), PI / 4.0, 0.001)


func test_stick_press_drag_release() -> void:
	var st: TouchStick = TouchStick.new()
	st.radius = 30.0
	assert_false(st.is_held())
	st.press(2, Vector2(200, 200), BOUNDS)
	assert_true(st.is_held())
	assert_eq(st.vector(), Vector2.ZERO, "al apoyar el dedo no se mueve")
	st.drag(Vector2(230, 200))
	assert_almost_eq(st.vector(), Vector2(1, 0), Vector2(0.001, 0.001))
	st.drag(Vector2(300, 200))
	assert_eq(st.knob(), Vector2(230, 200), "el pomo no sale del aro")
	st.release()
	assert_false(st.is_held())
	assert_eq(st.vector(), Vector2.ZERO)


func test_stick_base_stays_on_screen() -> void:
	var st: TouchStick = TouchStick.new()
	st.radius = 30.0
	# Dedo en la banda negra de la izquierda (fuera del viewport).
	st.press(0, Vector2(-40, 350), BOUNDS)
	assert_eq(st.origin, Vector2(30, 330), "la base se mete en pantalla")
	assert_eq(st.vector(), Vector2.ZERO, "y no arranca inclinado")
	st.drag(Vector2(-10, 350))
	assert_almost_eq(st.vector(), Vector2(1, 0), Vector2(0.001, 0.001), "cuenta lo que se mueve el dedo")


func test_aim_four_directions() -> void:
	var o: Vector2 = Vector2(400, 200)
	var diag: Vector2 = TouchStick.vector_for(o, o + Vector2(30, -20), 30.0, 0.2)
	assert_eq(Player.snap_aim(diag, false), Vector2.RIGHT, "4 direcciones: gana el eje mayor")
	diag = TouchStick.vector_for(o, o + Vector2(-10, 25), 30.0, 0.2)
	assert_eq(Player.snap_aim(diag, false), Vector2.DOWN)


func test_aim_eight_directions() -> void:
	var o: Vector2 = Vector2(400, 200)
	var diag: Vector2 = TouchStick.vector_for(o, o + Vector2(25, -22), 30.0, 0.2)
	var snapped: Vector2 = Player.snap_aim(diag, true)
	assert_almost_eq(snapped, Vector2(1, -1).normalized(), Vector2(0.001, 0.001), "8 direcciones: diagonal")
	var nearly_left: Vector2 = TouchStick.vector_for(o, o + Vector2(-30, 4), 30.0, 0.2)
	assert_almost_eq(Player.snap_aim(nearly_left, true), Vector2.LEFT, Vector2(0.001, 0.001))


# ---------------------------------------------------------------- cuándo se ven

func test_should_show() -> void:
	assert_true(TouchInput.should_show(TouchInput.Mode.AUTO, true))
	assert_false(TouchInput.should_show(TouchInput.Mode.AUTO, false))
	assert_true(TouchInput.should_show(TouchInput.Mode.ON, false))
	assert_true(TouchInput.should_show(TouchInput.Mode.ON, true))
	assert_false(TouchInput.should_show(TouchInput.Mode.OFF, true))


func test_touch_then_keyboard_switches_device() -> void:
	TouchInput.using_touch = false
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.pressed = true
	TouchInput._input(touch)
	assert_true(TouchInput.using_touch, "un toque pasa a táctil")
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_W
	TouchInput._input(key)
	assert_false(TouchInput.using_touch, "una tecla vuelve a teclado")
	TouchInput.using_touch = true
	var pad: InputEventJoypadMotion = InputEventJoypadMotion.new()
	pad.axis_value = 0.2
	TouchInput._input(pad)
	assert_true(TouchInput.using_touch, "un roce del stick del mando no cuenta")
	pad.axis_value = -0.9
	TouchInput._input(pad)
	assert_false(TouchInput.using_touch, "mover el mando sí")


func test_controls_visibility_follows_device_and_setting() -> void:
	var tc: TouchControls = TouchControls.new()
	add_child_autofree(tc)
	TouchInput.set_using_touch(false)
	assert_false(tc.visible, "auto con teclado: ocultos")
	TouchInput.set_using_touch(true)
	assert_true(tc.visible, "auto tras tocar: visibles")
	Settings.touch_controls = TouchInput.Mode.OFF
	Settings.changed.emit()
	assert_false(tc.visible, "No: nunca")
	Settings.touch_controls = TouchInput.Mode.ON
	TouchInput.set_using_touch(false)
	Settings.changed.emit()
	assert_true(tc.visible, "Sí: siempre")


# ---------------------------------------------------------------- acciones y botones

func _touch(tc: TouchControls, index: int, pos: Vector2, pressed: bool) -> void:
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	tc._input(ev)


func _drag(tc: TouchControls, index: int, pos: Vector2) -> void:
	var ev: InputEventScreenDrag = InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	tc._input(ev)


func test_sticks_press_actions() -> void:
	var tc: TouchControls = TouchControls.new()
	add_child_autofree(tc)
	_touch(tc, 0, Vector2(120, 250), true)
	_drag(tc, 0, Vector2(150, 250))
	assert_gt(Input.get_action_strength(&"move_right"), 0.9, "stick izquierdo a la derecha")
	assert_eq(Input.get_action_strength(&"move_left"), 0.0)
	_touch(tc, 1, Vector2(450, 250), true)
	_drag(tc, 1, Vector2(450, 230))
	assert_true(Input.is_action_pressed(&"shoot_up"), "stick derecho hacia arriba dispara arriba")
	assert_eq(Input.get_action_strength(&"shoot_up"), 1.0, "el disparo va a plena fuerza")
	_touch(tc, 0, Vector2(150, 250), false)
	assert_false(Input.is_action_pressed(&"move_right"), "al soltar se suelta la acción")
	assert_true(Input.is_action_pressed(&"shoot_up"), "el otro dedo sigue")
	tc.release_all()
	assert_false(Input.is_action_pressed(&"shoot_up"))


func test_bomb_button() -> void:
	var tc: TouchControls = TouchControls.new()
	add_child_autofree(tc)
	var rect: Rect2 = tc.button_rects()[&"bomb"]
	_touch(tc, 3, rect.get_center(), true)
	assert_true(Input.is_action_pressed(&"bomb"))
	assert_false(tc.move_stick.is_held() or tc.aim_stick.is_held(), "un botón no crea stick")
	_touch(tc, 3, rect.get_center(), false)
	assert_false(Input.is_action_pressed(&"bomb"))


func test_off_ignores_touches() -> void:
	var tc: TouchControls = TouchControls.new()
	add_child_autofree(tc)
	Settings.touch_controls = TouchInput.Mode.OFF
	_touch(tc, 0, Vector2(120, 250), true)
	_drag(tc, 0, Vector2(160, 250))
	assert_false(tc.move_stick.is_held())
	assert_false(Input.is_action_pressed(&"move_right"))


func test_buttons_are_big_and_clear_of_hud() -> void:
	_check_buttons(false)


func test_buttons_clear_of_hud_left_handed() -> void:
	_check_buttons(true)


func _check_buttons(lefty: bool) -> void:
	var tc: TouchControls = TouchControls.new()
	add_child_autofree(tc)
	Settings.left_handed = lefty
	Game.active_item = _any_active()
	for size_index: int in 3:
		Settings.touch_size = size_index
		var rects: Dictionary = tc.button_rects()
		assert_eq(rects.size(), 3, "pausa, objeto y bomba")
		var list: Array = rects.values()
		for i: int in list.size():
			var r: Rect2 = list[i]
			assert_gte(r.size.x, TouchControls.HIT_SIDE)
			assert_gte(r.size.y, TouchControls.HIT_SIDE)
			assert_true(BOUNDS.encloses(r), "dentro de la pantalla")
			assert_false(r.intersects(TouchControls.HUD_RECT), "no tapa el marcador")
			assert_false(r.intersects(TouchControls.MINIMAP_RECT), "no tapa el minimapa")
			for j: int in range(i + 1, list.size()):
				assert_false(r.intersects(list[j]), "los botones no se pisan")


func _any_active() -> ItemData:
	for it: ItemData in ContentDB.items():
		if it.active:
			return it
	return null


# ---------------------------------------------------------------- pantalla

func test_safe_rect_iphone_landscape() -> void:
	# iPhone de 19,5:9 en horizontal: 2556x1179 px, muesca a un lado y barra de inicio abajo.
	var window: Vector2 = Vector2(2556, 1179)
	var safe: Rect2 = Rect2(177, 0, 2556 - 354, 1179 - 63)
	var r: Rect2 = TouchInput.safe_rect_in_viewport(safe, window, Vector2(640, 360), false)
	assert_eq(r.position.x, 0.0, "la muesca cae en la banda negra")
	assert_eq(r.size.x, 640.0)
	assert_eq(r.position.y, 0.0)
	assert_almost_eq(r.end.y, 360.0 - 63.0 / (1179.0 / 360.0), 0.01, "la barra de inicio recorta abajo")


func test_safe_rect_full_when_screen_is_safe() -> void:
	var r: Rect2 = TouchInput.safe_rect_in_viewport(Rect2(0, 0, 1920, 1080), Vector2(1920, 1080), Vector2(640, 360), true)
	assert_eq(r, BOUNDS)


func test_safe_rect_notch_inside_game() -> void:
	# Pantalla 16:9 con muesca de 90 px: aquí sí invade el juego (escala 3 -> 30 px).
	var r: Rect2 = TouchInput.safe_rect_in_viewport(Rect2(90, 0, 1830, 1080), Vector2(1920, 1080), Vector2(640, 360), true)
	assert_eq(r.position.x, 30.0)
	assert_eq(r.end.x, 640.0)


# ---------------------------------------------------------------- menús

func test_menu_row_at() -> void:
	var list: MenuList = MenuList.new()
	add_child_autofree(list)
	for i: int in 18:
		list.add_button("MENU_BACK", func() -> void: pass)
	assert_eq(list.row_at(Vector2(10, 5)), 0)
	assert_eq(list.row_at(Vector2(10, 45)), 2)
	assert_eq(list.row_at(Vector2(10, -1)), -1)
	assert_eq(list.row_at(Vector2(10, 18 * MenuList.ROW_H + 1)), -1)
	assert_false(list.scrollable(), "sin alto visible no se desplaza")


func test_menu_tap_activates_row() -> void:
	var list: MenuList = MenuList.new()
	add_child_autofree(list)
	var hits: Array[int] = []
	list.add_button("A", func() -> void: hits.append(0))
	list.add_button("B", func() -> void: hits.append(1))
	list.add_button("C", func() -> void: hits.append(2))
	# Un toque llega como clic sin movimiento previo: debe activar la fila tocada.
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(30, MenuList.ROW_H * 2 + 4)
	list._gui_input(click)
	assert_eq(hits, [2] as Array[int])
	assert_eq(list.selected, 2)


# ---------------------------------------------------------------- extra: vibración

func test_vibration_on_hurt_and_bomb() -> void:
	var saved: bool = Settings.vibration
	Settings.vibration = true
	TouchInput.last_vibration_ms = 0
	Events.player_damaged.emit(1)
	assert_eq(TouchInput.last_vibration_ms, TouchInput.VIBRATE_HURT_MS, "daño")
	Events.bomb_requested.emit(Vector2.ZERO)
	assert_eq(TouchInput.last_vibration_ms, TouchInput.VIBRATE_BOMB_MS, "bomba")
	Settings.vibration = false
	TouchInput.last_vibration_ms = 0
	Events.player_damaged.emit(1)
	assert_eq(TouchInput.last_vibration_ms, 0, "desactivada no vibra")
	Settings.vibration = saved


# ---------------------------------------------------------------- extra: ayuda táctil

func test_touch_hint_only_once() -> void:
	var saved_hints: Array[String] = Settings.hints_seen.duplicate()
	Settings.hints_seen.erase("touch")
	TouchInput.set_using_touch(false)
	var hud: Control = (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	add_child_autofree(hud)
	assert_false(Settings.hints_seen.has("touch"), "con teclado no sale")
	TouchInput.set_using_touch(true)
	assert_true(Settings.hints_seen.has("touch"), "al tocar sale y queda vista")
	assert_eq(hud._hint.text, tr("HINT_TOUCH"))
	hud._hint.text = ""
	TouchInput.set_using_touch(false)
	TouchInput.set_using_touch(true)
	assert_eq(hud._hint.text, "", "la segunda vez no")
	Settings.hints_seen = saved_hints


# ---------------------------------------------------------------- extra: asistencia de apuntado

func test_aim_assist_bends_toward_nearest_in_cone() -> void:
	var from: Vector2 = Vector2(100, 100)
	var dir: Vector2 = Vector2.RIGHT
	var near: Vector2 = from + Vector2(100, -40)   # ~22° arriba
	var far: Vector2 = from + Vector2(300, 60)
	var out: Vector2 = TouchStick.assist(dir, from, [far, near] as Array[Vector2], deg_to_rad(30.0), 0.5)
	var target_angle: float = dir.angle_to(near - from)
	assert_almost_eq(dir.angle_to(out), target_angle * 0.5, 0.001, "gira la mitad hacia el más cercano")
	assert_almost_eq(out.length(), 1.0, 0.001)


func test_aim_assist_ignores_targets_outside_cone() -> void:
	var from: Vector2 = Vector2(100, 100)
	var behind: Vector2 = from + Vector2(-50, 0)
	var side: Vector2 = from + Vector2(10, 80)
	assert_eq(TouchStick.assist(Vector2.RIGHT, from, [behind, side] as Array[Vector2], deg_to_rad(30.0), 0.6), Vector2.RIGHT)
	assert_eq(TouchStick.assist(Vector2.ZERO, from, [from + Vector2(50, 0)] as Array[Vector2], deg_to_rad(30.0), 0.6), Vector2.ZERO)


func test_aim_assist_off_by_default() -> void:
	var fresh: Node = (load("res://autoload/settings.gd") as GDScript).new()
	assert_false(fresh.aim_assist, "apagada por defecto")
	fresh.free()
	var saved: bool = Settings.aim_assist
	Settings.aim_assist = false
	var tc: TouchControls = TouchControls.new()
	add_child_autofree(tc)
	assert_eq(tc._assisted(Vector2.RIGHT), Vector2.RIGHT, "apagada no cambia nada")
	Settings.aim_assist = saved


# ---------------------------------------------------------------- extra: pausa en segundo plano

func test_pause_when_app_goes_to_background() -> void:
	var menu: PauseMenu = PauseMenu.new()
	add_child_autofree(menu)
	assert_false(menu.visible)
	menu._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(menu.visible, "se abre la pausa")
	assert_true(get_tree().paused)
	menu.resume()
	assert_false(get_tree().paused)
	if not OS.has_feature("mobile"):
		menu._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		assert_false(menu.visible, "en escritorio perder el foco no pausa")


# ---------------------------------------------------------------- 2.ª tanda: menús de móvil

func _entry_texts(list: MenuList) -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in list.entries:
		out.append(str(e["text"]))
	return out


func _options_texts(is_mobile: bool) -> Array[String]:
	var saved: bool = TouchInput.mobile
	TouchInput.mobile = is_mobile
	var menu: OptionsMenu = OptionsMenu.new()
	add_child_autofree(menu)
	TouchInput.mobile = saved
	return _entry_texts(menu._list)


func test_options_hide_screen_on_mobile() -> void:
	var desktop: Array[String] = _options_texts(false)
	var phone: Array[String] = _options_texts(true)
	assert_has(desktop, "OPT_SCREEN", "en escritorio sale Pantalla (completa / ventana)")
	assert_does_not_have(desktop, "OPT_VIBRATION")
	assert_does_not_have(phone, "OPT_SCREEN", "en móvil no hay ventana ni pantalla completa")
	assert_has(phone, "OPT_VIBRATION", "en móvil sale la vibración")


func _title_texts(is_mobile: bool) -> Array[String]:
	var saved: bool = TouchInput.mobile
	TouchInput.mobile = is_mobile
	var title: Control = (load("res://scenes/ui/title_screen.tscn") as PackedScene).instantiate()
	add_child_autofree(title)
	TouchInput.mobile = saved
	return _entry_texts(title._list)


func test_title_hides_quit_on_mobile() -> void:
	assert_has(_title_texts(false), "MENU_QUIT", "en escritorio se puede salir")
	assert_does_not_have(_title_texts(true), "MENU_QUIT", "en móvil no")



# ---------------------------------------------------------------- 2.ª tanda: modo zurdo

func test_left_handed_swaps_sides() -> void:
	var tc: TouchControls = TouchControls.new()
	add_child_autofree(tc)
	Settings.left_handed = true
	_touch(tc, 0, Vector2(120, 250), true)
	assert_true(tc.aim_stick.is_held(), "zurdo: la mitad izquierda dispara")
	_touch(tc, 1, Vector2(450, 250), true)
	assert_true(tc.move_stick.is_held(), "zurdo: la mitad derecha mueve")
	_drag(tc, 1, Vector2(450, 220))
	assert_true(Input.is_action_pressed(&"move_up"))
	tc.release_all()
	assert_lt(tc.button_rects()[&"bomb"].get_center().x, 320.0, "la bomba pasa al muro izquierdo")
	Settings.left_handed = false
	assert_gt(tc.button_rects()[&"bomb"].get_center().x, 320.0)


func test_side_texts_exist() -> void:
	Settings.left_handed = true
	for key: String in ["HINT_TOUCH", "HINT_ACTIVE_TOUCH", "HINT_BOMB_TOUCH", "ROOM_HINT_TOUCH_MOVE", "ROOM_HINT_TOUCH_ACTIONS"]:
		assert_ne(TouchInput.side_text(key), key + "_LEFTY", key + " tiene versión zurda")
		assert_ne(TouchInput.side_text(key), tr(key), key + " cambia de texto")


func test_ghost_spots_follow_hand() -> void:
	var tc: TouchControls = TouchControls.new()
	add_child_autofree(tc)
	Settings.left_handed = false
	var spots: Array[Vector2] = tc.ghost_spots(30.0)
	assert_lt(spots[0].x, 320.0, "diestro: el de mover a la izquierda")
	assert_gt(spots[1].x, 320.0)
	Settings.left_handed = true
	spots = tc.ghost_spots(30.0)
	assert_gt(spots[0].x, 320.0, "zurdo: el de mover a la derecha")
	assert_lt(spots[1].x, 320.0)
	for p: Vector2 in spots:
		for b: Rect2 in tc.button_rects().values():
			assert_false(b.grow(30.0).has_point(p), "la sombra no cae sobre un botón")



# ---------------------------------------------------------------- 2.ª tanda: listas que se desplazan

func _scroll_list(hits: Array[int]) -> MenuList:
	var list: MenuList = MenuList.new()
	add_child_autofree(list)
	for i: int in 20:
		list.add_button("MENU_BACK", func() -> void: hits.append(i))
	list.set_view_height(MenuList.ROW_H * 5.0)
	return list


func _mouse_button(list: MenuList, pos: Vector2, pressed: bool) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	list._gui_input(ev)


func _mouse_motion(list: MenuList, pos: Vector2, rel: Vector2) -> void:
	var ev: InputEventMouseMotion = InputEventMouseMotion.new()
	ev.position = pos
	ev.relative = rel
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	list._gui_input(ev)


func test_scroll_list_size() -> void:
	var hits: Array[int] = []
	var list: MenuList = _scroll_list(hits)
	assert_true(list.scrollable())
	assert_eq(list.size.y, MenuList.ROW_H * 5.0, "solo se ve el alto pedido")
	assert_eq(list.max_scroll(), MenuList.ROW_H * 15.0)


func test_drag_scrolls_without_activating() -> void:
	var hits: Array[int] = []
	var list: MenuList = _scroll_list(hits)
	_mouse_button(list, Vector2(30, 90), true)
	_mouse_motion(list, Vector2(30, 70), Vector2(0, -20))
	_mouse_motion(list, Vector2(30, 40), Vector2(0, -30))
	_mouse_button(list, Vector2(30, 40), false)
	assert_eq(list.scroll, 50.0, "arrastrar hacia arriba baja la lista")
	assert_eq(hits.size(), 0, "arrastrar no activa ninguna fila")
	# Inercia: tras soltar sigue un poco y se frena.
	var before: float = list.scroll
	list._process(0.05)
	assert_gt(list.scroll, before, "sigue con inercia")
	for i: int in 200:
		list._process(0.05)
	assert_eq(list._scroll_vel, 0.0, "y se para")
	assert_between(list.scroll, 0.0, list.max_scroll())


func test_tap_on_scrolled_list_activates_right_row() -> void:
	var hits: Array[int] = []
	var list: MenuList = _scroll_list(hits)
	list.scroll = MenuList.ROW_H * 10.0
	_mouse_button(list, Vector2(30, MenuList.ROW_H * 1.5), true)
	assert_eq(hits.size(), 0, "no se activa al apoyar el dedo")
	_mouse_button(list, Vector2(30, MenuList.ROW_H * 1.5), false)
	assert_eq(hits, [11] as Array[int], "fila 1 visible = fila 11")


func test_keyboard_keeps_selection_visible() -> void:
	var hits: Array[int] = []
	var list: MenuList = _scroll_list(hits)
	for i: int in 7:
		list._move(1)
	assert_eq(list.selected, 7)
	assert_eq(list.scroll, MenuList.ROW_H * 3.0, "la fila 7 queda abajo del todo")
	list._move(-1 - 6)
	assert_eq(list.scroll, 0.0)


func test_options_list_scrolls_with_full_rows() -> void:
	var menu: OptionsMenu = OptionsMenu.new()
	add_child_autofree(menu)
	assert_eq(menu._list.row_h, MenuList.ROW_H, "filas de 20 px, buenas para el dedo")
	assert_true(menu._list.scrollable())
	assert_lte(menu._list.position.y + menu._list.size.y, OptionsMenu.PANEL_SIZE.y - 8.0, "dentro del panel")


func test_hover_without_button_does_not_turn_tap_into_drag() -> void:
	var hits: Array[int] = []
	var list: MenuList = _scroll_list(hits)
	_mouse_button(list, Vector2(30, 30), true)
	# Un ratón que pasa por encima (sin botón) mientras el dedo está apoyado.
	var hover: InputEventMouseMotion = InputEventMouseMotion.new()
	hover.position = Vector2(30, 90)
	list._gui_input(hover)
	_mouse_button(list, Vector2(30, 30), false)
	assert_eq(hits, [1] as Array[int], "el toque sigue siendo un toque")
	assert_eq(list.scroll, 0.0)


# ---------------------------------------------------------------- 2.ª tanda: mando en móvil

func test_connecting_gamepad_hides_touch_controls() -> void:
	var saved: bool = TouchInput.mobile
	TouchInput.mobile = true
	var tc: TouchControls = TouchControls.new()
	add_child_autofree(tc)
	TouchInput.set_using_touch(true)
	_touch(tc, 0, Vector2(120, 250), true)
	assert_true(tc.visible)
	TouchInput._on_joy_connection_changed(0, true)
	assert_false(tc.visible, "al conectar un mando se ocultan")
	assert_false(tc.move_stick.is_held(), "y se suelta lo que estuviera pulsado")
	TouchInput._on_joy_connection_changed(0, false)
	assert_false(tc.visible, "desconectarlo no los vuelve a mostrar hasta tocar")
	TouchInput.mobile = saved
