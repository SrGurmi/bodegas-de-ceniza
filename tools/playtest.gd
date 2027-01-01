extends SceneTree
## Prueba automática con ventana: carga la escena principal, simula entrada y guarda capturas.
## Uso: godot -s res://tools/playtest.gd -- <carpeta_salida> [guion]
## El guion es una lista "frame:accion" separada por comas, p. ej. "30:+move_right,60:-move_right,70:shot".
## Acciones: +accion (pulsar), -accion (soltar), tap:accion (pulsar y soltar), shot (captura), quit.
## spawn:id_enemigo:N suelta enemigos; god activa la invulnerabilidad.
## give:id_objeto da un objeto (ver game/item_table.gd).
## champion:id_enemigo:principio:N suelta N campeones (principios en game/champions.gd).
## boss:variant / boss:normal pone el jefe de la planta actual (o su variante) en la sala;
## boss_phase2 lo deja en la fase 2; kill_enemies mata a los enemigos que no son jefes.
## key:Q pulsa y suelta una tecla física real (para probar controles reasignados);
## +key:Q / -key:Q la mantienen o la sueltan. setting:nombre=valor cambia una opción de Settings.
## touch:N:x:y apoya el dedo N en (x, y) del viewport de 640x360; drag:N:x:y lo arrastra y
## lift:N lo levanta (eventos InputEventScreenTouch/Drag reales, como en un móvil).
## PLAYTEST_SCENE=res://ruta.tscn cambia la escena inicial (por defecto la partida).
## PLAYTEST_CHARACTER=orso juega con otro aprendiz. reagent:id da un reactivo (ver
## game/reagents.gd) y drop_reagent:N suelta N frascos al azar en la sala actual.

var _frame: int = 0
var _out_dir: String = "user://"
var _script: Array[Dictionary] = []
var _shots: int = 0
var _quit_in: int = 0


func _initialize() -> void:
	# Un fotograma del guion = 1/60 s de juego (sin esto la ventana dibuja a miles de FPS).
	Engine.max_fps = 60
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() >= 1:
		_out_dir = args[0]
	if args.size() >= 2:
		for entry: String in args[1].split(","):
			var sep: int = entry.find(":")
			_script.append({"frame": int(entry.substr(0, sep)), "action": entry.substr(sep + 1)})
	else:
		_script = [{"frame": 20, "action": "shot"}, {"frame": 25, "action": "quit"}]
	var scene_path: String = OS.get_environment("PLAYTEST_SCENE")
	if scene_path == "":
		scene_path = "res://scenes/main.tscn"
	var character: String = OS.get_environment("PLAYTEST_CHARACTER")
	if character != "":
		root.get_node("Game").character = StringName(character)
	var main: PackedScene = load(scene_path)
	var inst: Node = main.instantiate()
	root.add_child(inst)
	current_scene = inst


