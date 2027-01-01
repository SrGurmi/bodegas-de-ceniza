extends Control
## Marcador sobre el muro superior: corazones, consumibles con iconos, aviso de planta,
## ayudas de primera vez e información de depuración. Se dibuja con `_draw`.
## El texto crece con Settings.hud_text_scale.

const HEART_STEP: int = 17
const HEARTS_PER_ROW: int = 6
const HEARTS_ORIGIN: Vector2 = Vector2(58, 14)
const ITEMS_ORIGIN: Vector2 = Vector2(14, 52)
## Frascos de reactivo, debajo de los consumibles (uno o dos huecos).
const REAGENTS_ORIGIN: Vector2 = Vector2(12, 106)
const OUTLINE: Color = Color("140e1a")

var _halves: int = 6
var _max_halves: int = 6
var _coins: int = 0
var _bombs: int = 0
var _keys: int = 0
var _last_key_notice_ms: int = -100000
var _debug: bool = false
## Destello de un contador al cambiar (por índice: monedas, bombas, llaves).
var _pulse: Array[float] = [0.0, 0.0, 0.0]
var _heart_pulse: float = 0.0

var _boss_name: String = ""
var _boss_hp: float = 0.0
var _boss_max: float = 1.0
var _boss_shown: float = 0.0
var _boss_visible: bool = false
var _active: ItemData
var _charge: int = 0
var _charge_flash: float = 0.0

@onready var debug_label: Label = $DebugLabel
@onready var banner: Label = $Banner
@onready var item_title: Label = $ItemTitle
@onready var item_desc: Label = $ItemDesc
var _item_tween: Tween
## Ayuda breve la primera vez que se recoge un objeto activo o una bomba.
var _hint: Label
var _hint_tween: Tween
## Tamaños de letra originales de la escena (para escalar con la opción de texto).
var _base_sizes: Dictionary = {}


