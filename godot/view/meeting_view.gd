class_name MeetingView
## Le stanze d'incontro (sim/meeting.gd, docs/plan/sagrato-desolato.md §15): la persona, il banco del Liutaio, i leggii con le
## candele, la campana capovolta e le battute. Solo vista.
## Oggetti da art/aseprite/incontri.lua; figure da sagrato_npcs.lua (SagratoView); campana da campanile_env.lua (Tolls).

const NAMES := {"liutaio": "#e8a84a", "archivista": "#9be7ff", "campanara": "#ff8a7a"}
## Le due note del libro giusto.
const SONG := [440.0, 659.26]
## Candela rispetto al leggio, e fiamma rispetto alla candela.
const CANDLE := Vector2(-22, 4)
const FLAME := Vector2(0, -28)
const LEAN := 4.0
## La fiamma, dal basso: mezza larghezza di ogni riga.
const FLAME_W := [1, 1, 1, 1, 0, 0, 0]
## Salva: quando la campana comincia a raddrizzarsi e quanto dura ogni posa.
const HOME_AT := 40
const HOME_STEP := 5
## Mani della Campanara: fotogramma del suo lavoro per ogni posa della campana, e dove stanno nel fotogramma 0.
const PULL := [3, 2, 1, 0, 6, 5, 4]
const HAND := Vector2(13, -34)
const ROPE_AT := Vector2(-25, -46)

static var _tex: Texture2D
static var _bell: Texture2D
static var _at := {}
static var _done_at := -1   # tick in cui è salva; -2 se lo era già entrando
static var _room := ""


static func _load() -> void:
	if _tex == null:
		_tex = load(RoomEnv.DIR + "incontri.png")
		_bell = load(RoomEnv.DIR + "tolls_bell.png")
		_at = JSON.parse_string(FileAccess.get_file_as_string(RoomEnv.DIR + "incontri.json"))


static func here(w: World) -> bool:
	return w != null and w.meeting != null


## Una volta per fotogramma, prima di disegnare.
static func update(w: World) -> void:
	if not here(w):
		_room = ""
		return
	var room := "%d:%s:%d" % [w.get_instance_id(), w.node.id, w.layout_version]
	if room != _room:
		_room = room
		_done_at = -2 if w.meeting.done else -1
	elif w.meeting.done and _done_at == -1:
		_done_at = w.tick


static func _prop(c: CanvasItem, name: String, x: float, y: float) -> void:
	var r: Array = _at[name]
	c.draw_texture_rect_region(_tex, Rect2(roundi(x - r[4]), roundi(y - r[5]), r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]))


static func speaking(w: World) -> bool:
	return w.meeting.said >= 0 and w.tick >= int(w.meeting.said) and w.tick - int(w.meeting.said) < Meeting.SPEECH


## Ostacoli della stanza. Falso per quelli che restano al bioma.
static func draw_obstacle(c: CanvasItem, w: World, ob: Dictionary) -> bool:
	if not here(w):
		return false
	_load()
	if not ob.has("meet"):
		if w.meeting.who != "liutaio":
			return false
		WorldView._ellipse(c, ob.x, ob.y + 4, 11, 4, Color(RoomEnv.INK, 0.45))
		_prop(c, "contrabbasso", ob.x, ob.y)
		return true
	match ob.meet:
		"who": _draw_who(c, w)
		"bench":
			if ob.i == 0:
				var x: float = (Meeting.BENCH[0][0] + Meeting.BENCH[1][0]) / 2
				WorldView._ellipse(c, x, ob.y + 5, 22, 4, Color(RoomEnv.INK, 0.45))
				_prop(c, "banco", x, ob.y)
		"book": _draw_book(c, w, ob)
		"bell": _draw_bell(c, w, ob)
	return true


static func _draw_who(c: CanvasItem, w: World) -> void:
	var m: Dictionary = w.meeting
	var at := Vector2(m.x, m.y + 6)
	WorldView._ellipse(c, at.x, at.y, 11, 3, Color(RoomEnv.INK, 0.45))
	var f: Texture2D
	if m.who == "campanara" and pose(w) < 7:
		f = SagratoView.npc_tex(m.who, PULL[pose(w)])  # Tira la corda anche mentre parla.
	elif m.who == "campanara":
		f = SagratoView.npc_tex(m.who, 7 if speaking(w) and w.tick / 14 % 2 == 0 else 8)  # Mani giù: i fotogrammi in cui parla hanno la corda.
	elif speaking(w):
		f = SagratoView.portrait(m.who, w.tick / 12)
	elif m.who == "liutaio":
		f = SagratoView.npc_tex(m.who, SagratoView.npc_work(m.who, w.tick * 1000.0 / 60.0))
	else:
		f = SagratoView.portrait(m.who, 3 if w.tick % 240 < 8 else 0)
	c.draw_texture(f, at - Vector2(int(SagratoView._npc_ix.w) / 2, int(SagratoView._npc_ix.foot)))


