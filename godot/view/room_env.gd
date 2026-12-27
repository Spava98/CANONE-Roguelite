class_name RoomEnv
## Ambiente dipinto delle stanze, uguale per tutti i livelli rifatti: come si compone una stanza (pavimento, pareti, porte in
## tutti gli stati, ostacoli). Che aspetto ha ogni livello, e le sue regole (acqua, battito), lo dice la sua «pelle»:
## NavataEnv, CannetoEnv, BibliotecaEnv, CampanileEnv, SilenzioEnv. Il resto dei livelli resta al disegno semplice di world_view.gd.
## Una pelle ha: covers(w), load_kit(), build_plan(w, r), draw_floor_extra(c, w, p), pillar_prop(w, ob, i), prop_name(ob).
## Tutto qui è solo vista: nessuna estrazione dagli stream della sim (si usa un Rng proprio per stanza).

const DIR := "res://assets/env/"
const INK := Color("#080a14")

## Immagini, rettangoli e colori della pelle in uso; lo aggiorna active(), che chi disegna chiama sempre per prima.
static var kit := {}
static var _kits := {}
static var _backdrops := {}
static var _plan := {}
static var _plan_key := ""
static var _door_open := {}


static func skin(w: World) -> GDScript:
	match w.biome.id:
		"navata": return NavataEnv
		"canneto": return CannetoEnv
		"biblioteca": return BibliotecaEnv
		"campanile": return CampanileEnv
		"silenzio": return SilenzioEnv
	return null


static func active(w: World) -> bool:
	if w == null or w.mode != "run" or w.node.is_empty():
		return false
	var s := skin(w)
	return s != null and s.covers(w) and _use(w)


## Prende le immagini del livello, anche per una stanza che la pelle non copre ancora.
static func _use(w: World) -> bool:
	var s := skin(w)
	if s == null:
		return false
	if not _kits.has(w.biome.id):
		_kits[w.biome.id] = s.load_kit()
	kit = _kits[w.biome.id]
	return true


static func template(w: World) -> String:
	return String(w.node.get("template", ""))


## Il fondale dipinto della stanza di un boss (o un suo strato: `_lit`, `_water`), null per le altre stanze.
static func backdrop(w: World, layer := "") -> Texture2D:
	var t := template(w)
	if not kit.rooms.rooms.has(t):
		return null
	var file := t + layer
	if not _backdrops.has(file):
		_backdrops[file] = load(DIR + file + ".png") if ResourceLoader.exists(DIR + file + ".png") else null
	return _backdrops[file]


## Le celle della stanza con il loro modello: una sola nelle stanze 1×1 (dove `parts` è vuoto).
static func parts(w: World) -> Array:
	var list: Array = w.node.get("parts", [])
	if list.is_empty():
		return [{"template": template(w), "dx": 0, "dy": 0}]
	return list


# ─── Piano della stanza (scelte casuali fisse per stanza) ──────────────

static func pick(r: Rng, name: String) -> int:
	return int(r.pick(kit.info.tiles[name]))


static func pick_wall(r: Rng, name: String) -> int:
	return int(r.pick(kit.info.walls[name]))


static func in_pool(w: World, x: float, y: float, grow: float) -> bool:
	for p in w.pools:
		var dx: float = (x - p.x) / (p.rx + grow)
		var dy: float = (y - p.y) / (p.ry + grow)
		if dx * dx + dy * dy < 1:
			return true
	return false


static func near_current(w: World, x: float, y: float, m: float) -> bool:
	for cu in w.currents:
		if x > cu.x - m and x < cu.x + cu.w + m and y > cu.y - m and y < cu.y + cu.h + m:
			return true
	return false


## Vero se il pezzo di parete che comincia a `wx` sta sopra o accanto a una porta in alto, anche murata (rami scartati).
static func near_door(w: World, wx: float) -> bool:
	for nd in w.node.get("doors", []):
		if nd.side == "n" and (not nd.get("dead", false) or nd.get("closed", false)) and absf(MapGen.door_pos(w.node, nd).x - (wx + 16)) < 30:
			return true
	return false


