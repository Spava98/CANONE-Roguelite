class_name CampanoneView
## La cella grande (docs/plan/boss-redesign.md §19): pose del Campanone, corde e catene, il battaglio nella bocca e a terra, gli anelli
## di fusione che si incrinano e si accendono, i telegrafi, il giogo spezzato e l'addio. Chiamata da boss_view.gd, world_view.gd,
## campanile_env.gd e fx.gd; arte da art/aseprite/campanone.lua e campanone_room.lua. Solo disegno: non tocca la simulazione.
## Gli anelli che corrono sul pavimento li disegna Tolls, uguali a quelli delle altre campane.

const ROOM := "boss_campanone"
const ID := "campanone"
const FOOT := 16.0
const CELL := Vector2(112, 128)
const PINK := Color("#ff5a7a")
const BLUE := Color("#6fd6ff")
const COLD := Color("#7f93a0")
const PALE := Color("#c8d8dc")
const INK := Color("#080a14")
const WARM := Color("#ffcf8a")
const ROPE_COL := [Color("#3a2c1c"), Color("#8a6c3c"), Color("#c8a45c")]
## Il giogo nel fondale, e i punti da cui scendono le catene.
const YOKE := Rect2(136, 0, 208, 50)
const HOOKS := [Vector2(214, 24), Vector2(266, 24)]
## Cambio 1: quando il giogo si spezza. Quanto sale prima di ricadere.
const SNAP := 120
const RISE := 190.0
## Addio: le corde scendono, la sollevano, si gira, suona; dove resta appesa e dove resta il battaglio.
const DOWN := 40
const UP := 100
const TURN := 132
const RING := 146
const REST := Vector2(240, 96)
const TONGUE_REST := Vector2(292, 136)

static var _titled := 1
static var _said := -1
static var _end := {}
static var _struck := -999


static func reset() -> void:
	_titled = 1
	_said = -1
	_end = {}
	_struck = -999


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and RoomEnv.template(w) == ROOM


static func boss(w: World) -> Enemy:
	return w.boss if w.boss != null and w.boss.boss != null and w.boss.boss.id == ID else null


## Tick dalla sua morte (9999 rientrando nella stanza), -1 se è viva.
static func _after(w: World) -> int:
	var e := boss(w)
	if e != null and not e.dead:
		return -1
	if _end.is_empty():
		return 9999 if w.cleared else -1
	return w.tick - int(_end.t0)


static func _attack(b: BossState) -> Dictionary:
	return b.def().attacks[b.attack] if b.attack != "" else {}


## Tick dentro la trasformazione, -1 se non si sta trasformando.
static func _change(b: BossState) -> int:
	return int(b.def().phases[b.phase - 1].transition) - b.transition if b.transition > 0 else -1


## Dall'ultimo rintocco in poi la musica tace, fino a dopo l'addio.
static func hushed(w: World) -> bool:
	if not here(w):
		return false
	var e := boss(w)
	if e != null and not e.dead:
		return e.boss.phase == 3 and (e.boss.transition <= 0 or _change(e.boss) >= Campanone.STRIKE - 4)
	return _after(w) < 330 and _after(w) >= 0


## Le due battute in cui non si sente niente: né lei, né la musica, né i passi.
static func silent(w: World) -> bool:
	var e := boss(w)
	if not here(w) or e == null or e.dead or e.boss.phase != 3:
		return false
	var t := _change(e.boss)
	return t >= Campanone.STRIKE and t < Campanone.STRIKE + 60


## I titoli aspettano il gesto: lo schianto, e la fine del silenzio.
static func title_due(w: World) -> String:
	var e := boss(w)
	if not here(w) or e == null or e.dead or _titled >= e.boss.phase:
		return ""
	var t := _change(e.boss)
	if t >= 0 and t < (Campanone.CRASH + 2 if e.boss.phase == 2 else Campanone.STRIKE + 60):
		return ""
	_titled = e.boss.phase
	return e.boss.def().phases[e.boss.phase - 1].bannerKey


# ─── Posa ───────────────────────────────────────────────────────────────

static func _cell(anim: String, i: int) -> Array:
	var a: Dictionary = BossView._index(ID).anims[anim]
	return [anim, (clampi(i, 0, int(a.n) - 1) + 0.5) * a.ms, false]


static func _stretch(anim: String, k: float) -> Array:
	return _cell(anim, int(clampf(k, 0, 0.999) * BossView._index(ID).anims[anim].n))


## Appesa: la bocca va dalla parte opposta al dondolio, come un secchio che gira.
static func _tilt(a: float) -> Array:
	return _cell("f1_tilt", 6 + roundi(clampf(a / 1.35, -1, 1) * 6))


