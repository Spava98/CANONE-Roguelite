class_name CannetoEnv
## Pelle del Canneto d'Ottone per RoomEnv (docs/plan/canneto-art.md): fonderia fredda di fuliggine, luce dai forni, canne che
## vibrano sul battito, condotti d'ottone dalla consolle alle canne. Arte da art/aseprite/canneto_env.lua.
## Ogni stanza ha il suo tema in THEMES; quelle dei boss usano la fonderia generica finché non hanno il loro fondale.

const HOT := Color("#ffb040")
const TUNED := Color("#6fd6ff")
const STEAM := Color("#b4bcd0")
## Dove corre il condotto orizzontale che esce dalla consolle, sotto la parete alta.
const TRUNK := 18.0

## Tema di ogni stanza: `wall` pezzi della parete alta a posto fisso (0–13), `pool` da cui pescare gli altri, poi le
## frequenze sul pavimento: canne basse ai bordi (`edge`) e ovunque (`sprout`), verderame, ottone nelle fughe, grate.
const DEFAULT := {"wall": {1: "furnace", 11: "furnace", 0: "reeds", 13: "reeds"}, "pool": ["plain", "pipes", "chains", "arch", "drip", "plain"],
	"edge": 0.3, "sprout": 0.0, "verd": 0.0, "brass": 0.025, "grate": 0.012}
const THEMES := {
	"canneto": {"wall": {4: "furnace", 10: "furnace"}, "pool": ["reeds", "reeds", "reeds", "drip", "plain"], "edge": 0.75, "sprout": 0.5, "verd": 0.06},
	"fanfara": {"wall": {2: "uniforms", 3: "uniforms", 4: "stands", 9: "stands", 10: "uniforms", 11: "uniforms", 0: "furnace", 13: "furnace"}, "pool": ["tools", "plain", "stands", "plain"], "edge": 0.1},
	"mantici": {"wall": {1: "bellows", 2: "bellows", 4: "furnace", 9: "furnace", 11: "bellows", 12: "bellows"}, "pool": ["pipes", "plain", "bellows"], "edge": 0.12},
	"tubi": {"wall": {3: "pipes", 4: "pipes", 5: "pipes", 8: "pipes", 9: "pipes", 10: "pipes", 1: "furnace", 12: "furnace"}, "pool": ["pipes", "pipes", "drip"], "edge": 0.18, "brass": 0.06, "verd": 0.05},
	"registro": {"wall": {3: "stops", 4: "stops", 5: "stops", 8: "stops", 9: "stops", 10: "stops", 1: "furnace", 12: "furnace"}, "pool": ["plain", "pipes", "arch"], "edge": 0.12},
	"cassa": {"wall": {2: "moulds", 3: "moulds", 5: "furnace", 8: "furnace", 10: "moulds", 11: "moulds"}, "pool": ["moulds", "tools", "chains"], "edge": 0.06, "grate": 0.02},
	"pedaliera": {"wall": {2: "furnace", 11: "furnace", 4: "stops", 9: "stops"}, "pool": ["pipes", "plain", "chains", "arch"], "edge": 0.18},
	"consolle": {"pool": ["plain", "pipes", "bellows", "tools", "arch", "drip", "plain"]},
	"bottega": {"wall": {2: "tools", 3: "tools", 4: "furnace", 9: "furnace", 10: "tools", 11: "tools"}, "pool": ["tools", "plain", "moulds"], "edge": 0.1},
	"fonte": {"wall": {3: "drip", 5: "drip", 8: "drip", 10: "drip", 1: "arch", 12: "arch"}, "pool": ["drip", "reeds", "plain"], "edge": 0.6, "verd": 0.22, "grate": 0.0},
	"evento": {"wall": {3: "furnace", 10: "furnace"}, "pool": ["arch", "plain", "chains", "reeds"], "edge": 0.35},
	"offertorio": {"wall": {4: "furnace", 5: "chains", 8: "chains", 9: "furnace"}, "pool": ["plain", "arch", "moulds"], "edge": 0.1},
	"reliquiario": {"wall": {2: "furnace", 11: "furnace", 4: "uniforms", 9: "uniforms"}, "pool": ["plain", "arch"], "edge": 0.08},
	"segreta": {"wall": {2: "arch", 11: "arch", 6: "drip"}, "pool": ["reeds", "drip", "plain", "arch"], "edge": 0.7, "sprout": 0.1, "verd": 0.2, "grate": 0.0},
	"anticamera": {"wall": {2: "furnace", 4: "furnace", 9: "furnace", 11: "furnace"}, "pool": ["chains", "plain"], "edge": 0.05, "grate": 0.03},
}

