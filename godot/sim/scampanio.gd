class_name Scampanio
## Lo Scampanio (docs/plan/boss-redesign.md §23): cinque campane, cinque corsie, un ordine da imparare. A ogni fila si scambia
## una sola coppia vicina; chi è sotto la corda giusta quando la campana suona la tira, e con tre corde diverse il castello perde
## il giro. Chiamato da boss_sys.gd e world.gd per chi ha `bells` nei dati; lo stato sta in BossState.
## Corsie, corde e strisce contano solo i tick dell'attacco in corso: durante una Fermata resta tutto sospeso.

const BELLS := 5
const ROPE_Y := 206.0
const ROPE_REACH := 14.0
const ROPE_HOLD := 10
const PULLS := 3
## Le due campane più grandi, cadute al cambio 1: da lì vengono le Ondate; al cambio 2 sfondano il pavimento.
const FALLEN := [Vector2(150, 100), Vector2(330, 100)]
const FALL_AT := [92, 122]
const BELL_R := 12.0
const PIT_R := 22.0
const PIT_AT := [40, 70]
## Barcollo: quanto è lunga e mezza larga la striscia, e di quanto si sposta cadendo.
const LEAN_LONG := 104.0
const LEAN_HALF := 19.0
const LEAN_STEP := 30.0
## Il passo zoppo: uno lungo e uno corto. Sta fra HIGH e LOW: più su finirebbe dietro le bandierine, più giù sulle corde.
const LIMP := 40
const HIGH := 130.0
const LOW := 172.0


# ─── La piazza ──────────────────────────────────────────────────────────

static func width(w: World) -> float:
	return (w.ax1 - w.ax0) / BELLS


static func lane(w: World, x: float) -> int:
	return clampi(int((x - w.ax0) / width(w)), 0, BELLS - 1)


## La presa della corda della corsia `i`.
static func rope(w: World, i: int) -> Vector2:
	return Vector2(w.ax0 + (i + 0.5) * width(w), ROPE_Y)


# ─── L'ordine ───────────────────────────────────────────────────────────

static func swap(row: Array, at: int) -> Array:
	var out := row.duplicate()
	out[at] = row[at + 1]
	out[at + 1] = row[at]
	return out


## Le file del prossimo Giro: la prima continua dall'ultima suonata, sempre con uno scambio solo.
static func rows(w: World, b: BossState, count: int) -> Array:
	if b.order.is_empty():
		b.order = [0, 1, 2, 3, 4]
		for i in 4:
			b.order = swap(b.order, w.rng.combat.int_below(BELLS - 1))
	var out := []
	for i in count:
		var at: int = w.rng.combat.int_below(BELLS - 1)
		b.order = swap(b.order, at)
		out.append({"row": b.order, "swap": at})
	return out


static func _ring_in(w: World, b: BossState, A: Dictionary) -> void:
	b.pulls = []
	b.hold = [0, 0, 0, 0, 0]
	b.bell_hits = []
	b.bell_rows = []
	var first := int(A.windup)
	var every := int(A.every)
	var warn := int(A.warn)
	if A.get("loose", false):
		# Rumore: due corsie a caso, mai vicine, mai una di quelle appena suonate.
		var was := []
		for i in int(A.count):
			var fit := []
			for l in BELLS:
				for r in range(l + 2, BELLS):
					if not l in was and not r in was:
						fit.append([l, r])
			was = w.rng.combat.pick(fit)
			for l in was:
				b.bell_hits.append({"at": first + i * every, "lane": l, "warn": warn, "row": -1, "done": false, "mine": false})
		return
	b.bell_rows = rows(w, b, int(A.rows))
	for voice in int(A.get("voices", 1)):
		for i in b.bell_rows.size() * BELLS:
			b.bell_hits.append({"at": first + (i + voice * int(A.get("lag", 2))) * every, "lane": b.bell_rows[i / BELLS].row[i % BELLS], "warn": warn, "row": i / BELLS, "done": false, "mine": false, "voice": voice})
	b.bell_hits.sort_custom(func(p, q): return p.at < q.at or p.at == q.at and p.voice < q.voice)


