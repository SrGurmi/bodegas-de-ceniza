class_name InputBindings
extends RefCounted
## Controles reasignables: cada acción tiene una tecla y un botón o eje de mando.
## Los valores por defecto salen de project.godot; los cambios se guardan en Settings como
## texto: "k:87" (tecla física), "b:0" (botón de mando), "a:1:-1" (eje y sentido).

enum Slot { KEY, PAD }

## Acciones que se pueden cambiar desde Opciones › Controles, en el orden del panel.
const ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right",
	&"shoot_up", &"shoot_down", &"shoot_left", &"shoot_right", &"bomb", &"use_item", &"use_consumable", &"pause", &"restart"]
## Teclas que el juego ya usa para otra cosa (pantalla completa, depuración).
const RESERVED_KEYS: Array[int] = [KEY_F1, KEY_F11]
## Un eje de mando cuenta como pulsado al pasar de este valor.
const AXIS_THRESHOLD: float = 0.6

const PAD_BUTTONS: Dictionary = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Select", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
}
const ARROWS: Dictionary = {"up": "↑", "down": "↓", "left": "←", "right": "→"}


## Clave de traducción del nombre de una acción.
static func label_key(action: StringName) -> String:
	return "ACTION_" + String(action).to_upper()


static func slot_of(ev: InputEvent) -> int:
	if ev is InputEventKey:
		return Slot.KEY
	if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
		return Slot.PAD
	return -1


## Evento actual de la acción en ese hueco (null si no tiene).
static func get_event(action: StringName, slot: int) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	for ev: InputEvent in InputMap.action_get_events(action):
		if slot_of(ev) == slot:
			return ev
	return null


## Evento por defecto (el de project.godot) de la acción en ese hueco.
static func default_event(action: StringName, slot: int) -> InputEvent:
	var setting: Variant = ProjectSettings.get_setting("input/" + String(action))
	if not setting is Dictionary:
		return null
	for ev: InputEvent in (setting as Dictionary).get("events", []):
		if slot_of(ev) == slot:
			return ev.duplicate()
	return null


## Pone `ev` en la acción. Si otra acción reasignable ya lo usaba, se intercambian:
## la otra recibe el evento anterior de esta. Devuelve la acción en conflicto o &"".
static func assign(action: StringName, ev: InputEvent) -> StringName:
	var slot: int = slot_of(ev)
	var previous: InputEvent = get_event(action, slot)
	if previous != null and same(previous, ev):
		return &""
	var other: StringName = conflict_for(action, ev)
	if other != &"":
		_replace(other, slot, previous)
	_replace(action, slot, ev)
	return other


## Acción reasignable (distinta de `action`) que ya usa `ev`, o &"".
static func conflict_for(action: StringName, ev: InputEvent) -> StringName:
	var slot: int = slot_of(ev)
	for a: StringName in ACTIONS:
		if a == action:
			continue
		var e: InputEvent = get_event(a, slot)
		if e != null and same(e, ev):
			return a
	return &""


static func _replace(action: StringName, slot: int, ev: InputEvent) -> void:
	for e: InputEvent in InputMap.action_get_events(action):
		if slot_of(e) == slot:
			InputMap.action_erase_event(action, e)
	if ev != null:
		InputMap.action_add_event(action, ev)


## Vuelve a los controles de project.godot.
static func reset_all() -> void:
	for a: StringName in ACTIONS:
		for slot: int in [Slot.KEY, Slot.PAD]:
			_replace(a, slot, default_event(a, slot))


