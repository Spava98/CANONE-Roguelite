class_name TrombettiereView
## La torretta del Trombettiere (docs/plan/boss-redesign.md §10): pose per verso, getto, rimbalzi, ordini alle reclute, riga
## ALT e la sua morte seduta. Chiamata da boss_view.gd, world_view.gd e canneto_env.gd; arte da art/aseprite/trombettiere.lua e
## trombettiere_room.lua. Solo disegno: legge la simulazione e non la tocca.

const ROOM := "boss_trombettiere"
const ID := "trombettiere"
const PINK := Color(1, 0.35, 0.48)
const GOLD := Color("#ffcf5c")
const PALE := Color("#fff6d8")
const TUNED := Color("#6fd6ff")
## Pixel del foglio sotto i piedi (FOOT in trombettiere.lua).
const FOOT := 26
## La riga ALT nel fondale.
const HALT := Rect2(386, 28, 22, 220)
## Morte: due note brevi, poi si siede (tick).
const NOTES := [61, 82]
const SIT := 143
## Il secondo segnale nel cambio di fase: la nota che esce e quella che si rompe (tick dall'inizio).
const TRY := [24, 52]

static var _face := 1
static var _recruits := {}
static var _seated := []
static var _end := {}
static var _played := 0


static func reset() -> void:
	_face = 1
	_recruits = {}
	_seated = []
	_end = {}
	_played = 0


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and RoomEnv.template(w) == ROOM


static func boss(w: World) -> Enemy:
	return w.boss if w.boss != null and w.boss.boss != null and w.boss.boss.id == ID else null


# ─── Pose ───────────────────────────────────────────────────────────────

## Dove guarda la tromba: l'angolo dell'attacco in corso, o il giocatore.
static func _angle(w: World, e: Enemy) -> float:
	var b: BossState = e.boss
	if b.beam != null:
		return b.beam.ang
	if b.attack != "":
		match b.def().attacks[b.attack].verb:
			"rally":
				return atan2(b.aim_y, b.aim_x)
			"ricochet":
				return b.angle
	return atan2(w.player.y - e.y, w.player.x - e.x)


static func face(w: World, e: Enemy) -> int:
	if e.boss.transition <= 0 and e.boss.spent <= 0:
		var x := cos(_angle(w, e))
		if absf(x) > 0.12:
			_face = 1 if x > 0 else -1
	return _face


## Verso della tromba, 0 in su … 3 di lato … 6 in giù.
static func _dir(a: float) -> int:
	return clampi(roundi(atan2(sin(a), absf(cos(a))) / (PI / 6)) + 3, 0, 6)


## La campana, dov'è disegnata per quell'angolo (BELL in trombettiere.lua).
static func _bell(e: Enemy, x: float, y: float, a: float) -> Vector2:
	var q := (_dir(a) - 3) * PI / 6
	return Vector2(x + _face * (30 * cos(q) + 9 * pow(absf(sin(q)), 6)), y + e.def.radius - 9 + (48 if q < 0 else 28) * sin(q))


## Posa dei gesti che mirano: [animazione, ms, a ciclo], o vuoto se basta quella comune.
static func pose(w: World, e: Enemy, since: float) -> Array:
	var b: BossState = e.boss
	if b.transition > 0 or b.spent > 0 or b.attack == "" or e.state == "idle":
		return []
	var A: Dictionary = b.def().attacks[b.attack]
	var d := _dir(_angle(w, e))
	var act := e.state == "act"
	match A.verb:
		"rally":
			var wind := float(A.windup) if b.rep == 0 else float(A.gap)
			return ["f%d_%s_parte_%d" % [b.form, "act" if act else "cast", d], since if act else b.at / wind * 625.0, act]
		"breath":
			if act:
				return ["f1_act_nota_%d" % d, (1.0 - float(b.beam.left if b.beam != null else 0.0)) * 2499.0, false]
			return ["f1_cast_nota_%d" % d, b.at / float(A.windup) * 715.0, false]
		"ricochet":
			var last := -1
			var next := 99999
			for q in b.jets:
				if w.tick >= int(q.at):
					last = maxi(last, int(q.at))
				else:
					next = mini(next, int(q.at))
			if last >= 0 and w.tick - last < 14:
				return ["f2_act_spezza_%d" % d, floorf((w.tick - last) / 4.0) * 500.0, false]
			return ["f2_cast_spezza_%d" % d, clampf(1.0 - (next - w.tick) / float(A.windup), 0, 0.99) * 540.0, false]
	return []


