class_name Bibliotecario
## Il Gran Bibliotecario (docs/plan/boss-redesign.md §14): cammina nei corridoi fra i banchi. I suoi cerchi di silenzio
## zittiscono anche lui, una volta per ciclo; la Voce che confisca sta in un libro su un banco finché non lo rompi.
## Verbi: shush (Zitto), recall_cards (Richiamo), drawers (Catalogo), seize (Confisca), patrol (Ronda), shout (Grido),
## outcry (Tutte insieme). Dati in bosses_gd.json (`hall`).

## Il libro è un bersaglio in w.enemies: non ha IA, non ferisce, conta i colpi invece dei danni.
const BOOK_ID := "libro"
const BOOK_HP := 1000000.0
## Due colpi contano separati solo a questa distanza (tick): un'arma che tocca più volte in un gesto vale uno.
const BOOK_GAP := 5


# ─── La sala ────────────────────────────────────────────────────────────

## Distanza dal punto (x, y) al primo banco lungo la direzione (dx, dy), INF se non ce n'è.
static func ray(def: Dictionary, x: float, y: float, dx: float, dy: float) -> float:
	var half: Array = def.hall.half
	var best := INF
	for d in def.hall.desks:
		var lo := 0.0
		var hi := INF
		for ax in 2:
			var o: float = [x, y][ax]
			var v: float = [dx, dy][ax]
			var a: float = float(d[ax]) - float(half[ax])
			var b: float = float(d[ax]) + float(half[ax])
			if absf(v) < 0.000001:
				if o < a or o > b:
					hi = -1.0
				continue
			lo = maxf(lo, minf((a - o) / v, (b - o) / v))
			hi = minf(hi, maxf((a - o) / v, (b - o) / v))
		if hi >= lo and lo < best:
			best = lo
	return best


## Un banco sta fra i due punti: la lampada non ci arriva.
static func shaded(def: Dictionary, x0: float, y0: float, x1: float, y1: float) -> bool:
	var m := MathX.hypot(x1 - x0, y1 - y0)
	return m > 1 and ray(def, x0, y0, (x1 - x0) / m, (y1 - y0) / m) < m


## Il punto dei corridoi più vicino a (x, y).
static func aisle(def: Dictionary, x: float, y: float) -> Array:
	var C: Array = def.hall.cross
	var R: Array = def.hall.reach
	var a := [float(C[0]), MathX.clampf64(y, R[2], R[3])]
	var b := [MathX.clampf64(x, R[0], R[1]), float(C[1])]
	return a if MathX.hypot(a[0] - x, a[1] - y) <= MathX.hypot(b[0] - x, b[1] - y) else b


static func _walk_to(e: Enemy, b: BossState, def: Dictionary, to: Array, speed: float) -> void:
	var C: Array = def.hall.cross
	var off_x := absf(e.x - C[0]) > 0.5
	var off_y := absf(e.y - C[1]) > 0.5
	# Per cambiare braccio passa dal centro; chi è fuori strada prima ci rientra.
	if off_x and off_y:
		to = aisle(def, e.x, e.y)
	elif (off_x and absf(to[1] - C[1]) > 0.5) or (off_y and absf(to[0] - C[0]) > 0.5):
		to = [float(C[0]), float(C[1])]
	var dx: float = to[0] - e.x
	var dy: float = to[1] - e.y
	var m := MathX.hypot(dx, dy)
	if m < 0.05:
		return
	b.head = [dx / m, dy / m]
	var k := minf(1.0, speed / 60.0 / m)
	e.x += dx * k
	e.y += dy * k
	b.act = 1


static func _walk(w: World, e: Enemy, b: BossState, def: Dictionary, k: float) -> void:
	var p := w.player
	var speed := float(def.phases[b.phase - 1].get("walk", 0)) * k
	if speed > 0 and MathX.hypot(p.x - e.x, p.y - e.y) > float(def.hall.stop):
		_walk_to(e, b, def, aisle(def, p.x, p.y), speed)


