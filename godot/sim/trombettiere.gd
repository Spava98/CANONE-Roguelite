class_name Trombettiere
## Il Trombettiere (docs/plan/boss-redesign.md §10), mini-boss del Canneto: ordini alle reclute, fiato e canne che rispondono.
## Verbi: rally (Partenza: le corse, che le reclute ripetono due battiti dopo), breath (Nota tenuta: il getto che ruota),
## ricochet (Nota spezzata: getti che rimbalzano). Dati in bosses_gd.json (`signal`).

const NEVER := 1 << 40
## Mezza larghezza del getto, contro il giocatore.
const JET_R := 5.0


static func recruits(w: World, boss: Enemy) -> Array:
	return w.enemies.filter(func(o): return o.parent_id == boss.id and not o.dead and o.boss == null)


## Reclute vive o in arrivo: se sono già al massimo l'Adunata si salta.
static func full(w: World, e: Enemy, A: Dictionary) -> bool:
	return A.verb == "summon" and recruits(w, e).size() + w.spawns.filter(func(s): return s.parentId == e.id).size() >= int(A.max)


static func update(w: World, e: Enemy, b: BossState) -> void:
	for o in w.organs:
		if not o.has("called"):
			# Canne d'allarme: tacciono finché lui non soffia.
			o.called = true
			o.nextFire = NEVER
			o.win = T.beat_ticks
			o.last = -9999
	b.orders = b.orders.filter(func(q): return w.tick <= q.at + q.ticks)
	b.jets = b.jets.filter(func(q): return w.tick < q.at + q.act)
	for q in b.jets:
		if w.tick < q.at or q.hit or w.player.state == "dash":
			continue
		for i in q.pts.size() - 1:
			var s: Array = q.pts[i]
			var n: Array = q.pts[i + 1]
			if BossSys._seg_dist(w.player.x, w.player.y, s[0], s[1], n[0], n[1]) < JET_R + SimConst.PLAYER_R:
				var m := maxf(1.0, MathX.hypot(n[0] - s[0], n[1] - s[1]))
				q.hit = Combat.hurt_player(w, q.damage, (n[0] - s[0]) / m, (n[1] - s[1]) / m, e) != 0
				break
	# Una nota accordata che lo colpisce mentre soffia gli spezza il fiato.
	var flying := []
	for pr in b.shots:
		if not pr.dead:
			flying.append(pr)
		elif b.blowing and MathX.hypot(pr.x - e.x, pr.y - (e.y - e.hurt_up / 2)) < 26:
			b.broke = true
	b.shots = flying


## Cambio di fase: gli ordini cadono, le reclute con loro.
static func fall(w: World, e: Enemy, b: BossState) -> void:
	b.orders = []
	b.jets = []
	b.shots = []
	b.blowing = false
	b.broke = false
	for o in recruits(w, e):
		o.dead = true
		w.emit({"type": "recruitFall", "x": o.x, "y": o.y})
	w.spawns = w.spawns.filter(func(s): return s.parentId != e.id)
	for o in w.organs:
		o.nextFire = NEVER
		o.tuned = false


# ─── Reclute ────────────────────────────────────────────────────────────

## Il movimento di una recluta che sta eseguendo un ordine, o null se pensa da sé. Ferma e in linea per il ritardo, poi la stessa corsa.
static func obey(w: World, e: Enemy) -> Variant:
	var boss: Enemy = w.boss
	if boss == null or boss.dead or boss.boss == null or e.parent_id != boss.id:
		return null
	var q := {}
	for o in boss.boss.orders:
		if w.tick < int(o.at) + int(o.ticks):
			q = o
			break
	if q.is_empty():
		if e.ordered:
			e.ordered = false
			EnemySys._set_state(e, "recover")
		return null
	if not e.ordered and e.state == "act":
		return null
	e.ordered = true
	e.ax = q.dx
	e.ay = q.dy
	if w.tick < int(q.at):
		e.state = "windup"
		e.hit_done = false
		e.t = int(e.def.windup * clampf(1.0 - float(int(q.at) - w.tick) / int(q.wait), 0, 0.95))
		return [0.0, 0.0]
	if e.state != "act":
		EnemySys._set_state(e, "act")
		w.emit({"type": "lunge", "x": e.x, "y": e.y})
	var p := w.player
	if not e.hit_done and MathX.hypot(p.x - e.x, p.y - e.y) < e.def.radius + SimConst.PLAYER_R + 2:
		e.hit_done = Combat.hurt_player(w, q.damage, q.dx, q.dy, e) != 0
	return [q.dx * q.speed, q.dy * q.speed]


