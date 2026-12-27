class_name PrimaVoceView
## La Prima Voce (docs/plan/boss-redesign.md §25): la Corifea ragazza, le sue Voci solo contorno, i segni a terra, la nota accesa,
## la Navata che torna sotto i suoi piedi e poi dappertutto, il finale. Chiamata da boss_view.gd, world_view.gd, fx.gd e
## silenzio_env.gd; arte da art/aseprite/prima_voce.lua. Solo disegno.
## Colori: rosa = sta per ferire, oro = suo, azzurro = tuo (la risposta).

const ID := "prima_voce"
const PINK := Color("#ff5a7a")
const BLUE := Color("#6fd6ff")
const GOLD := Color("#ffcf5c")
const PALE := Color("#ffe9a0")
const NOTE := Color("#fffaf0")
const INK := Color("#080a14")
const CELL := Vector2(22, 30)
const FX := 28.0
const POSE := {"canta": 0, "ascolta": 1, "gira": 2, "alza": 3, "abbassa": 4}
## Quanto dura il suo arrivo, girata di spalle e poi verso di te.
const TURN_AT := 14
## La Navata: raggio attorno a lei, passo e durata della scia, da quando a quando si allarga nel cambio 2, raggio pieno.
const AROUND := 46.0
const TRAIL := 34.0
const TRAIL_GAP := 14.0
const TRAIL_LIFE := 260
const SPREAD_FROM := 24
const SPREAD_TO := 158
const FULL := 318.0
const HEART := Vector2(240, 112)
## Addio: abbassa le mani, viene dietro di te, poi rifà quello che fai due battute dopo.
const HANDS := 54
const COMES := 124
const BEHIND := 20.0

static var _end := -1
static var _tick := -1
static var _born := 0
static var _hist: Array = []
static var _trail: Array = []
static var _marks: Array = []
static var _rims := {}
static var _sheets := {}
static var _titled := -1
static var _bow := Vector2.ZERO
static var _lay := ""
static var _burst: Array = []


static func reset() -> void:
	_end = -1
	_tick = -1
	_hist = []
	_trail = []
	_marks = []
	_titled = -1
	_lay = ""
	_burst = []


static func boss(w: World) -> Enemy:
	return w.boss if w != null and w.boss != null and w.boss.boss != null and w.boss.boss.id == ID else null


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and boss(w) != null and RoomEnv.template(w) == Silenzio.ROOM


static func _change(b: BossState) -> int:
	return int(b.def().phases[b.phase - 1].transition) - b.transition if b.transition > 0 else -1


## Tick dalla sua fine, -1 se canta ancora.
static func after(w: World) -> int:
	return -1 if not boss(w).dead or _end < 0 else w.tick - _end


## Quanto è tornata la Navata: 0 pagina, 1 stanza intera.
static func returned(w: World) -> float:
	if not here(w):
		return 0
	var b: BossState = boss(w).boss
	if b.phase < 3:
		return 0
	var t := _change(b)
	return 1.0 if t < 0 else clampf(float(t - SPREAD_FROM) / (SPREAD_TO - SPREAD_FROM), 0, 1)


## Il colore ha già coperto questa porta? Nella Navata di allora qui non c'era: al suo posto c'è la parete.
static func covered(w: World, x: float, y: float) -> bool:
	var k := returned(w)
	return k >= 1 or k > 0 and Vector2(x, y).distance_to(HEART) < _spread(k) - 30


static func _spread(k: float) -> float:
	return lerpf(AROUND, FULL, k * k * (1.6 - 0.6 * k))


static func _step(v, w: World) -> void:
	if _tick == w.tick:
		return
	if _tick > w.tick or _tick < 0 or w.tick - _tick > 400:
		reset()
		_born = w.tick
	_tick = w.tick
	var e := boss(w)
	var at := Vector2(e.x, e.y)
	if after(w) >= 0:
		at = _farewell_at(w, after(w))
	var pose := _pose(w, e)
	_hist.append([at, pose])
	if _hist.size() > 200:
		_hist.pop_front()
	if e.boss.phase == 2 and not e.dead and (_trail.is_empty() or at.distance_to(_trail[-1][0]) > TRAIL_GAP):
		_trail.append([at, w.tick])
	_trail = _trail.filter(func(q): return w.tick - q[1] < TRAIL_LIFE)
	_marks = _marks.filter(func(m): return w.tick - m.t0 < 34)
	_burst = _burst.filter(func(m): return w.tick - m.t0 < 46)