# ─── A terra ────────────────────────────────────────────────────────────

static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var alive := e != null and not e.dead
	# La riga ALT: un lampo quando prova il secondo segnale, accesa per sempre quando lo trova.
	var on := 0.0
	if alive:
		if e.boss.transition > 0:
			var t := int(GameData.BOSSES[ID].transition) - int(e.boss.transition)
			on = clampf((t - TRY[0]) / 6.0, 0, 1) * clampf((TRY[1] + 8 - t) / 12.0, 0, 1) * 0.8
		_recruits = {}
		for o in Trombettiere.recruits(w, e):
			_recruits[o.id] = {"x": o.x, "y": o.y + o.def.radius, "face": 1 if w.player.x >= o.x else -1}
	elif not _end.is_empty():
		on = clampf((w.tick - int(_end.t0) - NOTES[0]) / 24.0, 0, 1)
	elif w.cleared:
		on = 1.0
	var lit := RoomEnv.backdrop(w, "_lit")
	if on > 0 and lit != null:
		c.draw_texture_rect_region(lit, HALT, HALT, Color(1, 1, 1, on))
	if alive:
		return
	# Le reclute si fermano e si siedono dove sono.
	for q in _seated:
		var fr := PixelArt.enemy2_index("recover", 0.0, 0.4 if w.tick - int(q.t0) < 20 else 0.9)
		WorldView._ellipse(c, q.x, q.y, 6, 2.5, Color(0, 0, 0, 0.38))
		v._blit(c, PixelArt.enemy2_frame("tromba", fr), q.x, q.y, q.face, 1, 1)
	if not _end.is_empty() and w.tick - int(_end.t0) >= SIT:
		_sprite(v, c, "death", 99999.0, _end.x, _end.y, _end.face)


static func _sprite(v, c: CanvasItem, anim: String, ms: float, x: float, foot: float, side: int) -> void:
	WorldView._ellipse(c, x, foot, 10, 4, Color(0, 0, 0, 0.38))
	v._blit(c, BossView._frame(ID, anim, ms, false), x, foot + FOOT, side, 1, 1)


## Le reclute dell'ultimo istante non cadono: le disegna draw_ground, sedute. True se questa è una di loro.
static func keeps(w: World) -> bool:
	var e := boss(w)
	return here(w) and e != null and e.dead


static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0, "x": d.x, "y": d.y, "face": _face}
		_played = 0
		_seated = _recruits.values()
		for q in _seated:
			q.t0 = w.tick
	var t: int = w.tick - int(_end.t0)
	if t < SIT:
		_sprite(v, c, "death", t * 1000.0 / 60.0, _end.x, _end.y, _end.face)
		for n: int in NOTES:
			var q: float = (t - n) / 34.0
			if q > 0 and q < 1:
				WorldView._ring(c, _end.x + _face * 31, _end.y - 30, 5 + q * 44, Color(GOLD, 0.7 * (1 - q)))
	return true


## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w):
		return []
	var e := boss(w)
	if e == null or e.dead:
		if not _end.is_empty() and _played < NOTES.size() and w.tick - int(_end.t0) >= NOTES[_played]:
			_played += 1
			return [[523.25 if _played == 1 else 392.0, 0.22, "triangle", 0.2]]
		return []
	var b: BossState = e.boss
	if b.transition > 0:
		var t := int(GameData.BOSSES[ID].transition) - int(b.transition)
		if t == TRY[0]:
			return [[523.25, 0.3, "triangle", 0.18]]
		if t == TRY[1]:
			return [[371.0, 0.25, "sawtooth", 0.1], [394.0, 0.3, "sawtooth", 0.08]]
		return []
	if b.attack == "":
		return []
	match b.def().attacks[b.attack].verb:
		"summon":
			if b.at in [4, 14, 24]:
				return [[[392.0, 392.0, 523.25][(b.at - 4) / 10], 0.14, "triangle", 0.12]]
		"rally":
			if b.at == 3 and b.rep == 0:
				return [[392.0, 0.12, "triangle", 0.12]]
			if b.at == 13 and b.rep == 0:
				return [[587.33, 0.22, "triangle", 0.13]]
		"breath":
			if e.state == "act" and b.at % 12 == 0:
				return [[440.0, 0.32, "triangle", 0.09], [659.25, 0.32, "triangle", 0.03]]
		"ricochet":
			if b.jets.any(func(q): return w.tick == int(q.at) + 1):
				return [[466.16, 0.16, "sawtooth", 0.08]]
	return []