static func same(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return _key_code(a) == _key_code(b)
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		var ma: InputEventJoypadMotion = a
		var mb: InputEventJoypadMotion = b
		return ma.axis == mb.axis and signf(ma.axis_value) == signf(mb.axis_value)
	return false


static func _key_code(k: InputEventKey) -> int:
	return k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode


# ---------------------------------------------------------------- guardar y cargar

## Evento -> texto para settings.cfg ("" si no se puede guardar).
static func to_text(ev: InputEvent) -> String:
	if ev is InputEventKey:
		return "k:%d" % _key_code(ev)
	if ev is InputEventJoypadButton:
		return "b:%d" % (ev as InputEventJoypadButton).button_index
	if ev is InputEventJoypadMotion:
		var m: InputEventJoypadMotion = ev
		return "a:%d:%d" % [m.axis, 1 if m.axis_value > 0.0 else -1]
	return ""


static func from_text(text: String) -> InputEvent:
	var parts: PackedStringArray = text.split(":")
	if parts.size() < 2 or not parts[1].is_valid_int():
		return null
	match parts[0]:
		"k":
			var k: InputEventKey = InputEventKey.new()
			k.physical_keycode = int(parts[1]) as Key
			return k
		"b":
			var b: InputEventJoypadButton = InputEventJoypadButton.new()
			b.button_index = int(parts[1]) as JoyButton
			return b
		"a":
			if parts.size() < 3 or not parts[2].is_valid_int():
				return null
			var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
			m.axis = int(parts[1]) as JoyAxis
			m.axis_value = 1.0 if int(parts[2]) > 0 else -1.0
			return m
	return null


## Solo lo que difiere de los valores por defecto: {acción: {"key": texto, "pad": texto}}.
static func to_dict() -> Dictionary:
	var out: Dictionary = {}
	for a: StringName in ACTIONS:
		var entry: Dictionary = {}
		for slot: int in [Slot.KEY, Slot.PAD]:
			var cur: InputEvent = get_event(a, slot)
			var def: InputEvent = default_event(a, slot)
			var changed: bool = (cur == null) != (def == null) or (cur != null and not same(cur, def))
			if changed:
				entry["key" if slot == Slot.KEY else "pad"] = to_text(cur) if cur != null else ""
		if not entry.is_empty():
			out[String(a)] = entry
	return out


## Aplica lo guardado por `to_dict` sobre los valores por defecto.
static func apply_dict(data: Dictionary) -> void:
	reset_all()
	for a: StringName in ACTIONS:
		var entry: Variant = data.get(String(a))
		if not entry is Dictionary:
			continue
		for slot: int in [Slot.KEY, Slot.PAD]:
			var field: String = "key" if slot == Slot.KEY else "pad"
			if not (entry as Dictionary).has(field):
				continue
			var ev: InputEvent = from_text(str(entry[field]))
			if ev == null or slot_of(ev) == slot:
				_replace(a, slot, ev)


# ---------------------------------------------------------------- nombres

## Nombre legible de un evento ("W", "Espacio", "Stick izq. ↑", "A"...).
static func event_name(ev: InputEvent) -> String:
	if ev == null:
		return "-"
	if ev is InputEventKey:
		var code: int = _key_code(ev)
		# Con la distribución real del teclado (AZERTY, Dvorak...) si hay pantalla.
		if DisplayServer.get_name() != "headless" and (ev as InputEventKey).physical_keycode != KEY_NONE:
			code = DisplayServer.keyboard_get_keycode_from_physical(code as Key)
		match code:
			KEY_UP: return ARROWS["up"]
			KEY_DOWN: return ARROWS["down"]
			KEY_LEFT: return ARROWS["left"]
			KEY_RIGHT: return ARROWS["right"]
			KEY_SPACE: return TranslationServer.translate("KEY_SPACE")
			KEY_ENTER, KEY_KP_ENTER: return TranslationServer.translate("KEY_ENTER")
			KEY_SHIFT: return TranslationServer.translate("KEY_SHIFT")
			KEY_BACKSPACE: return TranslationServer.translate("KEY_BACKSPACE")
			KEY_ESCAPE: return "Esc"
		return OS.get_keycode_string(code as Key)
	if ev is InputEventJoypadButton:
		var idx: int = (ev as InputEventJoypadButton).button_index
		if PAD_BUTTONS.has(idx):
			return PAD_BUTTONS[idx]
		match idx:
			JOY_BUTTON_DPAD_UP: return TranslationServer.translate("PAD_DPAD") + " " + ARROWS["up"]
			JOY_BUTTON_DPAD_DOWN: return TranslationServer.translate("PAD_DPAD") + " " + ARROWS["down"]
			JOY_BUTTON_DPAD_LEFT: return TranslationServer.translate("PAD_DPAD") + " " + ARROWS["left"]
			JOY_BUTTON_DPAD_RIGHT: return TranslationServer.translate("PAD_DPAD") + " " + ARROWS["right"]
		return TranslationServer.translate("PAD_BUTTON") % idx
	if ev is InputEventJoypadMotion:
		var m: InputEventJoypadMotion = ev
		var neg: bool = m.axis_value < 0.0
		match m.axis:
			JOY_AXIS_LEFT_X: return TranslationServer.translate("PAD_LSTICK") + " " + ARROWS["left" if neg else "right"]
			JOY_AXIS_LEFT_Y: return TranslationServer.translate("PAD_LSTICK") + " " + ARROWS["up" if neg else "down"]
			JOY_AXIS_RIGHT_X: return TranslationServer.translate("PAD_RSTICK") + " " + ARROWS["left" if neg else "right"]
			JOY_AXIS_RIGHT_Y: return TranslationServer.translate("PAD_RSTICK") + " " + ARROWS["up" if neg else "down"]
			JOY_AXIS_TRIGGER_LEFT: return "LT"
			JOY_AXIS_TRIGGER_RIGHT: return "RT"
		return TranslationServer.translate("PAD_AXIS") % m.axis
	return "?"


static func key_name(action: StringName) -> String:
	return event_name(get_event(action, Slot.KEY))


static func pad_name(action: StringName) -> String:
	return event_name(get_event(action, Slot.PAD))


## "Espacio / X": tecla y botón de una acción, para ayudas en pantalla.
static func both_names(action: StringName) -> String:
	var pad: InputEvent = get_event(action, Slot.PAD)
	if pad == null:
		return key_name(action)
	return "%s / %s" % [key_name(action), event_name(pad)]


## Teclas de un grupo de acciones juntas: "WASD", "↑←↓→" o "I/J/K/L" si son largas.
static func keys_text(actions: Array[StringName]) -> String:
	var names: PackedStringArray = PackedStringArray()
	var short: bool = true
	for a: StringName in actions:
		var n: String = key_name(a)
		names.append(n)
		if n.length() > 1:
			short = false
	return "".join(names) if short else "/".join(names)
