class_name Carillonista
## Il Carillonista (docs/plan/boss-redesign.md §21), mini-boss del Campanile: il pavimento è fatto di otto lastre, una per nota,
## e il suo Motivo le suona tutte, sempre nello stesso ordine. Chi sale su una lastra appena suonata gli risponde; tre risposte
## gli inceppano la molla. Chiamato da boss_sys.gd e world.gd per chi ha `tune` nei dati; lo stato sta in BossState.
## Tutti i tempi si contano qui o nei pericoli: durante una Fermata il Motivo resta sospeso e riprende da dov'era.

const PLATES := 8
const COLS := 4
const CELL := Vector2(112, 116)
## La zona che ferisce si ferma prima del bordo: il piede di chi è già sulla lastra accanto non conta.
const EDGE := 3.0
const MARGIN := 14.0
## Quanto dura una lastra che vibra, in cui si può rispondere; e quante risposte servono.
const RING := 60
const ANSWERS := 3
## Passo saltellato: uno a battito, lungo da carico e corto da scarico (px), e non viene più vicino di così.
const STRIDE := [26.0, 12.0]
const HOP := 12
const NEAR := 34.0
## Quanto dista dalla porta da cui entri, visto dal punto opposto.
const INSET := 40.0

static var _tunes: Array = []


# ─── Le lastre ──────────────────────────────────────────────────────────

static func plate_at(w: World, x: float, y: float) -> int:
	return clampi(int((x - w.ax0) / CELL.x), 0, COLS - 1) + COLS * clampi(int((y - w.ay0) / CELL.y), 0, 1)


static func center(w: World, p: int) -> Vector2:
	return Vector2(w.ax0, w.ay0) + CELL * Vector2(p % COLS + 0.5, p / COLS + 0.5)


static func touching(a: int, b: int) -> bool:
	return a != b and absi(a % COLS - b % COLS) <= 1


## Tutti i motivi possibili: ogni lastra una volta, sempre verso una vicina, mai tre passi uguali di fila, almeno due cambi di verso.
static func tunes() -> Array:
	if _tunes.is_empty():
		for p in PLATES:
			_grow([p])
	return _tunes


static func _grow(path: Array) -> void:
	if path.size() == PLATES:
		var turns := 0
		var last := 0
		var same := 0
		var was := Vector2i(9, 9)
		for i in PLATES - 1:
			var step := Vector2i(path[i + 1] % COLS - path[i] % COLS, path[i + 1] / COLS - path[i] / COLS)
			same = same + 1 if step == was else 1
			if same >= 3:
				return
			was = step
			if step.x != 0:
				if last * step.x < 0:
					turns += 1
				last = step.x
		if turns >= 2:
			_tunes.append(path)
		return
	for q in PLATES:
		if not path.has(q) and touching(path[-1], q):
			_grow(path + [q])


## Il Motivo di questa stanza: viene dal suo seme, con un generatore a parte. Né la prima né l'ultima nota sono la lastra da cui entri.
static func compose(w: World) -> Array:
	var here := plate_at(w, w.player.x, w.player.y)
	var fit := tunes().filter(func(t): return t[0] != here and t[-1] != here)
	return Rng.new(Rng.hash_string("%s::motivo::%s" % [w.seed_text, str(w.node.get("seed", 0))])).pick(fit).duplicate()


## Le lastre che suonano alla nota `i`: una, o due nel Granchio.
static func notes_at(b: BossState, how: String, i: int) -> Array:
	match how:
		"back": return [b.tune[PLATES - 1 - i]]
		"crab": return [b.tune[i], b.tune[PLATES - 1 - i]]
	return [b.tune[i]]


## Nasce dall'altra parte della stanza rispetto alla porta da cui entri.
static func start(w: World) -> Dictionary:
	var at := Contrappeso.twin(w.player.x, w.player.y)
	at -= (at - Contrappeso.PIVOT).limit_length(INSET)
	return {"x": clampf(at.x, w.ax0 + MARGIN, w.ax1 - MARGIN), "y": clampf(at.y, w.ay0 + MARGIN, w.ay1 - MARGIN)}


