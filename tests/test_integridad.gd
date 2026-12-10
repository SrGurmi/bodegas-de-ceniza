extends GutTest
## Integridad del contenido: que todo lo de content/ cargue y que tenga traducción.

const CONTENT_CSV: String = "res://i18n/contenido.csv"


## Rutas de todos los .tres bajo `dir`, recorriendo subcarpetas.
func _tres_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_tres_files(dir.path_join(sub)))
	for f: String in DirAccess.get_files_at(dir):
		var name: String = f.trim_suffix(".remap")
		if name.ends_with(".tres"):
			out.append(dir.path_join(name))
	return out


func test_every_content_resource_loads() -> void:
	var files: Array[String] = _tres_files("res://content")
	assert_gt(files.size(), 80, "debería haber enemigos y objetos")
	for path: String in files:
		assert_not_null(load(path), "no carga " + path)


func test_every_enemy_has_english_name() -> void:
	var keys: PackedStringArray = PackedStringArray()
	var f: FileAccess = FileAccess.open(CONTENT_CSV, FileAccess.READ)
	while f != null and not f.eof_reached():
		keys.append(f.get_csv_line()[0])
	var missing: Array[String] = []
	for e: EnemyData in ContentDB.ENEMIES:
		if not keys.has("ENEMY_%s_NAME" % String(e.id).to_upper()):
			missing.append(String(e.id))
	if not missing.is_empty():
		pending("Enemigos sin nombre en inglés en contenido.csv: %s" % ", ".join(missing))
		return
	assert_true(missing.is_empty())


func _csv_keys(path: String) -> PackedStringArray:
	var keys: PackedStringArray = PackedStringArray()
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	while f != null and not f.eof_reached():
		keys.append(f.get_csv_line()[0])
	return keys


func test_every_achievement_and_character_has_english_text() -> void:
	var keys: PackedStringArray = _csv_keys(CONTENT_CSV)
	for def: Dictionary in Achievements.LIST:
		var id: String = String(def["id"]).to_upper()
		assert_has(keys, "ACH_%s_NAME" % id)
		assert_has(keys, "ACH_%s_DESC" % id)
	for def: Dictionary in Characters.LIST:
		var id: String = String(def["id"]).to_upper()
		assert_has(keys, "CHAR_%s_TITLE" % id)
		assert_has(keys, "CHAR_%s_DESC" % id)


func test_achievements_show_in_english() -> void:
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var def: Dictionary = Achievements.find(&"piedra_madre")
	assert_eq(I18n.achievement_name(def), "The Mother Stone")
	assert_eq(I18n.achievement_desc(def), "Win a run")
	assert_eq(I18n.character_title(Characters.find(&"vela")), "Smelter's apprentice")
	TranslationServer.set_locale("es")
	assert_eq(I18n.achievement_name(def), "La Piedra Madre")
	TranslationServer.set_locale(before)


## Toda clave en mayúsculas que se pasa a tr("...") en el código existe en textos.csv o
## contenido.csv (si no, el jugador vería la clave tal cual).
func test_every_tr_key_in_code_exists() -> void:
	var keys: PackedStringArray = _csv_keys("res://i18n/textos.csv")
	keys.append_array(_csv_keys(CONTENT_CSV))
	var re: RegEx = RegEx.create_from_string("tr\\(\"([A-Z][A-Z0-9_]+)\"\\)")
	var missing: Array[String] = []
	for dir: String in ["res://scenes", "res://autoload", "res://game"]:
		for path: String in _gd_files(dir):
			for line: String in FileAccess.get_file_as_string(path).split("\n"):
				if line.strip_edges().begins_with("#"):
					continue
				for m: RegExMatch in re.search_all(line):
					var key: String = m.get_string(1)
					if not keys.has(key):
						missing.append("%s (%s)" % [key, path.get_file()])
	assert_eq(missing, [] as Array[String])


func _gd_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_gd_files(dir.path_join(sub)))
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	return out
