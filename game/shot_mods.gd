class_name ShotMods
extends RefCounted
## Implementaciones de los modificadores de disparo de los objetos.

const NAMES: Array[StringName] = [&"homing", &"piercing", &"spectral", &"bounce", &"split", &"burn",
	&"poison", &"slow", &"explode", &"chain", &"wave", &"boomerang", &"grow", &"crit", &"seek_player",
	&"accelerate", &"mine", &"ricochet", &"knockback", &"confuse", &"midas", &"leech", &"orbit"]


static func build(name: StringName) -> ShotModifier:
	match name:
		&"homing": return Homing.new()
		&"piercing": return Piercing.new()
		&"spectral": return Spectral.new()
		&"bounce": return Bounce.new()
		&"split": return Split.new()
		&"burn": return Status.new(&"burn")
		&"poison": return Status.new(&"poison")
		&"slow": return Status.new(&"slow")
		&"explode": return Explode.new()
		&"chain": return Chain.new()
		&"wave": return Wave.new()
		&"boomerang": return Boomerang.new()
		&"grow": return Grow.new()
		&"crit": return Crit.new()
		&"seek_player": return SeekPlayer.new()
		&"accelerate": return Accelerate.new()
		&"mine": return Mine.new()
		&"ricochet": return Ricochet.new()
		&"knockback": return Knockback.new()
		&"confuse": return Status.new(&"confuse")
		&"midas": return Midas.new()
		&"leech": return Leech.new()
		&"orbit": return Orbit.new()
	push_warning("ShotMods: modificador desconocido '%s'" % name)
	return null


static func nearest_enemy(from: Vector2, max_dist: float, tree: SceneTree, skip: Array = []) -> Node2D:
	var best: Node2D = null
	var best_d: float = max_dist
	for e: Node in tree.get_nodes_in_group(&"enemies"):
		var n: Node2D = e as Node2D
		if n == null or n.is_queued_for_deletion() or skip.has(n):
			continue
		if n.has_method("is_targetable") and not n.is_targetable():
			continue
		var d: float = n.global_position.distance_to(from)
		if d < best_d:
			best_d = d
			best = n
	return best


## Teledirigida: al salir elige el enemigo más a mano en la dirección en la que se apunta (un
## cono delante, no el más cercano en cualquier sitio) y gira hacia él con un giro máximo por
## segundo. Apunta al cuerpo dibujado (sigue a los que saltan o vuelan) con algo de adelanto.
## No orbita: si el objetivo queda detrás o ya ha girado demasiado, sigue recta.
class Homing extends ShotModifier:
	## Giro máximo (rad/s) y giro total antes de rendirse (rad).
	const TURN: float = 3.6
	const MAX_TOTAL_TURN: float = PI * 0.85
	const RANGE: float = 260.0
	## Mitad del cono de elección, medido desde la dirección del disparo.
	const CONE: float = PI * 0.33
	## Más allá de este ángulo el objetivo ha quedado atrás: se deja de girar.
	const GIVE_UP: float = PI * 0.6
	## Fracción del adelanto (0 = apunta adonde está; 1 = adonde estará al llegar).
	const LEAD: float = 0.6

	func on_fire(p: Projectile) -> void:
		p.data["home_aim"] = p.velocity.normalized()

	func on_physics(p: Projectile, delta: float) -> void:
		if p.data.get("home_done", false):
			return
		var target: Node2D = p.data.get("home_target") as Node2D if is_instance_valid(p.data.get("home_target")) else null
		if target == null or target.is_queued_for_deletion() or (target.has_method("is_targetable") and not target.is_targetable()):
			var aim: Vector2 = p.data.get("home_aim", p.velocity.normalized())
			target = Homing.pick_target(p.global_position, aim, p.get_tree())
			p.data["home_target"] = target
			if target == null:
				return
		var speed: float = p.velocity.length()
		var dir: Vector2 = p.velocity.normalized()
		var to: Vector2 = Homing.aim_point(target, p.global_position, speed) - p.global_position
		var ang: float = dir.angle_to(to)
		if absf(ang) > GIVE_UP:
			p.data["home_done"] = true
			return
		var step: float = clampf(ang, -TURN * delta, TURN * delta)
		var total: float = float(p.data.get("home_turned", 0.0)) + absf(step)
		p.data["home_turned"] = total
		if total > MAX_TOTAL_TURN:
			p.data["home_done"] = true
		p.velocity = dir.rotated(step) * speed

	## El enemigo que mejor encaja con la dirección `aim` desde `from`: dentro del cono y del
	## alcance, puntuando la distancia y lo desviado que está (mejor de frente y cerca).
	static func pick_target(from: Vector2, aim: Vector2, tree: SceneTree) -> Node2D:
		var best: Node2D = null
		var best_score: float = INF
		for e: Node in tree.get_nodes_in_group(&"enemies"):
			var n: Node2D = e as Node2D
			if n == null or n.is_queued_for_deletion():
				continue
			if n.has_method("is_targetable") and not n.is_targetable():
				continue
			var to: Vector2 = Homing.body_center(n) - from
			var d: float = to.length()
			if d > RANGE:
				continue
			var off: float = absf(aim.angle_to(to)) if d > 0.001 else 0.0
			if off > CONE:
				continue
			var score: float = d * (1.0 + 2.0 * off / CONE)
			if score < best_score:
				best_score = score
				best = n
		return best

	## Centro de la zona de impacto (el sprite, que sube al saltar), o los pies si no la tiene.
	static func body_center(n: Node2D) -> Vector2:
		var hb: Variant = n.get("shot_hurtbox")
		if hb is ShotHurtbox and is_instance_valid(hb):
			return n.global_position + (hb as ShotHurtbox).rect().get_center()
		return n.global_position + Vector2(0, -10)

	## Punto al que apuntar: el centro del cuerpo con parte del adelanto por su velocidad.
	static func aim_point(n: Node2D, from: Vector2, speed: float) -> Vector2:
		var c: Vector2 = Homing.body_center(n)
		var v: Variant = n.get("velocity")
		if v is Vector2 and speed > 1.0:
			var t: float = minf(from.distance_to(c) / speed, 0.5)
			c += (v as Vector2) * t * LEAD
		return c


