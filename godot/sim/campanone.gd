class_name Campanone
## Il Campanone (docs/plan/boss-redesign.md §19): ogni rintocco torna, e una campana suona solo se è libera. Dondola dal giogo,
## cade, rotola (e si incastra nelle buche), alla fine suona senza suono. Chiamato da boss_sys.gd e world.gd per chi ha `yoke`
## nei dati; lo stato sta in BossState, gli anelli in w.tolls (EnvSys), il battaglio a terra è un bersaglio in w.enemies.

const PIVOT := Vector2(240, 22)
const HOME := Vector2(240, 122)
const DROP := Vector2(240, 138)
## Pendolo a riposo: corda, ampiezza (radianti), periodo (quattro battute).
const ROPE := 62.0
const SWAY := 0.87
const PERIOD := 120.0
## Il Dondolo: corda allungata, ampiezza.
const LONG := 128.0
const WIDE := 1.3
## Due battute: il ritorno di un rintocco.
const LATE := 60
const SPEED := 100.0
## Le buche della sala: sempre queste.
const PITS := [[112, 92], [368, 92], [112, 200], [368, 200]]
const PIT_R := 22.0
## Cambio 1: quando cade (tick dall'inizio). Cambio 2: quando batte a vuoto.
const CRASH := 156
const STRIKE := 110
## Il battaglio che torna in bocca, e un colpo ogni quanto conta.
const FLY := 16
const TONGUE_GAP := 15
const TONGUE_HP := 1000000.0
## Rotolata: a che distanza dal centro di una buca ci si incastra; raggio minimo della curva.
const CATCH := 12.0
const BEND := 140.0
## Dove torna dopo una rotolata: lontano dai muri, così gli anelli arrivano dappertutto.
const INSIDE := Rect2(140, 84, 200, 106)
## Attacchi che hanno bisogno del battaglio.
const RINGING := ["peal", "clapper", "sevendays", "unheard", "counterpeal"]


# ─── Anelli ─────────────────────────────────────────────────────────────

## Un anello suo. `o`: rev (si chiude dai muri), wait (tick prima di partire), gap e gw (apertura: verso e mezza larghezza), dust (muto).
static func ring(w: World, x: float, y: float, damage: float, o := {}) -> void:
	var far := 0.0
	for c in [[w.ax0, w.ay0], [w.ax1, w.ay0], [w.ax0, w.ay1], [w.ax1, w.ay1]]:
		far = maxf(far, MathX.hypot(c[0] - x, c[1] - y))
	far += 6
	var rev: bool = o.get("rev", false)
	w.tolls.append({
		"x": x, "y": y, "r": far if rev else 6.0, "max": far + 10 if rev else far, "speed": SPEED, "width": 6.0 if rev and not o.get("dust", false) else EnvSys.TOLL.width,
		"damage": damage, "hitPlayer": false, "hitIds": {}, "boss": true, "rev": rev, "wait": int(o.get("wait", 0)), "gap": float(o.get("gap", 0.0)),
		"gw": float(o.get("gw", 0.0)), "dust": o.get("dust", false), "far": far,
	})
	if not rev and int(o.get("wait", 0)) == 0:
		w.emit({"type": "tollDust" if o.get("dust", false) else "toll", "x": x, "y": y})


## Gli anelli sono quasi tutti rientrati: può cominciare un altro gesto.
static func _quiet(w: World) -> bool:
	return not w.tolls.any(func(r): return r.has("boss") and r.r < r.max and not (r.rev and r.wait <= 0 and r.r < 100))


# ─── Posizione ──────────────────────────────────────────────────────────

static func _hang(e: Enemy, b: BossState) -> void:
	e.x = PIVOT.x + b.rope * sin(b.swing)
	e.y = PIVOT.y + b.rope * cos(b.swing)


static func _sway(e: Enemy, b: BossState) -> void:
	if b.attack == "" and b.spent <= 0:
		b.roam += 1
		b.swing = move_toward(b.swing, SWAY * sin(TAU * b.roam / PERIOD), 0.06)
	elif b.spent > 0:
		b.swing *= 0.95
	if b.attack == "" or b.def().attacks[b.attack].verb != "swoop":
		b.rope = move_toward(b.rope, ROPE, 2.0)
	_hang(e, b)


static func _ease(e: Enemy, to: Vector2, k: float) -> void:
	e.x += (to.x - e.x) * k
	e.y += (to.y - e.y) * k


