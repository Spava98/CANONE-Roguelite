class_name Silenzio
## Il Silenzio (docs/plan/boss-redesign.md §24): un coro immobile e una sola linea, la nota tenuta. La linea ha un varco che
## scorre: passarci basta per salvarsi, ma se nel varco c'è anche la tua orma (dov'eri quando ti ripete la prima Voce) è una
## risposta, e tre risposte spezzano la nota. Chiamato da boss_sys.gd e world.gd per chi ha `heldNote` nei dati; lo stato sta in
## BossState. Le linee contano solo i propri tick: durante una Fermata, o nel Punto coronato, restano sospese e non feriscono.

const ROOM := "boss_silenzio"
## Fin dove si cammina: da qui in su c'è il coro. E dove sta il coro per i colpi.
const TOP := 92.0
const CHOIR_Y := 80.0
const HALF := 4.0
const REACH := HALF + SimConst.PLAYER_R
const ANSWERS := 3
## Corona: raggio di partenza e raggio in cui si spegne.
const CROWN_R := 130.0
const CROWN_END := 2.0
## Attorno al centro dell'anello non c'è varco: per uscire bisogna andargli incontro.
const CROWN_CORE := 14.0
## Riga corta: mezza lunghezza (in verticale meno, se no non ci si gira attorno), da quanto lontano nasce e quanta strada fa. Risposta: entro quanto da un suo capo.
const SHORT_HALF := 90.0
const SHORT_TALL := 46.0
const SHORT_FROM := 150.0
const SHORT_WAY := 300.0
const SHORT_NEAR := 60.0
## Ombra: colpi per liberarla (e ogni quanti tick ne vale uno), righe: ogni quanto, avviso, lunghezza, mezza larghezza, durata.
const SHADE_HITS := 3
const SHADE_GAP := 8
const SHADE_HP := 100000.0
const RAY_EVERY := 45
const RAY_WARN := 30
const RAY_LONG := 150.0
const RAY_HALF := 6.0
const RAY_ON := 6
## Quattro ricordi: canne del Canneto (quante, mezza larghezza, durata), cerchio muto, rintocco.
const REEDS := 5
const REED_HALF := 9.0
const REED_ON := 8
const MUTE_R := 48.0
const MUTE_FOR := 120
const SWELL_AT := Vector2(240, 172)
const SWELL_SPEED := 110.0
## Punto coronato: a che distanza dalla linea si ferma tutto.
const PAUSE_AT := 44.0


## Qui il pavimento comincia sotto il coro (World.choir, letto da Combat.collide_arena).
static func standing(w: World) -> bool:
	return w.choir


## La tua orma: dov'eri quando ti ripete la prima Voce, anche se Voci non ne hai.
static func print_at(w: World) -> Vector2:
	var f := w.rec.at(w.tick - EchoSys.voice_delay(0, w.stats.echoDelayBeats))
	return Vector2.INF if f == null else Vector2(f.x, f.y)


# ─── La linea ───────────────────────────────────────────────────────────

static func _tri(u: float, length: float) -> float:
	u = fposmod(u, 2 * length)
	return u if u < length else 2 * length - u


