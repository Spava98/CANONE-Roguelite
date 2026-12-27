class_name Indice
## L'Indice (docs/plan/boss-redesign.md §18): punta e allunga la mano, timbra dove sei passato, salta da una scheda all'altra,
## chiude i riquadri e scrive il tuo nome nell'elenco. Ogni colpo della mano si ripete due battute dopo dalla voce opposta.
## Chiamato da boss_sys.gd, combat.gd ed echo_sys.gd per chi ha `index` nei dati; lo stato sta in BossState, i pericoli in w.hazards.

## Otto riquadri, 4 per 2: A B C D sopra, E F G H sotto.
const COLS := 4
const TILES := 8
const TW := 112.0
const TH := 116.0
## Due battute: il ritardo della voce opposta.
const LATE := 60
## La mira si ferma mezza battuta prima del colpo.
const LOCK := 15
const HAND_R := 12.0
## Il timbro cade dove eri 20 tick prima.
const TRAIL := 20
## Errata: legge l'elenco dalla prima voce all'ultima (o al contrario) e la coppia opposta si chiude insieme.
const READING := [0, 1, 2, 3, 5, 6, 7]


static func center(n: int) -> Vector2:
	return Vector2(SimConst.ARENA_X0 + TW * (n % COLS + 0.5), SimConst.ARENA_Y0 + TH * (n / COLS + 0.5))


static func tile_at(x: float, y: float) -> int:
	return clampi(int((x - SimConst.ARENA_X0) / TW), 0, COLS - 1) + COLS * clampi(int((y - SimConst.ARENA_Y0) / TH), 0, 1)


static func opposite(n: int) -> int:
	return TILES - 1 - n


static func beside(a: int, b: int) -> bool:
	return absi(a - b) == COLS or (absi(a - b) == 1 and a / COLS == b / COLS)


## I riquadri liberi restano tutti collegati, se `shut` è chiuso?
static func connected(shut: Array) -> bool:
	var free := range(TILES).filter(func(n): return not shut.has(n))
	if free.is_empty():
		return false
	var seen := [free[0]]
	var i := 0
	while i < seen.size():
		for n in free:
			if not seen.has(n) and beside(n, seen[i]):
				seen.append(n)
		i += 1
	return seen.size() == free.size()


## Le X a terra che feriscono adesso.
static func closed(w: World) -> Array:
	return w.hazards.filter(func(h): return h.kind == "vietato" and h.t >= h.warn).map(func(h): return h.tile)


## Una Voce sopra un riquadro proibito tace; appena ne esce, si risente.
static func mutes(w: World, x: float, y: float) -> bool:
	if w.boss == null or w.boss.dead or w.boss.boss == null or not w.boss.boss.def().has("index"):
		return false
	for h in w.hazards:
		if h.kind == "vietato" and h.t >= h.warn and absf(x - h.x) < TW / 2 and absf(y - h.y) < TH / 2:
			return true
	return false


## Cambio di fase o morte: le X svaniscono, il nome si cancella.
static func fall(w: World, b: BossState) -> void:
	b.letters = -1
	b.cards = []
	b.stuck = {}
	b.outcome = ""
	w.hazards = w.hazards.filter(func(h): return not h.has("index"))


static func update(w: World, e: Enemy, b: BossState, _def: Dictionary) -> void:
	if b.tile < 0:
		b.tile = tile_at(e.x, e.y)
	_stand(e, b.tile)
	b.steps.append(Vector2(w.player.x, w.player.y))
	if b.steps.size() > TRAIL:
		b.steps.pop_front()
	if b.attack == "" and b.spent <= 0 and b.transition <= 0:
		b.stuck = {}
		b.outcome = ""


static func _stand(e: Enemy, n: int) -> void:
	var at := center(n)
	e.x = at.x
	e.y = at.y
	e.vx = 0
	e.vy = 0


