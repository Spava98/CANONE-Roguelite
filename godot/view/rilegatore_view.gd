class_name RilegatoreView
## La legatoria chiusa (docs/plan/boss-redesign.md §15): pose del Rilegatore, filo a terra, angoli che si chiudono, nodi, i tre
## fili del Cucito stretto, i libri cuciti sullo scaffale e la sua morte. Chiamata da boss_view.gd, biblioteca_env.gd,
## world_view.gd e fx.gd; arte da art/aseprite/rilegatore.lua e rilegatore_room.lua. Solo disegno: non tocca la simulazione.

const ROOM := "boss_rilegatore"
const ID := "rilegatore"
const PINK := Color(1, 0.35, 0.48)
const THREAD := Color("#f1e6c0")
const SHADE := Color(0.02, 0.02, 0.05, 0.6)
const VOICE := Color("#6fd6ff")
const FOOT := 6.0
## I libri nel fondale (centro), da rilegatore_room.lua: si aprono alla sua morte, uno ogni OPEN_GAP tick.
const BOOKS := [32, 62, 92, 122, 172, 202, 262, 292, 350, 380, 410, 440]
const OPENING := 24
const OPEN_GAP := 9
const END := 150
## In che ordine l'ago tocca gli occhielli (Rilegatore.needle_path) e quali tratti passano dietro la parete.
const VISIT := {0: 1, 3: 3, 4: 4, 1: 6, 2: 7, 5: 9}
const BEHIND := [3, 6]

static var _end := {}
static var _said := -1
## Il filo com'era un attimo fa, per farlo tornare nel rocchetto quando la simulazione lo toglie.
static var _seen := {}
static var _back := {}
static var _web := false


static func reset() -> void:
	_end = {}
	_said = -1
	_seen = {}
	_back = {}
	_web = false


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and RoomEnv.template(w) == ROOM


static func boss(w: World) -> Enemy:
	return w.boss if w.boss != null and w.boss.boss != null and w.boss.boss.id == ID else null


## Tick dalla sua morte (9999 rientrando nella stanza), -1 se è vivo.
static func _after(w: World) -> int:
	var e := boss(w)
	if e != null and not e.dead:
		return -1
	if _end.is_empty():
		return 9999 if w.cleared else -1
	return w.tick - int(_end.t0)


static func hushed(w: World) -> bool:
	return here(w) and _after(w) >= 0 and _after(w) < END


static func _attack(b: BossState) -> Dictionary:
	return b.def().attacks[b.attack] if b.attack != "" else {}


## Tick dall'ultima tirata (Strappo o Cucito stretto), 999 se non ce n'è una in corso.
static func _since(b: BossState) -> int:
	var A := _attack(b)
	if A.is_empty() or b.pulled < 1 or not A.has("every"):
		return 999
	return b.at - int(A.windup) - (int(A.sew) + int(A.warn) if A.verb == "web" else 0) - (b.pulled - 1) * int(A.every)


# ─── Posa ───────────────────────────────────────────────────────────────

static func _dir(x: float, y: float) -> String:
	return "e" if absf(x) >= absf(y) else ("s" if y > 0 else "n")


static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var now := w.tick * 1000.0 / 60.0
	if b.transition > 0:
		return ["trans", (100 - b.transition) * 1000.0 / 60.0, false]
	var f := "f%d" % b.form
	if b.spent > 0:
		return ["f2_avvolto" if _web and b.form == 2 else "%s_spent" % f, now, true]
	if b.attack != "":
		var A := _attack(b)
		_web = A.verb == "web"
		var wind := int(A.windup)
		var up := b.at <= wind
		var late := (b.at - wind) * 1000.0 / 60.0
		match A.verb:
			"sew":
				wind = wind if b.rep == 0 else int(A.gap)
				var dir := _dir(b.aim_x, b.aim_y)
				if b.at <= wind:
					return ["%s_cast_punto_%s" % [f, dir], b.at / float(wind) * 445, false]
				if b.at <= wind + ceili(b.run_len / float(A.speed) * 60):
					return ["%s_corsa_%s" % [f, dir], now, true]
				return ["%s_pianta" % f, now, true]
			"thimble":
				return ["%s_cast_chiama" % f, b.at * 1000.0 / 60.0, false] if up else ["%s_act_chiama" % f, late, false]
			"stitch":
				return ["%s_cast_tira" % f, b.at / float(wind) * 690, false] if up else ["%s_act_tira" % f, _since(b) * 1000.0 / 60.0, false]
			"web":
				if b.rep == 0:
					return ["%s_passo_%s" % [f, _dir(b.head[0], b.head[1])], now * 1.6, true]
				if up:
					return ["f2_cast_lancia", b.at * 1000.0 / 60.0, false]
				return ["f2_act_stringi", _since(b) * 1000.0 / 60.0, false] if _since(b) < 22 else ["f2_act_lancia", now, true]
	if b.act == 1:
		return ["%s_passo_%s" % [f, _dir(b.head[0], b.head[1])], now, true]
	return ["%s_idle" % f, now, true]


