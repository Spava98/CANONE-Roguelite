class_name SagratoView
extends RefCounted
## Il Sagrato (docs/plan/sagrato-art.md): la cattedrale sommersa della schermata iniziale vista da dentro.
## Le parti ferme sono immagini di art/aseprite/sagrato.lua; il riflesso nell'acqua e i raggi sono shader;
## passi, scie e schizzi nelle vasche sono quelli delle run (WaterRipples); qui si muovono lumi,
## campana, coro e personaggi. I nodi stanno negli strati di WorldView, quindi seguono camera e scossa.
## Il luogo cambia coi progressi (`set_progress`): un corista per ogni boss diverso sconfitto, uno spicchio di
## rosone per bioma raggiunto, canne dell'organo accese con gli sblocchi.

const DIR := "res://assets/hub/"
const W := 960
const H := 480
const WALL := 212
## Mano della Campanara sulla corda, contata dai piedi (M.hand in sagrato_npcs.lua).
const HAND := -24
## Lumi delle cappelle e candele che galleggiano (x, y).
const LAMPS := [[196, 172], [264, 144], [704, 184], [756, 184], [60, 197], [104, 144], [846, 184], [926, 184]]
const FLOATING := [[96, 330], [132, 412], [186, 372], [246, 420], [304, 384], [340, 424], [400, 352],
	[560, 356], [612, 424], [652, 384], [716, 424], [778, 372], [828, 412], [866, 334]]
## Campana: tirata (secondi), rintocchi di fila, riposo.
const SWING := 2.7
const TOLLS := 6
const REST := 9.0
const BELL_W := 116
const BELL_H := 72
const LEVER := 30.0
const MAX_ANGLE := 0.38397 # 22 gradi
## Scala d'acqua dell'Eco: ombra, mezzo tono, luce.
const ECO_DARK := Color("#0c2348")
const ECO_MID := Color("#2f86c8")
const ECO_LIGHT := Color("#c8f4ff")

