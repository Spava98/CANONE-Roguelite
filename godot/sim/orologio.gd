class_name Orologio
## L'Orologio Rovescio (docs/plan/boss-redesign.md §22): il pavimento è il suo quadrante, e dalla fase 2 i suoi colpi tornano
## indietro per la stessa strada. Chi ricalca le proprie orme al contrario lo manda fuori tempo. Chiamato da boss_sys.gd e
## world.gd per chi ha `dial` nei dati; lo stato sta in BossState.
## Aghi, lancette e corse dipendono solo da un contatore proprio (`n`), mai sommati tick per tick: il ritorno è identico
## all'andata, e durante una Fermata resta tutto sospeso.

const PIVOT := Vector2(240, 138)
## Le ore a terra: un'ellisse, in senso contrario. L'ora 0 è il XII, in alto.
const FACE := Vector2(150, 78)
const HOURS := 12
const HOP := 14
const MARGIN := 16.0
## Aghi: raggio che ferisce (ago più giocatore).
const NEEDLE_R := 3.0
## Orme: una ogni tot tick, se ti sei spostato abbastanza; quanto prima o dopo e quanto lontano vale; quante ne servono.
const STEP_EVERY := 14
const STEP_GAP := 14.0
const STEP_TIME := 16
const STEP_REACH := 16.0
const STEPS := 6
## Lancette del pavimento: mezza larghezza, e il mozzo che non ferisce.
const HAND_HALF := 6.0
const HUB := 6.0
## Corse: mezza larghezza, e quanti tick prima della partenza la striscia smette di seguirti.
const RUSH_HALF := 13.0
const RUSH_LOCK := 30
## Tredici: gli spicchi, e quanto oltre il bordo si perdona.
const WEDGES := 13
const SPARE := 2.0
const TOLL_SPEED := 100.0


# ─── Il quadrante ───────────────────────────────────────────────────────

static func hour(i: int) -> Vector2:
	var a := -PI / 2 - posmod(i, HOURS) * TAU / HOURS
	return PIVOT + Vector2(cos(a), sin(a)) * FACE


## L'angolo dello spicchio `i` di Tredici (0 = il XII, in alto; poi in senso contrario).
static func wedge(i: int) -> float:
	return -PI / 2 - i * TAU / WEDGES


static func start(w: World) -> Dictionary:
	var best := 0
	for i in HOURS:
		if hour(i).distance_to(Vector2(w.player.x, w.player.y)) > hour(best).distance_to(Vector2(w.player.x, w.player.y)) + 0.01:
			best = i
	return {"x": hour(best).x, "y": hour(best).y}


static func nearest(x: float, y: float) -> int:
	var best := 0
	for i in HOURS:
		if hour(i).distance_to(Vector2(x, y)) < hour(best).distance_to(Vector2(x, y)) - 0.01:
			best = i
	return best


# ─── Gli aghi ───────────────────────────────────────────────────────────

## Che ora segna il suo orologio al tick `n`, seguendo i tratti (positivi avanti, negativi indietro) con una sosta fra l'uno e
## l'altro. -1 = finito.
static func clock(flow: Dictionary, n: int) -> int:
	var c := 0
	for i in flow.legs.size():
		var leg: int = flow.legs[i]
		if n <= absi(leg):
			return c + signi(leg) * n
		c += leg
		n -= absi(leg)
		if i < flow.legs.size() - 1:
			if n <= int(flow.hold):
				return c
			n -= int(flow.hold)
	return -1


## A che tratto è (0 il primo), e se è fermo in aria.
static func leg(flow: Dictionary) -> Array:
	var n: int = flow.n
	for i in flow.legs.size():
		if n <= absi(flow.legs[i]):
			return [i, false]
		n -= absi(flow.legs[i])
		if n <= int(flow.hold):
			return [i, i < flow.legs.size() - 1]
		n -= int(flow.hold)
	return [flow.legs.size() - 1, false]


## Quanta strada fa un ago dalla sua partenza al muro.
static func _far(w: World, from: Vector2, a: float) -> float:
	var d := Vector2.from_angle(a)
	var out := INF
	if absf(d.x) > 0.0001:
		out = minf(out, ((w.ax1 if d.x > 0 else w.ax0) - from.x) / d.x)
	if absf(d.y) > 0.0001:
		out = minf(out, ((w.ay1 if d.y > 0 else w.ay0) - from.y) / d.y)
	return out


