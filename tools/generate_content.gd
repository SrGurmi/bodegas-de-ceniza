extends SceneTree
## Exporta a `res://art/` el atlas de tiles (PNG) y el TileSet, y construye las plantillas de
## sala (.tscn) a partir de `tools/room_layouts.gd`.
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
	var atlas: Image = Sprites.build_tile_atlas()
	var err: Error = atlas.save_png(TILES_PNG)
	print("[gen] tiles.png: ", error_string(err))
	if not ResourceLoader.exists(TILES_PNG, "Texture2D"):
		print("[gen] tiles.png aún no está importado. Ejecuta `godot --headless --import` y repite.")
		quit()
		return
	var texture: Texture2D = load(TILES_PNG)
	_write_tileset(texture)
	_write_templates()
	quit()


func _write_tileset(texture: Texture2D) -> void:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(Tiles.SIZE, Tiles.SIZE)
	ts.add_physics_layer(Tiles.PHYS_WORLD)
	ts.set_physics_layer_collision_layer(Tiles.PHYS_WORLD, Layers.WORLD)
	ts.set_physics_layer_collision_mask(Tiles.PHYS_WORLD, 0)
	ts.add_physics_layer(Tiles.PHYS_ROCK)
	ts.set_physics_layer_collision_layer(Tiles.PHYS_ROCK, Layers.ROCK)
	ts.set_physics_layer_collision_mask(Tiles.PHYS_ROCK, 0)
	ts.add_physics_layer(Tiles.PHYS_PIT)
	ts.set_physics_layer_collision_layer(Tiles.PHYS_PIT, Layers.PIT)
	ts.set_physics_layer_collision_mask(Tiles.PHYS_PIT, 0)

	var src: TileSetAtlasSource = TileSetAtlasSource.new()
	src.texture = texture
	src.texture_region_size = Vector2i(Tiles.SIZE, Tiles.SIZE)
	# La fuente debe estar en el TileSet antes de crear tiles: los datos físicos dependen de sus capas.
	ts.add_source(src, Tiles.SOURCE_ID)
	var all_tiles: Array[Vector2i] = [
		Tiles.FLOOR, Tiles.FLOOR_ALT, Tiles.FLOOR_CRACK,
		Tiles.WALL, Tiles.WALL_ALT,
		Tiles.ROCK, Tiles.ROCK_ALT,
		Tiles.SPIKES, Tiles.PIT, Tiles.PIT_EDGE, Tiles.DOOR_SLOT,
	]
	for coords: Vector2i in all_tiles:
		src.create_tile(coords)
	var half: float = Tiles.SIZE * 0.5
	var full: PackedVector2Array = PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	var inset: float = half - 2.0
	var small: PackedVector2Array = PackedVector2Array([
		Vector2(-inset, -inset), Vector2(inset, -inset), Vector2(inset, inset), Vector2(-inset, inset)])
	_add_collision(src, Tiles.WALL, Tiles.PHYS_WORLD, full)
	_add_collision(src, Tiles.WALL_ALT, Tiles.PHYS_WORLD, full)
	_add_collision(src, Tiles.ROCK, Tiles.PHYS_ROCK, small)
	_add_collision(src, Tiles.ROCK_ALT, Tiles.PHYS_ROCK, small)
	_add_collision(src, Tiles.PIT, Tiles.PHYS_PIT, full)
	_add_collision(src, Tiles.PIT_EDGE, Tiles.PHYS_PIT, full)
	var err: Error = ResourceSaver.save(ts, TILESET_PATH)
	print("[gen] tileset.tres: ", error_string(err))


func _add_collision(src: TileSetAtlasSource, coords: Vector2i, layer: int, points: PackedVector2Array) -> void:
	var td: TileData = src.get_tile_data(coords, 0)
	td.add_collision_polygon(layer)
	td.set_collision_polygon_points(layer, 0, points)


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
						var variant: Vector2i = Tiles.ROCK if PixelArt.hash_noise(x, y, count) < 0.6 else Tiles.ROCK_ALT
						tiles.set_cell(cell, Tiles.SOURCE_ID, variant)
					"^":
						tiles.set_cell(cell, Tiles.SOURCE_ID, Tiles.SPIKES)
					"O":
						var above: String = rows[y - 1][x] if y > 0 else "."
						var atlas: Vector2i = Tiles.PIT if above == "O" else Tiles.PIT_EDGE
						tiles.set_cell(cell, Tiles.SOURCE_ID, atlas)
					",":
						tiles.set_cell(cell, Tiles.SOURCE_ID, Tiles.FLOOR_ALT)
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
