class_name CarillonistaView
## La stanza del rullo (docs/plan/boss-redesign.md §21): pose del Carillonista, le otto lastre che si accendono e vibrano, il rullo
## che dice l'ordine, le note che volano, il cambio e l'addio. Chiamata da boss_view.gd, campanile_env.gd e fx.gd; arte da
## art/aseprite/carillonista.lua e carillonista_room.lua. Solo disegno: non tocca la simulazione.

const ROOM := "boss_carillonista"
const ID := "carillonista"
const FOOT := 10.0
const PINK := Color("#ff5a7a")
const BLUE := Color("#6fd6ff")
const INK := Color("#080a14")
const WARM := Color("#ffcf5c")
## Il rullo sulla parete: angolo in alto a sinistra e misura; ogni colonna è la stanza in piccolo.
const BARREL := Rect2(256, 13, 148, 22)
const COLUMN := 17
## Una nota per lastra, da grave ad acuta.
const PITCH := [261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33, 659.25]
## Cambio: il rullo salta dal perno, tocca terra, riparte.
const SLIP := 14
const DROP := 30
const TURN := 58
## Addio: dove va a mettersi, quando suonano le sette note, quando è fermo per sempre.
const STAND := Vector2(330, 62)
const KNELL := [42, 64, 88, 115, 146, 182, 226]
const STILL := 300

static var _face := 1
static var _end := {}
static var _said := -1
static var _tune: Array = []
static var _spin := 0.0


static func reset() -> void:
	_face = 1
	_end = {}
	_said = -1
	_tune = []
	_spin = 0.0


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


## Mentre suona l'ultima volta la musica tace.
static func hushed(w: World) -> bool:
	return here(w) and _after(w) >= 0 and _after(w) < 340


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
		return [f + ("inceppato" if b.outcome == "inceppato" else "scarico"), now, true]
	var A := _attack(b)
	var k: int = b.at - int(A.get("windup", 0))
	match A.get("verb", ""):
		"tune":
			# Prima si carica, poi dirige: una posa per nota.
			return [f + "carica", b.at * 1000.0 / 60.0, true] if k < -2 else _cell(f + "suona", maxi(0, b.rep - 1))
		"notes":
			if k < 0:
				return _stretch(f + "sportello", b.at / float(A.windup))
			return _cell(f + "lancia", k % int(A.every) * 4 / int(A.every)) if b.at < int(A.windup) + 8 * int(A.every) else _stretch(f + "sportello", 1.0 - (k - 8 * int(A.every)) / 40.0)
		"hops":
			var every := int(A.windup)
			var i := (b.at - 1) / every
			var q := (b.at - 1) % every + 1
			if i >= int(A.count):
				return _cell(f + "atterra", 0)
			if q <= every - int(A.lock):
				return _stretch(f + ("schiaccia" if i == 0 or q > 8 else "atterra"), q / float(every - int(A.lock)) if i == 0 or q > 8 else q / 16.0)
			return [f + "vola", now, true]
	if b.attack == "" and b.hop_t < Carillonista.HOP and b.hop_by.length() > 0.3:
		return _stretch(f + "passo", b.hop_t / float(Carillonista.HOP))
	return [f + "idle", now, true]


static func face(w: World, e: Enemy) -> int:
	if e.boss.spent <= 0 and absf(w.player.x - e.x) > 10:
		_face = -1 if w.player.x > e.x else 1  # Il foglio lo mostra girato verso sinistra, con la chiave a destra.
	return _face


## Quanto è alto nel salto.
static func height(e: Enemy) -> float:
	var A := _attack(e.boss)
	if A.get("verb", "") != "hops" or e.boss.spent > 0:
		return 0.0
	var every := int(A.windup)
	var q: int = (e.boss.at - 1) % every + 1
	if (e.boss.at - 1) / every >= int(A.count) or q <= every - int(A.lock):
		return 0.0
	return sin((q - every + int(A.lock)) / float(A.lock) * PI) * 44.0


static func lift(e: Enemy) -> float:
	return height(e) - FOOT


# ─── Le lastre ──────────────────────────────────────────────────────────

static func _rect(w: World, p: int) -> Rect2:
	var c := Carillonista.center(w, p)
	return Rect2(c - Vector2(54, 56), Vector2(108, 112))


