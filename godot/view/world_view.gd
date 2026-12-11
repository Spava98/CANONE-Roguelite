class_name WorldView
extends Node2D
## Disegna World in pixel art a 480×270, come la versione browser (porting di GameView in render.ts, modalità run).
## Strati in ordine: pavimento (ridisegnato solo al cambio di stanza), terreno, bagliori additivi, oggetti, entità,
## proiettili ed effetti (additivi e normali), velo finale. Il canvas di Godot ha un solo modo di fusione per nodo,
## quindi le parti `lighter` di render.ts stanno negli strati additivi.

const ARENA_X0 := SimConst.ARENA_X0
const ARENA_Y0 := SimConst.ARENA_Y0
const ARENA_X1 := SimConst.ARENA_X1
const ARENA_Y1 := SimConst.ARENA_Y1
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
	for k in _layers:
		if k != "veil":
			_layers[k].position = shake
		if k != "floor":
			_layers[k].queue_redraw()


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
	var r := Rng.new(Rng.hash_string("%s::floor::%s" % [w.seed_text, w.node.id]))
	var aw := ARENA_X1 - ARENA_X0
	var ah := ARENA_Y1 - ARENA_Y0
	var boss: bool = w.node.kind == "boss"
	var special: bool = w.node.kind == "shop" or w.node.kind == "fountain"
	var P: Dictionary = w.biome.palette
	_rect(c, -20, -20, VIEW_W + 40, VIEW_H + 40, _c(P.bg))
	var brick := _c(P.brick)
	for y in range(0, VIEW_H, 8):
		_rect(c, 0, y, VIEW_W, 1, brick)
		var x0 := 8 if (y / 8) % 2 else 0
		for x in range(x0, VIEW_W, 16):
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
				_ring(c, SimConst.CENTER_X, SimConst.CENTER_Y, rad, rc)
	for i in 8:
		_rect(c, ARENA_X0, ARENA_Y0 + i, aw, 1, Color(0, 0, 0, 0.45 * (1 - i / 8.0)))
	_rect(c, ARENA_X0 - 2, ARENA_Y0 - 8, aw + 4, 8, _c(P.wall))
	_rect(c, ARENA_X0 - 2, ARENA_Y0 - 8, aw + 4, 1, _c(P.wallTop))
	c.draw_rect(Rect2(ARENA_X0 - 0.5, ARENA_Y0 - 0.5, aw + 1, ah + 1), _c(P.border), false, 1.0)
	_rect(c, SimConst.CENTER_X - 12, ARENA_Y1, 24, 4, INK)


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
		"boon": return "dono"
		"notes": return "note"
		"heal": return "cura"
		"partitura": return "partitura"
	return ""


static func node_icon(n: Dictionary) -> Array:
	match n.kind:
		"shop": return ["shop", "#ffd27a"]
		"fountain": return ["fountain", "#6fd6ff"]
		"boss": return ["boss", "#ff5a7a"]
		"miniboss": return ["boss", "#c89aff"]
		"event": return ["event", "#c8d0ff"]
	match n.get("reward"):
		"relic": return ["relic", "#ffcf5c"]
		"boon": return ["boon", GameData.TIMBRO_COLOR.get(n.get("timbro") if n.get("timbro") != null else "ottoni", "#ffffff")]
		"notes": return ["notes", "#ffd27a"]
		"heal": return ["heal", "#ff6b81"]
		"partitura": return ["score", "#9be7ff"]
	return ["relic", "#8c95bd"]


