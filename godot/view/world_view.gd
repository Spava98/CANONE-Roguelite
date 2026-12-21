class_name WorldView
extends Node2D
## Disegna World in pixel art a 480×270, come la versione browser (porting di GameView in render.ts, modalità run).
## Strati in ordine: pavimento (ridisegnato solo al cambio di stanza), terreno, bagliori additivi, oggetti, entità,
## proiettili ed effetti (additivi e normali), velo finale. Il canvas di Godot ha un solo modo di fusione per nodo,
## quindi le parti `lighter` di render.ts stanno negli strati additivi.

## Confini dell'arena della stanza di adesso: le stanze grandi (mappa esplorabile) sono più larghe o più alte.
var ARENA_X0: float:
	get: return w.ax0 if w != null else SimConst.ARENA_X0
var ARENA_Y0: float:
	get: return w.ay0 if w != null else SimConst.ARENA_Y0
var ARENA_X1: float:
	get: return w.ax1 if w != null else SimConst.ARENA_X1
var ARENA_Y1: float:
	get: return w.ay1 if w != null else SimConst.ARENA_Y1
const VIEW_W := 480
const VIEW_H := 270
const GLOW_BUDGET := 350
const BOLT_BUDGET := 18
const INK := Color("#05060c")

var w: World
var fx: Fx
var alpha := 1.0
## Tasto da mostrare nei prompt.
var interact_key := "E"
var bold_telegraphs := false
## Camera: angolo in alto a sinistra della vista, in coordinate della stanza. Ferma (0,0) nelle stanze 1×1;
## nelle grandi segue l'eroe e si ferma ai bordi.
var cam := Vector2.ZERO

var _floor_key := ""
var _layers := {}
var _pillars := {}
var _organ: Texture2D
var _chime: Texture2D
var _vignette: Texture2D
var _glow_warm: Texture2D
var _glow16: Texture2D
var _glow40: Texture2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for spec in [["floor", false], ["ground", false], ["ground_add", true], ["ground2", false], ["props_add", true], ["props", false],
			["entities", false], ["fx_add", true], ["fx", false], ["veil", false]]:
		var n := Node2D.new()
		n.name = spec[0]
		if spec[1]:
			var m := CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			n.material = m
		add_child(n)
		_layers[spec[0]] = n
		n.draw.connect(Callable(self, "_draw_" + spec[0]).bind(n))
	_organ = _build_organ()
	_chime = _build_chime()
	_glow_warm = PixelArt.glow(120)
	_glow16 = PixelArt.glow(16)
	_glow40 = PixelArt.glow(40)
	_vignette = _radial(Color(0.012, 0.016, 0.04, 0), Color(0.012, 0.016, 0.04, 0.72), 90.0 / 300.0)


static func _radial(inner: Color, outer: Color, start: float) -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, inner)
	g.set_color(1, outer)
	g.set_offset(0, start)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5 + 300.0 / VIEW_W, 0.5)
	t.width = VIEW_W
	t.height = VIEW_H
	return t


func _process(_delta: float) -> void:
	if w == null:
		return
	var key := "%s:%d" % [w.seed_text, w.layout_version]
	if key != _floor_key:
		_floor_key = key
		_layers.floor.queue_redraw()
	# Scossa: spostamento intero, come nel gioco originale.
	var mag := fx.trauma * fx.trauma * 7 * T.shake_scale
	var shake := Vector2(roundi((fx.rand() * 2 - 1) * mag), roundi((fx.rand() * 2 - 1) * mag))
	var room := Vector2(w.ax1 + SimConst.ARENA_X0, w.ay1 + (VIEW_H - SimConst.ARENA_Y1))
	var hero := Vector2(_lx(w.player), _ly(w.player)) - Vector2(VIEW_W, VIEW_H) / 2
	cam = Vector2(roundf(clampf(hero.x, 0, maxf(0, room.x - VIEW_W))), roundf(clampf(hero.y, 0, maxf(0, room.y - VIEW_H))))
	for k in _layers:
		if k != "veil":
			_layers[k].position = shake - cam
		if k != "floor":
			_layers[k].queue_redraw()


## Il nemico si sta spostando: spostamento dell'ultimo tick (passo e contraccolpo), non `vx`/`vy`,
## che nella sim sono solo il contraccolpo (il passo non viene salvato).
func _walking(e: Enemy) -> bool:
	return absf(e.x - e.px) + absf(e.y - e.py) > 0.2


func _lx(a) -> float:
	return lerpf(a.px, a.x, alpha)


func _ly(a) -> float:
	return lerpf(a.py, a.y, alpha)


# ─── Disegno di base ───────────────────────────────────────────────────

static func _c(v: Variant, a := -1.0) -> Color:
	var c := PixelArt.col(v)
	if a >= 0:
		c.a = a
	return c


static func _rgba(rgb: String, a: float) -> Color:
	var p := rgb.split(",")
	return Color(p[0].to_float() / 255.0, p[1].to_float() / 255.0, p[2].to_float() / 255.0, clampf(a, 0, 1))


static func _rect(c: CanvasItem, x: float, y: float, wd: float, ht: float, col: Color) -> void:
	c.draw_rect(Rect2(roundi(x), roundi(y), roundi(wd), roundi(ht)), col)


static func _ring(c: CanvasItem, x: float, y: float, r: float, col: Color, width := 1.0) -> void:
	c.draw_arc(Vector2(x, y), maxf(0.5, r), 0, TAU, clampi(int(r * 1.5) + 12, 16, 96), col, width)


static func _disc(c: CanvasItem, x: float, y: float, r: float, col: Color) -> void:
	c.draw_circle(Vector2(x, y), maxf(0.5, r), col)


