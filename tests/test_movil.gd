extends GutTest
## Export a móvil (iOS y Android): presets, iconos y orientación.

const PRESETS: String = "res://export_presets.cfg"
const IconTool: GDScript = preload("res://tools/iconos_movil.gd")


## Devuelve la sección "preset.N" del preset con ese nombre, o "" si no existe.
func _preset_section(cfg: ConfigFile, preset_name: String) -> String:
	for section: String in cfg.get_sections():
		if not section.ends_with(".options") and cfg.get_value(section, "name", "") == preset_name:
			return section
	return ""


func _ios_preset() -> Array:
	return _preset("iOS")


func _preset(preset_name: String) -> Array:
	var cfg: ConfigFile = ConfigFile.new()
	assert_eq(cfg.load(PRESETS), OK)
	var section: String = _preset_section(cfg, preset_name)
	assert_ne(section, "", "falta el preset " + preset_name)
	return [cfg, section]


func test_ios_preset_identity() -> void:
	var p: Array = _ios_preset()
	var cfg: ConfigFile = p[0]
	var opts: String = String(p[1]) + ".options"
	assert_eq(cfg.get_value(p[1], "platform"), "iOS")
	assert_eq(cfg.get_value(opts, "application/bundle_identifier"),
		cfg.get_value(_preset_section(cfg, "macOS") + ".options", "application/bundle_identifier"),
		"mismo bundle id que macOS")
	assert_eq(cfg.get_value(opts, "application/short_version"), "0.2.0")
	# El Team ID se pone en local (Xcode o el editor), nunca en el repositorio.
	assert_eq(cfg.get_value(opts, "application/app_store_team_id"), "")
	assert_true(cfg.get_value(opts, "storyboard/use_custom_bg_color"))
	# La exportación nunca va dentro del proyecto.
	assert_true(String(cfg.get_value(p[1], "export_path")).begins_with("../"))


func test_ios_icons_exist_and_match_size() -> void:
	var p: Array = _ios_preset()
	var cfg: ConfigFile = p[0]
	var opts: String = String(p[1]) + ".options"
	var count: int = 0
	for key: String in cfg.get_section_keys(opts):
		if not key.begins_with("icons/"):
			continue
		var path: String = str(cfg.get_value(opts, key))
		if path == "":
			continue
		count += 1
		var img: Image = Image.load_from_file(path)
		assert_not_null(img, "no se puede cargar " + path)
		if img == null:
			continue
		# "icons/iphone_120x120" -> 120; los de 1024 no llevan tamaño repetido en el nombre.
		var side: int = int(key.get_slice("x", key.get_slice_count("x") - 1)) if key.contains("x") else 1024
		assert_eq(img.get_size(), Vector2i(side, side), key)
		# Las variantes oscura y tintada sí llevan fondo transparente (lo pone el sistema).
		if not key.ends_with("_dark") and not key.ends_with("_tinted"):
			assert_false(img.detect_alpha() != Image.ALPHA_NONE, key + " no debe tener transparencia")
	assert_gt(count, 10, "el preset debe dar iconos de todos los tamaños")


func test_icon_tool_renders_opaque_square() -> void:
	var svg: PackedByteArray = FileAccess.get_file_as_bytes("res://icon.svg")
	for side: int in [40, 180, 1024]:
		var img: Image = IconTool.icon_image(svg, side)
		assert_eq(img.get_size(), Vector2i(side, side))
		assert_false(img.detect_alpha() != Image.ALPHA_NONE)


func test_landscape_only() -> void:
	# 4 = SCREEN_SENSOR_LANDSCAPE: horizontal en los dos sentidos, nunca vertical.
	assert_eq(int(ProjectSettings.get_setting("display/window/handheld/orientation")), 4)
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile"), "gl_compatibility")


func test_mobile_lighter_effects() -> void:
	assert_eq(Fx.scaled_amount(10, 0.5), 5)
	assert_eq(Fx.scaled_amount(1, 0.5), 1, "nunca menos de una partícula")
	assert_eq(Fx.scaled_amount(7, 1.0), 7)
	# Las pruebas corren en escritorio: ahí nada cambia.
	assert_false(OS.has_feature("mobile"))
	assert_eq(Fx.amount_scale, 1.0)
	assert_eq(Fx.max_stains, Fx.MAX_STAINS)
	assert_false(ProjectSettings.get_setting("display/window/ios/allow_high_refresh_rate"), "60 Hz en iPhone")


func test_ios_declares_no_encryption() -> void:
	var p: Array = _ios_preset()
	var cfg: ConfigFile = p[0]
	var plist: String = str(cfg.get_value(String(p[1]) + ".options", "application/additional_plist_content"))
	assert_string_contains(plist, "<key>ITSAppUsesNonExemptEncryption</key><false/>")


