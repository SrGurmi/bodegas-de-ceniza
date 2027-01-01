class_name BossAtanorNegro
extends BossAtanor
## Atanor Negro: variante rara del Atanor (planta 4), el horno en su fase de nigredo. No embiste:
## avanza despacio y abre géiseres (líneas de avisos que se encienden en llamas frías una tras
## otra hacia Nix) y da pisotones con dos anillos, uno lento y otro rápido desfasado.
## Fase 2: géiseres en cinco líneas, anillos mayores y lluvia de brasas en cruz sobre Nix.

const COLD_FIRE: Color = Color("8a6aff")

var _second_ring: bool = false


func _init() -> void:
	super()
	boss_name = "Atanor Negro"
	variant = true
	max_hp = 320.0
	gore = Color("6a4aa0")


func _build_textures() -> Dictionary:
	return {
		"normal": SpritesBosses.boss("atanor_negro", 1).texture(),
		"phase2": SpritesBosses.boss("atanor_negro", 2).texture(),
		"flash": PixelArt.silhouette(SpritesBosses.boss("atanor_negro", 1).img, Color.WHITE),
	}


func _phase_1(delta: float) -> void:
	_cycle(delta, 1.5, 0.0, false)


func _phase_2(delta: float) -> void:
	if state == &"roar":
		desired = Vector2.ZERO
		if state_time > 0.8:
			enter(&"idle")
		return
	_cycle(delta, 1.0, 0.0, true)


func _cycle(_delta: float, rest: float, _charge_speed: float, enraged: bool) -> void:
	match state:
		&"idle":
			desired = dir_to_player() * 26.0
			if state_time >= rest:
				_attacks += 1
				if enraged and _attacks % 3 == 0:
					enter(&"embers")
				else:
					enter(&"geyser" if _attacks % 2 == 1 else &"stomp")
		&"geyser":
			desired = Vector2.ZERO
			sprite.position.x = sin(state_time * 60.0) * 1.5
			if state_time >= 0.4:
				sprite.position.x = 0.0
				_geysers(5 if enraged else 3, 30.0 if enraged else 24.0)
				enter(&"idle")
		&"stomp":
			desired = Vector2.ZERO
			if state_time >= 0.35 and not _second_ring:
				_squash = 1.6
				Events.camera_shake_requested.emit(5.0)
				Audio.play(&"rock_break", -4.0, 0.5)
				Fx.dust(global_position, 12)
				ring(14 if enraged else 10, 100.0, rng.randf() * TAU)
				_second_ring = true
			if state_time >= 0.65 and _second_ring:
				var n: int = 14 if enraged else 10
				ring(n, 185.0, rng.randf() * TAU + PI / n)
				_second_ring = false
				enter(&"stun")
		&"stun":
			desired = Vector2.ZERO
			if state_time >= (0.4 if enraged else 0.7):
				enter(&"idle")
		&"embers":
			desired = Vector2.ZERO
			if state_time >= 0.35:
				var target: Vector2 = player.global_position
				for off: Vector2 in [Vector2.ZERO, Vector2(52, 0), Vector2(-52, 0), Vector2(0, 52), Vector2(0, -52)]:
					var ember: Ember = Ember.new()
					get_parent().add_child(ember)
					ember.global_position = _clamp_to_room(target + off)
				Audio.play(&"explosion", -12.0, 1.5)
				_squash = 1.0
				enter(&"idle")


## Géiseres: `lines` líneas en abanico hacia Nix; cada aviso se enciende un poco después que
## el anterior, como una grieta que avanza por el suelo.
func _geysers(lines: int, spread_deg: float) -> void:
	var base: Vector2 = dir_to_player()
	for l: int in lines:
		var a: float = deg_to_rad(-spread_deg * (lines - 1) * 0.5 + spread_deg * l)
		var dir: Vector2 = base.rotated(a)
		for k: int in 7:
			var pos: Vector2 = global_position + dir * (radius + 14.0 + 26.0 * k)
			if _clamp_to_room(pos).distance_to(pos) > 1.0:
				break
			var m: BossMark = BossMark.place(self, pos, BossMark.Kind.FIRE)
			m.color = COLD_FIRE
			m.radius = 10.0
			m.delay = 0.5 + 0.09 * k
			m.fire_lifetime = 1.4
			m.fire_tint = COLD_FIRE
	Audio.play(&"rock_break", -8.0, 0.4)
	_squash = 1.0
