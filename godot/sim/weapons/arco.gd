class_name Arco
extends WeaponImpl
## Arco: tieni premuto per caricare e rilascia per scoccare. Le note restano conficcate; lo speciale le fa detonare.


func control(w: World, p: Player, inp: InputFrame) -> Variant:
	var d := w.weapon
	var ws := p.ws
	if p.buf_special > 0 and ws.cd <= 0:
		p.buf_special = 0
		return action("detonate", p.aim_x, p.aim_y, 0)
	if ws.act == "shoot":
		return null
	if inp.attack_held or p.buf_attack > 0:
		if not ws.charging:
			ws.charging = true
			ws.charge = 0
		if inp.attack_held:
			ws.charge = minf(d.chargeTicks, ws.charge + w.stats.chargeSpeed)
			return null
	if ws.charging:
		var c := ws.charge
		ws.charging = false
		ws.charge = 0
		p.buf_attack = 0
		return action("shoot", p.aim_x, p.aim_y, c)
	return null


func start(w: World, a: Actor, s: Dictionary) -> void:
	var d := w.weapon
	var ws := a.ws
	if s.kind == "shoot":
		take_empower(w, a)
		ws.act = "shoot"
		ws.t = 0
		ws.phase = 2
		ws.dx = s.dx
		ws.dy = s.dy
		var k := clampf(s.value / d.chargeTicks, 0, 1)
		var full := k >= 0.95
		var dmg: float = lerpf(d.minDamage, d.maxDamage, k) * ws.mult
		var speed: float = lerpf(d.minSpeed, d.maxSpeed, k)
		var pierce: int = int((d.fullPierce if full else 0.0) + w.stats.arrowPierce)
		var angles := [-0.18, 0.0, 0.18] if full and w.flags.has("arrowSplit") else [0.0]
		var base := atan2(s.dy, s.dx)
		for off in angles:
			var dx := cos(base + off)
			var dy := sin(base + off)
			Combat.add_shot(w, {
				"x": a.x + dx * 6, "y": a.y + dy * 6, "vx": dx * speed, "vy": dy * speed, "damage": dmg, "r": 2.0,
				"friendly": true, "src": a.src, "kind": "weapon", "pierce": pierce, "stick": true, "burst": ws.burst, "life": 100,
			})
		ws.burst = false
		if absf(s.dx) > 0.15:
			a.face = sgn(s.dx)
		w.emit({"type": "fire", "x": a.x, "y": a.y, "dx": s.dx, "dy": s.dy, "voice": a.src, "charge": k})
		return
	if s.kind == "detonate":
		var count := 0
		for e in w.enemies:
			if e.dead or e.stuck <= 0:
				continue
			var n = e.stuck
			e.stuck = 0
			count += 1
			w.emit({"type": "explode", "x": e.x, "y": e.y, "r": 10 + n * 2})
			Combat.hit_enemy(w, e, {
				"amount": n * d.detonatePerNote * w.stats.detonateDamage, "src": a.src, "dx": 0.0, "dy": 0.0,
				"knock": 0.0, "hitstop": 2, "heavy": n >= 5, "combo": 2, "kind": "weapon", "depth": 0,
			})
		if a.src < 0:
			ws.cd = int(d.detonateCooldown)
		w.emit({"type": "detonate", "x": a.x, "y": a.y, "count": count})


func tick(w: World, a: Actor) -> void:
	var ws := a.ws
	if ws.cd > 0:
		ws.cd -= 1
	if ws.act == "shoot":
		ws.t += 1
		ws.phase = 3
		if ws.t >= w.weapon.recovery:
			ws.act = ""
			ws.phase = 0


func move_mult(w: World, a: Actor) -> float:
	return w.weapon.chargeMoveMult if a.ws.charging else 1.0


func cancel(_w: World, a: Actor) -> void:
	a.ws.charging = false
	a.ws.charge = 0
	a.ws.act = ""
	a.ws.phase = 0
