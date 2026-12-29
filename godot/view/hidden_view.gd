class_name HiddenView
## I segni delle stanze nascoste (sim/hidden.gd, docs/plan/segreti.md §5): la lastra che canta, il giro delle canne con le sue
## tacche, il libro bianco e la polvere che si ferma, le dodici tacche. Superata la prova, il varco. Solo vista.
## Arte da art/aseprite/segreti.lua.

const LIT := Color("#ffe9a0")
const WARM := Color("#ffcf5c")
const BAD := Color("#ff5a7a")
const COLD := Color("#9be7ff")
## Note della lastra, rispetto al suo angolo (per il bagliore).
const NOTE_AT := [[10, 13], [25, 10], [40, 12], [55, 8]]
const RING := 7.0
const MOTES := 14

static var _tex: Texture2D
static var _at := {}
static var _cane: Texture2D


static func _load() -> void:
	if _tex == null:
		_tex = load(RoomEnv.DIR + "segreti.png")
		_at = JSON.parse_string(FileAccess.get_file_as_string(RoomEnv.DIR + "segreti.json"))


## I pezzi poggiano sul bordo della parete: `ay` è la riga dell'arena.
static func _piece(c: CanvasItem, name: String, x: float, y: float, col := Color.WHITE) -> void:
	var r: Array = _at[name]
	c.draw_texture_rect_region(_tex, Rect2(roundi(x) - r[4], roundi(y) - r[5], r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]), col)


static func _bad(w: World, h: Dictionary) -> float:
	return clampf(1.0 - (w.tick - int(h.err)) / 30.0, 0, 1)


## La Canna maestra fuori dal Canneto: la stessa canna d'ottone (riga «mira» di canneto_organ.png, 34×48).
static func draw_master(c: CanvasItem, w: World, o: Dictionary) -> void:
	if _cane == null:
		_cane = load(RoomEnv.DIR + "canneto_organ.png")
	var k := 0.0 if w.cleared else EnvSys.organ_warn(w, o)
	var col := 6 + (w.tick / 15) % 2 if o.tuned else (2 + mini(2, int(k * 3)) if k > 0 else 0)
	WorldView._ellipse(c, o.x, o.y + 5, 15, 5, Color(RoomEnv.INK, 0.5))
	c.draw_texture_rect_region(_cane, Rect2(roundi(o.x) - 17, roundi(o.y) - 39, 34, 48), Rect2(col * 34, 2 * 48, 34, 48))


## Luce della nota `n`: piena sul suo battito, poi cala; tutte spente quando il muro aspetta.
static func note_light(b: float, n: int) -> float:
	return clampf(1.5 - (b - n) * 0.75, 0, 1) if b >= n else 0.0


static func draw(c: CanvasItem, w: World) -> void:
	var h = w.hidden
	if h == null:
		return
	_load()
	if h.open:
		_piece(c, "passo_" + w.biome.id, h.x, h.y)
		return
	var b := Hidden.beat(w, h) if w.cleared else -1.0
	var bad := _bad(w, h)
	var tint := Color.WHITE.lerp(BAD, bad * 0.7)
	match h.id:
		"muro":
			_piece(c, "muro", h.x, h.y, tint)
			for i in Hidden.NOTES:
				var k := note_light(b, i)
				if k > 0:
					_piece(c, "nota_%d" % (i + 1), h.x, h.y, Color(1, 1, 1, k))
		"giro":
			_piece(c, "giro", h.x, h.y, tint)
			_ring(c, h)
			for i in h.canes:
				_notches(c, w, h, i)
		"ascolta":
			_piece(c, "ascolta_%d" % mini(4, int(h.still) * 5 / (Hidden.QUIET * T.beat_ticks)), h.x, h.y)
		"ora":
			_piece(c, "ora", h.x, h.y, tint)
			for i in mini(Hidden.TOLLS, floori(b) + 1):
				var fade := clampf(Hidden.HOUR_CYCLE - b, 0, 1)
				var x := roundi(h.x) - 33 + 6 + i * 4 + (2 if i > 5 else 0)
				c.draw_rect(Rect2(x, h.y - 15, 2, 9), Color(LIT.lerp(Color.WHITE, clampf(1 - (b - i), 0, 1)), fade))