# ─── Telegrafi e getti ──────────────────────────────────────────────────

## Corsia di una corsa: piena e tenue, bordi netti, una punta che avanza.
static func _lane(c: CanvasItem, a: Vector2, d: Vector2, length: float, r: float, k: float) -> void:
	var n := d.orthogonal() * r
	c.draw_line(a, a + d * length, Color(PINK, 0.12 + 0.14 * k), r * 2)
	c.draw_line(a + n, a + n + d * length, Color(PINK, 0.45 + 0.5 * k), 1.0)
	c.draw_line(a - n, a - n + d * length, Color(PINK, 0.45 + 0.5 * k), 1.0)
	var tip := a + d * length * k
	c.draw_line(tip, tip - d * 5 + n * 0.7, Color(PINK, 0.5 + 0.5 * k), 1.0)
	c.draw_line(tip, tip - d * 5 - n * 0.7, Color(PINK, 0.5 + 0.5 * k), 1.0)


## La corsa che una recluta sta per ripetere.
static func draw_order(c: CanvasItem, w: World, e: Enemy, ex: float, ey: float) -> void:
	var b := boss(w)
	if b == null or e.state != "windup":
		return
	for q in b.boss.orders:
		if w.tick < int(q.at):
			_lane(c, Vector2(ex, ey), Vector2(q.dx, q.dy), float(q.speed) * int(q.ticks) / 60.0, e.def.radius + 1, clampf(1.0 - float(int(q.at) - w.tick) / int(q.wait), 0, 1))
			return


## Il getto acceso: orlo rosa largo quanto ferisce, cuore d'oro, onde che corrono verso la punta.
static func _jet(c: CanvasItem, a: Vector2, z: Vector2, t: int, a0: float) -> void:
	var L := a.distance_to(z)
	if L < 1:
		return
	var d := (z - a) / L
	var n := d.orthogonal()
	c.draw_line(a, z, Color(PINK, 0.3 * a0), 11.0)
	c.draw_line(a + n * 5, z + n * 5, Color(PINK, 0.85 * a0), 1.0)
	c.draw_line(a - n * 5, z - n * 5, Color(PINK, 0.85 * a0), 1.0)
	c.draw_line(a, z, Color(GOLD, 0.6 * a0), 6.0)
	c.draw_line(a, z, Color(PALE, 0.95 * a0), 2.0)
	var s := fposmod(t * 4.0, 18.0)
	while s < L:
		var p := a + d * s
		c.draw_line(p + n * 4 - d * 2, p, Color(PALE, 0.8 * a0), 1.0)
		c.draw_line(p - n * 4 - d * 2, p, Color(PALE, 0.8 * a0), 1.0)
		s += 18.0


static func _splash(c: CanvasItem, z: Vector2, t: int, a0: float) -> void:
	for i in 6:
		var q := fmod(t * 0.07 + i * 0.17, 1.0)
		var a := i * 1.05 + floorf(t * 0.07 + i * 0.17) * 2.1
		c.draw_rect(Rect2(roundi(z.x + cos(a) * q * 13), roundi(z.y + sin(a) * q * 10), 2, 2), Color(GOLD if i % 2 else PALE, a0 * (1 - q)))


