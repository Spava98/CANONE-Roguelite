class_name OttonaioView
## La fonderia dell'Ottonaio (docs/plan/boss-redesign.md §9): stampo, crogiolo, canali, canne seminate, colate e la sua
## morte, che cammina fino allo stampo. Chiamata da boss_view.gd e canneto_env.gd; arte da art/aseprite/ottonaio_room.lua.
## Solo disegno: legge la simulazione e non la tocca.

const ROOM := "boss_ottonaio"
const PINK := Color(1, 0.35, 0.48)
const FIRE := [Color("#7a1c2c"), Color("#c0402c"), Color("#f07830"), Color("#ffb040"), Color("#ffe27a"), Color("#fffbe0")]
const TUNED := Color("#6fd6ff")
const STEAM := Color("#b4bcd0")
const CANE := Vector2(34, 50)
## Il centro dello stampo, dove finisce il suo cammino.
const MOULD := Ottonaio.MOULD
const HANDS := Ottonaio.HANDS
const LIGHT := Ottonaio.LIGHT

## Croste lasciate dalle colate e impronte calde: [x, y, x2, y2, r, tick], [x, y, tick].
static var _crusts := []
static var _steps := []
## Canne appena rientrate: [x, y, tick].
static var _gone := []
## Morte: {t0, from, walk}; resta finché dura la stanza, così lo stampo tiene la tromba.
static var _end := {}
static var _note := false


static func reset() -> void:
	_crusts = []
	_steps = []
	_gone = []
	_end = {}
	_note = false


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and RoomEnv.template(w) == ROOM


static func _boss(w: World) -> Enemy:
	return w.boss if w.boss != null and w.boss.boss != null and w.boss.boss.id == "ottonaio" else null


static func cane_gone(w: World, x: float, y: float) -> void:
	_gone.append([x, y, w.tick])


# ─── Pavimento ──────────────────────────────────────────────────────────

static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var e := _boss(w)
	var b: BossState = e.boss if e != null else null
	var alive := e != null and not e.dead
	if alive and b.phase == 3:
		var dim := 0.3 * (1.0 - clampf(b.transition / 120.0, 0, 1))
		c.draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.01, 0.04, dim))
	_channels(c, w, e, b)
	_draw_mould(v, c, w, alive)
	# Croste delle colate: nere, con le braci che si spengono.
	_crusts = _crusts.filter(func(q): return w.tick - q[5] >= 0 and w.tick - q[5] < 200)
	for q in _crusts:
		var a: float = 1.0 - (w.tick - q[5]) / 200.0
		_strip(c, q, q[4] * 0.8, Color(0.05, 0.04, 0.06, 0.75 * a))
		for i in 14:
			var s := RoomEnv.h01(i * 7.3 + q[2]) * 0.98
			var side: float = (RoomEnv.h01(i * 3.7 + q[3]) - 0.5) * q[4] * 1.3
			var n: Vector2 = Vector2(q[1] - q[3], q[2] - q[0]).normalized() * side
			c.draw_rect(Rect2(roundi(lerpf(q[0], q[2], s) + n.x), roundi(lerpf(q[1], q[3], s) + n.y), 2, 1), Color(FIRE[1 + i % 2], a * a))
	_steps = _steps.filter(func(q): return w.tick - q[2] >= 0 and w.tick - q[2] < 90)
	for q in _steps:
		var a: float = 1.0 - (w.tick - q[2]) / 90.0
		c.draw_rect(Rect2(q[0] - 3, q[1] - 1, 6, 3), Color(FIRE[1], 0.6 * a))
		c.draw_rect(Rect2(q[0] - 2, q[1], 4, 1), Color(FIRE[3], 0.8 * a))
	if alive and b.phase == 3 and b.transition <= 0 and MathX.hypot(e.x - e.px, e.y - e.py) > 0.2 and w.tick % 14 == 0 and (_steps.is_empty() or _steps[-1][2] != w.tick):
		_steps.append([roundi(e.x) + (6 if w.tick % 28 == 0 else -6), roundi(e.y + e.def.radius) - 1, w.tick])
	_gone = _gone.filter(func(q): return w.tick - q[2] >= 0 and w.tick - q[2] < 20)
	for q in _gone:
		_cane_cell(c, q[0], q[1], 12 - mini(3, (w.tick - q[2]) / 5))


static func _strip(c: CanvasItem, q: Array, half: float, col: Color) -> void:
	c.draw_line(Vector2(q[0], q[1]), Vector2(q[2], q[3]), col, half * 2)


