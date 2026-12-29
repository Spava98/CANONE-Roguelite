class_name NavataEnv
## Pelle della Navata Allagata per RoomEnv (docs/plan/navata-art.md §4–5, §11): piastrelle consumate, tappeto e lapidi, oggetti
## di scena al posto dei pilastri, acqua animata e luci delle vetrate. Porte e composizione della stanza sono in room_env.gd.
## Arte da art/aseprite/navata_env.lua (godot/assets/env/).

const INK := RoomEnv.INK
const WARM := Color(1, 0.8, 0.45)


static func covers(_w: World) -> bool:
	return true


static func active(w: World) -> bool:
	return w != null and not w.biome.is_empty() and w.biome.id == "navata" and RoomEnv.active(w)


static func load_kit() -> Dictionary:
	var dir := RoomEnv.DIR
	return {
		"tiles": load(dir + "navata_tiles.png"), "walls": load(dir + "navata_walls.png"), "props": load(dir + "navata_props.png"),
		"info": JSON.parse_string(FileAccess.get_file_as_string(dir + "navata_env.json")),
		# Stanze dedicate dei boss (art/aseprite/navata_boss_rooms.lua): un fondale intero per template, più i loro oggetti.
		"rooms": JSON.parse_string(FileAccess.get_file_as_string(dir + "boss_rooms.json")), "boss_props": load(dir + "boss_props.png"),
		"frame": Color("#0b0e1c"), "void": Color("#0d1122"),
		"jamb": [Color("#8a90a8"), Color("#5a6078"), Color("#33384e")], "gate": [Color("#4a4e60"), Color("#7a7e92")],
		"bricks": [Color("#4e4860"), Color("#5c566c"), Color("#433e52"), Color("#6a6478")], "mortar": Color("#1e1c28"),
		"rubble": [Color("#5a5468"), Color("#45404f"), Color("#7a7488")], "reed_gate": false,
		# Porta a chiave: tre assi, fessura, fascia e borchie.
		"lock": [Color("#7a4a2a"), Color("#6a3e24"), Color("#865432"), Color("#2e1a12"), Color("#c8963c"), Color("#ffe09a")],
	}


