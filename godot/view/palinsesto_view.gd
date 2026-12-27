class_name PalinsestoView
## La raschiatoia (docs/plan/boss-redesign.md §16): pose del Palinsesto, segni sbiaditi a terra, raschietto in volo, note da
## leggere, file di note della canzone, e la morte: il foglio posato contro la parete con le quattro righe intere, che suonano.
## Chiamata da boss_view.gd, biblioteca_env.gd, world_view.gd e fx.gd; arte da art/aseprite/palinsesto.lua e
## palinsesto_room.lua. Solo disegno: non tocca la simulazione.

const ROOM := "boss_palinsesto"
const ID := "palinsesto"
const PINK := Color(1, 0.35, 0.48)
const PAPER := Color("#f1e6c0")
const VOICE := Color("#6fd6ff")
const GOLD := Color("#ffcf5c")
const LIGHT := Color(0.92, 0.96, 1)
const FOOT := 14.0
## Le pergamene nel fondale (centro), da palinsesto_room.lua: alla sua morte si scrivono una dopo l'altra.
const SHEETS := [32, 64, 96, 128, 160, 320, 352, 384, 416, 448]
## La morte: quando il foglio è a terra comincia la canzone, una nota ogni NOTE_GAP tick, 32 note.
const SONG_AT := 200
const NOTE_GAP := 15
const FREQ := [220.0, 246.94, 261.63, 293.66, 329.63, 349.23, 392.0, 440.0]
## Il raschietto: piantato nel bordo, sospeso accanto a lui, spezzato a terra (lama, manico).
const STUCK := Vector2(290, 41)
const REST := Vector2(312, 54)
const BROKEN := [Vector2(192, 112), Vector2(284, 116)]
const INK_KINDS := ["leaf", "word", "blot", "blade"]

static var _end := {}
static var _said := -1
static var _titled := 1
## Fasce già raschiate ({y0, y1}), le ultime tre, e dove si trova il raschietto.
static var _bands: Array = []
static var _tool := REST
static var _tool_tick := -1


static func reset() -> void:
	_end = {}
	_said = -1
	_titled = 1
	_bands = []
	_tool = REST
	_tool_tick = -1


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
		if e != null:
			_end = {"t0": w.tick}
			return 0
		return 9999 if w.cleared else -1
	return w.tick - int(_end.t0)


## Dalla morte alla fine della canzone la musica del livello tace.
static func hushed(w: World) -> bool:
	return here(w) and _after(w) >= 0 and _after(w) < SONG_AT + 32 * NOTE_GAP + 40


static func _attack(b: BossState) -> Dictionary:
	return b.def().attacks[b.attack] if b.attack != "" else {}


## Il titolo da mostrare adesso ("" se nessuno): sta sopra di lui, quindi aspetta che la lama gli sia passata addosso, e
## nell'ultima fase che compaia l'oro.
static func title_due(w: World) -> String:
	var e := boss(w)
	if not here(w) or e == null or e.dead or _titled >= e.boss.phase or e.boss.transition > (18 if e.boss.phase == 2 else 72):
		return ""
	_titled = e.boss.phase
	return e.boss.def().phases[e.boss.phase - 1].bannerKey


# ─── Posa ───────────────────────────────────────────────────────────────

## Una carica che dura quanto il telegrafo: `k` da 0 a 1.
static func _stretch(anim: String, k: float) -> Array:
	var a: Dictionary = BossView._index(ID).anims[anim]
	return [anim, minf(k, 0.999) * a.n * a.ms, false]