## Quale fila sta suonando (o sta per suonare) adesso: la mostrano le bandierine.
static func row_now(b: BossState) -> int:
	for s in b.bell_hits:
		if not s.done and s.get("voice", 0) == 0:
			return s.row
	return b.bell_rows.size() - 1


## Le corsie accese fra `dt` tick: {corsia: tick che mancano}.
static func lit(b: BossState, dt := 0) -> Dictionary:
	var out := {}
	for s in b.bell_hits:
		var left: int = int(s.at) - b.at - dt
		if not s.done and left >= 0 and left <= int(s.warn):
			out[s.lane] = mini(left, out.get(s.lane, 9999))
	return out


## La corda è abbastanza tesa da rispondere al rintocco di questa corsia?
static func held(b: BossState, i: int) -> bool:
	return b.hold.size() == BELLS and b.hold[i] >= ROPE_HOLD and not i in b.pulls


# ─── Chiamate da boss_sys.gd e world.gd ─────────────────────────────────

## Cambio di fase o morte: non resta niente che ferisce.
static func fall(w: World, e: Enemy, b: BossState) -> void:
	w.tolls = w.tolls.filter(func(r): return not r.has("boss"))
	w.spawns = w.spawns.filter(func(s): return s.parentId != e.id)
	for o in w.enemies:
		if o.parent_id == e.id and not o.dead:
			o.dead = true
			w.emit({"type": "bellHush", "x": o.x, "y": o.y})
	_quiet(b)
	b.outcome = ""


## Addio: le buche si richiudono, così la ricompensa e il passaggio sono al sicuro.
static func farewell(w: World, e: Enemy, b: BossState) -> void:
	fall(w, e, b)
	for i in w.pits.size():
		w.pits[i].opensAt = mini(int(w.pits[i].opensAt), w.tick)
		w.pits[i].shutsAt = w.tick + 70 + 15 * i


static func _quiet(b: BossState) -> void:
	b.bell_hits = []
	b.bell_rows = []
	b.pulls = []
	b.hold = []
	b.lean = {}


static func update(w: World, e: Enemy, b: BossState, _def: Dictionary) -> void:
	if b.transition > 0:
		_change(w, e, b)
		return
	if b.phase == 2:
		for q in FALLEN:
			_push(w, q)
	if b.spent <= 0 and b.attack == "":
		b.outcome = ""


static func _change(w: World, e: Enemy, b: BossState) -> void:
	var t := int(b.def().phases[b.phase - 1].transition) - b.transition
	if b.phase == 2:
		for i in 2:
			if t == FALL_AT[i]:
				w.emit({"type": "bellFalls", "x": FALLEN[i].x, "y": FALLEN[i].y, "i": i})
			if t >= FALL_AT[i]:
				_push(w, FALLEN[i])
	elif t == 0:
		for i in 2:
			w.pits.append({"x": FALLEN[i].x, "y": FALLEN[i].y, "r": PIT_R, "opensAt": w.tick + PIT_AT[i]})
	# Per tutto il cambio torna piano verso il mezzo della piazza, lontano da dove cade il bronzo.
	var at := Vector2(e.x, e.y).lerp(Vector2(SimConst.CENTER_X, HIGH + 4), 0.03)
	e.x = at.x
	e.y = at.y


## Le campane a terra non sono muri: spostano di lato chi ci cammina dentro.
static func _push(w: World, q: Vector2) -> void:
	var d := Vector2(w.player.x, w.player.y) - q
	var r := BELL_R + SimConst.PLAYER_R
	if d.length() >= r or w.player.state == "dash":
		return
	if d.length() < 0.5:
		d = Vector2(0, 1)
	d = d.normalized() * r
	w.player.x = q.x + d.x
	w.player.y = q.y + d.y


static func goal(w: World) -> Vector2:
	return Vector2(w.player.x, clampf(w.player.y, HIGH, LOW))


