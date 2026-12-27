class_name SilenzioEnv
## Pelle del Silenzio per RoomEnv (docs/plan/silenzio-art.md): una pagina nera, un pentagramma al posto dei muri e, nella
## Soglia, i ricordi dei quattro livelli attraversati. Tutto è grigio; dove un colpo tuo o di una Voce va a segno il ricordo
## lì sotto riprende colore per due battute, e a stanza finita tornano tutti e quattro. Il colore è solo racconto: non annuncia
## pericoli. Nell'Anticamera restano a colori solo la bottega e la fonte. I nemici di questo livello sono sbiaditi e muti ovunque,
## anche nella stanza finale. Arte da art/aseprite/silenzio_env.lua e silenzio_enemies.lua. Solo vista: legge i colpi già andati a segno, non tocca la sim.

const SIZE := Vector2(224, 116)
const CENTER := Vector2(240, 138)
const CHALK := Color("#5a5850")
const BONE := Color("#d8d4c8")
const NOTE := Color("#fffaf0")
## Colore che torna: raggio di un colpo, di uno pesante, tick per aprirsi e per ritirarsi, quanti insieme.
const REACH := 42.0
const REACH_HEAVY := 58.0
const GROW := 10
const FADE := 26
const MAX := 8
## A stanza finita: attesa, un ricordo per battito, tick per aprirsi, raggio, e quanto del ricordo resta (1 = solo il cuore).
const HOME_WAIT := 20
const HOME_GROW := 54
const HOME_R := 190.0
const HOME_CUT := 0.52
const STEP_GAP := 9.0
const DUST := 46
## Raggio più grande che lo shader sa disegnare (lo stesso numero è in CODE).
const SPAN := 320.0
## Arrivo: la polvere del Campanile, color rame, che cade ancora un poco e poi resta a mezz'aria.
const FALLEN := 30
const SETTLE := 200
const COPPER := Color("#c98a5a")
## Nemici con il foglio spento (art/aseprite/silenzio_enemies.lua): i nove del livello e i due chiamati dai boss.
const FADED: Array[String] = ["risacca", "basso", "tuba", "cimbasso", "copista", "censore", "gargolla", "bronzo", "carillon", "rintocco", "tromba"]
## Morte: tick a colori, poi quanti per sfarsi in righe.
const LAST_COLOR := 9
const UNRAVEL := 34
## Suoni dei nemici, qui muti. Ogni attacco ha già il suo segnale a terra (world_view._draw_ground2).
const MUTE: Array[String] = ["windup", "lunge", "shoot", "slam", "shield", "spawn", "summon", "enemyDie"]

## COLOR porta il cerchio che sveglia: centro (x/480, y/270), raggio/SPAN, soglia sul cuore del ricordo.
const CODE := "shader_type canvas_item;
render_mode unshaded;
varying vec2 at;
varying flat vec4 q;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { at = VERTEX; q = COLOR; }
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 p = floor(at);
	float r = q.z * 320.0;
	float d = distance(p, q.xy * vec2(480.0, 270.0)) + (n(p / 9.0) - 0.5) * 0.34 * r;
	float e = h(p);
	if (t.a < 0.08 || d > r - e * 9.0 || t.a < q.w + (e - 0.5) * 0.16) discard;
	COLOR = vec4(t.rgb, 1.0);
}"

static var _mat: ShaderMaterial
static var _room := ""
static var _tick := -1
## Cerchi di colore accesi: {x, y, r, born, until}.
static var _blooms: Array = []
## Tick in cui la stanza è finita; -1 non ancora, -2 lo era già quando ci sei entrata.
static var _cleared_at := -1
static var _steps: Array = []
static var _dust: Array = []
static var _busy := false
## Tick in cui sei arrivata dal Campanile; -1 se la polvere è già ferma.
static var _arrived := -1


static func covers(w: World) -> bool:
	return RoomEnv.template(w) in ["soglia", "anticamera", Silenzio.ROOM]


## Nel livello, qualunque sia la stanza.
static func here(w: World) -> bool:
	return w != null and w.mode == "run" and not w.biome.is_empty() and w.biome.id == "silenzio"


