class_name OrologioView
## Il quadrante dell'Orologio Rovescio (docs/plan/boss-redesign.md §22): pose, lancette e occhio su strati a parte, le ore del
## pavimento, aghi che vanno e tornano, orme, lancette a terra, spicchi, i due cambi e l'addio. Chiamata da boss_view.gd,
## world_view.gd, campanile_env.gd e fx.gd; arte da art/aseprite/orologio.lua e orologio_room.lua. Solo disegno.

const ROOM := "boss_orologio"
const ID := "orologio"
const FOOT := 14.0
const PINK := Color("#ff5a7a")
const BLUE := Color("#6fd6ff")
const INK := Color("#080a14")
const WARM := Color("#ffcf5c")
const BONE := Color("#c8bca2")
## Cambio 1: le lancette arrivano in cima, tutto si ferma, poi ripartono dalla parte sbagliata.
const TOP := 90
const FREEZE := 122
## Cambio 2: le ore spariscono, il pavimento resta vuoto, compare il XIII, si rompe il vetro.
const BARE := 96
const EXTRA := 120
const BREAK := 132
## Addio: il silenzio, lo scatto in avanti, le ore che si girano, i pesi a terra.
const CLICK := 60
const FLIP := 74
const FLIP_EVERY := 8
const DOWN := 170
const DONE := 240

static var _end := {}
static var _said := -1
static var _titled := -1
static var _long := -PI / 2
static var _short := -PI / 2
static var _rest := [-PI / 2, PI * 0.75]
static var _dust := 0.0
static var _fallen := {}
static var _xiii := 1
static var _sectors: Array = []


static func reset() -> void:
	_end = {}
	_said = -1
	_titled = -1
	_long = -PI / 2
	_short = -PI / 2
	_rest = [-PI / 2, PI * 0.75]
	_fallen = {}
	_xiii = 1


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and RoomEnv.template(w) == ROOM


static func boss(w: World) -> Enemy:
	return w.boss if w.boss != null and w.boss.boss != null and w.boss.boss.id == ID else null


## Tick dalla sua morte (9999 rientrando nella stanza), -1 se è vivo.
static func _after(w: World) -> int:
	var e := boss(w)
	if e != null and not e.dead:
		return -1
	if _end.is_empty():
		return 9999 if w.cleared else 0 if e != null else -1
	return w.tick - int(_end.t0)


static func _attack(b: BossState) -> Dictionary:
	return b.def().attacks[b.attack] if b.attack != "" else {}


static func _change(b: BossState) -> int:
	return int(b.def().phases[b.phase - 1].transition) - b.transition if b.transition > 0 else -1


static func hushed(w: World) -> bool:
	if not here(w):
		return false
	var after := _after(w)
	if after >= 0:
		return after < DONE + 40
	var e := boss(w)
	return e != null and e.boss.phase == 2 and _change(e.boss) >= TOP - 10 and _change(e.boss) < FREEZE


## Da che parte va il tempo nella stanza: 1 avanti, -1 indietro, 0 fermo.
static func _way(w: World) -> int:
	var after := _after(w)
	if after >= 0:
		return 0
	var e := boss(w)
	if e == null or w.freeze > 0:
		return 0
	var b: BossState = e.boss
	if not b.flow.is_empty() and b.flow.back:
		var q := Orologio.leg(b.flow)
		return 0 if q[1] else signi(int(b.flow.legs[q[0]]))
	var t := _change(b)
	if b.phase == 2 and t >= 0:
		return 1 if t < TOP else 0 if t < FREEZE else -1
	return 1 if b.phase == 1 else -1


# ─── Posa ───────────────────────────────────────────────────────────────

static func _cell(anim: String, i: int) -> Array:
	var a: Dictionary = BossView._index(ID).anims[anim]
	return [anim, (clampi(i, 0, int(a.n) - 1) + 0.5) * a.ms, false]


static func _stretch(anim: String, k: float) -> Array:
	return _cell(anim, int(clampf(k, 0, 0.999) * BossView._index(ID).anims[anim].n))


static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var now := w.tick * 1000.0 / 60.0
	var f := "f%d_" % b.phase
	var t := _change(b)
	if t >= 0:
		return _stretch("trans%d" % (b.phase - 1), t / float(b.def().phases[b.phase - 1].transition))
	if b.spent > 0:
		return [f + "fermo", now, true]
	var A := _attack(b)
	var k: int = b.at - int(A.get("windup", 0))
	match A.get("verb", ""):
		"needles", "rewind":
			if not b.flow.is_empty() and b.flow.back and Orologio.leg(b.flow)[1]:
				return _cell(f + "ferma", b.at / 5 % 4 if _held(b.flow) > 14 else _held(b.flow) / 5)
			return [f + "gira", now, true]
		"hand":
			return _stretch(f + "punta", b.at / 24.0) if k < 0 else [f + "gira", now, true]
		"dash_hours":
			if b.rush.is_empty():
				return [f + "idle", now, true]
			var n: int = b.rush.n
			var moving: bool = Orologio.rush_at(b.rush, n) != Vector2.INF
			return [f + "scatto", now, true] if n >= 0 and moving else _stretch(f + "punta", 1.0 if n > 0 else 1.0 + n / 24.0)
		"midnight", "thirteen":
			return _cell(f + "alza", mini(5, b.at / 6) if b.at < 36 else 4 + b.at / 8 % 2)
	if b.phase == 1 and b.hop_t > 0 and b.hop_t < Orologio.HOP:
		return _stretch(f + "passo", b.hop_t / float(Orologio.HOP))
	return [f + "idle", now, true]


