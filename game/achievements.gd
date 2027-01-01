class_name Achievements
extends RefCounted
## Logros entre partidas. Las condiciones se comprueban en `ProgressData`; aquí solo están
## los textos y el orden en que se muestran.

const LIST: Array[Dictionary] = [
	{"id": "primer_descenso", "name": "Primer descenso", "desc": "Baja a la segunda planta"},
	{"id": "tapon_de_corcho", "name": "Tapón de corcho", "desc": "Vence a la Barrica Madre"},
	{"id": "vapor_extinto", "name": "Vapor extinto", "desc": "Vence al Gran Alambique"},
	{"id": "silencio_en_la_cripta", "name": "Silencio en la cripta", "desc": "Vence al Maestro Hueco"},
	{"id": "brasas_frias", "name": "Brasas frías", "desc": "Vence al Atanor"},
	{"id": "piedra_madre", "name": "La Piedra Madre", "desc": "Gana una partida"},
	{"id": "matarratas", "name": "Matarratas", "desc": "Vence a 100 enemigos en total"},
	{"id": "estanteria_llena", "name": "Estantería llena", "desc": "Lleva 10 objetos en una partida"},
	{"id": "reaccion_en_cadena", "name": "Reacción en cadena", "desc": "Activa una sinergia"},
	{"id": "bolsa_pesada", "name": "Bolsa pesada", "desc": "Junta 50 monedas a la vez"},
	{"id": "destilacion_rapida", "name": "Destilación rápida", "desc": "Gana en menos de 20 minutos"},
	{"id": "ritual_del_dia", "name": "Ritual del día", "desc": "Termina un desafío diario"},
	{"id": "corazon_de_ceniza", "name": "Corazón de ceniza", "desc": "Gana una partida en modo Ceniza"},
	{"id": "cuaderno_de_campo", "name": "Cuaderno de campo", "desc": "Bebe 6 reactivos distintos"},
	{"id": "piedra_de_toque", "name": "Piedra de toque", "desc": "Vence a 20 campeones en total"},
	{"id": "cuatro_rarezas", "name": "Las cuatro rarezas", "desc": "Vence a cada variante de jefe"},
]

## Logro por jefe vencido, según la planta en la que está.
const BOSS_BY_FLOOR: Dictionary = {
	1: &"tapon_de_corcho",
	2: &"vapor_extinto",
	3: &"silencio_en_la_cripta",
	4: &"brasas_frias",
}

const KILLS_GOAL: int = 100
const CHAMPIONS_GOAL: int = 20
## Variantes raras de jefe (nombre original) que pide "Las cuatro rarezas".
const BOSS_VARIANTS: Array[String] = ["Barrica Agria", "Alambique de Verdete", "Maestro Áureo", "Atanor Negro"]
const ITEMS_GOAL: int = 10
const COINS_GOAL: int = 50
const FAST_WIN_SECONDS: float = 20.0 * 60.0
## Reactivos distintos que hay que beber (en total, entre partidas).
const REAGENTS_GOAL: int = 6


static func find(id: StringName) -> Dictionary:
	for def: Dictionary in LIST:
		if StringName(def["id"]) == id:
			return def
	return {}