static func _hop(w: World, e: Enemy, b: BossState, n: int) -> void:
	var from := b.tile
	b.tile = n
	b.hop_at = w.tick
	_stand(e, n)
	e.px = e.x
	e.py = e.y
	w.emit({"type": "refer", "x": e.x, "y": e.y, "from": from, "to": n})


## Un tuo colpo (o di una Voce) mentre scrive: cancella una lettera, al massimo una ogni `every` tick.
static func struck(w: World, e: Enemy, kind: String) -> void:
	var b: BossState = e.boss
	if b.letters <= 0 or kind == "status" or b.attack == "" or w.tick < b.erased_at:
		return
	b.letters -= 1
	b.erased_at = w.tick + int(b.def().attacks[b.attack].get("every", 15))
	w.emit({"type": "letterGone", "x": e.x, "y": e.y, "n": b.letters})


# ─── Colpi della mano, con la voce opposta ──────────────────────────────

static func _mirror(h: Dictionary, damage: float) -> Dictionary:
	var q := h.duplicate()
	q.x = SimConst.ARENA_X0 + SimConst.ARENA_X1 - h.x
	q.y = SimConst.ARENA_Y0 + SimConst.ARENA_Y1 - h.y
	q.warn = h.warn + LATE
	q.damage = damage
	q.echo = true
	if h.has("vx"):
		q.vx = -h.vx
		q.vy = -h.vy
		q.x0 = q.x
		q.y0 = q.y
	return q


## Quanto corre la mano: contro il muro si ferma prima.
static func reach(w: World, e: Enemy, ax: float, ay: float, length: float) -> float:
	var out := length
	if ax != 0:
		out = minf(out, ((w.ax1 if ax > 0 else w.ax0) - e.x) / ax)
	if ay != 0:
		out = minf(out, ((w.ay1 if ay > 0 else w.ay0) - e.y) / ay)
	return out


## La mano parte fra `LOCK` tick lungo la mira ferma, e si pianta dove finisce la corsa (o contro il muro).
static func _strike(w: World, e: Enemy, b: BossState, A: Dictionary, damage: float, late: float) -> void:
	var run := int(A.run)
	var speed: float = float(A.length) / run
	var far := reach(w, e, b.aim_x, b.aim_y, float(A.length))
	var h := {
		"kind": "dito", "index": true, "x": e.x, "y": e.y, "x0": e.x, "y0": e.y, "r": HAND_R, "warn": LOCK, "act": maxi(1, int(far / speed)),
		"t": 0, "damage": damage, "hit": false, "vx": b.aim_x * speed * 60, "vy": b.aim_y * speed * 60, "reach": far, "echo": false,
	}
	w.hazards.append(h)
	w.hazards.append(_mirror(h, late))
	b.stuck = {"x": e.x + b.aim_x * far, "y": e.y + b.aim_y * far, "dx": b.aim_x, "dy": b.aim_y}
	w.emit({"type": "fingerLock", "x": e.x, "y": e.y})


static func _stamp(w: World, b: BossState, A: Dictionary, damage: float, late: float) -> void:
	var at: Vector2 = b.steps[0]
	var h := {"kind": "timbro", "index": true, "x": at.x, "y": at.y, "r": float(A.radius), "warn": int(A.warn), "act": 6, "t": 0, "damage": damage, "hit": false, "echo": false}
	w.hazards.append(h)
	w.hazards.append(_mirror(h, late))


## Mira che ti segue; ferma, parte il colpo. `k` = tick dentro questo colpo, `lead` = tick di mira fino al lancio.
static func _aim(w: World, e: Enemy, b: BossState, A: Dictionary, k: int, lead: int, damage: float, late: float) -> void:
	if k <= lead - LOCK:
		var dx := w.player.x - e.x
		var dy := w.player.y - e.y
		var d := maxf(1.0, MathX.hypot(dx, dy))
		b.aim_x = dx / d
		b.aim_y = dy / d
	if k == lead - LOCK:
		_strike(w, e, b, A, damage, late)


# ─── Riquadri ───────────────────────────────────────────────────────────