## Da quanti tick gli aghi stanno fermi in aria.
static func _held(flow: Dictionary) -> int:
	var n: int = flow.n
	for i in flow.legs.size():
		n -= absi(int(flow.legs[i]))
		if n <= int(flow.hold):
			return n
		n -= int(flow.hold)
	return 0


static func lift(_e: Enemy) -> float:
	return -FOOT


# ─── Lancette e occhio ──────────────────────────────────────────────────

## Dove puntano le lancette: [lunga, corta, quanto in fretta ci arrivano].
static func _aim(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var me := atan2(w.player.y - e.y + 32, w.player.x - e.x)
	var t := _change(b)
	if t >= 0:
		if b.phase == 2:
			if t < FREEZE:
				var k := minf(1, floorf(t / 15.0) / 6.0)
				return [lerpf(-PI / 2 - 1.8, -PI / 2, k), lerpf(-PI / 2 - 2.6, -PI / 2, k), 0.5]
			return [-PI / 2 - (t - FREEZE) * 0.12, -PI / 2 - (t - FREEZE) * 0.02, 9.0]
		var q := minf(t, BREAK)
		return [-PI / 2 - q * q * 0.0032, -PI / 2 - q * q * 0.0011, 9.0]
	if b.spent > 0:
		var wob := sin(w.tick * 0.12) * 0.12
		if b.outcome == "incrociate":
			return [_long, _long + 0.06 + wob * 0.4, 9.0]
		return [PI / 2 + 0.3 + wob, PI / 2 - 0.35 - wob, 0.09]
	var A := _attack(b)
	match A.get("verb", ""):
		"needles", "rewind":
			var c := 0
			if not b.flow.is_empty():
				c = Orologio.clock(b.flow, b.flow.n)
			elif b.at > int(A.windup) + 2:
				c = int(A.duration)
			var a: float = b.angle + mini(c, int(A.duration)) / float(A.every) * float(A.step)
			return [a, a + TAU / int(A.arms), 0.3 if b.at < int(A.windup) else 9.0]
		"hand":
			if not b.hands.is_empty():
				var a: float = Orologio.hand_at(b.hands[0], b.hands[0].n)[0]
				return [a, Orologio.hand_at(b.hands[1], b.hands[1].n)[0] if b.hands.size() > 1 else a + PI, 0.25 if b.hands[0].n < 0 else 9.0]
		"dash_hours":
			if not b.rush.is_empty():
				var d: Vector2 = b.rush.to - b.rush.from
				return [d.angle(), d.angle() + 0.25, 0.25]
		"midnight":
			return [-PI / 2, -PI / 2, 0.2]
		"thirteen":
			if not b.thirteen.is_empty():
				return [b.thirteen.ang, -PI / 2, 0.3]
	# A riposo battono le ore, all'indietro: uno scatto a battuta.
	var beat := w.tick / 30
	if b.phase == 1:
		return [-PI / 2 - beat * TAU / 12, -PI / 2 - beat * TAU / 144, 0.3]
	return [-PI / 2 - 0.12 * (beat % 2), -PI / 2 + 0.1, 0.2] if b.phase == 2 else [me, -PI / 2 - beat * TAU / 13, 0.12]


static func _eye(anim: String, ms: float, loop: bool) -> Array:
	var a: Dictionary = BossView._index(ID).anims[anim]
	var i := int(ms / a.ms)
	return a.eye[i % int(a.n) if loop else clampi(i, 0, int(a.n) - 1)]


static func _hand(c: CanvasItem, kind: int, ang: float, at: Vector2, mod := Color.WHITE) -> void:
	var i := posmod(roundi(ang / TAU * 48), 48)
	c.draw_texture_rect_region(BossView._load("orologio_lancette.png"), Rect2((at - Vector2(48, 48)).round(), Vector2(96, 96)), Rect2((i % 24) * 96, (kind * 2 + i / 24) * 96, 96, 96), mod)


## Lancette e pupilla sopra il quadrante; `foot` è il fondo del foglio.
static func _dress(c: CanvasItem, q: Array, foot: Vector2, look: Vector2, fill: int, mod := Color.WHITE) -> void:
	var info := _eye(q[0], q[1], q[2])
	var at := foot + Vector2(info[0] - 56, info[1] - 112)
	_hand(c, 1, _short, at, mod)
	_hand(c, 0, _long, at, mod)
	var lid: float = info[2]
	# L'occhio copre il codolo: è lui il perno.
	c.draw_circle(at, 7.5, INK * mod)
	c.draw_circle(at, 6.5, Color("#dcae50") * mod)
	if lid > 0.75:
		c.draw_circle(at, 5, Color("#7c5626") * mod)
		c.draw_rect(Rect2(at + Vector2(-5, 0), Vector2(10, 1)), INK)
		return
	c.draw_circle(at, 5, Color("#f4eed8") * mod)
	for i in fill:
		# Le orme prese: si riempie d'azzurro dal basso.
		var y := 4.0 - i * 1.7
		var half := sqrt(maxf(0, 25 - (y - 0.8) * (y - 0.8)))
		c.draw_rect(Rect2(at + Vector2(-half, y - 1.7), Vector2(half * 2, 1.7)), BLUE)
	var p := (at + look.limit_length(2.4)).round()
	c.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), INK)
	c.draw_rect(Rect2(p - Vector2(1, 2), Vector2(1, 1)), Color("#fffbec"))
	if lid > 0.2:
		c.draw_rect(Rect2(at + Vector2(-5, -5), Vector2(10, 5 * lid + 1)), Color("#7c5626") * mod)


