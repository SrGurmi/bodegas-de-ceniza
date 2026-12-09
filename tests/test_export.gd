extends GutTest
## Presets de exportación de escritorio y Web: versión, nombres de fichero y filtros.
## tools/exportar.sh y el workflow de release dependen de estos nombres.

const PRESETS_PATH: String = "res://export_presets.cfg"
const DESKTOP: Array[String] = ["Windows", "Linux", "macOS", "Web"]
## Builds extra que tools/exportar.sh solo hace con ARM64=1.
const ARM64: Array[String] = ["Windows arm64", "Linux arm64"]

var _cfg: ConfigFile


func before_all() -> void:
	_cfg = ConfigFile.new()
	assert_eq(_cfg.load(PRESETS_PATH), OK, "no se puede leer " + PRESETS_PATH)


## Sección "preset.N" del preset con ese nombre, o "" si no existe.
func _section(preset_name: String) -> String:
	for section: String in _cfg.get_sections():
		if section.count(".") == 1 and _cfg.get_value(section, "name", "") == preset_name:
			return section
	return ""


func test_estan_los_presets() -> void:
	for preset_name: String in DESKTOP + ARM64:
		assert_ne(_section(preset_name), "", "falta el preset " + preset_name)


func test_version_igual_que_el_proyecto() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version")
	var mac: String = _section("macOS") + ".options"
	assert_eq(_cfg.get_value(mac, "application/version", ""), version)
	assert_eq(_cfg.get_value(mac, "application/short_version", ""), ".".join(version.split(".").slice(0, 2)))
	var win: String = _section("Windows") + ".options"
	assert_eq(_cfg.get_value(win, "application/file_version", ""), version + ".0")
	assert_eq(_cfg.get_value(win, "application/product_version", ""), version + ".0")


func test_ejecutables_sin_espacios() -> void:
	for preset_name: String in ["Windows", "Linux"] + ARM64:
		var path: String = _cfg.get_value(_section(preset_name), "export_path", "")
		assert_true(path.get_file().begins_with("BodegasDeCeniza."), preset_name + ": " + path)
		assert_false(" " in path, preset_name + ": " + path)


func test_arquitectura_e_icono() -> void:
	for preset_name: String in ["Windows", "Linux"]:
		var opts: String = _section(preset_name) + ".options"
		assert_eq(_cfg.get_value(opts, "binary_format/architecture", ""), "x86_64", preset_name)
	for preset_name: String in ARM64:
		var opts: String = _section(preset_name) + ".options"
		assert_eq(_cfg.get_value(opts, "binary_format/architecture", ""), "arm64", preset_name)
	for preset_name: String in ["Windows", "macOS", "Windows arm64"]:
		var icon: String = _cfg.get_value(_section(preset_name) + ".options", "application/icon", "")
		assert_true(ResourceLoader.exists(icon), preset_name + ": icono " + icon)


func test_no_se_exportan_tests_ni_herramientas() -> void:
	for preset_name: String in DESKTOP + ARM64:
		var filtro: String = _cfg.get_value(_section(preset_name), "exclude_filter", "")
		for carpeta: String in ["tests/*", "tools/*", "addons/gut/*"]:
			assert_true(carpeta in filtro, preset_name + " exporta " + carpeta)


## GitHub Pages no deja poner COOP/COEP: la build Web tiene que ir sin hilos (web_nothreads).
func test_web_sin_hilos() -> void:
	var opts: String = _section("Web") + ".options"
	assert_eq(_cfg.get_value(opts, "variant/thread_support", true), false)
	assert_eq(_cfg.get_value(_section("Web"), "export_path", ""), "export/web/index.html")
