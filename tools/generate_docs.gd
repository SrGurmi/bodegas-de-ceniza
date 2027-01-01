extends SceneTree
## Escribe docs/OBJETOS.md a partir de ItemTable (objetos y sinergias) y de las
## descripciones de los modos de disparo. Uso: godot --headless -s res://tools/generate_docs.gd

const OUT: String = "res://docs/OBJETOS.md"

## Qué hace cada modificador de disparo (ver game/shot_mods.gd).
const SHOT_MODES: Array[Array] = [
	["homing", "Teledirigidas", "Giran hacia el enemigo más cercano (alcance 220 px)."],
	["piercing", "Perforantes", "Atraviesan enemigos; se rompen contra muros y rocas."],
	["spectral", "Espectrales", "Atraviesan rocas y obstáculos."],
	["bounce", "Rebote en muros", "Rebotan hasta 3 veces en muros y rocas."],
	["split", "Divisoras", "Al chocar se parten en 3 esquirlas (5 con Caleidoscopio)."],
	["burn", "Fuego", "Queman 2,5 s; daño por tick según tu daño."],
	["poison", "Veneno", "Envenenan 4 s; daño lento pero largo."],
	["slow", "Hielo", "Ralentizan al enemigo 2,5 s."],
	["confuse", "Confusión", "35 % (+suerte) de confundir: el enemigo deambula sin perseguirte."],
	["explode", "Explosivas", "Explotan al chocar o caer (radio 40 px). No te dañan."],
	["chain", "Relámpago", "Saltan a 3 enemigos cercanos con la mitad de daño."],
	["ricochet", "Ricochet", "Al dar a un enemigo, rebotan hacia otro (2 veces, -20 % daño)."],
	["wave", "Onda", "Avanzan ondulando."],
	["boomerang", "Bumerán", "Llegan lejos y vuelven a ti."],
	["orbit", "Órbita", "Dan una vuelta alrededor de Nix antes de salir disparadas."],
	["grow", "Crecientes", "Crecen y pegan más cuanto más vuelan (hasta x2,4)."],
	["accelerate", "Aceleradas", "Aceleran en vuelo (hasta x2,2) y pegan más cuanto más rápidas."],
	["mine", "Minas", "Al acabar el recorrido se quedan flotando 3 s como minas."],
	["crit", "Críticos", "12 % (+3 % por suerte) de golpe crítico x3."],
	["knockback", "Empuje", "Empujan con fuerza al enemigo."],
	["midas", "Midas", "Doradas: el enemigo golpeado puede soltar una moneda al morir (35 % + suerte)."],
	["leech", "Vampiro", "4 % de curar medio corazón al golpear."],
]

## Banderas de objetos que cambian la forma de disparar o jugar.
const FLAGS: Dictionary = {
	"rear_shot": "Dispara también hacia atrás",
	"four_way": "Dispara en las cuatro direcciones a la vez",
	"block_chance": "15 % (+2 % por suerte) de bloquear un golpe",
	"thorns": "Al recibir daño lanzas 8 lágrimas alrededor",
	"heal_on_kill": "8 % de curar medio corazón al matar",
	"second_life": "La primera vez que mueres, renaces con 1 corazón",
	"map": "Revela el mapa de cada planta",
	"more_drops": "Más recompensas al limpiar salas",
	"big_bombs": "Bombas más grandes",
	"reagent_pouch": "Llevas 2 reactivos en vez de 1",
	"identify_reagents": "Identifica todos los reactivos de la partida",
	"reagent_double": "Los reactivos hacen el doble de efecto (también los malos)",
}

## Qué hace cada activo (ver game/active_items.gd).
const ACTIVE_DETAILS: Dictionary = {
	"frasco_de_fuego": "25 de daño y quemadura a todos los enemigos de la sala",
	"reloj_de_arena": "Ralentiza a todos los enemigos 6 s",
	"libro_de_transmutacion": "Cambia los objetos de los pedestales de la sala por otros",
	"piedra_filosofal_menor": "Cura un corazón entero",
	"saco_de_polvora": "Suelta una bomba gratis a tus pies",
	"escudo_de_vidrio": "Invulnerable 5 s",
	"lagrima_de_dragon": "8 lágrimas dobles en todas direcciones, con tus efectos",
	"brujula_de_azufre": "Revela el mapa de la planta, sala secreta incluida",
	"campana_de_bronce": "Confunde y ralentiza a todos los enemigos 4 s",
	"espejo_de_plata": "Convierte las balas enemigas en vuelo en lágrimas tuyas dirigidas a los enemigos",
	"bolsa_de_la_suerte": "Da entre 3 y 7 monedas",
	"soplo_de_ceniza": "Confunde y frena a la mitad a los enemigos a menos de 200 px durante 3,5 s",
}

