class_name Arco
extends WeaponImpl
## Arpa (l'id resta "arco": lo usano salvataggi, codici run e reliquie). Tieni premuto e suona da sola, una nota
## ogni `fireTicks` diviso la statistica fireRate; premere a raffica non la fa andare più veloce.
## Le note vanno ad arpeggio: l'ultima di ogni giro (`arpeggio`) è la nota forte, che fa più male e perfora.
## Le note restano conficcate; lo speciale le fa detonare.

## Ostinato: quanto cresce la cadenza suonando senza fermarsi, e in quanti tick arriva al massimo.
const OSTINATO_MAX := 0.5
const OSTINATO_TICKS := 180.0


## Tick fra una nota e l'altra, con reliquie e Ostinato.
static func interval(w: World, ws: WeaponState) -> float:
	var rate: float = w.stats.fireRate
	if w.flags.has("ostinato"):
		rate *= 1 + OSTINATO_MAX * minf(1, ws.hold / OSTINATO_TICKS)
	return maxf(w.weapon.minFireTicks, w.weapon.fireTicks / maxf(0.1, rate))


func control(w: World, p: Player, inp: InputFrame) -> Variant:
	var ws := p.ws
	if p.buf_special > 0 and ws.cd <= 0:
		p.buf_special = 0
		return action("detonate", p.aim_x, p.aim_y, 0)
	ws.charging = inp.attack_held or p.buf_attack > 0
	if not ws.charging:
		ws.hold = 0
		ws.charge = 0
		return null
	ws.hold += 1
	if absf(p.aim_x) > 0.15:
		p.face = sgn(p.aim_x)
	var every := interval(w, ws)
	if ws.fire_cd > 0:
		ws.charge = clampf(1 - ws.fire_cd / every, 0, 1)
		return null
	# Il resto sotto il tick passa alla nota dopo: anche un +5% di cadenza conta davvero.
	ws.fire_cd = every + maxf(-1, ws.fire_cd)
	ws.charge = 0
	p.buf_attack = 0
	var step := ws.combo
	ws.combo = (step + 1) % int(w.weapon.arpeggio)
	ws.combo_timer = ceili(every) + T.combo_reset_ticks
	return action("shoot", p.aim_x, p.aim_y, step)


func start(w: World, a: Actor, s: Dictionary) -> void:
	var d := w.weapon
	var ws := a.ws
	if s.kind == "shoot":
		take_empower(w, a)
		var step := int(s.value)
		var strong: bool = step == int(d.arpeggio) - 1
		ws.act = "shoot"
		ws.t = 0
		ws.idx = step
		ws.phase = 2
		ws.dx = s.dx
		ws.dy = s.dy
		var dmg: float = (d.strongDamage if strong else d.damage) * ws.mult
		var speed: float = d.strongSpeed if strong else d.speed
		var pierce: int = int((d.strongPierce if strong else 0.0) + w.stats.arrowPierce)
		var angles := [-0.18, 0.0, 0.18] if strong and w.flags.has("arrowSplit") else [0.0]
		var base := atan2(s.dy, s.dx)
		for off in angles:
			var dx := cos(base + off)
			var dy := sin(base + off)
			Combat.add_shot(w, {
				"x": a.x + dx * 6, "y": a.y + dy * 6, "vx": dx * speed, "vy": dy * speed, "damage": dmg, "r": 3.0 if strong else 2.0,
				"friendly": true, "src": a.src, "kind": "weapon", "pierce": pierce, "stick": true, "burst": ws.burst, "life": 100,
			})
		ws.burst = false
		if absf(s.dx) > 0.15:
			a.face = sgn(s.dx)
		w.emit({"type": "fire", "x": a.x, "y": a.y, "dx": s.dx, "dy": s.dy, "voice": a.src, "charge": 1.0 if strong else 0.3, "step": step})
		return
	if s.kind == "detonate":
		var count := 0
		var rested := Trophies.take_rest(w, a)
		for e in w.enemies:
			if e.dead or e.stuck <= 0:
				continue
			var n = e.stuck
			e.stuck = 0
			count += 1
			w.emit({"type": "explode", "x": e.x, "y": e.y, "r": 10 + n * 2})
			Combat.hit_enemy(w, e, {
				"amount": n * d.detonatePerNote * w.stats.detonateDamage, "src": a.src, "dx": 0.0, "dy": 0.0,
				"knock": 0.0, "hitstop": 2, "heavy": n >= 5, "combo": 2, "kind": "weapon", "depth": 0, "mult": rested,
			})
		if a.src < 0:
			ws.cd = int(d.detonateCooldown)
		w.emit({"type": "detonate", "x": a.x, "y": a.y, "count": count})


func tick(w: World, a: Actor) -> void:
	var ws := a.ws
	if ws.cd > 0:
		ws.cd -= 1
	if ws.fire_cd > 0:
		ws.fire_cd -= 1
	if ws.combo_timer > 0:
		ws.combo_timer -= 1
		if ws.combo_timer == 0:
			ws.combo = 0
	if ws.act == "shoot":
		ws.t += 1
		ws.phase = 3
		if ws.t >= w.weapon.recovery:
			ws.act = ""
			ws.phase = 0


func move_mult(w: World, a: Actor) -> float:
	return w.weapon.playMoveMult if a.ws.charging else 1.0


## Lo scatto interrompe il gesto ma non azzera l'attesa: scattare non serve a sparare prima.
func cancel(_w: World, a: Actor) -> void:
	a.ws.charging = false
	a.ws.charge = 0
	a.ws.act = ""
	a.ws.phase = 0