func _draw_doors(c: CanvasItem) -> void:
	var open: bool = w.cleared and w.mode == "run"
	for d in w.doors:
		var n: Dictionary = w.map.nodes[d.nodeId]
		var ic := node_icon(n)
		var x := roundi(d.x)
		_rect(c, x - 12, 9, 24, ARENA_Y0 - 9 + 1, INK)
		if open:
			var pulse := 0.55 + 0.25 * sin(w.tick * 0.12)
			_rect(c, x - 10, 11, 20, ARENA_Y0 - 11, _c(ic[1], pulse))
		else:
			_rect(c, x - 10, 11, 20, ARENA_Y0 - 11, _c("#0a0d1a"))
			for bx in range(x - 8, x + 9, 4):
				_rect(c, bx, 11, 1, ARENA_Y0 - 11, _c("#34448a"))
		var cursed: bool = n.get("cursed", false) == true
		var frame := _c("#b05cff" if cursed else "#5567a6")
		_rect(c, x - 12, 9, 24, 2, frame)
		if cursed:
			_rect(c, x - 12, 9, 2, ARENA_Y0 - 9, frame)
			_rect(c, x + 10, 9, 2, ARENA_Y0 - 9, frame)
		var mod := Color(1, 1, 1, 1.0 if open else 0.45)
		var cat := node_category(n)
		if cat != "":
			_item(c, PixelArt.category_icon(cat, n.get("timbro") if cat == "dono" else null), x, 8, mod)
		else:
			_icon(c, ic[0], ic[1], x, 4, mod)
		if cursed:
			_icon(c, "boss", "#b05cff", x + 10, 4, mod)
		if n.get("elite", false) == true:
			_icon(c, "boss", "#ff5a5a", x - 10, 4, mod)


# ─── Bagliori del terreno (additivi) ───────────────────────────────────

func _draw_ground_add(c: CanvasItem) -> void:
	if w == null:
		return
	var p := w.player
	_glow(c, _glow_warm, _lx(p) - 60, _ly(p) - 60, Color(1, 0.86, 0.59, 0.22 * (0.7 + 0.3 * fx.beat_pulse)))
	if w.cleared and w.mode == "run":
		var pulse := 0.55 + 0.25 * sin(w.tick * 0.12)
		for d in w.doors:
			_glow(c, _glow40, roundi(d.x) - 20, 0, Color(1, 1, 1, 0.35 * 0.5 * pulse))


# ─── Telegrafi, anelli, ombre ──────────────────────────────────────────

func _draw_ground2(c: CanvasItem) -> void:
	if w == null:
		return
	for s in w.spawns:
		if s.t > 45:
			continue
		var col := _c(s.def.color, 0.35 + 0.5 * (1 - s.t / 45.0))
		_ring(c, s.x, s.y, 3 + s.t * 0.35, col)
		_rect(c, roundi(s.x) - 1, roundi(s.y) - 1, 2, 2, col)
	for h in w.hazards:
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


func _draw_props_add(c: CanvasItem) -> void:
	if w == null:
		return
	if w.mode == "hub":
		_draw_portal_add(c)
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
			"relic", "score":
				_glow(c, _glow40, x - 20, y - 20 + bob, soft)
			"boon":
				_glow(c, _glow40, x - 20, y - 20 + bob, Color(soft, 0.35 * (0.7 + 0.3 * sin(w.tick * 0.15))))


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
	if al != null and w.node.get("event") != null:
		scene = PixelArt.event_frame(w.node.event, w.tick / 8, al.used)
	if al != null and scene != null:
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
				_item(c, PixelArt.item_icon("relic", pk.relic), x, y + bob)
			"boon":
				_item(c, PixelArt.category_icon("dono", pk.timbro if pk.timbro != null else "ottoni"), x, y + bob)
			"heal":
				_icon(c, "heal", "#ff6b81", x, y + bob)
			"score":
				_item(c, PixelArt.item_icon("partitura", pk.relic), x, y + bob)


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
			_item(c, PixelArt.item_icon("relic", ped.relic), x, y - 7 + bob)
		"boon":
			_item(c, PixelArt.category_icon("dono", ped.timbro if ped.timbro != null else "ottoni"), x, y - 7 + bob)
		"reroll":
			_icon(c, "reroll", "#c8d0ff", x, y - 6 + bob)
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
	for g in fx.ghosts:
		_blit(c, PixelArt.sprite(hero, g.color), g.x, g.y + 5, g.face, 1.15, 0.9, Color(1, 1, 1, 0.45 * g.life / g.max))
	var items := []
	for i in w.obstacles.size():
		var ob: Dictionary = w.obstacles[i]
		items.append([ob.y + ob.r, 0, i])
	for i in w.enemies.size():
		var e: Enemy = w.enemies[i]
		if not e.dead and not e.under:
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
				else:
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
				_blit(c, PixelArt.sprite(hero, "#6a6a7a" if v.muted else color), x, y + 5, v.face, 1.25 if v.dashing else 1.0, 0.8 if v.dashing else 1.0, mod)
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
				var tex := PixelArt.sprite(hero, "#ffffff") if charged and (w.tick >> 3) % 2 == 0 else PixelArt.sprite(hero)
				_blit(c, tex, x, y + 5, p.face, 1.3 if dash else 1.0 - bob, 0.75 if dash else 1.0 + bob)
				_draw_weapon(c, p, x, y, _c("#ff9de0" if p.next_mult > 1 else w.weapon.color), true)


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


