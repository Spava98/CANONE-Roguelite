class_name SimCase
extends TestCase
## Aiuti comuni ai test di comportamento portati da tests/*.test.ts (G2): mondo sandbox, bersagli fermi,
## colpi e input scritti con le chiavi della versione TS.

const NO_INVULN := 0
const FOREVER := 1000000000


func sandbox(seed_text: String, weapon := "diapason") -> World:
	return World.new(seed_text, {"mode": "sandbox", "weapon": weapon})


## Nemico fermo e innocuo (come `dummy` nei test TS).
func dummy(w: World, x: float, y: float, hp := 100000.0) -> Enemy:
	var def: Dictionary = GameData.ENEMIES.basso.duplicate(true)
	def.merge({"hp": hp, "speed": 0, "range": 0, "poise": true, "knockResist": 1}, true)
	var e := EnemySys.create(w, def, x, y)
	w.enemies.append(e)
	return e


func spawn(w: World, id: String, x: float, y: float) -> Enemy:
	var e := EnemySys.create(w, GameData.ENEMIES[id], x, y)
	w.enemies.append(e)
	return e


## Opzioni di un colpo (HitOpts) con i valori predefiniti dei test.
func hit(over := {}, no_chord := false) -> Dictionary:
	var o := {"amount": 10.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "weapon", "depth": 0, "noChord": no_chord}
	o.merge(over, true)
	return o


## InputFrame da un dizionario con le chiavi TS (moveX, attackHeld, ...).
func frame(d := {}) -> InputFrame:
	var f := InputFrame.new()
	for k in d:
		f.set(StringName(String(k).to_snake_case()), d[k])
	return f


func idle(w: World, ticks: int, invuln := FOREVER) -> void:
	for i in ticks:
		if invuln > 0:
			w.player.invuln = invuln
		w.step(InputFrame.new())


## Avanza raccogliendo gli eventi. `inp` riceve il tick e restituisce le chiavi da impostare.
func run(w: World, ticks: int, inp: Variant = null, base := {}, invuln := FOREVER) -> Array:
	var evs := []
	for i in ticks:
		if invuln > 0:
			w.player.invuln = invuln
		var d := base.duplicate()
		if inp != null:
			d.merge(inp.call(i), true)
		w.step(frame(d))
		evs.append_array(w.events)
		w.events.clear()
	return evs


static func of_type(evs: Array, type: String) -> Array:
	return evs.filter(func(e): return e.type == type)


func check_close(actual: float, expected: float, msg: String, digits := 2) -> void:
	if absf(actual - expected) >= pow(10.0, -digits) / 2.0:
		failures.append("%s: atteso ≈%s, ottenuto %s" % [msg, expected, actual])
