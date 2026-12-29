class_name GoldNote
## La nota d'oro della Prima Voce giocabile (docs/plan/segreti.md §4): in combattimento, ogni otto battiti ne nasce una accanto a
## te, dalla parte del nemico più vicino. Se un TUO colpo d'arma la prende prima che il cerchio si chiuda, ogni Voce rifà subito
## quel colpo dallo stesso punto, verso il nemico più vicino (EchoSys.answer): se il colpo ha preso anche un nemico, può essere un Accordo.
## Non sta in w.enemies: non blocca le stanze, non attira mira e fulmini, non dà Fiato. World.gold = {foe, t, life}; {} se non c'è.

const EVERY := 8
const LIFE := 90
const AWAY := 32.0
const RADIUS := 11.0
## La risposta delle Voci vale tanto (docs/plan/segreti.md §15).
const BOOST := 2.0
## Di quanto sta di lato rispetto al nemico: un fendente fra i due li prende insieme.
const TURN := 0.8


static func update(w: World) -> void:
	if not w.flags.has("goldNote"):
		return
	var fighting := w.phase == "room" and not w.cleared and w.enemies.any(func(e): return not e.dead and not e.under)
	if not fighting:
		w.gold = {}
		return
	if not w.gold.is_empty():
		w.gold.t += 1
		if w.gold.t >= LIFE:
			w.emit({"type": "goldOff", "x": w.gold.foe.x, "y": w.gold.foe.y})
			w.gold = {}
	if w.gold.is_empty() and w.tick % (EVERY * T.beat_ticks) == 0:
		_place(w)


static func _place(w: World) -> void:
	var p := w.player
	var e := Bus.nearest_enemy(w, p.x, p.y, 9999.0, null)
	var a := atan2(e.y - p.y, e.x - p.x) if e != null else atan2(p.aim_y, p.aim_x)
	var s := 1.0 if (w.tick / (EVERY * T.beat_ticks)) % 2 == 0 else -1.0
	for off in [TURN * s, -TURN * s, TURN * 2 * s, -TURN * 2 * s, PI]:
		var x := p.x + cos(a + off) * AWAY
		var y := p.y + sin(a + off) * AWAY
		if x < w.ax0 + 14 or x > w.ax1 - 14 or y < w.ay0 + 14 or y > w.ay1 - 14 \
				or w.obstacles.any(func(o): return MathX.hypot(o.x - x, o.y - y) < o.r + 10):
			continue
		var foe := Enemy.new()
		foe.def = {"id": "nota_oro", "radius": RADIUS}
		foe.x = x
		foe.y = y
		w.gold = {"foe": foe, "t": 0, "life": LIFE}
		w.emit({"type": "goldOn", "x": x, "y": y})
		return


## La nota che un colpo di `src` può prendere, null se non c'è: solo i colpi tuoi, non quelli delle Voci.
static func target(w: World, src: int) -> Enemy:
	return w.gold.foe if src < 0 and not w.gold.is_empty() else null


static func struck(w: World) -> void:
	var at: Enemy = w.gold.foe
	w.gold = {}
	w.gold_answer = true
	w.emit({"type": "goldAnswer", "x": at.x, "y": at.y})
