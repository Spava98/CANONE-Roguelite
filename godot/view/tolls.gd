class_name Tolls
## Rintocchi, campane e buche, uguali in tutti i livelli (docs/plan/campanile-art.md §3). Solo vista: quando una campana suona,
## quando una buca si apre e chi viene ferito lo decide EnvSys.
## · Il rintocco è un'onda di bronzo sul pavimento. Filo rosa = ti ferisce ancora; senza filo = ti ha già preso; azzurro = è tuo.
## · La buca si annuncia con crepe e un bordo rosa che si chiude in senso orario; aperta, sotto c'è il cielo. Il disegno è tondo
##   e largo quanto il cerchio che respinge.
## Arte da art/aseprite/campanile_env.lua (tolls_*.png).

const PINK := Color("#ff5a7a")
const BLUE := Color("#6fd6ff")
const BRONZE := [Color("#58432c"), Color("#9a6a48"), Color("#dba070"), Color("#f8e0b8")]
const COLD := Color("#7f93a0")
const DUST := Color("#a9a294")
## Campana: misura delle pose e punto del disegno che sta sul centro dell'ostacolo.
const BELL := Vector2(56, 60)
const BELL_AT := Vector2(28, 47)
## Dopo l'ultimo nemico: quando comincia a raddrizzarsi, quanto dura ogni posa, quando suona.
const HOME_AT := 40
const HOME_STEP := 5
const HOME_RING := HOME_AT + HOME_STEP * 4
## Frammenti e polvere di una buca che si apre (tick).
const FALL := 34

static var _bell: Texture2D
static var _pit: Texture2D
static var _sky: Texture2D
static var _unit := {}
# Anelli visti: [record, mio, colpiti già contati, bagliori [[angolo, tick]]].
static var _seen: Array = []
static var _struck := {}       # campana → tick dell'ultimo rintocco
static var _shaken := {}       # nemico → tick del colpo
static var _room := ""
static var _tick := -1
static var _cleared_at := -1   # −1 = si combatte ancora, −2 = la stanza era già vinta quando ci sei entrato


static func _load() -> void:
	if _bell == null:
		_bell = load(RoomEnv.DIR + "tolls_bell.png")
		_pit = load(RoomEnv.DIR + "tolls_pit.png")
		_sky = load(RoomEnv.DIR + "tolls_sky.png")


# ─── Che cosa è successo ───────────────────────────────────────────────

static func _key(ch: Dictionary) -> int:
	return int(ch.x) * 1000 + int(ch.y)


## Da chiamare prima di disegnare: tiene il conto di anelli, colpi e stanza vinta. Una volta per tick.
static func update(w: World) -> void:
	var room := "%d:%s:%s:%d" % [w.get_instance_id(), w.seed_text, w.node.get("id", ""), w.layout_version]
	if room != _room:
		_room = room
		_tick = -1
		_seen.clear()
		_struck.clear()
		_shaken.clear()
		_cleared_at = -2 if w.cleared else -1
	if _tick == w.tick:
		return
	_tick = w.tick
	if w.cleared and _cleared_at == -1:
		_cleared_at = w.tick
	if w.tolls.is_empty():
		_seen.clear()
	else:
		_seen = _seen.filter(func(s): return s[0].r < s[0].max)
		for r in w.tolls:
			if r.r < r.max and not _seen.any(func(s): return is_same(s[0], r)):
				_seen.append([r, _is_mine(w, r), 0, []])
				for ch in w.chimes:
					if absf(ch.x - r.x) + absf(ch.y - r.y) < 1:
						_struck[_key(ch)] = w.tick
	for s in _seen:
		var hits: Dictionary = s[0].hitIds
		if hits.size() == s[2]:
			continue
		s[2] = hits.size()
		for e in w.enemies:
			if hits.has(e.id) and not _shaken.has(e.id):
				_shaken[e.id] = w.tick
				s[3].append([atan2(e.y - s[0].y, e.x - s[0].x), w.tick])
	for id in _shaken.keys():
		if w.tick - int(_shaken[id]) > 40:
			_shaken.erase(id)