static func active(w: World) -> bool:
	return here(w) and RoomEnv.active(w)


static func has_water(w: World) -> bool:
	return active(w) and not w.pools.is_empty()


static func load_kit() -> Dictionary:
	var dir := RoomEnv.DIR
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "silenzio_env.json"))
	# Le canne sono quelle del Canneto.
	info.organ = JSON.parse_string(FileAccess.get_file_as_string(dir + "canneto_env.json")).organ
	CannetoEnv._organ = load(dir + "canneto_organ.png")
	# I fogli dei nemici si leggono qui, a stanza ferma: la prima morte non deve far scattare il gioco.
	for id in FADED:
		PixelArt.warm_enemy2(id)
		PixelArt.warm_enemy2(id + "_off")
	return {
		"tiles": null, "walls": null, "props": load(dir + "silenzio_props.png"), "info": info, "rooms": {"rooms": {}, "props": {}},
		"page": load(dir + "silenzio_page.png"), "memories": load(dir + "silenzio_memories.png"), "nave": load(dir + "silenzio_navata.png"), "shop": load(dir + "silenzio_shop.png"),
		"organ_off": load(dir + "silenzio_organ.png"), "bell_off": load(dir + "silenzio_bell.png"),
		"frame": Color("#0b0b0d"), "void": Color("#0b0b0d"), "bars": true, "pillar_extra": true, "reed_gate": false,
		"jamb": [Color("#8c8a86"), Color("#5a5850"), Color("#262524")], "gate": [CHALK, BONE],
		"bricks": [CHALK], "mortar": Color("#0b0b0d"), "rubble": [Color("#3a3936"), CHALK, Color("#262524")],
		"lock": [Color("#3a3936"), Color("#262524"), CHALK, Color("#121214"), Color("#866838"), Color("#dabe74")],
	}


## I ricordi seguono le loro meccaniche: se la stanza è specchiata si specchiano anche loro.
## Ognuno: {k: colonna nell'immagine, at: dove sta la meccanica, rect, flip}.
static func build_plan(w: World, r: Rng) -> Dictionary:
	var spots := [w.pools, w.organs, w.silences, w.chimes]
	var memories := []
	var ante := RoomEnv.template(w) == "anticamera"
	if RoomEnv.template(w) == Silenzio.ROOM:
		# La stanza finale: il coro lo disegna SilenzioView, qui restano pagina e poca polvere.
		var few := []
		for i in 26:
			few.append(Vector2(r.range_f(w.ax0 + 4, w.ax1 - 4), r.range_f(Silenzio.TOP + 8, w.ay1 - 4)))
		return {"cells": [], "walls": [], "memories": [], "falls": [], "dust": few, "ante": false}
	for k in (0 if ante else 4):
		if spots[k].is_empty():
			continue
		var at := Vector2(spots[k][0].x, spots[k][0].y)
		var left := at.x < CENTER.x
		var pos := Vector2(w.ax0 if left else CENTER.x, w.ay0 if at.y < CENTER.y else CENTER.y)
		memories.append({"k": k, "at": at, "rect": Rect2(pos, SIZE), "flip": left != (k % 2 == 0)})
	# Gruppi di cinque trattini che cadono: [x, y, lunghezza, durata, fase].
	var falls := []
	for i in 12:
		# Nell'Anticamera cadono ai lati: in mezzo ci sono bottega e fonte.
		var x := r.range_f(w.ax0 + 10, w.ax1 - 26)
		if ante:
			x = lerpf(w.ax0 + 10, 130, r.next()) if i % 2 else lerpf(330, w.ax1 - 26, r.next())
		falls.append([x, r.range_f(w.ay0 + 6, w.ay1 - 70), r.range_f(6, 17), r.range_f(260, 420), r.next()])
	var dust := []
	for i in DUST + (0 if ante else FALLEN):
		dust.append(Vector2(r.range_f(w.ax0 + 4, w.ax1 - 4), r.range_f(w.ay0 + 4, w.ay1 - 4)))
	return {"cells": [], "walls": [], "memories": memories, "falls": falls, "dust": dust, "ante": ante}


