class_name ThiefView
## I ladri di Voci rifatti (Copista, Bibliotecaria; docs/plan/biblioteca-art.md §7). Per la sim camminano e basta: non hanno
## carica né colpo. Qui la carica si legge dalla distanza dalla Voce puntata, il colpo parte quando l'hanno presa, e poi
## la portano in mano, accesa del suo colore, lasciando una scia di gocce. Solo vista.

const REACH := 34.0  ## da qui (px) allungano le mani
const GRAB := 13     ## tick del gesto dopo il furto
const DROP_LIFE := 110
const DROP_MAX := 32

static var _st := {}      ## id → {lean, face, t0 (tick del furto), seen}
static var _drops: Array = []
static var _room := ""
static var _tick := -1


static func is_thief(e: Enemy) -> bool:
	return e.boss == null and e.def.ai == "thief" and PixelArt.has_enemy2(e.def.sprite)


## Una volta per tick: verso in cui guardano, momento del furto, gocce.
static func track(w: World) -> void:
	var room := "%s:%s:%d" % [w.seed_text, str(w.node.get("id", "")), w.layout_version]
	if room != _room or w.tick < _tick:
		_room = room
		_st.clear()
		_drops.clear()
		_tick = -1
	if w.tick == _tick:
		return
	_tick = w.tick
	while not _drops.is_empty() and w.tick - int(_drops[0].t) > DROP_LIFE:
		_drops.pop_front()
	for e in w.enemies:
		if e.dead or not is_thief(e):
			continue
		var s: Dictionary = _st.get_or_add(e.id, {"lean": 1.0 if w.player.x >= e.x else -1.0, "face": 1, "t0": -1})
		var dx: float = e.x - e.px
		if absf(dx) > 0.2:
			s.lean = lerpf(s.lean, signf(dx), 0.14)
		s.face = 1 if s.lean >= 0 else -1
		if e.stolen < 0:
			s.t0 = -1
			continue
		if s.t0 < 0:
			s.t0 = w.tick
		if (w.tick + e.id * 3) % 9 == 0 and absf(dx) + absf(e.y - e.py) > 0.3:
			_drops.append({"x": roundi(e.x + s.face * 9), "y": roundi(e.y + e.def.radius + e.id * 7 % 3 - 1), "t": w.tick, "c": e.stolen})
			if _drops.size() > DROP_MAX:
				_drops.pop_front()


static func face(e: Enemy) -> int:
	return int(_st[e.id].face) if _st.has(e.id) else 1


## Fotogramma del gesto, o -1 se cammina o aspetta come tutti.
static func frame(w: World, e: Enemy) -> int:
	if e.stolen >= 0:
		var t0: int = _st[e.id].t0 if _st.has(e.id) else -1
		return PixelArt.enemy2_index("act", (w.tick - t0) * 1000.0 / 60.0) if t0 >= 0 and w.tick - t0 < GRAB else -1
	var i := e.target_id - 1
	if i < 0 or i >= w.voices.size() or not w.voices[i].active:
		return -1
	var d := MathX.hypot(w.voices[i].x - e.x, w.voices[i].y - e.y)
	var touch: float = e.def.radius + SimConst.PLAYER_R + 2
	return PixelArt.enemy2_index("windup", 0, clampf(1.0 - (d - touch) / (REACH - touch), 0, 0.999)) if d < REACH else -1


static func draw_drops(c: CanvasItem, w: World) -> void:
	for d in _drops:
		var k := 1.0 - (w.tick - int(d.t)) / float(DROP_LIFE)
		c.draw_rect(Rect2(d.x - 1, d.y, 3, 1), Color(0.043, 0.063, 0.15, 0.8 * k))
		c.draw_rect(Rect2(d.x, d.y, 1, 1), Color(PixelArt.col(Fx.voice_color(d.c)), k))


## La Voce rubata: una nota accesa nella mano, più chiara al centro. (x, foot) = piedi del ladro.
static func draw_voice(c: CanvasItem, w: World, e: Enemy, x: float, foot: float) -> void:
	if e.stolen < 0:
		return
	var col := PixelArt.col(Fx.voice_color(e.stolen))
	var hx := roundi(x + face(e) * 13)
	var hy := roundi(foot - 18 + sin(w.tick * 0.16 + e.id) * 1.4)
	var glow := 0.5 + 0.5 * sin(w.tick * 0.3)
	c.draw_circle(Vector2(hx, hy), 8 + glow, Color(col, 0.13))
	c.draw_circle(Vector2(hx, hy), 5, Color(col, 0.22))
	for r in [[-3, 1, 4, 3], [0, -6, 1, 8], [1, -6, 2, 1], [2, -5, 2, 3]]:
		c.draw_rect(Rect2(hx + r[0] - 1, hy + r[1] - 1, r[2] + 2, r[3] + 2), Color(0.03, 0.035, 0.08, 0.9))
	for r in [[-3, 1, 4, 3], [0, -6, 1, 8], [1, -6, 2, 1], [2, -5, 2, 3]]:
		c.draw_rect(Rect2(hx + r[0], hy + r[1], r[2], r[3]), col)
	c.draw_rect(Rect2(hx - 2, hy + 1, 2, 1), Color.WHITE)
	c.draw_rect(Rect2(hx, hy - 5, 1, 4), col.lightened(0.6))
