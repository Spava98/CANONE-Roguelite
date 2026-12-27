class_name ScampanioView
## La piazza dello Scampanio (docs/plan/boss-redesign.md §23): pose, campane che dondolano ognuna per conto suo, bandierine,
## corsie, corde, luminarie, le due campane a terra, i due cambi e l'addio. Chiamata da boss_view.gd, world_view.gd,
## campanile_env.gd e fx.gd; arte da art/aseprite/scampanio.lua e scampanio_room.lua. Solo disegno.

const ROOM := "boss_scampanio"
const ID := "scampanio"
const FOOT := 14.0
const PINK := Color("#ff5a7a")
const BLUE := Color("#6fd6ff")
const INK := Color("#080a14")
const WARM := Color("#ffcf5c")
const BONE := Color("#c8bca2")
const ROPE := Color("#86693f")
const TONES := [196.0, 246.94, 293.66, 392.0, 493.88]
## Quanto dura il volo delle campane che cadono; quando la terza si stacca, e quanto rotola.
const DROP := 32
const THIRD := 90
const ROLL := 78
const DARK_AT := 20
const TURNED := 118
## Addio: si sposta dal posto della banda, le due campane si fermano, si siede, le luminarie un'ultima volta, il nastro.
const WALK := 70
const HUSH := [100, 140]
const SIT := 140
const GLOW := 176
const GLOW_OFF := 226
const DONE := 240
const FLAG_Y := 21.0

static var _end := {}
static var _said := -1
static var _titled := -1
static var _ang := [0.0, 0.0, 0.0, 0.0, 0.0]
static var _vel := [0.0, 0.0, 0.0, 0.0, 0.0]
static var _tick := -1
static var _flash: Array = []
static var _row: Array = []
static var _row_from: Array = []
static var _row_t0 := -99
static var _march := -999


static func reset() -> void:
	_end = {}
	_said = -1
	_titled = -1
	_ang = [0.0, 0.0, 0.0, 0.0, 0.0]
	_vel = [0.0, 0.0, 0.0, 0.0, 0.0]
	_tick = -1
	_flash = []
	_row = []
	_row_from = []
	_row_t0 = -99
	_march = -999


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


static func _listening(b: BossState) -> bool:
	return b.outcome == "in_ascolto" and b.spent > 0


static func hushed(w: World) -> bool:
	if not here(w):
		return false
	var after := _after(w)
	if after >= 0:
		return after < DONE + 40
	var e := boss(w)
	return e != null and (_listening(e.boss) or e.boss.attack == "richiamo" or e.boss.phase == 3 and _change(e.boss) > THIRD)


# ─── Posa ───────────────────────────────────────────────────────────────

static func _cell(anim: String, i: int) -> Array:
	var a: Dictionary = BossView._index(ID).anims[anim]
	return [anim, (clampi(i, 0, int(a.n) - 1) + 0.5) * a.ms, false]


static func _stretch(anim: String, k: float) -> Array:
	return _cell(anim, int(clampf(k, 0, 0.999) * BossView._index(ID).anims[anim].n))


static func _side(d: Vector2) -> String:
	return "g" if absf(d.x) < absf(d.y) * 0.8 else "l" if d.x < 0 else "r"


static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var now := w.tick * 1000.0 / 60.0
	var f := "f%d_" % b.phase
	var t := _change(b)
	if t >= 0:
		return _stretch("trans%d" % (b.phase - 1), t / float(b.def().phases[b.phase - 1].transition))
	if b.spent > 0:
		if _listening(b):
			return [f + "ascolta", now, true]
		if b.outcome == "a_terra":
			return _stretch(f + "rialza_" + _side(Vector2(b.aim_x, b.aim_y)), 1.0 - b.spent / 80.0)
		return [f + "seduto", now, true]
	var A := _attack(b)
	var k: int = b.at - int(A.get("windup", 0))
	match A.get("verb", ""):
		"change":
			return _stretch(f + "alza", b.at / 20.0) if b.at < 20 else [f + "giro", now, true]
		"waves":
			if k >= 0 and k % int(A.every) < 14 and k / int(A.every) < int(A.count):
				return [f + "scuote", now, true]
			return _cell(f + "alza", mini(5, b.at / 5) if b.at < 30 else 4 + b.at / 9 % 2)
		"cross":
			return _cell(f + "alza", mini(5, b.at / 5) if b.at < 30 else 4 + b.at / 9 % 2)
		"summon":
			return [f + "scuote", now, true]
		"stagger":
			if b.lean.is_empty():
				return [f + "idle", now, true]
			# La parte da cui cade serve anche dopo, per rialzarsi.
			b.aim_x = b.lean.dir.x
			b.aim_y = b.lean.dir.y
			var d := _side(b.lean.dir)
			var n: int = -int(b.lean.left)
			if n < 0:
				return _stretch(f + "pende_" + d, 1.0 + n / 50.0 + 0.2)
			return _stretch(f + "cade_" + d, n / 19.0) if n < 20 else _stretch(f + "rialza_" + d, (n - 20) / 20.0)
	if b.attack == "" and not Scampanio.rests(w, e):
		return _cell(f + "passo", int(fposmod(b.roam, Scampanio.LIMP) / 4))
	return [f + "idle", now, true]