static func _wind(w: World, e: Enemy, b: BossState, A: Dictionary, damage: float) -> void:
	var list := []
	var from := Vector2(e.x, e.y)
	var arms := int(A.arms)
	for k in range(0, int(A.duration) + 1, int(A.every)):
		for i in arms:
			var a: float = b.angle + float(i) / arms * TAU + float(k) / int(A.every) * float(A.step)
			list.append([k, a, _far(w, from, a)])
	var legs: Array = A.get("legs", [int(A.duration) + 300])
	b.flow = {"from": from, "list": list, "speed": float(A.speed) / 60.0, "legs": legs, "hold": int(A.get("hold", 0)), "n": 0, "damage": damage, "back": legs.size() > 1}
	b.prints = []
	b.answers = 0


## Quanto è lontano un ago dalla partenza quando l'orologio segna `c`: 0 = ancora nelle lancette, oltre il muro = piantato.
static func reach(flow: Dictionary, q: Array, c: int) -> float:
	return (c - int(q[0])) * float(flow.speed)


static func _needle_near(flow: Dictionary, at: Vector2, c: int) -> int:
	var r := NEEDLE_R + SimConst.PLAYER_R
	var from: Vector2 = flow.from
	var d := at - from
	for i in flow.list.size():
		var q: Array = flow.list[i]
		var s := (c - int(q[0])) * float(flow.speed)
		if s <= 0 or s >= float(q[2]):
			continue
		if absf(d.x - cos(q[1]) * s) < r and absf(d.y - sin(q[1]) * s) < r and Vector2(d.x - cos(q[1]) * s, d.y - sin(q[1]) * s).length() < r:
			return i
	return -1


# ─── Lancette del pavimento, corse, spicchi ─────────────────────────────

## L'angolo di una lancetta al tick `n` (negativo = avviso), e se ferisce.
static func hand_at(h: Dictionary, n: int) -> Array:
	if n < 0:
		return [h.from, false]
	var dur: int = h.dur
	var k := 1.0
	if n <= dur:
		k = float(n) / dur
	elif h.back and n > dur + int(h.hold):
		k = 1.0 - float(n - dur - int(h.hold)) / dur
	return [h.from + h.sweep * k, k >= 0 and (h.back or n <= dur)]


static func _hand_hits(h: Dictionary, at: Vector2, n: int) -> bool:
	var q := hand_at(h, n)
	if not q[1]:
		return false
	var d := (at - PIVOT).rotated(-float(q[0]))
	return d.x > HUB and d.x < float(h.len) and absf(d.y) < HAND_HALF + SimConst.PLAYER_R


## Dov'è nella corsa al tick `n`; INF se non sta correndo.
static func rush_at(r: Dictionary, n: int) -> Vector2:
	var dur: int = r.dur
	if n < 0:
		return Vector2.INF
	if n <= dur:
		return r.from.lerp(r.to, float(n) / dur)
	n -= dur + int(r.hold)
	if r.back and n >= 0 and n <= dur:
		return r.to.lerp(r.from, float(n) / dur)
	return Vector2.INF


static func safe(t: Dictionary, at: Vector2) -> bool:
	var d := at - PIVOT
	var off := absf(angle_difference(float(t.ang), d.angle()))
	var half := TAU / WEDGES / 2
	return off < half or off < PI / 2 and d.length() * sin(off - half) < SPARE


## Si è feriti in questo punto fra `dt` tick? Ritorna il danno (0 = no). Lo usano il colpo vero (dt 0) e il bot.
static func danger(b: BossState, at: Vector2, dt := 0) -> float:
	if not b.flow.is_empty():
		var c := clock(b.flow, int(b.flow.n) + dt)
		if c >= 0 and _needle_near(b.flow, at, c) >= 0:
			return b.flow.damage
	for h in b.hands:
		if _hand_hits(h, at, int(h.n) + dt):
			return h.damage
	if not b.rush.is_empty():
		var p := rush_at(b.rush, int(b.rush.n) + dt)
		if p != Vector2.INF and p.distance_to(at) < RUSH_HALF + SimConst.PLAYER_R:
			return b.rush.damage
	if not b.thirteen.is_empty() and int(b.thirteen.left) - dt in [0, -1] and not safe(b.thirteen, at):
		return b.thirteen.damage
	return 0.0


# ─── Chiamate da boss_sys.gd e world.gd ─────────────────────────────────

## Cambio di fase o morte: non resta niente che ferisce.
static func fall(w: World, b: BossState) -> void:
	w.tolls = w.tolls.filter(func(r): return not r.has("boss"))
	_still(b)
	b.outcome = ""


