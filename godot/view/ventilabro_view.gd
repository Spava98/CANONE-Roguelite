class_name VentilabroView
## La stanza del Ventilabro (docs/plan/boss-redesign.md §11): il respiro del mantice, l'aria che si vede dalla polvere, valvole,
## canne in parete, squarci, riparo dell'Apnea e la sua morte. Chiamata da boss_view.gd, canneto_env.gd, ottonaio_view.gd e fx.gd;
## arte da art/aseprite/ventilabro.lua e ventilabro_room.lua. Solo disegno: legge la simulazione e non la tocca.

const ROOM := "boss_ventilabro"
const ID := "ventilabro"
const PINK := Color(1, 0.35, 0.48)
const TUNED := Color("#6fd6ff")
const DUST := Color("#e6c79a")
const PALE := Color("#fff6d8")
const MOUTH := Vector2(240, 74)
## Granelli d'aria: numero fisso, così il costo non cambia mai.
const GRAINS := 110
const REACH := 330.0
## Morte (tick): fine dell'ultima inspirazione, accordo delle otto canne, fine del cuoio che si adagia.
const HELD := 64
const CHORD := 92
const END := 180

## Gonfiore disegnato, 0 floscio … 11 gonfio, e quello a cui resta fra una mossa e l'altra.
static var _deg := 3.0
static var _rest := 3.0
static var _flow := 0.0
static var _wind := 0.0
## Giro della polvere nel Vortice (radianti).
static var _spin := 0.0
static var _tick := -1
static var _end := {}
static var _chimed := false


static func reset() -> void:
	_deg = 3.0
	_rest = 3.0
	_flow = 0.0
	_wind = 0.0
	_spin = 0.0
	_tick = -1
	_end = {}
	_chimed = false


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and RoomEnv.template(w) == ROOM


static func boss(w: World) -> Enemy:
	return w.boss if w.boss != null and w.boss.boss != null and w.boss.boss.id == ID else null


# ─── Il respiro ─────────────────────────────────────────────────────────

