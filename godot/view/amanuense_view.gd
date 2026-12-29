class_name AmanuenseView
## La cella del copista (docs/plan/boss-redesign.md §17): pose dell'Amanuense, i passi ricalcati, i colpi ricopiati, la nota che
## manca e il suo addio. Chiamata da boss_view.gd, biblioteca_env.gd, world_view.gd e fx.gd; arte da art/aseprite/amanuense.lua e
## amanuense_room.lua. Solo disegno: non tocca la simulazione.

const ROOM := "boss_amanuense"
const ID := "amanuense"
const PINK := Color(1, 0.35, 0.48)
const INK := Color("#0c1022")
const INK_LIGHT := Color("#465490")
const GOLD := Color("#ffcf5c")
const BLUE := Color("#6fd6ff")
const FOOT := 6.0
## La porticina nel fondale e da dove scrive, al banco.
const DOOR := Rect2(176, 0, 28, 22)
const EXIT := Vector2(190, 32)
const AWAY := [SEAT, Vector2(122, 62), EXIT]
const SEAT := Vector2(126, 114)
## L'addio, in tick: raccoglie la penna, scrive otto note, si volta sulla porta, esce.
const PICK := 62
const WRITE := 80
const TURN := 44
const LEAVE := 22
const PACE := 1.7
const FADE := 300

static var _end := {}
static var _said := -1
static var _walk := {}
static var _hero := "corifea"


static func reset() -> void:
	_end = {}
	_said = -1
	_walk = {}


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
		return 9999 if w.cleared else -1
	return w.tick - int(_end.t0)


static func hushed(w: World) -> bool:
	var after := _after(w) if here(w) else -1
	return after >= 0 and after < 9999 and (_walk.is_empty() or after < int(_walk.gone) + FADE)


static func _attack(b: BossState) -> Dictionary:
	return b.def().attacks[b.attack] if b.attack != "" else {}


# ─── Posa ───────────────────────────────────────────────────────────────

static func _dir(x: float, y: float) -> String:
	return "e" if absf(x) >= absf(y) else ("s" if y > 0 else "n")


## Cammina all'indietro: guarda te, e i passi vanno al contrario.
static func _back(w: World, e: Enemy, f: String) -> Array:
	return ["%s_passo_%s" % [f, _dir(w.player.x - e.x, w.player.y - e.y)], 720.0 - fmod(w.tick * 1000.0 / 60.0, 720.0), true]


static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var now := w.tick * 1000.0 / 60.0
	if b.transition > 0:
		return ["trans", (100 - b.transition) * 1000.0 / 60.0, false]
	var f := "f%d" % b.form
	if b.spent > 0:
		return ["f2_scorda" if not b.stained else ("f1_macchiato" if b.form == 1 else "f2_ricorda"), now, true]
	if b.attack != "":
		var A := _attack(b)
		var wind := int(A.windup)
		var ms := b.at * 1000.0 / 60.0
		match A.verb:
			"trace":
				if b.at <= wind:
					return ["f1_cast_tratto", ms, false]
				return ["f1_act_tratto", now, true] if b.at < wind + int(A.write) + int(A.lag) else ["f1_idle", now, true]
			"spill":
				if b.at <= wind:
					return ["f1_cast_macchie", ms, false]
				return ["f1_act_macchie", now, true] if b.at < wind + int(A.count) * int(A.gap) else ["f1_idle", now, true]
			"copy":
				if b.at <= wind:
					return ["%s_osserva" % f, now, true]
				if b.sketches.is_empty():
					return ["%s_idle" % f, now, true]
				return _back(w, e, f) if b.act == 1 else ["%s_copia" % f, now, true]
			"hum":
				if b.rep == 0:
					return ["f2_passo_%s" % _dir(b.head[0], b.head[1]), now, true]
				return ["f2_canta", now, true] if b.missing.is_empty() else ["f2_aspetta", (b.at - int(b.missing.at) + 30) * 1000.0 / 60.0, false]
	return _back(w, e, f) if b.act == 1 else ["%s_idle" % f, now, true]