static func lift(_e: Enemy) -> float:
	return -FOOT


# ─── Le campane ─────────────────────────────────────────────────────────

## Ognuna è un pendolo: riceve una spinta quando suona, e mentre la sua corsia avvisa resta tirata indietro.
static func _step(w: World) -> void:
	var gone := w.tick - _tick
	if gone <= 0 and gone > -5:
		return
	_tick = w.tick
	if w.freeze > 0:
		return
	var e := boss(w)
	var after := _after(w)
	var on := {}
	var wild := 0.0
	if e != null and after < 0:
		var b: BossState = e.boss
		on = Scampanio.lit(b)
		var t := _change(b)
		if t >= 0 and b.phase == 2:
			wild = clampf(t / 60.0, 0.2, 1) * (1.0 if t < 150 else 0.3)
		elif t >= 0:
			wild = 0.4 if t < THIRD else 0.0
		elif b.attack in ["croce", "croce2"]:
			wild = 0.35
		elif b.attack == "campanelle":
			wild = 0.6
		if b.phase == 2 and b.attack == "ondate":
			# Quella che sta per suonare si inclina.
			var A := _attack(b)
			var k: int = b.at - int(A.windup)
			var i := maxi(0, ceili(k / float(A.every)))
			var left := i * int(A.every) - k
			if i < int(A.count) and left < 44:
				on = {i % 2: left}
	for s in mini(gone, 4) if gone > 0 else 1:
		for i in 5:
			var pull := 0.0
			if on.has(i):
				pull = -0.55 * clampf(1.0 - on[i] / 40.0, 0, 1)
			_vel[i] += (pull - _ang[i]) * (0.022 + i * 0.006)
			_vel[i] *= 0.965 if after < 0 else 0.985
			if wild > 0 and _vel[i] * _ang[i] > 0 and absf(_ang[i]) < 0.6 * wild:
				_vel[i] += signf(_vel[i]) * 0.006 * wild
			elif wild > 0 and absf(_vel[i]) < 0.004:
				_vel[i] += 0.02 if i % 2 == 0 else -0.02
			if after >= 0 and i > 2:
				# L'addio: continuano a dondolare finché non è il loro momento.
				var stop: int = HUSH[i - 3]
				if after < stop - 30:
					_vel[i] += signf(_vel[i]) * 0.002
				elif after > stop:
					_vel[i] *= 0.7
					_ang[i] *= 0.8
			_ang[i] = clampf(_ang[i] + _vel[i], -0.68, 0.68)


## Quali campane sono ancora sul castello.
static func _on_castle(b: BossState) -> Array:
	var t := _change(b)
	if b.phase == 1:
		return [0, 1, 2, 3, 4]
	if b.phase == 2:
		var out := [2, 3, 4]
		if t >= 0:
			for i in 2:
				if t < Scampanio.FALL_AT[i] - DROP:
					out.append(i)
		return out
	return [3, 4, 2] if t >= 0 and t < THIRD else [3, 4]


static func _hooks(q: Array) -> Array:
	var a: Dictionary = BossView._index(ID).anims[q[0]]
	var i := int(q[1] / a.ms)
	return a.hooks[i % int(a.n) if q[2] else clampi(i, 0, int(a.n) - 1)]


static func _bell(c: CanvasItem, i: int, at: Vector2, ang: float, mod := Color.WHITE) -> void:
	var col := clampi(roundi(ang / 0.17) + 4, 0, 8)
	c.draw_texture_rect_region(BossView._load("scampanio_campane.png"), Rect2((at - Vector2(20, 6)).round(), Vector2(40, 40)), Rect2(col * 40, i * 40, 40, 40), mod)


static func _dress(c: CanvasItem, q: Array, foot: Vector2, bells: Array, mod := Color.WHITE) -> void:
	var hooks := _hooks(q)
	for i in bells:
		_bell(c, i, foot + Vector2(hooks[i][0] - 72, hooks[i][1] - 120), _ang[i], mod)


static func draw_over(c: CanvasItem, w: World, e: Enemy, x: float, y: float) -> void:
	_dress(c, pose(w, e), Vector2(x, y), _on_castle(e.boss))


