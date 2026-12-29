class_name Ottonaio
## L'Ottonaio (docs/plan/boss-redesign.md §9): le canne seminate, il canone in cui suonano, i canali di metallo fuso
## e i suoi quattro verbi (plant, pour, quench, scale). I numeri stanno in bosses_gd.json.
## Una canna seminata è una canna di `w.organs` con in più: sown, order (ordine di nascita), born, last (ultima salva),
## win (tick di carica), notch (posto nella scala, 0 = nessuno). Il suo ostacolo punta all'indice, come le altre.

## nextFire di una canna che aspetta il suo turno.
const NEVER := 1 << 40
const CANE_R := 8.0
## Morte: lascia cadere le mani, cammina davanti allo stampo e ci sale, poi lo stampo si riempie di luce.
const HANDS := 24
const LIGHT := 48
const MOULD := Vector2(240, 58)


static func canes(w: World) -> Array:
	return w.organs.filter(func(o): return o.has("sown"))


# ─── Semina ─────────────────────────────────────────────────────────────

## Una canna può nascere in (x, y)? `taken`: i punti già occupati.
static func can_grow(w: World, def: Dictionary, x: float, y: float, taken: Array) -> bool:
	var S: Dictionary = def.sow
	if x < w.ax0 + S.wall or x > w.ax1 - S.wall or y < w.ay0 + S.wall or y > w.ay1 - S.wall:
		return false
	for r in S.keepOut:
		if x > r[0] and x < r[2] and y > r[1] and y < r[3]:
			return false
	for r in S.keepOff:
		if MathX.hypot(x - r[0], y - r[1]) < r[2]:
			return false
	for t in taken:
		if MathX.hypot(x - t[0], y - t[1]) < S.gap:
			return false
	return true


## Il punto libero più vicino a (x, y): [x, y, distanza], vuoto se non ce n'è.
static func _nearest_free(w: World, def: Dictionary, x: float, y: float, taken: Array) -> Array:
	if can_grow(w, def, x, y, taken):
		return [x, y, 0.0]
	for ring in range(1, 41):
		var r := ring * 4.0
		var n := mini(48, 8 + ring * 4)
		for i in n:
			var a := i * TAU / n
			if can_grow(w, def, x + cos(a) * r, y + sin(a) * r, taken):
				return [x + cos(a) * r, y + sin(a) * r, r]
	return []


## Prepara una semina in (x, y): il cerchio rosa parte subito, la canna esce dopo `warn` tick. Al limite rientra la più
## vecchia; se il punto libero è troppo lontano si sradica quella più vicina a (x, y) e si ripianta.
static func sow(w: World, b: BossState, def: Dictionary, x: float, y: float, warn: int, damage: float) -> void:
	var S: Dictionary = def.sow
	var list := canes(w)
	var leaving := {}
	for s in b.sow:
		leaving[s.out] = true
	list = list.filter(func(o): return not leaving.has(o.order))
	list.sort_custom(func(p, q): return p.order < q.order)
	var pending := b.sow.map(func(s): return [s.x, s.y])
	var out := -1
	if list.size() + pending.size() >= int(S.max[b.phase - 1]) and not list.is_empty():
		out = list[0].order
	var taken_without := func(order: int) -> Array:
		return pending + list.filter(func(o): return o.order != order).map(func(o): return [o.x, o.y])
	var at := _nearest_free(w, def, x, y, taken_without.call(out))
	if (at.is_empty() or at[2] > S.uproot) and not list.is_empty():
		var near: Dictionary = list[0]
		for o in list:
			if MathX.hypot(o.x - x, o.y - y) < MathX.hypot(near.x - x, near.y - y):
				near = o
		var other := _nearest_free(w, def, x, y, taken_without.call(near.order))
		if not other.is_empty() and (at.is_empty() or other[2] < at[2]):
			at = other
			out = near.order
	if at.is_empty():
		return
	EnvSys.add_hazard(w, "cane", at[0], at[1], S.radius, warn, 6, damage)
	b.sow.append({"x": at[0], "y": at[1], "at": w.tick + warn, "out": out})


static func grow(w: World, b: BossState, x: float, y: float) -> void:
	b.cane_seq += 1
	w.obstacles.append({"x": x, "y": y, "r": CANE_R, "organ": w.organs.size()})
	w.organs.append({"x": x, "y": y, "pattern": "mira", "every": 2, "offset": 0, "nextFire": NEVER, "salvo": 0, "tuned": false,
		"sown": true, "order": b.cane_seq, "born": w.tick, "last": -999, "win": T.beat_ticks, "notch": 0})
	w.emit({"type": "caneUp", "x": x, "y": y})


