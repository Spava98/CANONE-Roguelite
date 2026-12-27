class_name DiapasonView
## Il Diapason in mano all'eroe e alle Voci: fotogramma del corpo durante l'attacco, braccia e arma.
## Solo grafica: legge WeaponState e non tocca la simulazione.
## - Il corpo ha le sue pose (tag atk_<mossa>_<direzione>_<fase> di hero_schedule.lua), senza mani.
## - Braccia e mani si disegnano qui, dalla spalla all'impugnatura, così stringono l'arma a ogni angolo.
## - L'arma viene da art/aseprite/diapason.lua: un modello per Arrangiamento, d'argento col Diapason d'argento e
##   con la seconda forchetta sul pomolo col Diapason gemello. Dopo un colpo a segno i rebbi vibrano.

const INK := Color("#080a14")
const MODELS := {"diapason_base": ["base"], "diapason_martello": ["martello"], "diapason_doppio": ["doppio_a", "doppio_b"]}
## Quanto è alzata l'arma in guardia rispetto alla mira.
const GUARD := {"base": 0.65, "martello": 1.0, "doppio_a": 0.75, "doppio_b": 0.4}
## Quanto l'arma scorre in avanti nella presa: così pomolo e seconda forchetta non finiscono sul volto.
const SLIDE := {"base": 1.0, "martello": 4.0, "doppio_a": 0.0, "doppio_b": 0.0}
const SLIDE_TWIN := 4.0
## Oltre questa frazione del recupero l'arma torna in guardia (prima, il colpo resta leggibile).
const RETURN_AT := 0.55


static func models(w: World) -> Array:
	return MODELS.get(w.arrangement, MODELS.diapason_base)


## Riga del foglio (stesso ordine di diapason.lua).
static func row(model: String, relics: Array, vib := false) -> int:
	var m: int = (PixelArt._anim_index("diapason").models as Array).find(model)
	return m * 8 + (4 if relics.has("diapason_d_argento") else 0) + (2 if relics.has("diapason_gemello") else 0) + (1 if vib else 0)


## Mossa del corpo: a (fendente), b (rovescio), h (colpo pesante, sempre l'ultimo della combo).
static func move_of(w: World, idx: int) -> String:
	if idx == w.weapon.combo.size() - 1:
		return "h"
	return "a" if idx % 2 == 0 else "b"


## Avanzamento 0..1 dentro la fase in corso.
static func phase_progress(s: Dictionary, phase: int, t: float) -> float:
	match phase:
		1: return clampf(t / maxf(1, s.windup), 0, 1)
		2: return clampf((t - s.windup) / s.active, 0, 1)
		3: return clampf((t - s.windup - s.active) / s.recovery, 0, 1)
	return 0.0


## Fotogramma del corpo durante attacco o parata; -1 se vale quello normale (passo, attesa, scatto).
static func body_frame(w: World, a: Actor) -> int:
	if w.weapon.id != "diapason":
		return -1
	var tags: Dictionary = PixelArt._anim_index("heroes").tags
	var ws := a.ws
	if ws.act == "swing":
		var dir := "side"
		if absf(ws.dy) > 0.75:
			dir = "up" if ws.dy < 0 else "down"
		var tag: String = "atk_%s_%s_%s" % [move_of(w, ws.idx), dir, ["wind", "wind", "hit", "rec"][ws.phase]]
		var n: int = (tags[tag].ms as Array).size()
		var p := phase_progress(w.weapon.combo[ws.idx], ws.phase, ws.t)
		var k := clampi(int(p * n), 0, n - 1)
		if ws.phase == 3:
			k = 0 if p < RETURN_AT else n - 1
		return int(tags[tag].from) + k
	if ws.parry > 0:
		return int(tags.parry.from)
	return -1


## Angolo dell'arma nel colpo. Il primo colpo scende dall'alto da qualunque lato si guardi: conta il verso dell'eroe.
static func swing_angle(s: Dictionary, base: float, dir: float, phase: int, p: float, guard: float) -> float:
	var half: float = s.arc / 2
	var start := base - dir * half
	var end := base + dir * half
	match phase:
		1: return lerp_angle(guard, start - dir * 0.35, sin(p * PI / 2))
		2: return lerpf(start, end, 1 - (1 - p) * (1 - p))
		3:
			if p < RETURN_AT:
				return end + dir * 0.18 * sin(p / RETURN_AT * PI)
			return lerp_angle(end, guard, smoothstep(RETURN_AT, 1.0, p))
	return base


