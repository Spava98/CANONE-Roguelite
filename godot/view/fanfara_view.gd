class_name FanfaraView
## La piazza d'armi (docs/plan/boss-redesign.md §13): la banda nei suoi quattro versi, la seconda fila che ripassa, corsie, varchi,
## strumenti a terra, lampioni sul battito e la sua morte. Chiamata da boss_view.gd, canneto_env.gd, world_view.gd e fx.gd;
## arte da art/aseprite/fanfara.lua e fanfara_room.lua. Solo disegno: legge la simulazione e non la tocca.

const ROOM := "boss_fanfara"
const ID := "fanfara"
const PINK := Color(1, 0.35, 0.48)
const TUNED := Color("#6fd6ff")
const PALE := Color("#fff6d8")
const GHOST := Color(0.6, 0.66, 0.9, 0.66)
## Lampioni nel fondale acceso (rettangoli) e centro della loro luce.
const LAMPS: Array[Rect2] = [Rect2(119, 3, 12, 11), Rect2(351, 3, 12, 11), Rect2(3, 85, 11, 14), Rect2(3, 197, 11, 14), Rect2(467, 85, 11, 14), Rect2(467, 197, 11, 14)]
## Il tratto di strada consumato, che alla sua morte torna.
const GAP := Rect2(186, 190, 108, 44)
## Le parti del fondale che cambiano (muro alto e strada): il centro no, lì si apre il passaggio.
const WORN: Array[Rect2] = [Rect2(92, 0, 296, 44), Rect2(74, 62, 332, 44), Rect2(74, 190, 332, 44), Rect2(74, 106, 46, 84), Rect2(360, 106, 46, 84)]
## Piedi della fila: quanto sotto il suo punto, e spazio vuoto sotto i piedi nel foglio.
const DOWN := 6.0
const FOOT := 14.0
## Dove si ferma alla fine: accanto allo stemma, sul quale si apre il passaggio per la Biblioteca.
const REST := Vector2(168, 150)
## Cambio 2, l'ultimo giro (tick): la fila si ferma e il mazziere posa la mazza; i sei si dividono lungo la strada, tutti alla
## stessa velocità; ognuno segna il passo, dà l'ultima nota su un mezzo battito e si affloscia. Intanto arriva la grancassa.
const LEAVE := 26
const WALK := 108
const ARRIVE := 60
const TITLE := 26
const SOLO := Vector2(56, 64)
## Il posto della divisa rispetto a quello del suo strumento.
const CLOTH := Vector2(13, 3)
## Chi porta quale strumento (per posto): il primo è il mazziere. Da quale fila parte, e da che punto della fila.
const WHO := [2, 0, 1, 0, 0, 1]
const FROM := [[0, 0, 7], [0, -16, -5], [1, -17, -5], [0, 16, -5], [1, 0, 7], [1, 17, -5]]
## Morte (tick): raggiunge il centro, alt, la strada si chiude, le divise si piegano una alla volta.
const CENTRE := 54
const HALT := 84
const FOLD := 100
const END := 170

static var _end := {}
static var _said := -1
## L'ultimo giro in corso: {t0, end, men}, vedi plan().
static var _lap := {}


static func reset() -> void:
	_end = {}
	_said = -1
	_lap = {}


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and RoomEnv.template(w) == ROOM


static func boss(w: World) -> Enemy:
	return w.boss if w.boss != null and w.boss.boss != null and w.boss.boss.id == ID else null


## Tick dall'inizio del cambio verso la fase `phase`, -1 se non è in corso.
static func _changing(b: BossState, phase: int) -> int:
	return int(b.def().phases[phase - 1].transition) - b.transition if b.transition > 0 and b.phase == phase else -1


## Tick dalla sua morte (9999 rientrando nella stanza), -1 se è viva.
static func _after(w: World) -> int:
	var e := boss(w)
	if e != null and not e.dead:
		return -1
	if _end.is_empty():
		return 9999 if w.cleared else -1
	return w.tick - int(_end.t0)


## L'alt: il battito si ferma, e con lui la musica.
static func hushed(w: World) -> bool:
	return here(w) and _after(w) >= HALT and _after(w) < END