func _ready() -> void:
	Events.player_health_changed.connect(_on_health)
	Events.player_inventory_changed.connect(_on_inventory)
	Events.debug_toggled.connect(_on_debug)
	Events.floor_generated.connect(_on_floor)
	Events.active_item_changed.connect(_on_active)
	Events.item_collected.connect(_on_item)
	Events.synergy_activated.connect(_on_synergy)
	Events.boss_spawned.connect(_on_boss_spawned)
	Events.boss_health_changed.connect(func(cur: float, mx: float) -> void:
		_boss_hp = cur
		_boss_max = mx
		queue_redraw())
	Events.boss_defeated.connect(func() -> void:
		var tw: Tween = create_tween()
		tw.tween_interval(1.0)
		tw.tween_callback(func() -> void:
			_boss_visible = false
			queue_redraw()))
	debug_label.visible = false
	banner.modulate.a = 0.0
	item_title.modulate.a = 0.0
	item_desc.modulate.a = 0.0
	_active = Game.active_item
	_charge = Game.active_charge
	Events.pickup_collected.connect(_on_pickup)
	Events.reagents_changed.connect(queue_redraw)
	Events.player_stats_changed.connect(func(_s: PlayerStats) -> void: queue_redraw())
	Events.reagent_used.connect(_on_reagent_used)
	Events.key_needed.connect(_on_key_needed)
	Events.locked_door_seen.connect(_on_locked_door_seen)
	_hint = Label.new()
	_hint.position = Vector2(80, 290)
	_hint.size = Vector2(480, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", Color("7ee08a"))
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.add_theme_constant_override("line_spacing", 4)
	_hint.modulate.a = 0.0
	add_child(_hint)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l: Label in [banner, item_title, item_desc, debug_label, _hint]:
		_base_sizes[l] = [l.get_theme_font_size(&"font_size"), Rect2(l.position, l.size)]
	Settings.changed.connect(_apply_text_scale)
	_apply_text_scale()
	TouchInput.changed.connect(_maybe_touch_hint)
	Settings.changed.connect(_maybe_touch_hint)
	_maybe_touch_hint()


## Aplica el tamaño de texto elegido: el texto pequeño se dobla y el grande sube a 24 px
## (múltiplos de 8, la fuente es de píxel). En grande los carteles ocupan todo el ancho.
func _apply_text_scale() -> void:
	var large: bool = Settings.hud_text_scale > 1
	for l: Label in _base_sizes:
		var base: int = _base_sizes[l][0]
		var rect: Rect2 = _base_sizes[l][1]
		l.add_theme_font_size_override(&"font_size", (base * 2 if base <= 8 else base + 8) if large else base)
		if l == debug_label:
			continue
		l.position = Vector2(0.0, rect.position.y) if large else rect.position
		l.size = Vector2(640.0, rect.size.y) if large else rect.size
	if large:
		banner.position.y -= 8.0
		item_title.position.y -= 14.0
		item_desc.position.y -= 4.0
		_hint.position.x = 10.0
		_hint.size.x = 620.0
	queue_redraw()


func _text_size() -> int:
	return 8 * Settings.hud_text_scale


func _on_health(current: int, max_halves: int) -> void:
	if current < _halves:
		_heart_pulse = 1.0
	_halves = current
	_max_halves = max_halves
	queue_redraw()


func _on_inventory(coins: int, bombs: int, keys: int) -> void:
	if coins != _coins:
		_pulse[0] = 1.0
	if bombs != _bombs:
		_pulse[1] = 1.0
	if keys != _keys:
		_pulse[2] = 1.0
	_coins = coins
	_bombs = bombs
	_keys = keys
	queue_redraw()


func _on_active(item: Resource, charge: int) -> void:
	var it: ItemData = item as ItemData
	if it != null and charge >= it.charge and _charge < it.charge:
		_charge_flash = 1.0
		Audio.play(&"menu_select", -10.0, 1.4)
	_active = it
	_charge = charge
	queue_redraw()


func _on_item(item: Resource) -> void:
	var it: ItemData = item as ItemData
	if it == null:
		return
	_show_item_banner(I18n.item_name(it), I18n.item_description(it), Color("fff1c8"))
	if it.active and Settings.take_hint("active"):
		_show_hint(TouchInput.side_text("HINT_ACTIVE_TOUCH") if TouchInput.visible_now() else tr("HINT_ACTIVE") % InputBindings.both_names(&"use_item"))


func _on_pickup(kind: StringName, _amount: int) -> void:
	if kind == &"bomb" and Settings.take_hint("bomb"):
		_show_hint(TouchInput.side_text("HINT_BOMB_TOUCH") if TouchInput.visible_now() else tr("HINT_BOMB") % InputBindings.both_names(&"bomb"))
	elif kind == &"reagent" and Settings.take_hint("reagent"):
		_show_hint(tr("HINT_REAGENT_TOUCH") if TouchInput.visible_now() else tr("HINT_REAGENT") % InputBindings.both_names(&"use_consumable"))
	elif kind == &"key" and Settings.take_hint("key"):
		_show_hint(tr("HINT_KEY"))


## La primera vez que aparece una puerta con candado, cómo se usan las llaves.
func _on_locked_door_seen() -> void:
	if Settings.take_hint("key"):
		_show_hint(tr("HINT_KEY"))


## Puerta o cofre con candado sin llaves: aviso flotante (como mucho uno por segundo) y, la
## primera vez, la ayuda de las llaves.
func _on_key_needed(pos: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_key_notice_ms < 1000:
		return
	_last_key_notice_ms = now
	Audio.play(&"menu_move", -6.0, 0.5)
	Fx.float_text(pos + Vector2(0, -44), tr("FLOAT_NEED_KEY"), Color("f0c548"))
	if Settings.take_hint("key"):
		_show_hint(tr("HINT_KEY"))


## La primera vez que se ven los controles táctiles, cómo mover y disparar.
func _maybe_touch_hint() -> void:
	if TouchInput.visible_now() and Settings.take_hint("touch"):
		_show_hint(TouchInput.side_text("HINT_TOUCH"))


## Muestra una ayuda unos segundos debajo del cartel del objeto.
func _show_hint(text: String) -> void:
	_hint.text = text
	if _hint_tween != null:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint.modulate.a = 0.0
	_hint_tween.tween_property(_hint, "modulate:a", 1.0, 0.3)
	_hint_tween.tween_interval(5.0)
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.6)


## Al beber un reactivo se descubre qué era: su nombre y lo que hace.
func _on_reagent_used(id: StringName) -> void:
	var col: Color = Color("e07080") if Reagents.is_bad(id) else Reagents.look_color(Game.reagent_look(id)).lerp(Color.WHITE, 0.4)
	_show_item_banner(Reagents.display_name(id), Reagents.effect_text(id), col)


func _on_boss_spawned(boss_name: String, max_hp: float) -> void:
	_boss_name = I18n.boss_name(boss_name)
	_boss_hp = max_hp
	_boss_max = max_hp
	_boss_shown = max_hp
	_boss_visible = true
	banner.text = _boss_name
	var tw: Tween = create_tween()
	banner.modulate.a = 0.0
	tw.tween_property(banner, "modulate:a", 1.0, 0.3)
	tw.tween_interval(1.2)
	tw.tween_property(banner, "modulate:a", 0.0, 0.5)


func _on_synergy(synergy_name: String) -> void:
	_show_item_banner(tr("HUD_SYNERGY"), I18n.synergy_name(synergy_name), Color("7ee08a"))


func _show_item_banner(title: String, desc: String, color: Color) -> void:
	item_title.text = title
	item_desc.text = desc
	item_title.add_theme_color_override("font_color", color)
	if _item_tween != null:
		_item_tween.kill()
	_item_tween = create_tween()
	item_title.modulate.a = 0.0
	item_desc.modulate.a = 0.0
	_item_tween.tween_property(item_title, "modulate:a", 1.0, 0.25)
	_item_tween.parallel().tween_property(item_desc, "modulate:a", 1.0, 0.25)
	_item_tween.tween_interval(2.2)
	_item_tween.tween_property(item_title, "modulate:a", 0.0, 0.5)
	_item_tween.parallel().tween_property(item_desc, "modulate:a", 0.0, 0.5)


func _on_debug(enabled: bool) -> void:
	_debug = enabled
	debug_label.visible = enabled


## Cartel con el nombre de la planta al empezarla.
func _on_floor(_layout: FloorLayout) -> void:
	banner.text = tr("HUD_FLOOR") % [Game.floor_number, I18n.floor_name(Game.floor_number)]
	var tw: Tween = create_tween()
	banner.modulate.a = 0.0
	tw.tween_property(banner, "modulate:a", 1.0, 0.4)
	tw.tween_interval(1.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.6)


func _process(delta: float) -> void:
	var any: bool = _heart_pulse > 0.0 or _charge_flash > 0.0 or (_boss_visible and _boss_shown > _boss_hp)
	_boss_shown = move_toward(_boss_shown, _boss_hp, _boss_max * delta * 0.6)
	_charge_flash = move_toward(_charge_flash, 0.0, delta * 2.0)
	_heart_pulse = move_toward(_heart_pulse, 0.0, delta * 3.0)
	for i: int in 3:
		if _pulse[i] > 0.0:
			any = true
		_pulse[i] = move_toward(_pulse[i], 0.0, delta * 4.0)
	if any:
		queue_redraw()
	debug_label.visible = _debug or Settings.show_fps
	if not _debug and Settings.show_fps:
		debug_label.text = "FPS %d" % Engine.get_frames_per_second()
	if _debug:
		debug_label.text = "FPS %d  semilla %s  planta %d  dios %s" % [
			Engine.get_frames_per_second(), Game.seed_to_text(), Game.floor_number, "sí" if Game.god_mode else "no"]


func _draw() -> void:
	_draw_boss_bar()
	_draw_active()
	_draw_hearts()
	_draw_counter(0, &"hud_coin", _coins)
	_draw_counter(1, &"hud_bomb", _bombs)
	_draw_counter(2, &"hud_key", _keys)
	_draw_reagents()


## Barra de vida del jefe sobre el muro inferior (con daño reciente en blanco).
func _draw_boss_bar() -> void:
	if not _boss_visible:
		return
	var font: Font = get_theme_default_font()
	var bar: Rect2 = Rect2(160, 330, 320, 10)
	draw_rect(bar.grow(2), OUTLINE)
	draw_rect(bar.grow(1), Color("5e5a74"))
	draw_rect(bar, Color("2a1420"))
	var frac: float = clampf(_boss_hp / _boss_max, 0.0, 1.0)
	var trail: float = clampf(_boss_shown / _boss_max, 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * trail, bar.size.y)), Color("f4ecdf"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Color("c0303f"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, 2)), Color("ff7080"))
	# Marca de la segunda fase
	draw_rect(Rect2(bar.position + Vector2(bar.size.x * 0.5, 0), Vector2(1, bar.size.y)), Color(0, 0, 0, 0.6))
	var fs: int = _text_size()
	var w: float = font.get_string_size(_boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos: Vector2 = Vector2(320 - w * 0.5, 324)
	draw_string_outline(font, pos, _boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, OUTLINE)
	draw_string(font, pos, _boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f0c548"))


## Casilla del objeto activo con barra de carga segmentada.
func _draw_active() -> void:
	if _active == null:
		return
	var box: Rect2 = Rect2(12, 12, 30, 30)
	draw_rect(box, OUTLINE)
	draw_rect(box.grow(-1), Color(0.18, 0.14, 0.24, 0.85))
	var icon: Texture2D = Art.item_icon(_active)
	var ready: bool = _charge >= _active.charge
	var bob: float = sin(Time.get_ticks_msec() * 0.006) * 1.0 if ready else 0.0
	draw_texture(icon, box.position + Vector2(2, 2 + bob), Color.WHITE if ready else Color(0.6, 0.6, 0.65))
	var bar: Rect2 = Rect2(44, 12, 5, 30)
	draw_rect(bar, OUTLINE)
	var segs: int = maxi(1, _active.charge)
	var inner_h: float = (bar.size.y - 2.0) / segs
	for i: int in segs:
		var r: Rect2 = Rect2(bar.position.x + 1, bar.end.y - 1 - (i + 1) * inner_h + 1, 3, inner_h - 1)
		var filled: bool = i < _charge
		var col: Color = Color("7ee08a") if filled else Color("2a2333")
		if ready:
			var glow: float = _charge_flash * 0.8 + (sin(Time.get_ticks_msec() * 0.01) * 0.5 + 0.5) * 0.25
			col = col.lerp(Color.WHITE, glow * (0.3 if Settings.reduce_flashes else 1.0))
		draw_rect(r, col)
	if ready:
		queue_redraw()


## Huecos de reactivo: el frasco con el color de esta partida (o una silueta tenue si está
## vacío, para que se sepa que existe) y la tecla para beberlo.
func _draw_reagents() -> void:
	var cap: int = Game.reagent_capacity()
	for i: int in cap:
		var box: Rect2 = Rect2(REAGENTS_ORIGIN + Vector2(i * 22, 0), Vector2(20, 24))
		draw_rect(box, Color(OUTLINE, 0.7))
		draw_rect(box.grow(-1), Color(0.18, 0.14, 0.24, 0.6))
		if i < Game.reagents.size():
			var id: StringName = Game.reagents[i]
			var tex: Texture2D = Art.reagent_icon(Game.reagent_look(id))
			draw_texture(tex, box.position + Vector2(2, 2), Color.WHITE if i == 0 else Color(0.75, 0.75, 0.8))
		else:
			draw_texture(Art.tex(&"hud_reagent"), box.position + Vector2(2, 2), Color(1, 1, 1, 0.18))
	if not Game.reagents.is_empty() and not TouchInput.visible_now():
		var font: Font = get_theme_default_font()
		var key: String = InputBindings.key_name(&"use_consumable")
		var fs: int = _text_size()
		var kpos: Vector2 = REAGENTS_ORIGIN + Vector2(6, 34 + (fs - 8) * 0.5)
		draw_string_outline(font, kpos, key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, OUTLINE)
		draw_string(font, kpos, key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("c8bce0"))


func _draw_hearts() -> void:
	var full: Texture2D = Art.tex(&"hud_heart_full")
	var half: Texture2D = Art.tex(&"hud_heart_half")
	var empty: Texture2D = Art.tex(&"hud_heart_empty")
	@warning_ignore("integer_division")
	var hearts: int = (_max_halves + 1) / 2
	# El último corazón lleno late cuando queda poca vida.
	var low: bool = _halves <= 2
	var beat: float = (sin(Time.get_ticks_msec() * 0.012) * 0.5 + 0.5) if low else 0.0
	for i: int in hearts:
		@warning_ignore("integer_division")
		var pos: Vector2 = HEARTS_ORIGIN + Vector2((i % HEARTS_PER_ROW) * HEART_STEP, (i / HEARTS_PER_ROW) * 15)
		var remaining: int = _halves - i * 2
		var tex: Texture2D = empty
		if remaining >= 2:
			tex = full
		elif remaining == 1:
			tex = half
		var shake: Vector2 = Vector2(randf_range(-1, 1), 0) * _heart_pulse
		var scale_up: float = 1.0
		if low and remaining > 0 and remaining <= 2:
			scale_up = 1.0 + beat * 0.15
		var size: Vector2 = tex.get_size() * scale_up
		draw_texture_rect(tex, Rect2(pos + shake - (size - tex.get_size()) * 0.5, size), false)
	if low:
		queue_redraw()


func _draw_counter(index: int, icon: StringName, value: int) -> void:
	var font: Font = get_theme_default_font()
	var pos: Vector2 = ITEMS_ORIGIN + Vector2(0, index * 18)
	var tex: Texture2D = Art.tex(icon)
	var bump: float = _pulse[index] * 3.0
	draw_texture(tex, pos - Vector2(0, bump))
	var text: String = "%02d" % value
	var fs: int = _text_size()
	var tpos: Vector2 = pos + Vector2(17, 11 + (fs - 8) * 0.5)
	draw_string_outline(font, tpos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, OUTLINE)
	var col: Color = Color.WHITE.lerp(Color("ffe080"), _pulse[index])
	draw_string(font, tpos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
