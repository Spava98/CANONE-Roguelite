class_name WeaponImpl
extends RefCounted
## Logica di uno Strumento (src/game/weapons/common.ts). `control` vale solo per il giocatore (legge l'input);
## `start` e `tick` sono condivisi: le Voci ripetono le azioni registrate con lo stesso codice.
## Un'azione è un Dictionary {kind, dx, dy, value}.

static var _impls := {}


## Registro degli Strumenti: la logica di ciascuno è nel suo file.
static func of(id: String) -> WeaponImpl:
	if _impls.is_empty():
		_impls = {"diapason": Diapason.new(), "arco": Arco.new(), "campane": Campane.new(), "metronomo": Metronomo.new()}
	return _impls[id]


static func action(kind: String, dx: float, dy: float, value: float) -> Dictionary:
	return {"kind": kind, "dx": dx, "dy": dy, "value": value}


func control(_w: World, _p: Player, _inp: InputFrame) -> Variant:
	return null


func start(_w: World, _a: Actor, _s: Dictionary) -> void:
	pass


func tick(_w: World, _a: Actor) -> void:
	pass


## Salta la carica del colpo appena cominciato: la risposta alla nota d'oro è immediata.
func hasten(_w: World, _a: Actor) -> void:
	pass


func move_mult(_w: World, _a: Actor) -> float:
	return 1.0


func cancel(_w: World, _a: Actor) -> void:
	pass


## Applica all'azione principale il potenziamento in attesa del giocatore (Ancia, parata, Corona).
## Le Voci non ne beneficiano.
static func take_empower(w: World, a: Actor) -> void:
	var ws := a.ws
	if a.src >= 0:
		ws.mult = a.boost
		ws.burst = false
		return
	var p := w.player
	ws.mult = p.next_mult
	ws.burst = p.next_burst
	ws.mult *= Trophies.take_rest(w, a)
	if w.flags.has("fermata") and p.still_ticks >= T.beat_ticks:
		ws.mult *= 2.5
		ws.burst = true
		w.emit({"type": "charged", "x": p.x, "y": p.y})
	p.still_ticks = 0
	p.next_mult = 1.0
	p.next_burst = false


## Onda d'urto della Corona, al primo impatto dell'azione potenziata.
static func maybe_burst(w: World, a: Actor, x: float, y: float) -> void:
	if not a.ws.burst:
		return
	a.ws.burst = false
	Bus.run_effects(w, [{"do": "explode", "radius": 34.0, "damage": 18.0}], Bus.ctx(x, y, null, a.src, 0), 1.0)


static func sgn(v: float) -> int:
	return 1 if v >= 0 else -1