static func pulse(w: World) -> float:
	if _after(w) >= HALT:
		return 0.55
	var k := 1.0 - float(w.tick % T.beat_ticks) / T.beat_ticks
	return 0.3 + 0.7 * k * k


# ─── Posa ───────────────────────────────────────────────────────────────

static func _dir(hx: float, hy: float) -> String:
	return "e" if absf(hx) >= absf(hy) else ("s" if hy > 0 else "n")


## La posa di una fila da verso e gesto: [animazione, ms, ciclo].
static func _rank(prefix: String, hx: float, hy: float, act: int, now: float, t: int) -> Array:
	var second := prefix == "second"
	var d := _dir(hx, hy)
	match act:
		Fanfara.AIM:
			return ["%s_%s_%s" % [prefix, "marcia" if second else "mira", d], now, true]
		Fanfara.BLOW:
			return ["%s_suona_%s" % [prefix, d], now, true]
		Fanfara.RUN:
			return ["%s_corre_%s" % [prefix, d], now, true]
		Fanfara.TURN:
			return ["%s_%s_%s" % [prefix, "suona" if second else "gira", d], now if second else t * 1000.0 / 60.0, second]
	return ["%s_marcia_%s" % [prefix, d], now, true]


static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var now := w.tick * 1000.0 / 60.0
	if _changing(b, 2) >= 0:
		return ["trans1", _changing(b, 2) * 1000.0 / 60.0, false]
	var t3 := _changing(b, 3)
	if t3 >= 0:
		if t3 < ARRIVE:
			return ["f3_marcia", now, true]
		# Un colpo per ognuno che cade.
		for m in _lap_of(w, e).men:
			if t3 >= m.fall and t3 < m.fall + 12:
				return ["f3_batte", (t3 - m.fall) * 1000.0 / 60.0, false]
		return ["f3_cerca", now, true]
	if b.phase == 3:
		if b.spent > 0:
			return ["f3_ascolta" if b.listen > 0 else "f3_cerca", now, true]
		if b.attack != "":
			var A: Dictionary = b.def().attacks[b.attack]
			if A.verb == "bassdrum":
				if w.tick < b.seq_at:
					return ["f3_carica", b.at * 1000.0 / 60.0, false]
				return ["f3_batte", ((w.tick - b.seq_at) % T.beat_ticks) * 1000.0 / 60.0, false]
			return ["f3_batte", ((b.at - 1) % int(A.gap)) * 1000.0 / 60.0, false]
		return ["f3_marcia", now, true]
	if b.spent > 0:
		return ["f%d_%s" % [b.form, "ascolta" if b.listen > 0 else "spent"], now, true]
	var t := 0
	if not b.runs.is_empty():
		t = w.tick - int(b.runs[-1].t0)
	return _rank("f%d" % b.form, b.head[0], b.head[1], b.act, now, t)


static func face(e: Enemy) -> int:
	var b: BossState = e.boss
	if b.listen > 0:
		return -1 if e.x < SimConst.CENTER_X else 1  # Verso la canna più vicina.
	if b.transition > 0 or (b.spent > 0 and b.phase < 3):
		return 1
	if b.phase < 3 and _dir(b.head[0], b.head[1]) != "e":
		return 1
	return -1 if b.head[0] < 0 else 1


## Cambio 2: la grancassa arriva da dove passava la seconda fila.
static func hop(e: Enemy) -> Vector2:
	var b: BossState = e.boss
	var t := _changing(b, 3)
	if t < 0 or t >= ARRIVE or b.trace.is_empty():
		return Vector2.ZERO
	return Vector2(b.trace[0][0] - e.x, b.trace[0][1] - e.y)


static func lift(e: Enemy) -> float:
	return -hop(e).y - (DOWN + FOOT - e.def.radius)


# ─── A terra ────────────────────────────────────────────────────────────