# ─── Libri ─────────────────────────────────────────────────────────────

## La candela è accesa finché il suo libro è aperto.
static func _lit(w: World, i: int) -> bool:
	return not w.meeting.closed.has(i)


static func _flame_at(ob: Dictionary) -> Vector2:
	return (Vector2(ob.x, ob.y) + CANDLE + FLAME).round()


## Quanto si piega verso il libro la punta della fiamma: solo davanti a quello giusto, finché la canzone non è trovata.
static func lean(w: World, i: int) -> float:
	return LEAN if i == int(w.meeting.right) and not w.meeting.done else 0.0


static func _draw_book(c: CanvasItem, w: World, ob: Dictionary) -> void:
	var i: int = ob.i
	var found: bool = w.meeting.done and i == int(w.meeting.right)
	WorldView._ellipse(c, ob.x, ob.y + 4, 13, 4, Color(RoomEnv.INK, 0.45))
	_prop(c, "leggio_canto" if found else ("leggio_bianco" if _lit(w, i) else "leggio_chiuso"), ob.x, ob.y)
	var foot := Vector2(ob.x, ob.y) + CANDLE
	WorldView._ellipse(c, foot.x, foot.y + 1, 5, 2, Color(RoomEnv.INK, 0.45))
	_prop(c, "candela", foot.x, foot.y)
	var at := _flame_at(ob)
	if not _lit(w, i):
		# Spenta: un filo di fumo.
		for k in 5:
			var t := fposmod(w.tick * 0.012 + k * 0.2, 1.0)
			c.draw_rect(Rect2(roundi(at.x + sin(t * 5 + k) * 2), at.y - roundi(t * 16), 1, 1), Color(0.6, 0.62, 0.7, 0.4 * (1 - t)))
		return
	var bend := lean(w, i)
	for k in FLAME_W.size():
		var u := k / float(FLAME_W.size() - 1)
		var dx := roundi(bend * u * u)
		if k >= 4 and (w.tick / 7 + i * 3) % 5 == 0:
			dx += 1 if (w.tick / 35 + i) % 2 == 0 else -1  # Un tremito, uguale per tutte.
		var hw: int = FLAME_W[k]
		c.draw_rect(Rect2(at.x + dx - hw, at.y - k, hw * 2 + 1, 1), Color("#f07830") if k == 0 or k == 6 else Color("#ffb040"))
		if k in [1, 2, 3]:
			c.draw_rect(Rect2(at.x + dx, at.y - k, 1, 1), Color("#fffbe0"))
	if found:
		# Le note salgono dal libro.
		for k in 4:
			var t := fposmod(w.tick * 0.008 + k * 0.25, 1.0)
			var q := Vector2(ob.x - 9 + k * 6 + sin(t * 6 + k) * 3, ob.y - 34 - t * 26).round()
			var col := Color(1, 0.88, 0.5, minf(1, (1 - t) * 1.6))
			c.draw_rect(Rect2(q.x, q.y, 2, 2), col)
			c.draw_rect(Rect2(q.x + 1, q.y - 4, 1, 4), col)


# ─── Campana ───────────────────────────────────────────────────────────

## Posa della campana nella striscia di Tolls: 0–6 capovolta, 7–13 si raddrizza.
static func pose(w: World) -> int:
	var m: Dictionary = w.meeting
	if _done_at == -2:
		return 13
	if m.done:
		var h := w.tick - _done_at - HOME_AT if _done_at >= 0 else -1
		if h < 0:
			return 0
		return mini(13, 7 + h / HOME_STEP)
	var left: int = m.next - w.tick
	if m.left > 0 and left >= 0 and left <= T.beat_ticks:
		var k := 1.0 - float(left) / T.beat_ticks
		return 1 if k < 0.35 else (2 if k < 0.7 else 3)
	var since: int = w.tick - int(m.rang)
	return 4 if since < 7 else (5 if since < 15 else (6 if since < 24 else 0))


