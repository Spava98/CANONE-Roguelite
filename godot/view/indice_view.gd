class_name IndiceView
## Il catalogo proibito (docs/plan/boss-redesign.md §18): pose dell'Indice, la mano che si allunga e la sua voce opposta, i bolli,
## le schede del Rimando, le X sui riquadri, l'elenco col tuo nome e i cassetti che si aprono vuoti. Chiamata da boss_view.gd,
## biblioteca_env.gd e fx.gd; arte da art/aseprite/indice.lua e indice_room.lua. Solo disegno: non tocca la simulazione.

const ROOM := "boss_indice"
const ID := "indice"
const FOOT := 8.0
const PINK := Color(1, 0.35, 0.48)
const WINE := Color("#6c1a34")
const DEEP := Color("#3c1028")
const RED := Color("#d0504a")
const INK := Color("#26305a")
const PALE := Color("#f1e6c0")
const DARK := Color("#26161a")
const KINDS := ["dito", "timbro", "scheda", "vietato"]
## Ritorno della mano, in tick; il bollo resta a terra; i cassetti si aprono dopo l'addio.
const BACK := 8
const MARK := 150
const DRAWERS_AT := 190
const DRAWERS := 120
## Lettere 3×5: tre bit per riga, dall'alto.
const GLYPH := {
	"A": [2, 5, 7, 5, 5], "B": [6, 5, 6, 5, 6], "C": [3, 4, 4, 4, 3], "D": [6, 5, 5, 5, 6], "E": [7, 4, 6, 4, 7], "F": [7, 4, 6, 4, 4],
	"G": [3, 4, 5, 5, 3], "H": [5, 5, 7, 5, 5], "I": [7, 2, 2, 2, 7], "J": [1, 1, 1, 5, 2], "K": [5, 5, 6, 5, 5], "L": [4, 4, 4, 4, 7],
	"M": [5, 7, 7, 5, 5], "N": [6, 5, 5, 5, 5], "O": [2, 5, 5, 5, 2], "P": [6, 5, 6, 4, 4], "Q": [2, 5, 5, 6, 3], "R": [6, 5, 6, 5, 5],
	"S": [3, 4, 2, 1, 6], "T": [7, 2, 2, 2, 2], "U": [5, 5, 5, 5, 7], "V": [5, 5, 5, 5, 2], "W": [5, 5, 7, 7, 5], "X": [5, 5, 2, 5, 5],
	"Y": [5, 5, 2, 2, 2], "Z": [7, 1, 2, 4, 7],
}

## Mani in volo: {h, done} (il pericolo e il tick in cui ha finito la corsa, -1 = ancora in corsa).
static var _hands: Array = []
static var _marks: Array = []
## Ultima lettera cancellata, per farla cadere: {n, at}; e quando il nome è diventato intero.
static var _gone := {}
static var _full := -999
static var _titled := 1
static var _said := -1
static var _end := {}
## Dove è rimasto il mobiletto, anche rientrando nella stanza.
static var _spot := {}


static func reset() -> void:
	_hands = []
	_marks = []
	_gone = {}
	_full = -999
	_titled = 1
	_said = -1
	_end = {}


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
	return after >= 0 and after < DRAWERS_AT + DRAWERS


static func _attack(b: BossState) -> Dictionary:
	return b.def().attacks[b.attack] if b.attack != "" else {}


## Il titolo aspetta il gesto: la prima X tracciata, la mano che si cancella.
static func title_due(w: World) -> String:
	var e := boss(w)
	if not here(w) or e == null or e.dead or _titled >= e.boss.phase or e.boss.transition > (12 if e.boss.phase == 2 else 16):
		return ""
	_titled = e.boss.phase
	return e.boss.def().phases[e.boss.phase - 1].bannerKey


# ─── Posa ───────────────────────────────────────────────────────────────

## Una posa che dura quanto il suo gesto: `k` da 0 a 1.
static func _stretch(anim: String, k: float) -> Array:
	var a: Dictionary = BossView._index(ID).anims[anim]
	return [anim, clampf(k, 0, 0.999) * a.n * a.ms, false]


## La mano vera è fuori dal mobiletto?
static func _away(w: World) -> bool:
	for q in _hands:
		if not q.h.echo and q.h.t >= q.h.warn and (q.done < 0 or w.tick - q.done < BACK or _planted(w, q)):
			return true
	return false


