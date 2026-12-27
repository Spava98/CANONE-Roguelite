class_name ContrappesoView
## Il pozzo dei pesi (docs/plan/boss-redesign.md §20): pose del Contrappeso, la catena che vi lega, i pesi che cadono, l'ago sulla
## parete, i telegrafi e l'addio. Chiamata da boss_view.gd, room_env.gd, campanile_env.gd e fx.gd; arte da
## art/aseprite/contrappeso.lua e contrappeso_room.lua. Solo disegno: non tocca la simulazione.

const ROOM := "boss_contrappeso"
const ID := "contrappeso"
const FOOT := 10.0
const PINK := Color("#ff5a7a")
const BLUE := Color("#6fd6ff")
const INK := Color("#080a14")
const DUST := "#a39c8c"
## I pesi appesi alla parete: x, lunghezza della catena, misura.
const WEIGHTS := [[72, 4, 1], [104, 9, 0], [168, 3, 2], [312, 6, 0], [376, 3, 2], [408, 10, 1]]
## Cambio: quando si spezza la fascia, quando lancia il gancio, quando arriva.
const SNAP := 18
const THROW := 62
const CLASP := 84
## Addio: la catena si scioglie, arriva al perno, si posa, suona la campana lontana, è una pietra.
const LOOSE := 16
const HOME := 80
const DOWN := 128
const BELL := 134
const STONE := 180

static var _face := 1
static var _end := {}
static var _said := -1
static var _needle := 0.0
static var _fallen := []


static func reset() -> void:
	_face = 1
	_end = {}
	_said = -1
	_needle = 0.0
	_fallen = []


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


## Mentre si posa e ascolta, la musica tace: si deve sentire la campana.
static func hushed(w: World) -> bool:
	return here(w) and _after(w) >= 0 and _after(w) < 300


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
		return _stretch("trans", t / 90.0)
	if b.spent > 0:
		return [f + ("affondato" if b.outcome == "affondato" else "stordito"), now, true]
	var A := _attack(b)
	var k: int = b.at - int(A.get("windup", 0))
	match A.get("verb", ""):
		"sway":
			if k <= 0:
				return _stretch(f + "su", b.at / float(int(A.windup) - 8))
			if b.path_at >= 0 and b.at - b.path_at < int(A.hold):
				return _cell(f + "stordito", 1 + (b.at - b.path_at) / 6)
			return [f + "corsa", now, true]
		"twins":
			return ["f1_pesi", b.at * 1000.0 / 60.0, true]
		"plumb":
			return [f + "appeso", now, true] if k < 0 else _cell(f + "affondato", 0)
		"yank":
			if b.snag != Vector2.INF:
				return ["f2_trascinato", now, true]
			if k < 0:
				return ["f2_avvolge", b.at * 1000.0 / 60.0 * (0.7 + b.at / 56.0), true]
			if k < int(A.haul):
				return ["f2_tira", now, true]
			return _cell("f2_pugni", int((k - int(A.haul)) * 3.0 / int(A.after))) if k < int(A.haul) + int(A.after) else _cell("f2_pugni", 3 + (k - int(A.haul) - int(A.after)) / 4)
	var moved := Vector2(e.x - e.px, e.y - e.py).length()
	if moved > 0.25:
		return [f + ("passo" if b.phase == 1 else "trascinato"), now, true]
	return [f + "idle", now, true]


static func face(w: World, e: Enemy) -> int:
	var b: BossState = e.boss
	if b.attack != "" and _attack(b).verb == "sway" and b.at > 1:
		_face = 1 if cos(b.angle) * (-1.0 if b.path_at >= 0 and b.at - b.path_at > int(_attack(b).hold) else 1.0) >= 0 else -1
	elif b.snag != Vector2.INF:
		_face = 1 if b.snag.x >= e.x else -1
	elif b.spent <= 0 and absf(w.player.x - e.x) > 10:
		_face = 1 if w.player.x > e.x else -1
	return _face