static func _ellipse_pts(x: float, y: float, rx: float, ry: float, n := 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := TAU * i / n
		pts.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	return pts


static func _ellipse(c: CanvasItem, x: float, y: float, rx: float, ry: float, fill: Variant, stroke: Variant = null, width := 1.0) -> void:
	var pts := _ellipse_pts(x, y, rx, ry)
	if fill != null:
		c.draw_colored_polygon(pts, fill)
	if stroke != null:
		c.draw_polyline(pts, stroke, width)


func _blit(c: CanvasItem, tex: Texture2D, x: float, foot_y: float, face: int, sx: float, sy: float, mod := Color.WHITE) -> void:
	if tex == null:
		return
	var sz := tex.get_size()
	if face == 1 and sx == 1 and sy == 1:
		c.draw_texture(tex, Vector2(roundi(x - sz.x / 2), roundi(foot_y - sz.y + 1)), mod)
		return
	c.draw_set_transform(Vector2(roundi(x), roundi(foot_y + 1)), 0, Vector2(face * sx, sy))
	c.draw_texture(tex, Vector2(-sz.x / 2, -sz.y), mod)
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _item(c: CanvasItem, tex: Texture2D, cx: float, cy: float, mod := Color.WHITE) -> void:
	var s := tex.get_size()
	c.draw_texture(tex, Vector2(roundi(cx - s.x / 2), roundi(cy - s.y / 2)), mod)


## Un oggetto con l'aura della sua rarità (a terra, sui piedistalli, nel negozio).
func _loot(c: CanvasItem, kind: String, id: String, cx: float, cy: float) -> void:
	var tex := PixelArt.item_icon(kind, id)
	PixelArt.draw_aura(c, tex, Vector2(roundi(cx - tex.get_width() / 2.0), roundi(cy - tex.get_height() / 2.0)), PixelArt.item_color(kind, id), w.tick)
	_item(c, tex, cx, cy)


func _icon(c: CanvasItem, name: String, color: Variant, cx: float, cy: float, mod := Color.WHITE) -> void:
	var tex := PixelArt.icon(name, color)
	var s := tex.get_size()
	c.draw_texture(tex, Vector2(roundi(cx - (s.x - 1) / 2), roundi(cy - (s.y - 1) / 2)), mod)


func _glow(c: CanvasItem, tex: Texture2D, x: float, y: float, col: Color) -> void:
	c.draw_texture(tex, Vector2(roundi(x), roundi(y)), col)


func _prompt(c: CanvasItem, x: float, y: float) -> void:
	_rect(c, x - 4, y - 4, 9, 9, INK)
	c.draw_rect(Rect2(roundi(x - 4) + 0.5, roundi(y - 4) + 0.5, 8, 8), _c("#f1e6c0"), false, 1.0)
	PixelArt.text(c, interact_key, x + 1, y - 2, "#f1e6c0", 1, 1)


static func _image_from(w_: int, h_: int, ops: Array) -> Texture2D:
	var img := Image.create_empty(w_, h_, false, Image.FORMAT_RGBA8)
	for op in ops:
		img.fill_rect(Rect2i(op[0], op[1], op[2], op[3]), PixelArt.col(op[4]))
	return ImageTexture.create_from_image(img)


static func _build_pillar(stone: Array) -> Texture2D:
	var body: String = stone[0]
	var light: String = stone[1]
	var dark: String = stone[2]
	var cap: String = stone[3]
	var cap_hi: String = stone[4]
	return _image_from(24, 36, [
		[3, 5, 18, 28, "#080a14"], [1, 1, 22, 7, "#080a14"], [1, 29, 22, 7, "#080a14"],
		[4, 7, 16, 23, body], [5, 7, 4, 23, light], [16, 7, 4, 23, dark],
		[2, 2, 20, 5, cap], [2, 2, 20, 1, cap_hi], [2, 30, 20, 5, dark]])


static func _build_chime() -> Texture2D:
	var ops := [[2, 0, 18, 3, "#3a2a18"], [10, 3, 2, 3, "#1a1008"]]
	var rows := [6, 8, 10, 12, 12, 14, 14, 16, 16, 18, 18, 20]
	for i in rows.size():
		var wd: int = rows[i]
		ops.append([11 - wd / 2 - 1, 6 + i, wd + 2, 1, "#1a1008"])
		ops.append([11 - wd / 2, 6 + i, wd, 1, "#8a6a40" if i > 9 else "#c8a070"])
		ops.append([11 - wd / 2 + 1, 6 + i, 1, 1, "#f0d8a0"])
	ops.append([9, 18, 4, 4, "#1a1008"])
	return _image_from(22, 26, ops)


static func _build_organ() -> Texture2D:
	var ops := []
	for tb in [[1, 22], [7, 32], [13, 26]]:
		var x: int = tb[0]
		var h: int = tb[1]
		var y := 34 - h
		ops.append_array([[x - 1, y - 1, 7, h + 1, "#1a1008"], [x, y, 5, h, "#a8742a"], [x + 1, y, 1, h, "#ffd27a"],
			[x + 4, y, 1, h, "#6a4418"], [x + 1, y + roundi(h * 0.55), 3, 2, "#1a1008"]])
	ops.append([0, 30, 20, 4, "#5a3e18"])
	return _image_from(20, 34, ops)


static func _shade(hex: String, k: float) -> Color:
	var c := PixelArt.col(hex)
	return c.lightened(k) if k >= 0 else c.darkened(-k)


# ─── Pavimento (buildFloor) ────────────────────────────────────────────

func _draw_floor(c: CanvasItem) -> void:
	if w == null:
		return
	if _navata():
		NavataEnv.draw_floor(c, w)
		return
	var r := Rng.new(Rng.hash_string("%s::floor::%s" % [w.seed_text, w.node.id]))
	var aw := ARENA_X1 - ARENA_X0
	var ah := ARENA_Y1 - ARENA_Y0
	var boss: bool = w.node.kind == "boss"
	var special: bool = w.node.kind == "shop" or w.node.kind == "fountain"
	var P: Dictionary = w.biome.palette
	var rw := int(ARENA_X1 + SimConst.ARENA_X0)
	var rh := int(ARENA_Y1 + VIEW_H - SimConst.ARENA_Y1)
	_rect(c, -20, -20, rw + 40, rh + 40, _c(P.bg))
	var brick := _c(P.brick)
	for y in range(0, rh, 8):
		_rect(c, 0, y, rw, 1, brick)
		var x0 := 8 if (y / 8) % 2 else 0
		for x in range(x0, rw, 16):
			_rect(c, x, y, 1, 8, brick)
	var tiles := []
	for t in P.tiles:
		tiles.append(_shade(t, -0.12) if boss else (_shade(t, 0.1) if special else _c(t)))
	for ty in range(ARENA_Y0, ARENA_Y1, 16):
		for tx in range(ARENA_X0, ARENA_X1, 16):
			_rect(c, tx, ty, mini(16, ARENA_X1 - tx), mini(16, ARENA_Y1 - ty), r.pick(tiles))
	var grid := _c(P.grid)
	for ty in range(ARENA_Y0, ARENA_Y1, 16):
		_rect(c, ARENA_X0, ty, aw, 1, grid)
	for tx in range(ARENA_X0, ARENA_X1, 16):
		_rect(c, tx, ARENA_Y0, 1, ah, grid)
	for i in 260:
		var col := _c(P.speck[0]) if r.chance(0.5) else _c(P.speck[1])
		c.draw_rect(Rect2(floori(r.range_f(ARENA_X0, ARENA_X1)), floori(r.range_f(ARENA_Y0, ARENA_Y1)), 1, 1), col)
	var crack := _c(P.crack)
	for i in 12:
		var x := r.range_f(ARENA_X0 + 10, ARENA_X1 - 10)
		var y := r.range_f(ARENA_Y0 + 10, ARENA_Y1 - 10)
		var pts := PackedVector2Array([Vector2(x, y)])
		for k in 4:
			x += r.range_f(-7, 7)
			y += r.range_f(-5, 5)
			pts.append(Vector2(x, y))
		c.draw_polyline(pts, crack, 1.0)
	for pool in w.pools:
		_ellipse(c, pool.x, pool.y, pool.rx, pool.ry, _c(P.pool), _c(P.poolEdge))
	if boss or w.node.kind == "start":
		var rc := Color(0.5, 0.69, 1, 0.16) if boss else Color(1, 0.81, 0.36, 0.12)
		for rad in [26, 44, 48, 90 if boss else 0]:
			if rad:
				_ring(c, w.cx, w.cy, rad, rc)
	for i in 8:
		_rect(c, ARENA_X0, ARENA_Y0 + i, aw, 1, Color(0, 0, 0, 0.45 * (1 - i / 8.0)))
	_rect(c, ARENA_X0 - 2, ARENA_Y0 - 8, aw + 4, 8, _c(P.wall))
	_rect(c, ARENA_X0 - 2, ARENA_Y0 - 8, aw + 4, 1, _c(P.wallTop))
	c.draw_rect(Rect2(ARENA_X0 - 0.5, ARENA_Y0 - 0.5, aw + 1, ah + 1), _c(P.border), false, 1.0)


# ─── Terreno ───────────────────────────────────────────────────────────

func _draw_ground(c: CanvasItem) -> void:
	if w == null:
		return
	_draw_silences(c)
	_draw_pits_and_tolls(c)
	_draw_water(c)
	_draw_doors(c)


func _draw_silences(c: CanvasItem) -> void:
	for s in w.silences:
		if w.tick >= s.until:
			continue
		var on := w.silence_on(s)
		var pending: bool = w.tick < s.from
		if on:
			_disc(c, s.x, s.y, s.r, Color(0.055, 0.04, 0.094, 0.45))
		var k: float = 1.0 - (s.from - w.tick) / 40.0 if pending else 1.0
		var col := Color(0.745, 0.627, 1, 0.55) if on else (_rgba("255,120,160", 0.2 + 0.5 * clampf(k, 0, 1)) if pending else Color(0.745, 0.627, 1, 0.18))
		# Bordo tratteggiato che scorre (setLineDash [3,3]).
		var n := maxi(8, int(TAU * s.r / 6))
		var off := (w.tick >> 2) / float(s.r)
		for i in n:
			var a0 := off + TAU * i / n
			c.draw_arc(Vector2(s.x, s.y), s.r, a0, a0 + TAU / n * 0.5, 3, col, 1.0)
	for e in w.enemies:
		var a = e.def.get("silenceAura")
		if a == null or e.dead:
			continue
		_disc(c, e.x, e.y, a, Color(0.055, 0.04, 0.094, 0.3))
		_ring(c, e.x, e.y, a, Color(0.745, 0.627, 1, 0.35))


func _draw_pits_and_tolls(c: CanvasItem) -> void:
	for pt in w.pits:
		var left: int = pt.opensAt - w.tick
		if left > EnvSys.PIT_WARN:
			continue
		if left > 0:
			var k := 1.0 - float(left) / EnvSys.PIT_WARN
			for i in 6:
				var a: float = i / 6.0 * TAU + pt.x
				c.draw_line(Vector2(pt.x, pt.y), Vector2(pt.x + cos(a) * pt.r * k, pt.y + sin(a) * pt.r * k), _rgba("20,14,10", 0.3 + 0.6 * k), 1.0)
			_ring(c, pt.x, pt.y, pt.r, _rgba("255,140,90", 0.2 + 0.4 * k))
		else:
			_ellipse(c, pt.x, pt.y, pt.r, pt.r * 0.8, _c("#020204"), _c("#4a4440"), 2.0)
	for r in w.tolls:
		if r.r >= r.max:
			continue
		var a: float = 1.0 - r.r / r.max
		_ring(c, r.x, r.y, r.r, _rgba("240,200,140", 0.25 + 0.55 * a), maxf(1, r.width * 0.6))
		_ring(c, r.x, r.y, r.r, _rgba("255,255,230", 0.4 * a))


func _draw_water(c: CanvasItem) -> void:
	if w.flooded:
		_rect(c, ARENA_X0, ARENA_Y0, ARENA_X1 - ARENA_X0, ARENA_Y1 - ARENA_Y0, Color(0.235, 0.55, 0.78, 0.12))
		var col := Color(0.63, 0.86, 1, 0.1)
		for y in range(ARENA_Y0 + 6, ARENA_Y1, 12):
			var off := fmod(w.tick * 0.4 + y * 3, 40.0) - 20
			var x := ARENA_X0 + off
			while x < ARENA_X1:
				_rect(c, x, y, 10, 1, col)
				x += 40
	if _navata():
		NavataEnv.draw_water(c, w)
		return
	for cur in w.currents:
		_rect(c, cur.x, cur.y, cur.w, cur.h, Color(0.31, 0.67, 0.86, 0.1))
		var step := 14.0
		var off := fmod(w.tick * cur.strength / 60.0, step)
		var px: float = -cur.dy
		var py: float = cur.dx
		var col := Color(0.67, 0.9, 1, 0.32)
		var gy: float = cur.y + step / 2
		while gy < cur.y + cur.h:
			var gx: float = cur.x + step / 2
			while gx < cur.x + cur.w:
				var bx: float = gx + cur.dx * (off - step / 2)
				var by: float = gy + cur.dy * (off - step / 2)
				var tip := Vector2(bx, by)
				c.draw_polyline(PackedVector2Array([Vector2(bx - cur.dx * 3 + px * 3, by - cur.dy * 3 + py * 3), tip, Vector2(bx - cur.dx * 3 - px * 3, by - cur.dy * 3 - py * 3)]), col, 1.0)
				gx += step
			gy += step


static func node_category(n: Dictionary) -> String:
	if n.kind != "combat" and n.kind != "start":
		return ""
	match n.get("reward"):
		"relic": return "reliquia"
		"timbro": return "dono"
		"notes": return "note"
		"heal": return "cura"
		"partitura": return "partitura"
	return ""


## La stanza dietro una porta inesplorata, dall'offerta della porta ({kind, reward, timbro?}), come la vedono
## node_icon e node_category. L'Anticamera ha l'icona del boss.
static func offer_node(o: Dictionary) -> Dictionary:
	var kind: String = o.kind
	match kind:
		"combat", "elite", "cursed":
			return {"kind": "combat", "reward": o.reward, "timbro": o.get("timbro"), "elite": kind == "elite", "cursed": kind == "cursed"}
		"ante":
			return {"kind": "boss", "reward": "none"}
	return {"kind": kind, "reward": o.get("reward", "none")}


static func node_icon(n: Dictionary) -> Array:
	match n.kind:
		"shop": return ["shop", "#ffd27a"]
		"fountain": return ["fountain", "#6fd6ff"]
		"boss": return ["boss", "#ff5a7a"]
		"miniboss": return ["boss", "#c89aff"]
		"event": return ["event", "#c8d0ff"]
	match n.get("reward"):
		"relic": return ["relic", "#ffcf5c"]
		"timbro": return ["timbro", GameData.TIMBRO_COLOR.get(n.get("timbro") if n.get("timbro") != null else "ottoni", "#ffffff")]
		"notes": return ["notes", "#ffd27a"]
		"heal": return ["heal", "#ff6b81"]
		"partitura": return ["score", "#9be7ff"]
	return ["relic", "#8c95bd"]


## L'arte della Navata (navata_env.gd) copre per ora le stanze 1×1; le grandi usano il disegno semplice.
func _navata() -> bool:
	return NavataEnv.active(w)


## Le porte sui quattro muri, con l'icona della stanza dietro (per una porta inesplorata, quella del tipo che offre).
func _draw_doors(c: CanvasItem) -> void:
	var open: bool = w.cleared and w.mode == "run"
	_draw_dead_doors(c)
	for d in w.doors:
		var n = w.map.nodes[d.nodeId] if int(d.nodeId) >= 0 else null
		if n == null and w.node.has("doors") and int(d.index) < w.node.doors.size():
			var off = w.node.doors[d.index].get("offer")
			if off != null:
				n = offer_node(off)
		var ic := node_icon(n) if n != null else ["event", "#c8d0ff"]
		var x := roundi(d.x)
		var y := roundi(d.y)
		var cursed: bool = n != null and n.get("cursed", false) == true
		var side: String = d.get("side", "n")
		# In apertura: chiusa finché non salta il lucchetto, poi il varco si apre dietro lo spartito.
		var ut := _unlock_t(d)
		var shut: bool = d.get("locked", false) or (ut >= 0 and ut < DoorLock.POP)
		if NavataEnv.active(w):
			var nd: Dictionary = d.merged({"locked": shut}, true)
			if side == "n":
				NavataEnv.draw_door(c, w, nd, open, _c(ic[1]), cursed)
			else:
				NavataEnv.draw_door_side(c, w, nd, open, _c(ic[1]), cursed)
		elif side == "n":
			_draw_door_plain(c, x, open and not shut, ic, cursed)
		else:
			_draw_door_side(c, side, x, y, open and not shut, ic, cursed)
		var mod := Color(1, 1, 1, 1.0 if open else 0.45)
		var at := _door_icon_at(side, x, y)
		# In alto il lucchetto coprirebbe l'icona: va accanto all'arco.
		if side == "n" and (shut or ut >= 0):
			at += Vector2i(22, 2)
		var cat := node_category(n) if n != null else ""
		if cat != "":
			_item(c, PixelArt.category_icon(cat, n.get("timbro") if cat == "dono" else null), at.x, at.y + 4, mod)
		else:
			_icon(c, ic[0], ic[1], at.x, at.y, mod)
		if d.get("locked", false):
			_draw_lock(c, d, open)
		elif ut >= 0:
			DoorLock.draw_unlock(c, d, ut)
		if cursed:
			_icon(c, "boss", "#b05cff", at.x + 10, at.y, mod)
		if n != null and n.get("elite", false) == true:
			_icon(c, "boss", "#ff5a5a", at.x - 10, at.y, mod)


## Porte dei rami scartati: chiuse per sempre, si vedono murate (nella Navata) o sbarrate con la X rossa.
func _draw_dead_doors(c: CanvasItem) -> void:
	if w.mode != "run" or w.node.is_empty():
		return
	for nd in w.node.get("doors", []):
		# Solo le porte chiuse perché hai preso un'altra strada (`closed`, sempre insieme a `dead`).
		if not nd.get("closed", false):
			continue
		var pos := MapGen.door_pos(w.node, nd)
		var side: String = nd.side
		if NavataEnv.active(w):
			NavataEnv.draw_door_dead(c, w, side, roundi(pos.x), roundi(pos.y))
			continue
		var r: Rect2
		match side:
			"n": r = Rect2(pos.x - 10, 9, 20, ARENA_Y0 - 9)
			"s": r = Rect2(pos.x - 12, ARENA_Y1 - 1, 24, 13)
			"w": r = Rect2(ARENA_X0 - 12, pos.y - 12, 13, 24)
			_: r = Rect2(ARENA_X1 - 1, pos.y - 12, 13, 24)
		_rect(c, r.position.x, r.position.y, r.size.x, r.size.y, _c("#2a2636"))
		c.draw_line(r.position + Vector2(2, 2), r.end - Vector2(2, 2), _c("#c0303f"), 2.0)
		c.draw_line(Vector2(r.end.x - 2, r.position.y + 2), Vector2(r.position.x + 2, r.end.y - 2), _c("#c0303f"), 2.0)


## Spartito incatenato di una porta a chiave (DoorLock): trema quando l'eroe spinge senza chiave.
func _draw_lock(c: CanvasItem, d: Dictionary, open: bool) -> void:
	var shake := 0
	if w.locked_t > 25 and w.locked_door == int(d.index):
		shake = -1 if (w.locked_t >> 2) % 2 == 0 else 1
	DoorLock.draw(c, d, open, w.keys > 0, shake, w.tick)


## A che punto è l'apertura della serratura, nei tempi del disegno di DoorLock; -1 se non si sta aprendo. Il tempo
## lo tiene la sim (d.opening), che fino alla fine non lascia passare.
func _unlock_t(d: Dictionary) -> int:
	var left := int(d.get("opening", 0))
	if left <= 0:
		return -1
	return floori(float(World.UNLOCK_TICKS - left) * DoorLock.UNLOCK_TICKS / World.UNLOCK_TICKS)


## Dove sta l'icona di una porta: nel muro, accanto al passaggio.
func _door_icon_at(side: String, x: int, y: int) -> Vector2i:
	match side:
		"s": return Vector2i(x + 22, int(ARENA_Y1) + 8)
		"w": return Vector2i(int(ARENA_X0) - 8, y - 20)
		"e": return Vector2i(int(ARENA_X1) + 8, y - 20)
	return Vector2i(x, 4)


## Porta in basso o laterale: un varco nel muro con grata (chiusa) o luce (aperta).
func _draw_door_side(c: CanvasItem, side: String, x: int, y: int, open: bool, ic: Array, cursed: bool) -> void:
	var r: Rect2
	match side:
		"s": r = Rect2(x - 12, ARENA_Y1 - 1, 24, 13)
		"w": r = Rect2(ARENA_X0 - 12, y - 12, 13, 24)
		_: r = Rect2(ARENA_X1 - 1, y - 12, 13, 24)
	_rect(c, r.position.x, r.position.y, r.size.x, r.size.y, INK)
	var inner := r.grow(-2)
	if open:
		var pulse := 0.55 + 0.25 * sin(w.tick * 0.12)
		_rect(c, inner.position.x, inner.position.y, inner.size.x, inner.size.y, _c(ic[1], pulse))
	else:
		_rect(c, inner.position.x, inner.position.y, inner.size.x, inner.size.y, _c("#0a0d1a"))
		if side == "s":
			for bx in range(int(inner.position.x) + 2, int(inner.end.x), 4):
				_rect(c, bx, inner.position.y, 1, inner.size.y, _c("#34448a"))
		else:
			for by in range(int(inner.position.y) + 2, int(inner.end.y), 4):
				_rect(c, inner.position.x, by, inner.size.x, 1, _c("#34448a"))
	var frame := _c("#b05cff" if cursed else "#5567a6")
	c.draw_rect(r, frame, false, 1.0)


func _draw_door_plain(c: CanvasItem, x: int, open: bool, ic: Array, cursed: bool) -> void:
	_rect(c, x - 12, 9, 24, ARENA_Y0 - 9 + 1, INK)
	if open:
		var pulse := 0.55 + 0.25 * sin(w.tick * 0.12)
		_rect(c, x - 10, 11, 20, ARENA_Y0 - 11, _c(ic[1], pulse))
	else:
		_rect(c, x - 10, 11, 20, ARENA_Y0 - 11, _c("#0a0d1a"))
		for bx in range(x - 8, x + 9, 4):
			_rect(c, bx, 11, 1, ARENA_Y0 - 11, _c("#34448a"))
	var frame := _c("#b05cff" if cursed else "#5567a6")
	_rect(c, x - 12, 9, 24, 2, frame)
	if cursed:
		_rect(c, x - 12, 9, 2, ARENA_Y0 - 9, frame)
		_rect(c, x + 10, 9, 2, ARENA_Y0 - 9, frame)


# ─── Bagliori del terreno (additivi) ───────────────────────────────────

func _draw_ground_add(c: CanvasItem) -> void:
	if w == null:
		return
	var p := w.player
	_glow(c, _glow_warm, _lx(p) - 60, _ly(p) - 60, Color(1, 0.86, 0.59, 0.22 * (0.7 + 0.3 * fx.beat_pulse)))
	# Aura dei Timbri: il Timbro con più oggetti tinge il pavimento sotto i piedi, pieno con la Forma.
	var au := Costumes.aura(w.relics, w.forms)
	if not au.is_empty():
		_glow(c, _glow40, _lx(p) - 20, _ly(p) - 15, Color(au.color, 0.65 * au.power * (0.75 + 0.25 * fx.beat_pulse)))
	if w.cleared and w.mode == "run":
		var pulse := 0.55 + 0.25 * sin(w.tick * 0.12)
		for d in w.doors:
			var gy := 0 if d.get("side", "n") == "n" else roundi(d.y) - 20
			_glow(c, _glow40, roundi(d.x) - 20, gy, Color(1, 1, 1, 0.35 * 0.5 * pulse))


# ─── Telegrafi, anelli, ombre ──────────────────────────────────────────

func _draw_ground2(c: CanvasItem) -> void:
	if w == null:
		return
	BossView.draw_ground(self, c, w)
	for s in w.spawns:
		if s.t > 45:
			continue
		var col := _c(s.def.color, 0.35 + 0.5 * (1 - s.t / 45.0))
		_ring(c, s.x, s.y, 3 + s.t * 0.35, col)
		_rect(c, roundi(s.x) - 1, roundi(s.y) - 1, 2, 2, col)
	for h in w.hazards:
		if BossView.draw_hazard(self, c, w, h):
			continue
		var rgb := "127,214,176" if h.kind == "emerge" else ("201,179,122" if h.kind == "pipe" else "255,170,60")
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			if bold_telegraphs:
				_ring(c, h.x, h.y, h.r + 1, Color(0, 0, 0, 0.85), 3.0)
				_disc(c, h.x, h.y, h.r, _rgba(rgb, 0.18))
			_disc(c, h.x, h.y, h.r, _rgba(rgb, 0.08 + 0.14 * k))
			_disc(c, h.x, h.y, maxf(0.5, h.r * k), _rgba(rgb, 0.15 + 0.25 * k))
			_ring(c, h.x, h.y, h.r, _rgba(rgb, 0.5 + 0.5 * k))
		else:
			_disc(c, h.x, h.y, h.r, _rgba(rgb, 0.6))
			if h.kind == "pipe":
				var hgt := 30.0 * (1 - float(h.t - h.warn) / maxf(1, h.act))
				_rect(c, h.x - 5, h.y - hgt - 6, 10, hgt + 6, _c("#8a7440"))
				_rect(c, h.x - 4, h.y - hgt - 6, 3, hgt + 6, _c("#c9b37a"))
				_rect(c, h.x - 5, h.y - hgt - 8, 10, 2, _c("#fff2c4"))
	for z in w.zones:
		var k = 1.0 - float(z.t) / z.dur
		var pulse := 0.5 + 0.5 * sin(z.t * 0.4)
		_disc(c, z.x, z.y, z.r, _rgba("255,207,92", 0.08 + 0.08 * pulse * k))
		_ring(c, z.x, z.y, z.r, _rgba("255,207,92", 0.3 + 0.4 * k))
	for e in w.enemies:
		if e.dead:
			continue
		var def: Dictionary = e.def
		var ex := _lx(e)
		var ey := _ly(e)
		if def.ai == "diver" and e.under:
			var ph := fmod(w.tick * 0.08 + e.id, 1.0)
			_ellipse(c, ex, ey, 4 + ph * 8, 2 + ph * 3, null, _rgba("190,240,255", 0.5 * (1 - ph)))
			_ellipse(c, ex, ey, 3, 1.5, null, Color(0.5, 0.84, 0.69, 0.5))
			continue
		if e.boss != null:
			_draw_boss_telegraph(c, e, ex, ey)
			continue
		if e.state == "windup":
			var k := clampf(float(e.t) / def.windup, 0, 1)
			match def.ai:
				"rusher":
					var ln: float = def.lungeSpeed * def.act / 60.0
					c.draw_line(Vector2(ex, ey), Vector2(ex + e.ax * ln, ey + e.ay * ln), _rgba("255,80,110", 0.14 + 0.2 * k), def.radius * 2 + 2)
					c.draw_line(Vector2(ex, ey), Vector2(ex + e.ax * ln * k, ey + e.ay * ln * k), _rgba("255,140,160", 0.4 + 0.6 * k), 1.0)
				"shooter":
					c.draw_line(Vector2(ex, ey), Vector2(ex + e.ax * 240, ey + e.ay * 240), _rgba("200,140,255", 0.15 + 0.65 * k), 1.0)
				"slammer":
					var rad: float = def.slamRadius
					_disc(c, ex, ey, rad, Color(1, 0.67, 0.235, 0.1))
					_disc(c, ex, ey, rad * k, _rgba("255,170,60", 0.12 + 0.22 * k))
					_ring(c, ex, ey, rad, _rgba("255,190,90", 0.5 + 0.5 * k))
				"support":
					for o in w.enemies:
						if o.id == e.target_id:
							c.draw_line(Vector2(ex, ey), Vector2(o.x, o.y), _rgba("127,240,222", 0.2 + 0.5 * k), 1.0)
							break
				"spawner":
					_ring(c, ex, ey, 6 + 14 * (1 - k), _rgba("154,111,208", 0.3 + 0.6 * k))
		elif def.ai == "slammer" and e.state == "act":
			_disc(c, ex, ey, def.slamRadius, Color(1, 0.86, 0.59, 0.35))
	for ring in fx.rings:
		var k: float = 1.0 - ring.life / ring.max
		_ring(c, ring.x, ring.y, maxf(0.5, lerpf(ring.r0, ring.r1, k)), Color(ring.color, 1 - k), 2.0)
	var sh := Color(0, 0, 0, 0.38)
	for e in w.enemies:
		if e.dead or e.under:
			continue
		var r: float = e.def.radius + 1
		_ellipse(c, _lx(e), _ly(e) + e.def.radius, r, r * 0.42, sh)
	_ellipse(c, _lx(w.player), _ly(w.player) + 5, 6, 2.5, sh)


func _draw_boss_telegraph(c: CanvasItem, e: Enemy, ex: float, ey: float) -> void:
	var b: BossState = e.boss
	if b.beam != null:
		var x1: float = ex + cos(b.beam.ang) * b.beam.len
		var y1: float = ey + sin(b.beam.ang) * b.beam.len
		if b.beam.on:
			for wc in [[9, Color(1, 0.35, 0.48, 0.25)], [5, Color(1, 0.59, 0.67, 0.55)], [2, Color(1, 0.94, 0.96, 0.95)]]:
				c.draw_line(Vector2(ex, ey), Vector2(x1, y1), wc[1], wc[0])
		else:
			c.draw_line(Vector2(ex, ey), Vector2(x1, y1), _rgba("255,90,122", 0.25 + 0.5 * ((w.tick >> 2) % 2)), 1.0)
	if BossView.draw_telegraph(self, c, w, e, ex, ey):
		return
	if b.attack == "" or e.state != "windup":
		return
	var A: Dictionary = GameData.BOSSES[b.id].attacks[b.attack]
	match A.verb:
		"wall":
			var x: float = ARENA_X0 if b.side > 0 else ARENA_X1 - 4
			_rect(c, x, ARENA_Y0, 4, ARENA_Y1 - ARENA_Y0, _rgba("255,90,122", 0.2 + 0.4 * ((w.tick >> 3) % 2)))
		"orbit":
			_ring(c, ex, ey, BossSys.ap(A, "radius"), _rgba("255,207,92", 0.3 + 0.4 * clampf(float(b.at) / A.windup, 0, 1)))
		"homing":
			_ring(c, ex, ey, 10 + (b.at % 20), Color(0.78, 0.7, 1, 0.5))
	var wind: float = BossSys.ap(A, "gap") if A.verb == "charge" and b.rep > 0 else float(A.windup)
	var k := clampf(b.at / wind, 0, 1)
	match A.verb:
		"charge":
			var ln := BossSys.ap(A, "speed") * BossSys.ap(A, "ticks") / 60.0
			c.draw_line(Vector2(ex, ey), Vector2(ex + b.aim_x * ln * k, ey + b.aim_y * ln * k), _rgba("255,80,110", 0.14 + 0.3 * k), e.def.radius * 2)
		"fan":
			var n := int(BossSys.ap(A, "bullets"))
			var spread := BossSys.ap(A, "spread")
			var base := atan2(b.aim_y, b.aim_x)
			for i in n:
				var a := base - spread / 2 + float(i) / maxi(1, n - 1) * spread
				c.draw_line(Vector2(ex, ey), Vector2(ex + cos(a) * 90 * k, ey + sin(a) * 90 * k), _rgba("255,90,122", 0.15 + 0.6 * k), 1.0)
		"spiral":
			var arms := maxi(1, int(BossSys.ap(A, "arms")))
			for i in arms:
				var a := b.angle + float(i) / arms * TAU
				c.draw_line(Vector2(ex, ey), Vector2(ex + cos(a) * 120, ey + sin(a) * 120), _rgba("255,90,122", 0.2 + 0.6 * k), 1.0)
		"pull":
			for i in 12:
				var a := i / 12.0 * TAU + w.tick * 0.02
				var r0 := 120.0 - ((w.tick * 2 + i * 10) % 100)
				c.draw_line(Vector2(ex + cos(a) * r0, ey + sin(a) * r0), Vector2(ex + cos(a) * (r0 - 8), ey + sin(a) * (r0 - 8)), Color(0.63, 0.86, 1, 0.35), 1.0)


# ─── Oggetti: fonte, piedistalli, altare, crepa, campane, raccoglibili ──

func _bob() -> int:
	return roundi(sin(w.tick * 0.08) * 1.5)


# ─── Scene degli eventi (stanze "?") ───────────────────────────────────

var _ev_react := {}          # "<nodo>:<opzione>" → tick in cui è partita la reazione
var _ev_notes := {}          # nodo → Note mentre il pannello è aperto (scommessa: vinto se dopo non sono calate)
var _mirror_hist: Array = [] # ultimi passi dell'eroe [tick, x, y, face, tag, f] per il riflesso in ritardo
const MIRROR_DELAY := 30     # ticks: mezzo secondo

## Quale opzione è stata scelta in questa stanza (dal registro della run, così regge anche ai salvataggi), o "".
func _event_choice(id: String) -> String:
	for i in range(w.offer_log.size() - 1, -1, -1):
		var e = w.offer_log[i]
		if e is String and e.begins_with("event:%s:" % id):
			return e.get_slice(":", 2)
	return ""


## La scena rifatta sull'altare: attesa, poi la reazione alla scelta (una volta) e il suo stato finale in ciclo.
func _draw_event_scene(c: CanvasItem, al: Dictionary, id: String, bob: float) -> void:
	var info := PixelArt.event2_info(id)
	var x := roundi(al.x)
	var foot := roundi(al.y) + 10
	var anim := "idle"
	var ms := w.tick * 1000.0 / 60.0
	var once := false
	if w.phase == "event":
		_ev_notes[w.node.id] = w.notes
	var opt := _event_choice(id) if al.used else ""
	if opt != "":
		var key := "%s:%s" % [w.node.id, opt]
		if not _ev_react.has(key):
			_ev_react[key] = w.tick
		var since := (w.tick - int(_ev_react[key])) * 1000.0 / 60.0
		var react_len := PixelArt.event2_length(id, "react_" + opt)
		if since < react_len:
			anim = "react_" + opt
			ms = since
			once = true
		else:
			var after := "after_" + opt
			# La scommessa ha due finali: vinto se le Note non sono calate rispetto a quando il pannello era aperto.
			if PixelArt.event2_length(id, after + "_vinto") > 0:
				after += "_vinto" if w.notes >= int(_ev_notes.get(w.node.id, w.notes + 1)) else "_perso"
			if PixelArt.event2_length(id, after) > 0:
				anim = after
				ms = since - react_len
	var tex := PixelArt.event2_frame(id, anim, ms, once)
	if not info.get("noshadow", false):
		_ellipse(c, x, foot, 22, 4, Color(INK, 0.45))
	c.draw_texture(tex, Vector2(x - int(info.w) / 2, foot - int(info.foot)))
	# Lo specchio: dentro il vetro l'eroe in ritardo di mezzo secondo, scurito, finché il vetro c'è.
	if info.has("glass"):
		var p := w.player
		var moving := absf(p.vx) + absf(p.vy) > 20
		var tag := "dash" if p.state == "dash" else ("walk" if moving and p.state == "free" else "idle")
		_mirror_hist.append([w.tick, p.x, p.y, p.face, tag])
		while _mirror_hist.size() > 0 and _mirror_hist[0][0] < w.tick - MIRROR_DELAY * 2:
			_mirror_hist.pop_front()
		var glass_on := anim == "idle" or (anim == "react_affronta" and ms < 5 * 90)
		var hero_anim := _hero_id().trim_prefix("char_")
		if glass_on and PixelArt.has_hero_anim(hero_anim):
			var past = _mirror_hist[0]
			for h in _mirror_hist:
				if h[0] <= w.tick - MIRROR_DELAY:
					past = h
			var g: Dictionary = info.glass
			var gx0: float = x - int(info.w) / 2 + float(g.x)
			var gy0: float = foot - int(info.foot) + float(g.y)
			var cx := gx0 + float(g.w) / 2
			var rx := clampf(cx + (float(past[1]) - al.x) * 0.25, gx0 + 8, gx0 + float(g.w) - 8)
			var ry := clampf(gy0 + float(g.h) - 3 - (float(past[2]) - al.y - 16) * 0.12, gy0 + 22, gy0 + float(g.h) - 2)
			var f := PixelArt.hero_frame_index(past[4], (w.tick - MIRROR_DELAY) * 1000.0 / 60.0)
			_blit(c, PixelArt.hero_frame_at(hero_anim, f), rx, ry, past[3], 0.85, 0.85, Color(0.42, 0.36, 0.62, 0.75))
	if not al.used and MathX.hypot(w.player.x - al.x, w.player.y - al.y) < 22:
		_prompt(c, x, foot - int(info.foot) + 2 + bob)


func _draw_props_add(c: CanvasItem) -> void:
	if w == null:
		return
	if w.mode == "hub":
		_draw_portal_add(c)
	if _navata():
		NavataEnv.draw_lights(self, c, w)
	var bob := _bob()
	var soft := Color(1, 1, 1, 0.35)
	var gold := Color(1, 0.81, 0.36, 0.8)
	var f = w.fountain
	if f != null and not f.used:
		_glow(c, _glow40, f.x - 20, f.y - 24, Color(soft, 0.35 * 0.5))
	for ped in w.pedestals:
		if not ped.sold:
			_glow(c, _glow40, ped.x - 20, ped.y - 26 + bob, Color(soft, 0.35 * 0.5))
	var al = w.altar
	if al != null and not al.used:
		var a := 0.25 + 0.15 * sin(w.tick * 0.08) if w.node.get("event") != null else 0.6 + 0.3 * sin(w.tick * 0.1)
		_glow(c, _glow40, al.x - 20, al.y - 30, Color(soft, 0.35 * a))
	var cr = w.crack
	if cr != null and cr.open:
		var x: float = ARENA_X0 - 4 if cr.side < 0 else ARENA_X1 + 4
		_glow(c, _glow16, x - 8, cr.y - 8, Color(gold, 0.8 * (0.5 + 0.3 * sin(w.tick * 0.15))))
	for b in w.bells:
		if b.ring > 0:
			_glow(c, _glow16, b.x - 8, b.y - 12, Color(gold, 0.8 * b.ring / 14.0))
	for pk in w.pickups:
		var x := roundi(pk.x)
		var y := roundi(pk.y)
		match pk.kind:
			"note":
				_glow(c, _glow16, x - 8, y - 8, Color(gold, 0.8 * 0.6))
			"key":
				_glow(c, _glow40, x - 20, y - 24 + bob, Color(gold, 0.4 * (0.7 + 0.3 * sin(w.tick * 0.08))))
			"relic", "score":
				# La luce attorno all'oggetto ha il colore della sua rarità, come l'aura.
				var rc := _c(PixelArt.item_color("relic" if pk.kind == "relic" else "partitura", pk.relic))
				_glow(c, _glow40, x - 20, y - 20 + bob, Color(rc, 0.4 * (0.7 + 0.3 * sin(w.tick * 0.08))))


func _draw_props(c: CanvasItem) -> void:
	if w == null:
		return
	if w.mode == "hub":
		var pt: Dictionary = GameData.HUB.HUB_PORTAL
		PixelArt.text_shadow(c, GameData.t("hud.portal"), pt.x, pt.y + 22, "#9be7ff", 1, 1)
		if w.near_portal():
			_prompt(c, pt.x, pt.y - 26)
	var p := w.player
	var bob := _bob()
	var f = w.fountain
	if f != null:
		_ellipse(c, f.x, f.y + 1, 18, 8, _c("#080a14"))
		_ellipse(c, f.x, f.y, 17, 7, _c("#42548f"))
		_ellipse(c, f.x, f.y, 13, 5, _c("#1a2440" if f.used else "#2f8fc0"))
		if not f.used:
			var wc := Color(0.78, 0.94, 1, 0.6)
			_rect(c, f.x - 6 + sin(w.tick * 0.07) * 4, f.y - 1, 4, 1, wc)
			_rect(c, f.x + 2 + cos(w.tick * 0.05) * 3, f.y + 1, 3, 1, wc)
			if MathX.hypot(p.x - f.x, p.y - f.y) < 22:
				_prompt(c, f.x, f.y - 16)
	for ped in w.pedestals:
		_draw_pedestal(c, ped, bob)
	var al = w.altar
	var scene: Texture2D = null
	var ev_new: bool = al != null and w.node.get("event") != null and PixelArt.has_event2(w.node.event)
	if ev_new:
		_draw_event_scene(c, al, w.node.event, bob)
	elif al != null and w.node.get("event") != null:
		scene = PixelArt.event_frame(w.node.event, w.tick / 8, al.used)
	if ev_new:
		pass
	elif al != null and scene != null:
		var x := roundi(al.x)
		var y := roundi(al.y)
		var sz := scene.get_size()
		c.draw_texture(scene, Vector2(x - floori(sz.x / 2), y + 10 - sz.y))
		if not al.used and MathX.hypot(p.x - al.x, p.y - al.y) < 22:
			_prompt(c, x, y - sz.y + 4 + bob)
	elif al != null:
		var x := roundi(al.x)
		var y := roundi(al.y)
		_rect(c, x - 11, y - 6, 22, 14, _c("#080a14"))
		_rect(c, x - 10, y - 5, 20, 12, _c("#42548f"))
		_rect(c, x - 10, y - 5, 20, 2, _c("#5567a6"))
		if not al.used:
			_icon(c, "event", "#c8d0ff", x, y - 13 + bob)
			if MathX.hypot(p.x - al.x, p.y - al.y) < 22:
				_prompt(c, x, y - 24 + bob)
	var cr = w.crack
	if cr != null:
		var x: float = ARENA_X0 - 4 if cr.side < 0 else ARENA_X1 + 4
		var y := roundi(cr.y)
		if cr.open:
			_rect(c, x - 4, y - 9, 8, 18, INK)
		else:
			c.draw_polyline(PackedVector2Array([Vector2(x, y - 8), Vector2(x - 2, y - 3), Vector2(x + 1, y), Vector2(x - 1, y + 4), Vector2(x + 1, y + 8)]), INK, 1.0)
			if w.cleared and absf(p.x - cr.x) < 22 and absf(p.y - cr.y) < 18:
				_prompt(c, cr.x - cr.side * 14, y - 10)
	for b in w.bells:
		var x := roundi(b.x)
		var y := roundi(b.y)
		var sway := roundi(sin(b.ring * 1.3) * 1.5) if b.ring > 0 else 0
		_rect(c, x - 4 + sway, y - 9, 9, 10, INK)
		_rect(c, x - 3 + sway, y - 8, 7, 8, _c("#8a7440"))
		_rect(c, x - 2 + sway, y - 8, 5, 7, _c("#ffd27a"))
		_rect(c, x - 4 + sway, y - 1, 9, 1, _c("#ffd27a"))
		_rect(c, x - 1 + sway, y - 7, 1, 4, _c("#fff2c4"))
		_rect(c, x + sway, y, 1, 2, _c("#5a4a28"))
	for pk in w.pickups:
		var x := roundi(pk.x)
		var y := roundi(pk.y)
		match pk.kind:
			"note":
				_icon(c, "note", "#ffd27a", x, y)
			"pile":
				_item(c, PixelArt.category_icon("note"), x, y + bob)
			"relic":
				_loot(c, "relic", pk.relic, x, y + bob)
			"heal":
				_icon(c, "heal", "#ff6b81", x, y + bob)
			"score":
				_loot(c, "partitura", pk.relic, x, y + bob)
			"key":
				_item(c, PixelArt.key_art(), x, y - 4 + bob)


func _draw_pedestal(c: CanvasItem, ped: Dictionary, bob: int) -> void:
	var x := roundi(ped.x)
	var y := roundi(ped.y)
	_rect(c, x - 9, y + 2, 18, 8, _c("#080a14"))
	_rect(c, x - 8, y + 2, 16, 6, _c("#42548f"))
	_rect(c, x - 8, y + 2, 16, 1, _c("#5567a6"))
	if ped.sold:
		PixelArt.text(c, GameData.t("hud.sold"), x, y + 12, "#4a5488", 1, 1)
		return
	match ped.kind:
		"relic":
			# Banco del Timbro: il piano del piedistallo prende il colore della famiglia.
			if ped.get("timbro") != null:
				var tc := _c(GameData.TIMBRO_COLOR[ped.timbro])
				_rect(c, x - 8, y + 2, 16, 1, tc)
				_rect(c, x - 9, y + 3, 1, 5, tc)
				_rect(c, x + 8, y + 3, 1, 5, tc)
			_loot(c, "relic", ped.relic, x, y - 7 + bob)
		"reroll":
			_icon(c, "reroll", "#c8d0ff", x, y - 6 + bob)
		"key":
			_item(c, PixelArt.key_art(), x, y - 9 + bob)
			PixelArt.text_shadow(c, "x%d" % int(ped.stock), x + 7, y - 4 + bob, "#fff2c4", 1)
		_:
			_icon(c, "heal", "#ff6b81", x, y - 6 + bob)
	PixelArt.text_shadow(c, str(int(ped.price)), x, y + 12, "#ffd27a" if w.notes >= ped.price else "#ff6b6b", 1, 1)
	if MathX.hypot(w.player.x - ped.x, w.player.y - ped.y) < 16:
		_prompt(c, x, y - 20 + bob)


# ─── Entità ────────────────────────────────────────────────────────────

func _hero_id() -> String:
	var id := "char_%s" % w.character
	return id if PixelArt.has_sprite(id) else "corifea"


func _draw_entities(c: CanvasItem) -> void:
	if w == null:
		return
	var hero := _hero_id()
	_track_corpses()
	_draw_corpses(c)
	for g in fx.ghosts:
		_blit(c, PixelArt.sprite(hero, g.color), g.x, g.y + 5, g.face, 1.15, 0.9, Color(1, 1, 1, 0.45 * g.life / g.max))
	var items := []
	for i in w.obstacles.size():
		var ob: Dictionary = w.obstacles[i]
		items.append([ob.y + ob.r, 0, i])
	for i in w.enemies.size():
		var e: Enemy = w.enemies[i]
		# L'annegato rifatto in carica si vede già (testa e mani che affiorano), anche se per la sim è ancora sotto.
		if not e.dead and (not e.under or (e.state == "windup" and PixelArt.has_enemy2(e.def.sprite))):
			items.append([e.y + e.def.radius, 1, i])
	for i in w.voices.size():
		if w.voices[i].active:
			items.append([w.voices[i].y + 5, 2, i])
	items.append([w.player.y + 5, 3, 0])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		match it[1]:
			0:
				var ob: Dictionary = w.obstacles[it[2]]
				if ob.has("organ"):
					_draw_organ(c, w.organs[ob.organ])
				elif ob.has("chime"):
					_draw_chime(c, w.chimes[ob.chime])
				elif ob.has("npc"):
					_draw_npc(c, ob.npc)
				elif not NavataEnv.draw_obstacle(c, w, ob, it[2]):
					var s: float = ob.r / 9.0
					var pw := roundi(24 * s)
					var ph := roundi(36 * s)
					if not _pillars.has(w.biome.id):
						_pillars[w.biome.id] = _build_pillar(w.biome.palette.stone)
					c.draw_texture_rect(_pillars[w.biome.id], Rect2(roundi(ob.x - pw / 2.0), roundi(ob.y + ob.r - ph + 2 * s), pw, ph), false)
			1:
				var en: Enemy = w.enemies[it[2]]
				_draw_enemy(c, en)
				if en.stolen >= 0:
					_ring(c, _lx(en), _ly(en), en.def.radius + 4 + sin(w.tick * 0.3), _c(Fx.voice_color(en.stolen)))
			2:
				var v = w.voices[it[2]]
				var color := Fx.voice_color(it[2])
				var x := _lx(v)
				var y := _ly(v)
				var mod := Color(1, 1, 1, 0.22 if v.muted else 0.6)
				var tint: Variant = "#6a6a7a" if v.muted else color
				var anim := hero.trim_prefix("char_")
				if PixelArt.has_hero_anim(anim):
					# La Voce cammina e scatta coi fotogrammi dell'eroe; il passo è sfasato per Voce, così non
					# marciano tutte all'unisono col giocatore.
					var moving := MathX.hypot(v.x - v.px, v.y - v.py) > 0.25
					var tag := "dash" if v.dashing else ("walk" if moving else "idle")
					var f := PixelArt.hero_frame_index(tag, (w.tick + 11 * (it[2] + 1)) * 1000.0 / 60.0)
					_blit(c, PixelArt.hero_frame_at(anim, f, tint), x, y + 5, v.face, 1.12 if v.dashing else 1.0, 0.9 if v.dashing else 1.0, mod)
				else:
					_blit(c, PixelArt.sprite(hero, tint), x, y + 5, v.face, 1.25 if v.dashing else 1.0, 0.8 if v.dashing else 1.0, mod)
				_draw_weapon(c, v, x, y, _c(color, mod.a), false)
			3:
				var p := w.player
				if p.blink > 0 and (p.blink >> 2) % 2 == 0:
					continue
				var x := _lx(p)
				var y := _ly(p)
				var moving := absf(p.vx) + absf(p.vy) > 20
				var bob := sin(w.tick * 0.45) * 0.06 if moving and p.state == "free" else 0.0
				var dash := p.state == "dash"
				var charged: bool = w.flags.has("fermata") and p.still_ticks >= T.beat_ticks
				var anim := hero.trim_prefix("char_")
				if PixelArt.has_hero_anim(anim) and not (charged and (w.tick >> 3) % 2 == 0):
					# Fotogrammi di Aseprite: il passo e il respiro sono già disegnati, resta solo lo stiramento dello scatto.
					# I costumi delle reliquie usano lo stesso fotogramma: dietro la schiena, sopra il resto.
					var tag := "dash" if dash else ("walk" if moving and p.state == "free" else "idle")
					var f := PixelArt.hero_frame_index(tag, w.tick * 1000.0 / 60.0)
					var sx := 1.12 if dash else 1.0
					var sy := 0.9 if dash else 1.0
					var worn := Costumes.worn(w.relics, PixelArt.costume_index().get("slot", {}), w.forms)
					_draw_costumes(c, anim, worn, Costumes.BACK, f, x, y + 5, p.face, sx, sy)
					_blit(c, PixelArt.hero_frame_at(anim, f), x, y + 5, p.face, sx, sy)
					_draw_costumes(c, anim, worn, Costumes.FRONT, f, x, y + 5, p.face, sx, sy)
				else:
					var tex := PixelArt.sprite(hero, "#ffffff") if charged and (w.tick >> 3) % 2 == 0 else PixelArt.sprite(hero)
					_blit(c, tex, x, y + 5, p.face, 1.3 if dash else 1.0 - bob, 0.75 if dash else 1.0 + bob)
				_draw_weapon(c, p, x, y, _c("#ff9de0" if p.next_mult > 1 else w.weapon.color), true)


func _draw_costumes(c: CanvasItem, hero: String, worn: Dictionary, slots: Array, f: int, x: float, foot_y: float, face: int, sx: float, sy: float) -> void:
	for slot in slots:
		var id: String = worn.get(slot, "")
		if id != "" and PixelArt.has_costume(hero, id):
			_blit(c, PixelArt.costume_frame(hero, id, f), x, foot_y, face, sx, sy)


## Scintille delle reliquie senza costume: girano attorno alla vita, fuori dalla sagoma (ali e canne comprese),
## a tempo col battito (strato additivo).
func _draw_motes(c: CanvasItem) -> void:
	var cols := Costumes.motes(w.relics, PixelArt.costume_index().get("slot", {}), w.forms)
	var p := w.player
	for i in cols.size():
		var ang := w.tick * 0.045 + TAU * i / cols.size()
		var mx := roundi(_lx(p) + cos(ang) * 15)
		var my := roundi(_ly(p) - 5 + sin(ang) * 6 + sin(w.tick * 0.11 + i) * 1.5)
		var col: Color = cols[i]
		_glow(c, _glow16, mx - 8, my - 8, Color(col, 0.45 * (0.7 + 0.3 * fx.beat_pulse)))
		c.draw_rect(Rect2(mx, my, 1, 1), Color(col, 1.0))
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			c.draw_rect(Rect2(mx + d.x, my + d.y, 1, 1), Color(col, 0.7))


# ─── Sagrato ───────────────────────────────────────────────────────────

## Posizioni recenti della Corifea nel Sagrato: l'Eco le ripete due battute dopo.
var _hub_trail: Array = []


## Il Portale: un arco di luce che pulsa a tempo (strato additivo).
func _draw_portal_add(c: CanvasItem) -> void:
	var pt: Dictionary = GameData.HUB.HUB_PORTAL
	var x: float = pt.x
	var y: float = pt.y
	var k := 0.5 + 0.5 * sin(w.tick * 0.08)
	_glow(c, _glow40, x - 20, y - 20, Color(1, 1, 1, 0.35 + 0.25 * k))
	var col := Color(150 / 255.0, 220 / 255.0, 1, 0.4 + 0.4 * k)
	c.draw_polyline(_ellipse_pts(x, y, 14, 18), col, 2)
	for i in 3:
		var r := fmod(w.tick * 0.3 + i * 4, 12.0)
		c.draw_polyline(_ellipse_pts(x, y, 4 + r, 6 + r * 1.2), col, 1)


## Personaggio del Sagrato: animazione d'attesa (il Maestro dirige a tempo), nome e tasto per parlare.
func _draw_npc(c: CanvasItem, id: String) -> void:
	var n = null
	for x in GameData.HUB.HUB_NPCS:
		if x.id == id:
			n = x
	if n == null:
		return
	var face := 1 if w.player.x >= n.x else -1
	if id == "eco":
		_draw_eco(c, n.x, n.y)
	else:
		var f := int(w.tick / T.beat_ticks) if id == "maestro" else int(w.tick / 12)
		var img := PixelArt.npc_frame(n.sprite, f)
		if img != null:
			_blit(c, img, n.x, n.y + 6, face, 1, 1)
		else:
			_blit(c, PixelArt.sprite(n.sprite), n.x, n.y + 5, face, 1, 1)
	PixelArt.text_shadow(c, GameData.t("hud.npc." + id), n.x, n.y - 30, n.color, 1, 1)
	if w.near_npc() == id:
		_prompt(c, n.x, n.y - 38)


## L'Eco: copia traslucida della Corifea che ripete i tuoi movimenti due battute dopo, con una scia.
func _draw_eco(c: CanvasItem, x: float, y: float) -> void:
	var p := w.player
	_hub_trail.append([p.x, p.y, p.face])
	var delay := int(T.beat_ticks * 2)
	if _hub_trail.size() > delay + 12:
		_hub_trail.pop_front()
	var spawn: Dictionary = GameData.HUB.HUB_SPAWN
	var tex := PixelArt.sprite("corifea", "#bfe8ff")
	for e in [[10, 0.12], [5, 0.22], [0, 0.5 + 0.15 * sin(w.tick * 0.07)]]:
		var i: int = _hub_trail.size() - 1 - delay - int(e[0])
		var s: Array = _hub_trail[maxi(0, i)]
		var ox := clampf((s[0] - spawn.x) * 0.12, -10, 10)
		var oy := clampf((s[1] - spawn.y) * 0.08, -5, 5)
		_blit(c, tex, x + ox, y + 5 + oy, s[2], 1, 1, Color(1, 1, 1, e[1]))


func _draw_organ(c: CanvasItem, o: Dictionary) -> void:
	var k := 0.0 if w.cleared else EnvSys.organ_warn(w, o)
	c.draw_texture(_organ, Vector2(roundi(o.x - 10), roundi(o.y + 8 - 34)))
	if k <= 0:
		return
	var rgb := "255,240,160" if o.tuned else "255,140,90"
	_rect(c, o.x - 10, o.y - 26, 20, 34, _rgba(rgb, (0.15 + 0.45 * k) * 0.6))
	var angles := []
	var aim := atan2(w.player.y - o.y, w.player.x - o.x) if not o.tuned else -PI / 2
	match o.pattern:
		"croce":
			for i in 4:
				angles.append((PI / 4 if o.salvo % 2 == 1 else 0.0) + i * PI / 2)
		"anello":
			for i in 8:
				angles.append((o.salvo % 2) * (PI / 8) + i * PI / 4)
		"mira":
			if not o.tuned:
				for d in [-0.22, 0.0, 0.22]:
					angles.append(aim + d)
		_:
			if not o.tuned:
				for d in [-0.6, -0.3, 0.0, 0.3, 0.6]:
					angles.append(aim + d)
	var col := _rgba(rgb, 0.2 + 0.5 * k)
	for a in angles:
		c.draw_line(Vector2(o.x + cos(a) * 12, o.y + sin(a) * 12), Vector2(o.x + cos(a) * (12 + 22 * k), o.y + sin(a) * (12 + 22 * k)), col, 1.0)


func _draw_chime(c: CanvasItem, ch: Dictionary) -> void:
	var k := 0.0 if w.cleared else EnvSys.chime_warn(w, ch)
	var sway := roundi(sin(w.tick * 0.5) * 2 * k)
	c.draw_texture(_chime, Vector2(roundi(ch.x - 11 + sway), roundi(ch.y - 18)))
	if k > 0:
		_ring(c, ch.x, ch.y, 10 + 8 * k, _rgba("240,216,160", 0.15 + 0.5 * k))


# ─── Spoglie dei nemici rifatti ─────────────────────────────────────────
# La sim toglie il nemico appena muore; la vista ricorda dov'era e gioca lì la sua morte (6 fotogrammi),
# poi l'ultimo fotogramma resta a terra e svanisce in 3 s. Niente di questo tocca la sim.

const CORPSE_FADE := 180
var _alive2 := {}
var _corpses: Array = []
var _corpse_room := ""


## Stato della vista legato al mondo in corso: va azzerato quando ne parte un altro.
func reset_world() -> void:
	BossView.reset()
	_ev_react.clear()
	_ev_notes.clear()
	_mirror_hist.clear()
	_hub_trail.clear()
	_alive2.clear()
	_corpses.clear()
	_corpse_room = ""


func _track_corpses() -> void:
	var room := "%s:%s:%d" % [w.seed_text, str(w.node.get("id", "")), w.layout_version]
	if room != _corpse_room:
		_corpse_room = room
		_alive2.clear()
		_corpses.clear()
	var seen := {}
	for e in w.enemies:
		if e.dead or e.boss != null or not PixelArt.has_enemy2(e.def.sprite):
			continue
		seen[e.id] = true
		_alive2[e.id] = {"x": e.x, "y": e.y + e.def.radius, "sp": e.def.sprite, "face": 1 if w.player.x >= e.x else -1, "t0": w.tick}
	for id in _alive2.keys():
		if not seen.has(id):
			var d: Dictionary = _alive2[id]
			d.t0 = w.tick
			_corpses.append(d)
			_alive2.erase(id)
	_corpses = _corpses.filter(func(d): return w.tick - d.t0 < 22 + CORPSE_FADE)


func _draw_corpses(c: CanvasItem) -> void:
	for d in _corpses:
		var age: int = w.tick - d.t0
		var ms := age * 1000.0 / 60.0
		var frame := PixelArt.enemy2_index("death", ms)
		var a := 1.0 if age < 22 else clampf(1.0 - (age - 22) / float(CORPSE_FADE), 0, 1)
		_blit(c, PixelArt.enemy2_frame(d.sp, frame), d.x, d.y, d.face, 1, 1, Color(1, 1, 1, a))


func _draw_enemy(c: CanvasItem, e: Enemy) -> void:
	var def: Dictionary = e.def
	var sp_id: String = def.sprite
	var x := _lx(e)
	var y := _ly(e)
	if e.boss == null and PixelArt.has_enemy2(sp_id):
		_draw_enemy2(c, e, x, y)
		_draw_enemy_marks(c, e, x, y)
		return
	# Nemici comuni: fotogrammi di Aseprite (respiro, passo, carica e colpo già disegnati).
	var anim := e.boss == null and PixelArt.has_enemy_anim(sp_id)
	var tag := "idle"
	if e.state == "windup" or e.state == "act":
		tag = e.state
	elif _walking(e):
		tag = "move"
	var ms := w.tick * 1000.0 / 60.0 + e.id * 137
	var look := func(tint: Variant = null) -> Texture2D:
		return PixelArt.enemy_frame(sp_id, tag, ms, tint) if anim else PixelArt.sprite(sp_id, tint)
	var tex: Texture2D = look.call()
	var sx := 1.0
	var sy := 1.0 if anim else 1.0 + sin(w.tick * 0.18 + e.id) * 0.04
	var windup_len: float = 30.0 if e.boss != null else float(def.windup)
	if e.state == "windup":
		var k := clampf(e.t / windup_len, 0, 1)
		if not anim:
			sx = 1 + 0.2 * k
			sy = 1 - 0.2 * k
		x += ((e.t & 1) * 2 - 1) * k
		if k > 0.55 and (e.t >> 1) % 2 == 0:
			tex = look.call("#ffe08a")
	elif anim:
		pass  # Lo scatto e lo schianto sono già nei fotogrammi "act".
	elif e.state == "act" and (def.ai == "rusher" or def.ai == "slammer"):
		sx = 1.28 if def.ai == "rusher" else 1.2
		sy = 0.78 if def.ai == "rusher" else 0.8
	elif def.ai == "diver" and e.state == "act":
		sx = 0.8
		sy = 1.3
	var b: BossState = e.boss
	if b != null and BossView.has(b.id):
		# Boss rifatti: posa per gesto, trasformazioni e lampo già nei fotogrammi.
		tex = BossView.boss_texture(w, e)
		x = _lx(e)
		sx = 1.0
		sy = 1.0
	elif b != null and PixelArt.has_boss_anim(b.id):
		# Animazioni di Aseprite: respiro, carica e onda d'urto disegnati; resta metà dello stiramento da codice.
		var pose := "windup" if e.state == "windup" else ("act" if e.state == "act" else "idle")
		var pose_ms := w.tick * 1000.0 / 60.0 if pose == "idle" else e.t * 1000.0 / 60.0
		var white: bool = e.flash > 0 or (b.transition > 0 and (w.tick >> 2) % 2 == 1)
		tex = PixelArt.boss_anim_frame(b.id, pose, b.phase, pose_ms, white)
		sx = 1 + (sx - 1) * 0.3
		sy = 1 + (sy - 1) * 0.3
	elif b != null and PixelArt.has_boss_art(b.id):
		var pose := "windup" if e.state == "windup" else ("act" if e.state == "act" else "idle")
		var f := w.tick / 10
		tex = PixelArt.boss_frame(b.id, pose, b.phase, f)
		sx = 1 + (sx - 1) * 0.5
		sy = 1 + (sy - 1) * 0.5
		if b.transition > 0 and (w.tick >> 2) % 2:
			tex = PixelArt.boss_frame(b.id, pose, b.phase, f, true)
		if e.flash > 0:
			tex = PixelArt.boss_frame(b.id, pose, b.phase, f, true)
	else:
		if b != null and b.transition > 0 and (w.tick >> 2) % 2:
			tex = look.call("#6fd6ff")
		if e.flash > 0:
			tex = look.call("#ffffff")
	var face := 1 if b != null else ((1 if w.player.x >= e.x else -1) if e.state == "idle" else (1 if e.ax >= 0 else -1))
	if e.elite != null:
		var outline: Texture2D = look.call(e.elite.color)
		for o in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
			_blit(c, outline, x + o[0], y + def.radius + o[1], face, sx, sy)
	_blit(c, tex, x, y + def.radius, face, sx, sy)
	if b != null and BossView.has(b.id):
		var fl := BossView.flash_texture(e)
		if fl != null:
			_blit(c, fl, x, y + def.radius, face, sx, sy, Color(1, 1, 1, 0.5))
	if b != null:
		if e.shield > 0:
			_disc(c, x, y - 1, def.radius + 5, Color(0.5, 0.94, 0.87, 0.12))
			_ring(c, x, y - 1, def.radius + 5, Color(0.5, 0.94, 0.87, 0.9))
		return
	_draw_enemy_marks(c, e, x, y)


## Nemico rifatto (navata_enemies.lua): posa scelta dallo stato della sim; carica e recupero stirati sulla
## loro durata, colpo e morte nei fotogrammi; ombra a terra; lampo bianco nei primi 2 tick del colpo subito.
func _draw_enemy2(c: CanvasItem, e: Enemy, x: float, y: float) -> void:
	var def: Dictionary = e.def
	var sp_id: String = def.sprite
	var ms := w.tick * 1000.0 / 60.0 + e.id * 137
	var frame: int
	var white := false
	if e.state == "windup":
		var k := clampf(e.t / float(def.windup), 0, 0.999)
		frame = PixelArt.enemy2_index("windup", 0, k)
		x += ((e.t & 1) * 2 - 1) * k
	elif e.state == "act":
		frame = PixelArt.enemy2_index("act", e.t * 1000.0 / 60.0)
	elif e.state == "recover":
		frame = PixelArt.enemy2_index("recover", 0, clampf(e.t / float(maxi(1, int(def.recover))), 0, 0.999))
	elif e.flash > 0 and not def.poise:
		frame = PixelArt.enemy2_index("hit", 0)
	elif _walking(e):
		frame = PixelArt.enemy2_index("move", ms)
	else:
		frame = PixelArt.enemy2_index("idle", ms)
	if e.flash > T.flash_ticks - 2:
		white = true
	var face := (1 if w.player.x >= e.x else -1) if e.state == "idle" or e.state == "recover" else (1 if e.ax >= 0 else -1)
	var foot: float = y + def.radius
	_ellipse(c, roundi(x), roundi(foot), def.radius + 3, 2, Color(0.02, 0.03, 0.08, 0.45))
	if e.elite != null:
		var outline := PixelArt.enemy2_frame(sp_id, frame, e.elite.color)
		for o in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
			_blit(c, outline, x + o[0], foot + o[1], face, 1, 1)
	_blit(c, PixelArt.enemy2_frame(sp_id, frame, "#ffffff" if white else null), x, foot, face, 1, 1)


## Scudo, nome dell'élite, vita e stati sopra un nemico comune.
func _draw_enemy_marks(c: CanvasItem, e: Enemy, x: float, y: float) -> void:
	var def: Dictionary = e.def
	var sp_id: String = def.sprite
	if e.shield > 0:
		_disc(c, x, y - 1, def.radius + 5, Color(0.5, 0.94, 0.87, 0.12))
		_ring(c, x, y - 1, def.radius + 5, Color(0.5, 0.94, 0.87, 0.9))
	var sp_h := PixelArt.enemy2_height(sp_id) if PixelArt.has_enemy2(sp_id) else PixelArt.sprite(sp_id).get_height()
	var top := roundi(y + def.radius - sp_h - 3)
	if e.elite != null:
		PixelArt.text_shadow(c, GameData.t("hud.elite.%s" % e.elite.id), x, top - 14, e.elite.color, 1, 1)
	if e.hp < e.max_hp:
		var bw := maxf(10, def.radius * 2 + 4)
		_rect(c, roundi(x - bw / 2) - 1, top - 1, bw + 2, 3, INK)
		_rect(c, roundi(x - bw / 2), top, maxi(1, roundi(bw * clampf(e.hp / e.max_hp, 0, 1))), 1, _c(def.color))
	var ix := roundi(x - 6)
	for id in GameData.STATUS_IDS:
		var st = e.status[id]
		if st.stacks <= 0:
			continue
		var col: String = GameData.STATUSES[id].color
		match id:
			"burn":
				_icon(c, "flame", col, ix + 1, top - 5)
				PixelArt.text(c, str(st.stacks), ix + 4, top - 7, "#ffab6b")
				ix += 12 if st.stacks >= 10 else 8
			"charge":
				for i in st.stacks:
					_rect(c, ix + i * 3, top - 6, 3, 3, INK)
					_rect(c, ix + i * 3, top - 6, 2, 2, _c(col))
				ix += st.stacks * 3 + 2
			"stun":
				var a := w.tick * 0.2
				for k in 3:
					var ang := a + k * TAU / 3
					_rect(c, x + cos(ang) * 6, top - 8 + sin(ang) * 2, 1, 1, _c(col))
			_:
				_rect(c, ix - 1, top - 7, 5, 5, INK)
				_rect(c, ix, top - 6, 3, 3, _c(col))
				if st.stacks > 1:
					PixelArt.text(c, str(st.stacks), ix + 5, top - 7, col)
					ix += 13 if st.stacks >= 10 else 9
				else:
					ix += 5
	if e.stuck > 0:
		_icon(c, "note", "#d8ffd0", ix + 1, top - 5)
		PixelArt.text(c, str(e.stuck), ix + 4, top - 7, "#d8ffd0")


static func _swing_angle(base: float, phase: int, t: float, s: Dictionary, idx: int) -> float:
	var dir := 1 if idx % 2 == 0 else -1
	var half: float = s.arc / 2
	match phase:
		1: return base - dir * half
		2: return base + dir * half * (clampf((t - s.windup) / s.active, 0, 1) * 2 - 1)
		3: return base + dir * half
	return base


func _draw_fork(c: CanvasItem, x: float, y: float, ang: float, color: Color) -> void:
	var cx := cos(ang)
	var cy := sin(ang)
	var px := -cy * 1.5
	var py := cx * 1.5
	c.draw_line(Vector2(x + cx * 4, y + cy * 4), Vector2(x + cx * 9, y + cy * 9), color, 1.0)
	c.draw_line(Vector2(x + cx * 8 + px, y + cy * 8 + py), Vector2(x + cx * 14 + px, y + cy * 14 + py), color, 1.0)
	c.draw_line(Vector2(x + cx * 8 - px, y + cy * 8 - py), Vector2(x + cx * 14 - px, y + cy * 14 - py), color, 1.0)


func _draw_weapon(c: CanvasItem, a, x: float, y: float, color: Color, player: bool) -> void:
	var ws: WeaponState = a.ws
	var aim_ang := atan2(a.aim_y, a.aim_x)
	var hy := y - 4
	var white := Color(1, 1, 1, color.a)
	match w.weapon.id:
		"diapason":
			if ws.act == "swing":
				var s: Dictionary = w.weapon.combo[ws.idx]
				_draw_fork(c, x, hy, _swing_angle(atan2(ws.dy, ws.dx), ws.phase, ws.t, s, ws.idx), white if ws.phase == 2 else color)
			else:
				_draw_fork(c, x, hy, aim_ang, color)
			if player and ws.parry > 0:
				_ring(c, x, hy + 1, 9, Color(1, 1, 1, 0.85))
		"arco":
			var k := clampf(ws.charge / w.weapon.chargeTicks, 0, 1) if ws.charging else 0.0
			var cx := cos(aim_ang)
			var cy := sin(aim_ang)
			var bx := x + cx * 6
			var by := hy + cy * 6
			var o := Vector2(bx - cx * 3, by - cy * 3)
			c.draw_arc(o, 6, aim_ang - 1.1, aim_ang + 1.1, 10, color, 1.0)
			var e1 := o + Vector2(cos(aim_ang - 1.1), sin(aim_ang - 1.1)) * 6
			var e2 := o + Vector2(cos(aim_ang + 1.1), sin(aim_ang + 1.1)) * 6
			var pull := 1 + k * 5
			c.draw_polyline(PackedVector2Array([e1, Vector2(bx - cx * pull, by - cy * pull), e2]), _c("#f1e6c0", color.a), 1.0)
			if ws.charging:
				var full := k >= 0.95
				c.draw_arc(Vector2(x, y + 1), 10, -PI / 2, -PI / 2 + TAU * k, 24, white if full and (w.tick >> 2) % 2 == 0 else color, 1.0)
		"campane":
			var back := (-0.9 if ws.phase == 1 else (0.6 if ws.phase == 2 else 0.3)) if ws.act == "strike" else 0.0
			var ang = aim_ang + back * (a.face if a.face != 0 else 1)
			var hx := x + cos(ang) * 10
			var hy2 := hy + sin(ang) * 10
			c.draw_line(Vector2(x + cos(ang) * 3, hy + sin(ang) * 3), Vector2(hx, hy2), _c("#c9b37a", color.a), 1.0)
			_rect(c, hx - 2, hy2 - 2, 4, 4, white if ws.phase == 2 else color)
		"metronomo":
			var ang := atan2(ws.dy, ws.dx) if ws.beam else aim_ang
			c.draw_line(Vector2(x + cos(ang) * 3, hy + sin(ang) * 3), Vector2(x + cos(ang) * 11, hy + sin(ang) * 11), _c("#c8d0ff", color.a), 1.0)
			_rect(c, roundi(x + cos(ang) * 11) - 1, roundi(hy + sin(ang) * 11) - 1, 3, 3, white if ws.beam else color)


# ─── Proiettili ed effetti ─────────────────────────────────────────────

func _draw_fx_add(c: CanvasItem) -> void:
	if w == null:
		return
	var every := maxi(1, ceili(w.projectiles.size() / float(GLOW_BUDGET)))
	for i in range(0, w.projectiles.size(), every):
		var pr: Projectile = w.projectiles[i]
		_glow(c, _glow16, _lx(pr) - 8, _ly(pr) - 8, Color(1, 0.81, 0.36, 0.8) if pr.friendly else Color(1, 0.27, 0.43, 0.75))
	_draw_beams(c)
	_draw_motes(c)
	for a in fx.arcs:
		var k: float = a.life / a.max
		var r_in: float = a.range * (0.5 + 0.2 * (1 - k))
		var pts := PackedVector2Array()
		var n := 16
		for i in n + 1:
			var ang: float = a.ang - a.arc / 2 + a.arc * i / n
			pts.append(Vector2(a.x + cos(ang) * a.range, a.y + sin(ang) * a.range))
		for i in range(n, -1, -1):
			var ang: float = a.ang - a.arc / 2 + a.arc * i / n
			pts.append(Vector2(a.x + cos(ang) * r_in, a.y + sin(ang) * r_in))
		c.draw_colored_polygon(pts, Color(a.color, 0.75 * k))
	_draw_parts(c, true)
	for b in fx.beams:
		c.draw_line(Vector2(b.x1, b.y1), Vector2(b.x2, b.y2), Color(b.color, b.life / b.max), 2.0)
	for pu in fx.pulses:
		c.draw_line(Vector2(pu.x + pu.dx * 8, pu.y + pu.dy * 8), Vector2(pu.x + pu.dx * pu.len, pu.y + pu.dy * pu.len), Color(pu.color, pu.life / pu.max), pu.width)
	var many := fx.bolts.size() > BOLT_BUDGET
	for bi in range(maxi(0, fx.bolts.size() - BOLT_BUDGET), fx.bolts.size()):
		var b: Dictionary = fx.bolts[bi]
		var a: float = b.life / b.max
		var pts: Array = b.pts
		var line := PackedVector2Array([Vector2(pts[0], pts[1])])
		for i in range(2, pts.size(), 2):
			var p0 := Vector2(pts[i - 2], pts[i - 1])
			var p1 := Vector2(pts[i], pts[i + 1])
			for s in range(1, 5):
				var j := 0.0 if s == 4 else (fx.rand() * 2 - 1) * 5
				line.append(p0.lerp(p1, s / 4.0) + Vector2(j, j))
		c.draw_polyline(line, Color("#fff27a", a), 2.0)
		if not many:
			c.draw_polyline(line, Color(1, 1, 1, a), 1.0)


func _draw_beams(c: CanvasItem) -> void:
	if w.weapon.id != "metronomo":
		return
	var rng: float = w.weapon.range * w.stats.beamRange * w.stats.weaponRange
	var actors := []
	var p := w.player
	if p.ws.beam:
		actors.append([p, _lx(p), _ly(p), "#6fd6ff"])
	for i in w.voices.size():
		var v = w.voices[i]
		if v.active and v.ws.beam:
			actors.append([v, _lx(v), _ly(v), Fx.voice_color(i)])
	var beat := float(w.tick % T.beat_ticks) / T.beat_ticks
	for it in actors:
		var a = it[0]
		var x: float = it[1]
		var y: float = it[2]
		var dx: float = a.ws.dx
		var dy: float = a.ws.dy
		var al := 0.55 + 0.35 * (1 - beat) if a.src < 0 else 0.35
		c.draw_line(Vector2(x + dx * 8, y - 3 + dy * 8), Vector2(x + dx * rng, y - 3 + dy * rng), _c(it[3], al), 1 + mini(3, a.ws.streak) * 0.5)
		_glow(c, _glow40, x + dx * rng - 20, y - 3 + dy * rng - 20, Color(1, 1, 1, 0.35 * 0.5))


func _draw_parts(c: CanvasItem, add: bool) -> void:
	for p in fx.parts:
		if p.add != add:
			continue
		var q := ceilf(p.life / p.max * 8) / 8
		c.draw_rect(Rect2(roundi(p.x), roundi(p.y), p.size, p.size), Color(p.color, q))


func _draw_fx(c: CanvasItem) -> void:
	if w == null:
		return
	BossView.draw_death(self, c, w)
	for friendly in [true, false]:
		var col := _c("#ffcf5c" if friendly else "#ff5a7a")
		for pr in w.projectiles:
			if pr.friendly != friendly:
				continue
			var x := roundi(_lx(pr))
			var y := roundi(_ly(pr))
			if not friendly and BossView.draw_bullet(c, pr, x, y):
				continue
			c.draw_rect(Rect2(x - 2, y - 1, 4, 2), col)
			c.draw_rect(Rect2(x - 1, y - 2, 2, 4), col)
	for pr in w.projectiles:
		if pr.look == "":
			c.draw_rect(Rect2(roundi(_lx(pr)) - 1, roundi(_ly(pr)) - 1, 2, 2), Color.WHITE)
	_draw_waves(c)
	_draw_parts(c, false)
	for n in fx.numbers:
		var col: Color = n.color
		PixelArt.text_shadow(c, n.text, n.x, n.y, Color(col, minf(1, n.life / n.max * 2.5)), n.scale, 1)


func _draw_waves(c: CanvasItem) -> void:
	var h := ARENA_Y1 - ARENA_Y0
	for wv in w.waves:
		if wv.t < wv.warn:
			var k = float(wv.t) / wv.warn
			var x: float = ARENA_X0 if wv.dir > 0 else ARENA_X1
			var pulse := 0.4 + 0.5 * absf(sin(wv.t * 0.3))
			_rect(c, x if wv.dir > 0 else x - 4, ARENA_Y0, 4, h, _rgba("190,240,255", pulse * (0.4 + 0.6 * k)))
			var col := _rgba("190,240,255", 0.3 + 0.5 * k)
			for y in range(ARENA_Y0 + 12, ARENA_Y1, 24):
				var ax: float = x + wv.dir * (8 + 10 * k)
				c.draw_polyline(PackedVector2Array([Vector2(ax - wv.dir * 4, y - 4), Vector2(ax, y), Vector2(ax - wv.dir * 4, y + 4)]), col, 1.0)
			continue
		var x0 := roundi(wv.pos - wv.width / 2)
		_rect(c, x0, ARENA_Y0, wv.width, h, Color(0.47, 0.78, 0.94, 0.35))
		_rect(c, x0 + wv.width - 2 if wv.dir > 0 else x0, ARENA_Y0, 2, h, Color(0.86, 0.98, 1, 0.85))
		var y := ARENA_Y0 + (w.tick * 3) % 9
		while y < ARENA_Y1:
			_rect(c, x0 + wv.width if wv.dir > 0 else x0 - 2, y, 2, 2, Color(1, 1, 1, 0.7))
			y += 9


# ─── Velo: gelo, vignetta, lampo ───────────────────────────────────────

func _draw_veil(c: CanvasItem) -> void:
	if w == null:
		return
	if w.freeze > 0:
		c.draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.63, 0.75, 1, 0.16))
	c.draw_texture(_vignette, Vector2.ZERO)
	if fx.flash_a > 0:
		c.draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(fx.flash_color, fx.flash_a))