## Ti è addosso: si ferma. Ma chi è ancora in alto (nasce lì, lontano dalla porta) prima scende al suo posto.
static func rests(w: World, e: Enemy) -> bool:
	return e.y >= HIGH - 1 and goal(w).distance_to(Vector2(e.x, e.y)) < 40


## Si trascina verso di te: un passo lungo e uno corto. Non scende sulle corde e gira al largo dalle buche.
static func limp(w: World, e: Enemy, b: BossState, speed: float) -> Array:
	b.roam += 1.0
	var beat := fposmod(b.roam, LIMP)
	speed *= 1.7 if beat < 18 else 0.0 if beat < 24 else 0.9
	var at := Vector2(e.x, e.y)
	var d := goal(w) - at
	if rests(w, e):
		return [0.0, 0.0]
	var v := d.normalized() * speed
	for pt in w.pits:
		var off := at - Vector2(pt.x, pt.y)
		var gap: float = off.length() - float(pt.r) - e.def.radius
		if gap < 16 and v.dot(off) < 0:
			v = off.orthogonal().normalized() * speed * signf(off.orthogonal().dot(d) + 0.001) + off.normalized() * speed * 0.3
	return [v.x, v.y]


static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var windup := int(A.windup)
	var damage := MathX.jround(float(A.get("damage", 0)) * float(def.get("damageMul", 1.0)))
	e.state = "windup" if t < windup else "act"
	match A.verb:
		"change":
			return _giro(w, e, b, def, A, t, damage)
		"waves":
			return _waves(w, A, t - windup, damage)
		"stagger":
			return _stagger(w, e, b, A, t, damage)
		"await":
			return _await(w, e, b, A, t)
	return false


static func _giro(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int, damage: float) -> bool:
	if t == 1:
		_ring_in(w, b, A)
		w.emit({"type": "changeRow", "x": e.x, "y": e.y, "loose": A.get("loose", false)})
	var at := Vector2(w.player.x, w.player.y)
	for i in BELLS:
		b.hold[i] = b.hold[i] + 1 if at.distance_to(rope(w, i)) < ROPE_REACH else 0
	var here := lane(w, at.x)
	for s in b.bell_hits:
		if s.done or int(s.at) > t:
			continue
		s.done = true
		var i: int = s.lane
		var q := rope(w, i)
		if held(b, i):
			s.mine = true
			b.pulls.append(i)
			w.emit({"type": "ropePull", "x": q.x, "y": q.y, "lane": i, "n": b.pulls.size()})
		else:
			w.emit({"type": "laneRing", "x": q.x, "y": q.y, "lane": i})
			if here == i:
				Combat.hurt_player(w, damage, 1.0 if at.x > q.x else -1.0, 0.0, e)
		if b.pulls.size() >= PULLS:
			_lost(w, e, b, def, A)
			return false
	if t < int(b.bell_hits[-1].at) + 14:
		return false
	_quiet(b)
	return true


## Tre corde diverse: perde il giro. Nella piazza vuota gli pare una risposta, e si ferma subito ad ascoltare.
static func _lost(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary) -> void:
	_quiet(b)
	b.attack = ""
	b.next = 30
	w.emit({"type": "changeLost", "x": e.x, "y": e.y})
	if A.get("loose", false):
		b.chain = "richiamo"
		b.next = 1
		b.answers = PULLS
		return
	b.spent = int(def.lost)
	b.outcome = "fuori_giro"
	e.state = "recover"


## Le Ondate: un anello dalla campana di sinistra, uno da quella di destra.
static func _waves(w: World, A: Dictionary, k: int, damage: float) -> bool:
	var every := int(A.every)
	if k >= 0 and k % every == 0 and k / every < int(A.count):
		var i := k / every % 2
		Campanone.ring(w, FALLEN[i].x, FALLEN[i].y, damage)
		w.emit({"type": "fallenRing", "x": FALLEN[i].x, "y": FALLEN[i].y, "i": i})
	return k >= (int(A.count) - 1) * every + 80


static func in_lean(L: Dictionary, at: Vector2, more := 0.0) -> bool:
	return Geometry2D.get_closest_point_to_segment(at, L.from, L.to).distance_to(at) < LEAN_HALF + SimConst.PLAYER_R + more


