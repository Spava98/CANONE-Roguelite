class_name PadNav
extends RefCounted
## Direzione dei menu dal gamepad (croce e levetta sinistra): un passo per spinta, poi ripetizione tenendo premuto.
## Godot manda un evento per ogni piccolo movimento della levetta e ciascuno varrebbe come una pressione: senza
## questo filtro una sola spinta salta parecchie voci.

const ENGAGE := 0.55
const RELEASE := 0.35
## Quanto l'altro asse deve superare quello attivo per cambiare direzione (le diagonali non fanno zigzag).
const SWITCH := 0.2
const DELAY_MS := 380
const REPEAT_MS := 130
const DPAD := {
	JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN,
	JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT,
}

var _dpad := Vector2i.ZERO
var _stick := Vector2i.ZERO
var _axis := Vector2.ZERO
var _device := 0
var _next := 0


## Passo da fare per questo evento (ZERO: nessuno).
func feed(e: InputEvent) -> Vector2i:
	if e is InputEventJoypadButton and DPAD.has(e.button_index):
		_device = e.device
		var d: Vector2i = DPAD[e.button_index]
		if e.pressed:
			_dpad = d
			return _step(d)
		if _dpad == d:
			_dpad = Vector2i.ZERO
	elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		_device = e.device
		_axis[0 if e.axis == JOY_AXIS_LEFT_X else 1] = e.axis_value
		var d := _stick_dir()
		if d != _stick:
			_stick = d
			if d != Vector2i.ZERO:
				return _step(d)
	return Vector2i.ZERO


## Passo da ripetere, da chiedere a ogni fotogramma.
func tick() -> Vector2i:
	var d := _dpad if _dpad != Vector2i.ZERO else _stick
	if d == Vector2i.ZERO or Time.get_ticks_msec() < _next:
		return Vector2i.ZERO
	_next = Time.get_ticks_msec() + REPEAT_MS
	return d


## All'apertura di una schermata: dimentica ciò che nel frattempo è stato rilasciato. Una levetta già inclinata
## (si arriva camminando) non conta come una nuova spinta.
func sync() -> void:
	if _dpad != Vector2i.ZERO and not DPAD.keys().any(func(b): return DPAD[b] == _dpad and Input.is_joy_button_pressed(_device, b)):
		_dpad = Vector2i.ZERO
	_axis = Vector2(Input.get_joy_axis(_device, JOY_AXIS_LEFT_X), Input.get_joy_axis(_device, JOY_AXIS_LEFT_Y))
	var d := _stick_dir()
	if d != _stick:
		_stick = d
		_next = Time.get_ticks_msec() + DELAY_MS


## Una direzione già tenuta non ripete più finché non arriva una nuova spinta (pannello aperto camminando).
func hold() -> void:
	_next = 1 << 62


func _step(d: Vector2i) -> Vector2i:
	_next = Time.get_ticks_msec() + DELAY_MS
	return d


func _stick_dir() -> Vector2i:
	var a := _axis.abs()
	var horizontal := a.x > a.y
	if _stick != Vector2i.ZERO:
		horizontal = a.x > a.y - SWITCH if _stick.x != 0 else a.x > a.y + SWITCH
	var v := _axis.x if horizontal else _axis.y
	if absf(v) < (RELEASE if _stick != Vector2i.ZERO else ENGAGE):
		return Vector2i.ZERO
	return Vector2i(int(signf(v)), 0) if horizontal else Vector2i(0, int(signf(v)))
