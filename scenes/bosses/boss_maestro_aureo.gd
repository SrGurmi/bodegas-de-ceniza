class_name BossMaestroAureo
extends BossMaestro
## Maestro Áureo: variante rara del Maestro Hueco (planta 3). En vez de calaveras que persiguen,
## traza círculos de transmutación alrededor de Nix (un anillo de oro que se cierra hacia él,
## con un hueco para escapar) y lanza lanzas: ráfagas de cinco gotas en fila.
## Fase 2: se teletransporta antes de cada ataque, círculos dobles y lanzas triples.

const GOLD: Color = Color("f0c548")

var _circles: int = 0
var _lance_left: int = 0
var _lance_dirs: Array[Vector2] = []


func _init() -> void:
	super()
	boss_name = "Maestro Áureo"
	variant = true
	max_hp = 310.0
	gore = Color("f0c548")


func _build_textures() -> Dictionary:
	return {
		"normal": SpritesBosses.boss("maestro_aureo", 1).texture(),
		"phase2": SpritesBosses.boss("maestro_aureo", 2).texture(),
		"flash": PixelArt.silhouette(SpritesBosses.boss("maestro_aureo", 1).img, Color.WHITE),
	}


func _on_phase_two() -> void:
	sprite.texture = _textures["phase2"]
	gore = Color("fff0a0")
	sprite.modulate.a = 1.0
	_lance_dirs.clear()
	_circles = 0
	summon(&"chispa_errante", 2)


func _cycle(_delta: float, rest: float, enraged: bool) -> void:
	match state:
		&"idle":
			desired = dir_to_player() * 30.0
			if state_time >= rest:
				_cast += 1
				enter(&"vanish" if enraged else _next_attack())
		&"vanish":
			desired = Vector2.ZERO
			sprite.modulate.a = 1.0 - clampf(state_time / 0.3, 0.0, 1.0)
			if state_time >= 0.3:
				global_position = room_point(rng.randf_range(0.1, 0.9), rng.randf_range(0.1, 0.5))
				Fx.burst(global_position + Vector2(0, -30), GOLD, 16, 90.0, 2.0, 0.5)
				enter(&"appear")
		&"appear":
			sprite.modulate.a = clampf(state_time / 0.3, 0.0, 1.0)
			if state_time >= 0.35:
				sprite.modulate.a = 1.0
				if minions() < 2 and _cast % 4 == 0:
					summon(&"chispa_errante", 1)
				enter(_next_attack())
		&"circle":
			desired = Vector2.ZERO
			if state_time >= 0.2 and _circles == 0:
				_circle(118.0, 16)
				_circles = 1
			if enraged and state_time >= 0.75 and _circles == 1:
				_circle(150.0, 20)
				_circles = 2
			if state_time >= (1.2 if enraged else 0.7):
				_circles = 0
				enter(&"idle")
		&"lance":
			desired = Vector2.ZERO
			if state_time >= 0.4 and _lance_dirs.is_empty():
				var base: Vector2 = dir_to_player()
				_lance_dirs.append(base)
				if enraged:
					_lance_dirs.append(base.rotated(deg_to_rad(28.0)))
					_lance_dirs.append(base.rotated(deg_to_rad(-28.0)))
				_lance_left = 5
			if not _lance_dirs.is_empty() and _lance_left > 0 and fmod(state_time, 0.09) < get_physics_process_delta_time():
				for d: Vector2 in _lance_dirs:
					shoot(d, 230.0, 1.4)
				Audio.play(&"enemy_shoot", -10.0, 1.1)
				_lance_left -= 1
			if state_time >= 1.1:
				_lance_dirs.clear()
				enter(&"idle")


func _next_attack() -> StringName:
	return &"circle" if _cast % 2 == 1 else &"lance"


## Círculo de transmutación: `count` gotas en un anillo de radio `r` alrededor de Nix que
## avanzan hacia el centro. Faltan tres seguidas: por ahí se sale.
func _circle(r: float, count: int) -> void:
	var center: Vector2 = player.global_position
	var gap: int = rng.randi_range(0, count - 1)
	var base: float = rng.randf() * TAU
	for i: int in count:
		if absi(i - gap) <= 1 or absi(i - gap) == count - 1:
			continue
		var dir: Vector2 = Vector2.from_angle(base + TAU * i / count)
		shoot(-dir, 72.0, 1.3, [], center + dir * r)
	Fx.flash(center, GOLD, r * 0.6, 0.3)
	Audio.play(&"enemy_shoot", -6.0, 0.7)
	_squash = 1.0
