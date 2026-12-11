class_name KeyMap
## Porting di src/engine/keymap.ts: tasti della tastiera assegnati alle azioni di gioco, fino a due per azione.
## I tasti si scrivono con i codici del browser (`KeyW`, `Space`, `ShiftLeft`), così un profilo esportato dal
## browser porta con sé i tasti. `code_of` traduce un InputEventKey di Godot in questo formato; core/actions.gd
## registra la mappa nell'InputMap. Il mouse resta fisso; Esc, Invio, P, Tab e i tasti F restano ai menu.

const ACTIONS := ["up", "down", "left", "right", "attack", "special", "dash", "interact", "partitura"]
const KEY_SLOTS := 2
const DEFAULT_KEYS := {
	"up": ["KeyW", "ArrowUp"],
	"down": ["KeyS", "ArrowDown"],
	"left": ["KeyA", "ArrowLeft"],
	"right": ["KeyD", "ArrowRight"],
	"attack": ["KeyJ"],
	"special": ["KeyF"],
	"dash": ["Space", "ShiftLeft"],
	"interact": ["KeyE"],
	"partitura": ["KeyQ"],
}

const PUNCT := {
	"Comma": ",", "Period": ".", "Slash": "/", "Semicolon": ";", "Quote": "'", "BracketLeft": "[", "BracketRight": "]",
	"Backslash": "\\", "Minus": "-", "Equal": "=", "Backquote": "`", "IntlBackslash": "<",
}
const ARROWS := {"ArrowUp": ["↑", "UP"], "ArrowDown": ["↓", "DOWN"], "ArrowLeft": ["←", "LEFT"], "ArrowRight": ["→", "RIGHT"]}
const NAMES := {
	"Shift": "SHIFT", "Control": "CTRL", "Alt": "ALT", "CapsLock": "CAPS", "Backspace": "BACKSPACE", "Delete": "DEL", "Insert": "INS",
	"Home": "HOME", "End": "END", "PageUp": "PGUP", "PageDown": "PGDN", "ContextMenu": "MENU",
}


## Tasti che non si possono assegnare: menu, pausa, strumenti.
static func reserved_key(code: String) -> bool:
	if code in ["Escape", "Enter", "NumpadEnter", "KeyP", "Tab", "MetaLeft", "MetaRight"]:
		return true
	return code.length() > 1 and code[0] == "F" and code.substr(1).is_valid_int()


static func clone_keys(m: Dictionary) -> Dictionary:
	var out := {}
	for a in ACTIONS:
		out[a] = Array(m[a]).duplicate()
	return out


## Assegna `code` come tasto principale di `action`: il vecchio principale diventa secondario, il vecchio
## secondario si perde. Se il tasto era di un'altra azione, lì viene tolto (un tasto fa una cosa sola).
static func bind_key(m: Dictionary, action: String, code: String) -> Dictionary:
	if reserved_key(code):
		return m
	var out := clone_keys(m)
	for a in ACTIONS:
		if a != action:
			out[a] = out[a].filter(func(c): return c != code)
	var list := [code]
	list.append_array(out[action].filter(func(c): return c != code))
	out[action] = list.slice(0, KEY_SLOTS)
	return out


## Toglie il tasto secondario (il principale resta).
static func clear_secondary(m: Dictionary, action: String) -> Dictionary:
	var out := clone_keys(m)
	out[action] = out[action].slice(0, 1)
	return out


## Azioni rimaste senza tasti (per avvisare).
static func unbound_actions(m: Dictionary) -> Array:
	return ACTIONS.filter(func(a): return m[a].is_empty())


## Mappa letta dal salvataggio: tiene solo i tasti validi e non ripetuti; un'azione mancante torna ai predefiniti.
static func sanitize_keys(raw: Variant) -> Dictionary:
	var out := clone_keys(DEFAULT_KEYS)
	if not raw is Dictionary:
		return out
	var seen := {}
	for a in ACTIONS:
		var list = raw.get(a)
		if not list is Array:
			continue
		var kept := []
		for c in list:
			if c is String and c.length() > 0 and c.length() < 32 and not reserved_key(c) and not seen.has(c) and kept.size() < KEY_SLOTS:
				kept.append(c)
		out[a] = kept
		for c in kept:
			seen[c] = true
	# Un tasto predefinito che ora usa un'altra azione non deve restare doppio.
	for a in ACTIONS:
		out[a] = out[a].filter(func(c): return action_of(out, c) == a)
	return out