## Cosa fa il corpo adesso: [gonfiore, bocca, passo per tick]. Gonfio = sta per soffiare, floscio = sta per tirare.
static func _breath(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	if b.spent > 0:
		_rest = 2.0
		return [2.5 + 1.5 * sin(w.tick * 0.08), "slack", 0.3]
	if b.attack == "":
		return [clampf(_rest + sin(w.tick * 0.07), 0, 11), "ajar", 0.4]
	var A: Dictionary = b.def().attacks[b.attack]
	var k := clampf(b.at / float(A.windup), 0, 1)
	var t: int = b.at - int(A.windup)
	match A.verb:
		"inhale":
			_rest = 11.0
			return [11.0 * k, "open" if k < 1 else "shut", 0.5]
		"vortex":
			_rest = 11.0
			if t < 0:
				return [0.0, "ajar", 0.4]
			return [11.0 * clampf(float(t) / int(A.duration), 0, 1), "open" if t < int(A.duration) else "shut", 0.5]
		"blow":
			if t < 0:
				return [11.0, "shut", 0.5]
			_rest = 1.0
			return [11.0 * (1 - clampf(float(t) / int(A.duration), 0, 1)), "open", 0.6]
		"apnea":
			if t < 0:
				return [2.0 + 9.0 * k, "shut", 0.5]
			_rest = 1.0
			return [11.0 * (1 - clampf(float(t) / int(A.duration), 0, 1)), "open", 0.8]
		"gusts":
			var out := b.side > 0
			var q := clampf(float((b.at - 1) % (int(A.windup) + int(A.duration)) - int(A.windup)) / int(A.duration), 0, 1)
			_rest = 5.0
			if e.state == "windup":
				return [11.0 if out else 0.0, "shut" if out else "ajar", 0.9]
			return [11.0 * (1 - q) if out else 11.0 * q, "open", 0.9]
		"valves":
			# Tossisce una valvola per volta.
			var cough: int = (b.at - 1) % int(A.gap)
			var busy := b.at <= int(A.gap) * int(A.count)
			_rest = 6.0
			return [9.0 - cough * 0.8 if busy else 6.0, "open" if busy and cough < 3 else "ajar", 2.0]
		"ances":
			_rest = 5.0
			if t < 0:
				return [10.0 * k, "ajar", 0.6]
			return [10.0 - 4.0 * clampf(t / 40.0, 0, 1), "open", 0.6]
	return [_rest, "ajar", 0.4]


static func _shaking(e: Enemy) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or b.spent > 0:
		return false
	var A: Dictionary = b.def().attacks[b.attack]
	return (A.verb == "apnea" and b.at > 120) or (A.verb == "ances" and e.state == "act") or (A.verb == "blow" and e.state == "windup" and b.at > 30)


## Posa: [animazione, ms, a ciclo].
static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	if b.transition > 0:
		_deg = 11.0 if b.phase == 2 else 3.0
		_rest = _deg
		var t := 1.0 - b.transition / float(b.def().transition)
		return ["trans1" if b.phase == 2 else "trans2", t * 1199.0, false]
	return ["f%d_%s" % [b.form, _breath(w, e)[1]], roundf(_deg) * 100.0 + 50.0, false]


static func lift(w: World, e: Enemy) -> float:
	return -float(w.tick % 2) if _shaking(e) else 0.0


## Una volta per tick: gonfiore e aria seguono il loro valore senza salti.
static func _step(w: World) -> void:
	var n := clampi(w.tick - _tick, 0, 8) if _tick >= 0 else 1
	if n == 0:
		return
	_tick = w.tick
	var e := boss(w)
	var want := 0.0
	if e != null and not e.dead:
		var t := _breath(w, e)
		_deg = clampf(move_toward(_deg, t[0], float(t[2]) * n), 0, 11)
		want = e.boss.wind
		if e.boss.attack == "vortice":
			_spin += 0.012 * n
	elif not _end.is_empty() and w.tick - int(_end.t0) < HELD:
		# L'ultimo respiro: la polvere va verso di lui, poi si ferma.
		want = -90.0 * clampf((HELD - (w.tick - int(_end.t0))) / 24.0, 0, 1)
	_wind = move_toward(_wind, want, 12.0 * n)
	_flow += _wind * n / 60.0 * 1.5


# ─── A terra ────────────────────────────────────────────────────────────

static func draw_ground(v, c: CanvasItem, w: World) -> void:
	_step(w)
	var e := boss(w)
	var alive := e != null and not e.dead
	_draw_walls(c, w, e if alive else null)
	_draw_stumps(c, w)
	if alive:
		_draw_wake(c, w, e)
	_draw_air(c, w)
	if alive:
		_draw_valves(c, w, e)
	elif _end.is_empty():
		_carcass(v, c, "death" if w.cleared else "f1_slack", 1150.0 if w.cleared else 450.0)


static func _carcass(v, c: CanvasItem, anim: String, ms: float) -> void:
	v._blit(c, BossView._frame(ID, anim, ms, false), MOUTH.x, MOUTH.y + 22, 1, 1, 1)


## Canne in parete accese e squarci aperti: pezzi del fondale acceso.
static func _draw_walls(c: CanvasItem, w: World, e: Enemy) -> void:
	var lit := RoomEnv.backdrop(w, "_lit")
	if lit == null:
		return
	var A: Dictionary = GameData.BOSSES[ID].air
	var torn := w.cleared or not _end.is_empty()
	if e != null:
		torn = e.boss.phase == 3 and e.boss.transition < 60
		for r in e.boss.returns:
			var k := clampf(1.0 - float(int(r.at) - w.tick) / (int(A.beats) * T.beat_ticks), 0, 1)
			var box := Rect2(r.x - 10, 0, 20, 34)
			c.draw_texture_rect_region(lit, box, box, Color(0.45, 0.85, 1.3, k) if r.friendly else Color(1, 1, 1, 0.3 + 0.7 * k))
			if not r.friendly:
				# La colonna che scenderà: larga quanto le note, fino in fondo.
				var y0: float = w.ay0 + 8.0
				c.draw_rect(Rect2(r.x - 5, y0, 10, w.ay1 - y0), Color(PINK, 0.06 + 0.12 * k))
				c.draw_rect(Rect2(r.x - 5, y0, 10, (w.ay1 - y0) * k), Color(PINK, 0.14))
				c.draw_rect(Rect2(r.x - 5, y0, 1, w.ay1 - y0), Color(PINK, 0.3 + 0.5 * k))
				c.draw_rect(Rect2(r.x + 4, y0, 1, w.ay1 - y0), Color(PINK, 0.3 + 0.5 * k))
	elif not _end.is_empty():
		var t: int = w.tick - int(_end.t0) - CHORD
		if t >= 0:
			for x in A.pipes:
				var box := Rect2(float(x) - 10, 0, 20, 34)
				c.draw_texture_rect_region(lit, box, box, Color(1, 1, 1, clampf(1.0 - t / float(END - CHORD), 0, 1)))
	if torn:
		for i in A.rips.y.size():
			var box := Rect2(0 if i % 2 == 0 else 464, float(A.rips.y[i]) - 14, 17, 28)
			c.draw_texture_rect_region(lit, box, box)


## Le due canne spezzate: resta il piede.
static func _draw_stumps(c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if not (w.cleared or not _end.is_empty() or (e != null and e.boss.phase == 3)):
		return
	var info: Dictionary = RoomEnv.kit.info.organ
	for o in GameData.ROOMS[ROOM].organs:
		if w.organs.any(func(q): return q.x == o[0] and q.y == o[1]):
			continue
		WorldView._ellipse(c, o[0], o[1] + 5, 15, 5, Color(RoomEnv.INK, 0.5))
		c.draw_texture_rect_region(CannetoEnv._organ, Rect2(roundi(o[0] - info.ax), roundi(o[1] - info.ay) + info.h - 15, info.w, 15), Rect2(0, info.h - 15, info.w, 15))


## Chi fa scudo al vento: canne e riparo (non la parete).
static func _covers(w: World) -> Array:
	return w.obstacles.filter(func(ob): return ob.has("organ") or ob.has("shelter"))


## Quanto manca al muro da `at` verso `d`.
static func _far(w: World, at: Vector2, d: Vector2) -> float:
	var far := 999.0
	if absf(d.x) > 0.001:
		far = minf(far, ((w.ax1 if d.x > 0 else w.ax0) - at.x) / d.x)
	if d.y > 0.001:
		far = minf(far, (w.ay1 - at.y) / d.y)
	return far


## L'ombra del vento dietro canne e riparo: una striscia che si scurisce; durante l'Apnea quella buona è azzurra.
static func _draw_wake(c: CanvasItem, w: World, e: Enemy) -> void:
	var b: BossState = e.boss
	var apnea := b.attack == "apnea"
	if apnea:
		# Tutta la stanza è pericolo, tranne la striscia azzurra.
		var A: Dictionary = b.def().attacks.apnea
		var k := clampf(b.at / float(A.windup), 0, 1)
		if b.at < int(A.windup) + int(A.act):
			c.draw_rect(Rect2(w.ax0, w.ay0, w.ax1 - w.ax0, w.ay1 - w.ay0), Color(PINK, 0.03 + 0.15 * k * k + (0.05 if k > 0.7 and (w.tick >> 3) % 2 == 0 else 0.0)))
	var list := _covers(w)
	if apnea and not b.shelter.is_empty():
		list = [b.shelter]
	elif absf(_wind) < 8:
		return
	for ob in list:
		var at := Vector2(ob.x, ob.y)
		var d := (at - MOUTH).normalized()
		var n := d.orthogonal() * float(ob.r)
		var far := _far(w, at, d)
		if far < 2:
			continue
		var col := Color(TUNED, 0.3) if apnea else Color(RoomEnv.INK, 0.34 * clampf(absf(_wind) / 60.0, 0, 1))
		c.draw_polygon(PackedVector2Array([at + n, at - n, at - n + d * far, at + n + d * far]), PackedColorArray([col, col, col, Color(col, col.a * 0.5)]))
		if apnea:
			c.draw_line(at + n, at + n + d * far, Color(TUNED, 0.8), 1.0)
			c.draw_line(at - n, at - n + d * far, Color(TUNED, 0.8), 1.0)


## La polvere: ogni granello corre sul suo raggio; a vento fermo galleggia, col vento diventa un filo.
static func _draw_air(c: CanvasItem, w: World) -> void:
	var list := _covers(w)
	var force := clampf(absf(_wind) / 70.0, 0, 1.6)
	var fall := 0.0
	var dim := 1.0
	if not _end.is_empty():
		# Morto lui, la polvere cade dritta e si posa.
		var t: int = w.tick - int(_end.t0)
		fall = maxf(0, t - CHORD) * 0.25
		dim = clampf(1.0 - (t - END) / 90.0, 0, 1)
	elif w.cleared:
		return
	if dim <= 0:
		return
	for i in GRAINS:
		var a := fposmod(i * 0.618034 * (PI + 0.5) + _spin * (1.0 + 0.4 * RoomEnv.h01(i + 7.0)), PI + 0.5) - 0.25
		var speed := 0.7 + 0.6 * RoomEnv.h01(i + 3.0)
		var r := 26.0 + fposmod(RoomEnv.h01(i) * REACH + _flow * speed, REACH)
		var dir := Vector2(cos(a), sin(a))
		var p := MOUTH + dir * r
		p.x += sin(w.tick * 0.02 + i) * 3
		p.y += cos(w.tick * 0.017 + i * 2.1) * 2 + fall * speed
		if p.x < w.ax0 + 2 or p.x > w.ax1 - 2 or p.y < w.ay0 + 2 or p.y > w.ay1 - 2:
			continue
		var hid := false
		for ob in list:
			var o := Vector2(ob.x, ob.y) - MOUTH
			if o.dot(dir) < r and o.dot(dir) > 0 and absf(o.cross(dir)) < float(ob.r):
				hid = true
				break
		if hid and force > 0.1:
			continue
		var edge := clampf((r - 26) / 30.0, 0, 1) * clampf((REACH + 26 - r) / 60.0, 0, 1)
		var al := (0.28 + 0.4 * force) * edge * dim
		if force < 0.1:
			c.draw_rect(Rect2(roundi(p.x), roundi(p.y), 1, 1), Color(DUST, al))
		else:
			c.draw_line(p, p - dir * signf(_wind) * (3.0 + 11.0 * force) * speed, Color(PALE if i % 4 == 0 else DUST, al), 1.0)


static func _part(c: CanvasItem, cell: Rect2, x: float, y: float, mod := Color.WHITE) -> void:
	var tex := BossView._load("ventilabro_props.png")
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(x), roundi(y), cell.size.x, cell.size.y), cell, mod)


