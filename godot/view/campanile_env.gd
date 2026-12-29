class_name CampanileEnv
## Pelle del Campanile Rovesciato per RoomEnv (docs/plan/campanile-art.md): il pavimento è la volta della torre, sotto c'è il cielo.
## Finché si combatte il mondo è capovolto e polvere, schegge e scintille salgono; a stanza vinta il peso torna: la polvere
## cade e la campana si raddrizza (Tolls). Arte da art/aseprite/campanile_env.lua. Ogni stanza ha il suo tema in THEMES;
## quelle dei boss restano al disegno semplice finché non hanno la loro.

const WARM := Color(1, 0.7, 0.36)
const COLD := Color("#7f93a0")
## Nervature: luce, corpo, corpo, ombra, ombra portata sull'intonaco.
const RIB := [Color("#465056"), Color("#323a3f"), Color("#2c3338"), Color("#1c2125"), Color(0, 0, 0, 0.35)]

## `wall` pezzi della parete alta a posto fisso (0–13), `pool` gli altri; `rails` balaustre sul vuoto invece dei muri;
## `ribs` nervature (coppie di punti nella cella), `keys` chiavi di volta, `fresco` centro e raggio dei resti d'affresco;
## `paint` pitture a terra (nome, centro), `beams` travi di piatto (da, a), `side` muri laterali diversi;
## poi quanti rappezzi di mattoni e con che frequenza crepe, bulloni, monconi di corda e attrezzi.
## Una sola luce calda per stanza: un pezzo `lamp`, oppure il lampadario acceso di cuspide.
const DEFAULT := {"paint": [], "beams": [], "side": "side", "rope": 0.0, "tool": 0.0, "wall": {}, "pool": ["brick", "bifora"], "rails": false, "wind": false, "ribs": [], "keys": [], "fresco": [], "patches": 2, "crack": 0.04, "bolt": 0.01}
const THEMES := {
	"boss_campanone": {},
	"boss_contrappeso": {},
	"boss_carillonista": {},
	"boss_orologio": {},
	"boss_scampanio": {},
	"loggia": {"wall": {0: "arch", 1: "arch", 2: "saint", 3: "arch", 4: "lamp", 5: "arch", 8: "arch", 9: "arch", 10: "arch", 11: "saint", 12: "arch", 13: "arch"},
		"pool": ["arch"], "rails": true, "wind": true, "keys": [Vector2(88, 138), Vector2(240, 138), Vector2(392, 138)], "patches": 3,
		"fresco": [Vector2(240, 138), 58],
		"ribs": [[Vector2(16, 22), Vector2(160, 254)], [Vector2(160, 22), Vector2(16, 254)], [Vector2(160, 22), Vector2(320, 254)], [Vector2(320, 22), Vector2(160, 254)],
			[Vector2(320, 22), Vector2(464, 254)], [Vector2(464, 22), Vector2(320, 254)], [Vector2(160, 22), Vector2(160, 254)], [Vector2(320, 22), Vector2(320, 254)]]},
	"campanile": {"wall": {0: "brick", 1: "arch", 2: "ropes", 3: "arch", 4: "lamp", 5: "wheel", 8: "ropes", 9: "crest", 10: "arch", 11: "ropes", 12: "arch", 13: "brick"},
		"paint": [["vault", Vector2(240, 138)]], "keys": [Vector2(240, 138)], "patches": 1, "crack": 0.02,
		"ribs": [[Vector2(16, 22), Vector2(464, 254)], [Vector2(464, 22), Vector2(16, 254)], [Vector2(240, 22), Vector2(240, 254)], [Vector2(16, 138), Vector2(464, 138)]]},
	"cella": {"wall": {0: "bifora", 1: "bifora", 2: "ropes", 3: "bifora", 4: "bifora", 5: "wheel", 8: "lamp", 9: "bifora", 10: "bifora", 11: "ropes", 12: "bifora", 13: "bifora"},
		"pool": ["bifora"], "side": "side_win", "keys": [Vector2(128, 138), Vector2(352, 138)], "rope": 0.012,
		"ribs": [[Vector2(16, 22), Vector2(240, 254)], [Vector2(240, 22), Vector2(16, 254)], [Vector2(240, 22), Vector2(464, 254)], [Vector2(464, 22), Vector2(240, 254)], [Vector2(240, 22), Vector2(240, 254)]]},
	"scala": {"wall": {0: "stairs", 1: "stairs", 2: "stairs", 3: "stairs", 4: "stairs", 5: "lamp", 8: "bifora", 9: "stairs", 10: "stairs", 11: "stairs", 12: "stairs", 13: "stairs"},
		"pool": ["stairs"], "side": "side_stair", "patches": 3, "crack": 0.06,
		"ribs": [[Vector2(140, 42), Vector2(340, 42)], [Vector2(340, 42), Vector2(430, 100)], [Vector2(430, 100), Vector2(430, 176)], [Vector2(430, 176), Vector2(340, 234)],
			[Vector2(140, 234), Vector2(340, 234)], [Vector2(50, 176), Vector2(140, 234)], [Vector2(50, 100), Vector2(50, 176)], [Vector2(140, 42), Vector2(50, 100)]]},
	"quadrante": {"wall": {0: "gears", 1: "gears", 2: "wheel", 3: "gears", 4: "lamp", 5: "brick", 8: "clock", 9: "brick", 10: "gears", 11: "wheel", 12: "gears", 13: "gears"},
		"pool": ["gears"], "paint": [["dial", Vector2(240, 138)]], "patches": 1, "crack": 0.02, "bolt": 0.03},
	"cuspide": {"wall": {0: "brick", 1: "arch", 2: "brick", 3: "arch", 4: "brick", 5: "saint", 8: "clock", 9: "saint", 10: "crest", 11: "brick", 12: "arch", 13: "brick"},
		"pool": ["brick"], "keys": [Vector2(240, 154)], "patches": 2, "crack": 0.06,
		"ribs": [[Vector2(16, 22), Vector2(240, 154)], [Vector2(464, 22), Vector2(240, 154)], [Vector2(150, 22), Vector2(240, 154)], [Vector2(330, 22), Vector2(240, 154)],
			[Vector2(240, 154), Vector2(16, 254)], [Vector2(240, 154), Vector2(464, 254)], [Vector2(240, 154), Vector2(150, 254)], [Vector2(240, 154), Vector2(330, 254)]]},
	"ingranaggi": {"wall": {0: "gears", 1: "gears", 2: "gears", 3: "gears", 4: "gears", 5: "gears", 8: "clock", 9: "gears", 10: "lamp", 11: "gears", 12: "gears", 13: "gears"},
		"pool": ["gears"], "paint": [["floor_gear", Vector2(240, 138)], ["floor_gear", Vector2(90, 214)], ["floor_gear", Vector2(394, 66)]], "patches": 2, "bolt": 0.06, "tool": 0.012},
	"castello": {"wall": {0: "brick", 1: "ropes_cut", 2: "wheel", 3: "ropes_cut", 4: "brick", 5: "arch", 8: "lamp", 9: "brick", 10: "ropes_cut", 11: "wheel", 12: "ropes_cut", 13: "brick"},
		"pool": ["brick", "ropes_cut"], "patches": 2, "bolt": 0.02, "rope": 0.012,
		"beams": [[Vector2(16, 80), Vector2(464, 80)], [Vector2(16, 200), Vector2(464, 200)], [Vector2(110, 22), Vector2(110, 254)], [Vector2(370, 22), Vector2(370, 254)], [Vector2(110, 138), Vector2(370, 138)]]},
	"bottega": {"wall": {0: "brick", 1: "tools", 2: "brick", 3: "bed", 4: "lamp", 5: "brick", 8: "tools", 9: "ring", 10: "ropes", 11: "brick", 12: "arch"}, "pool": ["brick", "ring"], "tool": 0.02, "rope": 0.02, "patches": 1},
	"offertorio": {"wall": {1: "tools", 3: "arch", 4: "brick", 5: "saint", 8: "saint", 9: "lamp", 10: "bed", 12: "tools"}, "pool": ["brick", "ring"], "rope": 0.012, "keys": [Vector2(240, 138)],
		"ribs": [[Vector2(16, 22), Vector2(464, 254)], [Vector2(464, 22), Vector2(16, 254)]]},
	"fonte": {"wall": {1: "bifora", 3: "saint", 4: "lamp", 5: "brick", 8: "brick", 9: "bifora", 10: "saint", 12: "bifora"}, "pool": ["brick"], "paint": [["vault", Vector2(240, 138)]], "patches": 1},
	"evento": {"wall": {1: "saint", 3: "crest", 4: "arch", 5: "brick", 8: "lamp", 9: "arch", 10: "crest", 12: "saint"}, "pool": ["brick"], "paint": [["fresco", Vector2(240, 138)]], "patches": 1, "crack": 0.02,
		"ribs": [[Vector2(150, 74), Vector2(330, 74)], [Vector2(150, 202), Vector2(330, 202)], [Vector2(150, 74), Vector2(150, 202)], [Vector2(330, 74), Vector2(330, 202)],
			[Vector2(16, 22), Vector2(150, 74)], [Vector2(464, 22), Vector2(330, 74)], [Vector2(150, 202), Vector2(16, 254)], [Vector2(330, 202), Vector2(464, 254)]]},
	"tre_rintocchi": {"wall": {1: "arch", 3: "ropes", 4: "lamp", 5: "brick", 8: "bifora", 9: "ropes", 10: "arch", 12: "bifora"}, "pool": ["brick", "ropes_cut"], "paint": [["vault", Vector2(240, 138)]], "patches": 1, "rope": 0.012},
	"reliquiario": {"wall": {4: "lamp", 9: "arch"}, "pool": ["clappers"], "patches": 1, "keys": [Vector2(240, 138)],
		"ribs": [[Vector2(16, 138), Vector2(464, 138)], [Vector2(240, 22), Vector2(240, 254)]]},
	"segreta": {"wall": {4: "bell", 9: "bifora"}, "pool": ["brick", "ropes", "ring"], "paint": [["vault", Vector2(240, 138)]], "patches": 2, "rope": 0.012},
	"anticamera": {"wall": {1: "arch", 5: "saint", 8: "saint", 12: "arch"}, "pool": ["ropes_cut"], "rope": 0.045, "patches": 3, "crack": 0.07,
		"ribs": [[Vector2(16, 22), Vector2(464, 254)], [Vector2(464, 22), Vector2(16, 254)]], "keys": [Vector2(240, 138)]},
}
## Acqua piovana delle vasche (bottega, segreta): le onde restano, il colore è quello del cielo.
const RAIN := Color(0.62, 0.72, 0.76)
## Il tempo che stringe (tick): la lancetta scatta a ogni battito.
const LAST := 600