## Atraviesa enemigos (no muros ni rocas).
class Piercing extends ShotModifier:
	func on_hit(_p: Projectile, target: Node2D) -> bool:
		return not ShotModifier.is_enemy(target)


## Atraviesa rocas.
class Spectral extends ShotModifier:
	func on_fire(p: Projectile) -> void:
		p.collision_mask &= ~Layers.ROCK
		p.sprite.modulate.a = 0.7


## Rebota en muros y rocas hasta 3 veces.
class Bounce extends ShotModifier:
	const MAX: int = 3

	func on_hit(p: Projectile, target: Node2D) -> bool:
		if ShotModifier.is_enemy(target):
			return true
		var n: int = int(p.data.get("bounces", 0))
		if n >= MAX:
			return true
		p.data["bounces"] = n + 1
		p.reflect_off(target)
		return false


## Se parte en esquirlas al chocar.
class Split extends ShotModifier:
	func on_hit(p: Projectile, _target: Node2D) -> bool:
		_shatter(p)
		return true

	func _shatter(p: Projectile) -> void:
		if p.data.get("shard", false):
			return
		var pool: ProjectilePool = p.get_parent() as ProjectilePool
		if pool == null:
			return
		var big: bool = Game.has_flag(&"big_split")
		var count: int = 5 if big else 3
		var base: Vector2 = -p.velocity.normalized()
		for i: int in count:
			var ang: float = deg_to_rad(-60.0 + 120.0 * i / (count - 1))
			var dir: Vector2 = base.rotated(ang)
			var shard: Projectile = pool.fire(p.global_position + dir * 6.0, dir * p.velocity.length() * 0.8,
				p.damage * (0.6 if big else 0.5), 90.0, 0.6, [])
			shard.data["shard"] = true
			shard.tint(p.sprite_color)


## Aplica un estado alterado al enemigo golpeado.
class Status extends ShotModifier:
	var kind: StringName

	func _init(k: StringName) -> void:
		kind = k

	func on_hit(p: Projectile, target: Node2D) -> bool:
		if ShotModifier.is_enemy(target) and target.has_method("apply_status"):
			var mult: float = 2.0 if Game.has_flag(&"long_status") else 1.0
			match kind:
				&"burn": target.apply_status(&"burn", 2.5 * mult, maxf(1.0, p.damage * 0.35))
				&"poison": target.apply_status(&"poison", 4.0 * mult, maxf(1.0, p.damage * 0.25))
				&"slow": target.apply_status(&"slow", 2.5 * mult, 0.45)
				&"confuse":
					if randf() < 0.35 + Game.stats.luck * 0.03:
						target.apply_status(&"confuse", 2.5 * mult, 0.0)
		return true


## Pequeña explosión al chocar o caer (no daña a Nix). Con Napalm, prende fuego.
class Explode extends ShotModifier:
	const RADIUS: float = 40.0

	func on_hit(p: Projectile, _target: Node2D) -> bool:
		_boom(p)
		return true

	func on_expire(p: Projectile) -> void:
		_boom(p)

	func _boom(p: Projectile) -> void:
		if p.data.get("exploded", false):
			return
		p.data["exploded"] = true
		var pos: Vector2 = p.global_position
		var napalm: bool = Game.has_flag(&"napalm")
		var radius: float = RADIUS * (1.35 if napalm else 1.0)
		for e: Node in p.get_tree().get_nodes_in_group(&"enemies"):
			var en: Node2D = e as Node2D
			if en == null or en.global_position.distance_to(pos) > radius + 8.0:
				continue
			en.hurt(p.damage * 0.75 + 4.0, (en.global_position - pos).normalized())
			if napalm and en.has_method("apply_status"):
				en.apply_status(&"burn", 3.0, 2.0)
		Events.explosion_at.emit(pos, radius)
		Events.camera_shake_requested.emit(2.5)
		Audio.play(&"explosion", -10.0, randf_range(1.2, 1.4))


