class_name Ventilabro
## Il Ventilabro (docs/plan/boss-redesign.md §11), boss del Canneto: il respiro muove tutto e ciò che entra torna fuori.
## Verbi: inhale (Inspira, e Inspira e restituisce con `recall`), blow (Espira), gusts (Fiato corto), vortex (Vortice),
## valves (Grandine, le valvole restano a terra), apnea. Dati in bosses_gd.json (`air`).
##
## Vento (`b.wind`, px/s lungo il raggio dalla bocca): negativo tira, positivo spinge. Muove il giocatore, le note nemiche e, a
## metà, i colpi del giocatore. Non passa gli ostacoli (`shaded`) e lo scatto lo ignora.
## Restituzione: ciò che entra in bocca esce due battiti dopo dal lato opposto. Le valvole escono con l'espirazione, le note
## dalle otto canne in parete, quelle azzurre (le tue canne accordate) tornano contro di lui.

const NEVER := 1 << 40
## Da qui in dentro la bocca inghiotte.
const GULP := 18.0
const VALVE_R := 6.0
## Ciò che esce dalle canne in parete: il vento non lo tocca e lui non lo riprende.
const RETURNED: Array[String] = ["colonna", "ritorno"]


# ─── Vento ──────────────────────────────────────────────────────────────

## Il punto è nell'ombra del vento: un ostacolo lo copre dalla bocca. `only`: conta solo quell'ostacolo (il riparo dell'Apnea).
static func shaded(w: World, e: Enemy, x: float, y: float, only: Variant = null) -> bool:
	var dx := x - e.x
	var dy := y - e.y
	var m := MathX.hypot(dx, dy)
	if m < 1:
		return false
	for ob in w.obstacles:
		if only != null and not is_same(ob, only):
			continue
		var along: float = ((ob.x - e.x) * dx + (ob.y - e.y) * dy) / m
		var lat: float = absf((ob.x - e.x) * dy - (ob.y - e.y) * dx) / m
		if along > 0 and along < m and lat < ob.r:
			return true
	return false


static func _blow_on(w: World, e: Enemy, b: BossState) -> void:
	if b.wind == 0:
		return
	var p := w.player
	var step := b.wind / 60.0
	if p.state != "dash" and not w.flags.has("immovable") and not shaded(w, e, p.x, p.y):
		var m := maxf(1.0, MathX.hypot(p.x - e.x, p.y - e.y))
		# Tirato, si ferma sulla bocca invece di passarla.
		if b.wind > 0 or m > 12:
			p.x += (p.x - e.x) / m * step
			p.y += (p.y - e.y) / m * step
			Combat.collide_arena(w, p, SimConst.PLAYER_R)
	for pr in w.projectiles:
		if pr.dead or pr.bounce or b.shots.has(pr) or pr.look in RETURNED or shaded(w, e, pr.x, pr.y):
			continue
		var m := maxf(1.0, MathX.hypot(pr.x - e.x, pr.y - e.y))
		var k := step * (0.5 if pr.friendly else 1.0)
		pr.x = MathX.clampf64(pr.x + (pr.x - e.x) / m * k, w.ax0 + pr.r + 0.5, w.ax1 - pr.r - 0.5)
		pr.y = MathX.clampf64(pr.y + (pr.y - e.y) / m * k, w.ay0 + pr.r + 0.5, w.ay1 - pr.r - 0.5)


# ─── Ogni tick ──────────────────────────────────────────────────────────

