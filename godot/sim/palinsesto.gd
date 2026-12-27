class_name Palinsesto
## Il Palinsesto (docs/plan/boss-redesign.md §16): una pergamena appesa che riscrive i propri attacchi.
## Ogni attacco è un elenco di tratti deciso tutto all'inizio (`b.strokes`): resta a terra come segno sbiadito, innocuo, e
## la Raschiatura lo rifà identico dentro una fascia. I tratti diventano pericoli di EnvSys con `ink`, più tre campi:
## `vx` (la parola che corre, la lama), `clip` [y0, y1] (ferisce solo nella fascia) e `gold` (la stesura d'oro).

## Il foglio: chi ci finisce dentro viene spostato fuori.
const BODY := {"hw": 44.0, "y1": 100.0}
const COL := 28.0
const ROWS := 8
const ROW_H := 29.0
const NOTE_REACH := 13.0
## La canzone: quattro versi di otto note, gradi della scala di La minore (1 = La, 8 = La un'ottava sopra).
const SONG := [[1, 3, 5, 4, 3, 2, 3, 1], [3, 5, 6, 5, 4, 3, 4, 2], [5, 6, 8, 7, 6, 5, 6, 4], [5, 4, 3, 2, 3, 2, 1, 1]]
## Dove cominciano le file di note (il bordo basso del foglio) e quanto è largo il passo fra un grado e l'altro.
const SONG_Y := 98.0
const SONG_STEP := 28.0


static func row_y(k: int) -> float:
	return SimConst.ARENA_Y0 + ROW_H * (k + 0.5)


## Dove sta il varco per il grado `n` della scala: nota alta a destra, bassa a sinistra.
static func gap_x(n: int) -> float:
	return SimConst.CENTER_X + (n - 4.5) * SONG_STEP


static func inside(x: float, y: float, margin := 0.0) -> bool:
	return absf(x - SimConst.CENTER_X) < float(BODY.hw) + margin and y < float(BODY.y1) + margin


static func update(w: World, _e: Enemy, _b: BossState, _def: Dictionary) -> void:
	# Il foglio non si attraversa: si esce dal lato più vicino.
	var p := w.player
	if not inside(p.x, p.y, SimConst.PLAYER_R):
		return
	var hw: float = float(BODY.hw) + SimConst.PLAYER_R
	var low: float = float(BODY.y1) + SimConst.PLAYER_R
	if low - p.y <= hw - absf(p.x - SimConst.CENTER_X):
		p.y = low
	else:
		p.x = SimConst.CENTER_X + (hw if p.x >= SimConst.CENTER_X else -hw)


## Cambio di fase o morte: l'inchiostro si ritira e le Voci sbiadite tornano.
static func fall(w: World, b: BossState) -> void:
	b.strokes = []
	b.band = []
	b.reads = []
	b.song = []
	if b.phase < 3:
		b.inked = []
	for v in w.voices:
		v.faded = 0


# ─── Tratti ─────────────────────────────────────────────────────────────

## Una pagina che si volta: colonne di 28 px con un varco che ondeggia. `back` = poi torna, con lo stesso varco.
static func _leaf(w: World, A: Dictionary, from: int) -> Array:
	var out := []
	var cols := 16
	var side := 1 if w.player.x >= SimConst.CENTER_X else -1  # Parte dalla parete lontana da te.
	var gy: float = w.rng.combat.range_f(SimConst.ARENA_Y0 + 60, SimConst.ARENA_Y1 - 60)  # Il varco, ondeggiando, resta tutto nella stanza.
	var every := int(A.every)
	var warn := int(A.windup)
	for lap in (2 if A.get("back", 0) > 0 else 1):
		for i in cols:
			var k := i if lap == 0 else cols - 1 - i
			var x := SimConst.ARENA_X0 + COL * (k + 0.5) if side > 0 else SimConst.ARENA_X1 - COL * (k + 0.5)
			var g := gy + sin(k * 0.4) * 30.0
			var at := from + i * every + (0 if lap == 0 else (cols - 1) * every + int(A.pause) + warn)
			for q in [[float(SimConst.ARENA_Y0), g - float(A.gap) / 2], [g + float(A.gap) / 2, float(SimConst.ARENA_Y1)]]:
				if q[1] - q[0] > 1:
					out.append({"kind": "leaf", "at": at, "warn": warn, "act": 6, "x": x, "y": (q[0] + q[1]) / 2, "hw": COL / 2, "hh": (q[1] - q[0]) / 2, "col": k, "gap": g, "lap": lap, "dir": side if lap == 0 else -side})
	return out