## Una passata. `far` = parte dal lato più lontano da te; se no dal lato `side` (0 alto o sinistra, 1 l'altro).
static func bar(w: World, A: Dictionary, side: int, damage: float) -> Dictionary:
	var vert: bool = A.get("vert", false)
	var at := Vector2(w.player.x, w.player.y)
	var across := at.x if vert else at.y
	var along := at.y if vert else at.x
	var a0 := w.ax0 if vert else TOP
	var a1 := w.ax1 if vert else w.ay1
	var l0 := TOP if vert else w.ax0
	var l1 := w.ay1 if vert else w.ax1
	if side < 0:
		side = 1 if across - a0 < a1 - across else 0
	var v := float(A.speed) / 60.0
	var L := {
		"kind": "bar", "vert": vert, "side": side, "s": 1.0 if side == 0 else -1.0, "from": a0 if side == 0 else a1, "v": v,
		"way": a1 - a0, "n": -int(A.warn), "warn": int(A.warn), "gap": float(A.get("gap", 0)), "lo": l0, "hi": l1, "slide": float(A.get("slide", 0)) / 60.0,
		"u": 0.0, "amp": float(A.get("amp", 0)), "damage": damage, "hit": false, "judged": false, "short": A.get("short", false),
	}
	if L.short:
		L.from = clampf(across - L.s * SHORT_FROM, a0, a1)
		L.way = minf(SHORT_WAY, absf((a1 if side == 0 else a0) - L.from))
		L.mid = along
		L.half = SHORT_TALL if vert else SHORT_HALF
		return L
	var room: float = l1 - l0 - L.gap
	var meet: float = absf(across - L.from) / v
	var goal: float
	if A.get("anywhere", false):
		goal = w.rng.combat.range_f(0, room)
	else:
		# Il varco nasce dove si arriva a piedi: più tempo c'è, più può essere lontano.
		var reach: float = clampf((meet + int(A.warn) - 20) * T.player_speed / 60.0 + L.gap / 2 - 10, 30, 110)
		var off: float = w.rng.combat.range_f(20, reach) * (1.0 if w.rng.combat.chance(0.5) else -1.0)
		goal = along + off - l0 - L.gap / 2
		if goal < 0 or goal > room:
			goal = along - off - l0 - L.gap / 2
		goal = clampf(goal, 0, room)
	L.u = (goal if w.rng.combat.chance(0.5) else 2 * room - goal) - L.slide * meet
	return L


## Il centro del varco quando la linea ha contato `n` tick.
static func gap_at(L: Dictionary, n: int) -> float:
	return L.lo + L.gap / 2 + _tri(L.u + L.slide * maxi(0, n), L.hi - L.lo - L.gap)


## Dov'è la linea all'altezza `along`.
static func bar_at(L: Dictionary, n: int, along: float) -> float:
	return L.from + L.s * L.v * maxi(0, n) + (L.amp * sin(along / 36.0 + n / 14.0) if L.amp > 0 else 0.0)


## Un anello che si stringe attorno al punto `c`, con un varco che gira.
static func crown(w: World, A: Dictionary, damage: float, toward := Vector2.INF) -> Dictionary:
	var c := Vector2(clampf(w.player.x, 120, 360), clampf(w.player.y, 150, 200))
	var a: float = w.rng.combat.range_f(0, TAU) if toward == Vector2.INF else (toward - c).angle()
	return {
		"kind": "crown", "c": c, "r0": CROWN_R, "v": float(A.shrink) / 60.0, "n": -int(A.warn), "warn": int(A.warn), "a": a, "gap": float(A.hole),
		"turn": float(A.turn) / 60.0 * (1.0 if w.rng.combat.chance(0.5) else -1.0), "damage": damage, "hit": false, "judged": false,
	}


static func crown_r(L: Dictionary, n: int) -> float:
	return L.r0 + L.v * maxi(0, n) if L.kind == "swell" else L.r0 - L.v * maxi(0, n)


## [quanto manca perché la linea arrivi in `at` (negativo = già passata), quanto si è lontani dal centro del varco, mezzo varco].
static func off(L: Dictionary, at: Vector2, n: int) -> Array:
	match L.kind:
		"bar":
			var across: float = at.x if L.vert else at.y
			var along: float = at.y if L.vert else at.x
			var d: float = (across - bar_at(L, n, along)) * L.s
			if L.short:
				# Senza varco: si passa di fianco. Il `mezzo varco` è lo spazio accanto ai capi.
				var side: float = absf(along - L.mid) - L.half
				return [d, 0.0 if side > SimConst.PLAYER_R else 9999.0, 8.0]
			return [d, absf(along - gap_at(L, n)), L.gap / 2]
		"crown":
			var r: float = at.distance_to(L.c)
			if r < CROWN_CORE:
				return [crown_r(L, n) - r, 9999.0, 8.0]
			return [crown_r(L, n) - r, absf(wrapf((at - L.c).angle() - L.a - L.turn * maxi(0, n), -PI, PI)) * maxf(r, 1), maxf(8, L.gap * r / 2)]
		"swell":
			return [at.distance_to(L.c) - crown_r(L, n), 9999.0, 8.0]
	return [9999.0, 9999.0, 8.0]


