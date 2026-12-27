class_name SilenzioView
## La stanza finale (docs/plan/boss-redesign.md §24): il coro in controluce, le bocche che si chiudono, la nota tenuta con il suo
## varco, l'orma, i puntini delle risposte, l'Ombra, il segno della corona e l'ultima linea. Chiamata da boss_view.gd,
## world_view.gd e fx.gd; arte da art/aseprite/silenzio_boss.lua. Solo disegno.

const ID := "silenzio"
const PINK := Color("#ff5a7a")
const BLUE := Color("#6fd6ff")
const INK := Color("#080a14")
const BONE := Color("#d8d4c8")
const CHALK := Color("#5a5850")
const NOTE := Color("#fffaf0")
const CELL := Vector2(40, 58)
const BIG := Vector2(64, 84)
const FOOT := 93.0
## Il coro: coppie dal bordo verso il centro. x della figura di sinistra, l'altra è allo specchio.
const BACK := [34.0, 70.0, 106.0, 141.0, 175.0, 207.0]
const FRONT := [52.0, 91.0, 129.0, 164.0, 197.0]
const BACK_FOOT := 77.0
const FRONT_FOOT := 90.0
## A che vita tace ogni coppia (0 = tace nel cambio di fase). Le ultime due davanti restano finché può.
const BACK_HUSH := [0.93, 0.86, 0.79, 0.0, 0.0, 0.0]
const FRONT_HUSH := [0.56, 0.45, 0.0, 0.22, 0.11]
const SHUTS := 4
## Addio: la linea parte, arriva in fondo, tacciono lui e il suono, il coro sparisce nel nero.
const LAST_FROM := 24
const LAST_TO := 214
const EMPTY := 226
const GONE := 296
const LOW := 98.0

static var _end := -1
static var _tick := -1
static var _shut := {}
static var _hit := {}
static var _shake := 0
static var _snap: Array = []
static var _shards: Array = []
static var _marks: Array = []
static var _pip_at := -99
static var _titled := -1
static var _cast: Array = []
static var _cast_key := ""
static var _back_at := -99


static func reset() -> void:
	_end = -1
	_tick = -1
	_shut = {}
	_hit = {}
	_shake = 0
	_snap = []
	_shards = []
	_marks = []
	_pip_at = -99
	_titled = -1
	_back_at = -99


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and RoomEnv.template(w) == Silenzio.ROOM


static func boss(w: World) -> Enemy:
	return w.boss if w.boss != null and w.boss.boss != null and w.boss.boss.id == ID else null


## Tick dalla sua fine, -1 se è vivo, 9999 quando la stanza è vuota.
static func after(w: World) -> int:
	var e := boss(w)
	if e != null and not e.dead:
		return -1
	if _end < 0 or w.boss != null and e == null:
		return 9999
	return w.tick - _end


static func _change(b: BossState) -> int:
	return int(b.def().phases[b.phase - 1].transition) - b.transition if b.transition > 0 else -1


static func halted(w: World) -> bool:
	var e := boss(w)
	return e != null and not e.dead and e.boss.halt > 0


## La musica tace nel Punto coronato, quando lui prende fiato, e alla fine.
static func hushed(w: World) -> bool:
	if not here(w):
		return false
	var t := after(w)
	return t >= 0 and t < 9999 or halted(w) or t < 0 and boss(w).boss.outcome == "respiro"


# ─── Chi canta ancora ───────────────────────────────────────────────────

## Chi c'è nel coro: sei sagome a rotazione e, in due posti, qualcuno del Sagrato. Dal seme della partita.
static func cast(w: World) -> Array:
	if _cast_key != w.seed_text:
		_cast_key = w.seed_text
		var r := Rng.new(Rng.hash_string(w.seed_text + "::coro"))
		_cast = []
		for i in 22:
			_cast.append((i * 5 + i / 6 + int(r.next() * 2)) % 6)
		# Tutti e due nella fila davanti, uno per lato, dove si vedono bene.
		var a := int(r.next() * 5)
		_cast[12 + int(r.next() * 4) * 2] = 6 + a
		_cast[13 + int(r.next() * 4) * 2] = 6 + (a + 1 + int(r.next() * 4)) % 5
	return _cast


