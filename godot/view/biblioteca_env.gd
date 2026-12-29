class_name BibliotecaEnv
## Pelle della Biblioteca Muta per RoomEnv (docs/plan/biblioteca-art.md): parquet scuro, pareti di libri bianchi, lampade ferme.
## Il viola non c'è mai: è solo delle zone di silenzio (Silence). Dove cadono i colpi a tempo, sui libri vicini compaiono per
## un attimo righe d'inchiostro; a stanza finita restano scritte e le fiamme ricominciano a tremare.
## Arte da art/aseprite/biblioteca_env.lua. Ogni stanza ha il suo tema in THEMES; quelle dei boss usano la sala generica finché non hanno il loro fondale.

const WARM := Color(1, 0.72, 0.36)
const MOON := Color(0.42, 0.62, 0.85)
## Quanto resta una scritta (tick), e quante insieme.
const INK_LIFE := 54
const INK_MAX := 6

## Tema di ogni stanza: `wall` pezzi della parete alta a posto fisso (0–13), `pool` da cui pescare gli altri, `rugs` tappeti,
## `plaques` targhette, `rose` centro del rosone, poi le frequenze a terra: fogli, macchie, listoni, schede, ritagli, penne.
const DEFAULT := {"wall": {2: "lamp", 5: "skylight", 11: "lamp"}, "pool": ["books", "books", "gaps", "panel"], "rugs": [], "plaques": [], "rose": null,
	"paper": 0.03, "ink": 0.012, "worn": 0.07, "missing": 0.006, "card": 0.0, "scrap": 0.0, "quill": 0.0}