# ─── Il colore che torna ───────────────────────────────────────────────

## Un colpo tuo o di una Voce è andato a segno in (x, y).
static func strike(w: World, x: float, y: float, heavy := false) -> void:
	if not active(w):
		return
	_enter(w)
	var hold := roundi(T.beat_ticks * 2.0) + GROW
	var r := REACH_HEAVY if heavy else REACH
	for b in _blooms:
		if w.tick < b.until and Vector2(b.x, b.y).distance_to(Vector2(x, y)) < 22:
			b.until = w.tick + hold
			b.r = maxf(b.r, r)
			return
	if _blooms.size() >= MAX:
		_blooms.pop_front()
	_blooms.append({"x": x, "y": y, "r": r, "born": w.tick, "until": w.tick + hold})


static func _enter(w: World) -> void:
	var room := "%d:%s:%s:%d" % [w.get_instance_id(), w.seed_text, w.node.get("id", ""), w.layout_version]
	if room == _room:
		return
	_room = room
	_tick = -1
	_blooms = []
	_steps = []
	_dust = RoomEnv.plan(w).dust.map(func(p): return [p, Vector2.ZERO])
	_cleared_at = -2 if w.cleared else -1
	_arrived = w.tick if w.node.get("kind", "") == "start" and not w.cleared else -1
	_busy = true


static func _radius(w: World, b: Dictionary) -> float:
	var up := clampf(float(w.tick - b.born + 1) / GROW, 0, 1)
	var down := clampf(1.0 - float(w.tick - b.until) / FADE, 0, 1)
	return b.r * (1.0 - (1.0 - up) * (1.0 - up)) * down


## Quanto è tornato il ricordo `i` a stanza finita, 0–1.
static func home(w: World, i: int) -> float:
	if _cleared_at == -2:
		return 1.0
	if _cleared_at < 0:
		return 0.0
	return smoothstep(0.0, 1.0, float(w.tick - _cleared_at - HOME_WAIT - i * T.beat_ticks) / HOME_GROW)


## Quanto è sveglia una cosa del ricordo `k`, in `spot` o dove sta la meccanica: canne, campana e vasca riprendono colore con il loro ricordo.
static func wake(w: World, k: int, spot := Vector2.INF) -> float:
	var list: Array = RoomEnv.plan(w).memories
	for i in list.size():
		var m: Dictionary = list[i]
		if m.k != k:
			continue
		var a := clampf(home(w, i) * 5.0, 0, 1)
		for b in _blooms:
			a = maxf(a, clampf((_radius(w, b) - Vector2(b.x, b.y).distance_to(m.at if spot == Vector2.INF else spot)) / 14.0, 0, 1))
		return a
	return 1.0


static func _step(w: World) -> void:
	_enter(w)
	if _tick == w.tick:
		return
	_tick = w.tick
	if not w.cleared:
		_cleared_at = -1
	elif _cleared_at == -1 or _cleared_at > w.tick:
		_cleared_at = w.tick
	_blooms = _blooms.filter(func(b): return w.tick < b.until + FADE and b.born <= w.tick)
	# Impronte: svaniscono dopo due battute, lo stesso ritardo delle Voci.
	var at := Vector2(w.player.x, w.player.y + 5)
	if _steps.is_empty() or _steps[-1][0].distance_to(at) > STEP_GAP:
		var side := 1.0 if _steps.is_empty() else -float(_steps[-1][2])
		_steps.append([at, w.tick, side])
	while _steps.size() > 1 and w.tick - int(_steps[0][1]) > T.beat_ticks * 2:
		_steps.pop_front()
	# La polvere sta ferma: la sposta solo chi ci passa in mezzo.
	for d in _dust:
		var away: Vector2 = d[0] - Vector2(w.player.x, w.player.y)
		if away.length_squared() < 256:
			d[1] += away.normalized() * 0.16
		if d[1] != Vector2.ZERO:
			d[0] = (d[0] + d[1]).clamp(Vector2(w.ax0 + 2, w.ay0 + 2), Vector2(w.ax1 - 3, w.ay1 - 3))
			d[1] = d[1] * 0.93 if d[1].length_squared() > 0.0004 else Vector2.ZERO