static func draw_over(c: CanvasItem, w: World, e: Enemy, x: float, y: float) -> void:
	var b: BossState = e.boss
	var aim := _aim(w, e)
	_long = rotate_toward(_long, aim[0], aim[2]) if aim[2] < 5 else aim[0]
	_short = rotate_toward(_short, aim[1], aim[2]) if aim[2] < 5 else aim[1]
	var look := Vector2(w.player.x - e.x, w.player.y - e.y + 32) * 0.05
	if b.spent > 0:
		look = Vector2(cos(w.tick * 0.09), sin(w.tick * 0.13)) * 2.4
	var fill := Orologio.STEPS if b.outcome == "fuori_tempo" and b.spent > 0 else b.answers
	_dress(c, pose(w, e), Vector2(x, y), look, fill)


# ─── Il pavimento ───────────────────────────────────────────────────────

## Il punto del quadrante nella direzione `a`.
static func _on_face(a: float) -> Vector2:
	var d := Vector2.from_angle(a)
	return Orologio.PIVOT + d / Vector2(d.x / Orologio.FACE.x, d.y / Orologio.FACE.y).length()


## Che ora è scritta nello spicchio `i` di tredici, col XIII in `free`.
static func _name13(i: int, free: int) -> int:
	if i == free:
		return 13
	if i == 1:
		i = free
	return 12 if i == 0 else i - 1


static func _numeral(c: CanvasItem, n: int, at: Vector2, right: bool, col: Color, squeeze := 1.0) -> void:
	c.draw_set_transform(at.round(), 0, Vector2(squeeze, 1))
	c.draw_texture_rect_region(BossView._load("orologio_ore.png"), Rect2(-16, -8, 32, 16), Rect2((n - 1) * 32, 16 if right else 0, 32, 16), col)
	c.draw_set_transform(Vector2.ZERO)


static func _draw_hours(c: CanvasItem, w: World, e: Enemy, after: int) -> void:
	var phase: int = 3 if after >= 0 or e == null and w.cleared else 1 if e == null else e.boss.phase
	var t := _change(e.boss) if e != null and after < 0 else -1
	var col := Color(BONE, 0.62) if phase == 1 else Color("#a8b4bc", 0.6)
	if phase < 3 or t >= 0 and t < BARE and phase == 3:
		for i in 12:
			var a := 1.0
			if phase == 3:
				# Dal XII al I, una alla volta.
				a = clampf(1.0 - (t - (0 if i == 0 else 12 - i) * 7) / 7.0, 0, 1)
			if a > 0:
				_numeral(c, 12 if i == 0 else i, Orologio.hour(i), false, Color(col, col.a * a))
		return
	var strike: Dictionary = e.boss.thirteen if e != null and after < 0 else {}
	if not strike.is_empty():
		_xiii = strike.free
	for i in 13:
		var n := _name13(i, _xiii)
		var at := _on_face(Orologio.wedge(i))
		var right := false
		var sq := 1.0
		var ink := col
		if t >= 0:
			ink.a *= clampf((t - (EXTRA if n == 13 else BREAK)) / 12.0, 0, 1)
		if after >= 0:
			var q := (after - FLIP - n * FLIP_EVERY) / 8.0
			right = q >= 0
			sq = clampf(absf(q), 0.12, 1) if absf(q) < 1 else 1.0
			if n != 13:
				ink.a *= 1.0 - 0.45 * clampf((after - DOWN) / 50.0, 0, 1)
		if n == 13:
			ink = Color(WARM, 0.95 if t < 0 or t > EXTRA else 0.0)
			if not strike.is_empty():
				ink = Color(BLUE, 1)
		elif not strike.is_empty() and strike.left > 0 and _lit(strike, i):
			ink = Color("#ffd0d8", 0.95)
		_numeral(c, n, at, right, ink, sq)