static func build_plan(w: World, r: Rng) -> Dictionary:
	var X0: float = w.ax0
	var Y0: float = w.ay0
	var X1: float = w.ax1
	var Y1: float = w.ay1
	var crypt := RoomEnv.parts(w).any(func(pt): return pt.template == "cripta")
	var cells := []
	var y := Y0
	while y < Y1:
		var x := X0
		while x < X1:
			var cx := x + 8
			var cy := y + 8
			var k: int
			if RoomEnv.in_pool(w, cx, cy, 10) or RoomEnv.near_current(w, cx, cy, 6):
				k = RoomEnv.pick(r, "wet") if r.chance(0.7) else RoomEnv.pick(r, "moss")
			elif (y == Y0 or x == X0 or x + 16 >= X1) and r.chance(0.35):
				k = RoomEnv.pick(r, "moss")
			else:
				var roll := r.next()
				if roll < (0.18 if crypt else 0.07):
					k = RoomEnv.pick(r, "cracked")
				elif roll < 0.3:
					k = RoomEnv.pick(r, "worn")
				elif roll < 0.31:
					k = RoomEnv.pick(r, "grate")
				else:
					k = RoomEnv.pick(r, "clean")
			cells.append([x, y, k])
			x += 16
		y += 16
	# Tappeto lungo l'asse centrale di ogni cella (una corsia di 16 px centrata a x 240 della cella).
	# Nelle stanze alte il tappeto della cella sotto continua quello di sopra se anche lei lo vuole.
	var carpet := []
	for pt in RoomEnv.parts(w):
		var t: String = pt.template
		var cx := SimConst.CENTER_X + int(pt.dx) * MapGen.CELL_W
		var c_top: float = Y0 + int(pt.dy) * MapGen.CELL_H
		var c_bot: float = minf(Y1, c_top + MapGen.CELL_H)
		var carpet_from := -1.0
		if t == "navata" or t == "evento" or t == "anticamera":
			carpet_from = c_top
		elif t == "altare":
			carpet_from = c_top + 160.0 - Y0
		if carpet_from < 0:
			continue
		var cy0 := Y0 + 16 * ceilf((carpet_from - Y0) / 16.0)
		var ty := cy0
		while ty < c_bot:
			if not RoomEnv.in_pool(w, cx, ty + 8, 4):
				var part := "carpet_head" if ty == cy0 and int(pt.dy) == 0 else ("carpet_end" if ty + 16 >= Y1 else "carpet")
				carpet.append([cx, ty, RoomEnv.pick(r, part)])
			ty += 16
	# Lapidi (due piastrelle in verticale): poche, più nella cripta.
	var slabs := []
	var ncells := RoomEnv.parts(w).size()
	for i in ((5 if crypt else r.int_below(2)) * ncells):
		var sx := X0 + 16 * (1 + r.int_below(int((X1 - X0) / 16) - 3))
		var sy := Y0 + 16 * (1 + r.int_below(int((Y1 - Y0) / 16) - 3))
		if not RoomEnv.in_pool(w, sx + 8, sy + 16, 12) and absf(fposmod(sx + 8 - SimConst.CENTER_X, MapGen.CELL_W)) > 16:
			slabs.append([sx, sy])
	# Parete alta: 14 pezzi da 32 px; vetrate e nicchie lontane dalle porte.
	var walls := []
	var windows := []
	var candles := []
	var info: Dictionary = RoomEnv.kit.info.wallInfo
	for i in int((X1 - X0) / 32):
		var wx := X0 + i * 32
		# Tutte le porte in alto della stanza, anche quelle murate: niente vetrate sopra l'arco.
		var near_door := RoomEnv.near_door(w, wx)
		var roll := r.next()
		var k: int
		if not near_door and roll < 0.3:
			k = RoomEnv.pick_wall(r, "window")
		elif not near_door and roll < 0.42:
			k = RoomEnv.pick_wall(r, "niche")
		elif roll < 0.5:
			k = RoomEnv.pick_wall(r, "niche_statue")
		elif roll < 0.56:
			k = RoomEnv.pick_wall(r, "pipes")
		elif roll < 0.66:
			k = RoomEnv.pick_wall(r, "drip")
		else:
			k = RoomEnv.pick_wall(r, "plain")
		walls.append([wx, k])
		var inf = info.get(str(k))
		if inf != null and inf.has("glass"):
			windows.append({"x": wx + int(inf.x), "color": Color(inf.glass)})
		elif inf != null and inf.has("candle"):
			candles.append({"x": wx + int(inf.candle), "y": 11})
	return {"cells": cells, "carpet": carpet, "slabs": slabs, "walls": walls, "windows": windows, "candles": candles}


static func draw_floor_extra(c: CanvasItem, w: World, p: Dictionary) -> void:
	var Y1: float = w.ay1
	for cp in p.carpet:
		RoomEnv.tile(c, cp[2], cp[0] - 8, cp[1], minf(16, Y1 - cp[1]))
	for s in p.slabs:
		RoomEnv.tile(c, int(RoomEnv.kit.info.tiles.slab_top[0]), s[0], s[1])
		RoomEnv.tile(c, int(RoomEnv.kit.info.tiles.slab_bottom[0]), s[0], s[1] + 16)
	RoomEnv.draw_pools(c, w)
	# Le correnti (canali) si disegnano tutte nello strato ground, in draw_water: i boss ne aggiungono a metà scontro.


## Il disegno di un pilastro secondo la stanza e il raggio.
static func pillar_prop(w: World, ob: Dictionary, i: int) -> String:
	var t := RoomEnv.template(w)
	var rad: float = ob.r
	match t:
		"boss_organaro": return "organ_tower"
		"boss_acquasantiera": return "marble_column"
		"boss_corale", "boss_sagrestano": return "candelabrum"
	if rad >= 14:
		return "altar"
	if rad >= 11:
		return "pipes"
	var size := "m" if rad >= 8 else "s"
	match t:
		"chiostro", "boss":
			return "column_%s_moss" % size
		"corrente":
			return "column_%s_broken" % size
		"colonnato":
			return "column_%s_%s" % [size, "broken" if i % 4 == 3 else ("moss" if i % 3 == 1 else "full")]
		"canale", "allagata", "diagonale":
			return "statue" if size == "m" else "column_s_moss"
		"risacca":
			return "font"
		"altare":
			return "candelabrum"
		"cripta":
			if rad <= 7:
				return "column_s_broken" if i % 2 else "column_s_full"
			return "candelabrum" if rad < 9 else "column_m_broken"
	return "column_%s_full" % size


