class_name NavataLoop
## Il gorgo: quattro canali che si toccano agli angoli, disegnati come un fiume solo che gira in tondo, con le curve.
## Come rettangoli separati si incastravano: agli angoli le sponde di uno tagliavano l'acqua dell'altro.
## Solo vista: la spinta resta quella dei quattro rettangoli (EnvSys.current_at).

const INNER := 8.0         # raggio della curva dal lato dell'isola
const LANES := 16
const SHADER := """
shader_type canvas_item;
uniform bool top;          // false: fondo e superficie; true: filoni e schiuma
uniform vec2 mid;
uniform vec2 straight;     // metà dei tratti dritti
uniform float rad;         // raggio della sponda esterna
uniform float wide;
uniform bool cw;
uniform float run;
uniform vec3 foam;
uniform int lanes;
uniform vec4 lane[16];     // di traverso, passo, testa, angolo per la lunghezza
uniform vec2 wob[16];      // angolo e frequenza dell'ondeggiare
varying vec2 pos;
void vertex() {
	pos = VERTEX;
}
float h01(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}
// Frequenza più vicina che fa un numero intero di giri lungo l'anello: niente giunta dove il giro ricomincia.
float whole(float f, float c) {
	return round(f * c / TAU) * TAU / c;
}
void fragment() {
	vec2 p = floor(pos) + 0.5 - mid;
	vec2 q = abs(p) - straight;
	float r = max(q.x, q.y);     // distanza dal centro della curva
	float dry;                   // tratti dritti già percorsi
	float arcs;                  // curve già percorse
	vec2 out_dir;
	float lx = straight.x * 2.0;
	float ly = straight.y * 2.0;
	if (q.x > 0.0 && q.y > 0.0) {
		r = length(q);
		out_dir = q * sign(p) / r;
		float quarter = atan(q.y, q.x) / (PI * 0.5);
		if (p.x > 0.0 && p.y < 0.0) { dry = lx; arcs = 1.0 - quarter; }
		else if (p.x > 0.0) { dry = lx + ly; arcs = 1.0 + quarter; }
		else if (p.y > 0.0) { dry = lx * 2.0 + ly; arcs = 3.0 - quarter; }
		else { dry = (lx + ly) * 2.0; arcs = 3.0 + quarter; }
	} else if (q.y >= q.x) {
		out_dir = vec2(0.0, sign(p.y));
		if (p.y < 0.0) { dry = p.x + straight.x; arcs = 0.0; }
		else { dry = lx + ly + straight.x - p.x; arcs = 2.0; }
	} else {
		out_dir = vec2(sign(p.x), 0.0);
		if (p.x > 0.0) { dry = lx + p.y + straight.y; arcs = 1.0; }
		else { dry = lx * 2.0 + ly + straight.y - p.y; arcs = 3.0; }
	}
	float v = rad - r;
	float middle = (rad - wide * 0.5) * PI * 0.5;
	float c = (lx + ly) * 2.0 + middle * 4.0;
	float s = dry + arcs * middle;
	if (!cw) s = c - s;
	COLOR = vec4(0.0);
	if (!top) {
		// Sponde di pietra bagnata, spezzate ogni 4 px come nei canali dritti.
		float bit = floor(s / 4.0);
		float j0 = h01(bit * 1.37) > 0.6 ? 1.0 : 0.0;
		float j1 = h01(bit * 2.11 + 9.1) > 0.6 ? 1.0 : 0.0;
		if (v < -1.0 - j0 || v > wide + 1.0 + j1) discard;
		vec3 col = vec3(0.039, 0.102, 0.149);
		if (v >= 1.0 - j0 && v <= wide - 1.0 + j1) col = vec3(0.122, 0.353, 0.455);
		// Il labbro verso l'alto a sinistra prende più luce, come altrove.
		float lit = 0.5 - 0.5 * dot(out_dir, vec2(0.7071));
		bool outer = v >= -j0 && v < 1.0 - j0;
		if (outer || (v > wide - 1.0 + j1 && v <= wide + j1))
			col = mix(col, mix(vec3(0.18, 0.48, 0.6), vec3(0.25, 0.62, 0.75), outer ? lit : 1.0 - lit), 0.9);
		if (v >= 3.0 && v <= wide - 3.0) col = vec3(0.086, 0.275, 0.349);
		if (v >= 6.0 && v <= wide - 6.0) col = vec3(0.059, 0.165, 0.227);
		if (v >= 2.0 && v <= wide - 2.0) {
			// Chiazze di luce che scivolano a valle: le stesse di FLOW_SHADER.
			float x = floor(s / 3.0) * 3.0 - run;
			float val = 0.6 * sin(x * whole(0.13, c) + 1.2 * sin(v * 0.35 + x * whole(0.03, c)))
				+ 0.4 * sin(x * whole(0.05, c) - v * 0.21);
			if (val > 0.74) col = mix(col, vec3(0.62, 0.9, 0.98), val > 0.9 ? 0.32 : 0.13);
			else if (val < -0.8) col = mix(col, vec3(0.01, 0.06, 0.12), 0.22);
		}
		COLOR = vec4(col, 1.0);
	} else {
		if (v < 0.0 || v > wide) discard;
		// Ogni filone ha la sua strada: nelle curve quello esterno è più lungo.
		int near = int(floor(v / wide * float(lanes)));
		for (int l = max(near - 1, 0); l <= min(near + 1, lanes - 1); l++) {
			vec4 g = lane[l];
			float arc = (rad - g.x) * PI * 0.5;
			float at = dry + arcs * arc;
			if (!cw) at = (lx + ly) * 2.0 + arc * 4.0 - at;
			float k = floor(mod(g.z - at, g.y));
			float len = 5.0 + floor(h01(g.w + floor((at + k - g.z) / g.y + 0.5)) * 6.0);
			if (k >= len) continue;
			float sw = sin(at * wob[l].y + wob[l].x) * 0.6;
			if (abs(v - g.x - sign(sw) * floor(abs(sw) + 0.5)) > 0.5) continue;
			COLOR = vec4(0.8, 0.97, 1.0, 0.65 * (1.0 - k / len));
		}
		bool out_bank = v >= 1.0 && v < 2.0;
		if (out_bank || (v > wide - 2.0 && v <= wide - 1.0)) {
			float side = out_bank ? 0.0 : 1.0;
			float fs = floor(s / 2.0) * 2.0;
			float fv = sin((fs - foam.x) * whole(0.55, c) + side * 2.0) + sin((fs - foam.x) * whole(0.21, c) + side - foam.y);
			if (fv > 1.05) COLOR = vec4(0.85, 0.97, 1.0, 0.55);
			else if (fv > 0.75 && s - fs < 1.0) COLOR = vec4(0.85, 0.97, 1.0, 0.3);
		}
		if (COLOR.a <= 0.0) discard;
	}
}
"""