func _process(_delta: float) -> bool:
	_frame += 1
	if _quit_in > 0:
		_quit_in -= 1
		if _quit_in == 0:
			quit()
			return true
	for step: Dictionary in _script:
		if step["frame"] != _frame:
			continue
		var action: String = step["action"]
		if action.begins_with("key:") or action.begins_with("+key:") or action.begins_with("-key:"):
			var code: Key = OS.find_keycode_from_string(action.substr(action.find(":") + 1))
			var down: InputEventKey = InputEventKey.new()
			down.physical_keycode = code
			down.keycode = code
			down.pressed = not action.begins_with("-")
			Input.parse_input_event(down)
			if action.begins_with("key:"):
				var release: InputEventKey = down.duplicate()
				release.pressed = false
				Input.parse_input_event.call_deferred(release)
		elif action.begins_with("touch:") or action.begins_with("drag:") or action.begins_with("lift:"):
			_touch_event(action)
		elif action.begins_with("setting:"):
			var pair: PackedStringArray = action.substr(8).split("=")
			var settings: Node = root.get_node("Settings")
			settings.set(pair[0], str_to_var(pair[1]))
			settings.apply()
		elif action.begins_with("+"):
			Input.action_press(action.substr(1))
		elif action.begins_with("-"):
			Input.action_release(action.substr(1))
		elif action.begins_with("tap:"):
			var ev: InputEventAction = InputEventAction.new()
			ev.action = action.substr(4)
			ev.pressed = true
			Input.parse_input_event(ev)
			var up: InputEventAction = InputEventAction.new()
			up.action = action.substr(4)
			up.pressed = false
			Input.parse_input_event.call_deferred(up)
		elif action == "shot":
			_shots += 1
			# macOS no dibuja las ventanas tapadas: se fuerza el dibujado para que la captura no salga vacía.
			RenderingServer.force_draw(false)
			var img: Image = root.get_viewport().get_texture().get_image()
			var path: String = _out_dir.path_join("shot_%02d.png" % _shots)
			img.save_png(path)
			print("[playtest] captura: ", path)
		elif action == "quit":
			var music: Node = root.get_node_or_null("Music")
			if music != null:
				music.hard_stop()
				root.get_node("Audio").stop_all()
				_quit_in = 3
		elif action == "quit_now":
			quit()
			return true
		elif action == "info":
			print("[playtest] frame=%d fps=%d paused=%s ticks=%d boss=%s" % [_frame, Engine.get_frames_per_second(), paused,
				Time.get_ticks_msec(), get_nodes_in_group(&"boss").size()])
		elif action.begins_with("warp_trapdoor"):
			# Coloca a Nix sobre la trampilla de la sala actual.
			for n: Node in root.get_node("Main/World").find_children("*", "Trapdoor", true, false):
				get_first_node_in_group(&"player").global_position = (n as Node2D).global_position
		elif action == "stress":
			# 30 enemigos y 200 proyectiles enemigos en la sala actual (prueba de rendimiento).
			var fm: Node = root.get_node("Main/FloorManager")
			var room: Node = fm.current
			var data: EnemyData = ContentDB.enemy(&"rata_de_bodega")
			for i: int in 30:
				var pos: Vector2 = room.to_global(Tiles.inner_rect().get_center() + Vector2(randf_range(-200, 200), randf_range(-90, 90)))
				room.spawn_enemy(data, pos, i)
			var pool: Node = get_first_node_in_group(&"enemy_shots")
			for i: int in 200:
				var c: Vector2 = room.to_global(Tiles.inner_rect().get_center() + Vector2(-150, 0))
				pool.fire(c, Vector2.from_angle(TAU * i / 200.0) * randf_range(20.0, 60.0), 1.0, 5000.0, 1.0, [])
		elif action.begins_with("spawn:"):
			# spawn:id_enemigo:N suelta N enemigos repartidos por la mitad derecha de la sala.
			var spec2: PackedStringArray = action.substr(6).split(":")
			var room2: Node = root.get_node("Main/FloorManager").current
			var edata: EnemyData = ContentDB.enemy(StringName(spec2[0]))
			for i: int in (int(spec2[1]) if spec2.size() > 1 else 3):
				var pos2: Vector2 = room2.to_global(Tiles.inner_rect().get_center() + Vector2(randf_range(40, 200), randf_range(-80, 80)))
				room2.spawn_enemy(edata, pos2, i)
		elif action.begins_with("champion:"):
			# champion:id_enemigo:principio:N suelta N campeones en la mitad derecha de la sala.
			var spec3: PackedStringArray = action.substr(9).split(":")
			var room3: Node = root.get_node("Main/FloorManager").current
			var cdata: EnemyData = ContentDB.enemy(StringName(spec3[0]))
			for i: int in (int(spec3[2]) if spec3.size() > 2 else 1):
				# Rejilla de 4 columnas según los enemigos que ya hay: varios campeones no se pisan.
				var idx: int = room3.enemies.get_child_count()
				var pos3: Vector2 = room3.to_global(Tiles.inner_rect().get_center() + Vector2(-165 + 110 * (idx % 4), -70 + 110 * (floori(idx / 4.0) % 2)))
				var ce: Node = room3.spawn_enemy(cdata, pos3, i)
				ce.call(&"make_champion", StringName(spec3[1]))
		elif action.begins_with("boss:"):
			# boss:variant / boss:normal pone el jefe de la planta actual en la sala.
			var room4: Node = root.get_node("Main/FloorManager").current
			var game4: Node = root.get_node("Game")
			# Sin nombrar Room ni Boss: este script se compila antes de que existan los autoloads.
			var boss: Node2D = load("res://scenes/rooms/room.gd").boss_for_floor(game4.floor_number, 0.0 if action.substr(5) == "variant" else 1.0)
			boss.call(&"setup", game4.floor_number, 1)
			room4.enemies.add_child(boss)
			boss.global_position = room4.to_global(Tiles.inner_rect().get_center() + Vector2(90, -30))
		elif action == "kill_enemies":
			# Mata a todos los enemigos que no son jefes (para ver lo que dejan al morir).
			for e: Node in get_nodes_in_group(&"enemies"):
				if not e.is_in_group(&"boss") and e.has_method("die"):
					e.call(&"die")
		elif action.begins_with("boss_phase2"):
			# Baja al jefe presente justo por debajo de la mitad de su vida (fase 2).
			for b: Node in get_nodes_in_group(&"boss"):
				b.call(&"hurt", float(b.get(&"hp")) - float(b.get(&"max_hp")) * 0.49, Vector2.ZERO, false)
		elif action == "god":
			root.get_node("Game").god_mode = true
		elif action.begins_with("floor:"):
			# floor:N salta a la planta N (genera la planta nueva).
			var game: Node = root.get_node("Game")
			game.floor_number = int(action.substr(6)) - 1
			game.next_floor()
			root.get_node("Main/FloorManager").start_floor()
		elif action.begins_with("give:"):
			var item: ItemData = ContentDB.item(StringName(action.substr(5)))
			if item != null:
				root.get_node("Game").add_item(item)
			else:
				push_error("[playtest] objeto desconocido " + action.substr(5))
		elif action.begins_with("reagent:"):
			root.get_node("Game").add_reagent(StringName(action.substr(8)))
		elif action.begins_with("drop_reagent:"):
			var room3: Node = root.get_node("Main/FloorManager").current
			# Pickup nombra autoloads: se carga en tiempo de ejecución para que este script compile.
			var reagent_kind: int = load("res://scenes/pickups/pickup.gd").Kind.REAGENT
			for i: int in int(action.substr(13)):
				room3.spawn_pickup(reagent_kind, Tiles.inner_rect().get_center() + Vector2(-60 + i * 40, 50))
		elif action.begins_with("call:"):
			# call:NodePath.method — para atajos de depuración.
			var spec: PackedStringArray = action.substr(5).split(".")
			var node: Node = root.get_node_or_null(spec[0])
			if node != null and node.has_method(spec[1]):
				node.call(spec[1])
	return false


## Último punto de cada dedo simulado (en coordenadas del viewport).
var _fingers: Dictionary = {}


## Convierte la posición del viewport a la de la ventana (el motor la vuelve a escalar).
func _touch_event(action: String) -> void:
	var parts: PackedStringArray = action.split(":")
	var finger: int = int(parts[1])
	var last: Vector2 = root.get_final_transform() * (_fingers.get(finger, Vector2.ZERO) as Vector2)
	if parts.size() >= 4:
		_fingers[finger] = Vector2(float(parts[2]), float(parts[3]))
	var pos: Vector2 = root.get_final_transform() * (_fingers.get(finger, Vector2.ZERO) as Vector2)
	var ev: InputEvent
	if parts[0] == "drag":
		var d: InputEventScreenDrag = InputEventScreenDrag.new()
		d.index = finger
		d.position = pos
		d.relative = pos - last
		ev = d
	else:
		var t: InputEventScreenTouch = InputEventScreenTouch.new()
		t.index = finger
		t.position = pos
		t.pressed = parts[0] == "touch"
		ev = t
	Input.parse_input_event(ev)