static func _draw_bell(c: CanvasItem, w: World, ob: Dictionary) -> void:
	var m: Dictionary = w.meeting
	var f := pose(w)
	var at := Vector2(ob.x, ob.y)
	WorldView._ellipse(c, at.x, at.y + 5, 17, 5, Color(RoomEnv.INK, 0.45))
	if f < 7:
		# La corda, dal ceppo alle mani e poi giù.
		var top := at + ROPE_AT
		var hand := Vector2(m.x, m.y + 6) + HAND + Vector2(0, 3 * PULL[f])
		_rope(c, top, hand)
		_rope(c, hand, hand + Vector2(1, 14 + (6 - PULL[f])))
	var left: int = m.next - w.tick
	if not m.done and m.left > 0 and left > 0 and left <= T.beat_ticks:
		# Un battito prima: un anello sottile le si stringe attorno, come alle altre campane.
		var k := 1.0 - float(left) / T.beat_ticks
		c.draw_arc(at, 31 - 16 * k, 0, TAU, 36, Color("#080a14", 0.4 * k), 1.0)
		c.draw_arc(at, 30 - 16 * k, 0, TAU, 36, Color(Tolls.BRONZE[3], 0.25 + 0.65 * k), 1.0)
	c.draw_texture_rect_region(_bell, Rect2(at.round() - Tolls.BELL_AT, Tolls.BELL), Rect2(f * 56, 0, 56, 60))
	for k in Meeting.RINGS:
		var q := notch(k)
		c.draw_rect(Rect2(q.x - 3, q.y - 2, 6, 5), RoomEnv.INK)
		c.draw_rect(Rect2(q.x - 2, q.y - 1, 4, 3), Color("#ffcf5c") if _on(w, k) else Color("#30262a"))
		if _on(w, k):
			c.draw_rect(Rect2(q.x - 1, q.y - 1, 2, 1), Color("#fffbe0"))


static func _rope(c: CanvasItem, a: Vector2, b: Vector2) -> void:
	var n := maxi(1, roundi(maxf(absf(b.x - a.x), absf(b.y - a.y))))
	for i in n + 1:
		var q := a.lerp(b, i / float(n)).round()
		c.draw_rect(Rect2(q.x + 1, q.y, 1, 1), Color("#3a2418"))
		c.draw_rect(Rect2(q, Vector2.ONE), Color("#7a5230") if i % 3 == 0 else Color("#d8b070"))


## Le tre tacche stanno sul piede della campana.
static func notch(k: int) -> Vector2:
	return Vector2(Meeting.BELL[0] - 9 + k * 9, Meeting.BELL[1] + 13)


static func _on(w: World, k: int) -> bool:
	return w.meeting.done or k < int(w.meeting.passed)


# ─── A terra, luci, scritte ────────────────────────────────────────────

## Le assi con cui il Liutaio aveva sbarrato la porta da cui si entra.
static func draw_ground(c: CanvasItem, w: World) -> void:
	if not here(w) or w.meeting.who != "liutaio":
		return
	_load()
	var d: Dictionary = w.node.doors[0]
	var at := MapGen.door_pos(w.node, d) + World.door_inward(d.side) * 14
	at += Vector2(34, 0) if d.side in ["n", "s"] else Vector2(12, 26)
	_prop(c, "assi", at.x, at.y)


static func draw_lights(v, c: CanvasItem, w: World) -> void:
	if not here(w):
		return
	var m: Dictionary = w.meeting
	match m.who:
		"liutaio":
			v._glow(c, v._glow_warm, 244 - 60, 104 - 60, Color(1, 0.72, 0.36, 0.5 + 0.03 * sin(w.tick * 0.21)))
		"archivista":
			for ob in w.obstacles:
				if ob.get("meet", "") != "book" or not _lit(w, ob.i):
					continue
				var at := _flame_at(ob) - Vector2(0, 3)
				var k := 0.92 + 0.08 * sin(w.tick * 0.31 + ob.x)
				v._glow(c, v._glow40, at.x - 20, at.y - 20, Color(1, 0.72, 0.36, 0.6 * k))
				if m.done and ob.i == int(m.right):
					v._glow(c, v._glow_warm, ob.x - 60, ob.y - 88, Color(1, 0.85, 0.45, 0.6))
		"campanara":
			for k in Meeting.RINGS:
				if _on(w, k):
					v._glow(c, v._glow16, notch(k).x - 8, notch(k).y - 8, Color(1, 0.81, 0.36, 0.9))


static func line(w: World) -> String:
	return GameData.t("meet.%s.%s" % [w.meeting.who, "done" if w.meeting.done else "hint"])


static func draw_labels(v, c: CanvasItem, w: World) -> void:
	if not here(w):
		return
	var m: Dictionary = w.meeting
	var top: float = m.y + 6 - SagratoView.label_height(m.who)
	var what: Variant = Meeting.near(w)
	if not speaking(w):
		Passages.plate(c, GameData.t("hud.npc." + m.who), m.x, top, PixelArt.col(NAMES[m.who]))
		if what is String:
			v._prompt(c, m.x, top - 8)
	if what is int:
		v._prompt(c, Meeting.BOOKS[what][0], Meeting.BOOKS[what][1] - 44)


## La battuta sta sopra a tutto, figure comprese.
static func draw_speech(c: CanvasItem, w: World) -> void:
	if not here(w) or not speaking(w):
		return
	# L'Archivista ha i leggii sopra la testa: la sua sta ai piedi.
	var below: bool = w.meeting.who == "archivista"
	var lines := PixelArt.wrap(line(w), 150).size()
	SagratoView.speech(c, w, line(w), w.meeting.x, w.meeting.y + 28 + lines * 10 if below else w.meeting.y + 6 - SagratoView.label_height(w.meeting.who))