static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var now := w.tick * 1000.0 / 60.0
	if b.transition > 0:
		var total := float(b.def().phases[b.phase - 1].transition)
		return _stretch("trans%d" % (b.phase - 1), 1.0 - b.transition / total)
	var f := "f%d_" % b.form
	if b.spent > 0:
		return ["f2_letto" if b.read else f + "spent", now, true]
	if b.attack == "":
		return [f + "idle", now, true]
	var A := _attack(b)
	var up := b.at / float(A.windup)
	match A.verb:
		"leaf", "line", "blots":
			var g: String = {"leaf": "pagina", "line": "riga", "blots": "macchie"}[A.verb]
			return _stretch(f + "cast_" + g, up) if up < 1 else [f + "act_" + g, now, true]
		"rewrite":
			if up < 1:
				return _stretch("f2_cast_raschia", up)
			return ["f2_act_raschia" if b.at < int(A.windup) + int(A.cross) else "f2_idle", now, true]
		"twodrafts":
			return _stretch("f3_cast_stesure", up) if up < 1 else ["f3_act_stesure", now, true]
		"song":
			return _stretch("f3_cast_canta", up) if up < 1 else ["f3_act_canta", now, true]
	return [f + "idle", now, true]


# ─── Pezzi ──────────────────────────────────────────────────────────────

static func _cell(c: CanvasItem, k: int, x: float, y: float, mod := Color.WHITE) -> void:
	var tex := BossView._load("palinsesto_fx.png")
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(x) - 20, roundi(y) - 20, 40, 40), Rect2(k * 40, 0, 40, 40), mod)


## La cella `k` solo fra le righe y0 e y1 (dentro la fascia raschiata).
static func _cell_clip(c: CanvasItem, k: int, x: float, y: float, clip: Array, mod := Color.WHITE) -> void:
	var tex := BossView._load("palinsesto_fx.png")
	var top := roundi(y) - 20
	var y0 := maxi(top, roundi(clip[0]))
	var y1 := mini(top + 40, roundi(clip[1]))
	if tex != null and y1 > y0:
		c.draw_texture_rect_region(tex, Rect2(roundi(x) - 20, y0, 40, y1 - y0), Rect2(k * 40, y0 - top, 40, y1 - y0), mod)


## Una parola col centro in (x, y), tagliata dalle pareti e dalla fascia.
static func _word(c: CanvasItem, w: World, row: int, x: float, y: float, clip: Array, mod := Color.WHITE) -> void:
	var tex := BossView._load("palinsesto_words.png")
	var box := Rect2(roundi(x) - 60, roundi(y) - 12, 120, 24)
	var room := Rect2(w.ax0, w.ay0, w.ax1 - w.ax0, w.ay1 - w.ay0)
	if not clip.is_empty():
		room = room.intersection(Rect2(w.ax0, clip[0], w.ax1 - w.ax0, clip[1] - clip[0]))
	var r := box.intersection(room)
	if tex != null and r.has_area():
		c.draw_texture_rect_region(tex, r, Rect2(r.position - box.position + Vector2(0, row * 24), r.size), mod)


static func _scraper(c: CanvasItem, k: int, at: Vector2, dir: int, turn := 0.0, mod := Color.WHITE) -> void:
	var tex := BossView._load("palinsesto_scraper.png")
	if tex == null:
		return
	c.draw_set_transform(at.round(), turn, Vector2(dir, 1))
	c.draw_texture_rect_region(tex, Rect2(-28, -28, 56, 56), Rect2(k * 56, 0, 56, 56), mod)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ─── A terra ────────────────────────────────────────────────────────────

static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var e := boss(w)
	var after := _after(w)
	if after >= 0:
		_draw_bands(c, w)
		_draw_inked(c, w, e)
		_draw_after(v, c, w, after)
		return
	if e == null:
		return
	var b: BossState = e.boss
	var A := _attack(b)
	if not A.is_empty() and A.verb == "rewrite" and b.at == int(A.windup) + 1 and not b.band.is_empty() and (_bands.is_empty() or _bands[-1].at != w.tick):
		_bands.append({"y0": b.band[0], "y1": b.band[1], "at": w.tick, "dir": b.side})
		if _bands.size() > 3:
			_bands.pop_front()
	_draw_bands(c, w)
	_draw_inked(c, w, e)
	_draw_marks(c, w, b, A)
	if b.phase == 3 and b.transition < 84:
		_draw_broken(c, 150 - b.transition - 66)
	WorldView._ellipse(c, e.x, 101, 44, 4, Color(0.01, 0.01, 0.04, 0.5))
	for q in b.reads:
		if q.got:
			continue
		var beat := 0.5 + 0.5 * sin(w.tick * 0.16 + q.n)
		WorldView._ellipse(c, q.x, q.y + 6, 8, 3, Color(VOICE, 0.22), Color(VOICE, 0.5 + 0.3 * beat))
		_cell(c, 7 + (w.tick / 12 + int(q.n)) % 2, q.x, q.y - 1 - roundi(beat * 2))