## La figura `i` (0–11 fila dietro, 12–21 davanti; pari a sinistra) tiene ancora la nota?
static func sings(w: World, i: int) -> bool:
	var e := boss(w)
	if e == null or e.dead:
		return false
	var b: BossState = e.boss
	var t := _change(b)
	var back := i < 12
	var j := i / 2 if back else (i - 12) / 2
	var at: float = BACK_HUSH[j] if back else FRONT_HUSH[j]
	if at > 0:
		return e.hp / e.max_hp > at
	var when := 2 if back else 3
	if b.phase != when or t < 0:
		return b.phase < when
	# Una alla volta, dai lati al centro, prima a sinistra e poi a destra.
	return t < (24 + (j - 3) * 26 + (i % 2) * 12 if back else 40 + (i % 2) * 20)


static func voices_left(w: World) -> float:
	var n := 0
	for i in 22:
		if sings(w, i):
			n += 1
	return n / 22.0


static func _spot(i: int) -> Vector2:
	var back := i < 12
	var j := i / 2 if back else (i - 12) / 2
	var x: float = BACK[j] if back else FRONT[j]
	return Vector2(x if i % 2 == 0 else 480 - x, BACK_FOOT if back else FRONT_FOOT)


static func _step(w: World) -> void:
	if _tick == w.tick:
		return
	if _tick > w.tick:
		reset()
	var fresh := _tick < 0
	_tick = w.tick
	_shake = maxi(0, _shake - 1)
	for i in 22:
		var k: float = _shut.get(i, 0.0)
		_shut[i] = 0.0 if sings(w, i) else 5.0 if fresh else minf(5, k + 1.0 / SHUTS)
	for s in _shards:
		s.at += s.v
		s.v *= 0.95
		s.v.y += 0.02
	_shards = _shards.filter(func(s): return w.tick - s.t0 < 44)
	_marks = _marks.filter(func(m): return w.tick - m.t0 < 26)
	var e := boss(w)
	if e != null and not e.dead:
		_snap = e.boss.lines.duplicate()


# ─── Il coro ────────────────────────────────────────────────────────────

static func _glow_mix(w: World) -> Array:
	var e := boss(w)
	var t := after(w)
	if t >= 0:
		return [0.0, 0.0, clampf(1 - (t - EMPTY) / 60.0, 0, 1)]
	var c := _change(e.boss)
	var k := 1.0 if c < 0 else smoothstep(20, 120, c)
	match e.boss.phase:
		1: return [1.0, 0.0, 0.0]
		2: return [1 - k, k, 0.0]
	return [0.0, 1 - k, k]


static func _figure(c: CanvasItem, w: World, i: int, fade: float) -> void:
	var at := _spot(i)
	var row: int = cast(w)[i]
	var back := i < 12
	var to := Rect2(at.x - 20, at.y - CELL.y, CELL.x, CELL.y)
	if i % 2:
		to.size.x = -CELL.x
	var tex := BossView._load("silenzio_coro.png")
	var col := int(_shut.get(i, 0.0)) + (6 if back else 0)
	c.draw_texture_rect_region(tex, to, Rect2(col * CELL.x, row * CELL.y, CELL.x, CELL.y), Color(1, 1, 1, fade))
	var f: int = 10 - (w.tick - int(_hit.get(i, -99)))
	if f > 0:
		c.draw_texture_rect_region(tex, to, Rect2((13 if back else 12) * CELL.x, row * CELL.y, CELL.x, CELL.y), Color(1, 1, 1, fade * f / 10.0))


