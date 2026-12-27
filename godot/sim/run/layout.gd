class_name Layout
## Colonne, pozze, correnti e meccaniche di una stanza dal suo template, eventualmente specchiato
## (src/game/run/layout.ts). Ritorna un Dictionary con le chiavi della versione TS.

const CHIME_RADIUS := 9.0
const ORGAN_RADIUS := 8.0


## `gd`: aggiunge gli oggetti di scena di rooms_gd.json (non nella stanza di partenza, che resta quella di TS).
static func build(id: String, mirror: bool, gd := false) -> Dictionary:
	var t: Dictionary = GameData.ROOMS[id]
	var mx := func(x: float) -> float: return 2 * SimConst.CENTER_X - x if mirror else x
	var organs := []
	for o in t.get("organs", []):
		organs.append({"x": mx.call(o[0]), "y": float(o[1]), "pattern": o[2], "every": o[3], "offset": o[4], "nextFire": 0, "salvo": 0, "tuned": false})
	var chimes := []
	for c in t.get("chimes", []):
		chimes.append({"x": mx.call(c[0]), "y": float(c[1]), "every": c[2], "offset": c[3], "nextToll": 0})
	var silences := []
	for s in t.get("silence", []):
		silences.append({"x": mx.call(s[0]), "y": float(s[1]), "r": float(s[2]), "period": s[3], "offset": s[4], "from": 0, "until": INF})
	var obstacles := []
	for p in t.pillars:
		obstacles.append({"x": mx.call(p[0]), "y": float(p[1]), "r": float(p[2])})
	var props := []
	if gd and GameData.ROOMS_GD.has(id):
		props = GameData.ROOMS_GD[id].get("props", [])
	for g in props.size():
		obstacles.append_array(prop_circles(props[g], g, mx))
	for i in organs.size():
		obstacles.append({"x": organs[i].x, "y": organs[i].y, "r": ORGAN_RADIUS, "organ": i})
	for i in chimes.size():
		obstacles.append({"x": chimes[i].x, "y": chimes[i].y, "r": CHIME_RADIUS, "chime": i})
	var pools := []
	for p in t.pools:
		var pool := {"x": mx.call(p[0]), "y": float(p[1]), "rx": float(p[2]), "ry": float(p[3])}
		if p.size() > 4:
			pool.cut = float(p[4])
		pools.append(pool)
	var currents := []
	for c in t.currents:
		currents.append({
			"x": 2 * SimConst.CENTER_X - c[0] - c[2] if mirror else float(c[0]), "y": float(c[1]), "w": float(c[2]), "h": float(c[3]),
			"dx": -c[4] if mirror else float(c[4]), "dy": float(c[5]), "strength": float(c[6]),
		})
	var reward := {"x": mx.call(t.reward[0]), "y": float(t.reward[1])} if t.has("reward") else {"x": SimConst.CENTER_X, "y": SimConst.CENTER_Y}
	return {
		"organs": organs, "chimes": chimes, "crumble": t.get("crumble", 0), "countdown": t.get("countdown", 0),
		"silences": silences, "obstacles": obstacles, "pools": pools, "currents": currents,
		"waveEvery": t.get("waveEvery", 0), "reward": reward, "gd": not props.is_empty(),
	}


