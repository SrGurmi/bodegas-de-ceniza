class_name ProjectilePool
extends Node2D
## Pool de proyectiles: ni `instantiate` ni `queue_free` por disparo.

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectiles/projectile.tscn")

@export var initial_size: int = 96
@export var player_shots: bool = true

var _free: Array[Projectile] = []
var _all: Array[Projectile] = []


func _ready() -> void:
	for i: int in initial_size:
		_free.append(_create())


func active_count() -> int:
	return _all.size() - _free.size()


func acquire() -> Projectile:
	if _free.is_empty():
		_free.append(_create())
	return _free.pop_back()


func fire(pos: Vector2, vel: Vector2, dmg: float, shot_range: float, size: float, mods: Array = []) -> Projectile:
	var p: Projectile = acquire()
	p.mods = mods
	p.launch(pos, vel, dmg, shot_range, size, player_shots)
	for mod: Variant in mods:
		mod.on_fire(p)
	return p


func release_all() -> void:
	for p: Projectile in _all:
		if p.active:
			p.release()


func _create() -> Projectile:
	var p: Projectile = PROJECTILE_SCENE.instantiate()
	p.released.connect(_on_released)
	add_child(p)
	_all.append(p)
	return p


func _on_released(p: Projectile) -> void:
	_free.append(p)