const THEMES := {
	"biblioteca": {"wall": {0: "gallery", 1: "gallery", 2: "gallery", 3: "lamp", 4: "gallery", 5: "skylight", 8: "sign", 9: "gallery", 10: "lamp", 11: "gallery", 12: "gallery", 13: "gallery"},
		"pool": ["gallery"], "rose": Vector2(240, 138), "paper": 0.018},
	"scaffali": {"wall": {0: "books", 1: "ladder", 2: "books", 3: "lamp", 4: "books", 5: "books", 8: "books", 9: "skylight", 10: "lamp", 11: "gaps", 12: "ladder", 13: "books"},
		"pool": ["books"], "rugs": [Rect2(224, 38, 32, 192)], "paper": 0.03},
	"lettura": {"wall": {0: "books", 1: "books", 2: "lamp", 3: "books", 4: "ladder", 5: "skylight", 6: "sign", 7: "panel", 8: "bust", 9: "books", 10: "gaps", 11: "lamp", 12: "books", 13: "books"},
		"rugs": [Rect2(176, 106, 128, 64)], "paper": 0.022},
	"archivio": {"wall": {0: "drawers", 1: "drawers", 2: "lamp", 3: "drawers", 4: "drawers", 5: "drawers", 8: "drawers", 9: "drawers", 10: "drawers", 11: "lamp", 12: "skylight", 13: "drawers"},
		"pool": ["drawers"], "plaques": [Vector2(64, 38), Vector2(128, 38), Vector2(336, 38), Vector2(400, 38), Vector2(64, 230), Vector2(128, 230), Vector2(336, 230), Vector2(400, 230)], "card": 0.05, "paper": 0.015},
	"corridoio": {"wall": {0: "panel", 1: "bust", 2: "lamp", 3: "bust", 4: "panel", 5: "bust", 8: "bust", 9: "panel", 10: "bust", 11: "lamp", 12: "bust", 13: "skylight"},
		"pool": ["panel", "bust"], "rugs": [Rect2(32, 122, 416, 32)], "paper": 0.014},
	"scriptorium": {"wall": {0: "sheets", 1: "sheets", 2: "lamp", 3: "sheets", 4: "skylight", 5: "sheets", 8: "sheets", 9: "sign", 10: "sheets", 11: "lamp", 12: "sheets", 13: "sheets"},
		"pool": ["sheets", "panel"], "quill": 0.022, "ink": 0.05, "paper": 0.035},
	"indice": {"wall": {0: "card_l", 1: "card_l", 2: "card_l", 3: "lamp", 4: "card_l", 5: "card_l", 8: "card_l", 9: "card_l", 10: "lamp", 11: "card_l", 12: "skylight", 13: "card_l"},
		"pool": ["card_l"], "rugs": [Rect2(224, 114, 32, 48)], "card": 0.05, "paper": 0.008,
		"plaques": [Vector2(112, 134), Vector2(176, 134), Vector2(288, 134), Vector2(352, 134)]},
	"legatoria": {"wall": {0: "spines", 1: "spines", 2: "lamp", 3: "spines", 4: "gaps", 5: "skylight", 8: "spines", 9: "gaps", 10: "spines", 11: "lamp", 12: "spines", 13: "spines"},
		"pool": ["spines", "panel"], "scrap": 0.05, "paper": 0.02, "worn": 0.12},
	"bottega": {"wall": {1: "books", 2: "lamp", 3: "loans", 4: "loans", 5: "sign", 8: "skylight", 9: "loans", 10: "loans", 11: "lamp", 12: "books"}, "pool": ["books", "panel"], "card": 0.03, "paper": 0.012},
	"offertorio": {"wall": {2: "lamp", 3: "loans", 4: "panel", 5: "skylight", 8: "panel", 9: "bust", 10: "loans", 11: "lamp"}, "pool": ["gaps", "panel", "books"], "rugs": [Rect2(176, 106, 128, 64)], "paper": 0.012},
	"fonte": {"wall": {1: "bust", 3: "lamp", 5: "skylight", 10: "lamp", 12: "bust"}, "pool": ["panel", "books"], "ink": 0.045, "paper": 0.012},
	"evento": {"wall": {0: "books", 1: "gaps", 2: "books", 3: "lamp", 4: "ladder", 5: "books", 8: "skylight", 9: "bust", 10: "lamp", 11: "bust", 12: "panel", 13: "bust"}, "pool": ["books", "panel"]},
	"libro_mancante": {"wall": {0: "gaps", 2: "lamp", 5: "skylight", 11: "lamp", 13: "gaps"}, "pool": ["gaps", "books"], "rugs": [Rect2(224, 118, 32, 96)], "paper": 0.03, "ink": 0.004},
	"reliquiario": {"wall": {1: "lamp", 5: "skylight", 12: "lamp"}, "pool": ["chained"], "rugs": [Rect2(144, 106, 192, 64)], "paper": 0.008},
	"segreta": {"wall": {1: "gaps", 2: "written", 3: "lamp", 4: "written", 5: "written", 6: "written", 7: "written", 8: "written", 9: "written", 10: "lamp", 11: "written", 12: "gaps"}, "pool": ["gaps"], "ink": 0.05, "missing": 0.03},
	"anticamera": {"wall": {2: "lamp_off", 4: "lamp_off", 5: "skylight", 9: "lamp_off", 11: "lamp_off", 1: "bust", 12: "bust"}, "pool": ["panel", "gaps"], "rugs": [Rect2(224, 38, 32, 192)], "paper": 0.02},
}
## La sala del Gran Bibliotecario è dipinta (bibliotecario_room.lua): lampade e cassetti li accende BibliotecarioView.
const HALL := {"planks": [], "litter": [], "rugs": [], "plaques": [], "roses": [], "lamps": [], "moons": [], "books": [], "dust": []}
## Nella segreta e nella bottega la vasca è d'inchiostro: le onde restano, il colore si spegne.
const INK_WATER := Color(0.42, 0.5, 0.95)

static var _ink := {}        # posto → tick in cui la scritta sparisce
static var _ink_room := ""
static var _cleared_at := -1


static func covers(_w: World) -> bool:
	return true


## Vasche con le onde vere (bottega, segreta).
static func has_water(w: World) -> bool:
	return active(w) and not w.pools.is_empty()


static func active(w: World) -> bool:
	return w != null and not w.biome.is_empty() and w.biome.id == "biblioteca" and RoomEnv.active(w)


static func load_kit() -> Dictionary:
	var dir := RoomEnv.DIR
	return {
		"tiles": load(dir + "biblioteca_tiles.png"), "walls": load(dir + "biblioteca_walls.png"), "props": load(dir + "biblioteca_props.png"),
		"info": JSON.parse_string(FileAccess.get_file_as_string(dir + "biblioteca_env.json")),
		"rooms": {"rooms": {"boss_bibliotecario": {"windows": [], "candles": [], "plan": HALL}, "boss_rilegatore": {"windows": [], "candles": [], "plan": HALL}, "boss_palinsesto": {"windows": [], "candles": [], "plan": HALL}, "boss_amanuense": {"windows": [], "candles": [], "plan": HALL}, "boss_indice": {"windows": [], "candles": [], "plan": HALL}}, "props": {}}, "boss_props": null,
		"frame": Color("#0b0809"), "void": Color("#120e10"),
		"jamb": [Color("#8e664c"), Color("#4a3329"), Color("#1c1414")], "gate": [Color("#683e28"), Color("#be8a54")],
		"bricks": [Color("#4a3329"), Color("#5a4032"), Color("#33241f"), Color("#6a4a38")], "mortar": Color("#120e10"),
		"rubble": [Color("#b49a80"), Color("#84706c"), Color("#4a3329")], "reed_gate": true, "leaves": true, "extra": true,
		"pool": [Color("#080a14"), Color("#141a34"), Color(0.26, 0.4, 0.6, 0.9), Color("#0c1024")],
		"lock": [Color("#683e28"), Color("#5a3624"), Color("#74482e"), Color("#1c1414"), Color("#866838"), Color("#dabe74")],
	}


