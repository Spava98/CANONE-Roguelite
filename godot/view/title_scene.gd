class_name TitleScene
extends Node2D
## Porting di src/game/titleScene.ts: la scena dei menu, la cattedrale sommersa vista dal fondo della navata.
## Raggi di luce dall'acqua, rosone che pulsa, bolle e note che salgono, coro in silhouette e la Corifea con
## due Voci che la seguono in ritardo. Dipende solo dal tempo: nessuno stato di gioco.

const W := 480
const H := 270
const ROSE := Vector2(240, 74)
const ROSE_R := 30.0

var _t := 0.0
var _motes: Array = []
var _seed := 0xc0de
var _bg: Node2D
var _light: Node2D
var _fg: Node2D
var _glow_tex: Texture2D
var _vignette: Texture2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg = Node2D.new()
	_light = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_fg = Node2D.new()
	for n in [_bg, _light, _fg]:
		add_child(n)
	_bg.draw.connect(_draw_bg)
	_light.draw.connect(_draw_light)
	_fg.draw.connect(_draw_fg)
	_glow_tex = _radial([[0.0, Color(1, 0.84, 0.55, 1)], [0.4, Color(0.43, 0.84, 1, 0.35)], [1.0, Color(0, 0, 0, 0)]], 64)
	_vignette = _radial([[0.0, Color(0, 0, 0, 0)], [0.56, Color(0, 0, 0, 0)], [1.0, Color(0.008, 0.012, 0.03, 0.75)]], 256)
	for i in 70:
		_motes.append(_spawn(true))


static func _radial(stops: Array, size: int) -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops.map(func(s): return s[0]))
	g.colors = PackedColorArray(stops.map(func(s): return s[1]))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = size
	t.height = size
	return t


## Generatore locale (lcg della versione TS): la scena non tocca gli stream del gioco.
func _rand() -> float:
	_seed = (_seed * 1664525 + 1013904223) & 0xffffffff
	return _seed / 4294967296.0


func _spawn(anywhere: bool) -> Dictionary:
	var r := _rand()
	var kind := "bubble" if r < 0.45 else ("note" if r < 0.7 else "dust")
	var x := 20 + _rand() * (W - 40)
	var y := _rand() * H if anywhere else H + 4 + _rand() * 30
	var v := 10 + _rand() * 14 if kind == "bubble" else (6 + _rand() * 6 if kind == "note" else 2 + _rand() * 3)
	return {"x": x, "y": y, "v": v, "ph": _rand() * TAU, "kind": kind}


func _process(delta: float) -> void:
	var dt := minf(0.1, delta)
	_t += dt
	for m in _motes:
		m.y -= m.v * dt
		if m.y < -8:
			m.merge(_spawn(false), true)
	_bg.queue_redraw()
	_light.queue_redraw()
	_fg.queue_redraw()


static func _quad(a: Vector2, ctrl: Vector2, b: Vector2, steps := 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		var k := float(i) / steps
		out.append(a.lerp(ctrl, k).lerp(ctrl.lerp(b, k), k))
	return out


static func _rgb(r: float, g: float, b: float, a := 1.0) -> Color:
	return Color(r / 255.0, g / 255.0, b / 255.0, a)


func _draw_bg() -> void:
	var c := _bg
	# Acqua profonda: gradiente verticale a bande.
	for y in H:
		var k := float(y) / H
		var col := Color("#0e3346").lerp(Color("#0a1a33"), k / 0.45) if k < 0.45 else Color("#0a1a33").lerp(Color("#04050c"), (k - 0.45) / 0.55)
		c.draw_rect(Rect2(0, y, W, 1), col)
	# Archi della navata, dal fondo (piccoli, chiari) verso chi guarda (grandi, scuri).
	for k in range(4, -1, -1):
		var t := k / 4.0
		var half := 70 + (1 - t) * 175
		var top := 30 + t * 34
		var base := 205 + (1 - t) * 30
		var shade := roundf(10 + t * 22)
		var pw := 6 + (1 - t) * 14
		var fill := _rgb(shade - 4, shade + 6, shade + 22)
		c.draw_rect(Rect2(roundf(W / 2.0 - half - pw), top + 20, roundf(pw), base - top), fill)
		c.draw_rect(Rect2(roundf(W / 2.0 + half), top + 20, roundf(pw), base - top), fill)
		var arch := _quad(Vector2(W / 2.0 - half, top + 40), Vector2(W / 2.0 - half, top - 8), Vector2(W / 2.0, top - 22 + t * 10))
		arch.append_array(_quad(Vector2(W / 2.0, top - 22 + t * 10), Vector2(W / 2.0 + half, top - 8), Vector2(W / 2.0 + half, top + 40)))
		c.draw_polyline(arch, _rgb(shade + 8, shade + 20, shade + 40), 2 + (1 - t) * 3)
	# Rosone: vetri spenti (la luce la aggiunge la scena).
	c.draw_circle(ROSE, ROSE_R + 3, Color("#081426"))
	var glass := ["#1d5a6e", "#6e5a1d", "#3a2a6e", "#1d6e4a"]
	for i in 12:
		var a0 := i / 12.0 * TAU + 0.04
		var a1 := (i + 1) / 12.0 * TAU - 0.04
		var pts := PackedVector2Array([ROSE])
		for s in 7:
			var a := lerpf(a0, a1, s / 6.0)
			pts.append(ROSE + Vector2(cos(a), sin(a)) * ROSE_R)
		c.draw_colored_polygon(pts, Color(glass[i % 4]))
	c.draw_circle(ROSE, 9, Color("#081426"))
	c.draw_circle(ROSE, 5, Color("#c9a24a"))
	# Pavimento allagato.
	for y in range(214, H, 3):
		var k := float(y - 214) / (H - 214)
		c.draw_rect(Rect2(roundf(W / 2.0 - 120 - k * 140), y, roundf(240 + k * 280), 1), _rgb(80, 150, 190, 0.05 + 0.08 * k))
	# Superficie dell'acqua in alto: bande che ondeggiano.
	for i in 6:
		var y := 4 + i * 5
		var col := _rgb(150, 230, 255, 0.05 - i * 0.007)
		for x in range(0, W, 6):
			c.draw_rect(Rect2(x, roundf(y + sin(x * 0.05 + _t * 1.3 + i) * 2), 4, 1), col)


func _draw_light() -> void:
	var c := _light
	# Raggi di luce dall'acqua.
	for i in 6:
		var sway := sin(_t * 0.35 + i * 1.7) * 18
		var x := 70 + i * 68 + sway
		var a := maxf(0.0, 0.035 + 0.025 * sin(_t * 0.8 + i * 2.1))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, 0), Vector2(x + 6, 0), Vector2(x + 34 + sway * 0.6, H), Vector2(x - 30 + sway * 0.6, H)]), _rgb(159, 232, 255, a))
	# Il rosone pulsa a tempo lento.
	var pulse := 0.5 + 0.5 * sin(_t * 1.6)
	var r := ROSE_R * 2.6
	c.draw_texture_rect(_glow_tex, Rect2(ROSE.x - r, ROSE.y - r, r * 2, r * 2), false, Color(1, 1, 1, 0.22 + 0.12 * pulse))