## Lo strato dei ricordi a colori, subito sopra il pavimento. Si ridisegna solo quando qualcosa cresce o si ritira.
static func update(layer: Node2D, w: World) -> void:
	layer.visible = active(w)
	if not layer.visible:
		_room = ""
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = CODE
	if layer.material != _mat:
		layer.material = _mat
	_step(w)
	if PrimaVoceView.here(w):
		PrimaVoceView.update_nave(layer, w)
		return
	var homing: bool = _cleared_at >= 0 and w.tick - _cleared_at <= HOME_WAIT + 4 * T.beat_ticks + HOME_GROW
	var busy := homing or not _blooms.is_empty()
	if busy or _busy:
		layer.queue_redraw()
	_busy = busy


static func draw_memories(c: CanvasItem, w: World) -> void:
	if not active(w):
		return
	if PrimaVoceView.here(w):
		PrimaVoceView.draw_nave(c, w)
		return
	var list: Array = RoomEnv.plan(w).memories
	for i in list.size():
		var m: Dictionary = list[i]
		var k := home(w, i)
		if k > 0:
			_paint(c, m, m.at, HOME_R * k, HOME_CUT)
		if k < 1:
			# Sempre almeno un disegno, anche invisibile: così lo shader è pronto prima del primo colpo.
			_paint(c, m, m.at, 0, 1)
			for b in _blooms:
				var r := _radius(w, b)
				if r > 0 and (m.rect as Rect2).grow(r).has_point(Vector2(b.x, b.y)):
					_paint(c, m, Vector2(b.x, b.y), r, 0)


static func _paint(c: CanvasItem, m: Dictionary, at: Vector2, r: float, cut: float) -> void:
	_blit(c, m, 0, Color(at.x / 480.0, at.y / 270.0, r / SPAN, cut))


static func _blit(c: CanvasItem, m: Dictionary, row: int, mod := Color.WHITE) -> void:
	var to: Rect2 = m.rect
	if m.flip:
		to.size.x = -to.size.x
	c.draw_texture_rect_region(RoomEnv.kit.memories, to, Rect2(m.k * SIZE.x, row * SIZE.y, SIZE.x, SIZE.y), mod)


# ─── Pavimento e aria ──────────────────────────────────────────────────

## I ricordi spenti: fermi, nello strato del pavimento.
static func draw_floor_extra(c: CanvasItem, _w: World, p: Dictionary) -> void:
	if p.ante:
		c.draw_texture(RoomEnv.kit.shop, Vector2.ZERO)
	for m in p.memories:
		_blit(c, m, 1)


static func draw_ground(c: CanvasItem, w: World, water: Node2D) -> void:
	if not w.pools.is_empty():
		WaterRipples.draw(water, w)
		water.modulate = Color(0.74, 0.72, 0.68, 0.8).lerp(Color.WHITE, wake(w, 0))
	for q in RoomEnv.plan(w).falls:
		var t := fmod(w.tick / float(q[3]) + q[4], 1.0)
		var a := 0.26 * sin(t * PI)
		var l: float = q[2] * (1.0 - t * 0.7)
		for i in 5:
			var y: float = q[1] + t * 58 + RoomEnv.h01(i * 3.1 + q[0]) * 3
			c.draw_rect(Rect2(roundi(q[0] + i * 3), roundi(y), 1, roundi(l)), Color(BONE, a))
	for s in _steps:
		var k := 1.0 - float(w.tick - int(s[1])) / (T.beat_ticks * 2.0)
		if k > 0:
			c.draw_rect(Rect2(roundi(s[0].x + s[2] * 2) - 1, roundi(s[0].y + s[2]), 3, 1), Color(BONE, 0.42 * k))


