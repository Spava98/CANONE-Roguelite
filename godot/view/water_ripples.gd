class_name WaterRipples
## Acqua viva, la stessa ovunque: Navata e vasche del Sagrato. Ogni pozza (e la navata allagata) ha una piccola griglia di altezze con l'equazione delle
## onde smorzata. Chi ci cammina dentro la spinge giù ai piedi e lascia una scia, chi ci entra di corsa o scatta
## alza schizzi che ricadono e increspano a loro volta, dal soffitto cade ogni tanto una goccia.
## Le celle sono 2×1 px: l'acqua è vista di sbieco, quindi gli anelli escono ellissi schiacciate come le pozze.
## Solo vista: legge posizioni da World e non tocca la sim né i suoi stream casuali (Rng proprio della vista).
## Chiamato da NavataEnv.draw_water e, nel Sagrato, da WorldView._draw_ground; `splash()` è pubblico per i boss (tuffi, schianti in acqua).

const CW := 2              # cella: larghezza in pixel
const CH := 1              # cella: altezza in pixel
const CW_FLOOD := 4        # navata allagata: griglia grande, più grossolana
const CH_FLOOD := 2
const DAMP := 0.972        # smorzamento per passo
const STEP_EVERY := 2      # un passo dell'onda ogni 2 tick: le onde corrono a ~60 px/s in orizzontale
const HI := Color(0.8, 0.97, 1.0, 0.7)
const HI_SOFT := Color(0.6, 0.88, 0.98, 0.3)
const LO := Color(0.01, 0.05, 0.12, 0.32)
const DROP := Color(0.82, 0.97, 1.0, 0.9)
const FOAM := Color(0.85, 0.97, 1.0, 0.55)

const VIEW_MARGIN := 24.0  # fuori dallo schermo di più di così l'acqua sta ferma
const JUMP := 24.0         # px in un tick: oltre non è un passo ma uno spostamento di colpo (stazioni del Sagrato), niente tonfo
const CALM := 0.03         # sotto questa altezza l'onda non si vede (la soglia del disegno è 0.2)

static var _fields: Array = []   # {x0, y0, sw, sh, cw, ch, mask, a, b, win, on, tex}; win: le celle mosse
static var _view := Rect2()
static var _nodes: Array = []
static var _nodes_key := ""
static var _top_tick := 0
static var _shader: Shader
static var _steps := 0
static var _key := ""
static var _tick := -1
static var _was_in := {}         # instance id → era in acqua al tick prima
static var _last := {}           # instance id → posizione al tick prima (la vista misura da sé il passo)
static var _wading: Array = []   # chi è in acqua adesso: [x, y piedi, raggio] per la schiuma attorno alle gambe
static var _drops: Array = []    # schizzi in volo {x, y, z, vx, vy, vz}
static var _rng := RandomNumberGenerator.new()


static func _room_key(w: World) -> String:
	var nid = w.node.get("id") if w.node != null else -1
	return "%s:%s:%d:%d:%d:%s" % [w.seed_text, nid, w.layout_version, w.pools.size(), w.currents.size(), w.flooded]


static func _setup(w: World) -> void:
	_fields = []
	_was_in = {}
	_last = {}
	_wading = []
	_drops = []
	_rng.seed = hash(_key)
	if SagratoView.active(w):
		# Vasche del Sagrato: ottagoni (rettangoli con gli angoli smussati) e lo specchio dell'Eco.
		for p in GameData.HUB_GD.POOLS:
			_fields.append(_make(p[0], p[1], p[2], p[3], CW, CH, null, p[4]))
		var e: Array = GameData.HUB_GD.ECO_POOL
		_fields.append(_make(e[0] - e[2], e[1] - e[3], e[0] + e[2], e[1] + e[3], CW, CH, {"x": e[0], "y": e[1], "rx": e[2], "ry": e[3]}))
	elif w.flooded:
		_fields.append(_make(w.ax0, w.ay0, w.ax1, w.ay1, CW_FLOOD, CH_FLOOD, null))
	else:
		for pool in w.pools:
			var cut: float = pool.get("cut", 0.0)
			_fields.append(_make(pool.x - pool.rx, pool.y - pool.ry, pool.x + pool.rx, pool.y + pool.ry, CW, CH, null if cut > 0 else pool, cut))
	# Canali: rettangoli pieni la cui acqua scorre; flow porta le onde a valle (vedi _advect).
	var loops := [] if w.flooded or SagratoView.active(w) else NavataLoop.find(w)
	for ci in w.currents.size():
		var cu: Dictionary = w.currents[ci]
		var f := _make(cu.x + 1, cu.y + 1, cu.x + cu.w - 1, cu.y + cu.h - 1, CW, CH, null)
		f["flow"] = Vector2(cu.dx, cu.dy)
		f["speed"] = float(cu.strength) / 60.0
		f["acc"] = 0.0
		for g in loops:
			if ci >= g.first and ci < g.first + 4:
				_round(f, g)
		_fields.push_front(f)


