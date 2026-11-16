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
