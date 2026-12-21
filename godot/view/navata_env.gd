class_name NavataEnv
## Ambiente della Navata Allagata rifatto (docs/plan/navata-art.md §4–5, §11): pavimento a piastrelle con consumo,
## pareti con altezza, oggetti di scena al posto dei pilastri, acqua animata, porte ad arco e luci delle vetrate.
## Arte da art/aseprite/navata_env.lua (godot/assets/env/). Gli altri biomi restano a world_view.gd.
## Tutto qui è solo vista: nessuna estrazione dagli stream della sim (si usa un Rng proprio per stanza).

const DIR := "res://assets/env/"
const INK := Color("#080a14")
const WARM := Color(1, 0.8, 0.45)

static var _tiles: Texture2D
static var _walls: Texture2D
static var _props: Texture2D
static var _info := {}
static var _plan := {}
static var _plan_key := ""
static var _door_open := {}


static func _ensure() -> bool:
	if _tiles == null:
		_tiles = load(DIR + "navata_tiles.png")
		_walls = load(DIR + "navata_walls.png")
		_props = load(DIR + "navata_props.png")
		_info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "navata_env.json"))
	return _tiles != null and _props != null


static func active(w: World) -> bool:
	return w != null and w.mode == "run" and not w.node.is_empty() and w.biome.id == "navata" and _ensure()


static func _template(w: World) -> String:
	return String(w.node.get("template", ""))


## Le celle della stanza con il loro modello: una sola nelle stanze 1×1 (dove `parts` è vuoto).
static func _parts(w: World) -> Array:
	var parts: Array = w.node.get("parts", [])
	if parts.is_empty():
		return [{"template": _template(w), "dx": 0, "dy": 0}]
	return parts


# ─── Piano della stanza (scelte casuali fisse per stanza) ──────────────

static func _pick(r: Rng, name: String) -> int:
	return int(r.pick(_info.tiles[name]))


static func _in_pool(w: World, x: float, y: float, grow: float) -> bool:
	for p in w.pools:
		var dx: float = (x - p.x) / (p.rx + grow)
		var dy: float = (y - p.y) / (p.ry + grow)
		if dx * dx + dy * dy < 1:
			return true
	return false


static func _near_current(w: World, x: float, y: float, m: float) -> bool:
	for cu in w.currents:
		if x > cu.x - m and x < cu.x + cu.w + m and y > cu.y - m and y < cu.y + cu.h + m:
			return true
	return false