static func face(w: World, e: Enemy) -> int:
	var b: BossState = e.boss
	if b.transition > 0 or b.spent > 0 or b.act == 0 and not (b.attack != "" and _attack(b).verb == "hum" and b.rep == 0):
		return 1
	var d := Vector2(b.head[0], b.head[1]) if b.attack != "" and _attack(b).verb == "hum" else Vector2(w.player.x - e.x, w.player.y - e.y)
	return -1 if _dir(d.x, d.y) == "e" and d.x < 0 else 1


# ─── A terra ────────────────────────────────────────────────────────────

static func _cell(c: CanvasItem, k: int, x: float, y: float, mod := Color.WHITE) -> void:
	var tex := BossView._load("amanuense_fx.png")
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(x) - 16, roundi(y) - 16, 32, 32), Rect2(k * 32, 0, 32, 32), mod)


static func draw_prop(c: CanvasItem, w: World, ob: Dictionary) -> bool:
	if not here(w):
		return false
	var at: Array = GameData.ROOMS[ROOM].pillars[0]
	if absf(at[0] - ob.x) > 1 or absf(at[1] - ob.y) > 1:
		return false
	var tex := BossView._load("amanuense_desk.png")
	if tex == null:
		return false
	WorldView._ellipse(c, ob.x, ob.y + 8, 21, 5, Color(0.02, 0.02, 0.05, 0.5))
	c.draw_texture(tex, Vector2(roundi(ob.x) - 24, roundi(ob.y) - 38))
	# Il verso intero e la penna restano qui.
	var after := _after(w)
	if after >= 9999 or after >= 0 and not _walk.is_empty() and after > int(_walk.desk) + 10:
		_cell(c, 7, ob.x, ob.y - 17)
		if after >= 9999 or after > int(_walk.desk) + WRITE:
			if _left_pen(w):
				# Dopo due note la penna è per te: resta sospesa sopra il foglio, con la nota che gli mancava.
				var up := sin(w.tick * 0.06) * 1.5
				c.draw_circle(Vector2(ob.x + 10, ob.y - 24 + up), 11, Color(1, 0.81, 0.36, 0.16 + 0.05 * sin(w.tick * 0.1)))
				_cell(c, 8, ob.x + 12, ob.y - 24 + up)
				_cell(c, 6, ob.x + 10, ob.y - 40 + up)
			else:
				_cell(c, 8, ob.x + 12, ob.y - 17)
	return true


## L'impresa dell'Amanuense è riuscita in questo scontro.
static func _left_pen(w: World) -> bool:
	return w.boss != null and w.boss.boss != null and w.boss.boss.id == ID and w.boss.boss.pen


## Quanto la cella è dorata: dal cambio in poi.
static func _gold(w: World) -> float:
	var e := boss(w)
	if _after(w) >= 0:
		return 1.0
	if e == null or e.boss.form == 1 and e.boss.transition <= 0:
		return 0.0
	return clampf((60 - e.boss.transition) / 60.0, 0, 1)


static func draw_ground(v, c: CanvasItem, w: World) -> void:
	_hero = v._hero_id().trim_prefix("char_")
	var e := boss(w)
	var after := _after(w)
	var tex := RoomEnv.backdrop(w, "_open")
	var gold := _gold(w)
	if tex != null and gold > 0:
		var box := Rect2(0, 22, 480, 248)
		c.draw_texture_rect_region(tex, box, box, Color(1, 1, 1, gold))
		if after >= 9999 or after >= 0 and not _walk.is_empty() and after >= int(_walk.door) - 12:
			c.draw_texture_rect_region(tex, DOOR, DOOR)
	if e == null or after >= 0:
		return
	WorldView._ellipse(c, e.x, e.y + e.def.radius, 10, 3, Color(0.01, 0.01, 0.04, 0.5))
	var b: BossState = e.boss
	if b.spent > 0 and b.form == 1:
		var t := 80 - b.spent
		_cell(c, 10 if t < 5 else 11, e.x, e.y + 6, Color(1, 1, 1, clampf(b.spent / 30.0, 0, 1)))


