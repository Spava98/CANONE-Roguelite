class_name Amanuense
## L'Amanuense (docs/plan/boss-redesign.md §17): ricalca i tuoi passi, ricopia i tuoi colpi dove li hai dati e col loro ritmo,
## indietreggia (e se lo spingi nel suo disegno si macchia), poi canta a memoria e gli manca l'ultima nota.
## Chiamato da boss_sys.gd e combat.gd per chi ha `copyist` nei dati; lo stato sta in BossState, i pericoli in w.hazards.

## Indietreggiando resta lontano dalle pareti; in fase 2 sta nel mezzo, così fra i nastri c'è sempre posto.
const MARGIN := 14.0
const BOX2 := Rect2(110, 80, 260, 120)
## Che cosa conta come un colpo: parate, scatti e chiusure no.
const BLOWS := ["swing", "shoot", "strike", "place", "beamOn", "detonate", "battuta"]


static func _box(w: World, b: BossState) -> Rect2:
	if b.phase >= 2:
		return BOX2
	return Rect2(w.ax0 + MARGIN, w.ay0 + MARGIN, w.ax1 - w.ax0 - MARGIN * 2, w.ay1 - w.ay0 - MARGIN * 2)


## Cambio di fase o morte: l'inchiostro si ritira.
static func fall(w: World, b: BossState) -> void:
	b.sketches = []
	b.blows = []
	b.missing = {}
	b.stained = false
	w.hazards = w.hazards.filter(func(h): return not h.has("copyist"))


static func update(w: World, _e: Enemy, _b: BossState, _def: Dictionary) -> void:
	# Il Tratto ferisce una volta sola: preso un passo, gli altri restano solo inchiostro.
	if w.hazards.any(func(h): return h.kind == "passo" and h.hit):
		for h in w.hazards:
			if h.kind == "passo":
				h.damage = 0.0


# ─── Movimento ──────────────────────────────────────────────────────────

static func _free(w: World, x: float, y: float, r: float) -> bool:
	for o in w.obstacles:
		if MathX.hypot(x - o.x, y - o.y) < o.r + r:
			return false
	return true


## Velocità verso la direzione, fra sedici, che ha il punteggio più alto; `score` riceve il punto d'arrivo.
static func _best(w: World, e: Enemy, b: BossState, speed: float, score: Callable) -> Array:
	var box := _box(w, b)
	var top := -INF
	var out := [0.0, 0.0]
	for i in 16:
		var a := i * TAU / 16
		var x := clampf(e.x + cos(a) * 8, minf(box.position.x, e.x), maxf(box.end.x, e.x))
		var y := clampf(e.y + sin(a) * 8, minf(box.position.y, e.y), maxf(box.end.y, e.y))
		if not _free(w, x, y, e.def.radius + 1):
			continue
		var s: float = score.call(x, y) + 0.6 * (cos(a) * b.head[0] + sin(a) * b.head[1])
		if s > top:
			top = s
			out = [x - e.x, y - e.y]
	var m := MathX.hypot(out[0], out[1])
	if m < 0.5:
		return [0.0, 0.0]
	b.head = [out[0] / m, out[1] / m]
	return [b.head[0] * speed, b.head[1] * speed]


## Si allontana da te, se sei a meno di `near`.
static func retreat(w: World, e: Enemy, b: BossState, speed: float, near: float) -> Array:
	var p := w.player
	b.act = 0
	if MathX.hypot(p.x - e.x, p.y - e.y) >= near:
		return [0.0, 0.0]
	var v := _best(w, e, b, speed, func(x, y): return MathX.hypot(x - p.x, y - p.y))
	b.act = 1 if v[0] != 0 or v[1] != 0 else 0
	return v