static func plan(w: World) -> Dictionary:
	# Le stanze grandi (mappa esplorabile) cambiano i bordi: la chiave tiene anche l'arena e le parti.
	var key := "%s:%s:%d:%d,%d,%d,%d:%s" % [w.seed_text, w.node.id, w.layout_version, w.ax0, w.ay0, w.ax1, w.ay1,
		str(w.node.get("parts", []))]
	if key == _plan_key:
		return _plan
	_plan_key = key
	_door_open.clear()
	var r := Rng.new(Rng.hash_string("%s::navata-env::%s" % [w.seed_text, w.node.id]))
	var X0: float = w.ax0
	var Y0: float = w.ay0
	var X1: float = w.ax1
	var Y1: float = w.ay1
	var crypt := _parts(w).any(func(pt): return pt.template == "cripta")
	var cells := []
	var y := Y0
	while y < Y1:
		var x := X0
		while x < X1:
			var cx := x + 8
			var cy := y + 8
			var k: int
			if _in_pool(w, cx, cy, 10) or _near_current(w, cx, cy, 6):
				k = _pick(r, "wet") if r.chance(0.7) else _pick(r, "moss")
			elif (y == Y0 or x == X0 or x + 16 >= X1) and r.chance(0.35):
				k = _pick(r, "moss")
			else:
				var roll := r.next()
				if roll < (0.18 if crypt else 0.07):
					k = _pick(r, "cracked")
				elif roll < 0.3:
					k = _pick(r, "worn")
				elif roll < 0.31:
					k = _pick(r, "grate")
				else:
					k = _pick(r, "clean")
			cells.append([x, y, k])
			x += 16
		y += 16
	# Tappeto lungo l'asse centrale di ogni cella (una corsia di 16 px centrata a x 240 della cella).
	# Nelle stanze alte il tappeto della cella sotto continua quello di sopra se anche lei lo vuole.
	var carpet := []
	for pt in _parts(w):
		var t: String = pt.template
		var cx := SimConst.CENTER_X + int(pt.dx) * MapGen.CELL_W
		var c_top: float = Y0 + int(pt.dy) * MapGen.CELL_H
		var c_bot: float = minf(Y1, c_top + MapGen.CELL_H)
		var carpet_from := -1.0
		if t == "navata" or t == "evento" or t == "anticamera":
			carpet_from = c_top
		elif t == "altare":
			carpet_from = c_top + 160.0 - Y0
		if carpet_from < 0:
			continue
		var cy0 := Y0 + 16 * ceilf((carpet_from - Y0) / 16.0)
		var ty := cy0
		while ty < c_bot:
			if not _in_pool(w, cx, ty + 8, 4):
				var part := "carpet_head" if ty == cy0 and int(pt.dy) == 0 else ("carpet_end" if ty + 16 >= Y1 else "carpet")
				carpet.append([cx, ty, _pick(r, part)])
			ty += 16
	# Lapidi (due piastrelle in verticale): poche, più nella cripta.
	var slabs := []
	var ncells := _parts(w).size()
	for i in ((5 if crypt else r.int_below(2)) * ncells):
		var sx := X0 + 16 * (1 + r.int_below(int((X1 - X0) / 16) - 3))
		var sy := Y0 + 16 * (1 + r.int_below(int((Y1 - Y0) / 16) - 3))
		if not _in_pool(w, sx + 8, sy + 16, 12) and absf(fposmod(sx + 8 - SimConst.CENTER_X, MapGen.CELL_W)) > 16:
			slabs.append([sx, sy])
	# Parete alta: 14 pezzi da 32 px; vetrate e nicchie lontane dalle porte.
	var walls := []
	var windows := []
	var candles := []
	var info: Dictionary = _info.wallInfo
	for i in int((X1 - X0) / 32):
		var wx := X0 + i * 32
		var near_door := false
		# Tutte le porte in alto della stanza, anche quelle murate (rami scartati): niente vetrate sopra l'arco.
		for nd in w.node.get("doors", []):
			if nd.side == "n" and (not nd.get("dead", false) or nd.get("closed", false)) and absf(MapGen.door_pos(w.node, nd).x - (wx + 16)) < 30:
				near_door = true
		var roll := r.next()
		var k: int
		if not near_door and roll < 0.3:
			k = _pick_wall(r, "window")
		elif not near_door and roll < 0.42:
			k = _pick_wall(r, "niche")
		elif roll < 0.5:
			k = _pick_wall(r, "niche_statue")
		elif roll < 0.56:
			k = _pick_wall(r, "pipes")
		elif roll < 0.66:
			k = _pick_wall(r, "drip")
		else:
			k = _pick_wall(r, "plain")
		walls.append([wx, k])
		var inf = info.get(str(k))
		if inf != null and inf.has("glass"):
			windows.append({"x": wx + int(inf.x), "color": Color(inf.glass)})
		elif inf != null and inf.has("candle"):
			candles.append({"x": wx + int(inf.candle), "y": 11})
	_plan = {"cells": cells, "carpet": carpet, "slabs": slabs, "walls": walls, "windows": windows, "candles": candles}
	return _plan


static func _pick_wall(r: Rng, name: String) -> int:
	return int(r.pick(_info.walls[name]))


# ─── Pavimento e pareti (strato floor, ridisegnato al cambio di stanza) ─

static func _tile(c: CanvasItem, k: int, x: float, y: float, h := 16.0) -> void:
	c.draw_texture_rect_region(_tiles, Rect2(x, y, 16, h), Rect2(k * 16, 0, 16, h))