## La lastra sta per suonare?
static func warned(w: World, p: int) -> bool:
	return w.hazards.any(func(h): return h.get("plate", -1) == p and h.t < h.warn and not h.hit)


# ─── Chiamate da boss_sys.gd e world.gd ─────────────────────────────────

## Cambio di fase o morte: niente resta a ferire o a suonare.
static func fall(w: World, b: BossState) -> void:
	EnvSys.clear_hazards(w)
	b.rung = []
	b.answers = 0
	b.mark = {}
	b.outcome = ""


static func update(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	if b.tune.is_empty():
		b.tune = compose(w)
	if b.transition > 0:
		return
	if b.attack == "" and b.spent <= 0:
		b.outcome = ""
		_walk(w, e, b, def)
	_listen(w, e, b, def)


## Le lastre che vibrano, e chi ci sale.
static func _listen(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	for r in b.rung:
		r.t += 1
	b.rung = b.rung.filter(func(r): return r.t <= RING)
	# Hanno appena suonato in update_hazards, il tick scorso.
	var at := plate_at(w, w.player.x, w.player.y)
	for r in b.rung:
		if r.p != at or r.done or r.h.hit or r.t < 3 or warned(w, r.p):
			continue
		r.done = true
		b.answers += 1
		w.emit({"type": "plateAnswer", "x": w.player.x, "y": w.player.y, "p": r.p, "n": b.answers})
		if b.answers >= ANSWERS:
			_jam(w, e, b, int(def.jammed))
			return


static func _jam(w: World, e: Enemy, b: BossState, ticks: int) -> void:
	EnvSys.clear_hazards(w)
	b.attack = ""
	b.chain = ""
	b.next = 30
	b.spent = ticks
	b.outcome = "inceppato"
	b.rung = []
	b.answers = 0
	e.state = "recover"
	w.emit({"type": "springJam", "x": e.x, "y": e.y})


## Un saltello a battito verso di te. Più note ha suonato dall'ultima carica, più è corto; nella seconda fase devia un po' di qua e un po' di là.
static func _walk(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	b.hop_t += 1
	if b.hop_t >= T.beat_ticks:
		b.hop_t = 0
		var to := Vector2(w.player.x - e.x, w.player.y - e.y)
		var size: int = def.phases[b.phase - 1].cycle.size()
		var reach := lerpf(STRIDE[0], STRIDE[1], posmod(b.slot - 1, size) / float(size - 1))
		if b.phase == 2:
			to = to.rotated(0.7 if b.slot % 2 == 0 else -0.7)
			reach *= 1.25 if b.slot % 2 == 0 else 0.75
		b.hop_by = to.normalized() * minf(reach, maxf(0, to.length() - NEAR)) / HOP
	if b.hop_t < HOP:
		e.x = clampf(e.x + b.hop_by.x, w.ax0 + MARGIN, w.ax1 - MARGIN)
		e.y = clampf(e.y + b.hop_by.y, w.ay0 + MARGIN, w.ay1 - MARGIN)


static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var windup := int(A.windup)
	var damage := MathX.jround(float(A.damage) * float(def.get("damageMul", 1.0)))
	var k := t - windup
	b.hop_t = T.beat_ticks - 8
	b.hop_by = Vector2.ZERO
	e.state = "windup" if k < 0 else "act"
	match A.verb:
		"tune":
			return _tune(w, b, A, t, damage)
		"notes":
			var every := int(A.every)
			if k >= 0 and k % every == 0 and k / every < PLATES:
				b.rep = k / every + 1
				for p in notes_at(b, A.get("how", ""), k / every):
					var c := center(w, p)
					EnvSys.add_hazard(w, "tine", c.x, c.y, float(A.radius), int(A.fly), 3, damage)
					w.hazards[-1].from = Vector2(e.x, e.y)
					w.hazards[-1].note = p
					w.emit({"type": "noteThrow", "x": e.x, "y": e.y, "p": p})
			return k >= (PLATES - 1) * every + int(A.fly) + 10
		"hops":
			return _hops(w, e, b, A, t, damage)
	return false


static func _tune(w: World, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var windup := int(A.windup)
	var warn := int(A.warn)
	if t == 1:
		b.rung = []
		b.answers = 0
		w.emit({"type": "tuneStart", "how": A.get("how", "")})
	var k := t - windup + warn
	var every := int(A.every)
	if k >= 0 and k % every == 0 and k / every < PLATES:
		for p in notes_at(b, A.get("how", ""), k / every):
			var c := center(w, p)
			EnvSys.add_hazard_rect(w, "plate", c.x, c.y, CELL.x / 2 - EDGE, CELL.y / 2 - EDGE, warn, 2, damage)
			w.hazards[-1].plate = p
			w.hazards[-1].i = k / every
	# I pericoli avanzano dopo i boss: questa nota suona alla fine di questo tick.
	for h in w.hazards:
		if h.has("plate") and h.t == h.warn - 1 and not h.hit:
			b.rep = int(h.i) + 1
			b.rung = b.rung.filter(func(r): return r.p != h.plate)
			b.rung.append({"p": h.plate, "t": 0, "h": h, "done": false})
	return t >= windup + (PLATES - 1) * every + 20


## Tre salti: l'ombra ti segue, si ferma, e lui ci arriva sopra.
static func _hops(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var every := int(A.windup)
	var i := (t - 1) / every
	var k := (t - 1) % every + 1
	var lock := int(A.lock)
	if i >= int(A.count):
		return k >= 6
	if k == 1:
		b.rep = i
		EnvSys.add_hazard(w, "spring", w.player.x, w.player.y, float(A.radius), every, 4, damage)
		b.mark = w.hazards[-1]
	if k <= every - lock:
		b.mark.x = clampf(w.player.x, w.ax0 + MARGIN, w.ax1 - MARGIN)
		b.mark.y = clampf(w.player.y, w.ay0 + MARGIN, w.ay1 - MARGIN)
		b.hop_from = Vector2(e.x, e.y)
		if k == every - lock:
			w.emit({"type": "springLock", "x": e.x, "y": e.y})
	else:
		e.state = "act"
		var at: Vector2 = b.hop_from.lerp(Vector2(b.mark.x, b.mark.y), (k - every + lock) / float(lock))
		e.x = at.x
		e.y = at.y
	if k == every:
		b.outcome = "scarico" if i == int(A.count) - 1 else ""
		w.emit({"type": "springLand", "x": e.x, "y": e.y, "last": i == int(A.count) - 1})
	return false


# ─── Il bot ─────────────────────────────────────────────────────────────

## La lastra su cui sta sta per suonare: la strada più corta verso una che tace (zero = nessun pericolo).
static func away(w: World) -> Vector2:
	var e := w.boss
	if e == null or e.dead or e.boss == null or not e.boss.def().has("tune"):
		return Vector2.ZERO
	var me := Vector2(w.player.x, w.player.y)
	if not warned(w, plate_at(w, me.x, me.y)):
		return Vector2.ZERO
	var best := Vector2.ZERO
	var far := INF
	for p in PLATES:
		if warned(w, p):
			continue
		var half := CELL / 2 - Vector2(9, 9)
		var gap := me.clamp(center(w, p) - half, center(w, p) + half) - me
		if gap.length() < far:
			far = gap.length()
			best = gap
	return best.normalized()


## Non fa in tempo a piedi: scatta.
static func hurry(w: World) -> bool:
	return w.hazards.any(func(h): return h.has("plate") and not h.hit and h.t < h.warn and h.warn - h.t < 9 and h.plate == plate_at(w, w.player.x, w.player.y))