static func theme(t: String) -> Dictionary:
	return (THEMES.get(t, {}) as Dictionary).merged(DEFAULT)


static func _part_at(w: World, x: float, y: float) -> Dictionary:
	var list := RoomEnv.parts(w)
	for pt in list:
		if int(x / MapGen.CELL_W) == int(pt.dx) and int(y / MapGen.CELL_H) == int(pt.dy):
			return pt
	return list[0]


static func build_plan(w: World, r: Rng) -> Dictionary:
	var X0: float = w.ax0
	var Y0: float = w.ay0
	var X1: float = w.ax1
	var Y1: float = w.ay1
	var themes := {}
	var rugs := []
	var plaques := []
	var roses := []
	for pt in RoomEnv.parts(w):
		themes[pt.template] = theme(pt.template)
		var off := Vector2(int(pt.dx) * MapGen.CELL_W, int(pt.dy) * MapGen.CELL_H)
		for q in themes[pt.template].plaques:
			plaques.append(q + off)
		if themes[pt.template].rose != null:
			roses.append(themes[pt.template].rose + off)
		for q in themes[pt.template].rugs:
			rugs.append(Rect2(q.position + Vector2(int(pt.dx) * MapGen.CELL_W, int(pt.dy) * MapGen.CELL_H), q.size))
	# Listoni lunghi 32–80 px, a file di 8 px sfalsate.
	var planks := []
	var y := Y0
	while y < Y1:
		var x := X0 - 16 * r.int_below(4)
		var before := -1
		while x < X1:
			var l := 16 * (2 + r.int_below(4))
			var tone := r.int_below(3)
			if tone == before:
				tone = (tone + 1) % 3
			before = tone
			planks.append([x, y, l, tone * 2 + r.int_below(2)])
			x += l
		y += 8
	# Cose posate sul pavimento, lontane dagli ostacoli e dal tappeto.
	var litter := []
	y = Y0
	while y + 16 <= Y1:
		var x := X0
		while x < X1:
			var at := Vector2(x + 8, y + 8)
			var th: Dictionary = themes[_part_at(w, at.x, at.y).template]
			var roll := r.next()
			var edge: bool = y == Y0 or x == X0 or x + 16 >= X1 or y + 32 > Y1
			var name := ""
			for kind in ["paper", "ink", "missing", "card", "scrap", "quill", "worn"]:
				var odds: float = th[kind] * (2.5 if kind == "paper" and edge else 1.0)
				if roll < odds:
					name = "" if kind == "missing" and edge else kind
					break
				roll -= odds
			var on_rug: bool = rugs.any(func(q): return q.grow(6).has_point(at))
			on_rug = on_rug or roses.any(func(q): return q.distance_to(at) < 76) or plaques.any(func(q): return Rect2(q, Vector2(16, 16)).has_point(at))
			if name != "" and not on_rug and w.obstacles.all(func(o): return at.distance_to(Vector2(o.x, o.y)) > o.r + 11):
				litter.append([x, y, RoomEnv.pick(r, name)])
			x += 16
		y += 16
	# Parete alta.
	var walls := []
	var lamps := []
	var moons := []
	var books := []
	var info: Dictionary = RoomEnv.kit.info.wallInfo
	var fixed := {}
	for pt in RoomEnv.parts(w):
		if int(pt.dy) == 0:
			var wall: Dictionary = themes[pt.template].wall
			for k in wall:
				fixed[int(pt.dx) * 15 + int(k)] = wall[k]
	for i in int((X1 - X0) / 32):
		var wx := X0 + i * 32
		var th: Dictionary = themes[_part_at(w, wx + 16, Y0).template]
		var name: String = fixed.get(i, "")
		if name == "":
			name = r.pick(th.pool)
		if RoomEnv.near_door(w, wx):
			name = "panel"
		var k: int = RoomEnv.pick_wall(r, name)
		walls.append([wx, k])
		var inf: Dictionary = info.get(str(k), {})
		if inf.has("lamp"):
			lamps.append(Vector2(wx + float(inf.lamp), 7))
		if inf.has("moon"):
			moons.append(wx + float(inf.moon))
		if inf.has("books"):
			books.append(wx + 16)
	# Granelli di polvere fermi nella luce.
	var dust := []
	for i in 26 * RoomEnv.parts(w).size():
		dust.append([Vector2(r.range_f(X0 + 6, X1 - 6), r.range_f(Y0 + 8, Y1 - 6)), r.next()])
	return {"cells": [], "walls": walls, "planks": planks, "litter": litter, "rugs": rugs, "plaques": plaques, "roses": roses, "lamps": lamps, "moons": moons, "books": books, "dust": dust}