static func _draw_valves(c: CanvasItem, w: World, e: Enemy) -> void:
	var b: BossState = e.boss
	for q in b.valves:
		if w.tick < int(q.at):
			continue
		var run := absf(float(q.v)) > 40
		WorldView._ellipse(c, q.x, q.y + 4, 6, 2.5, Color(RoomEnv.INK, 0.45))
		_part(c, Rect2(((w.tick / 4) % 4 if absf(float(q.v)) > 1 else 4) * 16, 0, 16, 16), q.x - 8, q.y - 8)
		if run:
			WorldView._ring(c, q.x, q.y, 7, Color(PINK, 0.9))


## Il pezzo di canna del riparo, in piedi (chiamato con gli altri ostacoli). True se disegnato qui.
static func draw_prop(c: CanvasItem, w: World, ob: Dictionary) -> bool:
	if not ob.has("shelter"):
		return false
	var tuned := w.organs.any(func(o): return o.has("shelter") and o.tuned)
	WorldView._ellipse(c, ob.x, ob.y + 4, 16, 6, Color(RoomEnv.INK, 0.5))
	_part(c, Rect2(116 if tuned else 80, 0, 36, 48), ob.x - 18, ob.y - 36)
	return true


# ─── Zone e avvisi ──────────────────────────────────────────────────────