static var _cleared_at := -1
## Passo delle ruote (0–3): un dente a battito, a scatto. All'indietro finché si combatte, poi per il verso giusto.
static var _cog := 0


static func covers(w: World) -> bool:
	return RoomEnv.parts(w).all(func(pt): return THEMES.has(pt.template))


static func active(w: World) -> bool:
	return w != null and not w.biome.is_empty() and w.biome.id == "campanile" and RoomEnv.active(w)


static func has_water(w: World) -> bool:
	return active(w) and not w.pools.is_empty()


## Il mondo è ancora capovolto: quello che si stacca sale.
static func lifts(w: World) -> bool:
	return active(w) and not w.cleared


static func load_kit() -> Dictionary:
	var dir := RoomEnv.DIR
	return {
		"tiles": load(dir + "campanile_tiles.png"), "walls": load(dir + "campanile_walls.png"), "props": load(dir + "campanile_props.png"),
		"sky": load(dir + "tolls_sky.png"),
		"info": JSON.parse_string(FileAccess.get_file_as_string(dir + "campanile_env.json")),
		"rooms": {"rooms": {"boss_campanone": {"windows": [], "candles": [], "plan": _hall([Vector2(128, 9)], [32, 96, 352, 384, 448])}, "boss_contrappeso": {"windows": [], "candles": [], "plan": _hall([Vector2(128, 9)], [])}, "boss_carillonista": {"windows": [], "candles": [], "plan": _hall([Vector2(96, 9)], [])}, "boss_orologio": {"windows": [], "candles": [], "plan": _hall([Vector2(160, 9)], [])}, "boss_scampanio": {"windows": [], "candles": [], "plan": _hall([Vector2(128, 9)], [])}}, "props": {}}, "boss_props": null,
		"frame": Color("#080a10"), "void": Color("#0e1113"),
		"jamb": [Color("#7f8a8e"), Color("#414950"), Color("#1c2026")], "gate": [Color("#543f34"), Color("#a07c58")],
		"bricks": [Color("#3a2f2b"), Color("#4c3e37"), Color("#2a2220"), Color("#64544a")], "mortar": Color("#120e10"),
		"rubble": [Color("#4c3e37"), Color("#5c666c"), Color("#2a2220")], "reed_gate": true, "weight": true, "hop": true,
		"pool": [Color("#080a14"), Color("#2b3c49"), Color(0.5, 0.58, 0.63, 0.9), Color("#1c2a36")],
		"lock": [Color("#543f34"), Color("#4a372e"), Color("#654a3a"), Color("#201a1c"), Color("#9a6a48"), Color("#f8e0b8")],
	}


