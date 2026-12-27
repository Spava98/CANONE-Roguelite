class_name TimpanistaView
## La sala delle caldaie (docs/plan/boss-redesign.md §12): forni e canne che pulsano col battito, timpani, metà della stanza che
## trema, onde da terra, caldaie, la pausa e la sua morte. Chiamata da boss_view.gd, canneto_env.gd, world_view.gd e fx.gd;
## arte da art/aseprite/timpanista.lua e timpanista_room.lua. Solo disegno: legge la simulazione e non la tocca.

const ROOM := "boss_timpanista"
const ID := "timpanista"
const PINK := Color(1, 0.35, 0.48)
const TUNED := Color("#6fd6ff")
const PALE := Color("#fff6d8")
const DUST := Color("#b8a48c")
const FIRES: Array[int] = [60, 140, 180, 300, 340, 420]
const CANES: Array[int] = [100, 380]
## Volo del Tonfo (tick) e istante di silenzio del cambio (tick dall'inizio, su 90): la pelle si sfonda, poi niente.
const FLY := 14
const BURST := 52
const RESUME := 84
## Morte (tick): da qui la stanza salta una battuta, qui il battito riprende da solo, qui lui dorme.
const LISTEN := 48
const ALONE := 96
const END := 130

static var _end := {}
static var _said := -1


static func reset() -> void:
	_end = {}
	_said = -1


static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and RoomEnv.template(w) == ROOM


static func boss(w: World) -> Enemy:
	return w.boss if w.boss != null and w.boss.boss != null and w.boss.boss.id == ID else null


## Tick dall'inizio del cambio di fase, -1 se non è in corso.
static func _changing(b: BossState) -> int:
	return int(b.def().transition) - b.transition if b.transition > 0 and b.phase == 2 else -1


## Silenzio: la pausa, l'istante dopo che la pelle si sfonda, la battuta saltata alla sua morte. Tace anche la musica.
static func hushed(w: World) -> bool:
	if not here(w):
		return false
	var e := boss(w)
	if e != null and not e.dead:
		var t := _changing(e.boss)
		return (e.boss.pause and e.boss.spent > 0) or (t >= BURST and t < RESUME)
	return not _end.is_empty() and w.tick - int(_end.t0) >= LISTEN and w.tick - int(_end.t0) < ALONE


## Quanto brucia la stanza, 0–1: si accende col battito e cala fino al prossimo. In fase 2 va al doppio.
static func pulse(w: World) -> float:
	if hushed(w):
		return 0.0
	var e := boss(w)
	var alive := e != null and not e.dead
	var per := T.beat_ticks / 2 if alive and e.boss.phase == 2 else T.beat_ticks
	var k := 1.0 - float(w.tick % per) / per
	return k * k * (1.0 if alive else 0.5)


# ─── Posa ───────────────────────────────────────────────────────────────

## Il gesto verso il prossimo colpo: [animazione, ms] fra i colpi `every` tick l'uno dall'altro.
static func _beat_pose(b: BossState, now: int, every: int, lead: int) -> Array:
	var i := floori(float(now - b.seq_at) / every)
	var q := posmod(now - b.seq_at, every)
	var name := func(s: int) -> String: return "terra" if s == 0 else ("sinistro" if s < 0 or b.form == 2 else "destro")
	if i >= 0 and i < b.seq.size() and (q < every - lead or i == b.seq.size() - 1):
		return ["f%d_act_%s" % [b.form, name.call(b.seq[i])], q * 1000.0 / 60.0, false] if q < 20 else ["f%d_idle" % b.form, now * 1000.0 / 60.0, true]
	if i + 1 >= 0 and i + 1 < b.seq.size() and every - q <= lead:
		return ["f%d_cast_%s" % [b.form, name.call(b.seq[i + 1])], float(lead - every + q) / lead * 549.0, false]
	return ["f%d_idle" % b.form, now * 1000.0 / 60.0, true]