static func over(L: Dictionary) -> bool:
	match L.kind:
		"bar": return L.n * L.v >= L.way
		"crown": return crown_r(L, L.n) <= CROWN_END
		"swell": return crown_r(L, L.n) > 300
	return L.n >= REED_ON


## Ferisce in questo punto al suo tick `n`?
static func hits(L: Dictionary, at: Vector2, n: int) -> bool:
	if n < 0:
		return false
	if L.kind == "reeds":
		return n < REED_ON and L.xs.any(func(x): return absf(at.x - x) < REED_HALF + SimConst.PLAYER_R)
	var o := off(L, at, n)
	return absf(o[0]) < REACH and o[1] > o[2] - 4


## Avanza le linee, ferisce, e conta le risposte.
static func _advance(w: World, e: Enemy, b: BossState) -> void:
	if b.halt > 0:
		b.halt -= 1
		if b.halt == 0:
			w.emit({"type": "pauseOff", "x": e.x, "y": e.y})
		return
	var p := w.player
	var at := Vector2(p.x, p.y)
	for L in b.lines:
		if L.n >= 0 and L.get("holds", 0) > 0 and off(L, at, L.n)[0] < PAUSE_AT:
			# Il Punto coronato: si ferma tutto, un istante prima.
			b.halt = int(L.holds)
			L.holds = 0
			w.emit({"type": "pauseOn", "x": SimConst.CENTER_X, "y": SimConst.CENTER_Y})
			return
	for L in b.lines:
		L.n += 1
		if L.n == 0:
			w.emit({"type": "noteStart", "x": at.x, "y": at.y, "kind": L.kind})
		if L.n < 0:
			continue
		if not L.hit and p.state != "dash" and hits(L, at, L.n):
			var push := Vector2(L.s, 0) if L.kind == "bar" and L.vert else Vector2(0, L.s) if L.kind == "bar" else Vector2.ZERO
			if Combat.hurt_player(w, L.damage, push.x, push.y, e) == 1:
				L.hit = true
		if not L.judged and L.kind in ["bar", "crown"]:
			var o := off(L, at, L.n)
			if o[0] <= 0:
				L.judged = true
				if not L.hit and p.state != "dash" and _answered(w, L, at, o):
					b.answers += 1
					w.emit({"type": "noteAnswer", "x": at.x, "y": at.y, "n": b.answers})
	for L in b.lines:
		if over(L) and L.kind == "bar":
			b.rest = {"vert": L.vert, "side": 1 - int(L.side)}
	b.lines = b.lines.filter(func(L): return not over(L))
	if b.answers >= ANSWERS:
		_break(w, e, b)


## Tu e la tua orma nel varco. Con la Riga corta: tutti e due accanto allo stesso capo.
static func _answered(w: World, L: Dictionary, at: Vector2, o: Array) -> bool:
	var was := print_at(w)
	if was == Vector2.INF or o[1] > o[2]:
		return false
	if L.get("short", false):
		var q: float = (at.y if L.vert else at.x) - L.mid
		var r: float = (was.y if L.vert else was.x) - L.mid
		return absf(q) < L.half + SHORT_NEAR and absf(r) < L.half + SHORT_NEAR and absf(r) > L.half and signf(q) == signf(r)
	var z := off(L, was, L.n)
	return z[1] <= z[2]


## Tre risposte: la nota si spezza.
static func _break(w: World, e: Enemy, b: BossState) -> void:
	_quiet(w, b)
	b.answers = 0
	b.attack = ""
	b.next = 30
	b.spent = int(b.def().broken)
	b.outcome = "spezzata"
	e.state = "recover"
	w.emit({"type": "noteBreak", "x": w.player.x, "y": w.player.y})


# ─── L'Ombra ────────────────────────────────────────────────────────────

