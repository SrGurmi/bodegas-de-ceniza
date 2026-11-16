extends SceneTree
## Prueba automática con ventana: carga la escena principal, simula entrada y guarda capturas.
## Uso: godot -s res://tools/playtest.gd -- <carpeta_salida> [guion]
## El guion es una lista "frame:accion" separada por comas, p. ej. "30:+move_right,60:-move_right,70:shot".
## Acciones: +accion (pulsar), -accion (soltar), shot (captura), quit.

var _frame: int = 0
var _out_dir: String = "user://"
var _script: Array[Dictionary] = []
var _shots: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() >= 1:
		_out_dir = args[0]
	if args.size() >= 2:
		for entry: String in args[1].split(","):
			var sep: int = entry.find(":")
			_script.append({"frame": int(entry.substr(0, sep)), "action": entry.substr(sep + 1)})
	else:
		_script = [{"frame": 20, "action": "shot"}, {"frame": 25, "action": "quit"}]
	var main: PackedScene = load("res://scenes/main.tscn")
	var inst: Node = main.instantiate()
	root.add_child(inst)
	current_scene = inst


func _process(_delta: float) -> bool:
	_frame += 1
	for step: Dictionary in _script:
		if step["frame"] != _frame:
			continue
		var action: String = step["action"]
		if action.begins_with("+"):
			Input.action_press(action.substr(1))
		elif action.begins_with("-"):
			Input.action_release(action.substr(1))
		elif action == "shot":
			_shots += 1
			var img: Image = root.get_viewport().get_texture().get_image()
			var path: String = _out_dir.path_join("shot_%02d.png" % _shots)
			img.save_png(path)
			print("[playtest] captura: ", path)
		elif action == "quit":
			quit()
			return true
		elif action.begins_with("call:"):
			# call:NodePath.method — para atajos de depuración.
			var spec: PackedStringArray = action.substr(5).split(".")
			var node: Node = root.get_node_or_null(spec[0])
			if node != null and node.has_method(spec[1]):
				node.call(spec[1])
	return false