static func prop_name(ob: Dictionary) -> String:
	return "pew%d_%d" % [int(ob.lead.w), int(ob.lead.variant)] if ob.prop == "pew" else String(ob.prop)


# ─── Acqua animata (strato ground) ─────────────────────────────────────

static func draw_water(c: CanvasItem, w: World, layer: Node2D) -> void:
	var tick: int = w.tick
	_view = Rect2(-(c as Node2D).position, Vector2(WorldView.VIEW_W, WorldView.VIEW_H)).grow(WorldView.GROUND_MARGIN)
	_sync_currents(layer, c, w)
	for ci in w.currents.size():
		_draw_current(c, w, w.currents[ci], ci, _in_loop(ci))
	for d in _loops:
		if _view.intersects(d.loop.box):
			NavataLoop.draw_leaves(c, d.loop, tick)
	# Increspature vere: passi, scie, schizzi e gocce dal soffitto (view/water_ripples.gd); nei canali la corrente le porta via.
	WaterRipples.draw(layer, w)
	for pi in w.pools.size():
		var pool: Dictionary = w.pools[pi]
		var rx: float = pool.rx
		var ry: float = pool.ry
		# Riflessi: lineette chiare che scorrono piano.
		for g in 3:
			var gy: float = pool.y - ry * 0.4 + g * ry * 0.4
			var span: float = rx * sqrt(maxf(0, 1 - pow((gy - pool.y) / ry, 2))) * 0.8
			if span < 3:
				continue
			var gx: float = pool.x - span + fposmod(tick * 0.15 + g * 13 + pi * 7, span * 2)
			c.draw_rect(Rect2(roundi(gx), roundi(gy), 3, 1), Color(0.75, 0.96, 1, 0.45))



## Rettangolo nel sistema del canale: s lungo la corrente (verso valle), v di traverso; ls × lv pixel.
static func _cur_rect(c: CanvasItem, cu: Dictionary, s: float, v: float, ls: float, lv: float, col: Color) -> void:
	var hor: bool = absf(cu.dx) > 0
	var along: float = cu.w if hor else cu.h
	if s < 0 or s + ls > along:
		return
	var down: bool = (cu.dx + cu.dy) > 0
	var u: float = s if down else along - s - ls
	var r: Rect2
	if hor:
		r = Rect2(roundi(cu.x + u), roundi(cu.y + v), ls, lv)
	else:
		r = Rect2(roundi(cu.x + v), roundi(cu.y + u), lv, ls)
	if _fade == Vector4.ZERO:
		c.draw_rect(r, col)
		return
	# Nelle zone di sfumatura il rettangolo si spezza a strisce di 2 px, ognuna con la sua trasparenza.
	for rx in _fade_cuts(r.position.x, r.end.x, _fbox.position.x + _fade.x, _fbox.end.x - _fade.y):
		for ry in _fade_cuts(r.position.y, r.end.y, _fbox.position.y + _fade.z, _fbox.end.y - _fade.w):
			var k := _fade_at((rx.x + rx.y) * 0.5, (ry.x + ry.y) * 0.5)
			if k > 0.02:
				c.draw_rect(Rect2(rx.x, ry.x, rx.y - rx.x, ry.y - ry.x), Color(col, col.a * k))


## Sfumatura del canale corrente: rettangolo a schermo e lunghezza della sfumatura per lato (sx, dx, su, giù; 0 = netto).
static var _fbox := Rect2()
## La parte di stanza inquadrata (con un margine): l'acqua fuori non si disegna.
static var _view := Rect2()
static var _fade := Vector4.ZERO