## Una delle due grandi, a terra. `sink` 0–1: sta cadendo di sotto.
static func _fallen(c: CanvasItem, i: int, at: Vector2, sink := 0.0) -> void:
	var col := clampi(roundi(_ang[i] / 0.16) + 3, 0, 6)
	var size := 56.0 * (1.0 - sink * 0.55)
	if sink <= 0:
		WorldView._ellipse(c, at.x + 2, at.y + 11, 20, 6, Color(0.01, 0.01, 0.03, 0.55))
	var k := 1.0 - sink
	c.draw_texture_rect_region(BossView._load("scampanio_cadute.png"), Rect2((at + Vector2(-size / 2, 12 - size * 0.82 + sink * 14)).round(), Vector2(size, size)), Rect2(col * 56, i * 56, 56, 56), Color(k, k, k, 1.0 - sink * sink))


## Le campane a terra adesso: [indice, quanto è sprofondata].
static func _on_floor(b: BossState) -> Array:
	var t := _change(b)
	var out := []
	for i in 2:
		if b.phase == 2 and (t < 0 or t >= Scampanio.FALL_AT[i]):
			out.append([i, 0.0])
		elif b.phase == 3 and t >= 0 and t < Scampanio.PIT_AT[i] + 14:
			out.append([i, clampf((t - Scampanio.PIT_AT[i]) / 14.0, 0, 1)])
	return out


# ─── Le luminarie ───────────────────────────────────────────────────────

const BULBS := 57
const TINTS := [Color("#ffe27a"), Color("#f0a050"), Color("#a8d890"), Color("#fff0d0")]


static func _bulb(i: int) -> Vector2:
	if i < 33:
		return Vector2(24 + i * 13.5, 24 + 4 * absf(sin(i * PI / 6.0)))
	i -= 33
	return Vector2(20 if i < 12 else 460, 46 + (i % 12) * 17.5)


## Quanto è accesa la lampadina `i` (0 = spenta o scoppiata).
static func _lamp(w: World, i: int) -> float:
	var after := _after(w)
	var along := _bulb(i).x / 480.0
	if after >= 0:
		return clampf((after - GLOW) / 16.0, 0, 1) * clampf((GLOW_OFF - after) / 20.0, 0, 1)
	var e := boss(w)
	if e == null:
		return 1.0 if not w.cleared else 0.0
	var b: BossState = e.boss
	var t := _change(b)
	var twinkle := 0.82 + 0.18 * sin(w.tick * 0.07 + i * 2.3)
	var broken := i % 2 == 1
	if b.phase == 1:
		return twinkle
	if b.phase == 2:
		if t >= 0 and broken:
			return twinkle if t < 30 + int(RoomEnv.h01(i * 3.1) * 100) else 0.0
		return 0.0 if broken else twinkle * (0.55 if w.tick / 7 % 23 == i % 23 else 1.0)
	if t >= 0:
		return 0.0 if broken or t > DARK_AT + along * 70 else twinkle
	var m := w.tick - _march
	if m >= 0 and m < 90:
		# La banda, lontana: la luce corre lungo il filo e si rispegne.
		return clampf(1.0 - absf(m / 60.0 - along) * 3.0, 0, 1)
	return 0.0


static func _draw_bulbs(c: CanvasItem, w: World) -> void:
	for i in range(1, 33):
		c.draw_line(_bulb(i - 1), _bulb(i), Color(INK, 0.8), 1.0)
	for i in BULBS:
		var at := _bulb(i)
		if i > 32 and i % 12 != 9:
			c.draw_line(at, _bulb(i - 1), Color(INK, 0.6), 1.0)
		var k := _lamp(w, i)
		c.draw_rect(Rect2(at.x - 2, at.y - 1, 4, 5), INK)
		c.draw_rect(Rect2(at.x - 1, at.y, 2, 3), Color("#3a3430").lerp(TINTS[i % 4], k))
		if k > 0.5:
			c.draw_rect(Rect2(at.x - 1, at.y, 1, 1), Color.WHITE)


# ─── Corsie e corde ─────────────────────────────────────────────────────

static func _lane(w: World, i: int) -> Rect2:
	var x0 := roundf(w.ax0 + i * Scampanio.width(w))
	return Rect2(x0, w.ay0, roundf(w.ax0 + (i + 1) * Scampanio.width(w)) - x0, w.ay1 - w.ay0)


