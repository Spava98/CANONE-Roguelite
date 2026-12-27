class_name Rilegatore
## Il Rilegatore (docs/plan/boss-redesign.md §15): ogni carica è un punto di cucito e lascia il filo a terra, che da solo
## non ferisce. Con lo Strappo la cucitura si chiude un angolo alla volta, nell'ordine in cui è stata cucita; dove il filo
## si incrocia resta un nodo, e i nodi allungano il tempo in cui resta impigliato. In fase 2 cuce la stanza da parete a parete.
## Verbi: sew (Punto), thimble (Chiamata), stitch (Strappo), web (Cucito stretto). Dati in bosses_gd.json (`thread`).

## Per quanti tick una chiusura può ferire: lo scatto la attraversa.
const BITE := 5
## Quanto devi essere dentro un angolo o uno spicchio perché conti (px).
const INSIDE := 1.5


# ─── Geometria ──────────────────────────────────────────────────────────

## Quanto è lunga una carica da lui verso (dx, dy): si ferma contro il muro o contro una pressa.
static func reach(w: World, e: Enemy, dx: float, dy: float, length: float) -> float:
	var r: float = e.def.radius
	var m := length
	if absf(dx) > 0.0001:
		m = minf(m, ((w.ax1 - r if dx > 0 else w.ax0 + r) - e.x) / dx)
	if absf(dy) > 0.0001:
		m = minf(m, ((w.ay1 - r if dy > 0 else w.ay0 + r) - e.y) / dy)
	for ob in w.obstacles:
		var ox: float = ob.x - e.x
		var oy: float = ob.y - e.y
		var along := ox * dx + oy * dy
		var off := absf(ox * dy - oy * dx)
		var rr: float = r + ob.r + 1
		if along > 0 and off < rr:
			m = minf(m, along - sqrt(rr * rr - off * off))
	return maxf(0.0, m)


static func _turn(a: Array, b: Array, x: float, y: float) -> float:
	return (b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])


## Dove si incrociano due tratti, [] se non si toccano.
static func crossing(a: Array, b: Array, c: Array, d: Array) -> Array:
	var s := _turn(a, b, c[0], c[1])
	var t := _turn(a, b, d[0], d[1])
	if s * t >= 0 or _turn(c, d, a[0], a[1]) * _turn(c, d, b[0], b[1]) >= 0:
		return []
	var k := s / (s - t)
	return [c[0] + (d[0] - c[0]) * k, c[1] + (d[1] - c[1]) * k]


## Il punto è dentro l'angolo di almeno `margin` px.
static func inside(tri: Array, x: float, y: float, margin := INSIDE) -> bool:
	var turn := signf(_turn(tri[0], tri[1], tri[2][0], tri[2][1]))
	if turn == 0:
		return false
	for i in 3:
		var a: Array = tri[i]
		var b: Array = tri[(i + 1) % 3]
		if _turn(a, b, x, y) * turn < margin * MathX.hypot(b[0] - a[0], b[1] - a[1]):
			return false
	return true


## Gli angoli che lo Strappo chiude, in ordine: il filo si sfila dal primo punto in poi.
static func corners(b: BossState) -> Array:
	var out := []
	for i in range(1, b.stitches.size() - 1):
		out.append([b.stitches[0], b.stitches[i], b.stitches[i + 1]])
	return out


## Lo spicchio (0–5) in cui sta il punto.
static func wedge(e: Enemy, b: BossState, x: float, y: float) -> int:
	var a := atan2(y - e.y, x - e.x)
	var n := 0
	for s in b.spokes:
		if a >= s:
			n += 1
	return n % maxi(1, b.spokes.size())


## Quanto manca al filo grande più vicino.
static func _off_spoke(e: Enemy, b: BossState, x: float, y: float) -> float:
	var best := INF
	for s in b.spokes:
		if cos(s) * (x - e.x) + sin(s) * (y - e.y) > 0:
			best = minf(best, absf(cos(s) * (y - e.y) - sin(s) * (x - e.x)))
	return best


## Il giro dell'ago nel Cucito stretto: tre fili da parete a parete, ognuno passa dalle sue mani.
static func needle_path(e: Enemy, def: Dictionary) -> Array:
	var E: Array = def.thread.eyelets
	var me := [e.x, e.y]
	return [me, E[0], me, E[3], E[4], me, E[1], E[2], me, E[5], me]