## La fonderia dell'Ottonaio è dipinta (ottonaio_room.lua): qui restano forni, mantici, vapore e il filo d'acqua.
const FOUNDRY := {"fires": [128.0, 320.0], "bellows": [48.0, 368.0], "steam": [Vector2(410, 20), Vector2(442, 20), Vector2(120, 140), Vector2(362, 142), Vector2(60, 214), Vector2(426, 206)],
	"grates": [], "reeds": [], "drip": Vector2(34, 36), "desks": {}, "side": [], "pedals": [], "rails": []}

## La torretta del Trombettiere è dipinta (trombettiere_room.lua): all'aperto, solo vapore oltre il parapetto.
const TOWER := {"fires": [], "bellows": [], "steam": [Vector2(6, 90), Vector2(474, 60), Vector2(472, 200), Vector2(8, 220), Vector2(150, 266), Vector2(330, 266)],
	"grates": [], "reeds": [], "drip": Vector2(-90, -90), "desks": {}, "side": [], "pedals": [], "rails": []}

## L'organo crollato del Ventilabro è dipinto (ventilabro_room.lua): l'aria la disegna VentilabroView.
const ORGAN := {"fires": [], "bellows": [], "steam": [], "grates": [], "reeds": [], "drip": Vector2(-90, -90), "desks": {}, "side": [], "pedals": [], "rails": []}

## La sala delle caldaie è dipinta (timpanista_room.lua): forni e canne li accende TimpanistaView.
const BOILERS := {"fires": [], "bellows": [], "steam": [], "grates": [], "reeds": [], "drip": Vector2(-90, -90), "desks": {}, "side": [], "pedals": [], "rails": []}

## La piazza d'armi è dipinta (fanfara_room.lua): i lampioni li accende FanfaraView.
const SQUARE := {"fires": [], "bellows": [], "steam": [], "grates": [], "reeds": [], "drip": Vector2(-90, -90), "desks": {}, "side": [], "pedals": [], "rails": []}

static var _organ: Texture2D


static func covers(_w: World) -> bool:
	return true


## Vasche con le onde vere (bottega, segreta).
static func has_water(w: World) -> bool:
	return w != null and w.mode == "run" and not w.pools.is_empty() and active(w)


static func active(w: World) -> bool:
	return w != null and not w.biome.is_empty() and w.biome.id == "canneto" and RoomEnv.active(w)


static func load_kit() -> Dictionary:
	var dir := RoomEnv.DIR
	_organ = load(dir + "canneto_organ.png")
	return {
		"tiles": load(dir + "canneto_tiles.png"), "walls": load(dir + "canneto_walls.png"), "props": load(dir + "canneto_props.png"),
		"info": JSON.parse_string(FileAccess.get_file_as_string(dir + "canneto_env.json")),
		"rooms": {"rooms": {"boss_ottonaio": {"windows": [], "candles": [], "plan": FOUNDRY}, "boss_trombettiere": {"windows": [], "candles": [], "plan": TOWER}, "boss_ventilabro": {"windows": [], "candles": [], "plan": ORGAN}, "boss_timpanista": {"windows": [], "candles": [], "plan": BOILERS}, "boss_fanfara": {"windows": [], "candles": [], "plan": SQUARE}}, "props": {}}, "boss_props": null,
		"frame": Color("#080a10"), "void": Color("#0c0e14"),
		"jamb": [Color("#8a6654"), Color("#4a3638"), Color("#30242c")], "gate": [Color("#866838"), Color("#dabe74")],
		"bricks": [Color("#4a3638"), Color("#5a4240"), Color("#3c2c32"), Color("#6a4c44")], "mortar": Color("#1c1620"),
		"rubble": [Color("#4a3638"), Color("#30242c"), Color("#6a4c44")], "reed_gate": true,
		"lock": [Color("#866838"), Color("#725830"), Color("#9a7a42"), Color("#30262a"), Color("#3e4a68"), Color("#a0b8c0")],
	}


