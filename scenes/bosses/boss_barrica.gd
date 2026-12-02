class_name BossBarrica
extends Boss
## Barrica Madre (planta 1). Salta hacia Nix y al caer suelta un anillo de disparos.
## Fase 2: revienta el barril, salta más rápido, anillos mayores y escupe limos.

var _jumps: int = 0
var _target: Vector2 = Vector2.ZERO


func _init() -> void:
	boss_name = "Barrica Madre"
	max_hp = 240.0
	radius = 26.0
	gore = Color("9b5cc4")


func _build_textures() -> Dictionary:
	return {
		"normal": SpritesBosses.boss("barrica", 1).texture(),
		"phase2": SpritesBosses.boss("barrica", 2).texture(),
		"flash": PixelArt.silhouette(SpritesBosses.boss("barrica", 1).img, Color.WHITE),
		"flash2": PixelArt.silhouette(SpritesBosses.boss("barrica", 2).img, Color.WHITE),
	}


func _on_phase_two() -> void:
	_textures["flash"] = _textures["flash2"]
	sprite.texture = _textures["phase2"]
	Fx.burst(global_position + Vector2(0, -20), Color("9a6438"), 24, 200.0, 3.0, 0.7, 80.0)
	summon(&"limo_de_barril", 2)


func _phase_1(delta: float) -> void:
	_cycle(delta, 0.9, 0.75, 8)


func _phase_2(delta: float) -> void:
	if state == &"roar":
		desired = Vector2.ZERO
		if state_time > 0.8:
			enter(&"idle")
		return
	_cycle(delta, 0.45, 0.6, 12)


func _cycle(_delta: float, idle_time: float, jump_time: float, ring_count: int) -> void:
	match state:
		&"idle":
			desired = dir_to_player() * (30.0 if phase == 2 else 0.0)
			if state_time >= idle_time:
				_target = _clamp_to_room(player.global_position)
				enter(&"jump")
		&"jump":
			var k: float = clampf(state_time / jump_time, 0.0, 1.0)
			desired = (_target - global_position) / maxf(0.05, jump_time - state_time) if k < 1.0 else Vector2.ZERO
			desired = desired.limit_length(420.0)
			sprite.position.y = radius * 0.4 - sin(k * PI) * 60.0
			shadow.scale = Vector2.ONE * (radius / 16.0) * (1.0 - sin(k * PI) * 0.4)
			collision_mask = Layers.WORLD | Layers.DOOR
			if k >= 1.0:
				sprite.position.y = radius * 0.4
				collision_mask = Layers.GROUND_ENEMY_MASK
				_land(ring_count)
				enter(&"idle")


func _land(ring_count: int) -> void:
	_jumps += 1
	_squash = 1.6
	Events.camera_shake_requested.emit(5.0)
	Fx.dust(global_position, 14)
	Audio.play(&"rock_break", -4.0, 0.6)
	ring(ring_count, 170.0, rng.randf() * TAU)
	if phase == 2:
		fan(3, 30.0, 230.0)
	var every: int = 2 if phase == 2 else 3
	if _jumps % every == 0 and minions() < 4:
		summon(&"limo_de_barril", 1 if phase == 1 else 2)