static func draw_floor(c: CanvasItem, w: World) -> void:
	var p := plan(w)
	var X0: float = w.ax0
	var Y0: float = w.ay0
	var X1: float = w.ax1
	var Y1: float = w.ay1
	c.draw_rect(Rect2(-20, -20, X1 + 56, Y1 + 56), Color("#0d1122"))
	for cell in p.cells:
		_tile(c, cell[2], cell[0], cell[1], minf(16, Y1 - cell[1]))
	for cp in p.carpet:
		_tile(c, cp[2], cp[0] - 8, cp[1], minf(16, Y1 - cp[1]))
	for s in p.slabs:
		_tile(c, int(_info.tiles.slab_top[0]), s[0], s[1])
		_tile(c, int(_info.tiles.slab_bottom[0]), s[0], s[1] + 16)
	# Pozze: acqua scura, bordo chiaro; le increspature sono animate nello strato ground.
	for pool in w.pools:
		WorldView._ellipse(c, pool.x, pool.y + 1, pool.rx + 1, pool.ry + 1, Color("#0a1a26"))
		WorldView._ellipse(c, pool.x, pool.y, pool.rx, pool.ry, Color("#1f5a74"), Color(0.25, 0.62, 0.75, 0.9))
		WorldView._ellipse(c, pool.x + 1, pool.y + 1, maxf(1, pool.rx - 3), maxf(1, pool.ry - 2), Color("#0f2a3a"))
	# Le correnti (canali) si disegnano tutte nello strato ground, in draw_water: i boss ne aggiungono a metà scontro.
	# Ombra portata della parete alta e dei muri laterali.
	for i in 10:
		c.draw_rect(Rect2(X0, Y0 + i, X1 - X0, 1), Color(0, 0, 0, 0.5 * (1 - i / 10.0)))
	for i in 4:
		var a := 0.35 * (1 - i / 4.0)
		c.draw_rect(Rect2(X0 + i, Y0, 1, Y1 - Y0), Color(0, 0, 0, a))
		c.draw_rect(Rect2(X1 - 1 - i, Y0, 1, Y1 - Y0), Color(0, 0, 0, a))
	# Muri laterali (cima vista dall'alto), lesene ogni 64 px; il destro è lo specchio del sinistro.
	var side: Array = _info.tiles.side
	var y := 0
	while y < Y1 + 16:
		var k := int(side[1] if (y / 16) % 4 == 2 else side[0])
		_tile(c, k, 0, y)
		c.draw_texture_rect_region(_tiles, Rect2(X1 + 16, y, -16, 16), Rect2(k * 16, 0, 16, 16))
		y += 16
	var bottom: Array = _info.tiles.bottom
	var x := X0
	while x < X1:
		_tile(c, int(bottom[1] if int((x - X0) / 16) % 4 == 2 else bottom[0]), x, Y1)
		x += 16
	# Parete alta: pezzi 32×22.
	for wl in p.walls:
		c.draw_texture_rect_region(_walls, Rect2(wl[0], 0, 32, 22), Rect2(wl[1] * 32, 0, 32, 22))


# ─── Oggetti di scena (strato entities, ordinati per y) ────────────────

static func _prop(c: CanvasItem, name: String, x: float, y: float, mod := Color.WHITE) -> void:
	var r: Array = _info.props.get(name, [])
	if r.is_empty():
		return
	c.draw_texture_rect_region(_props, Rect2(roundi(x - r[4]), roundi(y - r[5]), r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]), mod)


## Il disegno di un pilastro secondo la stanza e il raggio.
static func pillar_prop(w: World, ob: Dictionary, i: int) -> String:
	var t := _template(w)
	var rad: float = ob.r
	if rad >= 14:
		return "altar"
	if rad >= 11:
		return "pipes"
	var size := "m" if rad >= 8 else "s"
	match t:
		"chiostro", "boss":
			return "column_%s_moss" % size
		"corrente":
			return "column_%s_broken" % size
		"colonnato":
			return "column_%s_%s" % [size, "broken" if i % 4 == 3 else ("moss" if i % 3 == 1 else "full")]
		"canale", "allagata", "diagonale":
			return "statue" if size == "m" else "column_s_moss"
		"risacca":
			return "font"
		"altare":
			return "candelabrum"
		"cripta":
			if rad <= 7:
				return "column_s_broken" if i % 2 else "column_s_full"
			return "candelabrum" if rad < 9 else "column_m_broken"
	return "column_%s_full" % size