static func draw_hazard(c: CanvasItem, w: World, h: Dictionary) -> bool:
	if h.kind == "passo":
		var k := clampf(float(h.t) / h.warn, 0, 1)
		if h.t < h.warn:
			# Segnato dove sei passato; negli ultimi tick l'inchiostro arriva.
			var r := 2.0 + 3.0 * k
			c.draw_rect(Rect2(roundi(h.x - r / 2), roundi(h.y - r / 2), roundi(r), roundi(r)), Color(PINK, 0.25 + 0.6 * k))
			if h.warn - h.t < 8:
				_cell(c, (int(h.x) + int(h.y)) % 2, h.x, h.y, Color(1, 1, 1, 1 - (h.warn - h.t) / 8.0))
		else:
			var left: float = h.warn + h.act - h.t
			if left < 12:
				_cell(c, 2 + (int(h.x) + int(h.y)) % 2, h.x, h.y, Color(1, 1, 1, left / 12.0))
			else:
				WorldView._ring(c, h.x, h.y, 6.5, Color(PINK, 0.35 if h.damage > 0 else 0.0), 1.0)
				_cell(c, (int(h.x) + int(h.y)) % 2, h.x, h.y)
		return true
	if h.kind != "copia":
		return false
	var s: Dictionary = h.sketch
	var left: float = h.warn - h.t
	var light: bool = s.light
	if left > 0:
		var soon := clampf(1.0 - left / 60.0, 0, 1)
		_shape(c, s, Color(PINK, 0.05 + 0.27 * soon), Color(PINK, 0.3 + 0.65 * soon))
		_strokes(c, s, Color(GOLD if light else INK_LIGHT, 0.35 + 0.5 * soon))
		_figure(c, w, s, Color(1, 0.85, 0.5, 0.35 + 0.4 * soon) if light else Color(0.24, 0.3, 0.56, 0.45 + 0.45 * soon))
	else:
		var k: float = 1.0 + left / maxf(1.0, h.act)
		_shape(c, s, Color(1, 0.9, 0.55, 0.75 * k) if light else Color(INK, 0.9 * k), Color(1, 1, 1, k))
		_figure(c, w, s, Color(1, 0.95, 0.8, k) if light else Color(0.1, 0.13, 0.28, k))
	return true


## Il contorno del disegno.
static func _outline(s: Dictionary) -> PackedVector2Array:
	var at := Vector2(s.x, s.y)
	var pts := PackedVector2Array()
	match s.shape:
		"ring":
			for i in 24:
				pts.append(at + Vector2.from_angle(i * TAU / 24) * s.r)
		"fan":
			var a := atan2(s.dy, s.dx)
			pts.append(at)
			for i in 15:
				pts.append(at + Vector2.from_angle(a + lerpf(-s.arc, s.arc, i / 14.0)) * s.r)
		_:
			var d := Vector2(s.dx, s.dy)
			var side: Vector2 = d.orthogonal() * s.r
			var to: Vector2 = at + d * s.len
			pts.append_array([at + side, to + side, to - side, at - side])
	return pts


static func _shape(c: CanvasItem, s: Dictionary, fill: Color, edge: Color) -> void:
	var p := _outline(s)
	c.draw_colored_polygon(p, fill)
	p.append(p[0])
	c.draw_polyline(p, edge, 1.0)


