class_name ArpaView
## L'Arpa in mano all'eroe e alle Voci (id dello Strumento: "arco"). Solo grafica: legge WeaponState.
## L'arpa non ruota con la mira: resta dritta davanti a chi suona, dalla parte del bersaglio, così si riconosce
## sempre. Una mano la regge, l'altra pizzica una corda per nota e si apre sulla nota forte; il puntino attorno
## all'eroe dice dove andrà la prossima nota e quanto manca. Arte da art/aseprite/arpa.lua.

const MODELS := {"arco_base": "base", "arco_balestra": "lira", "arco_arpa": "concerto"}
## Centro dell'arpa rispetto a chi suona (verso destra).
const AT := {"base": Vector2(11, -4), "lira": Vector2(11, -3), "concerto": Vector2(13, -10)}
## Tick in cui la mano resta sulla corda dopo la nota.
const PLUCK := 4
const REACH := 11.0
const COLOR := "#9dff9a"


static func model(w: World) -> String:
	return MODELS.get(w.arrangement, "base")


static func is_strong(w: World, step: int) -> bool:
	return step == int(w.weapon.arpeggio) - 1


## Colonna del foglio: 0 a riposo, poi due fotogrammi di vibrazione per passo; l'ultimo passo è la nota forte.
static func column(w: World, ws: WeaponState) -> int:
	if ws.act != "shoot":
		return 0
	var step := int(PixelArt._anim_index("arpa").steps) if is_strong(w, ws.idx) else ws.idx + 1
	return 1 + (step - 1) * 2 + (ws.t >> 1) % 2


## Fotogramma del corpo mentre suona; -1 se vale quello normale. `tag` è il gesto normale (idle, walk, dash).
static func body_frame(w: World, a: Actor, tag: String, ms: float) -> int:
	var ws := a.ws
	if w.weapon.id != "arco" or tag == "dash" or not (ws.charging or ws.act == "shoot"):
		return -1
	if tag == "idle" and ws.act == "shoot" and ws.t < PLUCK + 1:
		tag = "strong" if is_strong(w, ws.idx) else "strum"
	return PixelArt.hero_frame_index("play_" + tag, ms)


static func draw(c: CanvasItem, w: World, a: Actor, hero: String, f: int, x: float, y: float, dashing: bool, front: bool, tint: Variant = null, alpha := 1.0) -> void:
	# Sta dietro al corpo nello scatto (resta indietro) o quando l'eroe dà le spalle.
	if front == (dashing != Facing.away(a)):
		return
	var hx := PixelArt._anim_index("heroes")
	var ix := PixelArt._anim_index("arpa")
	var id := model(w)
	var m: Dictionary = ix.models[id]
	var face := Facing.side(a)
	var off := Vector2(hx.torso[f][0] * face, hx.torso[f][1])
	x = roundf(x)
	y = roundf(y) - PixelArt.hero_lift()
	var ws := a.ws
	var playing := ws.charging or ws.act == "shoot"
	var at: Vector2 = AT[id]
	if dashing:
		at.x = -8 if id != "concerto" else -11
	# Di profilo e di tre quarti il volto è più avanti: l'arpa si scosta per non coprirlo.
	if not dashing:
		at.x += [0, 3, 4, 2, 0][Facing.row(a)]
	# L'arpa grande poggia a terra; le altre seguono il busto.
	var pos := Vector2(x + at.x * face, y + at.y) + (Vector2(0, PixelArt.hero_lift()) if id == "concerto" else off)
	if playing and ws.act == "shoot" and ws.t < 3:
		pos.x -= face * (2 if is_strong(w, ws.idx) else 1)
	var sz := Vector2(ix.w, ix.h)
	var col := column(w, ws)
	c.draw_set_transform(pos, 0, Vector2(face, 1))
	if tint != null:
		c.draw_texture(PixelArt._strip_region("arpa", col, int(sz.x), int(sz.y), "#ffffff", int(m.row)), -sz / 2, Color(PixelArt.col(tint), alpha))
	else:
		c.draw_texture_rect_region(PixelArt.strip("arpa"), Rect2(-sz / 2, sz), Rect2(Vector2(col, m.row) * sz, sz))
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if dashing or not playing:
		return
	var arm: Array = hx.arm.get(hero, hx.arm.corifea)
	var cols := [PixelArt.col(arm[0]), PixelArt.col(arm[1]), PixelArt.col(arm[2])]
	if tint != null:
		var flat := Color(PixelArt.col(tint), alpha)
		cols = [flat, flat, flat]
	var from := Vector2(x + 4 * face, y - 2) + off
	# Prossima corda: la mano ci va mentre aspetta, poi tira e si apre verso il bersaglio.
	var steps: Array = m.pluck
	var step := ws.idx if ws.act == "shoot" else (ws.combo if a.src < 0 else ws.idx)
	var k := steps.size() - 1 if is_strong(w, step) else mini(step, steps.size() - 1)
	var hand := pos + Vector2(steps[k][0] * face, steps[k][1])
	if ws.act == "shoot" and ws.t < PLUCK:
		hand += Vector2(-3 * face, -5) if is_strong(w, ws.idx) else Vector2(-2 * face, 1)
	var hold := pos + Vector2(m.hold[0] * face, m.hold[1])
	# Il braccio non si allunga oltre misura: sulle corde lontane arriva la punta delle dita.
	hand = from + (hand - from).limit_length(REACH)
	DiapasonView._arm(c, from, hand, cols, tint == null)
	DiapasonView._hand(c, hand, cols[2])
	DiapasonView._hand(c, hold, cols[2])


## Puntino della mira: gira attorno all'eroe e si accende quando la prossima nota è pronta.
static func draw_aim(c: CanvasItem, w: World, p: Player, x: float, y: float) -> void:
	var ws := p.ws
	var k := 1.0 if not ws.charging and ws.fire_cd <= 0 else ws.charge
	var d := Vector2(p.aim_x, p.aim_y)
	var at := (Vector2(x, y - 3) + Vector2(d.x * (31 if model(w) == "concerto" else 25), d.y * 21)).round()
	c.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(DiapasonView.INK, 0.35 + 0.35 * k))
	c.draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2)), Color(PixelArt.col(COLOR), 0.3 + 0.7 * k))


## Nota in volo: croma, o due crome legate per la nota forte (raggio più grande).
static func draw_note(c: CanvasItem, x: int, y: int, strong: bool, col: Color) -> void:
	var rects := [Rect2(-3, 1, 3, 2), Rect2(-1, -4, 1, 5), Rect2(0, -4, 2, 1), Rect2(1, -3, 1, 2)]
	if strong:
		rects = [Rect2(-5, 2, 3, 2), Rect2(2, 1, 3, 2), Rect2(-3, -4, 1, 6), Rect2(4, -5, 1, 6), Rect2(-3, -5, 8, 2)]
	for r: Rect2 in rects:
		c.draw_rect(Rect2(r.position + Vector2(x - 1, y - 1), r.size + Vector2(2, 2)), DiapasonView.INK)
	for r: Rect2 in rects:
		c.draw_rect(Rect2(r.position + Vector2(x, y), r.size), col)
