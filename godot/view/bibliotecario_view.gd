class_name BibliotecarioView
## La sala di lettura grande (docs/plan/boss-redesign.md §14): pose del Gran Bibliotecario, lampade verdi, cassetti con le voci,
## il libro della Confisca, la lampada che fruga con le ombre dei banchi, le righe di parole e la sua morte.
## Chiamata da boss_view.gd, biblioteca_env.gd, world_view.gd e fx.gd; arte da art/aseprite/bibliotecario.lua e
## bibliotecario_room.lua. Solo disegno: legge la simulazione e non la tocca.

const ROOM := "boss_bibliotecario"
const ID := "bibliotecario"
const PINK := Color(1, 0.35, 0.48)
const VOICE := Color("#6fd6ff")
const LIGHT := Color("#d2f4ff")
const LAMP := Color(1, 0.86, 0.5)
const GREEN := Color(0.62, 1, 0.72)
## Quanto spazio c'è sotto i piedi nel foglio.
const FOOT := 6.0
## I cassetti nel fondale: dodici per fila, centro della colonna i a 81 + 28.9·i.
const DRAWER := Vector2(28, 20)
## Quelli con una voce dentro, da sinistra a destra: [colonna, fila]. I primi cinque di FIRST si accendono al cambio 1.
const FULL := [[0, 1], [1, 0], [2, 1], [3, 0], [4, 1], [5, 0], [6, 1], [7, 0], [8, 1], [9, 0], [10, 1], [11, 0]]
const FIRST := [1, 4, 6, 9, 11]
## Cambio 1 (tick): quando chiude la mano, e il volo dell'ultima lampada.
const SHUT := [10, 30, 50]
const FLY := 62
const LAND := 110
## Cambio 2: al centro posa la lampada, abbassa il dito, poi i cassetti si aprono uno ogni 6 tick.
const SPEAK := 90
const OPENING := 102
const OPEN_GAP := 6
## Morte (tick): il dito, il registro chiuso, gli ultimi passi, la toga.
const STEPS := 72
const STOP := 118
const END := 170
const REST := Vector2(176, 146)

static var _end := {}
static var _said := -1
## Il banco che ha dato la lampada (-1 non ancora deciso).
static var _mine := -1


static func reset() -> void:
	_end = {}
	_said = -1
	_mine = -1


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and RoomEnv.template(w) == ROOM


static func boss(w: World) -> Enemy:
	return w.boss if w.boss != null and w.boss.boss != null and w.boss.boss.id == ID else null


## Tick dall'inizio del cambio verso la fase `phase`, -1 se non è in corso.
static func _changing(b: BossState, phase: int) -> int:
	return int(b.def().phases[phase - 1].transition) - b.transition if b.transition > 0 and b.phase == phase else -1


## Tick dalla sua morte (9999 rientrando nella stanza), -1 se è vivo.
static func _after(w: World) -> int:
	var e := boss(w)
	if e != null and not e.dead:
		return -1
	if _end.is_empty():
		return 9999 if w.cleared else -1
	return w.tick - int(_end.t0)


## Dopo il gesto resta zitta anche la musica, finché la toga non è a terra.
static func hushed(w: World) -> bool:
	return here(w) and _after(w) >= 0 and _after(w) < END


## Quanto è buia la sala, 0–1.
static func dark(w: World) -> float:
	var after := _after(w)
	if after >= 0:
		return 0.35 * (1.0 - clampf((after - STOP) / 50.0, 0, 1))
	var e := boss(w)
	if e == null:
		return 0.0
	var b: BossState = e.boss
	var t2 := _changing(b, 2)
	if t2 >= 0:
		var k := 0.0
		for q in SHUT + [FLY]:
			k += clampf((t2 - q) / 8.0, 0, 1) / 4.0
		return k
	if b.phase == 2:
		return 1.0
	if b.phase == 3:
		var t3 := _changing(b, 3)
		return 1.0 - 0.65 * clampf((t3 - OPENING) / 60.0, 0, 1) if t3 >= 0 else 0.35
	return 0.0


# ─── Posa ───────────────────────────────────────────────────────────────