## Divide [a0, a1) in pezzi: a strisce di 2 px dentro le zone sfumate (prima di lo, dopo hi), un pezzo solo in mezzo.
static func _fade_cuts(a0: float, a1: float, lo: float, hi: float) -> Array:
	var out := []
	var p := a0
	while p < a1:
		var q: float
		if p < lo:
			q = minf(minf(p + 2, lo), a1)
		elif p < hi:
			q = minf(hi, a1)
		else:
			q = minf(p + 2, a1)
		out.append(Vector2(p, q))
		p = q
	return out


static func _fade_at(x: float, y: float) -> float:
	var k := 1.0
	if _fade.x > 0:
		k *= smoothstep(0.0, _fade.x, x - _fbox.position.x)
	if _fade.y > 0:
		k *= smoothstep(0.0, _fade.y, _fbox.end.x - x)
	if _fade.z > 0:
		k *= smoothstep(0.0, _fade.z, y - _fbox.position.y)
	if _fade.w > 0:
		k *= smoothstep(0.0, _fade.w, _fbox.end.y - y)
	return k


## Zone di sfumatura di un canale, per _cur_rect e per lo shader della superficie.
static func _set_fade(w: World, cu: Dictionary) -> void:
	var hor: bool = absf(cu.dx) > 0
	var along: float = cu.w if hor else cu.h
	var across: float = cu.h if hor else cu.w
	# Dove il canale finisce in mezzo alla stanza (non contro un muro) l'acqua sfuma invece di tagliarsi di netto.
	# Nella navata allagata non ci sono sponde: sfumano anche i lati, la corrente si perde nell'acqua ferma.
	var flood: bool = w.flooded
	_fbox = Rect2(cu.x, cu.y, cu.w, cu.h)
	var fl := minf(22.0, along * 0.35)
	var fa := minf(22.0, across * 0.35) if flood else 0.0
	var fdx := fl if hor else fa
	var fdy := fa if hor else fl
	_fade = Vector4(
		0.0 if cu.x <= w.ax0 + 2 else fdx, 0.0 if cu.x + cu.w >= w.ax1 - 2 else fdx,
		0.0 if cu.y <= w.ay0 + 2 else fdy, 0.0 if cu.y + cu.h >= w.ay1 - 2 else fdy)


## Sponde e fondo del canale: fermi, si disegnano una volta sola per stanza (nodo a parte, vedi _sync_currents).
static func _draw_current_bed(c: CanvasItem, w: World, cu: Dictionary, ci: int) -> void:
	_set_fade(w, cu)
	var hor: bool = absf(cu.dx) > 0
	var along: float = cu.w if hor else cu.h
	var across: float = cu.h if hor else cu.w
	var sdn: float = ci * 7.31 + cu.x * 0.013 + cu.y * 0.029
	var flood: bool = w.flooded
	# Sponde: ombra sotto il labbro, labbro di pietra bagnata spezzato ogni 4 px, acqua che lo lambisce.
	var seg := 4
	var s := 0
	while s < along:
		var ls := mini(seg, int(along) - s)
		if flood:
			_cur_rect(c, cu, s, 0, ls, across, Color("#1f5a74"))
			s += seg
			continue
		var j0 := 1 if RoomEnv.h01(sdn + s * 0.37) > 0.6 else 0
		var j1 := 1 if RoomEnv.h01(sdn + s * 0.53 + 9.1) > 0.6 else 0
		_cur_rect(c, cu, s, -1 - j0, ls, 2 + j0, Color("#0a1a26"))
		_cur_rect(c, cu, s, across - 1, ls, 2 + j1, Color("#0a1a26"))
		_cur_rect(c, cu, s, 1 - j0, ls, across - 2 + j0 + j1, Color("#1f5a74"))
		_cur_rect(c, cu, s, -j0, ls, 1, Color(0.25, 0.62, 0.75, 0.9))
		_cur_rect(c, cu, s, across - 1 + j1, ls, 1, Color(0.18, 0.48, 0.6, 0.9))
		s += seg
	# Fondo: più profondo al centro (due fasce più scure).
	if across >= 8:
		_cur_rect(c, cu, 0, 3, along, across - 6, Color("#164659"))
	if across >= 14:
		_cur_rect(c, cu, 0, 6, along, across - 12, Color("#0f2a3a"))
	_fade = Vector4.ZERO