static func face(e: Enemy) -> int:
	var b: BossState = e.boss
	if b.transition > 0 or b.spent > 0:
		return 1
	var A := _attack(b)
	if not A.is_empty() and A.verb == "sew":
		return -1 if _dir(b.aim_x, b.aim_y) == "e" and b.aim_x < 0 else 1
	if (b.act == 1 or (not A.is_empty() and A.verb == "web" and b.rep == 0)) and _dir(b.head[0], b.head[1]) == "e":
		return -1 if b.head[0] < 0 else 1
	return 1


# ─── Filo ───────────────────────────────────────────────────────────────

static func _cell(c: CanvasItem, k: int, x: float, y: float, mod := Color.WHITE) -> void:
	var tex := BossView._load("rilegatore_fx.png")
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(x) - 16, roundi(y) - 16, 32, 32), Rect2(k * 32, 0, 32, 32), mod)


static func _line(c: CanvasItem, a: Vector2, z: Vector2, col := THREAD) -> void:
	if a.distance_to(z) < 1:
		return
	c.draw_line(a + Vector2(0, 1), z + Vector2(0, 1), Color(SHADE, SHADE.a * col.a), 1.0)
	c.draw_line(a, z, col, 1.0)


## Il filo teso che vibra dopo una tirata.
static func _taut(c: CanvasItem, a: Vector2, z: Vector2, shake: float, tick: int, col := THREAD) -> void:
	if shake <= 0.2:
		_line(c, a, z, col)
		return
	var side := (z - a).orthogonal().normalized()
	var last := a
	for i in range(1, 9):
		var p := a.lerp(z, i / 8.0) + side * sin(i * PI / 8.0) * shake * (1 if (tick + i / 3) % 2 else -1)
		_line(c, last, p, col)
		last = p


static func _pts(list: Array) -> Array:
	return list.map(func(q): return Vector2(q[0], q[1]))


## La parte finale di una spezzata, dopo averne tolto la frazione k dall'inizio.
static func _tail(c: CanvasItem, pts: Array, k: float) -> void:
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var skip := total * k
	for i in pts.size() - 1:
		var d: float = pts[i].distance_to(pts[i + 1])
		if skip < d:
			_line(c, pts[i].lerp(pts[i + 1], skip / maxf(d, 0.01)), pts[i + 1])
		skip = maxf(0.0, skip - d)


## Occhiello di ogni filo grande, come punto sulla parete.
static func _eyelets() -> Array:
	return GameData.BOSSES[ID].thread.eyelets.map(func(q): return Vector2(q[0], q[1]))


## Ricorda il filo di questo tick; quando sparisce lo fa scorrere fino a lui.
static func _remember(w: World, e: Enemy) -> void:
	var b: BossState = e.boss
	var at := Vector2(e.x, e.y)
	var lines := []
	if b.stitches.size() > 0:
		var pts := _pts(b.stitches)
		if b.pulled > 0 and pts.size() > b.pulled + 1:
			pts = [pts[0]] + pts.slice(b.pulled + 1)
		pts.append(at)
		lines = [pts]
	elif not b.spokes.is_empty():
		lines = _eyelets().map(func(q): return [q, at])
	if lines.is_empty() and not _seen.is_empty() and w.tick - int(_seen.tick) <= 3:
		_back = {"t0": w.tick, "lines": _seen.lines, "for": 44 if b.transition > 0 or e.dead else 18}
	_seen = {} if lines.is_empty() else {"tick": w.tick, "lines": lines}