# ─── La Navata sotto i piedi ────────────────────────────────────────────

## Chiamata da SilenzioEnv: strato dei ricordi, con lo stesso shader dai bordi di polvere.
static func update_nave(layer: Node2D, w: World) -> void:
	var k := returned(w)
	var key := "piena" if k >= 1 else str(w.tick)
	if key != _lay:
		_lay = key
		layer.queue_redraw()


static func draw_nave(c: CanvasItem, w: World) -> void:
	var k := returned(w)
	if k >= 1:
		# Quattro quarti, ognuno dal suo centro: lo shader copre tutto senza bordi.
		for i in 4:
			var from := Vector2(240 * (i % 2), 135 * (i / 2))
			_patch(c, Rect2(from, Vector2(240, 135)), from + Vector2(120, 67), FULL)
		return
	var e := boss(w)
	var at := Vector2(e.x, e.y) if _hist.is_empty() else _hist[-1][0] as Vector2
	for q in _trail:
		var a: float = 1.0 - float(w.tick - int(q[1])) / TRAIL_LIFE
		_circle(c, q[0], TRAIL * minf(1, a * 1.8))
	var r := AROUND
	if k > 0:
		r = _spread(k)
		at = Vector2(e.x, e.y).lerp(HEART, minf(1, k * 4))
	else:
		# Il cerchio si apre quando si gira verso di te, e respira a battiti.
		r = AROUND * smoothstep(0, 40, w.tick - _born) + 1.5 * sin(w.tick / float(T.beat_ticks) * TAU)
	_circle(c, at, maxf(1, r))


static func _circle(c: CanvasItem, at: Vector2, r: float) -> void:
	var box := Rect2((at - Vector2(r, r) * 1.2).floor(), (Vector2(r, r) * 2.4).ceil()).intersection(Rect2(0, 0, 480, 270))
	if box.has_area():
		_patch(c, box, at, r)


static func _patch(c: CanvasItem, box: Rect2, at: Vector2, r: float) -> void:
	c.draw_texture_rect_region(RoomEnv.kit.nave, box, box, Color(at.x / 480.0, at.y / 270.0, r / SilenzioEnv.SPAN, 0))


# ─── Lei ────────────────────────────────────────────────────────────────

## Come sta adesso: ["posa", riga, fotogramma] o ["eroe", fotogramma, vista, lato].
static func _pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var t := after(w)
	if t >= 0:
		return _farewell_pose(w, t)
	var age := w.tick - _born
	if age < TURN_AT + 30:
		return ["posa", POSE.gira, clampi((age - TURN_AT) / 6, 0, 4)]
	var ch := _change(b)
	if ch >= 0:
		if b.phase == 3:
			return ["posa", POSE.alza, clampi((ch - 20) / 12, 0, 3)]
		return ["posa", POSE.canta, (ch / 9) % 4]
	if b.outcome == "ascolta" and b.spent > 0:
		return ["posa", POSE.ascolta, mini(3, (w.tick / 12) % 4 if b.spent % 80 < 24 else 1)]
	if b.attack in ["chiamata", "nota"]:
		return ["posa", POSE.canta, (w.tick / 8) % 4]
	if b.attack == "metronomo":
		return ["posa", POSE.canta, 1 if w.tick % T.beat_ticks < 8 else 0]
	var last: Vector2 = _hist[-1][0] if not _hist.is_empty() else Vector2(e.x, e.y)
	var go := Vector2(e.x, e.y) - last
	var to := Vector2(w.player.x - e.x, w.player.y - e.y)
	for q in b.cues:
		if q.kind == "slash" and q.who == 0:
			var way := "side" if absf(q.dir.x) > 0.5 else "up" if q.dir.y < 0 else "down"
			var tag := "atk_%s_%s_" % ["h" if q.big else "a", way]
			var f := PixelArt.hero_frame_index(tag + "hit", 0) + mini(1, q.n / 3) if q.n >= 0 else PixelArt.hero_frame_index(tag + "wind", 0)
			return _hero(f, q.dir)
	if go.length() > 2.6:
		return _hero(PixelArt.hero_frame_index("dash", w.tick * 1000.0 / 60.0), go)
	if go.length() > 0.25:
		return _hero(PixelArt.hero_frame_index("walk", w.tick * 1000.0 / 60.0), go)
	return _hero(PixelArt.hero_frame_index("idle", w.tick * 1000.0 / 60.0), to)