static func _center(c: CanvasItem, w: World, fade: float) -> void:
	var e := boss(w)
	var t := after(w)
	var row := 0
	var f := 0
	if t >= 0:
		row = 3
		f = clampi((t - LAST_TO) / 8, 0, 5)
	elif e.boss.phase == 3 and e.boss.outcome == "respiro":
		row = 2
		f = clampi((int(e.boss.def().attacks.respiro.spent) - e.boss.spent) / 13, 0, 7)
	elif e.boss.outcome == "spezzata" and e.boss.spent > 0:
		# La nota è spezzata: per un momento la bocca si chiude anche a lui.
		row = 1
		f = mini(3, mini((int(e.boss.def().broken) - e.boss.spent) / 5, e.boss.spent / 4))
	var tex := BossView._load("boss2_silenzio.png")
	var to := Rect2(208, FOOT - BIG.y, BIG.x, BIG.y)
	c.draw_texture_rect_region(tex, to, Rect2(f * BIG.x, row * BIG.y, BIG.x, BIG.y), Color(1, 1, 1, fade))
	var h: int = 10 - (w.tick - int(_hit.get(22, -99)))
	if h > 0:
		c.draw_texture_rect_region(tex, to, Rect2(0, 4 * BIG.y, BIG.x, BIG.y), Color(1, 1, 1, fade * h / 10.0))


## I tre puntini, sul petto della figura di mezzo.
static func _pips(c: CanvasItem, w: World, b: BossState) -> void:
	var tex := BossView._load("silenzio_fx.png")
	var broken := b.outcome == "spezzata" and b.spent > 0
	for i in Silenzio.ANSWERS:
		var on := i < b.answers or broken and b.spent % 16 < 10
		var up := 2 if i == b.answers - 1 and w.tick - _pip_at < 8 else 0
		c.draw_texture_rect_region(tex, Rect2(222 + i * 12, 50 - up, 12, 12), Rect2(80 if on else 92, 6, 12, 12))


static func _choir(c: CanvasItem, w: World) -> void:
	var t := after(w)
	if t > GONE:
		return
	var glow := BossView._load("silenzio_glow.png")
	var mix := _glow_mix(w)
	for r in 3:
		if mix[r] > 0:
			c.draw_texture_rect_region(glow, Rect2(16, 22, 448, 74), Rect2(0, r * 74, 448, 74), Color(1, 1, 1, mix[r]))
	for i in 22:
		_figure(c, w, i, 1.0 if t < 0 else clampf(1 - (t - EMPTY + 16 - absf(_spot(i).x - 240) / 12.0) / 34.0, 0, 1))
	_center(c, w, 1.0 if t < 0 else clampf((GONE - t) / 40.0, 0, 1))
	# Il gradino: da qui in su non si cammina.
	for x in range(18, 462, 6):
		var h := RoomEnv.h01(x * 1.31)
		if h > 0.2:
			c.draw_rect(Rect2(x, 93, 3 + int(h * 3), 1), Color(CHALK, (0.4 + 0.5 * h) * (1.0 if t < 0 else clampf((GONE - t) / 40.0, 0, 1))))


# ─── La nota ────────────────────────────────────────────────────────────

## Un tratto della nota da `a` a `b` (dritto, orizzontale o verticale): anima bianca, bordo rosa per `hot`, tremito di un pixel.
static func _strip(c: CanvasItem, tick: int, vert: bool, at: float, a: float, b: float, hot: float, core := 1.0) -> void:
	if b - a < 1:
		return
	var put := func(from: float, to: float, y: float, half: int, col: Color) -> void:
		var p := Vector2(y - half, from) if vert else Vector2(from, y - half)
		var s := Vector2(half * 2 + 1, to - from) if vert else Vector2(to - from, half * 2 + 1)
		c.draw_rect(Rect2(p, s), col)
	var y := roundf(at)
	a = roundf(a)
	b = roundf(b)
	if hot > 0:
		put.call(a, b, y, 7, Color(PINK, 0.13 * hot))
		put.call(a, b, y, 4, Color(PINK, 0.8 * hot))
	else:
		put.call(a, b, y, 3, Color(BONE, 0.13 * core))
	var amp := 2.0 if _shake > 0 else 1.0
	var chance := 0.55 if _shake > 0 else 0.16
	var x := a
	while x < b:
		var h := RoomEnv.h01(x * 0.77 + floorf(tick / 3.0) * 3.1)
		var end := minf(b, x + 7)
		put.call(x, end, y + (roundf((h / chance - 0.5) * 2 * amp) if h < chance else 0.0), 1, Color(NOTE, core))
		x = end