static func _draw_back(c: CanvasItem, w: World) -> void:
	if _back.is_empty():
		return
	var k := (w.tick - int(_back.t0)) / float(_back["for"])
	if k < 0 or k >= 1:
		_back = {}
		return
	for pts in _back.lines:
		_tail(c, pts, k * k * (3 - 2 * k))


# ─── A terra ────────────────────────────────────────────────────────────

## Le presse al posto dei pilastri comuni.
static func draw_prop(c: CanvasItem, w: World, ob: Dictionary) -> bool:
	if not here(w) or not GameData.ROOMS[ROOM].pillars.any(func(q): return absf(q[0] - ob.x) < 1 and absf(q[1] - ob.y) < 1):
		return false
	var tex := BossView._load("rilegatore_press.png")
	if tex == null:
		return false
	WorldView._ellipse(c, ob.x, ob.y + 8, 18, 4, Color(0.02, 0.02, 0.05, 0.5))
	c.draw_texture(tex, Vector2(roundi(ob.x) - 20, roundi(ob.y) - 38))
	return true


static func _book(c: CanvasItem, w: World, i: int, layer: String, off := Vector2.ZERO) -> void:
	var tex := RoomEnv.backdrop(w, layer)
	if tex != null:
		var box := Rect2(BOOKS[i] - 14, 2, 28, 17)
		c.draw_texture_rect_region(tex, Rect2(box.position + off, box.size), box)


static func _draw_books(c: CanvasItem, w: World, e: Enemy) -> void:
	var after := _after(w)
	if after >= 0:
		for i in BOOKS.size():
			var t := after - OPENING - i * OPEN_GAP
			if t >= 0:
				_book(c, w, i, "_open", Vector2(0, -1 if t < 4 else 0))
				if t < 14:
					c.draw_rect(Rect2(BOOKS[i] - 13, 3, 27, 16), Color(1, 0.95, 0.75, 0.5 * (1 - t / 14.0)))
			elif t > -14:
				_book(c, w, i, "", Vector2((w.tick >> 1) % 2 * 2 - 1, 0))
	elif e != null and _since(e.boss) < 12:
		# A ogni tirata sobbalzano anche i libri che ha cucito.
		for i in BOOKS.size():
			if (i + e.boss.pulled) % 2 == 0:
				_book(c, w, i, "", Vector2((w.tick >> 1) % 2 * 2 - 1, 0))


static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var after := _after(w)
	_draw_books(c, w, e)
	# Occhielli: infilati quando l'ago ci è passato.
	var eyes := _eyelets()
	var gone := _needle_step(e) if e != null and after < 0 else -1.0
	for i in eyes.size():
		_cell(c, 9 if gone >= VISIT[i] else 8, eyes[i].x, eyes[i].y)
	if after >= 9999 or after > END and BossView._death.is_empty():
		# Rientrando nella stanza è ancora seduto dov'era (al centro, se la partita è stata ricaricata).
		var sat := Vector2(_end.get("x", 240.0), _end.get("y", 160.0))
		v._blit(c, BossView._frame(ID, "death", 17 * 139.0 + 50, false), sat.x, sat.y + FOOT, 1, 1, 1)
		return
	if e != null:
		_remember(w, e)
	_draw_back(c, w)
	if e == null or after >= 0:
		return
	var b: BossState = e.boss
	WorldView._ellipse(c, e.x, e.y + e.def.radius, 17, 4, Color(0.01, 0.01, 0.04, 0.5))
	if not b.stitches.is_empty():
		_draw_stitches(c, w, e)
	if gone >= 0:
		_draw_big(c, w, e, gone)