static func _draw_lanes(c: CanvasItem, w: World, b: BossState) -> void:
	var on := Scampanio.lit(b)
	for s in b.bell_hits:
		var left: int = int(s.at) - b.at
		if s.done or left < 0 or left > int(s.warn) or on[s.lane] != left:
			continue
		var r := _lane(w, s.lane)
		var k := 1.0 - left / float(s.warn)
		var mine := Scampanio.held(b, s.lane)
		var col := BLUE if mine else PINK
		c.draw_rect(r, Color(col, 0.09 + 0.17 * k * k))
		c.draw_rect(r.grow(-1), Color(col, 0.4 + 0.5 * k), false, 1.0)
		# Il suono scende lungo la corsia: quando arriva in fondo, rintocca.
		var y := lerpf(r.position.y + 2, r.end.y - 2, k)
		c.draw_rect(Rect2(r.position.x + 1, r.position.y + 1, r.size.x - 2, y - r.position.y), Color(col, 0.05 + 0.05 * k))
		c.draw_line(Vector2(r.position.x + 2, y), Vector2(r.end.x - 2, y), Color(col, 0.5 + 0.5 * k), 2.0)
	for q in _flash:
		var t: int = w.tick - q.t0
		if t >= 0 and t < 14:
			c.draw_rect(_lane(w, q.lane), Color(BLUE if q.mine else PINK, 0.62 * (1.0 - t / 14.0)))
	_flash = _flash.filter(func(q): return w.tick - q.t0 < 14 and w.tick >= q.t0)


## Dove tenersi per tirare: un cerchio a terra, che si riempie quando la corda è tesa.
static func _draw_grips(c: CanvasItem, w: World, b: BossState) -> void:
	if b.transition > 0:
		return
	var live := not b.bell_hits.is_empty()
	for i in 5:
		var q := Scampanio.rope(w, i)
		var used: bool = i in b.pulls
		c.draw_arc(q, Scampanio.ROPE_REACH, 0, TAU, 28, Color(BLUE if live and not used else BONE, 0.75 if live and not used else 0.22), 1.0)
		if used:
			c.draw_circle(q, 4, Color(BLUE, 0.35))
		elif live and b.hold.size() == 5 and b.hold[i] > 0:
			var k := clampf(b.hold[i] / float(Scampanio.ROPE_HOLD), 0, 1)
			c.draw_circle(q, Scampanio.ROPE_REACH - 1, Color(BLUE, 0.12 + 0.14 * k))
			c.draw_arc(q, Scampanio.ROPE_REACH, -PI / 2, -PI / 2 + TAU * k, 28, BLUE, 2.0)


## Le corde pendono dalla volta: si vedono per l'ultimo pezzo, con la nappa del colore della campana.
static func _draw_ropes(c: CanvasItem, w: World, b: BossState) -> void:
	var tex := BossView._load("scampanio_fx.png")
	var on := Scampanio.lit(b) if b != null else {}
	for i in 5:
		var q := Scampanio.rope(w, i)
		var used: bool = b != null and i in b.pulls
		var taut: float = clampf(1.0 - on[i] / 40.0, 0, 1) if on.has(i) else 0.0
		var hold: float = b.hold[i] if b != null and b.hold.size() == 5 else 0.0
		var y := q.y - 38 - (12.0 if used else 5.0 * taut) + minf(hold, 10) * 0.8
		for f in _flash:
			if f.lane == i and f.mine:
				y += 12.0 * (1.0 - (w.tick - f.t0) / 14.0)
		var sway := sin(w.tick * 0.03 + i * 1.9) * 3.0 * (1.0 - taut) * (0.0 if hold > 0 else 1.0)
		var near := Vector2(w.player.x, w.player.y).distance_to(q + Vector2(0, -14)) < 24
		var a := 0.7 if near or used else 1.0
		for s in 9:
			var k := s / 9.0
			var p0 := Vector2(q.x + sway * (1 - k), y - k * 74)
			var p1 := Vector2(q.x + sway * (1 - k - 1 / 9.0), y - (k + 1 / 9.0) * 74)
			c.draw_line(p0, p1, Color(INK, (1 - k) * 0.8 * a), 3.0)
			c.draw_line(p0, p1, Color(ROPE.lightened(0.25 if s % 2 == 0 else 0.0), (1 - k) * a), 1.0)
		c.draw_texture_rect_region(tex, Rect2(roundf(q.x + sway) - 12, roundf(y) - 2, 24, 28), Rect2(i * 24, 28, 24, 28), Color(1, 1, 1, a * (0.6 if used else 1.0)))


# ─── Le bandierine ──────────────────────────────────────────────────────

static func _flag(c: CanvasItem, i: int, at: Vector2, a: float, rot := 0.0) -> void:
	c.draw_set_transform(at.round(), rot)
	c.draw_texture_rect_region(BossView._load("scampanio_fx.png"), Rect2(-12, -2, 24, 28), Rect2(i * 24, 0, 24, 28), Color(1, 1, 1, a))
	c.draw_set_transform(Vector2.ZERO)


static func _flag_x(k: float) -> float:
	return 240 + (k - 2) * 28


