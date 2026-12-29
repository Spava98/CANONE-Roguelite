class_name Timpanista
## Il Timpanista (docs/plan/boss-redesign.md §12), mini-boss del Canneto: tiene il tempo. Ogni colpo cade su un battito.
## Verbi: halves (Colpo: trema la metà della stanza dal lato del timpano battuto; la linea è lui), double (Doppio tempo: onde
## da terra e tremiti alternati, poi la pausa), roll (Rullata in crescendo), stomp (Tonfo). Dati in bosses_gd.json (`beat`).
## Un timpano che si carica si smorza con lo scatto: quel colpo non trema e torna contro di lui.

const SIDES: Array[int] = [-1, 1]


static func drum(e: Enemy, side: int, def: Dictionary) -> Dictionary:
	return {"x": e.x + side * float(def.beat.arm), "y": e.y + float(def.beat.drop)}


## Il prossimo battito della musica da `from` in poi.
static func _on_beat(from: int) -> int:
	return int(ceil(float(from) / T.beat_ticks)) * T.beat_ticks


# ─── Ogni tick ──────────────────────────────────────────────────────────

static func update(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var p := w.player
	var kept := []
	for q in b.strikes:
		if w.tick < int(q.at):
			if not q.tuned and w.tick >= int(q.t0) and p.state == "dash":
				var d := drum(e, int(q.side), def)
				if MathX.hypot(p.x - d.x, p.y - d.y) < float(def.beat.tune):
					q.tuned = true
					b.damped += 1
					b.damps[0 if int(q.side) < 0 else 1] += 1
					w.emit({"type": "tune", "x": d.x, "y": d.y})
			kept.append(q)
			continue
		if w.tick == int(q.at):
			_strike(w, e, q, def)
		if not q.tuned and not q.hit and p.state != "dash" and (p.x - e.x) * int(q.side) > 0:
			q.hit = Combat.hurt_player(w, float(q.damage), float(q.side), 0.0, e) != 0
		if w.tick < int(q.at) + int(def.beat.shake):
			kept.append(q)
	b.strikes = kept
	_move_pulses(w, e, b, def)


static func _strike(w: World, e: Enemy, q: Dictionary, def: Dictionary) -> void:
	var d := drum(e, int(q.side), def)
	w.emit({"type": "drum", "x": d.x, "y": d.y, "side": q.side, "tuned": q.tuned})
	if q.tuned:
		var m := maxf(1.0, MathX.hypot(e.x - d.x, e.y - d.y))
		var v := 170.0
		Combat.add_shot(w, {"x": d.x, "y": d.y, "vx": (e.x - d.x) / m * v, "vy": (e.y - d.y) / m * v, "damage": e.max_hp * float(def.beat.tuned),
			"kind": "wave", "friendly": true, "src": -1, "life": 60})


## Onde da terra: anelli che si allargano fino ai muri. Ferisce il bordo; lo scatto lo attraversa, una caldaia ne para due.
static func _move_pulses(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var p := w.player
	var kept := []
	for q in b.pulses:
		q.r += float(def.beat.speed) / 60.0
		for i in def.boilers.size():
			var c: Array = def.boilers[i]
			if q.seen[i] == 0 and q.r >= MathX.hypot(c[0] - q.x, c[1] - q.y) - float(c[2]):
				var holds: bool = b.boil[i] < int(def.beat.holds)
				q.seen[i] = 1 if holds else -1
				if holds:
					b.boil[i] += 1
					if b.boil[i] == int(def.beat.holds):
						w.emit({"type": "boilerVent", "x": c[0], "y": c[1]})
		if not q.hit and p.state != "dash" and absf(MathX.hypot(p.x - q.x, p.y - q.y) - q.r) < float(def.beat.band) and not covered(q, p.x, p.y, def):
			var m := maxf(1.0, MathX.hypot(p.x - q.x, p.y - q.y))
			q.hit = Combat.hurt_player(w, float(q.damage), (p.x - q.x) / m, (p.y - q.y) / m, e) != 0
		if q.r < 480:
			kept.append(q)
	b.pulses = kept


## Il punto è dietro una caldaia che ha retto quest'onda.
static func covered(q: Dictionary, x: float, y: float, def: Dictionary) -> bool:
	var dx: float = x - q.x
	var dy: float = y - q.y
	var m := maxf(0.01, MathX.hypot(dx, dy))
	for i in def.boilers.size():
		if q.seen[i] != 1:
			continue
		var c: Array = def.boilers[i]
		var along: float = ((c[0] - q.x) * dx + (c[1] - q.y) * dy) / m
		if along > 0 and along < m and absf((c[0] - q.x) * dy - (c[1] - q.y) * dx) / m < float(c[2]):
			return true
	return false


## Cambio di fase: si sfonda il timpano smorzato di più (a parità, il destro).
static func fall(b: BossState) -> void:
	b.strikes = []
	b.pulses = []
	b.seq = []
	b.damped = 0
	b.pause = false
	if b.phase == 2:
		b.torn = -1 if b.damps[0] > b.damps[1] else 1


# ─── Verbi ──────────────────────────────────────────────────────────────

static func _queue(w: World, b: BossState, side: int, at: int, A: Dictionary) -> void:
	b.strikes.append({"side": side, "t0": maxi(w.tick, at - int(A.warn)), "at": at, "damage": float(A.damage), "tuned": false, "hit": false})


## Un tick del verbo in corso: finito?
static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var windup := int(A.windup)
	if t == 1:
		b.pause = false
	match A.verb:
		"halves":
			if t == 1:
				# Prima accenna la sequenza, poi la suona: mai tre colpi di fila dallo stesso lato.
				b.damped = 0
				b.seq = []
				while b.seq.size() < int(A.count):
					var s: int = w.rng.combat.pick(SIDES)
					if b.seq.size() > 1 and b.seq[-1] == s and b.seq[-2] == s:
						s = -s
					b.seq.append(s)
				b.seq_at = _on_beat(w.tick + windup + int(A.warn))
				w.emit({"type": "drumCall", "x": e.x, "y": e.y})
			for i in b.seq.size():
				if w.tick == b.seq_at + i * int(A.every) - int(A.warn):
					_queue(w, b, b.seq[i], b.seq_at + i * int(A.every), A)
			e.state = "windup" if w.tick < b.seq_at else "act"
			if b.damped >= int(def.beat.lose) and not b.strikes.any(func(q): return q.tuned):
				# Due smorzate: ha perso il tempo.
				b.strikes = []
				b.spent = int(A.broken)
				w.emit({"type": "tempoLost", "x": e.x, "y": e.y})
				return true
			if w.tick >= b.seq_at + (b.seq.size() - 1) * int(A.every) + int(def.beat.shake) + 1:
				b.spent = int(A.window)
				return true
		"double":
			if t == 1:
				b.damped = 0
				b.boil = [0, 0]
				b.seq = []
				b.seq_at = _on_beat(w.tick + windup)
				for i in int(A.count):
					b.seq.append(0 if i % 2 == 0 else -b.torn)
			for i in b.seq.size():
				var at := b.seq_at + i * T.beat_ticks
				if b.seq[i] == 0:
					if w.tick == at:
						b.pulses.append({"x": e.x, "y": e.y, "r": 0.0, "damage": float(A.wave), "hit": false, "seen": [0, 0]})
						w.emit({"type": "drumGround", "x": e.x, "y": e.y})
				elif w.tick == maxi(at - int(A.warn), b.seq_at - windup + 1):
					_queue(w, b, b.seq[i], at, A)
			e.state = "windup" if w.tick < b.seq_at else "act"
			if w.tick >= b.seq_at + (b.seq.size() - 1) * T.beat_ticks + int(def.beat.shake) + 1:
				# La pausa: si ferma di colpo, e ha paura.
				b.spent = int(A.broken if b.damped >= int(def.beat.lose) else A.window)
				b.pause = true
				w.emit({"type": "drumPause", "x": e.x, "y": e.y})
				return true
		"roll":
			e.state = "windup" if t < windup else "act"
			var k := t - windup
			if k >= 0 and BossSys._hits(k, int(A.gap), int(A.rings)):
				var i := k / int(A.gap)
				var n := int(A.ring) + int(A.grow) * i
				BossSys._ring(w, e.x, e.y, n, b.angle + i * PI / n, float(A.speed), float(A.damage), "rullo", 3.0, 14.0)
				w.emit({"type": "drumRoll", "x": e.x, "y": e.y, "n": i})
			return k >= (int(A.rings) - 1) * int(A.gap) + 40
		"stomp":
			if t == 1:
				var L: Array = def.beat.land
				b.tx = MathX.clampf64(b.tx, L[0], L[1])
				b.ty = MathX.clampf64(b.ty, L[2], L[3])
				EnvSys.add_hazard(w, "slam", b.tx, b.ty, float(A.radius), windup, 6, float(A.damage))
			e.state = "windup" if t < windup else "act"
			if t == windup:
				e.x = b.tx
				e.y = b.ty
				e.px = e.x
				e.py = e.y
				BossSys._ring(w, e.x, e.y, int(A.ring), b.angle, float(A.speed), float(A.bulletDamage), "rullo")
				w.emit({"type": "slam", "x": e.x, "y": e.y, "r": float(A.radius)})
			return t >= windup + 34
	return false


# ─── Per il bot ─────────────────────────────────────────────────────────

static func _mine(w: World) -> BossState:
	var e := w.boss
	return e.boss if e != null and not e.dead and e.boss != null and e.boss.def().has("beat") else null


## Il primo tremito annunciato: {side, at…}, o vuoto.
static func _soon(w: World, b: BossState) -> Dictionary:
	var best := {}
	for q in b.strikes:
		if q.tuned or q.hit or w.tick < int(q.t0) + Trombettiere.REACT:
			continue
		if best.is_empty() or int(q.at) < int(best.at):
			best = q
	return best


## Passa dall'altra parte del Timpanista, e ci resta.
static func away(w: World) -> Vector2:
	var b := _mine(w)
	if b == null:
		return Vector2.ZERO
	var q := _soon(w, b)
	return Vector2(-int(q.side), 0) if not q.is_empty() and (w.player.x - w.boss.x) * int(q.side) > -5 else Vector2.ZERO


static func hurry(w: World) -> bool:
	var b := _mine(w)
	if b == null:
		return false
	var p := w.player
	var q := _soon(w, b)
	if not q.is_empty() and int(q.at) - w.tick in range(1, 4) and (p.x - w.boss.x) * int(q.side) > -2:
		return true
	return b.pulses.any(func(o): return not o.hit and MathX.hypot(p.x - o.x, p.y - o.y) - o.r > 0 and MathX.hypot(p.x - o.x, p.y - o.y) - o.r < 14 and not covered(o, p.x, p.y, b.def()))