## La polvere dice da che parte va il tempo: sale, sta ferma, scende.
static func _draw_dust(c: CanvasItem, w: World) -> void:
	_dust += _way(w) * 0.35
	for i in 26:
		var x := 24 + RoomEnv.h01(i * 5.3) * 432
		var y := 30 + fposmod(RoomEnv.h01(i * 9.7) * 216 - _dust * (0.6 + RoomEnv.h01(i * 2.1)), 216)
		c.draw_rect(Rect2(roundf(x + sin(y * 0.05 + i) * 4), roundf(y), 1 + int(i % 5 == 0), 1), Color(BONE, 0.3))


## Una lancetta del pavimento: ferro e acciaio, spessa quanto ferisce. `glow` accende i bordi.
static func _floor_hand(c: CanvasItem, w: World, ang: float, long: float, glow: float, dim: float, up := 0.0) -> void:
	var len := minf(long, Orologio._far(w, Orologio.PIVOT, ang) - 2)
	var h := Orologio.HAND_HALF
	var pts := PackedVector2Array([Vector2(-10, -3), Vector2(8, -3.5), Vector2(len * 0.3, -h), Vector2(len - 14, -h + 1), Vector2(len, 0), Vector2(len - 14, h - 1), Vector2(len * 0.3, h), Vector2(8, 3.5), Vector2(-10, 3)])
	if up > 0 or glow > 0:
		c.draw_set_transform(Orologio.PIVOT + Vector2(2, 3 + up), ang)
		c.draw_colored_polygon(pts, Color(0, 0, 0, 0.45))
	c.draw_set_transform(Orologio.PIVOT, ang)
	c.draw_colored_polygon(pts, Color("#3a424c").lerp(Color("#2a3039"), dim))
	# Mezza lama in luce.
	c.draw_colored_polygon(PackedVector2Array([Vector2(8, 0), Vector2(len * 0.3, -h + 1), Vector2(len - 14, -h + 2), Vector2(len - 2, 0)]), Color("#74828e").lerp(Color("#39434e"), dim))
	c.draw_line(Vector2(8, 0), Vector2(len - 3, 0), Color("#d0dce0").lerp(Color("#55626e"), dim), 1.0)
	pts.append(pts[0])
	c.draw_polyline(pts, Color(INK, 1.0 - 0.4 * dim), 1.0)
	if glow > 0:
		c.draw_polyline(PackedVector2Array([pts[1], pts[2], pts[3], pts[4], pts[5], pts[6], pts[7]]), Color(PINK, glow), 2.0)
	c.draw_set_transform(Vector2.ZERO)


static func _draw_hands(c: CanvasItem, w: World, e: Enemy, after: int) -> void:
	var hub := func() -> void:
		c.draw_circle(Orologio.PIVOT, 8, INK)
		c.draw_circle(Orologio.PIVOT, 7, Color("#86642e"))
		c.draw_circle(Orologio.PIVOT + Vector2(-1, -1), 5, Color("#d4b070"))
		c.draw_circle(Orologio.PIVOT, 2, INK)
	var b: BossState = e.boss if e != null and after < 0 else null
	if b == null or b.hands.is_empty():
		_floor_hand(c, w, _rest[1], Orologio.PIVOT.x - 156, 0, 1)
		_floor_hand(c, w, _rest[0], 300, 0, 1)
		hub.call()
		return
	for i in range(b.hands.size() - 1, -1, -1):
		var h: Dictionary = b.hands[i]
		var a: float = Orologio.hand_at(h, h.n)[0]
		if h.n < 0:
			# Il settore che spazzerà, con le punte che dicono il verso.
			var k := clampf(1.0 + h.n / 50.0, 0, 1)
			var r := minf(h.len, 118.0) - i * 40
			var fan := PackedVector2Array([Orologio.PIVOT])
			for j in 25:
				fan.append(Orologio.PIVOT + Vector2.from_angle(h.from + h.sweep * j / 24.0) * (118.0 if i == 0 else float(h.len)))
			c.draw_colored_polygon(fan, Color(PINK, 0.07 + 0.07 * k))
			for j in 7:
				var q := fposmod(j / 7.0 + w.tick * 0.006, 1.0)
				var aa: float = h.from + h.sweep * q
				var at := Orologio.PIVOT + Vector2.from_angle(aa) * (r - 14)
				var fwd := Vector2.from_angle(aa + signf(h.sweep) * PI / 2)
				var side := fwd.orthogonal() * 4
				c.draw_polyline(PackedVector2Array([at - fwd * 3 + side, at + fwd, at - fwd * 3 - side]), Color(PINK, 0.8 * sin(q * PI) * (0.4 + 0.6 * k)), 1.5)
			_rest[i] = rotate_toward(_rest[i], a, 0.16)
			a = _rest[i]
			_floor_hand(c, w, a, h.len, 0.3 + 0.6 * k, 1.0 - k, 3 * k)
		else:
			_rest[i] = a
			_floor_hand(c, w, a, h.len, 1.0, 0.0, 3)
	hub.call()


