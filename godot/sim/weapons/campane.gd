class_name Campane
extends WeaponImpl
## Campane: lo speciale posa una campana dove miri; l'attacco le percuote tutte. Le Voci le ri-percuotono.


## Fa suonare tutte le campane e un piccolo anello attorno all'attore.
func _ring(w: World, a: Actor) -> void:
	var d := w.weapon
	var st := w.stats
	var radius: float = d.bellRadius * st.bellRadius * st.weaponRange
	var dmg: float = d.bellDamage * st.bellDamage * a.ws.mult
	var hit_any := [false]
	var strike_at := func(x: float, y: float, r: float, amount: float) -> void:
		for e in w.enemies:
			if e.dead or e.under:
				continue
			var dx: float = e.x - x
			var dy: float = e.y - y
			var dd := MathX.hypot(dx, dy)
			if dd > r + e.def.radius:
				continue
			hit_any[0] = true
			Combat.hit_enemy(w, e, {"amount": amount, "src": a.src, "dx": dx / dd if dd > 0.5 else 0.0, "dy": dy / dd if dd > 0.5 else 0.0, "knock": 120.0, "hitstop": 2, "heavy": false, "combo": 1, "kind": "weapon", "depth": 0})
	for b in w.bells:
		b.ring = 14
		w.emit({"type": "bellRing", "x": b.x, "y": b.y, "r": radius, "voice": a.src})
		strike_at.call(b.x, b.y, radius, dmg)
	var self_r: float = d.selfRadius * st.weaponRange
	w.emit({"type": "bellRing", "x": a.x, "y": a.y, "r": self_r, "voice": a.src})
	strike_at.call(a.x, a.y, self_r, d.selfDamage * a.ws.mult)
	if hit_any[0]:
		maybe_burst(w, a, a.x, a.y)


func control(w: World, p: Player, inp: InputFrame) -> Variant:
	var d := w.weapon
	var ws := p.ws
	if p.buf_special > 0 and ws.cd <= 0:
		p.buf_special = 0
		return action("place", p.aim_x, p.aim_y, clampf(inp.aim_dist, d.placeMin, d.placeMax))
	if ws.act == "" and (p.buf_attack > 0 or inp.attack_held):
		p.buf_attack = 0
		return action("strike", p.aim_x, p.aim_y, 0)
	return null


func start(w: World, a: Actor, s: Dictionary) -> void:
	var d := w.weapon
	var ws := a.ws
	if s.kind == "place":
		# Solo il giocatore posa campane: le Voci si limitano a farle suonare.
		if a.src >= 0:
			return
		var bell := {"x": a.x + s.dx * s.value, "y": a.y + s.dy * s.value, "ring": 0}
		bell.x = MathX.clampf64(bell.x, SimConst.ARENA_X0 + 8, SimConst.ARENA_X1 - 8)
		bell.y = MathX.clampf64(bell.y, SimConst.ARENA_Y0 + 8, SimConst.ARENA_Y1 - 8)
		Combat.collide_arena(w, bell, 5)
		w.bells.append(bell)
		var mx := int(maxf(1, d.maxBells + w.stats.bellMax))
		while w.bells.size() > mx:
			w.bells.pop_front()
		ws.cd = int(d.placeCooldown)
		w.emit({"type": "bellPlace", "x": bell.x, "y": bell.y})
		return
	if s.kind == "strike":
		take_empower(w, a)
		ws.act = "strike"
		ws.t = 0
		ws.phase = 1
		ws.dx = s.dx
		ws.dy = s.dy


func tick(w: World, a: Actor) -> void:
	var d := w.weapon
	var ws := a.ws
	if ws.cd > 0:
		ws.cd -= 1
	if ws.act != "strike":
		return
	if ws.t == int(d.strikeWindup):
		_ring(w, a)
	ws.phase = 1 if ws.t < d.strikeWindup else (2 if ws.t < d.strikeWindup + 3 else 3)
	ws.t += 1
	if ws.t >= d.strikeTotal:
		ws.act = ""
		ws.phase = 0


func move_mult(w: World, a: Actor) -> float:
	return w.weapon.moveMult if a.ws.act == "strike" else 1.0


func cancel(_w: World, a: Actor) -> void:
	a.ws.act = ""
	a.ws.phase = 0