## Dove ha raschiato la pelle resta più chiara, a graffi.
static func _draw_bands(c: CanvasItem, w: World) -> void:
	for i in _bands.size():
		var q: Dictionary = _bands[i]
		var k := clampf((w.tick - int(q.at)) / 56.0, 0, 1)
		var a := 0.13 if i == _bands.size() - 1 else 0.06
		var wd: float = (w.ax1 - w.ax0) * k
		var x: float = w.ax0 if q.dir > 0 else w.ax1 - wd
		c.draw_rect(Rect2(x, q.y0, wd, q.y1 - q.y0), Color(PAPER, a))
		for j in 9:
			var y := roundi(q.y0 + 3 + j * 7 + (j * 5) % 3)
			c.draw_rect(Rect2(x, y, wd, 1), Color(PAPER, a * 0.7))
		if k < 1:
			c.draw_rect(Rect2(x + (wd - 2 if q.dir > 0 else 0.0), q.y0, 2, q.y1 - q.y0), Color(PINK, 0.8))


## Le note d'oro che la canzone lascia dove passa il varco.
static func _draw_inked(c: CanvasItem, w: World, e: Enemy) -> void:
	if e == null:
		return
	for q in e.boss.inked:
		var now: bool = q.verse == (e.boss.verse - (0 if e.boss.attack == "canzone" else 1) + 4) % 4
		var k := clampf((w.tick - int(q.t)) / 10.0, 0, 1)
		_cell(c, 9, q.x, q.y + 2, Color(1, 1, 1, (0.85 if now else 0.3) * k))


## I segni dell'ultimo attacco: sbiaditi, non fanno male. Appena caduto, l'inchiostro è ancora fresco.
static func _draw_marks(c: CanvasItem, w: World, b: BossState, A: Dictionary) -> void:
	var own: bool = not A.is_empty() and A.verb != "rewrite"
	var lanes := {}
	for s in b.strokes:
		if not s.get("done", false):
			continue
		var age: int = b.at - int(s.at) - int(s.warn) if own else 99
		match s.kind:
			"blot":
				var k := clampf(1.0 - age / 24.0, 0, 1)
				var gold: bool = s.get("gold", false)
				_cell(c, 2 + int(s.n) % 2, s.x, s.y, Color(1, 0.8, 0.45, 0.8) if gold else Color(1, 1, 1, 0.8))
				if k > 0:
					_cell(c, 4 if gold else int(s.n) % 2, s.x, s.y, Color(1, 1, 1, k))
			"word":
				if not lanes.has(s.row):
					lanes[s.row] = true
					for i in 4:
						_word(c, w, 6 + (int(s.row) + i) % 6, 78 + i * 122 + (int(s.row) % 3) * 9 - 9, s.y, [], Color(1, 1, 1, 0.6))
			"leaf":
				if s.get("lap", 0) > 0:
					continue
				var y0: float = s.y - s.hh
				c.draw_rect(Rect2(s.x - 14, y0, 27, s.hh * 2), Color(PAPER, 0.045))
				# L'orlo del varco resta segnato: è la strada da ricordare.
				c.draw_rect(Rect2(s.x - 14, y0 if s.y > s.gap else y0 + s.hh * 2 - 1, 27, 1), Color(PAPER, 0.34))
				if age < 14:
					c.draw_rect(Rect2(s.x - 14, y0, 28, s.hh * 2), Color(PAPER, 0.3 * (1 - age / 14.0)))


