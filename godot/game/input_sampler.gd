class_name InputSampler
extends RefCounted
## Costruisce l'InputFrame di un tick da tastiera, mouse e gamepad (porting di sample() in src/engine/input.ts).
## `poll` va chiamato a ogni fotogramma, `sample` a ogni tick: sui monitor veloci e al rallentatore molti
## fotogrammi non hanno un tick, quindi una pressione resta in attesa del prossimo e vale una volta sola.

var using_pad := false
var last_aim := Vector2(0, -1)
## Distanza del nemico agganciato dall'aiuto alla mira, 0 se nessuno (col pad le Campane cadono lì).
var _assist_dist := 0.0
## Scelta da passare al prossimo tick (dono o opzione d'evento), -1 = nessuna.
var choose := -1
## Azioni già premute quando il gioco parte o riprende: non contano finché non vengono rilasciate.
var _held := {}
## Pressioni raccolte da `poll` e non ancora passate a un tick.
var _pressed := {}
const PRESS_ACTIONS: Array[StringName] = [&"attack", &"dash", &"interact", &"special", &"partitura"]


## Da chiamare quando si passa da un menu al gioco: la conferma col pad (A) altrimenti farebbe anche uno scatto.
func hold_until_release() -> void:
	_pressed.clear()
	for a in PRESS_ACTIONS:
		if Input.is_action_pressed(a):
			_held[a] = true


func _blocked(a: StringName) -> bool:
	if _held.has(a) and not Input.is_action_pressed(a):
		_held.erase(a)
	return _held.has(a)


## Raccoglie le pressioni di questo fotogramma. Una volta per fotogramma, anche se non gira nessun tick.
func poll() -> void:
	for a in PRESS_ACTIONS:
		if not _blocked(a) and Input.is_action_just_pressed(a):
			_pressed[a] = true


## Comandi fermi (scena nel Sagrato): si guarda dove si guardava, e i tasti premuti intanto non valgono neanche dopo.
func still() -> InputFrame:
	hold_until_release()
	choose = -1
	var inp := InputFrame.new()
	inp.aim_x = last_aim.x
	inp.aim_y = last_aim.y
	return inp


## `mouse` è la posizione del puntatore in unità di simulazione.
func sample(w: World, mouse: Vector2) -> InputFrame:
	var inp := InputFrame.new()
	var p := w.player
	var pad_move := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var pad_aim := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var key_move := Input.get_vector(&"left", &"right", &"up", &"down")
	if pad_move.length() > 0.25 or pad_aim.length() > 0.3:
		using_pad = true
	elif key_move != Vector2.ZERO or Input.get_last_mouse_velocity().length() > 40:
		using_pad = false

	var aim := Vector2.ZERO
	var aim_dist := 60.0
	if using_pad:
		var m := pad_move if pad_move.length() > 0.2 else Vector2.ZERO
		if m.length() > 1:
			m = m.normalized()
		inp.move_x = m.x
		inp.move_y = m.y
		if pad_aim.length() > 0.3:
			aim = pad_aim.normalized()
		elif m != Vector2.ZERO:
			aim = m.normalized()
		else:
			aim = last_aim
		aim = _aim_assist(w, aim)
		if _assist_dist > 0:
			aim_dist = _assist_dist
	else:
		inp.move_x = key_move.x
		inp.move_y = key_move.y
		var d := mouse - Vector2(p.x, p.y)
		if d.length() > 2:
			aim = d.normalized()
		aim_dist = d.length()
	if aim != Vector2.ZERO:
		last_aim = aim
	inp.aim_x = aim.x
	inp.aim_y = aim.y
	inp.aim_dist = aim_dist
	inp.attack_pressed = _pressed.has(&"attack")
	inp.attack_held = inp.attack_pressed or not _blocked(&"attack") and Input.is_action_pressed(&"attack")
	inp.dash_pressed = _pressed.has(&"dash")
	inp.interact_pressed = _pressed.has(&"interact")
	inp.special_pressed = _pressed.has(&"special")
	inp.partitura_pressed = _pressed.has(&"partitura")
	_pressed.clear()
	inp.choose = choose
	choose = -1
	return inp


## Assistenza di mira: aggancia il nemico più vicino alla direzione puntata.
func _aim_assist(w: World, aim: Vector2) -> Vector2:
	_assist_dist = 0.0
	var cone := deg_to_rad(T.aim_assist_deg)
	if cone <= 0:
		return aim
	var base := aim.angle()
	var best := cone
	var out := aim
	for e in w.enemies:
		if e.dead or e.under:
			continue
		var d := Vector2(e.x - w.player.x, e.y - w.player.y)
		var len := d.length()
		if len > 130 or len < 1:
			continue
		var diff := absf(MathX.ang_diff(d.angle(), base))
		if diff < best:
			best = diff
			out = d / len
			_assist_dist = len
	return out