## I canali fuori dalle colate: il metallo che arriva col primo cambio, e in terza fase l'ottone spento.
static func _channels(c: CanvasItem, w: World, e: Enemy, b: BossState) -> void:
	if b == null:
		return
	var tex := RoomEnv.backdrop(w, "_lit")
	if tex == null:
		return
	var rects: Array = b.def().channels.rects
	if b.phase == 2 and b.transition > 0 and b.transition < 96:
		var k := clampf((96 - b.transition) / 50.0, 0, 1)
		var a := clampf(b.transition / 24.0, 0, 1)
		# Dal crogiolo rovesciato il metallo corre a terra fino ai due canali.
		for x in [140.0, 340.0]:
			var far: float = lerpf(300, x, clampf(k * 1.6, 0, 1))
			c.draw_line(Vector2(300, 108), Vector2(far, 108), Color(FIRE[1], a), 6.0)
			c.draw_line(Vector2(300, 108), Vector2(far, 108), Color(FIRE[3], a), 3.0)
		for g in rects:
			var h: float = (g[2] - g[1]) * clampf(k * 1.6 - 0.6, 0, 1)
			if h >= 1:
				var r := Rect2(g[0] - 6, g[1], 12, h) if g[1] > 120 else Rect2(g[0] - 6, g[2] - h, 12, h)
				c.draw_texture_rect_region(tex, r, r, Color(1, 1, 1, a))
	elif b.phase == 3 or e.dead:
		var a := 1.0 - clampf(b.transition / 120.0, 0, 1)
		for g in rects:
			var r := Rect2(g[0] - 6, g[1], 12, g[2] - g[1])
			c.draw_texture_rect_region(tex, r, r, Color(0.38, 0.4, 0.46, a))


# ─── Stampo e oggetti ───────────────────────────────────────────────────

## Tick da quando è entrato nello stampo (negativo: non ancora).
static func _in_mould(w: World) -> int:
	if _end.is_empty():
		return -1 if _boss(w) != null or not w.cleared else 99999
	return w.tick - int(_end.t0) - HANDS - int(_end.walk)


static func _draw_mould(v, c: CanvasItem, w: World, alive: bool) -> void:
	var t := -1 if alive else _in_mould(w)
	var tex := BossView._load("ottonaio_props.png")
	if t < 0 or tex == null:
		return
	var at := Rect2(204, 22, 72, 34)
	var heat := clampf(t / float(LIGHT), 0, 1) if t < LIGHT + 30 else clampf(1.0 - (t - LIGHT - 30) / 110.0, 0, 1)
	# La Tromba che sa smettere non resta nello stampo: esce appena l'oggetto compare.
	if not w.node.get("forged", false) or w.pickups.any(func(pk): return pk.has("secret") and pk.t < 0):
		c.draw_texture_rect_region(tex, at, Rect2(72, 0, 72, 34), Color(1, 1, 1, 1.0 if t >= LIGHT else heat))
	if heat > 0:
		c.draw_texture_rect_region(tex, at, Rect2(0, 0, 72, 34), Color(1, 1, 1, heat))
		v._glow(c, v._glow_warm, 180, -20, Color(1, 0.8, 0.4, 0.8 * heat))
	# La nota: una sola onda lunga dalla campana.
	var n := t - LIGHT
	if n >= 0 and n < 90:
		for i in 3:
			var q := (n - i * 12) / 60.0
			if q > 0 and q < 1:
				WorldView._ring(c, 213, 39, 6 + q * 60, Color(1, 0.88, 0.5, 0.7 * (1 - q)))


## Incudine e crogiolo. True se disegnato qui.
static func draw_prop(c: CanvasItem, w: World, ob: Dictionary) -> bool:
	if not here(w) or ob.has("organ") or ob.has("prop") or ob.has("npc"):
		return false
	if ob.x < SimConst.CENTER_X:
		WorldView._ellipse(c, ob.x, ob.y + 3, 12, 5, Color(RoomEnv.INK, 0.45))
		RoomEnv.prop(c, "anvil_1", ob.x, ob.y)
		return true
	var tex := BossView._load("ottonaio_props.png")
	if tex == null:
		return false
	var f := 2 if _spilled(w) else (w.tick >> 4) % 2
	WorldView._ellipse(c, ob.x, ob.y + 4, 14, 5, Color(RoomEnv.INK, 0.45))
	c.draw_texture_rect_region(tex, Rect2(roundi(ob.x) - 14, roundi(ob.y) - 23, 29, 34), Rect2(144 + f * 29, 0, 29, 34))
	return true