static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var after := _after(w)
	_draw_wear(c, w)
	if after >= 0:
		_draw_road(c, w, after)
	_draw_lamps(c, w)
	if after >= 0:
		_draw_kit(c, w, after)
		if after >= 9999:
			v._blit(c, BossView._frame(ID, "death", 17 * 150.0 + 50, false), REST.x, REST.y + FOOT, 1, 1, 1)
		return
	var e := boss(w)
	if e == null:
		return
	var b: BossState = e.boss
	if b.phase == 3:
		# Senza piazza: i lampioni si spengono, la luce resta solo su di lei (draw_lights).
		c.draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.02, 0.05, 0.38 * dark(w)))
	for q in b.walls:
		_draw_gate(c, w, q)
	for q in b.runs:
		_draw_lane(c, w, b, q)
	if b.phase == 3:
		var t := _changing(b, 3)
		if t >= 0:
			_draw_lap(v, c, w, e, t)
		else:
			_draw_kit(c, w, -1)
		_draw_calls(c, w, b)
		for q in b.pulses:
			_draw_pulse(c, w, q)
	_draw_second(v, c, w, e)


## Quanto è spenta la piazza, 0–1: si spegne col cambio 2, si riaccende dopo l'alt.
static func dark(w: World) -> float:
	var after := _after(w)
	if after >= 0:
		return 1.0 - clampf(float(after - HALT) / 40.0, 0, 1)
	var e := boss(w)
	if e == null or e.boss.phase < 3:
		return 0.0
	return clampf(_changing(e.boss, 3) / 90.0, 0, 1) if e.boss.transition > 0 else 1.0


static func _parts(c: CanvasItem, tex: Texture2D, alpha: float) -> void:
	if alpha > 0:
		for box in WORN:
			c.draw_texture_rect_region(tex, box, box, Color(1, 1, 1, alpha))


## La strada nelle fasi 2 e 3: spezzata, poi anche senza stendardi. Appare durante il cambio.
static func _draw_wear(c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if e != null and e.boss.phase > 1:
		var b: BossState = e.boss
		var t2 := _changing(b, 2)
		var t3 := _changing(b, 3)
		if b.phase == 2 or (t3 >= 0 and t3 < 90):
			var tex := RoomEnv.backdrop(w, "_broken")
			if tex != null:
				_parts(c, tex, clampf(t2 / 90.0, 0, 1) if t2 >= 0 else 1.0)
		if b.phase == 3:
			var tex := RoomEnv.backdrop(w, "_bare")
			if tex != null:
				_parts(c, tex, clampf((t3 - 20) / 60.0, 0, 1) if t3 >= 0 else 1.0)


static func _draw_lamps(c: CanvasItem, w: World) -> void:
	var lit := RoomEnv.backdrop(w, "_lit")
	if lit == null:
		return
	for box in LAMPS:
		c.draw_texture_rect_region(lit, box, box, Color(1, 1, 1, pulse(w) * (1.0 - dark(w))))


## La strada si ridisegna nel verso della marcia: da destra a sinistra.
static func _draw_road(c: CanvasItem, w: World, after: int) -> void:
	var tex := RoomEnv.backdrop(w, "_road")
	var k := clampf(float(after - HALT) / (END - HALT - 16), 0, 1)
	if tex == null:
		return
	if after < 9999 and dark(w) > 0:
		c.draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.02, 0.05, 0.38 * dark(w)))
	# Le crepe si chiudono tutte insieme, il tratto cancellato per ultimo.
	_parts(c, tex, clampf(k * 2, 0, 1))
	if k < 1:
		var old := RoomEnv.backdrop(w, "_bare")
		if old != null:
			c.draw_texture_rect_region(old, GAP, GAP)
	var wide := roundf(GAP.size.x * k)
	var box := Rect2(GAP.end.x - wide, GAP.position.y, wide, GAP.size.y)
	c.draw_texture_rect_region(tex, box, box)
	if k < 1:
		c.draw_rect(Rect2(box.position.x, box.position.y + 4, 2, box.size.y - 8), Color(1, 0.85, 0.5, 0.8))


static func _prop(c: CanvasItem, x: float, y: float, col: int, row: int, mod := Color.WHITE) -> void:
	var tex := BossView._load("fanfara_props.png")
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(x) - 16, roundi(y) - 32, 32, 40), Rect2(col * 32, row * 40, 32, 40), mod)