static var _shader: Shader


## I gorghi della stanza: {box, wide, cw, strength, first}, uno ogni quattro canali di fila (sopra, destra, sotto, sinistra, come
## nel modello «gorgo») che chiudono un rettangolo.
static func find(w: World) -> Array:
	var out := []
	var i := 0
	while i + 3 < w.currents.size():
		var q: Array = w.currents.slice(i, i + 4)
		# Specchiando la stanza destra e sinistra si scambiano.
		if q[1].x < q[3].x:
			q = [q[0], q[3], q[2], q[1]]
		var box := Rect2(q[0].x, q[0].y, q[0].w, q[2].y + q[2].h - q[0].y)
		var t: float = q[0].h
		var ring := _rect(q[0]) == Rect2(box.position, Vector2(box.size.x, t)) \
			and _rect(q[1]) == Rect2(box.end.x - t, box.position.y, t, box.size.y) \
			and _rect(q[2]) == Rect2(box.position.x, box.end.y - t, box.size.x, t) \
			and _rect(q[3]) == Rect2(box.position, Vector2(t, box.size.y))
		if ring:
			out.append({"box": box, "wide": t, "cw": q[0].dx > 0, "strength": float(q[0].strength), "first": i})
		i += 4 if ring else 1
	return out


static func _rect(cu: Dictionary) -> Rect2:
	return Rect2(cu.x, cu.y, cu.w, cu.h)


## Quanto è lungo il giro a questa distanza dalla sponda esterna.
static func length_at(g: Dictionary, v: float) -> float:
	var rad: float = g.wide + INNER
	return (g.box.size.x + g.box.size.y - rad * 4) * 2 + (rad - v) * TAU


## Vero se il punto è nell'acqua dell'anello, curve comprese.
static func wet(g: Dictionary, x: float, y: float) -> bool:
	var rad: float = g.wide + INNER
	var q: Vector2 = (Vector2(x, y) - g.box.get_center()).abs() - (g.box.size / 2 - Vector2(rad, rad))
	var r := q.length() if q.x > 0 and q.y > 0 else maxf(q.x, q.y)
	return r <= rad and r >= INNER