static func draw_hazard(c: CanvasItem, w: World, h: Dictionary) -> bool:
	match h.kind:
		"valve":
			var k := clampf(float(h.t) / h.warn, 0, 1)
			WorldView._disc(c, h.x, h.y, h.r, Color(PINK, 0.08 + 0.1 * k))
			WorldView._disc(c, h.x, h.y, maxf(0.5, h.r * k), Color(PINK, 0.16 + 0.16 * k))
			WorldView._ring(c, h.x, h.y, h.r, Color(PINK, 0.45 + 0.5 * k))
			if k > 0.45 and h.t < h.warn:
				_part(c, Rect2((w.tick / 3) % 4 * 16, 0, 16, 16), h.x - 8, h.y - 8 - (1 - k) * 260)
			return true
		"rip":
			var x0 := minf(h.x, h.x2)
			var L := absf(h.x2 - h.x)
			var box := Rect2(x0, h.y - h.r, L, h.r * 2)
			if h.t >= h.warn + h.act:
				return true
			if h.t < h.warn:
				var k := clampf(float(h.t) / h.warn, 0, 1)
				c.draw_rect(box, Color(PINK, 0.05 + 0.08 * k))
				c.draw_rect(Rect2(x0 if h.x < h.x2 else h.x - L * k, box.position.y, L * k, box.size.y), Color(PINK, 0.12))
				for y: float in [box.position.y, box.end.y - 1]:
					c.draw_rect(Rect2(x0, y, L, 1), Color(PINK, 0.3 + 0.5 * k))
				return true
			c.draw_rect(box, Color(PINK, 0.2))
			for y: float in [box.position.y, box.end.y - 1]:
				c.draw_rect(Rect2(x0, y, L, 1), Color(PINK, 0.85))
			var s := 1.0 if h.x < h.x2 else -1.0
			for i in 34:
				var q := fposmod(RoomEnv.h01(i) * L + w.tick * (5.0 + i % 4), L)
				c.draw_rect(Rect2(h.x + s * q - (0 if s > 0 else 12), roundi(h.y - h.r + 2 + i % 7 * 1.7), 12, 1), Color(PALE if i % 3 == 0 else DUST, 0.75))
			return true
	return false