## Quanto è salito nel buio (solo Caduta).
static func height(e: Enemy) -> float:
	var b: BossState = e.boss
	var A := _attack(b)
	if A.get("verb", "") != "plumb" or b.at >= int(A.windup):
		return 0.0
	var left := int(A.windup) - b.at
	return minf(pow(b.at / 11.0, 2) * 90.0, left * left * 1.7)


static func lift(e: Enemy) -> float:
	return height(e) - FOOT


# ─── La catena ──────────────────────────────────────────────────────────

static func _shoulder(e: Enemy) -> Vector2:
	var at := Vector2(e.x, e.y + e.def.radius - height(e))
	var l := BossView._last
	if l.is_empty() or l.get("id") != ID:
		return at + Vector2(18 * _face, -20)
	var a: Dictionary = BossView._index(ID).anims[l.anim]
	var i := int(l.ms / a.ms)
	var m: Dictionary = BossView._index(ID).at[l.anim][i % int(a.n) if l.loop else clampi(i, 0, int(a.n) - 1)]
	return at + Vector2(m.s[0] * _face, m.s[1])


## `lit` 0–1: quanti anelli, partendo da lui, sono accesi.
static func _links(c: CanvasItem, a: Vector2, z: Vector2, sag: float, lit := 0.0, col := PINK) -> void:
	var n := maxi(2, int((a.distance_to(z) + sag * 0.6) / 3.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		var k := i / float(n)
		pts.append((a.lerp(z, k) + Vector2(0, sag * sin(k * PI))).round())
	for p in pts:
		c.draw_rect(Rect2(p - Vector2.ONE, Vector2(4, 4)), INK)
	for i in n + 1:
		var on := lit > 0 and i <= lit * n
		c.draw_rect(Rect2(pts[i], Vector2(1, 2) if i % 2 == 0 else Vector2(2, 1)), (col if i % 2 == 0 else col.darkened(0.25)) if on else (Color("#d4dcd8") if i % 2 == 0 else Color("#6c7880")))


static func _hook(c: CanvasItem, at: Vector2, flip: bool) -> void:
	var tex := BossView._load("contrappeso_fx.png")
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(at.x) - 8, roundi(at.y) - 10, -16 if flip else 16, 20), Rect2(96, 0, 32, 40))


static func _draw_chain(c: CanvasItem, w: World, e: Enemy) -> void:
	var b: BossState = e.boss
	var t := _change(b)
	if b.phase != 2 or t >= 0 and t < THROW:
		return
	var a := _shoulder(e)
	var me := Vector2(w.player.x, w.player.y - 5)
	var far := a.distance_to(me)
	if t >= 0:
		var k := smoothstep(0, 1, clampf((t - THROW) / float(CLASP - THROW), 0, 1))
		var tip := a.lerp(me, k) - Vector2(0, sin(k * PI) * 22)
		_links(c, a, tip, -8.0 * sin(k * PI))
		if k < 1:
			_hook(c, tip, me.x < a.x)
		return
	var A := _attack(b)
	var yank: bool = A.get("verb", "") == "yank"
	# Molle: gli anelli in più pendono fino a terra.
	var sag := clampf((b.leash - far) * 0.3, 0, 20)
	if b.snag != Vector2.INF:
		var post := b.snag + Vector2(0, -8)
		_links(c, a, post, 0, 1.0, BLUE)
		_links(c, post, me, 4)
		return
	var lit := 0.0
	if yank:
		lit = clampf(b.at / float(A.windup), 0, 1) if b.at < int(A.windup) + int(A.haul) else 0.0
		sag *= 1.0 - minf(1, b.at / 20.0)
	elif w.player.state == "dash" and far > b.leash - 4 and b.spent <= 0 and b.attack == "":
		lit = 1.0
		_links(c, a, me, 0, 1.0, BLUE)
		return
	_links(c, a, me, sag, lit)
	c.draw_rect(Rect2(me.round() - Vector2(2, 0), Vector2(5, 2)), Color("#9aa6aa"))