## Il punto a `s` pixel dall'inizio del giro, a `v` dalla sponda esterna.
static func point(g: Dictionary, s: float, v: float) -> Vector2:
	var rad: float = g.wide + INNER
	var half: Vector2 = g.box.size / 2 - Vector2(rad, rad)
	var c := length_at(g, v)
	s = fposmod(s if g.cw else -s, c)
	var arc := (rad - v) * PI / 2
	var dir := Vector2(1, 0)
	var corners := [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]
	for k in 4:
		var out := Vector2(dir.y, -dir.x)
		var from: Vector2 = g.box.get_center() + corners[k - 1] * half + out * (rad - v)
		var run: float = half.x * 2 if k % 2 == 0 else half.y * 2
		if s < run:
			return from + dir * s
		s -= run
		if s < arc:
			return g.box.get_center() + corners[k] * half + out.rotated(s / (rad - v)) * (rad - v)
		s -= arc
		dir = dir.rotated(PI / 2).round()
	return g.box.get_center()


## I due nodi di un gorgo: fondo e superficie sotto le increspature, filoni e schiuma sopra.
static func build(c: CanvasItem, ground: CanvasItem, g: Dictionary) -> Dictionary:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var rad: float = g.wide + INNER
	var out := {"loop": g, "nodes": [], "mats": [], "lanes": _lanes(g)}
	for k in 2:
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("top", k == 1)
		m.set_shader_parameter("mid", g.box.get_center())
		m.set_shader_parameter("straight", g.box.size / 2 - Vector2(rad, rad))
		m.set_shader_parameter("rad", rad)
		m.set_shader_parameter("wide", g.wide)
		m.set_shader_parameter("cw", g.cw)
		m.set_shader_parameter("lanes", out.lanes.size())
		var n := Node2D.new()
		n.material = m
		n.show_behind_parent = k == 1
		var box: Rect2 = g.box.grow(3)
		n.draw.connect(func(): n.draw_rect(box, Color.WHITE))
		(ground if k == 1 else c).add_child(n)
		out.nodes.append(n)
		out.mats.append(m)
	return out


## Per filone: di traverso, passo (un numero intero di scie per giro), velocità, sfasamento.
static func _lanes(g: Dictionary) -> Array:
	var count := clampi(int(g.wide / 5), 1, LANES)
	var out := []
	for l in count:
		var v: float = (l + 0.5) * g.wide / count
		var sd := RoomEnv.h01(g.box.position.x * 0.013 + l * 3.7)
		var c := length_at(g, v)
		out.append([v, c / roundf(c / (26.0 + sd * 18)), g.strength / 60.0 * (0.55 + 0.75 * sin(PI * v / g.wide)), sd * 60])
	return out


static func flow(d: Dictionary, tick: int) -> void:
	var g: Dictionary = d.loop
	var t := float(tick)
	var sp: float = g.strength / 60.0
	var c := length_at(g, g.wide / 2)
	var at := PackedVector4Array()
	var wob := PackedVector2Array()
	at.resize(LANES)
	wob.resize(LANES)
	for l in d.lanes.size():
		var q: Array = d.lanes[l]
		var own := length_at(g, q[0])
		var freq := roundf(0.25 * own / TAU) * TAU / own
		at[l] = Vector4(q[0], q[1], fposmod(t * q[2] + q[3], own), l * 7.0)
		wob[l] = Vector2(fposmod(l - t * q[2] * freq, TAU), freq)
	d.mats[0].set_shader_parameter("run", fposmod(t * sp, c))
	d.mats[1].set_shader_parameter("lane", at)
	d.mats[1].set_shader_parameter("wob", wob)
	d.mats[1].set_shader_parameter("foam", Vector3(fposmod(t * sp * 0.4, c), fposmod(t * 0.05, TAU), 0))


## Foglie portate in giro, in curva come l'acqua.
static func draw_leaves(c: CanvasItem, g: Dictionary, tick: int) -> void:
	for k in 5:
		var sd := RoomEnv.h01(40.0 + k * 5.3)
		var v: float = 3 + sd * (g.wide - 6) + roundi(sin(tick * 0.03 + k * 2.0) * 1.5)
		var s: float = tick * g.strength / 60.0 * (0.6 + 0.6 * sin(PI * v / g.wide)) / length_at(g, v)
		var p := point(g, (s + k * 0.2 + sd * 0.1) * length_at(g, v), v).round()
		var leaf := Color("#4a5a2a") if k % 2 == 0 else Color("#5a4024")
		c.draw_rect(Rect2(p.x, p.y, 2, 1), leaf)
		if int(tick / 20.0 + k) % 2 == 0:
			c.draw_rect(Rect2(p.x + 1, p.y - 1, 1, 1), leaf.lightened(0.25))