# ─── Canne d'allarme ────────────────────────────────────────────────────

## Le canne rispondono alla nota: si caricano insieme per due battiti e sparano su un battito.
static func _call_canes(w: World, b: BossState) -> void:
	var beat := T.beat_ticks
	var at := int(ceil(float(w.tick + beat * 2 - 8) / beat)) * beat
	for o in w.organs:
		o.nextFire = at
		o.win = at - w.tick
		o.tuned = false
	b.broke = false


## La salva (la chiama EnvSys): 3 note verso di te; accordata, 3 note convergenti su di lui.
static func fire(w: World, o: Dictionary) -> void:
	var boss: Enemy = w.boss
	if boss != null and not boss.dead and boss.boss != null:
		var S: Dictionary = boss.boss.def().get("signal", boss.boss.def().get("air"))
		var ty := boss.y - boss.hurt_up / 2
		var a := atan2(ty - o.y, boss.x - o.x) if o.tuned else atan2(w.player.y - o.y, w.player.x - o.x)
		for k in ([-1.0, 0.0, 1.0] if o.tuned or not o.has("shelter") else []):  # Il riparo dell'Apnea, se non è accordato, tace.
			if o.tuned:
				var x: float = o.x + cos(a) * 12 - sin(a) * 7 * k
				var y: float = o.y + sin(a) * 12 + cos(a) * 7 * k
				var m := maxf(1.0, MathX.hypot(boss.x - x, ty - y))
				Combat.add_shot(w, {"x": x, "y": y, "vx": (boss.x - x) / m * float(S.tunedSpeed), "vy": (ty - y) / m * float(S.tunedSpeed),
					"damage": boss.max_hp * float(S.tuned), "kind": "wave", "friendly": true, "src": -1, "life": 300})
				boss.boss.shots.append(w.projectiles[-1])
			else:
				var c := cos(a + k * 0.22)
				var s := sin(a + k * 0.22)
				Combat.add_shot(w, {"x": o.x + c * 12, "y": o.y + s * 12, "vx": c * EnvSys.ORGAN.speed, "vy": s * EnvSys.ORGAN.speed,
					"damage": MathX.jround(EnvSys.ORGAN.playerDamage * (1 + 0.04 * w.depth)), "kind": "wave", "src": -1, "life": 300})
		w.emit({"type": "organ", "x": o.x, "y": o.y, "tuned": o.tuned})
	o.last = w.tick
	o.salvo += 1
	o.tuned = false
	o.nextFire = NEVER


# ─── Geometria del getto ────────────────────────────────────────────────

## Quanta strada fa un getto prima di un muro o di una canna: [lunghezza, "x"|"y"|"c"] (contro cosa).
static func ray(w: World, x: float, y: float, a: float) -> Array:
	var dx := cos(a)
	var dy := sin(a)
	var len := 9999.0
	var what := ""
	if absf(dx) > 0.0001:
		len = ((w.ax1 if dx > 0 else w.ax0) - x) / dx
		what = "x"
	if absf(dy) > 0.0001:
		var l: float = ((w.ay1 if dy > 0 else w.ay0) - y) / dy
		if l < len:
			len = l
			what = "y"
	for ob in w.obstacles:
		var along: float = (ob.x - x) * dx + (ob.y - y) * dy
		var lat: float = absf((ob.x - x) * dy - (ob.y - y) * dx)
		if along <= 0 or lat >= ob.r:
			continue
		var l: float = along - sqrt(ob.r * ob.r - lat * lat)
		if l > 0 and l < len:
			len = l
			what = "c"
	return [maxf(0.0, len), what]


## Il percorso di un getto coi suoi rimbalzi: punti [x, y].
static func path(w: World, x: float, y: float, a: float, bounces: int) -> Array:
	var pts := [[x, y]]
	for i in bounces + 1:
		var r := ray(w, x, y, a)
		var l := maxf(0.0, r[0] - 0.01)
		x += cos(a) * l
		y += sin(a) * l
		pts.append([x, y])
		if r[1] == "c":
			break
		a = PI - a if r[1] == "x" else -a
	return pts


# ─── Verbi ──────────────────────────────────────────────────────────────

static func _against(w: World, e: Enemy, dx: float, dy: float) -> bool:
	var r: float = e.def.radius
	if e.x <= w.ax0 + r + 1 and dx < 0 or e.x >= w.ax1 - r - 1 and dx > 0 or e.y <= w.ay0 + r + 1 and dy < 0 or e.y >= w.ay1 - r - 1 and dy > 0:
		return true
	return w.obstacles.any(func(ob): return MathX.hypot(ob.x - e.x, ob.y - e.y) < ob.r + r + 1.5 and (ob.x - e.x) * dx + (ob.y - e.y) * dy > 0)