static func draw_air(c: CanvasItem, w: World) -> void:
	for i in _dust.size():
		var p: Vector2 = _dust[i][0]
		var h := RoomEnv.h01(i * 5.9)
		var col := Color(BONE, 0.16 + 0.22 * h)
		var up := drop(w, i)
		if up > 0:
			p.y -= up
			if p.y < w.ay0:
				continue
			if i >= DUST:
				col = Color(COPPER.lerp(BONE, 1 - minf(1, up / 40.0)), 0.75 - 0.4 * (1 - minf(1, up / 40.0)))
		# Finché corre lascia una scia di un paio di pixel.
		c.draw_rect(Rect2(roundi(p.x), roundi(p.y), 1, 1 + mini(3, int(up / 45.0))), col)


## Quanto manca al granello `i` per fermarsi, in pixel: cade sempre più piano finché resta a mezz'aria.
static func drop(w: World, i: int) -> float:
	if _arrived < 0:
		return 0
	var h := RoomEnv.h01(i * 3.7 + 1.0)
	var k := clampf(float(w.tick - _arrived) / (SETTLE * (0.6 + 0.4 * h)), 0, 1)
	return (90 + 150 * h) * pow(1 - k, 2.2)


## La nota tenuta sul bordo, sopra la vignettatura che la spegnerebbe: è la cosa più chiara della stanza. Respira piano, a battiti.
static func draw_note(c: CanvasItem, w: World, off: Vector2) -> void:
	if RoomEnv.template(w) == Silenzio.ROOM:
		return  # Qui la nota non sta sul bordo: è la linea.
	var a := 0.6 + 0.16 * cos(float(w.tick % (T.beat_ticks * 4)) / (T.beat_ticks * 4) * TAU)
	var cuts := {"n": [], "s": [], "w": [], "e": []}
	for d in w.doors:
		cuts[d.get("side", "n")].append(float(d.x) if d.get("side", "n") in ["n", "s"] else float(d.y))
	for nd in w.node.get("doors", []):
		if nd.get("closed", false):
			var p := MapGen.door_pos(w.node, nd)
			cuts[nd.side].append(p.x if nd.side in ["n", "s"] else p.y)
	for side in cuts:
		var flat: bool = side in ["n", "s"]
		var from: float = (w.ax0 if flat else w.ay0) - 10
		var to: float = (w.ax1 if flat else w.ay1) + 10
		var at: float = {"n": w.ay0 - 10, "s": w.ay1 + 9, "w": w.ax0 - 10, "e": w.ax1 + 9}[side]
		var list: Array = cuts[side]
		list.sort()
		for q in list + [to + 13]:
			var end := minf(q - 13, to)
			if end > from:
				c.draw_rect(Rect2(Vector2(from, at) + off, Vector2(end - from, 1)) if flat else Rect2(Vector2(at, from) + off, Vector2(1, end - from)), Color(NOTE, a))
			from = q + 13


## Nessuna sorgente di luce: il chiarore è quello della pagina. Fa eccezione la lanterna della bottega, l'unica del livello.
static func draw_lights(v, c: CanvasItem, w: World) -> void:
	if RoomEnv.plan(w).ante:
		var a := 0.34 + 0.05 * sin(w.tick * 0.11) + 0.03 * sin(w.tick * 0.37)
		c.draw_texture_rect(v._glow_warm, Rect2(LANTERN - Vector2(80, 58), Vector2(160, 110)), false, Color(1, 0.72, 0.36, a))


# ─── Bottega e fonte (Anticamera) ──────────────────────────────────────

const LANTERN := Vector2(180, 108)


static func draw_stand(c: CanvasItem, x: float, y: float) -> void:
	RoomEnv.prop(c, "cushion", x, y + 6)