## Il tema del modello `t`, con i valori comuni dove non dice nulla.
static func theme(t: String) -> Dictionary:
	return (THEMES.get(t, {}) as Dictionary).merged(DEFAULT)


## La parte (cella 480×270) che contiene il punto: nelle stanze grandi ognuna tiene il suo tema.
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
	# Verderame dove gocciola l'acqua della Navata e attorno alle vasche, fuliggine attorno a incudini e crogioli.
	var drip := Vector2(X0 + 16 * r.int_below(int((X1 - X0) / 16)), Y0 + 32 + r.int_below(int(Y1 - Y0) - 64))
	var themes := {}
	for pt in RoomEnv.parts(w):
		themes[pt.template] = theme(pt.template)
	var solid: Array = w.obstacles.filter(func(o): return not o.has("organ") and not o.has("prop") and not o.has("npc"))
	var cells := []
	var grates := []
	var y := Y0
	while y < Y1:
		var x := X0
		while x < X1:
			var at := Vector2(x + 8, y + 8)
			var part := _part_at(w, at.x, at.y)
			var th: Dictionary = themes[part.template]
			var edge: bool = y == Y0 or x == X0 or x + 16 >= X1 or y + 16 >= Y1
			# Canneto: più ci si allontana dal sentiero (le due mediane, dove stanno le porte), più canne spuntano.
			var wild: float = 0.0
			if th.sprout > 0:
				var lx := absf(fposmod(at.x, MapGen.CELL_W) - SimConst.CENTER_X)
				var ly := absf(fposmod(at.y, MapGen.CELL_H) - SimConst.CENTER_Y)
				wild = th.sprout * clampf((minf(lx, ly * 1.6) - 40) / 100.0, 0, 1)
			var name := "clean"
			var roll := r.next()
			var kind := r.next()
			if (at.distance_to(drip) < 34 or RoomEnv.in_pool(w, at.x, at.y, 14)) and roll < 0.75:
				name = "verd"
			elif roll < 0.7 and solid.any(func(o): return at.distance_to(Vector2(o.x, o.y)) < 24):
				name = "verd" if part.template in ["canneto", "fonte", "segreta"] else "soot"
			elif roll < (th.edge if edge else wild):
				name = "sprout"
			elif kind < th.verd:
				name = "verd"
			elif kind < th.verd + 0.06:
				name = "cracked"
			elif kind < th.verd + 0.06 + th.brass:
				name = "brass"
			elif kind < th.verd + 0.22 + th.brass:
				name = "worn"
			elif kind > 1.0 - th.grate and not edge:
				name = "grate"
				grates.append(at)
			cells.append([x, y, RoomEnv.pick(r, name)])
			x += 16
		y += 16
	# Parete alta: ogni cella larga 480 px (15 pezzi) segue il suo tema.
	var n := int((X1 - X0) / 32)
	var walls := []
	var fires := []
	var bellows := []
	var steam := []
	var desks := {}
	var info: Dictionary = RoomEnv.kit.info.wallInfo
	var fixed := {}
	for pt in RoomEnv.parts(w):
		if int(pt.dy) != 0:
			continue
		var i0 := int(pt.dx) * 15
		var wall: Dictionary = themes[pt.template].wall
		if pt.template == "consolle":
			# La consolle prende tre pezzi al centro, o a sinistra se in mezzo c'è una porta.
			var dk := 2 if RoomEnv.near_door(w, X0 + (i0 + 6) * 32) or RoomEnv.near_door(w, X0 + (i0 + 5) * 32) else 5
			desks[int(pt.dx)] = X0 + (i0 + dk + 1) * 32 + 16
			wall = {dk - 1: "stops", dk: "keys_l", dk + 1: "keys_m", dk + 2: "keys_r", dk + 3: "stops", 0: "reeds", 13: "reeds",
				(1 if dk > 2 else 9): "furnace", 11: "furnace"}
		for k in wall:
			fixed[i0 + int(k)] = wall[k]
	for i in n:
		var wx := X0 + i * 32
		var th: Dictionary = themes[_part_at(w, wx + 16, Y0).template]
		var name: String = fixed.get(i, "")
		if name == "":
			name = r.pick(th.pool)
		if RoomEnv.near_door(w, wx):
			name = "plain"
		# Dei due disegni del mantice il piano tiene quello disteso; quello compresso arriva col battito.
		var k: int = int(RoomEnv.kit.info.walls.bellows[0]) if name == "bellows" else RoomEnv.pick_wall(r, name)
		walls.append([wx, k])
		var inf: Dictionary = info.get(str(k), {})
		if inf.has("fire"):
			fires.append(wx + float(inf.fire))
		if name == "bellows":
			bellows.append(wx)
		if inf.has("steam"):
			steam.append(Vector2(wx + float(inf.steam), Y0 + 2))
	for i in 5 * RoomEnv.parts(w).size():
		steam.append(Vector2(r.range_f(X0 + 20, X1 - 20), r.range_f(Y0 + 40, Y1 - 12)))
	# Oggetti lunghi di ottone: il vapore esce dalle giunture.
	for o in w.obstacles:
		if o.get("prop", "") == "pipe" and o.has("lead"):
			steam.append(Vector2(o.lead.x + 9, o.lead.y - 6))
	# Mantici enormi nei muri laterali (sala dei mantici), sopra e sotto la porta: soffiano nelle due canne.
	var side := []
	var pedals := []
	var rails := []
	for pt in RoomEnv.parts(w):
		var ox := int(pt.dx) * MapGen.CELL_W
		var oy := int(pt.dy) * MapGen.CELL_H
		match pt.template:
			"mantici":
				for sy in [76.0, 200.0]:
					if ox == 0:
						side.append([X0 - 15, oy + sy, false])
					if ox + MapGen.CELL_W > X1:
						side.append([X1 + 15, oy + sy, true])
			"pedaliera":
				for i in 8:
					pedals.append(Vector2(ox + 184 + i * 16, oy + 212))
			"cassa":
				rails.append(Rect2(ox + 64, oy + 172, 352, 16))
				rails.append(Rect2(ox + 64, oy + 88, 352, 16))
	# Ciuffi di canne sui muri laterali e in basso, lontano dalle porte. Stanno fuori dall'arena: non si confondono coi ripari.
	var reeds := []
	var spots := []
	for i in int((Y1 - Y0) / 32):
		spots.append(Vector2(X0 - 7, Y0 + 32 + i * 32))
		spots.append(Vector2(X1 + 7, Y0 + 32 + i * 32))
	for i in int((X1 - X0) / 34):
		spots.append(Vector2(X0 + 16 + i * 34, Y1 + 23))
	for s in spots:
		var free: bool = w.node.get("doors", []).all(func(d): return MapGen.door_pos(w.node, d).distance_to(s) > 46)
		free = free and side.all(func(b): return absf(b[0] - s.x) > 24 or absf(b[1] - s.y + 12) > 50)
		if free and r.chance(clampf(0.25 + themes[_part_at(w, s.x, minf(s.y, Y1)).template].edge, 0, 0.9)):
			reeds.append([s, r.int_below(3)])
	return {"cells": cells, "walls": walls, "fires": fires, "bellows": bellows, "steam": steam, "grates": grates, "reeds": reeds,
		"drip": drip, "desks": desks, "side": side, "pedals": pedals, "rails": rails}