## Toglie una canna: via il suo ostacolo, e gli indici degli altri scalano.
static func retract(w: World, order: int) -> void:
	for i in w.organs.size():
		var o: Dictionary = w.organs[i]
		if not o.has("sown") or o.order != order:
			continue
		w.emit({"type": "caneDown", "x": o.x, "y": o.y})
		w.organs.remove_at(i)
		w.obstacles = w.obstacles.filter(func(ob): return ob.get("organ", -1) != i)
		for ob in w.obstacles:
			if ob.get("organ", -1) > i:
				ob.organ -= 1
		return


## Cambio di fase: le canne tacciono fino a `quiet` tick da ora.
static func hush(w: World, b: BossState, quiet: int) -> void:
	b.sow = []
	b.canon_hold = false
	b.canon_at = w.tick + quiet
	for o in canes(w):
		o.nextFire = NEVER
		o.tuned = false
		o.win = T.beat_ticks
		o.notch = 0


## Terza fase: le canne tornano al massimo, le nuove nei punti fissi rimasti liberi.
static func top_up(w: World, b: BossState, def: Dictionary, warn: int) -> void:
	var S: Dictionary = def.sow
	for pt in S.fixed:
		if canes(w).size() + b.sow.size() >= int(S.max[b.phase - 1]):
			return
		sow(w, b, def, pt[0], pt[1], warn, S.damage)


# ─── Il canone e i canali ───────────────────────────────────────────────

## Ogni tick, prima degli attacchi: canne che escono, chi suona adesso, metallo nei canali.
static func update(w: World, b: BossState, def: Dictionary) -> void:
	var due := b.sow.filter(func(s): return s.at <= w.tick)
	if not due.is_empty():
		b.sow = b.sow.filter(func(s): return s.at > w.tick)
		for s in due:
			retract(w, s.out)
			grow(w, b, s.x, s.y)
	_canon(w, b, def)
	if b.channels_t0 >= 0 and w.tick >= b.channels_t0:
		var G: Dictionary = def.channels
		var beat := T.beat_ticks
		if (w.tick - b.channels_t0) % (int(G.period) * beat) == 0:
			for g in G.rects:
				EnvSys.add_hazard_rect(w, "melt", g[0], (g[1] + g[2]) / 2.0, G.half, (g[2] - g[1]) / 2.0, int(G.warn) * beat, int(G.full) * beat, G.damage)
				w.hazards[-1]["rearm"] = 40


## Una salva ogni `canon` battiti, da una canna alla volta in ordine di nascita. La prossima è scelta appena l'ultima ha
## suonato: così ha tutto il tempo di farsi vedere.
static func _canon(w: World, b: BossState, def: Dictionary) -> void:
	if b.canon_hold:
		return
	var list := canes(w)
	if list.is_empty() or list.any(func(o): return o.nextFire < NEVER):
		return
	var next: Dictionary = {}
	var first: Dictionary = list[0]
	for o in list:
		if o.order < first.order:
			first = o
		if o.order > b.canon_last and (next.is_empty() or o.order < next.order):
			next = o
	if next.is_empty():
		next = first
	b.canon_last = next.order
	var beat := T.beat_ticks
	var gap := int(def.sow.canon) * beat
	# Mai meno di un battito e mezzo di preavviso: la carica dura un battito intero.
	next.nextFire = maxi(b.canon_at, int(ceil(float(w.tick + beat * 3 / 2) / beat)) * beat)
	next.nextFire = int(ceil(float(next.nextFire) / beat)) * beat
	b.canon_at = next.nextFire + gap


