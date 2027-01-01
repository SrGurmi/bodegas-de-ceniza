class_name I18n
extends RefCounted
## Idiomas del juego. Los textos de interfaz se traducen con `tr("CLAVE")` desde
## `i18n/textos.csv` (columnas es, en). Objetos, sinergias, plantas, jefes, logros, aprendices y
## enemigos se traducen por id
## desde `i18n/contenido.csv` (columna en); en español se usa el texto original del código
## (`game/item_table.gd`, `SpritesWorld.THEMES`, cada jefe).

const LANGUAGES: Array[String] = ["es", "en"]
const LANGUAGE_NAMES: Array[String] = ["Español", "English"]


## Idioma del sistema si está disponible; si no, inglés.
static func system_language() -> String:
	var lang: String = OS.get_locale_language()
	return lang if LANGUAGES.has(lang) else "en"


static func is_spanish() -> bool:
	return TranslationServer.get_locale().begins_with("es")


static func item_name(item: ItemData) -> String:
	return _by_id("ITEM_%s_NAME" % String(item.id).to_upper(), item.display_name)


static func item_description(item: ItemData) -> String:
	return _by_id("ITEM_%s_DESC" % String(item.id).to_upper(), item.description)


## Nombre de una sinergia a partir del nombre original (el que emite Events.synergy_activated).
static func synergy_name(original: String) -> String:
	for def: Dictionary in ItemTable.SYNERGIES:
		if def["name"] == original:
			return _by_id("SYNERGY_%s" % String(def["id"]).to_upper(), original)
	return original


## Nombre de la planta (los temas de SpritesWorld guardan el original en español).
static func floor_name(floor_number: int) -> String:
	var original: String = SpritesWorld.theme(floor_number)["name"]
	return _by_id("FLOOR_NAME_%d" % clampi(floor_number, 1, SpritesWorld.THEMES.size()), original)


## Nombre de un jefe a partir del original ("Gran Alambique" -> BOSS_GRAN_ALAMBIQUE).
static func boss_name(original: String) -> String:
	return _by_id("BOSS_" + original.to_upper().replace(" ", "_"), original)


## Nombre y descripción de un logro (`Achievements.LIST`).
static func achievement_name(def: Dictionary) -> String:
	return _by_id("ACH_%s_NAME" % String(def["id"]).to_upper(), def["name"])


static func achievement_desc(def: Dictionary) -> String:
	return _by_id("ACH_%s_DESC" % String(def["id"]).to_upper(), def["desc"])


## Título y descripción de un aprendiz (`Characters.LIST`; el nombre propio no se traduce).
static func character_title(def: Dictionary) -> String:
	return _by_id("CHAR_%s_TITLE" % String(def["id"]).to_upper(), def["title"])


static func character_desc(def: Dictionary) -> String:
	return _by_id("CHAR_%s_DESC" % String(def["id"]).to_upper(), def["desc"])


## Historia de una línea de un aprendiz ("" si no tiene).
static func character_story(def: Dictionary) -> String:
	if not def.has("story"):
		return ""
	return _by_id("CHAR_%s_STORY" % String(def["id"]).to_upper(), def["story"])


static func enemy_name(enemy: EnemyData) -> String:
	return _by_id("ENEMY_%s_NAME" % String(enemy.id).to_upper(), enemy.display_name)


static func _by_id(key: String, original: String) -> String:
	if is_spanish():
		return original
	var t: String = TranslationServer.translate(key)
	return original if t == key else t