static func pose(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var ms := w.tick * 1000.0 / 60.0
	if _changing(b) >= 0:
		return ["trans", _changing(b) * 1000.0 / 60.0, false]
	if b.spent > 0:
		return ["f2_pausa" if b.pause else "f%d_spent" % b.form, ms, true]
	if b.attack == "":
		return ["f%d_idle" % b.form, ms, true]
	var A: Dictionary = b.def().attacks[b.attack]
	match A.verb:
		"halves":
			var tap := _tap(b, A)
			if tap >= 0:
				return ["f1_act_%s" % ("sinistro" if b.seq[tap] < 0 else "destro"), (b.at - 1) % (int(A.windup) / int(A.count)) * 1000.0 / 60.0 * 1.4, false]
			return _beat_pose(b, w.tick, int(A.every), int(A.warn))
		"double":
			return _beat_pose(b, w.tick, T.beat_ticks, 16)
		"roll":
			var busy: bool = b.at < int(A.windup) + (int(A.rings) - 1) * int(A.gap) + 16
			return ["f%d_%s" % [b.form, "cast_rulla" if e.state == "windup" else ("act_rulla" if busy else "idle")], ms, true]
		"stomp":
			if e.state == "act":
				return ["f%d_act_salta" % b.form, (b.at - int(A.windup)) * 1000.0 / 60.0, false]
			var left: int = int(A.windup) - b.at
			return ["f%d_cast_salta" % b.form, 450.0 if left <= FLY else clampf(b.at / float(int(A.windup) - FLY), 0, 0.99) * 400.0, false]
	return ["f%d_idle" % b.form, ms, true]


## Il tocco leggero in corso mentre accenna la sequenza, -1 se ha finito.
static func _tap(b: BossState, A: Dictionary) -> int:
	return (b.at - 1) / (int(A.windup) / int(A.count)) if b.at >= 1 and b.at <= int(A.windup) and not b.seq.is_empty() else -1


## Il disegno della forma 2 ha la mano libera a destra: col timpano sinistro sfondato si specchia.
static func face(e: Enemy) -> int:
	return -1 if e.boss.torn < 0 else 1


## Il Tonfo: di quanto è staccato da dove la simulazione lo tiene.
static func hop(e: Enemy) -> Vector2:
	var b: BossState = e.boss
	if b.attack == "" or e.state != "windup" or b.def().attacks[b.attack].verb != "stomp":
		return Vector2.ZERO
	var k := 1.0 - float(int(b.def().attacks[b.attack].windup) - b.at) / FLY
	if k <= 0:
		return Vector2.ZERO
	return Vector2((b.tx - e.x) * k, (b.ty - e.y) * k - 62.0 * sin(minf(k, 1) * PI * 0.92))


# ─── A terra ────────────────────────────────────────────────────────────

static func draw_ground(v, c: CanvasItem, w: World) -> void:
	_draw_wall(c, w)
	var e := boss(w)
	if e != null and not e.dead:
		_draw_halves(c, w, e)
		_draw_shade(c, w, e)
		_draw_pulses(c, w, e)
		if hushed(w):
			# La luce cala con la musica.
			c.draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.02, 0.05, 0.34))
		_draw_drums(c, w, e)
	elif _end.is_empty() and w.cleared:
		_sleeper(v, c, w, 240.0, 130.0, GameData.BOSSES[ID].beat, 1, 9999)


## Forni e canne: pezzi del fondale acceso, più o meno visibili.
static func _draw_wall(c: CanvasItem, w: World) -> void:
	var lit := RoomEnv.backdrop(w, "_lit")
	if lit == null or hushed(w):
		return
	var k := pulse(w)
	for x in FIRES:
		var box := Rect2(x - 13, 0, 26, 25)
		c.draw_texture_rect_region(lit, box, box, Color(1, 1, 1, 0.22 + 0.78 * k))
	for x in CANES:
		var box := Rect2(x - 12, 0, 24, 36)
		c.draw_texture_rect_region(lit, box, box, Color(1, 1, 1, k))