## I pezzi del raschietto: cadono e restano lì.
static func _draw_broken(c: CanvasItem, t: float) -> void:
	for i in 2:
		var k := clampf(t / 22.0, 0, 1)
		var at: Vector2 = Vector2(240, 56).lerp(BROKEN[i], k) - Vector2(0, sin(k * PI) * 18)
		if k >= 1:
			WorldView._ellipse(c, at.x, at.y + 4, 14, 3, Color(0.01, 0.01, 0.04, 0.35))
		# Cadendo si coricano: a terra sono scuri e distesi, non un ostacolo.
		_scraper(c, 2 + i, at, 1, (PI / 2 if i == 0 else 0.0) * roundf(k * 2) / 2, Color.WHITE.lerp(Color(0.62, 0.6, 0.66), k))


## Dopo la morte: il foglio scende e si posa, poi la canzone suona e le pergamene attorno si scrivono.
static func _draw_after(v, c: CanvasItem, w: World, after: int) -> void:
	_draw_broken(c, 99)
	var tex := RoomEnv.backdrop(w, "_open")
	if tex != null:
		for i in SHEETS.size():
			var t := after - SONG_AT - i * 48
			if t >= 0:
				var box := Rect2(SHEETS[i] - 13, 4, 27, 17)
				c.draw_texture_rect_region(tex, box, box, Color(1, 1, 1, clampf(t / 30.0, 0, 1)))
	WorldView._ellipse(c, 240, 101, 44, 5, Color(0.01, 0.01, 0.04, 0.5))
	v._blit(c, BossView._frame(ID, "death", after * 1000.0 / 60.0, false), 240, 94 + FOOT, 1, 1, 1)
	var n := _note(after)
	if n >= 0:
		var at := _note_at(n)
		c.draw_rect(Rect2(roundi(at.x) - 2, roundi(at.y) - 1, 5, 3), Color("#fffbe0"))
		_cell(c, 9, at.x, at.y - 8 - (after - SONG_AT) % NOTE_GAP * 0.6, Color(1, 1, 1, 1 - (after - SONG_AT) % NOTE_GAP / float(NOTE_GAP)))


## Quale delle 32 note suona adesso (-1: nessuna), e dov'è scritta sul foglio posato.
static func _note(after: int) -> int:
	var k := (after - SONG_AT) / NOTE_GAP
	return k if after >= SONG_AT and k < 32 else -1


static func _note_at(n: int) -> Vector2:
	var deg: int = Palinsesto.SONG[n / 8][n % 8]
	return Vector2(240 - 30 + (n % 8) * 8.5, 100 - 60 + (7 + 18 * (n / 8) + 13 - deg * 1.5) * 0.76)


# ─── Pericoli ───────────────────────────────────────────────────────────

## Le righe di un rettangolo dentro la fascia: [y0, y1], vuoto se è tutto fuori.
static func _span(h: Dictionary) -> Array:
	var y0: float = h.y - h.hh
	var y1: float = h.y + h.hh
	if h.has("clip"):
		y0 = maxf(y0, h.clip[0])
		y1 = minf(y1, h.clip[1])
	return [y0, y1] if y1 > y0 else []