## Il colpo del batacchio, da 0 (carica) a 1 (colpo) e poi il ritorno: tick al prossimo rintocco, tick dall'ultimo.
static func _stroke(b: BossState) -> Array:
	var A := _attack(b)
	var k := b.at - int(A.windup)
	var every := int(A.every)
	if k < 0:
		return [-k, 999, int(A.windup)]
	var i := mini(k / every, int(A.count) - 1)
	return [every - (k - i * every) if i < int(A.count) - 1 else 999, k - i * every, mini(every - 16, 44)]


static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var now := w.tick * 1000.0 / 60.0
	var t := _change(b)
	if t >= 0:
		if b.phase == 2:
			if t < SNAP:
				return _tilt(-b.swing)
			if t < Campanone.CRASH:
				return _tilt(0.24 * sin(t * 0.8))
			return _stretch("f2_cade", (t - Campanone.CRASH) / 24.0)
		if t < Campanone.STRIKE:
			return _cell("trans2", int(t * 13.0 / Campanone.STRIKE))
		return _cell("trans2", 13 + (t - Campanone.STRIKE) / 5) if t < Campanone.STRIKE + 34 else ["f3_idle", now, true]
	if b.spent > 0:
		match b.outcome:
			"stordita":
				return _tilt(-b.swing + 0.5 * sin(b.spent * 0.16) * minf(1, b.spent / 60.0)) if b.form == 1 else ["f3_stordita", now, true]
			"incastrata":
				return ["f2_incastrata", now, true]
			"conficcata":
				return ["f2_conficcata", now, true]
			"ascolto":
				return ["f3_ascolto", now, true]
	var A := _attack(b)
	var verb: String = A.get("verb", "")
	if b.form == 1:
		match verb:
			"peal":
				var s := _stroke(b)
				if s[1] < 24:
					return _tilt(-b.swing + 0.75 * exp(-s[1] / 9.0) * cos(s[1] * 0.42))
				return _tilt(-b.swing - 0.72 * smoothstep(0, 1, clampf(1.0 - s[0] / float(s[2]), 0, 1)))
			"clapper":
				var k := minf(1.0, b.at / 26.0) if b.at <= int(A.windup) else 1.0 - minf(1.0, (b.at - int(A.windup)) / 12.0)
				return _tilt(-b.swing + (0.9 if b.tx >= e.x else -0.9) * k)
		return _tilt(-b.swing)
	if b.form == 2:
		match verb:
			"tumble":
				var s := b.at - b.path_at
				var turn: float = s * s * 0.004 + s * 0.05 if s <= int(A.windup) else b.path_i / 8.0
				return _cell("f2_rotola", posmod(int(turn) * b.side, 12))
			"peal":
				var s := _stroke(b)
				if s[1] < 15:
					return _cell("f2_suona", 5 + s[1] / 5)
				return _cell("f2_suona", int(5 * clampf(1.0 - (s[0] - 1) / float(s[2]), 0, 0.99))) if s[0] < 900 else ["f2_idle", now, true]
			"sevendays":
				return _stretch("f2_pianta", b.at / float(A.windup)) if b.at < int(A.windup) else _cell("f2_giorni", b.rep - 1)
		return ["f2_idle", now, true]
	match verb:
		"unheard", "clapper":
			var s := _stroke(b) if verb == "unheard" else [int(A.windup) - b.at if b.at < int(A.windup) else 999, maxi(b.at - int(A.windup), 0) if b.at >= int(A.windup) else 999, 40]
			if s[1] < 15:
				return _cell("f3_muto", 5 + s[1] / 5)
			if s[0] < 900:
				return _cell("f3_muto", int(5 * clampf(1.0 - (s[0] - 1) / float(s[2]), 0, 0.99)))
		"counterpeal":
			return ["f3_trema", now, true]
	return ["f3_idle", now, true]


## Quanto sta sollevata da terra: solo quando il giogo si spezza e, per un attimo, sale.
static func lift(e: Enemy) -> float:
	var b: BossState = e.boss
	var t := _change(b)
	if b.phase != 2 or t < SNAP or t >= Campanone.CRASH:
		return -FOOT
	var k := (t - SNAP) / 22.0
	if k <= 1:
		return RISE * k * k - FOOT
	return RISE * (1.0 - pow((t - SNAP - 22) / float(Campanone.CRASH - SNAP - 22), 2)) - FOOT


# ─── Quello che le sta addosso (chiamate da world_view.gd attorno al suo disegno) ─