## Il rintocco d'apertura del Campanaro nasce senza poterti ferire, e non viene né da una campana né da un boss.
static func _is_mine(w: World, r: Dictionary) -> bool:
	if r.has("hurts"):
		return true  # Il tredicesimo rintocco.
	if r.has("boss") or r.has("mine"):
		return r.has("mine")
	return r.hitPlayer and w.char_def.get("roomToll") != null \
		and not w.chimes.any(func(ch): return absf(ch.x - r.x) + absf(ch.y - r.y) < 1) \
		and not w.enemies.any(func(e): return e.boss != null and absf(e.x - r.x) + absf(e.y - r.y) < 4)


## Un nemico preso dall'onda vibra per un attimo: spostamento in px da dare al suo disegno.
static func shake(w: World, e: Enemy) -> float:
	if not _shaken.has(e.id):
		return 0.0
	var t := w.tick - int(_shaken[e.id])
	return 0.0 if t > 12 or t < 0 else (1.0 if t / 2 % 2 == 0 else -1.0)


## Vero sopra una buca aperta: chi la salta non ha ombra, perché sotto non c'è niente.
static func over_pit(w: World, x: float, y: float) -> bool:
	for pt in w.pits:
		if w.tick >= pt.opensAt and Vector2(x - pt.x, y - pt.y).length() < pt.r:
			return true
	return false


## Tick passati da quando la campana ha cominciato a raddrizzarsi, −1 se è ancora capovolta.
static func _home(w: World) -> int:
	if not w.cleared or _cleared_at == -1:
		return -1
	if _cleared_at == -2:
		return 9999
	return maxi(-1, w.tick - _cleared_at - HOME_AT)


## Il tick in cui la campana raddrizzata suona, una volta sola (per il suono).
static func rings_home(w: World) -> bool:
	return not w.chimes.is_empty() and w.cleared and _cleared_at >= 0 and w.tick == _cleared_at + HOME_RING


# ─── Buche (strato ground) ─────────────────────────────────────────────

static func draw_pits(c: CanvasItem, w: World) -> void:
	_load()
	for pt in w.pits:
		var left: int = pt.opensAt - w.tick
		if left > EnvSys.PIT_WARN:
			continue
		if left > 0:
			_draw_warn(c, w, pt, 1.0 - float(left) / EnvSys.PIT_WARN)
		else:
			_draw_open(c, w, pt, -left)
			if pt.has("shutsAt") and pt.shutsAt - w.tick < SHUT:
				_draw_shut(c, w, pt, 1.0 - (pt.shutsAt - w.tick) / float(SHUT))


## Il peso torna: i pezzi di pavimento ricadono al loro posto, dall'orlo verso il centro.
const SHUT := 30

static func _draw_shut(c: CanvasItem, _w: World, pt: Dictionary, k: float) -> void:
	var at := Vector2(roundf(pt.x), roundf(pt.y))
	for y in range(-3, 4):
		for x in range(-3, 4):
			var o := Vector2(x, y) * 7.0
			if o.length() > pt.r + 2:
				continue
			var late: float = (1.0 - o.length() / (pt.r + 2)) * 0.55
			var q: float = clampf((k - late) / 0.45, 0, 1)
			if q <= 0:
				continue
			var p: Vector2 = (at + o - Vector2(3, 3) - Vector2(0, (1 - q * q) * 26)).round()
			var tone := RoomEnv.h01(x * 3.1 + y * 7.7 + pt.x)
			c.draw_rect(Rect2(p, Vector2(7, 7)), Color("#1b191c").lerp(Color("#312b29"), tone))
			c.draw_rect(Rect2(p, Vector2(7, 1)), Color("#40372f"))