## La salva di una canna seminata (la chiama EnvSys): 3 note mirate, 5 a ventaglio nella scala; accordata, 3 note
## convergenti sull'Ottonaio, ognuna una frazione della sua vita.
static func fire(w: World, o: Dictionary) -> void:
	var boss: Enemy = w.boss
	if boss == null or boss.dead or boss.boss == null:
		return
	var def: Dictionary = boss.boss.def()
	var S: Dictionary = def.sow
	if o.tuned:
		boss.boss.tuned_n += 1
		var ty := boss.y - boss.hurt_up / 2
		var a := atan2(ty - o.y, boss.x - o.x)
		for k in [-1.0, 0.0, 1.0]:
			var x: float = o.x + cos(a) * 12 - sin(a) * 7 * k
			var y: float = o.y + sin(a) * 12 + cos(a) * 7 * k
			var m := maxf(1.0, MathX.hypot(boss.x - x, ty - y))
			Combat.add_shot(w, {"x": x, "y": y, "vx": (boss.x - x) / m * EnvSys.ORGAN.tunedSpeed, "vy": (ty - y) / m * EnvSys.ORGAN.tunedSpeed,
				"damage": boss.max_hp * float(S.tuned), "kind": "wave", "friendly": true, "src": -1, "life": 300})
	else:
		var aim := atan2(w.player.y - o.y, w.player.x - o.x)
		var spread: Array = [-0.6, -0.3, 0.0, 0.3, 0.6] if o.notch > 0 else [-0.22, 0.0, 0.22]
		var damage := MathX.jround(EnvSys.ORGAN.playerDamage * (1 + 0.04 * w.depth))
		for d in spread:
			var c := cos(aim + d)
			var s := sin(aim + d)
			Combat.add_shot(w, {"x": o.x + c * 12, "y": o.y + s * 12, "vx": c * EnvSys.ORGAN.speed, "vy": s * EnvSys.ORGAN.speed, "damage": damage, "kind": "wave", "src": -1, "life": 300})
	w.emit({"type": "organ", "x": o.x, "y": o.y, "tuned": o.tuned})
	o.last = w.tick
	o.salvo += 1
	o.tuned = false
	o.nextFire = NEVER
	o.win = T.beat_ticks
	o.notch = 0


## Finestra dopo Tempra e Ultima fusione: più lunga se almeno due canne accordate lo hanno piegato (Contrattempo).
static func window(b: BossState, A: Dictionary) -> int:
	return int(A.contrattempo) if b.tuned_n >= 2 else int(A.window)


## Il suo ultimo cammino: prima davanti allo stampo, poi su. Così non passa sopra incudine e crogiolo.
static func last_turn(y: float) -> Vector2:
	return Vector2(MOULD.x, maxf(y, 112))


## Quanti tick dura, da dove ha i piedi.
static func last_walk(x: float, y: float) -> int:
	var turn := last_turn(y)
	return clampi(int((Vector2(x, y).distance_to(turn) + turn.distance_to(MOULD)) / 1.7), 50, 150)


# ─── Banco ──────────────────────────────────────────────────────────────

## Prossimo attacco legato a un posto del banco ("anvil", "crucible"), guardando avanti nel ciclo.
static func _bench_of(b: BossState, def: Dictionary, phase: Dictionary) -> String:
	if b.chain != "":
		return def.attacks[b.chain].get("bench", "")
	for i in phase.cycle.size():
		var slot = phase.cycle[(b.slot + i) % phase.cycle.size()]
		if slot is String and def.attacks[slot].has("bench"):
			return def.attacks[slot].bench
	return ""


static func bench_x(b: BossState, def: Dictionary, phase: Dictionary) -> float:
	return float(def.bench.get(_bench_of(b, def, phase), SimConst.CENTER_X))


## L'attacco che arriva vuole un posto dove lui non è ancora: aspetta.
static func must_walk(e: Enemy, b: BossState, def: Dictionary, phase: Dictionary) -> bool:
	if phase.get("move", def.move) != "bench":
		return false
	var slot = phase.cycle[b.slot % phase.cycle.size()] if b.chain == "" else b.chain
	return def.attacks[slot].has("bench") and absf(e.x - bench_x(b, def, phase)) > 3.0 and b.next > -180


## Chi cammina fra le sue canne gira attorno a quella che ha davanti invece di fermarcisi contro.
static func around(w: World, e: Enemy, v: Array) -> Array:
	var sp := MathX.hypot(v[0], v[1])
	if sp < 1:
		return v
	var dx: float = v[0] / sp
	var dy: float = v[1] / sp
	for ob in w.obstacles:
		var ox: float = ob.x - e.x
		var oy: float = ob.y - e.y
		var clear: float = ob.r + e.def.radius + 3
		var along := ox * dx + oy * dy
		var lat := dx * oy - dy * ox
		if along <= 0 or MathX.hypot(ox, oy) > clear + 6 or absf(lat) > clear - 1:
			continue
		var s := -1.0 if lat >= 0 else 1.0
		return [(-dy * s * 0.92 + dx * 0.35) * sp, (dx * s * 0.92 + dy * 0.35) * sp]
	return v


# ─── Verbi ──────────────────────────────────────────────────────────────