func _draw_fg() -> void:
	var c := _fg
	for m in _motes:
		var x := roundf(m.x + sin(_t * 0.9 + m.ph) * (6 if m.kind == "note" else 3))
		var y := roundf(m.y)
		match m.kind:
			"bubble":
				c.draw_rect(Rect2(x, y, 2, 2), _rgb(180, 240, 255, 0.45))
				c.draw_rect(Rect2(x, y, 1, 1), Color(1, 1, 1, 0.6))
			"note":
				var a := clampf((H - y) / 80.0, 0, 1) * minf(1.0, y / 60.0)
				var col := _rgb(255, 207, 92, 0.55 * maxf(0.0, a))
				c.draw_rect(Rect2(x, y + 4, 3, 2), col)
				c.draw_rect(Rect2(x + 2, y, 1, 5), col)
				c.draw_rect(Rect2(x + 3, y + 1, 1, 1), col)
			_:
				c.draw_rect(Rect2(x, y, 1, 1), _rgb(200, 220, 255, 0.25))
	_draw_choir(c)
	c.draw_texture_rect(_vignette, Rect2(W / 2.0 - W * 0.62, H / 2.0 - W * 0.62, W * 1.24, W * 1.24), false)


func _draw_choir(c: CanvasItem) -> void:
	var singers := [[92, 222, 0.8], [132, 216, 0.85], [172, 212, 0.9], [308, 212, 0.9], [348, 216, 0.85], [388, 222, 0.8]]
	for i in singers.size():
		var p: Array = singers[i]
		_figure(c, p[0], p[1], p[2], sin(_t * 1.6 + i * 0.7) * 1.2, Color("#03050b"), _rgb(111, 214, 255, 0.35), 1.0)
	var sway := func(k: float) -> float: return sin((_t - k * 0.9) * 1.2) * 5
	_figure(c, 240 + sway.call(2), 236, 1.05, 0, Color("#1b3a52"), _rgb(159, 232, 255, 0.5), 0.22)
	_figure(c, 240 + sway.call(1), 236, 1.05, 0, Color("#1b3a52"), _rgb(159, 232, 255, 0.6), 0.38)
	_figure(c, 240 + sway.call(0), 236, 1.1, sin(_t * 1.6), Color("#05070f"), _rgb(255, 207, 92, 0.85), 1.0)


## Figura incappucciata, con un filo di luce sul lato del rosone.
func _figure(c: CanvasItem, x: float, y: float, s: float, breath: float, fill: Color, rim: Color, alpha: float) -> void:
	var h := 38 * s + breath
	var w := 14 * s
	var hood_r := _quad(Vector2(x, y - h), Vector2(x + w * 0.55, y - h), Vector2(x + w * 0.5, y - h * 0.72), 6)
	var hood_l := _quad(Vector2(x - w * 0.5, y - h * 0.72), Vector2(x - w * 0.55, y - h), Vector2(x, y - h), 6)
	var pts := PackedVector2Array(hood_r)
	pts.append(Vector2(x + w, y))
	pts.append(Vector2(x - w, y))
	pts.append_array(hood_l)
	c.draw_colored_polygon(pts, Color(fill, alpha))
	var edge := _quad(Vector2(x, y - h), Vector2(x - w * 0.55, y - h), Vector2(x - w * 0.5, y - h * 0.72), 6)
	edge.append(Vector2(x - w, y))
	c.draw_polyline(edge, Color(rim, rim.a * alpha), 1)