## Uno spicchio intero, dal perno ai muri.
static func _sector(w: World, i: int) -> PackedVector2Array:
	if _sectors.is_empty():
		var corners := [Vector2(w.ax0, w.ay0), Vector2(w.ax1, w.ay0), Vector2(w.ax0, w.ay1), Vector2(w.ax1, w.ay1)]
		for k in 13:
			var half := TAU / 13 / 2
			var offs := [-half, half]
			for q in corners:
				var d := angle_difference(Orologio.wedge(k), (q - Orologio.PIVOT).angle())
				if absf(d) < half:
					offs.append(d)
			offs.sort()
			var pts := PackedVector2Array([Orologio.PIVOT])
			for d in offs:
				var a: float = Orologio.wedge(k) + d
				pts.append(Orologio.PIVOT + Vector2.from_angle(a) * Orologio._far(w, Orologio.PIVOT, a))
			_sectors.append(pts)
	return _sectors[i]


## Le ore si accendono in senso contrario a partire dal XII; la seconda volta nell'altro verso.
static func _lit(t: Dictionary, i: int) -> bool:
	return i != int(t.free) and (i if not t.again else 12 - i) <= Orologio.lit(t)


static func _draw_thirteen(c: CanvasItem, w: World, t: Dictionary) -> void:
	var left: int = t.left
	var k := clampf(1.0 - left / 60.0, 0, 1)
	for i in 13:
		var pts := _sector(w, i)
		if i == int(t.free):
			c.draw_colored_polygon(pts, Color(BLUE, 0.13 + 0.05 * sin(w.tick * 0.2)))
			c.draw_line(pts[0], pts[1], Color(BLUE, 0.9), 1.5)
			c.draw_line(pts[0], pts[-1], Color(BLUE, 0.9), 1.5)
		elif left <= 0:
			c.draw_colored_polygon(pts, Color(PINK, clampf(0.75 + left * 0.12, 0, 0.75)))
		elif _lit(t, i):
			c.draw_colored_polygon(pts, Color(PINK, 0.1 + 0.2 * k * k))
			c.draw_line(pts[0], pts[1], Color(PINK, 0.35 + 0.4 * k), 1.0)
	if left > 0 and left < 60:
		# Si chiude sul bordo: tocca quando suonano.
		c.draw_set_transform(Orologio.PIVOT, 0, Vector2(1, 0.52))
		c.draw_arc(Vector2.ZERO, 150 + left * 1.2, 0, TAU, 48, Color(PINK, 0.3 + 0.6 * k), 1.5)
		c.draw_set_transform(Vector2.ZERO)


static func _draw_rush(c: CanvasItem, w: World, r: Dictionary) -> void:
	var n: int = r.n
	var dur: int = r.dur
	var d: Vector2 = r.to - r.from
	var u := d.normalized()
	var side := u.orthogonal() * Orologio.RUSH_HALF
	var k := clampf(1.0 + n / 46.0, 0, 1)
	var a := 0.08 + 0.16 * k if n < 0 else 0.24
	if not r.back and n > dur:
		return
	var from: Vector2 = r.from
	var to: Vector2 = r.to
	c.draw_colored_polygon(PackedVector2Array([from + side, to + side, to - side, from - side]), Color(PINK, a))
	for s in [-1.0, 1.0]:
		c.draw_line(from + side * s, to + side * s, Color(PINK, 0.4 + 0.5 * k), 1.0)
	c.draw_arc(to, Orologio.RUSH_HALF, u.angle() - PI / 2, u.angle() + PI / 2, 14, Color(PINK, 0.4 + 0.5 * k), 1.0)
	# Le punte: dopo la sosta si girano dall'altra parte.
	var way := -1.0 if r.back and n > dur + 4 else 1.0
	var count := int(d.length() / 26)
	for i in count:
		var q := fposmod((i + w.tick * 0.06 * way) / count, 1.0)
		var at := from.lerp(to, q)
		c.draw_polyline(PackedVector2Array([at - u * 4 * way + side * 0.5, at + u * 2 * way, at - u * 4 * way - side * 0.5]), Color(PINK, (0.3 + 0.6 * k) * sin(q * PI)), 1.5)


# ─── Orme e aghi ────────────────────────────────────────────────────────