## Una lastra accesa: riempita, col bordo e il cerchio del martelletto.
static func _light(c: CanvasItem, w: World, p: int, col: Color, fill: float, edge: float, shake := 0.0) -> void:
	var r := _rect(w, p)
	r.position.x += shake
	if fill > 0:
		c.draw_rect(r, Color(col, fill))
	if edge > 0:
		c.draw_rect(r.grow(-1), Color(col, edge), false, 2.0)
		c.draw_arc(r.get_center(), 18, 0, TAU, 36, Color(col, edge * 0.7), 1.0)


static func _how(b: BossState) -> String:
	var A := _attack(b)
	if A.is_empty():
		return "back" if b.phase == 2 else ""
	return A.get("how", "")


static func _draw_plates(c: CanvasItem, w: World, e: Enemy) -> void:
	var b: BossState = e.boss
	for r in b.rung:
		if Carillonista.warned(w, r.p):
			continue
		var k: float = 1.0 - r.t / float(Carillonista.RING)
		var shake := roundf(sin(r.t * 1.7) * 1.4 * k) if r.t < 26 else 0.0
		if r.done:
			_light(c, w, r.p, BLUE, 0.34 * k, k, shake)
		elif r.h.hit:
			_light(c, w, r.p, Color("#8a9aa2"), 0.0, 0.3 * k, shake)
		else:
			_light(c, w, r.p, BLUE, 0.06 + 0.16 * k, 0.35 + 0.5 * k, shake)
			# Si spegne da fuori verso il centro: quanto tempo resta.
			c.draw_arc(Carillonista.center(w, r.p), 18, -PI / 2, -PI / 2 + TAU * k, 36, BLUE, 2.0)
	# La nota dopo quella accesa: solo il cerchio al centro, d'ottone.
	var A := _attack(b)
	if A.get("verb", "") == "tune" and b.spent <= 0:
		var next := 0 if b.at < 2 else (b.at - int(A.windup) + int(A.warn)) / int(A.every) + 1
		if next < Carillonista.PLATES:
			for p in Carillonista.notes_at(b, _how(b), next):
				if not Carillonista.warned(w, p):
					var at := Carillonista.center(w, p)
					c.draw_arc(at, 18, 0, TAU, 36, Color(WARM, 0.75), 1.0)
					c.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Color(WARM, 0.75))


# ─── Il rullo ───────────────────────────────────────────────────────────

static func _draw_barrel(c: CanvasItem, w: World, e: Enemy, after: int) -> void:
	var tex := BossView._load("carillonista_rullo.png")
	if tex == null:
		return
	var tilt := 0.0
	var drop := 0.0
	var on: Array = []
	var played := -1
	var turning := 0.0
	var how := ""
	if e != null and after < 0:
		var b: BossState = e.boss
		var t := _change(b)
		if b.phase == 2:
			var k := 1.0 if t < 0 else clampf((t - SLIP) / float(DROP - SLIP), 0, 1)
			tilt = 0.075 * k * k
			drop = 5.0 * k * k
			if t > DROP:
				tilt += 0.05 * exp(-(t - DROP) / 9.0) * sin((t - DROP) * 0.6)
			if t > TURN:
				turning = -1.0
		var A := _attack(b)
		how = _how(b)
		if A.get("verb", "") in ["tune", "notes"] and b.spent <= 0:
			turning = 1.0 if how == "" else -1.0
			var i := b.rep if b.at < int(A.windup) + 7 * int(A.every) + 4 else 8
			played = b.rep - 1
			if i < 8:
				on = [7 - i] if how == "back" else [i, 7 - i] if how == "crab" else [i]
	elif after >= 0:
		tilt = 0.075
		drop = 5.0
		if after < KNELL[-1]:
			turning = 0.6
		for i in KNELL.size():
			if after < 9999 and after >= KNELL[i] and after < KNELL[i] + 24:
				on = [i]
	_spin = fposmod(_spin + turning * 0.16, 8.0)
	var mid := BARREL.get_center() + Vector2(0, drop)
	c.draw_rect(Rect2(BARREL.position + Vector2(2, drop + 21), Vector2(BARREL.size.x - 4, 4)), Color(0, 0, 0, 0.4))
	c.draw_set_transform(mid, tilt)
	var o := -BARREL.size / 2
	c.draw_texture_rect_region(tex, Rect2(o, BARREL.size), Rect2(0, int(_spin) * 22, 148, 22))
	for i in _tune.size():
		var x := o.x + 6 + i * COLUMN
		var lit := on.has(i)
		if lit:
			c.draw_rect(Rect2(x, o.y + 1, COLUMN - 1, 20), Color(PINK if after < 0 else WARM, 0.45))
		var gone := after < 0 and played >= 0 and not lit and (i <= played if how == "" else i >= 7 - played if how == "back" else i <= played or i >= 7 - played)
		for p in 8:
			var at := Vector2(x + 2 + (p % 4) * 3, o.y + 5 + (p / 4) * 7)
			if p == _tune[i]:
				c.draw_rect(Rect2(at - Vector2(1, 1), Vector2(4, 5)), INK)
				c.draw_rect(Rect2(at, Vector2(2, 3)), Color("#7c5626") if gone else Color("#fff4cc") if lit else Color("#f6d888"))
			else:
				c.draw_rect(Rect2(at + Vector2(0, 1), Vector2(1, 1)), Color(INK, 0.6))
	# Il pettine: un dente per colonna, quello che suona si alza.
	var teeth := BossView._load("carillonista_fx.png")
	for i in 8:
		var up := 3 if on.has(i) else 0
		c.draw_texture_rect_region(teeth, Rect2(o.x + 12 + i * COLUMN - 3, o.y + 20 - up, 6, 9), Rect2(81, 1, 6, 9), PINK if on.has(i) and after < 0 else Color(0.75, 0.75, 0.75))
	c.draw_set_transform(Vector2.ZERO)