static func draw_telegraph(c: CanvasItem, w: World, e: Enemy, _ex: float, _ey: float) -> bool:
	var b: BossState = e.boss
	# Il pezzo di canna che cade dal soffitto.
	if not b.shelter.is_empty() and b.shelter.ob == null:
		var left: int = int(b.shelter.at) - w.tick
		if left < 24:
			_part(c, Rect2(80, 0, 36, 48), b.shelter.x - 18, b.shelter.y - 36 - left * 9)
	if b.attack == "" or b.spent > 0 or b.transition > 0:
		return true
	var A: Dictionary = b.def().attacks[b.attack]
	# Cerchi d'aria intorno alla bocca, che dicono il verso: si stringono se tira, si allargano se spinge.
	var dir := 0
	match A.verb:
		"inhale": dir = -1 if e.state == "windup" else 0
		"vortex": dir = -1
		"blow": dir = 1
		"gusts": dir = 1 if b.side > 0 else -1
	if dir != 0:
		for i in 3:
			var q := fposmod(w.tick / 40.0 * dir + i / 3.0, 1.0)
			WorldView._ring(c, MOUTH.x, MOUTH.y, 26 + q * 44, Color(PALE, 0.55 * sin(q * PI)))
	if A.verb == "blow" and e.state == "windup":
		# Ogni valvola inghiottita: la linea da cui uscirà.
		var k := clampf(b.at / float(A.windup), 0, 1)
		for a: float in b.eaten:
			var d := Vector2(cos(a), sin(a))
			var far := _far(w, MOUTH, d)
			c.draw_line(MOUTH + d * 24, MOUTH + d * far, Color(PINK, 0.2 + 0.25 * k), 1.0)
			c.draw_line(MOUTH + d * 24, MOUTH + d * lerpf(24, far, k), Color(PINK, 0.12 + 0.12 * k), 7.0)
	if A.verb == "ances" and e.state == "windup":
		var k := clampf(b.at / float(A.windup), 0, 1)
		WorldView._ring(c, MOUTH.x, MOUTH.y, 24, Color(PINK, 0.3 + 0.6 * k))
		for i in int(A.bullets):
			var a: float = b.angle + i * TAU / int(A.bullets)
			var d := Vector2(cos(a), sin(a))
			if d.y > -0.2:
				c.draw_line(MOUTH + d * 26, MOUTH + d * (26 + 22 * k), Color(PINK, 0.3 + 0.5 * k), 1.0)
	if A.verb == "apnea" and e.state == "windup":
		# I battiti che restano: un anello che si consuma, un segno per battito.
		var left := 1.0 - clampf(b.at / float(A.windup), 0, 1)
		var beats := ceili(left * int(A.windup) / float(T.beat_ticks))
		for i in beats:
			var a := PI / 2 + (i - (beats - 1) / 2.0) * 0.32
			var p := MOUTH + Vector2(cos(a), sin(a)) * 32
			c.draw_rect(Rect2(roundi(p.x) - 1, roundi(p.y) - 1, 3, 3), PINK)
	return true