## I sei strumenti con la loro divisa accanto: a terra, chiamati, piegati (dopo). Il primo posto è del mazziere, col colbacco.
static func _draw_kit(c: CanvasItem, w: World, after: int) -> void:
	var list: Array = GameData.BOSSES[ID].march.fallen
	var e := boss(w)
	for i in list.size():
		var at := Vector2(list[i][0], list[i][1])
		var fold := clampi((after - FOLD - i * 9) / 5, -1, 5) if after >= 0 else -1
		_prop(c, at.x + CLOTH.x, at.y + CLOTH.y, maxi(0, fold) if fold >= 0 else 5, (2 if fold >= 0 else 1) + (2 if i == 0 else 0))
		var cell := 0
		if e != null and not e.dead:
			for q in e.boss.calls:
				if int(q.i) == i:
					cell = 2 if w.tick >= int(q.at) - 14 else 1
		_prop(c, at.x - 5, at.y + 5, (i % 3) * 3 + cell, 0)


# ─── L'ultimo giro (cambio 2) ───────────────────────────────────────────

## Il giro dei sei, deciso all'inizio del cambio: metà in un verso e metà nell'altro, scegliendo la divisione che fa meno strada.
## `men`, per posto: s0 (partenza sulla strada), way (±1), dist, off (dov'era nella fila), go, here (arriva), fall (cade), in tick.
static func plan(def: Dictionary, tick0: int, front: Vector2, back: Vector2) -> Dictionary:
	var list: Array = def.march.fallen
	var whole := Fanfara.length(def)
	var starts := [front, back]
	var best := []
	var far := INF
	for cut in list.size():
		var men := []
		var top := 0.0
		for i in list.size():
			var way := 1 if posmod(i - cut, 6) < 3 else -1
			var from: Vector2 = starts[FROM[i][0]]
			var s0 := Fanfara.nearest(def, from.x, from.y)
			var d := fposmod((Fanfara.nearest(def, list[i][0], list[i][1]) - s0) * way, whole)
			men.append({"i": i, "s0": s0, "way": way, "dist": d, "from": from, "off": Vector2(FROM[i][1], FROM[i][2])})
			top = maxf(top, d)
		if top < far:
			far = top
			best = men
	var order := best.duplicate()
	order.sort_custom(func(a, b): return a.dist < b.dist)
	var half := T.beat_ticks / 2
	var last := 0
	for k in order.size():
		var m: Dictionary = order[k]
		m.go = LEAVE + 3 * (order.size() - 1 - k)
		m.here = m.go + maxi(22, ceili(m.dist / far * WALK))
		# Cade su un mezzo battito della musica, uno alla volta.
		m.fall = maxi(m.here + 8, last + half)
		m.fall += posmod(-(tick0 + m.fall), half)
		last = m.fall
	return {"t0": tick0, "end": last, "men": best, "speed": far / WALK}


static func _lap_of(w: World, e: Enemy) -> Dictionary:
	var b: BossState = e.boss
	var t0 := w.tick - _changing(b, 3)
	if _lap.is_empty() or int(_lap.t0) != t0:
		var front := Vector2(e.x, e.y)
		var back := Vector2(b.trace[0][0], b.trace[0][1]) if not b.trace.is_empty() else front
		_lap = plan(b.def(), t0, front, back)
	return _lap


## Dov'è uno dei sei al tick `t` del cambio (i piedi).
static func _walk(def: Dictionary, m: Dictionary, t: float) -> Vector2:
	var k := clampf((t - m.go) / maxf(1, m.here - m.go), 0, 1)
	var q := Fanfara.road(def, m.s0 + m.way * m.dist * k)
	# Esce dalla fila (o dalla corsa interrotta) e prende la strada nei primi passi.
	var join := clampf((t - m.go) / 22.0, 0, 1)
	join = join * join * (3 - 2 * join)
	var at: Vector2 = (m.from + m.off + Vector2(0, DOWN)).lerp(Vector2(q[0], q[1]) + CLOTH, join)
	return at


