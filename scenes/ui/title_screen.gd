extends Control
## Pantalla de título: sala de fondo con antorchas, el aprendiz elegido en grande, título y menú
## principal (partida, desafío diario, aprendiz, modo, estadísticas, logros, opciones...).
## El modo Ceniza se desbloquea al ganar; el desafío diario se juega siempre en modo Normal.

const GAME_SCENE: String = "res://scenes/main.tscn"
const TITLE_FONT: FontFile = preload("res://art/fonts/kenpixel_square.ttf")

var _list: MenuList
var _options: OptionsMenu
var _controls: ControlsPanel
var _stats: StatsPanel
var _achievements: AchievementsPanel
var _gallery: GalleryPanel
var _daily_row: int = -1
var _hero_name: Label
var _hero_info: Label
var _nix: Node2D
var _head: Sprite2D
var _body: Sprite2D
var _t: float = 0.0
var _blink: float = 2.0
var _fade: ColorRect
var _starting: bool = false
## BDC_DEMO=partida entra directo en una partida, solo la primera vez que se abre el título.
## Sirve para probar builds sin teclado (simulador de iOS); ver tools/ios_simulador.sh.
static var _demo_done: bool = false
## Modo elegido (se recuerda al volver al título): 0 Normal, 1 Ceniza.
static var _mode: int = 0
var _mode_info: Label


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
	_nix.position = Vector2(200, 226)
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
	_add_hero_labels()
	_list = MenuList.new()
	_list.row_width = 200
	_list.position = Vector2(360, 96)
	_list.add_button("MENU_NEW_GAME", _start)
	_daily_row = _list.entries.size()
	_list.add_button(_daily_text(), _start_daily)
	_list.add_choice("MENU_CHARACTER", _character_names(), _character_index, _select_character)
	_list.add_choice("MENU_MODE", _mode_names(), func() -> int: return _mode, _select_mode)
	_list.add_button("MENU_STATS", _open_stats)
	_list.add_button("MENU_ACHIEVEMENTS", _open_achievements)
	_list.add_button("MENU_GALLERY", _open_gallery)
	_list.add_button("MENU_OPTIONS", _open_options)
	_list.add_button("MENU_CONTROLS", _open_controls)
	# En la web y en móvil las apps no se cierran desde dentro.
	if not OS.has_feature("web") and not TouchInput.mobile:
		_list.add_button("MENU_QUIT", Music.quit_game)
	add_child(_list)
	_mode_info = Label.new()
	_mode_info.position = Vector2(340, 312)
	_mode_info.size = Vector2(290, 24)
	_mode_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	_mode_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_info.add_theme_color_override("font_color", Color("e0a070"))
	_mode_info.add_theme_constant_override("outline_size", 4)
	add_child(_mode_info)
	_refresh_mode()
	var footer: Label = Label.new()
	# Los Label traducen solos su texto al cambiar de idioma si es una clave.
	footer.text = "TITLE_FOOTER"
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
	_stats = StatsPanel.new()
	_stats.visible = false
	_stats.closed.connect(func() -> void: _list.active = true)
	add_child(_stats)
	_achievements = AchievementsPanel.new()
	_achievements.visible = false
	_achievements.closed.connect(func() -> void: _list.active = true)
	add_child(_achievements)
	_gallery = GalleryPanel.new()
	_gallery.visible = false
	_gallery.closed.connect(func() -> void: _list.active = true)
	add_child(_gallery)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.6)
	Music.play_track(&"title")
	if OS.get_environment("BDC_DEMO") == "partida" and not _demo_done:
		_demo_done = true
		_start.call_deferred()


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
	sub.text = "TITLE_SUBTITLE"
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
	var pre: String = Characters.art_prefix(Game.character)
	_head.texture = Art.tex(StringName(pre + ("_head_0_blink" if _blink < 0.12 else "_head_0")))
	_body.texture = Art.tex(StringName(pre + "_body_0"))


func _start() -> void:
	if _starting:
		return
	if not Progress.character_unlocked(Game.character) or (_mode == 1 and not Progress.ash_mode_unlocked()):
		Audio.play(&"menu_move", -4.0, 0.6)
		return
	Progress.daily_mode = false
	Difficulty.ash_mode = _mode == 1
	_go()