## Una stanghetta del varco.
static func _post(c: CanvasItem, vert: bool, at: float, along: float, col: Color) -> void:
	var p := Vector2(roundf(at), roundf(along)) if vert else Vector2(roundf(along), roundf(at))
	var s := Vector2(17, 2) if vert else Vector2(2, 17)
	c.draw_rect(Rect2(p - (s / 2).floor() - Vector2.ONE, s + Vector2(2, 2)), INK)
	c.draw_rect(Rect2(p - (s / 2).floor(), s), col)


static func _path(c: CanvasItem, pts: PackedVector2Array, hot: float, core := 1.0) -> void:
	if pts.size() < 2:
		return
	if hot > 0:
		c.draw_polyline(pts, Color(PINK, 0.13 * hot), 15.0)
		c.draw_polyline(pts, Color(PINK, 0.8 * hot), 9.0)
	else:
		c.draw_polyline(pts, Color(BONE, 0.13 * core), 7.0)
	c.draw_polyline(pts, Color(NOTE, core), 3.0)


## Tu e la tua orma siete tutti e due nel varco di questa linea?
static func both_in(w: World, L: Dictionary) -> bool:
	var was := Silenzio.print_at(w)
	if L.judged or was == Vector2.INF or not L.kind in ["bar", "crown"]:
		return false
	var at := Vector2(w.player.x, w.player.y)
	var o := Silenzio.off(L, at, L.n)
	if o[1] > o[2]:
		return false
	return Silenzio._answered(w, L, at, o)


static func _bar(c: CanvasItem, w: World, L: Dictionary, hot: float) -> void:
	var n: int = L.n
	var at: float = Silenzio.bar_at(L, n, 0) - (L.amp * sin(n / 14.0) if L.amp > 0 else 0.0)
	var gap := Silenzio.gap_at(L, n)
	var ends := [[L.lo, gap - L.gap / 2], [gap + L.gap / 2, L.hi]]
	if L.short:
		ends = [[maxf(L.lo, L.mid - L.half), minf(L.hi, L.mid + L.half)]]
	var core := 1.0 if n >= 0 else 0.55 + 0.45 * (1.0 + n / float(L.warn))
	for s in ends:
		if L.amp > 0:
			var pts := PackedVector2Array()
			var x: float = s[0]
			while x < s[1] + 5:
				var u: float = minf(x, s[1])
				var y := roundf(Silenzio.bar_at(L, n, u))
				pts.append(Vector2(y, u) if L.vert else Vector2(u, y))
				x += 6
			_path(c, pts, hot, core)
		else:
			_strip(c, w.tick, L.vert, at, s[0], s[1], hot, core)
	var col := BLUE if both_in(w, L) else BONE
	if L.short:
		for u in [ends[0][0], ends[0][1]]:
			_post(c, L.vert, at, u, col)
	else:
		for u in [gap - L.gap / 2, gap + L.gap / 2]:
			_post(c, L.vert, Silenzio.bar_at(L, n, u), u, col)
	if n < 0:
		# Da che parte andrà: tre punte che si accendono in fila.
		var k := (w.tick / 6) % 4
		for i in 3:
			for u in ([lerpf(L.lo, gap - L.gap / 2, 0.5), lerpf(gap + L.gap / 2, L.hi, 0.5)] if not L.short else [L.mid]):
				var y: float = at + L.s * (12 + i * 7)
				for q in range(-3, 4):
					var p := Vector2(y + L.s * (3 - absi(q)), u + q) if L.vert else Vector2(u + q, y + L.s * (3 - absi(q)))
					c.draw_rect(Rect2(p.floor(), Vector2.ONE), Color(NOTE, 0.85 if i == k else 0.28))