## I due cambi: il giogo si spezza e lei cade al centro; poi si raccoglie e batte a vuoto.
static func _transform(w: World, e: Enemy, b: BossState) -> void:
	var t: int = int(b.def().phases[b.phase - 1].transition) - b.transition
	if b.phase == 2:
		if t < 120:
			b.rope = move_toward(b.rope, ROPE, 3.0)
			b.swing = move_toward(b.swing, lerpf(0.9, 1.35, t / 120.0) * sin(PI * t / 30.0), 0.16)
			_hang(e, b)
			if t % 30 == 15:
				w.emit({"type": "yokeCreak", "x": PIVOT.x, "y": PIVOT.y, "n": t / 30})
		elif t == 120:
			w.emit({"type": "yokeSnap", "x": e.x, "y": e.y})
		elif t <= CRASH:
			_ease(e, DROP, 0.16)
			if t == CRASH:
				e.x = DROP.x
				e.y = DROP.y
				w.emit({"type": "bellFall", "x": e.x, "y": e.y})
	else:
		_ease(e, HOME, 0.08)
		if t == STRIKE:
			w.emit({"type": "unheard", "x": e.x, "y": e.y})


# ─── Il battaglio a terra ───────────────────────────────────────────────

static func mute(b: BossState) -> bool:
	return b.tongue != null or b.fly_at >= 0


static func _drop_tongue(w: World, e: Enemy, b: BossState, A: Dictionary) -> void:
	var x: float = b.tx
	var y: float = b.ty
	for pt in w.pits:
		# Mai dentro una buca: resta sull'orlo.
		var d := MathX.hypot(x - pt.x, y - pt.y)
		if d < pt.r + 9:
			x = pt.x + (x - pt.x) / maxf(d, 0.01) * (pt.r + 9)
			y = pt.y + (y - pt.y) / maxf(d, 0.01) * (pt.r + 9)
	var k := EnemySys.create(w, b.def().tongue, x, y, 0, e.id)
	k.hp = TONGUE_HP
	k.max_hp = TONGUE_HP
	w.enemies.append(k)
	b.tongue = k
	b.tongue_at = w.tick
	b.tongue_hold = int(A.hold)
	b.tongue_hits = 0
	b.tongue_hp = TONGUE_HP
	b.tongue_last = -99
	b.stun = int(A.stun)
	w.emit({"type": "clapperLand", "x": x, "y": y})


## Torna in bocca: rimandato dai colpi, o da solo.
static func _lift_tongue(w: World, b: BossState, sent: bool) -> void:
	var k: Enemy = b.tongue
	b.tongue = null
	k.dead = true
	b.fly_at = w.tick
	b.fly_from = Vector2(k.x, k.y)
	b.sent = sent
	w.emit({"type": "clapperBack", "x": k.x, "y": k.y, "sent": sent})


## Conta i colpi sul battaglio. Anche a mondo fermo (Fermata): da world.gd, perché lì il boss non si aggiorna.
static func count_hits(w: World, b: BossState) -> void:
	var k: Enemy = b.tongue
	if k == null or k.hp >= b.tongue_hp:
		return
	if k.flash >= T.flash_ticks - 1 and w.tick - b.tongue_last >= TONGUE_GAP:
		b.tongue_hits += 1
		b.tongue_last = w.tick
		w.emit({"type": "clapperHit", "x": k.x, "y": k.y, "n": b.tongue_hits})
	b.tongue_hp = k.hp


static func _update_tongue(w: World, e: Enemy, b: BossState) -> void:
	var k: Enemy = b.tongue
	if k != null:
		count_hits(w, b)
		if k.dead or b.tongue_hits >= int(b.def().tongueHits):
			_lift_tongue(w, b, true)
		elif w.tick - b.tongue_at >= b.tongue_hold:
			_lift_tongue(w, b, false)
	elif b.fly_at >= 0 and w.tick - b.fly_at >= FLY:
		b.fly_at = -1
		if b.sent:
			# Suona lei, ma il rintocco è tuo.
			EnvSys.add_toll(w, e.x, e.y, 0, SPEED, true)
			w.tolls[-1].mine = true
			w.tolls[-1].max = 290.0
			b.attack = ""
			b.chain = ""
			b.next = 30
			b.spent = b.stun
			b.outcome = "stordita"
			e.state = "recover"
			w.emit({"type": "bellStunned", "x": e.x, "y": e.y})


# ─── Rotolata ───────────────────────────────────────────────────────────

## Arco di cerchio da (bx, by) che passa per (x, y) e finisce al muro: un punto per pixel.
static func curve(w: World, bx: float, by: float, x: float, y: float, side: int) -> PackedVector2Array:
	var d := maxf(20.0, MathX.hypot(x - bx, y - by))
	var bend := maxf(d * 0.75, BEND)
	var th := atan2(y - by, x - bx) - side * asin(minf(1.0, d / 2 / bend))
	var out := PackedVector2Array()
	var px := bx
	var py := by
	while out.size() < 620:
		out.append(Vector2(px, py))
		px += cos(th)
		py += sin(th)
		th += side / bend
		if out.size() > 12 and (px < w.ax0 + 16 or px > w.ax1 - 16 or py < w.ay0 + 16 or py > w.ay1 - 16):
			break
	return out