# ─── Condotti: da dove arriva l'aria a ogni canna ──────────────────────

## Il percorso dell'aria verso la canna `o`, secondo la stanza; vuoto dove le canne crescono da sole.
static func _duct_path(w: World, p: Dictionary, o: Dictionary) -> PackedVector2Array:
	var pt := _part_at(w, o.x, o.y)
	var ox := int(pt.dx) * MapGen.CELL_W
	var oy := int(pt.dy) * MapGen.CELL_H
	var at := Vector2(o.x, o.y)
	match pt.template:
		"consolle":
			if p.desks.has(int(pt.dx)) and oy == 0:
				var ty: float = w.ay0 + TRUNK
				var dx: float = p.desks[int(pt.dx)]
				return PackedVector2Array([Vector2(dx, w.ay0), Vector2(dx, ty), Vector2(o.x, ty), at])
		"mantici":
			# Dal mantice in alto sul muro più vicino, se quel muro c'è.
			var left: bool = o.x - ox < SimConst.CENTER_X
			if (left and ox == 0) or (not left and ox + MapGen.CELL_W > w.ax1):
				return PackedVector2Array([Vector2(w.ax0 if left else w.ax1, oy + 76), Vector2(o.x, oy + 76), at])
		"tubi", "registro":
			if oy == 0 and o.y > 150:
				# In `tubi` sopra la canna bassa c'è una colonna: il condotto le gira attorno, dal lato esterno.
				var out: float = o.x + (34 if o.x - ox > SimConst.CENTER_X else -34)
				return PackedVector2Array([Vector2(out, w.ay0), Vector2(out, o.y), at])
			if oy == 0:
				return PackedVector2Array([Vector2(o.x, w.ay0), at])
		"pedaliera":
			var from := 180.0 if o.x - ox < SimConst.CENTER_X else 300.0
			return PackedVector2Array([Vector2(ox + from, oy + 224), Vector2(o.x, oy + 224), at])
	return PackedVector2Array()


