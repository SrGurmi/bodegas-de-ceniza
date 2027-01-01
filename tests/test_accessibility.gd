extends GutTest
## Accesibilidad: controles reasignables, traducciones y modo daltonismo.

const TEXTS_CSV: String = "res://i18n/textos.csv"
const CONTENT_CSV: String = "res://i18n/contenido.csv"
const BOSS_SCRIPTS: Array[String] = ["res://scenes/bosses/boss_barrica.gd", "res://scenes/bosses/boss_alambique.gd",
	"res://scenes/bosses/boss_maestro.gd", "res://scenes/bosses/boss_atanor.gd",
	"res://scenes/bosses/boss_barrica_agria.gd", "res://scenes/bosses/boss_alambique_verdete.gd",
	"res://scenes/bosses/boss_maestro_aureo.gd", "res://scenes/bosses/boss_atanor_negro.gd"]

var _locale: String


func before_each() -> void:
	InputBindings.reset_all()
	_locale = TranslationServer.get_locale()


func after_each() -> void:
	InputBindings.reset_all()
	TranslationServer.set_locale(_locale)
	Settings.colorblind = false


## Filas del CSV como {clave: {idioma: texto}}.
func _read_csv(path: String) -> Dictionary:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	assert_not_null(f, "no se puede abrir " + path)
	if f == null:
		return {}
	var header: PackedStringArray = f.get_csv_line()
	var out: Dictionary = {}
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() < 1 or row[0] == "":
			continue
		var entry: Dictionary = {}
		for i: int in range(1, header.size()):
			entry[header[i]] = row[i] if i < row.size() else ""
		assert_false(out.has(row[0]), "clave repetida " + row[0])
		out[row[0]] = entry
	return out


# ---------------------------------------------------------------- traducciones

func test_every_text_key_has_spanish_and_english() -> void:
	var rows: Dictionary = _read_csv(TEXTS_CSV)
	assert_gt(rows.size(), 50)
	for key: String in rows:
		for lang: String in I18n.LANGUAGES:
			assert_ne(str(rows[key].get(lang, "")).strip_edges(), "", "%s sin texto en %s" % [key, lang])


func test_format_placeholders_match_between_languages() -> void:
	var rows: Dictionary = _read_csv(TEXTS_CSV)
	for key: String in rows:
		var es: String = rows[key]["es"]
		var en: String = rows[key]["en"]
		assert_eq(es.count("%s"), en.count("%s"), key + ": %s distintos")
		assert_eq(es.count("%d"), en.count("%d"), key + ": %d distintos")


func test_every_item_and_synergy_has_english_name() -> void:
	var rows: Dictionary = _read_csv(CONTENT_CSV)
	for entry: Dictionary in ItemTable.ITEMS:
		var id: String = String(entry["id"]).to_upper()
		for suffix: String in ["_NAME", "_DESC"]:
			var key: String = "ITEM_" + id + suffix
			assert_true(rows.has(key) and str(rows[key]["en"]).strip_edges() != "", "falta " + key)
	for def: Dictionary in ItemTable.SYNERGIES:
		var skey: String = "SYNERGY_" + String(def["id"]).to_upper()
		assert_true(rows.has(skey), "falta " + skey)
	for n: int in range(1, SpritesWorld.THEMES.size() + 1):
		assert_true(rows.has("FLOOR_NAME_%d" % n), "falta FLOOR_NAME_%d" % n)


func test_every_boss_name_has_english_name() -> void:
	var rows: Dictionary = _read_csv(CONTENT_CSV)
	var re: RegEx = RegEx.create_from_string("boss_name = \"([^\"]+)\"")
	for path: String in BOSS_SCRIPTS:
		var found: RegExMatch = re.search(FileAccess.get_file_as_string(path))
		assert_not_null(found, path)
		if found == null:
			continue
		var key: String = "BOSS_" + found.get_string(1).to_upper().replace(" ", "_")
		assert_true(rows.has(key), "falta " + key)