static func _still(b: BossState) -> void:
	b.flow = {}
	b.prints = []
	b.answers = 0
	b.hands = []
	b.rush = {}
	b.thirteen = {}


static func update(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	if b.transition > 0:
		_home(e, 24)
		return
	if b.spent <= 0 and b.attack == "":
		b.outcome = ""
		if b.phase == 1:
			_dial(e, b)
		else:
			_home(e, maxi(1, b.next - 4))
	_advance(w, e, b, def)
	_hurt(w, e, b)


## Un'ora all'indietro a ogni battuta.
static func _dial(e: Enemy, b: BossState) -> void:
	if b.hop_t == 0:
		b.hop_from = Vector2(e.x, e.y)
		b.hour = posmod(nearest(e.x, e.y) + 1, HOURS)
	b.hop_t += 1
	if b.hop_t <= HOP:
		var at := b.hop_from.lerp(hour(b.hour), smoothstep(0, 1, b.hop_t / float(HOP)))
		e.x = at.x
		e.y = at.y
	if b.hop_t >= T.beat_ticks:
		b.hop_t = 0


## Torna sul perno in `ticks` tick.
static func _home(e: Enemy, ticks: int) -> void:
	var at := Vector2(e.x, e.y).lerp(PIVOT, 1.0 / maxi(1, ticks))
	e.x = at.x
	e.y = at.y


static func _advance(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	for h in b.hands:
		h.n += 1
	if b.flow.is_empty():
		return
	var was := leg(b.flow)
	b.flow.n += 1
	var c := clock(b.flow, b.flow.n)
	if c < 0 or not b.flow.back and b.flow.list.all(func(q): return reach(b.flow, q, c) >= float(q[2])):
		w.emit({"type": "needlesDrop", "x": e.x, "y": e.y})
		b.flow = {}
		b.prints = []
		return
	var now := leg(b.flow)
	if was != now:
		w.emit({"type": "clockTurn", "x": e.x, "y": e.y, "still": now[1], "leg": now[0]})
	if b.flow.back:
		_steps(w, e, b, def, c, now)


## Le orme: all'andata le lasci, dopo la prima inversione le ricalchi.
static func _steps(w: World, e: Enemy, b: BossState, def: Dictionary, c: int, now: Array) -> void:
	var at := Vector2(w.player.x, w.player.y)
	if now[0] == 0:
		if not now[1] and c > 0 and c % STEP_EVERY == 0 and (b.prints.is_empty() or b.prints[-1].at.distance_to(at) >= STEP_GAP):
			b.prints.append({"c": c, "at": at, "got": false})
			w.emit({"type": "stepLeft", "x": at.x, "y": at.y})
		return
	if now[1]:
		return
	for q in b.prints:
		if q.got or absi(c - int(q.c)) > STEP_TIME or q.at.distance_to(at) > STEP_REACH:
			continue
		q.got = true
		b.answers += 1
		w.emit({"type": "stepBack", "x": q.at.x, "y": q.at.y, "n": b.answers})
		if b.answers >= STEPS:
			_lost(w, e, b, int(def.lost))
			return


## Sei orme: perde il filo, e gli aghi rimasti cadono.
static func _lost(w: World, e: Enemy, b: BossState, ticks: int) -> void:
	w.emit({"type": "needlesDrop", "x": e.x, "y": e.y, "flow": b.flow})
	_still(b)
	b.attack = ""
	b.chain = ""
	b.next = 30
	b.spent = ticks
	b.outcome = "fuori_tempo"
	e.state = "recover"
	w.emit({"type": "clockLost", "x": e.x, "y": e.y})


static func _hurt(w: World, e: Enemy, b: BossState) -> void:
	var at := Vector2(w.player.x, w.player.y)
	var dmg := danger(b, at)
	if dmg <= 0:
		return
	var d := (at - Vector2(e.x, e.y)).normalized()
	Combat.hurt_player(w, dmg, d.x, d.y, e)


static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var windup := int(A.windup)
	var damage := MathX.jround(float(A.damage) * float(def.get("damageMul", 1.0)))
	var k := t - windup
	b.hop_t = T.beat_ticks - 10
	e.state = "windup" if k < 0 else "act"
	match A.verb:
		"needles", "rewind":
			if t == 1 and b.phase > 1:
				e.x = PIVOT.x
				e.y = PIVOT.y
			if k == 0:
				_wind(w, e, b, A, damage)
				w.emit({"type": "clockTurn", "x": e.x, "y": e.y, "still": false, "leg": 0})
			# Gli aghi dell'ultima coppia finiscono la strada da soli: lui può già riprendere a girare.
			return k > int(A.run) if not A.has("legs") else k > 0 and b.flow.is_empty()
		"hand":
			return _hand(w, b, A, t, damage)
		"dash_hours":
			return _rush(w, e, b, A, t, damage)
		"midnight":
			return _midnight(w, e, b, A, k, damage)
		"thirteen":
			return _thirteen(w, b, A, t, damage)
	return false


## La lancetta del pavimento parte poco dietro di te e ti passa sopra. Nella Forbice la corta parte dallo stesso punto, gira al
## contrario, e le due si incrociano alla fine.
static func _hand(w: World, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var windup := int(A.windup)
	var dur := int(A.duration)
	var hold := int(A.get("hold", 0))
	var back: bool = A.get("back", false)
	if t == 1:
		var a := atan2(w.player.y - PIVOT.y, w.player.x - PIVOT.x) + float(A.lead)
		b.hands = [{"from": a, "sweep": -float(A.sweep), "len": 300.0, "n": -windup, "dur": dur, "hold": hold, "back": back, "damage": damage}]
		if A.has("short"):
			b.hands.append({"from": a, "sweep": TAU - float(A.sweep), "len": float(A.short), "n": -windup, "dur": dur, "hold": 0, "back": false, "damage": damage})
		w.emit({"type": "handRise", "x": PIVOT.x, "y": PIVOT.y})
	if t < windup + dur * (2 if back else 1) + hold:
		return false
	if A.has("short"):
		b.outcome = "incrociate"
	b.hands = []
	w.emit({"type": "handRest", "x": PIVOT.x, "y": PIVOT.y, "crossed": A.has("short")})
	return true


## Verso quale ora corre: quella dietro di te, vista da dove sta lui. Passa un po' oltre.
static func _behind(w: World, e: Enemy) -> Vector2:
	var from := Vector2(e.x, e.y)
	var me := Vector2(w.player.x, w.player.y) - from
	var best := hour(nearest(from.x, from.y) + 6)
	var off := INF
	for i in HOURS:
		var d := hour(i) - from
		if d.length() < 40 or d.dot(me) <= 0:
			continue
		var gap := absf(d.normalized().cross(me))
		if gap < off:
			off = gap
			best = hour(i)
	var to := from + (best - from) * 1.15
	return Vector2(clampf(to.x, w.ax0 + MARGIN, w.ax1 - MARGIN), clampf(to.y, w.ay0 + MARGIN, w.ay1 - MARGIN))


static func _rush(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var windup := int(A.windup)
	var dur := int(A.ticks)
	var back: bool = A.get("back", false)
	var hold := int(A.get("hold", 0))
	# Dopo la prima corsa la carica è più corta.
	var gap := int(A.gap)
	var whole := gap + dur * (2 if back else 1) + (hold if back else 0)
	var s := t + gap - windup - 1
	var i := maxi(0, s / whole)
	var n: int = s - i * whole - gap + 1
	if i >= int(A.count):
		b.rush = {}
		b.outcome = "fuori_ora" if A.get("spent", 0) > 0 else ""
		return true
	if b.rush.is_empty() or int(b.rush.i) != i:
		b.rush = {"i": i, "from": Vector2(e.x, e.y), "to": _behind(w, e), "n": n, "dur": dur, "hold": hold, "back": back, "damage": damage}
	b.rush.n = n
	if n < -RUSH_LOCK:
		b.rush.to = _behind(w, e)
	elif n == 0 or back and n == dur + hold:
		w.emit({"type": "clockRush", "x": e.x, "y": e.y, "back": n > 0})
	e.state = "windup" if n < 0 else "act"
	var at := rush_at(b.rush, n)
	if at != Vector2.INF:
		e.x = at.x
		e.y = at.y
	return false


## Tre rintocchi contati: i primi due si fermano prima, il terzo arriva ai muri.
static func _midnight(w: World, e: Enemy, b: BossState, A: Dictionary, k: int, damage: float) -> bool:
	var every := int(A.every)
	if k == -int(A.windup) + 1:
		b.rep = 0
	if k >= 0 and k % every == 0 and k / every < A.stops.size():
		Campanone.ring(w, e.x, e.y, damage)
		var stop: float = A.stops[k / every]
		if stop > 0:
			w.tolls[-1].max = stop
		b.rep = k / every + 1
		w.emit({"type": "midnightToll", "x": e.x, "y": e.y, "n": b.rep})
	if k < (A.stops.size() - 1) * every + 12:
		return false
	b.outcome = "a_mezzanotte"
	return true


## Dodici ore si accendono e colpiscono insieme; il XIII è l'unico posto libero, prima di qua e poi di là.
static func _thirteen(w: World, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var first := int(A.windup)
	var second := int(A.second)
	if t == 1 or t == first + 4:
		b.thirteen = _pick(w, b, t > 1, damage)
		b.thirteen.left = first if t == 1 else second
		b.thirteen.warn = b.thirteen.left
		w.emit({"type": "thirteen", "x": PIVOT.x, "y": PIVOT.y, "again": t > 1})
	if not b.thirteen.is_empty():
		b.thirteen.left -= 1
		if b.thirteen.left == 0:
			w.emit({"type": "hoursStrike", "x": PIVOT.x, "y": PIVOT.y})
	if t < first + 4 + second + 6:
		return false
	b.thirteen = {}
	return true


## Lo spicchio libero: mai il XII, mai quello in cui sei, mai dalla parte opposta.
static func _pick(w: World, b: BossState, again: bool, damage: float) -> Dictionary:
	var me := atan2(w.player.y - PIVOT.y, w.player.x - PIVOT.x)
	var fit := []
	for i in range(1, WEDGES):
		var off := absf(angle_difference(me, wedge(i)))
		if off >= 1.0 and off <= 2.2 and (b.thirteen.is_empty() or i != int(b.thirteen.free)):
			fit.append(i)
	var free: int = w.rng.combat.pick(fit)
	return {"free": free, "ang": wedge(free), "again": again, "damage": damage}


## Quante ore sono accese adesso, nell'ordine in cui si accendono.
static func lit(t: Dictionary) -> int:
	return clampi((int(t.warn) - int(t.left)) / (10 if not t.again else 6) + 1, 0, WEDGES - 1)


# ─── Il bot ─────────────────────────────────────────────────────────────

const LOOK := 26

static func _mine(w: World) -> BossState:
	var e := w.boss
	if e == null or e.dead or e.boss == null or not e.boss.def().has("dial") or e.boss.transition > 0:
		return null
	return e.boss


## Fra quanti tick viene colpito andando da quella parte (LOOK + 1 = mai).
static func _until(w: World, b: BossState, dir: Vector2) -> int:
	var at := Vector2(w.player.x, w.player.y)
	for i in range(2, LOOK + 1, 2):
		var p := at + dir * i * 98.0 / 60.0
		p = Vector2(clampf(p.x, w.ax0 + 5, w.ax1 - 5), clampf(p.y, w.ay0 + 5, w.ay1 - 5))
		if danger(b, p, i) > 0:
			return i
	return LOOK + 1


## Dove andare per non essere colpiti (zero = nessun pericolo in vista). Guarda come chi gioca: meno di mezzo secondo avanti.
static func away(w: World) -> Vector2:
	var b := _mine(w)
	if b == null:
		return Vector2.ZERO
	if not b.thirteen.is_empty() and b.thirteen.left > 0:
		if int(b.thirteen.warn) - int(b.thirteen.left) < 20:
			return Vector2.ZERO
		var me := Vector2(w.player.x, w.player.y) - PIVOT
		var ray := Vector2.from_angle(b.thirteen.ang)
		var gap := ray * maxf(70, me.dot(ray)) - me
		return gap.normalized() if gap.length() > 4 else Vector2(0.001, 0)
	if b.flow.is_empty() and b.hands.is_empty() and b.rush.is_empty():
		return Vector2.ZERO
	if _until(w, b, Vector2.ZERO) > LOOK and _until(w, b, Vector2(w.player.vx, w.player.vy) / 98.0) > LOOK:
		return Vector2.ZERO
	var best := Vector2.ZERO
	var far := 0
	for i in 8:
		var d := Vector2.from_angle(i * TAU / 8)
		var k := _until(w, b, d)
		if k > far:
			far = k
			best = d
	return best


## Non fa in tempo a piedi: scatta.
static func hurry(w: World) -> bool:
	var b := _mine(w)
	if b == null or b.flow.is_empty() and b.hands.is_empty() and b.rush.is_empty() and b.thirteen.is_empty():
		return false
	if not b.thirteen.is_empty():
		return b.thirteen.left in range(1, 5) and not safe(b.thirteen, Vector2(w.player.x, w.player.y))
	return _until(w, b, Vector2(w.player.vx, w.player.vy) / 98.0) <= 6
