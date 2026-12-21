class_name SplashScene
extends Node2D
## Schermata iniziale ("premi un tasto"): una persona sola davanti alla vetrata della cattedrale sommersa,
## e nel riflesso il coro intero. I pezzi fermi vengono da art/aseprite/title.lua; qui si muovono acqua,
## raggi, candele e polvere. `ignite()` è la risposta al tasto: la vetrata si accende d'oro, un'onda parte
## dalla cantora, il coro riflesso si illumina e tutto sfuma nel nero; alla fine emette `finished`.
## È anche lo sfondo dei menu (`open_menu`): nel principale la vista si sposta (`pan`) e lascia la sinistra
## buia alle voci; nelle altre schermate torna al centro.

signal finished

const W := 480
## Margine dei disegni di fondo oltre lo schermo, per lato, e spostamento della vista nel menu.
const SIDE := 110
const MENU_PAN := 106.0
const LOGO := preload("res://assets/title/logo.png")
const H := 270
const WATER := 206
## Secondi dal tasto al menu, e quando comincia il nero.
const EXIT := 2.6
const FADE_FROM := 1.5
const INTRO := 2.2
const LOGO_Y := 15.0
const GOLD := Color("#ffcf5c")
## Candele che galleggiano: x, y, fase.
const CANDLES := [[92, 226, 0.0], [122, 215, 1.9], [148, 236, 3.1], [336, 233, 4.4], [362, 217, 0.8], [394, 228, 2.6]]

const LIGHT_SHADER := """
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform float t;
uniform float flare;
uniform float cx = 240.;
const mat4 BAYER = mat4(vec4(0., 12., 3., 15.), vec4(8., 4., 11., 7.), vec4(2., 14., 1., 13.), vec4(10., 6., 9., 5.));
void fragment() {
	vec2 p = floor(UV * vec2(480., 270.)) + .5;
	vec2 d = p - vec2(cx, 104.);
	float a = atan(d.x, d.y);
	// Raggi che scendono dalla vetrata: strisce d'angolo che scorrono piano.
	float s = sin(a * 17. + t * .21) * .5 + sin(a * 29. - t * .33 + 1.7) * .3 + sin(a * 47. + t * .17) * .2;
	float r = length(d);
	float ray = smoothstep(.05, .9, s) * smoothstep(1.25, .35, abs(a)) * smoothstep(28., 70., r) * exp(-r / 120.);
	// La cantora resta in controluce.
	ray *= smoothstep(12., 26., abs(p.x - cx));
	float halo = exp(-length((p - vec2(cx, 138.)) / vec2(1., 1.25)) / 46.);
	float v = ray * (.5 + flare * 1.1) + halo * (.16 + .03 * sin(t * .8) + flare * .45);
	// Luce a gradini con lo stesso dithering della pietra.
	ivec2 q = ivec2(p) % 4;
	float k = v * 14.;
	v = (floor(k) + step((BAYER[q.x][q.y] + .5) / 16., fract(k))) / 14.;
	COLOR = vec4(mix(vec3(.36, .72, .84), vec3(1., .76, .36), clamp(flare * 1.3, 0., 1.)) * v, 1.);
}
"""

