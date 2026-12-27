class_name PrimaVoce
## La Prima Voce (docs/plan/boss-redesign.md §25): sei tu, prima della nota. Suona i quattro Strumenti, poi le sue Voci rifanno
## tutto due battute dopo, dallo stesso punto; rifà la strada che hai appena fatto; e lascia in aria una nota accesa: colpirla in
## tempo è la risposta. Chiamata da boss_sys.gd, combat.gd, world.gd e bot.gd per chi ha `firstVoice` nei dati.
## Niente proiettili tranne le note del Riflesso: ogni colpo è un segno in BossState.cues con il suo contatore `n` (negativo =
## avviso, da 0 ferisce), così si legge a terra, resta sospeso durante una Fermata e le sue Voci lo ripetono uguale.

const VERBS := ["fork", "harp", "chime", "pulse", "reflect", "offer", "follow", "call", "quartet"]
## Il ritardo del canone: due battute, sempre, qualunque reliquia tu abbia.
const CANON := 60
const KEEP := 200
const NONE := -999
## Diapason: quanto le resta davanti, scatto massimo del primo e degli altri colpi, tick di scatto, durata del colpo.
const FORK_STOP := 28.0
const FORK_RUN := [200.0, 34.0, 34.0]
const FORK_DASH := 12
const FORK_ON := 5
## Arpa: note, passo del ventaglio, zig zag della distanza, raggio.
const HARP_N := 5
const HARP_STEP := 0.32
const HARP_NEAR := 30.0
const HARP_FAR := 14.0
const HARP_R := 22.0
## Campane: distanza da te e raggio.
const CHIME_FAR := 34.0
const CHIME_R := 44.0
const BURST_ON := 6
## Metronomo: lunghezza, mezza larghezza, quanto gira al tick, a che punto del battito si ferma, durata.
const BEAM_LONG := 220.0
const BEAM_HALF := 5.0
const BEAM_TURN := 2.2 / 60.0
const BEAM_LOCK := 8
const BEAM_ON := 5
## Il tuo passo: raggio di lei e delle sue Voci.
const STEP_R := 14.0
## Chiamata: velocità delle onde, mezzo spessore, mezzo varco (radianti), quando si spengono.
const WAVE_V := 110.0 / 60.0
const WAVE_FROM := 12.0
const WAVE_HALF := 4.0
const WAVE_HOLE := 0.5
const WAVE_END := 230.0


static func mine(w: World) -> BossState:
	var e := w.boss
	return e.boss if e != null and not e.dead and e.boss != null and e.boss.def().has("firstVoice") else null


## Quante delle sue Voci cantano con lei.
static func choir_n(b: BossState) -> int:
	return b.phase - 1 if b.transition <= 0 else b.phase - 2 if b.phase > 1 else 0


## Dov'era lei `ago` tick fa: [x, y, versoX, versoY, si muove, gesto].
static func was(b: BossState, ago: int) -> Array:
	return b.trace[maxi(0, b.trace.size() - 1 - ago)] if not b.trace.is_empty() else []


## Dov'è la sua Voce `k` (da 1): dove stava lei due battute fa per ognuna, o al suo posto quando canta una parte sua.
static func voice_at(b: BossState, k: int) -> Vector2:
	var q := was(b, CANON * k)
	var at := Vector2(q[0], q[1]) if not q.is_empty() else Vector2(240, 92)
	if b.seats.size() >= k and b.seat_k > 0:
		return at.lerp(b.seats[k - 1], b.seat_k)
	return at


static func performer(e: Enemy, who: int) -> Vector2:
	return Vector2(e.x, e.y) if who == 0 else voice_at(e.boss, who)


static func _player(w: World) -> Vector2:
	return Vector2(w.player.x, w.player.y)


static func _inside(w: World, at: Vector2, rim: float) -> Vector2:
	return Vector2(clampf(at.x, w.ax0 + rim, w.ax1 - rim), clampf(at.y, w.ay0 + rim, w.ay1 - rim))


static func _aim(from: Vector2, to: Vector2) -> Vector2:
	var d := to - from
	return d.normalized() if d.length() > 1 else Vector2.DOWN


# ─── I segni ────────────────────────────────────────────────────────────

