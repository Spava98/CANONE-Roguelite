class_name CampaneView
## Le Campane: quelle posate, il cerchio di dove arriva il rintocco, l'anteprima del lancio e il mazzuolo in mano.
## Solo grafica: legge World.bells e WeaponState. Arte da art/aseprite/campane.lua.
## - Il cerchio attorno a ogni campana è il raggio vero; si accende quando dentro c'è un nemico.
## - Dove cadrà la prossima: cerchio tratteggiato con l'ombra della campana. Se lì c'è già una campana, si
##   illumina quella: l'attacco le percuote invece di lanciare.

const MODELS := {"campane_base": "base", "campane_carillon": "carillon", "campane_campanone": "campanone"}
const GOLD := "#ffd27a"
const ARC := 26.0
## Sequenza dell'oscillazione dopo un rintocco (colonne del foglio).
const SWAY := [2, 1, 0, 3, 4, 3, 0, 1]
const GUARD := 0.9
## Quanto il mazzuolo scorre in avanti nella presa mentre colpisce, così il pomolo non finisce sul volto.
const SLIDE := {"base": 2.0, "carillon": 0.0, "campanone": 6.0}
const SWING := {"arc": 2.3}

static var _rings := {}


static func model(w: World) -> String:
	return MODELS.get(w.arrangement, "base")


## Cerchio di un pixel in una texture (una per raggio): disegnarlo costa un solo rettangolo. `dash` = tratteggiato,
## in due fasi per farlo scorrere.
static func ring_texture(r: int, dash := -1) -> Texture2D:
	var key := r * 4 + dash + 1
	if not _rings.has(key):
		var img := Image.create_empty(r * 2 + 3, r * 2 + 3, false, Image.FORMAT_RGBA8)
		var o := r + 1
		for y in img.get_height():
			for x in img.get_width():
				var d := Vector2(x - o, y - o).length()
				if absf(d - r) < 0.5:
					var k := int((atan2(y - o, x - o) + PI) * r / 4.0)
					if dash < 0 or (k + dash) % 2 == 0:
						img.set_pixel(x, y, Color.WHITE)
				elif d < r and dash < 0:
					img.set_pixel(x, y, Color(1, 1, 1, 0.16))
		_rings[key] = ImageTexture.create_from_image(img)
	return _rings[key]


static func _circle(c: CanvasItem, at: Vector2, r: int, col: Color, dash := -1) -> void:
	c.draw_texture(ring_texture(r, dash), at.round() - Vector2(r + 1, r + 1), col)


static func _bell(c: CanvasItem, w: World, at: Vector2, col: int, mod := Color.WHITE) -> void:
	var ix := PixelArt._anim_index("campane")
	var m: Dictionary = ix.models[model(w)]
	var sz := Vector2(ix.w, ix.h)
	c.draw_texture_rect_region(PixelArt.strip("campane"), Rect2((at - Vector2(sz.x / 2, sz.y / 2 + m.foot)).round(), sz), Rect2(Vector2(col, m.row) * sz, sz), mod)


## Sul pavimento, sotto a tutti: raggi delle campane e anteprima del lancio. `me` è la posizione disegnata dell'eroe.
static func draw_ground(c: CanvasItem, w: World, p: Player, me: Vector2) -> void:
	var r := roundi(Campane.radius(w))
	var gold := PixelArt.col(GOLD)
	var aim := Campane.spot(w, p) + me - Vector2(p.x, p.y)
	var on := Campane.covering(w, Campane.spot(w, p))
	for i in w.bells.size():
		var b: Dictionary = w.bells[i]
		var at := Vector2(b.x, b.y)
		if b.fly > 0:
			_circle(c, at, r, Color(gold, 0.6), (w.tick >> 2) % 2)
			continue
		var busy := w.enemies.any(func(e): return not e.dead and not e.under and MathX.hypot(e.x - at.x, e.y - at.y) < r + e.def.radius)
		# Muta da un po': cerchio più spento, è quella che si sposterà.
		var k := 0.85 if busy else (0.2 if b.idle >= int(w.weapon.idleStrikes) else 0.38)
		if b.ring > 0:
			k = maxf(k, b.ring / 14.0)
		_circle(c, at, r, Color(Color.WHITE if i == on else gold, k))
	if on < 0 and w.phase == "room" and p.state != "dead":
		var free := Campane.can_throw(w)
		_circle(c, aim, r, Color(gold, 0.75 if free else 0.4), (w.tick >> 3) % 2)
		_bell(c, w, aim, 5, Color(1, 1, 1, 0.55 if free else 0.25))