func test_android_preset() -> void:
	var p: Array = _preset("Android")
	var cfg: ConfigFile = p[0]
	var opts: String = String(p[1]) + ".options"
	assert_eq(cfg.get_value(p[1], "platform"), "Android")
	assert_eq(cfg.get_value(opts, "package/unique_name"), "com.aguzman.bodegasdeceniza")
	assert_eq(cfg.get_value(opts, "version/name"), "0.2.0")
	assert_gt(int(cfg.get_value(opts, "version/code")), 1)
	assert_true(cfg.get_value(opts, "architectures/arm64-v8a"))
	assert_true(String(cfg.get_value(p[1], "export_path")).begins_with("../"))
	var expected: Dictionary = {"launcher_icons/main_192x192": 192, "launcher_icons/adaptive_foreground_432x432": 432,
		"launcher_icons/adaptive_background_432x432": 432, "launcher_icons/adaptive_monochrome_432x432": 432}
	for key: String in expected:
		var img: Image = Image.load_from_file(str(cfg.get_value(opts, key)))
		assert_not_null(img, key)
		if img != null:
			assert_eq(img.get_width(), int(expected[key]), key)


func test_adaptive_icon_layers() -> void:
	var svg: PackedByteArray = FileAccess.get_file_as_bytes("res://icon.svg")
	var fg: Image = IconTool.adaptive_foreground(svg)
	assert_eq(fg.get_size(), Vector2i(432, 432))
	# Fuera de la zona segura (288 px centrados) el frente es transparente; en el centro hay dibujo.
	assert_eq(fg.get_pixel(10, 10).a, 0.0)
	assert_eq(fg.get_pixel(71, 216).a, 0.0)
	assert_eq(fg.get_pixel(216, 216).a, 1.0)
	var bg: Image = IconTool.adaptive_background(svg)
	assert_true(bg.get_pixel(0, 0).is_equal_approx(Color("1a1420")))
	assert_eq(bg.detect_alpha(), Image.ALPHA_NONE)
	var mono: Image = IconTool.monochrome(fg)
	assert_eq(mono.get_pixel(10, 10).a, 0.0)
	assert_eq(mono.get_pixel(216, 216), Color.WHITE)


func test_progress_saved_when_app_goes_to_background() -> void:
	var tmp: String = OS.get_temp_dir().path_join("bdc_movil_test_%d.cfg" % randi())
	Progress.reset()
	Progress.path = tmp
	Progress.data.on_run_started(false)
	Progress.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(FileAccess.file_exists(tmp), "se guarda al pasar a segundo plano")
	Progress.reset()
	Progress.path = Progress.PATH
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)


func test_pause_menu_opens_on_focus_out_only_on_mobile() -> void:
	var pm: PauseMenu = PauseMenu.new()
	add_child_autofree(pm)
	assert_true(pm.pauses_on_focus_out(true))
	assert_false(pm.pauses_on_focus_out(false))
	# En escritorio (estas pruebas) perder el foco no pausa.
	pm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_false(pm.visible)
	assert_false(get_tree().paused)
	# Ya abierta (o con el árbol en pausa por otra pantalla) no se vuelve a abrir.
	pm.open()
	assert_false(pm.pauses_on_focus_out(true))
	pm.resume()
	assert_false(get_tree().paused)


func test_ios_privacy_manifest_reasons() -> void:
	# Bits de Godot 4.7 por API (comprobado en el PrivacyInfo.xcprivacy exportado):
	# fechas de fichero 2 = C617.1 (ficheros del propio contenedor), arranque 1 = 35F9.1 (medir
	# tiempo), disco 1 = E174.1 (comprobar espacio antes de escribir). Sin rastreo.
	var p: Array = _ios_preset()
	var cfg: ConfigFile = p[0]
	var opts: String = String(p[1]) + ".options"
	assert_eq(int(cfg.get_value(opts, "privacy/file_timestamp_access_reasons")), 2)
	assert_eq(int(cfg.get_value(opts, "privacy/system_boot_time_access_reasons")), 1)
	assert_eq(int(cfg.get_value(opts, "privacy/disk_space_access_reasons")), 1)
	assert_false(cfg.get_value(opts, "privacy/tracking_enabled"))


func test_app_name_localized() -> void:
	# iOS: el export escribe es.lproj con este nombre y en.lproj (idioma base) con config/name.
	# La marca no se traduce: el nombre bajo el icono coincide con el de la tienda.
	var names: Dictionary = ProjectSettings.get_setting("application/config/name_localized")
	assert_eq(names.get("es", ""), ProjectSettings.get_setting("application/config/name"))
	assert_false(names.has("en"), "Godot 4.7 la ignora en iOS y renombraría la ventana en escritorio")


func test_ios_dark_and_tinted_icons() -> void:
	var svg: PackedByteArray = FileAccess.get_file_as_bytes("res://icon.svg")
	var dark: Image = IconTool.ios_dark(svg)
	assert_eq(dark.get_size(), Vector2i(1024, 1024))
	# Sin el fondo del icono: la esquina es transparente y el frasco sigue en su sitio.
	assert_eq(dark.get_pixel(4, 4).a, 0.0)
	var light: Image = IconTool.icon_image(svg, 1024)
	assert_true(dark.get_pixel(512, 700).is_equal_approx(light.get_pixel(512, 700)), "mismo dibujo que el icono normal")
	var tinted: Image = IconTool.ios_tinted(dark)
	var c: Color = tinted.get_pixel(512, 700)
	assert_eq(c.a, 1.0)
	assert_true(is_equal_approx(c.r, c.g) and is_equal_approx(c.g, c.b), "la tintada es gris")
	assert_eq(tinted.get_pixel(4, 4).a, 0.0)