# ─── A terra ────────────────────────────────────────────────────────────

static func _weight(c: CanvasItem, x: float, y: float, k: int, a := 1.0) -> void:
	var tex := BossView._load("contrappeso_fx.png")
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(x) - 16, roundi(y) - 35, 32, 40), Rect2(k * 32, 0, 32, 40), Color(a, a, a))


static func _size_of(h: Dictionary) -> int:
	return posmod(int(h.x) + int(h.y), 3)


## L'ago pende dalla parte di chi è più lontano dal perno; nella seconda fase trema; quando lui si posa sta dritto.
static func _draw_needle(c: CanvasItem, w: World, e: Enemy, after: int) -> void:
	var to := 0.0
	var shake := 0.0
	if after < 0 and e != null:
		to = clampf((w.player.x + e.x - 480) / 200.0, -1, 1)
		var t := _change(e.boss)
		if t >= 0:
			to = 0.0
		elif e.boss.phase == 2:
			shake = 0.05 * sin(w.tick * 0.9)
	_needle = lerpf(_needle, to, 0.06)
	if after >= BELL and after < 400:
		shake = 0.12 * exp(-(after - BELL) / 50.0) * sin((after - BELL) * 0.35)
	var d := Vector2.from_angle(PI / 2 - (_needle * 1.1 + shake))
	var o := Vector2(240, 14)
	c.draw_line(o + Vector2(1, 1), o + d * 27 + Vector2(1, 1), Color(INK, 0.6), 3.0)
	c.draw_line(o, o + d * 27, INK, 3.0)
	c.draw_line(o, o + d * 26, Color("#d4b478"), 1.0)
	c.draw_line(o, o + d * 14, Color("#f4deaa"), 2.0)
	c.draw_rect(Rect2(237, 12, 7, 6), INK)
	c.draw_rect(Rect2(238, 13, 5, 4), Color("#9aa6aa"))


static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var after := _after(w)
	_draw_needle(c, w, e, after)
	var swing := 0.0
	if after < 0 and e != null and e.boss.phase == 2:
		swing = minf(1, (90 - e.boss.transition) / 40.0)
	elif after >= 0:
		swing = maxf(0, 1 - after / 160.0)
	for i in WEIGHTS.size():
		var q: Array = WEIGHTS[i]
		var a := swing * 0.32 * sin(w.tick * 0.05 + i * 1.3)
		var end := Vector2(q[0] + sin(a) * 26, q[1] + 26 * cos(a))
		_links(c, Vector2(q[0], 4), end - Vector2(0, 22), 0)
		_weight(c, end.x, end.y, q[2], 0.62)
	# I pesi appena caduti restano un attimo piantati, poi le catene li ritirano su.
	for h in w.hazards:
		if h.kind == "weight" and h.t == h.warn and not _fallen.any(func(q): return q[0] == h.x and q[1] == h.y):
			_fallen.append([h.x, h.y, _size_of(h), w.tick])
	_fallen = _fallen.filter(func(q): return w.tick >= q[3] and w.tick - q[3] < 40)
	for q in _fallen:
		var t: int = w.tick - q[3]
		var up := pow(maxf(0, t - 20), 2) * 0.7
		WorldView._ellipse(c, q[0], q[1] + 2, 12 - minf(8, up * 0.05), 4, Color(0.01, 0.01, 0.03, 0.5))
		if up < 200:
			_links(c, Vector2(q[0], q[1] - 32 - up), Vector2(q[0], maxf(-20, q[1] - 90 - up)), 0)
			_weight(c, q[0], q[1] + 4 - up, q[2])
	if after >= 9999:
		# Qui sotto le luci lo schiariscono: più scuro, per restare pietra.
		_stone(v, c, after, Color(0.8, 0.8, 0.82))
		return
	if e == null or after >= 0:
		return
	var up := height(e)
	var b: BossState = e.boss
	if up < 100:
		var k := 1.0 - up / 130.0
		WorldView._ellipse(c, e.x, e.y + e.def.radius, 22 * k, 7 * k, Color(0.01, 0.01, 0.03, 0.5))
	if b.outcome == "affondato" and (b.spent > 0 or b.attack != "" and b.at >= int(_attack(b).windup)):
		# Le assi spaccate attorno a lui.
		for i in 14:
			var d := Vector2.from_angle(i * TAU / 14 + 0.2) * Vector2(1, 0.45)
			var at := Vector2(e.x, e.y + 7)
			c.draw_line(at + d * 19, at + d * (25 + (i * 7) % 6), INK, 3.0)
			c.draw_line(at + d * 20, at + d * (24 + (i * 7) % 6), Color("#85684a"), 1.0)
	if not e.under:
		_draw_chain(c, w, e)