static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var now := w.tick * 1000.0 / 60.0
	var t2 := _changing(b, 2)
	if t2 >= 0:
		return ["trans1", t2 * 1000.0 / 60.0, false]
	var t3 := _changing(b, 3)
	if t3 >= 0:
		return ["trans2", (t3 - SPEAK) * 1000.0 / 60.0, false] if t3 >= SPEAK else [_walk("f2", b) if b.act == 1 else "f2_idle", now, true]
	var f := "f%d" % b.form
	if b.mute > 0:
		return ["%s_muto" % f, now, true]
	if b.spent > 0:
		return ["%s_spent" % f, now, true]
	if b.attack != "":
		var A: Dictionary = b.def().attacks[b.attack]
		var wind := int(A.windup)
		var up := b.at <= wind
		var ms := b.at * 1000.0 / 60.0
		var late := (b.at - wind) * 1000.0 / 60.0
		match A.verb:
			"shush":
				return ["%s_cast_zitto" % f, ms, false] if up else ["%s_act_zitto" % f, late, false]
			"recall_cards":
				if up:
					return ["%s_cast_registro" % f, ms, false]
				# Un lancio per fila di schede.
				return ["%s_act_registro" % f, ((b.at - wind - 1) % int(A.gap)) * 1000.0 / 60.0, false]
			"drawers":
				return ["f1_cast_indica", ms, false] if up else ["f1_act_indica", late, true]
			"seize":
				return ["f2_cast_mano", ms, false] if up else ["f2_act_mano", late, false]
			"patrol":
				if not b.lamp.is_empty():
					return ["f2_ronda_%s" % _dir(b.lamp.ang), now, true]
			"shout":
				return ["f3_cast_grido", ms, false] if up else ["f3_act_grido", now, true]
			"outcry":
				return ["f3_cast_insieme", ms, false] if up else ["f3_act_insieme", now, true]
	if b.act == 1:
		return [_walk(f, b), now, true]
	return ["%s_idle" % f, now, true]


static func _dir(a: float) -> String:
	return "e" if absf(cos(a)) >= absf(sin(a)) else ("s" if sin(a) > 0 else "n")


static func _walk(f: String, b: BossState) -> String:
	return "%s_passo_%s" % [f, _dir(atan2(b.head[1], b.head[0]))]


static func face(w: World, e: Enemy) -> int:
	var b: BossState = e.boss
	if b.transition > 0 and b.phase == 2:
		return 1
	if not b.lamp.is_empty():
		return -1 if _dir(b.lamp.ang) == "e" and cos(b.lamp.ang) < 0 else 1
	if b.attack != "" and b.def().attacks[b.attack].verb in ["recall_cards", "seize"]:
		var x := cos(b.angle) if b.def().attacks[b.attack].verb == "recall_cards" else _voice_at(w, b).x - e.x
		return -1 if x < 0 else 1
	if b.act == 1 and _walk("", b).ends_with("e"):
		return -1 if b.head[0] < 0 else 1
	return 1


static func _voice_at(w: World, b: BossState) -> Vector2:
	if b.pick >= 0 and b.pick < w.voices.size():
		return Vector2(w.voices[b.pick].x, w.voices[b.pick].y - 8)
	return Vector2(w.player.x, w.player.y - 8)


## Dove tiene la lampada (centro del paralume), per la luce.
static func lantern(w: World, e: Enemy) -> Vector2:
	var b: BossState = e.boss
	var at := Vector2(e.x, e.y + e.def.radius)
	if b.phase == 3 and _changing(b, 3) < 0:
		return at + Vector2(-20, -14)
	if not b.lamp.is_empty():
		match _dir(b.lamp.ang):
			"e":
				return at + Vector2(25 * face(w, e), -66)
			"s":
				return at + Vector2(-14, -56)
		return at + Vector2(-16, -77)
	if b.act == 1 and b.attack == "" and b.mute <= 0:
		match _dir(atan2(b.head[1], b.head[0])):
			"e":
				return at + Vector2(18 * face(w, e), -56)
			"n":
				return at + Vector2(-18, -58)
	return at + Vector2(-20 * face(w, e), -54)


# ─── Lampade e cassetti ─────────────────────────────────────────────────

static func _desks() -> Array:
	return GameData.BOSSES[ID].hall.desks


## Il banco più vicino a lui all'inizio del cambio: la sua è l'ultima lampada, quella che gli viene in mano.
static func _giver(w: World) -> int:
	if _mine < 0:
		var e := boss(w)
		var at := Vector2(e.x, e.y) if e != null else Vector2(240, 146)
		_mine = 0
		for i in 4:
			if at.distance_to(Vector2(_desks()[i][0], _desks()[i][1])) < at.distance_to(Vector2(_desks()[_mine][0], _desks()[_mine][1])) - 0.5:
				_mine = i
	return _mine


