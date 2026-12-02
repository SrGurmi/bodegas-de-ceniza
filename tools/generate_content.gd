extends SceneTree
## Exporta a `res://art/` el atlas de tiles (PNG) y el TileSet, y construye las plantillas de
## sala (.tscn) a partir de `game/room_layouts.gd`.
##
## Uso (desde la raíz del proyecto):
##   godot --headless -s res://tools/generate_content.gd      # escribe art/tiles.png
##   godot --headless --import                                # importa el PNG
##   godot --headless -s res://tools/generate_content.gd      # escribe tileset y plantillas
## `tools/gen_content.sh` encadena los tres pasos.

const TILES_PNG: String = "res://art/tiles.png"
const TILESET_PATH: String = "res://art/tileset.tres"
const TEMPLATE_DIR: String = "res://content/room_templates/"
const TEMPLATE_SCRIPT: String = "res://scenes/rooms/room_template.gd"


func _initialize() -> void:
	# El atlas del editor usa el tema de la primera planta; en partida `Art` crea uno por tema.
	var atlas: Image = SpritesWorld.build_tile_atlas(SpritesWorld.theme(1))
	var err: Error = atlas.save_png(TILES_PNG)
	print("[gen] tiles.png: ", error_string(err))
	if not ResourceLoader.exists(TILES_PNG, "Texture2D"):
		print("[gen] tiles.png aún no está importado. Ejecuta `godot --headless --import` y repite.")
		quit()
		return
	var texture: Texture2D = load(TILES_PNG)
	err = ResourceSaver.save(TilesetBuilder.build(texture), TILESET_PATH)
	print("[gen] tileset.tres: ", error_string(err))
	_write_templates()
	_write_items()
	quit()


func _write_templates() -> void:
	var tileset: TileSet = load(TILESET_PATH)
	var script: Script = load(TEMPLATE_SCRIPT)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMPLATE_DIR))
	var count: int = 0
	for layout: Dictionary in RoomLayouts.LAYOUTS:
		var rows: Array = layout["rows"]
		assert(rows.size() == RoomLayouts.HEIGHT, "Plantilla %s: altura incorrecta" % layout["id"])
		var root: Node2D = Node2D.new()
		root.name = "RoomTemplate"
		root.set_script(script)
		root.set("template_id", layout["id"])
		root.set("kind", StringName(layout["kind"]))
		root.set("difficulty", int(layout["difficulty"]))

		var tiles: TileMapLayer = TileMapLayer.new()
		tiles.name = "Tiles"
		tiles.tile_set = tileset
		root.add_child(tiles)
		tiles.owner = root

		var spawns: Node2D = Node2D.new()
		spawns.name = "Spawns"
		root.add_child(spawns)
		spawns.owner = root

		var marker_count: int = 0
		for y: int in RoomLayouts.HEIGHT:
			var row: String = rows[y]
			assert(row.length() == RoomLayouts.WIDTH, "Plantilla %s fila %d: anchura incorrecta" % [layout["id"], y])
			for x: int in RoomLayouts.WIDTH:
				var cell: Vector2i = Vector2i(x, y)
				var ch: String = row[x]
				match ch:
					"#":
						var n: float = PixelArt.hash_noise(x, y, count)
						var variant: Vector2i = Tiles.ROCK if n < 0.55 else (Tiles.ROCK_ALT if n < 0.85 else Tiles.ROCK_ALT2)
						tiles.set_cell(cell, Tiles.SOURCE_ID, variant)
					"^":
						tiles.set_cell(cell, Tiles.SOURCE_ID, Tiles.SPIKES)
					"O":
						var above: String = rows[y - 1][x] if y > 0 else "."
						var atlas: Vector2i = Tiles.PIT if above == "O" else Tiles.PIT_EDGE
						tiles.set_cell(cell, Tiles.SOURCE_ID, atlas)
					"e", "E", "p", "b", "s":
						marker_count += 1
						var m: Marker2D = Marker2D.new()
						m.name = "%s_%d" % [_marker_prefix(ch), marker_count]
						m.position = Tiles.cell_to_world(cell)
						m.set_meta("role", _marker_role(ch))
						m.set_meta("tier", 2 if ch == "E" else 1)
						spawns.add_child(m)
						m.owner = root
					".":
						pass
					_:
						push_error("Plantilla %s: carácter desconocido '%s'" % [layout["id"], ch])
		var packed: PackedScene = PackedScene.new()
		packed.pack(root)
		var path: String = TEMPLATE_DIR + layout["id"] + ".tscn"
		var err: Error = ResourceSaver.save(packed, path)
		if err != OK:
			push_error("[gen] %s: %s" % [path, error_string(err)])
		root.free()
		count += 1
	print("[gen] plantillas escritas: ", count)


## Un ItemData (.tres) por entrada de ItemTable.ITEMS.
func _write_items() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ContentDB.ITEM_DIR))
	var count: int = 0
	for entry: Dictionary in ItemTable.ITEMS:
		var item: ItemData = ItemData.new()
		for key: String in entry.keys():
			var v: Variant = entry[key]
			match key:
				"id", "icon_shape", "familiar":
					item.set(key, StringName(v))
				"icon_color", "icon_color2", "tear_color":
					item.set(key, Color(v))
				"pools":
					var pools: Array[int] = []
					for p: String in v:
						pools.append(ItemData.Pool[p.to_upper()])
					item.pools = pools
				"shot_effects", "flags":
					var names: Array[StringName] = []
					for n: String in v:
						names.append(StringName(n))
					item.set(key, names)
				_:
					if not key in item:
						push_error("[gen] objeto %s: campo desconocido '%s'" % [entry["id"], key])
						continue
					item.set(key, v)
		var path: String = ContentDB.ITEM_DIR + String(item.id) + ".tres"
		var err: Error = ResourceSaver.save(item, path)
		if err != OK:
			push_error("[gen] %s: %s" % [path, error_string(err)])
		count += 1
	print("[gen] objetos escritos: ", count)


func _marker_prefix(ch: String) -> String:
	match ch:
		"e", "E": return "Enemy"
		"p": return "Pedestal"
		"b": return "Boss"
		"s": return "ShopSlot"
	return "Marker"


func _marker_role(ch: String) -> StringName:
	match ch:
		"e", "E": return &"enemy"
		"p": return &"pedestal"
		"b": return &"boss"
		"s": return &"shop"
	return &"none"
