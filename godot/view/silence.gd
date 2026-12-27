class_name Silence
## Il disegno delle zone di silenzio, uguale in tutti i livelli (docs/plan/biblioteca-art.md §3): zone della stanza, dei boss,
## del mutatore e aure dei nemici. Dentro il colore sparisce; dove più zone si toccano c'è un contorno solo.
## Lo fa uno shader su uno strato sotto a tutto ciò che si muove: rilegge il pavimento già disegnato e lo spegne.
## Solo vista: quando una zona si accende lo decide World.silence_on.

const MAX := 24
## Quanto prima (tick) si annuncia una zona creata da un boss.
const WARN := 40
enum {OFF, ON, ALWAYS, AURA}

const CODE := "shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform vec4 zones[24];
uniform vec2 kinds[24];
uniform int count = 0;
varying vec2 at;
const vec3 INSIDE = vec3(0.149, 0.125, 0.235);
const vec3 DEEP = vec3(0.235, 0.165, 0.439);
const vec3 EDGE = vec3(0.557, 0.439, 0.8);
void vertex() { at = VERTEX; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec3 floor_col = texture(screen, SCREEN_UV).rgb;
	vec3 col = floor_col;
	vec2 p = floor(at) + 0.5;
	float near = 1e6;
	int who = -1;
	float fade = 0.0;
	for (int i = 0; i < count; i++) {
		vec4 z = zones[i];
		float d = length(p - z.xy) - z.z;
		if (kinds[i].x > 0.5) {
			if (d < near) { near = d; who = i; }
		} else if (d < 0.0) {
			fade = max(fade, z.w * 0.5);
		}
	}
	float g = dot(floor_col, vec3(0.3, 0.59, 0.11));
	vec3 dead = g * 0.5 + INSIDE * 0.72;
	col = mix(col, dead, near < 0.0 ? 1.0 : fade);
	if (near < 0.0) {
		// Polvere ferma a mezz'aria.
		if (h(floor(p)) > 0.9965) col += 0.16;
	}
	for (int i = 0; i < count; i++) {
		vec4 z = zones[i];
		if (kinds[i].x > 0.5) continue;
		vec2 q = p - z.xy;
		float d = length(q) - z.z;
		if (near >= 0.0) {
			// Anello intarsiato nel legno, e la pausa al centro.
			if (d >= -1.0 && d < 0.0) col = mix(col, DEEP, 0.7);
			else if (d >= 0.0 && d < 1.0) col *= 0.72;
			vec2 c = abs(q);
			if (c.x > 1.6 && c.x < 4.0 && c.y < 5.0) col = mix(col, DEEP, 0.55 + 0.45 * z.w);
			// Sta per accendersi: il bordo si riempie come una lancetta, dall'alto in senso orario.
			if (z.w > 0.0 && d >= -2.0 && d < 0.0) {
				float a = fract(atan(q.x, -q.y) / 6.2831853 + 1.0);
				if (a < z.w) col = d >= -1.0 ? EDGE : DEEP;
			}
		}
	}
	if (who >= 0 && near < 0.0) {
		vec4 z = zones[who];
		float kind = kinds[who].x;
		bool line = near >= -1.0;
		bool under = near >= -2.0 && !line;
		if (kind > 2.5) {
			// Un'aura si muove: bordo tratteggiato.
			float a = atan(p.y - z.y, p.x - z.x) * z.z / 5.0;
			if (fract(a / 2.0) > 0.5) { line = false; under = false; }
		}
		if (line) col = EDGE;
		else if (under) col = DEEP;
		else if (kind > 1.5 && kind < 2.5 && near >= -5.0 && near < -4.0) col = mix(col, EDGE, 0.55);
	}
	COLOR = vec4(col, 1.0);
}"

static var _mat: ShaderMaterial
static var _size := Vector2.ZERO


## Le zone da disegnare: [x, y, raggio, tipo, quanto è vicina ad accendersi 0–1].
static func zones(w: World) -> Array:
	var out := []
	for s in w.silences:
		if w.tick >= s.until:
			continue
		if w.silence_on(s):
			out.append([s.x, s.y, s.r, ON if s.period else ALWAYS, 1.0])
		else:
			out.append([s.x, s.y, s.r, OFF, soon(w, s)])
	for e in w.enemies:
		var a = e.def.get("silenceAura")
		if a and not e.dead:
			out.append([e.x, e.y, a, AURA, 1.0])
	return out.slice(0, MAX)


## Quanto manca all'accensione: 0 = non è ancora ora, 1 = adesso. Le intermittenti avvisano per un battito intero.
static func soon(w: World, s: Dictionary) -> float:
	if w.tick < s.from:
		return clampf(1.0 - (s.from - w.tick) / float(WARN), 0, 1)
	if not s.period:
		return 1.0
	var next: int = w.tick / T.beat_ticks + 1
	if ((next + int(s.offset)) / int(s.period)) % 2 != 0:
		return 0.0
	return float(w.tick % T.beat_ticks) / T.beat_ticks


## Chiamata a ogni disegno del terreno: aggiorna lo strato `layer`, nascosto quando non serve.
static func draw(layer: Node2D, w: World) -> void:
	var list := zones(w) if w.mode == "run" else []
	layer.visible = not list.is_empty()
	if list.is_empty():
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = CODE
	if layer.material != _mat:
		layer.material = _mat
		layer.draw.connect(func(): layer.draw_rect(Rect2(Vector2.ZERO, _size), Color.WHITE))
		_size = Vector2.ZERO
	var size := Vector2(w.ax1 + 16, w.ay1 + 16)
	if size != _size:
		_size = size
		layer.queue_redraw()
	var pos := PackedVector4Array()
	var kinds := PackedVector2Array()
	pos.resize(MAX)
	kinds.resize(MAX)
	for i in list.size():
		var z: Array = list[i]
		pos[i] = Vector4(z[0], z[1], z[2], z[4])
		kinds[i] = Vector2(z[3], 0)
	_mat.set_shader_parameter("zones", pos)
	_mat.set_shader_parameter("kinds", kinds)
	_mat.set_shader_parameter("count", list.size())


## Il segno di pausa sopra una Voce zittita.
static func pause(c: CanvasItem, x: float, y: float, a: float) -> void:
	for dx in [-3, 1]:
		c.draw_rect(Rect2(roundi(x) + dx - 1, roundi(y) - 1, 4, 7), Color(0.03, 0.04, 0.08, a))
		c.draw_rect(Rect2(roundi(x) + dx, roundi(y), 2, 5), Color(0.72, 0.7, 0.82, a))
