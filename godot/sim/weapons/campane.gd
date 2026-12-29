class_name Campane
extends WeaponImpl
## Campane. Basta l'attacco: se dove miri non c'è ancora una campana e ne hai una in mano, la lanci lì; altrimenti
## le percuoti tutte, ovunque siano. Una campana rintocca già quando atterra. Nessuna sparisce da sola: se le hai
## posate tutte e miri a un punto scoperto, l'attacco sposta lì quella muta da più percosse (almeno `idleStrikes`).
## Lo speciale ne porta subito una dove miri, anche se sono tutte posate. Le Voci non ne posano: ogni tuo gesto,
## lancio compreso, per loro è una percossa.
## Una campana è {x, y, ring, fly, fx, fy, idle}: `fly` tick che mancano all'atterraggio, `fx`/`fy` da dove parte,
## `idle` percosse di fila senza colpire nessuno.

## Frazione del raggio entro cui un punto conta come già coperto da una campana.
const COVER := 0.8


static func radius(w: World) -> float:
	return w.weapon.bellRadius * w.stats.bellRadius * w.stats.weaponRange


static func max_bells(w: World) -> int:
	return int(maxf(1, w.weapon.maxBells + w.stats.bellMax))


static func in_hand(w: World) -> int:
	return maxi(0, max_bells(w) - w.bells.size())


## Dove cade una campana lanciata con questa mira: lo usa anche il disegno, così l'anteprima non mente.
static func spot(w: World, p: Player) -> Vector2:
	var d := clampf(p.ws.reach, w.weapon.placeMin, w.weapon.placeMax)
	var at := {"x": MathX.clampf64(p.x + p.aim_x * d, w.ax0 + 8, w.ax1 - 8), "y": MathX.clampf64(p.y + p.aim_y * d, w.ay0 + 8, w.ay1 - 8)}
	Combat.collide_arena(w, at, 5)
	return Vector2(at.x, at.y)


## Indice della campana che copre il punto, -1 se nessuna.
static func covering(w: World, at: Vector2) -> int:
	var best := radius(w) * COVER
	var out := -1
	for i in w.bells.size():
		var d := MathX.hypot(w.bells[i].x - at.x, w.bells[i].y - at.y)
		if d < best:
			best = d
			out = i
	return out


## Campana da spostare quando sono tutte posate: la più muta e, a parità, la più vecchia.
static func movable(w: World) -> int:
	var k := 0
	for i in w.bells.size():
		if w.bells[i].idle > w.bells[k].idle:
			k = i
	return k


## Se l'attacco può lanciare: una campana in mano, o una posata che non serve più a niente.
static func can_throw(w: World) -> bool:
	return in_hand(w) > 0 or w.bells[movable(w)].idle >= int(w.weapon.idleStrikes)


## Colpisce chi sta nel raggio; ritorna se ha preso qualcuno.
static func _strike_at(w: World, src: int, x: float, y: float, r: float, amount: float) -> bool:
	var hit := false
	var note := GoldNote.target(w, src)
	if note != null and HurtBox.dist(note, x, y) <= r + GoldNote.RADIUS:
		GoldNote.struck(w)
	for e in w.enemies:
		if e.dead or e.under:
			continue
		var dx: float = e.x - x
		var dy: float = e.y - y
		var dd := MathX.hypot(dx, dy)
		if HurtBox.dist(e, x, y) > r + e.def.radius:
			continue
		hit = true
		Combat.hit_enemy(w, e, {"amount": amount, "src": src, "dx": dx / dd if dd > 0.5 else 0.0, "dy": dy / dd if dd > 0.5 else 0.0, "knock": 120.0, "hitstop": 2, "heavy": false, "combo": 1, "kind": "weapon", "depth": 0})
	return hit


