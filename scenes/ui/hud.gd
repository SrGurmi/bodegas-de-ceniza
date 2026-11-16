extends Control
## HUD: corazones, contadores e información de depuración. Se dibuja con `_draw`.

const HEART_W: int = 8
const MARGIN: Vector2 = Vector2(6, 6)

var _halves: int = 6
var _max_halves: int = 6
var _coins: int = 0
var _bombs: int = 0
var _keys: int = 0
var _debug: bool = false

@onready var debug_label: Label = $DebugLabel
@onready var counters: Label = $Counters


func _ready() -> void:
	Events.player_health_changed.connect(_on_health)
	Events.player_inventory_changed.connect(_on_inventory)
	Events.debug_toggled.connect(_on_debug)
	debug_label.visible = false
	_refresh_counters()


func _on_health(current: int, max_halves: int) -> void:
	_halves = current
	_max_halves = max_halves
	queue_redraw()


func _on_inventory(coins: int, bombs: int, keys: int) -> void:
	_coins = coins
	_bombs = bombs
	_keys = keys
	_refresh_counters()


func _on_debug(enabled: bool) -> void:
	_debug = enabled
	debug_label.visible = enabled


func _refresh_counters() -> void:
	counters.text = "$%02d  B%02d  K%02d" % [_coins, _bombs, _keys]


func _process(_delta: float) -> void:
	if _debug:
		debug_label.text = "FPS %d  semilla %s  planta %d  dios %s" % [
			Engine.get_frames_per_second(), Game.seed_to_text(), Game.floor_number, "sí" if Game.god_mode else "no"]


func _draw() -> void:
	var full: Texture2D = Art.tex(&"heart_full")
	var half: Texture2D = Art.tex(&"heart_half")
	var empty: Texture2D = Art.tex(&"heart_empty")
	@warning_ignore("integer_division")
	var hearts: int = (_max_halves + 1) / 2
	for i: int in hearts:
		var pos: Vector2 = MARGIN + Vector2((i % 6) * HEART_W, (i / 6) * (HEART_W - 1))
		var remaining: int = _halves - i * 2
		var tex: Texture2D = empty
		if remaining >= 2:
			tex = full
		elif remaining == 1:
			tex = half
		draw_texture(tex, pos)