## Nei gorghi l'acqua finisce sulla curva della sponda, non nello spigolo del rettangolo.
static func _round(f: Dictionary, g: Dictionary) -> void:
	for y in f.ch:
		for x in f.cw:
			if not NavataLoop.wet(g, f.x0 + (x + 0.5) * f.sw, f.y0 + (y + 0.5) * f.sh):
				f.mask[y * f.cw + x] = 0


static func _make(x0: float, y0: float, x1: float, y1: float, sw: int, sh: int, pool, cut := 0.0) -> Dictionary:
	var cw := int(ceil((x1 - x0) / sw)) + 2
	var ch := int(ceil((y1 - y0) / sh)) + 2
	var mask := PackedByteArray()
	mask.resize(cw * ch)
	for y in range(1, ch - 1):
		for x in range(1, cw - 1):
			var px := x0 + (x - 0.5) * sw
			var py := y0 + (y - 0.5) * sh
			var inside := true
			if pool != null:
				var nx: float = (px - pool.x) / pool.rx
				var ny: float = (py - pool.y) / pool.ry
				inside = nx * nx + ny * ny <= 0.92
			elif cut > 0:
				var dx := minf(px - x0, x1 - px)
				var dy := minf(py - y0, y1 - py)
				inside = dx > 1 and dy > 1 and dx + dy > cut + 2
			mask[y * cw + x] = 1 if inside else 0
	var a := PackedFloat32Array()
	a.resize(cw * ch)
	var b := PackedFloat32Array()
	b.resize(cw * ch)
	return {"x0": x0 - sw, "y0": y0 - sh, "sw": sw, "sh": sh, "cw": cw, "ch": ch, "mask": mask, "a": a, "b": b, "win": Rect2i(), "on": true, "tex": null}


## Il campo che contiene il punto, o null.
static func _field_at(x: float, y: float) -> Variant:
	for f in _fields:
		var cx: int = int((x - f.x0) / f.sw)
		var cy: int = int((y - f.y0) / f.sh)
		if cx > 0 and cy > 0 and cx < f.cw - 1 and cy < f.ch - 1 and f.mask[cy * f.cw + cx] == 1:
			return f
	return null


## Spinge l'acqua giù (amt > 0) in un'ellisse larga r pixel (alta r/2) attorno a (x, y).
static func _push(f: Dictionary, x: float, y: float, amt: float, r: float) -> void:
	var rx := maxf(1.0, r / f.sw)
	var ry := maxf(1.0, r * 0.5 / f.sh)
	var cx: float = (x - f.x0) / f.sw
	var cy: float = (y - f.y0) / f.sh
	if not f.on:
		return
	var hit := Rect2i(int(cx - rx), int(cy - ry), int(cx + rx) - int(cx - rx) + 1, int(cy + ry) - int(cy - ry) + 1)
	hit = hit.intersection(Rect2i(1, 1, f.cw - 2, f.ch - 2))
	if not hit.has_area():
		return
	f.win = hit if not f.win.has_area() else f.win.merge(hit)
	var a: PackedFloat32Array = f.a
	for yy in range(int(cy - ry), int(cy + ry) + 1):
		for xx in range(int(cx - rx), int(cx + rx) + 1):
			if xx < 1 or yy < 1 or xx >= f.cw - 1 or yy >= f.ch - 1:
				continue
			var i: int = yy * f.cw + xx
			if f.mask[i] == 0:
				continue
			var d := Vector2((xx + 0.5 - cx) / rx, (yy + 0.5 - cy) / ry).length()
			if d < 1:
				a[i] -= amt * (1 - d * d)
	f.a = a


## Per i boss e gli effetti: un tonfo in acqua in (x, y). power ~1 passo, ~3 caduta, ~6 tuffo di un boss.
static func splash(w: World, x: float, y: float, power: float) -> void:
	if _key != _room_key(w):
		return
	var f = _field_at(x, y)
	if f == null:
		return
	_push(f, x, y, power * 1.4, 3 + power * 1.5)
	_spray(x, y, int(3 + power * 2), 0.5 + power * 0.18)