func _draw_enemy(c: CanvasItem, e: Enemy) -> void:
	var def: Dictionary = e.def
	var sp_id: String = def.sprite
	var x := _lx(e)
	var y := _ly(e)
	var tex := PixelArt.sprite(sp_id)
	var sx := 1.0
	var sy := 1.0 + sin(w.tick * 0.18 + e.id) * 0.04
	var windup_len: float = 30.0 if e.boss != null else float(def.windup)
	if e.state == "windup":
		var k := clampf(e.t / windup_len, 0, 1)
		sx = 1 + 0.2 * k
		sy = 1 - 0.2 * k
		x += ((e.t & 1) * 2 - 1) * k
		if k > 0.55 and (e.t >> 1) % 2 == 0:
			tex = PixelArt.sprite(sp_id, "#ffe08a")
	elif e.state == "act" and (def.ai == "rusher" or def.ai == "slammer"):
		sx = 1.28 if def.ai == "rusher" else 1.2
		sy = 0.78 if def.ai == "rusher" else 0.8
	elif def.ai == "diver" and e.state == "act":
		sx = 0.8
		sy = 1.3
	var b: BossState = e.boss
	if b != null and PixelArt.has_boss_art(b.id):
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
			tex = PixelArt.sprite(sp_id, "#6fd6ff")
		if e.flash > 0:
			tex = PixelArt.sprite(sp_id, "#ffffff")
	var face := 1 if b != null else ((1 if w.player.x >= e.x else -1) if e.state == "idle" else (1 if e.ax >= 0 else -1))
	if e.elite != null:
		var outline := PixelArt.sprite(sp_id, e.elite.color)
		for o in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
			_blit(c, outline, x + o[0], y + def.radius + o[1], face, sx, sy)
	_blit(c, tex, x, y + def.radius, face, sx, sy)
	if e.shield > 0:
		_disc(c, x, y - 1, def.radius + 5, Color(0.5, 0.94, 0.87, 0.12))
		_ring(c, x, y - 1, def.radius + 5, Color(0.5, 0.94, 0.87, 0.9))
	if b != null:
		return
	var sp_h := PixelArt.sprite(sp_id).get_height()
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
	for friendly in [true, false]:
		var col := _c("#ffcf5c" if friendly else "#ff5a7a")
		for pr in w.projectiles:
			if pr.friendly != friendly:
				continue
			var x := roundi(_lx(pr))
			var y := roundi(_ly(pr))
			c.draw_rect(Rect2(x - 2, y - 1, 4, 2), col)
			c.draw_rect(Rect2(x - 1, y - 2, 2, 4), col)
	for pr in w.projectiles:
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