## Superficie dei canali: chiazze di luce allungate che scivolano a valle (celle 3×1), fasce scure tra un'onda e l'altra.
const FLOW_SHADER := """
shader_type canvas_item;
uniform vec4 box;      // x, y, larghezza, altezza del canale
uniform vec4 fade;     // sfumatura per lato: sx, dx, su, giù (0 = netto)
uniform bool hor;
uniform bool down;
uniform float sp;
uniform float sdn;
uniform float t;
varying vec2 pos;
void vertex() {
	pos = VERTEX;
}
void fragment() {
	vec2 q = floor(pos) - round(box.xy);
	float along = hor ? box.z : box.w;
	float across = hor ? box.w : box.z;
	float u = hor ? q.x : q.y;
	float v = hor ? q.y : q.x;
	float su = floor((down ? u : along - 1.0 - u) / 3.0) * 3.0;
	if (v < 2.0 || v >= across - 2.0 || su < 0.0 || su + 3.0 > along) {
		discard;
	}
	float x = su - t * sp;
	float val = 0.6 * sin(x * 0.13 + 1.2 * sin(v * 0.35 + x * 0.03 + sdn)) + 0.4 * sin(x * 0.05 - v * 0.21 + sdn * 2.0);
	if (val > 0.74) COLOR = vec4(0.62, 0.9, 0.98, val > 0.9 ? 0.32 : 0.13);
	else if (val < -0.8) COLOR = vec4(0.01, 0.06, 0.12, 0.22);
	else discard;
	vec2 m = floor(q * 0.5) * 2.0 + 1.0;
	float k = 1.0;
	if (fade.x > 0.0) k *= smoothstep(0.0, fade.x, m.x);
	if (fade.y > 0.0) k *= smoothstep(0.0, fade.y, box.z - m.x);
	if (fade.z > 0.0) k *= smoothstep(0.0, fade.z, m.y);
	if (fade.w > 0.0) k *= smoothstep(0.0, fade.w, box.w - m.y);
	COLOR.a *= k;
}
"""

## Filoni e schiuma delle sponde. Prima erano rettangolini disegnati uno per uno: nei canali grandi (stanza «diagonale») quasi
## tremila a fotogramma, 6 ms.
const MAX_LANES := 96
const LANE_SHADER := """
shader_type canvas_item;
uniform vec4 box;
uniform vec4 fade;
uniform bool hor;
uniform bool down;
uniform int lanes;
uniform vec4 lane[96];   // di traverso, passo, prima scia, angolo per la lunghezza
uniform vec2 wob[96];    // angolo dell'ondeggiare
uniform vec2 foam;
varying vec2 pos;
void vertex() {
	pos = VERTEX;
}
float shade(vec2 m) {
	float k = 1.0;
	if (fade.x > 0.0) k *= smoothstep(0.0, fade.x, m.x);
	if (fade.y > 0.0) k *= smoothstep(0.0, fade.y, box.z - m.x);
	if (fade.z > 0.0) k *= smoothstep(0.0, fade.z, m.y);
	if (fade.w > 0.0) k *= smoothstep(0.0, fade.w, box.w - m.y);
	return k;
}
void fragment() {
	vec2 px = floor(pos);
	float along = hor ? box.z : box.w;
	float across = hor ? box.w : box.z;
	float o = hor ? box.x : box.y;       // origine lungo la corrente
	float ov = hor ? box.y : box.x;      // origine di traverso
	float p = hor ? px.x : px.y;
	float v = hor ? px.y : px.x;
	vec4 col = vec4(0.0);
	// Scie: la testa corre a valle, la coda sfuma.
	int mid = int(floor((v - ov) / across * float(lanes)));
	for (int l = max(mid - 1, 0); l <= min(mid + 1, lanes - 1); l++) {
		vec4 q = lane[l];
		float s = down ? p - o : o + along - 1.0 - p;
		float first = floor((s - q.z) / q.y);
		for (int j = 0; j < 2; j++) {
			float a = q.z + (first + float(j)) * q.y;
			float k = down ? floor(o + a + 0.5) - p : p - floor(o + along - a - 0.5);
			float ps = a - k;
			if (k < 0.0 || k > 9.0 || ps < 0.0 || ps + 1.0 > along) continue;
			float len = 5.0 + floor(fract(sin(q.w + a * 1.29898) * 43758.5453) * 6.0);
			if (k >= len) continue;
			float w = sin(ps * 0.25 + wob[l].x) * 0.6;
			if (floor(ov + q.x + sign(w) * floor(abs(w) + 0.5) + 0.5) != v) continue;
			col = vec4(0.8, 0.97, 1.0, 0.65 * (1.0 - k / len));
		}
	}
	// Schiuma lungo le sponde: puntini lenti che si accendono a tratti.
	float r = v - floor(ov + 0.5);
	float side = r == 1.0 ? 0.0 : 1.0;
	if (r == 1.0 || r == floor(across + 0.5) - 2.0) {
		float s = down ? p - floor(o + 0.5) : floor(o + along + 0.5) - 1.0 - p;
		float fs = floor(s / 2.0) * 2.0;
		float fv = sin(fs * 0.55 + side * 2.0 + foam.x) + sin(fs * 0.21 + side + foam.y);
		if (fs >= 0.0 && fs + 2.0 <= along) {
			if (fv > 1.05) col = vec4(0.85, 0.97, 1.0, 0.55);
			else if (fv > 0.75 && s == fs) col = vec4(0.85, 0.97, 1.0, 0.3);
		}
	}
	float k = shade(px + 0.5 - box.xy);
	if (col.a <= 0.0 || k <= 0.02) discard;
	COLOR = vec4(col.rgb, col.a * k);
}
"""

