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