static func _draw_flags(c: CanvasItem, w: World, b: BossState) -> void:
	var t := _change(b)
	if b.phase == 3:
		# Cadono una alla volta, per sempre.
		if t < 0 or _row.is_empty():
			return
		for k in 5:
			var q := t - 24 - k * 9
			if q < 70:
				var fall := maxf(0, q)
				_flag(c, _row[k], Vector2(_flag_x(k) + sin(fall * 0.12 + k) * fall * 0.2, FLAG_Y + fall * fall * 0.03 + fall * 0.4), clampf((70 - fall) / 20.0, 0, 1), sin(fall * 0.12 + k) * minf(1, fall / 20.0) * 0.5)
		return
	if b.order.is_empty():
		return
	var live := not b.bell_rows.is_empty()
	var at := Scampanio.row_now(b) if live else -1
	var now: Array = b.bell_rows[at].row if live else b.order if _row.is_empty() else _row
	if now != _row:
		_row_from = _row if not _row.is_empty() else now
		_row = now
		_row_t0 = w.tick
	var mix := smoothstep(0, 1, clampf((w.tick - _row_t0) / 20.0, 0, 1))
	# Quante della fila hanno già suonato, e dove è arrivata la seconda voce.
	var rung := 0
	var second := -1
	if live:
		for s in b.bell_hits:
			if s.row == at and s.voice == 0 and s.done:
				rung += 1
			if second < 0 and s.voice == 1 and not s.done:
				second = _row.find(s.lane) if s.row == at else -2
	for k in 28:
		var x0 := 166.0 + k * 148 / 28.0
		c.draw_line(Vector2(x0, FLAG_Y + sin(k * PI / 28) * 2 - 1), Vector2(x0 + 148 / 28.0, FLAG_Y + sin((k + 1) * PI / 28) * 2 - 1), Color("#2a1e14"), 2.0)
	for k in 5:
		var i: int = _row[k]
		var was := _row_from.find(i)
		var x := lerpf(_flag_x(was), _flag_x(k), mix)
		var y := FLAG_Y
		if was != k:
			y += sin(mix * PI) * (9.0 if was < k else -3.0)
		var a := 1.0
		if not live:
			a = 0.6
		elif k < rung:
			y -= 6
			a = 0.5
		elif k == rung:
			y += 2 + sin(w.tick * 0.25) * 1.0
		_flag(c, i, Vector2(x, y), a)
		if live and k == rung:
			_mark(c, Vector2(x, y + 28), WARM, true)
		if live and k == second:
			_mark(c, Vector2(x, y + (34 if k == rung else 28)), BONE, false)
		if i in b.pulls:
			c.draw_circle(Vector2(x, y + 19), 3, INK)
			c.draw_circle(Vector2(x, y + 19), 2, BLUE)


static func _mark(c: CanvasItem, at: Vector2, col: Color, full: bool) -> void:
	var p := PackedVector2Array([at + Vector2(-4, 4), at + Vector2(0, -1), at + Vector2(4, 4)])
	if full:
		c.draw_colored_polygon(p, col)
	p.append(p[0])
	c.draw_polyline(p, INK if full else col, 1.0)


# ─── Il pavimento ───────────────────────────────────────────────────────

static func _draw_lean(c: CanvasItem, w: World, L: Dictionary) -> void:
	var left: int = L.left
	var u: Vector2 = L.dir
	var side := u.orthogonal() * Scampanio.LEAN_HALF
	if left < 0:
		if left > -14:
			c.draw_colored_polygon(PackedVector2Array([L.from + side, L.to + side, L.to - side, L.from - side]), Color(PINK, 0.5 * (1.0 + left / 14.0)))
		return
	var k := 1.0 - left / 50.0
	c.draw_colored_polygon(PackedVector2Array([L.from + side, L.to + side, L.to - side, L.from - side]), Color(PINK, 0.1 + 0.14 * k))
	# L'ombra del castello si allunga fino a dove arriverà.
	var to: Vector2 = L.from.lerp(L.to, k)
	if k > 0.03:
		c.draw_colored_polygon(PackedVector2Array([L.from + side * 0.9, to + side * 0.8, to - side * 0.8, L.from - side * 0.9]), Color(INK, 0.4))
	for s in [-1.0, 1.0]:
		c.draw_line(L.from + side * s, L.to + side * s, Color(PINK, 0.45 + 0.5 * k), 1.0)
	c.draw_arc(L.to, Scampanio.LEAN_HALF, u.angle() - PI / 2, u.angle() + PI / 2, 16, Color(PINK, 0.45 + 0.5 * k), 1.0)


