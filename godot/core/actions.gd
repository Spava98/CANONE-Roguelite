extends Node
## Azioni di gioco e comandi predefiniti (porting di src/engine/keymap.ts e dei comandi del README).
## Le azioni si registrano nell'InputMap all'avvio. Si usano i tasti fisici (`physical_keycode`), come
## `KeyboardEvent.code` nel browser, così WASD resta al suo posto anche su tastiere AZERTY.
## Mouse e gamepad hanno comandi fissi; la tastiera sarà personalizzabile (G4).

## Azioni assegnabili dal giocatore, nello stesso ordine della versione TS.
const ACTIONS: Array[StringName] = [&"up", &"down", &"left", &"right", &"attack", &"special", &"dash", &"interact", &"partitura"]

## Tasti per azione (principale e secondario).
const KEY_SLOTS := 2

## Comandi predefiniti, con i codici della versione browser: servono anche per importare un profilo esportato da lì.
const DEFAULT_KEYS := {
	&"up": ["KeyW", "ArrowUp"],
	&"down": ["KeyS", "ArrowDown"],
	&"left": ["KeyA", "ArrowLeft"],
	&"right": ["KeyD", "ArrowRight"],
	&"attack": ["KeyJ"],
	&"special": ["KeyF"],
	&"dash": ["Space", "ShiftLeft"],
	&"interact": ["KeyE"],
	&"partitura": ["KeyQ"],
}

## Codice del browser → tasto fisico di Godot. Le lettere e le cifre si ricavano da sole (vedi `key_from_code`).
const CODE_TO_KEY := {
	"ArrowUp": KEY_UP, "ArrowDown": KEY_DOWN, "ArrowLeft": KEY_LEFT, "ArrowRight": KEY_RIGHT,
	"Space": KEY_SPACE, "ShiftLeft": KEY_SHIFT, "ShiftRight": KEY_SHIFT,
	"ControlLeft": KEY_CTRL, "ControlRight": KEY_CTRL, "AltLeft": KEY_ALT, "AltRight": KEY_ALT,
	"Backspace": KEY_BACKSPACE, "Comma": KEY_COMMA, "Period": KEY_PERIOD, "Slash": KEY_SLASH,
	"Semicolon": KEY_SEMICOLON, "Quote": KEY_APOSTROPHE, "BracketLeft": KEY_BRACKETLEFT,
	"BracketRight": KEY_BRACKETRIGHT, "Backslash": KEY_BACKSLASH, "Minus": KEY_MINUS, "Equal": KEY_EQUAL,
	"Backquote": KEY_QUOTELEFT, "CapsLock": KEY_CAPSLOCK,
}

## Gamepad (layout Xbox), come nella tabella del README.
const PAD_BUTTONS := {
	&"attack": [JOY_BUTTON_X],
	&"dash": [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER],
	&"special": [JOY_BUTTON_B],
	&"partitura": [JOY_BUTTON_LEFT_SHOULDER],
	&"interact": [JOY_BUTTON_Y],
	&"pause": [JOY_BUTTON_START],
	&"up": [JOY_BUTTON_DPAD_UP],
	&"down": [JOY_BUTTON_DPAD_DOWN],
	&"left": [JOY_BUTTON_DPAD_LEFT],
	&"right": [JOY_BUTTON_DPAD_RIGHT],
}

const STICK_DEADZONE := 0.2


func _enter_tree() -> void:
	apply_keys(DEFAULT_KEYS)


## Converte un codice del browser ("KeyW", "Digit3", "ArrowUp"…) nel tasto fisico di Godot; KEY_NONE se sconosciuto.
static func key_from_code(code: String) -> Key:
	if code.length() == 4 and code.begins_with("Key"):
		return OS.find_keycode_from_string(code.substr(3)) as Key
	if code.length() == 6 and code.begins_with("Digit"):
		return OS.find_keycode_from_string(code.substr(5)) as Key
	return CODE_TO_KEY.get(code, KEY_NONE)


## Ricostruisce l'InputMap: tastiera da `keys`, poi mouse, gamepad e i comandi riservati ai menu.
func apply_keys(keys: Dictionary) -> void:
	for action in ACTIONS + [&"pause", &"aim_up", &"aim_down", &"aim_left", &"aim_right"]:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, STICK_DEADZONE)

	for action in ACTIONS:
		for code in keys.get(action, keys.get(String(action), [])):
			var key := key_from_code(code)
			if key != KEY_NONE:
				var ev := InputEventKey.new()
				ev.physical_keycode = key
				InputMap.action_add_event(action, ev)

	# Mouse: click sinistro attacca, click destro è lo speciale.
	_add_mouse(&"attack", MOUSE_BUTTON_LEFT)
	_add_mouse(&"special", MOUSE_BUTTON_RIGHT)

	# Pausa: Esc o P (riservati, non assegnabili).
	for key in [KEY_ESCAPE, KEY_P]:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(&"pause", ev)

	for action in PAD_BUTTONS:
		for button in PAD_BUTTONS[action]:
			var ev := InputEventJoypadButton.new()
			ev.button_index = button
			InputMap.action_add_event(action, ev)

	# Menu e pannelli: A conferma, B torna indietro. Le ui_accept/ui_cancel di Godot 4.6 hanno solo la tastiera
	# (Invio/Spazio, Esc), mentre ui_up/down/left/right hanno già croce e levetta.
	_add_pad_once(&"ui_accept", JOY_BUTTON_A)
	_add_pad_once(&"ui_cancel", JOY_BUTTON_B)

	# Grilletti: RT attacca, LT scatta.
	_add_axis(&"attack", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_axis(&"dash", JOY_AXIS_TRIGGER_LEFT, 1.0)
	# Levetta sinistra: movimento. Levetta destra: mira.
	_add_axis(&"left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis(&"right", JOY_AXIS_LEFT_X, 1.0)
	_add_axis(&"up", JOY_AXIS_LEFT_Y, -1.0)
	_add_axis(&"down", JOY_AXIS_LEFT_Y, 1.0)
	_add_axis(&"aim_left", JOY_AXIS_RIGHT_X, -1.0)
	_add_axis(&"aim_right", JOY_AXIS_RIGHT_X, 1.0)
	_add_axis(&"aim_up", JOY_AXIS_RIGHT_Y, -1.0)
	_add_axis(&"aim_down", JOY_AXIS_RIGHT_Y, 1.0)


## apply_keys gira a ogni cambio dei Comandi e le azioni ui_* non si ricostruiscono: niente doppioni.
func _add_pad_once(action: StringName, button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


func _add_mouse(action: StringName, button: MouseButton) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _add_axis(action: StringName, axis: JoyAxis, dir: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = dir
	InputMap.action_add_event(action, ev)