static func _draw_solo(c: CanvasItem, at: Vector2, col: int, row: int, turn: int, alpha: float) -> void:
	var tex := BossView._load("fanfara_solo.png")
	if tex == null:
		return
	c.draw_set_transform(Vector2(roundf(at.x), roundf(at.y)), 0, Vector2(turn, 1))
	c.draw_texture_rect_region(tex, Rect2(-28, -56, 56, 64), Rect2(Vector2(col, row) * SOLO, SOLO), Color(1, 1, 1, alpha))
	c.draw_set_transform(Vector2.ZERO)


static func _draw_lap(v, c: CanvasItem, w: World, e: Enemy, t: int) -> void:
	var lap := _lap_of(w, e)
	var def: Dictionary = e.boss.def()
	# La mazza resta dov'è stata posata, e sbiadisce quando ci passa sopra la grancassa.
	if t >= 14:
		_prop(c, lap.men[0].from.x + 4, lap.men[0].from.y + 16, 6, 3, Color(1, 1, 1, 1.0 - clampf((t - 70) / 30.0, 0, 1)))
	var men: Array = lap.men.duplicate()
	var spots := {}
	for m in men:
		spots[m.i] = _walk(def, m, t)
	men.sort_custom(func(a, b): return spots[a.i].y < spots[b.i].y)
	for m in men:
		var at: Vector2 = spots[m.i]
		var who: int = WHO[m.i]
		# Si svuotano strada facendo; chi era nella seconda fila era già trasparente.
		var alpha := lerpf(0.66 if FROM[m.i][0] == 1 else 1.0, 0.8, clampf(t / 60.0, 0, 1))
		if t < m.go:
			_draw_solo(c, at, 8 if (t + m.i * 5) % 20 < 14 else 9, who, 1 if m.i % 2 == 0 else -1, alpha)
		elif t < m.here:
			var ahead := _walk(def, m, t + 2) - at
			var d := _dir(ahead.x, ahead.y)
			var col: int = {"e": 0, "s": 8, "n": 16}[d] + ((t + m.i * 3) / 2) % 8
			_draw_solo(c, at, col, who, -1 if d == "e" and ahead.x < 0 else 1, alpha)
		elif t < m.fall - 8:
			_draw_solo(c, at, 8 + (t / 2) % 8, who, 1, alpha)
		elif t < m.fall:
			_draw_solo(c, at, 24, who, 1, alpha)
		else:
			_draw_drop(c, m, at, t - m.fall, who, alpha)


## L'ultima nota, poi la divisa si affloscia e lo strumento le scivola accanto.
static func _draw_drop(c: CanvasItem, m: Dictionary, at: Vector2, t: int, who: int, alpha: float) -> void:
	if t < 7:
		_draw_solo(c, at, 25, who, 1, 1.0)
		return
	var k := (t - 7) / 4
	if k < 5:
		_draw_solo(c, at, 26 + k, who, 1, lerpf(alpha, 1, k / 5.0))
	else:
		_prop(c, at.x, at.y, mini(k - 1, 5), 3 if who == 2 else 1)
	# Lo strumento: cade in 12 tick, un rimbalzo piccolo, resta.
	var q := clampf((t - 7) / 12.0, 0, 1)
	var bounce := 3.0 * sin(clampf((t - 19) / 8.0, 0, 1) * PI)
	var hand := at + Vector2(2, -14)
	var rest := at - CLOTH + Vector2(-5, 5)
	_prop(c, lerpf(hand.x, rest.x, q), lerpf(hand.y, rest.y, q * q) - bounce, (int(m.i) % 3) * 3, 0)


## È il momento del titolo della fase 3: quando sono caduti tutti, non prima.
static func title_due(w: World) -> bool:
	if not here(w):
		return false
	var e := boss(w)
	if e == null or e.dead or _changing(e.boss, 3) < 0:
		return false
	return _changing(e.boss, 3) == mini(_lap_of(w, e).end + TITLE, int(e.boss.def().phases[2].transition) - 1)