static func _cycle(b: BossState) -> int:
	return (b.slot - 1) / int(b.def().phases[b.phase - 1].cycle.size())


## Ritorna true quando ha finito (al muro dopo l'ultima corsa, o incastrata).
static func _tumble(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	if t == 1:
		b.rep = 0
		b.path_at = 0
	var s := t - b.path_at
	if s == 1:
		b.hit = false
		b.side = 1 if w.rng.combat.chance(0.5) else -1
	if s <= int(A.windup) - int(A.lock):
		b.path = curve(w, e.x, e.y, w.player.x, w.player.y, b.side)
		if s == int(A.windup) - int(A.lock):
			w.emit({"type": "rollLock", "x": e.x, "y": e.y})
	e.state = "windup" if s <= int(A.windup) else "act"
	if s <= int(A.windup):
		return false
	var i := mini(int((s - int(A.windup)) * float(A.speed) / 60.0), b.path.size() - 1)
	e.x = b.path[i].x
	e.y = b.path[i].y
	b.path_i = i
	var p := w.player
	if not b.hit and MathX.hypot(p.x - e.x, p.y - e.y) < float(A.half) + SimConst.PLAYER_R * 0.5:
		var dir: Vector2 = b.path[i] - b.path[maxi(0, i - 2)]
		if Combat.hurt_player(w, damage, dir.normalized().x, dir.normalized().y) != 0:
			b.hit = true
	if i > 30 and b.caught != _cycle(b):
		for pt in w.pits:
			if w.tick >= pt.opensAt and MathX.hypot(e.x - pt.x, e.y - pt.y) < CATCH:
				b.caught = _cycle(b)
				b.outcome = "incastrata"
				b.spent = int(A.stuck)
				b.path = PackedVector2Array()
				w.emit({"type": "bellStuck", "x": e.x, "y": e.y})
				return true
	if i < b.path.size() - 1:
		return false
	w.emit({"type": "bellWall", "x": e.x, "y": e.y})
	b.path = PackedVector2Array()
	b.path_at = t
	b.rep += 1
	return b.rep >= int(A.count)


# ─── Chiamate da boss_sys.gd e world.gd ─────────────────────────────────

## Cambio di fase o morte: spariscono anelli, ritorni e battaglio a terra.
static func fall(w: World, b: BossState) -> void:
	w.tolls = w.tolls.filter(func(r): return not r.has("boss"))
	if b.tongue != null:
		b.tongue.dead = true
		b.tongue = null
	b.fly_at = -1
	b.path = PackedVector2Array()
	b.outcome = ""
	if b.phase == 2 and w.pits.is_empty():
		for i in PITS.size():
			w.pits.append({"x": float(PITS[i][0]), "y": float(PITS[i][1]), "r": PIT_R, "opensAt": w.tick + CRASH + 30 * (i + 1)})


## Morta: il peso torna, i pezzi di pavimento ricadono e le buche si chiudono una dopo l'altra.
static func farewell(w: World, b: BossState) -> void:
	fall(w, b)
	for i in w.pits.size():
		w.pits[i].opensAt = mini(int(w.pits[i].opensAt), w.tick)
		w.pits[i].shutsAt = w.tick + 70 + 15 * i


static func update(w: World, e: Enemy, b: BossState, _def: Dictionary) -> void:
	_update_tongue(w, e, b)
	if b.transition > 0:
		_transform(w, e, b)
		return
	if b.attack == "" and b.spent <= 0:
		b.outcome = ""
		var cycle: Array = b.def().phases[b.phase - 1].cycle
		var ahead: String = b.chain if b.chain != "" else cycle[b.slot % cycle.size()]
		if b.next <= 1 and mute(b) and b.def().attacks[ahead].verb in RINGING:
			b.next = 2  # Senza battaglio non suona: aspetta che torni.
	match b.phase:
		1:
			_sway(e, b)
		2:
			if b.attack == "" and b.spent <= 0:
				_ease(e, Vector2(clampf(e.x, INSIDE.position.x, INSIDE.end.x), clampf(e.y, INSIDE.position.y, INSIDE.end.y)), 0.12)
		3:
			_ease(e, HOME, 0.1)


static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var windup := int(A.windup)
	var mul: float = def.get("damageMul", 1.0)
	var damage := MathX.jround(float(A.damage) * mul)
	var late := MathX.jround(float(A.get("late", 0)) * mul)
	var every := int(A.get("every", 1))
	var count := int(A.get("count", 1))
	var gw := float(A.get("gw", 0))
	var turn := float(A.get("turn", 0))
	var p := w.player
	var k := t - windup
	e.state = "windup" if t <= windup else "act"
	if t == 1 and gw > 0:
		# L'apertura comincia dalle tue parti, non proprio davanti a te.
		b.angle = atan2(p.y - e.y, p.x - e.x) + w.rng.combat.range_f(-1.2, 1.2)
	match A.verb:
		"peal":
			if k >= 0 and k % every == 0 and k / every < count:
				var i := k / every
				b.rep = i + 1
				ring(w, e.x, e.y, damage, {"gap": b.angle + i * turn, "gw": gw})
				ring(w, e.x, e.y, late, {"gap": b.angle + i * turn, "gw": gw, "rev": true, "wait": LATE})
			return k > (count - 1) * every + LATE and _quiet(w)
		"clapper":
			if t == 1:
				b.tx = p.x
				b.ty = p.y
				EnvSys.add_hazard(w, "clapper", p.x, p.y, float(A.radius), windup, 6, damage)
			if t == windup:
				_drop_tongue(w, e, b, A)
			return t >= windup + 20
		"swoop":
			if t == 1:
				b.side = 1 if p.x < PIVOT.x else -1
			b.rope = lerpf(ROPE, LONG, smoothstep(0.0, 1.0, minf(1.0, float(t) / windup)))
			if k <= 0:
				b.swing = move_toward(b.swing, b.side * WIDE, 0.05)
			else:
				b.swing = b.side * WIDE * cos(PI * k / every)
				if (k - 1) % every == 0:
					b.hit = false
					w.emit({"type": "bellSwing", "x": e.x, "y": e.y, "n": k / every})
			_hang(e, b)
			if k > 0 and not b.hit and MathX.hypot(p.x - e.x, p.y - e.y) < float(A.half) + SimConst.PLAYER_R * 0.5:
				var dir := signf(sin(PI * k / every)) * -b.side
				if Combat.hurt_player(w, damage, dir, 0.3) != 0:
					b.hit = true
			return k >= every * count
		"tumble":
			return _tumble(w, e, b, A, t, damage)
		"sevendays":
			if k >= 0 and k % every == 0 and k / every < count:
				var i := k / every
				b.rep = i + 1
				ring(w, e.x, e.y, damage, {"gap": b.angle + i * turn, "gw": gw})
				w.emit({"type": "day", "x": e.x, "y": e.y, "n": b.rep})
				if i == count - 1:
					ring(w, e.x, e.y, late, {"gap": b.angle + i * turn, "gw": gw, "rev": true, "wait": LATE})
			if k >= (count - 1) * every + 20:
				b.outcome = "conficcata"
				return true
		"unheard":
			if t == 1:
				for i in count:
					ring(w, e.x, e.y, damage, {"gap": b.angle + i * turn, "gw": gw, "rev": true, "dust": true, "wait": windup + i * every})
			return k > (count - 1) * every and _quiet(w)
		"counterpeal":
			if t == 1:
				for i in count:
					ring(w, e.x, e.y, damage, {"gap": b.angle, "gw": gw, "rev": true, "dust": true, "wait": windup + i * every})
					ring(w, e.x, e.y, damage, {"gap": b.angle + i * turn, "gw": gw, "dust": true, "wait": windup + i * every})
			if k >= (count - 1) * every + 105:
				b.outcome = "ascolto"
				return true
	return false


# ─── Il bot ─────────────────────────────────────────────────────────────

## Da che parte scappare dal Dondolo e dalla Rotolata (zero = nessun pericolo).
static func away(w: World) -> Vector2:
	var e := w.boss
	if e == null or e.dead or e.boss == null or not e.boss.def().has("yoke") or e.boss.attack == "":
		return Vector2.ZERO
	var b: BossState = e.boss
	var A: Dictionary = b.def().attacks[b.attack]
	var at := Vector2(w.player.x, w.player.y)
	if A.verb == "swoop":
		var from := at - PIVOT
		var off := from.length() - LONG
		if absf(off) < float(A.half) + 12 and absf(atan2(from.x, from.y)) < WIDE + 0.25:
			return from.normalized() * (1.0 if off >= 0 or from.length() < 60 else -1.0)
	elif A.verb == "tumble" and not b.path.is_empty() and b.at - b.path_at > 20:
		var near := 1e9
		var out := Vector2.ZERO
		for i in range(b.path_i if b.at - b.path_at > int(A.windup) else 0, b.path.size(), 6):
			var d := at.distance_to(b.path[i])
			if d < near:
				near = d
				out = at - b.path[i]
		if near < float(A.half) + 12:
			return out.normalized() if near > 1 else (b.path[1] - b.path[0]).orthogonal()
	return Vector2.ZERO
