class_name ItemData
extends Resource
## Definición de un objeto. Se genera desde `game/item_table.gd` como .tres en
## res://content/items/. PlayerStats lee los campos de estadísticas por nombre.

enum Pool { TREASURE, BOSS, SHOP, SECRET }

@export var id: StringName = &""
@export var display_name: String = ""
## Frase corta que aparece al recogerlo (tono de los roguelikes clásicos).
@export var description: String = ""
@export var active: bool = false
## Salas que hay que limpiar para recargar un activo.
@export var charge: int = 0
@export var pools: Array[int] = [Pool.TREASURE]
## 0..4: los mejores aparecen menos.
@export var quality: int = 1

# --- Estadísticas (sumas salvo los multiplicadores) ---
@export var hearts: int = 0
@export var heal: int = 0
@export var damage: float = 0.0
@export var damage_multiplier: float = 1.0
@export var fire_rate: float = 0.0
@export var fire_rate_multiplier: float = 1.0
@export var shot_speed: float = 0.0
@export var shot_range: float = 0.0
@export var move_speed: float = 0.0
@export var luck: float = 0.0
@export var shot_size_multiplier: float = 1.0

# --- Efectos ---
## Modificadores de disparo por nombre (ver ShotModifier.create).
@export var shot_effects: Array[StringName] = []
## Disparos extra por ráfaga (1 = doble, 2 = triple...).
@export var extra_shots: int = 0
@export var flying: bool = false
## Familiar que acompaña a Nix: &"orbital" o &"shooter".
@export var familiar: StringName = &""
## Banderas varias (block_chance, thorns, heal_on_kill, map, more_drops, big_bombs...).
@export var flags: Array[StringName] = []
## Consumibles al recogerlo.
@export var give_coins: int = 0
@export var give_bombs: int = 0
@export var give_keys: int = 0

# --- Aspecto ---
## Forma del icono (ver SpritesItems.item_icon) y colores.
@export var icon_shape: StringName = &"potion"
@export var icon_color: Color = Color.WHITE
@export var icon_color2: Color = Color.WHITE
## Color que tiñe las lágrimas (alfa 0 = no cambia).
@export var tear_color: Color = Color(0, 0, 0, 0)


func has_flag(flag: StringName) -> bool:
	return flags.has(flag)