static func _half(w: World, e: Enemy, side: int) -> Rect2:
	return Rect2(w.ax0, w.ay0, e.x - w.ax0, w.ay1 - w.ay0) if side < 0 else Rect2(e.x, w.ay0, w.ax1 - e.x, w.ay1 - w.ay0)


static func _draw_halves(c: CanvasItem, w: World, e: Enemy) -> void:
	var b: BossState = e.boss
	if b.attack != "" and b.spent <= 0:
		var A: Dictionary = b.def().attacks[b.attack]
		if A.verb == "halves":
			# La linea è lui.
			for y in range(int(w.ay0), int(w.ay1), 8):
				c.draw_rect(Rect2(roundi(e.x), y, 1, 4), Color(PINK, 0.5))
			var tap := _tap(b, A)
			if tap >= 0:
				var q := 1.0 - float((b.at - 1) % (int(A.windup) / int(A.count))) / (int(A.windup) / int(A.count))
				c.draw_rect(_half(w, e, b.seq[tap]), Color(PALE, 0.09 * q))
	for q in b.strikes:
		var box := _half(w, e, int(q.side))
		var tuned: bool = q.tuned
		var col := TUNED if tuned else PINK
		if w.tick >= int(q.at):
			if not tuned:
				c.draw_rect(box, Color(PINK, 0.42))
				# I giunti della lamiera saltano.
				for x in range(int(w.ax0), int(w.ax1), 32):
					if x > box.position.x and x < box.end.x:
						c.draw_rect(Rect2(x + (w.tick % 2) * 2 - 1, box.position.y, 2, box.size.y), Color(PALE, 0.55))
			continue
		var k := clampf(1.0 - float(int(q.at) - w.tick) / maxf(1, int(q.at) - int(q.t0)), 0, 1)
		if tuned:
			c.draw_rect(box, Color(TUNED, 0.1 * (1 - k)))
			continue
		c.draw_rect(box, Color(PINK, 0.05 + 0.13 * k))
		# Il riempimento corre dal timpano al muro.
		var run := box.size.x * k
		c.draw_rect(Rect2(e.x - run if int(q.side) < 0 else e.x, box.position.y, run, box.size.y), Color(PINK, 0.1))
		c.draw_rect(Rect2(roundi(e.x), box.position.y, 1, box.size.y), Color(col, 0.4 + 0.5 * k))
		# La polvere si stacca dalla lamiera.
		for i in 26:
			var p := Vector2(box.position.x + RoomEnv.h01(i + 1.0) * box.size.x, box.position.y + RoomEnv.h01(i + 9.0) * box.size.y)
			var j := fposmod(w.tick * 0.09 + RoomEnv.h01(i + 5.0), 1.0)
			c.draw_rect(Rect2(roundi(p.x), roundi(p.y - 5 * j * k), 1 + i % 2, 1), Color(DUST, k * (1 - j)))


## Durante il Doppio tempo: la striscia dietro a una caldaia che regge ancora è azzurra.
static func _draw_shade(c: CanvasItem, w: World, e: Enemy) -> void:
	var b: BossState = e.boss
	if b.attack == "" or b.def().attacks[b.attack].verb != "double":
		return
	var def: Dictionary = b.def()
	for i in def.boilers.size():
		if b.boil[i] >= int(def.beat.holds):
			continue
		var at := Vector2(def.boilers[i][0], def.boilers[i][1])
		var d := (at - Vector2(e.x, e.y)).normalized()
		var n := d.orthogonal() * float(def.boilers[i][2])
		var far := VentilabroView._far(w, at, d)
		var col := Color(TUNED, 0.26 if b.boil[i] == 0 else 0.15)
		c.draw_polygon(PackedVector2Array([at + n, at - n, at - n + d * far, at + n + d * far]), PackedColorArray([col, col, Color(col, 0.05), Color(col, 0.05)]))