## La prima Voce (o nessuna, col Solista) rifà i tuoi gesti contro di te: una riga verso di te per ogni tuo attacco di allora.
static func _raise(w: World, e: Enemy, b: BossState, A: Dictionary, damage: float) -> void:
	var at := print_at(w)
	if at == Vector2.INF:
		at = Vector2(w.player.x, w.player.y)
	var k := EnemySys.create(w, b.def().shade, at.x, at.y, 0, e.id)
	k.hp = SHADE_HP
	k.max_hp = SHADE_HP
	w.enemies.append(k)
	# Con una Voce sola dura la metà: le Voci non tacciono mai tutte per più di quattro battute.
	b.shade = {"foe": k, "left": int(A.alone if w.voices.size() == 1 else A.lasts), "hits": 0, "hp": SHADE_HP, "last": -99, "ray": -99, "on": false, "damage": damage, "t": 0}
	w.emit({"type": "shadeRise", "x": at.x, "y": at.y})


static func _drop_shade(w: World, b: BossState, freed: bool) -> void:
	var k: Enemy = b.shade.foe
	k.dead = true
	b.shade = {}
	b.rays = []
	if not w.voices.is_empty():
		w.voices[0].faded = w.tick
	w.emit({"type": "shadeFree" if freed else "shadeGone", "x": k.x, "y": k.y})


static func _step_shade(w: World, b: BossState) -> void:
	var s := b.shade
	var k: Enemy = s.foe
	s.left -= 1
	s.t += 1
	if k.hp < s.hp and k.flash >= T.flash_ticks - 1 and w.tick - s.last >= SHADE_GAP:
		s.hits += 1
		s.last = w.tick
		w.emit({"type": "shadeHit", "x": k.x, "y": k.y, "n": s.hits})
	s.hp = k.hp
	if k.dead or s.hits >= SHADE_HITS or s.left <= 0:
		_drop_shade(w, b, k.dead or s.hits >= SHADE_HITS)
		return
	if not w.voices.is_empty():
		w.voices[0].faded = w.tick + 2
	var f := w.rec.at(w.tick - EchoSys.voice_delay(0, w.stats.echoDelayBeats))
	if f == null:
		return
	k.x = f.x
	k.y = f.y
	k.vx = 0
	k.vy = 0
	var acts := false
	if f.has_start:
		# Il raggio del Metronomo resta acceso finché non lo chiudi.
		s.on = f.start.kind == "beamOn"
		acts = EchoSys.ACTING.has(f.start.kind)
	if (acts or s.on) and s.t - s.ray >= RAY_EVERY and s.left > RAY_WARN + RAY_ON:
		s.ray = s.t
		var d := Vector2(w.player.x - f.x, w.player.y - f.y)
		d = d.normalized() if d.length() > 1 else Vector2(f.aim_x, f.aim_y).normalized()
		if d == Vector2.ZERO:
			d = Vector2.UP
		b.rays.append({"at": Vector2(f.x, f.y), "dir": d, "n": -RAY_WARN, "damage": s.damage, "hit": false})
		w.emit({"type": "shadeAim", "x": f.x, "y": f.y})


static func ray_hits(r: Dictionary, at: Vector2, more := 0.0) -> bool:
	return Geometry2D.get_closest_point_to_segment(at, r.at, r.at + r.dir * RAY_LONG).distance_to(at) < RAY_HALF + SimConst.PLAYER_R + more


static func _step_rays(w: World, e: Enemy, b: BossState) -> void:
	for r in b.rays:
		r.n += 1
		if r.n == 0:
			w.emit({"type": "shadeRay", "x": r.at.x, "y": r.at.y})
		if r.n >= 0 and not r.hit and ray_hits(r, Vector2(w.player.x, w.player.y)):
			r.hit = Combat.hurt_player(w, r.damage, r.dir.x, r.dir.y, e) == 1
	b.rays = b.rays.filter(func(r): return r.n < RAY_ON)


# ─── Chiamate da boss_sys.gd e world.gd ─────────────────────────────────