func _start_daily() -> void:
	if _starting:
		return
	if not Progress.character_unlocked(Game.character):
		Audio.play(&"menu_move", -4.0, 0.6)
		return
	Progress.daily_mode = true
	# El diario es igual para todos: siempre en modo Normal.
	Difficulty.ash_mode = false
	_go()


func _go() -> void:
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


func _open_stats() -> void:
	_list.active = false
	_stats.open()


func _open_achievements() -> void:
	_list.active = false
	_achievements.open()


func _open_gallery() -> void:
	_list.active = false
	_gallery.open()


# ---------------------------------------------------------------- aprendiz y desafío

func _add_hero_labels() -> void:
	_hero_name = Label.new()
	_hero_name.position = Vector2(60, 240)
	_hero_name.size = Vector2(280, 20)
	_hero_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hero_name.add_theme_font_size_override("font_size", 16)
	_hero_name.add_theme_color_override("font_color", Color("f0c548"))
	_hero_name.add_theme_constant_override("outline_size", 6)
	add_child(_hero_name)
	_hero_info = Label.new()
	_hero_info.position = Vector2(40, 264)
	_hero_info.size = Vector2(320, 52)
	_hero_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hero_info.add_theme_color_override("font_color", Color("c8bce0"))
	_hero_info.add_theme_constant_override("outline_size", 4)
	_hero_info.add_theme_constant_override("line_spacing", 4)
	add_child(_hero_info)
	_refresh_hero()


## Nombre y descripción del aprendiz; si está bloqueado, silueta y cómo conseguirlo.
func _refresh_hero() -> void:
	var def: Dictionary = Characters.find(Game.character)
	var unlocked: bool = Progress.character_unlocked(Game.character)
	_nix.modulate = Color.WHITE if unlocked else Color(0.05, 0.03, 0.08)
	if unlocked:
		_hero_name.text = def["name"]
		_hero_info.text = "%s\n%s" % [I18n.character_title(def), I18n.character_desc(def)]
		var story: String = I18n.character_story(def)
		if story != "":
			_hero_info.text += "\n\"%s\"" % story
	else:
		var ach: Dictionary = Achievements.find(Unlocks.CHARACTERS[Game.character])
		_hero_name.text = "???"
		_hero_info.text = tr("HERO_LOCKED") % [I18n.achievement_name(ach), I18n.achievement_desc(ach).to_lower()]


func _mode_names() -> Array:
	return ["MODE_NORMAL", "MODE_ASH" if Progress.ash_mode_unlocked() else "MODE_ASH_LOCKED"]


func _select_mode(index: int) -> void:
	_mode = index
	_refresh_mode()


## Explicación del modo elegido (o cómo desbloquear Ceniza).
func _refresh_mode() -> void:
	if _mode_info == null:
		return
	if _mode == 0:
		_mode_info.text = ""
	elif Progress.ash_mode_unlocked():
		_mode_info.text = tr("MODE_ASH_INFO")
	else:
		_mode_info.text = tr("MODE_ASH_LOCKED_INFO")


func _character_names() -> Array:
	var out: Array = []
	for id: StringName in Characters.ids():
		out.append(Characters.find(id)["name"])
	return out


func _character_index() -> int:
	return maxi(0, Characters.ids().find(Game.character))


func _select_character(index: int) -> void:
	Game.character = Characters.ids()[index]
	_refresh_hero()


## Al cambiar de idioma (Opciones) se rehacen los textos que no son una clave fija.
func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or _list == null or _hero_info == null:
		return
	if _daily_row >= 0:
		_list.entries[_daily_row]["text"] = _daily_text()
		_list.queue_redraw()
	_refresh_hero()
	_refresh_mode()


func _daily_text() -> String:
	var best: Dictionary = Progress.daily_best_today()
	if best.is_empty():
		return tr("MENU_DAILY")
	# Corto para que quepa en la fila: el tiempo si se ganó, la planta si no.
	if bool(best["victory"]):
		return tr("MENU_DAILY_TIME") % StatsPanel.format_time(float(best["time"]))
	return tr("MENU_DAILY_FLOOR") % int(best["floor"])