static func _draw_pulses(c: CanvasItem, w: World, e: Enemy) -> void:
	var b: BossState = e.boss
	var def: Dictionary = b.def()
	for q in b.pulses:
		var r: float = q.r
		var n := clampi(int(r * 0.45), 24, 110)
		var inner := PackedVector2Array()
		var outer := PackedVector2Array()
		for i in n:
			# Coppie di punti: solo i tratti dentro la stanza e non parati.
			var a0 := i * TAU / n
			var a1 := (i + 1) * TAU / n
			var d0 := Vector2(cos(a0), sin(a0))
			var d1 := Vector2(cos(a1), sin(a1))
			var mid := Vector2(q.x, q.y) + (d0 + d1) * 0.5 * r
			if mid.x < w.ax0 or mid.x > w.ax1 or mid.y < w.ay0 or mid.y > w.ay1 or Timpanista.covered(q, mid.x, mid.y, def):
				continue
			var at := Vector2(q.x, q.y)
			inner.append(at + d0 * r)
			inner.append(at + d1 * r)
			outer.append(at + d0 * (r + 4))
			outer.append(at + d1 * (r + 4))
		if inner.is_empty():
			continue
		c.draw_multiline(inner, Color(PINK, 0.45), 10.0)
		c.draw_multiline(outer, Color(PALE, 0.9), 1.0)


# ─── Timpani e caldaie ──────────────────────────────────────────────────

static func _drum(c: CanvasItem, x: float, y: float, cell: int) -> void:
	var tex := BossView._load("timpanista_drum.png")
	WorldView._ellipse(c, x, y + 11, 14, 4, Color(RoomEnv.INK, 0.45))
	if tex != null:
		c.draw_texture_rect_region(tex, Rect2(roundi(x) - 20, roundi(y) - 14, 40, 40), Rect2(cell * 40, 0, 40, 40))


## La pelle di un timpano adesso: 0 ferma, 1–3 si gonfia, 4 colpita, 5 smorzata, 6–7 sfondata.
static func _skin(w: World, e: Enemy, side: int) -> int:
	var b: BossState = e.boss
	var t := _changing(b)
	if b.torn == side and (t < 0 or t >= BURST):
		return 7 if t >= 0 and t < RESUME and (w.tick / 5) % 2 == 0 else 6
	if t >= 0 and t < BURST:
		return 1 + (t * 3 / BURST) if b.torn == side else (4 if (w.tick / 4) % 2 == 0 else 0)
	for q in b.strikes:
		if int(q.side) == side:
			if q.tuned:
				return 5
			if w.tick >= int(q.at):
				return 4
			return clampi(1 + int(3.0 * (1.0 - float(int(q.at) - w.tick) / maxf(1, int(q.at) - int(q.t0)))), 1, 3)
	if b.attack != "" and b.spent <= 0:
		var A: Dictionary = b.def().attacks[b.attack]
		var tap := _tap(b, A) if A.verb == "halves" else -1
		if tap >= 0 and b.seq[tap] == side and (b.at - 1) % 12 < 6:
			return 4
		if A.verb == "roll" and b.at < int(A.windup) + (int(A.rings) - 1) * int(A.gap) + 10:
			return 4 if ((w.tick / 3) % 2 == 0) == (side < 0) else 1
	return 0


static func _draw_drums(c: CanvasItem, w: World, e: Enemy) -> void:
	var def: Dictionary = e.boss.def()
	var off := hop(e)
	for side: int in Timpanista.SIDES:
		var d := Timpanista.drum(e, side, def)
		_drum(c, d.x + off.x, d.y + off.y, _skin(w, e, side))
		for q in e.boss.strikes:
			if int(q.side) == side and not q.tuned and w.tick < int(q.at):
				# Da qui lo scatto lo smorza.
				for i in 12:
					var a := i * TAU / 12 + w.tick * 0.02
					c.draw_arc(Vector2(d.x, d.y), float(def.beat.tune), a, a + 0.3, 3, Color(TUNED, 0.9), 1.0)