## Un oggetto lungo come fila di cerchi (la sim conosce solo ostacoli circolari). Ogni cerchio porta `prop`
## (tipo) e `group` (indice dell'oggetto); il primo ha `lead` con centro e misure, per disegnarlo una volta.
## pew: ["pew", x, y, lunghezza], 10 px di spessore, cerchi r 5 a passo ~7,5. tomb: ["tomb", x, y], 34×14, 3 cerchi r 7.
## rack: ["rack", x, y, lunghezza], rastrelliera del Canneto, misure della panca. pipe: ["pipe", x, y, lunghezza], canna caduta,
## idem. flask: ["flask", x, y, 40], staffa da fonderia, spessa 14. desk: ["desk", x, y, 40], banco della Biblioteca, idem. drawers: ["drawers", x, y, 40], schedario, idem.
## shelf: ["shelf", x, y, 48], scaffale basso, spesso 14. Campanile, spessi 14: beam (trave, 48), yoke (ceppo, 40), gear (ruota coricata, 40). table: ["table", x, y], 40×14. block: ["block", x, y, lunghezza, spessore], un mobile già dipinto nel fondale delle
## stanze dei boss: `low`, cioè ferma chi cammina ma non i proiettili.
static func prop_circles(p: Array, g: int, mx: Callable) -> Array:
	var kind: String = p[0]
	var cx: float = mx.call(float(p[1]))
	var cy := float(p[2])
	var length := float(p[3]) if p.size() > 3 else (40.0 if kind == "table" else 34.0)
	var thick := 10.0 if kind in ["pew", "rack", "pipe"] else (float(p[4]) if kind == "block" else 14.0)
	var r := thick / 2
	var n := 3
	if kind in ["pew", "rack", "pipe"]:
		n = roundi((length - thick) / 7.5) + 1
	elif kind == "block":
		n = roundi((length - thick) / (thick * 0.5)) + 1
	var out := []
	for i in n:
		var x := cx - length / 2 + r + (length - thick) * i / (n - 1)
		var c := {"x": x, "y": cy, "r": r, "prop": kind, "group": g}
		if kind == "block":
			c.low = true
		if i == 0:
			c.lead = {"x": cx, "y": cy, "w": length, "h": thick, "variant": int(p[1] + p[2]) % 3}
		out.append(c)
	return out


## Layout di una stanza della mappa (MapGen): una 1×1 è build(); una stanza grande cuce i template delle sue
## celle (n.parts), spostati di 480×270 per cella. Poi toglie gli ostacoli davanti alle porte.
static func build_room(n: Dictionary, gd := false) -> Dictionary:
	var l: Dictionary
	if n.parts.is_empty():
		l = build(n.template, n.mirror, gd)
	else:
		l = {}
		for k in n.parts.size():
			var part: Dictionary = n.parts[k]
			var p := build(part.template, part.mirror, gd)
			var ox := float(part.dx) * MapGen.CELL_W
			var oy := float(part.dy) * MapGen.CELL_H
			for key in ["organs", "chimes", "silences", "pools", "currents"]:
				for o in p[key]:
					o.x += ox
					o.y += oy
			var organ0: int = l.organs.size() if k > 0 else 0
			var chime0: int = l.chimes.size() if k > 0 else 0
			for o in p.obstacles:
				o.x += ox
				o.y += oy
				if o.has("organ"):
					o.organ += organ0
				if o.has("chime"):
					o.chime += chime0
				if o.has("group"):
					o.group += 1000 * k
				if o.has("lead"):
					o.lead.x += ox
					o.lead.y += oy
			if k == 0:
				l = p
				continue
			for key in ["organs", "chimes", "silences", "pools", "currents", "obstacles"]:
				l[key].append_array(p[key])
			l.gd = l.gd or p.gd
	var points := []
	for d in n.doors:
		if not d.dead:
			points.append(MapGen.entry_pos(n, d))
	clear_doorways(l, points)
	return l


## Le porte restano libere: via colonne e oggetti di scena (interi) a meno di 28 px dal passaggio.
## Organi e campane restano: sono macchine della stanza, non arredi.
static func clear_doorways(l: Dictionary, points: Array) -> void:
	var groups := {}
	var near := {}
	for i in l.obstacles.size():
		var o: Dictionary = l.obstacles[i]
		if o.has("organ") or o.has("chime"):
			continue
		for pt in points:
			if Vector2(o.x, o.y).distance_to(pt) < o.r + 28:
				near[i] = true
				if o.has("group"):
					groups[o.group] = true
	var keep := []
	for i in l.obstacles.size():
		var o: Dictionary = l.obstacles[i]
		if near.has(i) or (o.has("group") and groups.has(o.group)):
			continue
		keep.append(o)
	l.obstacles = keep