## La Croce: due file di tondi rosa; dove si incrociano le campane il pavimento salta.
static func draw_hazard(c: CanvasItem, h) -> bool:
	var at := Vector2(h.x, h.y)
	if h.t < h.warn:
		var k := clampf(float(h.t) / h.warn, 0, 1)
		c.draw_circle(at, h.r, Color(PINK, 0.1 + 0.14 * k))
		c.draw_circle(at, maxf(0.5, h.r * k), Color(PINK, 0.12 + 0.16 * k))
		c.draw_arc(at, h.r, 0, TAU, 20, Color(PINK, 0.4 + 0.5 * k), 1.0)
		return true
	var q := clampf(float(h.t - h.warn) / maxf(1, h.act), 0, 1)
	c.draw_circle(at, h.r, Color(PINK, 0.7 * (1 - q * 0.6)))
	c.draw_arc(at, h.r * (0.4 + 0.8 * q), 0, TAU, 20, Color("#fff0d0", 1 - q), 2.0)
	return true


static func _behind(w: World, i: int) -> bool:
	return w.player.y < Scampanio.FALLEN[i].y + 4


static func draw_ground(_v, c: CanvasItem, w: World) -> void:
	_step(w)
	var e := boss(w)
	var after := _after(w)
	var cold := 0.0
	if after >= 0:
		cold = 1.0 - 0.55 * clampf((after - GLOW) / 16.0, 0, 1) * clampf((GLOW_OFF - after) / 20.0, 0, 1) if after < 9999 else 0.8
	elif e != null:
		var t := _change(e.boss)
		cold = [0.0, 0.35, 1.0][e.boss.phase - 1]
		if t >= 0:
			cold = lerpf(0.0 if e.boss.phase == 2 else 0.35, cold, clampf(t / 110.0, 0, 1))
	if cold > 0:
		c.draw_rect(Rect2(w.ax0, w.ay0, w.ax1 - w.ax0, w.ay1 - w.ay0), Color(0.05, 0.09, 0.17, 0.46 * cold))
	_draw_bulbs(c, w)
	if after >= 9999:
		_figure(c, _stretch("addio", 1), Vector2(330, 120), [3, 4], Color(0.62, 0.62, 0.66))
		return
	if e == null or after >= 0:
		return
	var b: BossState = e.boss
	_draw_lanes(c, w, b)
	_draw_grips(c, w, b)
	if not b.lean.is_empty():
		_draw_lean(c, w, b.lean)
	var t2 := _change(b)
	if t2 >= 0 and b.phase == 2:
		for i in 2:
			var q: float = (t2 - Scampanio.FALL_AT[i] + DROP) / float(DROP)
			if q >= 0 and q < 1:
				WorldView._ellipse(c, Scampanio.FALLEN[i].x, Scampanio.FALLEN[i].y + 11, 6 + 14 * q, 2 + 4 * q, Color(0, 0, 0, 0.2 + 0.4 * q))
	for q in _on_floor(b):
		if not _behind(w, q[0]) or q[1] > 0:
			_fallen(c, q[0], Scampanio.FALLEN[q[0]], q[1])
	if _listening(b):
		# Tende l'orecchio: tre archi che arrivano piano dalla porta, e nessuno risponde.
		for i in 3:
			var k := fposmod(w.tick / 70.0 + i / 3.0, 1.0)
			c.draw_arc(Vector2(e.x - 6, e.y - 72), 12 + (1 - k) * 26, -PI * 0.8, -PI * 0.2, 14, Color(WARM, 0.5 * sin(k * PI)), 1.0)
	WorldView._ellipse(c, e.x, e.y + e.def.radius, 30, 7, Color(0.01, 0.01, 0.03, 0.5))


## Sopra tutti: corde, bandierine e le campane in volo.
static func draw_front(c: CanvasItem, w: World) -> void:
	if not here(w):
		return
	var e := boss(w)
	if e == null or e.dead:
		_draw_ropes(c, w, null)
		return
	var b: BossState = e.boss
	for q in _on_floor(b):
		if _behind(w, q[0]) and q[1] <= 0:
			_fallen(c, q[0], Scampanio.FALLEN[q[0]])
	var t := _change(b)
	if t >= 0:
		var hooks := _hooks(pose(w, e))
		var foot := Vector2(e.x, e.y + e.def.radius + FOOT)
		if b.phase == 2:
			for i in 2:
				var k: float = (t - Scampanio.FALL_AT[i] + DROP) / float(DROP)
				if k >= 0 and k < 1:
					var from := foot + Vector2(hooks[i][0] - 72, hooks[i][1] - 120)
					var at := from.lerp(Scampanio.FALLEN[i] + Vector2(0, -20), k) + Vector2(0, -46 * sin(k * PI))
					_tumble(c, i, at, k * TAU * (-1 if i == 0 else 1), 1.0 + 0.35 * k)
		elif t >= THIRD and t < THIRD + ROLL:
			var n := t - THIRD
			var from := foot + Vector2(hooks[2][0] - 72, hooks[2][1] - 120)
			var land := Vector2(e.x + 26, e.y + 16)
			var at := from.lerp(land, n / 18.0) + Vector2(0, -8 * sin(n / 18.0 * PI)) if n < 18 else land + Vector2((n - 18) * 2.2, -absf(sin((n - 18) * 0.16)) * 9 * exp(-(n - 18) / 26.0))
			_tumble(c, 2, at, 0.0 if n < 6 else (n - 6) * 0.13, 1.0, clampf((THIRD + ROLL - t) / 16.0, 0, 1))
	_draw_ropes(c, w, b)
	_draw_flags(c, w, b)


