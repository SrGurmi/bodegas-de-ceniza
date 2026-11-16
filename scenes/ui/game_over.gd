extends Control
## Pantalla de fin de partida (muerte o victoria) con resumen: semilla, objetos, tiempo.
## R mantenida reinicia.

signal restart_requested

const HOLD_TIME: float = 0.8

var _hold: float = 0.0

@onready var title: Label = $Panel/Title
@onready var summary: Label = $Panel/Summary
@onready var hint: Label = $Panel/Hint
@onready var bar: ColorRect = $Panel/HoldBar


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func show_summary(victory: bool) -> void:
	visible = true
	title.text = "Has recuperado la Piedra Madre" if victory else "Nix ha caído"
	var items: String = "ninguno" if Game.collected_item_ids.is_empty() else ", ".join(Game.collected_item_ids)
	summary.text = "Semilla: %s\nPlanta: %d\nTiempo: %s\nObjetos: %s" % [
		Game.seed_to_text(), Game.floor_number, Game.formatted_time(), items]
	hint.text = "Mantén R para volver a empezar"
	_hold = 0.0
	bar.size.x = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	if Input.is_action_pressed("restart"):
		_hold += delta
		bar.size.x = 120.0 * clampf(_hold / HOLD_TIME, 0.0, 1.0)
		if _hold >= HOLD_TIME:
			_hold = -10.0
			restart_requested.emit()
	else:
		_hold = 0.0
		bar.size.x = 0.0