## L'ultima mano resta piantata finché è incastrato.
static func _planted(w: World, q: Dictionary) -> bool:
	var e := boss(w)
	if e == null or e.dead or q.h.echo or q.done < 0:
		return false
	var b: BossState = e.boss
	if b.stuck.is_empty() or b.attack != "" and (b.at > 2 or q != _last_hand()):
		return false
	return q == _last_hand() and (b.outcome == "incastrato" and b.spent > BACK or b.attack != "")


static func _last_hand() -> Dictionary:
	for i in range(_hands.size() - 1, -1, -1):
		if not _hands[i].h.echo:
			return _hands[i]
	return {}


## Tick al prossimo salto (99 = non salta).
static func _to_hop(w: World, e: Enemy) -> int:
	var b: BossState = e.boss
	var A := _attack(b)
	var left := 99
	if A.is_empty() or not A.verb in ["refer", "seealso", "errata"]:
		return left
	for h in w.hazards:
		if h.kind == "scheda" and h.t < h.warn:
			left = mini(left, h.warn - h.t)
		elif h.kind == "vietato" and h.tile == b.tile and h.t < h.warn and A.verb == "errata":
			left = mini(left, h.warn - h.t)
	return left


static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var now := w.tick * 1000.0 / 60.0
	var f := "f%d_" % b.form
	if b.transition > 0:
		var total := float(b.def().phases[b.phase - 1].transition)
		return _stretch("trans%d" % (b.phase - 1), 1.0 - b.transition / total)
	if w.tick - b.hop_at < 10:
		return _stretch(f + "apre", (w.tick - b.hop_at) / 10.0)
	var hop := _to_hop(w, e)
	if hop <= 10:
		return _stretch(f + "chiude", 1.0 - hop / 10.0)
	if _away(w):
		return [f + ("incastrato" if b.spent > 0 else "vuoto"), now, true]
	if b.spent > 0:
		match b.outcome:
			"senza_voce", "stanco":
				return [f + b.outcome, now, true]
			"si_contraddice":
				return ["f3_si_contraddice", now, true]
		return [f + "idle", now, true]
	if b.attack == "":
		return [f + "idle", now, true]
	var A := _attack(b)
	match A.verb:
		"point":
			var i := b.rep
			var from: int = i * int(A.every) + int(A.windup) - 26
			return _aimed(f, b, w, (b.at - from) / 26.0 if i > 0 else b.at / float(A.windup))
		"seealso":
			return _aimed(f, b, w, (b.at - 1 - b.rep * int(A.every) - int(A.windup)) / float(A.aim))
		"stamp":
			var k := b.at - int(A.lead) - int(A.warn)
			if k < 0:
				return _stretch(f + "pugno", b.at / float(int(A.lead) + int(A.warn) - 10))
			return _stretch(f + "timbra", (k % int(A.every)) / float(A.every))
		"forbid":
			return _stretch("f2_traccia" if b.form == 2 else "f3_errata", b.at / float(A.windup))
		"enlist":
			return [f + ("scrive" if b.at >= int(A.windup) else "idle"), now, true]
		"errata":
			return ["f3_errata" if b.at >= int(A.windup) else f + "idle", now, true]
	return [f + "idle", now, true]


static func _aimed(f: String, b: BossState, _w: World, k: float) -> Array:
	var d := clampi(roundi((atan2(b.aim_y, absf(b.aim_x)) + PI / 2) / (PI / 4)), 0, 4)
	return _stretch(f + "mira_%d" % d, k)


static func face(w: World, e: Enemy) -> int:
	var b: BossState = e.boss
	if b.transition > 0 or b.spent > 0 and b.outcome != "stanco":
		return 1
	var A := _attack(b)
	if not A.is_empty():
		if A.verb in ["point", "seealso"]:
			return -1 if b.aim_x < 0 else 1
		return 1
	return -1 if w.player.x < e.x else 1


# ─── Pezzi ──────────────────────────────────────────────────────────────

static func _cell(c: CanvasItem, k: int, x: float, y: float, mod := Color.WHITE) -> void:
	var tex := BossView._load("indice_fx.png")
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(x) - 24, roundi(y) - 24, 48, 48), Rect2(k * 48, 0, 48, 48), mod)