## Tratti di penna dentro la forma: è un disegno, non solo una zona.
static func _strokes(c: CanvasItem, s: Dictionary, col: Color) -> void:
	var at := Vector2(s.x, s.y)
	match s.shape:
		"ring":
			c.draw_arc(at, s.r * 0.66, 0.4, 5.6, 18, col, 1.0)
			c.draw_arc(at, s.r * 0.33, 2.0, 7.4, 12, col, 1.0)
		"fan":
			var a := atan2(s.dy, s.dx)
			for i in 3:
				c.draw_arc(at, s.r * (0.45 + i * 0.2), a - s.arc * 0.82, a + s.arc * (0.86 - i * 0.12), 12, col, 1.0)
		_:
			var d := Vector2(s.dx, s.dy)
			var i := 6.0
			while i < s.len - 8:
				c.draw_line(at + d * i, at + d * (i + 7), col, 1.0)
				i += 12
			var tip: Vector2 = at + d * (s.len - 4)
			for q in [-1, 1]:
				c.draw_line(tip, tip - d * 6 + d.orthogonal() * 4 * q, col, 1.0)


## La figurina di te che dà il colpo, dov'eri.
static func _figure(c: CanvasItem, w: World, s: Dictionary, mod: Color) -> void:
	if int(s.lap) > 0:
		return
	var row := 0 if s.dy > absf(s.dx) else (1 if -s.dy > absf(s.dx) else 2)
	var tex := PixelArt.hero_frame_at(_hero, 0, "#ffffff", row)
	if tex == null:
		return
	var size := tex.get_size()
	c.draw_set_transform(Vector2(roundi(s.px), roundi(s.py) + 5), 0, Vector2(-1 if s.dx < 0 and row == 2 else 1, 1))
	c.draw_texture(tex, Vector2(-roundi(size.x / 2), -size.y), mod)
	c.draw_set_transform(Vector2.ZERO)


# ─── Telegrafi ──────────────────────────────────────────────────────────

static func draw_telegraph(c: CanvasItem, w: World, e: Enemy, ex: float, ey: float) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or b.spent > 0 or b.transition > 0:
		return true
	var A := _attack(b)
	var wind := int(A.windup)
	var k := clampf(b.at / float(wind), 0, 1)
	match A.verb:
		"trace":
			if b.at <= wind:
				WorldView._ring(c, w.player.x, w.player.y + 2, 18 - 10 * k, Color(PINK, 0.3 + 0.6 * k), 1.0)
		"copy":
			if b.at <= wind:
				# Guarda: il cerchio si chiude quando smette, un trattino per ogni colpo che ha segnato.
				c.draw_arc(Vector2(ex, ey - 16), 25, -PI / 2, -PI / 2 + TAU * (1 - k), 28, Color(0.95, 0.9, 0.75, 0.55), 1.0)
				for i in b.blows.size():
					c.draw_rect(Rect2(roundi(ex) - b.blows.size() * 2 + i * 4, roundi(ey) - 50, 2, 6), INK_LIGHT)
				for s in b.blows:
					_figure(c, w, s.merged({"lap": 0}), Color(0.35, 0.42, 0.72, 0.3))
			elif b.sketches.is_empty():
				# Foglio bianco.
				var t := b.at - wind
				c.draw_rect(Rect2(roundi(ex) - 5, roundi(ey) - 52 + t / 4, 10, 8), Color(0.95, 0.9, 0.75, 1 - t / 24.0))
		"hum":
			if b.rep == 1 and b.at <= wind:
				var verse: Array = Palinsesto.SONG[b.verse % Palinsesto.SONG.size()]
				for i in int(A.arms):
					var d := Vector2.from_angle(b.angle + (verse[0] - 4.5) * float(A.sway) + i * TAU / A.arms)
					c.draw_line(Vector2(ex, ey) + d * 12, Vector2(ex, ey) + d * (12 + 90 * k), Color(PINK, 0.25 + 0.6 * k), 1.0)
	return true