static func _draw_second(v, c: CanvasItem, w: World, e: Enemy) -> void:
	var b: BossState = e.boss
	var s := Fanfara.second(b, b.def())
	if s.is_empty():
		return
	var x: float = s[0]
	var y: float = s[1]
	var act: int = s[4]
	if act != Fanfara.RUN:
		# Quando la raggiunge si accoda, invece di starle addosso.
		var near := maxf(0, 30.0 - MathX.hypot(x - e.x, y - e.y))
		x -= s[2] * near
		y -= s[3] * near
	var p := _rank("second", s[2], s[3], act, w.tick * 1000.0 / 60.0, 0)
	var turn := -1 if s[2] < 0 and _dir(s[2], s[3]) == "e" else 1
	var col := GHOST
	col.a *= 1.0 - clampf((b.transition - 10) / 40.0, 0, 1)
	v._blit(c, BossView._frame(ID, p[0], p[1], p[2]), x, y + DOWN + FOOT, turn, 1, 1, col)


# ─── Avvisi ─────────────────────────────────────────────────────────────

static func _draw_lane(c: CanvasItem, w: World, b: BossState, q: Dictionary) -> void:
	var half: float = b.def().march.half
	var a := Vector2(q.x0, q.y0)
	var d := Vector2(q.dx, q.dy)
	var n := d.orthogonal() * half
	var end: Vector2 = a + d * float(q.len)
	var strip := func(from: Vector2, to: Vector2, col: Color) -> void:
		if from.distance_squared_to(to) > 1:
			c.draw_colored_polygon(PackedVector2Array([from + n, from - n, to - n, to + n]), col)
	var pass_ticks: int = int(q.end) - int(q.at)
	var late := w.tick > int(q.end)
	# Il prossimo passaggio: la prima fila, poi la seconda.
	var start: int = int(q.at) + (Fanfara.echo(b.def()) if late else 0)
	var from: int = int(q.end) if late else int(q.t0)
	var k := clampf(float(w.tick - from) / maxf(1, start - from), 0, 1)
	strip.call(a, end, Color(PINK, 0.1 + 0.1 * k))
	if w.tick < start:
		strip.call(a, a + d * float(q.len) * k, Color(PINK, 0.13))
	else:
		var go := minf(q.len, (w.tick - start) * float(q.speed) / 60.0)
		strip.call(a + d * maxf(0, go - 60), a + d * go, Color(PINK, 0.32))
	for side: float in [-1.0, 1.0]:
		c.draw_line(a + n * side, end + n * side, Color(PINK, 0.45 + 0.5 * k), 1.0)
	c.draw_line(end + n, end - n, Color(PINK, 0.45 + 0.5 * k), 1.0)
	# Frecce come quelle della strada, che scorrono nel verso della corsa.
	var s := fposmod(w.tick * 0.8, 34.0)
	while s < float(q.len) - 8:
		var m := a + d * s
		c.draw_polyline(PackedVector2Array([m - d * 6 + n * 0.32, m, m - d * 6 - n * 0.32]), Color(PALE, 0.3 + 0.4 * k), 2.0)
		s += 34.0
	if pass_ticks > 0 and q.echo and not late:
		# Due tacche sul bordo: qui si ripassa.
		for i in 2:
			var m := a + d * (10.0 + i * 6)
			c.draw_line(m + n * 0.9, m - n * 0.9, Color(GHOST, 0.7), 2.0)


## Il varco si accende prima che il muro parta, e resta segnato finché non è passato.
static func _draw_gate(c: CanvasItem, w: World, q: Dictionary) -> void:
	var t: int = w.tick - int(q.t0)
	var warn: int = int(q.at) - int(q.t0)
	var k := clampf(float(t) / warn, 0, 1)
	var fade := clampf((int(q.at) + 200 - w.tick) / 60.0, 0, 1)
	var x: float = w.ax0 if q.side > 0 else w.ax1
	var g: float = q.gap / 2
	if t < warn:
		var wide := 14.0 * k
		for box: Array in [[w.ay0, q.y - g], [q.y + g, w.ay1]]:
			if box[1] > box[0]:
				c.draw_rect(Rect2(x if q.side > 0 else x - wide, box[0], wide, box[1] - box[0]), Color(PINK, 0.2 + 0.35 * k))
	var top := maxf(w.ay0, q.y - g)
	var low := minf(w.ay1, q.y + g)
	c.draw_rect(Rect2(w.ax0, top, w.ax1 - w.ax0, low - top), Color(TUNED, 0.07 * fade * k))
	for y: float in [top, low]:
		for i in range(0, int(w.ax1 - w.ax0), 12):
			c.draw_rect(Rect2(w.ax0 + i, roundi(y), 6, 1), Color(TUNED, 0.6 * fade * k))