static func draw_fountain(c: CanvasItem, w: World, f: Dictionary) -> void:
	WorldView._ellipse(c, f.x, f.y + 13, 25, 5, Color(RoomEnv.INK, 0.5))
	RoomEnv.prop(c, "fount_1" if f.used else "fount_0", f.x, f.y)
	RoomEnv.prop(c, "lantern", LANTERN.x, LANTERN.y)
	if f.used:
		return
	# L'unica acqua che si muove: due riflessi e un cerchio lento.
	var hi := Color(0.79, 0.94, 0.86, 0.75)
	c.draw_rect(Rect2(roundi(f.x - 10 + sin(w.tick * 0.05) * 4), roundi(f.y) - 6, 6, 1), hi)
	c.draw_rect(Rect2(roundi(f.x + 4 + cos(w.tick * 0.04) * 4), roundi(f.y) - 2, 4, 1), hi)
	var k := fmod(w.tick / 120.0, 1.0)
	WorldView._ellipse(c, f.x, f.y - 4, 3 + 12 * k, 1 + 4 * k, null, Color(0.79, 0.94, 0.86, 0.5 * (1 - k)))


# ─── Nemici sbiaditi ───────────────────────────────────────────────────

static func faded(w: World, sprite_id: String) -> bool:
	return here(w) and sprite_id in FADED


## Chi muore riprende i suoi colori per un istante, poi si sfa in righe che cadono: a terra non resta niente.
static func draw_death(v, c: CanvasItem, d: Dictionary, age: int) -> void:
	if age < LAST_COLOR:
		v._blit(c, PixelArt.enemy2_frame(d.sp, PixelArt.enemy2_index("death", age * 1000.0 / 60.0)), d.x, d.y, d.face, 1, 1)
		return
	var k := float(age - LAST_COLOR) / UNRAVEL
	if k >= 1:
		return
	var frame := PixelArt.enemy2_index("death", LAST_COLOR * 1000.0 / 60.0)
	# Prima il colore, poi il grigio: si spegne mentre cade.
	var tex := PixelArt.enemy2_frame(d.sp if k < 0.3 else d.sp + "_off", frame)
	var sz := tex.get_size()
	var left := roundi(d.x) - floori(sz.x / 2)
	for x in range(0, int(sz.x), 2):
		var h := RoomEnv.h01(x * 1.7 + d.x)
		var u := clampf(k * 1.5 - h * 0.5, 0, 1)
		if u >= 1:
			continue
		# Una colonna sì e una no sparisce subito: restano trattini sottili, sempre più corti, che arrivano a terra.
		var wide := 2 if u <= 0 else 1
		var fall := roundf(u * u * sz.y)
		var sx := x if d.face >= 0 else int(sz.x) - x - wide
		c.draw_texture_rect_region(tex, Rect2(left + x, roundi(d.y) - sz.y + fall, wide, sz.y - fall), Rect2(sx, 0, wide, sz.y - fall), Color(1, 1, 1, 1 - u * 0.6))


## Il suono di questo evento è di un nemico, quindi qui tace. Quelli del boss no: li decide la sua scheda.
static func hushes(w: World, ev: Dictionary) -> bool:
	if not here(w) or not ev.type in MUTE or ev.get("boss", false) or ev.get("ai", "") == "boss":
		return false
	if w.boss == null or w.boss.dead or ev.type == "enemyDie":
		return true
	for e in w.enemies:
		if e.boss == null and Vector2(e.x, e.y).distance_to(Vector2(ev.x, ev.y)) < 8:
			return true
	return false


# ─── Oggetti di scena ──────────────────────────────────────────────────

## Le due colonne vengono dai primi due livelli: ognuna sta dalla parte del suo ricordo, anche se la stanza è specchiata.
## Nell'Anticamera ci sono le altre due, sempre spente.
static func pillar_prop(w: World, ob: Dictionary, _i: int) -> String:
	if RoomEnv.template(w) == "anticamera":
		return "wood_off" if (ob.x < CENTER.x) != bool(w.node.get("mirror", false)) else "vault_off"
	return "stone" if _pillar_memory(w, ob) == 0 else "brass"


static func _pillar_memory(w: World, ob: Dictionary) -> int:
	return 0 if not w.pools.is_empty() and (w.pools[0].x < CENTER.x) == (ob.x < CENTER.x) else 1