const STATS: Array[Array] = [
	["hearts", "corazón máx.", 1.0], ["heal", "cura (½)", 1.0], ["damage", "daño", 1.0],
	["damage_multiplier", "daño x", 0.0], ["fire_rate", "cadencia", 1.0], ["fire_rate_multiplier", "cadencia x", 0.0],
	["shot_speed", "vel. lágrima", 1.0], ["shot_range", "alcance", 1.0], ["move_speed", "velocidad", 1.0],
	["luck", "suerte", 1.0], ["shot_size_multiplier", "tamaño x", 0.0], ["extra_shots", "lágrimas extra", 1.0],
	["give_coins", "monedas", 1.0], ["give_bombs", "bombas", 1.0], ["give_keys", "llaves", 1.0],
]

const SECTIONS: Array[Array] = [
	["Modificadores de disparo", "shot"], ["Dirección y multidisparo", "multi"],
	["Estadísticas", "stats"], ["Defensa y utilidad", "util"], ["Familiares", "familiar"],
]


func _initialize() -> void:
	var md: PackedStringArray = []
	var passives: Array = ItemTable.ITEMS.filter(func(e: Dictionary) -> bool: return not e.get("active", false))
	var actives: Array = ItemTable.ITEMS.filter(func(e: Dictionary) -> bool: return e.get("active", false))
	md.append("# Objetos de Bodegas de Ceniza\n")
	md.append("> Generado por `tools/generate_docs.gd` desde `game/item_table.gd`. No editar a mano.\n")
	md.append("%d objetos pasivos, %d activos y %d sinergias.\n" % [passives.size(), actives.size(), ItemTable.SYNERGIES.size()])
	md.append("## Cómo funcionan\n")
	md.append("- **Pasivos**: se quedan contigo toda la partida; sus efectos se suman.")
	md.append("- **Activos**: solo llevas uno; se usa con **Espacio** y se recarga limpiando salas (las rayas de la barra). Si coges otro, el anterior se queda en el pedestal.")
	md.append("- **Sinergias**: ciertas parejas de pasivos dan un bonus extra al tenerlas juntas.")
	md.append("- **Calidad** (0-4): cuanto mayor, más raro es que aparezca.")
	# Room usa autoloads: se carga en tiempo de ejecución para leer el precio de la tienda.
	var price: int = load("res://scenes/rooms/room.gd").SHOP_ITEM_PRICE
	md.append("- **Dónde salen**: Tesoro (sala dorada), Jefe (tras vencerlo), Tienda (%d monedas), Secreta." % price)
	md.append("- **Altar** (a veces): un objeto de Jefe que se paga con 1 corazón de vida (2 si es de calidad 3 o más). Nunca te deja sin el último.")
	md.append("- **Mesa de apuestas** (a veces): 3 monedas por tirada; puede dar monedas, corazón, bomba, llave, cofre o, rara vez, un objeto de Tesoro.\n")
	md.append("## Modos de disparo\n")
	md.append("Los efectos de varios objetos se combinan: unas lágrimas pueden ser a la vez teledirigidas, de fuego y explosivas.\n")
	md.append("| Modo | Qué hace | Objetos |")
	md.append("|---|---|---|")
	for m: Array in SHOT_MODES:
		var who: PackedStringArray = []
		for e: Dictionary in ItemTable.ITEMS:
			if e.get("shot_effects", []).has(m[0]):
				who.append(e["display_name"])
		md.append("| **%s** | %s | %s |" % [m[1], m[2], ", ".join(who) if not who.is_empty() else "—"])
	md.append("")
	md.append("**Multidisparo**: con 2 lágrimas salen en paralelo; con 3 o más, en abanico de 9° entre ellas. Las lágrimas extra se suman entre objetos.")
	md.append("**Direcciones**: por defecto disparas en 4 direcciones; en Opciones puedes activar 8.\n")
	for sec: Array in SECTIONS:
		var rows: Array = passives.filter(func(e: Dictionary) -> bool: return _section(e) == sec[1])
		if rows.is_empty():
			continue
		md.append("## %s (%d)\n" % [sec[0], rows.size()])
		md.append("| Objeto | Frase | Efecto | Calidad | Sale en |")
		md.append("|---|---|---|---|---|")
		for e: Dictionary in rows:
			md.append("| **%s** | %s | %s | %d | %s |" % [e["display_name"], e["description"], _effect(e), e.get("quality", 1), _pools(e)])
		md.append("")
	md.append("## Objetos activos (%d)\n" % actives.size())
	md.append("| Objeto | Qué hace | Carga (salas) | Sale en |")
	md.append("|---|---|---|---|")
	for e: Dictionary in actives:
		md.append("| **%s** | %s | %d | %s |" % [e["display_name"], ACTIVE_DETAILS.get(e["id"], e["description"]), e.get("charge", 0), _pools(e)])
	md.append("")
	md.append("## Reactivos (%d)\n" % Reagents.LIST.size())
	md.append("Frascos de un solo uso que se beben con **Q** (LB en el mando). Salen en las recompensas de las salas y los cofres (poco), en la tienda (4 monedas) y en la sala secreta. Se lleva uno (dos con la Faltriquera de vidrio) y, con el cupo lleno, no se puede coger otro.")
	md.append("Aparecen **sin identificar**: cada partida reparte por semilla un color y una marca a cada reactivo, y solo se sabe qué es al beberlo (o con la Tabla de afinidades). La pausa muestra los frascos de la partida y la galería los bebidos alguna vez.\n")
	md.append("| Reactivo | Qué hace |")
	md.append("|---|---|")
	TranslationServer.set_locale("es")
	for def: Dictionary in Reagents.LIST:
		var rid: String = String(def["id"]).to_upper()
		md.append("| **%s**%s | %s |" % [tr("REAGENT_%s_NAME" % rid), " (malo)" if def.get("bad", false) else "", tr("REAGENT_%s_EFFECT" % rid)])
	md.append("")
	md.append("## Sinergias (%d)\n" % ItemTable.SYNERGIES.size())
	md.append("| Sinergia | Requiere | Bonus |")
	md.append("|---|---|---|")
	for s: Dictionary in ItemTable.SYNERGIES:
		var names: PackedStringArray = []
		for id: String in s["ids"]:
			names.append(_name(id))
		md.append("| **%s** | %s | %s |" % [s["name"], " + ".join(names), _effect(s)])
	md.append("")
	var f: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(md))
	f.close()
	print("[docs] escrito %s" % OUT)
	quit()