## L'anello sulla piastra: un lume per canna, e un arco che si accende fra l'uno e l'altro. Finito il giro, si chiude sul primo.
static func _ring(c: CanvasItem, h: Dictionary) -> void:
	var n: int = h.order.size()
	var mid := Vector2(roundi(h.x), h.y - 10.5)
	if h.at > 1:
		c.draw_arc(mid, RING, -PI / 2, -PI / 2 + TAU * (h.at - 1) / n, 24, WARM, 1.0)
	for i in n:
		var p := mid + Vector2.from_angle(-PI / 2 + TAU * i / n) * RING
		c.draw_rect(Rect2(roundi(p.x) - 1, roundi(p.y) - 1, 3, 3), LIT if h.at > i else Color("#8a5c34"))


## Le tacche sul piede della canna, visibili anche in combattimento. A stanza pulita la canna si carica piano, senza sparare.
static func _notches(c: CanvasItem, w: World, h: Dictionary, i: int) -> void:
	var o: Dictionary = w.organs[i]
	var n := Hidden.notches(h, i)
	var x := roundi(o.x) - (n * 4 - 1) / 2
	var y := roundi(o.y) + 9
	c.draw_rect(Rect2(x - 1, y - 1, n * 4 + 1, 7), Color("#0c0a18"))
	var done: bool = h.at >= n
	for j in n:
		c.draw_rect(Rect2(x + j * 4, y, 3, 5), LIT if done else Color("#c8a060"))
	var k := Hidden.cane_charge(w, h) if w.cleared else 0.0
	if k > 0:
		c.draw_arc(Vector2(roundi(o.x), roundi(o.y) - 8), 22 - 8 * k, 0, TAU, 32, Color(COLD, 0.15 + 0.5 * k), 1.0)


## La polvere davanti allo scaffale: gira finché ti muovi, si ferma con te.
static func _dust(v, c: CanvasItem, w: World, h: Dictionary) -> void:
	var calm := clampf(int(h.still) / 20.0, 0, 1)
	# Il moto rallenta, non salta: il tempo della polvere è quello passato meno la quiete.
	h.dust = float(h.get("dust", 0.0)) + (1 - calm) * v.get_process_delta_time()
	for i in MOTES:
		var a: float = h.dust * (0.5 + (i % 4) * 0.17) + i * 2.4
		var at := Vector2(h.x + sin(a) * (14 + i * 2.1), h.y + 14 + (i * 7) % 26 + cos(a * 1.3) * 4)
		c.draw_rect(Rect2(at.round(), Vector2.ONE), Color(LIT, 0.3 + 0.35 * calm))


## La campana dell'ora di troppo si muove anche a stanza pulita: un colpo per battito, senza anello.
static func bell_pose(w: World, ch: Dictionary) -> int:
	var h = w.hidden
	if h == null or h.open or h.id != "ora" or not is_same(w.chimes[h.bell], ch):
		return 0
	var b := Hidden.beat(w, h)
	if b < 0 or b >= Hidden.TOLLS:
		return 3 if h.start - w.tick in range(1, 12) else 0
	var since := fmod(b, 1.0) * T.beat_ticks
	return 4 if since < 7 else (5 if since < 14 else (6 if since < 20 else (3 if b < Hidden.TOLLS - 1 else 0)))


static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var h = w.hidden
	if h == null:
		return
	if h.open:
		v._glow(c, v._glow40, h.x - 20, h.y - 26, Color(WARM, 0.35 + 0.12 * sin(w.tick * 0.1)))
		return
	var bad := _bad(w, h)
	if bad > 0:
		v._glow(c, v._glow40, h.x - 20, h.y - 30, Color(BAD, 0.5 * bad))
	if not w.cleared:
		return
	var b := Hidden.beat(w, h)
	match h.id:
		"muro":
			for i in Hidden.NOTES:
				var k := note_light(b, i)
				if k > 0:
					v._glow(c, v._glow40, h.x - 31 + NOTE_AT[i][0] - 20, h.y - 21 + NOTE_AT[i][1] - 20, Color(WARM, 0.55 * k))
		"giro":
			for i in h.at:
				var p := Vector2(h.x, h.y - 10) + Vector2.from_angle(-PI / 2 + TAU * i / h.order.size()) * RING
				v._glow(c, v._glow16, p.x - 8, p.y - 8, Color(WARM, 0.5))
		"ascolta":
			_dust(v, c, w, h)
			v._glow(c, v._glow40, h.x - 20, h.y - 30, Color(1, 1, 1, 0.12 + 0.5 * h.still / (Hidden.QUIET * T.beat_ticks)))
		"ora":
			if b >= 0 and b < Hidden.TOLLS:
				var x: float = h.x - 27 + floori(b) * 4 + (2 if b >= 6 else 0)
				v._glow(c, v._glow16, x - 8, h.y - 18, Color(WARM, 0.8 * (1 - fmod(b, 1.0))))