static func draw_floor_extra(c: CanvasItem, w: World, p: Dictionary) -> void:
	var tex: Texture2D = RoomEnv.kit.tiles
	var base := int(RoomEnv.kit.info.tiles.plank[0])
	for q in p.planks:
		var x0 := maxf(q[0], w.ax0)
		var x1 := minf(q[0] + q[2], w.ax1)
		var h := minf(8, w.ay1 - q[1])
		var x := x0
		while x < x1:
			var l := minf(16, x1 - x)
			c.draw_texture_rect_region(tex, Rect2(x, q[1], l, h), Rect2((base + q[3]) * 16, 0, l, h))
			x += 16
		if x1 > x0:
			c.draw_rect(Rect2(x1 - 1, q[1], 1, h), Color("#0e0b0c"))
			c.draw_rect(Rect2(x0, q[1], 1, h - 1), Color(1, 0.85, 0.7, 0.05))
	RoomEnv.draw_pools(c, w)
	for q in p.roses:
		RoomEnv.prop(c, "rose", q.x, q.y)
	for q in p.plaques:
		RoomEnv.tile(c, int(RoomEnv.kit.info.tiles.plaque[0]), q.x, q.y)
	for q in p.litter:
		RoomEnv.tile(c, q[2], q[0], q[1])
	for q in p.rugs:
		_draw_rug(c, q)


## Un tappeto di `q` px (multipli di 16): angoli e bordi si specchiano; frange ai due capi.
static func _draw_rug(c: CanvasItem, q: Rect2) -> void:
	var t: Dictionary = RoomEnv.kit.info.tiles
	var tex: Texture2D = RoomEnv.kit.tiles
	var nx := int(q.size.x / 16)
	var ny := int(q.size.y / 16)
	c.draw_rect(Rect2(q.position + Vector2(1, 1), q.size), Color(0, 0, 0, 0.4))
	for j in ny:
		for i in nx:
			var ex := i == 0 or i == nx - 1
			var ey := j == 0 or j == ny - 1
			var k := int((t.rug_corner if ex and ey else (t.rug_top if ey else (t.rug_left if ex else t.rug_mid)))[0])
			if not ex and not ey and (i + j) % 3 == 0:
				k = int(t.rug_mid[1])
			c.draw_texture_rect_region(tex, Rect2(q.position.x + i * 16, q.position.y + j * 16, -16 if i == nx - 1 else 16, -16 if j == ny - 1 else 16), Rect2(k * 16, 0, 16, 16))
	for y in range(int(q.position.y) + 1, int(q.end.y), 3):
		for x in [q.position.x - 3, q.end.x]:
			c.draw_rect(Rect2(x, y, 3, 1), Color("#7e6a40", 0.7))


# ─── Oggetti di scena ──────────────────────────────────────────────────

## Il disegno di un ostacolo tondo secondo la stanza e il raggio.
static func pillar_prop(w: World, ob: Dictionary, i: int) -> String:
	var rad: float = ob.r
	if rad >= 10:
		return "globe"
	if rad < 8:
		return "pile_s_%d" % (i % 3)
	match String(_part_at(w, ob.x, ob.y).template):
		"legatoria":
			return "press" if rad >= 9 else "pile_m_%d" % (i % 3)
		"evento":
			return "bust_%d" % (i / 2 % 2) if ob.x > w.cx else "pile_m_%d" % (i % 3)
		"fonte", "offertorio", "libro_mancante":
			return "bust_%d" % (i % 2)
		"reliquiario":
			return "lectern"
		"bottega":
			return "pile_m_%d" % (i % 3)
		"anticamera":
			return "lamp_dead"
	return "column_%d" % (i % 2)