# ─── A terra ────────────────────────────────────────────────────────────

static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var after := _after(w)
	if e != null and not e.boss.tune.is_empty():
		_tune = e.boss.tune
	if after >= 0 and after < 9999:
		for i in KNELL.size():
			var t: int = after - KNELL[i]
			if t >= 0 and t < 70 and i < _tune.size():
				_light(c, w, _tune[i], WARM, 0.16 * (1 - t / 70.0), 0.7 * (1 - t / 70.0))
		if _end.has("given"):
			var k := 1.0 - (w.tick - int(_end.given)) / 110.0
			if k > 0:
				_light(c, w, _tune[7], BLUE, 0.3 * k, k)
		elif after > KNELL[-1] + 40 and _tune.size() == 8:
			# L'ottava aspetta: solo il cerchio, che respira.
			c.draw_arc(Carillonista.center(w, _tune[7]), 18, 0, TAU, 36, Color(WARM, 0.4 + 0.25 * sin(w.tick * 0.07)), 1.0)
	elif e != null and after < 0:
		_draw_plates(c, w, e)
	_draw_barrel(c, w, e, after)
	if after >= 9999:
		_figure(v, c, _stretch("posa", 1), STAND, Color(0.7, 0.68, 0.68))
		return
	if e == null or after >= 0:
		return
	var up := height(e)
	var k := 1.0 - up / 90.0
	WorldView._ellipse(c, e.x, e.y + e.def.radius, 11 * k, 4 * k, Color(0.01, 0.01, 0.03, 0.5))


static func _figure(v, c: CanvasItem, q: Array, at: Vector2, tint := Color.WHITE) -> void:
	WorldView._ellipse(c, at.x, at.y + 9, 11, 4, Color(0.01, 0.01, 0.03, 0.5))
	var tex := BossView._frame(ID, q[0], q[1], q[2])
	if tex != null:
		c.draw_texture_rect(tex, Rect2(roundi(at.x - tex.get_width() / 2.0), roundi(at.y + 9 + FOOT - tex.get_height()), tex.get_width(), tex.get_height()), false, tint)