static func _draw_prints(c: CanvasItem, w: World, b: BossState) -> void:
	var now: int = Orologio.clock(b.flow, b.flow.n)
	var q := Orologio.leg(b.flow)
	var back: bool = q[0] > 0 or q[1]
	var way := signi(int(b.flow.legs[q[0] + 1 if q[1] else q[0]]))
	for i in b.prints.size():
		var p: Dictionary = b.prints[i]
		var dir := Vector2.RIGHT
		if b.prints.size() > 1:
			dir = (b.prints[i].at - b.prints[i - 1].at if i > 0 else b.prints[1].at - b.prints[0].at).normalized()
		if i > 0:
			c.draw_dashed_line(b.prints[i - 1].at, p.at, Color(BLUE, 0.5 if back else 0.28), 1.0, 2.0)
		var left: int = (int(p.c) - now) * way
		var a := 0.7
		if back:
			a = 1.0 if p.got else 0.9 if absi(left) <= Orologio.STEP_TIME else 0.22 if left < 0 else clampf(0.95 - left / 200.0, 0.45, 0.95)
			if p.got:
				c.draw_circle(p.at, 7, Color(BLUE, 0.3))
			elif left > 0 and left < 56:
				# L'anello si chiude sull'orma: quando la tocca è ora.
				c.draw_arc(p.at, 8 + maxf(0, left - Orologio.STEP_TIME) * 0.5, 0, TAU, 20, Color(BLUE, 1.0 - left / 70.0), 1.0)
			if not p.got and absi(left) <= Orologio.STEP_TIME:
				c.draw_arc(p.at, 8, 0, TAU, 20, BLUE, 2.0)
		var side := dir.orthogonal() * 3.0
		for s in [-1.0, 1.0]:
			var at: Vector2 = p.at + side * s + dir * 2.5 * s
			c.draw_line(at - dir * 3, at + dir * 3, Color(INK, a * 0.7), 5.0)
			c.draw_line(at - dir * 2.5, at + dir * 2.5, Color(BLUE, a), 3.0)


static func _needle(c: CanvasItem, tex: Texture2D, row: int, i: int, at: Vector2, mod := Color.WHITE) -> void:
	c.draw_texture_rect_region(tex, Rect2((at - Vector2(7, 7)).round(), Vector2(15, 15)), Rect2(posmod(i, 16) * 15, row * 15, 15, 15), mod)


static func _draw_needles(c: CanvasItem, w: World, flow: Dictionary) -> void:
	var tex := BossView._load("orologio_fx.png")
	var now := Orologio.clock(flow, flow.n)
	if now < 0:
		return
	var q := Orologio.leg(flow)
	var turn := 0
	if flow.back:
		var was := 8 if int(flow.legs[q[0]]) < 0 else 0
		turn = was
		if q[1]:
			# Si girano sul posto.
			turn = was + int(clampf(_held(flow) / float(flow.hold) * 1.4 - 0.2, 0, 1) * 8)
	for n in flow.list:
		var s := Orologio.reach(flow, n, now)
		if s <= 0:
			continue
		var i := roundi(float(n[1]) / TAU * 16)
		var d := Vector2.from_angle(n[1])
		if s >= n[2]:
			var a := 0.55 if flow.back else clampf(0.8 - (s - n[2]) / 90.0, 0, 0.8)
			if a > 0:
				_needle(c, tex, 1, i, flow.from + d * float(n[2]), Color(1, 1, 1, a))
			continue
		_needle(c, tex, 0, i + turn, flow.from + d * s)


static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var after := _after(w)
	var cold := 1.0
	if e != null and after < 0:
		var t := _change(e.boss)
		cold = 0.0 if e.boss.phase == 1 else clampf(t / float(TOP), 0, 1) if e.boss.phase == 2 and t >= 0 else 1.0
	elif e == null and after < 0:
		cold = 0.0
	if cold > 0:
		c.draw_rect(Rect2(w.ax0, w.ay0, w.ax1 - w.ax0, w.ay1 - w.ay0), Color(0.1, 0.17, 0.26, 0.3 * cold))
	_draw_hours(c, w, e, after)
	_draw_hands(c, w, e, after)
	_draw_dust(c, w)
	if after >= 9999:
		_short = -PI / 2
		_long = Orologio.wedge(1)
		_figure(c, _stretch("addio", 1), Orologio.PIVOT, Color(0.62, 0.62, 0.66))
		return
	if e == null or after >= 0:
		return
	var b: BossState = e.boss
	var t2 := _change(b)
	if b.phase == 3 and t2 >= BARE - 6 and t2 < BREAK + 6:
		# Un attimo di pavimento bianco.
		var k := clampf((t2 - BARE + 6) / 14.0, 0, 1) * clampf((BREAK + 6 - t2) / 14.0, 0, 1)
		c.draw_set_transform(Orologio.PIVOT, 0, Vector2(1, 0.52))
		c.draw_circle(Vector2.ZERO, 180, Color(0.85, 0.9, 0.95, 0.22 * k))
		c.draw_set_transform(Vector2.ZERO)
	if not b.thirteen.is_empty():
		_draw_thirteen(c, w, b.thirteen)
		_draw_hours(c, w, e, after)
	if not b.rush.is_empty():
		_draw_rush(c, w, b.rush)
	if b.attack == "mezzanotte":
		# Dove si fermeranno i primi due.
		for i in 2:
			if b.rep <= i or b.rep == i + 1 and w.tolls.any(func(r): return r.has("boss")):
				c.draw_arc(Vector2(e.x, e.y), float(_attack(b).stops[i]), 0, TAU, 48, Color(BONE, 0.35), 1.0)
	if b.attack != "" and b.flow.is_empty() and _attack(b).has("arms") and b.at <= int(_attack(b).windup):
		# Da dove partiranno gli aghi.
		var A := _attack(b)
		var k := b.at / float(A.windup)
		for i in int(A.arms):
			var d := Vector2.from_angle(b.angle + float(i) / int(A.arms) * TAU)
			c.draw_line(Vector2(e.x, e.y) + d * 14, Vector2(e.x, e.y) + d * (14 + 56 * k), Color(PINK, 0.3 + 0.6 * k), 1.0)
	if not b.prints.is_empty():
		_draw_prints(c, w, b)
	WorldView._ellipse(c, e.x, e.y + e.def.radius, 21, 6, Color(0.01, 0.01, 0.03, 0.5))