## Le armi in mano: [{model, ang, pos, front, two, side, trail, heavy}]. `side` 1 = mano avanti, -1 = mano dietro;
## `two` = impugnata a due mani; `trail` = angoli delle scie. `off` = spostamento del busto.
static func pose(w: World, a: Actor, x: float, y: float, off: Vector2, dashing: bool) -> Array:
	var ws := a.ws
	var ids := models(w)
	var face := Facing.side(a)
	var swinging := ws.act == "swing"
	var aim := atan2(ws.dy, ws.dx) if swinging else (Facing.vec(a).angle() if ws.parry <= 0 else atan2(a.aim_y, a.aim_x))
	var piv := Vector2(x, y - 2) + off
	if aim > 0.6 and aim < PI - 0.6:
		piv.y += 2 # mirando in basso le mani stanno sotto il mento
	var out := []
	for i in ids.size():
		var side := 1 if i == 0 else -1
		var hand := Vector2(x + 6 * face * side, y) + off
		var guard: float = aim + Facing.lean(a) * GUARD[ids[i]]
		var it := {"model": ids[i], "ang": guard, "pos": hand, "side": side, "two": false, "trail": [], "front": side == 1 and cos(guard) * face > -0.2 and not Facing.away(a)}
		out.append(it)
		if swinging:
			var s: Dictionary = w.weapon.combo[ws.idx]
			var last: bool = ws.idx == w.weapon.combo.size() - 1
			var both := ids.size() == 2 and last
			if ids.size() == 2 and not last and i != ws.idx % 2:
				continue
			var dir := float(face if ws.idx % 2 == 0 else -face)
			if both:
				# Le due forchette si chiudono a forbice sul bersaglio.
				dir = float(face * side)
			var p := phase_progress(s, ws.phase, ws.t)
			it.ang = swing_angle(s, aim, dir, ws.phase, p, guard)
			var reach := 8.0
			if ws.phase == 1:
				reach = lerpf(8, 6, p)
			elif ws.phase == 2:
				reach = lerpf(7, 10, p)
			var held := piv + Vector2(cos(it.ang), sin(it.ang) * 0.85) * reach
			match ws.phase:
				1: it.pos = hand.lerp(held, sin(p * PI / 2))
				3: it.pos = held.lerp(hand, smoothstep(RETURN_AT, 1.0, p))
				_: it.pos = held
			it.two = ids[i] == "martello" or (last and not both)
			it.front = sin(it.ang) > -0.6
			if ws.phase == 2:
				for back in [0.25, 0.5]:
					if p - back > -0.01:
						it.trail.append(swing_angle(s, aim, dir, 2, maxf(0, p - back), guard))
		elif ws.parry > 0:
			var fwd := Vector2(cos(aim), sin(aim))
			if ids.size() == 2:
				it.ang = aim - face * side * 1.1
				it.pos = piv + fwd * 6 + fwd.rotated(PI / 2) * face * side * 5
			else:
				it.ang = aim - face * PI / 2
				it.pos = piv + fwd * 9 - Vector2(cos(it.ang), sin(it.ang)) * 7
				it.two = true
			it.front = fwd.y > -0.6
		elif dashing:
			# Nello scatto l'arma resta indietro, trascinata.
			var back := -Facing.vec(a)
			it.ang = back.angle() + face * (0.25 + 0.3 * i)
			it.pos = Vector2(x, y + 1) + back * 5 + off
			it.front = Facing.away(a)
	return out