static func draw_hazard(c: CanvasItem, w: World, h: Dictionary) -> bool:
	if h.kind not in ["plate", "tine", "spring"]:
		return false
	var left: float = h.warn - h.t
	var k := clampf(1.0 - left / float(h.warn), 0, 1)
	if h.kind == "plate":
		if h.hit and left > 0:
			return true
		if left <= 0:
			_light(c, w, h.plate, PINK, 0.62, 1.0)
			return true
		_light(c, w, h.plate, PINK, 0.1 + 0.26 * k * k, 0.55 + 0.45 * k)
		# Il cerchio si chiude sul centro: tocca quando suona.
		c.draw_arc(Vector2(h.x, h.y), 18 + left * 0.9, 0, TAU, 40, Color(PINK, 0.35 + 0.6 * k), 1.0)
		return true
	if left <= 0:
		WorldView._ring(c, h.x, h.y, h.r + 2 - left * 2, Color(PINK, clampf(1.0 + left / 5.0, 0, 1)), 2.0)
		return true
	WorldView._disc(c, h.x, h.y, h.r, Color(PINK, 0.06 + 0.2 * k * k))
	WorldView._ring(c, h.x, h.y, h.r, Color(PINK, 0.4 + 0.6 * k), 1.0)
	if h.kind == "spring":
		WorldView._ellipse(c, h.x, h.y + 2, 3 + 8 * k, 1 + 3 * k, Color(0.01, 0.01, 0.03, 0.3 + 0.4 * k))
		if left <= 22:
			WorldView._ring(c, h.x, h.y, h.r + left * 0.7, Color(PINK, 1.0 - left / 22.0), 1.0)
	else:
		WorldView._ellipse(c, h.x, h.y + 2, 2 + 5 * k, 1 + 2 * k, Color(0.01, 0.01, 0.03, 0.2 + 0.4 * k))
	return true


## Sopra tutti: le note in volo e le tre tacche delle risposte.
static func draw_front(c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if not here(w) or e == null or e.dead:
		return
	var tex := BossView._load("carillonista_fx.png")
	for h in w.hazards:
		if h.kind != "tine" or h.t >= h.warn or h.hit:
			continue
		var k: float = h.t / float(h.warn)
		var from: Vector2 = h.from + Vector2(0, -16)
		var at := from.lerp(Vector2(h.x, h.y), k) - Vector2(0, sin(k * PI) * (34 + from.distance_to(Vector2(h.x, h.y)) * 0.12))
		c.draw_set_transform(at.round(), sin(h.t * 0.22) * 0.35)
		c.draw_texture_rect_region(tex, Rect2(-12, -12, 24, 24), Rect2((int(h.note) % 2) * 24, 0, 24, 24))
		c.draw_set_transform(Vector2.ZERO)
	var b: BossState = e.boss
	if b.spent <= 0 and b.transition <= 0 and (_attack(b).get("verb", "") == "tune" or b.answers > 0 and not b.rung.is_empty()):
		for i in 3:
			var at := Vector2(roundi(e.x) - 8 + i * 6, roundi(e.y) - 58)
			c.draw_rect(Rect2(at - Vector2(1, 1), Vector2(6, 6)), INK)
			c.draw_rect(Rect2(at, Vector2(4, 4)), BLUE if i < b.answers else Color("#2a3a48"))


# ─── Luci ───────────────────────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	for x in [290.0, 370.0]:
		v._glow(c, v._glow_warm, x - 60, -34, Color("#e8a860", 0.42))
	if e == null or _after(w) >= 0:
		if _after(w) >= 9999:
			return  # La figura è già nello strato chiaro del pavimento.
		v._glow(c, v._glow_warm, STAND.x - 60, STAND.y - 78, Color("#e8c890", 0.55))
		v._glow(c, v._glow40, STAND.x - 20, STAND.y - 34, Color("#e8c890", 0.4))
		return
	v._glow(c, v._glow_warm, e.x - 60, e.y - 74 - height(e), Color("#e8c890", 0.42))
	if e.boss.outcome == "inceppato" and e.boss.spent > 0:
		v._glow(c, v._glow40, e.x - 20, e.y - 30, Color(BLUE, 0.7))


# ─── L'addio ────────────────────────────────────────────────────────────

## Torna davanti al rullo, suona il Motivo per il verso giusto e aspetta l'ottava nota. Se la suoni tu, abbassa la mano.
static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0}
	var t: int = w.tick - int(d.t0)
	var from := Vector2(d.x, d.y - 9)
	if t < KNELL[0] - 6:
		# Tre saltelli stanchi fin lì.
		var k := smoothstep(0, 1, clampf((t - 6) / 28.0, 0, 1))
		_figure(v, c, _stretch("f2_passo", fmod(k * 3, 1.0)) if k > 0 and k < 1 else _cell("f2_inceppato", t / 3 % 6), from.lerp(STAND, k))
		return true
	if not _end.has("given") and t > KNELL[-1] + 40 and _tune.size() == 8 and Carillonista.plate_at(w, w.player.x, w.player.y) == _tune[7]:
		_end.given = w.tick
	var q: Array
	if _end.has("given"):
		q = _stretch("posa", (w.tick - int(_end.given) - 20) / 60.0)
	elif t >= KNELL[-1] + 30:
		q = ["aspetta", w.tick * 1000.0 / 60.0, true]
	else:
		var i := 0
		while i < KNELL.size() - 1 and t >= KNELL[i + 1]:
			i += 1
		q = _cell("addio", i)
	_figure(v, c, q, STAND)
	return true