static func _spilled(w: World) -> bool:
	var e := _boss(w)
	return w.cleared if e == null else (e.boss.phase > 1 and not (e.boss.phase == 2 and e.boss.transition > 100))


# ─── Canne seminate ─────────────────────────────────────────────────────

static func _cane_cell(c: CanvasItem, x: float, y: float, col: int) -> void:
	var tex := BossView._load("ottonaio_cane.png")
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(x) - 17, roundi(y) - 41, CANE.x, CANE.y), Rect2(col * CANE.x, 0, CANE.x, CANE.y))


## La canna seminata: esce dal pavimento, tiene le bocche socchiuse quando tocca a lei, si carica, suona, si accorda.
static func draw_cane(c: CanvasItem, w: World, o: Dictionary) -> void:
	var age: int = w.tick - int(o.born)
	WorldView._ellipse(c, o.x, o.y + 2, 14, 5, Color(RoomEnv.INK, 0.5))
	if age < 20:
		_cane_cell(c, o.x, o.y, 9 + clampi(age / 5, 0, 3))
		return
	var k := 0.0 if w.cleared else EnvSys.organ_warn(w, o)
	var long: bool = int(o.win) > T.beat_ticks * 2
	var since: int = w.tick - int(o.last)
	var col := 0
	if w.cleared:
		col = 0
	elif o.tuned:
		col = 6 + (w.tick / 15) % 2
	elif k > 0:
		# Tempra: quattro scatti, uno per battito. Di solito: tre, dentro un battito.
		var left: int = int(o.nextFire) - w.tick
		col = [4, 3, 2, 8][clampi(left / T.beat_ticks, 0, 3)] if long else 2 + mini(2, int(k * 3))
	elif since < 7:
		col = 5
	elif int(o.nextFire) < Ottonaio.NEVER:
		col = 8
	elif w.tick % T.beat_ticks < 5:
		col = 1
	_cane_cell(c, o.x, o.y, col)
	if since < 16:
		for m in [[-7, -20], [0, -32], [7, -24]]:
			CannetoEnv._puff(c, o.x + m[0], o.y + m[1] - since * 0.5, since / 16.0, 0.6)
	if long and k > 0:
		# Vapore della Tempra: più denso a ogni battito.
		for i in 2 + int(k * 4):
			var q := fmod(w.tick * 0.03 + i * 0.37, 1.0)
			CannetoEnv._puff(c, o.x - 9 + fmod(i * 7.0, 19.0), o.y - 14 - q * 24, q, 0.55)
	if int(o.notch) > 0 and not w.cleared:
		# Il suo posto nella scala: tacche in fila sopra la canna.
		var n := int(o.notch)
		var x0 := roundi(o.x - (n * 4 - 1) / 2.0)
		c.draw_rect(Rect2(x0 - 2, roundi(o.y) - 47, n * 4 + 3, 7), Color(RoomEnv.INK, 0.85))
		for i in n:
			c.draw_rect(Rect2(x0 + i * 4, roundi(o.y) - 45, 3, 3), TUNED if o.tuned else FIRE[4])


# ─── Zone a terra ───────────────────────────────────────────────────────