## 0 accesa, 1 spenta, 2 senza lampada.
static func lamp_state(w: World, i: int) -> int:
	var after := _after(w)
	var e := boss(w)
	var d: Array = _desks()[i]
	if after < 0 and (e == null or e.boss.phase == 1):
		return 1 if w.is_silenced(d[0] + 14, d[1]) else 0
	if i == _giver(w):
		return 0 if after < 0 and _changing(e.boss, 2) >= 0 and _changing(e.boss, 2) < FLY else 2
	var turn := posmod(i - _giver(w), 4) - 1
	if after >= 0:
		return 0 if after >= STOP + 8 + turn * 14 else 1
	return 0 if _changing(e.boss, 2) >= 0 and _changing(e.boss, 2) < SHUT[turn] + 6 else 1


## Gli ostacoli della sala: i suoi banchi al posto di quelli comuni; la parete dei cassetti è nel fondale.
static func draw_prop(c: CanvasItem, w: World, ob: Dictionary) -> bool:
	if not here(w) or not ob.has("prop"):
		return false
	var tex := BossView._load("bibliotecario_desk.png")
	if tex == null or not ob.has("lead") or ob.has("low"):
		return true
	var x: float = ob.lead.x
	var y: float = ob.lead.y
	for i in 4:
		if absf(_desks()[i][0] - x) < 2 and absf(_desks()[i][1] - y) < 2:
			WorldView._ellipse(c, x, y + 8, 22, 4, Color(0.02, 0.02, 0.05, 0.45))
			c.draw_texture_rect_region(tex, Rect2(roundi(x) - 21, roundi(y) - 28, 42, 44), Rect2(lamp_state(w, i) * 42, 0, 42, 44))
	return true


static func _drawer_box(col: int, row: int) -> Rect2:
	return Rect2(floorf(81 + col * 28.9 + 0.5) - 14, 7 + row * 19, DRAWER.x, DRAWER.y if row == 0 else 19.0)


static func _drawer(c: CanvasItem, w: World, col: int, row: int, layer: String, a := 1.0, off := Vector2.ZERO, tint := Color.WHITE) -> void:
	var tex := RoomEnv.backdrop(w, layer)
	if tex != null and a > 0:
		var box := _drawer_box(col, row)
		c.draw_texture_rect_region(tex, Rect2(box.position + off, box.size), box, Color(tint, a))


## Tick dell'apertura del cassetto pieno i-esimo durante (o dopo) il cambio 2: <0 ancora chiuso.
static func _open_for(w: World, i: int) -> int:
	var e := boss(w)
	if e == null or e.boss.phase < 3:
		return -1
	var t3 := _changing(e.boss, 3)
	return 999 if t3 < 0 else t3 - OPENING - i * OPEN_GAP


static func _draw_drawers(c: CanvasItem, w: World) -> void:
	var after := _after(w)
	var e := boss(w)
	var gone := clampf((after - 40) / 60.0, 0, 1) if after >= 0 else 0.0
	if e != null and gone < 1:
		var b: BossState = e.boss
		var t2 := _changing(b, 2)
		for i in FULL.size():
			var open := _open_for(w, i)
			if after >= 0:
				open = 999
			if open >= 0:
				# Uno scatto in fuori, poi resta aperto e la luce respira.
				_drawer(c, w, FULL[i][0], FULL[i][1], "_open", (1.0 - gone) * clampf(open / 5.0, 0, 1), Vector2(0, 1 if open < 4 else 0))
			elif b.phase >= 2 and (FIRST.has(i) or b.phase == 3):
				var a := 1.0
				if t2 >= 0:
					a = clampf((t2 - 20 - FIRST.find(i) * 16) / 12.0, 0, 1)
				elif not FIRST.has(i):
					a = clampf(_changing(b, 3) / 60.0, 0, 1)
				_drawer(c, w, FULL[i][0], FULL[i][1], "_lit", a * (0.78 + 0.22 * sin(w.tick * 0.05 + i * 1.7)))
	# Catalogo: i cassetti scelti tremano, poi si aprono (dentro ci sono solo tarli: niente azzurro).
	if after < 0 and e != null and e.boss.phase == 1 and not e.boss.opened.is_empty():
		var b: BossState = e.boss
		var A: Dictionary = b.def().attacks.catalogo
		var going: bool = b.attack == "catalogo"
		if not going and b.spent <= 0:
			return
		for x in b.opened:
			var col := clampi(roundi((float(x) - 81) / 28.9), 0, 11)
			if going and b.at <= int(A.windup):
				var k := b.at / float(A.windup)
				_drawer(c, w, col, 1, "", 1.0, Vector2(((w.tick >> 1) % 2 * 2 - 1) * (1 if k > 0.3 else 0), 0))
				c.draw_rect(_drawer_box(col, 1).grow(-1), Color(PINK, 0.25 + 0.6 * k), false, 1.0)
			else:
				_drawer(c, w, col, 1, "_open", clampf(b.spent / 12.0, 0, 1) if not going else 1.0, Vector2.ZERO, Color(0.55, 0.34, 0.26))