func test_items_translate_by_id_and_keep_spanish_original() -> void:
	var item: ItemData = ContentDB.item(&"belladona")
	TranslationServer.set_locale("en")
	assert_eq(I18n.item_name(item), "Belladonna")
	assert_eq(I18n.item_description(item), "Poison tears")
	assert_eq(tr("MENU_NEW_GAME"), "New game")
	TranslationServer.set_locale("es")
	assert_eq(I18n.item_name(item), item.display_name)
	assert_eq(tr("MENU_NEW_GAME"), "Nueva partida")


func test_synergy_floor_and_boss_names() -> void:
	TranslationServer.set_locale("en")
	assert_eq(I18n.synergy_name("Vampiro"), "Vampire")
	assert_eq(I18n.floor_name(1), "Pantry")
	assert_eq(I18n.boss_name("Gran Alambique"), "Great Alembic")
	assert_eq(I18n.boss_name("Desconocido"), "Desconocido")
	TranslationServer.set_locale("es")
	assert_eq(I18n.floor_name(1), SpritesWorld.theme(1)["name"])


func test_system_language_is_supported() -> void:
	assert_has(I18n.LANGUAGES, I18n.system_language())


# ---------------------------------------------------------------- controles

func test_assign_key_replaces_only_keyboard_slot() -> void:
	var k: InputEventKey = InputEventKey.new()
	k.physical_keycode = KEY_Q
	InputBindings.assign(&"bomb", k)
	assert_eq((InputBindings.get_event(&"bomb", InputBindings.Slot.KEY) as InputEventKey).physical_keycode, KEY_Q)
	assert_not_null(InputBindings.get_event(&"bomb", InputBindings.Slot.PAD), "el botón del mando se conserva")
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = KEY_Q
	press.pressed = true
	assert_true(press.is_action_pressed(&"bomb"))


func test_conflict_swaps_keys() -> void:
	var old_bomb: InputEvent = InputBindings.get_event(&"bomb", InputBindings.Slot.KEY)
	var use_key: InputEvent = InputBindings.get_event(&"use_item", InputBindings.Slot.KEY)
	var other: StringName = InputBindings.assign(&"bomb", use_key.duplicate())
	assert_eq(other, &"use_item")
	assert_true(InputBindings.same(InputBindings.get_event(&"bomb", InputBindings.Slot.KEY), use_key))
	assert_true(InputBindings.same(InputBindings.get_event(&"use_item", InputBindings.Slot.KEY), old_bomb))


func test_conflict_swaps_pad_buttons() -> void:
	var b: InputEventJoypadButton = InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_X
	var other: StringName = InputBindings.assign(&"bomb", b)
	assert_eq(other, &"use_item")
	assert_eq((InputBindings.get_event(&"use_item", InputBindings.Slot.PAD) as InputEventJoypadButton).button_index, JOY_BUTTON_A)


func test_reset_restores_project_defaults() -> void:
	var k: InputEventKey = InputEventKey.new()
	k.physical_keycode = KEY_P
	InputBindings.assign(&"move_up", k)
	InputBindings.reset_all()
	assert_eq((InputBindings.get_event(&"move_up", InputBindings.Slot.KEY) as InputEventKey).physical_keycode, KEY_W)
	assert_eq(InputBindings.to_dict(), {})


func test_bindings_round_trip_through_text() -> void:
	var k: InputEventKey = InputEventKey.new()
	k.physical_keycode = KEY_J
	InputBindings.assign(&"shoot_left", k)
	var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
	m.axis = JOY_AXIS_TRIGGER_RIGHT
	m.axis_value = 1.0
	InputBindings.assign(&"bomb", m)
	var saved: Dictionary = InputBindings.to_dict()
	assert_eq(saved.size(), 2, "solo se guarda lo que cambia")
	InputBindings.reset_all()
	InputBindings.apply_dict(saved)
	assert_eq((InputBindings.get_event(&"shoot_left", InputBindings.Slot.KEY) as InputEventKey).physical_keycode, KEY_J)
	var pad: InputEventJoypadMotion = InputBindings.get_event(&"bomb", InputBindings.Slot.PAD) as InputEventJoypadMotion
	assert_not_null(pad)
	assert_eq(pad.axis, JOY_AXIS_TRIGGER_RIGHT)