# ─── Suoni ed effetti ───────────────────────────────────────────────────

static func _box(out: Array, p: int, vol: float, long := 0.5) -> void:
	out.append([PITCH[p] * 2, long, "triangle", vol])
	out.append([PITCH[p] * 4, long * 0.5, "sine", vol * 0.5])


## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w) or _said == w.tick:
		return []
	var out := []
	var after := _after(w)
	if after >= 0 and after < 9999 and _tune.size() == 8:
		var i := KNELL.find(after)
		if i >= 0:
			_box(out, _tune[i], 0.12 - i * 0.01, 0.9)
		if _end.get("given", -1) == w.tick - 1:
			_box(out, _tune[7], 0.14, 1.6)
	var e := boss(w)
	if e != null and not e.dead:
		var b: BossState = e.boss
		var t := _change(b)
		if t == DROP:
			out.append([73.42, 0.5, "triangle", 0.24])
			out.append([311.13, 0.3, "sawtooth", 0.05])
		elif t > TURN and t % 7 == 0:
			out.append([180.0 - (t - TURN) * 2, 0.04, "triangle", 0.08])
		var A := _attack(b)
		if A.get("verb", "") == "tune" and b.at < int(A.windup) and b.at % 6 == 0:
			out.append([240.0 + b.at * 5, 0.04, "triangle", 0.07])
	for ev in w.events:
		match ev.type:
			"hazardHit":
				if ev.kind == "plate":
					_box(out, Carillonista.plate_at(w, ev.x, ev.y), 0.15)
				elif ev.kind == "tine":
					_box(out, Carillonista.plate_at(w, ev.x, ev.y), 0.09, 0.25)
			"plateAnswer":
				out.append([PITCH[ev.p], 0.8, "sine", 0.18])
				out.append([PITCH[ev.p] * 1.5, 0.6, "sine", 0.06])
			"springJam":
				out.append([155.56, 0.3, "sawtooth", 0.1])
				out.append([1244.5, 0.5, "triangle", 0.1])
			"springLock":
				out.append([220.0, 0.12, "triangle", 0.09])
			"springLand":
				out.append([98.0, 0.25, "triangle", 0.18])
	if not out.is_empty():
		_said = w.tick
	return out


## Scosse e scintille degli eventi suoi. True se non serve altro.
static func effects(fx, w: World, ev: Dictionary) -> bool:
	match ev.type:
		"hazardWarn":
			return ev.kind in ["plate", "tine", "spring"]
		"hazardHit":
			if ev.kind == "plate":
				fx._trauma(0.12)
				for q in [Vector2(-42, -44), Vector2(42, -44), Vector2(-42, 45), Vector2(42, 45)]:
					fx._burst(ev.x + q.x, ev.y + q.y, 3, 20, 70, 0.3, "#ff5a7a", false)
			elif ev.kind == "tine":
				fx._burst(ev.x, ev.y, 10, 40, 130, 0.35, "#f6d888", false)
			elif ev.kind != "spring":
				return false
		"plateAnswer":
			var c := Carillonista.center(w, ev.p)
			fx._burst(c.x, c.y, 12, 30, 110, 0.5, "#6fd6ff", true)
		"springJam":
			fx._trauma(0.45)
			fx._flash("#6fd6ff", 0.08)
			fx._burst(ev.x, ev.y - 14, 22, 40, 170, 0.6, "#f6d888", false)
			fx._burst(ev.x, ev.y - 14, 12, 30, 120, 0.5, "#6fd6ff", true)
		"springLand":
			fx._trauma(0.3 if ev.last else 0.2)
			fx._burst(ev.x, ev.y + 7, 12, 30, 120, 0.35, "#8a9aa2", false)
		"tuneStart", "noteThrow", "springLock":
			pass
		_:
			return false
	return true
