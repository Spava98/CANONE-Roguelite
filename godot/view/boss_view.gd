class_name BossView
## Disegno dei boss rifatti in Godot (docs/plan/boss-redesign.md): pose per gesto, trasformazioni, morte,
## scenografia (la consolle dell'Organaro), telegrafi dei verbi nuovi e proiettili con la loro forma.
## Arte da art/aseprite/<id>.lua (organaro, acquasantiera). Tenuto fuori da world_view.gd, che lo chiama in pochi punti.

const ANIM_DIR := "res://assets/anim/"
## Forma del proiettile → [foglio, cella 8×8 nella prima riga].
const FX_LOOK := {
	"croma": ["organaro_fx.png", 0], "goccia": ["organaro_fx.png", 1], "nota": ["organaro_fx.png", 2],
	"benedetta": ["acquasantiera_fx.png", 0], "spruzzo": ["acquasantiera_fx.png", 1],
	"mazzo": ["minibosses_fx.png", 0], "chiave": ["minibosses_fx.png", 1], "canto": ["minibosses_fx.png", 2],
	"punctum": ["corale_fx.png", 0], "virga": ["corale_fx.png", 1], "pagina": ["corale_fx.png", 2],
}
const PINK := Color(1, 0.35, 0.48)

static var _ix := {}
static var _tex := {}
## Posa in corso, per far partire le animazioni dal primo fotogramma: {key, t0}.
static var _pose := {"key": "", "t0": 0}
## Ultima posizione vista del boss e morte in corso (l'Organaro si scioglie dopo essere stato rimosso).
static var _last := {}
static var _death := {}


## Partita nuova (o Sagrato): il boss lasciato a metà non deve morire nel mondo dopo, che riparte dal tick 0.
static func reset() -> void:
	_last = {}
	_death = {}
	_pose = {"key": "", "t0": 0}


## Foglio del boss: `mini_<id>` per i mini-boss (arte della sessione della Navata), `boss2_<id>` per gli altri.
static func _sheet(id: String) -> String:
	return ("mini_" if GameData.BOSSES.has(id) and GameData.BOSSES[id].get("mini", false) else "boss2_") + id


static func _index(id: String) -> Dictionary:
	if not _ix.has(id):
		var path := ANIM_DIR + _sheet(id) + ".json"
		_ix[id] = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	return _ix[id]


static func _load(file: String) -> Texture2D:
	if not _tex.has(file):
		_tex[file] = load(ANIM_DIR + file) if ResourceLoader.exists(ANIM_DIR + file) else null
	return _tex[file]


static func has(id: String) -> bool:
	return GameData.BOSSES.has(id) and GameData.BOSSES[id].get("gd", false) and not _index(id).is_empty()


## Il boss rifatto della stanza, vivo o appena morto (null se non c'è).
static func room_boss(w: World) -> Enemy:
	if w.boss != null and w.boss.boss != null and has(w.boss.boss.id):
		return w.boss
	return null


static func _frame(id: String, anim: String, ms: float, loop: bool, tint: Variant = null) -> Texture2D:
	var ix := _index(id)
	# Una posa che manca (gesti dei mini-boss non ancora disegnati) ripiega sull'attesa della stessa forma.
	var a: Dictionary = ix.anims.get(anim, ix.anims.get(anim.substr(0, 3) + "idle", ix.anims.get("f1_idle")))
	var n := int(a.n)
	var k := int(floor(ms / float(a.ms)))
	var f := posmod(k, n) if loop else clampi(k, 0, n - 1)
	return PixelArt._strip_region(_sheet(id), f, int(ix.w), int(ix.h), tint, int(a.row))


## Fotogramma del boss: forma, gesto dell'attacco, sfinimento, trasformazione.
static func boss_texture(w: World, e: Enemy) -> Texture2D:
	var b: BossState = e.boss
	var def: Dictionary = b.def()
	var key := ""
	var anim := ""
	var loop := false
	if b.transition > 0:
		anim = "trans1" if b.phase == 2 else "trans2"
		key = anim
	elif b.spent > 0:
		anim = "f%d_spent" % b.form
		key = anim
		loop = true
	elif b.attack != "" and (e.state == "windup" or e.state == "act"):
		var A: Dictionary = def.attacks[b.attack]
		var gesture: String = A.get("gesture", "mani")
		if A.verb == "fugue":
			gesture = "dirige"
		var pose := "cast" if e.state == "windup" else "act"
		anim = "f%d_%s_%s" % [b.form, pose, gesture]
		key = b.attack + ":" + anim
		loop = pose == "act" and gesture != "pedale"
	else:
		anim = "f%d_idle" % b.form
		key = anim
		loop = true
	if key != _pose.key:
		_pose.key = key
		_pose.t0 = w.tick
	var ms := (w.tick - int(_pose.t0)) * 1000.0 / 60.0
	if anim.ends_with("_idle"):
		ms = w.tick * 1000.0 / 60.0
	_last = {"id": b.id, "x": e.x, "y": e.y + e.def.radius, "tick": w.tick, "anim": anim, "ms": ms, "loop": loop}
	return _frame(b.id, anim, ms, loop)


