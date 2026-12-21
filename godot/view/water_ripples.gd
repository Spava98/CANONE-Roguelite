class_name WaterRipples
## Acqua viva della Navata: ogni pozza (e la navata allagata) ha una piccola griglia di altezze con l'equazione delle
## onde smorzata. Chi ci cammina dentro la spinge giù ai piedi e lascia una scia, chi ci entra di corsa o scatta
## alza schizzi che ricadono e increspano a loro volta, dal soffitto cade ogni tanto una goccia.
## Le celle sono 2×1 px: l'acqua è vista di sbieco, quindi gli anelli escono ellissi schiacciate come le pozze.
## Solo vista: legge posizioni da World e non tocca la sim né i suoi stream casuali (Rng proprio della vista).
## Chiamato da NavataEnv.draw_water; `splash()` è pubblico per i boss (tuffi, schianti in acqua).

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

static var _fields: Array = []   # {x0, y0, sw, sh, cw, ch, mask, a, b}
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
	if w.flooded:
		_fields.append(_make(w.ax0, w.ay0, w.ax1, w.ay1, CW_FLOOD, CH_FLOOD, null))
	else:
		for pool in w.pools:
			_fields.append(_make(pool.x - pool.rx, pool.y - pool.ry, pool.x + pool.rx, pool.y + pool.ry, CW, CH, pool))
	# Canali: rettangoli pieni la cui acqua scorre; flow porta le onde a valle (vedi _advect).
	for cu in w.currents:
		var f := _make(cu.x + 1, cu.y + 1, cu.x + cu.w - 1, cu.y + cu.h - 1, CW, CH, null)
		f["flow"] = Vector2(cu.dx, cu.dy)
		f["speed"] = float(cu.strength) / 60.0
		f["acc"] = 0.0
		_fields.push_front(f)


static func _make(x0: float, y0: float, x1: float, y1: float, sw: int, sh: int, pool) -> Dictionary:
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
			mask[y * cw + x] = 1 if inside else 0
	var a := PackedFloat32Array()
	a.resize(cw * ch)
	var b := PackedFloat32Array()
	b.resize(cw * ch)
	return {"x0": x0 - sw, "y0": y0 - sh, "sw": sw, "sh": sh, "cw": cw, "ch": ch, "mask": mask, "a": a, "b": b}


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


static func _step(f: Dictionary) -> void:
	var a: PackedFloat32Array = f.a
	var b: PackedFloat32Array = f.b
	var mask: PackedByteArray = f.mask
	var cw: int = f.cw
	for y in range(1, f.ch - 1):
		var row := y * cw
		for x in range(1, cw - 1):
			var i := row + x
			if mask[i] == 0:
				continue
			b[i] = ((a[i - 1] + a[i + 1] + a[i - cw] + a[i + cw]) * 0.5 - b[i]) * DAMP
	f.a = b
	f.b = a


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
		f.a = _shift(f.a, f.cw, f.ch, dx, dy)
		f.b = _shift(f.b, f.cw, f.ch, dx, dy)


static func _shift(a: PackedFloat32Array, cw: int, ch: int, dx: int, dy: int) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(cw * ch)
	for y in range(1, ch - 1):
		var sy := y - dy
		if sy < 1 or sy >= ch - 1:
			continue
		for x in range(1, cw - 1):
			var sx := x - dx
			if sx < 1 or sx >= cw - 1:
				continue
			o[y * cw + x] = a[sy * cw + sx]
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
	for k in n:
		var t := _tick + k + 1
		_movers(w)
		_update_drops()
		if t % STEP_EVERY == 0:
			for f in _fields:
				_step(f)
				if f.has("flow"):
					_advect(f)
	if n > 0:
		_ceiling_drops(w)
	_tick = w.tick


## Increspature come luce e ombra: la pendenza verso la luce (dall'alto) schiarisce la cresta, l'altra la scurisce.
static func draw(c: CanvasItem, w: World) -> void:
	update(w)
	for f in _fields:
		var a: PackedFloat32Array = f.a
		var mask: PackedByteArray = f.mask
		var cw: int = f.cw
		var sw: int = f.sw
		var sh: int = f.sh
		var x0: float = f.x0
		var y0: float = f.y0
		for y in range(1, f.ch - 1):
			var row := y * cw
			for x in range(1, cw - 1):
				var i := row + x
				if mask[i] == 0:
					continue
				var s := (a[i - cw] - a[i + cw]) + 0.35 * (a[i - 1] - a[i + 1])
				var col: Color
				if s > 0.2:
					col = HI if s > 0.6 else HI_SOFT
				elif s < -0.45:
					col = LO
				else:
					continue
				c.draw_rect(Rect2(x0 + x * sw, y0 + y * sh, sw, 1), col)
	# Schiuma attorno alle gambe di chi sta in acqua: un'ellisse spezzata che pulsa piano.
	for wd in _wading:
		var rx: float = 3.0 + wd[2] * 0.7 + (1 if (w.tick >> 4) % 2 == 0 else 0)
		var n := 14
		for k in n:
			if (k + (w.tick >> 3)) % 4 == 0:
				continue
			var ang := k * TAU / n
			c.draw_rect(Rect2(roundi(wd[0] + cos(ang) * rx), roundi(wd[1] + sin(ang) * rx * 0.4), 1, 1), FOAM)
	for d in _drops:
		c.draw_rect(Rect2(roundi(d.x), roundi(d.y - d.z), 1, 1), DROP)
		c.draw_rect(Rect2(roundi(d.x), roundi(d.y), 1, 1), Color(0.02, 0.05, 0.12, 0.25))