## Una lettera 3×5 grande `z`.
static func _glyph(c: CanvasItem, ch: String, x: int, y: int, col: Color, z := 1) -> void:
	if not GLYPH.has(ch):
		return
	for j in 5:
		for i in 3:
			if GLYPH[ch][j] & (4 >> i):
				c.draw_rect(Rect2(x + i * z, y + j * z, z, z), col)


## Il tuo nome in otto caselle: senza articolo, le lettere divise fra loro.
static func name_boxes(w: World) -> Array:
	var full := GameData.t("char.%s.name" % w.character).to_upper().replace("’", " ").replace("'", " ")
	var word: String = full.split(" ", false)[-1] if full != "" and not full.begins_with("CHAR.") else w.character.to_upper()
	var out := []
	var n := word.length()
	if n <= Indice.TILES:
		for i in Indice.TILES:
			out.append(word[i] if i < n else "")
		return out
	for i in Indice.TILES:
		var a := i * n / Indice.TILES
		var z := (i + 1) * n / Indice.TILES
		out.append(word.substr(a, z - a))
	return out


static func _arm(c: CanvasItem, from: Vector2, to: Vector2, d: int, row: int, mod: Color) -> void:
	var tex := BossView._load("indice_hand.png")
	var len := from.distance_to(to)
	if tex == null or len < 4:
		return
	# Le schede si allargano quanto serve, come una fisarmonica.
	var n := maxi(1, int(len / 7.0))
	var dir := (to - from) / len
	for i in n + 1:
		var at := (from + dir * (len * i / n) + dir.orthogonal() * (1.2 if i % 2 == 0 else -1.2)).round()
		c.draw_texture_rect_region(tex, Rect2(at.x - 24, at.y - 24, 48, 48), Rect2(d * 48, (row + i % 2) * 48, 48, 48), mod)


## La mano di `h` alla distanza `far` dalla partenza.
static func _reach_out(c: CanvasItem, h: Dictionary, far: float, form: int, a := 1.0) -> void:
	var tex := BossView._load("indice_hand.png")
	if tex == null:
		return
	var dir := Vector2(h.vx, h.vy).normalized()
	var d := posmod(roundi(dir.angle() / (PI / 8)), 16)
	var from := Vector2(h.x0, h.y0 - (4 if h.echo else 12))
	var to := Vector2(h.x0, h.y0 - 5) + dir * maxf(far, 10)
	var mod := Color(1, 1, 1, a)
	var wrist := to - dir * 22
	if (wrist - from).dot(dir) > 4:
		_arm(c, from, wrist, d, 5 if h.echo else 3, mod)
	var row := 1 if h.echo else (2 if form == 3 else 0)
	c.draw_texture_rect_region(tex, Rect2(roundi(to.x) - 24, roundi(to.y) - 24, 48, 48), Rect2(d * 48, row * 48, 48, 48), mod)


static func _lane(c: CanvasItem, at: Vector2, dir: Vector2, reach: float, fill: float, edge: float) -> void:
	var side := dir.orthogonal() * Indice.HAND_R
	var to := at + dir * reach
	c.draw_colored_polygon(PackedVector2Array([at + side, to + side, to + dir * 5, to - side, at - side]), Color(PINK, fill))
	c.draw_line(at + side, to + side, Color(PINK, edge), 1.0)
	c.draw_line(at - side, to - side, Color(PINK, edge), 1.0)
	c.draw_line(to + side, to + dir * 5, Color(PINK, edge), 1.0)
	c.draw_line(to - side, to + dir * 5, Color(PINK, edge), 1.0)


# ─── A terra ────────────────────────────────────────────────────────────