## Parole che corrono sulle righe del pavimento: prima le pari o le dispari, poi le altre al contrario.
static func _line(w: World, A: Dictionary, from: int) -> Array:
	var out := []
	var par := 1 if w.rng.combat.chance(0.5) else 0
	var half := float(A.length) / 2
	var speed := float(A.speed)
	for v in int(A.count):
		var dir := 1 if v % 2 == 0 else -1
		for k in ROWS:
			if k % 2 != (par + v) % 2:
				continue
			out.append({"kind": "word", "at": from + v * int(A.every), "warn": int(A.windup), "act": int((SimConst.ARENA_X1 - SimConst.ARENA_X0 + half * 2) / speed * 60),
				"x": SimConst.ARENA_X0 - half if dir > 0 else SimConst.ARENA_X1 + half, "y": row_y(k), "hw": half, "hh": 11.0, "vx": speed * dir, "row": k})
	return out


## Gocce d'inchiostro: la prima su di te, le altre sparse, mai sotto il foglio.
static func _blots(w: World, A: Dictionary, from: int) -> Array:
	var out := []
	for i in int(A.count):
		var x := w.player.x
		var y := w.player.y
		if i > 0:
			for q in 6:
				x = w.rng.combat.range_f(SimConst.ARENA_X0 + 16, SimConst.ARENA_X1 - 16)
				y = w.rng.combat.range_f(SimConst.ARENA_Y0 + 16, SimConst.ARENA_Y1 - 16)
				if not inside(x, y, 8):
					break
		out.append({"kind": "blot", "at": from + i * int(A.gap), "warn": int(A.windup), "act": 6, "x": x, "y": y, "r": float(A.radius), "n": i})
	return out


static func _draft(w: World, A: Dictionary, from := 0) -> Array:
	match A.verb:
		"leaf":
			return _leaf(w, A, from)
		"line":
			return _line(w, A, from)
	return _blots(w, A, from)


## Ultimo tick in cui un tratto può ancora ferire.
static func last_tick(strokes: Array) -> int:
	var t := 0
	for s in strokes:
		t = maxi(t, int(s.at) + int(s.warn) + int(s.act))
	return t


## Fa comparire i tratti che tocca al tick `t`.
static func _write(w: World, strokes: Array, t: int, damage: float, clip := []) -> void:
	for s in strokes:
		if t == int(s.at) + int(s.warn):
			s.done = true
		if t != int(s.at) + 1:
			continue
		if not clip.is_empty():
			var half: float = s.get("hh", s.get("r", 0.0))
			if s.y + half <= clip[0] or s.y - half >= clip[1]:
				continue
		var h := {"kind": s.kind, "ink": true, "x": s.x, "y": s.y, "r": s.get("r", s.get("hw", 0.0)), "warn": s.warn, "act": s.act, "t": 0, "damage": damage, "hit": false, "src": s}
		for k in ["hw", "hh", "vx", "gold"]:
			if s.has(k):
				h[k] = s[k]
		if not clip.is_empty():
			h.clip = clip
		w.hazards.append(h)


## Quanti tratti passano su un punto (col margine di una nota): le note da leggere stanno dove ce ne sono meno.
static func covered(strokes: Array, x: float, y: float) -> int:
	var n := 0
	for s in strokes:
		if s.get("lap", 0) > 0:
			continue
		if s.has("r"):
			if MathX.hypot(s.x - x, s.y - y) < s.r + 5:
				n += 1
		elif absf(s.y - y) < s.hh + 3 and (s.has("vx") or absf(s.x - x) < s.hw + 3):
			n += 1
	return n