## Fa suonare tutte le campane posate e un piccolo anello attorno all'attore.
func _ring(w: World, a: Actor) -> void:
	var d := w.weapon
	var st := w.stats
	var r := radius(w)
	var hit_any := false
	# A stanza vuota le percosse a vuoto non contano.
	var foes := w.enemies.any(func(e): return not e.dead and not e.under)
	for b in w.bells:
		if b.fly > 0:
			continue
		b.ring = 14
		w.emit({"type": "bellRing", "x": b.x, "y": b.y, "r": r, "voice": a.src})
		var hit := _strike_at(w, a.src, b.x, b.y, r, d.bellDamage * st.bellDamage * a.ws.mult)
		hit_any = hit_any or hit
		if a.src < 0 and foes:
			b.idle = 0 if hit else b.idle + 1
	var self_r: float = d.selfRadius * st.weaponRange
	w.emit({"type": "bellRing", "x": a.x, "y": a.y, "r": self_r, "voice": a.src})
	if _strike_at(w, a.src, a.x, a.y, self_r, d.selfDamage * a.ws.mult):
		hit_any = true
	if hit_any:
		maybe_burst(w, a, a.x, a.y)


## Volo e rintocco dell'atterraggio, un passo per tick (da World.step).
static func update_bells(w: World) -> void:
	for b in w.bells:
		if b.ring > 0:
			b.ring -= 1
		if b.fly > 0:
			b.fly -= 1
			if b.fly == 0:
				var r := radius(w)
				b.ring = 14
				w.emit({"type": "bellLand", "x": b.x, "y": b.y, "r": r})
				_strike_at(w, -1, b.x, b.y, r, w.weapon.landDamage * w.stats.bellDamage)


func control(w: World, p: Player, inp: InputFrame) -> Variant:
	var ws := p.ws
	ws.reach = inp.aim_dist
	# Lo speciale può interrompere il recupero di una percossa, così non va mai perso.
	if p.buf_special > 0 and ws.cd <= 0 and (ws.act == "" or (ws.act == "strike" and ws.phase == 3)):
		p.buf_special = 0
		return action("place", p.aim_x, p.aim_y, clampf(inp.aim_dist, w.weapon.placeMin, w.weapon.placeMax))
	if ws.act != "":
		if p.buf_special > 0 and ws.act == "strike":
			p.buf_special = maxi(2, p.buf_special) # resta prenotato finché la percossa non ha suonato
		return null
	if p.buf_attack > 0 or inp.attack_held:
		p.buf_attack = 0
		if ws.cd <= 0 and can_throw(w) and covering(w, spot(w, p)) < 0:
			return action("place", p.aim_x, p.aim_y, clampf(inp.aim_dist, w.weapon.placeMin, w.weapon.placeMax))
		return action("strike", p.aim_x, p.aim_y, 0)
	return null


func start(w: World, a: Actor, s: Dictionary) -> void:
	var d := w.weapon
	var ws := a.ws
	ws.t = 0
	ws.phase = 1
	ws.dx = s.dx
	ws.dy = s.dy
	if s.kind == "place" and a.src < 0:
		ws.act = "place"
		if in_hand(w) == 0:
			var k := movable(w)
			w.emit({"type": "bellBack", "x": w.bells[k].x, "y": w.bells[k].y})
			w.bells.remove_at(k)
		var at := spot(w, a)
		w.bells.append({"x": at.x, "y": at.y, "ring": 0, "fly": int(d.flyTicks), "fx": a.x, "fy": a.y, "idle": 0})
		ws.cd = int(d.placeCooldown)
		w.emit({"type": "bellPlace", "x": at.x, "y": at.y})
		return
	take_empower(w, a)
	ws.act = "strike"


func tick(w: World, a: Actor) -> void:
	var d := w.weapon
	var ws := a.ws
	if ws.cd > 0:
		ws.cd -= 1
	if ws.act == "":
		return
	if ws.act == "place":
		ws.phase = 2 if ws.t < 4 else 3
	else:
		if ws.t == int(d.strikeWindup):
			_ring(w, a)
		ws.phase = 1 if ws.t < d.strikeWindup else (2 if ws.t < d.strikeWindup + 3 else 3)
	ws.t += 1
	if ws.t >= (d.placeTotal if ws.act == "place" else d.strikeTotal):
		ws.act = ""
		ws.phase = 0


func hasten(w: World, a: Actor) -> void:
	if a.ws.act == "strike":
		a.ws.t = int(w.weapon.strikeWindup)


func move_mult(w: World, a: Actor) -> float:
	return w.weapon.moveMult if a.ws.act != "" else 1.0


func cancel(_w: World, a: Actor) -> void:
	a.ws.act = ""
	a.ws.phase = 0