static var _flow_shader: Shader
static var _lane_shader: Shader
static var _cur_nodes: Array = []   # per canale: [fondo, superficie, filoni, i due materiali, _lanes, canale, indice]
static var _cur_key := ""
static var _loops: Array = []       # i gorghi: canali che si toccano agli angoli, disegnati come un fiume solo (NavataLoop)


## Tiene i nodi dei canali allineati a w.currents: i boss ne aggiungono a metà scontro.
static func _sync_currents(c: CanvasItem, ground: CanvasItem, w: World) -> void:
	var key := "%s:%s:%d:%d:%s:%d" % [w.seed_text, w.node.id, w.layout_version, w.currents.hash(), w.flooded, c.get_instance_id()]
	if key != _cur_key:
		clear_water()
		_cur_key = key
		if _flow_shader == null:
			_flow_shader = Shader.new()
			_flow_shader.code = FLOW_SHADER
			_lane_shader = Shader.new()
			_lane_shader.code = LANE_SHADER
		for g in ([] if w.flooded else NavataLoop.find(w)):
			_loops.append(NavataLoop.build(c, ground, g))
		for ci in w.currents.size():
			if _in_loop(ci):
				continue
			var cu: Dictionary = w.currents[ci]
			var bed := Node2D.new()
			bed.draw.connect(func(): _draw_current_bed(bed, w, cu, ci))
			c.add_child(bed)
			_set_fade(w, cu)
			var m := ShaderMaterial.new()
			m.shader = _flow_shader
			m.set_shader_parameter("box", Vector4(cu.x, cu.y, cu.w, cu.h))
			m.set_shader_parameter("fade", _fade)
			m.set_shader_parameter("hor", absf(cu.dx) > 0)
			m.set_shader_parameter("down", cu.dx + cu.dy > 0)
			m.set_shader_parameter("sp", cu.strength / 60.0)
			m.set_shader_parameter("sdn", ci * 7.31 + cu.x * 0.013 + cu.y * 0.029)
			_fade = Vector4.ZERO
			var top := Node2D.new()
			top.material = m
			var box := Rect2(cu.x, cu.y, cu.w, cu.h).grow(1)
			top.draw.connect(func(): top.draw_rect(box, Color.WHITE))
			c.add_child(top)
			# I filoni stanno sopra le increspature e sotto ciò che è disegnato a terra (rintocchi, buche, porte).
			var lm := ShaderMaterial.new()
			lm.shader = _lane_shader
			for k in ["box", "fade", "hor", "down"]:
				lm.set_shader_parameter(k, m.get_shader_parameter(k))
			var lanes := _lanes(cu, ci)
			lm.set_shader_parameter("lanes", lanes.size())
			var over := Node2D.new()
			over.material = lm
			over.show_behind_parent = true
			over.draw.connect(func(): over.draw_rect(box, Color.WHITE))
			ground.add_child(over)
			_cur_nodes.append([bed, top, over, m, lm, lanes, cu, ci])
	for n in _cur_nodes:
		n[3].set_shader_parameter("t", float(w.tick))
		_flow_lanes(n[4], n[5], n[6], n[7], w.tick)
	for d in _loops:
		NavataLoop.flow(d, w.tick)