static func draw_hazard(v, c: CanvasItem, w: World, h: Dictionary) -> bool:
	if not h.get("ink", false):
		return false
	var k := clampf(float(h.t) / h.warn, 0, 1)
	var up: bool = h.t < h.warn
	match h.kind:
		"leaf":
			var s := _span(h)
			if s.is_empty():
				return true
			var box := Rect2(h.x - 14, s[0], 28, s[1] - s[0])
			var above: bool = h.src.y < h.src.gap
			var lip: float = s[1] - 1 if above else s[0]
			if up:
				c.draw_rect(box, Color(PINK, 0.05 + 0.24 * k))
				if not h.has("clip") or absf(lip - (h.y + (h.hh - 1 if above else -h.hh))) < 1.5:
					c.draw_rect(Rect2(h.x - 14, lip, 28, 1), Color(PINK, 0.4 + 0.6 * k))
			else:
				# La pagina passa: una costa di carta, scritta, con il suo bordo in ombra.
				c.draw_rect(box, Color(PAPER, 0.92))
				var y := floorf(s[0] / 7.0) * 7.0 + 7.0
				while y < s[1] - 2:
					c.draw_rect(Rect2(h.x - 11 + (int(y) * 3) % 5, y, 17 + (int(y) * 7) % 6, 2), Color(0.08, 0.1, 0.2, 0.75))
					y += 7
				c.draw_rect(Rect2(h.x - 14 if h.src.dir > 0 else h.x + 11, s[0], 3, box.size.y), Color(0.35, 0.26, 0.2, 0.8))
		"word":
			var s := _span(h)
			if s.is_empty():
				return true
			c.draw_rect(Rect2(w.ax0, s[0], w.ax1 - w.ax0, s[1] - s[0]), Color(PINK, 0.03 + 0.11 * k if up else 0.06))
			var wd: float = (w.ax1 - w.ax0) * k
			if h.y + 11 <= s[1]:
				c.draw_rect(Rect2(w.ax0 if h.vx > 0 else w.ax1 - wd, h.y + 10, wd, 1), Color(PINK, 0.35 + 0.6 * k if up else 0.4))
			if not up:
				_word(c, w, int(h.src.row) % 6, h.x, h.y, h.get("clip", []))
		"blot":
			var clip: Array = h.get("clip", [0.0, 270.0])
			var gold: bool = h.get("gold", false)
			if not up:
				_cell_clip(c, 4 if gold else int(h.src.n) % 2, h.x, h.y, clip)
				return true
			if h.y - h.r >= clip[0] and h.y + h.r <= clip[1]:
				v._disc(c, h.x, h.y, h.r, Color(PINK, 0.08 + 0.22 * k))
				v._ring(c, h.x, h.y, h.r, Color(GOLD if gold else PINK, 0.4 + 0.6 * k))
			else:
				for j in range(-int(h.r), int(h.r) + 1):
					if h.y + j >= clip[0] and h.y + j < clip[1]:
						var half := sqrt(maxf(0.0, h.r * h.r - j * j))
						c.draw_rect(Rect2(roundi(h.x - half), roundi(h.y) + j, roundi(half * 2), 1), Color(PINK, 0.08 + 0.26 * k))
			var drop := (1 - k) * 90
			if drop < 60 and not h.has("clip"):
				_cell(c, 6 if gold else 5, h.x, h.y - drop - 4)
		"blade":
			if up:
				var y0: float = h.y - h.hh
				c.draw_rect(Rect2(w.ax0, y0, w.ax1 - w.ax0, h.hh * 2), Color(PINK, 0.05 + 0.1 * k))
				var wd: float = (w.ax1 - w.ax0) * k
				c.draw_rect(Rect2(w.ax0 if h.vx > 0 else w.ax1 - wd, y0, wd, h.hh * 2), Color(PINK, 0.12 + 0.06 * k))
				for y in [y0, y0 + h.hh * 2 - 1]:
					c.draw_rect(Rect2(w.ax0, y, w.ax1 - w.ax0, 1), Color(PINK, 0.4 + 0.6 * k))
	return true