static func _draw_calls(c: CanvasItem, w: World, b: BossState) -> void:
	for q in b.calls:
		var left: int = int(q.at) - w.tick
		if left <= 0:
			continue
		var k := 1.0 - float(left) / maxf(1, int(q.at) - int(q.t0))
		var at := Vector2(q.x, q.y)
		for i: float in [-1.0, 0.0, 1.0]:
			var a: float = float(q.ang) + i * float(q.spread)
			var d := Vector2(cos(a), sin(a))
			c.draw_line(at + d * 14, at + d * (14 + 90 * k), Color(PINK, (0.35 + 0.55 * k) * (1.0 if i == 0 else 0.6)), 1.0)
		WorldView._ring(c, at.x, at.y, 10 + 10 * (1 - k), Color(PINK, 0.3 + 0.6 * k))


static func _draw_pulse(c: CanvasItem, w: World, q: Dictionary) -> void:
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	var at := Vector2(q.x, q.y)
	var r: float = q.r
	var n := clampi(int(r * 0.45), 24, 110)
	for i in n:
		var d0 := Vector2.from_angle(i * TAU / n)
		var d1 := Vector2.from_angle((i + 1) * TAU / n)
		var mid := at + (d0 + d1) * 0.5 * r
		if mid.x < w.ax0 or mid.x > w.ax1 or mid.y < w.ay0 or mid.y > w.ay1:
			continue
		inner.append_array([at + d0 * r, at + d1 * r])
		outer.append_array([at + d0 * (r + 4), at + d1 * (r + 4)])
	if not inner.is_empty():
		c.draw_multiline(inner, Color(PINK, 0.45), 10.0)
		c.draw_multiline(outer, Color(PALE, 0.9), 1.0)


static func draw_telegraph(c: CanvasItem, w: World, e: Enemy, ex: float, ey: float) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or b.spent > 0 or b.transition > 0:
		return true
	var A: Dictionary = b.def().attacks[b.attack]
	if b.act == Fanfara.AIM:
		var k := clampf(b.at / float(A.windup), 0, 1)
		var at := Vector2(ex, ey - 12)
		for side: float in [-0.5, 0.5]:
			var d := Vector2.from_angle(b.angle + side * float(A.spread))
			c.draw_line(at + d * 18, at + d * (18 + 40 * k), Color(PINK, 0.3 + 0.6 * k), 1.0)
		c.draw_arc(at, 18 + 40 * k, b.angle - float(A.spread) / 2, b.angle + float(A.spread) / 2, 12, Color(PINK, 0.3 + 0.6 * k), 1.0)
	elif A.verb == "bassdrum":
		# Un cerchio che si stringe su di lei fino al prossimo colpo; doppio prima dell'onda.
		var i := maxi(0, ceili(float(w.tick - b.seq_at) / T.beat_ticks))
		var left: int = b.seq_at + i * T.beat_ticks - w.tick
		if i < int(A.beats) and left > 0 and left <= 30:
			WorldView._ring(c, ex, ey, 12 + left * 0.9, Color(PINK, 1.0 - left / 40.0), 2.0 if (i + 1) % int(A.strong) == 0 else 1.0)
			if (i + 1) % int(A.strong) == 0:
				WorldView._ring(c, ex, ey, 20 + left * 1.4, Color(PALE, 1.0 - left / 40.0), 1.0)
	return true


# ─── Morte ──────────────────────────────────────────────────────────────