static func _hero(f: int, dir: Vector2) -> Array:
	var o := Facing.octant(dir if dir.length() > 0.01 else Vector2.DOWN)
	return ["eroe", f, Facing.ROWS[o], -1 if o in [3, 4, 5] else 1]


static func _sheet(name: String) -> Image:
	if not _sheets.has(name):
		_sheets[name] = PixelArt._strip_image(name)
	return _sheets[name]


static func _cell(p: Array) -> Rect2i:
	return Rect2i(int(p[2]) * 22, int(p[1]) * 30, 22, 30) if p[0] == "posa" else Rect2i(int(p[1]) * 22, int(p[2]) * 30, 22, 30)


static func _file(p: Array) -> String:
	return "boss2_prima_voce" if p[0] == "posa" else "hero_prima_voce"


## Solo il contorno della figura, bianco: chi lo disegna gli dà il colore. Pronto una volta per fotogramma.
static func _rim(p: Array) -> Texture2D:
	var key := "%s%d_%d" % [p[0], p[1], p[2]]
	if not _rims.has(key):
		var img := _sheet(_file(p)).get_region(_cell(p))
		var out := Image.create_empty(24, 32, false, Image.FORMAT_RGBA8)
		for y in 30:
			for x in 22:
				if img.get_pixel(x, y).a < 0.5:
					continue
				for o in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var n: Vector2i = Vector2i(x, y) + o
					if n.x < 0 or n.y < 0 or n.x >= 22 or n.y >= 30 or img.get_pixelv(n).a < 0.5:
						out.set_pixel(n.x + 1, n.y + 1, Color.WHITE)
		_rims[key] = ImageTexture.create_from_image(out)
	return _rims[key]


static func _side(p: Array) -> int:
	return p[3] if p.size() > 3 else 1


static func _figure(v, c: CanvasItem, at: Vector2, p: Array, mod := Color.WHITE) -> void:
	var box := _cell(p)
	var foot := Vector2(roundi(at.x), roundi(at.y) + 6)
	c.draw_set_transform(foot, 0, Vector2(_side(p), 1))
	c.draw_texture_rect_region(PixelArt.strip(_file(p)), Rect2(-11, -30, 22, 30), box, mod)
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


static func _outline(c: CanvasItem, at: Vector2, p: Array, col: Color) -> void:
	c.draw_set_transform(Vector2(roundi(at.x), roundi(at.y) + 6), 0, Vector2(_side(p), 1))
	c.draw_texture(_rim(p), Vector2(-12, -31), col)
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


static func _light(c: CanvasItem, i: int, row: int, at: Vector2, mod := Color.WHITE, turn := 0.0, big := 1.0) -> void:
	c.draw_set_transform(at.round(), turn, Vector2(big, big))
	c.draw_texture_rect_region(BossView._load("prima_voce_fx.png"), Rect2(-14, -14, FX, FX), Rect2(i * FX, row * FX, FX, FX), mod)
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