## Aggiunge un segno suo e, con `echo`, quelli delle sue Voci: stesso posto, due battute dopo per ognuna.
static func _cue(w: World, b: BossState, c: Dictionary, warn: int, damage: float, who := 0, echo := true) -> void:
	c.merge({"n": -warn, "warn": warn, "damage": damage, "hit": false, "who": who})
	b.cues.append(c)
	if echo and who == 0:
		for k in range(1, choir_n(b) + 1):
			var r := c.duplicate()
			r.who = k
			r.n = -warn - CANON * k
			r.warn = warn + CANON * k
			r.damage = float(b.def().echoDamage)
			b.cues.append(r)
	var at: Vector2 = c.get("at", performer(w.boss, who))
	w.emit({"type": "cueWarn", "x": at.x, "y": at.y, "kind": c.kind, "who": who})


static func cue_on(c: Dictionary) -> int:
	match c.kind:
		"slash": return FORK_ON
		"beam": return BEAM_ON
		"notes": return 1
		"wave": return int((WAVE_END - WAVE_FROM) / WAVE_V)
	return BURST_ON


static func wave_r(c: Dictionary, n: int) -> float:
	return WAVE_FROM + WAVE_V * maxi(0, n)


## Il segno tocca questo punto? (`more` allarga: lo usa il bot.) L'onda dipende da a che punto è.
static func covers(c: Dictionary, at: Vector2, more := 0.0) -> bool:
	var reach := SimConst.PLAYER_R + more
	match c.kind:
		"slash":
			var d: Vector2 = at - c.at
			var m := d.length()
			return m < c.r + reach and (m < reach + 3 or absf(wrapf(d.angle() - c.dir.angle(), -PI, PI)) < c.half + reach / maxf(m, 8))
		"bloom":
			return c.pts.any(func(p): return at.distance_to(p) < HARP_R + reach)
		"bell":
			return at.distance_to(c.at) < CHIME_R + reach
		"beam":
			return Geometry2D.get_closest_point_to_segment(at, c.at + c.dir * 8, c.at + c.dir * BEAM_LONG).distance_to(at) < BEAM_HALF + reach
		"wave":
			var d: Vector2 = at - c.at
			var m := d.length()
			return absf(m - wave_r(c, c.n)) < WAVE_HALF + reach and absf(wrapf(d.angle() - c.a, -PI, PI)) > WAVE_HOLE - reach / maxf(m, 8)
	return false