static func draw_floor_extra(c: CanvasItem, w: World, p: Dictionary) -> void:
	var tex: Texture2D = RoomEnv.kit.tiles
	var tiles: Dictionary = RoomEnv.kit.info.tiles
	RoomEnv.draw_pools(c, w)
	# Binari del carrello, coi respingenti ai due capi.
	for rl in p.rails:
		for x in range(int(rl.position.x), int(rl.end.x), 16):
			var last: bool = x + 16 >= rl.end.x
			var first: bool = x == int(rl.position.x)
			var k := int(tiles.rail_end[0] if last or first else tiles.rail[0]) * 16
			# Solo la fascia del binario: sopra e sotto resta il pavimento della stanza.
			c.draw_texture_rect_region(tex, Rect2(x, rl.position.y + 2, -16 if first else 16, 12), Rect2(k, 2, 16, 12))
	var tv := int(tiles.duct_v[0]) * 16
	var th := int(tiles.duct_h[0]) * 16
	var joints := []
	for pt in RoomEnv.parts(w):
		var o := Vector2(int(pt.dx) * MapGen.CELL_W, int(pt.dy) * MapGen.CELL_H)
		match pt.template:
			"fanfara":
				_draw_march(c, o)
			"registro":
				# Anelli d'ottone incassati attorno alla canna maggiore.
				for rad in [30, 46]:
					WorldView._ring(c, o.x + 240, o.y + 130, rad + 1, Color("#080a10"))
					WorldView._ring(c, o.x + 240, o.y + 130, rad, Color("#58432c"))
	for o in w.organs:
		var pts := _duct_path(w, p, o)
		for i in pts.size() - 1:
			var a := pts[i].min(pts[i + 1])
			var b := pts[i].max(pts[i + 1])
			if a.y == b.y:
				for x in range(int(a.x), int(b.x), 16):
					var l := minf(16, b.x - x)
					c.draw_texture_rect_region(tex, Rect2(x, a.y - 3, l, 6), Rect2(th, 5, l, 6))
			else:
				for y in range(int(a.y), int(b.y), 16):
					var l := minf(16, b.y - y)
					c.draw_texture_rect_region(tex, Rect2(a.x - 3, y, 6, l), Rect2(tv + 5, 0, 6, l))
		if pts.size() > 2:
			joints.append_array(pts.slice(1, -1))
	# Giunti sopra gli incroci.
	for q in joints:
		c.draw_rect(Rect2(q.x - 4, q.y - 4, 8, 8), RoomEnv.INK)
		c.draw_rect(Rect2(q.x - 3, q.y - 3, 6, 6), Color("#58432c"))
		c.draw_rect(Rect2(q.x - 3, q.y - 3, 6, 1), Color("#b4924c"))
		c.draw_rect(Rect2(q.x - 1, q.y - 1, 2, 2), Color("#30262a"))


