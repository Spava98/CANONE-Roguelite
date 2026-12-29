class_name Fanfara
## La Fanfara (docs/plan/boss-redesign.md §13): segue la strada segnata a terra, non te. In fase 2 la seconda fila ripassa dove
## è passata la prima, due battiti dopo, e rifà le stesse mosse; in fase 3 resta la grancassa, su un cerchio che si stringe.
## Verbi: countermarch (Contromarcia), dacapo (ventagli e corsa, ripetuti), crossing (Incrocio), tread (Passo di marcia),
## muster (Chiamata), bassdrum (Grancassa), lastcall (Ultimo squillo). Dati in bosses_gd.json (`march`).
## Una nota di canna accordata che la colpisce la ferma ad ascoltare, una volta per ciclo.

## Gesti della traccia, per il disegno della seconda fila.
enum {MARCH, AIM, BLOW, TURN, RUN, STAND}
## Lunghezza del corteo in corsa: quanto sta dietro e davanti al suo punto.
const BACK := 26.0
const FRONT := 12.0


# ─── La strada ──────────────────────────────────────────────────────────

static func length(def: Dictionary) -> float:
	var R: Array = def.march.route
	return 2.0 * (R[2] - R[0] + R[3] - R[1])


## Il punto della strada a `s` pixel dall'angolo in alto a sinistra, in senso orario: [x, y].
static func road(def: Dictionary, s: float) -> Array:
	var R: Array = def.march.route
	var a: float = R[2] - R[0]
	var h: float = R[3] - R[1]
	s = fposmod(s, 2.0 * (a + h))
	if s < a:
		return [R[0] + s, R[1]]
	s -= a
	if s < h:
		return [R[2], R[1] + s]
	s -= h
	if s < a:
		return [R[2] - s, R[3]]
	return [R[0], R[3] - (s - a)]


## Il posto sulla strada più vicino a un punto.
static func nearest(def: Dictionary, x: float, y: float) -> float:
	var R: Array = def.march.route
	var a: float = R[2] - R[0]
	var h: float = R[3] - R[1]
	var cx := MathX.clampf64(x, R[0], R[2])
	var cy := MathX.clampf64(y, R[1], R[3])
	var best := 0.0
	var bd := INF
	for s: float in [cx - R[0], a + cy - R[1], a + h + R[2] - cx, 2 * a + h + R[3] - cy]:
		var q := road(def, s)
		var d := MathX.hypot(q[0] - x, q[1] - y)
		if d < bd:
			bd = d
			best = s
	return best


## Fase 3: il raggio del cerchio, che si stringe con la vita.
static func circle(e: Enemy, def: Dictionary) -> float:
	var C: Array = def.march.circle
	var last: Dictionary = def.phases[def.phases.size() - 1]
	return lerpf(C[3], C[2], clampf(e.hp / (e.max_hp * float(last.at)), 0, 1))


static func _goal(e: Enemy, b: BossState, def: Dictionary) -> Array:
	if b.phase < 3:
		return road(def, b.road)
	var C: Array = def.march.circle
	var r := circle(e, def)
	return [C[0] + r * cos(b.road), C[1] + r * 0.8 * sin(b.road)]


static func _step(e: Enemy, b: BossState, x: float, y: float, speed: float) -> void:
	var dx := x - e.x
	var dy := y - e.y
	var m := MathX.hypot(dx, dy)
	if m < 0.001:
		return
	b.head = [dx / m, dy / m]
	var k := minf(1.0, speed / 60.0 / m)
	e.x += dx * k
	e.y += dy * k