static func draw_ground(_v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var after := _after(w)
	if after >= 0:
		var tex := RoomEnv.backdrop(w, "_open")
		var k := clampf((after - DRAWERS_AT) / float(DRAWERS), 0, 1)
		if tex != null and k > 0:
			# I cassetti si aprono uno dopo l'altro, da sinistra.
			for box in [Rect2(0, 0, 480, 22), Rect2(0, 254, 480, 16)]:
				var r := Rect2(box.position, Vector2(int(k * 30) * 16, box.size.y))
				c.draw_texture_rect_region(tex, r, r)
			for x in [0, 464]:
				if k * 480 > x:
					var r := Rect2(x, 22, 16, 232)
					c.draw_texture_rect_region(tex, r, r)
		if after >= 9999:
			var at: Array = _spot.get(_key(w), GameData.BOSSES[ID].spawn)
			_cabinet(_v, c, Vector2(at[0], at[1]), "vuoto", 0, true)
		return
	if e == null:
		return
	var b: BossState = e.boss
	_track(w, e)
	if b.phase > 1:
		# I filetti fra le voci si accendono.
		var a := (0.24 + 0.06 * sin(w.tick * 0.05)) * clampf(1.0 - (b.transition - 10) / 50.0, 0, 1)
		for i in range(1, Indice.COLS):
			c.draw_line(Vector2(w.ax0 + Indice.TW * i, w.ay0 + 2), Vector2(w.ax0 + Indice.TW * i, w.ay1 - 2), Color(RED, a), 2.0)
		c.draw_line(Vector2(w.ax0 + 2, w.ay0 + Indice.TH), Vector2(w.ax1 - 2, w.ay0 + Indice.TH), Color(RED, a), 2.0)
	for m in _marks:
		var left: float = MARK - (w.tick - m.at)
		_cell(c, 1 if left > MARK - 14 else 0, m.x, m.y, Color(0.6, 0.7, 1.3, 0.7 * minf(1, left / 50.0)) if m.echo else Color(1, 1, 1, minf(1, left / 50.0)))
	_draw_list(c, w, e, b)
	WorldView._ellipse(c, e.x, e.y + e.def.radius + 1, 20, 4, Color(0.01, 0.01, 0.03, 0.55))


static func _key(w: World) -> String:
	return "%s/%s" % [w.seed_text, str(w.node.get("id", 0))]


## Tiene il conto delle mani in volo, dei bolli e delle lettere cancellate.
static func _track(w: World, e: Enemy) -> void:
	for h in w.hazards:
		if h.kind == "dito" and not _hands.any(func(q): return is_same(q.h, h)):
			_hands.append({"h": h, "done": -1})
	for q in _hands:
		if q.done < 0 and (q.h.t >= q.h.warn + q.h.act or not w.hazards.any(func(h): return is_same(h, q.h))):
			q.done = w.tick
	if e.boss.transition > 0 and e.boss.transition < 100:
		_hands = []
	_hands = _hands.filter(func(q): return q.done < 0 or w.tick - q.done < 90)
	_marks = _marks.filter(func(m): return w.tick - m.at < MARK)
	for ev in w.events:
		if ev.type == "letterGone" and _gone.get("at", -1) != w.tick:
			_gone = {"n": ev.n, "at": w.tick}
		elif ev.type == "nameFull":
			_full = w.tick


static func draw_hazard(c: CanvasItem, w: World, h: Dictionary) -> bool:
	if not h.kind in KINDS or not h.has("index"):
		return false
	var left: float = h.warn - h.t
	var soon := clampf(1.0 - left / float(h.warn), 0, 1)
	match h.kind:
		"dito":
			var dir := Vector2(h.vx, h.vy).normalized()
			var at := Vector2(h.x0, h.y0)
			if h.echo:
				# La voce opposta: una pozza d'inchiostro, da cui spunta la mano.
				var r := 5 + 9 * minf(1, h.t / 30.0)
				WorldView._ellipse(c, at.x, at.y, r, r * 0.5, Color("#0c1022"), Color("#465490"))
				_lane(c, at, dir, h.reach, 0.05 + 0.2 * soon * soon, 0.22 + 0.6 * soon * soon)
			else:
				_lane(c, at, dir, h.reach, 0.3 if left > 0 else 0.16, 1.0)
		"timbro":
			var a := 0.55 if h.echo else 1.0
			if left > 0:
				var late := clampf(1.0 - left / 40.0, 0, 1)
				WorldView._disc(c, h.x, h.y, h.r, Color(PINK, (0.08 + 0.26 * late) * a))
				WorldView._ring(c, h.x, h.y, h.r, Color(PINK, (0.4 + 0.6 * late) * a if left > 14 else 1.0), 1.0)
				_cell(c, 0, h.x, h.y, Color(1.3, 1.1, 1.2, 0.7 * a))
				if left < 14:
					_cell(c, 3 if h.echo else 2, h.x, h.y - 10 - left * left * 0.55, Color(1, 1, 1, clampf((14 - left) / 5.0, 0, 1)))
			else:
				if h.t == h.warn and (_marks.is_empty() or _marks[-1].at != w.tick or _marks[-1].x != h.x):
					_marks.append({"x": h.x, "y": h.y, "at": w.tick, "echo": h.echo})
				_cell(c, 3 if h.echo else 2, h.x, h.y - 10)
		"scheda":
			if left <= 0:
				WorldView._ring(c, h.x, h.y, h.r, Color(PALE, 1.0 + left / 6.0), 2.0)
				return true
			var late := clampf(1.0 - left / 34.0, 0, 1)
			if h.damage > 0:
				WorldView._disc(c, h.x, h.y, h.r, Color(PINK, 0.08 + 0.24 * late))
				WorldView._ring(c, h.x, h.y, h.r, Color(PINK, 0.45 + 0.55 * late), 1.0)
			_cell(c, 3 + int(h.n) if int(h.n) > 0 else 7, h.x, h.y, Color(1, 1, 1, clampf(h.t / 6.0, 0, 1)))
			# Il cassetto da cui uscirà si accende sulla parete.
			c.draw_rect(Rect2(roundi(h.x) - 7, 1, 14, 7), Color(1, 0.75, 0.4, 0.35 + 0.4 * late))
		"vietato":
			_forbidden(c, w, h, left)
	return true


static func _forbidden(c: CanvasItem, w: World, h: Dictionary, left: float) -> void:
	var box := Rect2(h.x - Indice.TW / 2 + 2, h.y - Indice.TH / 2 + 2, Indice.TW - 4, Indice.TH - 4)
	var tex := BossView._load("indice_x.png")
	var frame := 5
	var ink := Color.WHITE
	if left > 0:
		# Bordo rosa che si chiude, poi le due pennellate.
		var k := clampf(1.0 - left / h.warn, 0, 1)
		c.draw_rect(box, Color(PINK, 0.05 + 0.2 * k * k))
		c.draw_rect(box, Color(PINK, 0.45 + 0.55 * k), false, 1.0)
		var q := box.grow(-2 - left * 0.2)
		c.draw_rect(q, Color(PINK, 0.25 + 0.4 * k), false, 1.0)
		if left > 36:
			for s in [-1, 1]:
				c.draw_line(Vector2(h.x - 14, h.y - 14 * s), Vector2(h.x + 14, h.y + 14 * s), Color(PINK, 0.35 + 0.3 * k), 2.0)
			return
		frame = clampi(int((36 - left) / 6), 0, 5)
	else:
		var fade := clampf((h.warn + h.act - h.t) / 14.0, 0, 1)
		c.draw_rect(box, Color(DEEP, 0.55 * fade))
		c.draw_rect(box, Color(PINK, (0.7 + 0.25 * sin(w.tick * 0.2)) * fade), false, 1.0)
		ink = Color(1.25, 1.1, 1.1, fade)
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(h.x - 52, h.y - 54, 104, 108), Rect2(frame * 104, 0, 104, 108), ink)