## Le caldaie, in piedi con gli altri ostacoli. True se disegnata qui.
static func draw_prop(c: CanvasItem, w: World, ob: Dictionary) -> bool:
	if not here(w):
		return false
	var list: Array = GameData.BOSSES[ID].boilers
	var tex := BossView._load("timpanista_boiler.png")
	for i in list.size():
		if list[i][0] != ob.x or list[i][1] != ob.y or tex == null:
			continue
		var cell := 0 if pulse(w) > 0.3 else 1
		var e := boss(w)
		if e != null and not e.dead and e.boss.attack != "" and e.boss.def().attacks[e.boss.attack].verb == "double" and e.boss.boil[i] > 0:
			cell = 1 + mini(2, e.boss.boil[i])
		if hushed(w):
			cell = 3
		c.draw_texture_rect_region(tex, Rect2(roundi(ob.x) - 24, roundi(ob.y) - 43, 48, 64), Rect2(cell * 48, 0, 48, 64))
		if cell == 3 and not hushed(w):
			for j in 6:
				var q := fposmod(w.tick * 0.03 + j / 6.0, 1.0)
				WorldView._disc(c, ob.x + 7 + sin(j * 2.0 + q * 4) * 5 * q, ob.y - 44 - q * 26, 2 + 4 * q, Color(0.8, 0.86, 0.9, 0.5 * (1 - q)))
		return true
	return false


# ─── Zone e avvisi ──────────────────────────────────────────────────────

static func draw_hazard(c: CanvasItem, w: World, h: Dictionary) -> bool:
	if h.kind != "slam":
		return false
	var k := clampf(float(h.t) / h.warn, 0, 1)
	if h.t >= h.warn:
		WorldView._disc(c, h.x, h.y, h.r, Color(PINK, 0.4))
		WorldView._ring(c, h.x, h.y, h.r, PALE, 2.0)
		return true
	WorldView._ellipse(c, h.x, h.y, 6 + 10 * k, 3 + 4 * k, Color(RoomEnv.INK, 0.5 * k))
	WorldView._disc(c, h.x, h.y, h.r, Color(PINK, 0.07 + 0.09 * k))
	WorldView._disc(c, h.x, h.y, maxf(0.5, h.r * k), Color(PINK, 0.12 + 0.14 * k))
	WorldView._ring(c, h.x, h.y, h.r, Color(PINK, 0.5 + 0.5 * k))
	# Da qui passerà la nuova linea.
	for y in range(int(w.ay0), int(w.ay1), 8):
		c.draw_rect(Rect2(roundi(h.x), y, 1, 3), Color(PINK, 0.2 + 0.25 * k))
	return true


static func draw_telegraph(c: CanvasItem, w: World, e: Enemy, ex: float, ey: float) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or b.spent > 0 or b.transition > 0:
		return true
	var A: Dictionary = b.def().attacks[b.attack]
	var k := clampf(b.at / float(A.windup), 0, 1)
	match A.verb:
		"roll":
			if e.state == "windup":
				WorldView._ring(c, ex, ey, 14 + 22 * (1 - k), Color(PINK, 0.3 + 0.6 * k))
				for i in int(A.ring):
					var a: float = b.angle + i * TAU / int(A.ring)
					var d := Vector2(cos(a), sin(a))
					c.draw_line(Vector2(ex, ey) + d * 16, Vector2(ex, ey) + d * (16 + 22 * k), Color(PINK, 0.3 + 0.5 * k), 1.0)
		"double":
			# Il pugno che sta per scendere: un cerchio che si stringe su di lui a ogni onda.
			for i in range(0, b.seq.size(), 2):
				var left: int = b.seq_at + i * T.beat_ticks - w.tick
				if left > 0 and left <= 40:
					WorldView._ring(c, ex, ey + 8, 6 + left * 0.8, Color(PINK, 1.0 - left / 50.0), 2.0)
	return true


# ─── Morte ──────────────────────────────────────────────────────────────