static func draw_bells(c: CanvasItem, w: World) -> void:
	for b in w.bells:
		var at := Vector2(b.x, b.y)
		if b.fly > 0:
			var k: float = 1.0 - b.fly / float(w.weapon.flyTicks)
			var ground := Vector2(b.fx, b.fy).lerp(at, k)
			c.draw_rect(Rect2(ground.round() - Vector2(4, 1), Vector2(8, 3)), Color(0, 0, 0, 0.35))
			_bell(c, w, ground - Vector2(0, sin(k * PI) * ARC + 4 * (1 - k)), 5 + (int(b.fly) >> 1) % 5)
			continue
		c.draw_rect(Rect2(at.round() - Vector2(8, 1), Vector2(16, 3)), Color(0, 0, 0, 0.3))
		_bell(c, w, at, SWAY[(14 - int(b.ring)) >> 1] if b.ring > 0 else 0)


## Campane ancora in mano, sotto i piedi: piene quelle disponibili, vuote quelle posate.
static func draw_in_hand(c: CanvasItem, w: World, x: float, y: float) -> void:
	var n := Campane.max_bells(w)
	var free := Campane.in_hand(w)
	var x0 := roundf(x) - (n * 4 - 1) / 2.0
	for i in n:
		var at := Vector2(floorf(x0) + i * 4, roundf(y) + 9)
		c.draw_rect(Rect2(at - Vector2.ONE, Vector2(5, 5)), Color(DiapasonView.INK, 0.8))
		c.draw_rect(Rect2(at, Vector2(3, 3)), PixelArt.col(GOLD) if i < free else Color("#4a4458"))


## Avanzamento 0..1 nella fase in corso.
static func _progress(w: World, ws: WeaponState) -> float:
	var wind := float(w.weapon.strikeWindup)
	if ws.act == "place":
		return ws.t / 4.0 if ws.phase == 2 else clampf((ws.t - 4) / (w.weapon.placeTotal - 4), 0, 1)
	match ws.phase:
		1: return clampf(ws.t / wind, 0, 1)
		2: return clampf((ws.t - wind) / 3.0, 0, 1)
	return clampf((ws.t - wind - 3) / (w.weapon.strikeTotal - wind - 3), 0, 1)


## Percossa: il colpo pesante del Diapason. Lancio: il rovescio, col braccio che accompagna.
static func body_frame(w: World, a: Actor) -> int:
	var ws := a.ws
	if w.weapon.id != "campane" or ws.act == "":
		return -1
	var tags: Dictionary = PixelArt._anim_index("heroes").tags
	var dir := "side"
	if absf(ws.dy) > 0.75:
		dir = "up" if ws.dy < 0 else "down"
	var tag: Dictionary = tags["atk_%s_%s_%s" % ["b" if ws.act == "place" else "h", dir, ["wind", "wind", "hit", "rec"][ws.phase]]]
	var n: int = tag.ms.size()
	var p := _progress(w, ws)
	return int(tag.from) + (clampi(int(p * n), 0, n - 1) if ws.phase != 3 else (0 if p < DiapasonView.RETURN_AT else n - 1))


