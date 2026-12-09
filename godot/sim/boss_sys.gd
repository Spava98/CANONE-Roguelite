class_name BossSys
## Boss guidati dai dati: fasi, attacchi ("verbi") e movimento (src/game/sim/boss.ts).


## Parametro numerico di un attacco (0 se manca).
static func ap(a: Dictionary, k: String) -> float:
	var v = a.get(k)
	return float(v) if (v is float or v is int) else 0.0


## Resto intero come `%` di JavaScript sui valori usati qui: con divisore 0 non scatta mai.
static func _hits(k: int, every: int, count: int) -> bool:
	return every != 0 and k % every == 0 and float(k) / every < count


static func _shoot(w: World, x: float, y: float, ang: float, speed: float, damage: float) -> void:
	Combat.add_shot(w, {"x": x, "y": y, "vx": cos(ang) * speed, "vy": sin(ang) * speed, "damage": damage, "life": 420})


static func _ring(w: World, x: float, y: float, n: int, offset: float, speed: float, damage: float) -> void:
	for i in n:
		_shoot(w, x, y, offset + (float(i) / n) * TAU, speed, damage)


## Distanza del punto dal segmento (raggio rotante).
static func _seg_dist(px: float, py: float, x0: float, y0: float, x1: float, y1: float) -> float:
	var vx := x1 - x0
	var vy := y1 - y0
	var l2 := vx * vx + vy * vy
	if l2 == 0:
		l2 = 1
	var k := MathX.clampf64(((px - x0) * vx + (py - y0) * vy) / l2, 0, 1)
	return MathX.hypot(px - (x0 + vx * k), py - (y0 + vy * k))


## Fila di zone d'attacco lungo un segmento (pentagramma, croce, pagine).
static func _hazard_line(w: World, x0: float, y0: float, x1: float, y1: float, r: float, warn: int, damage: float) -> void:
	var len := MathX.hypot(x1 - x0, y1 - y0)
	var n := maxi(1, int(floor(len / (r * 1.9))))
	for i in n + 1:
		EnvSys.add_hazard(w, "pipe", x0 + ((x1 - x0) * i) / n, y0 + ((y1 - y0) * i) / n, r, warn, 6, damage)


static func _summon(w: World, e: Enemy, def: Dictionary, count: int) -> void:
	var ids: Array = def.get("summons", [])
	if ids.is_empty():
		return
	for i in count:
		var d = GameData.ENEMIES.get(ids[i % ids.size()])
		if d == null:
			continue
		var a: float = (float(i) / count) * TAU + w.rng.combat.range_f(0, 0.6)
		var x := MathX.clampf64(e.x + cos(a) * 30, SimConst.ARENA_X0 + 12, SimConst.ARENA_X1 - 12)
		var y := MathX.clampf64(e.y + sin(a) * 30, SimConst.ARENA_Y0 + 12, SimConst.ARENA_Y1 - 12)
		w.spawns.append({"def": d, "x": x, "y": y, "t": 30, "depth": w.depth, "parentId": e.id, "elite": null, "hpMul": 0.7})
	w.emit({"type": "summon", "x": e.x, "y": e.y})


