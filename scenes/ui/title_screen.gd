extends Control
## Pantalla de título: sala de fondo con antorchas, Nix grande, título y menú principal.

const GAME_SCENE: String = "res://scenes/main.tscn"
const TITLE_FONT: FontFile = preload("res://art/fonts/kenpixel_square.ttf")

var _list: MenuList
var _options: OptionsMenu
var _controls: ControlsPanel
var _nix: Node2D
var _head: Sprite2D
var _body: Sprite2D
var _t: float = 0.0
var _blink: float = 2.0
var _fade: ColorRect
var _starting: bool = false


func _ready() -> void:
	get_tree().paused = false
	var world: Node2D = Node2D.new()
	add_child(world)
	var bg: Sprite2D = Sprite2D.new()
	bg.texture = Art.room_background(1)
	bg.centered = false
	world.add_child(bg)
	var inner: Rect2 = Tiles.inner_rect()
	for p: Vector2 in [Vector2(inner.position.x + 96, inner.position.y - 26), Vector2(inner.end.x - 96, inner.position.y - 26),
			Vector2(inner.position.x - 28, inner.position.y + 44), Vector2(inner.end.x + 28, inner.position.y + 44)]:
		var torch: Torch = Torch.new()
		torch.position = p
		world.add_child(torch)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.05, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_add_embers()
	# Nix, grande, en el centro de la sala
	_nix = Node2D.new()
	_nix.position = Vector2(320, 226)
	_nix.scale = Vector2(3, 3)
	add_child(_nix)
	var shadow: Sprite2D = Sprite2D.new()
	shadow.texture = Art.tex(&"shadow_m")
	shadow.position = Vector2(0, 1)
	_nix.add_child(shadow)
	_body = Sprite2D.new()
	_body.texture = Art.tex(&"player_body_0")
	_body.position = Vector2(0, -8)
	_nix.add_child(_body)
	_head = Sprite2D.new()
	_head.texture = Art.tex(&"player_head_0")
	_head.position = Vector2(0, -27)
	_nix.add_child(_head)
	_add_title()
	_list = MenuList.new()
	_list.row_width = 180
	_list.position = Vector2(230, 252)
	_list.add_button("Nueva partida", _start)
	_list.add_button("Opciones", _open_options)
	_list.add_button("Controles", _open_controls)
	if not OS.has_feature("web"):
		_list.add_button("Salir", Music.quit_game)
	add_child(_list)
	var footer: Label = Label.new()
	footer.text = "Arte y diseño originales  -  Sonidos CC0 (ver créditos)"
	footer.position = Vector2(0, 346)
	footer.size = Vector2(640, 12)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_color_override("font_color", Color("6a6080"))
	add_child(footer)
	_options = OptionsMenu.new()
	_options.visible = false
	_options.closed.connect(func() -> void: _list.active = true)
	add_child(_options)
	_controls = ControlsPanel.new()
	_controls.visible = false
	_controls.closed.connect(func() -> void: _list.active = true)
	add_child(_controls)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.6)
	Music.play_track(&"title")


func _add_title() -> void:
	var title: Label = Label.new()
	title.text = "Bodegas de Ceniza"
	title.add_theme_font_override("font", TITLE_FONT)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("f0c548"))
	title.add_theme_color_override("font_shadow_color", Color("6a2a1a"))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 3)
	title.add_theme_color_override("font_outline_color", Color("140e1a"))
	title.add_theme_constant_override("outline_size", 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 30)
	title.size = Vector2(640, 40)
	add_child(title)
	var sub: Label = Label.new()
	sub.text = "El descenso de Nix, aprendiz de alquimista"
	sub.add_theme_color_override("font_color", Color("c8bce0"))
	sub.add_theme_constant_override("outline_size", 4)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 76)
	sub.size = Vector2(640, 12)
	add_child(sub)


func _add_embers() -> void:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = Vector2(320, 380)
	p.amount = 40
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(340, 10)
	p.direction = Vector2.UP
	p.spread = 15.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 15.0
	p.initial_velocity_max = 40.0
	p.texture = Art.tex(&"pixel")
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(1.0, 0.7, 0.3, 0.0))
	ramp.add_point(0.2, Color(1.0, 0.6, 0.25, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.4, 0.2, 0.0))
	p.color_ramp = ramp
	add_child(p)


func _process(delta: float) -> void:
	_t += delta
	_head.position.y = -27 + sin(_t * 2.0) * 0.8
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(2.0, 4.0)
	_head.texture = Art.tex(&"player_head_0_blink" if _blink < 0.12 else &"player_head_0")


func _start() -> void:
	if _starting:
		return
	_starting = true
	_list.active = false
	var tw: Tween = create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.45)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(GAME_SCENE))


func _open_options() -> void:
	_list.active = false
	_options.open()


func _open_controls() -> void:
	_list.active = false
	_controls.open()