## Il fiato è finito, o qualcuno glielo ha spezzato: resta piegato.
static func _winded(w: World, e: Enemy, b: BossState, A: Dictionary) -> void:
	if b.broke:
		w.emit({"type": "breathBreak", "x": e.x, "y": e.y})
	b.spent = int(A.broken) if b.broke else int(A.window)
	b.beam = null
	b.jets = []
	b.blowing = false
	b.broke = false


## Un tick del verbo in corso: [vx, vy, finito].
static func verb(w: World, e: Enemy, b: BossState, A: Dictionary, t: int) -> Array:
	var p := w.player
	var windup := int(A.windup)
	var dx := p.x - e.x
	var dy := p.y - e.y
	var dist := maxf(1.0, MathX.hypot(dx, dy))
	match A.verb:
		"rally":
			var wind := windup if b.rep == 0 else int(A.gap)
			if t <= wind:
				e.state = "windup"
				if t < wind - 8:
					b.aim_x = dx / dist
					b.aim_y = dy / dist
				return [0.0, 0.0, false]
			e.state = "act"
			if t == wind + 1:
				w.emit({"type": "lunge", "x": e.x, "y": e.y})
				if not A.get("mute", []).any(func(m): return int(m) == b.rep):
					var S: Dictionary = b.def().signal
					var wait := int(S.beats) * T.beat_ticks
					b.orders.append({"at": w.tick + wait, "wait": wait, "dx": b.aim_x, "dy": b.aim_y, "ticks": int(S.ticks), "speed": float(A.speed), "damage": float(S.damage)})
			if not b.hit and dist < e.def.radius + SimConst.PLAYER_R + 2 and Combat.hurt_player(w, A.damage, b.aim_x, b.aim_y, e) > 0:
				b.hit = true
			var stop := t > wind + 4 and _against(w, e, b.aim_x, b.aim_y)
			if t >= wind + int(A.ticks) or stop:
				if stop:
					w.emit({"type": "slam", "x": e.x, "y": e.y, "r": 14})
				b.rep += 1
				b.at = 0
				b.hit = false
				return [0.0, 0.0, b.rep >= int(A.count)]
			return [b.aim_x * A.speed, b.aim_y * A.speed, false]
		"breath":
			if t == 1:
				b.side = 1 if w.rng.combat.chance(0.5) else -1
				b.angle = atan2(dy, dx) - b.side * float(A.sweep) / 2
				b.blowing = true
				_call_canes(w, b)
			var k := maxi(0, t - windup)
			var ang: float = b.angle + b.side * float(A.sweep) * k / float(A.duration)
			b.beam = {"ang": ang, "len": ray(w, e.x, e.y, ang)[0], "on": t > windup, "left": 1.0 - k / float(A.duration)}
			e.state = "act" if t > windup else "windup"
			if t > windup and p.state != "dash":
				if BossSys._seg_dist(p.x, p.y, e.x, e.y, e.x + cos(ang) * b.beam.len, e.y + sin(ang) * b.beam.len) < JET_R + SimConst.PLAYER_R:
					Combat.hurt_player(w, A.damage, cos(ang + PI / 2 * b.side), sin(ang + PI / 2 * b.side), e)
			if k >= int(A.duration) or b.broke:
				_winded(w, e, b, A)
				return [0.0, 0.0, true]
		"ricochet":
			if t == 1:
				b.blowing = true
				_call_canes(w, b)
			var gap := int(A.gap)
			var i := (t - 1) / gap
			if (t - 1) % gap == 0 and i < int(A.count):
				b.angle = atan2(dy, dx)
				b.jets.append({"pts": path(w, e.x, e.y, b.angle, int(A.bounces)), "t0": w.tick, "at": w.tick + windup, "act": int(A.act), "damage": float(A.damage), "hit": false})
				b.rep = i
			var hot: bool = b.jets.any(func(q): return w.tick >= q.at)
			if b.jets.any(func(q): return w.tick == q.at):
				w.emit({"type": "jet", "x": e.x, "y": e.y})
			e.state = "act" if hot else "windup"
			if b.broke or t >= windup + (int(A.count) - 1) * gap + int(A.act) + 4:
				_winded(w, e, b, A)
				return [0.0, 0.0, true]
	return [0.0, 0.0, false]


# ─── Per il bot ─────────────────────────────────────────────────────────