## Relámpago que salta a hasta 3 enemigos cercanos.
class Chain extends ShotModifier:
	const JUMPS: int = 3
	const RANGE: float = 120.0

	func on_hit(p: Projectile, target: Node2D) -> bool:
		if not ShotModifier.is_enemy(target):
			return true
		var hit: Array = [target]
		var points: PackedVector2Array = PackedVector2Array([target.global_position + Vector2(0, -10)])
		var from: Vector2 = target.global_position
		var slow: bool = Game.has_flag(&"chain_slow")
		for i: int in JUMPS:
			var next: Node2D = ShotMods.nearest_enemy(from, RANGE, p.get_tree(), hit)
			if next == null:
				break
			hit.append(next)
			next.hurt(p.damage * 0.5, (next.global_position - from).normalized())
			if slow and next.has_method("apply_status"):
				next.apply_status(&"slow", 2.0, 0.45)
			from = next.global_position
			points.append(from + Vector2(0, -10))
		if points.size() > 1:
			Fx.lightning(points)
		return true


## Trayectoria ondulada.
class Wave extends ShotModifier:
	const AMP: float = 14.0
	const FREQ: float = 14.0

	func on_physics(p: Projectile, delta: float) -> void:
		var perp: Vector2 = p.velocity.normalized().orthogonal()
		var phase: float = float(p.data.get("wave_sign", 1.0))
		p.global_position += perp * cos(p.lifetime * FREQ) * AMP * FREQ * delta * phase * 0.5

	func on_fire(p: Projectile) -> void:
		p.data["wave_sign"] = 1.0 if randf() < 0.5 else -1.0


## Llega a la mitad del recorrido y vuelve hacia Nix.
class Boomerang extends ShotModifier:
	func on_fire(p: Projectile) -> void:
		p.data["boom_turn"] = p.distance_left * 0.55
		p.distance_left *= 1.8

	func on_physics(p: Projectile, delta: float) -> void:
		var player: Node2D = p.get_tree().get_first_node_in_group(&"player") as Node2D
		if player == null:
			return
		var travelled: float = float(p.data.get("travelled", 0.0)) + p.velocity.length() * delta
		p.data["travelled"] = travelled
		if travelled < float(p.data.get("boom_turn", 100.0)):
			return
		var want: Vector2 = (player.global_position + Vector2(0, -18) - p.global_position)
		if want.length() < 14.0:
			p.release()
			return
		var speed: float = p.velocity.length()
		p.velocity = p.velocity.lerp(want.normalized() * speed, minf(1.0, 6.0 * delta)).normalized() * speed


## Crece y pega más cuanto más vuela.
class Grow extends ShotModifier:
	func on_physics(p: Projectile, delta: float) -> void:
		var base_size: float = float(p.data.get("base_size", p.scale.x))
		p.data["base_size"] = base_size
		var k: float = minf(1.0 + p.lifetime * 1.4, 2.4)
		p.scale = Vector2.ONE * base_size * k
		p.damage = float(p.data.get("base_damage", p.damage))
		p.data["base_damage"] = p.damage
		p.damage *= k


## Probabilidad de crítico (x3) según la suerte.
class Crit extends ShotModifier:
	func on_fire(p: Projectile) -> void:
		var chance: float = 0.12 + Game.stats.luck * 0.03
		if randf() < chance:
			p.damage *= 3.0
			p.scale *= 1.3
			p.tint(Color("ff4050"))
			p.data["crit"] = true


## Disparo enemigo que persigue a Nix (calaveras del Maestro Hueco).
class SeekPlayer extends ShotModifier:
	const TURN: float = 2.0

	func on_physics(p: Projectile, delta: float) -> void:
		if p.lifetime > 2.5:
			return
		var player: Node2D = p.get_tree().get_first_node_in_group(&"player") as Node2D
		if player == null:
			return
		var want: Vector2 = (player.global_position + Vector2(0, -12) - p.global_position).normalized()
		var speed: float = p.velocity.length()
		var dir: Vector2 = p.velocity.normalized()
		p.velocity = dir.rotated(clampf(dir.angle_to(want), -TURN * delta, TURN * delta)) * speed