## Disegna le armi e le braccia dietro (`front` falso) o davanti al corpo. Con `tint` è la sagoma di una Voce.
static func draw(v: WorldView, c: CanvasItem, w: World, a: Actor, hero: String, f: int, x: float, y: float, dashing: bool, front: bool, tint: Variant = null, alpha := 1.0) -> void:
	var ix := PixelArt._anim_index("heroes")
	var t: Array = ix.torso[f]
	var face := Facing.side(a)
	var off := Vector2(t[0] * face, t[1])
	x = roundf(x)
	y = roundf(y) - PixelArt.hero_lift()
	var posed := body_frame(w, a) >= 0
	var ws := a.ws
	var arm: Array = ix.arm.get(hero, ix.arm.corifea)
	var cols := [PixelArt.col(arm[0]), PixelArt.col(arm[1]), PixelArt.col(arm[2])]
	if tint != null:
		var flat := Color(PixelArt.col(tint), alpha)
		cols = [flat, flat, flat]
	var items := pose(w, a, x, y, off, dashing)
	var shoulder := func(side: int) -> Vector2: return Vector2(x + 4 * face * side, y - 2) + off
	# Il braccio libero fa da contrappeso, sempre dietro al corpo.
	if posed and not front and items.size() == 1 and not items[0].two:
		var from: Vector2 = shoulder.call(-1)
		var swingback := Vector2(-5 * face, -2) if ws.phase == 2 else Vector2(-4 * face, 3)
		_arm(c, from, from + swingback, cols, tint == null)
		_hand(c, from + swingback, cols[2])
	for it in items:
		if it.front != front:
			continue
		var d := Vector2(cos(it.ang), sin(it.ang))
		var hands := []
		if posed:
			if it.two:
				var gap := 3.0 if it.model == "martello" else 2.0
				hands = [[-1, it.pos - d * gap], [1, it.pos + d * (gap + 1)]]
			else:
				hands = [[it.side, it.pos]]
			for h in hands:
				_arm(c, shoulder.call(h[0]), h[1], cols, tint == null)
		var slide: float = SLIDE[it.model] + (SLIDE_TWIN if w.relics.has("diapason_gemello") else 0.0)
		var at: Vector2 = it.pos + d * slide
		var ringing: bool = (ws.act == "swing" and ws.phase == 3 and not ws.hit_set.is_empty() and phase_progress(w.weapon.combo[ws.idx], 3, ws.t) < RETURN_AT) or ws.parry > 0
		var r := row(it.model, w.relics, ringing and (w.tick >> 1) % 2 == 0)
		for k in it.trail.size():
			var td := Vector2(cos(it.trail[k]), sin(it.trail[k]))
			var tp := Vector2(x, y - 2) + off + Vector2(td.x, td.y * 0.85) * (9 + slide)
			_blade(c, r, it.trail[k], tp, Color(PixelArt.col("#fff6d8") if tint == null else PixelArt.col(tint), (0.4 - 0.18 * k) * alpha), true)
		if tint != null:
			_blade(c, r, it.ang, at, Color(PixelArt.col(tint), alpha), true)
		else:
			# Colpo potenziato (parata riuscita, Ancia spezzata...): alone rosa che pulsa.
			if a.src < 0 and w.player.next_mult > 1:
				var glow := Color(PixelArt.col("#ff9de0"), 0.55 + 0.3 * sin(w.tick * 0.3))
				for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					_blade(c, r, it.ang, at + o, glow, true)
			_blade(c, r, it.ang, at, Color.WHITE, false)
		if posed or tint == null:
			for h in (hands if posed else [[it.side, it.pos]]):
				_hand(c, h[1], cols[2])


static func _blade(c: CanvasItem, r: int, ang: float, pos: Vector2, mod: Color, flat: bool) -> void:
	var ix := PixelArt._anim_index("diapason")
	var n := int(ix.angles)
	var sz := Vector2(ix.w, ix.h)
	var k := posmod(roundi(ang / TAU * n), n)
	var at := (pos - sz / 2).round()
	if flat:
		c.draw_texture(PixelArt._strip_region("diapason", k, int(sz.x), int(sz.y), "#ffffff", r), at, mod)
	else:
		c.draw_texture_rect_region(PixelArt.strip("diapason"), Rect2(at, sz), Rect2(Vector2(k, r) * sz, sz), mod)


## Braccio spesso due pixel, col contorno: pixel per pixel, niente antialias.
static func _arm(c: CanvasItem, from: Vector2, to: Vector2, cols: Array, outline: bool) -> void:
	var a := from.round()
	var b := to.round()
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	var fill := {}
	for i in n + 1:
		var p := a.lerp(b, i / float(maxi(1, n))).round()
		fill[p + Vector2(-1, -1)] = cols[0]
		fill[p + Vector2(0, -1)] = fill.get(p + Vector2(0, -1), cols[0])
		fill[p + Vector2(-1, 0)] = fill.get(p + Vector2(-1, 0), cols[1])
		fill[p] = cols[1]
	if outline:
		var rim := {}
		for p in fill:
			for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				if not fill.has(p + o):
					rim[p + o] = true
		for p in rim:
			c.draw_rect(Rect2(p, Vector2.ONE), INK)
	for p in fill:
		c.draw_rect(Rect2(p, Vector2.ONE), fill[p])


static func _hand(c: CanvasItem, at: Vector2, col: Color) -> void:
	c.draw_rect(Rect2(at.round() - Vector2.ONE, Vector2(2, 2)), col)