static func _in_loop(ci: int) -> bool:
	return _loops.any(func(d): return ci >= d.loop.first and ci < d.loop.first + 4)


## I filoni di un canale, più veloci al centro che ai bordi: [posizione di traverso, distanza fra una scia e l'altra, velocità, sfasamento].
static func _lanes(cu: Dictionary, ci: int) -> Array:
	var across: float = cu.h if absf(cu.dx) > 0 else cu.w
	var sdn: float = ci * 7.31 + cu.x * 0.013 + cu.y * 0.029
	var count := clampi(int(across / 5), 1, MAX_LANES)
	var out := []
	for l in count:
		var lv := (l + 0.5) * across / count
		var sd := RoomEnv.h01(sdn + l * 3.7)
		out.append([lv, 26.0 + sd * 18, cu.strength / 60.0 * (0.55 + 0.75 * sin(PI * lv / across)), sd * 60])
	return out


## Dove sono le scie in questo tick. Gli angoli arrivano allo shader già ridotti a un giro: coi float a 32 bit, dopo minuti
## di partita, il moto andrebbe a scatti.
static func _flow_lanes(m: ShaderMaterial, lanes: Array, cu: Dictionary, ci: int, tick: int) -> void:
	var t := float(tick)
	var at := PackedVector4Array()
	var wob := PackedVector2Array()
	at.resize(MAX_LANES)
	wob.resize(MAX_LANES)
	for l in lanes.size():
		var q: Array = lanes[l]
		var run: float = t * q[2] + q[3]
		at[l] = Vector4(q[0], q[1], fposmod(run, q[1]) - q[1], fposmod((floorf(run / q[1]) + l) * 12.9898, TAU))
		wob[l] = Vector2(fposmod(l - t * q[2] * 0.25, TAU), 0)
	m.set_shader_parameter("lane", at)
	m.set_shader_parameter("wob", wob)
	var back: float = t * cu.strength / 60.0 * 0.4
	var sdn: float = ci * 7.31 + cu.x * 0.013 + cu.y * 0.029
	m.set_shader_parameter("foam", Vector2(fposmod(sdn - back * 0.55, TAU), fposmod(-back * 0.21 - t * 0.05, TAU)))


## Toglie l'acqua della Navata (altri biomi, partita nuova).
static func clear_water() -> void:
	for n in _cur_nodes:
		for k in 3:
			if is_instance_valid(n[k]):
				n[k].queue_free()
	for d in _loops:
		for n in d.nodes:
			if is_instance_valid(n):
				n.queue_free()
	_loops = []
	_cur_nodes = []
	_cur_key = ""
	WaterRipples.clear()