## Lo stesso fotogramma in bianco, da sovrapporre a metà quando il boss è colpito (non copre la posa).
static func flash_texture(e: Enemy) -> Texture2D:
	if _last.is_empty() or e.flash <= 0:
		return null
	return _frame(e.boss.id, _last.anim, _last.ms, _last.loop, "#ffffff")


## La consolle contro il muro in alto, e il buio della terza fase (sotto i telegrafi, sopra il pavimento).
static func draw_ground(v, c: CanvasItem, w: World) -> void:
	var e := room_boss(w)
	if e == null:
		return
	var b: BossState = e.boss
	var def: Dictionary = b.def()
	if def.has("font"):
		_draw_font_room(v, c, w, e, b, def)
		return
	if def.has("choir"):
		_draw_choir_loft(v, c, w, e, b, def)
		return
	if def.has("stalls") and def.has("lectern"):
		_draw_choir_room(v, c, w, e, b, def)
		return
	if b.dark or e.dead:
		c.draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.02, 0.06, 0.45))
	var tex := _load("organaro_console.png")
	if tex == null or not def.has("console"):
		return
	var ix := _index(b.id)
	var cw := int(ix.console.w)
	var ch := int(ix.console.h)
	var state := 3 if e.dead else clampi(b.form, 1, 3)
	var lit := false
	if b.attack != "":
		var verb: String = def.attacks[b.attack].verb
		lit = verb == "fugue" or verb == "keys" or b.attack == "ripieno"
	lit = lit or (b.dark and not e.dead) or (b.transition > 0 and b.phase == 2 and (w.tick >> 3) % 2 == 0)
	var x := roundi(float(def.console[0]) - cw / 2.0)
	var y := roundi(float(def.console[1]) + 22 - ch)
	if lit:
		v._glow(c, v._glow40, def.console[0] - 20, def.console[1] - 24, Color(1, 0.8, 0.36, 0.35))
	c.draw_texture_rect_region(tex, Rect2(x, y, cw, ch), Rect2((1 if lit else 0) * cw, (state - 1) * ch, cw, ch))