static func _circle(c: CanvasItem, w: World, L: Dictionary, hot: float) -> void:
	var n: int = L.n
	var r := Silenzio.crown_r(L, n)
	var core := 1.0 if n >= 0 else 0.55 + 0.45 * (1.0 + n / float(L.warn))
	var from := 0.0
	var arc := TAU
	if L.kind == "crown":
		from = L.a + L.turn * maxi(0, n) + L.gap / 2
		arc = TAU - L.gap
	var pts := PackedVector2Array()
	var m := maxi(16, int(r * arc / 7))
	for i in m + 1:
		var a := from + arc * i / m
		pts.append(L.c + Vector2.from_angle(a) * (r + (1.0 if RoomEnv.h01(i * 0.9 + floorf(w.tick / 3.0)) < 0.1 else 0.0)))
	_path(c, pts, hot, core)
	if L.kind == "crown":
		var col := BLUE if both_in(w, L) else BONE
		for a in [from, from + arc]:
			var d := Vector2.from_angle(a)
			c.draw_line(L.c + d * (r - 10), L.c + d * (r + 10), INK, 4.0)
			c.draw_line(L.c + d * (r - 9), L.c + d * (r + 9), col, 2.0)


## Cinque canne: prima un filo dal soffitto, poi la nota che cade a colonna.
static func _reeds(c: CanvasItem, w: World, L: Dictionary) -> void:
	var k: float = 1.0 + L.n / float(L.warn) if L.n < 0 else 1.0
	for x in L.xs:
		var r := Rect2(roundf(x) - Silenzio.REED_HALF, Silenzio.TOP, Silenzio.REED_HALF * 2, w.ay1 - Silenzio.TOP)
		if L.n < 0:
			c.draw_rect(r, Color(PINK, 0.08 + 0.16 * k))
			for e in [r.position.x, r.end.x - 1]:
				c.draw_rect(Rect2(e, r.position.y, 1, r.size.y), Color(PINK, 0.4 + 0.5 * k))
			c.draw_rect(Rect2(roundf(x), r.position.y, 1, r.size.y * k), Color(NOTE, 0.75))
			for y in range(int(r.position.y) + 18, int(r.position.y + r.size.y * k), 34):
				c.draw_rect(Rect2(roundf(x) - 2, y, 5, 1), Color(NOTE, 0.75))
		else:
			var a: float = 1.0 - L.n / float(Silenzio.REED_ON + 1)
			c.draw_rect(r, Color(PINK, 0.8 * a))
			c.draw_rect(r.grow_individual(-3, 0, -3, 0), Color(NOTE, a))


static func _heat(b: BossState, L: Dictionary) -> float:
	if b.halt > 0:
		# Ferma non ferisce. Nell'ultima battuta il rosa torna a pulsare: sta per ripartire.
		return 0.0 if b.halt > T.beat_ticks else 0.7 * float((b.halt / 5) % 2)
	return 1.0 if L.n >= 0 else 0.75 * (1.0 + L.n / float(L.warn))


static func _lines(c: CanvasItem, w: World, b: BossState) -> void:
	for L in b.lines:
		match L.kind:
			"bar": _bar(c, w, L, _heat(b, L))
			"reeds": _reeds(c, w, L)
			_: _circle(c, w, L, _heat(b, L))
	if b.lines.is_empty() and b.spent <= 0 and (b.attack == "" or b.attack == "ombra") and b.transition <= 0:
		_resting(c, w, b, 0.45)


## Tra una mossa e l'altra la nota riposa dove si è fermata. In fase 3 non arriva più ai muri.
static func _resting(c: CanvasItem, w: World, b: BossState, a: float) -> void:
	var v: bool = b.rest.vert
	var at: float = [[Silenzio.TOP + 3, w.ay1 - 4], [w.ax0 + 3, w.ax1 - 4]][int(v)][int(b.rest.side)]
	var lo := Silenzio.TOP if v else w.ax0
	var hi := w.ay1 if v else w.ax1
	if b.phase == 3:
		var mid := (lo + hi) / 2
		lo = maxf(lo, mid - Silenzio.SHORT_HALF)
		hi = minf(hi, mid + Silenzio.SHORT_HALF)
	_strip(c, w.tick, v, at, lo, hi, 0.0, a)