func _section(e: Dictionary) -> String:
	if e.has("familiar"):
		return "familiar"
	if e.has("shot_effects"):
		return "shot"
	if e.has("extra_shots") or e.get("flags", []).has("rear_shot") or e.get("flags", []).has("four_way"):
		return "multi"
	if e.has("flags") or e.has("give_coins") or e.has("give_bombs") or e.has("give_keys"):
		return "util"
	return "stats"


func _effect(e: Dictionary) -> String:
	var parts: PackedStringArray = []
	for m: Array in SHOT_MODES:
		if e.get("shot_effects", []).has(m[0]):
			parts.append("lágrimas: %s" % String(m[1]).to_lower())
	for st: Array in STATS:
		if not e.has(st[0]):
			continue
		var v: float = float(e[st[0]])
		if st[2] == 0.0:
			parts.append("%s%s" % [st[1], _num(v)])
		else:
			parts.append("%s%s %s" % ["+" if v > 0 else "", _num(v), st[1]])
	for fl: String in e.get("flags", []):
		if FLAGS.has(fl):
			parts.append(String(FLAGS[fl]).to_lower())
	if e.has("familiar"):
		parts.append("familiar que gira y bloquea balas" if e["familiar"] == "orbital" else "familiar que dispara contigo")
	if e.get("flying", false):
		parts.append("vuelas sobre rocas, pinchos y fosos")
	return ", ".join(parts) if not parts.is_empty() else "—"


func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else ("%.2f" % v).rstrip("0").replace(".", ",")


func _pools(e: Dictionary) -> String:
	var names: Dictionary = {"treasure": "Tesoro", "boss": "Jefe", "shop": "Tienda", "secret": "Secreta"}
	var out: PackedStringArray = []
	for p: String in e.get("pools", ["treasure"]):
		out.append(names[p])
	return ", ".join(out)


func _name(id: String) -> String:
	for e: Dictionary in ItemTable.ITEMS:
		if e["id"] == id:
			return e["display_name"]
	return id