## Disegna l'ostacolo `ob` (indice i) se è della Navata rifatta. Ritorna false per lasciarlo a world_view.
static func draw_obstacle(c: CanvasItem, w: World, ob: Dictionary, i: int) -> bool:
	if not active(w) or ob.has("organ") or ob.has("chime") or ob.has("npc"):
		return false
	if ob.has("prop"):
		if not ob.has("lead"):
			return true
		var ld: Dictionary = ob.lead
		WorldView._ellipse(c, ld.x, ld.y + 4, ld.w / 2 + 1, 4, Color(INK, 0.45))
		if ob.prop == "pew":
			_prop(c, "pew%d_%d" % [int(ld.w), int(ld.variant)], ld.x, ld.y)
		else:
			_prop(c, "tomb", ld.x, ld.y)
		return true
	var name := pillar_prop(w, ob, i)
	WorldView._ellipse(c, ob.x, ob.y + ob.r * 0.4, ob.r + 3, ob.r * 0.55, Color(INK, 0.45))
	_prop(c, name, ob.x, ob.y)
	return true


# ─── Acqua animata (strato ground) ─────────────────────────────────────

static func draw_water(c: CanvasItem, w: World) -> void:
	var tick: int = w.tick
	for ci in w.currents.size():
		_draw_current(c, w, w.currents[ci], ci)
	# Increspature vere: passi, scie, schizzi e gocce dal soffitto (view/water_ripples.gd); nei canali la corrente le porta via.
	WaterRipples.draw(c, w)
	for pi in w.pools.size():
		var pool: Dictionary = w.pools[pi]
		var rx: float = pool.rx
		var ry: float = pool.ry
		# Riflessi: lineette chiare che scorrono piano.
		for g in 3:
			var gy: float = pool.y - ry * 0.4 + g * ry * 0.4
			var span: float = rx * sqrt(maxf(0, 1 - pow((gy - pool.y) / ry, 2))) * 0.8
			if span < 3:
				continue
			var gx: float = pool.x - span + fposmod(tick * 0.15 + g * 13 + pi * 7, span * 2)
			c.draw_rect(Rect2(roundi(gx), roundi(gy), 3, 1), Color(0.75, 0.96, 1, 0.45))



## Rettangolo nel sistema del canale: s lungo la corrente (verso valle), v di traverso; ls × lv pixel.
static func _cur_rect(c: CanvasItem, cu: Dictionary, s: float, v: float, ls: float, lv: float, col: Color) -> void:
	var hor: bool = absf(cu.dx) > 0
	var along: float = cu.w if hor else cu.h
	if s < 0 or s + ls > along:
		return
	var down: bool = (cu.dx + cu.dy) > 0
	var u: float = s if down else along - s - ls
	var r: Rect2
	if hor:
		r = Rect2(roundi(cu.x + u), roundi(cu.y + v), ls, lv)
	else:
		r = Rect2(roundi(cu.x + v), roundi(cu.y + u), lv, ls)
	if _fade == Vector4.ZERO:
		c.draw_rect(r, col)
		return
	# Nelle zone di sfumatura il rettangolo si spezza a strisce di 2 px, ognuna con la sua trasparenza.
	for rx in _fade_cuts(r.position.x, r.end.x, _fbox.position.x + _fade.x, _fbox.end.x - _fade.y):
		for ry in _fade_cuts(r.position.y, r.end.y, _fbox.position.y + _fade.z, _fbox.end.y - _fade.w):
			var k := _fade_at((rx.x + rx.y) * 0.5, (ry.x + ry.y) * 0.5)
			if k > 0.02:
				c.draw_rect(Rect2(rx.x, ry.x, rx.y - rx.x, ry.y - ry.x), Color(col, col.a * k))


## Sfumatura del canale corrente: rettangolo a schermo e lunghezza della sfumatura per lato (sx, dx, su, giù; 0 = netto).
static var _fbox := Rect2()
static var _fade := Vector4.ZERO