## Sopra tutti: gli aghi in aria e quelli che cadono.
static func draw_front(c: CanvasItem, w: World) -> void:
	if not here(w):
		return
	if not _fallen.is_empty():
		var t: int = w.tick - int(_fallen.t0)
		if t > 80 or t < 0:
			_fallen = {}
		else:
			var tex := BossView._load("orologio_fx.png")
			for q in _fallen.list:
				var y := minf(1, t / 10.0)
				_needle(c, tex, 1, q[0] + (t / 3 if t < 12 else 4), q[1] + Vector2(0, 4 * y * y), Color(1, 1, 1, clampf((80 - t) / 40.0, 0, 1)))
	var e := boss(w)
	if e != null and not e.dead and not e.boss.flow.is_empty():
		_draw_needles(c, w, e.boss.flow)


static func _drop(w: World, flow: Dictionary) -> void:
	var now := Orologio.clock(flow, flow.n)
	var list := []
	for n in flow.list:
		var s := Orologio.reach(flow, n, now)
		if s > 0:
			list.append([roundi(float(n[1]) / TAU * 16), flow.from + Vector2.from_angle(n[1]) * minf(s, n[2])])
	_fallen = {"t0": w.tick, "list": list}


# ─── Luci ───────────────────────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var after := _after(w)
	if after >= 0 or e != null and e.boss.phase == 3 and (e.boss.transition <= 0 or _change(e.boss) > EXTRA):
		var at := _on_face(Orologio.wedge(_xiii))
		v._glow(c, v._glow40, at.x - 20, at.y - 20, Color(BLUE, 0.6) if after < 0 and not e.boss.thirteen.is_empty() else Color(WARM, 0.8 if after >= 0 else 0.4))
	if after >= DONE:
		return
	if e == null:
		return
	var warm := Color("#e8c890", 0.42) if e.boss.phase == 1 else Color("#a8c0d0", 0.4)
	v._glow(c, v._glow_warm, e.x - 60, e.y - 92, warm)
	if e.boss.answers > 0 or e.boss.outcome == "fuori_tempo" and e.boss.spent > 0:
		v._glow(c, v._glow40, e.x - 20, e.y - 52, Color(BLUE, 0.25 + 0.1 * e.boss.answers))


# ─── L'addio ────────────────────────────────────────────────────────────

static func _figure(c: CanvasItem, q: Array, at: Vector2, mod := Color.WHITE) -> void:
	WorldView._ellipse(c, at.x, at.y + 13, 21, 6, Color(0.01, 0.01, 0.03, 0.5))
	var tex := BossView._frame(ID, q[0], q[1], q[2])
	if tex == null:
		return
	var foot := Vector2(roundf(at.x), roundf(at.y) + 13 + FOOT)
	c.draw_texture_rect(tex, Rect2(foot - Vector2(56, 112), Vector2(112, 112)), false, mod)
	_dress(c, q, foot, Vector2.ZERO, 0, mod)


## Si ferma tutto; una battuta di silenzio; uno scatto solo, in avanti. Poi le ore si girano, i pesi scendono, l'occhio si chiude.
static func draw_death(_v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0, "from": _long, "xiii": _xiii}
	var t: int = w.tick - int(d.t0)
	var notch := Orologio.wedge(1)
	_xiii = 1
	if t < CLICK:
		_long = notch - TAU / 13
		_short = -PI / 2
	else:
		_long = notch + (sin((t - CLICK) * 1.3) * 0.08 * exp(-(t - CLICK) / 6.0))
	_figure(c, _stretch("addio", (t - DOWN + 60) / 120.0) if t > DOWN - 60 else _cell("addio", 0), Vector2(d.x, d.y - 13), Color(1, 1, 1).lerp(Color(0.72, 0.72, 0.76), clampf((t - DOWN) / 60.0, 0, 1)))
	return true


