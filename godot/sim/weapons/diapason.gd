class_name Diapason
extends WeaponImpl
## Diapason: combo a tre colpi in mischia; lo speciale è una parata, più ampia se premuta a tempo.


func _chain_ready(d: Dictionary, a: Actor) -> bool:
	var ws := a.ws
	if ws.act != "swing":
		return ws.act == ""
	var s: Dictionary = d.combo[ws.idx]
	return ws.phase == 3 and ws.t >= s.windup + s.active + ceil(s.recovery * 0.6)


func control(w: World, p: Player, inp: InputFrame) -> Variant:
	var d := w.weapon
	var ws := p.ws
	if p.buf_special > 0 and ws.cd <= 0 and not (ws.act == "swing" and ws.phase <= 2):
		p.buf_special = 0
		return action("parry", p.aim_x, p.aim_y, 0)
	if (p.buf_attack > 0 or inp.attack_held) and _chain_ready(d, p):
		p.buf_attack = 0
		return action("swing", p.aim_x, p.aim_y, ws.combo)
	return null


func start(w: World, a: Actor, s: Dictionary) -> void:
	var d := w.weapon
	var ws := a.ws
	if s.kind == "parry":
		if a.src >= 0:
			return
		var ph := w.tick % T.beat_ticks
		var on_beat := mini(ph, T.beat_ticks - ph) <= 4
		ws.parry = int(d.parryWindow + w.stats.parryWindow + (d.parryBeatBonus if on_beat else 0.0))
		ws.cd = int(d.parryCooldown)
		w.emit({"type": "parryStart", "x": a.x, "y": a.y, "voice": a.src})
		return
	if s.kind != "swing":
		return
	var n: int = d.combo.size()
	var idx := int(s.value) % n
	var sw: Dictionary = d.combo[idx]
	ws.act = "swing"
	ws.t = 0
	ws.idx = idx
	ws.dx = s.dx
	ws.dy = s.dy
	ws.phase = 1
	ws.hit_set.clear()
	ws.combo = (idx + 1) % n
	ws.combo_timer = 0
	take_empower(w, a)
	if a.src < 0:
		w.player.vx += s.dx * sw.lunge
		w.player.vy += s.dy * sw.lunge
	if absf(s.dx) > 0.15:
		a.face = sgn(s.dx)
	w.emit({"type": "swing", "x": a.x, "y": a.y, "dx": s.dx, "dy": s.dy, "combo": idx, "voice": a.src, "range": sw.range * w.stats.weaponRange, "arc": sw.arc, "heavy": idx == n - 1})


func tick(w: World, a: Actor) -> void:
	var d := w.weapon
	var ws := a.ws
	if ws.parry > 0:
		ws.parry -= 1
	if ws.cd > 0:
		ws.cd -= 1
	if ws.act != "swing":
		if ws.combo_timer > 0:
			ws.combo_timer -= 1
			if ws.combo_timer == 0:
				ws.combo = 0
		return
	var n: int = d.combo.size()
	var sw: Dictionary = d.combo[ws.idx]
	var t := ws.t
	if t < sw.windup:
		ws.phase = 1
	elif t < sw.windup + sw.active:
		ws.phase = 2
		var s2 := sw.duplicate()
		s2.range = sw.range * w.stats.weaponRange
		var hits := Combat.swing_hits(w, a.x, a.y, ws.dx, ws.dy, s2, ws.hit_set, a.src, ws.idx, ws.idx == n - 1, ws.mult)
		if hits > 0:
			maybe_burst(w, a, a.x + ws.dx * 18, a.y + ws.dy * 18)
	else:
		ws.phase = 3
		if t >= sw.windup + sw.active + sw.recovery:
			ws.act = ""
			ws.phase = 0
			ws.combo_timer = T.combo_reset_ticks
			return
	ws.t += 1


func hasten(w: World, a: Actor) -> void:
	if a.ws.act == "swing":
		a.ws.t = int(w.weapon.combo[a.ws.idx].windup)


func move_mult(_w: World, a: Actor) -> float:
	return T.attack_move_mult if a.ws.act == "swing" else 1.0


func cancel(_w: World, a: Actor) -> void:
	a.ws.act = ""
	a.ws.phase = 0
	a.ws.combo_timer = T.combo_reset_ticks