static func _spray(x: float, y: float, n: int, force: float) -> void:
	for k in n:
		var ang := _rng.randf() * TAU
		var sp := force * (0.4 + _rng.randf() * 0.8)
		_drops.append({"x": x, "y": y, "z": 1.0, "vx": cos(ang) * sp, "vy": sin(ang) * sp * 0.5, "vz": 1.1 + _rng.randf() * force * 1.4})


## Un passo dell'onda, solo sulle celle mosse e inquadrate: ogni passo l'onda può allargarsi di una cella.
static func _step(f: Dictionary) -> void:
	if not f.win.has_area():
		return
	f.win = f.win.grow(1).intersection(Rect2i(1, 1, f.cw - 2, f.ch - 2))
	var win: Rect2i = f.win.intersection(_cells_in_view(f))
	var a: PackedFloat32Array = f.a
	var b: PackedFloat32Array = f.b
	var mask: PackedByteArray = f.mask
	var cw: int = f.cw
	var xs := range(win.position.x, win.end.x)
	for y in range(win.position.y, win.end.y):
		var row := y * cw
		for x in xs:
			var i: int = row + x
			if mask[i]:
				b[i] = ((a[i - 1] + a[i + 1] + a[i - cw] + a[i + cw]) * 0.5 - b[i]) * DAMP
	f.a = b
	f.b = a
	if _steps % 8 == 0:
		f.win = _trim(f)


static func _cells_in_view(f: Dictionary) -> Rect2i:
	var p := Vector2i(floori((_view.position.x - f.x0) / f.sw), floori((_view.position.y - f.y0) / f.sh))
	var e := Vector2i(ceili((_view.end.x - f.x0) / f.sw), ceili((_view.end.y - f.y0) / f.sh))
	return Rect2i(p, e - p)


## Stringe la finestra delle celle mosse: toglie dai bordi le righe e le colonne ormai calme.
static func _trim(f: Dictionary) -> Rect2i:
	var a: PackedFloat32Array = f.a
	var b: PackedFloat32Array = f.b
	var cw: int = f.cw
	var x0: int = f.win.position.x
	var y0: int = f.win.position.y
	var x1: int = f.win.end.x
	var y1: int = f.win.end.y
	while y0 < y1 and _quiet(a, b, y0 * cw + x0, x1 - x0, 1):
		y0 += 1
	while y1 > y0 and _quiet(a, b, (y1 - 1) * cw + x0, x1 - x0, 1):
		y1 -= 1
	while x0 < x1 and _quiet(a, b, y0 * cw + x0, y1 - y0, cw):
		x0 += 1
	while x1 > x0 and _quiet(a, b, y0 * cw + x1 - 1, y1 - y0, cw):
		x1 -= 1
	return Rect2i(x0, y0, x1 - x0, y1 - y0)


static func _quiet(a: PackedFloat32Array, b: PackedFloat32Array, from: int, n: int, stride: int) -> bool:
	for k in n:
		var i := from + k * stride
		if absf(a[i]) > CALM or absf(b[i]) > CALM:
			return false
	return true


## Canali: la corrente trasla l'intero campo (stato attuale e precedente) di una cella a valle quando ha percorso
## abbastanza strada; a monte entra acqua calma. Così anelli e scie scivolano via invece di restare fermi.
static func _advect(f: Dictionary) -> void:
	var flow: Vector2 = f.flow
	var hor := absf(flow.x) > 0
	f.acc += f.speed * STEP_EVERY / float(f.sw if hor else f.sh)
	while f.acc >= 1.0:
		f.acc -= 1.0
		var dx := int(signf(flow.x))
		var dy := int(signf(flow.y))
		if not f.win.has_area():
			continue
		f.a = _shift(f.a, f.cw, f.ch, dx, dy, f.win)
		f.b = _shift(f.b, f.cw, f.ch, dx, dy, f.win)
		f.win = Rect2i(f.win.position + Vector2i(dx, dy), f.win.size).intersection(Rect2i(1, 1, f.cw - 2, f.ch - 2))


static func _shift(a: PackedFloat32Array, cw: int, ch: int, dx: int, dy: int, win: Rect2i) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	# A righe intere, con le slice native: la finestra è già dentro il bordo.
	var to := Rect2i(win.position + Vector2i(dx, dy), win.size).intersection(Rect2i(1, 1, cw - 2, ch - 2))
	o.resize(maxi(0, to.position.y) * cw)
	var left := PackedFloat32Array()
	left.resize(maxi(0, to.position.x))
	var right := PackedFloat32Array()
	right.resize(maxi(0, cw - to.end.x))
	for y in range(to.position.y, to.end.y):
		var from := (y - dy) * cw + to.position.x - dx
		o.append_array(left)
		o.append_array(a.slice(from, from + to.size.x))
		o.append_array(right)
	o.resize(cw * ch)
	return o