## I punti piantati e il filo fra l'uno e l'altro; gli angoli già chiusi scivolano via.
static func _draw_stitches(c: CanvasItem, w: World, e: Enemy) -> void:
	var b: BossState = e.boss
	var pts := _pts(b.stitches)
	var since := _since(b)
	var shake := maxf(0.0, 3.0 - since * 0.3)
	if b.pulled > 0 and pts.size() > b.pulled + 1:
		var mid: Vector2 = pts[b.pulled]
		var a: Vector2 = pts[0]
		var z: Vector2 = pts[b.pulled + 1]
		if since < 10:
			# Il vertice corre sul filo che lo chiude.
			var k := 1.0 - pow(1.0 - since / 10.0, 2)
			mid = mid.lerp(Geometry2D.get_closest_point_to_segment(mid, a, z), k)
			_line(c, a, mid)
			_line(c, mid, z)
		else:
			_taut(c, a, z, shake, w.tick)
		pts = [a] + pts.slice(b.pulled + 1)
		for i in range(1, pts.size() - 1):
			_line(c, pts[i], pts[i + 1])
	else:
		for i in pts.size() - 1:
			_line(c, pts[i], pts[i + 1])
	if _attack(b).get("verb", "") == "sew" and b.at > 0:
		_line(c, pts[-1], Vector2(e.x, e.y))
	for i in pts.size():
		_cell(c, 10, pts[i].x, pts[i].y)
	for i in b.knots.size():
		var q: Array = b.knots[i]
		WorldView._ring(c, q[0], q[1], 7 + sin(w.tick * 0.1 + i) * 1.2, Color(VOICE, 0.45), 1.0)
		_cell(c, 11 + (w.tick / 16 + i) % 2, q[0], q[1])


# ─── Cucito stretto ─────────────────────────────────────────────────────

## A che tratto del giro è l'ago (la parte intera è il tratto): -1 se non è partito, 99 se ha finito.
static func _needle_step(e: Enemy) -> float:
	var b: BossState = e.boss
	var A := _attack(b)
	if A.is_empty() or A.verb != "web" or b.rep == 0 or b.at < int(A.windup):
		return -1.0
	var k := (b.at - int(A.windup)) / float(A.sew)
	if k >= 1:
		return 99.0
	var path := Rilegatore.needle_path(e, b.def())
	var len := 0.0
	var seg := []
	for i in path.size() - 1:
		seg.append(MathX.hypot(path[i + 1][0] - path[i][0], path[i + 1][1] - path[i][1]) * (0.4 if BEHIND.has(i) else 1.0))
		len += seg[-1]
	var left := len * k
	for i in seg.size():
		if left < seg[i]:
			return i + left / seg[i]
		left -= seg[i]
	return 99.0


## I fili grandi già passati, e quello che l'ago si sta tirando dietro.
static func _draw_big(c: CanvasItem, w: World, e: Enemy, step: float) -> void:
	var b: BossState = e.boss
	var path := _pts(Rilegatore.needle_path(e, b.def()))
	var since := _since(b)
	for i in path.size() - 1:
		if BEHIND.has(i) or step < i:
			continue
		_taut(c, path[i], path[i].lerp(path[i + 1], clampf(step - i, 0, 1)), maxf(0.0, 4.0 - since * 0.3), w.tick, Color(1, 0.55, 0.62) if since < 4 else THREAD)


## Lo spicchio i-esimo fino alle pareti.
static func _wedge(w: World, e: Enemy, i: int) -> PackedVector2Array:
	var s: Array = e.boss.spokes
	# wedge() conta i fili già superati: lo spicchio i sta fra il filo i-1 e il filo i.
	var a: float = s[(i + 5) % 6]
	var z: float = s[i]
	if z < a:
		z += TAU
	var pts := PackedVector2Array([Vector2(e.x, e.y)])
	var stops := [a, z]
	for q in [[w.ax0, w.ay0], [w.ax1, w.ay0], [w.ax1, w.ay1], [w.ax0, w.ay1]]:
		var t := atan2(q[1] - e.y, q[0] - e.x)
		while t < a:
			t += TAU
		if t < z:
			stops.append(t)
	stops.sort()
	for t in stops:
		var d := Vector2.from_angle(t)
		var m := INF
		if absf(d.x) > 0.0001:
			m = minf(m, ((w.ax1 if d.x > 0 else w.ax0) - e.x) / d.x)
		if absf(d.y) > 0.0001:
			m = minf(m, ((w.ay1 if d.y > 0 else w.ay0) - e.y) / d.y)
		pts.append(Vector2(e.x, e.y) + d * m)
	return pts


