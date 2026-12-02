extends Node
## Caché de texturas generadas por código. `Art.tex(&"player_head_0")`.
## El arte por tema de planta (fondo, tileset, puertas, decoración) se pide con su función.

var _cache: Dictionary = {}
var _builders: Dictionary = {}

const ENEMY_IDS: Array[String] = ["limo", "rata", "retorta", "carnero", "sapo", "mercurio",
	"mercurio_small", "alambique", "chispa", "gusano", "homunculo"]


func _ready() -> void:
	for d: int in 3:
		_reg_canvas(StringName("player_head_%d" % d), SpritesActors.nix_head.bind(d, false))
		_reg_canvas(StringName("player_head_%d_blink" % d), SpritesActors.nix_head.bind(d, true))
	for f: int in 3:
		_reg_canvas(StringName("player_body_%d" % f), SpritesActors.nix_body.bind(f, false))
		_reg_canvas(StringName("player_body_side_%d" % f), SpritesActors.nix_body.bind(f, true))
	_reg_canvas(&"shot", SpritesActors.tear.bind(SpritesActors.ESSENCE, 10))
	_reg_canvas(&"enemy_shot", SpritesActors.enemy_shot)
	for id: String in ENEMY_IDS:
		_reg_canvas(StringName("enemy_" + id), SpritesActors.enemy.bind(id))
		_builders[StringName("enemy_" + id + "_flash")] = func() -> Texture2D:
			return PixelArt.silhouette(SpritesActors.enemy(id).img, Color.WHITE)
	_reg_canvas(&"familiar_orbital", SpritesActors.familiar.bind("orbital"))
	_reg_canvas(&"familiar_shooter", SpritesActors.familiar.bind("shooter"))
	_reg_canvas(&"shadow_s", SpritesWorld.shadow.bind(7, 3))
	_reg_canvas(&"shadow_m", SpritesWorld.shadow.bind(11, 4))
	_reg_canvas(&"shadow_l", SpritesWorld.shadow.bind(16, 6))
	_reg_canvas(&"pickup_coin", SpritesItems.coin.bind(false))
	_reg_canvas(&"pickup_coin_big", SpritesItems.coin.bind(true))
	_reg_canvas(&"pickup_bomb", SpritesItems.bomb.bind(false))
	_reg_canvas(&"pickup_bomb_lit", SpritesItems.bomb.bind(true))
	_reg_canvas(&"pickup_key", SpritesItems.key)
	_reg_canvas(&"pickup_chest", SpritesItems.chest.bind("closed"))
	_reg_canvas(&"pickup_chest_locked", SpritesItems.chest.bind("locked"))
	_reg_canvas(&"pickup_chest_open", SpritesItems.chest.bind("open"))
	_reg_canvas(&"heart_full", SpritesItems.heart_pickup.bind(false))
	_reg_canvas(&"heart_half", SpritesItems.heart_pickup.bind(true))
	for k: String in ["full", "half", "empty"]:
		_reg_canvas(StringName("hud_heart_" + k), SpritesItems.heart_hud.bind(k))
	for k: String in ["coin", "bomb", "key"]:
		_reg_canvas(StringName("hud_" + k), SpritesItems.hud_icon.bind(k))
	_reg_canvas(&"stain", SpritesWorld.splat)
	_reg_canvas(&"pedestal", SpritesItems.pedestal.bind(Color("c8a048")))
	_reg_canvas(&"philosopher_stone", SpritesItems.philosopher_stone)
	for f: int in 3:
		_reg_canvas(StringName("torch_%d" % f), SpritesWorld.torch.bind(f))
	_builders[&"pixel"] = func() -> Texture2D: return PixelArt.pixel(Color.WHITE)
	_builders[&"glow"] = func() -> Texture2D: return _radial(32, Color.WHITE)
	_builders[&"soft_dot"] = func() -> Texture2D: return _radial(4, Color.WHITE)


func _reg_canvas(id: StringName, builder: Callable) -> void:
	_builders[id] = func() -> Texture2D: return (builder.call() as Canvas).texture()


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


# ---------------------------------------------------------------- arte por tema

func room_background(floor_number: int) -> Texture2D:
	var th: Dictionary = SpritesWorld.theme(floor_number)
	var key: StringName = StringName("bg_" + th["name"])
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(SpritesWorld.room_background(th))
	return _cache[key]


func tileset(floor_number: int) -> TileSet:
	var th: Dictionary = SpritesWorld.theme(floor_number)
	var key: StringName = StringName("ts_" + th["name"])
	if not _cache.has(key):
		var atlas: ImageTexture = ImageTexture.create_from_image(SpritesWorld.build_tile_atlas(th))
		_cache[key] = TilesetBuilder.build(atlas)
	return _cache[key]


## state: "open", "closed", "locked".
func door(floor_number: int, kind: FloorLayout.RoomKind, state: String) -> Texture2D:
	var th: Dictionary = SpritesWorld.theme(floor_number)
	var key: StringName = StringName("door_%s_%d_%s" % [th["name"], kind, state])
	if not _cache.has(key):
		_cache[key] = SpritesWorld.door(th, Sprites.room_accent(kind), state, kind).texture()
	return _cache[key]


func trapdoor(floor_number: int, open: bool) -> Texture2D:
	var th: Dictionary = SpritesWorld.theme(floor_number)
	var key: StringName = StringName("trapdoor_%s_%s" % [th["name"], open])
	if not _cache.has(key):
		_cache[key] = SpritesWorld.trapdoor(th, open).texture()
	return _cache[key]


func decal(floor_number: int, kind: String, variant: int) -> Texture2D:
	var th: Dictionary = SpritesWorld.theme(floor_number)
	var key: StringName = StringName("decal_%s_%s_%d" % [th["name"], kind, variant])
	if not _cache.has(key):
		_cache[key] = SpritesWorld.decal(kind, th, variant).texture()
	return _cache[key]


## Icono de un objeto (con caché por id).
func item_icon(item: ItemData) -> Texture2D:
	var key: StringName = StringName("item_" + String(item.id))
	if not _cache.has(key):
		_cache[key] = SpritesItems.item_icon(String(item.icon_shape), item.icon_color, item.icon_color2).texture()
	return _cache[key]


## Lágrima del jugador del color pedido (con caché por color).
func tear(color: Color) -> Texture2D:
	var key: StringName = StringName("tear_" + color.to_html(false))
	if not _cache.has(key):
		_cache[key] = SpritesActors.tear(color, 10).texture()
	return _cache[key]


## Círculo con degradado radial (destellos, luces, partículas).
static func _radial(radius: int, color: Color) -> ImageTexture:
	var size: int = radius * 2
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(x + 0.5 - radius, y + 0.5 - radius).length() / radius
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(color.r, color.g, color.b, a * a))
	return ImageTexture.create_from_image(img)
