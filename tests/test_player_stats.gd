extends GutTest
## Cálculo de estadísticas del jugador.


class FakeItem:
	extends RefCounted
	var hearts: int = 0
	var damage: float = 0.0
	var damage_multiplier: float = 1.0
	var fire_rate: float = 0.0
	var shot_speed: float = 0.0
	var shot_range: float = 0.0
	var move_speed: float = 0.0
	var luck: float = 0.0
	var shot_size_multiplier: float = 1.0


func test_base_values_without_items() -> void:
	var s: PlayerStats = PlayerStats.new().recalculate([])
	assert_eq(s.max_halves, PlayerStats.BASE_MAX_HEARTS * 2)
	assert_eq(s.halves, s.max_halves)
	assert_almost_eq(s.damage, PlayerStats.BASE_DAMAGE, 0.001)
	assert_almost_eq(s.fire_rate, PlayerStats.BASE_FIRE_RATE, 0.001)
	assert_almost_eq(s.move_speed, PlayerStats.BASE_MOVE_SPEED, 0.001)


func test_items_add_and_multiply() -> void:
	var a: FakeItem = FakeItem.new()
	a.damage = 1.0
	a.hearts = 1
	var b: FakeItem = FakeItem.new()
	b.damage_multiplier = 2.0
	b.fire_rate = 1.0
	var s: PlayerStats = PlayerStats.new().recalculate([a, b])
	assert_almost_eq(s.damage, (PlayerStats.BASE_DAMAGE + 1.0) * 2.0, 0.001)
	assert_almost_eq(s.fire_rate, PlayerStats.BASE_FIRE_RATE + 1.0, 0.001)
	assert_eq(s.max_halves, (PlayerStats.BASE_MAX_HEARTS + 1) * 2)


func test_extra_heart_container_also_heals() -> void:
	var s: PlayerStats = PlayerStats.new().recalculate([])
	s.take_damage(3)
	var before: int = s.halves
	var a: FakeItem = FakeItem.new()
	a.hearts = 1
	s.recalculate([a])
	assert_eq(s.halves, before + 2)


func test_fire_rate_is_clamped() -> void:
	var a: FakeItem = FakeItem.new()
	a.fire_rate = 100.0
	var s: PlayerStats = PlayerStats.new().recalculate([a])
	assert_almost_eq(s.fire_rate, PlayerStats.MAX_FIRE_RATE, 0.001)


func test_damage_and_heal_bounds() -> void:
	var s: PlayerStats = PlayerStats.new().recalculate([])
	assert_eq(s.take_damage(100), s.max_halves)
	assert_true(s.is_dead())
	assert_eq(s.heal(100), s.max_halves)
	assert_eq(s.halves, s.max_halves)
