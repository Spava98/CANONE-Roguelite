class_name DoorSigns
extends RefCounted
## Le icone delle stanze speciali davanti alle porte. Durante il combattimento non si vedono; a stanza pulita escono una
## dopo l'altra dalla luce del varco e restano sospese sul pavimento, a tempo con la musica. Solo dove c'è ancora una
## scelta: la porta verso una stanza già visitata non ha icona. Solo vista: la sim non ne sa niente.

## Tick fra la stanza pulita e la prima icona (la grata si sta alzando), poi fra un'icona e la successiva.
const START := 16
const STAGGER := 8
## Durata dell'uscita dal varco.
const RISE := 26
## Distanza dal muro a cui resta l'icona, e raggio entro cui l'eroe la scioglie passando.
const REST := 21.0
const TOUCH := 19.0
const MELT := 8.0

## Stanza → tick in cui è diventata libera: tornandoci le icone sono già ferme.
static var _since := {}
static var _world := 0
static var _tick := -1
## Porta della stanza di adesso → quanto è sciolta (0 intera, 1 sparita), e porte che hanno già fatto le scintille.
static var _melt := {}
static var _popped := {}
static var _room := -1


## La stanza dietro la porta `d` come nodo (anche se deve ancora nascere); null se non c'è.
static func behind(w: World, d: Dictionary) -> Variant:
	if int(d.nodeId) >= 0:
		return w.map.nodes[d.nodeId]
	if w.node.has("doors") and int(d.index) < w.node.doors.size():
		var off = w.node.doors[d.index].get("offer")
		if off != null:
			return WorldView.offer_node(off)
	return null


## Dietro la porta c'è una stanza speciale in cui non sei ancora stato.
static func has_sign(w: World, d: Dictionary) -> bool:
	var n = behind(w, d)
	return n != null and not n.get("visited", false) and WorldView.node_icon(n)[0] != ""


static func is_open(w: World) -> bool:
	return w.cleared and not w.ending() and w.mode == "run"


## Le stanze dietro le porte di qui si conoscono: la mappa ne mostra i simboli insieme alla prima icona.
static func known(w: World) -> bool:
	if not is_open(w):
		return false
	return _world != w.get_instance_id() or w.tick >= int(_since.get(int(w.node.id), w.tick)) + START


## Una volta per tick: segna quando la stanza si libera, scioglie le icone vicine all'eroe, lancia le scintille.
static func update(w: World, fx: Fx) -> void:
	if _world != w.get_instance_id():
		_world = w.get_instance_id()
		_since.clear()
		_room = -1
		_tick = -1
	if w.mode != "run" or w.node.is_empty() or w.tick == _tick:
		return
	_tick = w.tick
	var id := int(w.node.id)
	if id != _room:
		_room = id
		_melt.clear()
		_popped.clear()
	if not is_open(w):
		return
	if not _since.has(id):
		_since[id] = w.tick
	for q in signs(w, 0.0):
		var i := int(q.door.index)
		var col := Color(WorldView.node_icon(q.node)[1])
		if q.t >= RISE * 0.55 and not _popped.has(i):
			_popped[i] = true
			if q.t < RISE:
				fx._burst(q.at.x, q.at.y, 9, 18, 52, 0.55, col, true)
		var near: bool = q.t >= RISE and Vector2(w.player.x, w.player.y).distance_to(q.at) < TOUCH
		var m: float = _melt.get(i, 0.0)
		if near and m == 0.0:
			fx._burst(q.at.x, q.at.y, 14, 20, 70, 0.6, col, true)
			fx._burst(q.at.x, q.at.y, 5, 10, 40, 0.5, "#fffbe0", true)
		_melt[i] = clampf(m + (1.0 if near else -1.0) / MELT, 0.0, 1.0)


## Le icone da mostrare adesso: {door, node, t (tick dall'uscita), at (dove riposa)}, nell'ordine in cui escono.
static func signs(w: World, alpha: float) -> Array:
	var out := []
	if not is_open(w):
		return out
	var t: float = w.tick + alpha - float(_since.get(int(w.node.id), w.tick)) - START
	for d in w.doors:
		if not has_sign(w, d) or PrimaVoceView.covered(w, d.x, d.y):
			continue
		if t >= 0:
			out.append({"door": d, "node": behind(w, d), "t": t, "at": rest(w, d)})
		t -= STAGGER
	return out


## Dove riposa l'icona: sul pavimento davanti alla porta.
static func rest(w: World, d: Dictionary) -> Vector2:
	match d.get("side", "n"):
		"s": return Vector2(d.x, w.ay1 - REST)
		"w": return Vector2(w.ax0 + REST, d.y)
		"e": return Vector2(w.ax1 - REST, d.y)
	return Vector2(d.x, w.ay0 + REST)


## Dal varco al riposo: `k` 0…1, con un piccolo salto in alto.
static func _place(w: World, q: Dictionary, k: float) -> Vector2:
	var from: Vector2 = q.at
	match q.door.get("side", "n"):
		"s": from.y = w.ay1 + 8
		"w": from.x = w.ax0 - 8
		"e": from.x = w.ax1 + 8
		_: from.y = w.ay0 - 8
	var e := 1.0 - pow(1.0 - k, 3)
	var float_y := sin((w.tick + int(q.door.index) * 7) * PI / T.beat_ticks) * 1.6 * k
	return from.lerp(q.at, e) - Vector2(0, sin(k * PI) * 9.0 + float_y)


## Supera di poco la sua misura e si assesta.
static func _size(k: float) -> float:
	var u := k - 1.0
	return maxf(0.0, 1.0 + 2.7 * u * u * u + 1.7 * u * u)


## Alone del colore della stanza (strato additivo).
static func draw_lights(c: CanvasItem, w: World, glow: Texture2D, alpha: float, beat: float) -> void:
	for q in signs(w, alpha):
		var k := clampf(q.t / RISE, 0, 1)
		var a := (1.0 - float(_melt.get(int(q.door.index), 0.0))) * k
		var p := _place(w, q, k)
		var flash := 1.0 - clampf(absf(q.t - RISE * 0.55) / 12.0, 0, 1)
		var col := Color(WorldView.node_icon(q.node)[1])
		c.draw_texture(glow, (p - glow.get_size() / 2).round(), Color(col, a * (0.5 + 0.14 * beat + 0.5 * flash)))


static func draw(c: CanvasItem, w: World, alpha: float) -> void:
	for q in signs(w, alpha):
		var k := clampf(q.t / RISE, 0, 1)
		var m: float = _melt.get(int(q.door.index), 0.0)
		if m >= 1.0:
			continue
		var p := _place(w, q, k)
		# L'ombra resta a terra mentre l'icona sale e scende.
		var lift: float = q.at.y - p.y
		WorldView._ellipse(c, q.at.x, q.at.y + 14, maxf(2.0, 8.0 - absf(lift) * 0.3) * k, 2.0, Color(0.01, 0.015, 0.04, 0.45 * k * (1.0 - m)))
		var tex := WorldView.room_icon(q.node)
		# Esce accesa, quasi bianca, e prende i suoi colori.
		var hot := 1.0 + 2.2 * (1.0 - clampf(q.t / (RISE * 0.8), 0, 1)) + m * 1.5
		var s := _size(k) * (1.0 + m * 0.25)
		c.draw_set_transform((p - Vector2(0, m * 5)).round(), 0, Vector2(s, s))
		c.draw_texture(tex, -(tex.get_size() / 2).round(), Color(hot, hot, hot, minf(1.0, k * 4.0) * (1.0 - m)))
		c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
