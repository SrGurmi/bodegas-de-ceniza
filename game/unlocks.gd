class_name Unlocks
extends RefCounted
## Objetos y aprendices que se ganan con logros. Un objeto de esta lista no sale en ningún
## grupo hasta tener su logro; los que no están aquí siempre están disponibles.
## El filtro se aplica en un único sitio: `ContentDB.random_item`.

## id de objeto -> id del logro que lo desbloquea.
const ITEMS: Dictionary = {
	&"lentes_gemelas": &"primer_descenso",
	&"bobina_de_cobre": &"tapon_de_corcho",
	&"pluma_de_fenix": &"vapor_extinto",
	&"azufre_puro": &"silencio_en_la_cripta",
	&"polvora_humeda": &"brasas_frias",
	&"tres_retortas": &"matarratas",
	&"piedra_filosofal_menor": &"estanteria_llena",
	&"cola_de_cometa": &"reaccion_en_cadena",
	&"bolsa_de_la_suerte": &"bolsa_pesada",
	&"libro_de_transmutacion": &"ritual_del_dia",
}

## id de aprendiz -> logro que lo desbloquea (los que no están, desde el principio).
const CHARACTERS: Dictionary = {
	&"vela": &"piedra_madre",
	&"orso": &"cuaderno_de_campo",
}

## Logro que desbloquea el modo Ceniza.
const ASH_MODE: StringName = &"piedra_madre"


## Objetos bloqueados ahora mismo, según el autoload Progress. Se busca en el árbol en vez de
## nombrarlo para que compilen los scripts de herramientas (`-s`), que no tienen autoloads como
## identificadores; sin Progress no hay nada bloqueado.
static func locked_now() -> Array[StringName]:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var progress: Node = tree.root.get_node_or_null(^"Progress") if tree != null else null
	if progress == null:
		return []
	return progress.locked_item_ids()


## Objetos bloqueados con los logros `earned`.
static func locked_items(earned: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in ITEMS:
		if not earned.has(ITEMS[id]):
			out.append(id)
	return out


static func ash_mode_unlocked(earned: Array) -> bool:
	return earned.has(ASH_MODE)


static func character_unlocked(id: StringName, earned: Array) -> bool:
	return not CHARACTERS.has(id) or earned.has(CHARACTERS[id])


## Objetos que desbloquea un logro (para mostrarlo en la pantalla de logros).
static func items_for(achievement: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in ITEMS:
		if ITEMS[id] == achievement:
			out.append(id)
	return out


static func characters_for(achievement: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in CHARACTERS:
		if CHARACTERS[id] == achievement:
			out.append(id)
	return out