## Il piano di una stanza dipinta (boss): restano la lanterna, il cielo delle bifore e la polvere nell'aria.
static func _hall(lamps: Array, skies: Array) -> Dictionary:
	var dust := []
	for i in 34:
		dust.append([Vector2(20 + RoomEnv.h01(i * 3.7) * 440, RoomEnv.h01(i * 8.3) * 220), 0.12 + 0.3 * RoomEnv.h01(i * 5.9), i % 6 == 0])
	return {"lamps": lamps, "skies": skies, "dust": dust, "rails": false, "paint": [], "beams": [], "litter": [], "clocks": [], "spare": lamps[0].x - 16, "gears": [], "shines": [], "wind": false}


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
	var ribs := []
	var keys := []
	var fresco := []
	var patches := []
	var paint := []
	var beams := []
	var rails := true
	for pt in RoomEnv.parts(w):
		var th := theme(pt.template)
		themes[pt.template] = th
		var off := Vector2(int(pt.dx) * MapGen.CELL_W, int(pt.dy) * MapGen.CELL_H)
		for q in th.ribs:
			ribs.append([q[0] + off, q[1] + off])
		for q in th.keys:
			keys.append(q + off)
		for q in th.paint:
			paint.append([q[0], q[1] + off])
		for q in th.beams:
			beams.append([q[0] + off, q[1] + off])
		if not th.fresco.is_empty():
			fresco.append([th.fresco[0] + off, th.fresco[1]])
		for i in th.patches:
			patches.append([off + Vector2(r.range_f(40, 440), r.range_f(50, 230)), r.range_f(16, 30)])
		rails = rails and th.rails
	# Intonaco: rappezzi dove è caduto (mattoni in mezzo, scrostature attorno), affresco dov'era dipinto.
	var cells := []
	var litter := []
	var y := Y0
	while y < Y1:
		var x := X0
		while x < X1:
			var at := Vector2(x + 8, y + 8)
			var th: Dictionary = themes[_part_at(w, at.x, at.y).template]
			var roll := r.next()
			var kind := r.next()
			var name := "clean"
			for q in patches:
				var d: float = at.distance_to(q[0]) + (kind - 0.5) * 10
				if d < q[1] * 0.6:
					name = "brick"
				elif d < q[1] + 6 and name == "clean" and roll < 0.7:
					name = "peeled"
			if name == "clean":
				if fresco.any(func(q): return at.distance_to(q[0]) < q[1]) and roll < 0.55:
					name = "stars" if roll < 0.44 else ("foot" if roll < 0.5 else "wing")
				elif kind < th.crack:
					name = "crack"
				elif kind < th.crack + th.bolt:
					name = "bolt"
				elif kind > 1.0 - th.rope:
					litter.append([x, y, RoomEnv.pick(r, "rope")])
				elif kind > 1.0 - th.rope - th.tool:
					litter.append([x, y, RoomEnv.pick(r, "tool")])
			cells.append([x, y, RoomEnv.pick(r, name)])
			x += 16
		y += 16
	var walls := []
	var lamps := []
	var skies := []
	var clocks := []
	var gears := []
	var shines := []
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
			name = "brick"
		var k := RoomEnv.pick_wall(r, name)
		walls.append([wx, k])
		var inf: Dictionary = info.get(str(k), {})
		if inf.has("lamp"):
			lamps.append(Vector2(wx + float(inf.lamp), 9))
		if inf.has("sky"):
			skies.append(wx + float(inf.sky))
		if inf.has("clock"):
			clocks.append(wx)
		if inf.has("gears"):
			gears.append(wx)
		if inf.has("lamp2"):
			shines.append(wx + float(inf.lamp2))
	# Dove appenderne uno se il tempo viene da una sfida o dal Contrappunto.
	var spare := X0 + 32.0 * 8
	for i in [8, 5, 9, 4]:
		var wx: float = X0 + i * 32.0
		if not RoomEnv.near_door(w, wx) and wx + 16 not in lamps.map(func(q): return q.x):
			spare = wx
			break
	# Polvere e schegge: [posto, velocità, scheggia].
	var dust := []
	for i in 34 * RoomEnv.parts(w).size():
		dust.append([Vector2(r.range_f(X0 + 4, X1 - 5), r.range_f(0, Y1 - Y0 - 12)), 0.12 + 0.3 * r.next(), i % 6 == 0])
	var p := {"cells": cells, "walls": walls, "ribs": ribs, "keys": keys, "lamps": lamps, "skies": skies, "dust": dust, "rails": rails,
		"paint": paint, "beams": beams, "litter": litter, "clocks": clocks, "spare": spare, "gears": gears, "shines": shines,
		"wind": RoomEnv.parts(w).any(func(pt): return themes[pt.template].wind)}
	if rails:
		p.merge({"side_tile": "side_rail", "bottom_tile": "bottom_rail"})
	else:
		# Nelle stanze grandi i muri diversi restano solo se tutte le parti vanno d'accordo.
		var side: String = themes.values()[0].side
		p.side_tile = side if themes.values().all(func(th): return th.side == side) else "side"
	return p


