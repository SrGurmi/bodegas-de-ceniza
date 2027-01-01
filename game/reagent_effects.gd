class_name ReagentEffects
extends RefCounted
## Qué hace cada reactivo al beberlo (ver game/reagents.gd). Lo llama `Game.use_reagent`.


## Aplica el efecto de un reactivo. `power` = 2 con el Matraz de doble fondo.
static func apply(id: StringName, player: Player, power: int = 1) -> void:
	var tree: SceneTree = player.get_tree()
	var at: Vector2 = player.global_position + Vector2(0, -16)
	match id:
		&"tintura_de_sangre":
			player.heal(2 * power)
			Fx.burst(at, Color("ff6070"), 14, 90.0, 2.0, 0.5, -40.0)
			Audio.play(&"heart", -2.0)
		&"agua_de_cartografo":
			Events.map_reveal_requested.emit(true)
			Audio.play(&"item", -6.0, 1.2)
		&"polvora_liquida":
			for i: int in power:
				Events.bomb_requested.emit(player.global_position + Vector2(i * 18.0, 0))
		&"vidrio_fundido":
			player.grant_shield(Reagents.SHIELD_TIME * power)
			Audio.play(&"item", -6.0, 1.8)
		&"esencia_de_retorno":
			Fx.flash(at, Color(0.7, 0.45, 1.0), 120.0, 0.4)
			Audio.play(&"item", -4.0, 0.8)
			Events.return_to_start_requested.emit()
		&"balsamo_de_oro":
			var healed: int = 0
			while Game.coins >= Reagents.GOLD_PER_HALF and player.stats.halves < player.stats.max_halves:
				Game.spend_coins(Reagents.GOLD_PER_HALF)
				player.heal(power)
				healed += power
			if healed > 0:
				Fx.burst(at, Color("f0c548"), 16, 100.0, 2.0, 0.5, -40.0)
				Audio.play(&"coin_big", -4.0)
		&"furia_destilada":
			Game.set_room_bonus(&"damage_multiplier", Reagents.FURY_DAMAGE if power == 1 else Reagents.FURY_DAMAGE * Reagents.FURY_DAMAGE)
			Fx.flash(at, Color(1.0, 0.4, 0.2), 90.0, 0.35)
			Audio.play(&"item", -4.0, 0.7)
		&"vapor_helado":
			Fx.flash(player.global_position, Color(0.6, 0.85, 1.0), 300.0, 0.5)
			for e: Node in tree.get_nodes_in_group(&"enemies"):
				if e.has_method("apply_status"):
					e.apply_status(&"slow", Reagents.FREEZE_TIME * power, 0.25)
			Audio.play(&"item", -6.0, 0.6)
		&"aceite_de_llamarada":
			Fx.flash(player.global_position, Color(1.0, 0.55, 0.2), 260.0, 0.5)
			for e: Node in tree.get_nodes_in_group(&"enemies"):
				var en: Enemy = e as Enemy
				if en == null or not en.is_targetable():
					continue
				en.hurt(Reagents.FLARE_DAMAGE * power, (en.global_position - player.global_position).normalized())
				en.apply_status(&"burn", 3.0, 2.0)
			Events.camera_shake_requested.emit(4.0)
			Audio.play(&"explosion", -8.0, 0.9)
		&"purgante_amargo":
			# Duele, pero nunca mata: siempre deja al menos medio corazón.
			var loss: int = mini(power, player.stats.halves - 1)
			if loss > 0 and not Game.god_mode:
				player.stats.take_damage(loss)
				Events.player_health_changed.emit(player.stats.halves, player.stats.max_halves)
			Fx.burst(at, Color("6f9a3a"), 12, 80.0, 2.0, 0.5, 40.0)
			Audio.play(&"hurt", -6.0, 0.8)
		&"acido_voraz":
			var lost: int = Game.coins - (Game.coins >> power)
			Game.spend_coins(lost)
			if lost > 0:
				Fx.float_text(at + Vector2(0, -28), "-%d" % lost, Color("c8e040"))
			Audio.play(&"menu_move", -4.0, 0.5)
		&"lastre_de_plomo":
			Game.set_room_bonus(&"move_speed", Reagents.LEAD_SPEED * power)
			Fx.burst(at, Color("8a8698"), 12, 60.0, 2.0, 0.5, 80.0)
			Audio.play(&"menu_move", -4.0, 0.4)