## Cambio 2: la nota si stacca dai muri e si accorcia.
static func _shrinking(c: CanvasItem, w: World, b: BossState) -> void:
	var t := _change(b)
	if t < 0:
		return
	var k := smoothstep(30, 140, t) if b.phase == 3 else 0.0
	var half := lerpf(224, Silenzio.SHORT_HALF, k)
	_strip(c, w.tick, false, Silenzio.TOP + 3, 240 - half, 240 + half, 0.0, 0.8)


static func _print(c: CanvasItem, w: World, b: BossState) -> void:
	var at := Silenzio.print_at(w)
	if at == Vector2.INF:
		return
	var on := b.lines.any(func(L): return both_in(w, L))
	var col := BLUE if on else BONE
	var p := at.round() + Vector2(0, 5)
	var a := 0.9 if on else 0.55
	WorldView._ellipse(c, p.x, p.y, 8, 4, null, Color(col, a))
	c.draw_rect(Rect2(p.x - 3, p.y - 1, 2, 2), Color(col, a))
	c.draw_rect(Rect2(p.x + 2, p.y, 2, 2), Color(col, a))


static func _rays(c: CanvasItem, b: BossState) -> void:
	for r in b.rays:
		var a: Vector2 = r.at + r.dir * 6
		var z: Vector2 = r.at + r.dir * Silenzio.RAY_LONG
		var side: Vector2 = r.dir.orthogonal() * Silenzio.RAY_HALF
		if r.n < 0:
			var k: float = 1.0 + r.n / float(Silenzio.RAY_WARN)
			c.draw_line(a, z, Color(PINK, 0.12 + 0.2 * k), Silenzio.RAY_HALF * 2)
			c.draw_line(a + side, z + side, Color(PINK, 0.5 + 0.4 * k), 1.0)
			c.draw_line(a - side, z - side, Color(PINK, 0.5 + 0.4 * k), 1.0)
			c.draw_line(a, a.lerp(z, k), Color(NOTE, 0.8), 1.0)
		else:
			var f: float = 1.0 - r.n / float(Silenzio.RAY_ON)
			c.draw_line(a, z, Color(PINK, 0.85 * f), Silenzio.RAY_HALF * 2)
			c.draw_line(a, z, Color(NOTE, f), Silenzio.RAY_HALF)


static func _farewell(c: CanvasItem, w: World, t: int) -> void:
	if t < LAST_FROM or t > LAST_TO + 14:
		return
	# Scende piano fino in fondo e non fa niente a nessuno.
	var y := lerpf(Silenzio.TOP + 3, w.ay1 - 2, clampf((t - LAST_FROM) / float(LAST_TO - LAST_FROM), 0, 1))
	var half := lerpf(Silenzio.SHORT_HALF, 224, smoothstep(LAST_FROM, LAST_FROM + 40, t))
	_strip(c, w.tick, false, y, 240 - half, 240 + half, 0.0, clampf((LAST_TO + 14 - t) / 14.0, 0, 1))


static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var t := after(w)
	if t == 9999:
		return
	_step(w)
	_choir(c, w)
	if t >= 0:
		_farewell(c, w, t)
	else:
		var b: BossState = boss(w).boss
		_pips(c, w, b)
		_print(c, w, b)
		_rays(c, b)
		_shrinking(c, w, b)
		_lines(c, w, b)
		if not b.shade.is_empty():
			# Sotto a tutti: da fermi l'Ombra sta proprio dove sei tu, e non deve coprirti.
			_draw_shade(c, w, b.shade, v._hero_id(), v._blit)
	for s in _shards:
		var k := 1.0 - (w.tick - int(s.t0)) / 44.0
		c.draw_rect(Rect2((s.at as Vector2).round(), Vector2(s.l, 2) if not s.vert else Vector2(2, s.l)), Color(BLUE.lerp(NOTE, k), k))
	for m in _marks:
		var k := (w.tick - int(m.t0)) / 26.0
		WorldView._ellipse(c, m.at.x, m.at.y + 4, 8 + 22 * k, 4 + 11 * k, null, Color(BLUE, 1 - k), 2.0)


