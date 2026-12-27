class_name Contrappeso
## Il Contrappeso (docs/plan/boss-redesign.md §20), mini-boss del Campanile: sull'altro piatto della bilancia si muove al contrario
## di te; contro un pilastro resta stordito, che si lanci lui o che ce lo tiri tu con la catena. Chiamato da boss_sys.gd e
## world.gd per chi ha `balance` nei dati; lo stato sta in BossState.

## Il perno della bilancia: ogni punto ha il suo opposto.
const PIVOT := Vector2(240, 138)
## Quanto del tuo passo ripete, al contrario; e quanto piano torna al punto opposto se resti fermo (px/s).
const SHARE := 0.8
const DRIFT := 20.0
const MARGIN := 14.0
## Oscillazione: quanto deve prenderlo in pieno un pilastro per fermarlo (oltre, ci scivola accanto).
const CORE := 8.0
## La catena: lunghezza, quanta parte dello strappo sposta lui quando cammini, quanto in fretta si riavvolge (px/tick),
## e lo spostamento massimo in un tick, per nessuno dei due.
const CHAIN := 120.0
const HEAVE := 0.6
const REEL := 1.5
const TUG := 6.0
## Strattone: più vicino di così non ti tira.
const NEAR := 16.0


static func twin(x: float, y: float) -> Vector2:
	return PIVOT * 2 - Vector2(x, y)


## Nasce dall'altra parte della bilancia: opposto alla porta da cui entri.
static func start(w: World) -> Dictionary:
	var at := twin(w.player.x, w.player.y)
	return {"x": clampf(at.x, w.ax0 + MARGIN, w.ax1 - MARGIN), "y": clampf(at.y, w.ay0 + MARGIN, w.ay1 - MARGIN)}


## Siete legati: dalla fine del cambio in poi.
static func chained(b: BossState) -> bool:
	return b.phase == 2 and b.transition <= 0


## Il pilastro fra i due, o Vector2.INF.
static func between(w: World, a: Vector2, z: Vector2) -> Vector2:
	for ob in w.obstacles:
		var at := Vector2(ob.x, ob.y)
		if Geometry2D.get_closest_point_to_segment(at, a, z).distance_to(at) < ob.r:
			return at
	return Vector2.INF


static func _crash(w: World, e: Enemy, b: BossState, ticks: int, how: String, at: Vector2) -> void:
	b.attack = ""
	b.chain = ""
	b.next = 30
	b.spent = ticks
	b.outcome = how
	b.path = PackedVector2Array()
	b.snag = Vector2.INF
	EnvSys.clear_hazards(w)
	e.state = "recover"
	w.emit({"type": "stoneCrash", "x": at.x, "y": at.y, "bx": e.x, "by": e.y, "how": how})


static func _cycle(b: BossState) -> int:
	return maxi(0, b.slot - 1) / int(b.def().phases[b.phase - 1].cycle.size())


# ─── Lo specchio ────────────────────────────────────────────────────────

static func _mirror(w: World, e: Enemy, step: Vector2) -> void:
	var move := -step.limit_length(TUG) * SHARE
	var home := twin(w.player.x, w.player.y) - Vector2(e.x, e.y)
	move += home.limit_length(DRIFT / 60.0)
	e.x = clampf(e.x + move.x, w.ax0 + MARGIN, w.ax1 - MARGIN)
	e.y = clampf(e.y + move.y, w.ay0 + MARGIN, w.ay1 - MARGIN)
	Combat.collide_arena(w, e, e.def.radius)


# ─── La catena ──────────────────────────────────────────────────────────

## `loose`: mentre corre, cade o tira lui, scorre libera e poi si riavvolge piano. `planted`: si è piantato, solo uno scatto lo smuove.
static func _pull(w: World, e: Enemy, b: BossState, step: Vector2, loose: bool, planted: bool) -> void:
	var p := w.player
	var d := Vector2(p.x - e.x, p.y - e.y)
	var far := d.length()
	if loose:
		b.leash = maxf(CHAIN, far)
		return
	b.leash = move_toward(b.leash, CHAIN, REEL)
	var over := far - b.leash
	if over > TUG:
		# Fermi per una Fermata, o una spinta di altri: niente strappi, si riavvolge da qui.
		b.leash = far - TUG
		over = TUG
	if over <= 0 or far < 1:
		return
	var dir := d / far
	var dash := p.state == "dash"
	# Chi cammina via divide il peso con lui; chi sta fermo o torna non viene spostato.
	var share := 1.0 if dash or step.dot(dir) <= 0.01 else HEAVE
	if planted and not dash:
		share = 0.0
	if share > 0:
		var to := Vector2(e.x, e.y) + dir * over * share
		if dash and b.spent <= 0 and b.caught != _cycle(b):
			for ob in w.obstacles:
				var hit := Vector2(ob.x - to.x, ob.y - to.y)
				if hit.length() < ob.r + e.def.radius and hit.normalized().dot(dir) > 0.3:
					b.caught = _cycle(b)
					_crash(w, e, b, int(b.def().stunned), "trascinato", Vector2(ob.x, ob.y))
					return
		e.x = to.x
		e.y = to.y
		Combat.collide_arena(w, e, e.def.radius)
		if dash and p.state_t == 1:
			w.emit({"type": "chainTug", "x": e.x, "y": e.y})
	if dash:
		return  # Lo scatto resta intero.
	d = Vector2(p.x - e.x, p.y - e.y)
	over = minf(d.length() - b.leash, TUG)
	if over > 0:
		p.x -= d.normalized().x * over
		p.y -= d.normalized().y * over
		Combat.collide_arena(w, p, SimConst.PLAYER_R)