static func draw_hazard(_v, c: CanvasItem, w: World, h: Dictionary) -> bool:
	var k := clampf(float(h.t) / maxf(1, h.warn), 0, 1)
	var on: bool = h.t >= h.warn
	match h.kind:
		"cane":
			if on:
				WorldView._ring(c, h.x, h.y, h.r + (h.t - h.warn) * 2, FIRE[4], 2.0)
				WorldView._disc(c, h.x, h.y, h.r * 0.7, Color(FIRE[3], 0.7))
				return true
			WorldView._disc(c, h.x, h.y, h.r, Color(PINK, 0.08 + 0.12 * k))
			# L'ottone ribolle nelle fughe.
			for i in 12:
				var a := i * 2.4
				var d: float = h.r * 0.85 * sqrt(RoomEnv.h01(i * 5.1 + h.x))
				if RoomEnv.h01(i * 9.7 + floorf(h.t / 6.0)) < 0.25 + 0.6 * k:
					c.draw_rect(Rect2(roundi(h.x + cos(a) * d), roundi(h.y + sin(a) * d), 2, 1), FIRE[2 + i % 3])
			WorldView._ring(c, h.x, h.y, h.r, Color(PINK, 0.5 + 0.5 * k))
			WorldView._ring(c, h.x, h.y, maxf(1, h.r * (1 - k)), Color(PINK, 0.3 + 0.4 * k))
			return true
		"melt":
			var r := Rect2(h.x - h.hw, h.y - h.hh, h.hw * 2, h.hh * 2)
			if not on:
				# Il cordolo si accende prima del metallo.
				c.draw_rect(r, Color(PINK, 0.06 + 0.16 * k))
				c.draw_rect(r.grow(1).abs(), Color(PINK, 0.35 + 0.6 * k), false, 1.0)
				return true
			var tex := RoomEnv.backdrop(w, "_lit")
			if tex == null:
				return false
			var a := clampf((h.t - h.warn) / 6.0, 0, 1) * clampf((h.warn + h.act - h.t) / 10.0, 0, 1)
			c.draw_texture_rect_region(tex, r, r, Color(1, 1, 1, a))
			for i in 7:
				var y: float = r.position.y + fposmod(i * 23.0 + w.tick * 0.7, r.size.y - 3)
				c.draw_rect(Rect2(roundi(r.position.x + 2 + (i * 5) % 8), roundi(y), 2, 3), Color(FIRE[5], a * 0.8))
			c.draw_rect(r.grow(1), Color(PINK, 0.8 * a), false, 1.0)
			return true
		"pour":
			var a := Vector2(h.x, h.y)
			var b := Vector2(h.x2, h.y2)
			var n: Vector2 = (b - a).normalized().orthogonal() * float(h.r)
			if not on:
				c.draw_line(a, b, Color(PINK, 0.07 + 0.13 * k), h.r * 2)
				c.draw_line(a, a.lerp(b, k), Color(PINK, 0.16), h.r * 2)
				c.draw_line(a + n, b + n, Color(PINK, 0.4 + 0.5 * k), 1.0)
				c.draw_line(a - n, b - n, Color(PINK, 0.4 + 0.5 * k), 1.0)
				return true
			var q := [h.x, h.y, h.x2, h.y2, h.r, w.tick]
			if h.t == h.warn + 1 and not _crusts.any(func(o): return o[2] == q[2] and o[3] == q[3] and w.tick - o[5] < 30):
				_crusts.append(q)
			var run := a.lerp(b, clampf((h.t - h.warn + 1) / 6.0, 0, 1))
			var cool := clampf((h.t - h.warn - h.act + 8) / 8.0, 0, 1)
			c.draw_line(a, run, FIRE[1], h.r * 2)
			c.draw_line(a, run, FIRE[2].lerp(FIRE[1], cool), h.r * 1.5)
			c.draw_line(a, run, FIRE[3].lerp(FIRE[1], cool), h.r * 0.9)
			for i in 16:
				var s := fposmod(i / 16.0 + h.t * 0.02, 1.0)
				var pt: Vector2 = a.lerp(run, s) + n * (RoomEnv.h01(i * 4.4 + h.x2) - 0.5) * 1.3
				c.draw_rect(Rect2(roundi(pt.x) - 1, roundi(pt.y), 3, 1 + i % 2), Color(FIRE[4 + i % 2], 1 - cool))
			return true
		"slam":
			if on:
				WorldView._disc(c, h.x, h.y, h.r, Color(FIRE[3], 0.45))
				WorldView._ring(c, h.x, h.y, h.r, FIRE[4], 2.0)
				return true
			WorldView._disc(c, h.x, h.y, h.r, Color(PINK, 0.07 + 0.09 * k))
			WorldView._disc(c, h.x, h.y, maxf(0.5, h.r * k), Color(PINK, 0.12 + 0.14 * k))
			WorldView._ring(c, h.x, h.y, h.r, Color(PINK, 0.5 + 0.5 * k))
			return true
	return false