# ─── A terra ────────────────────────────────────────────────────────────

static func draw_ground(v, c: CanvasItem, w: World) -> void:
	_draw_drawers(c, w)
	var d := dark(w)
	if d > 0:
		c.draw_rect(Rect2(-20, 46, 520, 260), Color(0.012, 0.014, 0.04, 0.5 * d))
		c.draw_rect(Rect2(-20, -20, 520, 66), Color(0.012, 0.014, 0.04, 0.3 * d))
	var after := _after(w)
	if after >= 9999 or after > END and BossView._death.is_empty():
		_draw_lamp(c, REST + Vector2(-22, 13))
		v._blit(c, BossView._frame(ID, "death", 17 * 157.0 + 50, false), REST.x, REST.y + 13 + FOOT, 1, 1, 1)
		return
	var e := boss(w)
	if e == null or after >= 0:
		return
	var b: BossState = e.boss
	var feet := Vector2(e.x, e.y + e.def.radius)
	WorldView._ellipse(c, feet.x, feet.y, 16, 4, Color(0.01, 0.01, 0.04, 0.5))
	for q in b.rows:
		_draw_row(c, w, q)
	if not b.lamp.is_empty():
		_draw_beam(c, w, e, b)
	if b.phase == 3 and (_changing(b, 3) < 0 or _changing(b, 3) >= SPEAK + 54):
		_draw_lamp(c, feet + Vector2(-20, 0))


static func _draw_lamp(c: CanvasItem, foot: Vector2) -> void:
	var tex := BossView._load("bibliotecario_lamp.png")
	if tex != null:
		c.draw_texture(tex, Vector2(roundi(foot.x) - 12, roundi(foot.y) - 28))


## Una riga di parole: i due spazi a terra prima che parta, poi un'ombra che cammina con lei e dice dove passare.
static func _draw_row(c: CanvasItem, w: World, q: Dictionary) -> void:
	var top: float = w.ay0 + 28
	var wide: float = q.gap - 4
	if w.tick < int(q.at):
		var k := 1.0 - (int(q.at) - w.tick) / maxf(1, int(q.at) - int(q.t0))
		for x in q.gaps:
			for j in 34:
				c.draw_rect(Rect2(x - wide / 2, top + j * 6, wide, 6), Color(LIGHT, (0.05 + 0.19 * k) * (1.0 - j / 36.0)))
			for side in [-1, 1]:
				c.draw_rect(Rect2(x + side * wide / 2 - 0.5, top, 1, 205 * k), Color(LIGHT, 0.25 + 0.5 * k))
		# Le parole si addensano sotto i cassetti.
		var x: float = w.ax0 + 14
		while x < w.ax1 - 8:
			if q.gaps.all(func(o): return absf(x - o) >= q.gap / 2 + 3):
				_word(c, x, top + sin(x + w.tick * 0.5), int(x), Color(1, 1, 1, k * 0.7))
			x += q.spacing
		return
	for i in 2:
		var y: float = top + (w.tick - int(q.at) - i * int(q.echo)) * float(q.speed) / 60.0
		if y < top - 30 or y > w.ay1:
			continue
		for x in q.gaps:
			# Chiaro all'altezza delle parole, svanisce davanti e dietro.
			for j in range(-6, 14):
				var yy := roundf(y) + j * 3
				if yy >= top and yy < w.ay1 - 3:
					c.draw_rect(Rect2(x - wide / 2, yy, wide, 3), Color(LIGHT, 0.26 * (1.0 + j / 7.0 if j < 0 else 1.0 - j / 14.0)))


static func _word(c: CanvasItem, x: float, y: float, k: int, mod := Color.WHITE) -> void:
	var tex := BossView._load("bibliotecario_fx.png")
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(x) - 8, roundi(y) - 6, 16, 12), Rect2((k / 20) % 6 * 16, 0, 16, 12), mod)