static func _draw_warn(c: CanvasItem, w: World, pt: Dictionary, k: float) -> void:
	var at := Vector2(pt.x, pt.y)
	var r: float = pt.r
	# L'intonaco trema e si stacca.
	var jolt := Vector2(roundf(sin(w.tick * 1.9) * k), 0)
	c.draw_circle(at, r, Color(0, 0, 0, 0.1 + 0.22 * k))
	for i in 7:
		var a: float = i / 7.0 * TAU + pt.x
		var pts := PackedVector2Array([at + jolt])
		var reach := r * minf(1, k * 1.5 + 0.12)
		for j in range(1, 5):
			var q := reach * j / 4.0
			var b: float = a + (RoomEnv.h01(i * 7.3 + j * 3.1 + pt.y) - 0.5) * 0.9
			pts.append((at + jolt + Vector2(cos(b), sin(b)) * q).round())
		# Prima una riga scura, poi una fessura da cui passa la luce del cielo.
		c.draw_polyline(pts, Color("#0b0d10"), 1.0 + 2.0 * k)
		if k > 0.35:
			c.draw_polyline(pts, Color(COLD, (k - 0.35) * 1.3), 1.0)
	for i in 6:
		var t := fmod(w.tick * 0.03 + RoomEnv.h01(i * 4.7 + pt.x), 1.0)
		var a := RoomEnv.h01(i * 9.1 + pt.y) * TAU
		var p := at + Vector2(cos(a), sin(a)) * r * RoomEnv.h01(i * 2.9) + Vector2(0, -t * 9)
		c.draw_rect(Rect2(p.round(), Vector2.ONE), Color(DUST, 0.7 * k * (1 - t)))
	# Il pericolo: bordo rosa che si completa in senso orario, fino all'apertura.
	c.draw_arc(at, r, 0, TAU, 48, Color(PINK, 0.28 + 0.2 * k), 1.0)
	c.draw_arc(at, r, -PI / 2, -PI / 2 + TAU * k, 48, Color(PINK, 0.65 + 0.35 * k), 2.0)


static func _draw_open(c: CanvasItem, w: World, pt: Dictionary, t: int) -> void:
	var at := Vector2(roundf(pt.x), roundf(pt.y))
	var r: float = pt.r
	# Il cielo scorre piano; ogni buca ne vede un pezzo suo.
	var off := Vector2(fmod(w.tick * 0.1 + pt.x, 128.0), 32 - r + (RoomEnv.h01(pt.y) - 0.5) * 12)
	var n := 40
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in n:
		var d := Vector2(cos(i * TAU / n), sin(i * TAU / n)) * r
		pts.append(at + d)
		uvs.append((off + d + Vector2(r, r)) / Vector2(256, 64))
	c.draw_colored_polygon(pts, Color.WHITE, uvs, _sky)
	if t < FALL:
		# I pezzi di volta cadono verso il cielo, cioè lontano da noi: rimpiccioliscono verso il centro.
		for i in 9:
			var a: float = i / 9.0 * TAU + pt.x
			var q := minf(1, float(t) / FALL * (0.7 + 0.6 * RoomEnv.h01(i * 3.3 + pt.y)))
			var s := (5.0 - i % 3) * (1 - q)
			if s < 0.8:
				continue
			var p := (at + Vector2(cos(a), sin(a)) * r * (0.8 - 0.55 * q) - Vector2(s, s * 0.7) / 2).round()
			c.draw_rect(Rect2(p, Vector2(ceilf(s), ceilf(s * 0.7))), Color("#4c3e37").darkened(q * 0.4))
			c.draw_rect(Rect2(p, Vector2(ceilf(s), 1)), Color("#64544a"))
	c.draw_texture_rect_region(_pit, Rect2(at - Vector2(32, 32), Vector2(64, 64)), Rect2((clampi(roundi(r), 16, 24) - 16) * 64, 0, 64, 64))
	if t < FALL * 2:
		# La polvere del crollo sale.
		var u := float(t) / (FALL * 2)
		for i in 16:
			var a: float = i / 16.0 * TAU + pt.y
			var p := at + Vector2(cos(a), sin(a)) * (r + 2 + 5 * u) + Vector2(0, -u * (14 + 26 * RoomEnv.h01(i * 5.7 + pt.x)))
			c.draw_rect(Rect2(p.round(), Vector2.ONE * (2 if i % 3 == 0 and u < 0.5 else 1)), Color(DUST, 0.75 * (1 - u)))


# ─── Rintocchi (strato ground) ─────────────────────────────────────────

## I punti di un cerchio unitario, tenuti da parte.
static func _circle(n: int) -> PackedVector2Array:
	if not _unit.has(n):
		var pts := PackedVector2Array()
		for i in n + 1:
			pts.append(Vector2(cos(i * TAU / n), sin(i * TAU / n)))
		_unit[n] = pts
	return _unit[n]