static func _tumble(c: CanvasItem, i: int, at: Vector2, ang: float, k := 1.0, a := 1.0) -> void:
	# A scatti di un ottavo: ruota come un disegno, non come un'immagine.
	c.draw_set_transform(at.round(), snappedf(ang, TAU / 16), Vector2(k, k))
	c.draw_texture_rect_region(BossView._load("scampanio_campane.png"), Rect2(-20, -16, 40, 40), Rect2(4 * 40, i * 40, 40, 40), Color(1, 1, 1, a))
	c.draw_set_transform(Vector2.ZERO)


# ─── Luci ───────────────────────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	for i in range(0, BULBS, 2):
		var k := _lamp(w, i)
		if k > 0.05:
			var at := _bulb(i)
			v._glow(c, v._glow40, at.x - 20, at.y - 18, Color(TINTS[i % 4], 0.3 * k))
	var after := _after(w)
	var e := boss(w)
	if after >= 9999 or e == null:
		return
	var b: BossState = e.boss
	var warm: Color = [Color("#ffd890", 0.55), Color("#f0b878", 0.45), Color("#a8c0d0", 0.34)][b.phase - 1]
	if after >= 0:
		return
	v._glow(c, v._glow_warm, e.x - 60, e.y - 96, warm)
	for i in 5:
		if b.hold.size() == 5 and b.hold[i] > 0 and not i in b.pulls:
			var q := Scampanio.rope(w, i)
			v._glow(c, v._glow40, q.x - 20, q.y - 20, Color(BLUE, 0.05 * minf(b.hold[i], 10)))


# ─── L'addio ────────────────────────────────────────────────────────────

static func _figure(c: CanvasItem, q: Array, at: Vector2, bells: Array, mod := Color.WHITE) -> void:
	WorldView._ellipse(c, at.x, at.y + 13, 30, 7, Color(0.01, 0.01, 0.03, 0.5))
	var tex := BossView._frame(ID, q[0], q[1], q[2])
	if tex == null:
		return
	var foot := Vector2(roundf(at.x), roundf(at.y) + 13 + FOOT)
	c.draw_texture_rect(tex, Rect2(foot - Vector2(72, 120), Vector2(144, 120)), false, mod)
	_dress(c, q, foot, bells, mod)


## Dove si siede: se è sul posto della banda (e del passaggio), si sposta per lasciarlo libero.
static func _seat(from: Vector2) -> Vector2:
	var d := from - Vector2(240, 138)
	if absf(d.x) > 78 or d.y < -64 or d.y > 84:
		return from
	return Vector2(240 + (84 if d.x >= 0 else -84), from.y)