## Chi è in acqua la muove: passi, scia, ingresso, scatto, e un leggero respiro attorno alle gambe da fermi.
static func _movers(w: World) -> void:
	var list := [[w.player, SimConst.PLAYER_R, w.player.state == "dash"]]
	for e in w.enemies:
		if e.dead or e.under or e.def.get("ai") == "boss":
			continue
		list.append([e, float(e.def.radius), e.state == "act" and e.def.get("ai") == "charger"])
	_wading = []
	for m in list:
		var o = m[0]
		var rad: float = m[1]
		var foot_y: float = o.y + rad * 0.6
		var f = _field_at(o.x, foot_y)
		var id: int = o.get_instance_id()
		var was: bool = _was_in.get(id, false)
		_was_in[id] = f != null
		var prev: Vector2 = _last.get(id, Vector2(o.x, o.y))
		_last[id] = Vector2(o.x, o.y)
		if f == null:
			continue
		_wading.append([o.x, foot_y, rad])
		var spd := (Vector2(o.x, o.y) - prev).length()
		if spd > JUMP:
			spd = 0.0
		var big: bool = m[2]
		if not was and spd > 0.3:
			_push(f, o.x, foot_y, 1.6 + spd * 0.3, 6)
			_spray(o.x, foot_y, 5 + int(spd * 2), 0.6 + spd * 0.12)
		elif spd > 0.12:
			# Un passo ogni 8 tick, come i piedi che entrano e escono: anelli distinti invece di una striscia continua.
			if (w.tick + id) % 8 == 0:
				_push(f, o.x, foot_y, 1.4 + spd * 0.4, 3 + rad * 0.3)
			if big and w.tick % 3 == 0:
				_spray(o.x, foot_y, 2, 0.5 + spd * 0.1)
			elif (w.tick + id) % 16 == 0:
				_spray(o.x, foot_y, 1, 0.35)
		elif f.has("flow"):
			# Fermi in un canale: l'acqua si rompe contro le gambe di continuo e la corrente stende la scia a valle.
			if (w.tick + id) % 5 == 0:
				_push(f, o.x, foot_y, 0.8, 2 + rad * 0.3)
		elif (w.tick + id) % 50 == 0:
			_push(f, o.x, foot_y, 0.45, 3)


## Gocce dal soffitto: ogni tanto, in un punto a caso di una pozza.
static func _ceiling_drops(w: World) -> void:
	if w.tick % 41 != 0 or _fields.is_empty():
		return
	var f: Dictionary = _fields[_rng.randi() % _fields.size()]
	for tries in 6:
		var cx: int = _rng.randi_range(2, f.cw - 3)
		var cy: int = _rng.randi_range(2, f.ch - 3)
		if f.mask[cy * f.cw + cx] == 1:
			_push(f, f.x0 + (cx + 0.5) * f.sw, f.y0 + (cy + 0.5) * f.sh, 1.2, 2)
			return


static func _update_drops() -> void:
	var keep := []
	for d in _drops:
		d.x += d.vx
		d.y += d.vy
		d.z += d.vz
		d.vz -= 0.22
		if d.z > 0:
			keep.append(d)
			continue
		var f = _field_at(d.x, d.y)
		if f != null:
			_push(f, d.x, d.y, 0.6, 2)
	_drops = keep


static func update(w: World) -> void:
	var key := _room_key(w)
	if key != _key or w.tick < _tick:
		_key = key
		_setup(w)
		_tick = w.tick
		return
	var n := mini(w.tick - _tick, 4)
	for f in _fields:
		f.on = _view.intersects(Rect2(f.x0, f.y0, f.cw * f.sw, f.ch * f.sh))
	for k in n:
		var t := _tick + k + 1
		_movers(w)
		_update_drops()
		if t % STEP_EVERY == 0:
			_steps += 1
			for f in _fields:
				if not f.on:
					continue
				_step(f)
				if f.has("flow"):
					_advect(f)
	if n > 0:
		_ceiling_drops(w)
	_tick = w.tick