## Acelera en vuelo; cuanto más rápida, más daño.
class Accelerate extends ShotModifier:
	const MAX_K: float = 2.2

	func on_fire(p: Projectile) -> void:
		p.data["base_speed"] = p.velocity.length()
		p.data["base_damage"] = p.damage

	func on_physics(p: Projectile, delta: float) -> void:
		var base: float = float(p.data.get("base_speed", 1.0))
		var speed: float = minf(p.velocity.length() * (1.0 + 1.6 * delta), base * MAX_K)
		p.velocity = p.velocity.normalized() * speed
		p.damage = float(p.data.get("base_damage", p.damage)) * (0.8 + 0.4 * speed / base)


## Al acabar el recorrido se queda flotando como una mina unos segundos.
class Mine extends ShotModifier:
	const PARK_AT: float = 30.0
	const LINGER: float = 3.0

	func on_physics(p: Projectile, _delta: float) -> void:
		if p.data.get("parked_at", -1.0) < 0.0:
			if p.distance_left <= PARK_AT:
				p.data["parked_at"] = p.lifetime
				p.velocity = Vector2.ZERO
				p.distance_left = 60.0
			return
		var t: float = p.lifetime - float(p.data["parked_at"])
		p.sprite.modulate.a = 0.6 + 0.4 * absf(sin(t * 6.0))
		if t >= LINGER:
			p.expire()


## Al dar a un enemigo rebota hacia el siguiente más cercano (2 veces, menos daño).
class Ricochet extends ShotModifier:
	const JUMPS: int = 2
	const RANGE: float = 160.0

	func on_hit(p: Projectile, target: Node2D) -> bool:
		if not ShotModifier.is_enemy(target):
			return true
		var n: int = int(p.data.get("ricochets", 0))
		if n >= JUMPS:
			return true
		var next: Node2D = ShotMods.nearest_enemy(target.global_position, RANGE, p.get_tree(), [target])
		if next == null:
			return true
		p.data["ricochets"] = n + 1
		p.damage *= 0.8
		p.distance_left = maxf(p.distance_left, RANGE)
		p.velocity = (next.global_position + Vector2(0, -10) - p.global_position).normalized() * p.velocity.length()
		return false


## Empuja con fuerza al enemigo golpeado.
class Knockback extends ShotModifier:
	func on_hit(p: Projectile, target: Node2D) -> bool:
		if ShotModifier.is_enemy(target) and target.has_method("push"):
			target.push(p.velocity.normalized() * 420.0)
		return true


## Marca al enemigo: si muere, puede soltar una moneda.
class Midas extends ShotModifier:
	func on_fire(p: Projectile) -> void:
		p.tint(Color("f0c548"))

	func on_hit(_p: Projectile, target: Node2D) -> bool:
		if ShotModifier.is_enemy(target):
			target.set_meta(&"midas", true)
		return true


## Pequeña probabilidad de curar medio corazón al golpear.
class Leech extends ShotModifier:
	func on_hit(_p: Projectile, target: Node2D) -> bool:
		if not ShotModifier.is_enemy(target):
			return true
		var player: Player = target.get_tree().get_first_node_in_group(&"player") as Player
		if player != null and player.stats.halves < player.stats.max_halves and randf() < 0.04 + Game.stats.luck * 0.005:
			player.heal(1)
			Fx.float_text(player.global_position + Vector2(0, -44), "+", Color("ff6070"))
		return true


## Da una vuelta alrededor de Nix antes de salir disparada.
class Orbit extends ShotModifier:
	const RADIUS: float = 34.0
	const SPIN: float = 7.0
	const TURNS: float = 1.0

	func on_fire(p: Projectile) -> void:
		var player: Node2D = p.get_tree().get_first_node_in_group(&"player") as Node2D
		if player == null:
			return
		p.data["orbit_angle"] = p.velocity.angle()
		p.data["orbit_left"] = TAU * TURNS
		p.data["orbit_speed"] = p.velocity.length()
		p.distance_left += RADIUS * TAU * TURNS

	func on_physics(p: Projectile, delta: float) -> void:
		var left: float = float(p.data.get("orbit_left", 0.0))
		if left <= 0.0:
			return
		var player: Node2D = p.get_tree().get_first_node_in_group(&"player") as Node2D
		if player == null:
			p.data["orbit_left"] = 0.0
			return
		var ang: float = float(p.data["orbit_angle"]) + SPIN * delta
		left -= SPIN * delta
		p.data["orbit_angle"] = ang
		p.data["orbit_left"] = left
		p.global_position = player.global_position + Vector2(0, -18) + Vector2.from_angle(ang) * RADIUS
		var tangent: Vector2 = Vector2.from_angle(ang + PI * 0.5)
		p.velocity = tangent * float(p.data["orbit_speed"]) if left > 0.0 else Vector2.from_angle(ang) * float(p.data["orbit_speed"])