## Schiuma attorno a ciò che sbarra il canale e foglie portate via, ridisegnate a ogni tick solo dove è inquadrato. Filoni e schiuma delle sponde sono in LANE_SHADER;
## le increspature dei passi le aggiunge WaterRipples (e la corrente le trascina).
static func _draw_current(c: CanvasItem, w: World, cu: Dictionary, ci: int, looped := false) -> void:
	if not _view.intersects(Rect2(cu.x, cu.y, cu.w, cu.h).grow(4)):
		return
	_set_fade(w, cu)
	var t: float = w.tick
	var hor: bool = absf(cu.dx) > 0
	var along: float = cu.w if hor else cu.h
	var across: float = cu.h if hor else cu.w
	var sp: float = cu.strength / 60.0
	var sdn: float = ci * 7.31 + cu.x * 0.013 + cu.y * 0.029
	# Ciò che sbarra il canale (colonne, statue): schiuma a monte, scia a V a valle.
	for ob in w.obstacles:
		var r: float = ob.get("r", 0.0)
		if r <= 0:
			continue
		var ox: float = ob.x
		var oy: float = ob.y
		if ox + r < cu.x or ox - r > cu.x + cu.w or oy + r < cu.y or oy - r > cu.y + cu.h:
			continue
		var os: float = (ox - cu.x) if hor else (oy - cu.y)
		if not ((cu.dx + cu.dy) > 0):
			os = along - os
		var ov: float = (oy - cu.y) if hor else (ox - cu.x)
		for k in 9:
			var ang := PI * 0.5 + k * PI / 8.0
			if fposmod(k + t * 0.25, 3.0) < 1.0:
				continue
			_cur_rect(c, cu, os + cos(ang) * (r + 1), ov + sin(ang) * (r + 1), 1, 1, Color(0.88, 0.98, 1, 0.7))
		for k in 8:
			var d := fposmod(k * 4.0 + t * sp, 32.0)
			var spread := r * 0.7 + d * 0.35
			var al := 0.5 * (1.0 - d / 32.0)
			for sgn in [-1, 1]:
				var wv: float = ov + sgn * spread
				if wv > 1 and wv < across - 2:
					_cur_rect(c, cu, os + r + d, wv, 2, 1, Color(0.8, 0.96, 1, al))
	# In un gorgo le foglie fanno tutto il giro: le disegna NavataLoop.
	if looped:
		_fade = Vector4.ZERO
		return
	# Foglie e frammenti portati via: due o tre per canale, scuri, che girano piano.
	var n := 2 + int(along / 120)
	for k in n:
		var sd := RoomEnv.h01(sdn + 40.0 + k * 5.3)
		var lv := 3 + sd * (across - 6)
		var ps := fposmod(t * sp * (0.6 + 0.6 * sin(PI * lv / across)) + sd * along * 3, along + 20) - 10
		var dv := roundi(sin(t * 0.03 + k * 2.0) * 1.5)
		var leaf := Color("#4a5a2a") if k % 2 == 0 else Color("#5a4024")
		_cur_rect(c, cu, ps, lv + dv, 2, 1, leaf)
		if int(t / 20 + k) % 2 == 0:
			_cur_rect(c, cu, ps + 1, lv + dv - 1, 1, 1, leaf.lightened(0.25))
	_fade = Vector4.ZERO


# ─── Luci (strato props_add, additivo) ─────────────────────────────────

static func draw_lights(v, c: CanvasItem, w: World) -> void:
	var p := RoomEnv.plan(w)
	var tick: int = w.tick
	# Lame di luce colorata dalle vetrate, verso il basso a destra, con pulviscolo.
	for win in p.windows:
		var wx: float = win.x
		var col: Color = win.color
		var top := Color(col, 0.16)
		var bot := Color(col, 0.0)
		var pts := PackedVector2Array([Vector2(wx - 3, 20), Vector2(wx + 3, 20), Vector2(wx + 46, 150), Vector2(wx + 26, 150)])
		c.draw_polygon(pts, PackedColorArray([top, top, bot, bot]))
		for m in 4:
			var t := fposmod(tick * 0.004 + m * 0.27 + wx * 0.01, 1.0)
			var mx := wx + t * 34 + sin(tick * 0.02 + m) * 3
			c.draw_rect(Rect2(roundi(mx), roundi(22 + t * 120), 1, 1), Color(col, 0.5 * (1 - t)))
	# Ceri nelle nicchie.
	for cd in p.candles:
		var fl := 0.85 + 0.15 * sin(tick * 0.5 + cd.x)
		v._glow(c, v._glow16, cd.x - 8, cd.y - 8, Color(WARM, 0.6 * fl))
	# Candelabri e altare accesi.
	for i in w.obstacles.size():
		var ob: Dictionary = w.obstacles[i]
		if ob.has("prop") or ob.has("organ") or ob.has("chime") or ob.has("npc"):
			continue
		var name := pillar_prop(w, ob, i)
		if name == "candelabrum" or name == "altar":
			var fl := 0.85 + 0.15 * sin(tick * 0.45 + ob.x)
			v._glow(c, v._glow40, ob.x - 20, ob.y - (34 if name == "altar" else 30) - 20, Color(WARM, 0.45 * fl))