static func _step_cues(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var at := _player(w)
	for c in b.cues:
		c.n += 1
		if c.n < 0:
			continue
		if c.n == 0:
			var from: Vector2 = c.get("at", performer(e, c.who))
			w.emit({"type": "cueHit", "x": from.x, "y": from.y, "kind": c.kind, "who": c.who})
			if c.kind == "notes":
				var a: float = c.dir.angle()
				for i in range(-1, 2):
					Combat.add_shot(w, {"x": from.x, "y": from.y, "vx": cos(a + i * float(c.fan)) * float(c.speed), "vy": sin(a + i * float(c.fan)) * float(c.speed), "damage": c.damage, "life": 420, "look": def.get("look", ""), "r": 3.0})
				continue
		if not c.hit and c.kind != "notes" and covers(c, at):
			var push := _aim(c.get("at", at + Vector2.UP), at)
			c.hit = Combat.hurt_player(w, c.damage, push.x, push.y, e) > 0
	b.cues = b.cues.filter(func(c): return c.n < cue_on(c))


# ─── La nota accesa ─────────────────────────────────────────────────────

## La nota si vede spenta per `dim` tick, poi si accende per `lit`: allora la si può colpire.
static func _place(w: World, b: BossState, at: Vector2, dim: int, lit: int, spent: int) -> void:
	_unplace(b)
	b.lit = {"at": at, "n": -dim, "dim": dim, "lit": lit, "spent": spent, "foe": null}
	w.emit({"type": "litDim", "x": at.x, "y": at.y})


static func _unplace(b: BossState) -> void:
	if not b.lit.is_empty() and b.lit.foe != null:
		b.lit.foe.dead = true
	b.lit = {}


static func _step_lit(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	if b.lit.is_empty():
		return
	b.lit.n += 1
	if b.lit.n == 0:
		b.lit.foe = EnemySys.create(w, def.note, b.lit.at.x, b.lit.at.y, 0, e.id)
		w.enemies.append(b.lit.foe)
		w.emit({"type": "litOn", "x": b.lit.at.x, "y": b.lit.at.y})
	elif b.lit.n >= int(b.lit.lit):
		w.emit({"type": "litOff", "x": b.lit.at.x, "y": b.lit.at.y})
		_unplace(b)


## Chiamata da Combat.hit_enemy: la nota non ha vita, risponde solo a un colpo di Strumento, tuo o di una tua Voce.
static func struck(w: World, k: Enemy, kind: String, src: int) -> void:
	var b := mine(w)
	if b == null or kind != "weapon" or b.lit.is_empty() or b.lit.foe != k:
		return
	b.answers += 1
	w.emit({"type": "litAnswer", "x": k.x, "y": k.y, "voice": src, "n": b.answers})
	b.spent = int(b.lit.spent)
	_quiet(w, b)
	b.attack = ""
	b.next = 30
	b.outcome = "ascolta"
	w.boss.state = "recover"


# ─── Chiamate da boss_sys.gd e world.gd ─────────────────────────────────

static func _quiet(w: World, b: BossState) -> void:
	b.cues = []
	b.follow = NONE
	b.beat_aim = false
	_unplace(b)
	for pr in w.projectiles:
		if not pr.friendly:
			pr.dead = true


## Cambio di fase o fine: non resta niente che ferisce.
static func fall(w: World, b: BossState) -> void:
	_quiet(w, b)
	b.outcome = ""
	b.seats = []
	b.seat_k = 0.0


## Il prossimo Strumento del giro: il primo è quello che hai in mano tu.
static func next_part(w: World, b: BossState) -> String:
	var parts: Array = b.def().parts
	var i := (maxi(0, GameData.WEAPON_IDS.find(w.weapon.id)) + b.part) % parts.size()
	b.part += 1
	return parts[i]


static func update(w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	var last := was(b, 0)
	var moving: bool = not last.is_empty() and MathX.hypot(e.x - last[0], e.y - last[1]) > 0.3
	var d := _aim(Vector2(e.x, e.y), _player(w))
	b.trace.append([e.x, e.y, d.x, d.y, moving, b.act])
	if b.trace.size() > KEEP:
		b.trace.pop_front()
	b.act = maxi(0, b.act - 1)
	b.seat_k = move_toward(b.seat_k, 1.0 if not b.seats.is_empty() and (b.attack == "quattro_parti" or b.attack == "chiamata" or b.outcome == "ascolta" and b.spent > 0) else 0.0, 1.0 / 24.0)
	if b.seat_k <= 0:
		b.seats = []
	if b.transition > 0:
		if b.phase == 3:
			# Alza la testa in mezzo alla stanza: da lì torna il colore.
			_glide(e, Vector2(240, 112), 120.0)
		return
	_step_cues(w, e, b, def)
	_step_lit(w, e, b, def)
	if b.spent <= 0 and b.attack == "":
		b.outcome = ""


static func _glide(e: Enemy, to: Vector2, speed: float) -> void:
	var at := Vector2(e.x, e.y).move_toward(to, speed / 60.0)
	e.x = at.x
	e.y = at.y


## Un attacco al suo tick `t`. Ritorna [vx, vy, finito].
static func verb(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, t: int) -> Array:
	var damage := MathX.jround(float(A.get("damage", 0)) * float(def.get("damageMul", 1.0)))
	var at := Vector2(e.x, e.y)
	e.state = "act" if b.cues.any(func(c): return c.who == 0 and c.n >= 0) else "windup"
	var walk := [0.0, 0.0]
	match A.verb:
		"fork":
			return [0.0, 0.0, _fork(w, e, b, A, t)]
		"harp":
			for i in int(A.count):
				if t == int(A.windup) + i * int(A.every):
					harp(w, b, at, 0, int(A.warn), damage)
			walk = _stroll(w, e)
			return [walk[0], walk[1], t > int(A.windup) + (int(A.count) - 1) * int(A.every) + int(A.warn) + 10]
		"chime":
			if t == int(A.windup):
				chime(w, b, 0, int(A.warn), damage)
			walk = _stroll(w, e)
			return [walk[0], walk[1], t > int(A.windup) + int(A.warn) + 2 * T.beat_ticks + 14]
		"pulse":
			return [0.0, 0.0, pulse(w, b, at, 0, int(A.count), damage, t)]
		"reflect":
			_glide(e, _inside(w, Vector2(2 * w.cx - w.player.x, w.player.y), 14), minf(240, 60 + t * 6.0))
			if t % int(A.every) == int(A.every) - int(A.warn) and t < int(A.lasts):
				_cue(w, b, {"kind": "notes", "dir": _aim(at, _player(w)), "speed": A.speed, "fan": A.fan}, int(A.warn), damage)
				b.act = 40
			return [0.0, 0.0, t >= int(A.lasts)]
		"offer":
			if t == 1:
				var d := _aim(at, _player(w))
				var to := _inside(w, at + d * float(A.far), 26)
				if to.distance_to(_player(w)) < 22:
					to = _inside(w, to + d.orthogonal() * 28, 26)  # Mai addosso a te: si deve vedere.
				_place(w, b, to if to.distance_to(at) > 24 else _inside(w, at - d * float(A.far), 26), int(A.windup), int(A.lit), int(A.listen))
			return [0.0, 0.0, t > int(A.windup) and b.lit.is_empty()]
		"follow":
			return [0.0, 0.0, _follow(w, e, b, A, t, damage)]
		"call":
			return [0.0, 0.0, _call(w, e, b, A, t, damage)]
		"quartet":
			return [0.0, 0.0, _quartet(w, e, b, A, t, damage)]
	return [0.0, 0.0, false]


## Mentre suona Arpa e Campane passeggia, come fai tu: ti gira attorno senza venirti addosso.
static func _stroll(w: World, e: Enemy) -> Array:
	var d := _player(w) - Vector2(e.x, e.y)
	var m := maxf(1, d.length())
	var v := d.orthogonal() / m * (1.0 if e.boss.slot % 2 else -1.0) + d / m * clampf((m - 105) / 60.0, -1, 1)
	return [v.x * 46, v.y * 46]


# ─── I quattro Strumenti ────────────────────────────────────────────────

static func _lunge(w: World, from: Vector2, run: float) -> Vector2:
	var to := _player(w)
	return _inside(w, from + _aim(from, to) * clampf(from.distance_to(to) - FORK_STOP, 0, run), 12)


static func slash(w: World, b: BossState, at: Vector2, who: int, big: bool, warn: int, damage: float) -> void:
	_cue(w, b, {"kind": "slash", "at": at, "dir": _aim(at, _player(w)), "r": 50.0 if big else 40.0, "half": 1.3 if big else 1.0, "big": big}, warn, damage, who)


## Diapason: tre colpi. Prima di ognuno ti viene addosso, poi si ferma e lo spicchio è già a terra.
static func _fork(w: World, e: Enemy, b: BossState, A: Dictionary, t: int) -> bool:
	var from := 1
	for i in 3:
		if t == from:
			b.hop_from = Vector2(e.x, e.y)
			var to := _lunge(w, b.hop_from, FORK_RUN[i])
			b.tx = to.x
			b.ty = to.y
			w.emit({"type": "girlDash", "x": e.x, "y": e.y})
		if t >= from and t <= from + FORK_DASH:
			var at: Vector2 = b.hop_from.lerp(Vector2(b.tx, b.ty), smoothstep(0, 1, float(t - from) / FORK_DASH))
			e.x = at.x
			e.y = at.y
		if t == from + FORK_DASH:
			slash(w, b, Vector2(e.x, e.y), 0, i == 2, int(A.warns[i]), MathX.jround(float(A.hits[i]) * float(b.def().get("damageMul", 1.0))))
			b.act = int(A.warns[i]) + 12
		from += FORK_DASH + int(A.warns[i]) + 6
	return t > from + 14


## Arpa: cinque note a ventaglio attorno a te. Restano, poi esplodono insieme.
static func harp(w: World, b: BossState, at: Vector2, who: int, warn: int, damage: float) -> void:
	var to := _player(w)
	var a := (to - at).angle()
	var pts := []
	for i in HARP_N:
		var far := at.distance_to(to) + (-HARP_NEAR if i % 2 else HARP_FAR)
		pts.append(at + Vector2.from_angle(a + (i - HARP_N / 2) * HARP_STEP) * maxf(24, far))
	_cue(w, b, {"kind": "bloom", "at": at, "pts": pts}, warn, damage, who)
	if who == 0:
		b.act = 24


## Campane: tre attorno a te, poi una per battuta nell'ordine in cui le ha piantate.
static func chime(w: World, b: BossState, who: int, warn: int, damage: float) -> void:
	var to := _player(w)
	var a: float = w.rng.combat.range_f(0, TAU)
	for i in 3:
		_cue(w, b, {"kind": "bell", "at": to + Vector2.from_angle(a + i * TAU / 3) * CHIME_FAR, "i": i}, warn + i * T.beat_ticks, damage, who)
	if who == 0:
		b.act = 24


## Metronomo: il raggio ti cerca, si ferma, e ferisce solo sul battito. `t` conta dall'inizio di questa parte.
static func pulse(w: World, b: BossState, at: Vector2, who: int, count: int, damage: float, t: int) -> bool:
	var a := (_player(w) - at).angle()
	if t == 1:
		b.angle = a + (0.8 if w.rng.combat.chance(0.5) else -0.8)
		b.beat_aim = true
		b.beam_who = who
	var k := t % T.beat_ticks
	if k < BEAM_LOCK:
		b.angle += clampf(wrapf(a - b.angle, -PI, PI), -BEAM_TURN * 2, BEAM_TURN * 2)
	var i := t / T.beat_ticks
	if k == BEAM_LOCK and i >= 1 and i <= count:
		_cue(w, b, {"kind": "beam", "at": at, "dir": Vector2.from_angle(b.angle)}, T.beat_ticks - BEAM_LOCK, damage, who)
		if who == 0:
			b.act = 30
	if i > count:
		b.beat_aim = false
		return k > 12
	return false


# ─── Il tuo passo, la Chiamata, Quattro parti ───────────────────────────

## Rifà la strada che hai fatto due battute fa. Le sue Voci vengono dietro.
static func _follow(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var f := w.rec.at(w.tick - CANON)
	var to := Vector2(f.x, f.y) if f != null else _player(w)
	var warn := int(A.windup)
	if t == 1:
		b.hop_from = Vector2(e.x, e.y)
		w.emit({"type": "followWarn", "x": e.x, "y": e.y})
	b.follow = t - warn
	if t <= warn:
		to = b.hop_from.lerp(to, smoothstep(0, 1, float(t) / warn))
	e.x = to.x
	e.y = to.y
	if t <= warn:
		return false
	for k in choir_n(b) + 1:
		if b.follow > CANON * k and step_hits(e, b, k, _player(w)):
			var d := _aim(performer(e, k), _player(w))
			Combat.hurt_player(w, damage if k == 0 else float(b.def().echoDamage), d.x, d.y, e)
	if b.follow >= int(A.lasts):
		b.follow = NONE
		return true
	return false


static func step_hits(e: Enemy, _b: BossState, k: int, at: Vector2, more := 0.0) -> bool:
	return performer(e, k).distance_to(at) < STEP_R + SimConst.PLAYER_R + more


static func _sit(b: BossState, seats: Array) -> void:
	b.seats = seats
	b.seat_k = maxf(b.seat_k, 0.01)


## Canta una strofa: tre onde con un varco, e la nota è accesa proprio nel varco. Senza risposta la frase continua.
static func _call(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	var to := Vector2(clampf(e.x, 140, 340), clampf(e.y, 100, 176))
	if t <= int(A.windup):
		_glide(e, to, 240.0)
		if t == int(A.windup):
			_sit(b, [_inside(w, Vector2(e.x - 44, e.y + 6), 14), _inside(w, Vector2(e.x + 44, e.y + 6), 14)])
		return false
	var verse := int(A.warn) + 2 * T.beat_ticks + int(A.lit) + 8
	var i := (t - int(A.windup) - 1) / verse
	var k := (t - int(A.windup) - 1) % verse
	if i >= int(A.count):
		return true
	if k == 0:
		b.rep = i + 1
		var at := Vector2(e.x, e.y)
		var a := (_player(w) - at).angle()
		var off: float = w.rng.combat.range_f(0.6, 1.2) * (1.0 if w.rng.combat.chance(0.5) else -1.0)
		var note := at + Vector2.from_angle(a + off) * float(A.far)
		if _inside(w, note, 26) != note:
			off = -off
			note = at + Vector2.from_angle(a + off) * float(A.far)
		for q in 3:
			_cue(w, b, {"kind": "wave", "at": at, "a": wrapf(a + off, -PI, PI), "i": q}, int(A.warn) + q * T.beat_ticks, damage, 0, false)
		_place(w, b, _inside(w, note, 20), int(A.warn) + 2 * T.beat_ticks, int(A.lit), int(A.listen))
		b.act = verse - 20
		w.emit({"type": "verse", "x": e.x, "y": e.y, "n": i})
	return false


## I quattro Strumenti in canone, uno ogni due battute: due lei, due le sue Voci.
static func _quartet(w: World, e: Enemy, b: BossState, A: Dictionary, t: int, damage: float) -> bool:
	if t == 1:
		b.order = [0, 1, 2, 3]
		for i in range(3, 0, -1):
			var j: int = w.rng.combat.int_below(i + 1)
			var q = b.order[i]
			b.order[i] = b.order[j]
			b.order[j] = q
		_sit(b, [Vector2(96, 78 if e.y > 138 else 196), Vector2(384, 78 if e.y > 138 else 196)])
	var done := true
	for i in 4:
		var k := t - int(A.windup) - i * int(A.every)
		if k <= 0:
			done = false
			continue
		var who: int = [0, 1, 0, 2][i]
		var from := performer(e, who)
		match int(b.order[i]):
			0:
				if k == 1:
					b.hop_from = from
					var to := _lunge(w, from, 260)
					b.tx = to.x
					b.ty = to.y
				if k <= FORK_DASH:
					var at: Vector2 = b.hop_from.lerp(Vector2(b.tx, b.ty), smoothstep(0, 1, float(k) / FORK_DASH))
					if who == 0:
						e.x = at.x
						e.y = at.y
					else:
						b.seats[who - 1] = at
				if k == FORK_DASH:
					slash(w, b, performer(e, who) if who == 0 else b.seats[who - 1], who, true, int(A.warn), damage)
				done = done and k > FORK_DASH + int(A.warn) + 8
			1:
				if k == 10:
					harp(w, b, from, who, 60, damage)
				done = done and k > 78
			2:
				if k == 10:
					chime(w, b, who, 60, damage)
				done = done and k > 138
			3:
				if k <= 4 * T.beat_ticks + 14:
					pulse(w, b, from, who, 3, damage, k)
					done = false
	if e.boss.cues.is_empty() and done:
		return true
	return false


# ─── Il bot ─────────────────────────────────────────────────────────────

static func _live(w: World) -> BossState:
	var b := mine(w)
	return b if b != null and b.transition <= 0 else null


## Dove andare per non essere colpiti (zero = nessun pericolo in vista). Dà pesi, non prova strade.
static func away(w: World) -> Vector2:
	var b := _live(w)
	if b == null:
		return Vector2.ZERO
	var at := _player(w)
	var best := Vector2.ZERO
	var low := 0.0
	var here := _danger(w, b, at, 0)
	if here <= 0:
		return Vector2.ZERO
	low = here
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		for far in [18.0, 36.0, 60.0]:
			var to: Vector2 = at + d * far
			if _inside(w, to, 8) != to:
				continue
			var v: float = _danger(w, b, to, int(far / T.player_speed * 60.0)) + far * 0.002
			if v < low - 0.0001:
				low = v
				best = d
	return best


static func _danger(w: World, b: BossState, at: Vector2, after: int) -> float:
	var sum := 0.0
	for c in b.cues:
		if c.kind == "notes" or c.n < -46:
			continue
		if c.kind == "wave":
			var d: Vector2 = at - c.at
			var a: float = absf(wrapf(d.angle() - c.a, -PI, PI))
			if wave_r(c, c.n) < d.length() + 8 and a > WAVE_HOLE - 0.12:
				sum += 0.5 + a * 0.2
		elif c.n < cue_on(c) and covers(c, at, 4):
			sum += 1.0 + maxf(0, after + c.n) * 0.02
	if b.follow > -40:
		for k in choir_n(b) + 1:
			if b.follow <= CANON * k - 40:
				continue
			for q in [0, 10, 20, 32]:
				# Dove passerà: la strada è la tua, quindi si sa.
				var f := w.rec.at(w.tick - CANON * (k + 1) + q)
				if f != null and at.distance_to(Vector2(f.x, f.y)) < STEP_R + SimConst.PLAYER_R + 6:
					sum += 0.6
	return sum


static func hurry(w: World) -> bool:
	var b := _live(w)
	if b == null:
		return false
	var at := _player(w)
	for c in b.cues:
		if c.kind == "wave":
			if c.n >= 0 and covers(c, at, 5):
				return true
		elif c.kind != "notes" and c.n in range(-5, 1) and covers(c, at):
			return true
	return b.follow > 0 and step_hits(w.boss, b, 0, at, 5)
