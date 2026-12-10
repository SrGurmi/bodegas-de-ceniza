extends GutTest
## Galería de objetos descubiertos: se apuntan al recogerlos, se guardan y el panel sabe qué
## mostrar de cada uno.


func test_item_found_in_run_is_discovered_once() -> void:
	var d: ProgressData = ProgressData.new()
	d.on_run_started(false)
	d.on_item_found(&"ojo_de_triton")
	d.on_item_found(&"ojo_de_triton")
	assert_eq(d.discovered, [&"ojo_de_triton"] as Array[StringName])
	d.on_run_ended(false, 1, 10.0)
	d.on_run_started(false)
	d.on_item_found(&"ojo_de_triton")
	assert_eq(d.discovered.size(), 1, "en otra partida no se repite")


func test_discovered_items_survive_save_and_load() -> void:
	var d: ProgressData = ProgressData.new()
	d.discover(&"ojo_de_triton")
	d.discover(&"raiz_de_mandragora")
	var loaded: ProgressData = ProgressData.new()
	loaded.from_config(d.to_config())
	assert_eq(loaded.discovered, [&"ojo_de_triton", &"raiz_de_mandragora"] as Array[StringName])


func test_old_save_without_gallery_loads_empty() -> void:
	var loaded: ProgressData = ProgressData.new()
	loaded.from_config(ConfigFile.new())
	assert_eq(loaded.discovered.size(), 0)


func test_item_state_known_locked_unknown() -> void:
	var d: ProgressData = ProgressData.new()
	var free_item: ItemData = ContentDB.item(&"ojo_de_triton")
	var locked_item: ItemData = ContentDB.item(&"lentes_gemelas")
	assert_eq(GalleryPanel.item_state(free_item, d), "unknown")
	assert_eq(GalleryPanel.item_state(locked_item, d), "locked")
	d.unlock(Unlocks.ITEMS[&"lentes_gemelas"])
	assert_eq(GalleryPanel.item_state(locked_item, d), "unknown")
	d.discover(&"ojo_de_triton")
	assert_eq(GalleryPanel.item_state(free_item, d), "known")


func test_discovered_count_ignores_unknown_ids() -> void:
	var d: ProgressData = ProgressData.new()
	d.discover(&"ojo_de_triton")
	d.discover(&"objeto_que_ya_no_existe")
	assert_eq(GalleryPanel.discovered_count(d), 1)


func test_gallery_grid_navigation_wraps() -> void:
	var panel: GalleryPanel = GalleryPanel.new()
	add_child_autofree(panel)
	panel.open()
	var grid: GalleryPanel.Grid = panel._grid
	assert_eq(grid.selected, 0)
	grid.move(-1, 0)
	assert_eq(grid.selected, GalleryPanel.COLS - 1, "a la izquierda da la vuelta")
	grid.move(1, 0)
	grid.move(0, 1)
	assert_eq(grid.selected, GalleryPanel.COLS)
	assert_eq(grid.cell_at(Vector2(GalleryPanel.CELL * 2 + 3, 3)), 2)
	assert_eq(grid.cell_at(Vector2(-5, 3)), -1)
	panel.close()
	assert_false(panel.visible)


func test_item_effects_describe_stats_modes_and_actives() -> void:
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	var fire: String = ItemEffects.summary(&"aceite_de_lampara")
	assert_string_contains(fire, "fuego")
	assert_string_contains(ItemEffects.summary(&"frasco_de_fuego"), "25 de daño")
	TranslationServer.set_locale("en")
	assert_string_contains(ItemEffects.summary(&"aceite_de_lampara"), "fire")
	TranslationServer.set_locale(before)


func test_every_item_has_some_effect_text() -> void:
	var missing: Array[String] = []
	for it: ItemData in ContentDB.items():
		if ItemEffects.lines(it.id).is_empty():
			missing.append(String(it.id))
	assert_eq(missing, [] as Array[String], "objetos sin efecto que mostrar")


func test_pause_strip_hover_index() -> void:
	var strip: PauseMenu.ItemStrip = PauseMenu.ItemStrip.new()
	strip.size = Vector2(288, 70)
	add_child_autofree(strip)
	assert_eq(strip.per_row(), 10)
	assert_eq(strip.index_at(Vector2(-3, 5)), -1)
	assert_eq(strip.index_at(Vector2(285, 5)), -1, "fuera de las 10 columnas")
	var expected: int = 0 if strip.items().size() > 0 else -1
	assert_eq(strip.index_at(Vector2(5, 5)), expected)