## Lei, nell'ordine di profondità di tutti gli altri.
static func draw_body(v, c: CanvasItem, w: World, e: Enemy) -> void:
	if not here(w):
		return
	_step(v, w)
	var at := Vector2(e.x, e.y)
	var p: Array = _hist[-1][1]
	WorldView._ellipse(c, at.x, at.y + 6, 8, 3, Color(0, 0, 0, 0.4))
	_figure(v, c, at, p)
	if e.flash > 0:
		var img: Texture2D = PixelArt.hero_frame_at("prima_voce", p[1], "#ffffff", p[2], 1) if p[0] == "eroe" else null
		if img != null:
			v._blit(c, img, at.x, at.y + 5, _side(p), 1, 1, Color(1, 1, 1, 0.8 * e.flash / float(T.flash_ticks)))
		else:
			_outline(c, at, p, Color(1, 1, 1, e.flash / float(T.flash_ticks)))
	_tool(c, w, e.boss, 0, at)


## Lo Strumento di luce che ha in mano: `who` 0 lei, 1 e 2 le sue Voci.
static func _tool(c: CanvasItem, w: World, b: BossState, who: int, at: Vector2) -> void:
	for q in b.cues:
		if q.who != who or q.kind in ["wave", "notes"]:
			continue
		# Le Voci che ripetono lo tirano fuori solo all'ultimo; chi canta una parte sua lo tiene da subito.
		var own := mini(int(q.warn) - (PrimaVoce.CANON * who if b.seats.is_empty() else 0), 60)
		if q.n < -own:
			continue
		var col := Color(1, 1, 1, 1.0 if who == 0 else 0.7)
		match q.kind:
			"slash":
				var a: float = q.dir.angle()
				var k := clampf(1.0 + q.n / float(own), 0, 1)
				var turn: float = -1.5 * smoothstep(0, 0.6, k) if q.n < 0 else 1.1
				_light(c, 0, 1, at + Vector2(0, -8) + Vector2.from_angle(a + turn) * 13, col, a + turn + PI / 2)
			"bloom": _light(c, 1, 1, at + Vector2(15, -10 + sin(w.tick * 0.2)), col)
			"bell": _light(c, 2, 1, at + Vector2(0, -36), col, 0.24 * sin(w.tick / float(T.beat_ticks) * TAU))
			"beam": _light(c, 3, 1, at + Vector2(0, -38), col)
		return
	if b.beat_aim and b.beam_who == who:
		_light(c, 3, 1, at + Vector2(0, -38), Color(1, 1, 1, 0.9))


# ─── I segni a terra ────────────────────────────────────────────────────

## Quanto è vicino il colpo: 0 è solo annunciato, 1 sta partendo.
static func _hot(q: Dictionary) -> float:
	return clampf(1.0 + q.n / 50.0, 0, 1) if q.n < 0 else 1.0