## Tick prima che chi gioca reagisca a un avviso.
const REACT := 14


static func _mine(w: World) -> BossState:
	var e := w.boss
	return e.boss if e != null and not e.dead and e.boss != null and e.boss.def().has("signal") else null


## Fuori da una corsa larga `half` che parte da (x, y): di lato, o ZERO se non passa di qui.
static func sidestep(w: World, x: float, y: float, dx: float, dy: float, reach: float, half: float) -> Vector2:
	var p := w.player
	var along: float = (p.x - x) * dx + (p.y - y) * dy
	var lat: float = (p.x - x) * -dy + (p.y - y) * dx
	if along < -half or along > reach + half or absf(lat) >= half:
		return Vector2.ZERO
	var s := 1.0 if lat >= 0 else -1.0
	# Contro il muro non c'è posto: dall'altra parte.
	var left := half - absf(lat) + 2
	if not Rect2(w.ax0 + 6, w.ay0 + 6, w.ax1 - w.ax0 - 12, w.ay1 - w.ay0 - 12).has_point(Vector2(p.x - dy * s * left, p.y + dx * s * left)):
		s = -s
	return Vector2(-dy * s, dx * s)


## Le corse in arrivo, sue e delle reclute: [x, y, dx, dy, strada, mezza larghezza, tick alla partenza].
static func _rushes(w: World, b: BossState) -> Array:
	var out := []
	var e := w.boss
	if b.attack != "":
		var A: Dictionary = b.def().attacks[b.attack]
		if A.verb == "rally":
			var wind := int(A.windup) if b.rep == 0 else int(A.gap)
			if b.at >= wind - 6:
				out.append([e.x, e.y, b.aim_x, b.aim_y, float(A.speed) * (int(A.ticks) - maxi(0, b.at - wind)) / 60.0, e.def.radius + SimConst.PLAYER_R + 5, wind - b.at])
	for q in b.orders:
		if w.tick >= int(q.at) - int(q.wait) + REACT and w.tick < int(q.at) + int(q.ticks):
			for o in recruits(w, e):
				out.append([o.x, o.y, q.dx, q.dy, float(q.speed) * (int(q.ticks) - maxi(0, w.tick - int(q.at))) / 60.0, o.def.radius + SimConst.PLAYER_R + 5, int(q.at) - w.tick])
	return out


## Quanto manca al getto che ruota, in pixel lungo il cerchio: INF se è già passato o non arriva fin qui.
static func _sweep(w: World, b: BossState) -> float:
	if b.beam == null or b.attack == "" or b.def().attacks[b.attack].verb != "breath" or b.at < REACT:
		return INF
	var from := Vector2(w.player.x - w.boss.x, w.player.y - w.boss.y)
	var gap := wrapf(from.angle() - float(b.beam.ang), -PI, PI) * b.side * from.length()
	return gap if gap > -8 and from.length() < float(b.beam.len) + 12 else INF


static func away(w: World) -> Vector2:
	var b := _mine(w)
	if b == null:
		return Vector2.ZERO
	var to := Vector2.ZERO
	for q in _rushes(w, b):
		to += sidestep(w, q[0], q[1], q[2], q[3], q[4], q[5])
	for q in b.jets:
		if w.tick < int(q.t0) + REACT:
			continue
		for i in q.pts.size() - 1:
			var s := Vector2(q.pts[i][0], q.pts[i][1])
			var n := Vector2(q.pts[i + 1][0], q.pts[i + 1][1])
			var d := (n - s).normalized()
			to += sidestep(w, s.x, s.y, d.x, d.y, (n - s).length(), JET_R + SimConst.PLAYER_R + 4)
	var gap := _sweep(w, b)
	if gap < 34:
		# Con lo scatto pronto lo attraversa, altrimenti gli corre davanti.
		var ahead := Vector2(w.player.x - w.boss.x, w.player.y - w.boss.y).orthogonal().normalized() * -b.side
		to += ahead if w.player.dash_cd > 0 or gap > 16 else -ahead
	return to


static func hurry(w: World) -> bool:
	var b := _mine(w)
	if b == null:
		return false
	var p := w.player
	if _sweep(w, b) < 16 and b.beam.on:
		return true
	for q in _rushes(w, b):
		if q[6] < 3 and MathX.hypot(p.x - q[0], p.y - q[1]) < 42 and sidestep(w, q[0], q[1], q[2], q[3], q[4], q[5]) != Vector2.ZERO:
			return true
	return away(w) != Vector2.ZERO and b.jets.any(func(q): return int(q.at) - w.tick in range(0, 3))