## Ingresso in una nuova fase: si ripulisce il campo e si applicano gli effetti della fase.
static func _enter_phase(w: World, e: Enemy, b: BossState, def: Dictionary, idx: int) -> void:
	var ph: Dictionary = def.phases[idx]
	b.phase = idx + 1
	b.attack = ""
	b.transition = int(def.transition)
	b.next = 30
	EnvSys.clear_hazards(w)
	for pr in w.projectiles:
		if not pr.friendly:
			pr.dead = true
	b.beam = null
	b.orbit = []
	for fx in ph.get("enter", []):
		match fx:
			"flood":
				# La navata si allaga: onde periodiche e due correnti che spingono verso il centro.
				w.wave_every = 330
				w.wave_timer = 170
				var h := SimConst.ARENA_Y1 - SimConst.ARENA_Y0
				w.currents.append({"x": SimConst.ARENA_X0, "y": SimConst.ARENA_Y0, "w": 70.0, "h": h, "dx": 1.0, "dy": 0.0, "strength": 34.0})
				w.currents.append({"x": SimConst.ARENA_X1 - 70, "y": SimConst.ARENA_Y0, "w": 70.0, "h": h, "dx": -1.0, "dy": 0.0, "strength": 34.0})
				w.flooded = true
			"summon":
				_summon(w, e, def, 3)
			"crumble":
				# Il pavimento cede: cinque buche, una ogni due secondi.
				EnvSys.schedule_pits(w, 5, int(def.transition) + 30, 120)
			"silence":
				# Tre zone di silenzio intermittenti fino alla fine dello scontro.
				for i in 3:
					var x: float = w.rng.combat.range_f(SimConst.ARENA_X0 + 50, SimConst.ARENA_X1 - 50)
					var y: float = w.rng.combat.range_f(SimConst.ARENA_Y0 + 50, SimConst.ARENA_Y1 - 50)
					w.silences.append({"x": x, "y": y, "r": 42.0, "period": 4, "offset": i * 2, "from": w.tick + int(def.transition), "until": INF})
	w.emit({"type": "bossPhase", "phase": b.phase, "x": e.x, "y": e.y, "banner": ph.get("bannerKey")})


## Movimento tra un attacco e l'altro. Ritorna [vx, vy].
static func _idle_move(w: World, e: Enemy, def: Dictionary) -> Array:
	var p := w.player
	var tx := e.x
	var ty := e.y
	if def.move == "float":
		# Galleggia tra il centro alto della stanza e il giocatore.
		tx = (SimConst.CENTER_X * 2 + p.x) / 3
		ty = minf(150, (SimConst.CENTER_Y - 40 + p.y * 0.5) / 1.5)
	elif def.move == "chase":
		tx = p.x
		ty = p.y
	else:
		tx = SimConst.CENTER_X
		ty = 92
	var mx := tx - e.x
	var my := ty - e.y
	var m := MathX.hypot(mx, my)
	var stop: float = e.def.radius + SimConst.PLAYER_R + 18 if def.move == "chase" else 4.0
	if m > stop:
		return [(mx / m) * e.def.speed, (my / m) * e.def.speed]
	return [0.0, 0.0]