## Il cielo oltre le balaustre, le nervature e le chiavi di volta. Muri e balaustre li mette RoomEnv subito dopo.
static func draw_floor_extra(c: CanvasItem, w: World, p: Dictionary) -> void:
	var X1: float = w.ax1
	var Y1: float = w.ay1
	if p.rails:
		var x := 0.0
		while x < X1 + 16:
			var l := minf(128, X1 + 16 - x)
			c.draw_texture_rect_region(RoomEnv.kit.sky, Rect2(x, Y1, l, 16), Rect2(0, 20, l, 16))
			x += 128
		var y := 0.0
		while y < Y1:
			var h := minf(64, Y1 - y)
			c.draw_texture_rect_region(RoomEnv.kit.sky, Rect2(0, y, 16, h), Rect2(30, 0, 16, h))
			c.draw_texture_rect_region(RoomEnv.kit.sky, Rect2(X1, y, 16, h), Rect2(90, 0, 16, h))
			y += 64
	for q in p.paint:
		RoomEnv.prop(c, q[0], q[1].x, q[1].y)
	for q in p.beams:
		_beam(c, q[0], q[1], Y1)
	for q in p.beams:
		for o in p.beams:
			# Incastro dove una trave in piedi ne incrocia una di traverso.
			if q[0].y == q[1].y and o[0].x == o[1].x and o[0].x >= q[0].x and o[0].x <= q[1].x and q[0].y >= o[0].y and q[0].y <= o[1].y:
				RoomEnv.tile(c, int(RoomEnv.kit.info.tiles.beam_joint[0]), o[0].x - 8, q[0].y - 8)
	for q in p.litter:
		RoomEnv.tile(c, q[2], q[0], q[1])
	for q in p.ribs:
		var a: Vector2 = q[0]
		var b: Vector2 = Vector2(q[1].x, minf(q[1].y, Y1))
		# Sei righe affiancate da 1 px: la luce viene dall'alto a sinistra.
		var side := Vector2(1, 0) if absf(b.y - a.y) >= absf(b.x - a.x) else Vector2(0, 1)
		for i in 5:
			c.draw_line(a + side * (i - 2), b + side * (i - 2), RIB[i], 1.0)
		# Giunti fra i conci.
		var n := int(a.distance_to(b) / 18)
		for i in range(1, n):
			var j := a.lerp(b, float(i) / n).round()
			c.draw_line(j - side * 2, j + side * 2, RIB[3], 1.0)
			c.draw_rect(Rect2(j - side * 2 + Vector2(side.y, side.x), Vector2.ONE), Color("#5c666c"))
	# Dove una nervatura finisce sul pavimento e non contro un muro c'è un peduccio di pietra.
	for q in p.ribs:
		for e in q:
			if e.x > w.ax0 + 4 and e.x < X1 - 4 and e.y > w.ay0 + 4 and e.y < Y1 - 4:
				var o: Vector2 = e.round() - Vector2(4, 4)
				c.draw_rect(Rect2(o + Vector2(1, 1), Vector2(9, 9)), RIB[4])
				c.draw_rect(Rect2(o, Vector2(8, 8)), RIB[2])
				c.draw_rect(Rect2(o, Vector2(8, 1)), RIB[0])
				c.draw_rect(Rect2(o, Vector2(1, 8)), RIB[0])
				c.draw_rect(Rect2(o + Vector2(0, 7), Vector2(8, 1)), RIB[3])
	for q in p.keys:
		RoomEnv.prop(c, "keystone", q.x, q.y)
	RoomEnv.draw_pools(c, w)