static func _quiet(w: World, b: BossState) -> void:
	b.lines = []
	b.rays = []
	b.halt = 0
	w.silences = w.silences.filter(func(s): return not s.has("choir"))
	if not b.shade.is_empty():
		_drop_shade(w, b, false)


## Cambio di fase o fine: non resta niente che ferisce.
static func fall(w: World, b: BossState) -> void:
	_quiet(w, b)
	b.answers = 0
	b.outcome = ""


static func update(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	# Tutto il coro è lui: il suo centro è la figura che hai davanti, e la zona dei colpi copre la fila intera (HurtBox).
	e.x = clampf(w.player.x, w.ax0 + 14, w.ax1 - 14)
	e.y = CHOIR_Y
	e.vx = 0
	e.vy = 0
	if b.transition > 0:
		if b.phase == 2 and b.transition > int(def.phases[1].transition) - T.beat_ticks * 2:
			# Nessuna eco: per due battute tacciono tutte.
			for v in w.voices:
				v.faded = w.tick + 2
		return
	_advance(w, e, b)
	if not b.shade.is_empty():
		_step_shade(w, b)
	_step_rays(w, e, b)
	if b.spent <= 0 and b.attack == "":
		b.outcome = ""


static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var damage := MathX.jround(float(A.get("damage", 0)) * float(def.get("damageMul", 1.0)))
	e.state = "act" if b.lines.any(func(L): return L.n >= 0) else "windup"
	match A.verb:
		"drone", "bend":
			if not b.lines.is_empty():
				return false
			if b.rep >= int(A.count):
				return true
			var side: int = -1 if b.rep == 0 else int(b.rest.side) if b.rest.vert == A.get("vert", false) else -1
			var B := A
			if A.get("short", false):
				# Tre lati diversi: di fianco, dall'altro fianco, e dall'alto o dal basso.
				B = A.duplicate()
				B.vert = b.rep < 2
				side = -1 if b.rep != 1 else 1 - b.tile
			b.lines = [bar(w, B, side, damage)]
			b.tile = b.lines[0].side
			b.rep += 1
			w.emit({"type": "noteWarn", "x": e.x, "y": e.y, "kind": "bar"})
		"crown":
			if not b.lines.is_empty():
				return false
			if b.rep >= int(A.count):
				return true
			b.lines = [crown(w, A, damage)]
			b.rep += 1
			w.emit({"type": "noteWarn", "x": e.x, "y": e.y, "kind": "crown"})
		"fermata":
			if not b.lines.is_empty():
				return false
			if b.rep >= int(A.count):
				return true
			var L := bar(w, A, -1, damage)
			L.holds = int(A.hold)
			b.lines = [L]
			if b.rep > 0:
				# La seconda volta c'è anche la Corona: il suo varco guarda verso quello della linea.
				b.lines.append(crown(w, A, damage, Vector2(gap_at(L, 60), w.player.y)))
			b.rep += 1
			w.emit({"type": "noteWarn", "x": e.x, "y": e.y, "kind": "fermata"})
		"shade":
			if t == int(A.windup):
				_raise(w, e, b, A, damage)
			return t > int(A.windup) and b.shade.is_empty() and b.rays.is_empty()
		"memories":
			return _memories(w, e, b, A, t, damage)
		"breathe":
			if t < int(A.windup):
				return false
			b.outcome = "respiro"
			w.emit({"type": "breath", "x": e.x, "y": e.y})
			return true
	return false


## La linea prende la forma dei quattro livelli, nell'ordine in cui li hai attraversati.
static func _memories(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var every := int(A.every)
	var k := (t - 1) / every
	if (t - 1) % every == 0 and k < 4:
		var warn := int(A.warn)
		var at := Vector2(w.player.x, w.player.y)
		match k:
			0:
				b.lines.append(bar(w, A, -1, damage))
			1:
				# Una canna è su di te, le altre a passo uguale.
				var step := (w.ax1 - w.ax0) / REEDS
				var x0 := w.ax0 + fposmod(at.x - w.ax0, step)
				b.lines.append({"kind": "reeds", "xs": range(REEDS).map(func(i): return x0 + i * step), "n": -warn, "warn": warn, "damage": damage, "hit": false, "judged": true})
			2:
				w.silences.append({"x": at.x, "y": at.y, "r": MUTE_R, "period": 0, "offset": 0, "from": w.tick + warn, "until": w.tick + warn + MUTE_FOR, "choir": true})
			3:
				b.lines.append({"kind": "swell", "c": SWELL_AT, "r0": 6.0, "v": SWELL_SPEED / 60.0, "n": -warn, "warn": warn, "damage": damage, "hit": false, "judged": true})
		w.emit({"type": "memory", "x": at.x, "y": at.y, "k": k})
	return k >= 4 and b.lines.is_empty()


# ─── Il bot ─────────────────────────────────────────────────────────────

static func _mine(w: World) -> BossState:
	var e := w.boss
	if e == null or e.dead or e.boss == null or not e.boss.def().has("heldNote") or e.boss.transition > 0:
		return null
	return e.boss


## Dove conviene stare quando la linea arriva, e fra quanti tick arriva.
static func aim(L: Dictionary, at: Vector2) -> Array:
	if L.kind == "bar":
		var across: float = at.x if L.vert else at.y
		var meet := maxi(int(L.n), int(absf(across - L.from) / L.v))
		var q: float = gap_at(L, meet) if not L.short else L.mid + (L.half + 20) * (1 if (at.y if L.vert else at.x) >= L.mid else -1)
		if L.short and (q < L.lo + 6 or q > L.hi - 6):
			q = 2 * L.mid - q
		return [Vector2(at.x, q) if L.vert else Vector2(q, at.y), meet - L.n]
	var meet2 := maxi(int(L.n), int((L.r0 - 46) / L.v))
	return [L.c + Vector2.from_angle(L.a + L.turn * meet2) * 46, meet2 - L.n]


## Dove andare per non essere colpiti (zero = nessun pericolo in vista).
static func away(w: World) -> Vector2:
	var b := _mine(w)
	if b == null:
		return Vector2.ZERO
	var at := Vector2(w.player.x, w.player.y)
	for r in b.rays:
		if r.n < 1 and ray_hits(r, at, 4):
			var side: Vector2 = r.dir.orthogonal()
			return side * (1.0 if (at - r.at).dot(side) >= 0 else -1.0)
	var best := Vector2.ZERO
	var soon := 9999
	for L in b.lines:
		if L.kind == "reeds":
			for x in L.xs:
				if absf(at.x - x) < REED_HALF + SimConst.PLAYER_R + 4 and L.n > -34:
					return Vector2(1 if at.x >= x and x < w.ax1 - 30 else -1, 0)
			continue
		var o := off(L, at, L.n)
		if o[0] < -REACH:
			continue
		if hurry(w):
			return _through(L, at)
		if L.kind == "swell" or L.n < 18 - int(L.warn):
			continue
		var q := aim(L, at)
		if q[1] < soon and at.distance_to(q[0]) > 8:
			soon = q[1]
			best = (q[0] - at).normalized()
	return best


static func _through(L: Dictionary, at: Vector2) -> Vector2:
	if L.kind == "bar":
		return Vector2(-L.s, 0) if L.vert else Vector2(0, -L.s)
	var d: Vector2 = at - L.c
	d = d.normalized() if d.length() > 1 else Vector2.RIGHT
	return -d if L.kind == "swell" else d


static func hurry(w: World) -> bool:
	var b := _mine(w)
	if b == null or b.halt > 0:
		return false
	var at := Vector2(w.player.x, w.player.y)
	for r in b.rays:
		if r.n in range(-5, 1) and ray_hits(r, at):
			return true
	for L in b.lines:
		if L.n < -4:
			continue
		if L.kind == "reeds":
			if L.n < 0 and hits(L, at, 0):
				return true
			continue
		var o := off(L, at, L.n)
		if o[0] > 0 and o[0] < REACH + 8 and o[1] > o[2] - 4:
			return true
	return false