func test_apply_dict_ignores_garbage() -> void:
	InputBindings.apply_dict({"bomb": {"key": "x:zz", "pad": "k:65"}, "nope": 3, "pause": "k:1"})
	assert_not_null(InputBindings.get_event(&"pause", InputBindings.Slot.KEY))
	assert_null(InputBindings.get_event(&"bomb", InputBindings.Slot.KEY), "texto inválido = sin tecla")
	assert_not_null(InputBindings.get_event(&"bomb", InputBindings.Slot.PAD), "una tecla no entra en el hueco del mando")


func test_event_names() -> void:
	TranslationServer.set_locale("es")
	assert_eq(InputBindings.key_name(&"use_item"), "Espacio")
	assert_eq(InputBindings.key_name(&"shoot_up"), "↑")
	assert_eq(InputBindings.pad_name(&"bomb"), "A")
	assert_eq(InputBindings.pad_name(&"move_up"), "Stick izq. ↑")
	assert_eq(InputBindings.keys_text([&"move_up", &"move_left", &"move_down", &"move_right"]), "WASD")
	TranslationServer.set_locale("en")
	assert_eq(InputBindings.both_names(&"use_item"), "Space / X")


func test_every_rebindable_action_exists_with_both_slots() -> void:
	for a: StringName in InputBindings.ACTIONS:
		assert_true(InputMap.has_action(a), String(a))
		assert_not_null(InputBindings.default_event(a, InputBindings.Slot.KEY), String(a) + " sin tecla")
		assert_not_null(InputBindings.default_event(a, InputBindings.Slot.PAD), String(a) + " sin mando")


func test_settings_never_write_during_tests() -> void:
	# En headless Settings no debe tocar el settings.cfg real del jugador.
	assert_true(Settings._testing)
	var before: bool = FileAccess.file_exists(Settings.PATH)
	var before_text: String = FileAccess.get_file_as_string(Settings.PATH) if before else ""
	Settings.take_hint("prueba_%d" % Time.get_ticks_usec())
	Settings.store_bindings()
	assert_eq(FileAccess.file_exists(Settings.PATH), before)
	if before:
		assert_eq(FileAccess.get_file_as_string(Settings.PATH), before_text)


func test_hint_is_shown_only_once() -> void:
	var id: String = "prueba_unica_%d" % Time.get_ticks_usec()
	assert_true(Settings.take_hint(id))
	assert_false(Settings.take_hint(id))


# ---------------------------------------------------------------- daltonismo

func test_colorblind_enemy_shot_differs_in_shape() -> void:
	var round: Image = Art.tex(&"enemy_shot").get_image()
	var marked: Image = Art.tex(&"enemy_shot_marked").get_image()
	assert_ne(round.get_size(), marked.get_size())
	# El rombo tiene contorno claro; la gota normal, oscuro.
	var light: int = 0
	for y: int in marked.get_height():
		for x: int in marked.get_width():
			var c: Color = marked.get_pixel(x, y)
			if c.a > 0.5 and c.get_luminance() > 0.85:
				light += 1
	assert_gt(light, 10)


func test_colorblind_doors_have_emblems() -> void:
	for kind: FloorLayout.RoomKind in [FloorLayout.RoomKind.TREASURE, FloorLayout.RoomKind.SHOP,
			FloorLayout.RoomKind.SECRET, FloorLayout.RoomKind.CHALLENGE]:
		Settings.colorblind = false
		var plain: Image = Art.door(1, kind, "closed").get_image()
		Settings.colorblind = true
		var marked: Image = Art.door(1, kind, "closed").get_image()
		assert_ne(plain.get_data(), marked.get_data(), "puerta %d sin emblema" % kind)
	# Cada tipo con emblema distinto de los demás.
	var seen: Array = []
	for kind: FloorLayout.RoomKind in [FloorLayout.RoomKind.TREASURE, FloorLayout.RoomKind.SHOP,
			FloorLayout.RoomKind.SECRET, FloorLayout.RoomKind.CHALLENGE]:
		var img: Image = SpritesWorld.door(SpritesWorld.theme(1), Color.GRAY, "closed", kind, true).img
		var top: Image = img.get_region(Rect2i(24, 0, 16, 11))
		assert_false(seen.has(top.get_data()))
		seen.append(top.get_data())