static func update(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	for o in w.organs:
		if not o.has("called"):
			# Le canne vivono della sua aria: tacciono finché non inspira.
			o.called = true
			o.nextFire = NEVER
			o.win = T.beat_ticks
			o.last = -9999
	_move_valves(w, e, b, def)
	_blow_on(w, e, b)
	_catch_tuned(w, e, b, def)
	_give_back(w, e, b, def)
	if b.rips_at > 0 and w.tick >= b.rips_at:
		_rip(w, b, def)
	if not b.shelter.is_empty():
		_shelter(w, b)


## Le valvole: a terra ferme, trascinate dentro mentre inspira, spinte fuori mentre espira. Feriscono solo in corsa.
static func _move_valves(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var p := w.player
	var kept := []
	for v in b.valves:
		if w.tick < int(v.at):
			kept.append(v)
			continue
		var m := maxf(0.01, MathX.hypot(v.x - e.x, v.y - e.y))
		var want := 0.0
		if b.wind < 0 and b.attack != "" and not b.gusty:
			want = -float(def.air.drag)
		elif b.wind > 0:
			want = float(def.air.drag)
		v.v = MathX.approach(v.v, want, float(def.air.drag) / 30.0)
		if v.v == 0:
			kept.append(v)
			continue
		v.x += (v.x - e.x) / m * v.v / 60.0
		v.y += (v.y - e.y) / m * v.v / 60.0
		if v.v < 0 and MathX.hypot(v.x - e.x, v.y - e.y) < GULP:
			b.eaten.append(PI - atan2(v.y - e.y, v.x - e.x))
			w.emit({"type": "gulp", "x": v.x, "y": v.y, "tuned": false})
			continue
		if v.x < w.ax0 + 3 or v.x > w.ax1 - 3 or v.y < w.ay0 + 3 or v.y > w.ay1 - 3:
			w.emit({"type": "projHit", "x": v.x, "y": v.y, "deflect": false, "reflect": false})
			continue
		for ob in w.obstacles:
			var d := MathX.hypot(v.x - ob.x, v.y - ob.y)
			if d < ob.r + VALVE_R and d > 0:
				v.x = ob.x + (v.x - ob.x) / d * (ob.r + VALVE_R)
				v.y = ob.y + (v.y - ob.y) / d * (ob.r + VALVE_R)
		if absf(v.v) > 40 and MathX.hypot(p.x - v.x, p.y - v.y) < VALVE_R + SimConst.PLAYER_R:
			Combat.hurt_player(w, float(def.air.valve), signf(v.v) * (v.x - e.x) / m, signf(v.v) * (v.y - e.y) / m, e)
		kept.append(v)
	b.valves = kept


## Le note accordate che gli arrivano addosso: le ha inghiottite, torneranno azzurre.
static func _catch_tuned(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var flying := []
	for pr in b.shots:
		if not pr.dead:
			flying.append(pr)
		elif HurtBox.dist(e, pr.x, pr.y) < e.def.radius + 8:
			_owe(w, e, b, def, pr.px - pr.vx * 0.1, pr.py, true)
	b.shots = flying


## La canna in parete da cui uscirà ciò che è entrato arrivando da (x, y): dal lato opposto, tanto più in fuori quanto
## più entrava di traverso. Al massimo tre per lato e sei in tutto.
static func _owe(w: World, e: Enemy, b: BossState, def: Dictionary, x: float, y: float, friendly: bool) -> void:
	var pipes: Array = def.air.pipes
	var half := pipes.size() / 2
	var q := clampf(absf(atan2(x - e.x, maxf(1.0, y - e.y))) / (PI / 2), 0, 0.999)
	var left: bool = x > e.x
	var i := int(q * half)
	var ix := half - 1 - i if left else half + i
	var at := w.tick + int(def.air.beats) * T.beat_ticks
	if not friendly:
		var open := {}
		for r in b.returns:
			if not r.friendly:
				open[r.pipe] = true
		var side := open.keys().filter(func(k): return (k < half) == left)
		if not open.has(ix) and side.size() >= half - 1:
			ix = side[0]
		for r in b.returns:
			if r.pipe == ix and not r.friendly:
				r.n = mini(int(r.n) + 1, int(def.air.column))
				return
	b.returns.append({"pipe": ix, "x": float(pipes[ix]), "t0": w.tick, "at": at, "n": 1, "friendly": friendly, "sent": 0})
	w.emit({"type": "gulp", "x": e.x, "y": e.y, "tuned": friendly})


static func _give_back(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var kept := []
	var y := w.ay0 + 8.0
	for r in b.returns:
		if w.tick < int(r.at):
			kept.append(r)
			continue
		if (w.tick - int(r.at)) % int(def.air.gap) == 0:
			if r.friendly:
				var m := maxf(1.0, MathX.hypot(e.x - r.x, e.y - y))
				var v := float(def.air.tunedSpeed)
				Combat.add_shot(w, {"x": r.x, "y": y, "vx": (e.x - r.x) / m * v, "vy": (e.y - y) / m * v, "damage": e.max_hp * float(def.air.tuned),
					"kind": "wave", "friendly": true, "src": -1, "life": 300, "look": "ritorno"})
			else:
				Combat.add_shot(w, {"x": r.x, "y": y, "vx": 0.0, "vy": float(def.air.fall), "damage": float(def.air.damage), "life": 300, "look": "colonna"})
			w.emit({"type": "organ", "x": r.x, "y": y, "tuned": r.friendly})
			r.sent += 1
		if r.sent < r.n:
			kept.append(r)
	b.returns = kept


# ─── Strappi e riparo ───────────────────────────────────────────────────

## I getti dagli squarci: prima il primo e il terzo, poi il secondo, senza fine. L'avviso copre gli ultimi due battiti di quelli prima.
static func _rip(w: World, b: BossState, def: Dictionary) -> void:
	var R: Dictionary = def.air.rips
	var warn := int(R.warn) * T.beat_ticks
	var on := int(R.on) * T.beat_ticks
	for i in R.y.size():
		if i % 2 == b.rip_n % 2:
			var left: bool = i % 2 == 0
			EnvSys.add_hazard_seg(w, "rip", w.ax0 if left else w.ax1, float(R.y[i]), 0.0 if left else PI, 999.0, float(R.half), warn, on, float(R.damage))
			w.hazards[-1]["rearm"] = 30
	b.rip_n += 1
	b.rips_at = w.tick + on


## Silenzio: i getti si spengono finché non passa l'Apnea.
static func _still(w: World, b: BossState) -> void:
	b.rips_at = 0
	for h in w.hazards:
		if h.kind == "rip":
			h.hit = true
			h.t = maxi(h.t, h.warn + h.act)


static func _add_shelter(w: World, b: BossState, def: Dictionary) -> void:
	var p := w.player
	var S: Dictionary = def.air.shelter
	var near: Array = range(S.at.size())
	near.sort_custom(func(i, j): return MathX.hypot(S.at[i][0] - p.x, S.at[i][1] - p.y) < MathX.hypot(S.at[j][0] - p.x, S.at[j][1] - p.y))
	near = near.slice(0, 2).filter(func(i): return i != b.shelter_last)
	var k: int = w.rng.combat.pick(near)
	b.shelter_last = k
	b.shelter = {"x": float(S.at[k][0]), "y": float(S.at[k][1]), "r": float(S.r), "t0": w.tick, "at": w.tick + int(S.fall), "ob": null, "gone": 0}
	EnvSys.add_hazard(w, "slam", b.shelter.x, b.shelter.y, float(S.r), int(S.fall), 4, float(S.damage))


## Il pezzo di canna: cade, fa da riparo e da canna, va in polvere quando lui ha ripreso fiato.
static func _shelter(w: World, b: BossState) -> void:
	var s := b.shelter
	if s.ob == null and w.tick >= int(s.at):
		s.ob = {"x": s.x, "y": s.y, "r": s.r, "shelter": true}
		w.obstacles.append(s.ob)
		w.organs.append({"x": s.x, "y": s.y, "pattern": "mira", "every": 4, "offset": 0, "nextFire": s.blast, "win": s.blast - w.tick, "salvo": 0, "tuned": false, "called": true, "last": -9999, "shelter": true})
		Combat.collide_arena(w, w.player, SimConst.PLAYER_R)
	elif s.ob != null and b.attack != "apnea" and b.spent <= 0:
		drop_shelter(w, b)


static func drop_shelter(w: World, b: BossState) -> void:
	if b.shelter.is_empty():
		return
	w.obstacles = w.obstacles.filter(func(ob): return not ob.has("shelter"))
	w.organs = w.organs.filter(func(o): return not o.has("shelter"))
	w.emit({"type": "shelterDust", "x": b.shelter.x, "y": b.shelter.y})
	b.shelter = {}


## Cambio di fase: l'aria si ferma; al secondo le due canne si spezzano e gli squarci si aprono.
static func fall(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	b.wind = 0.0
	b.gusty = false
	b.valves = []
	b.eaten = []
	b.returns = []
	b.shots = []
	_still(w, b)
	drop_shelter(w, b)
	for o in w.organs:
		o.nextFire = NEVER
		o.tuned = false
	if def.phases[b.phase - 1].has("rips"):
		for o in w.organs:
			w.emit({"type": "caneDown", "x": o.x, "y": o.y})
		w.obstacles = w.obstacles.filter(func(ob): return not w.organs.any(func(o): return ob.x == o.x and ob.y == o.y))
		w.organs = []
		b.rip_n = 0
		b.rips_at = w.tick + b.transition


# ─── Verbi ──────────────────────────────────────────────────────────────

## Sgonfio: la bocca resta aperta e molle.
static func _slack(b: BossState, A: Dictionary) -> void:
	b.wind = 0.0
	b.spent = int(A.get("window", 0))


## Un tick del verbo in corso: finito?
static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var p := w.player
	var windup := int(A.windup)
	e.state = "windup" if t < windup else "act"
	if t == 1:
		b.wind = 0.0
		b.gusty = false
	match A.verb:
		"valves":
			var gap := maxi(1, int(A.gap))
			if t >= 1 and BossSys._hits(t - 1, gap, int(A.count)):
				var i := (t - 1) / gap
				var x: float = p.x if i == 0 else w.rng.combat.range_f(w.ax0 + 16, w.ax1 - 16)
				var y: float = maxf(p.y, 84.0) if i == 0 else w.rng.combat.range_f(84, w.ay1 - 16)
				for ob in w.obstacles:
					var d := MathX.hypot(x - ob.x, y - ob.y)
					if d < ob.r + 10:
						y = ob.y + ob.r + 10
				EnvSys.add_hazard(w, "valve", x, y, float(A.radius), windup, 4, float(A.damage))
				b.valves.append({"x": x, "y": y, "t0": w.tick, "at": w.tick + windup, "v": 0.0})
			return t >= int(A.count) * gap + windup + 10
		"ances":
			for i in int(A.waves):
				if t == windup + i * int(A.gap):
					BossSys._ring(w, e.x, e.y, int(A.bullets), b.angle + i * PI / float(A.bullets), float(A.speed), float(A.damage), "soffio", 3.0, 16.0)
					w.emit({"type": "shoot", "x": e.x, "y": e.y})
			return t >= windup + (int(A.waves) - 1) * int(A.gap) + 12
		"inhale":
			if t == 1:
				if not w.organs.is_empty():
					Trombettiere._call_canes(w, b)
				if A.has("radius"):
					EnvSys.add_hazard(w, "slam", e.x, e.y, float(A.radius), windup, 8, float(A.damage))
				w.emit({"type": "breathIn", "x": e.x, "y": e.y, "ticks": windup})
			b.wind = -float(A.pull) if t < windup else 0.0
			if A.has("recall") and t < windup:
				_suck_notes(w, e, b, def, float(A.recall), t)
			if t == windup:
				w.emit({"type": "slam", "x": e.x, "y": e.y, "r": float(A.get("radius", 20))})
				if A.has("recall"):
					# Le note che non ha fatto in tempo a prendere si perdono.
					for pr in w.projectiles:
						if not pr.friendly and pr.look == "soffio":
							pr.dead = true
			var wait := 24
			for r in b.returns:
				wait = maxi(wait, int(r.at) - w.tick + int(def.air.gap) * int(r.n))
			return t >= windup + 24 and (wait <= 24 or not A.has("recall"))
		"vortex":
			if t == 1:
				if not w.organs.is_empty():
					Trombettiere._call_canes(w, b)
			if t < windup:
				return false
			var k := t - windup
			b.wind = -float(A.pull) if k < int(A.duration) else 0.0
			if k % int(A.every) == 0 and k < int(A.duration):
				for i in int(A.arms):
					BossSys._shoot(w, e.x, e.y, b.angle + k / int(A.every) * float(A.step) + float(i) / int(A.arms) * TAU, float(A.speed), float(A.damage), "soffio")
			return k >= int(A.duration) + 24
		"blow":
			if t < windup:
				return false
			var k := t - windup
			if k == 0:
				w.emit({"type": "breathOut", "x": e.x, "y": e.y, "ticks": int(A.duration), "strong": false})
			b.wind = float(A.push) if k < int(A.duration) else 0.0
			var gap := int(A.gap)
			if k % gap == 0 and not b.eaten.is_empty():
				var a: float = b.eaten.pop_front()
				Combat.add_shot(w, {"x": e.x + cos(a) * 14, "y": e.y + sin(a) * 14, "vx": cos(a) * float(A.speed), "vy": sin(a) * float(A.speed), "damage": float(def.air.valve), "r": 5.0, "life": 200, "look": "valvola"})
			if k >= int(A.duration):
				b.eaten = []
				_slack(b, A)
				return true
		"gusts":
			# Fiato corto: brevi respiri in fila, il verso si legge dal corpo un battito prima.
			var each := windup + int(A.duration)
			var k := (t - 1) % each
			if k == 0:
				b.rep = (t - 1) / each
				b.side = 1 if w.rng.combat.chance(0.5) else -1
			b.gusty = true
			e.state = "act" if k >= windup else "windup"
			if k == windup:
				w.emit({"type": "breathOut" if b.side > 0 else "breathIn", "x": e.x, "y": e.y, "ticks": int(A.duration), "strong": false})
			b.wind = (float(A.push) if b.side > 0 else -float(A.pull)) if k >= windup else 0.0
			if t >= each * int(A.count):
				b.wind = 0.0
				b.gusty = false
				return true
		"apnea":
			if t == 1:
				_still(w, b)
				_add_shelter(w, b, def)
				b.shelter.blast = w.tick + windup - 1
				w.emit({"type": "apnea", "x": e.x, "y": e.y})
			if t < windup:
				return false
			var k := t - windup
			if k == 0:
				w.emit({"type": "breathOut", "x": e.x, "y": e.y, "ticks": int(A.duration), "strong": true})
			b.wind = float(A.push)
			if k < int(A.act) and not b.hit and not shaded(w, e, p.x, p.y, b.shelter.ob):
				var m := maxf(1.0, MathX.hypot(p.x - e.x, p.y - e.y))
				b.hit = Combat.hurt_player(w, float(A.damage), (p.x - e.x) / m, (p.y - e.y) / m, e) != 0
			if k >= int(A.duration):
				_slack(b, A)
				b.rips_at = w.tick + b.spent
				return true
	return false


## Inspira e restituisce: le note in volo curvano verso la bocca e ci spariscono dentro.
static func _suck_notes(w: World, e: Enemy, b: BossState, def: Dictionary, speed: float, t: int) -> void:
	var k := clampf(t / 40.0, 0, 1) * 0.12
	for pr in w.projectiles:
		if pr.dead or pr.friendly or pr.look in RETURNED:
			continue
		var dx: float = e.x - pr.x
		var dy: float = e.y - pr.y
		var m := maxf(1.0, MathX.hypot(dx, dy))
		pr.vx += (dx / m * speed - pr.vx) * k
		pr.vy += (dy / m * speed - pr.vy) * k
		if m < GULP:
			pr.dead = true
			_owe(w, e, b, def, pr.x, pr.y, false)