static func plan(w: World) -> Dictionary:
	# Le stanze grandi (mappa esplorabile) cambiano i bordi: la chiave tiene anche l'arena e le parti.
	var key := "%s:%s:%s:%s:%d:%d,%d,%d,%d:%s" % [w.seed_text, w.biome.id, template(w), w.node.id, w.layout_version, w.ax0, w.ay0, w.ax1, w.ay1,
		str(w.node.get("parts", []))]
	if key == _plan_key:
		return _plan
	_plan_key = key
	_door_open.clear()
	if kit.rooms.rooms.has(template(w)):
		# Stanza di un boss: pavimento e pareti sono nel fondale, qui restano solo le luci.
		var room: Dictionary = kit.rooms.rooms[template(w)]
		_plan = {"cells": [], "walls": [], "candles": room.candles,
			"windows": room.windows.map(func(v): return {"x": v.x, "color": Color(v.color)})}
		_plan.merge(room.get("plan", {}))
		return _plan
	_plan = skin(w).build_plan(w, Rng.new(Rng.hash_string("%s::%s-env::%s" % [w.seed_text, w.biome.id, w.node.id])))
	return _plan


# ─── Pavimento e pareti (strato floor, ridisegnato al cambio di stanza) ─

static func tile(c: CanvasItem, k: int, x: float, y: float, h := 16.0) -> void:
	c.draw_texture_rect_region(kit.tiles, Rect2(x, y, 16, h), Rect2(k * 16, 0, 16, h))


static func draw_floor(c: CanvasItem, w: World) -> void:
	var p := plan(w)
	var back := backdrop(w)
	if back != null:
		c.draw_rect(Rect2(-20, -20, 520, 310), kit.frame)
		c.draw_texture(back, Vector2.ZERO)
		return
	if kit.has("page"):
		# Silenzio: pavimento e bordo sono una pagina sola.
		c.draw_rect(Rect2(-20, -20, 520, 310), kit.frame)
		c.draw_texture(kit.page, Vector2.ZERO)
		skin(w).draw_floor_extra(c, w, p)
		return
	var X0: float = w.ax0
	var Y0: float = w.ay0
	var X1: float = w.ax1
	var Y1: float = w.ay1
	c.draw_rect(Rect2(-20, -20, X1 + 56, Y1 + 56), kit.void)
	for cell in p.cells:
		tile(c, cell[2], cell[0], cell[1], minf(16, Y1 - cell[1]))
	skin(w).draw_floor_extra(c, w, p)
	# Ombra portata della parete alta e dei muri laterali.
	for i in 10:
		c.draw_rect(Rect2(X0, Y0 + i, X1 - X0, 1), Color(0, 0, 0, 0.5 * (1 - i / 10.0)))
	for i in 4:
		var a := 0.35 * (1 - i / 4.0)
		c.draw_rect(Rect2(X0 + i, Y0, 1, Y1 - Y0), Color(0, 0, 0, a))
		c.draw_rect(Rect2(X1 - 1 - i, Y0, 1, Y1 - Y0), Color(0, 0, 0, a))
	# Muri laterali (cima vista dall'alto), lesene ogni 64 px; il destro è lo specchio del sinistro.
	var side: Array = kit.info.tiles[p.get("side_tile", "side")]
	var y := 0
	while y < Y1 + 16:
		var k := int(side[1] if (y / 16) % 4 == 2 else side[0])
		tile(c, k, 0, y)
		# Con larghezza negativa Godot specchia ma parte dallo stesso x: si dà il bordo sinistro, non il destro.
		c.draw_texture_rect_region(kit.tiles, Rect2(X1, y, -16, 16), Rect2(k * 16, 0, 16, 16))
		y += 16
	var bottom: Array = kit.info.tiles[p.get("bottom_tile", "bottom")]
	var x := X0
	while x < X1:
		tile(c, int(bottom[1] if int((x - X0) / 16) % 4 == 2 else bottom[0]), x, Y1)
		x += 16
	# Parete alta: pezzi 32×22.
	for wl in p.walls:
		c.draw_texture_rect_region(kit.walls, Rect2(wl[0], 0, 32, 22), Rect2(wl[1] * 32, 0, 32, 22))


## Vasche d'acqua, uguali in tutti i livelli salvo il colore (`pool` del livello: orlo, bordo, filo, fondo).
static func draw_pools(c: CanvasItem, w: World) -> void:
	# Pozze: acqua scura, bordo chiaro; le increspature sono animate nello strato ground.
	var col: Array = kit.get("pool", [Color("#0a1a26"), Color("#1f5a74"), Color(0.25, 0.62, 0.75, 0.9), Color("#0f2a3a")])
	for pool in w.pools:
		WorldView._ellipse(c, pool.x, pool.y + 1, pool.rx + 1, pool.ry + 1, col[0])
		WorldView._ellipse(c, pool.x, pool.y, pool.rx, pool.ry, col[1], col[2])
		WorldView._ellipse(c, pool.x + 1, pool.y + 1, maxf(1, pool.rx - 3), maxf(1, pool.ry - 2), col[3])