## Quattro note attorno a te, nella fascia: due vicine, due più in là, negli spazi che l'attacco lascia liberi.
static func _place_reads(w: World, b: BossState) -> void:
	b.reads = []
	var c := clampf(w.player.x, SimConst.ARENA_X0 + 104, SimConst.ARENA_X1 - 104)
	for i in 4:
		var want: float = c + [-78, -26, 26, 78][i]
		var best := []
		var score := INF
		for dx in range(-20, 21, 5):
			for y in range(int(b.band[0]) + 10, int(b.band[1]) - 7, 4):
				var x := want + dx
				if inside(x, y, 14) or y < SimConst.ARENA_Y0 + 8 or y > SimConst.ARENA_Y1 - 8:
					continue
				var s := covered(b.strokes, x, y) * 100.0 + absf(dx) + absf(y - (b.band[0] + b.band[1]) / 2.0) * 0.3
				if s < score:
					score = s
					best = [x, y]
		if best.is_empty():
			# Sotto il foglio: la nota passa appena sotto il suo bordo.
			best = [want, float(BODY.y1) + 14]
		b.reads.append({"x": float(best[0]), "y": float(best[1]), "got": false, "n": i})


# ─── Verbi ──────────────────────────────────────────────────────────────

## Un tick del verbo in corso. Ritorna true quando ha finito.
static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	e.state = "windup" if t < int(A.windup) else "act"
	var mul: float = def.get("damageMul", 1.0)
	var damage := MathX.jround(float(A.damage) * mul)
	var done := false
	match A.verb:
		"leaf", "line", "blots":
			if t == 1:
				b.strokes = _draft(w, A)
				w.emit({"type": "inkWrite", "x": e.x, "y": e.y, "verb": A.verb})
			_write(w, b.strokes, t, damage)
			done = t >= last_tick(b.strokes) + 10
		"twodrafts":
			if t == 1:
				var pair: Array = A.pairs[b.draft % A.pairs.size()]
				b.draft += 1
				b.strokes = _draft(w, def.attacks[pair[0]])
				var gold := _draft(w, def.attacks[pair[1]], int(A.delay))
				for s in gold:
					s.gold = true
				b.strokes.append_array(gold)
				w.emit({"type": "inkWrite", "x": e.x, "y": e.y, "verb": "twodrafts"})
			_write(w, b.strokes, t, damage)
			done = t >= last_tick(b.strokes) + 10
		"rewrite":
			done = _rewrite(w, e, b, A, t, damage, mul)
		"song":
			done = _sing(w, e, b, A, t, damage)
	if done and A.has("window") and b.spent <= 0:
		b.spent = int(A.window)
	return done