## Increspature come luce e ombra: la pendenza verso la luce (dall'alto) schiarisce la cresta, l'altra la scurisce.
## Il colore lo calcola lo shader dalla griglia delle altezze: cella per cella in GDScript costava decine di ms nelle stanze grandi.
const SHADER := """
shader_type canvas_item;
uniform sampler2D height : filter_nearest, repeat_disable;
uniform sampler2D mask : filter_nearest, repeat_disable;
uniform vec2 cells;
uniform float cell_h;
uniform vec4 hi : source_color;
uniform vec4 hi_soft : source_color;
uniform vec4 lo : source_color;
void fragment() {
	vec2 g = UV * cells;
	ivec2 i = ivec2(floor(g));
	// Si colora solo la prima riga di pixel di ogni cella.
	if (texelFetch(mask, i, 0).r < 0.5 || fract(g.y) * cell_h >= 1.0) {
		discard;
	}
	float s = texelFetch(height, i - ivec2(0, 1), 0).r - texelFetch(height, i + ivec2(0, 1), 0).r
		+ 0.35 * (texelFetch(height, i - ivec2(1, 0), 0).r - texelFetch(height, i + ivec2(1, 0), 0).r);
	if (s > 0.6) COLOR = hi;
	else if (s > 0.2) COLOR = hi_soft;
	else if (s < -0.45) COLOR = lo;
	else discard;
}
"""


## `c` è lo strato del terreno: ogni campo ha un figlio con lo shader, e un ultimo figlio disegna schiuma e schizzi.
static func draw(c: CanvasItem, w: World) -> void:
	_view = Rect2(-(c as Node2D).position, Vector2(WorldView.VIEW_W, WorldView.VIEW_H)).grow(VIEW_MARGIN)
	update(w)
	if _nodes.is_empty() or not is_instance_valid(_nodes[0]) or _nodes[0].get_parent() != c or _nodes_key != _key:
		_build_nodes(c)
	for i in _fields.size():
		var f: Dictionary = _fields[i]
		var n: Node2D = _nodes[i]
		n.visible = f.on and f.win.has_area()
		if n.visible:
			f.tex.update(Image.create_from_data(f.cw, f.ch, false, Image.FORMAT_RF, (f.a as PackedFloat32Array).to_byte_array()))
	_top_tick = w.tick
	_nodes[-1].queue_redraw()


## Toglie l'acqua dallo strato (altri biomi, partita nuova).
static func clear() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes = []
	_key = ""


static func _build_nodes(c: CanvasItem) -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes = []
	_nodes_key = _key
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	for f in _fields:
		var bytes := PackedByteArray(f.mask)
		for k in bytes.size():
			bytes[k] *= 255
		f.tex = ImageTexture.create_from_image(Image.create_from_data(f.cw, f.ch, false, Image.FORMAT_RF, (f.a as PackedFloat32Array).to_byte_array()))
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("height", f.tex)
		m.set_shader_parameter("mask", ImageTexture.create_from_image(Image.create_from_data(f.cw, f.ch, false, Image.FORMAT_R8, bytes)))
		m.set_shader_parameter("cells", Vector2(f.cw, f.ch))
		m.set_shader_parameter("cell_h", float(f.sh))
		m.set_shader_parameter("hi", HI)
		m.set_shader_parameter("hi_soft", HI_SOFT)
		m.set_shader_parameter("lo", LO)
		var n := Node2D.new()
		n.material = m
		var box := Rect2(f.x0, f.y0, f.cw * f.sw, f.ch * f.sh)
		n.draw.connect(func(): n.draw_rect(box, Color.WHITE))
		c.add_child(n)
		_nodes.append(n)
	var top := Node2D.new()
	top.draw.connect(func(): _draw_top(top, _top_tick))
	c.add_child(top)
	_nodes.append(top)


static func _draw_top(c: CanvasItem, tick: int) -> void:
	# Schiuma attorno alle gambe di chi sta in acqua: un'ellisse spezzata che pulsa piano.
	for wd in _wading:
		var rx: float = 3.0 + wd[2] * 0.7 + (1 if (tick >> 4) % 2 == 0 else 0)
		var n := 14
		for k in n:
			if (k + (tick >> 3)) % 4 == 0:
				continue
			var ang := k * TAU / n
			c.draw_rect(Rect2(roundi(wd[0] + cos(ang) * rx), roundi(wd[1] + sin(ang) * rx * 0.4), 1, 1), FOAM)
	for d in _drops:
		c.draw_rect(Rect2(roundi(d.x), roundi(d.y - d.z), 1, 1), DROP)
		c.draw_rect(Rect2(roundi(d.x), roundi(d.y), 1, 1), Color(0.02, 0.05, 0.12, 0.25))