## La nota che manca, vuota, sopra di lui; poi quella che gli dai tu.
static func draw_front(c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if not here(w) or e == null or e.dead:
		return
	var b: BossState = e.boss
	var at := Vector2(e.x, e.y - 60)
	if not b.missing.is_empty() and b.attack != "":
		var left: float = int(b.missing.at) - b.at
		var now: bool = absf(left) <= int(_attack(b).slack)
		_cell(c, 5 if now else 4, at.x, at.y)
		if left > -2:
			WorldView._ring(c, at.x, at.y, 11 + maxf(0, left) * 0.8, Color(1, 1, 1, 0.95) if now else Color(BLUE, 0.75), 1.0)
	elif b.spent > 0 and b.stained and b.form == 2:
		var t := 110 - b.spent
		var k := clampf(t / 12.0, 0, 1)
		var p := Vector2(w.player.x, w.player.y - 14).lerp(at, k * (2 - k))
		_cell(c, 6, p.x, p.y + sin(w.tick * 0.12) * 1.5 * k, Color(1, 1, 1, clampf(b.spent / 14.0, 0, 1)))


# ─── Addio ──────────────────────────────────────────────────────────────

## Il cammino: dalla caduta al banco (girandogli attorno), poi alla porticina.
static func _plan(d: Dictionary) -> void:
	var at := Vector2(d.x, d.y)
	var pts := [at]
	if at.x > 122:
		pts.append(Vector2(168, 134 if at.y > 104 else 74) if at.x > 172 else Vector2(at.x, 134 if at.y > 104 else 74))
		pts.append(Vector2(130, pts[-1].y))
	pts.append(SEAT)
	var len := 0.0
	for i in pts.size() - 1:
		len += pts[i].distance_to(pts[i + 1])
	var desk := PICK + ceili(len / PACE)
	var door := desk + WRITE + ceili((AWAY[0].distance_to(AWAY[1]) + AWAY[1].distance_to(AWAY[2])) / PACE)
	_walk = {"pts": pts, "desk": desk, "door": door, "gone": door + TURN + LEAVE}


static func _along(pts: Array, far: float) -> Array:
	for i in pts.size() - 1:
		var n: float = pts[i].distance_to(pts[i + 1])
		if far < n:
			return [pts[i].lerp(pts[i + 1], far / n), pts[i + 1] - pts[i]]
		far -= n
	return [pts[-1], Vector2.RIGHT]


static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0}
		_plan(d)
	var t: int = w.tick - int(_end.t0)
	if t >= int(_walk.gone):
		return true
	var ms := t * 1000.0 / 60.0
	var at := Vector2(d.x, d.y)
	var anim := "raccoglie"
	var loop := false
	var side := 1
	var a := 1.0
	if t >= PICK:
		loop = true
		var step := []
		if t < int(_walk.desk):
			step = _along(_walk.pts, (t - PICK) * PACE)
		elif t < int(_walk.desk) + WRITE:
			at = SEAT
			anim = "scrive"
		elif t < int(_walk.door):
			step = _along(AWAY, (t - int(_walk.desk) - WRITE) * PACE)
		elif t < int(_walk.door) + TURN:
			at = EXIT
			anim = "saluta"
			ms = (t - int(_walk.door)) * 1000.0 / 60.0
			loop = false
		else:
			var k := (t - int(_walk.door) - TURN) / float(LEAVE)
			at = EXIT - Vector2(0, 14 * k)
			anim = "addio_n"
			a = 1 - k * k
		if not step.is_empty():
			at = step[0]
			var dir := _dir(step[1].x, step[1].y)
			anim = "addio_" + dir
			side = -1 if dir == "e" and step[1].x < 0 else 1
	WorldView._ellipse(c, at.x, at.y + 9, 10, 3, Color(0.01, 0.01, 0.04, 0.5 * a))
	v._blit(c, BossView._frame(ID, anim, ms, loop), at.x, at.y + 9 + FOOT, side, 1, 1, Color(1, 1, 1, a))
	return true


# ─── Suoni ──────────────────────────────────────────────────────────────