static func draw(c: CanvasItem, w: World, a: Actor, hero: String, f: int, x: float, y: float, dashing: bool, front: bool, tint: Variant = null, alpha := 1.0) -> void:
	var hx := PixelArt._anim_index("heroes")
	var id := model(w)
	var face := Facing.side(a)
	var off := Vector2(hx.torso[f][0] * face, hx.torso[f][1])
	x = roundf(x)
	y = roundf(y) - PixelArt.hero_lift()
	var ws := a.ws
	var acting := body_frame(w, a) >= 0 and not dashing
	var aim := atan2(ws.dy, ws.dx) if acting else Facing.vec(a).angle()
	var guard := aim + Facing.lean(a) * GUARD
	var ang := guard
	var hand := Vector2(x + (9 if Facing.row(a) == 2 else 6) * face, y) + off
	var piv := Vector2(x, y - 2) + off
	var pos := hand
	var p := _progress(w, ws)
	if dashing:
		var back := -Facing.vec(a)
		ang = back.angle() + face * 0.3
		pos = Vector2(x, y + 1) + back * 5 + off
	elif acting and ws.act == "strike":
		ang = DiapasonView.swing_angle(SWING, aim, face, ws.phase, p, guard)
		var held := piv + Vector2(cos(ang), sin(ang) * 0.85) * (lerpf(8, 6, p) if ws.phase == 1 else (lerpf(7, 10, p) if ws.phase == 2 else 8.0))
		match ws.phase:
			1: pos = hand.lerp(held, sin(p * PI / 2))
			3: pos = held.lerp(hand, smoothstep(DiapasonView.RETURN_AT, 1.0, p))
			_: pos = held
	elif acting:
		# Lancio: il mazzuolo resta indietro, l'altra mano si apre verso il bersaglio.
		ang = (PI if face > 0 else 0.0) + face * 0.7
		pos = Vector2(x - 6 * face, y + 1) + off
	var is_front := not (acting and ws.act == "place") and (sin(ang) > -0.6 if acting else cos(ang) * face > -0.2 and not Facing.away(a))
	if dashing:
		is_front = Facing.away(a)
	var arm: Array = hx.arm.get(hero, hx.arm.corifea)
	var cols := [PixelArt.col(arm[0]), PixelArt.col(arm[1]), PixelArt.col(arm[2])]
	if tint != null:
		var flat := Color(PixelArt.col(tint), alpha)
		cols = [flat, flat, flat]
	var shoulder := func(side: int) -> Vector2: return Vector2(x + 4 * face * side, y - 2) + off
	if acting and ws.act == "place" and front:
		var throw := Vector2(cos(aim), sin(aim) * 0.85) * (10.0 if ws.phase == 2 else lerpf(9, 5, p)) - Vector2(0, 3)
		var from: Vector2 = shoulder.call(1)
		DiapasonView._arm(c, from, from + throw, cols, tint == null)
		DiapasonView._hand(c, from + throw, cols[2])
	if is_front != front:
		return
	var d := Vector2(cos(ang), sin(ang))
	var two := id == "campanone" and acting and ws.act == "strike"
	var hands := [[1 if is_front else -1, pos]]
	if two:
		hands = [[-1, pos - d * 3], [1, pos + d * 4]]
	if acting:
		for h in hands:
			DiapasonView._arm(c, shoulder.call(h[0]), h[1], cols, tint == null)
	if acting and ws.phase == 2 and ws.act == "strike":
		var back := DiapasonView.swing_angle(SWING, aim, face, 2, maxf(0, p - 0.35), guard)
		_mallet(c, id, back, piv + Vector2(cos(back), sin(back) * 0.85) * (9 + SLIDE[id]), Color(PixelArt.col("#fff6d8") if tint == null else PixelArt.col(tint), 0.35 * alpha), true)
	if acting:
		pos += d * SLIDE[id]
	_mallet(c, id, ang, pos, Color.WHITE if tint == null else Color(PixelArt.col(tint), alpha), tint != null)
	if acting or tint == null:
		for h in hands:
			DiapasonView._hand(c, h[1], cols[2])


static func _mallet(c: CanvasItem, id: String, ang: float, pos: Vector2, mod: Color, flat: bool) -> void:
	var ix := PixelArt._anim_index("campane")
	var n := int(ix.angles)
	var s := int(ix.mallet)
	var k := posmod(roundi(ang / TAU * n), n)
	var row := int(ix.models[id].row)
	var at := (pos - Vector2(s, s) / 2).round()
	if flat:
		c.draw_texture(PixelArt._strip_region("mazzuolo", k, s, s, "#ffffff", row), at, mod)
	else:
		c.draw_texture_rect_region(PixelArt.strip("mazzuolo"), Rect2(at, Vector2(s, s)), Rect2(k * s, row * s, s, s), mod)