# ─── Chiamate da boss_sys.gd e world.gd ─────────────────────────────────

## Cambio di fase o morte: niente resta a ferire o a tirare.
static func fall(w: World, e: Enemy, b: BossState) -> void:
	w.tolls = w.tolls.filter(func(r): return not r.has("boss"))
	EnvSys.clear_hazards(w)
	e.under = false
	b.path = PackedVector2Array()
	b.snag = Vector2.INF
	b.mark = {}
	b.outcome = ""
	b.caught = -1
	b.leash = CHAIN


static func update(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var at := Vector2(w.player.x, w.player.y)
	var step := at - b.was if b.was != Vector2.INF else Vector2.ZERO
	b.was = at
	if b.transition > 0:
		b.leash = maxf(CHAIN, at.distance_to(Vector2(e.x, e.y)))
		return
	if b.attack == "" and b.spent <= 0:
		b.outcome = ""
		if b.phase == 1:
			_mirror(w, e, step)
	if chained(b):
		var verb: String = def.attacks[b.attack].verb if b.attack != "" else ""
		var windup := int(def.attacks[b.attack].windup) if b.attack != "" else 0
		_pull(w, e, b, step, verb == "plumb" or b.at >= windup and verb != "", verb == "yank" or verb == "sway")
		b.was = Vector2(w.player.x, w.player.y)


static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> bool:
	var windup := int(A.windup)
	var damage := MathX.jround(float(A.damage) * float(def.get("damageMul", 1.0)))
	var p := w.player
	var k := t - windup
	e.state = "windup" if k < 0 else "act"
	match A.verb:
		"sway":
			return _sway(w, e, b, A, t, damage)
		"twins":
			var every := int(A.every)
			if k >= 0 and k % every == 0 and k / every < int(A.count):
				b.rep = k / every + 1
				var o := twin(p.x, p.y)
				for q in [Vector2(p.x, p.y), o]:
					EnvSys.add_hazard(w, "weight", q.x, q.y, float(A.radius), int(A.warn), 6, damage)
			return k >= (int(A.count) - 1) * every + int(A.warn) + 10
		"plumb":
			if t == 1:
				EnvSys.add_hazard(w, "plumb", p.x, p.y, float(A.radius), windup, 6, damage)
				b.mark = w.hazards[-1]
			if t <= windup - int(A.lock):
				b.mark.x = p.x
				b.mark.y = p.y
			e.under = t >= int(A.rise) and t < windup
			if k == 0:
				e.x = b.mark.x
				e.y = b.mark.y
				Combat.collide_arena(w, e, e.def.radius)
				e.px = e.x
				e.py = e.y
				b.outcome = "affondato"
				w.emit({"type": "stoneFall", "x": e.x, "y": e.y})
				Campanone.ring(w, e.x, e.y, MathX.jround(float(A.late) * float(def.get("damageMul", 1.0))))
			return k >= 6
		"yank":
			return _yank(w, e, b, def, A, t, damage)
	return false


static func _touch(w: World, e: Enemy, b: BossState, half: float, damage: float, dir: Vector2) -> void:
	if not b.hit and MathX.hypot(w.player.x - e.x, w.player.y - e.y) < half + SimConst.PLAYER_R * 0.5 and Combat.hurt_player(w, damage, dir.x, dir.y) != 0:
		b.hit = true


## Oscillazione: dritto fino al muro, un respiro, e indietro per la stessa strada.
static func _sway(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var windup := int(A.windup)
	if t <= windup - int(A.lock):
		b.angle = atan2(w.player.y - e.y, w.player.x - e.x)
		b.path = PackedVector2Array([Vector2(e.x, e.y)])
		b.path_at = -1
		if t == windup - int(A.lock):
			w.emit({"type": "swayLock", "x": e.x, "y": e.y})
	if t <= windup:
		return false
	var dir := Vector2.from_angle(b.angle)
	var by := float(A.speed) / 60.0
	if b.path_at < 0:
		var to := Vector2(e.x, e.y) + dir * by
		for ob in w.obstacles:
			var gap := Vector2(ob.x - to.x, ob.y - to.y)
			if gap.length() < ob.r + e.def.radius and absf(gap.cross(dir)) < CORE and gap.dot(dir) > 0:
				_crash(w, e, b, int(b.def().stunned), "stordito", Vector2(ob.x, ob.y))
				return false
		e.x = to.x
		e.y = to.y
		Combat.collide_arena(w, e, e.def.radius)
		b.path.append(Vector2(e.x, e.y))
		_touch(w, e, b, float(A.half), damage, dir)
		var r: float = e.def.radius + 0.01
		if e.x <= w.ax0 + r and dir.x < 0 or e.x >= w.ax1 - r and dir.x > 0 or e.y <= w.ay0 + r and dir.y < 0 or e.y >= w.ay1 - r and dir.y > 0:
			b.path_at = t
			b.hit = false
			w.emit({"type": "swayWall", "x": e.x, "y": e.y})
		return false
	var i := b.path.size() - 1 - (t - b.path_at - int(A.hold))
	if i >= b.path.size() - 1:
		return false
	i = maxi(i, 0)
	if i == b.path.size() - 2:
		w.emit({"type": "swayBack", "x": e.x, "y": e.y})
	e.x = b.path[i].x
	e.y = b.path[i].y
	_touch(w, e, b, float(A.half), damage, -dir)
	if i > 0:
		return false
	b.path = PackedVector2Array()
	return true


## Strattone: si pianta, ti tira verso di sé, abbatte i pugni. Con un pilastro in mezzo la catena si impiglia e ci va a sbattere lui.
static func _yank(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int, damage: float) -> bool:
	var windup := int(A.windup)
	var p := w.player
	var haul := int(A.haul)
	if b.snag != Vector2.INF:
		var gap := b.snag - Vector2(e.x, e.y)
		if gap.length() < 12 + e.def.radius + TUG:
			_crash(w, e, b, int(def.stunned), "impigliato", b.snag)
			return false
		e.x += gap.normalized().x * TUG
		e.y += gap.normalized().y * TUG
		return false
	if t == 1:
		EnvSys.add_hazard(w, "fists", e.x, e.y, float(A.radius), windup + haul + int(A.after), 6, damage)
		b.mark = w.hazards[-1]
	b.mark.x = e.x  # Uno scatto a catena tesa lo smuove anche adesso.
	b.mark.y = e.y
	if t == windup:
		var post := between(w, Vector2(e.x, e.y), Vector2(p.x, p.y))
		if post != Vector2.INF:
			b.snag = post
			b.mark = {}
			EnvSys.clear_hazards(w)
			w.emit({"type": "chainSnag", "x": post.x, "y": post.y})
			return false
		w.emit({"type": "chainPull", "x": e.x, "y": e.y})
	if t > windup and t <= windup + haul and p.state != "dash":
		var d := Vector2(e.x - p.x, e.y - p.y)
		if d.length() > NEAR:
			p.x += d.normalized().x * float(A.pull) / 60.0
			p.y += d.normalized().y * float(A.pull) / 60.0
			Combat.collide_arena(w, p, SimConst.PLAYER_R)
			b.was = Vector2(p.x, p.y)
	if t == windup + haul + int(A.after):
		w.emit({"type": "stoneFists", "x": e.x, "y": e.y})
	return t >= windup + haul + int(A.after) + 16


# ─── Il bot ─────────────────────────────────────────────────────────────

## Da che parte togliersi: di lato dalla corsa, lontano dallo strattone (zero = nessun pericolo).
static func away(w: World) -> Vector2:
	var e := w.boss
	if e == null or e.dead or e.boss == null or not e.boss.def().has("balance") or e.boss.attack == "":
		return Vector2.ZERO
	var b: BossState = e.boss
	var A: Dictionary = b.def().attacks[b.attack]
	var from := Vector2(w.player.x - e.x, w.player.y - e.y)
	if A.verb == "sway" and b.at > 20 and not b.path.is_empty():
		var dir := Vector2.from_angle(b.angle)
		var foot := Vector2(w.player.x, w.player.y) - b.path[0]
		var off := dir.cross(foot)
		if foot.dot(dir) > -10 and absf(off) < float(A.half) + 12:
			var out := dir.orthogonal() * (1.0 if off < 0 else -1.0)
			# Verso il lato con più spazio, se è quasi in mezzo.
			var at := Vector2(w.player.x, w.player.y) + out * 40
			if absf(off) < 6 and not Rect2(w.ax0, w.ay0, w.ax1 - w.ax0, w.ay1 - w.ay0).has_point(at):
				out = -out
			return out
	elif A.verb == "yank" and b.snag == Vector2.INF and b.at > 14 and from.length() < CHAIN - 6:
		return from.normalized()
	return Vector2.ZERO