static func _beam(c: CanvasItem, a: Vector2, b: Vector2, bottom: float) -> void:
	var flat := a.y == b.y
	var k := int(RoomEnv.kit.info.tiles["beam_h" if flat else "beam_v"][0])
	var v := a.x if flat else a.y
	var end := b.x if flat else minf(b.y, bottom)
	while v < end:
		var l := minf(16, end - v)
		var at := Vector2(v, a.y - 8) if flat else Vector2(a.x - 8, v)
		var sz := Vector2(l, 16) if flat else Vector2(16, l)
		c.draw_texture_rect_region(RoomEnv.kit.tiles, Rect2(at, sz), Rect2(Vector2(k * 16, 0), sz))
		v += 16


# ─── Oggetti di scena ──────────────────────────────────────────────────

static func pillar_prop(w: World, ob: Dictionary, i: int) -> String:
	var t := String(_part_at(w, ob.x, ob.y).template)
	if t == ContrappesoView.ROOM:
		return ""  # Li disegna draw_pillar_extra.
	if ob.r < 8:
		return "axle_%d" % _cog if t == "ingranaggi" else "chandelier"
	match t:
		"castello": return "post"
		"cella", "bottega", "offertorio": return "winch"
		"cuspide": return "chandelier_lit"
		"reliquiario": return "clapper"
		"anticamera": return "chandelier"
	return "column_%d" % (i % 2)