## Da lontano sa dove ha disegnato: esce dalla parte più vicina.
static func _leave(w: World, e: Enemy, b: BossState, speed: float) -> Array:
	b.act = 0
	var left := b.sketches.filter(func(s): return not s.done)
	var free := func(x: float, y: float) -> bool: return not left.any(func(s): return touches(s, x, y, e.def.radius + 3))
	if free.call(e.x, e.y):
		return [0.0, 0.0]
	var box := _box(w, b)
	for d in range(6, 96, 6):
		var best := []
		for i in 16:
			var a := i * TAU / 16
			var x := e.x + cos(a) * d
			var y := e.y + sin(a) * d
			if x < box.position.x or x > box.end.x or y < box.position.y or y > box.end.y or not _free(w, x, y, e.def.radius + 1) or not free.call(x, y):
				continue
			var s: float = cos(a) * b.head[0] + sin(a) * b.head[1]
			if best.is_empty() or s > best[2]:
				best = [cos(a), sin(a), s]
		if not best.is_empty():
			b.head = [best[0], best[1]]
			b.act = 1
			return [best[0] * speed, best[1] * speed]
	return [0.0, 0.0]


# ─── Copia ──────────────────────────────────────────────────────────────

## Il disegno `s` tocca un cerchio di raggio `r` in (x, y)?
static func touches(s: Dictionary, x: float, y: float, r: float) -> bool:
	var dx: float = x - s.x
	var dy: float = y - s.y
	match s.shape:
		"ring":
			return MathX.hypot(dx, dy) < s.r + r
		"fan":
			var d := MathX.hypot(dx, dy)
			return d < s.r + r and (d < r + 4 or absf(angle_difference(atan2(s.dy, s.dx), atan2(dy, dx))) < s.arc + asin(clampf(r / d, 0, 1)))
	var u := clampf(dx * s.dx + dy * s.dy, 0, s.len)
	return MathX.hypot(dx - s.dx * u, dy - s.dy * u) < s.r + r


## Un tuo colpo come disegno: la forma dipende dallo Strumento.
static func _sketch(w: World, e: Enemy, A: Dictionary, kind: String, dx: float, dy: float, value: float) -> Dictionary:
	var p := w.player
	var s := {"x": p.x, "y": p.y, "px": p.x, "py": p.y, "dx": dx, "dy": dy, "weapon": w.weapon.id, "done": false}
	match w.weapon.id:
		"diapason":
			s.merge({"shape": "fan", "r": float(A.fan), "arc": float(A.arc)})
		"campane":
			s.merge({"shape": "ring", "r": float(A.bell)})
			if kind == "place":
				s.x = clampf(p.x + dx * value, w.ax0 + 10, w.ax1 - 10)
				s.y = clampf(p.y + dy * value, w.ay0 + 10, w.ay1 - 10)
			else:
				# Percossa: conta la campana più vicina a lui.
				var near := INF
				for q in w.bells:
					var d := MathX.hypot(q.x - e.x, q.y - e.y)
					if d < near:
						near = d
						s.x = q.x
						s.y = q.y
		_:
			s.merge({"shape": "line", "r": 6.0, "len": float(A.shot if w.weapon.id == "arco" else A.beam)})
	return s


## Osservazione: segna i colpi che dai, col loro momento.
static func _watch(w: World, e: Enemy, b: BossState, A: Dictionary, t: int) -> void:
	var p := w.player
	if b.blows.size() >= int(A.most) or (not b.blows.is_empty() and t - int(b.blows[-1].at) < int(A.every)):
		return
	var s := {}
	if p.started != null and BLOWS.has(p.started.kind):
		s = _sketch(w, e, A, p.started.kind, p.started.dx, p.started.dy, p.started.value)
	elif w.weapon.id == "metronomo" and p.ws.beam:
		s = _sketch(w, e, A, "beamOn", p.aim_x, p.aim_y, 0)
	if s.is_empty():
		return
	s.at = t
	b.blows.append(s)
	w.emit({"type": "copyNote", "x": e.x, "y": e.y, "n": b.blows.size()})