## La stanza dell'Acquasantiera: il fonte (pieno / traboccante / vuoto), le pozze benedette, i riflessi della fase 3.
static func _draw_font_room(v, c: CanvasItem, w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	if b.shine and not e.dead:
		# Acqua viva: luce d'acqua che ondeggia sul pavimento.
		c.draw_rect(Rect2(0, 0, 480, 270), Color(0.45, 0.85, 1, 0.12))
		for i in 90:
			var sp: float = 0.25 + (i % 4) * 0.12
			var x: float = fposmod(i * 53.0 + w.tick * sp + sin(w.tick * 0.02 + i) * 14, 480.0)
			var y: float = fposmod(i * 97.0 + cos(w.tick * 0.017 + i * 1.7) * 10, 250.0) + 10
			var a: float = 0.24 + 0.12 * sin(w.tick * 0.05 + i * 2.1)
			c.draw_rect(Rect2(roundi(x), roundi(y), 4 + i % 4, 1), Color(0.75, 0.97, 1, a))
			c.draw_rect(Rect2(roundi(x) + 1, roundi(y) + 1, 1 + i % 2, 1), Color(0.75, 0.97, 1, a * 0.7))
	var tex := _load("acquasantiera_font.png")
	if tex != null:
		var ix := _index(b.id)
		var fw := int(ix.font.w)
		var fh := int(ix.font.h)
		# Alla morte la figura d'acqua torna nel fonte e lo riempie.
		var state := 1 if e.dead else clampi(b.form, 1, 3)
		c.draw_texture_rect_region(tex, Rect2(roundi(def.font[0] - fw / 2.0), roundi(def.font[1] - 16), fw, fh), Rect2(0, (state - 1) * fh, fw, fh))
	if not b.pools_on or e.dead:
		return
	var ptex := _load("acquasantiera_fx.png")
	if ptex == null:
		return
	var lit := _pools_lit(b, def)
	for i in def.pools.size():
		var px: float = def.pools[i][0]
		var py: float = def.pools[i][1]
		var f: int = ((w.tick >> 3) + i) % 3
		if lit.has(i):
			v._glow(c, v._glow40, px, py - 2, Color(1, 0.85, 0.4, 0.45))
		c.draw_texture_rect_region(ptex, Rect2(roundi(px) - 16, roundi(py) - 7, 32, 14), Rect2(f * 32, 24, 32, 14))
		if lit.has(i):
			# Accesa d'oro: bordo pulsante e riflessi più chiari.
			var pulse := 0.5 + 0.5 * sin(w.tick * 0.5)
			v._ring(c, px, py, 15 + pulse * 2, Color(1, 0.85, 0.4, 0.5 + 0.4 * pulse))
			c.draw_rect(Rect2(roundi(px) - 8, roundi(py) - 1, 16, 2), Color(1, 0.95, 0.7, 0.35 + 0.3 * pulse))


## Coristi che cantano ora (indici in def.choir), per la luce sul balcone.
static func choir_lit(w: World, e: Enemy, b: BossState, def: Dictionary) -> Array:
	var out := []
	if b.attack == "" or e.dead:
		return out
	var A: Dictionary = def.attacks[b.attack]
	var parts: Array = [[b.attack, 0]] if A.verb == "voice" else (A.get("parts", []) as Array)
	var k := b.at - int(A.windup) - 1
	for part in parts:
		var P: Dictionary = def.attacks[part[0]]
		var kk: int = k - int(part[1])
		# Si accende 24 tick prima di cantare e resta acceso finché canta.
		var span := 40
		match P.get("type", ""):
			"acuto": span = int(P.volleys) * int(P.gap) + 10
			"eco": span = (int(P.rings) - 1) * int(P.ringGap) + 16
			"pioggia": span = int(P.count) * int(P.gap) + int(P.warn) + 10
		if kk >= -24 and kk < span and not out.has(int(P.get("voice", 1))):
			out.append(int(P.get("voice", 1)))
	return out


## Cantoria: luce sui coristi che cantano, e nella fase 2 le bolle del lamento dove è caduto il soprano.
static func _draw_choir_loft(v, c: CanvasItem, w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	for i in choir_lit(w, e, b, def):
		var off: Array = def.choir[i]
		v._glow(c, v._glow40, e.x + float(off[0]), e.y + float(off[1]), Color(0.5, 1, 0.85, 0.55))
	if b.lament_on and not e.dead and b.transition <= 0:
		var every := int(def.lament.every)
		var k := posmod(w.tick - b.lament_t0, every)
		# Cerchi nell'acqua sempre; le bolle salgono negli ultimi 40 tick prima del canto.
		v._ring(c, b.lament_x, b.lament_y, 6 + (w.tick / 6) % 4, Color(0.5, 0.9, 1, 0.35))
		if k >= every - 40:
			var q := float(k - (every - 40)) / 40.0
			for j in 3:
				var bx := b.lament_x - 6 + j * 6
				var by := b.lament_y - q * 14 - j * 3
				v._ring(c, bx, by, 2, Color(PINK, 0.5 + 0.5 * q))


## Altezza della corsia `i` del rigo (come `staff` e `cadence` in boss_sys).
static func _lane_y(i: int, lanes: int) -> float:
	return SimConst.ARENA_Y0 + (SimConst.ARENA_Y1 - SimConst.ARENA_Y0) / (lanes + 1) * (i + 1)


## Le quattro linee del rigo con la chiave di do a sinistra. a: opacità.
static func _draw_staff(c: CanvasItem, a: float) -> void:
	var tex := _load("corale_fx.png")
	for i in 4:
		var y := roundi(_lane_y(i, 4))
		c.draw_rect(Rect2(SimConst.ARENA_X0 + 4, y, SimConst.ARENA_X1 - SimConst.ARENA_X0 - 8, 1), Color(0.78, 0.2, 0.18, a))
		if tex != null:
			c.draw_texture_rect_region(tex, Rect2(SimConst.ARENA_X0 + 6, y - 4, 8, 8), Rect2(24, 0, 8, 8), Color(1, 1, 1, minf(1, a * 2)))


## La stanza del Corale: il leggio caduto, gli stalli del coro (accesi quando rispondono), il rigo inciso.
static func _draw_choir_room(v, c: CanvasItem, w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	if b.staff_on and not e.dead:
		c.draw_rect(Rect2(0, 0, 480, 270), Color(0.25, 0.02, 0.04, 0.14))
		_draw_staff(c, 0.45)
	var fx := _load("corale_fx.png")
	if fx != null and (b.form >= 2 or e.dead) and not (b.transition > 0 and b.phase == 2 and b.transition > 75):
		c.draw_texture_rect_region(fx, Rect2(roundi(def.lectern[0]) - 24, roundi(def.lectern[1]) + 2, 48, 20), Rect2(0, 8, 48, 20))
	var on_any := b.stalls_on or (b.transition > 0 and b.phase == 2 and b.transition < 75)
	if not on_any or e.dead:
		return
	var tex := _load("corale_stalls.png")
	if tex == null:
		return
	var ix := _index(b.id)
	var sw := int(ix.stalls.w)
	var sh := int(ix.stalls.h)
	var lit := false
	if b.attack != "":
		var A: Dictionary = def.attacks[b.attack]
		if A.verb == "respond":
			lit = b.at >= int(A.windup) - 10 and b.at <= int(A.windup) + int(A.delay) + 6
		elif A.verb == "summon" and A.get("fromStalls", 0) > 0:
			lit = b.at <= int(A.windup) + 6
	# Durante la salita gli stalli emergono dall'acqua dal basso.
	var rise := 1.0
	if b.transition > 0 and b.phase == 2:
		rise = clampf(1.0 - (b.transition - 0.0) / 75.0, 0, 1)
	for si in def.stalls.size():
		var st: Array = def.stalls[si]
		var left := float(st[0]) < SimConst.CENTER_X
		var x := roundi(float(st[0]) - sw / 2.0)
		var y := roundi(float(st[1]) - sh / 2.0)
		var hv := roundi(sh * rise)
		if lit:
			v._glow(c, v._glow40, st[0], st[1], Color(1, 0.4, 0.3, 0.4))
		c.draw_texture_rect_region(tex, Rect2(x, y + sh - hv, sw, hv), Rect2((0 if left else 1) * sw, (1 if lit else 0) * sh, sw, hv))


## Pozze che stanno per sparare (24 tick prima) o che sparano, nel Canone delle fonti.
static func _pools_lit(b: BossState, def: Dictionary) -> Dictionary:
	var out := {}
	if b.attack == "" or def.attacks[b.attack].verb != "pools":
		return out
	var A: Dictionary = def.attacks[b.attack]
	var k := b.at - int(A.windup)
	for vv in int(A.voices):
		var st: int = vv * int(A.delay)
		if k >= st - 24 and k <= st + (int(A.volleys) - 1) * int(A.every) + 4:
			out[(b.rep + vv) % def.pools.size()] = true
	return out


## Il bordo davanti del fonte, sopra il boss quando ci sta dentro: così sembra immerso.
static func draw_front(v, c: CanvasItem, w: World) -> void:
	var e := room_boss(w)
	if e == null or e.dead:
		return
	var def: Dictionary = e.boss.def()
	if not def.has("font") or MathX.hypot(e.x - def.home[0], e.y - def.home[1]) > 6:
		return
	var tex := _load("acquasantiera_font.png")
	if tex == null:
		return
	var ix := _index(e.boss.id)
	var fw := int(ix.font.w)
	var fh := int(ix.font.h)
	var state := clampi(e.boss.form, 1, 3)
	var top := 26
	c.draw_texture_rect_region(tex, Rect2(roundi(def.font[0] - fw / 2.0), roundi(def.font[1] - 16 + top), fw, fh - top), Rect2(0, (state - 1) * fh + top, fw, fh - top))


## Zone a terra dei verbi nuovi: tasti della Tastiera e colonne d'acqua delle canne. True se disegnata qui.
static func draw_hazard(v, c: CanvasItem, w: World, h: Dictionary) -> bool:
	if h.kind == "gate":
		# Serrata: l'ombra delle sbarre (rosa) che diventa una cancellata di ferro.
		var gx0: float = h.x - h.hw
		var gy0: float = h.y - h.hh
		var gw: float = h.hw * 2
		var gh: float = h.hh * 2
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			c.draw_rect(Rect2(gx0, gy0, gw, gh), Color(PINK, 0.04 + 0.1 * k))
			var bx := gx0 + 3
			while bx < gx0 + gw:
				c.draw_rect(Rect2(roundi(bx), gy0, 1, gh), Color(PINK, 0.2 + 0.5 * k))
				bx += 8
		else:
			var drop := clampf(float(h.t - h.warn) / 8.0, 0, 1)
			c.draw_rect(Rect2(gx0, gy0, gw, gh), Color(0.05, 0.04, 0.08, 0.35))
			var bx := gx0 + 3
			while bx < gx0 + gw:
				c.draw_rect(Rect2(roundi(bx) - 1, gy0, 3, gh * drop), Color(0.12, 0.12, 0.16, 1))
				c.draw_rect(Rect2(roundi(bx), gy0, 1, gh * drop), Color(0.45, 0.45, 0.55, 1))
				bx += 8
			for yy in [gy0 + 10, gy0 + gh * 0.5, gy0 + gh - 12]:
				c.draw_rect(Rect2(gx0, roundi(yy), gw, 2), Color(0.3, 0.3, 0.38, drop))
			c.draw_rect(Rect2(gx0 + (gw - 1 if h.x < SimConst.CENTER_X else 0), gy0, 1, gh), Color(PINK, 0.8))
		return true
	if h.kind == "notedrop":
		# Pioggia della cantoria: cerchio rosa e la nota verde che cade.
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			v._disc(c, h.x, h.y, h.r, Color(PINK, 0.05 + 0.1 * k))
			v._ring(c, h.x, h.y, maxf(2, h.r * (1.5 - 0.5 * k)), Color(PINK, 0.35 + 0.6 * k))
			var hgt := (1 - k) * 70
			var tex := _load("minibosses_fx.png")
			if tex != null and hgt < 64:
				c.draw_texture_rect_region(tex, Rect2(roundi(h.x) - 4, roundi(h.y - hgt) - 4, 8, 8), Rect2(16, 0, 8, 8))
		else:
			v._ring(c, h.x, h.y, h.r * (1 + float(h.t - h.warn) / 6.0), Color(0.5, 1, 0.85, 0.8))
		return true
	if h.has("hh"):
		var white: bool = h.kind == "key_white"
		var x0: float = h.x - h.hw
		var y0: float = h.y - h.hh
		var wd: float = h.hw * 2
		var ht: float = h.hh * 2
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			var fill := Color(0.92, 0.9, 0.82, 0.06 + 0.16 * k) if white else Color(0.1, 0.1, 0.16, 0.2 + 0.3 * k)
			c.draw_rect(Rect2(x0 + 1, y0, wd - 2, ht), fill)
			# Il riempimento sale dal fondo come un tasto che si abbassa.
			c.draw_rect(Rect2(x0 + 1, y0 + ht * (1 - k), wd - 2, ht * k), Color(1, 0.35, 0.48, 0.1 + 0.15 * k))
			var edge := Color(1, 0.35, 0.48, 0.45 + 0.5 * k)
			c.draw_rect(Rect2(x0 + 1, y0, 1, ht), edge)
			c.draw_rect(Rect2(x0 + wd - 2, y0, 1, ht), edge)
		else:
			c.draw_rect(Rect2(x0 + 1, y0, wd - 2, ht), Color(1, 0.94, 0.8, 0.55) if white else Color(0.55, 0.45, 1, 0.5))
			c.draw_rect(Rect2(x0 + 1, y0, wd - 2, 2), Color(1, 1, 1, 0.9))
		return true
	if h.kind == "drop":
		# Goccia lanciata: cerchio rosa che si stringe, la goccia che cade dall'alto; poi lo schizzo.
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			v._disc(c, h.x, h.y, h.r, Color(PINK, 0.05 + 0.1 * k))
			v._ring(c, h.x, h.y, maxf(2, h.r * (1.6 - 0.6 * k)), Color(PINK, 0.35 + 0.6 * k))
			var hgt := (1 - k) * 70
			if hgt < 64:
				c.draw_rect(Rect2(roundi(h.x) - 1, roundi(h.y - hgt) - 2, 3, 3), Color(0.85, 0.97, 1, 0.9))
				c.draw_rect(Rect2(roundi(h.x), roundi(h.y - hgt) - 4, 1, 2), Color(0.85, 0.97, 1, 0.6))
		else:
			var tex := _load("acquasantiera_fx.png")
			if tex != null:
				var f := clampi(int(float(h.t - h.warn) / maxf(1, h.act) * 5), 0, 4)
				c.draw_texture_rect_region(tex, Rect2(roundi(h.x) - 8, roundi(h.y) - 12, 16, 16), Rect2(f * 16, 8, 16, 16))
		return true
	if h.kind == "pipe" and room_boss(w) != null and room_boss(w).boss.id == "corale":
		# Tetragramma: la corsia del rigo si riempie di rosa; poi l'inchiostro la copre, con i neumi sopra.
		var x0 := roundi(h.x - h.r)
		var y0 := roundi(h.y - h.r * 0.7)
		var wd := roundi(h.r * 2)
		var ht := roundi(h.r * 1.4)
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			c.draw_rect(Rect2(x0, y0, wd, ht), Color(PINK, 0.05 + 0.12 * k))
			c.draw_rect(Rect2(x0, roundi(h.y), wd, 1), Color(PINK, 0.4 + 0.5 * k))
			c.draw_rect(Rect2(x0, y0, wd, 1), Color(PINK, 0.2 + 0.4 * k))
			c.draw_rect(Rect2(x0, y0 + ht - 1, wd, 1), Color(PINK, 0.2 + 0.4 * k))
		else:
			c.draw_rect(Rect2(x0, y0, wd, ht), Color(0.08, 0.05, 0.1, 0.75))
			c.draw_rect(Rect2(x0, y0, wd, 1), Color(0.85, 0.2, 0.18, 0.9))
			c.draw_rect(Rect2(x0, y0 + ht - 1, wd, 1), Color(0.85, 0.2, 0.18, 0.9))
			var tex := _load("corale_fx.png")
			if tex != null and int(h.x) % 3 == 0:
				c.draw_texture_rect_region(tex, Rect2(roundi(h.x) - 4, roundi(h.y) - 4 - (int(h.x) / 3 % 3) * 2 + 2, 8, 8), Rect2(0, 0, 8, 8))
		return true
	if h.kind == "pipe" and h.t < h.warn and room_boss(w) != null and room_boss(w).boss.id == "organaro":
		# Avviso della canna: cerchio rosa (danno) che si riempie, bolle che salgono dal punto.
		var k := clampf(float(h.t) / h.warn, 0, 1)
		v._disc(c, h.x, h.y, h.r, Color(1, 0.35, 0.48, 0.06 + 0.12 * k))
		v._disc(c, h.x, h.y, maxf(0.5, h.r * k), Color(1, 0.35, 0.48, 0.12 + 0.2 * k))
		v._ring(c, h.x, h.y, h.r, Color(1, 0.35, 0.48, 0.45 + 0.55 * k))
		for i in 3:
			var ph := fmod(h.t * 0.05 + i * 0.33, 1.0)
			c.draw_rect(Rect2(roundi(h.x - 4 + i * 4), roundi(h.y - ph * 10 * (0.4 + k)), 1, 1), Color(0.75, 0.95, 1, 0.8 * (1 - ph)))
		return true
	if h.kind == "pipe" and h.t >= h.warn and room_boss(w) != null and room_boss(w).boss.id == "organaro":
		var tex := _load("organaro_fx.png")
		if tex == null:
			return false
		var k := clampf(float(h.t - h.warn) / maxf(1, h.act), 0, 1)
		var f := clampi(int(k * 6), 0, 5)
		c.draw_texture_rect_region(tex, Rect2(roundi(h.x) - 8, roundi(h.y) - 30, 16, 32), Rect2(f * 16, 8, 16, 32))
		return true
	return false


## Telegrafi dei verbi nuovi (gli altri restano a world_view). True se l'attacco è stato disegnato qui.
static func draw_telegraph(v, c: CanvasItem, w: World, e: Enemy, ex: float, ey: float) -> bool:
	var b: BossState = e.boss
	if b.attack == "" or not has(b.id):
		return false
	var def: Dictionary = b.def()
	var A: Dictionary = def.attacks[b.attack]
	var windup := float(A.windup)
	match A.verb:
		"fugue":
			# Le canne della consolle che risponderanno: linee ambra nelle direzioni specchiate della spirale.
			var k := b.at - windup
			var delay := float(A.delay)
			if k >= delay - 30 and k < delay + 6:
				var arms := maxi(1, int(A.arms))
				var q := clampf((k - (delay - 30)) / 30.0, 0, 1)
				var k2 := maxf(0, k - delay)
				var cx: float = def.console[0]
				var cy: float = def.console[1]
				for i in arms:
					var a: float = PI - (b.angle + floor(k2 / A.every) * A.step + float(i) / arms * TAU)
					c.draw_line(Vector2(cx, cy), Vector2(cx + cos(a) * 70 * q, cy + sin(a) * 70 * q), Color(1, 0.81, 0.36, 0.25 + 0.5 * q), 1.0)
			if b.at <= windup:
				var arms2 := maxi(1, int(A.arms))
				for i in arms2:
					var a := b.angle + float(i) / arms2 * TAU
					c.draw_line(Vector2(ex, ey), Vector2(ex + cos(a) * 60, ey + sin(a) * 60), Color(1, 0.81, 0.36, 0.2 + 0.6 * b.at / windup), 1.0)
			return true
		"held":
			if e.state == "windup":
				var k := clampf(b.at / windup, 0, 1)
				var n := maxi(3, int(A.ring))
				var hole := float(A.hole)
				for j in n:
					if mini(j, n - j) < hole / 2.0:
						continue
					var a := b.angle + float(j) / n * TAU
					var r := 18.0 + 10 * k
					c.draw_rect(Rect2(roundi(ex + cos(a) * r), roundi(ey + sin(a) * r), 2, 2), Color(1, 0.35, 0.48, 0.3 + 0.6 * k))
				# Il varco: due note più chiare ai lati.
				for s in [-1, 1]:
					var a: float = b.angle + s * (hole / 2.0) / n * TAU
					c.draw_rect(Rect2(roundi(ex + cos(a) * 30) - 1, roundi(ey + sin(a) * 30) - 1, 3, 3), Color(0.75, 0.95, 1, 0.9))
			return true
		"rows", "keys", "sprinkle", "pools":
			return true  # Il telegrafo sono le zone a terra o le pozze accese.
		"boomerang":
			# Il percorso del mazzo: arco tratteggiato rosa, andata e ritorno.
			if e.state == "windup":
				var k := clampf(b.at / windup, 0, 1)
				var n := maxi(1, int(A.count))
				for i in n:
					var side := 1.0 if (n == 1 and b.side >= 0) or (n > 1 and i % 2 == 0) else -1.0
					for s in 24:
						if s % 2 == 1 or float(s) / 24 > k:
							continue
						var u := float(s) / 24
						var su := sin(PI * u)
						var f: float = float(A.reach) * su
						var l: float = side * float(A.width) * su * (1.0 - cos(PI * u)) * 0.5
						c.draw_rect(Rect2(roundi(ex + b.aim_x * f - b.aim_y * l), roundi(ey + b.aim_y * f + b.aim_x * l), 2, 2), Color(PINK, 0.35 + 0.55 * k))
			return true
		"voice", "voices":
			# La luce sul corista (draw_ground) è il telegrafo; per l'Acuto anche le linee del ventaglio.
			return true
		"lock":
			return true
		"melisma":
			# La melodia: una linea tratteggiata rossa (la rubrica) che ondeggia dal libro verso di te.
			if e.state == "windup":
				var k := clampf(b.at / windup, 0, 1)
				var base := atan2(b.aim_y, b.aim_x)
				var snakes := maxi(1, int(A.get("snakes", 1)))
				for sn in snakes:
					var ph: float = PI if (sn == 1 and A.get("mirror", 0) > 0) else (0.0 if sn == 0 else 0.6)
					for i in 18:
						if i % 2 == 1:
							continue
						var a: float = base + float(A.wave) * 0.5 * sin(float(i) / float(A.period) * TAU + ph)
						var d := 18.0 + i * 7 * k
						c.draw_rect(Rect2(roundi(ex + cos(a) * d), roundi(ey + sin(a) * d), 2, 2), Color(0.85, 0.2, 0.18, 0.35 + 0.55 * k))
			return true
		"respond":
			# Il versetto: linee del ventaglio dal libro; gli stalli accesi (draw_ground) annunciano la risposta.
			if e.state == "windup":
				var k := clampf(b.at / windup, 0, 1)
				var base := atan2(b.aim_y, b.aim_x)
				var n := maxi(2, int(A.bullets))
				for i in n:
					var a: float = base - float(A.spread) / 2 + float(A.spread) * i / (n - 1)
					c.draw_line(Vector2(ex, ey), Vector2(ex + cos(a) * 50 * k, ey + sin(a) * 50 * k), Color(PINK, 0.25 + 0.5 * k), 1.0)
			return true
		"cadence":
			# Amen: le corsie del prossimo accordo si colorano dal lato da cui partiranno le note.
			var lanes := int(A.lanes)
			var gap := int(A.gap)
			var k := b.at - int(A.windup)
			var c2 := 0 if k < 0 else k / gap + (1 if k % gap > gap - 30 else 0)
			if c2 < int(A.chords):
				var q := clampf(float(b.at) / windup, 0, 1) if k < 0 else clampf(float(k % gap - (gap - 30)) / 30.0, 0, 1)
				if k >= 0 and k % gap <= gap - 30:
					q = 0.0
				var from_left := c2 % 2 == 0
				_draw_staff(c, 0.3 + 0.3 * q)
				for li in range(c2 % 2, lanes, 2):
					var y := _lane_y(li, lanes)
					var L := (SimConst.ARENA_X1 - SimConst.ARENA_X0) * (0.3 + 0.7 * q)
					var x0 := SimConst.ARENA_X0 if from_left else SimConst.ARENA_X1 - L
					c.draw_rect(Rect2(x0, y - 4, L, 9), Color(PINK, 0.08 + 0.2 * q))
					c.draw_rect(Rect2(SimConst.ARENA_X0 + 2 if from_left else SimConst.ARENA_X1 - 6, y - 4, 4, 9), Color(PINK, 0.5 + 0.5 * q))
			return true
		"staff":
			if A.has("lanes"):
				_draw_staff(c, 0.5)
			return false
		"orbit":
			# Pagine: quella che sta per partire si piega verso di te (linea rosa, 20 tick prima).
			var stg := int(A.get("stagger", 0))
			if stg > 0 and not b.orbit.is_empty():
				var k := b.at - int(A.windup)
				var j := 0 if k < int(A.hold) else (k - int(A.hold)) / stg + 1
				var launch := int(A.hold) + j * stg
				if j < b.orbit.size() and k >= launch - 20:
					var pr: Projectile = b.orbit[j]
					if not pr.dead:
						var q := clampf(float(k - (launch - 20)) / 20.0, 0, 1)
						c.draw_line(Vector2(pr.x, pr.y), Vector2(pr.x + (w.player.x - pr.x) * 0.3 * q, pr.y + (w.player.y - pr.y) * 0.3 * q), Color(PINK, 0.4 + 0.5 * q), 1.0)
			return false
		"glissando":
			# Lingua d'acqua a terra nella direzione del getto (due, incrociate, nella Conchiglia II).
			if e.state == "windup":
				var k := clampf(b.at / windup, 0, 1)
				var base := atan2(b.aim_y, b.aim_x)
				var cross := float(A.get("cross", 0))
				var bases := [base] if cross == 0 else [base - cross, base + cross]
				var half := float(A.spread) / 2
				for bs in bases:
					for j in 9:
						var a: float = bs - half + half * 2 * j / 8.0
						var r := 20.0 + 70 * k
						var col := Color(PINK, 0.3 + 0.5 * k) if (j == 0 or j == 8) else Color(0.45, 0.85, 1, 0.18 + 0.3 * k)
						c.draw_line(Vector2(ex + cos(a) * 12, ey + sin(a) * 12), Vector2(ex + cos(a) * r, ey + sin(a) * r), col, 1.0)
			return true
		"wake":
			# La corsa della Scia: linea sottile dal boss nella direzione bloccata.
			if e.state == "windup":
				var wind := float(A.windup) if b.rep == 0 else float(A.gap)
				var k := clampf(b.at / wind, 0, 1)
				var L := float(A.speed) * float(A.ticks) / 60.0
				c.draw_line(Vector2(ex, ey), Vector2(ex + b.aim_x * L, ey + b.aim_y * L), Color(PINK, 0.25 + 0.6 * k), 1.0)
				c.draw_line(Vector2(ex - b.aim_y * 6, ey + b.aim_x * 6), Vector2(ex - b.aim_y * 6 + b.aim_x * L, ey + b.aim_x * 6 + b.aim_y * L), Color(0.45, 0.85, 1, 0.25 * k), 1.0)
				c.draw_line(Vector2(ex + b.aim_y * 6, ey - b.aim_x * 6), Vector2(ex + b.aim_y * 6 + b.aim_x * L, ey - b.aim_x * 6 + b.aim_y * L), Color(0.45, 0.85, 1, 0.25 * k), 1.0)
			return true
		"whirl":
			# Il gorgo: cerchi d'acqua che girano verso il centro (il bordo rosa dello schianto è la zona a terra).
			if e.state == "windup":
				for ring in 4:
					var r: float = fposmod(60.0 - (b.at * 0.6 + ring * 15), 60.0) + 8
					for s2 in 10:
						var a: float = b.at * 0.05 * (1 + ring * 0.3) + s2 * TAU / 10 + ring
						c.draw_rect(Rect2(roundi(ex + cos(a) * r), roundi(ey + sin(a) * r * 0.6 + 6), 2, 1), Color(0.6, 0.92, 1, 0.5))
			return false
	return false


## Proiettile con la sua forma (croma, goccia, nota). True se disegnato qui.
static func draw_bullet(c: CanvasItem, pr: Projectile, x: int, y: int) -> bool:
	if pr.look == "" or not FX_LOOK.has(pr.look):
		return false
	var tex := _load(FX_LOOK[pr.look][0])
	if tex == null:
		return false
	c.draw_texture_rect_region(tex, Rect2(x - 4, y - 4, 8, 8), Rect2(FX_LOOK[pr.look][1] * 8, 0, 8, 8))
	return true


## La morte: dopo la rimozione del boss resta l'animazione dell'ultimo accordo, che si scioglie.
static func draw_death(v, c: CanvasItem, w: World) -> void:
	draw_front(v, c, w)
	if _last.is_empty():
		return
	if room_boss(w) != null and not w.boss.dead:
		_death = {}
		return
	if _death.is_empty():
		if w.tick - int(_last.tick) > 2:
			_last = {}
			return
		_death = {"t0": w.tick, "id": _last.id, "x": _last.x, "y": _last.y}
	var ms := (w.tick - int(_death.t0)) * 1000.0 / 60.0
	var a: Dictionary = _index(_death.id).anims.death
	if ms > a.n * a.ms + 400:
		_last = {}
		_death = {}
		return
	v._blit(c, _frame(_death.id, "death", ms, false), _death.x, _death.y, 1, 1, 1)
