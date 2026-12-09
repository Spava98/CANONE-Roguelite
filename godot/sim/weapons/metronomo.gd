class_name Metronomo
extends WeaponImpl
## Metronomo: raggio tenuto che a ogni battito emette un impulso, più forte per ogni battito consecutivo.


## Colpisce tutti i nemici lungo il raggio. Ritorna quanti ne ha colpiti.
func _ray_hits(w: World, a: Actor, range_: float, amount: float, knock: float, hitstop: int, heavy: bool, no_chord: bool) -> int:
	var hits := 0
	var dx := a.ws.dx
	var dy := a.ws.dy
	for e in w.enemies:
		if e.dead or e.under:
			continue
		var ex: float = e.x - a.x
		var ey: float = e.y - (a.y - 3)
		var along := ex * dx + ey * dy
		if along < 0 or along > range_ + e.def.radius:
			continue
		var perp := absf(ex * dy - ey * dx)
		if perp > e.def.radius + 4:
			continue
		hits += 1
		Combat.hit_enemy(w, e, {"amount": amount, "src": a.src, "dx": dx, "dy": dy, "knock": knock, "hitstop": hitstop, "heavy": heavy, "combo": 1, "kind": "weapon", "depth": 0, "noChord": no_chord})
	return hits


func control(_w: World, p: Player, inp: InputFrame) -> Variant:
	var ws := p.ws
	p.buf_attack = 0
	if p.buf_special > 0 and ws.cd <= 0:
		p.buf_special = 0
		return action("battuta", p.aim_x, p.aim_y, 0)
	if inp.attack_held and not ws.beam:
		return action("beamOn", p.aim_x, p.aim_y, 0)
	if not inp.attack_held and ws.beam:
		return action("beamOff", p.aim_x, p.aim_y, 0)
	return null


func start(w: World, a: Actor, s: Dictionary) -> void:
	var d := w.weapon
	var ws := a.ws
	if s.kind == "beamOn":
		take_empower(w, a)
		ws.beam = true
		ws.beam_tick = 0
		ws.dx = s.dx
		ws.dy = s.dy
		ws.phase = 2
		w.emit({"type": "beam", "x": a.x, "y": a.y, "voice": a.src, "on": true})
	elif s.kind == "beamOff":
		ws.beam = false
		ws.phase = 0
		if not w.flags.has("streakKeep"):
			ws.streak = 0
		w.emit({"type": "beam", "x": a.x, "y": a.y, "voice": a.src, "on": false})
	elif s.kind == "battuta":
		var r: float = d.battutaRadius * w.stats.weaponRange
		w.emit({"type": "battuta", "x": a.x, "y": a.y, "r": r, "voice": a.src})
		for e in w.enemies:
			if e.dead or e.under:
				continue
			var dx: float = e.x - a.x
			var dy: float = e.y - a.y
			var dd := MathX.hypot(dx, dy)
			if dd > r + e.def.radius:
				continue
			Combat.hit_enemy(w, e, {"amount": d.battutaDamage, "src": a.src, "dx": dx / dd if dd > 0.5 else 0.0, "dy": dy / dd if dd > 0.5 else 0.0, "knock": 260.0, "hitstop": 3, "heavy": true, "combo": 2, "kind": "weapon", "depth": 0})
			if not e.def.poise and e.boss == null:
				e.state = "recover"
				e.t = 0
		if a.src < 0:
			ws.cd = int(d.battutaCooldown)


func tick(w: World, a: Actor) -> void:
	var d := w.weapon
	var ws := a.ws
	if ws.cd > 0:
		ws.cd -= 1
	if not ws.beam:
		return
	if a.aim_x != 0 or a.aim_y != 0:
		ws.dx = a.aim_x
		ws.dy = a.aim_y
	if absf(ws.dx) > 0.15:
		a.face = sgn(ws.dx)
	var range_: float = d.range * w.stats.beamRange * w.stats.weaponRange
	ws.beam_tick += 1
	if ws.beam_tick % int(d.tickEvery) == 0:
		_ray_hits(w, a, range_, d.tickDamage, 15, 0, false, true)
	# Sul battito: impulso. Ogni battito consecutivo lo rende più forte.
	if w.tick % T.beat_ticks == 0:
		ws.streak = mini(int(d.maxStreak), ws.streak + 1)
		var dmg: float = d.pulseDamage * (1 + d.pulseGrowth * (ws.streak - 1)) * w.stats.pulseDamage * ws.mult
		ws.mult = 1.0
		var hits := _ray_hits(w, a, range_, dmg, 160, 2, ws.streak >= d.maxStreak, false)
		if hits > 0:
			maybe_burst(w, a, a.x + ws.dx * 30, a.y + ws.dy * 30)
		w.emit({"type": "pulse", "x": a.x, "y": a.y - 3, "dx": ws.dx, "dy": ws.dy, "len": range_, "voice": a.src, "streak": ws.streak})


func move_mult(w: World, a: Actor) -> float:
	return w.weapon.moveMult if a.ws.beam else 1.0


func cancel(w: World, a: Actor) -> void:
	if a.ws.beam:
		w.emit({"type": "beam", "x": a.x, "y": a.y, "voice": a.src, "on": false})
	a.ws.beam = false
	a.ws.phase = 0
	if not w.flags.has("streakKeep"):
		a.ws.streak = 0