static func draw_hazard(c: CanvasItem, w: World, h: Dictionary) -> bool:
	if h.kind not in ["weight", "plumb", "fists"]:
		return false
	var left: float = h.warn - h.t
	if left <= 0:
		WorldView._ring(c, h.x, h.y, h.r + 2 - left, Color(PINK, clampf(1.0 + left / 6.0, 0, 1)), 2.0)
		return true
	var k := clampf(1.0 - left / float(h.warn), 0, 1)
	WorldView._disc(c, h.x, h.y, h.r, Color(PINK, 0.07 + 0.22 * k * k))
	WorldView._ring(c, h.x, h.y, h.r, Color(PINK, 0.45 + 0.55 * k), 1.0)
	if h.kind == "fists":
		return true
	var big := 20.0 if h.kind == "plumb" else 12.0
	WorldView._ellipse(c, h.x, h.y + 2, 4 + (big - 4) * k, 1 + big * 0.36 * k, Color(0.01, 0.01, 0.03, 0.3 + 0.4 * k))
	if h.kind == "plumb" and left <= 20:
		# Ferma: di qui non si sposta più.
		WorldView._ring(c, h.x, h.y, h.r + left * 0.8, Color(PINK, 1.0 - left / 20.0), 1.0)
	return true


# ─── Telegrafi ──────────────────────────────────────────────────────────

## Fin dove arriva la corsa: il muro, o il pilastro che prende in pieno.
static func _reach(w: World, from: Vector2, dir: Vector2, r: float) -> Array:
	var d := 600.0
	if absf(dir.x) > 0.001:
		d = minf(d, ((w.ax1 if dir.x > 0 else w.ax0) - from.x) / dir.x)
	if absf(dir.y) > 0.001:
		d = minf(d, ((w.ay1 if dir.y > 0 else w.ay0) - from.y) / dir.y)
	var post := Vector2.INF
	for ob in w.obstacles:
		var gap := Vector2(ob.x, ob.y) - from
		if absf(gap.cross(dir)) < Contrappeso.CORE and gap.dot(dir) > 0 and gap.dot(dir) - ob.r - r < d:
			d = gap.dot(dir) - ob.r - r
			post = Vector2(ob.x, ob.y)
	return [maxf(d, 0), post]


