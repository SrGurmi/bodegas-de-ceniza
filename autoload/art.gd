extends Node
## Caché de texturas generadas en tiempo de carga. `Art.tex(&"player")`.

var _cache: Dictionary = {}
var _builders: Dictionary = {}


func _ready() -> void:
	_builders[&"player"] = func() -> Texture2D: return PixelArt.from_stencil(Sprites.PLAYER, Sprites.PAL)
	_builders[&"shot"] = func() -> Texture2D: return PixelArt.from_stencil(Sprites.SHOT, Sprites.PAL)
	_builders[&"shot_big"] = func() -> Texture2D: return PixelArt.circle(4, Sprites.PAL["g"], Sprites.PAL["k"])
	_builders[&"enemy_shot"] = func() -> Texture2D: return PixelArt.circle(2, Sprites.PAL["r"], Sprites.PAL["k"])
	_builders[&"pixel"] = func() -> Texture2D: return PixelArt.pixel(Color.WHITE)
	_builders[&"shadow"] = func() -> Texture2D: return PixelArt.circle(4, Color(0, 0, 0, 0.35), Color(0, 0, 0, 0))
	_builders[&"door_open"] = func() -> Texture2D:
		return ImageTexture.create_from_image(Sprites.door_frame(Sprites.WALL_BASE, false))
	_builders[&"door_closed"] = func() -> Texture2D:
		return ImageTexture.create_from_image(Sprites.door_frame(Sprites.WALL_BASE, true))
	_builders[&"heart_full"] = func() -> Texture2D: return PixelArt.from_stencil(Sprites.HEART_FULL, Sprites.PAL)
	_builders[&"heart_half"] = func() -> Texture2D: return PixelArt.from_stencil(Sprites.HEART_HALF, Sprites.PAL)
	_builders[&"heart_empty"] = func() -> Texture2D: return PixelArt.from_stencil(Sprites.HEART_EMPTY, Sprites.PAL)
	_builders[&"explosion"] = func() -> Texture2D: return PixelArt.circle(18, Color(1.0, 0.85, 0.5, 0.85), Color(1.0, 0.4, 0.2, 0.9))
	for key: String in Sprites.PICKUPS.keys():
		var rows: PackedStringArray = PackedStringArray(Sprites.PICKUPS[key])
		_builders[StringName("pickup_" + key)] = func() -> Texture2D:
			return PixelArt.from_stencil(rows, Sprites.PAL)
	for key: String in Sprites.ENEMIES.keys():
		var rows: PackedStringArray = PackedStringArray(Sprites.ENEMIES[key])
		_builders[StringName("enemy_" + key)] = func() -> Texture2D:
			return PixelArt.from_stencil(rows, Sprites.PAL)
		_builders[StringName("enemy_" + key + "_flash")] = func() -> Texture2D:
			return PixelArt.silhouette(PixelArt.image_from_stencil(rows, Sprites.PAL), Color.WHITE)


## Textura de puerta con color de acento (por tipo de sala), abierta o cerrada. Con caché.
func door_texture(accent: Color, closed: bool) -> Texture2D:
	var key: StringName = StringName("door_%s_%s" % [accent.to_html(false), "c" if closed else "o"])
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(Sprites.door_frame(accent, closed))
	return _cache[key]


func tex(id: StringName) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	if not _builders.has(id):
		push_warning("Art: textura desconocida '%s'" % id)
		return null
	var builder: Callable = _builders[id]
	var t: Texture2D = builder.call()
	_cache[id] = t
	return t


func register(id: StringName, builder: Callable) -> void:
	_builders[id] = builder
	_cache.erase(id)
