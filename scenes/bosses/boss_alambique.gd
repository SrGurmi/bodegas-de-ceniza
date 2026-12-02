class_name BossAlambique
extends Boss
## Gran Alambique (planta 2). Se desliza despacio y alterna abanicos y espirales de reactivo.
## Fase 2: espirales dobles, más rápido y destila retortas que disparan.

var _attack: int = 0
var _goal: Vector2 = Vector2.ZERO
var _spiral_angle: float = 0.0


func _init() -> void:
	boss_name = "Gran Alambique"
	max_hp = 280.0
	radius = 28.0
	gore = Color("9b5cc4")


func _build_textures() -> Dictionary:
	return {
		"normal": SpritesBosses.boss("alambique", 1).texture(),
		"phase2": SpritesBosses.boss("alambique", 2).texture(),
		"flash": PixelArt.silhouette(SpritesBosses.boss("alambique", 1).img, Color.WHITE),
	}


func _on_phase_two() -> void:
	sprite.texture = _textures["phase2"]
	gore = Color("d9454f")


func _phase_1(delta: float) -> void:
	_cycle(delta, 1.7, false)


func _phase_2(delta: float) -> void:
	if state == &"roar":
		desired = Vector2.ZERO
		if state_time > 0.8:
			enter(&"idle")
		return
	_cycle(delta, 1.15, true)


func _cycle(_delta: float, rest: float, enraged: bool) -> void:
	match state:
		&"idle":
			if _goal == Vector2.ZERO or global_position.distance_to(_goal) < 12.0:
				_goal = room_point(rng.randf_range(0.15, 0.85), rng.randf_range(0.1, 0.45))
			desired = (_goal - global_position).normalized() * (55.0 if enraged else 35.0)
			if state_time >= rest:
				_attack += 1
				enter(&"spiral" if _attack % 2 == 0 else &"fan")
		&"fan":
			desired = Vector2.ZERO
			if state_time >= 0.3:
				fan(7 if enraged else 5, 70.0 if enraged else 50.0, 210.0)
				if enraged and _attack % 3 == 0 and minions() < 2:
					summon(&"retorta", 1)
				enter(&"idle")
		&"spiral":
			desired = Vector2.ZERO
			if fmod(state_time, 0.14) < get_physics_process_delta_time():
				_spiral_angle += 0.35
				var arms: int = 6 if enraged else 4
				for i: int in arms:
					shoot(Vector2.from_angle(_spiral_angle + TAU * i / arms), 160.0, 1.3)
					if enraged:
						shoot(Vector2.from_angle(-_spiral_angle + TAU * i / arms), 130.0, 1.1)
				Audio.play(&"enemy_shoot", -14.0, 1.2)
			if state_time >= (1.6 if enraged else 1.2):
				enter(&"idle")