func test_colorblind_pickups_get_outline() -> void:
	for id: StringName in [&"pickup_coin", &"pickup_key", &"heart_full", &"pickup_bomb"]:
		var base: Texture2D = Art.tex(id)
		var marked: Texture2D = Art.marked(id)
		assert_eq(marked.get_size(), base.get_size() + Vector2(2, 2))
	var locked: Image = Art.tex(&"pickup_chest_locked_padlock").get_image()
	var plain: Image = Art.tex(&"pickup_chest_locked").get_image()
	assert_ne(locked.get_data(), plain.get_data())


# ---------------------------------------------------------------- legibilidad

func test_reduced_flashes_are_dim_and_not_additive() -> void:
	Fx.reduce_flashes = true
	var before: int = Fx.get_child_count()
	Fx.flash(Vector2.ZERO, Color(1, 1, 1, 1), 100.0)
	var s: Sprite2D = Fx.get_child(Fx.get_child_count() - 1) as Sprite2D
	assert_eq(Fx.get_child_count(), before + 1)
	assert_null(s.material)
	assert_lt(s.modulate.a, 0.5)
	s.free()
	Fx.reduce_flashes = Settings.reduce_flashes


func test_hud_shows_first_time_hints_with_real_keys() -> void:
	var hud: Control = (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	add_child_autofree(hud)
	TranslationServer.set_locale("es")
	Settings.hints_seen.erase("bomb")
	Settings.hints_seen.erase("active")
	var k: InputEventKey = InputEventKey.new()
	k.physical_keycode = KEY_Q
	InputBindings.assign(&"bomb", k)
	Events.pickup_collected.emit(&"bomb", 1)
	var hint: Label = hud.get("_hint")
	assert_string_contains(hint.text, "Q / A")
	hint.text = ""
	Events.pickup_collected.emit(&"bomb", 1)
	assert_eq(hint.text, "", "solo la primera vez")
	Events.item_collected.emit(ContentDB.item(&"frasco_de_fuego"))
	assert_string_contains(hint.text, "Espacio")
	Settings.hints_seen.erase("bomb")
	Settings.hints_seen.erase("active")


func test_hud_text_scale_doubles_small_text() -> void:
	var hud: Control = (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	add_child_autofree(hud)
	var desc: Label = hud.get_node("ItemDesc")
	var title: Label = hud.get_node("ItemTitle")
	Settings.hud_text_scale = 2
	hud.call("_apply_text_scale")
	assert_eq(desc.get_theme_font_size(&"font_size"), 16)
	assert_eq(title.get_theme_font_size(&"font_size"), 24)
	Settings.hud_text_scale = 1
	hud.call("_apply_text_scale")
	assert_eq(desc.get_theme_font_size(&"font_size"), 8)
	assert_eq(title.get_theme_font_size(&"font_size"), 16)


func test_game_over_texts_follow_language_and_bindings() -> void:
	var go: Control = (load("res://scenes/ui/game_over.tscn") as PackedScene).instantiate()
	add_child_autofree(go)
	TranslationServer.set_locale("en")
	go.call("show_summary", false)
	assert_eq((go.get("_title") as Label).text, "Nix has fallen")
	assert_string_contains((go.get("_summary") as Label).text, "Pantry")
	assert_string_contains((go.get("_hint") as Label).text, "Hold R")
	go.call("show_summary", true)
	assert_string_contains((go.get("_title") as Label).text, "Mother Stone")