# ─── Morte ──────────────────────────────────────────────────────────────

static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0}
		_chimed = false
	var t: int = w.tick - int(_end.t0)
	# Cinque fotogrammi d'aria dentro, uno fermo, sei di cuoio che si adagia.
	var f := 5.0
	if t < HELD:
		f = t / float(HELD) * 5.0
	elif t >= CHORD:
		f = minf(11.0, 6.0 + (t - CHORD) / float(END - CHORD) * 6.0)
	_carcass(v, c, "death", floorf(f) * 100.0 + 50.0)
	return true


## L'Apnea è silenzio: tace anche la musica.
static func hushed(w: World) -> bool:
	var e := boss(w)
	return here(w) and e != null and not e.dead and e.boss.attack == "apnea" and e.state == "windup"


## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w):
		return []
	var e := boss(w)
	if e == null or e.dead:
		if not _end.is_empty() and not _chimed and w.tick - int(_end.t0) >= CHORD:
			# L'accordo delle otto canne, che si spegne con lui.
			_chimed = true
			return [[130.81, 2.6, "triangle", 0.12], [196.0, 2.4, "triangle", 0.1], [261.63, 2.2, "triangle", 0.09], [329.63, 2.0, "triangle", 0.07], [523.25, 1.7, "sine", 0.05]]
		return []
	var out := []
	for ev in w.events:
		match ev.type:
			"breathIn":
				out.append([98.0, float(ev.ticks) / 60.0, "triangle", 0.12])
				out.append([147.0, float(ev.ticks) / 60.0, "sine", 0.07])
			"breathOut":
				out.append([73.42, float(ev.ticks) / 60.0 + 0.3, "sawtooth" if ev.get("strong", false) else "triangle", 0.13])
				out.append([110.0, float(ev.ticks) / 60.0, "triangle", 0.08])
			"gulp":
				out.append([174.61 if not ev.tuned else 349.23, 0.1, "sine", 0.1])
	if e.boss.attack == "apnea" and e.state == "windup" and e.boss.at % T.beat_ticks == 1:
		# Un battito per volta, sempre più acuto: l'unica cosa che si sente.
		out.append([110.0 * pow(2.0, e.boss.at / float(T.beat_ticks) / 12.0), 0.12, "sine", 0.16])
	return out


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	if not here(w):
		return
	var pipes: Array = GameData.BOSSES[ID].air.pipes
	var e := boss(w)
	if e == null or e.dead:
		if not _end.is_empty():
			var t: int = w.tick - int(_end.t0) - CHORD
			if t >= 0 and t < END - CHORD:
				for x in pipes:
					v._glow(c, v._glow40, float(x) - 20, 6, Color(1, 0.75, 0.35, 0.7 * (1.0 - t / float(END - CHORD))))
		return
	var b: BossState = e.boss
	for r in b.returns:
		v._glow(c, v._glow40, r.x - 20, 8, Color(0.4, 0.8, 1, 0.7) if r.friendly else Color(1, 0.7, 0.35, 0.6))
	# La luce fra le costole cresce col fiato.
	var k := _deg / 11.0
	var hot := 0.2 if b.form == 1 else 0.5
	v._glow(c, v._glow_warm, MOUTH.x - 60, MOUTH.y - 60, Color(1, 0.55, 0.25, hot * (0.4 + 0.6 * k)))
	if b.form > 1:
		for sx: float in [-46.0, 46.0]:
			v._glow(c, v._glow40, MOUTH.x + sx - 20, 27 - 20 + (15 if b.form == 3 and sx > 0 else 0), Color(1, 0.55, 0.2, 0.3 + 0.3 * k))