## I punti del fotogramma in corso, e dove cade il suo (0, 0).
static func _meta(anim: String, ms: float, loop: bool) -> Dictionary:
	var ix := BossView._index(ID)
	var a: Dictionary = ix.anims[anim]
	var i := int(ms / a.ms)
	return ix.at[anim][i % int(a.n) if loop else clampi(i, 0, int(a.n) - 1)]


static func _origin(x: float, foot: float) -> Vector2:
	return Vector2(roundi(x - 56) + 56, roundi(foot - 127) + 112)


static func _pt(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


## Una catena di ferro, tesa o molle.
static func _chain(c: CanvasItem, a: Vector2, z: Vector2, slack: float) -> void:
	var n := maxi(2, int(a.distance_to(z) / 3.0))
	for i in n + 1:
		var k := i / float(n)
		var p := (a.lerp(z, k) + Vector2(0, slack * sin(k * PI))).round()
		c.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), INK)
	for i in n + 1:
		var k := i / float(n)
		var p := (a.lerp(z, k) + Vector2(0, slack * sin(k * PI))).round()
		c.draw_rect(Rect2(p, Vector2(1, 2) if i % 2 == 0 else Vector2(2, 1)), Color("#9aa6aa") if i % 2 == 0 else Color("#48525c"))


## Sotto il suo disegno: catene, e il battaglio quando la bocca guarda altrove.
static func draw_under(c: CanvasItem, w: World, e: Enemy, x: float, foot: float) -> void:
	if BossView._last.is_empty():
		return
	var l := BossView._last
	var m := _meta(l.anim, l.ms, l.loop)
	var o := _origin(x, foot)
	var b: BossState = e.boss
	if b.form == 1 and b.phase == 1 or b.phase == 2 and _change(b) >= 0 and _change(b) < SNAP:
		_chain(c, HOOKS[0], o + _pt(m.l), 1.0)
		_chain(c, HOOKS[1], o + _pt(m.r), 1.0)
	_mouth_tongue(c, w, b, m, o, false)


static func _mouth_tongue(c: CanvasItem, w: World, b: BossState, m: Dictionary, o: Vector2, front: bool) -> void:
	if (float(m.m[4]) > -0.05) != front or b != null and Campanone.mute(b):
		return
	var tex := BossView._load("campanone_tongue.png")
	if tex == null:
		return
	var ang := Vector2(m.m[2], m.m[3]).angle() + 0.35 * sin(w.tick * 0.07)
	var out := 0.0
	if b != null and b.attack != "":
		var verb: String = _attack(b).verb
		if verb in ["peal", "unheard"]:
			var s := _stroke(b)
			ang += (1.1 * clampf(1.0 - s[0] / float(s[2]), 0, 1)) if s[1] > 14 else -0.9 * cos(s[1] * 0.5) * exp(-s[1] / 8.0)
		elif verb == "clapper" and b.at < int(_attack(b).windup):
			out = 9.0 * b.at / float(_attack(b).windup)
			ang += 0.25 * sin(b.at * 0.9)
		elif verb in ["sevendays", "counterpeal"]:
			ang += 0.5 * sin(w.tick * 0.42)
	var d := posmod(roundi(ang / (PI / 8)), 16)
	var at := (o + _pt(m.m) + Vector2.from_angle(ang) * out).round()
	c.draw_texture_rect_region(tex, Rect2(at.x - 32, at.y - 32, 64, 64), Rect2(d * 64, 0, 64, 64))


## Quanti dei sette anelli di fusione sono incrinati.
static func _cracks(e: Enemy) -> int:
	return clampi(int((1.0 - e.hp / e.max_hp) * 7.15), 0, 7) if e.boss.phase < 3 or e.boss.transition > 0 else maxi(5, int((1.0 - e.hp / e.max_hp) * 7.15))