## Il varco della canzone: si illumina la strada della prossima fila, e la soglia di quelle già in volo.
static func draw_telegraph(c: CanvasItem, w: World, e: Enemy) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or b.song.is_empty() or b.transition > 0:
		return true
	var p := w.player
	var lit := false
	for r in b.song:
		var wait: int = int(r.at) - b.at
		if wait <= 0 and r.prs.is_empty():
			continue
		if not lit and r.y < p.y + 4:
			# La prossima che arriva a te: una colonna di luce, dal foglio al fondo.
			lit = true
			var k := clampf(1.0 - wait / 60.0, 0.45, 1)
			c.draw_rect(Rect2(r.x - 24, maxf(r.y, Palinsesto.SONG_Y + 4), 48, w.ay1 - maxf(r.y, Palinsesto.SONG_Y + 4)), Color(LIGHT, 0.11 * k))
			for s in [-24, 23]:
				c.draw_rect(Rect2(r.x + s, maxf(r.y, Palinsesto.SONG_Y + 4), 1, w.ay1 - maxf(r.y, Palinsesto.SONG_Y + 4)), Color(LIGHT, 0.32 * k))
		if wait <= 0:
			c.draw_rect(Rect2(r.x - 24, r.y - 1, 48, 3), Color(LIGHT, 0.4))
		elif wait < 26:
			# La fila si forma lungo il bordo del foglio prima di scendere.
			var x := w.ax0 + 9.0
			while x < w.ax1:
				if absf(x - r.x) >= 27:
					c.draw_rect(Rect2(roundi(x) - 1, Palinsesto.SONG_Y - 1, 3, 3), Color(PINK, 1 - wait / 26.0))
				x += 18
	return true


static func draw_bullet(c: CanvasItem, pr: Projectile, x: int, y: int) -> bool:
	if pr.look != "canto_oro":
		return false
	_cell(c, 10, x, y)
	return true


# ─── Raschietto in volo ─────────────────────────────────────────────────

