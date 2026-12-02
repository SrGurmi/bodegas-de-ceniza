class_name ShotModifier
extends RefCounted
## Modificador de disparo. Es una estrategia sin estado: el mismo objeto se comparte entre
## proyectiles, y lo que deba recordar cada lágrima va en `projectile.data`.
## Ganchos (los llama Projectile/ProjectilePool):
##   on_fire(p)            al lanzar
##   on_physics(p, delta)  cada paso de física
##   on_hit(p, target)     al chocar; devolver false mantiene vivo el proyectil
##   on_expire(p)          al agotar el alcance

var id: StringName = &""


func on_fire(_p: Projectile) -> void:
	pass


func on_physics(_p: Projectile, _delta: float) -> void:
	pass


func on_hit(_p: Projectile, _target: Node2D) -> bool:
	return true


func on_expire(_p: Projectile) -> void:
	pass


## Crea el modificador por nombre (ver ShotMods). Null si no existe.
static func create(name: StringName) -> ShotModifier:
	var m: ShotModifier = ShotMods.build(name)
	if m != null:
		m.id = name
	return m


static func is_enemy(target: Node2D) -> bool:
	return target != null and target.is_in_group(&"enemies")