# ─── Oggetti di scena (strato entities, ordinati per y) ────────────────

static func prop(c: CanvasItem, name: String, x: float, y: float, mod := Color.WHITE) -> void:
	var r: Array = kit.info.props.get(name, kit.rooms.props.get(name, []))
	if r.is_empty():
		return
	c.draw_texture_rect_region(kit.props if kit.info.props.has(name) else kit.boss_props, Rect2(roundi(x - r[4]), roundi(y - r[5]), r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]), mod)


## Disegna l'ostacolo `ob` (indice i) con l'arte del livello. Ritorna false per lasciarlo a world_view.
static func draw_obstacle(c: CanvasItem, w: World, ob: Dictionary, i: int) -> bool:
	if ob.has("organ") or ob.has("chime") or ob.has("npc"):
		return false
	# Gli oggetti lunghi hanno solo questa arte: valgono anche nelle stanze grandi cucite con pezzi non ancora rifatti.
	if not (_use(w) if ob.has("prop") else active(w)):
		return false
	if ob.has("prop"):
		if not ob.has("lead") or ob.has("low"):
			return true
		var ld: Dictionary = ob.lead
		WorldView._ellipse(c, ld.x, ld.y + 4, ld.w / 2 + 1, 4, Color(INK, 0.45))
		# Nel Campanile l'onda di un rintocco passa sotto i ripari e li fa sobbalzare.
		prop(c, skin(w).prop_name(ob), ld.x, ld.y - (skin(w).hop(w, ld) if kit.get("hop", false) else 0))
		if kit.get("extra", false):
			skin(w).draw_prop_extra(c, w, ob)
		return true
	WorldView._ellipse(c, ob.x, ob.y + ob.r * 0.4, ob.r + 3, ob.r * 0.55, Color(INK, 0.45))
	var pillar: String = skin(w).pillar_prop(w, ob, i)
	if pillar != "":
		prop(c, pillar, ob.x, ob.y)
	if kit.get("hop", false) or kit.get("pillar_extra", false):
		skin(w).draw_pillar_extra(c, w, ob, i)
	return true