## Divide [a0, a1) in pezzi: a strisce di 2 px dentro le zone sfumate (prima di lo, dopo hi), un pezzo solo in mezzo.
static func _fade_cuts(a0: float, a1: float, lo: float, hi: float) -> Array:
	var out := []
	var p := a0
	while p < a1:
		var q: float
		if p < lo:
			q = minf(minf(p + 2, lo), a1)
		elif p < hi:
			q = minf(hi, a1)
		else:
			q = minf(p + 2, a1)
		out.append(Vector2(p, q))
		p = q
	return out


static func _fade_at(x: float, y: float) -> float:
	var k := 1.0
	if _fade.x > 0:
		k *= smoothstep(0.0, _fade.x, x - _fbox.position.x)
	if _fade.y > 0:
		k *= smoothstep(0.0, _fade.y, _fbox.end.x - x)
	if _fade.z > 0:
		k *= smoothstep(0.0, _fade.z, y - _fbox.position.y)
	if _fade.w > 0:
		k *= smoothstep(0.0, _fade.w, _fbox.end.y - y)
	return k


static func _h01(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


## Un canale d'acqua che scorre: sponde bagnate, fondo più scuro al centro, una superficie a chiazze di luce che
## scivola a valle, filoni più veloci al centro che ai bordi, schiuma lungo le sponde e attorno a ciò che sbarra
## l'acqua, qualche foglia portata via. Le increspature dei passi le aggiunge WaterRipples (e la corrente le trascina).
static func _draw_current(c: CanvasItem, w: World, cu: Dictionary, ci: int) -> void:
	var t: float = w.tick
	var hor: bool = absf(cu.dx) > 0
	var along: float = cu.w if hor else cu.h
	var across: float = cu.h if hor else cu.w
	var sp: float = cu.strength / 60.0
	var sdn: float = ci * 7.31 + cu.x * 0.013 + cu.y * 0.029
	# Dove il canale finisce in mezzo alla stanza (non contro un muro) l'acqua sfuma invece di tagliarsi di netto.
	# Nella navata allagata non ci sono sponde: sfumano anche i lati, la corrente si perde nell'acqua ferma.
	var flood: bool = w.flooded
	_fbox = Rect2(cu.x, cu.y, cu.w, cu.h)
	var fl := minf(22.0, along * 0.35)
	var fa := minf(22.0, across * 0.35) if flood else 0.0
	var fdx := fl if hor else fa
	var fdy := fa if hor else fl
	_fade = Vector4(
		0.0 if cu.x <= w.ax0 + 2 else fdx, 0.0 if cu.x + cu.w >= w.ax1 - 2 else fdx,
		0.0 if cu.y <= w.ay0 + 2 else fdy, 0.0 if cu.y + cu.h >= w.ay1 - 2 else fdy)
	# Sponde: ombra sotto il labbro, labbro di pietra bagnata spezzato ogni 4 px, acqua che lo lambisce.
	var seg := 4
	var s := 0
	while s < along:
		var ls := mini(seg, int(along) - s)
		if flood:
			_cur_rect(c, cu, s, 0, ls, across, Color("#1f5a74"))
			s += seg
			continue
		var j0 := 1 if _h01(sdn + s * 0.37) > 0.6 else 0
		var j1 := 1 if _h01(sdn + s * 0.53 + 9.1) > 0.6 else 0
		_cur_rect(c, cu, s, -1 - j0, ls, 2 + j0, Color("#0a1a26"))
		_cur_rect(c, cu, s, across - 1, ls, 2 + j1, Color("#0a1a26"))
		_cur_rect(c, cu, s, 1 - j0, ls, across - 2 + j0 + j1, Color("#1f5a74"))
		_cur_rect(c, cu, s, -j0, ls, 1, Color(0.25, 0.62, 0.75, 0.9))
		_cur_rect(c, cu, s, across - 1 + j1, ls, 1, Color(0.18, 0.48, 0.6, 0.9))
		s += seg
	# Fondo: più profondo al centro (due fasce più scure).
	if across >= 8:
		_cur_rect(c, cu, 0, 3, along, across - 6, Color("#164659"))
	if across >= 14:
		_cur_rect(c, cu, 0, 6, along, across - 12, Color("#0f2a3a"))
	# Superficie: chiazze di luce allungate che scivolano a valle (celle 3×1), fasce scure tra un'onda e l'altra.
	var off := t * sp
	var v := 2
	while v < across - 2:
		var su := 0
		while su < along:
			var x := su - off
			var val := 0.6 * sin(x * 0.13 + 1.2 * sin(v * 0.35 + x * 0.03 + sdn)) + 0.4 * sin(x * 0.05 - v * 0.21 + sdn * 2.0)
			if val > 0.74:
				_cur_rect(c, cu, su, v, 3, 1, Color(0.62, 0.9, 0.98, 0.32 if val > 0.9 else 0.13))
			elif val < -0.8:
				_cur_rect(c, cu, su, v, 3, 1, Color(0.01, 0.06, 0.12, 0.22))
			su += 3
		v += 1
	# Filoni: scie chiare che corrono più veloci al centro, ondeggiano di un pixel, con la coda che sfuma.
	var lanes := maxi(1, int(across / 5))
	for l in lanes:
		var lv := (l + 0.5) * across / lanes
		var mid := sin(PI * lv / across)
		var lsp := sp * (0.55 + 0.75 * mid)
		var sd := _h01(sdn + l * 3.7)
		var step := 26.0 + sd * 18
		var a := fposmod(t * lsp + sd * 60, step) - step
		while a < along:
			var ln := 5 + int(_h01(floorf((t * lsp + sd * 60) / step) + l + a * 0.1) * 6)
			for k in ln:
				var ps := a - k
				if ps < 0 or ps >= along:
					continue
				var wob := roundi(sin((ps - t * lsp) * 0.25 + l) * 0.6)
				var al := 0.65 * (1.0 - float(k) / ln)
				_cur_rect(c, cu, ps, lv + wob, 1, 1, Color(0.8, 0.97, 1, al))
			a += step
	# Schiuma lungo le sponde: puntini che corrono lenti (l'acqua al bordo frena) e si accendono a tratti.
	for side in 2:
		var bv: float = 1 if side == 0 else across - 2
		var fs := 0
		while fs < along:
			var fx := fs - t * sp * 0.4
			var fv := sin(fx * 0.55 + side * 2.0 + sdn) + sin(fx * 0.21 - t * 0.05 + side)
			if fv > 1.05:
				_cur_rect(c, cu, fs, bv, 2, 1, Color(0.85, 0.97, 1, 0.55))
			elif fv > 0.75:
				_cur_rect(c, cu, fs, bv, 1, 1, Color(0.85, 0.97, 1, 0.3))
			fs += 2
	# Ciò che sbarra il canale (colonne, statue): schiuma a monte, scia a V a valle.
	for ob in w.obstacles:
		var r: float = ob.get("r", 0.0)
		if r <= 0:
			continue
		var ox: float = ob.x
		var oy: float = ob.y
		if ox + r < cu.x or ox - r > cu.x + cu.w or oy + r < cu.y or oy - r > cu.y + cu.h:
			continue
		var os: float = (ox - cu.x) if hor else (oy - cu.y)
		if not ((cu.dx + cu.dy) > 0):
			os = along - os
		var ov: float = (oy - cu.y) if hor else (ox - cu.x)
		for k in 9:
			var ang := PI * 0.5 + k * PI / 8.0
			if fposmod(k + t * 0.25, 3.0) < 1.0:
				continue
			_cur_rect(c, cu, os + cos(ang) * (r + 1), ov + sin(ang) * (r + 1), 1, 1, Color(0.88, 0.98, 1, 0.7))
		for k in 8:
			var d := fposmod(k * 4.0 + t * sp, 32.0)
			var spread := r * 0.7 + d * 0.35
			var al := 0.5 * (1.0 - d / 32.0)
			for sgn in [-1, 1]:
				var wv: float = ov + sgn * spread
				if wv > 1 and wv < across - 2:
					_cur_rect(c, cu, os + r + d, wv, 2, 1, Color(0.8, 0.96, 1, al))
	# Foglie e frammenti portati via: due o tre per canale, scuri, che girano piano.
	var n := 2 + int(along / 120)
	for k in n:
		var sd := _h01(sdn + 40.0 + k * 5.3)
		var lv := 3 + sd * (across - 6)
		var ps := fposmod(t * sp * (0.6 + 0.6 * sin(PI * lv / across)) + sd * along * 3, along + 20) - 10
		var dv := roundi(sin(t * 0.03 + k * 2.0) * 1.5)
		var leaf := Color("#4a5a2a") if k % 2 == 0 else Color("#5a4024")
		_cur_rect(c, cu, ps, lv + dv, 2, 1, leaf)
		if int(t / 20 + k) % 2 == 0:
			_cur_rect(c, cu, ps + 1, lv + dv - 1, 1, 1, leaf.lightened(0.25))
	_fade = Vector4.ZERO


# ─── Porte ad arco (strato ground) ─────────────────────────────────────

## Arco, interno e grata che si alza quando la stanza è vinta. Le icone restano a world_view.
static func draw_door(c: CanvasItem, w: World, d: Dictionary, open: bool, color: Color, cursed: bool) -> void:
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
	_prop(c, "door_frame", x, 22)
	# Grata: si solleva di 19 px dentro l'arco (si taglia la parte che esce in alto).
	var r: Array = _info.props.door_grate
	var gh := roundi(21 - 19 * lift)
	if gh > 0:
		var mod := Color("#c8a0ff") if cursed else Color.WHITE
		c.draw_texture_rect_region(_props, Rect2(x - 10, 3, 20, gh), Rect2(r[0], r[1] + 21 - gh, 20, gh), mod)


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
	var lt := Color("#8a90a8")
	var md := Color("#5a6078")
	var dk := Color("#33384e")
	# Varco e luce dentro.
	c.draw_rect(r, INK)
	if open:
		_door_light(c, w, r, side, color, lift)
	# Grata: sbarre ogni 3 px con riflesso, due traversi; scorre via lungo lo spessore del muro.
	var iron := Color("#c8a0ff") if cursed else Color("#4a4e60")
	var shine := Color("#e0c8ff") if cursed else Color("#7a7e92")
	var depth := r.size.y if hor else r.size.x
	var gh := roundi(depth * (1.0 - lift))
	if gh > 0:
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
	var wood := [Color("#7a4a2a").darkened(dim), Color("#6a3e24").darkened(dim), Color("#865432").darkened(dim)]
	var gap := Color("#2e1a12")
	var brass := Color("#c8963c").darkened(dim)
	var brass_hi := Color("#ffe09a").darkened(dim)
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
	# Assi (3 px + fessura) e battuta scura al centro.
	for i in 5:
		put.call(i * 4, 0, 4, lv, wood[i % 3])
		put.call(i * 4 + 3, 0, 1, lv, gap)
	put.call(lu / 2 - 1, 0, 2, lv, INK)
	# Fasce d'ottone con borchie, vicino ai due bordi.
	for v in [1, lv - 3]:
		put.call(0, v, lu, 2, brass)
		for u in [1, 6, 12, 17]:
			put.call(u, v, 1, 1, brass_hi)
	if side == "n":
		_prop(c, "door_frame", x, 22)
	else:
		for u in [-3, lu]:
			put.call(u, 0, 3, lv, Color("#5a6078"))
			put.call(u, 0, 1, lv, Color("#8a90a8"))
			put.call(u + 2, 0, 1, lv, Color("#33384e"))


## Porta chiusa per sempre (ramo scartato): restano arco o stipiti, il varco è murato con mattoni storti, una X
## rossa dipinta sopra (la stessa della minimappa) e un po' di calcinacci per terra. Si legge "chiusa", non "da aprire".
static func draw_door_dead(c: CanvasItem, w: World, side: String, x: int, y: int) -> void:
	var r := _door_rect(w, side, x, y)
	_bricks(c, r, side == "w" or side == "e", x * 31 + y * 17)
	if side == "n":
		_prop(c, "door_frame", x, 22)
	else:
		var lt := Color("#8a90a8")
		var md := Color("#5a6078")
		var dk := Color("#33384e")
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
			if _h01(i * 3.7 + k * 11.0 + x) > 0.18:
				c.draw_rect(Rect2(roundi(px), roundi(py), 2, 2), Color(red, 0.85))
	# Calcinacci per terra davanti al varco, dal lato della stanza.
	var rub := [Color("#5a5468"), Color("#45404f"), Color("#7a7488")]
	for i in 6:
		var a := _h01(i * 5.3 + x + y)
		var b := _h01(i * 9.1 + y)
		var rx: float
		var ry: float
		match side:
			"n": rx = r.position.x - 2 + a * (r.size.x + 4); ry = r.end.y + 1 + b * 4
			"s": rx = r.position.x - 2 + a * (r.size.x + 4); ry = r.position.y - 2 - b * 4
			"w": rx = r.end.x + 1 + b * 4; ry = r.position.y - 2 + a * (r.size.y + 4)
			_: rx = r.position.x - 2 - b * 4; ry = r.position.y - 2 + a * (r.size.y + 4)
		var sz := 1 + int(_h01(i * 2.3 + x) * 2)
		c.draw_rect(Rect2(roundi(rx), roundi(ry), sz, sz), rub[i % 3])


## Mattoni storti in un rettangolo: file da 2 px con malta scura, mattoni da 5 px sfalsati, toni diversi.
static func _bricks(c: CanvasItem, r: Rect2, vertical: bool, sdn: int) -> void:
	c.draw_rect(r, Color("#1e1c28"))
	var tones := [Color("#4e4860"), Color("#5c566c"), Color("#433e52"), Color("#6a6478")]
	var rows := int(r.size.x if vertical else r.size.y) / 3
	var len_ := int(r.size.y if vertical else r.size.x)
	for row in rows + 1:
		var off := 2 if row % 2 == 1 else 0
		var a := -off
		while a < len_:
			var bl := 4 + int(_h01(row * 13.0 + a * 0.7 + sdn) * 3)
			var a0 := maxi(a, 0)
			var a1 := mini(a + bl - 1, len_)
			if a1 > a0:
				var col: Color = tones[int(_h01(row * 7.0 + a + sdn) * 4) % 4]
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


# ─── Luci (strato props_add, additivo) ─────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var p := plan(w)
	var tick: int = w.tick
	# Lame di luce colorata dalle vetrate, verso il basso a destra, con pulviscolo.
	for win in p.windows:
		var wx: float = win.x
		var col: Color = win.color
		var top := Color(col, 0.16)
		var bot := Color(col, 0.0)
		var pts := PackedVector2Array([Vector2(wx - 3, 20), Vector2(wx + 3, 20), Vector2(wx + 46, 150), Vector2(wx + 26, 150)])
		c.draw_polygon(pts, PackedColorArray([top, top, bot, bot]))
		for m in 4:
			var t := fposmod(tick * 0.004 + m * 0.27 + wx * 0.01, 1.0)
			var mx := wx + t * 34 + sin(tick * 0.02 + m) * 3
			c.draw_rect(Rect2(roundi(mx), roundi(22 + t * 120), 1, 1), Color(col, 0.5 * (1 - t)))
	# Ceri nelle nicchie.
	for cd in p.candles:
		var fl := 0.85 + 0.15 * sin(tick * 0.5 + cd.x)
		v._glow(c, v._glow16, cd.x - 8, cd.y - 8, Color(WARM, 0.6 * fl))
	# Candelabri e altare accesi.
	for i in w.obstacles.size():
		var ob: Dictionary = w.obstacles[i]
		if ob.has("prop") or ob.has("organ") or ob.has("chime") or ob.has("npc"):
			continue
		var name := pillar_prop(w, ob, i)
		if name == "candelabrum" or name == "altar":
			var fl := 0.85 + 0.15 * sin(tick * 0.45 + ob.x)
			v._glow(c, v._glow40, ob.x - 20, ob.y - (34 if name == "altar" else 30) - 20, Color(WARM, 0.45 * fl))