## Contorno di un settore con le ombre dei banchi, da `a0` ad `a1`.
static func _fan(w: World, def: Dictionary, at: Vector2, a0: float, a1: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, i / float(n))
		var d := Vector2.from_angle(a)
		var m := Bibliotecario.ray(def, at.x, at.y, d.x, d.y)
		if d.x != 0:
			m = minf(m, ((w.ax1 if d.x > 0 else w.ax0) - at.x) / d.x)
		if d.y != 0:
			m = minf(m, ((w.ay1 if d.y > 0 else w.ay0 + 24) - at.y) / d.y)
		pts.append(at + d * m)
	return pts


static func _fill(c: CanvasItem, at: Vector2, pts: PackedVector2Array, col: Color) -> void:
	for i in pts.size() - 1:
		if absf((pts[i] - at).cross(pts[i + 1] - at)) > 1:
			c.draw_colored_polygon(PackedVector2Array([at, pts[i], pts[i + 1]]), col)


static func _draw_beam(c: CanvasItem, w: World, e: Enemy, b: BossState) -> void:
	var def: Dictionary = b.def()
	var A: Dictionary = def.attacks[b.attack] if b.attack != "" else def.attacks.ronda
	var at := Vector2(e.x, e.y)
	var L: Dictionary = b.lamp
	var side := signf(L.to - L.from)
	var left := _fan(w, def, at, L.ang - side * L.half, L.to + side * L.half, 72)
	if not L.on:
		# Tutto il settore che coprirà; dietro i banchi resta scuro.
		var k := clampf(b.at / float(A.windup), 0, 1)
		_fill(c, at, left, Color(PINK, 0.08 + 0.18 * k))
		c.draw_polyline(left, Color(PINK, 0.25 + 0.6 * k), 1.0)
		var beam := _fan(w, def, at, L.ang - L.half, L.ang + L.half, 6)
		_fill(c, at, beam, Color(LAMP, 0.1 + 0.2 * k))
		return
	_fill(c, at, left, Color(PINK, 0.1))
	c.draw_polyline(left, Color(PINK, 0.35), 1.0)
	var beam := _fan(w, def, at, L.ang - L.half, L.ang + L.half, 8)
	_fill(c, at, beam, Color(LAMP, 0.5))
	c.draw_line(at, beam[0], Color(PINK, 0.95), 1.0)
	c.draw_line(at, beam[-1], Color(PINK, 0.95), 1.0)


# ─── Telegrafi (sopra il pavimento, sotto i personaggi) ──────────────────

static func draw_telegraph(c: CanvasItem, w: World, e: Enemy, ex: float, ey: float) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or b.spent > 0 or b.transition > 0:
		return true
	var A: Dictionary = b.def().attacks[b.attack]
	var k := clampf(b.at / float(A.windup), 0, 1)
	var up := b.at <= int(A.windup)
	match A.verb:
		"recall_cards":
			if up or b.at < int(A.windup) + (int(A.rows) - 1) * int(A.gap):
				for i in int(A.cards):
					var d := Vector2.from_angle(b.angle + float(A.spread) * (i / float(int(A.cards) - 1) - 0.5))
					c.draw_line(Vector2(ex, ey) + d * 18, Vector2(ex, ey) + d * (18 + 46 * k), Color(PINK, 0.25 + 0.5 * k), 1.0)
		"outcry":
			if up:
				WorldView._ring(c, ex, ey, 60 - 44 * k, Color(PINK, 0.3 + 0.6 * k), 1.0)
			var t := b.at - int(A.windup) - 1
			for i in int(A.arms):
				var d := Vector2.from_angle(b.angle + i * TAU / int(A.arms))
				c.draw_line(Vector2(ex, ey) + d * 14, Vector2(ex, ey) + d * (14 + 26 * k), Color(PINK, 0.3 + 0.5 * k), 1.0)
			if t >= 0 and t % int(A.flip) > int(A.flip) - int(A.hole):
				# Il vuoto: la spirale sta per cambiare verso.
				WorldView._ring(c, ex, ey, 16 + (int(A.flip) - t % int(A.flip)) * 1.6, Color(LIGHT, 0.8), 1.0)
	return true


# ─── Il libro ───────────────────────────────────────────────────────────