## Avvisi dei suoi verbi. True se disegnati qui.
static func draw_telegraph(c: CanvasItem, w: World, e: Enemy, A: Dictionary, ex: float, ey: float) -> bool:
	var b: BossState = e.boss
	match A.verb:
		"plant", "pour", "quench", "scale":
			return true  # Zone a terra, bocche delle canne, tacche.
		"wake":
			if e.state == "windup":
				var wind := float(A.windup) if b.rep == 0 else float(A.gap)
				var k := clampf(b.at / wind, 0, 1)
				var L := float(A.speed) * float(A.ticks) / 60.0
				var a := Vector2(ex, ey)
				var d := Vector2(b.aim_x, b.aim_y)
				var n: Vector2 = d.orthogonal() * float(e.def.radius)
				c.draw_line(a, a + d * L, Color(PINK, 0.05 + 0.1 * k), e.def.radius * 2)
				c.draw_line(a + n, a + n + d * L, Color(PINK, 0.25 + 0.5 * k), 1.0)
				c.draw_line(a - n, a - n + d * L, Color(PINK, 0.25 + 0.5 * k), 1.0)
				c.draw_line(a, a + d * L * k, Color(PINK, 0.4 + 0.5 * k), 1.0)
			return true
	return false


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	if not here(w):
		return
	var e := _boss(w)
	if not _spilled(w):
		var fl := 0.85 + 0.15 * sin(w.tick * 0.23)
		v._glow(c, v._glow_warm, 248, 26, Color(1, 0.55, 0.2, 0.4 * fl))
		v._glow(c, v._glow40, 288, 58, Color(1, 0.7, 0.3, 0.6 * fl))
	for h in w.hazards:
		if h.kind == "melt" and h.t >= h.warn:
			for i in 3:
				v._glow(c, v._glow40, h.x - 20, h.y - h.hh + i * h.hh * 0.8 - 8, Color(1, 0.5, 0.2, 0.4))
	if e == null or e.dead:
		return
	if e.boss.phase > 1:
		v._glow(c, v._glow40, e.x - 20, e.y - 46, Color(1, 0.6, 0.25, 0.3 + 0.08 * sin(w.tick * 0.2)))
	if e.boss.phase == 3:
		v._glow(c, v._glow_warm, e.x - 60, e.y - 62, Color(1, 0.6, 0.25, 0.28))
	if e.boss.spared >= 0:
		# Risparmiato: la canna sul petto resta accesa, più forte mentre ti guarda.
		var k := _chest(w, e.boss)
		v._glow(c, v._glow_warm, v._lx(e) - 60, v._ly(e) - 73, Color(1, 0.85, 0.45, 0.6 * k))


static func _chest(w: World, b: BossState) -> float:
	return 0.5 + 0.5 * clampf(1.0 - (w.tick - b.spared) / float(Trophies.LOOK * 3), 0, 1) + 0.08 * sin(w.tick * 0.15)


## Sopra il corpo: la canna accesa sul petto. `foot` sono i piedi.
static func draw_over(c: CanvasItem, w: World, e: Enemy, x: float, foot: float) -> void:
	if e.boss.spared < 0 or e.boss.transition > 0:
		return
	var k := _chest(w, e.boss)
	var at := Vector2(x, foot - 28).round()
	WorldView._ellipse(c, at.x, at.y, 10, 11, Color(1, 0.7, 0.25, 0.22 * k))
	WorldView._ellipse(c, at.x, at.y, 6, 8, Color(1, 0.8, 0.35, 0.35 * k))
	for i in 3:
		# Tre canne d'organo in miniatura, quella in mezzo più alta.
		var h := 11 if i == 1 else 7
		c.draw_rect(Rect2(at.x - 4 + i * 3, at.y + 5 - h, 2, h), Color(1, 0.88, 0.5, k))
		c.draw_rect(Rect2(at.x - 4 + i * 3, at.y + 5 - h, 1, h), Color(1, 1, 0.88, k))


# ─── Morte ──────────────────────────────────────────────────────────────

## Lascia cadere le mani, cammina fino allo stampo e ci entra. True finché l'animazione dura.
static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		var from := Vector2(d.x, d.y)
		_end = {"t0": d.t0, "a": from, "b": Ottonaio.last_turn(from.y), "walk": Ottonaio.last_walk(from.x, from.y)}
		_note = false
	var t: int = w.tick - int(_end.t0)
	if t >= HANDS + _end.walk + LIGHT:
		return false
	var at: Vector2 = _end.a
	var ms := t * 1000.0 / 60.0
	if t >= HANDS:
		var l1: float = _end.a.distance_to(_end.b)
		var l2: float = _end.b.distance_to(MOULD)
		var q := clampf((t - HANDS) / float(_end.walk), 0, 1) * (l1 + l2)
		at = _end.a.lerp(_end.b, q / maxf(1, l1)) if q < l1 else _end.b.lerp(MOULD, (q - l1) / l2)
		ms = 400.0 + fposmod((t - HANDS) * 1000.0 / 60.0, 800.0)
		if t >= HANDS + _end.walk:
			ms = 1200.0 + (t - HANDS - _end.walk) * 1000.0 / 60.0
	v._blit(c, BossView._frame("ottonaio", "death", ms, false), at.x, at.y, 1, 1, 1)
	return true


## La tromba suona la sua nota: true una volta sola, quando la luce ha riempito lo stampo.
static func note_due(w: World) -> bool:
	if _note or _end.is_empty() or _in_mould(w) < LIGHT:
		return false
	_note = true
	return true
