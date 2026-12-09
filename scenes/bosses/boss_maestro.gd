class_name BossMaestro
extends Boss
## Maestro Hueco (planta 3). Flota, se teletransporta y lanza calaveras que persiguen.
## Fase 2: invoca homúnculos y lanza chorros en cruz que giran.

var _cast: int = 0
var _cross_angle: float = 0.0
var _seek: Array = []


func _init() -> void:
	boss_name = "Maestro Hueco"
	max_hp = 300.0
	radius = 20.0
	flying = true
	gore = Color("7ee08a")


func _build_textures() -> Dictionary:
	return {
		"normal": SpritesBosses.boss("maestro", 1).texture(),
		"phase2": SpritesBosses.boss("maestro", 2).texture(),
		"flash": PixelArt.silhouette(SpritesBosses.boss("maestro", 1).img, Color.WHITE),
	}


func _ready() -> void:
	super._ready()
	_seek = [ShotModifier.create(&"seek_player")]


func _on_phase_two() -> void:
	sprite.texture = _textures["phase2"]
	gore = Color("ff7a3a")
	summon(&"homunculo", 1)


func _phase_1(delta: float) -> void:
	_cycle(delta, 2.0, false)


func _phase_2(delta: float) -> void:
	if state == &"roar":
		desired = Vector2.ZERO
		if state_time > 0.8:
			enter(&"idle")
		return
	_cycle(delta, 1.4, true)


func _cycle(_delta: float, rest: float, enraged: bool) -> void:
	match state:
		&"idle":
			desired = dir_to_player() * 40.0
			if state_time >= rest:
				_cast += 1
				if enraged and _cast % 3 == 0:
					enter(&"cross")
				else:
					enter(&"vanish")
		&"vanish":
			desired = Vector2.ZERO
			sprite.modulate.a = 1.0 - clampf(state_time / 0.35, 0.0, 1.0)
			if state_time >= 0.35:
				global_position = room_point(rng.randf_range(0.1, 0.9), rng.randf_range(0.15, 0.85))
				Fx.burst(global_position + Vector2(0, -30), Color(0.6, 0.4, 0.9), 16, 90.0, 2.0, 0.5)
				enter(&"appear")
		&"appear":
			sprite.modulate.a = clampf(state_time / 0.3, 0.0, 1.0)
			if state_time >= 0.45:
				sprite.modulate.a = 1.0
				if _cast % 2 == 0:
					ring(12 if enraged else 10, 150.0, rng.randf() * TAU)
				else:
					for i: int in (4 if enraged else 3):
						var d: Vector2 = dir_to_player().rotated(deg_to_rad(-30.0 + 20.0 * i))
						shoot(d, 140.0, 1.6, _seek)
					Audio.play(&"enemy_shoot", -6.0, 0.6)
				if enraged and minions() < 2 and _cast % 4 == 1:
					summon(&"homunculo", 1)
				enter(&"idle")
		&"cross":
			desired = Vector2.ZERO
			if fmod(state_time, 0.12) < get_physics_process_delta_time():
				_cross_angle += 0.16
				for i: int in 4:
					shoot(Vector2.from_angle(_cross_angle + PI * 0.5 * i), 200.0, 1.2)
			if state_time >= 2.2:
				enter(&"idle")