## Aggiorna il boss e ritorna il movimento desiderato [vx, vy] in px/s.
static func update(w: World, e: Enemy) -> Array:
	var b: BossState = e.boss
	var def := b.def()
	var p := w.player
	var out := [0.0, 0.0]
	if b.phase < def.phases.size():
		var next_phase: Dictionary = def.phases[b.phase]
		if e.hp <= e.max_hp * next_phase.at:
			_enter_phase(w, e, b, def, b.phase)
	if b.transition > 0:
		b.transition -= 1
		e.state = "recover"
		return out
	var dx := p.x - e.x
	var dy := p.y - e.y
	var dist := MathX.hypot(dx, dy)
	if dist == 0:
		dist = 1
	var phase: Dictionary = def.phases[b.phase - 1]

	if b.attack == "":
		e.state = "idle"
		out = _idle_move(w, e, def)
		b.next -= 1
		if b.next <= 0:
			var pool: Array = phase.attacks.filter(func(a): return a != b.last)
			b.attack = w.rng.combat.pick(pool if not pool.is_empty() else phase.attacks)
			b.last = b.attack
			b.at = 0
			b.rep = 0
			b.hit = false
			b.aim_x = dx / dist
			b.aim_y = dy / dist
			b.tx = p.x
			b.ty = p.y
			b.angle = w.rng.combat.range_f(0, TAU)
			w.emit({"type": "windup", "x": e.x, "y": e.y, "ai": "boss"})
		return out

	var A: Dictionary = def.attacks[b.attack]
	# Il danno degli attacchi passa dal moltiplicatore del boss (curva di difficoltà, M7).
	var dmg_mul: float = def.get("damageMul", 1.0)
	var P := func(k: String) -> float:
		return MathX.jround(ap(A, k) * dmg_mul) if (k == "damage" or k == "bulletDamage" or k == "waveDamage") else ap(A, k)
	var Pi := func(k: String) -> int:
		return int(P.call(k))
	var windup := int(A.windup)
	b.at += 1
	var t := b.at
	var done := false
	match A.verb:
		"pipes":
			var cast: int = Pi.call("cast")
			var reps := maxi(1, Pi.call("repeats"))
			var gap: int = Pi.call("repeatGap")
			e.state = "windup" if t < cast else "act"
			var k := t - cast
			var g := maxi(1, gap)
			if k >= 0 and k % g == 0 and float(k) / g < reps:
				var n: int = Pi.call("count")
				EnvSys.add_hazard(w, "pipe", p.x, p.y, P.call("radius"), windup, Pi.call("act"), P.call("damage"))
				for i in range(1, n):
					var a: float = b.angle + (float(i) / (n - 1)) * TAU
					EnvSys.add_hazard(w, "pipe", p.x + cos(a) * P.call("spread"), p.y + sin(a) * P.call("spread"), P.call("radius"), windup, Pi.call("act"), P.call("damage"))
				b.angle += 0.6
			done = t >= cast + (reps - 1) * gap + windup + 24
		"fan":
			if t <= windup:
				e.state = "windup"
				if t < windup - 8:
					b.aim_x = dx / dist
					b.aim_y = dy / dist
			else:
				e.state = "act"
				var volleys: int = Pi.call("volleys")
				var gap: int = Pi.call("gap")
				var k := t - windup - 1
				if _hits(k, gap, volleys):
					var n: int = Pi.call("bullets")
					var spread: float = P.call("spread")
					var base := atan2(b.aim_y, b.aim_x)
					var off := spread / (n - 1) / 2 if (k / gap) % 2 == 1 else 0.0
					for i in n:
						_shoot(w, e.x, e.y, base - spread / 2 + (float(i) / (n - 1)) * spread + off, P.call("speed"), P.call("damage"))
					w.emit({"type": "shoot", "x": e.x, "y": e.y})
				done = k >= volleys * gap + 30
		"ring":
			if t == 1:
				EnvSys.add_hazard(w, "slam", e.x, e.y, P.call("radius"), windup, 6, P.call("damage"))
			if t < windup:
				e.state = "windup"
			else:
				e.state = "act"
				var n: int = Pi.call("ring")
				var rings := maxi(1, Pi.call("rings"))
				var rg: int = Pi.call("ringGap")
				var k := t - windup
				if _hits(k, rg, rings):
					_ring(w, e.x, e.y, n, b.angle + ((k / rg) % 2) * (PI / n), P.call("speed"), P.call("bulletDamage"))
					if k == 0:
						w.emit({"type": "slam", "x": e.x, "y": e.y, "r": P.call("radius")})
				done = k >= (rings - 1) * rg + 50
		"pull":
			if t == 1:
				EnvSys.add_hazard(w, "slam", e.x, e.y, P.call("radius"), windup, 8, P.call("damage"))
			if t < windup:
				e.state = "windup"
				if p.state != "dash":
					p.x -= (dx / dist) * (P.call("pull") / 60)
					p.y -= (dy / dist) * (P.call("pull") / 60)
					Combat.collide_arena(w, p, SimConst.PLAYER_R)
			else:
				e.state = "act"
				if t == windup:
					w.emit({"type": "slam", "x": e.x, "y": e.y, "r": P.call("radius")})
				done = t >= windup + 30
		"spiral":
			if t <= windup:
				e.state = "windup"
			else:
				e.state = "act"
				var k := t - windup
				var arms := maxi(1, Pi.call("arms"))
				var every: int = Pi.call("every")
				if every != 0 and k % every == 0 and k <= P.call("duration"):
					for i in arms:
						_shoot(w, e.x, e.y, b.angle + (float(i) / arms) * TAU, P.call("speed"), P.call("damage"))
					b.angle += P.call("step")
				done = k >= P.call("duration") + 20
		"flood":
			e.state = "windup" if t < windup else "act"
			if t == 1:
				EnvSys.spawn_wave(w, 1, P.call("waveDamage"))
			if t == 40:
				EnvSys.spawn_wave(w, -1, P.call("waveDamage"))
			if t == 30:
				for i in Pi.call("pipes"):
					var x: float = w.rng.combat.range_f(SimConst.ARENA_X0 + 20, SimConst.ARENA_X1 - 20)
					var y: float = w.rng.combat.range_f(SimConst.ARENA_Y0 + 20, SimConst.ARENA_Y1 - 20)
					EnvSys.add_hazard(w, "pipe", x, y, P.call("radius"), windup, 6, P.call("damage"))
			done = t >= 150
		"charge":
			# Ogni ripetizione: telegrafo (il primo lungo, poi `gap`), mira bloccata negli ultimi 8 tick, poi la corsa.
			var wind: int = windup if b.rep == 0 else Pi.call("gap")
			var run: int = Pi.call("ticks")
			if t <= wind:
				e.state = "windup"
				if t < wind - 8:
					b.aim_x = dx / dist
					b.aim_y = dy / dist
			else:
				e.state = "act"
				out = [b.aim_x * P.call("speed"), b.aim_y * P.call("speed")]
				if not b.hit and dist < e.def.radius + SimConst.PLAYER_R + 2 and Combat.hurt_player(w, P.call("damage"), b.aim_x, b.aim_y, e) > 0:
					b.hit = true
				var r: float = e.def.radius
				var wall := e.x <= SimConst.ARENA_X0 + r + 1 or e.x >= SimConst.ARENA_X1 - r - 1 or e.y <= SimConst.ARENA_Y0 + r + 1 or e.y >= SimConst.ARENA_Y1 - r - 1
				if t >= wind + run or (wall and t > wind + 4):
					if wall:
						w.emit({"type": "slam", "x": e.x, "y": e.y, "r": 18})
					b.rep += 1
					b.at = 0
					b.hit = false
					done = b.rep >= maxi(1, Pi.call("count"))
		"leap":
			# Il bersaglio è dove eri all'inizio: il cerchio a terra è il telegrafo.
			if t == 1:
				EnvSys.add_hazard(w, "slam", b.tx, b.ty, P.call("radius"), windup, 6, P.call("damage"))
			if t < windup:
				e.state = "windup"
			else:
				e.state = "act"
				if t == windup:
					e.x = MathX.clampf64(b.tx, SimConst.ARENA_X0 + e.def.radius, SimConst.ARENA_X1 - e.def.radius)
					e.px = e.x
					e.y = MathX.clampf64(b.ty, SimConst.ARENA_Y0 + e.def.radius, SimConst.ARENA_Y1 - e.def.radius)
					e.py = e.y
					if P.call("ring") > 0:
						_ring(w, e.x, e.y, Pi.call("ring"), b.angle, P.call("speed"), P.call("bulletDamage"))
					w.emit({"type": "slam", "x": e.x, "y": e.y, "r": P.call("radius")})
				done = t >= windup + 34
		"rain":
			e.state = "windup" if t < windup else "act"
			var n: int = Pi.call("count")
			var gap := maxi(1, Pi.call("gap"))
			if t >= 1 and _hits(t - 1, gap, n):
				var i := (t - 1) / gap
				# Il primo colpo cade sul giocatore, gli altri sparsi per l'arena.
				var x: float = p.x if i == 0 else w.rng.combat.range_f(SimConst.ARENA_X0 + 16, SimConst.ARENA_X1 - 16)
				var y: float = p.y if i == 0 else w.rng.combat.range_f(SimConst.ARENA_Y0 + 16, SimConst.ARENA_Y1 - 16)
				EnvSys.add_hazard(w, "pipe", x, y, P.call("radius"), windup, 6, P.call("damage"))
			done = t >= n * gap + windup + 20
		"toll":
			# Rintocchi: anelli d'urto dal boss, da attraversare con lo scatto.
			e.state = "windup" if t < windup else "act"
			var k := t - windup
			var gap := maxi(1, Pi.call("gap"))
			if k >= 0 and _hits(k, gap, Pi.call("count")):
				EnvSys.add_toll(w, e.x, e.y, P.call("damage"), P.call("speed"))
			done = k >= (Pi.call("count") - 1) * gap + 30
		"hush":
			# Zone di silenzio: compaiono subito come contorno e si attivano alla fine del telegrafo.
			e.state = "windup" if t < windup else "act"
			if t == 1:
				for i in maxi(1, Pi.call("count")):
					var x: float = p.x if i == 0 else w.rng.combat.range_f(SimConst.ARENA_X0 + 40, SimConst.ARENA_X1 - 40)
					var y: float = p.y if i == 0 else w.rng.combat.range_f(SimConst.ARENA_Y0 + 40, SimConst.ARENA_Y1 - 40)
					w.silences.append({"x": x, "y": y, "r": P.call("radius"), "period": 0, "offset": 0, "from": w.tick + windup, "until": w.tick + windup + P.call("duration")})
			done = t >= windup + 20
		"summon":
			e.state = "windup" if t < windup else "act"
			if t == windup:
				_summon(w, e, def, Pi.call("count"))
			done = t >= windup + 30
		"beam":
			# Raggio che ruota come una lancetta: parte di lato rispetto a te e ti spazza addosso.
			var dur: float = P.call("duration")
			var len: float = P.call("length")
			if len == 0:
				len = 260
			if t == 1:
				b.side = 1 if w.rng.combat.chance(0.5) else -1
				b.angle = atan2(dy, dx) - (b.side * P.call("sweep")) / 2
			if t <= windup:
				e.state = "windup"
				b.beam = {"ang": b.angle, "len": len, "on": false}
			else:
				e.state = "act"
				var k := t - windup
				var ang: float = b.angle + b.side * P.call("sweep") * (k / dur)
				b.beam = {"ang": ang, "len": len, "on": true}
				var x1 := e.x + cos(ang) * len
				var y1 := e.y + sin(ang) * len
				if p.state != "dash" and _seg_dist(p.x, p.y, e.x, e.y, x1, y1) < 5 + SimConst.PLAYER_R:
					Combat.hurt_player(w, P.call("damage"), cos(ang + PI / 2), sin(ang + PI / 2), e)
				if k >= dur:
					b.beam = null
					done = true
		"wall":
			# Un muro di note avanza da un lato all'altro: si passa solo dal varco, che cambia a ogni muro.
			e.state = "windup" if t < windup else "act"
			if t == 1:
				b.side = 1 if p.x < SimConst.CENTER_X else -1
			var every := maxi(1, Pi.call("every"))
			var k := t - windup
			if k >= 0 and _hits(k, every, Pi.call("count")):
				var gap_h: float = P.call("gap")
				b.gap_y = w.rng.combat.range_f(SimConst.ARENA_Y0 + gap_h, SimConst.ARENA_Y1 - gap_h)
				var x := SimConst.ARENA_X0 + 4 if b.side > 0 else SimConst.ARENA_X1 - 4
				var y := SimConst.ARENA_Y0 + 4
				var spacing: float = P.call("spacing")
				while y < SimConst.ARENA_Y1:
					if absf(y - b.gap_y) >= gap_h / 2:
						Combat.add_shot(w, {"x": x, "y": y, "vx": b.side * P.call("speed"), "vy": 0.0, "damage": P.call("damage"), "life": 600, "r": 3.0})
					y += spacing
				w.emit({"type": "shoot", "x": x, "y": SimConst.CENTER_Y})
			done = k >= (Pi.call("count") - 1) * every + 40
		"orbit":
			# Proiettili che girano attorno al boss, poi partono tutti insieme verso l'esterno.
			var n: int = Pi.call("count")
			var r: float = P.call("radius")
			var hold: int = Pi.call("hold")
			if t <= windup:
				e.state = "windup"
			else:
				e.state = "act"
				var k := t - windup
				if k == 1:
					b.orbit = []
					for i in n:
						b.orbit.append(Combat.add_shot(w, {"x": e.x, "y": e.y, "vx": 0.0, "vy": 0.0, "damage": P.call("damage"), "life": hold + 400}))
				var spin: float = b.angle + k * P.call("spin")
				for i in b.orbit.size():
					var pr: Projectile = b.orbit[i]
					if pr.dead:
						continue
					var a: float = spin + (float(i) / n) * TAU
					if k < hold:
						var rr := minf(r, (k / 20.0) * r)
						pr.px = pr.x
						pr.py = pr.y
						pr.x = e.x + cos(a) * rr
						pr.y = e.y + sin(a) * rr
					elif k == hold:
						pr.vx = cos(a) * P.call("speed")
						pr.vy = sin(a) * P.call("speed")
				if k == hold:
					w.emit({"type": "shoot", "x": e.x, "y": e.y})
				if k >= hold + 20:
					b.orbit = []
					done = true
		"staff":
			# Pentagramma: cinque corsie orizzontali, alcune si accendono; quella libera cambia a ogni battuta.
			e.state = "windup" if t < windup else "act"
			var every := maxi(1, Pi.call("every"))
			var k := t - 1
			if _hits(k, every, Pi.call("count")):
				var lanes := 5
				var h := (SimConst.ARENA_Y1 - SimConst.ARENA_Y0) / (lanes + 1)
				var safe: int = w.rng.combat.int_below(lanes)
				var safe2: int = (safe + 2 + w.rng.combat.int_below(2)) % lanes
				for i in lanes:
					if i == safe or (P.call("free") > 1 and i == safe2):
						continue
					var y := SimConst.ARENA_Y0 + h * (i + 1)
					_hazard_line(w, SimConst.ARENA_X0 + 10, y, SimConst.ARENA_X1 - 10, y, P.call("radius"), windup, P.call("damage"))
			done = k >= (Pi.call("count") - 1) * every + windup + 20
		"mirror":
			# Specchio: compare dalla parte opposta della stanza rispetto a te e ti risponde con un ventaglio.
			var gap: int = Pi.call("gap")
			var k := t % gap if gap != 0 else -1
			if k == 1:
				b.tx = MathX.clampf64(SimConst.CENTER_X * 2 - p.x, SimConst.ARENA_X0 + 20, SimConst.ARENA_X1 - 20)
				b.ty = MathX.clampf64(SimConst.CENTER_Y * 2 - p.y, SimConst.ARENA_Y0 + 20, SimConst.ARENA_Y1 - 20)
				EnvSys.add_hazard(w, "emerge", b.tx, b.ty, e.def.radius + 4, maxi(21, gap - 12), 4, 0)
			e.state = "windup" if k < gap - 12 else "act"
			if k == gap - 12:
				e.x = b.tx
				e.px = b.tx
				e.y = b.ty
				e.py = b.ty
				var n: int = Pi.call("bullets")
				var base := atan2(p.y - e.y, p.x - e.x)
				for i in n:
					_shoot(w, e.x, e.y, base - P.call("spread") / 2 + (float(i) / maxi(1, n - 1)) * P.call("spread"), P.call("speed"), P.call("damage"))
				w.emit({"type": "shoot", "x": e.x, "y": e.y})
			done = t >= gap * Pi.call("count") + 10
		"teleport":
			# Tre cerchi dove potrebbe ricomparire; ricompare nel primo (vicino a te) con un anello di colpi.
			var gap: int = Pi.call("gap")
			var k := t % gap if gap != 0 else -1
			if k == 1:
				var a: float = w.rng.combat.range_f(0, TAU)
				b.tx = MathX.clampf64(p.x + cos(a) * 46, SimConst.ARENA_X0 + 20, SimConst.ARENA_X1 - 20)
				b.ty = MathX.clampf64(p.y + sin(a) * 46, SimConst.ARENA_Y0 + 20, SimConst.ARENA_Y1 - 20)
				EnvSys.add_hazard(w, "slam", b.tx, b.ty, P.call("radius"), maxi(21, gap - 10), 6, P.call("damage"))
				for i in 2:
					var hx: float = w.rng.combat.range_f(SimConst.ARENA_X0 + 30, SimConst.ARENA_X1 - 30)
					var hy: float = w.rng.combat.range_f(SimConst.ARENA_Y0 + 30, SimConst.ARENA_Y1 - 30)
					EnvSys.add_hazard(w, "emerge", hx, hy, P.call("radius"), maxi(21, gap - 10), 2, 0)
			e.state = "windup" if k < gap - 10 else "act"
			if k == gap - 10:
				e.x = b.tx
				e.px = b.tx
				e.y = b.ty
				e.py = b.ty
				_ring(w, e.x, e.y, Pi.call("ring"), b.angle + t, P.call("speed"), P.call("bulletDamage"))
				w.emit({"type": "slam", "x": e.x, "y": e.y, "r": P.call("radius")})
			done = t >= gap * Pi.call("count") + 10
		"pages":
			# Pagine che si voltano: una fascia di colpi attraversa la stanza colonna per colonna, con un varco.
			e.state = "windup" if t < windup else "act"
			if t == 1:
				b.side = -1 if p.x < SimConst.CENTER_X else 1
				b.gap_y = w.rng.combat.range_f(SimConst.ARENA_Y0 + 40, SimConst.ARENA_Y1 - 40)
			var every := maxi(1, Pi.call("every"))
			var cols: int = Pi.call("columns")
			var k := t - 1
			if _hits(k, every, cols):
				var i := k / every
				var step := (SimConst.ARENA_X1 - SimConst.ARENA_X0 - 28) / (cols - 1)
				var x := SimConst.ARENA_X0 + 14 + i * step if b.side > 0 else SimConst.ARENA_X1 - 14 - i * step
				# Il varco scende piano, come il bordo della pagina.
				var gy := b.gap_y + sin(i * 0.5) * 30
				var y := SimConst.ARENA_Y0 + 12
				while y < SimConst.ARENA_Y1 - 6:
					if absf(y - gy) >= P.call("gap") / 2:
						EnvSys.add_hazard(w, "pipe", x, y, P.call("radius"), windup, 6, P.call("damage"))
					y += P.call("radius") * 1.9
			done = k >= (cols - 1) * every + windup + 20
		"cross":
			# Rintocchi a croce sotto di te: prima dritta, poi diagonale, alternate.
			e.state = "windup" if t < windup else "act"
			var every := maxi(1, Pi.call("every"))
			var k := t - 1
			if _hits(k, every, Pi.call("count")):
				var diag := (k / every) % 2 == 1
				var L: float = P.call("length")
				var r: float = P.call("radius")
				var cx := p.x
				var cy := p.y
				if not diag:
					_hazard_line(w, cx - L, cy, cx + L, cy, r, windup, P.call("damage"))
					_hazard_line(w, cx, cy - L, cx, cy + L, r, windup, P.call("damage"))
				else:
					var d := L * 0.72
					_hazard_line(w, cx - d, cy - d, cx + d, cy + d, r, windup, P.call("damage"))
					_hazard_line(w, cx - d, cy + d, cx + d, cy - d, r, windup, P.call("damage"))
			done = k >= (Pi.call("count") - 1) * every + windup + 20
		"homing":
			# Note che cercano: partono lente a ventaglio e piegano verso di te per un po', poi tirano dritto.
			if t <= windup:
				e.state = "windup"
			else:
				e.state = "act"
				var k := t - windup
				var every := maxi(1, Pi.call("every"))
				if k % every == 1 and k / every < Pi.call("volleys"):
					var n: int = Pi.call("count")
					var base := atan2(dy, dx) + PI
					for i in n:
						var a := base - 1.2 + (float(i) / maxi(1, n - 1)) * 2.4
						Combat.add_shot(w, {"x": e.x, "y": e.y, "vx": cos(a) * P.call("speed"), "vy": sin(a) * P.call("speed"), "damage": P.call("damage"), "life": 420, "home": P.call("turn"), "homeT": P.call("homeTicks")})
					w.emit({"type": "shoot", "x": e.x, "y": e.y})
				done = k >= Pi.call("volleys") * every + 30
	if done:
		b.attack = ""
		b.next = int(MathX.jround(phase.idle * w.rules.bossIdle))
		e.state = "idle"
	return out