static func _forbid(w: World, n: int, warn: int, act: int, damage: float) -> void:
	var at := center(n)
	w.hazards.append({"kind": "vietato", "index": true, "tile": n, "x": at.x, "y": at.y, "r": 0.0, "hw": TW / 2 - 4, "hh": TH / 2 - 4, "warn": warn, "act": act, "t": 0, "damage": damage, "hit": false, "rearm": 45})


## I due riquadri da proibire: il tuo (se non è il suo) e uno non vicino, coi liberi sempre collegati.
static func pick(w: World, b: BossState, count: int) -> Array:
	var out := []
	var yours := tile_at(w.player.x, w.player.y)
	for i in count:
		var ok := range(TILES).filter(func(n): return n != b.tile and not out.has(n) and not out.any(func(q): return beside(n, q)) and connected(out + [n]))
		if ok.is_empty():
			break
		out.append(yours if i == 0 and ok.has(yours) else w.rng.combat.pick(ok))
	return out


## Tappa del Rimando: un riquadro libero, mai quello in cui si trova già.
static func _next_stop(w: World, from: int, avoid := -1) -> int:
	var shut := closed(w)
	return w.rng.combat.pick(range(TILES).filter(func(n): return n != from and n != avoid and not shut.has(n)))


static func _burst(w: World, n: int, r: float, warn: int, damage: float, order: int) -> void:
	var at := center(n)
	w.hazards.append({"kind": "scheda", "index": true, "tile": n, "n": order, "x": at.x, "y": at.y, "r": r, "warn": warn, "act": 6, "t": 0, "damage": damage, "hit": false})


# ─── Verbi ──────────────────────────────────────────────────────────────

static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var windup := int(A.windup)
	var mul: float = def.get("damageMul", 1.0)
	var damage := MathX.jround(float(A.damage) * mul)
	var late := MathX.jround(float(A.get("late", 0)) * mul)
	e.state = "windup" if t <= windup else "act"
	match A.verb:
		"point":
			if t == 1 and A.has("clear"):
				# Condanna: tutto il resto dell'elenco può aspettare.
				w.hazards = w.hazards.filter(func(h): return h.kind != "vietato")
				w.emit({"type": "condemn", "x": e.x, "y": e.y})
			var every := int(A.every)
			var n := int(A.count)
			for i in n:
				_aim(w, e, b, A, t - i * every, windup, damage, late)
			b.rep = clampi(t / every, 0, n - 1)
			if t >= windup + (n - 1) * every + int(A.run):
				if b.letters >= 0:
					b.letters = -1
				b.outcome = "incastrato"
				return true
		"stamp":
			var k := t - 1 - int(A.lead)
			if k >= 0 and k % int(A.every) == 0 and k / int(A.every) < int(A.count):
				_stamp(w, b, A, damage, late)
			return k >= (int(A.count) - 1) * int(A.every) + int(A.warn) + 6
		"refer":
			var every := int(A.every)
			var n := int(A.count)
			if t == 1:
				b.cards = []
				var from := b.tile
				for i in n:
					var yours := tile_at(w.player.x, w.player.y)
					var stop := yours if i == 0 and yours != from and not closed(w).has(yours) else _next_stop(w, from)
					b.cards.append(stop)
					_burst(w, stop, float(A.radius), windup + i * every, damage, i + 1)
					from = stop
			var k := t - windup + 1  # I pericoli contano già questo tick: salto e scoppio cadono insieme.
			if k >= 0 and k % every == 0 and k / every < b.cards.size():
				_hop(w, e, b, b.cards[k / every])
			if t >= windup + (n - 1) * every + 10:
				b.cards = []
				return true
		"forbid":
			if t == 1:
				for n in pick(w, b, int(A.count)):
					_forbid(w, n, windup, int(A.act), damage)
				w.emit({"type": "forbid", "x": e.x, "y": e.y})
			return t >= windup + 10
		"enlist":
			return _enlist(w, e, b, A, t, damage, late)
		"errata":
			return _errata(w, e, b, A, t, damage)
		"seealso":
			var every := int(A.every)
			var i := (t - 1) / every
			var k := (t - 1) % every
			if i < int(A.count):
				b.rep = i
				if k == 0:
					b.stuck = {}
					b.cards = [_next_stop(w, b.tile, tile_at(w.player.x, w.player.y))]
					_burst(w, b.cards[0], float(A.radius), windup, float(A.burst) * mul, 0)
				elif k == windup - 1:
					_hop(w, e, b, b.cards[0])
					b.cards = []
				if k >= windup and b.cards.is_empty():
					_aim(w, e, b, A, k - windup, int(A.aim), damage, late)
			if t >= (int(A.count) - 1) * every + windup + int(A.aim) + int(A.run) + 1:
				b.outcome = "incastrato"
				return true
	return false