## Azione di gioco di un tasto ("" se nessuna).
static func action_of(m: Dictionary, code: String) -> String:
	for a in ACTIONS:
		if m[a].has(code):
			return a
	return ""


## Nome breve di un tasto. `plain`: solo lettere, cifre e pochi segni (il font dell'HUD); `space` è il nome
## tradotto della barra spaziatrice.
static func key_name(code: String, plain := false, space := "") -> String:
	if code.begins_with("Key"):
		return code.substr(3)
	if code.begins_with("Digit"):
		return code.substr(5)
	if code.begins_with("Numpad"):
		return "NUM" + code.substr(6).to_upper()
	if ARROWS.has(code):
		return ARROWS[code][1 if plain else 0]
	if PUNCT.has(code):
		return code.to_upper() if plain else PUNCT[code]
	if code == "Space":
		return space if space != "" else "SPACE"
	var side := " R" if code.ends_with("Right") else ""
	var base := code
	if base.ends_with("Left"):
		base = base.substr(0, base.length() - 4)
	elif base.ends_with("Right"):
		base = base.substr(0, base.length() - 5)
	return "%s%s" % [NAMES.get(base, base.to_upper()), side]


const _GODOT_NAMED := {
	KEY_SPACE: "Space", KEY_ENTER: "Enter", KEY_KP_ENTER: "NumpadEnter", KEY_ESCAPE: "Escape", KEY_TAB: "Tab",
	KEY_BACKSPACE: "Backspace", KEY_DELETE: "Delete", KEY_INSERT: "Insert", KEY_HOME: "Home", KEY_END: "End",
	KEY_PAGEUP: "PageUp", KEY_PAGEDOWN: "PageDown", KEY_CAPSLOCK: "CapsLock", KEY_MENU: "ContextMenu",
	KEY_UP: "ArrowUp", KEY_DOWN: "ArrowDown", KEY_LEFT: "ArrowLeft", KEY_RIGHT: "ArrowRight",
	KEY_COMMA: "Comma", KEY_PERIOD: "Period", KEY_SLASH: "Slash", KEY_SEMICOLON: "Semicolon", KEY_APOSTROPHE: "Quote",
	KEY_BRACKETLEFT: "BracketLeft", KEY_BRACKETRIGHT: "BracketRight", KEY_BACKSLASH: "Backslash", KEY_MINUS: "Minus",
	KEY_EQUAL: "Equal", KEY_QUOTELEFT: "Backquote", KEY_SECTION: "IntlBackslash",
	KEY_KP_ADD: "NumpadAdd", KEY_KP_SUBTRACT: "NumpadSubtract", KEY_KP_MULTIPLY: "NumpadMultiply", KEY_KP_DIVIDE: "NumpadDivide", KEY_KP_PERIOD: "NumpadDecimal",
}
const _SIDED := {KEY_SHIFT: "Shift", KEY_CTRL: "Control", KEY_ALT: "Alt", KEY_META: "Meta"}


## Codice del browser di un tasto premuto (posizione fisica, indipendente dal layout). "" se non riconosciuto.
static func code_of(e: InputEventKey) -> String:
	var k := e.physical_keycode if e.physical_keycode != 0 else e.keycode
	if k >= KEY_A and k <= KEY_Z:
		return "Key" + char(k)
	if k >= KEY_0 and k <= KEY_9:
		return "Digit" + char(k)
	if k >= KEY_KP_0 and k <= KEY_KP_9:
		return "Numpad%d" % (k - KEY_KP_0)
	if k >= KEY_F1 and k <= KEY_F12:
		return "F%d" % (k - KEY_F1 + 1)
	if _SIDED.has(k):
		return _SIDED[k] + ("Right" if e.location == KEY_LOCATION_RIGHT else "Left")
	return _GODOT_NAMED.get(k, "")
