class_name Passages
extends RefCounted
## I passaggi fra i livelli (docs/plan/passaggi.md): il buco nel pavimento della stanza del boss. Dal Sagrato
## invece ci si tuffa nella pozza sotto la vetrata (SagratoView). Arte da art/aseprite/passaggi.lua. Le regole stanno in World (`passage`, `descending`).

const DIR := "res://assets/passages/"
const CELL := Vector2i(112, 80)
const CENTER := Vector2(56, 44)
const OPEN_FRAMES := 10
const LOOP_FRAMES := 8
const ROWS := ["canneto", "biblioteca", "campanile", "silenzio"]
const COLORS := {"navata": "#6fd6ff", "canneto": "#ffd27a", "biblioteca": "#c4a6ff", "campanile": "#ffb27a", "silenzio": "#d8d4c8"}

static var _sheet: Texture2D = load(DIR + "passages.png")


static func color(biome: String) -> String:
	return COLORS.get(biome, "#f1e6c0")


## Fotogramma del foglio: prima l'apertura, poi il ciclo; -1 se è ancora chiuso.
static func frame(ps: Dictionary, tick: int) -> int:
	if ps.t < 0:
		return -1
	if ps.t < World.PASSAGE_OPEN:
		return mini(OPEN_FRAMES - 1, int(ps.t) * OPEN_FRAMES / World.PASSAGE_OPEN)
	return OPEN_FRAMES + (tick / 7) % LOOP_FRAMES


static func draw(c: CanvasItem, w: World) -> void:
	var ps = w.passage
	if ps == null:
		return
	var f := frame(ps, w.tick)
	if f >= 0:
		c.draw_texture_rect_region(_sheet, Rect2(Vector2(roundi(ps.x), roundi(ps.y)) - CENTER, CELL), Rect2(Vector2i(f, ROWS.find(ps.to)) * CELL, CELL))


## Alone e scintille che salgono (strato additivo). Dal Silenzio non sale niente: ci cade dentro la polvere.
static func draw_light(c: CanvasItem, w: World, glow: Texture2D) -> void:
	var ps = w.passage
	if ps == null or ps.t < 0:
		return
	var k := clampf(float(ps.t) / World.PASSAGE_OPEN, 0, 1)
	var col := PixelArt.col(color(ps.to))
	var down: bool = ps.to == "silenzio"
	var g := (0.10 if down else 0.3) * k * (0.85 + 0.15 * sin(w.tick * 0.06))
	c.draw_texture_rect(glow, Rect2(ps.x - 70, ps.y - 52, 140, 100), false, Color(col, g))
	for i in 12:
		var h := fposmod(w.tick * 0.012 + i * 0.381, 1.0)
		var a := i * 2.4
		var r := 26.0 * (1.5 * (1 - h) if down else 0.9)
		var y: float = ps.y + sin(a) * r * 0.6 - (0.0 if down else h * 46)
		c.draw_rect(Rect2(roundi(ps.x + cos(a) * r + sin(w.tick * 0.03 + i) * 2), roundi(y), 1, 1), Color(col, k * 0.8 * sin(h * PI)))


## Dove porta e il tasto per scendere.
static func draw_label(v, c: CanvasItem, w: World) -> void:
	if not w.passage_ready():
		return
	var ps: Dictionary = w.passage
	var near := w.near_passage()
	plate(c, GameData.t("hud.biome.%s" % ps.to), ps.x, ps.y - 42, Color(PixelArt.col(color(ps.to)), 1.0 if near else 0.8))
	if near:
		v._prompt(c, ps.x, ps.y - 52)


## Scritta su una targhetta scura: si legge anche sopra vetri accesi e fontane.
static func plate(c: CanvasItem, text: String, x: float, y: float, col: Color) -> void:
	var wd := PixelArt.text_width(text) + 6
	c.draw_rect(Rect2(roundi(x - wd / 2.0), roundi(y) - 3, wd, 11), Color(0.03, 0.04, 0.08, 0.8))
	PixelArt.text(c, text, x, y, col, 1, 1)


## Il tuffo (docs/plan/passaggi.md): si raccoglie sul bordo, salta ad arco girando su di sé con le mani giunte, entra di
## testa. Nell'acqua il corpo sparisce sotto il pelo; nei pozzi si vede cadere verso il fondo, sempre più piccolo.
const ARC := 36.0
## Centro del corpo sopra i piedi, e distanza dalle mani al centro.
const MID := 14.0
## Quanto dura l'entrata, in frazione della discesa.
const ENTER := 0.13
## La rotazione va a scatti di 15 gradi: i pixel restano puliti.
const TURN := PI / 12


