extends GutTest
## Jefes y progresión: un jefe distinto por planta, cambio de fase, plantilla final.


func before_each() -> void:
	Game.new_run(777)


func test_each_floor_has_its_own_boss() -> void:
	var names: Array[String] = []
	for f: int in range(1, 5):
		var b: Boss = Room.boss_for_floor(f)
		assert_ne(b.boss_name, "Jefe", "planta %d sin nombre de jefe" % f)
		assert_gt(b.max_hp, 0.0)
		assert_false(names.has(b.boss_name), "jefe repetido")
		names.append(b.boss_name)
		b.free()
	assert_eq(names.size(), 4)


func test_boss_textures_build() -> void:
	for f: int in range(1, 5):
		var b: Boss = Room.boss_for_floor(f)
		var tex: Dictionary = b._build_textures()
		assert_true(tex.has("normal") and tex.has("phase2") and tex.has("flash"), b.boss_name)
		assert_gt((tex["normal"] as Texture2D).get_width(), 40)
		b.free()


func test_phase_two_at_half_health() -> void:
	var b: Boss = Room.boss_for_floor(1)
	b.setup(1, 1)
	add_child_autofree(b)
	b.state = &"idle"
	assert_eq(b.phase, 1)
	b.hurt(b.max_hp * 0.4)
	assert_eq(b.phase, 1)
	b.hurt(b.max_hp * 0.15)
	assert_eq(b.phase, 2, "por debajo del 50 % pasa a la fase 2")


func test_boss_is_invulnerable_during_intro() -> void:
	var b: Boss = Room.boss_for_floor(2)
	b.setup(1, 1)
	add_child_autofree(b)
	var hp: float = b.hp
	b.hurt(50.0)
	assert_eq(b.hp, hp)


func test_boss_scales_with_floor() -> void:
	var a: Boss = Room.boss_for_floor(1)
	a.setup(1, 1)
	add_child_autofree(a)
	var b: Boss = Room.boss_for_floor(1)
	b.setup(3, 1)
	add_child_autofree(b)
	assert_gt(b.max_hp, a.max_hp)


func test_final_template_has_relic_marker() -> void:
	var scene: PackedScene = ContentDB.template_scene("final_01")
	assert_not_null(scene)
	var t: RoomTemplate = scene.instantiate()
	add_child_autofree(t)
	assert_eq(t.kind, &"final")
	assert_eq(t.markers(&"pedestal").size(), 1)


func test_next_floor_advances_and_reseeds() -> void:
	var before: int = Game.rng_floor.seed
	Game.next_floor()
	assert_eq(Game.floor_number, 2)
	assert_ne(Game.rng_floor.seed, before)


func test_every_floor_has_a_theme() -> void:
	var names: Array[String] = []
	for f: int in range(1, 6):
		var th: Dictionary = SpritesWorld.theme(f)
		assert_false(names.has(th["name"]))
		names.append(th["name"])