static func _march(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var phase: Dictionary = def.phases[b.phase - 1]
	var v := float(phase.march)
	# Un passo a ogni battito: scatta e rallenta, la media è quella.
	var pace := v * (1.0 + 0.7 * cos(TAU * (w.tick % T.beat_ticks) / T.beat_ticks))
	var at := _goal(e, b, def)
	# Fuori strada (dopo una corsa) prima rientra.
	if MathX.hypot(at[0] - e.x, at[1] - e.y) < 6:
		b.road += pace / 60.0 / (circle(e, def) if b.phase == 3 else 1.0)
		at = _goal(e, b, def)
	_step(e, b, at[0], at[1], maxf(pace, v * 0.6) * 1.8)
	# Camminando non ferisce: sposta.
	var p := w.player
	var dx := p.x - e.x
	var dy := p.y - e.y
	var m := MathX.hypot(dx, dy)
	var r := float(def.march.half) + SimConst.PLAYER_R
	if m < r and m > 0.01 and p.state != "dash":
		var push := minf(1.6, r - m)
		p.x = MathX.clampf64(p.x + dx / m * push, w.ax0 + SimConst.PLAYER_R, w.ax1 - SimConst.PLAYER_R)
		p.y = MathX.clampf64(p.y + dy / m * push, w.ay0 + SimConst.PLAYER_R, w.ay1 - SimConst.PLAYER_R)


# ─── Ogni tick ──────────────────────────────────────────────────────────

static func echo(def: Dictionary) -> int:
	return int(def.march.beats) * T.beat_ticks


## Dove sta la seconda fila: [x, y, versoX, versoY, gesto] di due battiti fa. Vuoto se non è staccata.
static func second(b: BossState, def: Dictionary) -> Array:
	return b.trace[0] if b.phase == 2 and b.trace.size() >= echo(def) else []


static func update(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	if b.trace.is_empty():
		b.road = nearest(def, e.x, e.y)
	var late := w.tick - b.seen - 1 if b.seen >= 0 else 0
	b.seen = w.tick
	if late > 0:
		b.seq_at += late
		for q in b.runs + b.fans + b.walls + b.calls:
			for k in ["t0", "at", "end"]:
				if q.has(k):
					q[k] += late
	b.trace.append([e.x, e.y, b.head[0], b.head[1], b.act])
	while b.trace.size() > echo(def):
		b.trace.pop_front()
	_listen(w, e, b, def)
	_runs(w, e, b, def)
	_echo_fans(w, e, b)
	_move_pulses(w, e, b, def)
	for q in b.calls:
		if w.tick == int(q.at):
			for k: float in [-1.0, 0.0, 1.0]:
				BossSys._shoot(w, q.x, q.y, float(q.ang) + k * float(q.spread), float(q.speed), float(q.damage), "ottone")
			w.emit({"type": "lastCall", "x": q.x, "y": q.y, "i": q.i})
	b.calls = b.calls.filter(func(q): return w.tick < int(q.at) + 24)
	if b.listen > 0:
		b.listen -= 1
	if b.transition > 0 or b.spent > 0:
		b.act = STAND
		return
	var verb: String = def.attacks[b.attack].verb if b.attack != "" else ""
	if not (verb in ["countermarch", "dacapo", "crossing"]):
		b.act = MARCH
		_march(w, e, b, def)


## Cambio di fase: ciò che stava per succedere non succede più; in fase 3 tacciono anche i rinforzi.
static func fall(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	b.runs = []
	b.fans = []
	b.pulses = []
	b.calls = []
	b.walls = []
	b.listen = 0
	b.heard = -1
	if b.phase == 3:
		var C: Array = def.march.circle
		b.road = atan2(e.y - C[1], e.x - C[0])
		for o in Trombettiere.recruits(w, e):
			o.dead = true
			w.emit({"type": "recruitFall", "x": o.x, "y": o.y})
		w.spawns = w.spawns.filter(func(s): return s.parentId != e.id)
	else:
		b.road = nearest(def, e.x, e.y)


# ─── Una nota la chiama ─────────────────────────────────────────────────

## La salva di una canna accordata (la chiama EnvSys): tre note che convergono su di lei.
static func call_back(w: World, o: Dictionary) -> bool:
	var e: Enemy = w.boss
	if not o.tuned or e == null or e.dead or e.boss == null or not e.boss.def().has("march"):
		return false
	var M: Dictionary = e.boss.def().march
	# Mira a dove sarà quando la nota arriva: cammina, e di una canna lontana sentirebbe solo la coda.
	var to := _ahead(e, e.boss, e.boss.def(), o.x, o.y, float(M.tunedSpeed))
	var tx: float = to[0]
	var ty: float = to[1] - e.hurt_up / 2
	var a := atan2(ty - o.y, tx - o.x)
	for k: float in [-1.0, 0.0, 1.0]:
		var x: float = o.x + cos(a) * 12 - sin(a) * 7 * k
		var y: float = o.y + sin(a) * 12 + cos(a) * 7 * k
		var m := maxf(1.0, MathX.hypot(tx - x, ty - y))
		Combat.add_shot(w, {"x": x, "y": y, "vx": (tx - x) / m * float(M.tunedSpeed), "vy": (ty - y) / m * float(M.tunedSpeed),
			"damage": e.max_hp * float(M.tuned), "kind": "wave", "friendly": true, "src": -1, "life": 300})
		e.boss.shots.append(w.projectiles[-1])
	w.emit({"type": "organ", "x": o.x, "y": o.y, "tuned": true})
	return true


static func _ahead(e: Enemy, b: BossState, def: Dictionary, x: float, y: float, speed: float) -> Array:
	var to := [e.x, e.y]
	if b.act in [TURN, RUN, STAND]:
		return to
	for i in 3:
		var s := MathX.hypot(to[0] - x, to[1] - y) / speed * float(def.phases[b.phase - 1].march)
		if b.phase < 3:
			to = road(def, b.road + s)
		else:
			var C: Array = def.march.circle
			var r := circle(e, def)
			to = [C[0] + r * cos(b.road + s / r), C[1] + r * 0.8 * sin(b.road + s / r)]
	return to


static func _cycle(b: BossState, def: Dictionary) -> int:
	return maxi(0, b.slot - 1) / int(def.phases[b.phase - 1].cycle.size())


static func _listen(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var flying := []
	var struck := false
	for pr in b.shots:
		if not pr.dead:
			flying.append(pr)
		elif MathX.hypot(pr.x - e.x, pr.y - (e.y - e.hurt_up / 2)) < e.def.radius + 16:
			struck = true
	b.shots = flying
	if not struck or b.transition > 0 or b.heard == _cycle(b, def) or running(w, b):
		return
	# Crede di sentire la piazza: si volta, e smette quello che stava per fare.
	b.heard = _cycle(b, def)
	b.listen = int(def.march.listen)
	b.spent = b.listen
	b.attack = ""
	b.next = 20
	b.runs = b.runs.filter(func(q): return w.tick >= int(q.at))
	b.fans = []
	b.walls = []
	b.calls = b.calls.filter(func(q): return w.tick >= int(q.at))
	w.emit({"type": "bandListen", "x": e.x, "y": e.y})


# ─── Corse ──────────────────────────────────────────────────────────────

## La prima fila sta correndo.
static func running(w: World, b: BossState) -> bool:
	return b.runs.any(func(q): return w.tick >= int(q.at) and w.tick <= int(q.end))


## Una corsa da dove sta, attraverso (x, y): fino al lato opposto della strada o `past` pixel oltre il punto.
static func _plan(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, x: float, y: float, from: Array, warn: int, short := false) -> void:
	var dx: float = x - from[0]
	var dy: float = y - from[1]
	var m := MathX.hypot(dx, dy)
	if m < 1:
		dx = 0.0
		dy = 1.0
		m = 1.0
	dx /= m
	dy /= m
	var R: Array = def.march.route
	var len := maxf(110.0, m + 60.0)
	if not short:
		len = maxf(len, _exit(from, dx, dy, R[0], R[1], R[2], R[3]))
	var pad := float(def.march.half) + 2
	len = maxf(8.0, minf(len, _exit(from, dx, dy, w.ax0 + pad, w.ay0 + pad, w.ax1 - pad, w.ay1 - pad)))
	var at := w.tick + warn
	b.runs.append({"x0": from[0], "y0": from[1], "dx": dx, "dy": dy, "len": len, "t0": w.tick, "at": at, "end": at + int(ceil(len / float(A.speed) * 60.0)),
		"speed": float(A.speed), "damage": float(A.damage), "hit": false, "hit2": false, "echo": b.phase == 2})


static func _exit(from: Array, dx: float, dy: float, x0: float, y0: float, x1: float, y1: float) -> float:
	var l := INF
	if absf(dx) > 0.0001:
		l = minf(l, ((x1 if dx > 0 else x0) - from[0]) / dx)
	if absf(dy) > 0.0001:
		l = minf(l, ((y1 if dy > 0 else y0) - from[1]) / dy)
	return maxf(0.0, l)


static func _runs(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var p := w.player
	for q in b.runs:
		for late in ([false, true] if q.echo else [false]):
			var t: int = w.tick - int(q.at) - (echo(def) if late else 0)
			if t < 0 or t > int(q.end) - int(q.at) or q["hit2" if late else "hit"]:
				continue
			var go := minf(q.len, t * float(q.speed) / 60.0)
			var along: float = (p.x - q.x0) * q.dx + (p.y - q.y0) * q.dy
			var lat: float = absf((p.x - q.x0) * q.dy - (p.y - q.y0) * q.dx)
			if along > go - BACK and along < go + FRONT and lat < float(def.march.half) + SimConst.PLAYER_R - 2:
				var side := 1.0 if (p.x - q.x0) * -q.dy + (p.y - q.y0) * q.dx > 0 else -1.0
				if Combat.hurt_player(w, q.damage, -q.dy * side, q.dx * side, e) != 0:
					q["hit2" if late else "hit"] = true
	b.runs = b.runs.filter(func(q): return w.tick <= int(q.end) + (echo(def) if q.echo else 0))


## Muove la prima fila lungo l'ultima corsa: finita?
static func _run(w: World, e: Enemy, b: BossState) -> bool:
	var q: Dictionary = b.runs[-1]
	b.head = [q.dx, q.dy]
	if w.tick < int(q.at):
		e.state = "windup"
		b.act = TURN
		return false
	if w.tick == int(q.at):
		w.emit({"type": "bandRun", "x": e.x, "y": e.y})
	e.state = "act"
	b.act = RUN
	var go := minf(q.len, (w.tick - int(q.at)) * float(q.speed) / 60.0)
	e.x = q.x0 + q.dx * go
	e.y = q.y0 + q.dy * go
	return w.tick >= int(q.end)


static func _fan(w: World, x: float, y: float, ang: float, A: Dictionary) -> void:
	var n := int(A.bullets)
	for i in n:
		BossSys._shoot(w, x, y - 12, ang - float(A.spread) / 2 + float(A.spread) * i / (n - 1), float(A.shot), float(A.bulletDamage), "ottone")
	w.emit({"type": "bandCall", "x": x, "y": y})


## La seconda fila rifà i ventagli della prima, dagli stessi punti.
static func _echo_fans(w: World, _e: Enemy, b: BossState) -> void:
	for q in b.fans:
		if w.tick == int(q.at):
			_fan(w, q.x, q.y, q.ang, q.A)
	b.fans = b.fans.filter(func(q): return w.tick < int(q.at))


# ─── Onde della grancassa ───────────────────────────────────────────────

static func _move_pulses(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var p := w.player
	for q in b.pulses:
		q.r += float(def.march.wave) / 60.0
		var m := maxf(1.0, MathX.hypot(p.x - q.x, p.y - q.y))
		if not q.hit and p.state != "dash" and absf(m - q.r) < 5.0:
			q.hit = Combat.hurt_player(w, float(q.damage), (p.x - q.x) / m, (p.y - q.y) / m, e) != 0
	b.pulses = b.pulses.filter(func(q): return q.r < 480)


# ─── Verbi ──────────────────────────────────────────────────────────────

## Un tick del verbo in corso: finito?
static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var p := w.player
	var windup := int(A.windup)
	match A.verb:
		"volley":
			# Squillo: la prima fila suona senza smettere di marciare.
			e.state = "windup" if t <= windup else "act"
			b.act = AIM if t <= windup else BLOW
			if t < windup - 8:
				b.angle = atan2(p.y - e.y, p.x - e.x)
			var k := t - windup - 1
			if k >= 0 and BossSys._hits(k, int(A.gap), int(A.volleys)):
				var odd := (k / int(A.gap)) % 2 == 1
				_fan(w, e.x, e.y, b.angle + (float(A.spread) / (int(A.bullets) - 1) / 2 if odd else 0.0), A)
			return k >= int(A.volleys) * int(A.gap) + 20
		"countermarch":
			if t == 1:
				_plan(w, e, b, def, A, p.x, p.y, [e.x, e.y], windup)
			if _run(w, e, b):
				b.road = nearest(def, e.x, e.y)
				b.spent = int(A.window)
				return true
		"dacapo":
			var play := windup + (int(A.volleys) - 1) * int(A.gap) + 10
			if t <= play:
				e.state = "windup" if t <= windup else "act"
				b.act = AIM if t <= windup else BLOW
				if t < windup - 8:
					b.angle = atan2(p.y - e.y, p.x - e.x)
				if t > windup and BossSys._hits(t - windup - 1, int(A.gap), int(A.volleys)):
					_fan(w, e.x, e.y, b.angle, A)
					b.fans.append({"at": w.tick + echo(def), "x": e.x, "y": e.y, "ang": b.angle, "A": A})
				if t == play:
					_plan(w, e, b, def, A, p.x, p.y, [e.x, e.y], int(A.warn))
				return false
			if _run(w, e, b):
				b.road = nearest(def, e.x, e.y)
				return true
		"crossing":
			if t == 1:
				b.rep = 0
				_plan(w, e, b, def, A, p.x, p.y, [e.x, e.y], windup, true)
			if b.rep == 1 and w.tick < int(b.runs[-1].at):
				# Dietrofront: torna indietro fino a dove parte la seconda.
				var q: Dictionary = b.runs[-1]
				e.state = "windup"
				b.act = MARCH
				_step(e, b, q.x0, q.y0, float(A.speed))
				if MathX.hypot(q.x0 - e.x, q.y0 - e.y) < 0.5:
					b.act = TURN
					b.head = [q.dx, q.dy]
				return false
			if _run(w, e, b):
				if b.rep == 0:
					b.rep = 1
					# La seconda, ad angolo retto, passa per dove sei adesso.
					var q: Dictionary = b.runs[-1]
					var reach := float(A.speed) / 60.0 * (int(A.warn2) - 8)
					var along: float = clampf((p.x - q.x0) * q.dx + (p.y - q.y0) * q.dy, maxf(0.0, q.len - reach), q.len)
					var from := [q.x0 + q.dx * along, q.y0 + q.dy * along]
					var side := 1.0 if (p.x - q.x0) * -q.dy + (p.y - q.y0) * q.dx > 0 else -1.0
					_plan(w, e, b, def, A, from[0] - q.dy * side * 40, from[1] + q.dx * side * 40, from, int(A.warn2))
					return false
				b.road = nearest(def, e.x, e.y)
				b.spent = int(A.window)
				return true
		"tread":
			if t == 1:
				b.side = 1 if p.x > SimConst.CENTER_X else -1
				b.gap_y = p.y
			var every := int(A.every)
			# Il varco si accende prima che il muro parta, e non è mai lontano da te o da quello di prima.
			if BossSys._hits(t - 1, every, int(A.count)):
				var g := float(A.gap)
				var lo := maxf(SimConst.ARENA_Y0 + g, b.gap_y - float(A.near))
				var hi := minf(SimConst.ARENA_Y1 - g, b.gap_y + float(A.near))
				b.gap_y = w.rng.combat.range_f(minf(lo, hi), maxf(lo, hi))
				b.walls.append({"y": b.gap_y, "gap": g, "side": b.side, "t0": w.tick, "at": w.tick + windup})
			for q in b.walls:
				if w.tick == int(q.at):
					var y := SimConst.ARENA_Y0 + 4
					while y < SimConst.ARENA_Y1:
						if absf(y - q.y) >= q.gap / 2:
							Combat.add_shot(w, {"x": SimConst.ARENA_X0 + 4 if q.side > 0 else SimConst.ARENA_X1 - 4, "y": y, "vx": q.side * float(A.speed), "vy": 0.0,
								"damage": float(A.damage), "life": 600, "r": 3.0, "look": "passo"})
						y += float(A.spacing)
					w.emit({"type": "bandTread", "x": e.x, "y": e.y})
			b.walls = b.walls.filter(func(q): return w.tick < int(q.at) + 200)
			e.state = "windup" if t < windup else "act"
			return t >= windup + (int(A.count) - 1) * every + 30
		"muster":
			var alive := Trombettiere.recruits(w, e).size() + w.spawns.filter(func(s): return s.parentId == e.id).size()
			if t == 1 and alive >= int(A.max):
				return true
			e.state = "windup" if t < windup else "act"
			if t == windup:
				var ids: Array = def.summons
				# Arrivano dalla strada, dalla parte lontana da te.
				var s := nearest(def, p.x, p.y) + length(def) / 2
				for i in mini(ids.size(), int(A.max) - alive):
					var at := road(def, s + i * 60 - 30)
					w.spawns.append({"def": GameData.ENEMIES[ids[i]], "x": at[0], "y": at[1], "t": 30, "depth": w.depth, "parentId": e.id, "elite": null, "hpMul": 0.7})
				w.emit({"type": "summon", "x": e.x, "y": e.y})
			return t >= windup + 20
		"bassdrum":
			if t == 1:
				b.seq_at = Timpanista._on_beat(w.tick + windup)
			e.state = "windup" if w.tick < b.seq_at else "act"
			var k := w.tick - b.seq_at
			if k >= 0 and BossSys._hits(k, T.beat_ticks, int(A.beats)):
				var i := k / T.beat_ticks
				if (i + 1) % int(A.strong) == 0:
					b.pulses.append({"x": e.x, "y": e.y, "r": 0.0, "damage": float(A.waveDamage), "hit": false})
				else:
					BossSys._ring(w, e.x, e.y - 8, int(A.ring), b.angle + i * PI / int(A.ring), float(A.speed), float(A.damage), "passo", 3.0, 12.0)
				w.emit({"type": "bassDrum", "x": e.x, "y": e.y, "strong": (i + 1) % int(A.strong) == 0})
			return k >= (int(A.beats) - 1) * T.beat_ticks + 20
		"lastcall":
			e.state = "windup" if t < windup else "act"
			var list: Array = def.march.fallen
			if BossSys._hits(t - 1, int(A.gap), list.size()):
				var i := (t - 1) / int(A.gap)
				b.calls.append({"i": i, "x": float(list[i][0]), "y": float(list[i][1]), "t0": w.tick, "at": w.tick + windup,
					"ang": atan2(p.y - list[i][1], p.x - list[i][0]), "spread": float(A.spread), "speed": float(A.speed), "damage": float(A.damage)})
				w.emit({"type": "callRise", "x": list[i][0], "y": list[i][1], "i": i})
			if t >= windup + (list.size() - 1) * int(A.gap) + 10:
				b.spent = int(A.window)
				return true
	return false


# ─── Per il bot ─────────────────────────────────────────────────────────

static func _mine(w: World) -> BossState:
	var e := w.boss
	return e.boss if e != null and not e.dead and e.boss != null and e.boss.def().has("march") else null


## La corsa che sta per passare di qui, della prima o della seconda fila: [direzione per uscirne, pixel che le mancano]. Vuoto se nessuna.
static func _coming(w: World, b: BossState) -> Array:
	var p := w.player
	var half := float(b.def().march.half) + SimConst.PLAYER_R + 3
	for q in b.runs:
		if w.tick < int(q.t0) + Trombettiere.REACT:
			continue
		for late in ([0, echo(b.def())] if q.echo else [0]):
			if w.tick > int(q.end) + late:
				continue
			var go := maxf(0.0, (w.tick - int(q.at) - late) * float(q.speed) / 60.0)
			var side := Trombettiere.sidestep(w, q.x0 + q.dx * go, q.y0 + q.dy * go, q.dx, q.dy, q.len - go, half)
			if side != Vector2.ZERO:
				var wait := maxf(0.0, (int(q.at) + late - w.tick) * float(q.speed) / 60.0)
				return [side, wait + (p.x - q.x0) * q.dx + (p.y - q.y0) * q.dy - go]
	return []


static func away(w: World) -> Vector2:
	var b := _mine(w)
	if b == null:
		return Vector2.ZERO
	var run := _coming(w, b)
	if not run.is_empty():
		return run[0]
	# Passo di marcia: verso il varco del primo muro che deve ancora passare, e lì al centro finché non è passato.
	var gap := _gap(w, b)
	if gap != Vector2.ZERO:
		var off := gap.y - w.player.y
		if absf(off) > 3 and (gap.x < 40 or absf(off) > 10):
			return Vector2(0, signf(off))
	return Vector2.ZERO


## Il varco del muro più vicino: (tick che mancano, y), o ZERO. Prima che parta lo dice il segno a terra, poi il muro stesso.
static func _gap(w: World, b: BossState) -> Vector2:
	var walls := {}
	for pr in w.projectiles:
		if pr.look == "passo" and pr.vy == 0.0 and not pr.dead and (w.player.x - pr.x) * signf(pr.vx) > -8:
			var k := roundi(pr.x)
			if not walls.has(k):
				walls[k] = {"left": (w.player.x - pr.x) / pr.vx * 60, "ys": []}
			walls[k].ys.append(pr.y)
	var best := Vector2.ZERO
	for k in walls:
		var ys: Array = walls[k].ys
		ys.sort()
		for i in ys.size() - 1:
			if ys[i + 1] - ys[i] > 26 and (best == Vector2.ZERO or walls[k].left < best.x):
				best = Vector2(walls[k].left, (ys[i] + ys[i + 1]) / 2)
	if best == Vector2.ZERO:
		for q in b.walls:
			if w.tick >= int(q.t0) + Trombettiere.REACT and w.tick < int(q.at):
				return Vector2(200, q.y)
	return best


static func hurry(w: World) -> bool:
	var b := _mine(w)
	if b == null:
		return false
	var p := w.player
	var run := _coming(w, b)
	if not run.is_empty() and run[1] < BACK + 12:
		return true
	# Fuori dal varco e il muro è qui: lo attraversa.
	var gap := _gap(w, b)
	if gap != Vector2.ZERO and gap.x < 5 and absf(gap.y - p.y) > 14:
		return true
	return b.pulses.any(func(o): return not o.hit and MathX.hypot(p.x - o.x, p.y - o.y) - o.r > 0 and MathX.hypot(p.x - o.x, p.y - o.y) - o.r < 14)


## Un muro sta per arrivare: chi è nel varco ci resta (niente scatti per una nota sola), chi è fuori smette di colpire e corre.
static func brace(w: World) -> Dictionary:
	var b := _mine(w)
	var gap := _gap(w, b) if b != null else Vector2.ZERO
	var off := absf(gap.y - w.player.y)
	return {"hold": gap != Vector2.ZERO and gap.x < 40 and off < 16, "run": gap != Vector2.ZERO and off > 14}