# ─── Suoni ed effetti ───────────────────────────────────────────────────

static func _tock(out: Array, high: bool, vol: float) -> void:
	out.append([1760.0 if high else 1174.7, 0.03, "triangle", vol])
	out.append([220.0 if high else 164.8, 0.05, "triangle", vol * 1.2])


## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w) or _said == w.tick:
		return []
	var out := []
	var after := _after(w)
	var e := boss(w)
	if after == CLICK:
		_tock(out, true, 0.2)
		out.append([1318.5, 2.4, "sine", 0.09])
	elif after > CLICK and after < DONE and (after - FLIP) % FLIP_EVERY == 0:
		_tock(out, false, 0.03)
	elif e != null and not e.dead and w.freeze <= 0:
		var b: BossState = e.boss
		var t := _change(b)
		if t >= 0:
			if b.phase == 2 and (t < TOP and t % 15 == 0 or t > FREEZE and t % 12 == 0):
				_tock(out, t % 30 == 0, 0.1)
			elif b.phase == 3:
				if t < BARE and t % maxi(3, 14 - t / 8) == 0:
					_tock(out, t % 2 == 0, 0.09)
				elif t == EXTRA:
					out.append([1318.5, 1.6, "sine", 0.12])
				elif t == BREAK:
					for q in [2093.0, 2489.0, 3136.0]:
						out.append([q, 0.25, "triangle", 0.07])
		elif b.spent <= 0 and w.tick % 30 == 0 and b.attack not in ["tredici", "mezzanotte"]:
			_tock(out, w.tick % 60 == 0, 0.05)
		if not b.thirteen.is_empty() and b.thirteen.left > 0:
			var step := 10 if not b.thirteen.again else 6
			var p: int = b.thirteen.warn - b.thirteen.left
			if p % step == 0 and p / step < 12:
				out.append([392.0 + p / step * 24, 0.08, "triangle", 0.08])
	for ev in w.events:
		match ev.type:
			"clockTurn":
				out.append([523.25 if ev.still else 392.0, 0.25, "triangle", 0.12])
				if ev.still:
					out.append([261.63, 0.5, "sine", 0.1])
			"stepBack":
				var scale := [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5]
				out.append([scale[mini(int(ev.n), 6) - 1], 0.7, "sine", 0.16])
			"clockLost":
				out.append([155.56, 0.4, "sawtooth", 0.09])
				out.append([1568.0, 0.8, "sine", 0.1])
			"handRise":
				out.append([98.0, 0.5, "sawtooth", 0.05])
			"handRest":
				out.append([82.4, 0.4, "triangle", 0.18])
				if ev.crossed:
					out.append([1244.5, 0.3, "triangle", 0.1])
			"clockRush":
				out.append([146.8 if ev.back else 196.0, 0.2, "sawtooth", 0.07])
			"hoursStrike":
				out.append([130.81, 1.0, "triangle", 0.22])
				out.append([311.13, 0.7, "triangle", 0.1])
	if not out.is_empty():
		_said = w.tick
	return out


## Scosse e scintille degli eventi suoi. True se non serve altro.
static func effects(fx, w: World, ev: Dictionary) -> bool:
	match ev.type:
		"needlesDrop":
			if ev.has("flow"):
				_drop(w, ev.flow)
		"stepBack":
			fx._burst(ev.x, ev.y, 9, 30, 100, 0.45, "#6fd6ff", true)
		"clockLost":
			fx._trauma(0.4)
			fx._flash("#6fd6ff", 0.08)
			fx._burst(ev.x, ev.y - 30, 26, 40, 170, 0.6, "#6fd6ff", true)
		"handRest":
			fx._trauma(0.3 if ev.crossed else 0.15)
			if ev.crossed:
				fx._burst(ev.x, ev.y, 18, 40, 150, 0.4, "#f6d888", false)
		"clockRush":
			fx._trauma(0.15)
			fx._burst(ev.x, ev.y + 12, 8, 20, 80, 0.3, "#8a9aa2", false)
		"hoursStrike":
			fx._trauma(0.45)
		"midnightToll":
			fx._trauma(0.1)
		"clockTurn", "stepLeft", "handRise", "thirteen":
			pass
		_:
			return false
	return true


## Il vetro si rompe nel secondo cambio, e il titolo arriva quando torna il tempo.
static func title_due(w: World) -> String:
	var e := boss(w)
	if not here(w) or e == null or e.dead or _titled == w.tick:
		return ""
	var t := _change(e.boss)
	if t != (FREEZE if e.boss.phase == 2 else BREAK):
		return ""
	_titled = w.tick
	return "banner.orologio%d" % e.boss.phase