static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0}
		_said = -1
	var t: int = w.tick - int(_end.t0)
	var k := clampf(float(t) / CENTRE, 0, 1)
	var at := Vector2(d.x, d.y - GameData.BOSSES[ID].enemy.radius).lerp(REST, k)
	# Marcia (0–5), mazzuolo su (6–8), alt (9–11), si piega (12–17).
	var f := floorf(t / 9.0)
	if t >= CENTRE:
		f = 6.0 + floorf((t - CENTRE) / 10.0)
	if t >= HALT:
		f = 9.0 + minf(2, floorf((t - HALT) / 14.0))
	if t >= 126:
		f = minf(17.0, 12.0 + floorf((t - 126) / 8.0))
	v._blit(c, BossView._frame(ID, "death", f * 150.0 + 50.0, false), at.x, at.y + FOOT + DOWN * (1 - k), 1, 1, 1)
	return true


## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w):
		return []
	var out := []
	var t := _after(w)
	if t >= 0:
		if t == HALT and _said != w.tick:
			# L'alt: un colpo solo.
			_said = w.tick
			out.append([65.41, 0.9, "sine", 0.26])
			out.append([130.81, 0.2, "triangle", 0.12])
		return out
	var e := boss(w)
	var t3 := _changing(e.boss, 3) if e != null else -1
	if t3 >= 0:
		# Ogni caduta: un colpo di grancassa e una nota della marcia, sempre più bassa e storta.
		var n := 0
		for m in _lap_of(w, e).men:
			n = _lap.men.filter(func(o): return o.fall < m.fall).size()
			if t3 == m.fall:
				out.append([61.74, 0.45, "sine", 0.2])
				out.append([[523.25, 466.16, 392.0, 329.63, 277.18, 233.08][n], 0.3, "sawtooth", 0.05])
				out.append([[519.0, 459.0, 384.0, 321.0, 268.0, 224.0][n], 0.45, "triangle", 0.1])
	for ev in w.events:
		match ev.type:
			"bandCall":
				out.append([349.23, 0.16, "sawtooth", 0.07])
				out.append([523.25, 0.2, "triangle", 0.12])
			"bandTread":
				out.append([73.42, 0.22, "triangle", 0.2])
			"bandRun":
				out.append([174.61, 0.3, "sawtooth", 0.09])
				out.append([261.63, 0.3, "sawtooth", 0.06])
			"bassDrum":
				out.append([49.0 if ev.strong else 61.74, 0.45, "sine", 0.28 if ev.strong else 0.18])
			"lastCall":
				# Le sei note della marcia, una per strumento.
				out.append([[261.63, 329.63, 392.0, 523.25, 392.0, 329.63][int(ev.i)], 0.35, "triangle", 0.16])
			"bandListen":
				out.append([392.0, 0.7, "sine", 0.14])
				out.append([587.33, 0.7, "sine", 0.08])
	return out


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	if not here(w):
		return
	var k := pulse(w) * (1.0 - dark(w))
	for box in LAMPS:
		var at := box.get_center()
		v._glow(c, v._glow_warm, at.x - 60, at.y - 60, Color(1, 0.72, 0.36, 0.34 * k))
	var e := boss(w)
	if e == null or e.dead:
		return
	if e.boss.phase == 3:
		v._glow(c, v._glow_warm, e.x + hop(e).x - 60, e.y + hop(e).y - 66, Color(1, 0.78, 0.45, 0.5 * dark(w)))
	var t3 := _changing(e.boss, 3)
	if t3 >= 0:
		# Un lampo caldo sull'ultima nota di ognuno.
		for m in _lap_of(w, e).men:
			if t3 >= m.fall and t3 < m.fall + 20:
				var at := _walk(e.boss.def(), m, t3)
				v._glow(c, v._glow40, at.x - 20, at.y - 40, Color(1, 0.72, 0.36, 0.7 * (1.0 - (t3 - m.fall) / 20.0)))
	for q in e.boss.calls:
		v._glow(c, v._glow40, q.x - 20, q.y - 20, Color(1, 0.6, 0.3, 0.5))
	if e.boss.listen > 0:
		v._glow(c, v._glow40, e.x - 20, e.y - 40, Color(0.3, 0.7, 1, 0.7))
