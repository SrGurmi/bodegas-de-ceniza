class_name OptionsMenu
extends Control
## Opciones: volumen, pantalla, disparo en 8 direcciones, temblor, micro pausa, partículas, FPS, idioma,
## accesibilidad (daltonismo, texto del HUD, destellos), controles táctiles y acceso a Controles.
## Se usa desde el título y desde la pausa. Emite `closed` al volver.

signal closed

const PANEL_SIZE: Vector2 = Vector2(340, 344)

var _panel: PixelPanel
var _list: MenuList
var _controls: ControlsPanel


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
	_panel.title = "OPTIONS_TITLE"
	_panel.size = PANEL_SIZE
	_panel.position = (Vector2(640, 360) - PANEL_SIZE) * 0.5
	add_child(_panel)
	_list = MenuList.new()
	_list.row_width = PANEL_SIZE.x - 40
	_list.position = Vector2(20, 44)
	_panel.add_child(_list)
	_build()
	# Si no caben todas las filas, la lista se desplaza (arrastrando con el dedo o con la rueda).
	_list.set_view_height(MenuList.ROW_H * 14.0)
	_list.cancelled.connect(close)
	_controls = ControlsPanel.new()
	_controls.visible = false
	_controls.closed.connect(func() -> void:
		_panel.visible = true
		_list.active = true)
	add_child(_controls)


func _build() -> void:
	var s: Node = Settings
	_list.add_slider("OPT_MASTER", func() -> float: return s.master_volume,
		func(v: float) -> void: s.master_volume = v; s.apply())
	_list.add_slider("OPT_SFX", func() -> float: return s.sfx_volume,
		func(v: float) -> void: s.sfx_volume = v; s.apply(); Audio.play(&"coin", -6.0))
	_list.add_slider("OPT_MUSIC", func() -> float: return s.music_volume,
		func(v: float) -> void: s.music_volume = v; s.apply())
	# Una sola opción: pantalla completa o una ventana de tamaño exacto (múltiplo de 640x360).
	# En móvil siempre es pantalla completa y no se muestra.
	if not TouchInput.mobile:
		_add_screen_choice()
	_list.add_toggle("OPT_EIGHT_DIR", func() -> bool: return s.eight_direction,
		func(v: bool) -> void: s.eight_direction = v; s.apply())
	_list.add_toggle("OPT_SHAKE", func() -> bool: return s.screen_shake,
		func(v: bool) -> void: s.screen_shake = v; s.apply())
	_list.add_toggle("OPT_HIT_STOP", func() -> bool: return s.hit_stop,
		func(v: bool) -> void: s.hit_stop = v; s.apply())
	_list.add_toggle("OPT_PARTICLES", func() -> bool: return s.particles,
		func(v: bool) -> void: s.particles = v; s.apply())
	_list.add_toggle("OPT_FPS", func() -> bool: return s.show_fps,
		func(v: bool) -> void: s.show_fps = v; s.apply())
	# Los nombres de idioma se muestran siempre en su propio idioma.
	_list.add_choice("OPT_LANGUAGE", I18n.LANGUAGE_NAMES,
		func() -> int: return maxi(0, I18n.LANGUAGES.find(s.current_language())),
		func(v: int) -> void: s.language = I18n.LANGUAGES[v]; s.apply())
	_list.add_toggle("OPT_COLORBLIND", func() -> bool: return s.colorblind,
		func(v: bool) -> void: s.colorblind = v; s.apply())
	_list.add_choice("OPT_HUD_TEXT", ["OPT_HUD_TEXT_NORMAL", "OPT_HUD_TEXT_LARGE"],
		func() -> int: return s.hud_text_scale - 1,
		func(v: int) -> void: s.hud_text_scale = v + 1; s.apply())
	_list.add_toggle("OPT_REDUCE_FLASHES", func() -> bool: return s.reduce_flashes,
		func(v: bool) -> void: s.reduce_flashes = v; s.apply())
	_list.add_choice("OPT_TOUCH", ["OPT_TOUCH_AUTO", "MENU_YES", "MENU_NO"],
		func() -> int: return s.touch_controls,
		func(v: int) -> void: s.touch_controls = v; s.apply())
	_list.add_choice("OPT_TOUCH_SIZE", ["OPT_TOUCH_SMALL", "OPT_HUD_TEXT_NORMAL", "OPT_HUD_TEXT_LARGE"],
		func() -> int: return s.touch_size,
		func(v: int) -> void: s.touch_size = v; s.apply())
	_list.add_slider("OPT_TOUCH_OPACITY", func() -> float: return s.touch_opacity,
		func(v: float) -> void: s.touch_opacity = maxf(v, 0.1); s.apply())
	_list.add_toggle("OPT_LEFT_HANDED", func() -> bool: return s.left_handed,
		func(v: bool) -> void: s.left_handed = v; s.apply())
	_list.add_toggle("OPT_AIM_ASSIST", func() -> bool: return s.aim_assist,
		func(v: bool) -> void: s.aim_assist = v; s.apply())
	# La vibración solo existe en móvil (allí no sale la fila de Pantalla: caben igual).
	if TouchInput.mobile:
		_list.add_toggle("OPT_VIBRATION", func() -> bool: return s.vibration,
			func(v: bool) -> void: s.vibration = v; s.apply())
	_list.add_button("MENU_CONTROLS", _open_controls)
	_list.add_button("MENU_BACK", close)


func _add_screen_choice() -> void:
	var s: Node = Settings
	var modes: Array = ["OPT_FULLSCREEN"]
	var top: int = s.max_window_scale()
	for i: int in range(top, 0, -1):
		modes.append(["OPT_WINDOW", 640 * i, 360 * i])
	_list.add_choice("OPT_SCREEN", modes,
		func() -> int: return 0 if s.fullscreen else top - clampi(s.window_scale, 1, top) + 1,
		func(v: int) -> void:
			s.fullscreen = v == 0
			if v > 0:
				s.window_scale = top - v + 1
			s.apply())


func open() -> void:
	visible = true
	_list.active = true
	_list.selected = 0
	_list.scroll = 0.0


func _open_controls() -> void:
	_list.active = false
	_panel.visible = false
	_controls.open()


func close() -> void:
	visible = false
	_list.active = false
	closed.emit()
