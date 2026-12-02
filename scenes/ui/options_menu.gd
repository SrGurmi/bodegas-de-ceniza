class_name OptionsMenu
extends Control
## Opciones: volumen, pantalla, disparo en 8 direcciones, temblor, partículas y FPS.
## Se usa desde el título y desde la pausa. Emite `closed` al volver.

signal closed

const PANEL_SIZE: Vector2 = Vector2(320, 270)

var _panel: PixelPanel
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
	_panel.title = "Opciones"
	_panel.size = PANEL_SIZE
	_panel.position = (Vector2(640, 360) - PANEL_SIZE) * 0.5
	add_child(_panel)
	_list = MenuList.new()
	_list.row_width = PANEL_SIZE.x - 40
	_list.position = Vector2(20, 44)
	_panel.add_child(_list)
	_build()
	_list.cancelled.connect(close)


func _build() -> void:
	var s: Node = Settings
	_list.add_slider("Volumen general", func() -> float: return s.master_volume,
		func(v: float) -> void: s.master_volume = v; s.apply())
	_list.add_slider("Efectos", func() -> float: return s.sfx_volume,
		func(v: float) -> void: s.sfx_volume = v; s.apply(); Audio.play(&"coin", -6.0))
	_list.add_slider("Música", func() -> float: return s.music_volume,
		func(v: float) -> void: s.music_volume = v; s.apply())
	# Una sola opción: pantalla completa o una ventana de tamaño exacto (múltiplo de 640x360).
	var modes: Array = ["Completa"]
	var top: int = s.max_window_scale()
	for i: int in range(top, 0, -1):
		modes.append("Ventana %dx%d" % [640 * i, 360 * i])
	_list.add_choice("Pantalla", modes,
		func() -> int: return 0 if s.fullscreen else top - clampi(s.window_scale, 1, top) + 1,
		func(v: int) -> void:
			s.fullscreen = v == 0
			if v > 0:
				s.window_scale = top - v + 1
			s.apply())
	_list.add_toggle("Disparo en 8 direcciones", func() -> bool: return s.eight_direction,
		func(v: bool) -> void: s.eight_direction = v; s.apply())
	_list.add_toggle("Temblor de cámara", func() -> bool: return s.screen_shake,
		func(v: bool) -> void: s.screen_shake = v; s.apply())
	_list.add_toggle("Partículas", func() -> bool: return s.particles,
		func(v: bool) -> void: s.particles = v; s.apply())
	_list.add_toggle("Mostrar FPS", func() -> bool: return s.show_fps,
		func(v: bool) -> void: s.show_fps = v; s.apply())
	_list.add_button("Volver", close)


func open() -> void:
	visible = true
	_list.active = true
	_list.selected = 0


func close() -> void:
	visible = false
	_list.active = false
	closed.emit()