## Un cerchio dell'onda, solo dove c'è pavimento: non sale sui muri. Con `gw` ha un'apertura larga il doppio, verso `gap`.
static func _wave(c: CanvasItem, w: World, x: float, y: float, r: float, col: Color, width: float, gap := 0.0, gw := 0.0) -> void:
	if r < 1:
		return
	if gw > 0:
		var n := 16 * clampi(int(r / 12) + 1, 1, 6)
		var arc := PackedVector2Array()
		for i in n + 1:
			var p := Vector2(x, y) + Vector2.from_angle(gap + gw + (TAU - gw * 2) * i / n) * r
			if p.x >= w.ax0 and p.x < w.ax1 and p.y >= w.ay0 and p.y < w.ay1:
				arc.append(p)
				continue
			if arc.size() > 1:
				c.draw_polyline(arc, col, width)
			arc = PackedVector2Array()
		if arc.size() > 1:
			c.draw_polyline(arc, col, width)
		return
	var area := Rect2(w.ax0, w.ay0, w.ax1 - w.ax0, w.ay1 - w.ay0)
	var at := Vector2(x, y)
	var pts := _circle(16 * clampi(int(r / 12) + 1, 1, 6))
	if area.encloses(Rect2(x - r, y - r, r * 2, r * 2)):
		c.draw_arc(at, r, 0, TAU, pts.size(), col, width)
		return
	var run := PackedVector2Array()
	for q in pts:
		var p := at + q * r
		if area.has_point(p):
			run.append(p)
			continue
		if run.size() > 1:
			c.draw_polyline(run, col, width)
		run = PackedVector2Array()
	if run.size() > 1:
		c.draw_polyline(run, col, width)


## Il Campanone: l'anello che si chiude dai muri. La polvere si alza lungo le pareti finché non parte, con un vuoto dov'è l'apertura.
const EDGE_WARN := 44

static func _draw_edge(c: CanvasItem, w: World, r: Dictionary) -> void:
	if not r.rev or r.wait > EDGE_WARN:
		return
	var k: float = 1.0 - r.wait / float(EDGE_WARN)
	var W: float = w.ax1 - w.ax0
	var H: float = w.ay1 - w.ay0
	var n := int((W + H) * 2 / 9)
	for i in n:
		var s := (i + 0.5) * 9.0
		var p := Vector2(w.ax0 + s, w.ay0 + 2)
		var up := Vector2(0, 1)
		if s > W * 2 + H:
			p = Vector2(w.ax0 + 2, w.ay1 - (s - W * 2 - H))
			up = Vector2(1, 0)
		elif s > W + H:
			p = Vector2(w.ax1 - (s - W - H), w.ay1 - 3)
			up = Vector2(0, -1)
		elif s > W:
			p = Vector2(w.ax1 - 3, w.ay0 + s - W)
			up = Vector2(-1, 0)
		if EnvSys.in_gap(r, p.x, p.y):
			continue
		var h := RoomEnv.h01(i * 3.3 + r.gap)
		c.draw_rect(Rect2((p - Vector2(up.y, up.x).abs() * 4.5).round(), Vector2(up.y, up.x).abs() * 9 + up.abs()), Color(PINK, 0.15 + 0.6 * k))
		for j in 3:
			var q := p + up * (1 + (3 + 9 * h) * k * (j + 1) / 3.0) + Vector2(up.y, up.x) * (sin(w.tick * 0.2 + i + j * 2) * 2)
			c.draw_rect(Rect2(q.round(), Vector2.ONE * (2 if j == 0 else 1)), Color(DUST if r.dust else BRONZE[2], (0.75 - j * 0.2) * k))


