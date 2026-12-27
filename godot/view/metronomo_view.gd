class_name MetronomoView
## Il Metronomo in mano all'eroe e alle Voci. Solo grafica: legge WeaponState e il tick.
## La mano che mira tende lo strumento, da cui esce il raggio; il pendolo batte il tempo vero della run. A ogni
## battito il busto dà il colpo. Sotto i piedi una tacca per ogni battito della serie, in fondo al raggio il segno
## della portata. Arte da art/aseprite/metronomo.lua.

const MODELS := {"metronomo_base": "base", "metronomo_pendolo": "pendolo", "metronomo_sirena": "sirena"}
const COLORS := {"base": "#6fd6ff", "pendolo": "#ffcf5c", "sirena": "#ff6a8a"}
## Tick dopo il battito in cui il corpo accompagna l'impulso.
const PULSE := 5


static func model(w: World) -> String:
	return MODELS.get(w.arrangement, "base")


static func color(w: World) -> String:
	return COLORS[model(w)]


## Posizione del pendolo, colonna 0..8: da un estremo all'altro in un battito, il tocco è agli estremi.
static func swing(tick: int) -> int:
	return roundi((cos(PI * tick / T.beat_ticks) + 1) * 4)


static func body_frame(w: World, a: Actor, tag: String, ms: float) -> int:
	var ws := a.ws
	if w.weapon.id != "metronomo" or tag == "dash":
		return -1
	if ws.act == "battuta":
		var tags: Dictionary = PixelArt._anim_index("heroes").tags
		if ws.t < 3:
			return int(tags.atk_h_down_hit.from) + 1
		return int(tags.atk_h_down_rec.from) + (0 if ws.t < 9 else 1)
	if not ws.beam:
		return -1
	if tag == "idle" and ws.streak > 0 and w.tick % T.beat_ticks < PULSE:
		tag = "strong" if ws.streak >= int(w.weapon.maxStreak) else "strum"
	return PixelArt.hero_frame_index("play_" + tag, ms)


static func draw(c: CanvasItem, w: World, a: Actor, hero: String, f: int, x: float, y: float, dashing: bool, front: bool, tint: Variant = null, alpha := 1.0) -> void:
	var hx := PixelArt._anim_index("heroes")
	var ix := PixelArt._anim_index("metronomo")
	var id := model(w)
	var face := Facing.side(a)
	var off := Vector2(hx.torso[f][0] * face, hx.torso[f][1])
	x = roundf(x)
	var lift := PixelArt.hero_lift()
	y = roundf(y) - lift
	var ws := a.ws
	var slam := ws.act == "battuta" and not dashing
	var beam := ws.beam and not dashing and not slam
	var arm: Array = hx.arm.get(hero, hx.arm.corifea)
	var cols := [PixelArt.col(arm[0]), PixelArt.col(arm[1]), PixelArt.col(arm[2])]
	if tint != null:
		var flat := Color(PixelArt.col(tint), alpha)
		cols = [flat, flat, flat]
	# Lo strumento sta nella mano che mira: a riposo al fianco, col raggio acceso teso verso il bersaglio.
	var at := Vector2(x + 9 * face, y + 2) + off
	if slam:
		at = Vector2(x + 9 * face, y + lift + (5 if ws.t < 9 else 3)) + off
	elif beam:
		var kick := 2.0 if ws.streak > 0 and w.tick % T.beat_ticks < PULSE else 0.0
		at = Vector2(x, y + lift - 3) + reach(ws) - Vector2(ws.dx, ws.dy) * kick
	# Mirando in alto (o scattando) resta dietro al corpo.
	if front == (ws.dy < -0.6 if beam else (dashing or (not slam and Facing.away(a)))):
		return
	var sz := Vector2(ix.w, ix.h)
	var info: Dictionary = ix.models[id]
	var row := int(info.row)
	if info.angles > 1:
		var ang := atan2(ws.dy, absf(ws.dx)) if beam else 0.0
		row += clampi(roundi((ang / PI + 0.5) * (info.angles - 1)), 0, int(info.angles) - 1)
	var col := swing(w.tick)
	if slam or beam:
		DiapasonView._arm(c, Vector2(x + 4 * face, y - 2) + off, at + Vector2(0, 2), cols, tint == null)
	c.draw_set_transform(at.round(), 0, Vector2(face, 1))
	if tint != null:
		c.draw_texture(PixelArt._strip_region("metronomo", col, int(sz.x), int(sz.y), "#ffffff", row), -sz / 2, Color(PixelArt.col(tint), alpha))
	else:
		c.draw_texture_rect_region(PixelArt.strip("metronomo"), Rect2(-sz / 2, sz), Rect2(Vector2(col, row) * sz, sz))
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if slam or beam:
		DiapasonView._hand(c, at + Vector2(-3 * face, 3), cols[2])


