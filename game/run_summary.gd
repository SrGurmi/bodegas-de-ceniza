class_name RunSummary
extends RefCounted
## Datos del resumen de fin de partida que no guarda nadie más: la causa de la muerte.
## `Player.hurt` apunta en `Game.last_hit` quién dio el último golpe; aquí se traduce a nombre
## e icono para la pantalla final.

## Peligros sin autor con texto propio (clave CAUSE_<ID>).
const HAZARDS: Array[StringName] = [&"spikes", &"fire", &"bomb"]


## Causa a partir del autor de un golpe: un EnemyData (disparo, contacto o brasas de un
## enemigo), un Enemy o Boss, o el nombre de un peligro (&"spikes", &"bomb"). Sin autor (golpes
## de los jefes, que no lo indican), se atribuye al jefe de la sala si lo hay.
static func cause_from(source: Variant, tree: SceneTree) -> Dictionary:
	if source is Enemy:
		source = (source as Enemy).data
	if source is EnemyData:
		return {"kind": "enemy", "data": source}
	if source is Boss:
		return _boss_cause(source as Boss)
	if source is StringName or source is String:
		if HAZARDS.has(StringName(source)):
			return {"kind": "hazard", "id": StringName(source)}
	if tree != null:
		for n: Node in tree.get_nodes_in_group(&"boss"):
			if n is Boss and is_instance_valid(n) and not n.is_queued_for_deletion():
				return _boss_cause(n as Boss)
	return {"kind": "unknown"}


static func _boss_cause(boss: Boss) -> Dictionary:
	var icon: Texture2D = boss.sprite.texture if boss.sprite != null else null
	if boss.has_method("_current_texture") and boss.sprite != null:
		icon = boss._current_texture()
	return {"kind": "boss", "name": boss.boss_name, "icon": icon}


## Nombre de la causa, traducido.
static func cause_name(cause: Dictionary) -> String:
	match String(cause.get("kind", "")):
		"enemy":
			return I18n.enemy_name(cause["data"] as EnemyData)
		"boss":
			return I18n.boss_name(String(cause["name"]))
		"hazard":
			return TranslationServer.translate("CAUSE_" + String(cause["id"]).to_upper())
	return TranslationServer.translate("CAUSE_UNKNOWN")


## Icono de la causa (null si no tiene).
static func cause_icon(cause: Dictionary) -> Texture2D:
	match String(cause.get("kind", "")):
		"enemy":
			return Art.tex(StringName("enemy_" + (cause["data"] as EnemyData).sprite_id))
		"boss":
			return cause.get("icon") as Texture2D
		"hazard":
			match StringName(cause["id"]):
				&"bomb": return Art.tex(&"pickup_bomb_lit")
				&"fire": return Art.tex(&"torch_0")
	return null