## Le campane si fermano una alla volta, si siede piano, le luminarie si accendono un'ultima volta; resta un nastro che cade.
static func draw_death(_v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		var from := Vector2(d.x, d.y - 13)
		_end = {"t0": d.t0, "from": from, "to": _seat(from)}
		_vel[3] = 0.06
		_vel[4] = -0.07
	var t: int = w.tick - int(d.t0)
	var way: Vector2 = _end.to - _end.from
	var at: Vector2 = _end.to
	var q := ["f3_idle", w.tick * 1000.0 / 60.0, true]
	if way.length() > 1 and t < WALK:
		var step := fposmod(t, 35.0) / 35.0
		at = _end.from + way * (floorf(t / 35.0) + smoothstep(0.0, 0.62, step)) / 2.0
		q = _cell("f3_passo", int(step * 10))
	elif t >= SIT:
		q = _stretch("addio", (t - SIT) / 60.0)
	var dim := clampf((t - GLOW_OFF) / 40.0, 0, 1)
	_figure(c, q, at, [3, 4], Color.WHITE.lerp(Color(0.72, 0.72, 0.76), dim))
	if t > SIT + 30 and t < SIT + 150:
		var n := t - SIT - 30
		var p := at + Vector2(34 + sin(n * 0.09) * 12, -64 + n * 0.75)
		if p.y > at.y + 14:
			p.y = at.y + 14
		var lie := clampf((n - 96) / 14.0, 0, 1)
		var pts := PackedVector2Array()
		for i in 9:
			pts.append(p + Vector2(i * lerpf(0.8, 2.0, lie) + sin(n * 0.12 + i * 0.8) * 2.5 * (1 - lie), i * lerpf(2.2, 0.3, lie) + sin(i * 1.1) * lie))
		c.draw_polyline(pts, INK, 5.0)
		c.draw_polyline(pts, Color("#a04434"), 3.0)
		c.draw_polyline(pts, Color("#c86a4c"), 1.0)
	return true


# ─── Suoni ed effetti ───────────────────────────────────────────────────

static func _ring_tone(out: Array, i: int, vol: float, long := 1.1) -> void:
	out.append([TONES[i], long, "triangle", vol])
	out.append([TONES[i] * 2.76, long * 0.5, "sine", vol * 0.4])


## La marcia della Fanfara, da lontano: [tick, nota].
const MARCH := [[0, 392.0], [12, 392.0], [18, 392.0], [24, 523.25], [42, 493.88], [48, 523.25], [60, 659.25], [84, 523.25]]


## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w) or _said == w.tick:
		return []
	var out := []
	var after := _after(w)
	var e := boss(w)
	if after >= 0 and after < DONE:
		for i in 2:
			if after < HUSH[i] - 20 and after % 40 == i * 20:
				_ring_tone(out, i + 3, 0.07 * (1.0 - after / 160.0))
		if after == GLOW:
			for q in [392.0, 493.88, 587.33]:
				out.append([q, 2.0, "sine", 0.05])
	elif e != null and not e.dead and w.freeze <= 0:
		var t := _change(e.boss)
		if t >= 0 and e.boss.phase == 2 and t < 130 and t % maxi(5, 16 - t / 10) == 0:
			_ring_tone(out, (t / 5 * 3) % 5, 0.06 + t * 0.0005)
		var m := w.tick - _march
		for q in MARCH:
			if q[0] == m:
				out.append([q[1], 0.22, "triangle", 0.045])
				out.append([q[1] / 2, 0.22, "sawtooth", 0.014])
	for ev in w.events:
		match ev.type:
			"laneRing":
				_ring_tone(out, ev.lane, 0.15)
			"ropePull":
				out.append([TONES[ev.lane] * 2, 1.0, "sine", 0.17])
				out.append([TONES[ev.lane] * 3, 0.6, "sine", 0.06])
			"changeLost":
				for i in 3:
					out.append([TONES[i] * 1.03, 0.5, "triangle", 0.09])
			"fallenRing":
				_ring_tone(out, ev.i, 0.16, 1.6)
			"softToll":
				_ring_tone(out, 3, 0.06, 1.8)
			"bellFalls":
				out.append([65.4, 1.4, "triangle", 0.3])
				_ring_tone(out, ev.i, 0.16, 2.0)
			"leanBack":
				out.append([110.0, 0.5, "sawtooth", 0.04])
			"leanHit":
				out.append([73.4, 0.4, "triangle", 0.26])
	if not out.is_empty():
		_said = w.tick
	return out


## Scosse e scintille degli eventi suoi. True se non serve altro.
static func effects(fx, w: World, ev: Dictionary) -> bool:
	match ev.type:
		"laneRing":
			_flash.append({"lane": ev.lane, "t0": w.tick, "mine": false})
			_vel[ev.lane] = 0.16
			fx._trauma(0.1)
		"ropePull":
			_flash.append({"lane": ev.lane, "t0": w.tick, "mine": true})
			_vel[ev.lane] = 0.2
			fx._burst(ev.x, ev.y - 14, 14, 30, 120, 0.5, "#6fd6ff", true)
		"changeLost":
			fx._trauma(0.4)
			fx._flash("#6fd6ff", 0.08)
			fx._burst(ev.x, ev.y - 40, 26, 40, 170, 0.6, "#6fd6ff", true)
		"fallenRing":
			_vel[ev.i] = 0.15
			fx._trauma(0.12)
		"softToll":
			_vel[3] = 0.09
			_vel[4] = -0.07
		"bellFalls":
			_vel[ev.i] = 0.1
			fx._trauma(0.55)
			fx._burst(ev.x, ev.y + 10, 22, 30, 150, 0.6, "#8a7a62", false)
		"leanHit":
			fx._trauma(0.35)
			fx._burst(ev.x, ev.y, 18, 30, 140, 0.5, "#b07842", false)
		"bellHush":
			fx._burst(ev.x, ev.y, 8, 20, 80, 0.4, "#dcae50", false)
		"farMarch":
			_march = w.tick
		"changeRow", "leanBack", "listen":
			pass
		_:
			return false
	return true


static func title_due(w: World) -> String:
	var e := boss(w)
	if not here(w) or e == null or e.dead or _titled == w.tick:
		return ""
	if _change(e.boss) != (Scampanio.FALL_AT[1] if e.boss.phase == 2 else TURNED):
		return ""
	_titled = w.tick
	return "banner.scampanio%d" % e.boss.phase