## Finita l'osservazione, tutti i disegni sono già a terra: ognuno ha il suo momento.
static func _lay_down(w: World, e: Enemy, b: BossState, A: Dictionary, damage: float) -> void:
	b.sketches = []
	if b.blows.is_empty():
		w.emit({"type": "copyBlank", "x": e.x, "y": e.y})
		return
	var light: bool = A.get("light", 0) > 0
	var from := 0
	for lap in int(A.laps):
		for i in b.blows.size():
			var s: Dictionary = b.blows[i].duplicate()
			var warn := int(A.delay) + from + int(s.at)
			s.merge({"n": i, "lap": lap, "light": light, "warn": warn, "fire": int(A.windup) + warn}, true)
			b.sketches.append(s)
			# Il tempo giusto è quello del disegno: se lui resta stordito, l'inchiostro va avanti lo stesso.
			var h := {"kind": "copia", "copyist": true, "x": s.x, "y": s.y, "r": s.r, "warn": warn, "act": int(A.act), "t": 0, "damage": damage, "hit": false, "sketch": s}
			if s.shape == "line":
				h.x2 = s.x + s.dx * s.len
				h.y2 = s.y + s.dy * s.len
			s.ink = h
			w.hazards.append(h)
		from += int(b.blows[-1].at) - int(b.blows[0].at) + int(A.delay)
	w.emit({"type": "copyDrawn", "x": e.x, "y": e.y, "n": b.blows.size(), "light": light})