## Il bersaglio `libro` fra i nemici: un libro chiuso sul banco, che si incrina a ogni colpo. False se non è il suo.
static func draw_book(c: CanvasItem, w: World, k: Enemy) -> bool:
	if k.def.id != Bibliotecario.BOOK_ID:
		return false
	var e := boss(w)
	var tex := BossView._load("bibliotecario_book.png")
	if e == null or tex == null or e.boss.book != k:
		return true
	var b: BossState = e.boss
	var t := w.tick - b.book_at
	if t < 14:
		return true  # Il segno della Voce è ancora in volo (draw_threads).
	var cell := (w.tick / 15) % 2 if b.book_hits == 0 else mini(1 + b.book_hits, 3)
	var x := roundi(k.x - 1)
	var y := roundi(k.y - 3)
	if k.flash > 0:
		x += (w.tick % 2) * 2 - 1
	c.draw_texture_rect_region(tex, Rect2(x - 16, y - 24, 32, 32), Rect2(cell * 32, 0, 32, 32), Color(1.6, 1.6, 1.6) if k.flash > T.flash_ticks - 2 else Color.WHITE)
	# Chi c'è dentro: la nota della tua Voce, o il sigillo.
	var bob := sin(w.tick * 0.09) * 1.5
	var col := Color(Fx.voice_color(b.taken)) if b.taken >= 0 else Color("#ffcf5c")
	_mark(c, x, y - 21 + bob, b.taken >= 0, col)
	# Quanto manca perché si riapra da solo, e quanti colpi servono.
	var hall: Dictionary = b.def().hall
	c.draw_arc(Vector2(k.x, k.y - 8), 15, -PI / 2, -PI / 2 + TAU * (1.0 - t / float(hall.book.hold)), 28, Color(VOICE, 0.55), 1.0)
	for i in int(hall.book.hits) - b.book_hits:
		c.draw_rect(Rect2(x - 5 + i * 4, y + 6, 3, 2), Color("#080a14"))
		c.draw_rect(Rect2(x - 5 + i * 4, y + 6, 2, 1), LIGHT)
	return true


static func _mark(c: CanvasItem, x: float, y: float, note: bool, col: Color) -> void:
	x = roundf(x)
	y = roundf(y)
	if note:
		c.draw_rect(Rect2(x - 3, y - 1, 5, 4), Color("#080a14"))
		c.draw_rect(Rect2(x, y - 7, 3, 9), Color("#080a14"))
		c.draw_rect(Rect2(x - 2, y, 3, 2), col)
		c.draw_rect(Rect2(x + 1, y - 6, 1, 7), col)
		c.draw_rect(Rect2(x + 2, y - 6, 2, 2), col)
	else:
		c.draw_circle(Vector2(x, y - 2), 4.5, Color("#080a14"))
		c.draw_circle(Vector2(x, y - 2), 3.5, col)
		c.draw_rect(Rect2(x - 1, y - 4, 2, 4), Color("#7a5228"))


# ─── Fili di voce (sopra a tutto) ───────────────────────────────────────

static func _thread(c: CanvasItem, w: World, a: Vector2, z: Vector2, from: float, to: float, col: Color, wave := 5.0) -> void:
	var n := maxi(4, int(a.distance_to(z) / 7))
	var side := (z - a).orthogonal().normalized()
	var last := Vector2.INF
	for i in n + 1:
		var k := i / float(n)
		if k < from or k > to:
			last = Vector2.INF
			continue
		var p := a.lerp(z, k) + side * sin(k * 9 - w.tick * 0.25) * wave * sin(k * PI)
		if last != Vector2.INF:
			c.draw_line(last, p, col, 1.0)
		last = p