## Le fiamme dell'ultimo lampadario: all'ingiù, poi dritte.
static func draw_pillar_extra(c: CanvasItem, w: World, ob: Dictionary, i: int) -> void:
	if ContrappesoView.here(w):
		ContrappesoView.draw_pillar(c, w, ob, i)
		return
	if pillar_prop(w, ob, i) != "chandelier_lit":
		return
	for k in 5:
		var a := (k + 0.5) / 5.0 * PI
		var x := roundi(ob.x + cos(a) * 13)
		var y := roundi(ob.y - 23 + sin(a) * 3.6)
		var h := 2 + (w.tick / 6 + k * 2) % 2
		if w.cleared:
			c.draw_rect(Rect2(x - 1, y - 8 - h, 2, h + 1), Color("#ffb040"))
			c.draw_rect(Rect2(x, y - 8 - h, 1, h), Color("#fffbe0"))
		else:
			c.draw_rect(Rect2(x - 1, y + 2, 2, h + 1), Color("#ffb040"))
			c.draw_rect(Rect2(x, y + 2, 1, h), Color("#fffbe0"))


static func prop_name(ob: Dictionary) -> String:
	if ob.prop == "gear":
		return "gear40_%d" % _cog
	return "%s%d_%d" % [ob.prop, int(ob.lead.w), int(ob.lead.variant)]


## Quanti pixel sobbalza un riparo: l'onda di un rintocco gli sta passando sotto.
static func hop(w: World, at: Dictionary) -> int:
	for t in w.tolls:
		var d: float = t.r - Vector2(at.x, at.y).distance_to(Vector2(t.x, t.y))
		if d > -4 and d < 22:
			return 2 if d < 10 else 1
	return 0