## Sopra tutti: il segno della corona, mentre è tutto fermo.
static func draw_front(c: CanvasItem, w: World) -> void:
	if not here(w) or not halted(w):
		return
	var left: int = boss(w).boss.halt
	if left <= T.beat_ticks and (left / 5) % 2:
		return
	c.draw_texture_rect_region(BossView._load("silenzio_fx.png"), Rect2(220, 104, 40, 24), Rect2(40, 0, 40, 24))


## L'Ombra: la sagoma della tua prima Voce, nera, coi tre colpi che la liberano.
static func _draw_shade(c: CanvasItem, w: World, s: Dictionary, hero: String, blit: Callable) -> void:
	var k: Enemy = s.foe
	var v = w.voices[0] if not w.voices.is_empty() else w.player
	var anim := hero.trim_prefix("char_")
	var moving := MathX.hypot(k.x - k.px, k.y - k.py) > 0.25
	var at := Vector2(k.x, k.y).round()
	if PixelArt.has_hero_anim(anim):
		var f := PixelArt.hero_frame_index("walk" if moving else "idle", w.tick * 1000.0 / 60.0)
		var rim := PixelArt.hero_frame_at(anim, f, "#ffffff" if k.flash > T.flash_ticks - 3 else "#6fd6ff", Facing.row(v))
		for o in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
			blit.call(c, rim, at.x + o[0], at.y + 5 + o[1], Facing.side(v), 1.0, 1.0, Color(1, 1, 1, 0.9))
		blit.call(c, PixelArt.hero_frame_at(anim, f, "#050507", Facing.row(v)), at.x, at.y + 5, Facing.side(v), 1.0, 1.0, Color.WHITE)
	for i in Silenzio.SHADE_HITS:
		var p := Vector2(at.x - 8 + i * 6, at.y - 34)
		c.draw_rect(Rect2(p - Vector2.ONE, Vector2(6, 5)), INK)
		c.draw_rect(Rect2(p, Vector2(4, 3)), Color("#2b3c49") if i < s.hits else BLUE)


## La Voce `i` adesso è nera: è l'Ombra (la disegna draw_shade), o tacciono tutte per il cambio di fase.
static func shaded(w: World, i: int) -> bool:
	var e := boss(w)
	return i == 0 and e != null and not e.dead and not e.boss.shade.is_empty()


static func blackened(w: World, v: Voice) -> bool:
	return w.tick < v.faded and here(w)


# ─── Suono, titoli, effetti ─────────────────────────────────────────────

static func title_due(w: World) -> String:
	if not here(w) or after(w) >= 0:
		return ""
	var b: BossState = boss(w).boss
	if _change(b) != (90 if b.phase == 2 else 100) or _titled == w.tick:
		return ""
	_titled = w.tick
	return "banner.silenzio%d" % b.phase


static func notes(w: World) -> Array:
	if not here(w) or after(w) == 9999:
		return []
	var out := []
	var t := after(w)
	if t >= 0:
		# Resta la nota da sola, finché la linea arriva in fondo. Poi niente.
		if t < LAST_TO - 30 and t % 30 == 0:
			out.append([LOW * 2, 1.4, "sine", 0.07])
	elif not halted(w) and w.freeze <= 0 and w.tick % 30 == 0 and boss(w).boss.outcome != "respiro":
		var k := voices_left(w)
		out.append([LOW, 1.4, "sine", 0.05 + 0.05 * k])
		if k > 0.3:
			out.append([LOW * 1.5, 1.4, "sine", 0.045 * k])
		if k > 0.6:
			out.append([LOW * 2, 1.4, "triangle", 0.03 * k])
	for ev in w.events:
		match ev.type:
			"noteAnswer": out.append([[392.0, 493.88, 587.33][clampi(int(ev.n) - 1, 0, 2)], 0.7, "triangle", 0.16])
			"noteBreak":
				for q in [392.0, 493.88, 587.33, 784.0]:
					out.append([q, 1.2, "sine", 0.09])
			"noteStart": out.append([LOW * 2, 0.7, "sawtooth", 0.035])
			"shadeRay": out.append([155.56, 0.3, "sawtooth", 0.05])
			"shadeFree": out.append([587.33, 0.8, "triangle", 0.14])
			"shadeHit": out.append([440.0, 0.2, "triangle", 0.1])
	return out