static func _sleeper(v, c: CanvasItem, w: World, x: float, y: float, B: Dictionary, torn: int, t: int) -> void:
	for side: int in Timpanista.SIDES:
		_drum(c, x + side * float(B.arm), y + float(B.drop), 6 if side == torn else 0)
	# Posa le bacchette, ascolta la battuta vuota, si siede quando il battito riprende, dorme.
	var f := t / 9.0
	if t >= LISTEN:
		f = 6.0 + minf(2.0, (t - LISTEN) / float(ALONE - LISTEN) * 3.0)
	if t >= ALONE:
		f = minf(12.0, 9.0 + (t - ALONE) / float(END - ALONE) * 3.0)
	if t >= END:
		f = 12.0 + (w.tick / 45) % 2
	v._blit(c, BossView._frame(ID, "death", floorf(f) * 150.0 + 50.0, false), x, y + 10, -1 if torn < 0 else 1, 1, 1)


static func draw_death(v, c: CanvasItem, w: World, d: Dictionary) -> bool:
	if not here(w):
		return false
	if _end.is_empty() or int(_end.t0) != int(d.t0):
		var e := w.boss
		_end = {"t0": d.t0, "torn": e.boss.torn if e != null and e.boss != null and e.boss.torn != 0 else 1}
		_said = -1
	_sleeper(v, c, w, d.x, d.y - 10, GameData.BOSSES[ID].beat, _end.torn, w.tick - int(_end.t0))
	return true


## Suoni che nascono dal disegno: [frequenza, durata, forma d'onda, volume] di questo tick.
static func notes(w: World) -> Array:
	if not here(w):
		return []
	var e := boss(w)
	if e == null or e.dead:
		var t: int = w.tick - int(_end.t0) if not _end.is_empty() else -1
		if t >= ALONE and t < ALONE + 8 * T.beat_ticks and w.tick % T.beat_ticks == 0 and _said != w.tick:
			# Il battito riprende da solo, piano, e si allontana.
			_said = w.tick
			return [[65.41, 0.5, "sine", 0.14 * (1.0 - (t - ALONE) / (8.0 * T.beat_ticks))]]
		return []
	var out := []
	for ev in w.events:
		match ev.type:
			"drum":
				if ev.tuned:
					out.append([293.66, 0.5, "sine", 0.14])
				else:
					out.append([82.41 if ev.side < 0 else 110.0, 0.45, "sine", 0.24])
					out.append([164.81 if ev.side < 0 else 220.0, 0.12, "triangle", 0.12])
			"drumGround":
				out.append([49.0, 0.4, "triangle", 0.2])
			"drumRoll":
				out.append([82.41 + 27.0 * int(ev.n), 0.3, "sine", 0.14 + 0.05 * int(ev.n)])
	var b: BossState = e.boss
	if b.attack != "" and b.transition <= 0 and b.def().attacks[b.attack].verb == "halves":
		var A: Dictionary = b.def().attacks[b.attack]
		var tap := _tap(b, A)
		if tap >= 0 and (b.at - 1) % (int(A.windup) / int(A.count)) == 0:
			out.append([164.81 if b.seq[tap] < 0 else 220.0, 0.14, "sine", 0.12])
	var t := _changing(b)
	if t >= 0 and t < BURST and t % maxi(4, 14 - t / 5) == 0:
		out.append([82.41 + t, 0.12, "sine", 0.16])
	if t == BURST:
		out.append([55.0, 0.5, "sawtooth", 0.2])
	return out


# ─── Luci (strato additivo) ─────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	if not here(w) or hushed(w):
		return
	var k := pulse(w)
	for x in FIRES:
		v._glow(c, v._glow_warm, x - 60, -36, Color(1, 0.5, 0.2, 0.1 + 0.34 * k))
	for q in GameData.BOSSES[ID].boilers:
		v._glow(c, v._glow40, q[0] - 20, q[1] - 17, Color(1, 0.5, 0.2, 0.25 + 0.4 * k))
	var e := boss(w)
	if e == null or e.dead:
		return
	for q in e.boss.strikes:
		var d := Timpanista.drum(e, int(q.side), e.boss.def())
		v._glow(c, v._glow40, d.x - 20, d.y - 22, Color(0.3, 0.7, 1, 0.7) if q.tuned else Color(1, 0.3, 0.45, 0.55))
