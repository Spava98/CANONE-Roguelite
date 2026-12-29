class_name PlayerSys
## Movimento, scatto e uso dello Strumento del giocatore (src/game/sim/player.ts).


static func update(w: World, inp: InputFrame) -> void:
	var p := w.player
	var impl := WeaponImpl.of(w.weapon.id)
	p.px = p.x
	p.py = p.y
	p.started = null
	p.dash_start = false
	if p.invuln > 0:
		p.invuln -= 1
	if p.blink > 0:
		p.blink -= 1
	if p.dash_cd > 0:
		p.dash_cd -= 1
	if inp.aim_x != 0 or inp.aim_y != 0:
		p.aim_x = inp.aim_x
		p.aim_y = inp.aim_y
	var busy := p.ws.is_busy()
	if not busy and absf(p.aim_x) > 0.15:
		p.face = 1 if p.aim_x > 0 else -1
	var moving := MathX.hypot(inp.move_x, inp.move_y) > 0.15
	if moving or busy or p.state != "free":
		p.still_ticks = 0
	else:
		p.still_ticks += 1
	if moving or p.state == "dash":
		p.move_idle = 0
	else:
		p.move_idle += 1

	# Lo scatto annulla qualunque azione: la registrazione dice alle Voci di fare lo stesso.
	if p.buf_dash > 0 and p.state != "dash" and p.dash_cd <= 0:
		var dx := inp.move_x
		var dy := inp.move_y
		var m := MathX.hypot(dx, dy)
		if m < 0.2:
			dx = p.aim_x
			dy = p.aim_y
		else:
			dx /= m
			dy /= m
		if busy:
			impl.cancel(w, p)
			p.started = WeaponImpl.action("cancel", 0, 0, 0)
		p.state = "dash"
		p.state_t = 0
		p.dash_dx = dx
		p.dash_dy = dy
		p.buf_dash = 0
		p.dash_start = true
		p.dash_hit.clear()
		w.emit({"type": "dash", "x": p.x, "y": p.y, "dx": dx, "dy": dy, "voice": -1})
		Bus.fire(w, "dash", Bus.ctx(p.x, p.y, null, -1, 0))

	if p.state == "dash":
		p.vx = p.dash_dx * T.dash_speed
		p.vy = p.dash_dy * T.dash_speed
		p.state_t += 1
		if w.dash_strike != null:
			Combat.dash_strike_at(w, p.x, p.y, p.dash_dx, p.dash_dy, p.dash_hit, -1)
		if p.state_t >= T.dash_ticks:
			p.state = "free"
			p.dash_cd = int(w.stats.dashCooldown)
			p.vx *= T.dash_end_speed_mult
			p.vy *= T.dash_end_speed_mult
			if p.invuln < 3:
				p.invuln = 3
			if w.flags.has("dashEmpower"):
				p.next_mult *= 1.5
			Bus.fire(w, "dashEnd", Bus.ctx(p.x, p.y, null, -1, 0))
	else:
		var st = impl.control(w, p, inp)
		if st != null:
			if EchoSys.ACTING.has(st.kind) or st.kind == "place":
				w.last_blow = w.tick
			impl.start(w, p, st)
			p.started = st
		var a := T.player_accel / 60
		var speed: float = w.stats.speed * impl.move_mult(w, p)
		p.vx = MathX.approach(p.vx, inp.move_x * speed, a)
		p.vy = MathX.approach(p.vy, inp.move_y * speed, a)
	impl.tick(w, p)
	Trophies.rest(w)
	# Tremolo: l'arma va al doppio della velocità.
	if w.has_buff("tremolo"):
		impl.tick(w, p)

	p.x += p.vx / 60
	p.y += p.vy / 60
	if not w.flags.has("waveRider") and not w.flags.has("immovable"):
		var c = EnvSys.current_at(w, p.x, p.y)
		if c != null:
			p.x += (c.dx * c.strength) / 60
			p.y += (c.dy * c.strength) / 60
	Combat.collide_arena(w, p, SimConst.PLAYER_R)

	if p.buf_attack > 0:
		p.buf_attack -= 1
	if p.buf_dash > 0:
		p.buf_dash -= 1
	if p.buf_special > 0:
		p.buf_special -= 1