# ─── Ogni tick ──────────────────────────────────────────────────────────

static func update(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	b.act = 0
	if b.transition > 0:
		return
	if b.spent > 0:
		if b.spent == 1:
			b.wraps = 0
		return
	# Cammina solo quando non ha filo a terra: la cucitura parte sempre da dove sta.
	if b.attack == "" and b.stitches.is_empty():
		var p := w.player
		var d := MathX.hypot(p.x - e.x, p.y - e.y)
		if d > float(def.thread.stop):
			_walk(e, b, (p.x - e.x) / d, (p.y - e.y) / d, float(def.phases[b.phase - 1].walk))
		Bibliotecario._nudge(w, e)


static func _walk(e: Enemy, b: BossState, dx: float, dy: float, speed: float) -> void:
	b.head = [dx, dy]
	b.act = 1
	e.x += dx * speed / 60.0
	e.y += dy * speed / 60.0


## Cambio di fase o morte: il filo torna nel rocchetto e le Voci si scuciono.
static func fall(w: World, b: BossState) -> void:
	b.stitches = []
	b.knots = []
	b.spokes = []
	b.pulled = 0
	b.wraps = 0
	w.sewn_until = mini(w.sewn_until, w.tick)


## Il filo ti ha preso: danno, e le Voci restano cucite (una volta per mossa). Se sono già cucite il tempo non si allunga.
static func _bite(w: World, e: Enemy, b: BossState, def: Dictionary, damage: float) -> void:
	var p := w.player
	var d := maxf(1.0, MathX.hypot(p.x - e.x, p.y - e.y))
	if Combat.hurt_player(w, damage, (p.x - e.x) / d * 0.4, (p.y - e.y) / d * 0.4, e) != 1:
		return
	if not b.hit and w.tick >= w.sewn_until and not w.voices.is_empty():
		w.sewn_until = w.tick + int(def.thread.sewn)
		w.emit({"type": "voicesSewn", "x": p.x, "y": p.y})
	b.hit = true


# ─── Verbi ──────────────────────────────────────────────────────────────

## Un tick del verbo in corso: [vx, vy, finito].
static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> Array:
	var p := w.player
	var windup := int(A.windup)
	e.state = "windup" if t <= windup else "act"
	match A.verb:
		"sew":
			var wind := windup if b.rep == 0 else int(A.gap)
			if t <= wind:
				e.state = "windup"
				if t == 1 and b.stitches.is_empty():
					b.stitches = [[e.x, e.y]]
					b.knots = []
				if t < wind - 8 or t == 1:
					var d := maxf(1.0, MathX.hypot(p.x - e.x, p.y - e.y))
					b.aim_x = (p.x - e.x) / d
					b.aim_y = (p.y - e.y) / d
					b.run_len = reach(w, e, b.aim_x, b.aim_y, float(A.length))
				return [0.0, 0.0, false]
			e.state = "act"
			if t == wind + 1:
				b.hit = false
				w.emit({"type": "needleRun", "x": e.x, "y": e.y, "dx": b.aim_x, "dy": b.aim_y})
			var run := maxi(1, int(ceil(b.run_len / float(A.speed) * 60)))
			var v := b.run_len / run * 60.0
			if t <= wind + run:
				if not b.hit and MathX.hypot(p.x - e.x, p.y - e.y) < e.def.radius + SimConst.PLAYER_R + 2:
					b.hit = Combat.hurt_player(w, float(A.damage), b.aim_x, b.aim_y, e) > 0
				return [b.aim_x * v, b.aim_y * v, false]
			if t == wind + run + 1:
				_plant(w, e, b)
			if t < wind + run + 6:
				return [0.0, 0.0, false]
			b.rep += 1
			b.at = 0
			b.hit = false
			return [0.0, 0.0, b.rep >= int(A.count)]
		"thimble":
			if t == windup:
				var alive := w.enemies.filter(func(o): return o.parent_id == e.id and not o.dead).size() + w.spawns.filter(func(s): return s.parentId == e.id).size()
				var n := mini(int(A.count), int(A.max) - alive)
				for i in n:
					# Escono dagli scaffali, ai lati di chi legge: mai addosso a te.
					var x: float = w.ax0 + 40 if (p.x > w.cx) == (i % 2 == 0) else w.ax1 - 40
					w.spawns.append({"def": GameData.ENEMIES[def.summons[0]], "x": x, "y": w.ay0 + 40 + i * 24, "t": 30, "depth": w.depth, "parentId": e.id, "elite": null, "hpMul": 0.7})
				if n > 0:
					w.emit({"type": "summon", "x": e.x, "y": e.y})
			return [0.0, 0.0, t >= windup + 20]
		"stitch":
			var list := corners(b)
			if t == 1:
				b.pulled = 0
				b.hit = false
			for i in list.size():
				var k := t - windup - i * int(A.every)
				if k == 0:
					b.pulled = i + 1
					w.emit({"type": "stitchPull", "x": e.x, "y": e.y, "i": i})
				if k >= 0 and k < BITE and inside(list[i], p.x, p.y):
					_bite(w, e, b, def, float(A.damage))
			if t >= windup + maxi(0, list.size() - 1) * int(A.every) + 14:
				_tangle(w, e, b, mini(int(A.window) + b.knots.size() * int(A.knot), int(A.most)), b.knots.size())
				return [0.0, 0.0, true]
		"web":
			var box: Array = def.thread.box
			if b.rep == 0:
				# Prima torna verso il centro, coi suoi passi.
				var tx := MathX.clampf64(e.x, box[0], box[1])
				var ty := MathX.clampf64(e.y, box[2], box[3])
				var d := MathX.hypot(tx - e.x, ty - e.y)
				if d > 1.0 and t <= int(A.walk):
					_walk(e, b, (tx - e.x) / d, (ty - e.y) / d, minf(float(A.speed), d * 60.0))
					Bibliotecario._nudge(w, e)
					return [0.0, 0.0, false]
				b.rep = 1
				b.at = 0
				b.hit = false
				b.spokes = []
				return [0.0, 0.0, false]
			var k := t - windup - int(A.sew)
			if t == windup:
				w.emit({"type": "needleThrow", "x": e.x, "y": e.y})
			if k < 0:
				return [0.0, 0.0, false]
			if k == 0:
				var list := []
				for q in def.thread.eyelets:
					list.append(atan2(float(q[1]) - e.y, float(q[0]) - e.x))
				list.sort()
				b.spokes = list
				# Il primo giro prende lo spicchio in cui sei.
				b.side = wedge(e, b, p.x, p.y) % 2
				b.pulled = 0
			for i in int(A.pulls):
				var q := k - int(A.warn) - i * int(A.every)
				if q == 0:
					b.pulled = i + 1
					w.emit({"type": "webPull", "x": e.x, "y": e.y, "i": i})
				if q >= 0 and q < BITE and wedge(e, b, p.x, p.y) % 2 == (b.side + i) % 2 and _off_spoke(e, b, p.x, p.y) > INSIDE:
					_bite(w, e, b, def, float(A.damage))
			if k >= int(A.warn) + (int(A.pulls) - 1) * int(A.every) + 14:
				_tangle(w, e, b, int(A.window), 3)
				return [0.0, 0.0, true]
	return [0.0, 0.0, false]


## Pianta l'ago: un tratto in più, e un nodo per ogni filo che ha attraversato.
static func _plant(w: World, e: Enemy, b: BossState) -> void:
	var at := [e.x, e.y]
	var from: Array = b.stitches[-1]
	for i in b.stitches.size() - 2:
		var x := crossing(b.stitches[i], b.stitches[i + 1], from, at)
		if not x.is_empty():
			b.knots.append(x)
			w.emit({"type": "knot", "x": x[0], "y": x[1], "n": b.knots.size()})
	b.stitches.append(at)
	w.emit({"type": "stitch", "x": e.x, "y": e.y, "n": b.stitches.size() - 1})


## Il filo gli torna addosso: è la finestra.
static func _tangle(w: World, e: Enemy, b: BossState, ticks: int, wraps: int) -> void:
	b.spent = ticks
	b.wraps = wraps
	b.stitches = []
	b.knots = []
	b.spokes = []
	b.pulled = 0
	w.emit({"type": "tangled", "x": e.x, "y": e.y, "n": wraps})
