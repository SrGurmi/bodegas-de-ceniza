extends Node
## Bus de señales global. Los sistemas se comunican por aquí, nunca con rutas de nodos.

# Jugador
signal player_spawned(player: Node2D)
signal player_health_changed(current_halves: int, max_halves: int)
signal player_stats_changed(stats: PlayerStats)
signal player_damaged(amount_halves: int)
signal player_died
signal player_inventory_changed(coins: int, bombs: int, keys: int)
signal active_item_changed(item: Resource, charge: int)

# Salas y plantas
signal floor_generated(layout: FloorLayout)
signal room_entered(cell: Vector2i)
signal room_cleared(cell: Vector2i)
signal room_transition_started(from_cell: Vector2i, to_cell: Vector2i)
signal floor_changed(floor_number: int)

# Combate
signal enemy_died(enemy: Node2D, position: Vector2)
signal enemy_spawn_requested(data: EnemyData, position: Vector2, summoner: Node2D)
signal boss_spawned(boss_name: String, max_hp: float)
signal boss_health_changed(current: float, max_hp: float)
signal boss_defeated
signal trapdoor_entered
signal relic_taken
signal camera_shake_requested(strength: float)
signal explosion_at(position: Vector2, radius: float)

# Objetos
signal item_collected(item: Resource)
signal synergy_activated(synergy_name: String)
signal active_item_used(item: Resource)
signal item_pedestal_shown(item: Resource)
signal pickup_collected(kind: StringName, amount: int)
## Se tocó una puerta o un cofre con candado sin llevar llaves.
signal key_needed(position: Vector2)
## Se ha montado una sala con al menos una puerta con candado.
signal locked_door_seen
signal bomb_requested(position: Vector2)
signal secret_revealed
signal map_reveal_requested(include_secret: bool)
## Reactivos: cambian los frascos que se llevan, se identifica uno o se pide volver al inicio.
signal reagents_changed
signal reagent_identified(id: StringName)
signal reagent_used(id: StringName)
signal return_to_start_requested

# Partida
signal run_started(seed_value: int)
signal run_ended(victory: bool)
signal debug_toggled(enabled: bool)

# Progreso entre partidas
signal achievement_unlocked(id: StringName)