static func _copy(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> Array:
	var windup := int(A.windup)
	if t == 1:
		b.blows = []
		b.sketches = []
		w.emit({"type": "copyWatch", "x": e.x, "y": e.y})
	if t <= windup:
		_watch(w, e, b, A, t)
		b.act = 0
		if t == windup:
			_lay_down(w, e, b, A, damage)
		return [0.0, 0.0, false]
	if b.sketches.is_empty():
		return [0.0, 0.0, t >= windup + 20]
	for s in b.sketches:
		if s.ink.t >= s.ink.warn and not s.done:
			if s.ink.t >= s.ink.warn + s.ink.act:
				s.done = true
			elif not s.light and touches(s, e.x, e.y, e.def.radius):
				# Spinto nel suo disegno: il foglio è rovinato e il resto svanisce.
				b.sketches = []
				b.blows = []
				w.hazards = w.hazards.filter(func(h): return h.kind != "copia")
				b.stained = true
				b.spent = int(A.stain)
				w.emit({"type": "inkStain", "x": e.x, "y": e.y})
				return [0.0, 0.0, true]
	if b.sketches.all(func(s): return s.done):
		b.sketches = []
		return [0.0, 0.0, true]
	var p := w.player
	var v: Array
	if s_near(p, e, float(A.near)) or b.sketches[0].light:
		v = retreat(w, e, b, float(A.speed), float(A.near))
	else:
		v = _leave(w, e, b, float(A.speed))
	return [v[0], v[1], false]


static func s_near(p: Player, e: Enemy, near: float) -> bool:
	return MathX.hypot(p.x - e.x, p.y - e.y) < near


# ─── Canto a memoria ────────────────────────────────────────────────────

## Il grado della melodia (con le mezze strade) dopo `q` battute dall'inizio del verso.
static func degree(verse: Array, q: float) -> float:
	var i := clampi(int(q), 0, 6)
	return lerpf(verse[i], verse[mini(i + 1, 6)], smoothstep(0, 1, clampf(q - i, 0, 1)))


static func _hum(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> Array:
	var windup := int(A.windup)
	var p := w.player
	var verse: Array = Palinsesto.SONG[b.verse % Palinsesto.SONG.size()]
	if b.rep == 0:
		# Se il cambio l'ha colto in un angolo, prima torna verso il mezzo.
		b.missing = {}
		var to := Vector2(clampf(e.x, BOX2.position.x, BOX2.end.x), clampf(e.y, BOX2.position.y, BOX2.end.y))
		var d := MathX.hypot(to.x - e.x, to.y - e.y)
		if d > 3 and t < 120:
			e.state = "windup"
			b.act = 1
			b.head = [(to.x - e.x) / d, (to.y - e.y) / d]
			var v := _best(w, e, b, 70.0, func(x, y): return -MathX.hypot(x - to.x, y - to.y))
			return [v[0], v[1], false]
		b.rep = 1
		b.at = 1
		t = 1
	b.act = 0
	if t == 1:
		# I nastri partono ai tuoi lati, mai addosso.
		b.angle = atan2(p.y - e.y, p.x - e.x) + PI / A.arms - (verse[0] - 4.5) * float(A.sway)
		w.emit({"type": "humStart", "x": e.x, "y": e.y, "verse": b.verse % Palinsesto.SONG.size()})
	var k := t - windup
	var beat := T.beat_ticks
	if k < 0:
		return [0.0, 0.0, false]
	if k < 7 * beat:
		if k % beat == 0:
			w.emit({"type": "songNote", "x": e.x, "y": e.y, "n": verse[k / beat]})
		if k % int(A.every) == 0:
			var a: float = b.angle + (degree(verse, k / float(beat)) - 4.5) * float(A.sway)
			for i in int(A.arms):
				Combat.add_shot(w, {"x": e.x, "y": e.y, "vx": cos(a + i * TAU / A.arms) * float(A.speed), "vy": sin(a + i * TAU / A.arms) * float(A.speed), "damage": damage, "life": 420, "look": "canto_oro", "r": 3.0})
		return [0.0, 0.0, false]
	# Manca l'ultima: tace, e il cerchio si chiude in una battuta. Conta solo il primo colpo.
	var at := 8 * beat
	if k == 7 * beat:
		b.missing = {"n": verse[7], "at": t + beat}
		w.emit({"type": "noteMissing", "x": e.x, "y": e.y})
	if k > 7 * beat + 1 and p.started != null and BLOWS.has(p.started.kind):
		if absi(k - at) <= int(A.slack):
			b.verse += 1
			b.stained = true
			b.given += 1
			b.spent = int(A.recall)
			w.emit({"type": "songNote", "x": e.x, "y": e.y, "n": verse[7]})
			w.emit({"type": "noteGiven", "x": e.x, "y": e.y, "px": p.x, "py": p.y, "n": verse[7], "pen": Feats.pen(w, b)})
			b.missing = {}
			return [0.0, 0.0, true]
		return _forget(w, e, b, A)
	if k > at + int(A.slack):
		return _forget(w, e, b, A)
	return [0.0, 0.0, false]


static func _forget(w: World, e: Enemy, b: BossState, A: Dictionary) -> Array:
	b.verse += 1
	b.missing = {}
	b.stained = false
	b.spent = int(A.miss)
	w.emit({"type": "noteLost", "x": e.x, "y": e.y})
	return [0.0, 0.0, true]


# ─── Verbi ──────────────────────────────────────────────────────────────

## Un tick del verbo in corso: [vx, vy, finito].
static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> Array:
	var windup := int(A.windup)
	var p := w.player
	var damage := MathX.jround(float(A.damage) * def.get("damageMul", 1.0))
	e.state = "windup" if t <= windup else "act"
	match A.verb:
		"trace":
			b.act = 0
			if t == windup + 1:
				w.emit({"type": "traceStart", "x": e.x, "y": e.y})
			if t > windup and t <= windup + int(A.write) and (t - windup) % 3 == 1:
				w.hazards.append({"kind": "passo", "copyist": true, "x": p.x, "y": p.y, "r": float(A.half), "warn": int(A.lag), "act": int(A.fresh), "t": 0, "damage": damage, "hit": false})
			return [0.0, 0.0, t >= windup + int(A.write) + int(A.lag) + 10]  # Il resto si asciuga nella pausa.
		"copy":
			return _copy(w, e, b, A, t, damage)
		"spill":
			b.act = 0
			var k := t - 1
			if k % int(A.gap) == 0 and k / int(A.gap) < int(A.count):
				var i := k / int(A.gap)
				var x := p.x
				var y := p.y
				if i > 0:
					x = w.rng.combat.range_f(w.ax0 + 16, w.ax1 - 16)
					y = w.rng.combat.range_f(w.ay0 + 16, w.ay1 - 16)
				w.hazards.append({"kind": "blot", "ink": true, "copyist": true, "x": x, "y": y, "r": float(A.radius), "warn": windup, "act": 6, "t": 0, "damage": damage, "hit": false, "src": {"n": i}})
			return [0.0, 0.0, t >= windup + int(A.count) * int(A.gap) + 10]
		"hum":
			return _hum(w, e, b, A, t, damage)
	return [0.0, 0.0, true]


## Fra un attacco e l'altro, e mentre si riprende: indietreggia.
static func idle(w: World, e: Enemy, b: BossState, phase: Dictionary) -> Array:
	return retreat(w, e, b, float(phase.walk), 130.0)