static func _points(a: Array, o: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(o + Vector2(a[i] + 0.5, a[i + 1] + 0.5))
	return out


## Sopra il suo disegno: anelli incrinati, i giorni accesi, il battaglio nella bocca.
static func draw_over(c: CanvasItem, w: World, e: Enemy, x: float, foot: float) -> void:
	if BossView._last.is_empty():
		return
	var l := BossView._last
	var m := _meta(l.anim, l.ms, l.loop)
	var o := _origin(x, foot)
	var b: BossState = e.boss
	_ring_cracks(c, m, o, _cracks(e))
	if b.attack != "" and _attack(b).verb == "sevendays":
		var A := _attack(b)
		var lit := b.rep if b.at >= int(A.windup) else 0
		for i in 7:
			var a := 0.0
			if i < lit:
				a = 1.0 if i < lit - 1 or (b.at - int(A.windup)) % int(A.every) > 8 else 1.4
			elif i == lit:
				# Il prossimo giorno si accende piano.
				a = 0.7 * (b.at / float(A.windup) if lit == 0 else ((b.at - int(A.windup)) % int(A.every)) / float(A.every))
			if a > 0:
				for part in _runs(m.g[i], o):
					c.draw_polyline(part, Color(1.0, 0.5, 0.2, 0.45 * a), 3.0)
					c.draw_polyline(part, Color(1.0 * maxf(1, a), 0.86, 0.56, minf(1, a)), 1.0)
	var t := _change(b)
	if b.phase == 3 and t >= 20 and t < Campanone.STRIKE:
		# La crepa sale un anello alla volta: l'anello che si spezza manda un lampo freddo.
		var i := clampi((t - 20) / 11, 0, 6)
		for part in _runs(m.g[6 - i], o):
			c.draw_polyline(part, Color(PALE, 1.0 - ((t - 20) % 11) / 11.0), 1.0)
	_mouth_tongue(c, w, b, m, o, true)


## I tratti visibili di un anello di fusione, spezzati dove il bronzo gira dietro.
static func _runs(a: Array, o: Vector2) -> Array:
	var out := []
	var run := PackedVector2Array()
	for p in _points(a, o):
		if not run.is_empty() and run[-1].distance_to(p) > 11:
			if run.size() > 1:
				out.append(run)
			run = PackedVector2Array()
		run.append(p)
	if run.size() > 1:
		out.append(run)
	return out


static func _ring_cracks(c: CanvasItem, m: Dictionary, o: Vector2, n: int) -> void:
	# Dal labbro in giù.
	for i in n:
		var pts := _points(m.c[6 - i], o)
		if pts.size() > 3:
			c.draw_polyline(pts, Color("#0b0d14"), 2.0)
			c.draw_polyline(pts.slice(1, pts.size() - 1), Color(COLD, 0.9), 1.0)


# ─── A terra ────────────────────────────────────────────────────────────

static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var after := _after(w)
	var b: BossState = e.boss if e != null else null
	var t := _change(b) if b != null else -1
	var broken := after >= 0 or b != null and (b.phase > 2 or b.phase == 2 and (t < 0 or t >= SNAP))
	if broken:
		var tex := RoomEnv.backdrop(w, "_rotto")
		if tex != null:
			c.draw_texture_rect_region(tex, YOKE, YOKE)
	_side_ropes(c, w, b if after < 0 else null)
	if after >= 9999:
		_hung(v, c, w, REST, "dritta", 4)
		_planted(c, TONGUE_REST, 0)
		return
	if e == null or after >= 0:
		return
	var up := lift(e) + FOOT
	var k := 1.0 - 0.75 * clampf(up / RISE, 0, 1)
	var wide := 26.0 if b.phase == 1 or t >= 0 and t < SNAP and b.phase == 2 else 32.0
	WorldView._ellipse(c, e.x, e.y + e.def.radius + 1, wide * k, 8 * k, Color(0.01, 0.01, 0.03, 0.5))


## Le corde ai lati: molli, poi si tendono prima di ogni rintocco.
static func _side_ropes(c: CanvasItem, w: World, b: BossState) -> void:
	var pull := 0.0
	if b != null and b.attack != "" and b.spent <= 0 and _attack(b).verb in ["peal", "sevendays", "unheard", "counterpeal"]:
		var s := _stroke(b)
		pull = clampf(1.0 - (s[0] - 1) / 30.0, 0, 1) if s[1] > 6 else 1.0
	for side in [[21.0, 1.0], [458.0, -1.0]]:
		var last := Vector2(side[0], 0)
		for i in range(1, 19):
			var y := i * 14.0
			var bow := (1.0 - pull) * (3.0 * sin(y * 0.03 + w.tick * 0.02 + side[0]) + 2.0) + pull * (w.tick % 2) * 0.7
			var p := Vector2(side[0] + bow * side[1], y).round()
			c.draw_line(last + Vector2(1, 0), p + Vector2(1, 0), ROPE_COL[0], 2.0)
			c.draw_line(last, p, ROPE_COL[2] if pull > 0.5 else ROPE_COL[1], 1.0)
			last = p
		c.draw_rect(Rect2(last - Vector2(1, 2), Vector2(3, 4)), ROPE_COL[1])


## Il battaglio conficcato nel pavimento: testa in giù.
static func _planted(c: CanvasItem, at: Vector2, d: int, mod := Color.WHITE) -> void:
	var tex := BossView._load("campanone_tongue.png")
	if tex == null:
		return
	WorldView._ellipse(c, at.x, at.y + 7, 11, 4, Color(0.01, 0.01, 0.03, 0.55))
	c.draw_texture_rect_region(tex, Rect2(roundi(at.x) - 32, roundi(at.y) - 45, 64, 64), Rect2((4 + d) * 64, 64, 64, 64), mod)
	# Le assi spaccate attorno.
	for i in 5:
		c.draw_rect(Rect2(roundi(at.x) - 9 + i * 4, roundi(at.y) + 6 + (i * 7) % 3, 3, 1 + i % 2), Color("#54483b") if i % 2 == 0 else Color("#16141a"))


## Il battaglio fra i nemici: si colpisce, trema, e in azzurro si vede quanto manca. False se non è il suo.
static func draw_tongue(c: CanvasItem, w: World, k: Enemy) -> bool:
	if k.def.id != "battaglio":
		return false
	var e := boss(w)
	if e == null or e.boss.tongue != k:
		return true
	var b: BossState = e.boss
	var t := w.tick - b.tongue_at
	var left := b.tongue_hold - t
	var x := k.x
	if k.flash > 0 or left < 40 and left % 6 < 2:
		x += (w.tick % 2) * 2 - 1
	_planted(c, Vector2(x, k.y), b.tongue_hits % 2 if t > 8 else 0, Color(1.7, 1.7, 1.7) if k.flash > T.flash_ticks - 2 else Color.WHITE)
	c.draw_arc(Vector2(k.x, k.y + 3), 17, -PI / 2, -PI / 2 + TAU * clampf(left / float(b.tongue_hold), 0, 1), 32, Color(INK, 0.6), 3.0)
	c.draw_arc(Vector2(k.x, k.y + 3), 17, -PI / 2, -PI / 2 + TAU * clampf(left / float(b.tongue_hold), 0, 1), 32, Color(BLUE, 0.85), 1.0)
	var need := int(b.def().tongueHits)
	for i in need:
		var p := Vector2(roundi(k.x) - need * 3 + i * 6, roundi(k.y) + 24)
		c.draw_rect(Rect2(p - Vector2.ONE, Vector2(6, 5)), INK)
		c.draw_rect(Rect2(p, Vector2(4, 3)), BLUE if i >= b.tongue_hits else Color("#2b3c49"))
	return true


static func draw_hazard(c: CanvasItem, w: World, h: Dictionary) -> bool:
	if h.kind != "clapper":
		return false
	var left: float = h.warn - h.t
	if left <= 0:
		WorldView._ring(c, h.x, h.y, h.r + 2 - left, Color(PINK, clampf(1.0 + left / 6.0, 0, 1)), 2.0)
		return true
	var k := clampf(1.0 - left / float(h.warn), 0, 1)
	WorldView._disc(c, h.x, h.y, h.r, Color(PINK, 0.08 + 0.22 * k * k))
	WorldView._ring(c, h.x, h.y, h.r, Color(PINK, 0.45 + 0.55 * k), 1.0)
	WorldView._ellipse(c, h.x, h.y + 2, 3 + 10 * k, 1 + 4 * k, Color(0.01, 0.01, 0.03, 0.3 + 0.4 * k))
	return true


# ─── Telegrafi ──────────────────────────────────────────────────────────

## La luce della crepa sul pavimento: di lì, fra poco, si passa.
static func _gap_light(c: CanvasItem, w: World, at: Vector2, ang: float, gw: float, a: float) -> void:
	for j in 4:
		var r0 := 20.0 + j * 26
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(at + Vector2.from_angle(ang - gw + gw * 2 * i / 6.0) * r0)
		for i in 7:
			pts.append(at + Vector2.from_angle(ang + gw - gw * 2 * i / 6.0) * (r0 + 26))
		var ok := true
		for p in pts:
			ok = ok and p.x > w.ax0 and p.x < w.ax1 and p.y > w.ay0 and p.y < w.ay1
		if ok:
			c.draw_colored_polygon(pts, Color(PALE, a * (0.26 - j * 0.055)))
	for s in [-1, 1]:
		var d := Vector2.from_angle(ang + gw * s)
		c.draw_line(at + d * 24, at + d * 74, Color(PALE, a * 0.55), 1.0)


static func _tighten(c: CanvasItem, at: Vector2, k: float, dust: bool) -> void:
	var r := 66 - 34 * k
	c.draw_arc(at, r + 1, 0, TAU, 48, Color(INK, 0.5 * k), 1.0)
	c.draw_arc(at, r, 0, TAU, 48, Color(Tolls.DUST if dust else Tolls.BRONZE[3], 0.2 + 0.7 * k), 1.0)


static func _shape(c: CanvasItem, a: PackedVector2Array, z: PackedVector2Array, fill: float, edge: float) -> void:
	var pts := a.duplicate()
	for i in range(z.size() - 1, -1, -1):
		pts.append(z[i])
	if not Geometry2D.triangulate_polygon(pts).is_empty():
		c.draw_colored_polygon(pts, Color(PINK, fill))
	else:
		# La curva si avvolge su se stessa: a tratti.
		for i in range(1, a.size()):
			c.draw_line((a[i - 1] + z[i - 1]) / 2, (a[i] + z[i]) / 2, Color(PINK, fill), a[i].distance_to(z[i]))
	c.draw_polyline(a, Color(PINK, edge), 1.0)
	c.draw_polyline(z, Color(PINK, edge), 1.0)


static func draw_telegraph(c: CanvasItem, w: World, e: Enemy) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or b.spent > 0 or b.transition > 0:
		return true
	var A := _attack(b)
	var at := Vector2(e.x, e.y)
	match A.verb:
		"peal", "sevendays", "unheard", "counterpeal":
			var s := _stroke(b)
			var lead: float = minf(30.0, s[2]) if s[1] < 900 else float(s[2])
			if s[0] <= lead:
				var k: float = 1.0 - (s[0] - 1) / lead
				if A.verb != "unheard":
					_tighten(c, at, k, A.verb == "counterpeal")
				if A.has("gw"):
					var n: int = 0 if b.at < int(A.windup) else (b.at - int(A.windup)) / int(A.every) + 1
					_gap_light(c, w, at, b.angle + n * float(A.turn), float(A.gw), k)
		"swoop":
			var k := clampf(b.at / float(A.windup), 0, 1)
			var act := b.at > int(A.windup)
			var out := PackedVector2Array()
			var inn := PackedVector2Array()
			for i in 33:
				var d := Vector2.from_angle(PI / 2 - Campanone.WIDE - 0.06 + (Campanone.WIDE * 2 + 0.12) * i / 32.0)
				out.append(Campanone.PIVOT + d * (Campanone.LONG + float(A.half)))
				inn.append(Campanone.PIVOT + d * (Campanone.LONG - float(A.half)))
			_shape(c, out, inn, 0.14 if act else 0.06 + 0.2 * k * k, 0.8 if act else 0.4 + 0.6 * k)
			c.draw_line(out[0], inn[0], Color(PINK, 0.7 * k), 1.0)
			c.draw_line(out[-1], inn[-1], Color(PINK, 0.7 * k), 1.0)
		"tumble":
			if b.path.size() < 8:
				return true
			var s := b.at - b.path_at
			var locked := s > int(A.windup) - int(A.lock)
			var from := b.path_i if s > int(A.windup) else 0
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			var i := from
			while true:
				var j := mini(i, b.path.size() - 1)
				var d: Vector2 = (b.path[mini(j + 1, b.path.size() - 1)] - b.path[maxi(j - 1, 0)]).normalized().orthogonal() * float(A.half)
				left.append((b.path[j] + d).clamp(Vector2(w.ax0, w.ay0), Vector2(w.ax1, w.ay1)))
				right.append((b.path[j] - d).clamp(Vector2(w.ax0, w.ay0), Vector2(w.ax1, w.ay1)))
				if j == b.path.size() - 1:
					break
				i += 8
			if left.size() > 1:
				var k := clampf(s / float(int(A.windup) - int(A.lock)), 0, 1)
				_shape(c, left, right, 0.26 if locked else 0.05 + 0.08 * k, 1.0 if locked else 0.3 + 0.25 * k)
	return true


## Sopra tutti: il battaglio che cade e quello che torna in bocca.
static func draw_front(c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if not here(w) or e == null or e.dead:
		return
	var b: BossState = e.boss
	var tex := BossView._load("campanone_tongue.png")
	if tex == null:
		return
	for h in w.hazards:
		if h.kind == "clapper" and h.warn - h.t > 0 and h.warn - h.t < 16:
			var left: float = h.warn - h.t
			c.draw_texture_rect_region(tex, Rect2(roundi(h.x) - 32, roundi(h.y - 45 - left * left * 0.8), 64, 64), Rect2(4 * 64, 64, 64, 64), Color(1, 1, 1, clampf((16 - left) / 4.0, 0, 1)))
	if b.fly_at >= 0:
		var k := clampf((w.tick - b.fly_at) / float(Campanone.FLY), 0, 1)
		var to := Vector2(e.x, e.y - 34)
		for i in (4 if b.sent else 1):
			var q := maxf(0, k - i * 0.09)
			var p := b.fly_from.lerp(to, q * q) - Vector2(0, sin(q * PI) * 30)
			var d := posmod(4 + int(q * 26), 16)
			c.draw_texture_rect_region(tex, Rect2(roundi(p.x) - 32, roundi(p.y) - 32, 64, 64), Rect2(d * 64, 64, 64, 64),
				Color.WHITE if i == 0 else Color(0.5, 1.1, 1.6, 0.4 - i * 0.1))


# ─── Addio ──────────────────────────────────────────────────────────────

static func _hung(v, c: CanvasItem, w: World, at: Vector2, anim: String, i: int, down := 1.0) -> void:
	var q := _cell(anim, i)
	var m := _meta(q[0], q[1], false)
	var o := _origin(at.x, at.y + FOOT)
	var turned: bool = m.l[0] > m.r[0]
	for n in 2:
		var hook: Vector2 = HOOKS[n]
		_chain(c, hook, hook.lerp(o + _pt(m.r if (n == 1) != turned else m.l), down), 0.0)
	v._blit(c, BossView._frame(ID, q[0], q[1], false), at.x, at.y + FOOT, 1, 1, 1)
	_ring_cracks(c, m, o, 7)


static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0}
	var t: int = w.tick - int(d.t0)
	var from := Vector2(d.x, d.y)
	var k := smoothstep(0, 1, clampf((t - DOWN) / float(UP - DOWN), 0, 1))
	var at := from.lerp(REST, k)
	WorldView._ellipse(c, at.x, lerpf(from.y, REST.y, k) + 2 + 10 * k, 30 - 6 * k, 8, Color(0.01, 0.01, 0.03, 0.5 - 0.15 * k))
	if t >= RING and t < RING + 130:
		# Il suo rintocco: azzurro, lento, non ferisce nessuno.
		var u := (t - RING) / 130.0
		for i in 3:
			Tolls._wave(c, w, REST.x, REST.y, 34 + u * 230 - i * 7, Color(BLUE, (0.85 - i * 0.25) * (1 - u)), 2.0 - i * 0.5)
	if t < DOWN:
		_hung(v, c, w, at, "f3_trema" if t < 16 else "f3_idle", (t / 3) % 6 if t < 16 else 0, smoothstep(0, 1, t / float(DOWN)))
	elif t < UP:
		_hung(v, c, w, at, "sale", (t / 7) % 6)
	elif t < TURN:
		_hung(v, c, w, at, "gira", int((t - UP) * 14.0 / (TURN - UP)))
	else:
		# Un colpo solo, giusto; poi il dondolio si spegne.
		var amp := 4.0 * minf(1, (t - TURN) / 10.0) * exp(-maxf(0, t - RING) / 110.0)
		_hung(v, c, w, at, "dritta", 4 + roundi(amp * sin((t - TURN) * PI / 28.0)))
	# Quando si gira il battaglio si stacca: a terra, e lì resta.
	var fall := t - UP - 12
	if fall >= 0:
		var q := minf(1, fall / 16.0)
		if q < 1:
			var p := Vector2(at.x, at.y - 20).lerp(TONGUE_REST - Vector2(0, 13), q) - Vector2(0, sin(q * PI) * 10)
			c.draw_texture_rect_region(BossView._load("campanone_tongue.png"), Rect2(roundi(p.x) - 32, roundi(p.y) - 32, 64, 64), Rect2(posmod(12 + int(q * 8), 16) * 64, 64, 64, 64))
		else:
			_planted(c, TONGUE_REST, 0)
	return true


# ─── Suoni ed effetti ───────────────────────────────────────────────────

## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w) or _said == w.tick or silent(w):
		return []
	var out := []
	var after := _after(w)
	if after == RING:
		for f in [130.81, 261.63, 311.13, 392.0, 523.25]:
			out.append([f, 3.2, "sine", 0.16 if f < 300 else 0.08])
	elif after == UP + 28:
		out.append([98.0, 0.3, "triangle", 0.2])
	elif after == 8 or after == 22:
		out.append([146.83, 0.2, "triangle", 0.08])
	for ev in w.events:
		match ev.type:
			"tollBack", "tollDust":
				# Il soffio della polvere: niente campana.
				out.append([61.74 if ev.type == "tollDust" or ev.get("dust", false) else 87.31, 0.7, "sine", 0.2])
			"yokeCreak":
				out.append([[92.5, 98.0, 103.83, 110.0][clampi(int(ev.n), 0, 3)], 0.35, "sawtooth", 0.06])
			"yokeSnap":
				out.append([196.0, 0.12, "sawtooth", 0.12])
				out.append([73.42, 0.5, "triangle", 0.2])
			"bellFall":
				out.append([55.0, 2.4, "sine", 0.34])
				out.append([116.54, 1.8, "sine", 0.14])
				out.append([155.56, 1.4, "triangle", 0.08])
			"clapperLand":
				out.append([82.41, 0.3, "triangle", 0.26])
				out.append([659.26, 0.12, "sine", 0.06])
			"clapperHit":
				out.append([[523.25, 587.33, 659.26, 783.99][clampi(int(ev.n) - 1, 0, 3)], 0.5, "sine", 0.18])
			"bellStunned":
				# L'unico suono di campana dell'ultima fase: è tuo.
				for f in [196.0, 392.0, 466.16, 587.33]:
					out.append([f, 1.6, "sine", 0.12])
			"rollLock":
				out.append([987.77, 0.05, "triangle", 0.1])
			"bellStuck":
				out.append([110.0, 0.5, "sawtooth", 0.07])
				out.append([233.08, 0.9, "triangle", 0.12])
			"bellWall":
				out.append([92.5, 0.9, "sine", 0.24])
				out.append([246.94, 0.5, "triangle", 0.07])
			"bellSwing":
				out.append([123.47, 0.5, "sine", 0.14])
			"day":
				out.append([[261.63, 293.66, 329.63, 349.23, 392.0, 440.0, 493.88][clampi(int(ev.n) - 1, 0, 6)], 0.6, "triangle", 0.1])
			"pitShut":
				out.append([130.81, 0.2, "triangle", 0.12])
	if not out.is_empty():
		_said = w.tick
	return out


## Scosse e schegge degli eventi suoi. True se l'evento era suo e non serve altro.
static func effects(fx, w: World, ev: Dictionary) -> bool:
	match ev.type:
		"yokeCreak":
			fx._trauma(0.12)
			fx._burst(ev.x, ev.y, 5, 10, 50, 0.6, "#b8925f", false)
		"yokeSnap":
			fx._trauma(0.5)
			fx._burst(240, 26, 26, 30, 170, 0.7, "#b8925f", false)
		"bellFall":
			fx._trauma(1)
			fx._flash("#e2b47c", 0.25)
			fx._burst(ev.x, ev.y + 14, 40, 40, 210, 0.7, "#a9a294", false)
			fx._burst(ev.x, ev.y + 10, 16, 40, 160, 0.6, "#dba070", false)
		"clapperLand":
			fx._trauma(0.35)
			fx._burst(ev.x, ev.y + 4, 16, 30, 130, 0.45, "#a9a294", false)
		"clapperHit":
			fx._trauma(0.12)
			fx._burst(ev.x, ev.y - 10, 8, 40, 130, 0.3, "#6fd6ff", true)
		"bellStunned":
			fx._trauma(0.45)
			fx._flash("#6fd6ff", 0.1)
		"bellStuck":
			fx._trauma(0.6)
			fx._burst(ev.x, ev.y + 12, 26, 30, 150, 0.6, "#a9a294", false)
		"bellWall":
			fx._trauma(0.4)
			fx._burst(ev.x, ev.y, 18, 30, 140, 0.5, "#a9a294", false)
		"day":
			fx._trauma(0.12)
		"pitShut":
			fx._trauma(0.15)
			fx._burst(ev.x, ev.y, 12, 10, 60, 0.5, "#a9a294", false)
		"tollDust", "tollBack", "unheard", "bellSwing", "rollLock", "clapperBack":
			pass
		"hazardHit":
			return ev.kind == "clapper"
		_:
			return false
	return true


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var after := _after(w)
	if after >= RING and after < RING + 160:
		var a := 1.0 - (after - RING) / 160.0
		v._glow(c, v._glow_warm, REST.x - 60, REST.y - 90, Color(BLUE, 0.7 * a))
	if after >= 0 or e == null:
		v._glow(c, v._glow_warm, REST.x - 60, REST.y - 90, Color(1, 0.78, 0.5, 0.4))
		return
	var b: BossState = e.boss
	if lift(e) > 20:
		return
	v._glow(c, v._glow_warm, e.x - 60, e.y - 84, Color(1, 0.76, 0.46, 0.5 if b.phase == 1 else 0.3))
	if b.phase > 1:
		var k := 0.8 + 0.2 * sin(w.tick * 0.11)
		v._glow(c, v._glow40, e.x - 30, e.y - 36, Color(PALE, 0.3 * k))
	if b.outcome == "stordita" and b.spent > 0:
		v._glow(c, v._glow_warm, e.x - 60, e.y - 84, Color(BLUE, 0.4))