## Camminando non ferisce: sposta chi ha davanti.
static func _nudge(w: World, e: Enemy) -> void:
	var p := w.player
	var dx := p.x - e.x
	var dy := p.y - e.y
	var m := MathX.hypot(dx, dy)
	var r: float = e.def.radius + SimConst.PLAYER_R
	if m < r and m > 0.01 and p.state != "dash":
		var push := minf(1.6, r - m)
		p.x = MathX.clampf64(p.x + dx / m * push, w.ax0 + SimConst.PLAYER_R, w.ax1 - SimConst.PLAYER_R)
		p.y = MathX.clampf64(p.y + dy / m * push, w.ay0 + SimConst.PLAYER_R, w.ay1 - SimConst.PLAYER_R)


# ─── Ogni tick ──────────────────────────────────────────────────────────

static func update(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	# Se resta stordito, le righe e il libro aspettano con lui.
	var late := w.tick - b.seen - 1 if b.seen >= 0 else 0
	b.seen = w.tick
	if late > 0:
		b.book_at += late
		for q in b.rows:
			q.t0 += late
			q.at += late
	b.act = 0
	_update_book(w, e, b, def)
	_update_rows(w, b)
	if b.mute > 0:
		b.mute -= 1
	if b.transition > 0:
		# Al cambio 2 torna al centro camminando, prima di abbassare il dito.
		var left: int = b.transition - int(def.phases[b.phase - 1].get("speak", 0))
		if b.phase == 3 and left > 0:
			var C: Array = def.hall.cross
			_walk_to(e, b, def, [float(C[0]), float(C[1])], (absf(e.x - C[0]) + absf(e.y - C[1])) * 60.0 / left)
			_nudge(w, e)
		return
	if b.spent > 0:
		return
	if _hush_himself(w, e, b, def):
		return
	var verb: String = def.attacks[b.attack].verb if b.attack != "" else ""
	if not (verb in ["seize", "patrol", "shout", "outcry"]):
		_walk(w, e, b, def, 1.0 if verb == "" else 0.6)
	_nudge(w, e)


## Cambio di fase: la Voce torna sempre; in fase 3 spariscono anche i cerchi.
static func fall(w: World, e: Enemy, b: BossState, _def: Dictionary) -> void:
	open_book(w, e, b, false)
	b.rows = []
	b.lamp = {}
	b.pick = -1
	b.mute = 0
	b.heard = -1
	if b.phase == 3 or e.dead:
		for s in _circles(w, b):
			s.until = w.tick
		b.circles = []


# ─── Il silenzio ────────────────────────────────────────────────────────

## I suoi cerchi ancora in sala, accesi o in arrivo.
static func _circles(w: World, b: BossState) -> Array:
	b.circles = b.circles.filter(func(s): return w.tick < s.until)
	return b.circles


static func _cycle(b: BossState, def: Dictionary) -> int:
	return maxi(0, b.slot - 1) / int(def.phases[b.phase - 1].cycle.size())


## Entrato in un suo cerchio: resta senza parole, l'attacco si interrompe e il cerchio si consuma.
static func _hush_himself(w: World, e: Enemy, b: BossState, def: Dictionary) -> bool:
	if b.phase >= 3 or b.heard == _cycle(b, def):
		return false
	for s in _circles(w, b):
		if not w.silence_on(s) or MathX.hypot(e.x - s.x, e.y - s.y) >= s.r - 4:
			continue
		b.heard = _cycle(b, def)
		b.mute = int(def.hall.mute)
		b.spent = b.mute
		b.attack = ""
		b.next = 20
		b.lamp = {}
		b.pick = -1
		s.until = mini(s.until, w.tick + b.mute)
		w.emit({"type": "librarianMute", "x": e.x, "y": e.y})
		return true
	return false


## Un cerchio attorno a (x, y), spostato quanto basta perché lui resti fuori: dentro ci deve entrare con i suoi passi.
static func _circle(w: World, e: Enemy, b: BossState, def: Dictionary, x: float, y: float, A: Dictionary) -> void:
	var r := float(A.radius)
	var from := atan2(y - e.y, x - e.x)
	var cx := x
	var cy := y
	if MathX.hypot(x - e.x, y - e.y) < r + 10:
		var best := -1.0
		for i in 17:
			var a := from + ((i + 1) / 2) * (1 if i % 2 == 0 else -1) * PI / 8
			var qx := MathX.clampf64(e.x + cos(a) * (r + 12), w.ax0 + 14, w.ax1 - 14)
			var qy := MathX.clampf64(e.y + sin(a) * (r + 12), w.ay0 + 32, w.ay1 - 14)
			var d := MathX.hypot(qx - e.x, qy - e.y)
			if d > best + 0.5:
				best = d
				cx = qx
				cy = qy
			if best >= r + 8:
				break
	var list := _circles(w, b)
	while list.size() >= int(def.hall.circles):
		list.pop_front().until = w.tick
	var s := {"x": cx, "y": cy, "r": r, "period": 0, "offset": 0, "from": w.tick + int(A.windup) - b.at + 1, "until": w.tick + int(A.windup) + int(A.duration)}
	w.silences.append(s)
	b.circles.append(s)


# ─── Il libro ───────────────────────────────────────────────────────────

## La Voce che può prendere: la più vicina a lui fra quelle in scena (-1 nessuna).
static func _choose(w: World, e: Enemy) -> int:
	var best := -1
	var bd := INF
	for i in w.voices.size():
		var v: Voice = w.voices[i]
		if not v.active or v.stolen_by:
			continue
		var d := MathX.hypot(v.x - e.x, v.y - e.y)
		if d < bd:
			bd = d
			best = i
	return best


## Il banco dove finisce il libro: il più vicino a te fra quelli ad almeno `far` px.
static func desk_for(w: World, def: Dictionary) -> int:
	var best := -1
	var bd := INF
	for i in def.hall.desks.size():
		var d := MathX.hypot(def.hall.desks[i][0] - w.player.x, def.hall.desks[i][1] - w.player.y)
		if d >= float(def.hall.book.far) and d < bd:
			bd = d
			best = i
	return maxi(0, best)


static func _put_book(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	b.desk = desk_for(w, def)
	var at: Array = def.hall.desks[b.desk]
	var seen: bool = w.seen_enemies.has(BOOK_ID)
	var k := EnemySys.create(w, def.hall.book.enemy, float(at[0]), float(at[1]), 0, e.id)
	if not seen:
		w.seen_enemies.erase(BOOK_ID)  # Non è un nemico del codex.
	k.hp = BOOK_HP
	k.max_hp = BOOK_HP
	k.hurt_w = 20.0  # Largo come il banco: si colpisce da ogni lato.
	k.hurt_up = 8.0
	w.enemies.append(k)
	b.book = k
	b.book_at = w.tick
	b.book_hits = 0
	b.book_hp = BOOK_HP
	b.book_last = -99
	b.taken = b.pick
	if b.pick >= 0 and b.pick < w.voices.size():
		w.voices[b.pick].stolen_by = k.id
	w.emit({"type": "seize", "x": e.x, "y": e.y, "tx": k.x, "ty": k.y, "voice": b.pick})


static func _update_book(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var k: Enemy = b.book
	if k == null:
		return
	var at: Array = def.hall.desks[b.desk]
	k.x = float(at[0])
	k.y = float(at[1])
	k.px = k.x
	k.py = k.y
	k.vx = 0.0
	k.vy = 0.0
	# Conta i colpi, non i danni; sanguinamento e simili non contano (non fanno lampeggiare).
	if k.hp < b.book_hp:
		if k.flash >= T.flash_ticks - 1 and w.tick - b.book_last >= BOOK_GAP:
			b.book_hits += 1
			b.book_last = w.tick
			w.emit({"type": "bookHit", "x": k.x, "y": k.y, "n": b.book_hits})
		b.book_hp = k.hp
	if k.dead or b.book_hits >= int(def.hall.book.hits):
		open_book(w, e, b, true)
		Combat.hit_enemy(w, e, {"amount": e.max_hp * float(def.hall.book.bite), "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 4, "heavy": true, "combo": 0, "kind": "wave", "depth": 1})
	elif w.tick - b.book_at >= int(def.hall.book.hold):
		open_book(w, e, b, false)


## Un colpo tuo sopra il banco del libro: passa, altrimenti l'Arpa non lo romperebbe mai.
static func over_desk(w: World, pr: Projectile) -> bool:
	var b: BossState = w.boss.boss if w.boss != null else null
	return b != null and b.book != null and absf(pr.x - b.book.x) < 28 and absf(pr.y - b.book.y) < 16


## Il libro si apre: la Voce (o il sigillo) esce. `broken` se l'hai rotto tu.
static func open_book(w: World, _e: Enemy, b: BossState, broken: bool) -> void:
	var k: Enemy = b.book
	if k == null:
		return
	b.book = null
	k.dead = true
	for v: Voice in w.voices:
		if v.stolen_by == k.id:
			v.stolen_by = 0
	w.emit({"type": "bookOpen", "x": k.x, "y": k.y, "voice": b.taken, "broken": broken, "desk": b.desk})
	b.taken = -1


## Senza Voci da prendere, il libro chiude un sigillo: finché è intero i colpi gli fanno la metà.
static func sealed(b: BossState) -> bool:
	return b.book != null and b.taken < 0


# ─── Le righe di parole ─────────────────────────────────────────────────

## Una riga annunciata: due spazi, il primo sempre alla tua portata; la stessa ripassa `echo` tick dopo.
static func _announce(w: World, b: BossState, A: Dictionary) -> void:
	var g := float(A.gap)
	var lo: float = w.ax0 + g / 2 + 6
	var hi: float = w.ax1 - g / 2 - 6
	var near := float(A.near)
	var from := b.gap_y
	var x: float = w.rng.combat.range_f(maxf(lo, minf(from - near, hi)), minf(hi, maxf(from + near, lo)))
	# L'altro spazio, lontano: dalla parte dove c'è più posto.
	var y: float = w.rng.combat.range_f(x + 130, hi) if hi - x > x - lo else w.rng.combat.range_f(lo, x - 130)
	b.gap_y = x
	b.rows.append({"gaps": [x, y], "gap": g, "t0": w.tick, "at": w.tick + int(A.windup), "echo": int(A.echo), "speed": float(A.speed), "damage": float(A.damage), "spacing": float(A.spacing), "sent": 0})


static func _update_rows(w: World, b: BossState) -> void:
	for q in b.rows:
		for i in 2:
			if q.sent != i or w.tick < int(q.at) + i * int(q.echo):
				continue
			q.sent = i + 1
			var x := w.ax0 + 14
			while x < w.ax1 - 8:
				if q.gaps.all(func(o): return absf(x - o) >= q.gap / 2 + 3):
					var pr := Combat.add_shot(w, {"x": x, "y": w.ay0 + 28, "vx": 0.0, "vy": q.speed, "damage": q.damage, "life": 600, "r": 5.0, "look": "parola" if i == 0 else "parola2"})
					pr.high = true
				x += q.spacing
			w.emit({"type": "shoutRow", "x": SimConst.CENTER_X, "y": w.ay0 + 28, "echo": i == 1})
	b.rows = b.rows.filter(func(q): return w.tick < int(q.at) + int(q.echo) + 170)


# ─── La lampada ─────────────────────────────────────────────────────────

## Quanto manca, in radianti, perché il cono tocchi il punto: <= 0 è dentro.
static func _off_light(lamp: Dictionary, e: Enemy, x: float, y: float, r: float) -> float:
	var m := maxf(1.0, MathX.hypot(x - e.x, y - e.y))
	return absf(MathX.ang_diff(atan2(y - e.y, x - e.x), lamp.ang)) - float(lamp.half) - asin(minf(1.0, r / m))


# ─── Verbi ──────────────────────────────────────────────────────────────

## Un tick del verbo in corso: finito?
static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var p := w.player
	var windup := int(A.windup)
	e.state = "windup" if t <= windup else "act"
	match A.verb:
		"shush":
			if t == 1:
				_circle(w, e, b, def, p.x, p.y, A)
				if int(A.get("count", 1)) > 1:
					if b.book != null:
						_circle(w, e, b, def, b.book.x, b.book.y, A)
					else:
						# Il secondo a caso, lontano dal primo e da lui.
						for i in 12:
							var x: float = w.rng.combat.range_f(w.ax0 + 40, w.ax1 - 40)
							var y: float = w.rng.combat.range_f(w.ay0 + 60, w.ay1 - 40)
							if i == 11 or (MathX.hypot(x - p.x, y - p.y) > float(A.radius) * 2 and MathX.hypot(x - e.x, y - e.y) > float(A.radius) + 10):
								_circle(w, e, b, def, x, y, A)
								break
				w.emit({"type": "shush", "x": e.x, "y": e.y})
			return t >= windup + 20
		"recall_cards":
			if t < windup - 8:
				b.angle = atan2(p.y - e.y, p.x - e.x)
			var k := t - windup - 1
			if k >= 0 and BossSys._hits(k, int(A.gap), int(A.rows)):
				var n := int(A.cards)
				var step := float(A.spread) / (n - 1)
				var odd := step / 2 if (k / int(A.gap)) % 2 == 1 else 0.0
				for i in n:
					BossSys._shoot(w, e.x, e.y, b.angle - float(A.spread) / 2 + step * i + odd, float(A.speed), float(A.damage), "scheda")
				w.emit({"type": "cardThrow", "x": e.x, "y": e.y})
			return k >= (int(A.rows) - 1) * int(A.gap) + 24
		"drawers":
			var alive := w.enemies.filter(func(o): return o.parent_id == e.id and o.def.id != BOOK_ID and not o.dead).size() + w.spawns.filter(func(s): return s.parentId == e.id).size()
			var free := mini(int(A.count), int(A.max) - alive)
			if t == 1:
				b.opened = []
				# I cassetti più lontani da te, sparsi lungo la parete.
				var slots: Array = def.hall.drawers.duplicate()
				slots.sort_custom(func(a, c): return absf(a - p.x) > absf(c - p.x))
				for i in maxi(0, free):
					b.opened.append(slots[i * 2])
			if t == windup:
				for x in b.opened:
					w.spawns.append({"def": GameData.ENEMIES[def.summons[0]], "x": float(x), "y": w.ay0 + 34, "t": 20, "depth": w.depth, "parentId": e.id, "elite": null, "hpMul": 0.7})
				if not b.opened.is_empty():
					w.emit({"type": "summon", "x": e.x, "y": e.y})
			if t >= windup + 20:
				b.spent = int(A.window)
				return true
		"seize":
			if b.book != null:
				return true
			if t == 1:
				b.pick = _choose(w, e)
			elif b.pick >= 0 and (b.pick >= w.voices.size() or not w.voices[b.pick].active or w.voices[b.pick].stolen_by):
				b.pick = _choose(w, e)
			if t == windup:
				_put_book(w, e, b, def)
				b.pick = -1
			return t >= windup + 24
		"patrol":
			var sweep := deg_to_rad(float(A.sweep))
			var half := deg_to_rad(float(A.cone)) / 2
			if t == 1:
				b.side = 1 if w.rng.combat.chance(0.5) else -1
				b.hit = false
				var from := atan2(p.y - e.y, p.x - e.x) - b.side * sweep / 2
				b.lamp = {"from": from, "to": from + b.side * sweep, "ang": from, "half": half, "on": false}
			var k := t - windup
			if k > 0:
				b.lamp.on = true
				b.lamp.ang = lerpf(b.lamp.from, b.lamp.to, minf(1.0, k / float(A.duration)))
				if not b.hit and _off_light(b.lamp, e, p.x, p.y, SimConst.PLAYER_R - 2) <= 0 and not shaded(def, e.x, e.y, p.x, p.y):
					var a: float = b.lamp.ang + b.side * PI / 2
					b.hit = Combat.hurt_player(w, float(A.damage), cos(a), sin(a), e) != 0
			if k >= int(A.duration):
				b.lamp = {}
				b.spent = int(A.window)
				return true
		"shout":
			if t == 1:
				b.gap_y = p.x
			if BossSys._hits(t - 1, int(A.every), int(A.count)):
				_announce(w, b, A)
			return t >= windup + (int(A.count) - 1) * int(A.every) + int(A.echo) + int(A.rest)
		"outcry":
			var k := t - windup - 1
			var flip := int(A.flip)
			if k >= 0 and k < int(A.duration) and k % int(A.every) == 0:
				if k % flip <= flip - int(A.hole):
					for i in int(A.arms):
						BossSys._shoot(w, e.x, e.y, b.angle + i * TAU / int(A.arms), float(A.speed), float(A.damage), "voce")
				b.angle += float(A.step) * (-1.0 if (k / flip) % 2 == 1 else 1.0)
			if k >= 0 and BossSys._hits(k, flip, int(A.duration) / flip):
				w.emit({"type": "outcry", "x": e.x, "y": e.y, "i": k / flip})
			if k >= int(A.duration) + 10:
				b.spent = int(A.window)
				return true
	return false