## Grigia finché dorme il suo ricordo, o finché non colpisci lì vicino.
static func draw_pillar_extra(c: CanvasItem, w: World, ob: Dictionary, i: int) -> void:
	if RoomEnv.template(w) == "anticamera":
		return
	var a := 1 - wake(w, _pillar_memory(w, ob), Vector2(ob.x, ob.y))
	if a > 0:
		RoomEnv.prop(c, pillar_prop(w, ob, i) + "_off", ob.x, ob.y, Color(1, 1, 1, a))


static func prop_name(_ob: Dictionary) -> String:
	return ""


# ─── Porte: stanghette di battuta ──────────────────────────────────────

## Un pezzo di muro visto dal pentagramma: `u` corre lungo il muro (0–20), `v` è la distanza dal bordo della stanza.
static func _put(c: CanvasItem, r: Rect2, side: String, u: float, v: float, su: float, sv: float, col: Color) -> void:
	match side:
		"n": c.draw_rect(Rect2(r.position.x + u, r.end.y - v - sv + 1, su, sv), col)
		"s": c.draw_rect(Rect2(r.position.x + u, r.position.y + v - 1, su, sv), col)
		"w": c.draw_rect(Rect2(r.end.x - v - sv + 1, r.position.y + u, sv, su), col)
		_: c.draw_rect(Rect2(r.position.x + v - 1, r.position.y + u, sv, su), col)


static func _staff(c: CanvasItem, r: Rect2, side: String, u: float, su: float) -> void:
	if su <= 0:
		return
	for n in 5:
		_put(c, r, side, u, 4 + n * 3, su, 1, NOTE if n == 2 else CHALK)


## Chiusa: i righi passano e due stanghette fitte li sbarrano. Aperta: righi e stanghette si ritirano verso i lati.
static func draw_bar_door(c: CanvasItem, w: World, side: String, d: Dictionary, open: bool, color: Color, cursed: bool) -> void:
	var x := roundi(d.x)
	var y := roundi(d.y)
	var r := RoomEnv._door_rect(w, side, x, y)
	var locked: bool = d.get("locked", false)
	var key := "%s:%d:%d" % [side, x, y]
	if open and not locked and not RoomEnv._door_open.has(key):
		RoomEnv._door_open[key] = w.tick
	var lift := 0.0
	if open and not locked:
		lift = smoothstep(0.0, 1.0, (w.tick - int(RoomEnv._door_open[key])) / 30.0)
	c.draw_rect(r, RoomEnv.kit.void)
	if lift > 0:
		RoomEnv._door_light(c, w, r, side, color, lift)
	var gap := roundi(9 * lift)
	_staff(c, r, side, 0, 9 - gap)
	_staff(c, r, side, 11 + gap, 9 - gap)
	var bar := Color("#c8a0ff") if cursed else (Color("#dabe74") if locked else (Color("#a0b8c0") if d.get("elite", false) else BONE))
	var last: bool = d.get("final", false)
	if last:
		# Verso la stanza finale: la doppia stanghetta di fine brano, una sottile e una spessa.
		_put(c, r, side, 6 - mini(gap, 6), 3, 1, 15, NOTE)
		_put(c, r, side, 10 + mini(gap, 6), 3, 4, 15, NOTE)
	else:
		for u in [7 - mini(gap, 7), 11 + mini(gap, 7)]:
			_put(c, r, side, u, 3, 2, 15, bar)
	if lift < 1 and not last:
		_put(c, r, side, 9, 10, 2, 1, Color(NOTE, 1 - lift))
	for u in [-3, 22]:
		_put(c, r, side, u, 3, 1, 15, Color("#8c8a86"))


## Strada scartata: una battuta cancellata, tutta stanghette. La X rossa la mette RoomEnv.
static func draw_bar_dead(c: CanvasItem, r: Rect2, side: String) -> void:
	c.draw_rect(r, RoomEnv.kit.void)
	_staff(c, r, side, 0, 20)
	for i in 6:
		_put(c, r, side, 1 + i * 3 + roundi(RoomEnv.h01(i * 3.7 + r.position.x)), 3 + roundi(RoomEnv.h01(i * 9.1) * 2), 1, 13, CHALK if i % 2 else Color("#8c8a86"))