static func prop_name(ob: Dictionary) -> String:
	return "%s%d_%d" % [ob.prop, int(ob.lead.w), int(ob.lead.variant)]


## Da che parte del banco sta la lampada (il libro sta dall'altra).
static func _lamp_side(ob: Dictionary) -> int:
	return -1 if int(ob.lead.variant) == 1 else 1


## La lampada è spenta dentro il silenzio.
static func _lit(w: World, at: Vector2) -> bool:
	return not w.is_silenced(at.x, at.y)


## Sopra il banco: la luce sotto il paralume e quello che si scrive sul libro.
static func draw_prop_extra(c: CanvasItem, w: World, ob: Dictionary) -> void:
	var ld: Dictionary = ob.lead
	if ob.prop == "shelf":
		var s := _ink_alpha(w, "d%d:%d" % [int(ld.x), int(ld.y)])
		if s > 0:
			RoomEnv.prop(c, "ink_shelf", ld.x, ld.y - 4, Color(1, 1, 1, s))
	if ob.prop != "desk":
		return
	var side := _lamp_side(ob)
	if _lit(w, Vector2(ld.x + side * 14, ld.y)):
		var hot := Color("#ffe27a") if not w.cleared or (w.tick / 7 + int(ld.x)) % 5 > 0 else Color("#ffb040")
		c.draw_rect(Rect2(roundi(ld.x + side * 14) - 5, roundi(ld.y) - 21, 10, 1), hot)
	else:
		c.draw_rect(Rect2(roundi(ld.x + side * 14) - 5, roundi(ld.y) - 21, 10, 1), Color("#565c84"))
	var a := _ink_alpha(w, "d%d:%d" % [int(ld.x), int(ld.y)])
	if a > 0:
		RoomEnv.prop(c, "ink_page", ld.x - side * 5, ld.y - 11, Color(1, 1, 1, a))


# ─── L'inchiostro che si scrive ────────────────────────────────────────

static func _ink_key(w: World) -> String:
	return "%s:%s:%d" % [w.seed_text, w.node.get("id"), w.layout_version]


## Un colpo a tempo in (x, y): si scrive sui due libri più vicini.
static func hear(w: World, x: float, y: float) -> void:
	if not active(w):
		return
	if _ink_room != _ink_key(w):
		_ink_room = _ink_key(w)
		_ink = {}
	for k in _ink.keys():
		if _ink[k] <= w.tick:
			_ink.erase(k)
	var near := []
	for o in w.obstacles:
		if o.has("lead") and o.prop in ["desk", "shelf"]:
			near.append([Vector2(o.x, o.y).distance_to(Vector2(x, y)), "d%d:%d" % [int(o.lead.x), int(o.lead.y)]])
	for bx in RoomEnv.plan(w).books:
		near.append([Vector2(bx, w.ay0).distance_to(Vector2(x, y)), "w%d" % int(bx)])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for q in near.slice(0, 2):
		if _ink.has(q[1]) or _ink.size() < INK_MAX:
			_ink[q[1]] = w.tick + INK_LIFE


## Quanto si legge la scritta di quel posto: compare in fretta, svanisce piano; a stanza finita ritorna e resta.
static func _ink_alpha(w: World, key: String) -> float:
	if w.cleared:
		if _cleared_at < 0 or _cleared_at > w.tick:
			_cleared_at = w.tick
		return clampf((w.tick - _cleared_at) / 60.0, 0, 1)
	_cleared_at = -1
	if _ink_room != _ink_key(w) or not _ink.has(key):
		return 0.0
	return clampf((int(_ink[key]) - w.tick) / 30.0, 0, 1)


# ─── A terra (strato ground, sotto i personaggi) ───────────────────────