## Centro dello strumento mentre spara, rispetto al petto: più lontano in alto, per non coprire il viso.
static func reach(ws: WeaponState) -> Vector2:
	return Vector2(ws.dx * 13, ws.dy * (18 if ws.dy < 0 else 12))


## Raggio: alone, tinta e filo bianco; si allarga con la serie e si stringe fino al battito. Ritorna la punta.
static func draw_beam(c: CanvasItem, w: World, a: Actor, x: float, y: float, length: float, col: String) -> Vector2:
	var d := Vector2(a.ws.dx, a.ws.dy)
	var o := Vector2(x, y - 3)
	# Parte dal bordo dello strumento, sulla linea di mira.
	var to := o + d * length
	var from := o + reach(a.ws) + Vector2(d.x * 7, d.y * 8)
	var beat := float(w.tick % T.beat_ticks) / T.beat_ticks
	var mine := a.src < 0
	var tone := PixelArt.col(col)
	var k: float = a.ws.streak / float(w.weapon.maxStreak)
	var width := 1.0 + 3.0 * k * (1 - beat * 0.6)
	if mine:
		c.draw_line(from, to, Color(tone, 0.16 + 0.12 * k), width + 4)
	c.draw_line(from, to, Color(tone, (0.6 + 0.35 * (1 - beat)) if mine else 0.35), width)
	if mine:
		c.draw_line(from, to, Color(1, 1, 1, 0.35 + 0.5 * k * (1 - beat)), 1.0)
		# Una nota corre lungo il raggio e arriva in fondo proprio sul battito.
		var n := from.lerp(to, beat).round()
		c.draw_rect(Rect2(n - Vector2(2, 2), Vector2(4, 4)), Color(tone, 0.9))
		c.draw_rect(Rect2(n - Vector2.ONE, Vector2(2, 2)), Color.WHITE)
	return to


## Tacche della serie sotto i piedi (lampeggiano quando sta per perdersi) e, a raggio spento, fin dove arriverebbe.
static func draw_aim(c: CanvasItem, w: World, p: Player, x: float, y: float) -> void:
	var ws := p.ws
	var n := int(w.weapon.maxStreak)
	var tone := PixelArt.col(color(w))
	var x0 := floorf(roundf(x) - (n * 4 - 1) / 2.0)
	var losing := not ws.beam and not w.flags.has("streakKeep") and (w.tick >> 2) % 2 == 0
	for i in n:
		var at := Vector2(x0 + i * 4, roundf(y) + 9)
		c.draw_rect(Rect2(at - Vector2.ONE, Vector2(5, 5)), Color(DiapasonView.INK, 0.8))
		var on := i < ws.streak and not losing
		c.draw_rect(Rect2(at, Vector2(3, 3)), (Color.WHITE if ws.streak >= n else tone) if on else Color("#4a4458"))
	if ws.beam:
		return
	var rng: float = w.weapon.range * w.stats.beamRange * w.stats.weaponRange
	var d := Vector2(p.aim_x, p.aim_y)
	for k: float in [0.4, 0.7, 1.0]:
		var at := (Vector2(x, y - 3) + d * rng * k).round()
		c.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(DiapasonView.INK, 0.5))
		c.draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2)), Color(tone, 0.8 if k == 1.0 else 0.4))
