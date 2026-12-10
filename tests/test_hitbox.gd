extends GutTest
## Zonas de impacto de las lágrimas: ajustadas al sprite de cada enemigo y jefe. Antes eran el
## círculo de los pies y una lágrima podía atravesar el dibujo sin dar (la Chispa errante, que
## vuela, solo recibía en un 20 % de su sprite) o dar pasando por el suelo bajo el enemigo.

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectiles/projectile.tscn")
const TEAR_RADIUS: float = 5.0


## Parte vertical del sprite [top, bottom] en la que una lágrima (centro) da en la zona.
func _coverage(hb: ShotHurtbox, top: float, bottom: float) -> float:
	var r: Rect2 = hb.rect()
	var a: float = r.position.y - TEAR_RADIUS
	var b: float = r.end.y + TEAR_RADIUS
	return maxf(0.0, minf(bottom, b) - maxf(top, a)) / (bottom - top)


func test_every_enemy_hurtbox_matches_its_sprite() -> void:
	for e: EnemyData in ContentDB.ENEMIES:
		var size: Vector2 = Art.tex(StringName("enemy_" + e.sprite_id)).get_size()
		var feet: float = e.radius * 0.45 - (12.0 if e.flying else 0.0)
		var hb: ShotHurtbox = ShotHurtbox.new()
		hb.fit(size, feet)
		assert_gte(_coverage(hb, feet - size.y, feet), 0.95, "%s: la lágrima da en casi todo el sprite" % e.id)
		assert_lte(hb.rect().end.y + TEAR_RADIUS - feet, TEAR_RADIUS + 1.0, "%s: no da bajo los pies" % e.id)
		assert_gte(hb.rect().size.x, size.x * 0.75, "%s: ancho parecido al sprite" % e.id)
		hb.free()


func test_every_boss_hurtbox_matches_its_sprite() -> void:
	for cls: Variant in [BossBarrica, BossAlambique, BossMaestro, BossAtanor, BossBarricaAgria]:
		var b: Boss = cls.new()
		var size: Vector2 = (b._build_textures()["normal"] as Texture2D).get_size()
		var feet: float = b.radius * 0.4
		var hb: ShotHurtbox = ShotHurtbox.new()
		hb.fit(size, feet)
		assert_gte(_coverage(hb, feet - size.y, feet), 0.95, "%s cubre su sprite" % b.boss_name)
		hb.free()
		b.free()


## En partida: una lágrima que cruza el dibujo de la Chispa errante le da; una que pasa por el
## suelo por debajo de ella, no.
func test_tear_through_the_spark_sprite_hits_and_below_it_misses() -> void:
	var room: Room = ROOM_SCENE.instantiate()
	add_child_autofree(room)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	room.build(ContentDB.template_scene("start_01"), rng, 1)
	var data: EnemyData = ContentDB.enemy(&"chispa_errante")
	var e: Enemy = room.spawn_enemy(data, room.to_global(room.center()), 1)
	e.set_physics_process(false)
	e.state = Enemy.State.IDLE
	var hp: float = e.hp
	var sprite_mid: float = e.shot_hurtbox.rect().get_center().y
	# Por el suelo, 10 px bajo los pies: con el círculo de antes daba; ahora pasa de largo.
	var low: Projectile = _tear(e.global_position + Vector2(-60, 10))
	await wait_physics_frames(30)
	assert_eq(e.hp, hp, "una lágrima por el suelo bajo la Chispa no le da")
	low.release()
	_tear(e.global_position + Vector2(-60, sprite_mid))
	await wait_physics_frames(30)
	assert_lt(e.hp, hp, "una lágrima que cruza el dibujo le da")


func _tear(at: Vector2) -> Projectile:
	var p: Projectile = PROJECTILE_SCENE.instantiate()
	add_child_autofree(p)
	p.launch(at, Vector2(300, 0), 1.0, 400.0, 1.0, true)
	return p