## Il filo fra la mano e la Voce, il suo volo nel libro, le voci che scendono dai cassetti.
static func draw_threads(c: CanvasItem, w: World) -> void:
	var e := boss(w)
	if not here(w) or e == null or e.dead:
		return
	var b: BossState = e.boss
	var feet := Vector2(e.x, e.y + e.def.radius)
	if b.attack == "confisca" and b.at <= int(b.def().attacks.confisca.windup) and b.book == null:
		var k := clampf(b.at / float(b.def().attacks.confisca.windup), 0, 1)
		var hand := feet + Vector2(30 * face(w, e), -46)
		var at := _voice_at(w, b)
		_thread(c, w, at, hand, 0, k * 1.2, Color(VOICE, 0.4 + 0.6 * k), 5.0 * (1.2 - k))
		WorldView._ring(c, at.x, at.y + 4, 14 - 6 * k, Color(VOICE, 0.4 + 0.6 * k), 1.0)
	if b.book != null and w.tick - b.book_at < 18:
		var k := clampf((w.tick - b.book_at) / 14.0, 0, 1)
		var to := Vector2(b.book.x, b.book.y - 10)
		_thread(c, w, feet + Vector2(16 * face(w, e), -42), to, k - 0.35, k, LIGHT, 8.0)
	var t2 := _changing(b, 2)
	if t2 >= FLY and t2 < LAND:
		# L'ultima lampada si stacca dal banco e gli va in mano, senza fretta.
		var d: Array = _desks()[_giver(w)]
		var k := (t2 - FLY) / float(LAND - FLY)
		k = k * k * (3 - 2 * k)
		_draw_lamp(c, Vector2(d[0] + 14, d[1] + 2).lerp(feet + Vector2(-20, -45), k) + Vector2(0, -sin(k * PI) * 22))
	if b.phase == 3:
		var t3 := _changing(b, 3)
		var mouth := feet + Vector2(0, -52)
		for i in FULL.size():
			var box := _drawer_box(FULL[i][0], FULL[i][1])
			var from := Vector2(box.get_center().x, box.position.y + 6)
			if t3 >= 0:
				var k := _open_for(w, i) / 34.0
				if k > 0:
					_thread(c, w, from, mouth, k - 0.6, k, Color(VOICE, 0.9), 14.0)
			elif b.attack != "" and (w.tick + i * 7) % 84 < 30 and b.spent <= 0:
				# Mentre parla, dai cassetti continuano a scendere.
				var k := ((w.tick + i * 7) % 84) / 24.0
				_thread(c, w, from, mouth, k - 0.4, k, Color(VOICE, 0.45), 14.0)


# ─── Proiettili ─────────────────────────────────────────────────────────

static func draw_bullet(c: CanvasItem, pr: Projectile, x: int, y: int) -> bool:
	var tex := BossView._load("bibliotecario_fx.png")
	if tex == null:
		return false
	match pr.look:
		"parola", "parola2":
			# La riga che ripassa è la stessa, detta più piano.
			_word(c, x, y, int(pr.x), Color.WHITE if pr.look == "parola" else Color(1, 0.84, 0.94, 0.9))
			return true
		"scheda":
			c.draw_line(Vector2(x, y), Vector2(x - pr.vx * 0.05, y - pr.vy * 0.05), Color(PINK, 0.5), 1.0)
			c.draw_texture_rect_region(tex, Rect2(x - 4, y - 4, 8, 8), Rect2(0, 12, 8, 8))
			return true
		"voce":
			c.draw_texture_rect_region(tex, Rect2(x - 4, y - 4, 8, 8), Rect2(8, 12, 8, 8))
			return true
	return false


# ─── Morte ──────────────────────────────────────────────────────────────

static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		_end = {"t0": d.t0, "x": d.x, "y": d.y}
		_said = -1
	var t: int = w.tick - int(_end.t0)
	var from := Vector2(d.x, d.y)
	var to := REST + Vector2(0, 13)
	var k := clampf((t - STEPS) / float(STOP - STEPS), 0, 1)
	var at := from.lerp(to, k)
	var side := -1 if to.x < from.x else 1
	if t < STEPS:
		_draw_lamp(c, from + Vector2(-20, 0))
		v._blit(c, BossView._frame(ID, "death", floorf(t / 6.6) * 157.0 + 50, false), at.x, at.y + FOOT, 1, 1, 1)
	elif t < STOP:
		# Gli ultimi passi, con la sua lampada: lascia libero il centro, dove si aprirà il passaggio.
		_draw_lamp(c, at + Vector2(side * 14, -20))
		v._blit(c, BossView._frame(ID, "death_passo", t * 1000.0 / 60.0, true), at.x, at.y + FOOT, side, 1, 1)
	else:
		_draw_lamp(c, at + Vector2(-22, 0))
		v._blit(c, BossView._frame(ID, "death", minf(17, 11 + floorf((t - STOP) / 7.5)) * 157.0 + 50, false), at.x, at.y + FOOT, 1, 1, 1)
	return true


## Il titolo dell'ultima fase arriva quando si apre il primo cassetto, non prima che abbia abbassato il dito.
static func title_due(w: World) -> bool:
	var e := boss(w) if here(w) else null
	return e != null and not e.dead and _changing(e.boss, 3) == OPENING


# ─── Suoni ──────────────────────────────────────────────────────────────

## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w):
		return []
	var out := []
	if _said == w.tick:
		return out
	var after := _after(w)
	if after >= 0:
		for i in 3:
			if after == STOP + 8 + i * 14:
				# Le lampade che tornano: tre note piane.
				out.append([[329.63, 392.0, 523.25][i], 0.9, "sine", 0.14])
		if not out.is_empty():
			_said = w.tick
		return out
	var e := boss(w)
	if e == null:
		return out
	var t2 := _changing(e.boss, 2)
	if t2 in SHUT:
		out.append([[392.0, 311.13, 246.94][SHUT.find(t2)], 0.35, "triangle", 0.16])
		out.append([98.0, 0.2, "sine", 0.2])
	if t2 == LAND:
		out.append([196.0, 1.2, "sine", 0.2])
	var t3 := _changing(e.boss, 3)
	for i in FULL.size():
		if t3 == OPENING + i * OPEN_GAP:
			# Dodici voci, una dopo l'altra, sempre più in alto.
			out.append([[196.0, 220.0, 261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33, 659.26, 783.99, 880.0][i], 0.6, "triangle", 0.1])
	for ev in w.events:
		match ev.type:
			"shush":
				out.append([1760.0, 0.18, "sine", 0.05])
				out.append([110.0, 0.4, "sine", 0.18])
			"librarianMute":
				out.append([146.83, 0.5, "triangle", 0.2])
				out.append([138.59, 0.7, "sine", 0.16])
			"cardThrow":
				out.append([880.0, 0.05, "sawtooth", 0.04])
				out.append([587.33, 0.08, "triangle", 0.1])
			"seize":
				out.append([523.25, 0.15, "triangle", 0.14])
				out.append([130.81, 0.45, "sine", 0.22])
			"bookHit":
				out.append([329.63 * (1.0 + 0.25 * int(ev.n)), 0.2, "triangle", 0.16])
			"bookOpen":
				out.append([523.25, 0.5, "triangle", 0.14])
				out.append([783.99 if ev.broken else 659.26, 0.7, "sine", 0.14])
			"shoutRow":
				out.append([174.61 if ev.echo else 233.08, 0.35, "sawtooth", 0.05 if ev.echo else 0.08])
				out.append([116.54, 0.4, "triangle", 0.12])
			"outcry":
				out.append([[261.63, 311.13, 369.99][int(ev.i) % 3], 0.5, "sawtooth", 0.07])
	if not out.is_empty():
		_said = w.tick
	return out


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	if not here(w):
		return
	for i in 4:
		if lamp_state(w, i) == 0:
			var d: Array = _desks()[i]
			v._glow(c, v._glow_warm, d[0] + 14 - 60, d[1] - 66, Color(1, 0.8, 0.45, 0.4))
			v._glow(c, v._glow40, d[0] + 14 - 20, d[1] - 38, Color(GREEN, 0.35))
	var after := _after(w)
	var e := boss(w)
	if after >= STOP or e == null or after >= 9999:
		v._glow(c, v._glow_warm, REST.x - 22 - 60, REST.y - 62, Color(1, 0.8, 0.45, 0.4))
		return
	if after >= 0:
		var k := clampf((after - STEPS) / float(STOP - STEPS), 0, 1)
		var at := Vector2(_end.x - 20, _end.y - 14).lerp(REST + Vector2(-22, -1), k)
		v._glow(c, v._glow_warm, at.x - 60, at.y - 46, Color(1, 0.8, 0.45, 0.45))
		return
	var b: BossState = e.boss
	if after < 0 and b.phase >= 2 and not (_changing(b, 2) >= 0 and _changing(b, 2) < LAND):
		var at := lantern(w, e)
		var k := 0.35 if b.spent > 0 and b.attack == "" and b.phase == 2 and b.mute <= 0 and (w.tick / 9) % 3 > 0 else 1.0
		v._glow(c, v._glow_warm, at.x - 60, at.y - 46, Color(1, 0.8, 0.45, 0.55 * k))
		v._glow(c, v._glow40, at.x - 20, at.y - 22, Color(GREEN, 0.5 * k))
	if b.book != null and w.tick - b.book_at >= 14:
		v._glow(c, v._glow40, b.book.x - 20, b.book.y - 28, Color(0.35, 0.75, 1, 0.7 + 0.2 * sin(w.tick * 0.1)))
	if after < 0:
		for i in FULL.size():
			if _open_for(w, i) >= 0:
				var box := _drawer_box(FULL[i][0], FULL[i][1])
				v._glow(c, v._glow40, box.get_center().x - 20, box.position.y - 12, Color(0.3, 0.7, 1, 0.5 + 0.12 * sin(w.tick * 0.07 + i)))
