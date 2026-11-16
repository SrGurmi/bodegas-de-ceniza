class_name ContentDB
extends RefCounted
## Registro de contenido (enemigos, objetos). Listas explícitas de preload para que
## funcionen igual en el editor y en exportaciones Web.

const ENEMIES: Array[EnemyData] = [
	preload("res://content/enemies/limo_de_barril.tres"),
	preload("res://content/enemies/rata_de_bodega.tres"),
	preload("res://content/enemies/retorta.tres"),
	preload("res://content/enemies/carnero_de_corcho.tres"),
	preload("res://content/enemies/sapo_de_vapor.tres"),
	preload("res://content/enemies/mercurio.tres"),
	preload("res://content/enemies/alambique.tres"),
	preload("res://content/enemies/chispa_errante.tres"),
	preload("res://content/enemies/gusano_de_ceniza.tres"),
	preload("res://content/enemies/homunculo.tres"),
]


const TEMPLATE_DIR: String = "res://content/room_templates/"


## Identificadores de plantilla por tipo con dificultad <= `max_difficulty` (0 = cualquiera).
## Para salas normales prefiere la dificultad exacta y cae a menores si no hay.
static func template_ids(kind: StringName, difficulty: int) -> Array[String]:
	var exact: Array[String] = []
	var lower: Array[String] = []
	for layout: Dictionary in RoomLayouts.LAYOUTS:
		if StringName(layout["kind"]) != kind:
			continue
		var d: int = int(layout["difficulty"])
		if d == difficulty or kind != &"normal":
			exact.append(layout["id"])
		elif d < difficulty:
			lower.append(layout["id"])
	return exact if not exact.is_empty() else lower


static func template_scene(id: String) -> PackedScene:
	return load(TEMPLATE_DIR + id + ".tscn")


static func enemy(id: StringName) -> EnemyData:
	for e: EnemyData in ENEMIES:
		if e.id == id:
			return e
	return null


## Enemigos elegibles para un marcador de nivel `tier` en la planta `floor_number`.
static func enemies_for(tier: int, floor_number: int) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for e: EnemyData in ENEMIES:
		if e.tier == tier and e.min_floor <= floor_number:
			out.append(e)
	if out.is_empty():
		for e: EnemyData in ENEMIES:
			if e.min_floor <= floor_number:
				out.append(e)
	return out
