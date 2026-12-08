extends SceneTree
## Escribe docs/EQUILIBRIO.md (el trabajo lo hace tools/balance_sim.gd).
## Uso (--fixed-fps hace que la simulación vaya más rápido que el tiempo real):
##   godot --headless --fixed-fps 60 -s res://tools/balance_report.gd [-- /ruta/otro.md]


func _initialize() -> void:
	# Se carga aquí y no con preload: los scripts del juego usan autoloads que aún no existen
	# cuando se compila el script principal.
	root.add_child.call_deferred(load("res://tools/balance_sim.gd").new())