## Segni di marcia della banda: impronte di gesso consumate, in fila per due, che girano attorno al podio.
static func _draw_march(c: CanvasItem, o: Vector2) -> void:
	for i in 52:
		var a := TAU * i / 52.0
		if RoomEnv.h01(i * 3.1) < 0.22:
			continue
		var rad := 1.0 if i % 2 == 0 else 0.93
		var q := o + Vector2(240 + cos(a) * 96 * rad, 138 + sin(a) * 74 * rad)
		var flat_step := absf(sin(a)) > 0.7
		c.draw_rect(Rect2(roundi(q.x), roundi(q.y), 4 if flat_step else 2, 2 if flat_step else 4), Color(0.7, 0.72, 0.76, 0.22))


# ─── Oggetti di scena ──────────────────────────────────────────────────

## Il disegno di un ostacolo tondo secondo la stanza e il raggio.
static func pillar_prop(w: World, ob: Dictionary, i: int) -> String:
	var rad: float = ob.r
	if rad >= 10:
		return "gramophone"
	match String(_part_at(w, ob.x, ob.y).template):
		"canneto":
			return "wild_%d" % (i % 3)
		"consolle":
			return "anvil_%d" % (i % 2)
		"fanfara", "bottega", "offertorio", "anticamera":
			return "crucible"
		"fonte":
			return "column_m_1"
		"evento":
			return "wild_%d" % (i % 3) if i % 2 else "column_m_1"
		"segreta":
			return "column_s_1"
		"mantici", "tubi":
			return "column_m_%d" % (i % 2)
	return "column_s_0" if rad < 8 else "column_m_0"


static func prop_name(ob: Dictionary) -> String:
	return "%s%d_%d" % [ob.prop, int(ob.lead.w), int(ob.lead.variant)]