## La campana capovolta piena di pioggia: le gocce salgono. Dopo l'uso è asciutta.
static func draw_fountain(c: CanvasItem, w: World, f: Dictionary) -> void:
	WorldView._ellipse(c, f.x, f.y + 11, 13, 4, Color(RoomEnv.INK, 0.45))
	RoomEnv.prop(c, "font_1" if f.used else "font_0", f.x, f.y)
	if f.used:
		return
	var hi := Color(0.82, 0.9, 0.94, 0.7)
	c.draw_rect(Rect2(roundi(f.x - 8 + sin(w.tick * 0.07) * 4), roundi(f.y) - 12, 5, 1), hi)
	c.draw_rect(Rect2(roundi(f.x + 3 + cos(w.tick * 0.05) * 3), roundi(f.y) - 8, 4, 1), hi)
	for i in 4:
		var t := fmod(w.tick * 0.012 + i * 0.27, 1.0)
		c.draw_rect(Rect2(roundi(f.x - 10 + i * 7), roundi(f.y - 11 - t * t * 34), 1, 2), Color(0.75, 0.84, 0.9, 0.85 * (1 - t)))


## L'orologio: la lancetta lunga torna indietro e arriva a mezzanotte quando il tempo finisce; la corta le va dietro.
static func hand(w: World) -> float:
	if w.countdown_max <= 0:
		return 0.62
	var left := w.countdown
	if left > 0 and left <= LAST:
		left = ceili(left / 30.0) * 30
	return float(left) / w.countdown_max


static func _draw_clock(c: CanvasItem, w: World, x: float) -> void:
	var mid := Vector2(x + 16.5, 12)
	var k := hand(w)
	var late: bool = w.countdown > 0 and w.countdown <= LAST or w.countdown_max > 0 and w.countdown == 0 and not w.cleared
	for h in [[k * 0.5, 3.5, Color("#3c3038")], [k, 6.0, Color("#c0303f") if late else Color("#181014")]]:
		var d := Vector2(sin(h[0] * TAU), -cos(h[0] * TAU))
		for i in range(0, int(h[1]) + 1):
			c.draw_rect(Rect2((mid + d * i).floor(), Vector2.ONE), h[2])
	c.draw_rect(Rect2(mid.floor(), Vector2.ONE), Color("#dba070"))


# ─── A terra (strato ground, sotto i personaggi) ───────────────────────

static func draw_ground(c: CanvasItem, w: World, water: Node2D) -> void:
	if not w.pools.is_empty():
		WaterRipples.draw(water, w)
		water.modulate = RAIN
	var p := RoomEnv.plan(w)
	var step := w.tick / 30 * 4 + mini(3, w.tick % 30 / 3)
	_cog = posmod(step if w.cleared else -step, 4)
	for x in p.gears:
		RoomEnv.prop(c, "wgear0_%d" % _cog, x + 10, 11)
		RoomEnv.prop(c, "wgear1_%d" % (3 - _cog), x + 24, 12)
	for x in p.clocks:
		_draw_clock(c, w, x)
	if p.clocks.is_empty() and w.countdown_max > 0:
		c.draw_texture_rect_region(RoomEnv.kit.walls, Rect2(p.spare, 0, 32, 22), Rect2(int(RoomEnv.kit.info.walls.clock[0]) * 32, 0, 32, 22))
		_draw_clock(c, w, p.spare)
	if not w.cleared:
		_cleared_at = -1
	elif _cleared_at < 0 or _cleared_at > w.tick:
		_cleared_at = w.tick
	# Fiamme all'ingiù; a stanza vinta tornano dritte.
	for l in p.lamps:
		var up := 1 if not w.cleared else -1
		var h := 2 + (w.tick / 6 + int(l.x)) % 2
		c.draw_rect(Rect2(l.x - 2, l.y - 1, 3, 2), Color("#ffb040"))
		for i in h:
			c.draw_rect(Rect2(l.x - 1, l.y + up * (i + 1), 1, 1), Color("#ffe27a"))
		c.draw_rect(Rect2(l.x - 1, l.y, 1, 1), Color("#fffbe0"))
	if p.wind:
		# Raffiche: fili chiari che attraversano la loggia da sinistra a destra.
		for i in 7:
			var life := 150 + i * 17
			var n := (w.tick + i * 61) / life
			var t := float((w.tick + i * 61) % life) / life
			var y: float = w.ay0 + 14 + RoomEnv.h01(n * 3.1 + i * 7.7) * (w.ay1 - w.ay0 - 28)
			var x: float = w.ax0 + (t * 1.25 - 0.1) * (w.ax1 - w.ax0)
			var a := 0.13 * sin(t * PI)
			for k in 4:
				var x0 := clampf(x - k * 11, w.ax0, w.ax1)
				var x1 := clampf(x - k * 11 + 11, w.ax0, w.ax1)
				if x1 > x0:
					c.draw_rect(Rect2(roundi(x0), roundi(y + sin((x - k * 11) * 0.03 + i) * 4), roundi(x1 - x0), 1), Color(0.75, 0.82, 0.85, a * (1 - k * 0.22)))