static func _stagger(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var windup := int(A.windup)
	var every := int(A.every)
	var i := (t - 1) / every
	var n := (t - 1) % every
	if i >= int(A.count):
		b.lean = {}
		b.outcome = "a_terra"
		return true
	if n == 0:
		var from := Vector2(e.x, e.y)
		var d := Vector2(w.player.x, w.player.y) - from
		d = d.normalized() if d.length() > 1 else Vector2.DOWN
		b.lean = {"i": i, "from": from, "to": from + d * LEAN_LONG, "dir": d, "left": windup}
		w.emit({"type": "leanBack", "x": e.x, "y": e.y})
	b.lean.left = windup - n
	e.state = "windup" if n < windup else "act"
	if n == windup:
		w.emit({"type": "leanHit", "x": b.lean.to.x, "y": b.lean.to.y, "dx": b.lean.dir.x, "dy": b.lean.dir.y})
		if in_lean(b.lean, Vector2(w.player.x, w.player.y)):
			Combat.hurt_player(w, damage, b.lean.dir.x, b.lean.dir.y, e)
	if n > windup and n <= windup + 12:
		var r: float = e.def.radius + 4
		e.x = clampf(e.x + b.lean.dir.x * LEAN_STEP / 12, w.ax0 + r, w.ax1 - r)
		e.y = clampf(e.y + b.lean.dir.y * LEAN_STEP / 12, minf(e.y, HIGH), LOW)
	return false


## Il Richiamo: due rintocchi piano, che non feriscono, poi tende l'orecchio. Se la Fanfara è stata battuta in questa partita se
## ne sente la marcia: solo suono e luce.
static func _await(w: World, e: Enemy, b: BossState, A: Dictionary, t: int) -> bool:
	if t == 1 or t == 31:
		w.emit({"type": "softToll", "x": e.x, "y": e.y})
	if t < int(A.windup):
		return false
	b.outcome = "in_ascolto"
	b.spent = int(A.more if b.answers >= PULLS else A.listen)
	b.answers = 0
	if "fanfara" in w.bosses_killed:
		w.emit({"type": "farMarch", "x": SimConst.CENTER_X, "y": w.ay0})
	w.emit({"type": "listen", "x": e.x, "y": e.y})
	return true


# ─── Il bot ─────────────────────────────────────────────────────────────

static func _mine(w: World) -> BossState:
	var e := w.boss
	if e == null or e.dead or e.boss == null or not e.boss.def().has("bells") or e.boss.transition > 0:
		return null
	return e.boss


## Dove andare per non essere colpiti (zero = nessun pericolo in vista). Le corde non le cerca: schiva e basta.
static func away(w: World) -> Vector2:
	var b := _mine(w)
	if b == null:
		return Vector2.ZERO
	var at := Vector2(w.player.x, w.player.y)
	if not b.lean.is_empty() and b.lean.left in range(0, 34) and in_lean(b.lean, at, 3):
		var side: Vector2 = b.lean.dir.orthogonal()
		return side * (1.0 if (at - b.lean.from).dot(side) >= 0 else -1.0)
	var on := lit(b)
	var here := lane(w, at.x)
	if not on.has(here) or on[here] > 30:
		return Vector2.ZERO
	var best := 0.0
	var near := INF
	for i in BELLS:
		if i == here or on.has(i) and on[i] <= on[here] + 10:
			continue
		var gap: float = w.ax0 + (i + (1 if i < here else 0)) * width(w) + (-6 if i < here else 6) - at.x
		if absf(gap) < near:
			near = absf(gap)
			best = signf(gap)
	return Vector2(best, 0)


static func hurry(w: World) -> bool:
	var b := _mine(w)
	if b == null:
		return false
	var at := Vector2(w.player.x, w.player.y)
	if not b.lean.is_empty():
		return b.lean.left in range(1, 6) and in_lean(b.lean, at)
	return lit(b).get(lane(w, at.x), 99) in range(1, 6)
