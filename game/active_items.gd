class_name ActiveItems
extends RefCounted
## Efectos de los objetos activos. `use` devuelve true si el objeto se ha gastado.


static func use(item: ItemData, player: Player) -> bool:
	var tree: SceneTree = player.get_tree()
	match item.id:
		&"frasco_de_fuego":
			Fx.flash(player.global_position, Color(1.0, 0.5, 0.2), 260.0, 0.5)
			for e: Node in tree.get_nodes_in_group(&"enemies"):
				var en: Enemy = e as Enemy
				if en == null or not en.is_targetable():
					continue
				en.hurt(25.0, (en.global_position - player.global_position).normalized())
				en.apply_status(&"burn", 3.0, 2.5)
				Fx.burst(en.global_position + Vector2(0, -10), Color("ff8a3a"), 14, 120.0, 2.5, 0.5, -60.0)
			Events.camera_shake_requested.emit(5.0)
			Audio.play(&"explosion", -6.0, 0.8)
		&"reloj_de_arena":
			Fx.flash(player.global_position, Color(0.5, 0.7, 1.0), 300.0, 0.6)
			for e: Node in tree.get_nodes_in_group(&"enemies"):
				var en: Enemy = e as Enemy
				if en != null:
					en.apply_status(&"slow", 6.0, 0.3)
			Audio.play(&"item", -6.0, 0.6)
		&"libro_de_transmutacion":
			var any: bool = false
			for p: Node in tree.get_nodes_in_group(&"pedestals"):
				if p.has_method("reroll") and p.reroll():
					any = true
			if not any:
				return false
			Audio.play(&"item", -6.0, 1.4)
		&"piedra_filosofal_menor":
			if player.stats.halves >= player.stats.max_halves:
				return false
			player.heal(2)
			Fx.flash(player.global_position + Vector2(0, -16), Color(1.0, 0.4, 0.5), 80.0, 0.4)
			Audio.play(&"heart", -2.0)
		&"saco_de_polvora":
			Events.bomb_requested.emit(player.global_position)
		&"escudo_de_vidrio":
			player.grant_shield(5.0)
			Audio.play(&"item", -6.0, 1.8)
		&"lagrima_de_dragon":
			for i: int in 8:
				var dir: Vector2 = Vector2.from_angle(TAU * i / 8.0)
				player.pool.fire(player.global_position + Vector2(0, -Player.SHOT_HEIGHT), dir * player.stats.shot_speed,
					player.stats.damage * 2.0, player.stats.shot_range * 1.3, 1.6, player.shot_mods.duplicate())
			Audio.play(&"shoot", -2.0, 0.6)
		&"brujula_de_azufre":
			Events.map_reveal_requested.emit(true)
			Audio.play(&"item", -6.0, 1.2)
		&"campana_de_bronce":
			Fx.flash(player.global_position, Color(1.0, 0.85, 0.4), 300.0, 0.5)
			for e: Node in tree.get_nodes_in_group(&"enemies"):
				if e.has_method("apply_status"):
					e.apply_status(&"confuse", 4.0, 0.0)
					e.apply_status(&"slow", 4.0, 0.6)
			Events.camera_shake_requested.emit(3.0)
			Audio.play(&"menu_select", 0.0, 0.5)
		&"espejo_de_plata":
			# Las balas enemigas en vuelo se convierten en lágrimas de Nix.
			var shots: ProjectilePool = tree.get_first_node_in_group(&"enemy_shots") as ProjectilePool
			if shots == null:
				return false
			var turned: int = 0
			for n: Node in shots.get_children():
				var p: Projectile = n as Projectile
				if p == null or not p.active:
					continue
				var target: Node2D = ShotMods.nearest_enemy(p.global_position, 600.0, tree)
				var dir: Vector2 = -p.velocity.normalized() if target == null \
					else (target.global_position + Vector2(0, -10) - p.global_position).normalized()
				player.pool.fire(p.global_position, dir * player.stats.shot_speed, player.stats.damage,
					player.stats.shot_range, 1.0, player.shot_mods.duplicate())
				p.release()
				turned += 1
			if turned == 0:
				return false
			Fx.flash(player.global_position, Color(0.85, 0.9, 1.0), 260.0, 0.4)
			Audio.play(&"item", -4.0, 1.6)
		&"bolsa_de_la_suerte":
			var n: int = 3 + randi() % 5
			Game.add_coins(n)
			Fx.float_text(player.global_position + Vector2(0, -44), "+%d" % n, Color("f0c548"))
			Audio.play(&"coin", -2.0)
		&"soplo_de_ceniza":
			# Nube de ceniza: confunde y frena a los enemigos cercanos.
			Fx.burst(player.global_position + Vector2(0, -12), Color("8a8292"), 40, 220.0, 3.0, 0.7, -20.0)
			var any_hit: bool = false
			for e: Node in tree.get_nodes_in_group(&"enemies"):
				var en: Node2D = e as Node2D
				if en == null or not en.has_method("apply_status"):
					continue
				if en.global_position.distance_to(player.global_position) <= 200.0:
					en.apply_status(&"confuse", 3.5, 0.0)
					en.apply_status(&"slow", 3.5, 0.5)
					any_hit = true
			if not any_hit:
				return false
			Audio.play(&"explosion", -12.0, 1.6)
		_:
			return false
	Events.active_item_used.emit(item)
	return true