## Avvisi e getti dei suoi verbi. True se disegnati qui.
static func draw_telegraph(c: CanvasItem, w: World, e: Enemy, ex: float, ey: float) -> bool:
	var b: BossState = e.boss
	var at := Vector2(ex, ey)
	for q in b.jets:
		var k := clampf(1.0 - float(int(q.at) - w.tick) / maxf(1, int(q.at) - int(q.t0)), 0, 1)
		var from := _bell(e, ex, ey, atan2(q.pts[1][1] - q.pts[0][1], q.pts[1][0] - q.pts[0][0]))
		for i in q.pts.size() - 1:
			var s := from if i == 0 else Vector2(q.pts[i][0], q.pts[i][1])
			var z := Vector2(q.pts[i + 1][0], q.pts[i + 1][1])
			if w.tick >= int(q.at):
				var a0 := 1.0 - 0.6 * clampf((w.tick - int(q.at)) / float(q.act), 0, 1)
				_jet(c, s, z, w.tick, a0)
				_splash(c, z, w.tick, a0)
			else:
				# Tutto il percorso, rimbalzi compresi; il riempimento corre dal primo tratto all'ultimo.
				var f := clampf(k * (q.pts.size() - 1) * 1.15 - i, 0, 1)
				var n := (z - s).normalized().orthogonal() * 5
				c.draw_line(s, z, Color(PINK, 0.05 + 0.07 * k), 11.0)
				c.draw_line(s, s.lerp(z, f), Color(PINK, 0.2), 11.0)
				c.draw_line(s + n, z + n, Color(PINK, 0.3 + 0.5 * k), 1.0)
				c.draw_line(s - n, z - n, Color(PINK, 0.3 + 0.5 * k), 1.0)
				WorldView._ring(c, z.x, z.y, 6, Color(PINK, 0.4 + 0.5 * k))
	if b.attack == "":
		return true
	var A: Dictionary = b.def().attacks[b.attack]
	match A.verb:
		"rally":
			if e.state == "windup":
				var wind := float(A.windup) if b.rep == 0 else float(A.gap)
				_lane(c, at, Vector2(b.aim_x, b.aim_y), float(A.speed) * float(A.ticks) / 60.0, e.def.radius, clampf(b.at / wind, 0, 1))
		"breath":
			if b.beam == null:
				return true
			var a: float = b.beam.ang
			var z := at + Vector2(cos(a), sin(a)) * float(b.beam.len)
			var from := _bell(e, ex, ey, a)
			if b.beam.on:
				_jet(c, from, z, w.tick, 1.0)
				_splash(c, z, w.tick, 1.0)
				return true
			var k := clampf(b.at / float(A.windup), 0, 1)
			var n := (z - from).normalized().orthogonal() * 5
			c.draw_line(from, z, Color(PINK, 0.06 + 0.12 * k), 11.0)
			c.draw_line(from + n, z + n, Color(PINK, 0.3 + 0.6 * k), 1.0)
			c.draw_line(from - n, z - n, Color(PINK, 0.3 + 0.6 * k), 1.0)
			# Da che parte girerà: un arco con la punta, che cresce mentre prende fiato.
			for rad: float in [52.0, 96.0]:
				var span: float = b.side * 0.75 * k * (52.0 / rad)
				var prev: Vector2 = at + Vector2(cos(a), sin(a)) * rad
				for i in 10:
					var q: float = a + span * (i + 1) / 10.0
					var p := at + Vector2(cos(q), sin(q)) * rad
					c.draw_line(prev, p, Color(PINK, 0.4 + 0.5 * k), 1.0)
					prev = p
				var t := Vector2(-sin(a + span), cos(a + span)) * b.side
				var o := t.orthogonal()
				c.draw_line(prev + t * 4, prev + o * 4, Color(PINK, 0.4 + 0.6 * k), 1.0)
				c.draw_line(prev + t * 4, prev - o * 4, Color(PINK, 0.4 + 0.6 * k), 1.0)
	return true


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	if not here(w):
		return
	# Il bagliore dei forni sale da oltre il parapetto.
	for i in 5:
		var fl := 0.8 + 0.2 * sin(w.tick * 0.05 + i * 1.7)
		v._glow(c, v._glow_warm, -20 + i * 100, 196, Color(1, 0.5, 0.2, 0.26 * fl))
	for y in [20, 120]:
		v._glow(c, v._glow_warm, -66, y, Color(1, 0.5, 0.2, 0.22))
		v._glow(c, v._glow_warm, 426, y, Color(1, 0.5, 0.2, 0.22))
	var e := boss(w)
	if e == null or e.dead:
		var on := clampf((w.tick - int(_end.t0) - NOTES[0]) / 24.0, 0, 1) if not _end.is_empty() else (1.0 if w.cleared else 0.0)
		if on > 0:
			v._glow(c, v._glow_warm, 344, 78, Color(0.4, 0.75, 0.9, 0.2 * on))
		return
	var b: BossState = e.boss
	if b.beam != null and b.beam.on:
		var a: float = b.beam.ang
		var from := _bell(e, e.x, e.y, a)
		v._glow(c, v._glow40, from.x - 20, from.y - 20, Color(1, 0.75, 0.35, 0.8))
		var L: float = b.beam.len
		var s := 40.0
		while s < L:
			v._glow(c, v._glow40, e.x + cos(a) * s - 20, e.y + sin(a) * s - 20, Color(1, 0.6, 0.35, 0.3))
			s += 26.0
	for q in b.jets:
		if w.tick >= int(q.at):
			for p in q.pts:
				v._glow(c, v._glow40, p[0] - 20, p[1] - 20, Color(1, 0.7, 0.35, 0.6))