# ─── Telegrafi ──────────────────────────────────────────────────────────

static func _tri(c: CanvasItem, t: Array, fill: Color, edge: Color) -> void:
	var p := PackedVector2Array([Vector2(t[0][0], t[0][1]), Vector2(t[1][0], t[1][1]), Vector2(t[2][0], t[2][1])])
	if absf((p[1] - p[0]).cross(p[2] - p[0])) > 40:
		c.draw_colored_polygon(p, fill)
	p.append(p[0])
	c.draw_polyline(p, edge, 1.0)


static func draw_telegraph(c: CanvasItem, w: World, e: Enemy, ex: float, ey: float) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or b.spent > 0 or b.transition > 0:
		return true
	var A := _attack(b)
	match A.verb:
		"sew":
			var wind := int(A.windup) if b.rep == 0 else int(A.gap)
			if b.at > wind:
				return true
			var k := b.at / float(wind)
			var d := Vector2(b.aim_x, b.aim_y)
			var side: Vector2 = d.orthogonal() * (e.def.radius + 2)
			var from := Vector2(ex, ey)
			var to: Vector2 = from + d * (b.run_len + e.def.radius)
			c.draw_colored_polygon(PackedVector2Array([from + side, to + side, to - side, from - side]), Color(PINK, 0.1 + 0.2 * k))
			c.draw_line(from + side, to + side, Color(PINK, 0.3 + 0.6 * k), 1.0)
			c.draw_line(from - side, to - side, Color(PINK, 0.3 + 0.6 * k), 1.0)
			# Dove pianterà l'ago: negli ultimi 8 tick la mira è ferma.
			var end := from + d * b.run_len
			WorldView._ring(c, end.x, end.y, 11 - 5 * k, Color(1, 1, 1, 0.9) if b.at > wind - 8 else Color(PINK, 0.4 + 0.5 * k), 1.0)
		"stitch":
			var list := Rilegatore.corners(b)
			for i in range(list.size() - 1, -1, -1):
				var left := int(A.windup) + i * int(A.every) - b.at
				if left <= -8:
					continue
				if left <= 0:
					_tri(c, list[i], Color(1, 0.75, 0.8, 0.6 * (1 + left / 8.0)), Color(1, 1, 1, 0.9))
				else:
					# Il prossimo si riempie; quelli dopo sono solo un contorno, sempre più tenue.
					var soon := clampf(1.0 - left / float(A.every), 0, 1)
					_tri(c, list[i], Color(PINK, 0.06 + 0.3 * soon), Color(PINK, 0.3 + 0.6 * soon))
		"web":
			if b.spokes.is_empty():
				return true
			var next := b.pulled
			var k := b.at - int(A.windup) - int(A.sew)
			if _since(b) < 8:
				for i in 6:
					if i % 2 == (b.side + b.pulled - 1) % 2:
						c.draw_colored_polygon(_wedge(w, e, i), Color(1, 0.75, 0.8, 0.5 * (1 - _since(b) / 8.0)))
			if next < int(A.pulls):
				var left := int(A.warn) + next * int(A.every) - k
				var soon := clampf(1.0 - left / 60.0, 0, 1)
				for i in 6:
					if i % 2 == (b.side + next) % 2:
						var p := _wedge(w, e, i)
						c.draw_colored_polygon(p, Color(PINK, 0.1 + 0.26 * soon))
						p.append(p[0])
						c.draw_polyline(p, Color(PINK, 0.35 + 0.55 * soon), 1.0)
	return true


