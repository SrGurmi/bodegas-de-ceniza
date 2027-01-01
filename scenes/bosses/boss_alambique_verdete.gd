class_name BossAlambiqueVerdete
extends BossAlambique
## Alambique de Verdete: variante rara del Gran Alambique (planta 2). El cobre cubierto de
## pátina ya no destila espirales: gotea condensado (avisos en el suelo que revientan en
## anillos) y suelta cortinas de gotas desde el muro con un hueco para pasar.
## Fase 2: más gotas, anillos mayores y cortinas cruzadas (desde arriba y desde un lado).

const DROP_COLOR: Color = Color("d8c040")

var _curtains: int = 0


func _init() -> void:
	super()
	boss_name = "Alambique de Verdete"
	variant = true
	max_hp = 270.0
	gore = Color("4f9a7a")


func _build_textures() -> Dictionary:
	return {
		"normal": SpritesBosses.boss("alambique_verdete", 1).texture(),
		"phase2": SpritesBosses.boss("alambique_verdete", 2).texture(),
		"flash": PixelArt.silhouette(SpritesBosses.boss("alambique_verdete", 1).img, Color.WHITE),
	}


func _on_phase_two() -> void:
	sprite.texture = _textures["phase2"]
	gore = Color("e06a2a")


func _cycle(_delta: float, rest: float, enraged: bool) -> void:
	match state:
		&"idle":
			if _goal == Vector2.ZERO or global_position.distance_to(_goal) < 12.0:
				_goal = room_point(rng.randf_range(0.15, 0.85), rng.randf_range(0.1, 0.4))
			desired = (_goal - global_position).normalized() * (50.0 if enraged else 32.0)
			if state_time >= rest:
				_attack += 1
				enter(&"curtain" if _attack % 2 == 0 else &"drip")
		&"drip":
			desired = Vector2.ZERO
			if state_time >= 0.35:
				_drip(5 if enraged else 3, 8 if enraged else 6)
				_squash = 1.0
				enter(&"idle")
		&"curtain":
			desired = Vector2.ZERO
			if state_time >= 0.3 and _curtains == 0:
				_curtain(true)
				_curtains = 1
			if enraged and state_time >= 1.0 and _curtains == 1:
				_curtain(false)
				_curtains = 2
			if state_time >= (1.4 if enraged else 0.8):
				_curtains = 0
				enter(&"idle")


## Gotas de condensado: una sobre Nix y el resto cerca; revientan en anillos al rato.
func _drip(drops: int, ring_count: int) -> void:
	for i: int in drops:
		var off: Vector2 = Vector2.ZERO if i == 0 else Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(40.0, 95.0)
		var m: BossMark = BossMark.place(self, _clamp_to_room(player.global_position + off))
		m.color = DROP_COLOR
		m.delay = 0.75 + 0.12 * i
		m.count = ring_count
		m.speed = 105.0
		m.offset = rng.randf() * TAU
	Audio.play(&"enemy_shoot", -8.0, 0.6)


## Cortina de gotas desde el muro de arriba (o desde el de la izquierda/derecha) con un hueco
## de tres gotas a la altura de Nix.
func _curtain(from_top: bool) -> void:
	var room: Node2D = get_parent().get_parent() as Node2D
	if room == null:
		return
	var inner: Rect2 = Tiles.inner_rect()
	var local_player: Vector2 = room.to_local(player.global_position)
	var n: int = 16 if from_top else 9
	var span: float = inner.size.x if from_top else inner.size.y
	var step: float = span / n
	var gap: int = clampi(int(((local_player.x - inner.position.x) if from_top else (local_player.y - inner.position.y)) / step), 1, n - 2)
	var from_left: bool = local_player.x > inner.get_center().x
	for i: int in n:
		if absi(i - gap) <= 1:
			continue
		var t: float = step * (i + 0.5)
		var pos: Vector2
		var dir: Vector2
		if from_top:
			pos = Vector2(inner.position.x + t, inner.position.y + 6.0)
			dir = Vector2.DOWN
		else:
			pos = Vector2(inner.position.x + 6.0 if from_left else inner.end.x - 6.0, inner.position.y + t)
			dir = Vector2.RIGHT if from_left else Vector2.LEFT
		shoot(dir, 115.0, 1.3, [], room.to_global(pos))
	Audio.play(&"enemy_shoot", -6.0, 0.5)
