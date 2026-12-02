class_name TilesetBuilder
extends RefCounted
## Construye el TileSet de las plantillas (rocas, pinchos, fosos) a partir de un atlas.
## Lo usan la herramienta de generación (para el editor) y `Art` en tiempo de ejecución,
## que crea uno por tema de planta.


static func build(texture: Texture2D) -> TileSet:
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
	for coords: Vector2i in [Tiles.ROCK, Tiles.ROCK_ALT, Tiles.ROCK_ALT2, Tiles.SPIKES, Tiles.PIT, Tiles.PIT_EDGE]:
		src.create_tile(coords)
	var half: float = Tiles.SIZE * 0.5
	var full: PackedVector2Array = _square(half)
	var rock: PackedVector2Array = _square(half - 3.0)
	for coords: Vector2i in [Tiles.ROCK, Tiles.ROCK_ALT, Tiles.ROCK_ALT2]:
		_add_collision(src, coords, Tiles.PHYS_ROCK, rock)
	# Fosos: un poco más pequeños que la casilla para no engancharse en las esquinas.
	var pit: PackedVector2Array = _square(half - 4.0)
	_add_collision(src, Tiles.PIT, Tiles.PHYS_PIT, pit)
	_add_collision(src, Tiles.PIT_EDGE, Tiles.PHYS_PIT, pit)
	return ts


static func _square(h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])


static func _add_collision(src: TileSetAtlasSource, coords: Vector2i, layer: int, points: PackedVector2Array) -> void:
	var td: TileData = src.get_tile_data(coords, 0)
	td.add_collision_polygon(layer)
	td.set_collision_polygon_points(layer, 0, points)
