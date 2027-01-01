class_name Sprites
extends RefCounted
## Paleta general compartida por interfaz y escenario. El arte se dibuja en
## `sprites_actors.gd`, `sprites_world.gd` y `sprites_items.gd` con `Canvas`.

const PAL: Dictionary = {
	"k": Color("1a1420"),  # contorno
	"w": Color("f2e9d8"),  # blanco hueso
	"g": Color("7bd389"),  # esencia verde
	"y": Color("f0c548"),  # oro
	"r": Color("d9454f"),  # rojo
	"p": Color("9b5cc4"),  # violeta
	"c": Color("7fd7e8"),  # cian cristal
	"m": Color("8a8292"),  # metal
}

## Color de acento de puertas e iconos según el tipo de sala.
static func room_accent(kind: FloorLayout.RoomKind) -> Color:
	match kind:
		FloorLayout.RoomKind.BOSS: return PAL["r"]
		FloorLayout.RoomKind.TREASURE: return PAL["y"]
		FloorLayout.RoomKind.SHOP: return PAL["g"]
		FloorLayout.RoomKind.SECRET: return PAL["c"]
		FloorLayout.RoomKind.CHALLENGE: return PAL["p"]
		FloorLayout.RoomKind.ALTAR: return PAL["w"]
		FloorLayout.RoomKind.GAMBLE: return Color("e07a3a")
		FloorLayout.RoomKind.CRUCIBLE: return Color("c0397a")
		FloorLayout.RoomKind.LAB: return Color("4fc0a8")
		FloorLayout.RoomKind.TRANSMUTE: return Color("6a8cff")
	return PAL["m"]
