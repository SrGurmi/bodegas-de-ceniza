class_name BossAtanor
extends Boss
## Atanor (planta 4). Embiste dejando un rastro de fuego y lanza lluvias de brasas.
## Fase 2: embestidas más rápidas, anillos al chocar y más brasas.

var _charge_dir: Vector2 = Vector2.ZERO
var _trail_dist: float = 0.0
var _attacks: int = 0


func _init() -> void:
	boss_name = "Atanor"
	max_hp = 310.0
	radius = 28.0
	gore = Color("e07a3a")


func _build_textures() -> Dictionary:
	return {
		"normal": SpritesBosses.boss("atanor", 1).texture(),
		"phase2": SpritesBosses.boss("atanor", 2).texture(),
		"flash": PixelArt.silhouette(SpritesBosses.boss("atanor", 1).img, Color.WHITE),
	}


func _on_phase_two() -> void:
	sprite.texture = _textures["phase2"]


func _phase_1(delta: float) -> void:
	_cycle(delta, 1.6, 320.0, false)


func _phase_2(delta: float) -> void:
	if state == &"roar":
		desired = Vector2.ZERO
		if state_time > 0.8:
			enter(&"idle")
		return
	_cycle(delta, 1.0, 420.0, true)


func _cycle(delta: float, rest: float, charge_speed: float, enraged: bool) -> void:
	match state:
		&"idle":
			desired = dir_to_player() * 30.0
			if state_time >= rest:
				_attacks += 1
				enter(&"embers" if _attacks % 3 == 0 else &"windup")
		&"windup":
			desired = Vector2.ZERO
			sprite.position.x = sin(state_time * 70.0) * 2.0
			if state_time >= 0.55:
				sprite.position.x = 0.0
				_charge_dir = dir_to_player()
				_trail_dist = 0.0
				enter(&"charge")
		&"charge":
			desired = _charge_dir * charge_speed
			velocity = desired
			_trail_dist += charge_speed * delta
			if _trail_dist >= 26.0:
				_trail_dist = 0.0
				var fire: FireHazard = FireHazard.new()
				fire.lifetime = 3.0 if enraged else 2.2
				get_parent().add_child(fire)
				fire.global_position = global_position
			if (is_on_wall() and state_time > 0.15) or state_time > 2.0:
				Events.camera_shake_requested.emit(7.0)
				Audio.play(&"rock_break", -2.0, 0.5)
				ring(14 if enraged else 8, 180.0, rng.randf() * TAU)
				enter(&"stun")
		&"stun":
			desired = Vector2.ZERO
			if state_time >= (0.5 if enraged else 0.9):
				enter(&"idle")
		&"embers":
			desired = Vector2.ZERO
			if state_time >= 0.35:
				var count: int = 8 if enraged else 5
				for i: int in count:
					var ember: Ember = Ember.new()
					get_parent().add_child(ember)
					var spread: float = 0.0 if i == 0 else 70.0
					ember.global_position = _clamp_to_room(player.global_position + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread)))
				Audio.play(&"explosion", -12.0, 1.5)
				_squash = 1.0
				enter(&"idle")
