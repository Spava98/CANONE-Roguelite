class_name GoldNoteView
## La nota d'oro della Prima Voce giocabile (sim/gold_note.gd). Stesso disegno di quella del finale (prima_voce_fx.png), ma il
## cerchio che si chiude è azzurro, il colore delle Voci: nel suo scontro non si confonde con quella che accende lei. Solo disegno.

const BLUE := Color("#6fd6ff")
const RING := 12.0


static func draw(c: CanvasItem, w: World) -> void:
	if w.gold.is_empty():
		return
	var left: float = 1.0 - w.gold.t / float(w.gold.life)
	var foe: Enemy = w.gold.foe
	var at := Vector2(foe.x, foe.y - 2 + sin(w.tick * 0.12) * 1.5)
	WorldView._ellipse(c, foe.x, foe.y + 11, 6, 2, Color(0.01, 0.01, 0.04, 0.4))
	c.draw_circle(at, 12, Color(1, 0.81, 0.36, 0.14 + 0.05 * sin(w.tick * 0.4)))
	PrimaVoceView._light(c, 1, 0, at, Color(1, 1, 1, clampf(w.gold.t / 8.0, 0, 1)))
	var last := left < 0.3
	c.draw_arc(at, RING + 16 * left, 0, TAU, 28, Color("#080a14"), 3.0)
	c.draw_arc(at, RING + 16 * left, 0, TAU, 28, Color.WHITE if last and (w.tick / 4) % 2 == 0 else BLUE, 2.0 if last else 1.0)