static func draw_ground(c: CanvasItem, w: World, water: Node2D) -> void:
	if not w.pools.is_empty():
		WaterRipples.draw(water, w)
		water.modulate = INK_WATER
	var p := RoomEnv.plan(w)
	for bx in p.books:
		var a := _ink_alpha(w, "w%d" % int(bx))
		if a > 0:
			RoomEnv.prop(c, "ink_wall", bx, 4, Color(1, 1, 1, a))
	# Fiamme: ferme finché si combatte, vive dopo.
	for l in p.lamps:
		var up := 0
		var lean := 0
		if w.cleared:
			up = (w.tick / 5 + int(l.x)) % 3
			lean = (w.tick / 9 + int(l.x)) % 3 - 1
		c.draw_rect(Rect2(l.x - 1, l.y - 1, 2, 3), Color("#ffb040"))
		c.draw_rect(Rect2(l.x - 1 + lean, l.y - 2 - up, 1, 2 + up), Color("#ffe27a"))
		c.draw_rect(Rect2(l.x, l.y, 1, 1), Color("#fffbe0"))
	# Polvere: sospesa, immobile. A stanza finita ricomincia a scendere.
	for i in p.dust.size():
		var q: Array = p.dust[i]
		var at: Vector2 = q[0]
		if w.cleared and _cleared_at >= 0:
			at.y += fmod((w.tick - _cleared_at) * (0.05 + 0.06 * q[1]), 40.0)
			at.x += sin(w.tick * 0.02 + i) * 2 * clampf((w.tick - _cleared_at) / 60.0, 0, 1)
		c.draw_rect(Rect2(roundi(at.x), roundi(at.y), 1, 1), Color(0.94, 0.86, 0.7, 0.12 + 0.16 * q[1]))


## La fontanella: marmo a filo del pavimento e inchiostro lucido; dopo l'uso resta asciutta.
static func draw_fountain(c: CanvasItem, w: World, f: Dictionary) -> void:
	RoomEnv.prop(c, "font_1" if f.used else "font_0", f.x, f.y)
	if f.used:
		return
	var hi := Color(0.72, 0.86, 1, 0.75)
	c.draw_rect(Rect2(roundi(f.x - 7 + sin(w.tick * 0.07) * 4), roundi(f.y) - 2, 5, 1), hi)
	c.draw_rect(Rect2(roundi(f.x + 2 + cos(w.tick * 0.05) * 3), roundi(f.y) + 2, 4, 1), hi)
	# Una goccia che sale e ricade al centro, con il suo cerchio.
	var k := (w.tick % 70) / 70.0
	if k < 0.5:
		c.draw_rect(Rect2(roundi(f.x), roundi(f.y - 1 - sin(k * TAU) * 9), 1, 2), Color(0.55, 0.68, 1))
	else:
		var r := (k - 0.5) * 22
		WorldView._ellipse(c, f.x, f.y, r, r * 0.4, Color(0, 0, 0, 0), Color(0.5, 0.62, 0.95, 1.4 * (1 - k)))


# ─── Luci (strato additivo) ────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	if BibliotecarioView.here(w):
		BibliotecarioView.draw_lights(v, c, w)
		return
	if RilegatoreView.here(w):
		RilegatoreView.draw_lights(v, c, w)
		return
	if AmanuenseView.here(w):
		AmanuenseView.draw_lights(v, c, w)
		return
	if IndiceView.here(w):
		IndiceView.draw_lights(v, c, w)
		return
	if PalinsestoView.here(w):
		PalinsestoView.draw_lights(v, c, w)
		return
	var p := RoomEnv.plan(w)
	for l in p.lamps:
		var k := 1.0 if not w.cleared else 0.92 + 0.08 * sin(w.tick * 0.31 + l.x)
		v._glow(c, v._glow_warm, l.x - 60, l.y - 34, Color(WARM, 0.5 * k))
		v._glow(c, v._glow40, l.x - 20, l.y - 20, Color(WARM, 0.55 * k))
	# La luna: un fascio obliquo che si spegne prima di metà stanza.
	for x in p.moons:
		for i in 9:
			var y0: float = w.ay0 + i * 8
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - 7 + i * 4, y0), Vector2(x + 7 + i * 5, y0), Vector2(x + 12 + i * 5, y0 + 8), Vector2(x - 3 + i * 4, y0 + 8)]),
				Color(MOON, 0.13 * (1.0 - i / 9.0)))
		v._glow(c, v._glow40, x - 20, -10, Color(MOON, 0.4))
	for o in w.obstacles:
		if o.get("prop", "") == "desk" and o.has("lead"):
			var at := Vector2(o.lead.x + _lamp_side(o) * 14, o.lead.y)
			if _lit(w, at):
				var k := 1.0 if not w.cleared else 0.93 + 0.07 * sin(w.tick * 0.27 + at.x)
				v._glow(c, v._glow_warm, at.x - 60, at.y - 62, Color(WARM, 0.42 * k))