## All'elenco: scrive il tuo nome mentre i timbri cadono. Cancellato resta senza voce, intero ti condanna.
static func _enlist(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float, late: float) -> bool:
	var k := t - int(A.windup)
	if k < 0:
		return false
	if k == 0:
		b.letters = int(A.start)
		b.erased_at = 0
		w.emit({"type": "listOpen", "x": e.x, "y": e.y})
		return false
	if b.letters <= 0:
		b.letters = -1
		b.outcome = "senza_voce"
		b.spent = int(A.hush)
		w.hazards = w.hazards.filter(func(h): return h.kind != "timbro" or h.t >= h.warn - 12)
		w.emit({"type": "nameGone", "x": e.x, "y": e.y})
		return true
	if k % int(A.write) == 0:
		b.letters += 1
		w.emit({"type": "letter", "x": e.x, "y": e.y, "n": b.letters})
		if b.letters >= TILES:
			b.outcome = "condanna"
			b.chain = "condanna"
			w.emit({"type": "nameFull", "x": e.x, "y": e.y})
			return true
	if k % int(A.gap) == int(A.gap) / 2 and k < int(A.cap) - 30:
		_stamp(w, b, A, damage, late)
	if k >= int(A.cap):
		b.letters = -1
		b.outcome = "stanco"
		b.spent = int(A.tired)
		w.emit({"type": "nameLeft", "x": e.x, "y": e.y})
		return true
	return false


## Errata: legge l'elenco voce per voce. Firma ogni riquadro standoci dentro, e se ne va mentre si chiude con l'opposto.
static func _errata(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var windup := int(A.windup)
	var every := int(A.every)
	var n := READING.size()
	if t == 1:
		# Comincia dalla prima voce o dall'ultima: quella più lontana da te.
		b.side = 1 if tile_at(w.player.x, w.player.y) % COLS >= COLS / 2 else -1
		b.cards = READING.map(func(q): return q if b.side > 0 else opposite(q))
		w.hazards.append({"kind": "scheda", "index": true, "tile": b.cards[0], "n": 0, "x": center(b.cards[0]).x, "y": center(b.cards[0]).y, "r": 20.0, "warn": windup, "act": 1, "t": 0, "damage": 0, "hit": false})
	if t == windup - 1:
		_hop(w, e, b, b.cards[0])
	if t < windup:
		return false
	var k := t - windup
	b.rep = clampi((k - int(A.warn)) / every + 1, 0, n - 1) if k >= int(A.warn) else 0
	if k % every == 0 and k / every < n:
		var stop: int = b.cards[k / every]
		var last := k / every == n - 1
		# L'ultima X cade su di lui: il suo riquadro non si chiude.
		if not last:
			_forbid(w, stop, int(A.warn), int(A.shut), damage)
		_forbid(w, opposite(stop), int(A.warn), int(A.shut), damage)
	var s := k - int(A.warn) + 1  # Se ne va nello stesso tick in cui si chiude.
	if s >= 0 and s % every == 0:
		var i := s / every
		if i < n - 1:
			_hop(w, e, b, b.cards[i + 1])
		else:
			b.cards = []
			b.outcome = "si_contraddice"
			w.emit({"type": "selfStruck", "x": e.x, "y": e.y})
			return true
	return false