## Dov'è il corpo a `k` (0–1) della discesa: {f, pos (centro), angle, scale, clip (riga dell'acqua o INF), dark}; vuoto quando è entrato.
static func dive_pose(w: World, k: float) -> Dictionary:
	var ready: int = PixelArt.hero_frame_index("dive_ready", 0)
	var face := w.dive_dir()
	var edge: Vector2 = w.dive.edge + Vector2(0, 5)
	var to: Vector2 = w.dive.to
	if k < World.DIVE_LEAP:
		return {"f": ready, "pos": edge - Vector2(0, MID), "angle": 0.0, "scale": 1.0, "clip": INF, "dark": 0.0}
	var fly: int = PixelArt.hero_frame_index("dive_fly", w.tick * 1000.0 / 60.0)
	var turn := snappedf(PI * 0.94, TURN)
	if k < World.DIVE_IN:
		var u := (k - World.DIVE_LEAP) / (World.DIVE_IN - World.DIVE_LEAP)
		var pos := (edge - Vector2(0, MID)).lerp(to - Vector2(0, MID), u) - Vector2(0, ARC * 4 * u * (1 - u))
		return {"f": fly, "pos": pos, "angle": snappedf(turn * smoothstep(0.08, 0.92, u), TURN) * face, "scale": 1.0, "clip": INF, "dark": 0.0}
	var v := (k - World.DIVE_IN) / ENTER
	if v >= 1:
		return {}
	if w.mode == "hub":
		return {"f": fly, "pos": to + Vector2(face * 5 * v, -MID + 34 * v), "angle": turn * face, "scale": 1.0, "clip": to.y, "dark": 0.0}
	return {"f": fly, "pos": to + Vector2(0, -MID + (MID + 8) * v), "angle": turn * face, "scale": lerpf(1.0, 0.3, v), "clip": INF, "dark": v}


## `layers`: le texture del corpo e dei costumi dal fondo in su, ciascuna [texture, spostamento rispetto ai piedi].
static func draw_dive(c: CanvasItem, pose: Dictionary, face: int, layers: Array) -> void:
	var tone := Color.WHITE.darkened(pose.dark * 0.75)
	tone.a = 1 - smoothstep(0.75, 1.0, pose.dark)
	var xf := Transform2D(pose.angle, Vector2(face, 1) * pose.scale, 0, pose.pos.round())
	for l in layers:
		var tex: Texture2D = l[0]
		var s := tex.get_size()
		var r := Rect2(Vector2(-s.x / 2 + l[1].x, MID + 1 - s.y + l[1].y), s)
		if pose.clip == INF:
			c.draw_set_transform_matrix(xf)
			c.draw_texture(tex, r.position, tone)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			continue
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var q := [[r.position, Vector2(0, 0)], [r.position + Vector2(s.x, 0), Vector2(1, 0)], [r.end, Vector2(1, 1)], [r.position + Vector2(0, s.y), Vector2(0, 1)]]
		# Si taglia il quadrato alla riga dell'acqua, coi punti di texture che seguono.
		for i in 4:
			var a: Vector2 = xf * q[i][0]
			var b: Vector2 = xf * q[(i + 1) % 4][0]
			if a.y <= pose.clip:
				pts.append(a)
				uvs.append(q[i][1])
			if (a.y <= pose.clip) != (b.y <= pose.clip):
				var h: float = (pose.clip - a.y) / (b.y - a.y)
				pts.append(a.lerp(b, h))
				uvs.append(q[i][1].lerp(q[(i + 1) % 4][1], h))
		if pts.size() > 2 and absf(pose.clip - (xf * r.get_center()).y) < s.length():
			c.draw_polygon(pts, PackedColorArray([tone]), uvs, tex)


## Lo schizzo nella pozza: una corona che si apre e, un attimo dopo, il getto al centro.
static func draw_splash(c: CanvasItem, w: World) -> void:
	if w.mode != "hub" or w.dive.is_empty():
		return
	var t := (w.descent_k() - World.DIVE_IN) / (1 - World.DIVE_IN)
	if t <= 0 or t >= 0.9:
		return
	var o: Vector2 = w.dive.to
	var open := sqrt(t / 0.9)
	for i in range(-6, 7):
		var u := i / 6.0
		var x := roundf(o.x + u * (6 + 15 * open))
		var h := roundf((15 - 5 * absf(u) + 4 * (absi(i) % 2)) * sin(PI * minf(1, t / 0.6)))
		if h > 0:
			_column(c, x, o.y + 1 + (1 - absf(u)) * 2, h, 2)
	var jet := roundf(26 * sin(PI * clampf((t - 0.2) / 0.65, 0, 1)))
	if jet > 0:
		_column(c, o.x - 1, o.y + 2, jet, 3)
		c.draw_rect(Rect2(o.x - 2, o.y - jet - 3, 3, 3), Color("#f6fbe6"))


static func _column(c: CanvasItem, x: float, foot: float, h: float, wd: int) -> void:
	c.draw_rect(Rect2(x, roundf(foot - h), wd, h), Color("#86cfcf", 0.75))
	c.draw_rect(Rect2(x, roundf(foot - h), 1, h), Color("#c9f0dc", 0.9))
	c.draw_rect(Rect2(x, roundf(foot - h), wd, 2), Color("#f6fbe6"))