const WATER_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D bg : filter_nearest;
uniform sampler2D glass : filter_nearest;
uniform sampler2D choir : filter_nearest;
uniform float t;
uniform float flare;
uniform float cx = 240.;
uniform float wave = -1.; // secondi dal tasto, < 0 se non ancora premuto
const vec2 SIZE = vec2(480., 64.);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = floor(UV * SIZE);
	float deep = p.y / SIZE.y;
	// Onda circolare dalla cantora (ellissi schiacciate dalla prospettiva).
	float ring = 0.;
	if (wave >= 0.) {
		float r = length((p - vec2(cx, 0.)) * vec2(1., 3.6));
		for (int i = 0; i < 3; i++) {
			float at = (wave - float(i) * .22) * 190.;
			ring += at > 0. ? exp(-abs(r - at) / 7.) * exp(-at / 260.) : 0.;
		}
	}
	float shift = sin(p.y * 1.15 - t * 1.7) * (.35 + deep * 1.5) + sin(p.y * .43 + t * .9) * (.3 + deep * 1.3) + ring * 3.;
	float x = clamp(p.x + floor(shift + .5), 0., 479.);
	vec2 src = vec2((x + .5 - cx + 350.) / 700., (205.5 - floor(p.y / .62)) / 270.);
	vec3 c = texture(bg, src).rgb * vec3(.55, .66, .74);
	vec4 gl = texture(glass, src);
	c = mix(c, gl.rgb * .75, gl.a * flare * .8);
	float chx = (x + .5 - cx + 240.) / 480.;
	vec4 ch = texture(choir, vec2(chx, (p.y + .5) / 64.)) * step(0., chx) * step(chx, 1.);
	float seen = .85 + .2 * sin(t * .7) + flare * .6;
	vec3 lit = mix(ch.rgb, vec3(1., .81, .36) * dot(ch.rgb, vec3(.5)) * 1.5, clamp(flare * 1.6, 0., 1.));
	c = mix(c, lit, ch.a * clamp(seen, 0., 1.) * (1. - deep * .35));
	// Verso chi guarda l'acqua è nera: lì sta l'invito.
	float dark = smoothstep(30., 44., p.y);
	c = mix(c, vec3(.012, .02, .045), max(deep * .5, dark * .93));
	// Creste: trattini di luce, più fitti sotto la vetrata.
	float cell = floor((p.x + floor(sin(p.y * 2.1 + t * .5) * 6.)) / 7.);
	float g = hash(vec2(cell, p.y * 3. + floor(t * 2.2 + hash(vec2(cell, p.y)) * 9.)));
	float col = exp(-abs(p.x - cx) / (38. + deep * 60.));
	if (mod(p.y, 2.) < 1. && dark < .5 && g > 1. - .16 * col - .012) c += mix(vec3(.20, .42, .48), vec3(.8, .55, .2), clamp(flare, 0., 1.)) * (.35 + col);
	c += mix(vec3(.3, .6, .66), vec3(1., .76, .36), .75) * floor(ring * 4. + .5) / 4. * .6;
	if (p.y < 1.) c += vec3(.05, .12, .15) * (.4 + exp(-abs(p.x - cx) / 90.) * 2.);
	COLOR = vec4(c, 1.);
}
"""

## Testo del tasto (cambia con lingua e gamepad) e motto sotto il logo.
var press_text := ""
var motto := ""
var version := ""
## Opzione "lampi": 0 spegne il bagliore.
var flash := 1.0
var active := false
## Sfondo dei menu: niente logo, motto e invito.
var menu := false
## Dove va la vista (0 al centro).
var pan_to := 0.0

var _t := 0.0
var _exit := -1.0
var _pan := 0.0
var _dust: Array = []
var _bg: Texture2D = preload("res://assets/title/bg.png")
var _glass_tex: Texture2D = preload("res://assets/title/glass.png")
var _fg: Texture2D = preload("res://assets/title/fg.png")
var _back: Sprite2D
var _front: Sprite2D
var _water: ColorRect
var _light: ColorRect
var _glass: Sprite2D
var _over: Node2D
var _glow: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back = _sprite(_bg)
	_glass = _sprite(_glass_tex)
	_water = _shaded(WATER_SHADER, Rect2(0, WATER, W, H - WATER))
	_water.material.set_shader_parameter("bg", _bg)
	_water.material.set_shader_parameter("glass", _glass_tex)
	_water.material.set_shader_parameter("choir", preload("res://assets/title/choir.png"))
	_light = _shaded(LIGHT_SHADER, Rect2(0, 0, W, H))
	_glow = Node2D.new()
	_glow.material = _additive()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_front = _sprite(_fg)
	_over = Node2D.new()
	_over.draw.connect(_draw_over)
	add_child(_over)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 46:
		_dust.append([rng.randf_range(40, 440), rng.randf_range(0, 210), rng.randf_range(1.5, 5.0), rng.randf() * TAU])
	reset()


func _sprite(tex: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	add_child(s)
	return s


static func _additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _shaded(code: String, r: Rect2) -> ColorRect:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	c.material = m
	add_child(c)
	return c


## Riparte dall'apertura (dal nero).
func reset() -> void:
	_t = 0.0
	_exit = -1.0
	active = true
	menu = false
	pan_to = 0.0
	_pan = 0.0
	_update()


## Fa da sfondo ai menu; `side`: menu principale, con la vista spostata. La prima volta si apre già a posto.
func open_menu(side: bool) -> void:
	pan_to = MENU_PAN if side else 0.0
	if not menu:
		menu = true
		_exit = -1.0
		_pan = pan_to
	active = true



func leaving() -> bool:
	return _exit >= 0.0


func ignite() -> void:
	if not leaving():
		_exit = 0.0


## Accensione dopo il tasto: attacco immediato, poi resta calda.
func _flare() -> float:
	if _exit < 0.0:
		return 0.0
	return flash * minf(1.0, _exit / 0.07) * (0.55 + 0.45 * exp(-_exit / 0.5))


func _process(delta: float) -> void:
	if not active:
		return
	var dt := minf(0.1, delta)
	_t += dt
	if leaving():
		_exit += dt
		if _exit >= EXIT:
			active = false
			finished.emit()
	_pan = lerpf(pan_to, _pan, exp(-dt * 7.0)) if absf(pan_to - _pan) > 0.3 else pan_to
	for d in _dust:
		d[1] -= d[2] * dt
		if d[1] < -2:
			d[1] = 208.0
	_update()


func _update() -> void:
	var fl := _flare()
	var pan := roundf(_pan)
	_back.position.x = pan - SIDE
	_glass.position.x = pan - SIDE
	_front.position.x = pan
	_front.modulate.a = 1.0 - _pan / MENU_PAN
	_glass.modulate = Color(1, 1, 1, fl * 0.85)
	for r in [_water, _light]:
		r.material.set_shader_parameter("t", _t)
		r.material.set_shader_parameter("flare", fl)
		r.material.set_shader_parameter("cx", 240.0 + pan)
	_water.material.set_shader_parameter("wave", _exit)
	_glow.queue_redraw()
	_over.queue_redraw()


## Candele dove sono ora sullo schermo: [x, y, fase, opacità]; quelle che finirebbero sotto le voci si spengono.
func _candles() -> Array:
	return CANDLES.map(func(c): return [c[0] + roundf(_pan), c[1], c[2], 1.0 if c[0] > 240 else 1.0 - _pan / MENU_PAN])


func _draw_glow() -> void:
	var tex := PixelArt.glow(32)
	for c in _candles():
		var f := 0.75 + 0.15 * sin(_t * 9.0 + c[2]) + 0.1 * sin(_t * 23.0 + c[2] * 3.0)
		var r := roundf(13.0 + _flare() * 5.0)
		_glow.draw_texture_rect(tex, Rect2(c[0] - r + 0.5, c[1] - 3 - r, r * 2, r * 2), false, Color(1.0, 0.6, 0.22, 0.30 * f * c[3]))
		for i in 7:
			var x: float = c[0] + roundf(sin(_t * 2.2 + i * 1.3 + c[2]) * (0.4 + i * 0.25))
			_glow.draw_rect(Rect2(x, c[1] + 3 + i * 2, 1, 1), Color(1.0, 0.65, 0.28, 0.5 * f * c[3] * (1.0 - i / 7.0)))
	for d in _dust:
		var x := roundf(d[0] + sin(_t * 0.4 + d[3]) * 6.0)
		var near := exp(-absf(x - 240.0 - _pan) / 90.0)
		var a := (0.12 + 0.5 * near) * (0.6 + 0.4 * sin(_t * 1.1 + d[3] * 2.0))
		_glow.draw_rect(Rect2(x, roundf(d[1]), 1, 1), Color(0.65, 0.85, 0.85, a).lerp(Color(1, 0.8, 0.4, a), _flare()))


func _draw_over() -> void:
	var c := _over
	for k in _candles():
		if k[3] < 0.5:
			continue
		var x: float = k[0]
		var y: float = k[1] + roundf(sin(_t * 0.9 + k[2]) * 0.8)
		c.draw_rect(Rect2(x - 2, y + 1, 5, 1), Color("#3a2a22"))
		c.draw_rect(Rect2(x - 1, y - 2, 3, 3), Color("#a98d6a"))
		c.draw_rect(Rect2(x - 1, y - 2, 1, 3), Color("#e8d8b0"))
		c.draw_rect(Rect2(x, y - 5, 1, 3), GOLD)
		if sin(_t * 11.0 + k[2] * 5.0) > -0.2:
			c.draw_rect(Rect2(x, y - 6, 1, 1), Color("#ff9a3c"))
		c.draw_rect(Rect2(x, y - 4, 1, 1), Color("#fff6d0"))
	if menu:
		# Buio a sinistra, sotto le voci del menu principale.
		var k := _pan / MENU_PAN
		var dark := Color(0.008, 0.012, 0.03, 0.9 * k)
		var clear := Color(dark, 0.0)
		c.draw_rect(Rect2(0, 0, 110, H), dark)
		c.draw_polygon(PackedVector2Array([Vector2(110, 0), Vector2(300, 0), Vector2(300, H), Vector2(110, H)]), PackedColorArray([dark, clear, clear, dark]))
		return
	# Logo: entra dopo la scena; al tasto due echi in ritardo, come le Voci, scendono e svaniscono.
	var in_ := smoothstep(0.7, INTRO, _t)
	var lx := roundf((W - LOGO.get_width()) / 2.0)
	if leaving():
		for v in [2, 1]:
			var e: float = _exit - v * 0.16
			if e > 0.0:
				c.draw_texture(LOGO, Vector2(lx, LOGO_Y + roundf(minf(e * 22.0, 7.0) * v)), Color(0.45, 0.85, 1.0, 0.5 / v * exp(-e / 0.7)))
	c.draw_texture(LOGO, Vector2(lx, LOGO_Y), Color(1, 1, 1, in_))
	PixelArt.text_shadow(c, motto, W / 2.0, 65, Color("#86b7bd", in_ * 0.9), 1, 1)
	# Invito: respira piano; al tasto lampeggia e si spegne.
	var pa := smoothstep(INTRO, INTRO + 0.6, _t) * (0.8 + 0.2 * sin(_t * 2.4))
	if leaving():
		pa = maxf(0.0, 1.0 - _exit / 0.9) * (1.0 if int(_exit * 14.0) % 2 == 0 else 0.35)
	PixelArt.big_text(c, press_text, W / 2.0, 251, Color(GOLD, pa), 1, 1)
	PixelArt.text_shadow(c, version, 474, 262, Color("#3d4a66", in_), 1, 2)
	var black := 1.0 - smoothstep(0.0, 1.4, _t)
	if leaving():
		black = maxf(black, smoothstep(FADE_FROM, EXIT - 0.1, _exit))
	if black > 0.0:
		c.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, black))