## Un anello del Campanone: `side` è da che parte corre. Bronzo, o sola polvere quando non si sente.
static func _draw_bell_ring(c: CanvasItem, w: World, r: Dictionary) -> void:
	var spent: bool = r.hitPlayer
	var side := -1.0 if r.rev else 1.0
	var a: float = (1.0 - 0.4 * minf(1, r.r / r.max)) * (0.5 if spent else 1.0)
	var half: float = r.width / 2
	var g: float = r.gap
	var gw: float = r.gw
	var ramp := [Color("#4a463f"), Color("#7c766a"), DUST, Color("#d8d2c2")] if r.dust else BRONZE
	if not r.rev or r.dust:
		_wave(c, w, r.x, r.y, r.r - side * (half + 5), Color(ramp[0], 0.22 * a), 3, g, gw)
	_wave(c, w, r.x, r.y, r.r - side * half, Color(ramp[0], 0.55 * a), 4, g, gw)
	_wave(c, w, r.x, r.y, r.r - side * 0.5, Color(ramp[1], 0.75 * a), 4 if not r.rev or r.dust else 2, g, gw)
	_wave(c, w, r.x, r.y, r.r + side * (half - 2.0), Color(ramp[2], 0.85 * a), 2, g, gw)
	_wave(c, w, r.x, r.y, r.r + side * (half - 1.0), Color(ramp[3], 0.7 * a), 1, g, gw)
	if not spent:
		_wave(c, w, r.x, r.y, r.r + side * (half + 0.5), Color("#080a14", 0.5), 3, g, gw)
		_wave(c, w, r.x, r.y, r.r + side * half, PINK, 1.5, g, gw)
	if gw > 0:
		# I due capi dell'apertura: luce fredda, la stessa della crepa.
		for q in [-1.0, 1.0]:
			var d := Vector2.from_angle(g + gw * q)
			var p: Vector2 = Vector2(r.x, r.y) + d * r.r
			if p.x > w.ax0 + 2 and p.x < w.ax1 - 2 and p.y > w.ay0 + 2 and p.y < w.ay1 - 2:
				c.draw_line(p - d * (half + 3), p + d * (half + 3), Color("#c8d8dc", 0.9 * a), 2.0)
	var n := mini(60, int(r.r * (0.4 if r.dust else 0.28)) + 8)
	for i in n:
		var b: float = (i + RoomEnv.h01(i * 3.7 + r.x)) / n * TAU
		var back := 2 + RoomEnv.h01(i * 5.1 + g) * (18 if r.dust else 12)
		var q: Vector2 = Vector2(r.x, r.y) + Vector2.from_angle(b) * (r.r - side * back)
		if q.x > w.ax0 + 1 and q.x < w.ax1 - 2 and q.y > w.ay0 + 6 and q.y < w.ay1 - 2 and not EnvSys.in_gap(r, q.x, q.y):
			q.y -= sin(back / 20.0 * PI) * (3 + 5 * RoomEnv.h01(i * 9.3))
			c.draw_rect(Rect2(q.round(), Vector2.ONE * (2 if r.dust and i % 3 == 0 else 1)), Color(DUST, 0.8 * a * (1 - back / 22.0)))


static func draw_tolls(c: CanvasItem, w: World) -> void:
	for s in _seen:
		var r: Dictionary = s[0]
		if r.r >= r.max:
			continue
		if r.has("boss"):
			if r.wait > 0:
				_draw_edge(c, w, r)
			else:
				_draw_bell_ring(c, w, r)
			continue
		var mine: bool = s[1]
		var spent: bool = r.hitPlayer and not mine
		# Verso la fine si attenua il bronzo, mai il filo: ferisce fino all'ultimo.
		var a: float = (1.0 - 0.45 * r.r / r.max) * (0.5 if spent else 1.0)
		var half: float = r.width / 2
		_wave(c, w, r.x, r.y, r.r - half - 5, Color(BRONZE[0], 0.22 * a), 3)
		_wave(c, w, r.x, r.y, r.r - half, Color(BRONZE[0], 0.55 * a), 4)
		_wave(c, w, r.x, r.y, r.r - 0.5, Color(BRONZE[1], 0.75 * a), 4)
		_wave(c, w, r.x, r.y, r.r + half - 2.5, Color(BRONZE[2], 0.85 * a), 2)
		_wave(c, w, r.x, r.y, r.r + half - 1.5, Color(BRONZE[3], 0.8 * a), 1)
		if not spent:
			_wave(c, w, r.x, r.y, r.r + half + 0.5, Color("#080a14", 0.5), 3)
			_wave(c, w, r.x, r.y, r.r + half, BLUE if mine else PINK, 1.5)
		# Dove ha preso un nemico l'onda si accende.
		for m in s[3]:
			var t: float = (w.tick - m[1]) / 16.0
			if t < 1:
				c.draw_arc(Vector2(r.x, r.y), r.r, m[0] - 12.0 / maxf(12, r.r), m[0] + 12.0 / maxf(12, r.r), 10, Color(BRONZE[3], 1 - t), 5.0)
		# La polvere salta dove l'onda è appena passata.
		var n := mini(44, int(r.r * 0.3) + 8)
		for i in n:
			var b: float = (i + RoomEnv.h01(i * 3.7 + r.x)) / n * TAU
			var back := 2 + RoomEnv.h01(i * 5.1 + r.y) * 12
			var q := Vector2(r.x + cos(b) * (r.r - back), r.y + sin(b) * (r.r - back))
			if q.x > w.ax0 + 1 and q.x < w.ax1 - 2 and q.y > w.ay0 + 6 and q.y < w.ay1 - 2:
				q.y -= sin(back / 14.0 * PI) * (3 + 4 * RoomEnv.h01(i * 9.3))
				c.draw_rect(Rect2(q.round(), Vector2.ONE), Color(DUST, 0.75 * a * (1 - back / 16.0)))
	# La campana che si raddrizza manda un'onda piccola, senza filo: è solo un saluto.
	var h := _home(w) - (HOME_RING - HOME_AT)
	if h >= 0 and h < 50:
		for ch in w.chimes:
			var u := h / 50.0
			_wave(c, w, ch.x, ch.y, 12 + u * 60, Color(BRONZE[2], 0.6 * (1 - u)), 2)
			_wave(c, w, ch.x, ch.y, 9 + u * 60, Color(BRONZE[1], 0.35 * (1 - u)), 3)