## La canna d'organo nei suoi stati: riposo (un tremito sul battito), carica, salva, accordata.
static func draw_organ(c: CanvasItem, w: World, o: Dictionary) -> void:
	if o.has("sown"):
		OttonaioView.draw_cane(c, w, o)
		return
	var k := 0.0 if w.cleared else EnvSys.organ_warn(w, o)
	var since: int = w.tick - (int(o.nextFire) - int(o.every) * T.beat_ticks)
	if o.has("called"):
		since = w.tick - int(o.last)  # Canne d'allarme: suonano solo quando lui soffia.
	var fired: bool = int(o.salvo) > 0 and since >= 0 and since < 16
	var col := 0
	if o.tuned:
		col = 6 + (w.tick / 15) % 2
	elif k > 0:
		col = 2 + mini(2, int(k * 3))
	elif fired and since < 7:
		col = 5
	elif w.tick % T.beat_ticks < 5:
		col = 1
	var info: Dictionary = RoomEnv.kit.info.organ
	var row: int = maxi(0, info.rows.find(o.pattern))
	var at := Vector2(roundi(o.x - info.ax), roundi(o.y - info.ay))
	WorldView._ellipse(c, o.x, o.y + 5, 15, 5, Color(RoomEnv.INK, 0.5))
	c.draw_texture_rect_region(_organ, Rect2(at.x, at.y, info.w, info.h), Rect2(col * info.w, row * info.h, info.w, info.h))
	if RoomEnv.kit.has("organ_off") and k <= 0 and not fired:
		# Nel Silenzio sono spente finché il loro ricordo dorme; il preavviso è sempre a colori.
		c.draw_texture_rect_region(RoomEnv.kit.organ_off, Rect2(at.x, at.y, info.w, info.h), Rect2(col * info.w, row * info.h, info.w, info.h), Color(1, 1, 1, 1 - SilenzioEnv.wake(w, 1)))
	# La canna che mira ha un perno: la tacca gira verso il bersaglio anche a riposo.
	if o.pattern == "mira" and not o.tuned:
		var a := atan2(w.player.y - o.y, w.player.x - o.x)
		c.draw_rect(Rect2(roundi(o.x + cos(a) * 8) - 1, roundi(o.y + 1 + sin(a) * 3), 3, 2), Color("#f8e8b0"))
	# Sbuffo dopo la salva: tre nuvolette che salgono dalle bocche.
	if fired:
		for m in [[-8, -20], [0, -32], [8, -24]]:
			_puff(c, o.x + m[0], o.y + m[1] - since * 0.5, since / 16.0, 0.6)


## Nuvoletta di vapore di `t` 0..1: si allarga e svanisce.
static func _puff(c: CanvasItem, x: float, y: float, t: float, a: float) -> void:
	var s := 2 + int(t * 3)
	var col := Color(STEAM, a * (1 - t))
	c.draw_rect(Rect2(roundi(x) - s, roundi(y) - s / 2, s * 2, s), col)
	c.draw_rect(Rect2(roundi(x) - s / 2, roundi(y) - s, s, s * 2), col)


# ─── Il battito (strato ground, sotto i personaggi) ────────────────────

static func draw_ground(c: CanvasItem, w: World, water: Node2D) -> void:
	if not w.pools.is_empty():
		WaterRipples.draw(water, w)
	var p := RoomEnv.plan(w)
	var phase: int = w.tick % T.beat_ticks
	var beat: int = w.tick / T.beat_ticks
	# Mantici compressi nella prima parte del battito.
	if phase < 9:
		var k := int(RoomEnv.kit.info.walls.bellows[1])
		for wx in p.bellows:
			c.draw_texture_rect_region(RoomEnv.kit.walls, Rect2(wx, 0, 32, 22), Rect2(k * 32, 0, 32, 22))
	# Mantici laterali: uno si svuota mentre l'altro si riempie. La bocca guarda sempre la stanza.
	for i in p.side.size():
		var sb: Array = p.side[i]
		var f := 1 if (phase < 12) == (beat % 2 == i % 2) else 0
		var rr: Array = RoomEnv.kit.info.props["side_bellows_%d" % f]
		var dst := Rect2(sb[0] - rr[4] - 0.0, sb[1] - rr[5], rr[2], rr[3])
		if sb[2]:
			dst = Rect2(sb[0] - rr[2] + rr[4], dst.position.y, -rr[2], rr[3])
		c.draw_texture_rect_region(RoomEnv.kit.props, dst, Rect2(rr[0], rr[1], rr[2], rr[3]))
	# Pedali: a ogni battito se ne abbassa uno, come se qualcuno camminasse.
	for i in p.pedals.size():
		var walk: int = [0, 3, 1, 5, 2, 6, 4, 7][beat % 8]
		RoomEnv.prop(c, "pedal_%d" % (1 if i == walk and phase < 18 else 0), p.pedals[i].x, p.pedals[i].y)
	for i in p.reeds.size():
		var rd: Array = p.reeds[i]
		RoomEnv.prop(c, "reeds_%d_%d" % [rd[1], 1 if (phase + i * 2) % T.beat_ticks < 6 else 0], rd[0].x, rd[0].y)
	# L'aria corre nel condotto durante la carica: arriva alla canna quando spara.
	if not w.cleared:
		for o in w.organs:
			var k := EnvSys.organ_warn(w, o)
			var pts := _duct_path(w, p, o)
			if k > 0 and not pts.is_empty():
				_draw_air(c, pts, k, TUNED if o.tuned else HOT)
	# Sbuffi dal pavimento e dai tubi, sempre appena dopo un battito, a turno.
	for i in p.steam.size():
		if (beat + i) % 4 != 0 or phase > 24:
			continue
		var s: Vector2 = p.steam[i]
		for q in 3:
			var t := clampf((phase - q * 3) / 18.0, 0, 1)
			if t > 0 and t < 1:
				_puff(c, s.x + (q - 1) * 3 + t * 2, s.y - t * 12, t, 0.2)
	# L'acqua della Navata: una goccia ogni due battiti, che evapora dove cade.
	var d: Vector2 = p.drip + Vector2(8, 0)
	var dt: int = w.tick % (T.beat_ticks * 2)
	if dt < 14:
		c.draw_rect(Rect2(d.x, d.y - 40 + dt * 40 / 14.0, 1, 3), Color("#86cfcf", 0.7))
	elif dt < 34:
		var t := (dt - 14) / 20.0
		c.draw_rect(Rect2(d.x - 2 - t * 3, d.y, 5 + t * 6, 1), Color("#86cfcf", 0.5 * (1 - t)))
		_puff(c, d.x, d.y - 3 - t * 9, t, 0.22)