static func h01(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


# ─── Porte ad arco (strato ground) ─────────────────────────────────────

## Arco, interno e grata che si alza quando la stanza è vinta. Le icone restano a world_view.
static func draw_door(c: CanvasItem, w: World, d: Dictionary, open: bool, color: Color, cursed: bool) -> void:
	if kit.get("bars", false):
		skin(w).draw_bar_door(c, w, "n", d, open, color, cursed)
		return
	if d.get("locked", false):
		draw_door_locked(c, w, "n", roundi(d.x), roundi(d.y), open)
		return
	var x := roundi(d.x)
	var key := str(x)
	if open and not _door_open.has(key):
		_door_open[key] = w.tick
	var lift := 0.0
	if open:
		lift = clampf((w.tick - int(_door_open[key])) / 30.0, 0, 1)
	c.draw_rect(Rect2(x - 10, 3, 20, SimConst.ARENA_Y0 - 3), INK)
	if open:
		_door_light(c, w, _door_rect(w, "n", x, roundi(d.y)), "n", color, lift)
	prop(c, "door_frame", x, 22)
	# Grata: si solleva di 19 px dentro l'arco (si taglia la parte che esce in alto).
	var special := kit.reed_gate as bool
	var r: Array = kit.info.props["door_grate_cursed" if special and cursed else ("door_grate_elite" if special and d.get("elite", false) else "door_grate")]
	var gh := roundi(21 - 19 * lift)
	var mod := Color("#c8a0ff") if cursed and not special else Color.WHITE
	if kit.get("leaves", false):
		# Due battenti che si aprono verso gli stipiti; in combattimento li chiude un nastro di carta col sigillo.
		var lw := roundi(10 * (1.0 - lift))
		if lw > 0:
			c.draw_texture_rect_region(kit.props, Rect2(x - 10, 3, lw, 19), Rect2(r[0], r[1] + 1, 10, 19))
			c.draw_texture_rect_region(kit.props, Rect2(x + 10 - lw, 3, lw, 19), Rect2(r[0] + 10, r[1] + 1, 10, 19))
		if not open:
			prop(c, "door_strip", x, 12)
		elif lift < 0.5:
			_strip_halves(c, Vector2(x, 12), lift * 2, false)
	elif special:
		# Canne affiancate: salgono una dopo l'altra, come una scala.
		for i in 5:
			var h := roundi(21 - 19 * clampf(lift * 1.6 - i * 0.15, 0, 1))
			c.draw_texture_rect_region(kit.props, Rect2(x - 10 + i * 4, 3, 4, h), Rect2(r[0] + i * 4, r[1] + 21 - h, 4, h), mod)
		if kit.get("weight", false):
			# Il contrappeso sullo stipite: basso e in tiro finché si combatte, poi sale e la botola si apre.
			var wy := 13 - roundi(9 * lift)
			c.draw_rect(Rect2(x + 13, 0, 1, wy), Color("#a07c58"))
			prop(c, "door_weight", x + 13, wy)
	elif gh > 0:
		c.draw_texture_rect_region(kit.props, Rect2(x - 10, 3, 20, gh), Rect2(r[0], r[1] + 21 - gh, 20, gh), mod)


## Luce della stanza dopo in un varco aperto, uguale sui quattro lati: forte dal lato di fuori, si spegne verso questa
## stanza in quattro fasce, poi cade sul pavimento davanti alla porta in altre tre.
static func _door_light(c: CanvasItem, w: World, r: Rect2, side: String, color: Color, lift: float) -> void:
	var pulse := 0.85 + 0.15 * sin(w.tick * 0.12)
	var depth := r.size.x if side == "w" or side == "e" else r.size.y
	for k in 4:
		var a := (0.55 - k * 0.13) * pulse * lift
		var v0 := roundf(depth * k / 4.0)
		var v1 := roundf(depth * (k + 1) / 4.0)
		c.draw_rect(_door_band(r, side, v0, v1 - v0, 0), Color(color, a))
	for k in 3:
		c.draw_rect(_door_band(r, side, depth + k * 2, 2, k), Color(color, (0.16 - k * 0.05) * lift))


## Fascia di un varco: comincia a `v` px dal lato di fuori, spessa `sv`, più stretta di `inset` ai due capi.
static func _door_band(r: Rect2, side: String, v: float, sv: float, inset: float) -> Rect2:
	match side:
		"n": return Rect2(r.position.x + inset, r.position.y + v, r.size.x - inset * 2, sv)
		"s": return Rect2(r.position.x + inset, r.end.y - v - sv, r.size.x - inset * 2, sv)
		"w": return Rect2(r.position.x + v, r.position.y + inset, sv, r.size.y - inset * 2)
	return Rect2(r.end.x - v - sv, r.position.y + inset, sv, r.size.y - inset * 2)


## Porta in basso (`s`) o laterale (`w`/`e`): varco nello spessore del muro con stipiti di pietra, grata di ferro
## che scorre via quando la stanza è vinta (come quella in alto) e la luce della stanza dopo che filtra sul pavimento.
static func draw_door_side(c: CanvasItem, w: World, d: Dictionary, open: bool, color: Color, cursed: bool) -> void:
	if kit.get("bars", false):
		skin(w).draw_bar_door(c, w, d.side, d, open, color, cursed)
		return
	if d.get("locked", false):
		draw_door_locked(c, w, d.side, roundi(d.x), roundi(d.y), open)
		return
	var side: String = d.side
	var x := roundi(d.x)
	var y := roundi(d.y)
	var key := "%s:%d:%d" % [side, x, y]
	if open and not _door_open.has(key):
		_door_open[key] = w.tick
	var lift := 0.0
	if open:
		lift = clampf((w.tick - int(_door_open[key])) / 30.0, 0, 1)
	var hor := side == "s"          # varco orizzontale nel muro basso, verticale in quelli laterali
	var r := _door_rect(w, side, x, y)
	var lt: Color = kit.jamb[0]
	var md: Color = kit.jamb[1]
	var dk: Color = kit.jamb[2]
	# Varco e luce dentro.
	c.draw_rect(r, INK)
	if open:
		_door_light(c, w, r, side, color, lift)
	if kit.get("leaves", false):
		_leaves_side(c, r, hor, lift, open, cursed, d.get("elite", false))
	# Grata: sbarre ogni 3 px con riflesso, due traversi; scorre via lungo lo spessore del muro.
	var iron: Color = Color("#c8a0ff") if cursed else (Color("#3e4a68") if kit.reed_gate and d.get("elite", false) else kit.gate[0])
	var shine: Color = Color("#e0c8ff") if cursed else (Color("#a0b8c0") if kit.reed_gate and d.get("elite", false) else kit.gate[1])
	var depth := r.size.y if hor else r.size.x
	var gh := roundi(depth * (1.0 - lift))
	if gh > 0 and not kit.get("leaves", false):
		if hor:
			var gy := r.position.y + depth - gh
			for bx in range(int(r.position.x) + 1, int(r.end.x), 3):
				c.draw_rect(Rect2(bx, gy, 1, gh), iron)
				c.draw_rect(Rect2(bx, gy, 1, 1), shine)
			for ty in [4, 11]:
				if ty >= depth - gh:
					c.draw_rect(Rect2(r.position.x, r.position.y + ty, r.size.x, 1), iron)
		else:
			var gx := r.position.x + (depth - gh if side == "w" else 0.0)
			for by in range(int(r.position.y) + 1, int(r.end.y), 3):
				c.draw_rect(Rect2(gx, by, gh, 1), iron)
				c.draw_rect(Rect2(gx + (gh - 1 if side == "w" else 0), by, 1, 1), shine)
			for tx in [4, 11]:
				var px: float = r.position.x + (tx if side == "w" else depth - 1 - tx)
				if px >= gx and px < gx + gh:
					c.draw_rect(Rect2(px, r.position.y, 1, r.size.y), iron)
	# Stipiti: due blocchi di pietra ai lati del varco (luce in alto a sinistra), soglia scura verso la stanza.
	if hor:
		for jx in [r.position.x - 3, r.end.x]:
			c.draw_rect(Rect2(jx, r.position.y, 3, r.size.y), md)
			c.draw_rect(Rect2(jx, r.position.y, 1, r.size.y), lt)
			c.draw_rect(Rect2(jx + 2, r.position.y, 1, r.size.y), dk)
			c.draw_rect(Rect2(jx, r.position.y, 3, 1), lt)
		c.draw_rect(Rect2(r.position.x - 3, r.position.y - 1, r.size.x + 6, 1), dk)
	else:
		for jy in [r.position.y - 3, r.end.y]:
			c.draw_rect(Rect2(r.position.x, jy, r.size.x, 3), md)
			c.draw_rect(Rect2(r.position.x, jy, r.size.x, 1), lt)
			c.draw_rect(Rect2(r.position.x, jy + 2, r.size.x, 1), dk)
		var sx := r.end.x if side == "w" else r.position.x - 1
		c.draw_rect(Rect2(sx, r.position.y - 3, 1, r.size.y + 6), dk)


## Il nastro strappato: le due metà si allontanano e cadono.
static func _strip_halves(c: CanvasItem, at: Vector2, k: float, vertical: bool) -> void:
	var col := Color("#d8c49a", 1.0 - k)
	for s in [-1, 1]:
		var p := at + (Vector2(k * 3, s * (5 + k * 5)) if vertical else Vector2(s * (5 + k * 5), k * 5))
		c.draw_rect(Rect2((p - (Vector2(1, 4) if vertical else Vector2(4, 1))).round(), Vector2(3, 8) if vertical else Vector2(8, 3)), col)


## I battenti di legno visti dall'alto, nello spessore del muro: si ritirano verso gli stipiti.
static func _leaves_side(c: CanvasItem, r: Rect2, hor: bool, lift: float, open: bool, cursed: bool, elite: bool) -> void:
	var wood := Color("#262e4a") if elite else (Color("#26161a") if cursed else Color("#432620"))
	var hi := Color("#647690") if elite else (Color("#5a3a34") if cursed else Color("#925e38"))
	var lw := roundi(10 * (1.0 - lift))
	var depth := r.size.y if hor else r.size.x
	var put := func(u: float, v: float, su: float, sv: float, col: Color) -> void:
		c.draw_rect(Rect2(r.position.x + u, r.position.y + v, su, sv) if hor else Rect2(r.position.x + v, r.position.y + u, sv, su), col)
	for s in [0, 1]:
		var u := 0.0 if s == 0 else 20.0 - lw
		if lw > 0:
			put.call(u, 3, lw, depth - 6, wood)
			put.call(u, 3, lw, 1, hi)
			put.call(u, 3, 1, depth - 6, hi.darkened(0.25))
			if lw > 6:
				put.call(u + 2, 6, lw - 4, depth - 12, wood.darkened(0.35))
	if lw >= 10:
		put.call(9, 3, 2, depth - 6, INK)
		if cursed:
			for v in range(4, int(depth) - 4, 3):
				put.call(7, v, 6, 1, Color("#d8c49a"))
	if not open:
		put.call(0, depth / 2 - 1, 20, 3, Color("#d8c49a"))
		put.call(8, depth / 2 - 2, 4, 5, Color("#6c1a34"))
		put.call(8, depth / 2 - 2, 3, 1, Color("#a02c3c"))
	elif lift < 0.5:
		_strip_halves(c, r.get_center(), lift * 2, not hor)


## Varco di una porta nello spessore del muro, per lato.
static func _door_rect(w: World, side: String, x: int, y: int) -> Rect2:
	match side:
		"n": return Rect2(x - 10, 3, 20, SimConst.ARENA_Y0 - 3)
		"s": return Rect2(x - 10, w.ay1, 20, 16)
		"w": return Rect2(w.ax0 - 16, y - 10, 16, 20)
	return Rect2(w.ax1, y - 10, 16, 20)


## Porta a chiave (bottega, "?"): due ante di legno chiuse con fasce d'ottone.
## Legno e oro caldi: "si apre, ma serve la chiave", al contrario della murata grigia con la X rossa. Sopra
## ci va lo spartito incatenato di DoorLock. `lit`: stanza vinta, i colori si accendono.
static func draw_door_locked(c: CanvasItem, w: World, side: String, x: int, y: int, lit: bool) -> void:
	var r := _door_rect(w, side, x, y)
	var dim := 0.0 if lit else 0.3
	var wood: Array = kit.lock.slice(0, 3).map(func(k): return k.darkened(dim))
	var gap: Color = kit.lock[3]
	var brass: Color = kit.lock[4].darkened(dim)
	var brass_hi: Color = kit.lock[5].darkened(dim)
	# `u` corre da stipite a stipite, `v` nello spessore del muro: le ante si toccano a metà di u.
	var ver := side == "w" or side == "e"
	var lu := int(r.size.y if ver else r.size.x)
	var lv := int(r.size.x if ver else r.size.y)
	var put := func(u: int, v: int, su: int, sv: int, col: Color) -> void:
		if ver:
			c.draw_rect(Rect2(r.position.x + v, r.position.y + u, sv, su), col)
		else:
			c.draw_rect(Rect2(r.position.x + u, r.position.y + v, su, sv), col)
	c.draw_rect(r, INK)
	if kit.get("leaves", false):
		_drawers(put, lu, lv, wood, brass, brass_hi, dim)
	# Assi (3 px + fessura) e battuta scura al centro.
	for i in (0 if kit.get("leaves", false) else 5):
		put.call(i * 4, 0, 4, lv, wood[i % 3])
		put.call(i * 4 + 3, 0, 1, lv, gap)
	if not kit.get("leaves", false):
		put.call(lu / 2 - 1, 0, 2, lv, INK)
	if kit.get("weight", false):
		# Una campanella senza battaglio, con la toppa.
		var mid := lv / 2 - 4
		for i in 7:
			var hw: int = [1, 2, 3, 3, 3, 4, 5][i]
			put.call(lu / 2 - hw, mid + i, hw * 2, 1, brass)
			put.call(lu / 2 - hw, mid + i, 1, 1, brass_hi)
		put.call(lu / 2 - 1, mid + 3, 2, 3, INK)
	# Fasce d'ottone con borchie, vicino ai due bordi.
	for v in ([] if kit.get("leaves", false) else [1, lv - 3]):
		put.call(0, v, lu, 2, brass)
		for u in [1, 6, 12, 17]:
			put.call(u, v, 1, 1, brass_hi)
	if side == "n":
		prop(c, "door_frame", x, 22)
	else:
		for u in [-3, lu]:
			put.call(u, 0, 3, lv, kit.jamb[1])
			put.call(u, 0, 1, lv, kit.jamb[0])
			put.call(u + 2, 0, 1, lv, kit.jamb[2])


## Porta chiusa per sempre (ramo scartato): restano arco o stipiti, il varco è murato con mattoni storti, una X
## rossa dipinta sopra (la stessa della minimappa) e un po' di calcinacci per terra. Si legge "chiusa", non "da aprire".
static func draw_door_dead(c: CanvasItem, w: World, side: String, x: int, y: int) -> void:
	var r := _door_rect(w, side, x, y)
	if kit.get("leaves", false):
		_shelf_wall(c, r, side == "w" or side == "e", x * 31 + y * 17)
	elif kit.get("weight", false):
		_beam_wall(c, r, side == "w" or side == "e")
	elif kit.get("bars", false):
		skin(w).draw_bar_dead(c, r, side)
	else:
		_bricks(c, r, side == "w" or side == "e", x * 31 + y * 17)
	if side == "n":
		prop(c, "door_frame", x, 22)
	else:
		var lt: Color = kit.jamb[0]
		var md: Color = kit.jamb[1]
		var dk: Color = kit.jamb[2]
		if side == "s":
			for jx in [r.position.x - 3, r.end.x]:
				c.draw_rect(Rect2(jx, r.position.y, 3, r.size.y), md)
				c.draw_rect(Rect2(jx, r.position.y, 1, r.size.y), lt)
				c.draw_rect(Rect2(jx + 2, r.position.y, 1, r.size.y), dk)
		else:
			for jy in [r.position.y - 3, r.end.y]:
				c.draw_rect(Rect2(r.position.x, jy, r.size.x, 3), md)
				c.draw_rect(Rect2(r.position.x, jy, r.size.x, 1), lt)
				c.draw_rect(Rect2(r.position.x, jy + 2, r.size.x, 1), dk)
	# X rossa dipinta, un po' consumata (salta qualche pixel), dentro il varco.
	var inner := r.grow(-2)
	var red := Color("#c0303f")
	var n := int(maxf(inner.size.x, inner.size.y))
	for i in n + 1:
		var t := float(i) / n
		for k in [0, 1]:
			var px := inner.position.x + (t if k == 0 else 1.0 - t) * (inner.size.x - 2)
			var py := inner.position.y + t * (inner.size.y - 2)
			if h01(i * 3.7 + k * 11.0 + x) > 0.18:
				c.draw_rect(Rect2(roundi(px), roundi(py), 2, 2), Color(red, 0.85))
	# Calcinacci per terra davanti al varco, dal lato della stanza.
	var rub: Array = kit.rubble
	for i in 6:
		var a := h01(i * 5.3 + x + y)
		var b := h01(i * 9.1 + y)
		var rx: float
		var ry: float
		match side:
			"n": rx = r.position.x - 2 + a * (r.size.x + 4); ry = r.end.y + 1 + b * 4
			"s": rx = r.position.x - 2 + a * (r.size.x + 4); ry = r.position.y - 2 - b * 4
			"w": rx = r.end.x + 1 + b * 4; ry = r.position.y - 2 + a * (r.size.y + 4)
			_: rx = r.position.x - 2 - b * 4; ry = r.position.y - 2 + a * (r.size.y + 4)
		var sz := 1 + int(h01(i * 2.3 + x) * 2)
		c.draw_rect(Rect2(roundi(rx), roundi(ry), sz, sz), rub[i % 3])


## Porta a chiave della Biblioteca: un muro di cassetti d'archivio con le targhette, chiuso da una sbarra d'ottone con la toppa.
static func _drawers(put: Callable, lu: int, lv: int, wood: Array, brass: Color, brass_hi: Color, dim: float) -> void:
	var paper := Color("#b49a80").darkened(dim)
	var rows := lv / 6
	for j in rows:
		var v := j * lv / rows
		var h := (j + 1) * lv / rows - v
		for i in 2:
			var u := i * lu / 2
			put.call(u, v, lu / 2 - 1, h - 1, wood[(i + j) % 3])
			put.call(u, v, lu / 2 - 1, 1, (wood[2] as Color).lightened(0.18))
			put.call(u + 2, v + 2, 4, 1, paper)
			put.call(u + 7, v + 2, 1, 1, brass_hi)
	put.call(0, lv / 2 - 1, lu, 3, brass)
	put.call(0, lv / 2 - 1, lu, 1, brass_hi)
	put.call(lu / 2 - 2, lv / 2 - 2, 4, 5, brass)
	put.call(lu / 2 - 1, lv / 2, 2, 2, INK)


## Porta murata della Biblioteca: uno scaffale messo di traverso, due ripiani di libri bianchi storti.
static func _shelf_wall(c: CanvasItem, r: Rect2, vertical: bool, sdn: int) -> void:
	c.draw_rect(r, kit.mortar)
	var lu := int(r.size.y if vertical else r.size.x)
	var lv := int(r.size.x if vertical else r.size.y)
	var put := func(u: int, v: int, su: int, sv: int, col: Color) -> void:
		c.draw_rect(Rect2(r.position.x + v, r.position.y + u, sv, su) if vertical else Rect2(r.position.x + u, r.position.y + v, su, sv), col)
	var tones := [Color("#84706c"), Color("#b49a80"), Color("#565c84"), Color("#9a8474")]
	for shelf in 2:
		var v1 := lv / 2 * (shelf + 1) - 1
		var u := 1
		var i := 0
		while u < lu - 1:
			var wd := 2 + int(h01(sdn + i * 3.1 + shelf * 17) * 2)
			var hh := lv / 2 - 3 - int(h01(sdn + i * 7.7 + shelf) * 3)
			if h01(sdn * 0.3 + i * 5.9 + shelf * 9) > 0.12:
				var col: Color = tones[int(h01(i * 2.7 + sdn + shelf * 5) * 4) % 4]
				put.call(u, v1 - hh, mini(wd, lu - 1 - u), hh, col.darkened(0.25))
				put.call(u, v1 - hh, 1, hh, col)
			u += wd
			i += 1
		put.call(0, v1, lu, 1, Color("#8e664c"))
	put.call(0, 0, 1, lv, Color("#6a4a38"))
	put.call(lu - 1, 0, 1, lv, Color("#33241f"))


## Porta murata del Campanile: tre travi inchiodate di traverso, una sopra l'altra.
static func _beam_wall(c: CanvasItem, r: Rect2, vertical: bool) -> void:
	c.draw_rect(r, kit.mortar)
	var lu := int(r.size.y if vertical else r.size.x)
	var lv := int(r.size.x if vertical else r.size.y)
	var put := func(u: int, v: int, su: int, sv: int, col: Color) -> void:
		var q := Rect2(r.position.x + v, r.position.y + u, sv, su) if vertical else Rect2(r.position.x + u, r.position.y + v, su, sv)
		c.draw_rect(q.intersection(r), col)
	for i in 3:
		var v0 := 1 + i * (lv - 1) / 3
		for u in range(0, lu, 4):
			# Ognuna pende da una parte: due di qua, quella in mezzo di là.
			var v: int = v0 + (u / 7 if i != 1 else (lu - u) / 7) - 1
			put.call(u, v, 4, 5, Color("#543f34") if i != 1 else Color("#6a5040"))
			put.call(u, v, 4, 1, Color("#a07c58") if i != 1 else Color("#b48e66"))
			put.call(u, v + 4, 4, 1, Color("#201a1c"))
		for u in [1, lu - 3]:
			var v: int = v0 + (u / 7 if i != 1 else (lu - u) / 7) - 1
			put.call(u, v + 2, 1, 1, Color("#c8d4e0"))


## Mattoni storti in un rettangolo: file da 2 px con malta scura, mattoni da 5 px sfalsati, toni diversi.
static func _bricks(c: CanvasItem, r: Rect2, vertical: bool, sdn: int) -> void:
	c.draw_rect(r, kit.mortar)
	var tones: Array = kit.bricks
	var rows := int(r.size.x if vertical else r.size.y) / 3
	var len_ := int(r.size.y if vertical else r.size.x)
	for row in rows + 1:
		var off := 2 if row % 2 == 1 else 0
		var a := -off
		while a < len_:
			var bl := 4 + int(h01(row * 13.0 + a * 0.7 + sdn) * 3)
			var a0 := maxi(a, 0)
			var a1 := mini(a + bl - 1, len_)
			if a1 > a0:
				var col: Color = tones[int(h01(row * 7.0 + a + sdn) * 4) % 4]
				var rr: Rect2
				if vertical:
					rr = Rect2(r.position.x + row * 3, r.position.y + a0, 2, a1 - a0)
				else:
					rr = Rect2(r.position.x + a0, r.position.y + row * 3, a1 - a0, 2)
				rr = rr.intersection(r)
				if rr.has_area():
					c.draw_rect(rr, col)
					c.draw_rect(Rect2(rr.position, Vector2(rr.size.x if not vertical else 1, 1 if not vertical else rr.size.y)), col.lightened(0.15))
			a += bl