## Polvere e schegge nell'aria (strato fx, sopra i personaggi): salgono; a stanza vinta ricadono e restano a terra, poi svaniscono.
static func draw_air(c: CanvasItem, w: World) -> void:
	var p := RoomEnv.plan(w)
	var H: float = w.ay1 - w.ay0 - 12
	var t := w.tick
	var fall := 0.0
	if w.cleared and _cleared_at >= 0 and _cleared_at <= w.tick:
		t = _cleared_at
		fall = 0.012 * (w.tick - _cleared_at) * (w.tick - _cleared_at)
	if fall > 900:
		return
	for i in p.dust.size():
		var q: Array = p.dust[i]
		var y: float = fposmod(q[0].y - t * q[1], H)
		var x: float = q[0].x + sin(t * 0.02 + i) * 2 + (fmod(t * 0.35, 1.0) if p.wind else 0.0)
		# Nasce dal pavimento e si perde in alto.
		var a: float = minf(1, minf(y, H - y) / 30.0) * (0.22 + 0.5 * q[1])
		y = minf(y + fall * (0.7 + q[1]), y + 40 + 30 * RoomEnv.h01(i))
		a *= clampf(1.6 - fall / 500.0, 0, 1)
		if y < H + 8:
			c.draw_rect(Rect2(roundi(x), roundi(w.ay0 + 6 + y), 2 if q[2] else 1, 1), Color(0.72, 0.7, 0.64, a))


# ─── Luci (strato additivo) ────────────────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var p := RoomEnv.plan(w)
	for l in p.lamps:
		var k := 0.92 + 0.08 * sin(w.tick * 0.31 + l.x)
		v._glow(c, v._glow_warm, l.x - 60, l.y - 40, Color(WARM, 0.6 * k))
		v._glow(c, v._glow40, l.x - 20, l.y - 20, Color(WARM, 0.55 * k))
	for x in p.shines:
		v._glow(c, v._glow_warm, x - 60, -30, Color(WARM, 0.5))
	for i in w.obstacles.size():
		var ob: Dictionary = w.obstacles[i]
		if not ob.has("prop") and not ob.has("chime") and not ob.has("npc") and ob.r >= 9 and pillar_prop(w, ob, i) == "chandelier_lit":
			var k := 0.92 + 0.08 * sin(w.tick * 0.31)
			v._glow(c, v._glow_warm, ob.x - 60, ob.y - 70, Color(WARM, 0.75 * k))
			v._glow(c, v._glow40, ob.x - 20, ob.y - 42, Color(WARM, 0.6 * k))
	if CampanoneView.here(w):
		CampanoneView.draw_lights(v, c, w)
	if ContrappesoView.here(w):
		ContrappesoView.draw_lights(v, c, w)
	if CarillonistaView.here(w):
		CarillonistaView.draw_lights(v, c, w)
	if OrologioView.here(w):
		OrologioView.draw_lights(v, c, w)
	if ScampanioView.here(w):
		ScampanioView.draw_lights(v, c, w)
	for x in p.skies:
		v._glow(c, v._glow40, x - 20, -2, Color(COLD, 0.2))
	if p.rails:
		# Il vuoto rischiara i bordi.
		for i in 5:
			var a := 0.035 * (1 - i / 5.0)
			c.draw_rect(Rect2(w.ax0, w.ay0, 6 + i * 7, w.ay1 - w.ay0), Color(COLD, a))
			c.draw_rect(Rect2(w.ax1 - 6 - i * 7, w.ay0, 6 + i * 7, w.ay1 - w.ay0), Color(COLD, a))
			c.draw_rect(Rect2(w.ax0, w.ay1 - 6 - i * 6, w.ax1 - w.ax0, 6 + i * 6), Color(COLD, a))