static func _tune(out: Array, n: int, vol: float) -> void:
	var f: float = PalinsestoView.FREQ[Palinsesto.SONG[(n / 8) % 4][n % 8] - 1]
	out.append([f, 0.55, "triangle", vol])
	out.append([f * 2, 0.4, "sine", vol * 0.3])


## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w) or _said == w.tick:
		return []
	var out := []
	var after := _after(w)
	if after >= 0 and after < 9999 and not _walk.is_empty():
		var t := after - int(_walk.desk)
		if t >= 0 and t < WRITE:
			if t % 10 == 0:
				_tune(out, 24 + t / 10, 0.12)  # Una nota per ogni segno sul foglio.
		elif after >= PICK and after % 30 == 0:
			# Canticchia camminando; oltre la porta si allontana.
			_tune(out, (after - PICK) / 30, 0.09 * (1 - clampf((after - int(_walk.gone)) / float(FADE), 0, 1)))
	for ev in w.events:
		match ev.type:
			"copyWatch":
				out.append([587.33, 0.1, "triangle", 0.08])
			"copyNote":
				out.append([880.0, 0.05, "sawtooth", 0.03])
				out.append([293.66 + 30 * int(ev.n), 0.1, "triangle", 0.1])
			"copyDrawn":
				out.append([196.0, 0.3, "triangle", 0.16])
				out.append([1174.66, 0.12, "sawtooth", 0.03])
			"copyBlank":
				out.append([220.0, 0.25, "sine", 0.12])
			"traceStart":
				out.append([174.61, 0.3, "triangle", 0.14])
			"inkStain":
				out.append([110.0, 0.4, "triangle", 0.24])
				out.append([155.56, 0.3, "sine", 0.12])
			"noteMissing":
				out.append([440.0, 0.45, "sine", 0.05])
			"noteGiven":
				out.append([PalinsestoView.FREQ[int(ev.n) - 1] * 2, 1.2, "sine", 0.12])
				out.append([PalinsestoView.FREQ[int(ev.n) - 1] * 1.5, 1.2, "triangle", 0.08])
				if ev.get("pen", false):
					out.append([PalinsestoView.FREQ[int(ev.n) - 1] * 4, 1.8, "sine", 0.07])
			"noteLost":
				out.append([207.65, 0.4, "triangle", 0.1])
	if not out.is_empty():
		_said = w.tick
	return out


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var k := _gold(w)
	var sun := Color(0.5, 0.62, 0.85).lerp(Color(1, 0.76, 0.4), k)
	v._glow(c, v._glow_warm if k > 0.5 else v._glow40, 412 if k > 0.5 else 444, 34 if k > 0.5 else 64, Color(sun, 0.5))
	var after := _after(w)
	for i in 11:
		# La lama di luce, dalla finestra verso il banco: fitta, così non si contano i cerchi.
		v._glow(c, v._glow40, 424 - i * 22, 72 + i * 9.4, Color(sun, (0.11 + (0.13 if after >= 0 else 0.07) * k) * (1 - i * 0.07)))
	if after >= 0:
		v._glow(c, v._glow_warm, 90, 44, Color(sun, 0.5))
		v._glow(c, v._glow_warm, 230, 80, Color(sun, 0.4))
	if after >= 9999 or after >= 0 and not _walk.is_empty() and after >= int(_walk.door) - 12:
		v._glow(c, v._glow_warm, 130, -38, Color(1, 0.82, 0.5, 0.7))
	var e := boss(w)
	if e != null and after < 0 and not e.boss.missing.is_empty():
		v._glow(c, v._glow40, e.x - 20, e.y - 80, Color(0.3, 0.7, 1, 0.6))
	elif e != null and after < 0 and e.boss.spent > 0 and e.boss.stained and e.boss.form == 2:
		v._glow(c, v._glow40, e.x - 20, e.y - 80, Color(1, 0.8, 0.4, 0.6))