## Raschiatura: la lama gratta la fascia in cui sei, poi lì riaffiora l'ultimo attacco, con le note da leggere.
static func _rewrite(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float, mul: float) -> bool:
	var warn := int(A.windup)
	var from := warn + int(A.delay)
	if t == 1:
		var y := clampf(w.player.y, SimConst.ARENA_Y0 + float(A.half), SimConst.ARENA_Y1 - float(A.half))
		b.band = [y - float(A.half), y + float(A.half)]
		b.side = 1 if w.player.x >= SimConst.CENTER_X else -1
		var speed := (SimConst.ARENA_X1 - SimConst.ARENA_X0) / float(A.cross) * 60.0
		w.hazards.append({"kind": "blade", "ink": true, "x": SimConst.ARENA_X0 if b.side > 0 else SimConst.ARENA_X1, "y": y, "r": 7.0, "hw": 7.0, "hh": float(A.half),
			"vx": speed * b.side, "warn": warn, "act": int(A.cross), "t": 0, "damage": damage, "hit": false})
		# La Correzione, riaffiorando, fa solo l'andata.
		b.strokes = b.strokes.filter(func(s): return s.get("lap", 0) == 0)
		w.emit({"type": "scrapeWarn", "x": e.x, "y": y})
	if t == warn:
		w.emit({"type": "scrape", "x": e.x, "y": (b.band[0] + b.band[1]) / 2})
	if t > warn and t <= warn + int(A.cross):
		_fade_voices(w, b, A, float(t - warn) / float(A.cross))
	if t == from:
		_place_reads(w, b)
		w.emit({"type": "resurface", "x": w.player.x, "y": (b.band[0] + b.band[1]) / 2})
	if t > from:
		_write(w, b.strokes, t - from, MathX.jround(float(A.again) * mul), b.band)
		if t <= from + int(A.hold):
			for q in b.reads:
				if not q.got and MathX.hypot(w.player.x - q.x, w.player.y - q.y) < NOTE_REACH:
					q.got = true
					w.emit({"type": "noteRead", "x": q.x, "y": q.y, "n": b.reads.filter(func(r): return r.got).size()})
			if not b.reads.is_empty() and b.reads.all(func(r): return r.got):
				# Letto: si ferma, e quello che restava da colpire svanisce.
				EnvSys.clear_hazards(w)
				_leave_band(b)
				b.read = true
				b.spent = int(A.read)
				w.emit({"type": "bossRead", "x": e.x, "y": e.y})
				return true
		elif not b.reads.is_empty():
			b.reads = []
	if t >= from + maxi(int(A.hold), last_tick(b.strokes) if not b.strokes.is_empty() else 0) + 6:
		_leave_band(b)
		return true
	return false


static func _leave_band(b: BossState) -> void:
	b.reads = []
	b.strokes = []


## Dove passa la lama le Voci sbiadiscono: tacciono per `mute` tick. Se lo sono già, il tempo non si allunga.
static func _fade_voices(w: World, b: BossState, A: Dictionary, k: float) -> void:
	var x: float = lerpf(SimConst.ARENA_X0, SimConst.ARENA_X1, k if b.side > 0 else 1.0 - k)
	for v in w.voices:
		if v.active and w.tick >= v.faded and v.y > b.band[0] and v.y < b.band[1] and absf(v.x - x) < 10:
			v.faded = w.tick + int(A.mute)
			w.emit({"type": "voiceFaded", "x": v.x, "y": v.y})


## La canzone: otto file di note, un varco per fila che si sposta come la melodia.
static func _sing(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var verse: Array = SONG[b.verse % SONG.size()]
	var every := int(A.every)
	if t == 1:
		b.song = []
		b.strokes = []
		for q in verse.size():
			b.song.append({"q": q, "n": verse[q], "x": gap_x(verse[q]), "y": SONG_Y, "at": int(A.windup) + q * every, "prs": [], "inked": false})
		b.inked = b.inked.filter(func(s): return s.verse != b.verse % SONG.size())
		w.emit({"type": "verse", "x": e.x, "y": e.y, "verse": b.verse % SONG.size()})
	for r in b.song:
		if t == r.at:
			var x := SimConst.ARENA_X0 + 9.0
			while x < SimConst.ARENA_X1:
				if absf(x - r.x) >= float(A.gap) / 2 + 3:
					r.prs.append(Combat.add_shot(w, {"x": x, "y": SONG_Y, "vx": 0.0, "vy": float(A.speed), "damage": damage, "life": 420, "look": "canto_oro", "r": 3.0}))
				x += float(A.spacing)
			w.emit({"type": "songNote", "x": r.x, "y": SONG_Y, "n": r.n})
		if t >= r.at and not r.prs.is_empty():
			r.prs = r.prs.filter(func(pr): return not pr.dead)
			if not r.prs.is_empty():
				r.y = r.prs[0].y
			if not r.inked and r.y >= ink_y(r.q):
				r.inked = true
				b.inked.append({"x": r.x, "y": ink_y(r.q), "verse": b.verse % SONG.size(), "n": r.n, "t": w.tick})
	if t > int(A.windup) + (verse.size() - 1) * every and b.song.all(func(r): return r.prs.is_empty()):
		b.song = []
		b.verse += 1
		return true
	return false


## Dove resta scritta la nota della fila q-esima.
static func ink_y(q: int) -> float:
	return 114.0 + q * 18.0