static func _nearest(x: float) -> int:
	if absf(x - 240) < 24:
		return 22
	var best := 12
	for i in range(12, 22):
		if absf(_spot(i).x - x) < absf(_spot(best).x - x):
			best = i
	return best


## Riconosce il colpo sul coro: trema la nota, non lui.
static func struck(w: World, ev: Dictionary) -> void:
	if here(w) and after(w) < 0 and absf(ev.y - Silenzio.CHOIR_Y) < 1:
		_shake = 6
		_hit[_nearest(ev.x)] = w.tick


static func effects(fx, w: World, ev: Dictionary) -> bool:
	match ev.type:
		"hit":
			struck(w, ev)
			return false
		"noteAnswer":
			_pip_at = w.tick
			_marks.append({"at": Vector2(ev.x, ev.y), "t0": w.tick})
			var was := Silenzio.print_at(w)
			if was != Vector2.INF:
				_marks.append({"at": was, "t0": w.tick})
			fx._burst(240, 54, 6, 10, 50, 0.4, "#6fd6ff", true)
		"noteBreak":
			for L in _snap:
				_shatter(w, L)
			_snap = []
			fx._trauma(0.4)
			fx._flash("#6fd6ff", 0.1)
		"shadeRise":
			fx._burst(ev.x, ev.y - 8, 14, 10, 60, 0.6, "#3a3936", false)
		"shadeFree", "shadeGone":
			fx._burst(ev.x, ev.y - 8, 18, 30, 130, 0.5, "#6fd6ff" if ev.type == "shadeFree" else "#8c8a86", ev.type == "shadeFree")
		"shadeHit":
			fx._burst(ev.x, ev.y - 8, 8, 30, 120, 0.3, "#6fd6ff", true)
		"shadeRay":
			fx._trauma(0.08)
		"pauseOff":
			fx._trauma(0.2)
		"noteStart", "noteWarn", "shadeAim", "pauseOn", "memory", "breath":
			pass
		_:
			return false
	return true


## La nota si spezza: ogni pezzo della linea se ne va per conto suo.
static func _shatter(w: World, L: Dictionary) -> void:
	for i in 34:
		var h := RoomEnv.h01(i * 7.3)
		var at := Vector2.ZERO
		if L.kind == "bar":
			var u: float = lerpf(L.lo, L.hi, i / 33.0)
			if L.short and absf(u - L.mid) > L.half or not L.short and absf(u - Silenzio.gap_at(L, L.n)) < L.gap / 2:
				continue
			var y := Silenzio.bar_at(L, L.n, u)
			at = Vector2(y, u) if L.vert else Vector2(u, y)
		elif L.kind == "reeds":
			continue
		else:
			at = L.c + Vector2.from_angle(TAU * i / 34.0) * Silenzio.crown_r(L, L.n)
		_shards.append({"at": at, "v": Vector2(h - 0.5, RoomEnv.h01(i * 3.1) - 0.6) * 2.2, "l": 4 + int(h * 9), "vert": L.get("vert", false), "t0": w.tick})


## Da quando il boss è caduto: la stanza resta sua finché l'ultima linea non è scesa.
static func draw_death(w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	_end = int(d.t0)
	return w.tick - _end <= GONE and (w.boss == null or w.boss.dead)