## L'ago in volo, sopra a tutti.
static func draw_front(c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if not here(w) or e == null or e.dead:
		return
	var step := _needle_step(e)
	if step < 0 or step >= 99 or BEHIND.has(int(step)):
		return
	var path := Rilegatore.needle_path(e, e.boss.def())
	var a := Vector2(path[int(step)][0], path[int(step)][1])
	var z := Vector2(path[int(step) + 1][0], path[int(step) + 1][1])
	var at := a.lerp(z, step - int(step))
	_cell(c, posmod(roundi((z - a).angle() / (PI / 4)), 8), at.x, at.y)


## Una Voce cucita: tre punti d'avorio sopra la testa, che cedono alla fine. True se è cucita (niente segno di pausa).
static func draw_sewn(c: CanvasItem, w: World, x: float, y: float) -> bool:
	if w.tick >= w.sewn_until:
		return false
	var left := w.sewn_until - w.tick
	_cell(c, 13, x + (sin(w.tick * 1.3) if left < 24 else 0.0), y, Color(1, 1, 1, clampf(left / 10.0, 0, 1)))
	return true


# ─── Morte ──────────────────────────────────────────────────────────────

static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0, "x": d.x, "y": d.y}
		if not _seen.is_empty():
			_back = {"t0": w.tick, "lines": _seen.lines, "for": 44}
			_seen = {}
	var t: int = w.tick - int(_end.t0)
	WorldView._ellipse(c, d.x, d.y, 17, 4, Color(0.01, 0.01, 0.04, 0.5))
	v._blit(c, BossView._frame(ID, "death", t * 1000.0 / 60.0, false), d.x, d.y + FOOT, 1, 1, 1)
	return true


# ─── Suoni ──────────────────────────────────────────────────────────────

## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w) or _said == w.tick:
		return []
	var out := []
	var after := _after(w)
	if after >= 0:
		for i in BOOKS.size():
			if after == OPENING + i * OPEN_GAP:
				# Ogni libro, appena aperto, ha una nota. Lui no.
				out.append([[261.63, 329.63, 392.0, 523.25, 440.0, 349.23, 293.66, 349.23, 440.0, 587.33, 493.88, 523.25][i], 0.9, "triangle", 0.11])
	for ev in w.events:
		match ev.type:
			"needleRun":
				out.append([1174.66, 0.07, "sawtooth", 0.04])
				out.append([220.0, 0.16, "triangle", 0.12])
			"stitch":
				out.append([146.83, 0.12, "triangle", 0.2])
				out.append([1567.98, 0.08, "sine", 0.08])
			"knot":
				out.append([659.26 * (1.0 + 0.125 * int(ev.n)), 0.35, "sine", 0.14])
			"stitchPull":
				out.append([196.0 + 32.0 * int(ev.i), 0.3, "sawtooth", 0.08])
				out.append([98.0, 0.25, "triangle", 0.2])
			"needleThrow":
				out.append([880.0, 0.5, "sine", 0.1])
			"webPull":
				out.append([[146.83, 174.61, 196.0][int(ev.i) % 3], 0.5, "sawtooth", 0.1])
				out.append([73.42, 0.4, "triangle", 0.22])
			"voicesSewn":
				out.append([311.13, 0.1, "triangle", 0.16])
				out.append([155.56, 0.5, "sine", 0.18])
			"tangled":
				out.append([130.81, 0.5, "triangle", 0.18])
	if not out.is_empty():
		_said = w.tick
	return out


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var warm := Color(1, 0.78, 0.45)
	v._glow(c, v._glow_warm, 180, 86, Color(warm, 0.34))
	for q in GameData.ROOMS[ROOM].pillars:
		v._glow(c, v._glow_warm, q[0] - 60, q[1] - 70, Color(warm, 0.4))
	var after := _after(w)
	var e := boss(w)
	if after < 0 and e != null:
		for q in e.boss.knots:
			v._glow(c, v._glow40, q[0] - 20, q[1] - 14, Color(0.3, 0.7, 1, 0.55))
	if after >= 0:
		for i in BOOKS.size():
			var k := clampf((after - OPENING - i * OPEN_GAP) / 12.0, 0, 1)
			if k > 0:
				v._glow(c, v._glow40, BOOKS[i] - 20, -8, Color(1, 0.86, 0.55, 0.5 * k))