# ─── La campana (strato entities) ──────────────────────────────────────

static func _pose(w: World, ch: Dictionary) -> int:
	var h := _home(w)
	if h >= 0:
		if h < HOME_STEP * 4:
			return 7 + h / HOME_STEP
		h -= HOME_STEP * 4
		return 11 if h < 9 else (12 if h < 20 else 13)
	if w.cleared:
		return HiddenView.bell_pose(w, ch)
	var k := EnvSys.chime_warn(w, ch)
	if k > 0:
		return 1 if k < 0.35 else (2 if k < 0.7 else 3)
	var since := w.tick - int(_struck.get(_key(ch), -999))
	return 4 if since < 7 else (5 if since < 15 else (6 if since < 24 else 0))


static func draw_chime(c: CanvasItem, w: World, ch: Dictionary) -> void:
	_load()
	WorldView._ellipse(c, ch.x, ch.y + 5, 17, 5, Color("#080a14", 0.45))
	var k := 0.0 if w.cleared else EnvSys.chime_warn(w, ch)
	if k > 0:
		# Un battito prima: un anello sottile le si stringe attorno.
		var r := 30 - 16 * k
		c.draw_arc(Vector2(ch.x, ch.y), r + 1, 0, TAU, 36, Color("#080a14", 0.4 * k), 1.0)
		c.draw_arc(Vector2(ch.x, ch.y), r, 0, TAU, 36, Color(BRONZE[3], 0.25 + 0.65 * k), 1.0)
	c.draw_texture_rect_region(_bell, Rect2(Vector2(roundi(ch.x), roundi(ch.y)) - BELL_AT, BELL), Rect2(_pose(w, ch) * 56, 0, 56, 60))
	if SilenzioEnv.active(w) and _pose(w, ch) == 0:
		# Nel Silenzio è spenta finché il suo ricordo dorme; quando si muove è sempre a colori.
		c.draw_texture_rect_region(RoomEnv.kit.bell_off, Rect2(Vector2(roundi(ch.x), roundi(ch.y)) - BELL_AT, BELL), Rect2(0, 0, 56, 60), Color(1, 1, 1, 1 - SilenzioEnv.wake(w, 3)))


# ─── Luci (strato additivo) ────────────────────────────────────────────

## Dalle buche sale una luce fredda: si vede sull'orlo e su chi ci passa vicino, mai al centro.
static func draw_lights(v, c: CanvasItem, w: World) -> void:
	for pt in w.pits:
		var left: int = pt.opensAt - w.tick
		if left > EnvSys.PIT_WARN * 0.6:
			continue
		var k := 1.0 - left / (EnvSys.PIT_WARN * 0.6) if left > 0 else 1.0
		if left <= 0:
			k += 0.8 * maxf(0, 1.0 + left / 20.0)
		for i in 6:
			var a := i / 6.0 * TAU
			v._glow(c, v._glow40, pt.x + cos(a) * (pt.r + 3) - 20, pt.y + sin(a) * (pt.r + 3) - 20, Color(COLD, 0.13 * k))