## Un tratto di luce lungo il percorso, con la testa a `k` della lunghezza.
static func _draw_air(c: CanvasItem, pts: PackedVector2Array, k: float, col: Color) -> void:
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var head := total * k
	var at := 0.0
	for i in pts.size() - 1:
		var l := pts[i].distance_to(pts[i + 1])
		var a := maxf(at, head - 44)
		var b := minf(at + l, head)
		if b > a and l > 0:
			var dir := (pts[i + 1] - pts[i]) / l
			var u := pts[i] + dir * (a - at)
			var v := pts[i] + dir * (b - at)
			c.draw_line(u, v, Color(col, 0.35), 4.0)
			c.draw_line(u, v, Color(col, 0.8), 2.0)
		at += l


# ─── Luci (strato props_add, additivo) ─────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var p := RoomEnv.plan(w)
	var pulse := 1.0 - 0.3 * clampf((w.tick % T.beat_ticks) / 20.0, 0, 1)
	for x in p.fires:
		var fl := pulse * (0.93 + 0.07 * sin(w.tick * 0.4 + x))
		v._glow(c, v._glow_warm, x - 60, w.ay0 - 48, Color(1, 0.5, 0.2, 0.42 * fl))
		v._glow(c, v._glow40, x - 20, w.ay0 - 26, Color(1, 0.6, 0.25, 0.5 * fl))
	for g in p.grates:
		v._glow(c, v._glow16, g.x - 8, g.y - 8, Color(1, 0.5, 0.2, 0.28 * pulse))
	v._glow(c, v._glow40, p.drip.x - 12, p.drip.y - 20, Color(0.3, 0.6, 0.75, 0.22))
	OttonaioView.draw_lights(v, c, w)
	TrombettiereView.draw_lights(v, c, w)
	VentilabroView.draw_lights(v, c, w)
	TimpanistaView.draw_lights(v, c, w)
	FanfaraView.draw_lights(v, c, w)
	if w.cleared:
		return
	for o in w.organs:
		var k := EnvSys.organ_warn(w, o)
		if o.tuned:
			v._glow(c, v._glow40, o.x - 20, o.y - 36, Color(TUNED, 0.6))
		elif k > 0:
			v._glow(c, v._glow40, o.x - 20, o.y - 30, Color(1, 0.55, 0.2, 0.55 * k))