static func draw_telegraph(c: CanvasItem, w: World, e: Enemy) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or b.spent > 0 or b.transition > 0:
		return true
	var A := _attack(b)
	match A.verb:
		"sway":
			if b.path.is_empty():
				return true
			var dir := Vector2.from_angle(b.angle)
			var side := dir.orthogonal() * float(A.half)
			var room := PackedVector2Array([Vector2(w.ax0, w.ay0), Vector2(w.ax1, w.ay0), Vector2(w.ax1, w.ay1), Vector2(w.ax0, w.ay1)])
			var from: Vector2 = b.path[0]
			var act := b.at > int(A.windup)
			var locked := b.at > int(A.windup) - int(A.lock)
			var k := clampf(b.at / float(int(A.windup) - int(A.lock)), 0, 1)
			var stop := _reach(w, from, dir, e.def.radius)
			var to: Vector2 = b.path[-1] if b.path_at >= 0 else from + dir * (float(stop[0]) + e.def.radius)
			var line := PackedVector2Array([from - side, to - side, to + side, from + side])
			for part in Geometry2D.intersect_polygons(line, room):
				c.draw_colored_polygon(part, Color(PINK, 0.16 if act else 0.28 if locked else 0.05 + 0.12 * k))
				var edge: PackedVector2Array = part.duplicate()
				edge.append(part[0])
				c.draw_polyline(edge, Color(PINK, 0.8 if act else 1.0 if locked else 0.35 + 0.3 * k), 1.0)
			# Frecce: andata, e ritorno.
			var back := b.path_at >= 0
			var long := from.distance_to(to)
			for i in int(long / 26):
				var q := fposmod(i * 26 + (w.tick * 1.4), long)
				var at: Vector2 = to - dir * q if back else from + dir * q
				var s := -dir if back else dir
				if at.distance_to(Vector2(e.x, e.y)) > 24:
					c.draw_polyline(PackedVector2Array([at - s * 4 + side * 0.3, at, at - s * 4 - side * 0.3]), Color(PINK, 0.4 + 0.4 * k), 1.0)
			if stop[1] != Vector2.INF and b.path_at < 0:
				_post_glow(c, w, stop[1])
		"yank":
			if b.snag != Vector2.INF:
				_post_glow(c, w, b.snag)
			elif b.at < int(A.windup):
				var post := Contrappeso.between(w, Vector2(e.x, e.y), Vector2(w.player.x, w.player.y))
				if post != Vector2.INF:
					_post_glow(c, w, post)
	return true


## Il pilastro che ti sta salvando: un anello azzurro alla base.
static func _post_glow(c: CanvasItem, w: World, at: Vector2) -> void:
	var k := 0.65 + 0.35 * sin(w.tick * 0.3)
	WorldView._ellipse(c, at.x, at.y + 3, 19, 10, Color(BLUE, 0.14 * k))
	c.draw_set_transform(Vector2(at.x, at.y + 3), 0, Vector2(1, 0.55))
	c.draw_arc(Vector2.ZERO, 19, 0, TAU, 32, Color(BLUE, 0.9 * k), 1.5)
	c.draw_set_transform(Vector2.ZERO)