# ─── Telegrafi e primo piano ────────────────────────────────────────────

static func draw_telegraph(c: CanvasItem, w: World, e: Enemy) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or b.spent > 0 or b.transition > 0:
		return true
	var A := _attack(b)
	var k := -1.0
	if A.verb == "point":
		var lead := int(A.windup) - Indice.LOCK
		for i in int(A.count):
			var t: int = b.at - i * int(A.every)
			if t > 0 and t < lead:
				k = t / float(lead)
	elif A.verb == "seealso":
		var t: int = (b.at - 1) % int(A.every) - int(A.windup)
		if t >= 0 and t < int(A.aim) - Indice.LOCK and b.cards.is_empty():
			k = t / float(int(A.aim) - Indice.LOCK)
	if k >= 0 and (b.aim_x != 0 or b.aim_y != 0):
		_lane(c, Vector2(e.x, e.y), Vector2(b.aim_x, b.aim_y), Indice.reach(w, e, b.aim_x, b.aim_y, float(A.length)), 0.04 + 0.1 * k, 0.25 + 0.35 * k)
	return true


## Mani in volo, sopra tutti.
static func draw_front(c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if not here(w) or e == null or e.dead:
		return
	var b: BossState = e.boss
	for q in _hands:
		var h: Dictionary = q.h
		var left: float = h.warn - h.t
		if q.done < 0:
			if left <= 0:
				_reach_out(c, h, Vector2(h.x - h.x0, h.y - h.y0).length(), b.form)
			elif h.echo and left < 22:
				_reach_out(c, h, 4, b.form, 1.0 - left / 22.0)
		elif _planted(w, q):
			var tug := 1.5 * sin(w.tick * 0.9) if w.tick % 40 < 12 else 0.0
			_reach_out(c, h, h.reach + tug, b.form)
		else:
			var since: int = w.tick - q.done
			# Chi era incastrato la ritira dalla fine della finestra.
			if not h.echo and b.outcome == "incastrato" and b.spent > 0 and q == _last_hand():
				since = BACK - b.spent
			if since >= 0 and since < BACK:
				_reach_out(c, h, h.reach * (1.0 - since / float(BACK)), b.form, 1.0 if not h.echo else 1.0 - since / float(BACK))


static func _draw_list(c: CanvasItem, w: World, e: Enemy, b: BossState) -> void:
	var falling: int = w.tick - int(_gone.get("at", -999))
	if b.letters < 0 and falling > 20:
		return
	var tex := BossView._load("indice_list.png")
	if tex == null:
		return
	# Steso a terra dietro di lui, così bolli e mire gli passano sopra; nella fila alta starebbe sotto le barre, quindi davanti.
	var at := Vector2(roundi(clampf(e.x, w.ax0 + 58, w.ax1 - 58)) - 56, roundi(e.y - 86) if e.y > 140 else roundi(e.y + 24))
	var a := 1.0 if b.letters >= 0 else 1.0 - falling / 20.0
	var condemned: bool = b.letters >= Indice.TILES
	c.draw_texture(tex, at, Color(1.0, 0.62, 0.6, a) if condemned and w.tick % 12 < 6 else Color(1, 1, 1, a))
	var boxes := name_boxes(w)
	for i in Indice.TILES:
		var x := int(at.x) + 4 + i * 13
		var y := int(at.y) + 5
		if i < b.letters:
			_letters(c, boxes[i], x, y, WINE)
		elif i == b.letters and falling < 20:
			_letters(c, boxes[i], x, y + falling * falling / 12, Color(PINK if falling < 4 else RED, 1.0 - falling / 20.0))
			if falling < 8:
				c.draw_line(Vector2(x, y + 9), Vector2(x + 11, y), Color(1, 1, 1, 1 - falling / 8.0), 2.0)
		elif i == b.letters and b.attack != "" and b.at > 30:
			# La lettera che sta scrivendo adesso.
			var A := _attack(b)
			if A.verb == "enlist":
				var k: float = float((b.at - int(A.windup)) % int(A.write)) / A.write
				c.draw_rect(Rect2(x + 1, y + 10, roundi(10 * k), 1), RED)


static func _letters(c: CanvasItem, s: String, x: int, y: int, col: Color) -> void:
	if s.length() == 1:
		_glyph(c, s, x + 3, y, col, 2)
	elif s.length() > 1:
		for i in mini(3, s.length()):
			_glyph(c, s[i], x + 1 + i * 5, y + 3, col)
	else:
		c.draw_rect(Rect2(x + 3, y + 5, 6, 1), col)


# ─── Addio ──────────────────────────────────────────────────────────────

static func _cabinet(v, c: CanvasItem, at: Vector2, anim: String, ms: float, loop: bool) -> void:
	WorldView._ellipse(c, at.x, at.y + 15, 20, 4, Color(0.01, 0.01, 0.03, 0.55))
	v._blit(c, BossView._frame(ID, anim, ms, loop), at.x, at.y + 14 + FOOT, 1, 1, 1)


static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0}
		_hands = []
		_marks = []
		_spot = {_key(w): [d.x, d.y - 14]}
	var ms := (w.tick - int(d.t0)) * 1000.0 / 60.0
	var a: Dictionary = BossView._index(ID).anims.death
	var at := Vector2(d.x, d.y - 14)
	if ms < a.n * a.ms:
		_cabinet(v, c, at, "death", ms, false)
	else:
		_cabinet(v, c, at, "vuoto", 0, true)
	return true


