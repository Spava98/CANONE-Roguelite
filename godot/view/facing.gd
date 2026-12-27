class_name Facing
## Da che parte guardano l'eroe e le Voci: otto direzioni, solo grafica. La simulazione ha solo `face` (destra o
## sinistra) e non legge niente da qui.
## Chi attacca guarda dove colpisce; chi scatta o cammina guarda dove va; da fermo resta girato com'era, finché la
## mira non si sposta davvero. Il foglio degli eroi ha cinque viste (heroes.lua): le altre tre sono specchiate.

## Tick per cui, finito l'attacco, si resta girati verso il bersaglio: a colpi ripetuti non si gira avanti e indietro.
const LINGER := 14
## Quanto bisogna superare il confine tra due direzioni per girarsi (radianti): niente sfarfallio sulle diagonali.
const HYST := 0.12
## Da fermi, quanto deve spostarsi la mira per seguirla.
const AIM_MOVE := 0.35
## Riga del foglio per ottante, da est in senso orario: E, SE, S, SO, O, NO, N, NE.
const ROWS := [2, 1, 0, 1, 2, 3, 4, 3]

## src → {id, oct, side, hold, aim, tick}
static var _st := {}


static func update(w: World) -> void:
	var p := w.player
	var going := Vector2(p.dash_dx, p.dash_dy) if p.state == "dash" else Vector2(p.vx, p.vy)
	_turn(p, w.tick, going if p.state == "dash" or absf(p.vx) + absf(p.vy) > 20 else Vector2.ZERO, p.state == "dash")
	for v in w.voices:
		if v.active:
			var step := Vector2(v.x - v.px, v.y - v.py)
			_turn(v, w.tick, step if v.dashing or step.length() > 0.25 else Vector2.ZERO, v.dashing)


static func _turn(a: Actor, tick: int, going: Vector2, dashing: bool) -> void:
	var aim := Vector2(a.aim_x, a.aim_y)
	var s: Dictionary = _st.get(a.src, {})
	if s.is_empty() or s.id != a.get_instance_id() or tick < s.tick:
		s = {"id": a.get_instance_id(), "oct": octant(aim), "side": a.face if a.face != 0 else 1, "hold": 0, "aim": aim, "tick": tick}
		_st[a.src] = s
	s.hold = maxi(0, s.hold - (tick - s.tick))
	s.tick = tick
	var want := Vector2.ZERO
	if dashing:
		want = going
		s.hold = 0
	elif a.ws.is_busy():
		var ws := a.ws
		want = Vector2(ws.dx, ws.dy) if ws.act != "" or ws.beam else aim
		s.hold = LINGER
	elif s.hold > 0:
		return
	elif going != Vector2.ZERO:
		want = going
	elif aim != Vector2.ZERO and absf(aim.angle_to(s.aim)) > AIM_MOVE:
		want = aim
	else:
		return
	s.aim = aim
	if want.length_squared() < 0.0001:
		return
	if absf(angle_difference(s.oct * PI / 4, want.angle())) > PI / 8 + HYST:
		s.oct = octant(want)
	# Dritto in su o in giù il lato resta quello di prima.
	if s.oct != 2 and s.oct != 6:
		s.side = 1 if ROWS_RIGHT.has(s.oct) else -1


const ROWS_RIGHT := [0, 1, 7]


static func octant(v: Vector2) -> int:
	return posmod(roundi(v.angle() / (PI / 4)), 8)


static func _of(a: Actor) -> Dictionary:
	var s: Dictionary = _st.get(a.src, {})
	return s if not s.is_empty() and s.id == a.get_instance_id() else {}


## 1 se guarda a destra, -1 a sinistra: anche il verso in cui si specchia lo sprite.
static func side(a: Actor) -> int:
	var s := _of(a)
	return s.side if not s.is_empty() else (a.face if a.face != 0 else 1)


## Riga del foglio degli eroi (0 fronte, 1 tre quarti, 2 profilo, 3 tre quarti di spalle, 4 spalle).
static func row(a: Actor) -> int:
	var s := _of(a)
	return ROWS[s.oct] if not s.is_empty() else 0


static func vec(a: Actor) -> Vector2:
	var s := _of(a)
	return Vector2.from_angle(s.oct * PI / 4) if not s.is_empty() else Vector2(a.aim_x, a.aim_y)


## Da che lato pende l'arma in guardia: verso l'alto di fronte, in fuori di spalle, se no la testa la nasconde.
static func lean(a: Actor) -> int:
	return side(a) if away(a) else -side(a)


## Dà le spalle a chi guarda: ciò che ha in mano sta dietro al corpo, ciò che ha in spalla davanti.
static func away(a: Actor) -> bool:
	return row(a) >= 3