## Sopra tutti: i pesi che scendono, e lui mentre è per aria.
static func draw_front(c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if not here(w) or e == null or e.dead:
		return
	for h in w.hazards:
		var left: float = h.warn - h.t
		if h.kind == "weight" and left > 0 and left < 15:
			var y: float = h.y + 4 - left * left * 1.1
			_links(c, Vector2(h.x, y - 36), Vector2(h.x, y - 110), 0)
			_weight(c, h.x, y, _size_of(h))
	if e.under:
		var up := height(e)
		if e.y - up < -30:
			return
		var A := _attack(e.boss)
		var falling: bool = int(A.windup) - e.boss.at < 14
		var x: float = e.boss.mark.x if falling and not e.boss.mark.is_empty() else e.x
		var y: float = e.boss.mark.y if falling and not e.boss.mark.is_empty() else e.y
		var tex := BossView._frame(ID, "f%d_appeso" % e.boss.phase, w.tick * 1000.0 / 60.0, true)
		if tex != null:
			var foot: float = y + e.def.radius + FOOT - up
			_links(c, Vector2(x, foot - 60), Vector2(x, foot - 160), 0)
			c.draw_texture_rect(tex, Rect2(roundi(x - tex.get_width() / 2.0), roundi(foot - tex.get_height()), tex.get_width(), tex.get_height()), false)


# ─── Il pilastro ────────────────────────────────────────────────────────

static func draw_pillar(c: CanvasItem, w: World, ob: Dictionary, i: int) -> void:
	var tex := BossView._load("contrappeso_pillar.png")
	if tex == null:
		return
	var x := 0.0
	var e := boss(w)
	# Trema quando lui ci sbatte.
	if e != null and not e.dead and e.boss.spent > 76 and e.boss.outcome != "affondato" and Vector2(e.x - ob.x, e.y - ob.y).length() < 34:
		x = (w.tick % 2) * 2 - 1
	c.draw_texture_rect_region(tex, Rect2(roundi(ob.x + x) - 20, roundi(ob.y) - 47, 40, 64), Rect2((i % 2) * 40, 0, 40, 64))


# ─── Addio ──────────────────────────────────────────────────────────────

static func _stone(v, c: CanvasItem, after: int, mod := Color.WHITE) -> void:
	var at := Contrappeso.PIVOT
	WorldView._ellipse(c, at.x, at.y + 10, 24, 8, Color(0.01, 0.01, 0.03, 0.5))
	# L'anello, alzato ad ascoltare, si riabbassa: poi è una pietra.
	var q := _cell("ascolta", 5 - (after - STONE - 40) / 8 if after < 9999 else 0)
	v._blit(c, BossView._frame(ID, q[0], q[1], false), at.x, at.y + 10 + FOOT, 1, 1, 1, mod)


static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0}
	var t: int = w.tick - int(d.t0)
	if t >= STONE:
		_stone(v, c, t)
		return true
	var from := Vector2(d.x, d.y - 10)
	var k := smoothstep(0, 1, clampf((t - LOOSE) / float(HOME - LOOSE), 0, 1))
	var at := from.lerp(Contrappeso.PIVOT, k)
	var side := 1 if Contrappeso.PIVOT.x >= from.x else -1
	WorldView._ellipse(c, at.x, at.y + 10, 22, 7, Color(0.01, 0.01, 0.03, 0.5))
	var q := _cell("f2_stordito", (t / 5) % 8)
	if t >= DOWN:
		q = _stretch("ascolta", (t - BELL - 6) / 34.0)
	elif t >= HOME:
		q = _stretch("posa", (t - HOME) / float(DOWN - HOME))
	elif t >= LOOSE:
		q = ["f2_passo", t * 1000.0 / 60.0, true]
	if t < HOME:
		# La catena cade a terra e lui se la riprende.
		var a := at + Vector2(18 * side, -10)
		var me := Vector2(w.player.x, w.player.y - 5)
		var tip := me.lerp(a + Vector2(12 * side, 16), smoothstep(0, 1, clampf((t - 6) / 40.0, 0, 1)))
		tip.y = minf(tip.y + minf(t, 12), maxf(me.y + 8, a.y + 20))
		_links(c, a, tip, 12)
		_hook(c, tip, tip.x < a.x)
	v._blit(c, BossView._frame(ID, q[0], q[1], q[2]), at.x, at.y + 10 + FOOT, side if t < HOME else 1, 1, 1)
	return true


# ─── Suoni ed effetti ───────────────────────────────────────────────────

## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick. Lui non suona: sono pietra e ferro.
static func notes(w: World) -> Array:
	if not here(w) or _said == w.tick:
		return []
	var out := []
	var after := _after(w)
	var e := boss(w)
	if after == BELL:
		# Lontanissima.
		for f in [130.81, 311.13, 392.0]:
			out.append([f, 3.4, "sine", 0.05])
	elif after == DOWN - 4:
		out.append([55.0, 0.6, "sine", 0.22])
	elif after == LOOSE:
		out.append([1318.5, 0.05, "triangle", 0.05])
	if e != null and not e.dead:
		var b: BossState = e.boss
		var t := _change(b)
		if t == SNAP:
			out.append([233.08, 0.14, "sawtooth", 0.1])
			out.append([69.3, 0.5, "triangle", 0.18])
		elif t == CLASP:
			out.append([1046.5, 0.08, "triangle", 0.1])
			out.append([523.25, 0.12, "triangle", 0.08])
		if b.attack != "" and b.spent <= 0:
			var A := _attack(b)
			if A.verb == "yank" and b.snag == Vector2.INF and b.at < int(A.windup) and b.at % 8 == 0:
				out.append([220.0 * pow(1.0595, b.at / 8), 0.06, "triangle", 0.08])
			elif A.verb == "twins" and b.at % 10 == 5 and b.at < 110:
				out.append([330.0, 0.04, "triangle", 0.04])
	for ev in w.events:
		match ev.type:
			"stoneCrash":
				out.append([49.0, 0.9, "sine", 0.32])
				out.append([98.0, 0.4, "triangle", 0.2])
				out.append([587.33, 0.5, "sine", 0.1])
			"stoneFall":
				out.append([43.65, 1.2, "sine", 0.34])
				out.append([87.31, 0.5, "triangle", 0.16])
			"stoneFists":
				out.append([55.0, 0.6, "sine", 0.3])
				out.append([110.0, 0.2, "triangle", 0.16])
			"swayLock":
				out.append([880.0, 0.05, "triangle", 0.09])
			"swayWall":
				out.append([61.74, 0.5, "sine", 0.22])
			"swayBack":
				out.append([146.83, 0.3, "triangle", 0.08])
			"chainPull":
				out.append([174.61, 0.3, "sawtooth", 0.08])
			"chainSnag", "chainTug":
				out.append([392.0, 0.12, "triangle", 0.12])
				out.append([196.0, 0.25, "sawtooth", 0.05])
			"hazardHit":
				if ev.kind == "weight":
					out.append([[82.41, 77.78, 73.42][posmod(int(ev.x) + int(ev.y), 3)], 0.3, "triangle", 0.14])
	if not out.is_empty():
		_said = w.tick
	return out


## Scosse e schegge degli eventi suoi. True se l'evento era suo e non serve altro.
static func effects(fx, w: World, ev: Dictionary) -> bool:
	match ev.type:
		"stoneCrash":
			fx._trauma(0.6)
			fx._flash("#6fd6ff", 0.08)
			fx._burst((ev.x + ev.bx) / 2, (ev.y + ev.by) / 2 - 8, 26, 40, 170, 0.6, DUST, false)
			fx._burst(ev.x, ev.y - 20, 10, 20, 90, 0.5, "#6fd6ff", false)
		"stoneFall":
			fx._trauma(0.7)
			fx._burst(ev.x, ev.y + 8, 30, 40, 190, 0.6, "#85684a", false)
			fx._burst(ev.x, ev.y + 6, 14, 30, 130, 0.5, DUST, false)
		"stoneFists":
			fx._trauma(0.5)
			fx._burst(ev.x, ev.y + 8, 22, 50, 170, 0.45, DUST, false)
		"swayWall":
			fx._trauma(0.35)
			fx._burst(ev.x, ev.y, 14, 30, 130, 0.45, DUST, false)
		"chainSnag":
			fx._trauma(0.2)
			fx._burst(ev.x, ev.y - 8, 10, 40, 120, 0.35, "#6fd6ff", true)
		"chainTug":
			fx._burst(ev.x, ev.y + 8, 6, 20, 70, 0.35, DUST, false)
		"swayLock", "swayBack", "chainPull":
			pass
		"hazardHit":
			if ev.kind == "weight":
				fx._trauma(0.14)
				fx._burst(ev.x, ev.y + 2, 7, 25, 100, 0.35, DUST, false)
			return ev.kind in ["weight", "plumb", "fists"]
		_:
			return false
	return true


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var after := _after(w)
	if after >= 0 or e == null:
		v._glow(c, v._glow_warm, Contrappeso.PIVOT.x - 60, Contrappeso.PIVOT.y - 70, Color(1, 0.86, 0.66, (0.12 if after >= 9999 else 0.34) * clampf((after - HOME) / 60.0, 0, 1)))
		return
	if height(e) < 60:
		var dazed: bool = e.boss.spent > 0 and e.boss.outcome != "affondato"
		v._glow(c, v._glow_warm, e.x - 60, e.y - 70, Color(BLUE, 0.34) if dazed else Color(1, 0.86, 0.66, 0.34))