static func draw_front(c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if not here(w) or e == null or e.dead:
		return
	var b: BossState = e.boss
	var want := REST + Vector2(sin(w.tick * 0.05) * 2, sin(w.tick * 0.08) * 3)
	var dir := -1
	var cell := 0
	var snap := false
	if b.phase == 2 and b.transition > 0:
		var t := 120 - b.transition
		if t < 20:
			_tool = STUCK
			return
		if t < 44:
			want = STUCK.lerp(Vector2(262, 22), (t - 20) / 24.0) + Vector2(sin((t - 20) / 24.0 * PI) * 24, 0)
			snap = true
		elif t < 102:
			# Gli passa addosso, dall'alto in basso.
			var k := (t - 44) / 58.0
			want = Vector2(250 + sin(k * TAU * 3) * 26, lerpf(22, 88, k))
			cell = (t / 4) % 2
			snap = true
	elif b.phase == 3:
		var t := 150 - b.transition
		if b.transition <= 0 or t >= 66:
			return
		want = REST.lerp(Vector2(256, 56), smoothstep(0, 24, t)) + (Vector2(sin(t * 2.1) * 2, cos(t * 1.7)) if t > 28 else Vector2.ZERO)
		cell = (t / 3) % 2 if t > 28 else 0
		snap = true
	elif b.phase != 2:
		return
	else:
		var A := _attack(b)
		if not A.is_empty() and A.verb == "rewrite" and not b.band.is_empty() and b.at <= int(A.windup) + int(A.cross):
			dir = b.side
			var mid: float = (b.band[0] + b.band[1]) / 2
			var x0: float = w.ax0 if dir > 0 else w.ax1
			if b.at < int(A.windup):
				want = Vector2(x0, mid)
			else:
				var k := (b.at - int(A.windup)) / float(A.cross)
				want = Vector2(lerpf(x0, w.ax1 if dir > 0 else w.ax0, k) - dir * 20, mid + sin(k * TAU * 4) * 9)
				cell = (b.at / 4) % 2
				snap = true
	# Fuori dalle strade decise qui sopra ci arriva scivolando.
	if snap or _tool_tick < 0:
		_tool = want
	elif w.tick != _tool_tick:
		_tool = _tool.lerp(want, 0.14)
	_tool_tick = w.tick
	_scraper(c, cell, _tool, dir)


## Una Voce raschiata: tre graffi chiari sopra la testa, che svaniscono. True se è sbiadita (niente segno di pausa).
static func draw_faded(c: CanvasItem, w: World, voice: Voice, x: float, y: float) -> bool:
	if w.tick >= voice.faded:
		return false
	_cell(c, 11, x, y, Color(1, 1, 1, clampf((voice.faded - w.tick) / 20.0, 0, 1)))
	return true


## Lo disegna draw_ground, così resti davanti al foglio posato.
static func draw_death(w: World) -> bool:
	return here(w)


# ─── Suoni ──────────────────────────────────────────────────────────────

## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w) or _said == w.tick:
		return []
	var out := []
	var after := _after(w)
	if after >= SONG_AT and (after - SONG_AT) % NOTE_GAP == 0 and _note(after) >= 0:
		# La canzone, una volta sola, dall'inizio alla fine; a ogni riga entra la nota grave.
		var n := _note(after)
		var f: float = FREQ[Palinsesto.SONG[n / 8][n % 8] - 1]
		out.append([f * 2, 1.0, "triangle", 0.15])
		out.append([f, 1.3, "sine", 0.12])
		if n % 4 == 0:
			out.append([[110.0, 130.81, 146.83, 164.81, 174.61, 130.81, 146.83, 110.0][n / 4], 2.0, "sine", 0.14])
	elif after == 110:
		out.append([110.0, 0.4, "triangle", 0.12])
	for ev in w.events:
		match ev.type:
			"hazardHit":
				if ev.kind == "leaf" and out.size() < 2:
					out.append([240.0 + ev.x * 0.5, 0.06, "sawtooth", 0.035])
				elif ev.kind == "word" and out.size() < 2:
					out.append([98.0, 0.3, "sawtooth", 0.06])
				elif ev.kind == "blot":
					out.append([146.83, 0.1, "sine", 0.12])
			"scrapeWarn":
				out.append([880.0, 0.4, "sine", 0.06])
			"scrape":
				out.append([311.13, 0.9, "sawtooth", 0.07])
				out.append([1244.5, 0.8, "sawtooth", 0.02])
			"resurface":
				out.append([164.81, 0.7, "sine", 0.14])
			"noteRead":
				out.append([[440.0, 523.25, 659.26, 880.0][clampi(int(ev.n) - 1, 0, 3)], 0.5, "sine", 0.16])
			"bossRead":
				for f in [220.0, 329.63, 440.0, 523.25]:
					out.append([f, 1.4, "sine", 0.09])
			"voiceFaded":
				out.append([207.65, 0.25, "sine", 0.12])
			"songNote":
				out.append([FREQ[int(ev.n) - 1], 0.8, "triangle", 0.18])
				out.append([FREQ[int(ev.n) - 1] * 2, 0.5, "sine", 0.06])
	if not out.is_empty():
		_said = w.tick
	return out


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var warm := Color(1, 0.78, 0.45)
	for x in [96, 384]:
		v._glow(c, v._glow_warm, x - 60, -30, Color(warm, 0.42))
	var after := _after(w)
	v._glow(c, v._glow_warm, 180, -4, Color(warm, 0.3 if after < 0 else 0.1))
	var e := boss(w)
	if after < 0 and e != null:
		var b: BossState = e.boss
		if b.phase == 3:
			var k := clampf(1.0 - (b.transition - 20) / 60.0, 0, 1)
			v._glow(c, v._glow_warm, 180, 0, Color(1, 0.8, 0.36, (0.5 if b.attack == "canzone" else 0.3) * k))
		for q in b.reads:
			if not q.got:
				v._glow(c, v._glow40, q.x - 20, q.y - 20, Color(0.3, 0.7, 1, 0.55))
	elif after >= 0:
		v._glow(c, v._glow_warm, 180, 10, Color(1, 0.8, 0.4, 0.1))
		var n := _note(after)
		if n >= 0:
			var at := _note_at(n)
			v._glow(c, v._glow40, at.x - 20, at.y - 20, Color(1, 0.86, 0.5, 0.4))
		for i in SHEETS.size():
			var k := clampf((after - SONG_AT - i * 48) / 30.0, 0, 1)
			if k > 0:
				v._glow(c, v._glow40, SHEETS[i] - 20, -8, Color(1, 0.86, 0.55, 0.4 * k))