## Un tick del verbo in corso. Ritorna true quando l'attacco è finito.
static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var p := w.player
	var windup := int(A.windup)
	match A.verb:
		"plant":
			# Semina: batte il tallone e la canna nasce dove sei adesso; la seconda, `gap` tick dopo, dove sei arrivato.
			var gap := int(A.get("gap", 0))
			var n := int(A.get("count", 1))
			for i in n:
				if t == 1 + i * gap:
					sow(w, b, def, p.x, p.y, windup, A.damage)
			e.state = "windup" if t < windup else "act"
			return t >= windup + (n - 1) * gap + 14
		"pour":
			# Colata: strisce a ventaglio, una ogni `every` tick, dal crogiolo o dal mestolo che ha in mano.
			var x: float = e.x
			var y: float = e.y
			if A.get("from", "") == "crucible":
				x = def.crucible[0]
				y = def.crucible[1]
			if t == 1:
				b.angle = atan2(p.y - y, p.x - x)
				b.tx = x
				b.ty = y
			var n := int(A.count)
			var every := int(A.every)
			if (t - 1) % every == 0 and (t - 1) / every < n:
				var i := (t - 1) / every
				var a := b.angle + (i - (n - 1) / 2.0) * float(A.step)
				var from := 16.0
				EnvSys.add_hazard_seg(w, "pour", b.tx + cos(a) * from, b.ty + sin(a) * from, a, float(A.reach) - from, A.radius, windup, int(A.act), A.damage)
			e.state = "windup" if t < windup else "act"
			return t >= windup + (n - 1) * every + int(A.act) + 6
		"quench":
			# Tempra: dopo il secchio tutte le canne si caricano insieme per `charge` battiti e sparano nello stesso istante.
			var beat := T.beat_ticks
			if t == 1:
				b.canon_hold = true
				b.tuned_n = 0
			if t == windup:
				b.rep = int(ceil(float(w.tick) / beat)) * beat + int(A.charge) * beat
				for o in canes(w):
					o.nextFire = b.rep
					o.win = b.rep - w.tick
					o.tuned = false
				b.tuned_n = 0
				w.emit({"type": "quench", "x": e.x, "y": e.y})
			e.state = "windup" if t < windup or w.tick <= b.rep else "act"
			if t > windup and w.tick > b.rep + 6:
				b.canon_hold = false
				b.canon_at = b.rep + int(A.silence) * beat
				b.spent = window(b, A)
				return true
			return false
		"scale":
			# Ultima fusione: le canne suonano in scala da sinistra a destra, una ogni `every` tick, con 5 note.
			if t == 1:
				b.canon_hold = true
			if t == windup - T.beat_ticks:
				var list := canes(w)
				list.sort_custom(func(q, r): return q.x < r.x if q.x != r.x else q.order < r.order)
				b.tuned_n = 0
				for i in list.size():
					list[i].notch = i + 1
					list[i].tuned = false
					list[i].win = T.beat_ticks
					list[i].nextFire = w.tick + T.beat_ticks * 2 + i * int(A.every)
				b.rep = w.tick + T.beat_ticks * 2 + maxi(0, list.size() - 1) * int(A.every)
			e.state = "windup" if t < windup else "act"
			if t > windup and w.tick > b.rep + 6:
				b.canon_hold = false
				b.canon_at = b.rep + int(def.sow.canon) * T.beat_ticks * 2
				b.spent = window(b, A)
				Trophies.bow(w, b)
				return true
			return false
	return true


# ─── Per il bot ─────────────────────────────────────────────────────────

## Canne vive: di lato alla corsa, da quando ha scelto la direzione.
static func away(w: World) -> Vector2:
	var e := w.boss
	if e == null or e.dead or e.boss == null or not e.boss.def().has("sow") or e.boss.attack == "":
		return Vector2.ZERO
	var b: BossState = e.boss
	var A: Dictionary = b.def().attacks[b.attack]
	if A.verb != "wake":
		return Vector2.ZERO
	var wind := int(A.windup) if b.rep == 0 else int(A.gap)
	if b.at < wind - 6:
		return Vector2.ZERO
	return Trombettiere.sidestep(w, e.x, e.y, b.aim_x, b.aim_y, float(A.speed) * (int(A.ticks) - maxi(0, b.at - wind)) / 60.0, e.def.radius + SimConst.PLAYER_R + 5)


static func hurry(w: World) -> bool:
	return away(w) != Vector2.ZERO and MathX.hypot(w.player.x - w.boss.x, w.player.y - w.boss.y) < 36