# ─── Suoni ──────────────────────────────────────────────────────────────

## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w) or _said == w.tick:
		return []
	var out := []
	var after := _after(w)
	if after >= DRAWERS_AT and after < DRAWERS_AT + DRAWERS and (after - DRAWERS_AT) % 15 == 0:
		# Otto cassetti, dalla prima voce all'ultima: la scala dei nomi delle note.
		out.append([[220.0, 233.08, 261.63, 293.66, 329.63, 349.23, 392.0, 493.88][(after - DRAWERS_AT) / 15], 0.5, "triangle", 0.12])
	elif after == 12 or after == 42 or after == 66:
		out.append([164.81, 0.12, "triangle", 0.1])
	elif after == 130:
		out.append([98.0, 0.9, "sine", 0.16])
	for h in w.hazards:
		if h.kind == "dito" and h.t == h.warn:
			out.append([233.08 if h.echo else 174.61, 0.22, "sawtooth", 0.05 if h.echo else 0.08])
		elif h.kind == "dito" and h.t == h.warn + h.act - 1:
			out.append([82.41, 0.18, "triangle", 0.12 if h.echo else 0.22])
	for ev in w.events:
		match ev.type:
			"fingerLock":
				out.append([987.77, 0.05, "triangle", 0.1])
			"hazardHit":
				if ev.kind == "timbro":
					out.append([98.0, 0.16, "triangle", 0.24])
					out.append([392.0, 0.04, "sawtooth", 0.04])
				elif ev.kind == "vietato" and out.size() < 4:
					out.append([116.54, 0.35, "sawtooth", 0.07])
			"refer":
				# Un cassetto che scorre: una nota per voce.
				out.append([[220.0, 233.08, 261.63, 293.66, 329.63, 349.23, 392.0, 493.88][int(ev.to)], 0.25, "triangle", 0.16])
			"forbid":
				out.append([311.13, 0.5, "sawtooth", 0.04])
				out.append([155.56, 0.6, "triangle", 0.12])
			"letter":
				out.append([523.25 + 40 * int(ev.n), 0.09, "triangle", 0.12])
				out.append([1480.0, 0.05, "sawtooth", 0.02])
			"letterGone":
				out.append([783.99, 0.12, "sine", 0.14])
			"nameGone":
				for f in [261.63, 329.63, 392.0, 523.25]:
					out.append([f, 0.9, "sine", 0.08])
			"nameFull", "condemn":
				out.append([110.0, 0.7, "sawtooth", 0.08])
				out.append([116.54, 0.7, "sawtooth", 0.06])
			"nameLeft":
				out.append([196.0, 0.3, "triangle", 0.1])
			"selfStruck":
				out.append([146.83, 0.8, "sawtooth", 0.07])
				out.append([155.56, 0.8, "triangle", 0.12])
	if not out.is_empty():
		_said = w.tick
	return out


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var warm := Color(1, 0.78, 0.45)
	var after := _after(w)
	var low := 1.0 if after < 0 else 0.8
	for x in [72, 184, 296, 408]:
		v._glow(c, v._glow_warm, x - 60, -36, Color(warm, 0.34 * low))
		v._glow(c, v._glow_warm, x - 60, 214, Color(warm, 0.12 * low))
	var e := boss(w)
	if after >= 0 and after < 9999:
		# Un lume resta su di lui finché non si è cancellato.
		var at: Array = _spot.get(_key(w), GameData.BOSSES[ID].spawn)
		v._glow(c, v._glow_warm, at[0] - 60, at[1] - 80, Color(1, 0.8, 0.6, 0.5 * clampf((230 - after) / 60.0, 0.25, 1)))
	if after >= 0 or e == null:
		return
	v._glow(c, v._glow_warm, e.x - 60, e.y - 66, Color(1, 0.72, 0.5, 0.34))
	v._glow(c, v._glow_warm, e.x - 60, e.y - 94, Color(1, 0.86, 0.7, 0.42))
	if e.boss.phase > 1:
		v._glow(c, v._glow_warm, e.x - 60, e.y - 50, Color(1, 0.2, 0.2, 0.16))