const WATER_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D wall : filter_nearest;
uniform sampler2D glass : filter_nearest;
uniform sampler2D choir : filter_nearest;
uniform float t;
uniform float flare;
uniform int singers;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = floor(UV * vec2(960., 268.));
	bool sill = p.y < 30.;
	float d = p.y;
	float shift = floor(sin(d * 1.15 - t * 1.7) * (.4 + d / 110.) + sin(d * .43 + t * .9) * (.3 + d / 130.) + .5);
	float x = clamp(p.x + shift, 0., 959.);
	float sy = 211. - floor(d / (sill ? .36 : 1.12));
	vec2 src = (vec2(x, max(sy, 0.)) + .5) / vec2(960., 212.);
	float k = sill ? 1. : .92 * (1. - d / 330.);
	vec3 c = texture(wall, src).rgb;
	vec4 g = texture(glass, src);
	c = mix(c, g.rgb, g.a * flare * .9);
	c = c * vec3(.66, .80, .90) * k + vec3(.008, .02, .04);
	// Il coro: ogni boss sconfitto riporta un corista al suo posto.
	float cy = p.y - 88.;
	if (cy >= 0. && cy < 60. && !sill) {
		float cx = clamp(p.x + floor(sin(p.y * .45 - t * 1.3) * .9 + .5), 0., 959.);
		int slot = cx < 480. ? int(floor((cx - 66.) / 48.)) : 7 + int(floor((cx - 558.) / 48.));
		vec4 ch = texture(choir, (vec2(cx, cy) + .5) / vec2(960., 60.));
		if (slot >= 0 && slot < 14 && ((singers >> slot) & 1) == 1) {
			float breath = .86 + .14 * sin(t * .8 + float(slot) * 1.7);
			c = mix(c, mix(ch.rgb * vec3(.62, .74, .84), vec3(1., .8, .4) * dot(ch.rgb, vec3(.45)), flare * .6) * breath, ch.a * .82);
		}
	}
	float cell = floor((p.x + floor(sin(p.y * 2.1 + t * .5) * 6.)) / 7.);
	float s = hash(vec2(cell, p.y * 3. + floor(t * 1.4 + hash(vec2(cell, p.y)) * 9.)));
	float mid = exp(-abs(p.x - 480.) / 120.);
	if (mod(p.y, 2.) < 1. && s > .985 - .07 * mid) c += mix(vec3(.13, .28, .32), vec3(.5, .36, .14), flare * mid);
	COLOR = vec4(c, 1.);
}
"""

const LIGHT_SHADER := """
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform float t;
uniform float flare;
const mat4 BAYER = mat4(vec4(0., 12., 3., 15.), vec4(8., 4., 11., 7.), vec4(2., 14., 1., 13.), vec4(10., 6., 9., 5.));
void fragment() {
	vec2 p = floor(UV * vec2(720., 480.)) + .5 + vec2(120., 0.);
	vec2 d = p - vec2(480., 70.);
	float a = atan(d.x, d.y);
	float s = sin(a * 17. + .6 + t * .21) * .5 + sin(a * 29. + 1.7 - t * .33) * .3 + sin(a * 47. + t * .17) * .2;
	float r = length(d);
	float ray = d.y > 0. ? smoothstep(.05, .9, s) * smoothstep(1.05, .4, abs(a)) * smoothstep(60., 120., r) * exp(-r / 190.) : 0.;
	float halo = exp(-length((p - vec2(480., 120.)) / vec2(1., 1.25)) / 62.);
	float v = ray * (.72 + flare * .5) + halo * (.15 + .03 * sin(t * .8) + flare * .3);
	ivec2 q = ivec2(p) % 4;
	float k = v * 14.;
	v = (floor(k) + step((BAYER[q.x][q.y] + .5) / 16., fract(k))) / 14.;
	COLOR = vec4(mix(vec3(.36, .72, .84), vec3(1., .76, .36), clamp(flare, 0., 1.)) * v, 1.);
}
"""

## Bersaglio di prova: un contrabbasso rotto su un palo, col riccio per testa. Ogni lettera è un colore di DUMMY_INK.
const DUMMY_ROWS := [
	"........kkkkk........",
	".......khhhddk.......",
	"......khhbbbddk......",
	"......kbkbbbkbk......",
	"....ggkbbbbbbbkgg....",
	"....kkkkbbbbbkkkk....",
	"........knsnk........",
	"....ggkknnsnnkkgg....",
	"........knsnk........",
	"........knsnk........",
	".kkk.kkkknsnkkkk.kkk.",
	"kwwwkhhhhnsnddddkvvvk",
	"kwwwkhkbbnsnbbddkvvvk",
	".kkkhhbkbnsnbbbddkkk.",
	"...khhkbbnsnbbbddk...",
	"...khhbbbnsnbbbddk...",
	"...khbbbbnsnbbbbdk...",
	"....khbbbbsbbbbdk....",
	".....khbkbsbkbdk.....",
	".....khbkbsbkbdk.....",
	".....khkbbsbbkdk.....",
	"....khbkbbsbbkbdk....",
	"...khbbbgggggbbbdk...",
	"..khhbbbbbsbbbkbddk..",
	"..khbbbbbbsbbbbkbdk..",
	"..khbbbbbbsbbbkbbdk..",
	"..khbbbbbnnnbbbkbdk..",
	"..khbbbbbnnnbbbbkdk..",
	"...khbbbbnnnbbbbdk...",
	"....kdbbbbnbbbbdk....",
	".....kkkkdddkkkk.....",
	".........kkk.........",
	".........wwv.........",
	".........wwv.........",
	".........wwv.........",
	".........wwv.........",
]
const DUMMY_INK := {
	"k": "#160c10", "b": "#a5622f", "h": "#dc9a50", "d": "#6c3a1e", "n": "#2c1a18", "s": "#e9dcb4", "g": "#e8b84a", "w": "#7a5230", "v": "#4a2e1e",
}

static var _npc_cache := {}
static var _tex_cache := {}

## Con chi si sta parlando ("" nessuno) e se il gioco è fermo dietro un menu: li dice l'App.
var talking := ""
var paused := false
var audio: AudioEngine
var audible := true

var _nodes: Array[CanvasItem] = []
var _water: ColorRect
var _light: ColorRect
var _glass: Sprite2D
var _t := 0.0
var _flare := 0.0
var _w: World
var _cam := Vector2.ZERO
var _dust: Array = []
## Progressi: coristi (bit per posto), biomi raggiunti, canne accese.
var singers := 0
var biomes := [false, false, false, false, false]
var pipes := 0
## Campana: fase dell'oscillazione, ampiezza 0–1, rintocchi della serie, riposo che resta, luce dell'ultimo rintocco.
var _phase := 0.0
var _amp := 0.0
var _count := 0
var _rest := 2.0
var _ring := 9.0
var tolls := 0
## Ultimo colpo già visto su ogni contrabbasso di prova (id → tick).
var _dummy_hit := {}
var _dive_step := 0

static var _bell_sound: AudioStream = load("res://assets/audio/sagrato_bell.ogg")


static func active(w: World) -> bool:
	return w != null and w.mode == "hub"


## Personaggi (art/aseprite/sagrato_npcs.lua): celle, sequenza di lavoro e fotogrammi in cui parlano.
static var _npc_ix: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "npcs.json"))


## Un personaggio (null se non ha un disegno nuovo: l'Eco è l'eroe in gioco).
static func npc_tex(id: String, f: int) -> Texture2D:
	var key := "%s%d" % [id, f]
	if _npc_cache.has(key):
		return _npc_cache[key]
	if not _npc_ix.npc.has(id):
		return null
	var at := AtlasTexture.new()
	at.atlas = load(DIR + "npc_%s.png" % id)
	at.region = Rect2(f * int(_npc_ix.w), 0, int(_npc_ix.w), int(_npc_ix.h))
	_npc_cache[key] = at
	return at


## Fotogramma del lavoro dopo `ms`: la sequenza è fatta di coppie fotogramma, durata.
static func npc_work(id: String, ms: float) -> int:
	var loop: Array = _npc_ix.npc[id].loop
	var total := 0.0
	for i in range(1, loop.size(), 2):
		total += loop[i]
	ms = fposmod(ms, total)
	for i in range(0, loop.size(), 2):
		ms -= loop[i + 1]
		if ms < 0:
			return int(loop[i])
	return int(loop[0])


## Fotogramma di chi parla: bocca aperta e chiusa, un battito di ciglia ogni tanto.
static func _speak(f: int) -> int:
	return 3 if posmod(f, 23) == 22 else posmod(f, 3)


## Fotogramma del ritratto nei dialoghi.
static func portrait(id: String, f: int) -> Texture2D:
	return npc_tex(id, int(_npc_ix.npc[id].talk) + _speak(f))


## Quanto sta sopra il personaggio il suo nome (la Custode è sullo sgabello).
static func label_height(id: String) -> int:
	return {"eco": 28, "custode": 56, "campanara": 42}.get(id, 46)


## I posti del coro: i boss maggiori nell'ordine dei biomi, dai più vicini all'asse verso l'esterno.
static func choir_order() -> Array:
	var ids := []
	for b in GameData.BIOMES:
		for id in b.bosses:
			ids.append(id)
	ids.append("prima_voce")
	return ids


static func choir_slot(i: int) -> int:
	return 6 - i / 2 if i % 2 == 0 else 7 + i / 2


func set_progress(profile: Dictionary) -> void:
	singers = 0
	var order := choir_order()
	for i in mini(order.size(), 14):
		if int(profile.bossKills.get(order[i], 0)) > 0:
			singers |= 1 << choir_slot(i)
	for i in 5:
		biomes[i] = i < GameData.BIOMES.size() and profile.seen.biomes.has(GameData.BIOMES[i].id)
	pipes = ceili(19.0 * profile.unlocks.size() / maxf(1, GameData.UNLOCKS.size()))
	if _water != null:
		_water.material.set_shader_parameter("singers", singers)


func setup(layers: Dictionary) -> void:
	var back := Node2D.new()
	layers.floor.add_child(back)
	_nodes.append(back)
	_sprite(back, "wall.png", 0)
	_glass = _sprite(back, "glass.png", 0)
	var bells := Node2D.new()
	bells.draw.connect(_draw_wall_things.bind(bells))
	back.add_child(bells)
	_nodes.append(bells)
	_water = _shaded(back, WATER_SHADER, Rect2(0, WALL, W, H - WALL))
	for k in ["wall", "glass", "choir"]:
		_water.material.set_shader_parameter(k, load(DIR + k + ".png"))
	_light = _shaded(layers.props_add, LIGHT_SHADER, Rect2(120, 0, 720, H))
	_nodes.append(_light)
	# Il pavimento copre l'acqua fuori dalle vasche; i riflessi dei corpi stanno in mezzo.
	var mirror := Node2D.new()
	mirror.draw.connect(_draw_mirror.bind(mirror))
	back.add_child(mirror)
	_nodes.append(mirror)
	_sprite(back, "floor.png", WALL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 70:
		_dust.append([rng.randf_range(300, 660), rng.randf_range(20, 440), rng.randf_range(1.5, 5.0), rng.randf() * TAU])
	_show(false)


func _sprite(parent: Node, file: String, y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(DIR + file)
	s.centered = false
	s.position.y = y
	parent.add_child(s)
	return s


func _shaded(parent: Node, code: String, r: Rect2) -> ColorRect:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	c.material = m
	parent.add_child(c)
	return c


func _show(on: bool) -> void:
	for n in _nodes:
		n.visible = on


func reset() -> void:
	_amp = 0.0
	_phase = 0.0
	_count = 0
	_rest = 2.0
	_ring = 9.0
	_flare = 0.0
	talking = ""
	_dummy_hit = {}


## Camera: l'eroe sta in basso nello schermo e l'architettura sopra di lui; davanti al Portale si vede tutta la vetrata.
static func camera(w: World, hero: Vector2) -> Vector2:
	var k := clampf((hero.y - w.ay0) / (w.ay1 - w.ay0), 0, 1)
	return Vector2(roundf(clampf(hero.x - 240, 0, W - 480)), roundf((H - 270) * k * (1.5 - 0.5 * k)))


static func in_water(x: float, y: float) -> bool:
	for p in GameData.HUB_GD.POOLS:
		var dx := minf(x - p[0], p[2] - x)
		var dy := minf(y - p[1], p[3] - y)
		if dx > 0 and dy > 0 and dx + dy > p[4]:
			return true
	var e: Array = GameData.HUB_GD.ECO_POOL
	return Vector2((x - e[0]) / e[2], (y - e[1]) / e[3]).length() < 1


## Passa il tempo anche nei menu: l'acqua continua, la campana si ferma quando si parla con la Campanara.
func update(delta: float, w: World, cam: Vector2) -> void:
	var on := active(w)
	if on != (_w != null):
		_show(on)
	_w = w if on else null
	if not on:
		return
	var dt := minf(delta, 0.1)
	_t += dt
	_cam = cam
	var p := w.player
	var pt: Dictionary = GameData.HUB.HUB_PORTAL
	var near := smoothstep(70.0, 16.0, Vector2(p.x - pt.x, p.y - pt.y).length())
	_flare = move_toward(_flare, near * T.flash_scale if talking == "" else 0.0, dt * 1.6)
	_glass.modulate = Color(1, 1, 1, _flare * 0.85)
	_bell(dt)
	_dummy_waves()
	_dive()
	for d in _dust:
		d[1] = d[1] - d[2] * dt if d[1] > 10 else 440.0
	_water.material.set_shader_parameter("t", _t)
	_water.material.set_shader_parameter("flare", _flare)
	_light.material.set_shader_parameter("t", _t)
	_light.material.set_shader_parameter("flare", _flare)
	for n in _nodes:
		if n is Node2D:
			n.queue_redraw()


## La Campanara suona sei rintocchi e riposa. Si ferma se le si parla o se si apre un menu: la campana rallenta da sola.
func _bell(dt: float) -> void:
	_ring += dt
	var quiet := talking == "campanara" or (paused and talking == "")
	if quiet:
		_rest = 1.5
		_count = 0
	elif _rest > 0:
		_rest -= dt
	var pulling := not quiet and _rest <= 0
	_amp = move_toward(_amp, 1.0, dt / 2.2) if pulling else _amp * exp(-dt * 1.3)
	if not pulling and _amp < 0.02:
		_amp = 0.0
		_phase = 0.0
		return
	var before := _phase
	_phase += dt * TAU / SWING
	if before < PI / 2 and _phase >= PI / 2 and pulling and _amp > 0.45:
		_ring = 0.0
		_count += 1
		tolls += 1
		_toll()
		if _count >= TOLLS:
			_count = 0
			_rest = REST
	if _phase >= TAU:
		_phase -= TAU


## Il rintocco si sente in tutto il Sagrato, forte sotto la cella e lontano dall'altra parte; sotto un dialogo resta basso.
func _toll() -> void:
	if audio == null or not audible or _w == null:
		return
	var d := absf(_w.player.x - GameData.HUB_GD.BELL.x)
	audio.play_stream(_bell_sound, (0.16 + 0.6 * exp(-d / 210.0)) * (0.5 if talking != "" else 1.0))


## Posizione della campana e della corda, 0 (corda in alto) – 8 (corda in basso).
func bell_frame() -> int:
	return clampi(roundi(4 + 4 * _amp * sin(_phase)), 0, 8)


# ─── Disegno ───────────────────────────────────────────────────────────

func _seen(x: float, y: float, m := 40.0) -> bool:
	return x > _cam.x - m and x < _cam.x + 480 + m and y > _cam.y - m and y < _cam.y + 270 + m


## Rosone, organo e campana: stanno nella parete, dietro a tutto.
func _draw_wall_things(c: CanvasItem) -> void:
	if _w == null:
		return
	if _seen(480, 78):
		for i in 5:
			if not biomes[i]:
				c.draw_texture_rect_region(_tex("rose.png"), Rect2(454, 52, 52, 52), Rect2(i * 52, 0, 52, 52))
	if _seen(730, 90, 90):
		# Dal centro verso l'esterno; le bocche accese respirano una dopo l'altra.
		for n in pipes:
			var i := (n + 1) / 2 * (1 if n % 2 else -1)
			var x := 730 + floorf(i * 7.2 - 3.4)
			c.draw_texture_rect_region(_tex("organ.png"), Rect2(x, 0, 7, 160), Rect2(x - 656, 0, 7, 160))
			var on := maxf(0, sin(_t * 0.9 - absf(i) * 0.5))
			c.draw_rect(Rect2(x + 1, 139 - (absi(i) % 3) * 5, 5, 1), Color(1, 0.92, 0.62, on * 0.9))
	var b: Dictionary = GameData.HUB_GD.BELL
	if _seen(b.x, b.y, 80):
		var f := bell_frame()
		c.draw_texture_rect_region(_tex("bell.png"), Rect2(b.x - 58, b.y - 12, BELL_W, BELL_H), Rect2(f * BELL_W, 0, BELL_W, BELL_H))


## In memoria: disegnate senza un riferimento, le immagini verrebbero liberate prima del fotogramma.
static func _tex(file: String) -> Texture2D:
	if not _tex_cache.has(file):
		_tex_cache[file] = load(DIR + file)
	return _tex_cache[file]


## Riflessi nell'acqua bassa: i contrabbassi di prova e l'eroe (l'Eco ha il suo).
func _draw_mirror(c: CanvasItem) -> void:
	if _w == null:
		return
	for e in _w.enemies:
		if _seen(e.x, e.y):
			_flip(c, dummy_tex(), e.x, e.y + e.def.radius, 1, 0.5)
	var p := _w.player
	if not in_water(p.x, p.y + 4) or _w.descent_k() > World.DIVE_LEAP:
		return
	var id := "%s" % _w.character
	if not PixelArt.has_hero_anim(id):
		return
	var moving := absf(p.vx) + absf(p.vy) > 20
	var tex := PixelArt.hero_frame_at(id, PixelArt.hero_frame_index("walk" if moving else "idle", _w.tick * 1000.0 / 60.0), null, Facing.row(p), Facing.side(p))
	_flip(c, tex, p.x, p.y + 6, Facing.side(p), 0.5)


func _flip(c: CanvasItem, tex: Texture2D, x: float, y: float, face: int, a: float) -> void:
	var s := tex.get_size()
	for r in range(0, int(s.y) - 1, 1):
		# A righe, con la stessa onda dell'acqua.
		var off := roundf(sin(r * 0.9 + _t * 2.2) * 0.8)
		var src := Rect2(0, s.y - 2 - r, s.x, 1)
		c.draw_set_transform(Vector2(roundi(x) + off, roundi(y) + r), 0, Vector2(face, 1))
		if tex is AtlasTexture:
			c.draw_texture_rect_region(tex.atlas, Rect2(-s.x / 2, 0, s.x, 1), Rect2(tex.region.position + src.position, src.size), Color(0.5, 0.75, 0.85, a * (1 - r / s.y)))
		else:
			c.draw_texture_rect_region(tex, Rect2(-s.x / 2, 0, s.x, 1), src, Color(0.5, 0.75, 0.85, a * (1 - r / s.y)))
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


## Lumi, candele e pulviscolo (strato additivo).
func draw_lights(c: CanvasItem) -> void:
	var tex := PixelArt.glow(32)
	for list in [LAMPS, FLOATING]:
		for i in list.size():
			var x: float = list[i][0]
			var y: float = list[i][1]
			if not _seen(x, y):
				continue
			var ph: float = i * 1.9
			var f := 0.75 + 0.15 * sin(_t * 9.0 + ph) + 0.1 * sin(_t * 23.0 + ph * 3.0)
			var r := 22.0 if list == LAMPS else 14.0
			c.draw_texture_rect(tex, Rect2(x - r, y - 3 - r, r * 2, r * 2), false, Color(1, 0.6, 0.22, 0.34 * f))
			if list == FLOATING:
				for k in 7:
					c.draw_rect(Rect2(x + roundf(sin(_t * 2.2 + k * 1.3 + ph) * (0.4 + k * 0.25)), y + 3 + k * 2, 1, 1), Color(1, 0.65, 0.28, 0.5 * f * (1 - k / 7.0)))
	for d in _dust:
		var x := roundf(d[0] + sin(_t * 0.4 + d[3]) * 6.0)
		if _seen(x, d[1], 2):
			var a: float = (0.1 + 0.45 * exp(-absf(x - 480) / 90.0)) * (0.6 + 0.4 * sin(_t * 1.1 + d[3] * 2.0))
			c.draw_rect(Rect2(x, roundf(d[1]), 1, 1), Color(0.65, 0.85, 0.85, a).lerp(Color(1, 0.8, 0.4, a), _flare))
	# Il rintocco: due cerchi di luce che si allargano dalla bocca della campana.
	if _ring < 1.6:
		var b: Dictionary = GameData.HUB_GD.BELL
		for k in 2:
			var e := _ring - k * 0.22
			if e > 0:
				var a := 0.34 * (1 - _ring / 1.6)
				c.draw_arc(Vector2(b.x, b.y + 40).round(), 20 + e * 60, 0, TAU, 48, Color(1, 0.8, 0.4, a), 1.0)


func draw_candles(c: CanvasItem) -> void:
	for list in [LAMPS, FLOATING]:
		for i in list.size():
			var x: float = list[i][0]
			var y: float = list[i][1]
			if not _seen(x, y):
				continue
			var ph: float = i * 1.9
			if list == FLOATING:
				y += roundf(sin(_t * 0.9 + ph) * 0.8)
			c.draw_rect(Rect2(x - 2, y + 1, 5, 1), Color("#3a2a22"))
			c.draw_rect(Rect2(x - 1, y - 2, 3, 3), Color("#a98d6a"))
			c.draw_rect(Rect2(x - 1, y - 2, 1, 3), Color("#e8d8b0"))
			c.draw_rect(Rect2(x, y - 5, 1, 3), Color("#ffcf5c"))
			if sin(_t * 11.0 + ph * 5.0) > -0.2:
				c.draw_rect(Rect2(x, y - 6, 1, 1), Color("#ff9a3c"))
			c.draw_rect(Rect2(x, y - 4, 1, 1), Color("#fff6d0"))


static func _shadow(c: CanvasItem, x: float, y: float, rx: float, ry: float) -> void:
	c.draw_colored_polygon(WorldView._ellipse_pts(x, y, rx, ry, 20), Color(0.016, 0.024, 0.055, 0.55))


static func dummy_tex(white := false) -> Texture2D:
	var key := "dummy%s" % white
	if not _tex_cache.has(key):
		var img := Image.create_empty(DUMMY_ROWS[0].length(), DUMMY_ROWS.size(), false, Image.FORMAT_RGBA8)
		for y in DUMMY_ROWS.size():
			for x in DUMMY_ROWS[y].length():
				if DUMMY_ROWS[y][x] != ".":
					img.set_pixel(x, y, Color.WHITE if white else Color(DUMMY_INK[DUMMY_ROWS[y][x]]))
		_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


## Contrabbasso di prova: colpito lampeggia e oscilla sul palo, tanto più quanto è in alto.
func draw_dummy(c: CanvasItem, e: Enemy, x: float, y: float) -> void:
	if _w == null or not _seen(x, y):
		return
	var tex := dummy_tex(e.flash > T.flash_ticks - 2)
	var s := tex.get_size()
	var foot := roundi(y + e.def.radius)
	var age: int = _w.tick - int(e.last_hit.max())
	var sway := sin(age * 0.55) * 4.0 * exp(-age / 14.0) if age < 90 else 0.0
	var side := 1 if _w.player.x <= x else -1
	for r in int(s.y):
		var off := roundi(sway * side * (1.0 - r / s.y))
		c.draw_texture_rect_region(tex, Rect2(roundi(x - s.x / 2) + off, foot - s.y + 1 + r, s.x, 1), Rect2(0, r, s.x, 1))


## Ogni colpo su un contrabbasso fa vibrare la cassa: l'onda parte dal palo e corre nella vasca.
func _dummy_waves() -> void:
	for e in _w.enemies:
		var hit := int(e.last_hit.max())
		if hit > int(_dummy_hit.get(e.id, -1)) and _w.tick - hit < 10:
			WaterRipples.splash(_w, e.x, e.y + e.def.radius * 0.6, 1.6)
		_dummy_hit[e.id] = hit


## Il tuffo con cui comincia la run: un tonfo quando l'eroe entra, poi onde sempre più piccole.
func _dive() -> void:
	var in_k := _w.descent_k() - World.DIVE_IN
	var step := 0 if in_k < 0 or _w.dive.is_empty() else 1 + int(in_k * 12)
	if step > _dive_step:
		WaterRipples.splash(_w, _w.dive.to.x, _w.dive.to.y, 8.0 / step)
		if _dive_step == 0 and audio != null and audible:
			audio.play("splash", 1.0)
	_dive_step = step


## Colonna colossale: se l'eroe ci passa dietro, il fusto si vela.
func draw_column(c: CanvasItem, ob: Dictionary) -> void:
	if _w == null or not _seen(ob.x, ob.y - 60, 100):
		return
	var foot: float = ob.y + 12
	_shadow(c, ob.x, foot - 1, 23, 5)
	var p := _w.player
	var behind: bool = absf(p.x - ob.x) < 22 and p.y < ob.y and p.y > ob.y - 145
	c.draw_texture_rect_region(_tex("column.png"), Rect2(ob.x - 24, foot - 149, 48, 150), Rect2(0 if ob.x < 480 else 48, 0, 48, 150), Color(1, 1, 1, 0.45 if behind else 1.0))


## Personaggio, coi piedi a y + 6: lavora, e si gira solo quando gli si parla. La Campanara è attaccata alla corda:
## la sua posa è quella della campana.
func draw_npc(c: CanvasItem, id: String, x: float, y: float) -> bool:
	if _w == null:
		return true
	if not _npc_ix.npc.has(id):
		return false
	var foot := y + 6
	if not _seen(x, foot, 60):
		return true
	var f := npc_work(id, _t * 1000.0)
	if id == "campanara":
		f = bell_frame()
	elif talking == id:
		f = int(_npc_ix.npc[id].turn) + _speak(int(_t * 5.0))
	_shadow(c, x - (6 if id == "maestro" else 0), foot, 11, 3)
	if id == "campanara":
		_draw_rope(c, x + 13, foot)
	c.draw_texture(npc_tex(id, f), Vector2(x - int(_npc_ix.w) / 2, foot - int(_npc_ix.foot)))
	return true


## Riga della mano rispetto ai piedi, come M.hand in sagrato_npcs.lua.
static func hand_y(f: int) -> int:
	return HAND + floori(11 * sin((f - 4) / 4.0 * MAX_ANGLE) / sin(MAX_ANGLE) + 0.5)


## La corda va dalla leva della campana alle mani, poi pende e si arrotola a terra.
func _draw_rope(c: CanvasItem, x: float, foot: float) -> void:
	var b: Dictionary = GameData.HUB_GD.BELL
	var f := bell_frame()
	var a := (f - 4) / 4.0 * MAX_ANGLE
	var top := Vector2(b.x + cos(a) * LEVER, b.y + sin(a) * LEVER)
	var hand := foot + hand_y(f)
	for y in range(roundi(top.y), roundi(foot) - 1):
		var k := clampf((y - top.y) / (hand - top.y), 0, 1)
		var rx := roundf(lerpf(top.x, x, k))
		if y > hand + 6:
			rx += roundf(sin((y - hand) * 0.25 + _amp * sin(_phase) * 1.5) * 1.2)
		c.draw_rect(Rect2(rx, y, 1, 1), Color("#7a5230") if posmod(y - f * 3, 3) == 0 else Color("#d8b070"))
		c.draw_rect(Rect2(rx + 1, y, 1, 1), Color("#3a2418"))
	c.draw_rect(Rect2(x - 3, foot - 1, 8, 1), Color("#d8b070"))
	c.draw_rect(Rect2(x - 4, foot, 9, 1), Color("#7a5230"))


## L'eroe fatto d'acqua: ogni pixel va su una scala d'azzurri secondo la sua luce, con un resto del suo colore. Sempre di fronte.
## Una tinta moltiplicata spegnerebbe chi veste di rosso o di bruno. `still`: ritagliato, per il ritratto.
static func eco_tex(hero: String, f: int, still := false) -> Texture2D:
	var key := "eco|%s|%d|%s" % [hero, f, still]
	if not _tex_cache.has(key):
		var ix := PixelArt._anim_index("heroes")
		var s := Vector2i(int(ix.w), int(ix.h))
		var img := PixelArt._strip_image("hero_" + hero).get_region(Rect2i(Vector2i(f, 0) * s, s))
		if still:
			img = img.get_region(img.get_used_rect())
		for y in img.get_height():
			for x in img.get_width():
				var p := img.get_pixel(x, y)
				if p.a > 0:
					var k := sqrt(p.get_luminance())
					var water := ECO_DARK.lerp(ECO_MID, k * 2) if k < 0.5 else ECO_MID.lerp(ECO_LIGHT, k * 2 - 1)
					img.set_pixel(x, y, Color(water.lerp(p, 0.2), p.a))
		_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


## L'Eco: l'eroe in gioco (`hero`) fatto d'acqua, sul suo specchio, che ripete i movimenti due battute dopo.
func draw_eco(c: CanvasItem, hero: String, x: float, y: float, a: float) -> void:
	var f := PixelArt.hero_frame_index("idle", _t * 1000.0)
	var tex := eco_tex(hero, f)
	var s := tex.get_size()
	c.draw_texture(tex, Vector2(roundi(x) - s.x / 2, roundi(y) + 2 - s.y), Color(1, 1, 1, a))


func draw_eco_mirror(c: CanvasItem, hero: String, x: float, y: float) -> void:
	_flip(c, eco_tex(hero, PixelArt.hero_frame_index("idle", _t * 1000.0)), x, y + 1, 1, 0.6)