static func _fan(at: Vector2, dir: float, half: float, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array([at])
	for i in 17:
		pts.append(at + Vector2.from_angle(dir - half + half * i / 8.0) * r)
	return pts


static func _disc(c: CanvasItem, at: Vector2, r: float, k: float, on: bool, echo: bool) -> void:
	at = at.round()
	if on:
		c.draw_circle(at, r, Color(PINK, 0.6))
		c.draw_circle(at, r * 0.62, Color(PALE if not echo else GOLD, 0.8))
		return
	var ring := GOLD.lerp(PINK, smoothstep(0, 0.35, k))
	c.draw_circle(at, r, Color(PINK, 0.05 + 0.2 * k))
	c.draw_circle(at, r * k, Color(PINK, 0.16))
	c.draw_arc(at, r, 0, TAU, 28, Color(ring, 0.35 + 0.6 * k), 1.0)


static func _cue(c: CanvasItem, w: World, b: BossState, q: Dictionary) -> void:
	var k := _hot(q)
	var on: bool = q.n >= 0
	var echo: bool = q.who > 0
	var line := GOLD.lerp(PINK, smoothstep(0, 0.35, k))
	match q.kind:
		"slash":
			var pts := _fan(q.at, q.dir.angle(), q.half, q.r)
			c.draw_colored_polygon(pts, Color(PINK, 0.66 if on else 0.05 + 0.24 * k))
			if on:
				c.draw_arc(q.at, q.r - 4, q.dir.angle() - q.half, q.dir.angle() + q.half, 18, NOTE if not echo else PALE, 4.0)
			else:
				if k > 0.02:
					c.draw_colored_polygon(_fan(q.at, q.dir.angle(), q.half, q.r * k), Color(PINK, 0.15))
				pts.append(q.at)
				c.draw_polyline(pts, Color(line, 0.35 + 0.6 * k), 1.0)
		"bloom":
			for p in q.pts:
				_disc(c, p, PrimaVoce.HARP_R, k, on, echo)
				if not on:
					c.draw_rect(Rect2((p as Vector2).round() - Vector2(2, 0), Vector2(4, 3)), Color(GOLD, 0.5 + 0.5 * k))
					c.draw_rect(Rect2((p as Vector2).round() + Vector2(1, -7), Vector2(1, 8)), Color(GOLD, 0.5 + 0.5 * k))
			if not on and k > 0:
				# Le corde: dalle sue mani a ogni nota, vibrano.
				for p in q.pts:
					c.draw_line(q.at + Vector2(0, -4), p, Color(GOLD, 0.14 + 0.14 * k * absf(sin(w.tick * 0.9))), 1.0)
		"bell":
			_disc(c, q.at, PrimaVoce.CHIME_R, k, on, echo)
			_light(c, 2, 1, q.at + Vector2(0, -3), Color(1, 1, 1, 0.35 + 0.65 * k), 0.3 * sin(w.tick * 0.5) * k)
		"beam":
			var a: Vector2 = q.at + q.dir * 8
			var z: Vector2 = q.at + q.dir * PrimaVoce.BEAM_LONG
			if on:
				c.draw_line(a, z, Color(PINK, 0.85), PrimaVoce.BEAM_HALF * 2)
				c.draw_line(a, z, NOTE if not echo else PALE, 4.0)
			else:
				var side: Vector2 = q.dir.orthogonal() * PrimaVoce.BEAM_HALF
				c.draw_line(a, z, Color(PINK, 0.05 + 0.22 * k), PrimaVoce.BEAM_HALF * 2)
				for s in [side, -side]:
					c.draw_line(a + s, z + s, Color(line, 0.3 + 0.6 * k), 1.0)
		"wave":
			_wave(c, q)
		"notes":
			var from: Vector2 = PrimaVoce.performer(w.boss, q.who)
			if k > 0.4:
				for i in range(-1, 2):
					var d: Vector2 = q.dir.rotated(i * float(q.fan))
					c.draw_line(from + d * 12, from + d * (16 + 26 * k), Color(PINK, 0.8 * k), 1.0)


static func _wave(c: CanvasItem, q: Dictionary) -> void:
	var r := PrimaVoce.wave_r(q, q.n)
	var from: float = q.a + PrimaVoce.WAVE_HOLE
	var arc := TAU - PrimaVoce.WAVE_HOLE * 2
	if q.n < 0:
		# Prima di partire: il cerchio attorno a lei si carica e il varco si vede già a terra.
		if q.i == 0:
			var k := _hot(q)
			c.draw_arc(q.at, r + 3, from, from + arc, 40, Color(PINK, 0.3 + 0.6 * k), 2.0)
		return
	var fade := clampf((PrimaVoce.WAVE_END - r) / 30.0, 0, 1)
	var m := maxi(24, int(r / 3))
	c.draw_arc(q.at, r, from, from + arc, m, Color(PINK, 0.14 * fade), 14.0)
	c.draw_arc(q.at, r, from, from + arc, m, Color(PINK, 0.85 * fade), 8.0)
	c.draw_arc(q.at, r, from, from + arc, m, Color(NOTE, fade), 3.0)
	for a in [from, from + arc]:
		var d := Vector2.from_angle(a)
		c.draw_line(q.at + d * (r - 8), q.at + d * (r + 8), Color(PALE, fade), 2.0)


## Il varco della Chiamata: due raggi d'oro da lei fino alla nota.
static func _gap(c: CanvasItem, w: World, b: BossState) -> void:
	for q in b.cues:
		if q.kind != "wave" or q.i != 2:
			continue
		var a := 0.12 + 0.08 * sin(w.tick * 0.2)
		var pts := _fan(q.at, q.a, PrimaVoce.WAVE_HOLE, 84)
		c.draw_colored_polygon(pts, Color(GOLD, a * 0.7))
		return


static func _road(c: CanvasItem, w: World, b: BossState) -> void:
	if b.follow < -200:
		return
	# La strada che rifarà: la tua, dall'ultima cosa che hai fatto fin dove arriva lei.
	var from := PrimaVoce.CANON * (PrimaVoce.choir_n(b) + 1)
	for i in range(0, from, 4):
		var f := w.rec.at(w.tick - i)
		if f == null:
			continue
		var near := i < PrimaVoce.CANON
		var on := (i / 4 + w.tick / 4) % 3 == 0
		c.draw_rect(Rect2(roundi(f.x) - 1, roundi(f.y) + 4, 2, 2), Color(PALE if on else GOLD, (0.95 if on else 0.6) * (1.0 if near else 0.35)))
	for k in PrimaVoce.choir_n(b) + 1:
		var at := PrimaVoce.performer(w.boss, k)
		var live := b.follow > PrimaVoce.CANON * k
		var hot := clampf(1.0 + (b.follow - PrimaVoce.CANON * k) / 50.0, 0, 1)
		if hot <= 0:
			continue
		c.draw_circle(at, PrimaVoce.STEP_R, Color(PINK, 0.3 if live else 0.14 * hot))
		c.draw_arc(at, PrimaVoce.STEP_R, 0, TAU, 24, Color(PINK, 0.95 if live else 0.5 * hot), 2.0 if live else 1.0)


static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if e.dead and _end < 0:
		_end = w.tick
		_bow = Vector2(e.x, e.y)
	_step(v, w)
	var b: BossState = e.boss
	if e.dead:
		_effects_ground(c, w)
		return
	_gap(c, w, b)
	for q in b.cues:
		_cue(c, w, b, q)
	if b.beat_aim and b.transition <= 0:
		var from := PrimaVoce.performer(e, b.beam_who)
		var d := Vector2.from_angle(b.angle)
		for i in range(1, 14):
			c.draw_rect(Rect2((from + d * (i * 16 + (w.tick / 2) % 16)).round(), Vector2(2, 2)), Color(GOLD, 0.55))
	_road(c, w, b)
	# Le sue Voci: contorno d'oro, sotto a te e alle tue.
	for k in range(1, PrimaVoce.choir_n(b) + 1):
		var at := PrimaVoce.voice_at(b, k)
		var p: Array = _hist[maxi(0, _hist.size() - 1 - PrimaVoce.CANON * k)][1]
		if b.seat_k > 0.5:
			p = ["posa", POSE.canta, (w.tick / 10 + k * 2) % 4]
		_outline(c, at, p, Color(GOLD, 1.0 if k == 1 else 0.75))
		_tool(c, w, b, k, at)
	var ch := _change(b)
	if ch >= 0 and b.phase == 2 and ch > 60:
		# Cambio 1: la prima Voce si stacca da lei.
		var q := smoothstep(60, 130, ch)
		_outline(c, Vector2(e.x + 24 * sin(q * PI), e.y + 4 * sin(q * PI)), _hist[-1][1], Color(GOLD, 0.9 * q))
	_effects_ground(c, w)


static func _effects_ground(c: CanvasItem, w: World) -> void:
	for m in _marks:
		if w.tick < m.t0:
			continue
		var k := (w.tick - int(m.t0)) / 34.0
		c.draw_arc(m.at, 10 + float(m.r) * k, 0, TAU, 30, Color(m.col, 1 - k), 2.0)


## La nota: sopra il pavimento, all'altezza delle figure.
static func draw_front(c: CanvasItem, w: World) -> void:
	if not here(w):
		return
	var lit: Dictionary = boss(w).boss.lit
	if not lit.is_empty() and not boss(w).dead:
		var at: Vector2 = lit.at + Vector2(0, -2 + sin(w.tick * 0.12) * 1.5)
		if lit.n < 0:
			var k: float = 1.0 + lit.n / float(maxi(1, lit.dim))
			_light(c, 0, 0, at, Color(1, 1, 1, 0.45 + 0.4 * k))
		else:
			var left: float = 1.0 - lit.n / float(lit.lit)
			c.draw_circle(at, 13, Color(GOLD, 0.16 + 0.06 * sin(w.tick * 0.4)))
			_light(c, 1, 0, at)
			c.draw_arc(at, 12 + 18 * left, 0, TAU, 32, INK, 3.0)
			c.draw_arc(at, 12 + 18 * left, 0, TAU, 32, GOLD if left > 0.3 or (w.tick / 4) % 2 else NOTE, 1.0 if left > 0.3 else 2.0)
	for m in _burst:
		var k := (w.tick - int(m.t0)) / 46.0
		_light(c, 2, 0, m.at + Vector2(0, -22 * k), Color(1, 1, 1, 1 - k * k))


# ─── Il finale ──────────────────────────────────────────────────────────

static func _farewell_at(w: World, t: int) -> Vector2:
	if t < HANDS:
		return _bow
	var f := w.rec.at(w.tick - PrimaVoce.CANON)
	var p := Vector2(f.x, f.y) if f != null else Vector2(w.player.x, w.player.y)
	var back := Vector2(-(f.face if f != null else w.player.face) * BEHIND, 2)
	return _bow.lerp(p + back, smoothstep(HANDS, COMES, t))


## Rifà quello che hai fatto due battute fa: cammina, scatta, colpisce a vuoto.
static func _farewell_pose(w: World, t: int) -> Array:
	if t < HANDS:
		return ["posa", POSE.abbassa, mini(5, t / 8)]
	var last: Vector2 = _hist[-1][0] if not _hist.is_empty() else _bow
	var go := _farewell_at(w, t) - last
	if t >= COMES:
		for i in 14:
			var f := w.rec.at(w.tick - PrimaVoce.CANON - i)
			if f != null and f.has_start:
				var d := Vector2(f.start.get("dx", f.aim_x), f.start.get("dy", f.aim_y))
				var way := "side" if absf(d.x) > 0.5 else "up" if d.y < 0 else "down"
				return _hero(PixelArt.hero_frame_index("atk_a_%s_%s" % [way, "wind" if i < 4 else "hit" if i < 10 else "rec"], 0), d)
	if go.length() > 0.3:
		return _hero(PixelArt.hero_frame_index("walk", w.tick * 1000.0 / 60.0), go)
	if t < COMES:
		return ["posa", POSE.abbassa, 5]
	var g := w.rec.at(w.tick - PrimaVoce.CANON)
	return _hero(PixelArt.hero_frame_index("idle", w.tick * 1000.0 / 60.0), Vector2(g.aim_x, g.aim_y) if g != null else Vector2.DOWN)


## Dopo l'ultima risposta: non muore, viene a cantare dietro di te. L'oro diventa azzurro.
static func draw_death(v, c: CanvasItem, w: World, _d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end < 0:
		_end = w.tick
		_bow = Vector2(boss(w).x, boss(w).y)
	_step(v, w)
	var t := after(w)
	var at := _farewell_at(w, t)
	var p: Array = _hist[-1][1]
	WorldView._ellipse(c, at.x, at.y + 6, 8, 3, Color(0, 0, 0, 0.4))
	_figure(v, c, at, p)
	var k := smoothstep(HANDS, COMES + 90, t)
	_outline(c, at, p, Color(GOLD.lerp(BLUE, k), smoothstep(10, 40, t)))
	return true


# ─── Titoli, suoni, effetti ─────────────────────────────────────────────

static func title_due(w: World) -> String:
	if not here(w) or boss(w).dead:
		return ""
	var b: BossState = boss(w).boss
	if _change(b) != (76 if b.phase == 2 else 110) or _titled == w.tick:
		return ""
	_titled = w.tick
	return "banner.primavoce%d" % b.phase


## Al posto della musica del livello canta lei.
static func hushed(w: World) -> bool:
	return here(w)


## La melodia: un verso di otto battute, in re. Fase 2: lo stesso due battute dopo. Fase 3: anche le voci della Navata.
const SONG := [587.33, 659.25, 698.46, 880.0, 783.99, 698.46, 659.25, 587.33]
const NAVE := [[146.83, 220.0, 349.23], [130.81, 196.0, 329.63], [116.54, 174.61, 293.66], [130.81, 196.0, 329.63]]


static func notes(w: World) -> Array:
	if not here(w) or w.freeze > 0:
		return []
	var out := []
	var b: BossState = boss(w).boss
	var t := after(w)
	var beat := w.tick / T.beat_ticks
	if w.tick % T.beat_ticks == 0:
		if t >= 0:
			# L'ultima frase la canti tu; lei la ripete.
			if beat % 2 == 0:
				out.append([SONG[(beat / 2) % 8] / 2, 1.0, "triangle", 0.09])
			if t > COMES:
				out.append([SONG[posmod(beat / 2 - 1, 8)], 1.0, "sine", 0.07])
		elif b.outcome != "ascolta":
			out.append([SONG[beat % 8], 0.6, "sine", 0.06])
			if PrimaVoce.choir_n(b) > 0:
				out.append([SONG[posmod(beat - 2, 8)], 0.6, "triangle", 0.035])
		if (returned(w) > 0.4 or t >= 0) and beat % 4 == 0:
			for q in NAVE[(beat / 4) % 4]:
				out.append([q, 2.2, "sine", 0.045])
	for ev in w.events:
		match ev.type:
			"litAnswer":
				for q in [587.33, 739.99, 880.0]:
					out.append([q, 1.3, "sine", 0.09])
			"litOn": out.append([1174.66, 0.9, "sine", 0.08])
			"cueHit":
				match ev.kind:
					"slash": out.append([440.0 if ev.who == 0 else 220.0, 0.35, "triangle", 0.1])
					"bloom":
						for q in [523.25, 659.25, 783.99]:
							out.append([q, 0.3, "triangle", 0.06])
					"bell": out.append([261.63, 1.1, "sine", 0.12])
					"beam": out.append([987.77, 0.08, "square", 0.05])
					"wave": out.append([349.23, 0.7, "sawtooth", 0.035])
					"notes": out.append([659.25, 0.2, "triangle", 0.08])
	return out


static func effects(fx, w: World, ev: Dictionary) -> bool:
	match ev.type:
		"litAnswer":
			var at := Vector2(ev.x, ev.y)
			_burst.append({"at": at, "t0": w.tick})
			_marks.append({"at": at, "t0": w.tick, "r": 70.0, "col": BLUE})
			_marks.append({"at": Vector2(w.boss.x, w.boss.y), "t0": w.tick + 8, "r": 26.0, "col": BLUE})
			if ev.voice < 0 and w.voices.any(func(v): return v.active and not v.muted):
				# La tua Voce la tocca due battute dopo.
				_marks.append({"at": at, "t0": w.tick + PrimaVoce.CANON, "r": 34.0, "col": BLUE})
			fx._burst(ev.x, ev.y - 6, 22, 30, 140, 0.6, "#6fd6ff", true)
			fx._flash("#6fd6ff", 0.08)
			fx._trauma(0.2)
		"litOff":
			fx._burst(ev.x, ev.y - 6, 8, 10, 50, 0.5, "#8c8a86", false)
		"litOn":
			fx._burst(ev.x, ev.y - 6, 10, 20, 80, 0.4, "#ffcf5c", true)
		"cueHit":
			if ev.kind == "slash":
				fx._trauma(0.1 if ev.who == 0 else 0.05)
			elif ev.kind in ["bell", "bloom"]:
				fx._trauma(0.12)
				fx._burst(ev.x, ev.y, 10, 40, 150, 0.35, "#ffcf5c", true)
		"girlDash":
			fx._burst(ev.x, ev.y, 6, 20, 70, 0.3, "#ffcf5c", true)
		"cueWarn", "litDim", "verse", "followWarn":
			pass
		_:
			return false
	return true
