class_name BossSys
## Boss guidati dai dati: fasi, attacchi ("verbi") e movimento (src/game/sim/boss.ts).


## Parametro numerico di un attacco (0 se manca).
static func ap(a: Dictionary, k: String) -> float:
	var v = a.get(k)
	return float(v) if (v is float or v is int) else 0.0


## Resto intero come `%` di JavaScript sui valori usati qui: con divisore 0 non scatta mai.
static func _hits(k: int, every: int, count: int) -> bool:
	return every != 0 and k % every == 0 and float(k) / every < count


static func _shoot(w: World, x: float, y: float, ang: float, speed: float, damage: float, look := "", r := 3.0) -> void:
	Combat.add_shot(w, {"x": x, "y": y, "vx": cos(ang) * speed, "vy": sin(ang) * speed, "damage": damage, "life": 420, "look": look, "r": r})


static func _ring(w: World, x: float, y: float, n: int, offset: float, speed: float, damage: float, look := "", r := 3.0, from := 0.0) -> void:
	for i in n:
		var a := offset + (float(i) / n) * TAU
		_shoot(w, x + cos(a) * from, y + sin(a) * from, a, speed, damage, look, r)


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


## Indice della pozza benedetta (def.pools) più vicina al punto, saltando `skip`.
## Con `within` > 0 ritorna -1 se nessuna pozza è entro quella distanza.
static func _nearest_pool(def: Dictionary, x: float, y: float, skip: int, within := 0.0) -> int:
	var best := -1
	var bd := INF
	for i in def.pools.size():
		if i == skip:
			continue
		var d := MathX.hypot(def.pools[i][0] - x, def.pools[i][1] - y)
		if d < bd:
			bd = d
			best = i
	if within > 0 and bd > within:
		return -1
	return best


## Le gocce ferme della Scia che è ora di far schizzare: due per goccia, perpendicolari alla corsa.
static func _burst_trail(w: World, b: BossState) -> void:
	var keep := []
	for d in b.trail:
		if d.t > w.tick:
			keep.append(d)
			continue
		for sgn in [-1.0, 1.0]:
			Combat.add_shot(w, {"x": d.x, "y": d.y, "vx": -d.ay * sgn * d.speed, "vy": d.ax * sgn * d.speed, "damage": d.damage, "life": 420, "look": d.look})
	b.trail = keep


## Ingresso in una nuova fase: si ripulisce il campo e si applicano gli effetti della fase.
static func _enter_phase(w: World, e: Enemy, b: BossState, def: Dictionary, idx: int) -> void:
	var ph: Dictionary = def.phases[idx]
	b.phase = idx + 1
	b.attack = ""
	b.transition = int(ph.get("transition", def.transition))
	b.next = 30
	b.slot = 0
	b.chain = ""
	b.spent = 0
	b.form = int(ph.get("form", b.phase))
	EnvSys.clear_hazards(w)
	for pr in w.projectiles:
		if not pr.friendly:
			pr.dead = true
	b.beam = null
	b.orbit = []
	b.trail = []
	b.keys = []
	if def.has("sow"):
		Ottonaio.hush(w, b, b.transition + 60)
	if def.has("signal"):
		Trombettiere.fall(w, e, b)
	if def.has("air"):
		Ventilabro.fall(w, e, b, def)
	if def.has("beat"):
		Timpanista.fall(b)
	if def.has("march"):
		Fanfara.fall(w, e, b, def)
	if def.has("hall"):
		Bibliotecario.fall(w, e, b, def)
	if def.has("thread"):
		Rilegatore.fall(w, b)
	if def.has("page"):
		Palinsesto.fall(w, b)
	if def.has("copyist"):
		Amanuense.fall(w, b)
	if def.has("index"):
		Indice.fall(w, b)
	if def.has("yoke"):
		Campanone.fall(w, b)
	if def.has("balance"):
		Contrappeso.fall(w, e, b)
	if def.has("tune"):
		Carillonista.fall(w, b)
	if def.has("dial"):
		Orologio.fall(w, b)
	if def.has("bells"):
		Scampanio.fall(w, e, b)
	if def.has("heldNote"):
		Silenzio.fall(w, b)
	if def.has("firstVoice"):
		PrimaVoce.fall(w, b)
	for fx in ph.get("enter", []):
		match fx:
			"channels":
				# Ottone fuso: il crogiolo si rovescia e il metallo comincia a correre nei canali.
				b.channels_t0 = int(ceil(float(w.tick + b.transition) / T.beat_ticks) + def.channels.period - def.channels.warn - def.channels.full) * T.beat_ticks
			"mould":
				# Lo stampo: i canali si raffreddano, le canne tornano sei.
				b.channels_t0 = -1
				Ottonaio.top_up(w, b, def, 80)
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
			"dim":
				# Sott'acqua: la stanza si spegne, fanno luce solo le canne e i proiettili.
				b.dark = true
			"rise", "sink":
				pass  # Solo animazione: il boss si stacca dalla consolle / affonda e riemerge.
			"lament":
				# Cantoria: il soprano cade in acqua alla sinistra del balcone; da lì canterà il lamento.
				b.lament_on = true
				b.lament_x = MathX.clampf64(e.x + float(def.choir[0][0]), SimConst.ARENA_X0 + 12, SimConst.ARENA_X1 - 12)
				b.lament_y = MathX.clampf64(e.y + 30, SimConst.ARENA_Y0 + 12, SimConst.ARENA_Y1 - 12)
				b.lament_t0 = w.tick + int(ph.get("transition", def.transition))
			"stalls":
				# Responsorio: gli stalli del coro (punti fissi in def.stalls) salgono lungo le pareti.
				b.stalls_on = true
			"staff":
				# Dies irae: il rigo si incide sul pavimento; gli stalli tacciono.
				b.stalls_on = false
				b.staff_on = true
			"pools":
				# Il fonte trabocca: le pozze benedette (punti fissi in def.pools) compaiono nella stanza.
				b.pools_on = true
			"dry":
				# Acqua viva: le pozze si prosciugano, la stanza si riempie di riflessi.
				b.pools_on = false
				b.shine = true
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


## Quanto si muove il boss mentre attacca, per verbo (1 = come tra un attacco e l'altro; un attacco lo cambia con
## `drift`). I verbi che non ci sono lo tengono fermo: colpi a terra attorno a lui, cariche, balzi, raggi.
const DRIFT := {
	"pipes": 0.8, "rows": 0.6, "fan": 0.5, "flood": 0.8, "rain": 0.9, "toll": 0.4, "hush": 1.0, "summon": 0.6, "wall": 0.9,
	"orbit": 0.6, "staff": 0.9, "pages": 0.9, "cross": 1.0, "fugue": 0.4, "keys": 0.9, "held": 0.3, "spiral": 0.35,
	"sprinkle": 0.5, "glissando": 0.4, "pools": 1.0, "melisma": 0.5, "respond": 0.6, "cadence": 0.9, "boomerang": 0.7,
	"voice": 0.9, "voices": 0.8, "homing": 0.7, "plant": 0.7,
}
## Durante la carica rallenta: la mira e la posa restano leggibili.
const DRIFT_WINDUP := 0.6


## Velocità verso un punto, senza superarlo in un tick.
static func _toward(e: Enemy, tx: float, ty: float, speed: float) -> Array:
	var mx := tx - e.x
	var my := ty - e.y
	var m := MathX.hypot(mx, my)
	if m < 0.05:
		return [0.0, 0.0]
	var v := minf(speed, m * 60.0)
	return [mx / m * v, my / m * v]


## Movimento del boss: lo decide ciò che rappresenta. Chi è legato a un oggetto (l'angelo nel fonte, il libro sul leggio,
## una campana appesa) sta fermo finché non se ne stacca; chi è libero non si ferma mai fuori dagli attacchi che lo
## inchiodano. `k` rallenta (DRIFT). Ritorna [vx, vy].
## I percorsi avanzano in pixel (`b.roam`), quindi velocità e forma sono indipendenti.
##   console: legato al suo posto (def.home). anchor: legato al centro alto della stanza.
##   still: si sposta solo con gli attacchi (Acquasantiera in fase 2: il Tuffo da una pozza all'altra).
##   rail: avanti e indietro su una rotaia (def.rail = [x0, x1, y]): l'Organaro sulla panca, da un capo all'altro della tastiera.
##   parade: la strada della Fanfara (sim/fanfara.gd). aisles: i corridoi del Gran Bibliotecario (sim/bibliotecario.gd).
##   limp: si trascina verso di te, un passo lungo e uno corto (sim/scampanio.gd).
##   float: un otto largo per la stanza, spostato verso il giocatore (`roam` = [cx, cy, ax, ay], della fase o del boss).
##   chase: ti raggiunge e poi ti gira attorno.
static func _idle_move(w: World, e: Enemy, def: Dictionary, phase: Dictionary, k := 1.0) -> Array:
	var p := w.player
	var b: BossState = e.boss
	var move: String = phase.get("move", def.move)
	var speed: float = e.def.speed * phase.get("speedMul", 1.0) * k
	if speed <= 0:
		return [0.0, 0.0]
	match move:
		"still", "parade", "aisles", "choir":
			return [0.0, 0.0]  # `parade` e `aisles`: li muove il loro modulo, sulla strada e nei corridoi.
		"limp":
			return Scampanio.limp(w, e, b, speed)
		"console":
			return _toward(e, def.home[0], def.home[1], speed)
		"bench":
			# L'Ottonaio al banco: va dove gli serve per il prossimo attacco, incudine o crogiolo.
			return _toward(e, Ottonaio.bench_x(b, def, phase), def.bench.y, speed)
		"anchor":
			return _toward(e, SimConst.CENTER_X, 92.0, speed)
		"rail":
			var rail: Array = def.rail
			var half := maxf(1.0, (rail[1] - rail[0]) / 2.0)
			b.roam += speed / 60.0
			return _toward(e, (rail[0] + rail[1]) / 2.0 + half * sin(b.roam / half), rail[2], speed * 1.5)
		"chase":
			speed *= 1.3
			var mx := p.x - e.x
			var my := p.y - e.y
			var m := maxf(1.0, MathX.hypot(mx, my))
			# `orbit`: la distanza a cui gira (il Trombettiere fa la sentinella da lontano).
			var stop: float = phase.get("orbit", e.def.radius + SimConst.PLAYER_R + 18)
			if m > stop * 1.7:
				return [mx / m * speed, my / m * speed]
			# Vicino: gira attorno, cambiando verso ogni tanto; si stringe o si allarga verso la distanza giusta.
			b.roam += speed / 60.0
			var turn := 1.0 if fposmod(b.roam, 240.0) < 120.0 else -1.0
			var radial := clampf((m - stop) / stop, -1.0, 1.0)
			var vx := -my / m * turn + mx / m * radial
			var vy := mx / m * turn + my / m * radial
			var n := maxf(1.0, MathX.hypot(vx, vy))
			return [vx / n * speed, vy / n * speed]
	var path: Array = phase.get("roam", def.get("roam", [SimConst.CENTER_X, 104.0, 120.0, 30.0]))
	speed *= 1.8
	b.roam += speed / 60.0
	var u: float = b.roam / sqrt(path[2] * path[2] + 4.0 * path[3] * path[3])
	var tx: float = path[0] + path[2] * sin(u) + (p.x - path[0]) * 0.2
	var ty: float = path[1] + path[3] * sin(2.0 * u) + (p.y - path[1]) * 0.15
	return _toward(e, tx, ty, speed * 1.4)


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
	if not b.trail.is_empty():
		_burst_trail(w, b)
	if not b.keys.is_empty():
		_launch_keys(w, b)
	if def.has("sow"):
		Ottonaio.update(w, b, def)
	if def.has("signal"):
		Trombettiere.update(w, e, b)
	if def.has("air"):
		Ventilabro.update(w, e, b, def)
	if def.has("beat"):
		Timpanista.update(w, e, b, def)
	if def.has("march"):
		Fanfara.update(w, e, b, def)
	if def.has("hall"):
		Bibliotecario.update(w, e, b, def)
		if e.dead:
			return out  # Il libro rotto gli ha tolto l'ultima vita.
	if def.has("thread"):
		Rilegatore.update(w, e, b, def)
	if def.has("page"):
		Palinsesto.update(w, e, b, def)
	if def.has("copyist"):
		Amanuense.update(w, e, b, def)
	if def.has("index"):
		Indice.update(w, e, b, def)
	if def.has("yoke"):
		Campanone.update(w, e, b, def)
	if def.has("balance"):
		Contrappeso.update(w, e, b, def)
	if def.has("tune"):
		Carillonista.update(w, e, b, def)
	if def.has("dial"):
		Orologio.update(w, e, b, def)
	if def.has("bells"):
		Scampanio.update(w, e, b, def)
	if def.has("heldNote"):
		Silenzio.update(w, e, b, def)
	if def.has("firstVoice"):
		PrimaVoce.update(w, e, b, def)
	if b.lament_on and b.transition <= 0 and def.has("lament"):
		# Cantoria, fase 2: la voce caduta canta dall'acqua ogni `every` tick, fuori dal ciclo.
		var L: Dictionary = def.lament
		if (w.tick - b.lament_t0) % int(L.every) == int(L.every) - 1:
			var base := atan2(p.y - b.lament_y, p.x - b.lament_x)
			var n := int(L.bullets)
			for i in n:
				_shoot(w, b.lament_x, b.lament_y, base - float(L.spread) / 2 + float(L.spread) * i / maxi(1, n - 1), float(L.speed), MathX.jround(float(L.damage) * def.get("damageMul", 1.0)), def.get("look", ""))
			w.emit({"type": "shoot", "x": b.lament_x, "y": b.lament_y})
	if b.transition > 0:
		b.transition -= 1
		e.state = "recover"
		return out
	if b.spent > 0:
		# Sfinito dopo un attacco pesante: fermo, si colpisce senza rischi.
		b.spent -= 1
		if b.spent == 0:
			b.read = false
			Trophies.rise(w, e, b)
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
		out = Amanuense.idle(w, e, b, phase) if def.has("copyist") else _idle_move(w, e, def, phase)
		if (def.has("sow") and phase.get("move", def.move) != "bench") or def.has("signal"):
			out = Ottonaio.around(w, e, out)
		b.next -= 1
		if b.next <= 0 and not (def.has("bench") and Ottonaio.must_walk(e, b, def, phase)):
			if b.chain != "":
				b.attack = b.chain
				b.chain = ""
			elif phase.has("cycle"):
				# Boss rifatti: ciclo della fase; una casella con più attacchi ne sceglie uno (mai lo stesso di prima).
				var slot = phase.cycle[b.slot % phase.cycle.size()]
				b.slot += 1
				if def.has("signal") and slot is String and Trombettiere.full(w, e, def.attacks[slot]):
					# Reclute al completo: niente Adunata, si parte subito.
					slot = phase.cycle[b.slot % phase.cycle.size()]
					b.slot += 1
				if slot is Array:
					var opts: Array = slot.filter(func(a): return a != b.last)
					b.attack = w.rng.combat.pick(opts if not opts.is_empty() else slot)
				else:
					b.attack = slot
			else:
				var pool: Array = phase.attacks.filter(func(a): return a != b.last)
				b.attack = w.rng.combat.pick(pool if not pool.is_empty() else phase.attacks)
			if b.attack == "strumento":
				b.attack = PrimaVoce.next_part(w, b)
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
		"plant", "pour", "quench", "scale":
			done = Ottonaio.verb(w, e, b, def, A, t)
		"rally", "breath", "ricochet":
			var step := Trombettiere.verb(w, e, b, A, t)
			out = [step[0], step[1]]
			done = step[2]
		"inhale", "blow", "gusts", "vortex", "valves", "ances", "apnea":
			done = Ventilabro.verb(w, e, b, def, A, t)
		"halves", "double", "roll", "stomp":
			done = Timpanista.verb(w, e, b, def, A, t)
		"volley", "countermarch", "dacapo", "crossing", "tread", "muster", "bassdrum", "lastcall":
			done = Fanfara.verb(w, e, b, def, A, t)
		"shush", "recall_cards", "drawers", "seize", "patrol", "shout", "outcry":
			done = Bibliotecario.verb(w, e, b, def, A, t)
		"sew", "thimble", "stitch", "web":
			var sewn := Rilegatore.verb(w, e, b, def, A, t)
			out = [sewn[0], sewn[1]]
			done = sewn[2]
		"trace", "copy", "spill", "hum":
			var pen := Amanuense.verb(w, e, b, def, A, t)
			out = [pen[0], pen[1]]
			done = pen[2]
		"point", "stamp", "refer", "forbid", "enlist", "errata", "seealso":
			done = Indice.verb(w, e, b, def, A, t)
		"peal", "clapper", "swoop", "tumble", "sevendays", "unheard", "counterpeal":
			done = Campanone.verb(w, e, b, def, A, t)
		"sway", "twins", "plumb", "yank":
			done = Contrappeso.verb(w, e, b, def, A, t)
		"tune", "notes", "hops":
			done = Carillonista.verb(w, e, b, def, A, t)
		"needles", "rewind", "hand", "dash_hours", "midnight", "thirteen":
			done = Orologio.verb(w, e, b, def, A, t)
		"change", "waves", "stagger", "await":
			done = Scampanio.verb(w, e, b, def, A, t)
		"drone", "bend", "crown", "fermata", "shade", "memories", "breathe":
			done = Silenzio.verb(w, e, b, def, A, t)
		"fork", "harp", "chime", "pulse", "reflect", "offer", "follow", "call", "quartet":
			var sung := PrimaVoce.verb(w, e, b, def, A, t)
			out = [sung[0], sung[1]]
			done = sung[2]
		"leaf", "line", "blots", "rewrite", "twodrafts", "song":
			done = Palinsesto.verb(w, e, b, def, A, t)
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
						_shoot(w, e.x, e.y, base - spread / 2 + (float(i) / (n - 1)) * spread + off, P.call("speed"), P.call("damage"), A.get("look", ""))
					w.emit({"type": "shoot", "x": e.x, "y": e.y})
				done = k >= volleys * gap + 30
		"ring":
			# Con `on` lo schianto è su un oggetto del boss (l'incudine); `from`: da che distanza partono i proiettili.
			var cx: float = def[A.on][0] if A.has("on") else e.x
			var cy: float = def[A.on][1] if A.has("on") else e.y
			if t == 1:
				EnvSys.add_hazard(w, "slam", cx, cy, P.call("radius"), windup, 6, P.call("damage"))
			if t < windup:
				e.state = "windup"
			else:
				e.state = "act"
				var n: int = Pi.call("ring")
				var rings := maxi(1, Pi.call("rings"))
				var rg: int = Pi.call("ringGap")
				var k := t - windup
				if _hits(k, rg, rings):
					_ring(w, cx, cy, n, b.angle + ((k / rg) % 2) * (PI / n), P.call("speed"), P.call("bulletDamage"), A.get("look", ""), A.get("bulletR", 3.0), P.call("from"))
					if k == 0:
						w.emit({"type": "slam", "x": cx, "y": cy, "r": P.call("radius")})
						if P.call("wave") > 0:
							# Il pedale solleva un'onda che parte dal tuo lato della stanza.
							EnvSys.spawn_wave(w, 1 if p.x < SimConst.CENTER_X else -1, P.call("bulletDamage"))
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
						_shoot(w, e.x, e.y, b.angle + (float(i) / arms) * TAU, P.call("speed"), P.call("damage"), A.get("look", ""))
					# Toccata: il verso della spirale si inverte ogni `flip` tick.
					var flip: int = Pi.call("flip")
					b.angle += P.call("step") * (-1.0 if flip > 0 and (k / flip) % 2 == 1 else 1.0)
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
			if t == 1 and A.get("pool", 0) > 0:
				# Tuffo: riemerge dalla pozza più vicina a te (mai quella in cui è già).
				var pi := _nearest_pool(def, p.x, p.y, _nearest_pool(def, e.x, e.y, -1, 6.0))
				b.tx = def.pools[pi][0]
				b.ty = def.pools[pi][1]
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
						_ring(w, e.x, e.y, Pi.call("ring"), b.angle, P.call("speed"), P.call("bulletDamage"), A.get("look", ""))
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
				EnvSys.add_hazard(w, A.get("kind", "pipe"), x, y, P.call("radius"), windup, 6, P.call("damage"))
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
				var cnt: int = Pi.call("count")
				if A.has("max"):
					# Tetto: non più di `max` evocati vivi (o in arrivo) alla volta.
					var alive := w.enemies.filter(func(o): return o.parent_id == e.id and not o.dead).size() + w.spawns.filter(func(s2): return s2.parentId == e.id).size()
					cnt = mini(cnt, maxi(0, Pi.call("max") - alive))
				if A.get("fromStalls", 0) > 0 and def.has("stalls"):
					# Il coro annegato esce dagli stalli lungo le pareti.
					var ids: Array = def.get("summons", [])
					for i in cnt:
						var st: Array = def.stalls[i % def.stalls.size()]
						var d = GameData.ENEMIES.get(ids[i % ids.size()])
						if d != null:
							w.spawns.append({"def": d, "x": float(st[0]) + (16.0 if st[0] < SimConst.CENTER_X else -16.0), "y": float(st[1]) + (i / 2) * 20 - 10, "t": 30, "depth": w.depth, "parentId": e.id, "elite": null, "hpMul": 0.7})
					if cnt > 0:
						w.emit({"type": "summon", "x": e.x, "y": e.y})
				elif cnt > 0:
					_summon(w, e, def, cnt)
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
						b.orbit.append(Combat.add_shot(w, {"x": e.x, "y": e.y, "vx": 0.0, "vy": 0.0, "damage": P.call("damage"), "life": hold + 400 + n * Pi.call("stagger"), "look": A.get("look", ""), "r": A.get("bulletR", 3.0)}))
				var spin: float = b.angle + k * P.call("spin")
				# Con `stagger` le pagine partono una alla volta verso di te, le altre continuano a girare.
				var stagger: int = Pi.call("stagger")
				var released := 0 if k < hold else (n if stagger <= 0 else mini(n, (k - hold) / stagger + 1))
				for i in b.orbit.size():
					var pr: Projectile = b.orbit[i]
					if pr.dead:
						continue
					var a: float = spin + (float(i) / n) * TAU
					if stagger > 0 and k >= hold:
						if i >= released:
							pr.px = pr.x
							pr.py = pr.y
							pr.x = e.x + cos(a) * r
							pr.y = e.y + sin(a) * r
						elif (k - hold) == i * stagger:
							var ax := p.x - pr.x
							var ay := p.y - pr.y
							var al := maxf(1.0, MathX.hypot(ax, ay))
							pr.vx = ax / al * P.call("speed")
							pr.vy = ay / al * P.call("speed")
						continue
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
				if k >= hold + 20 + maxi(0, n - 1) * maxi(0, Pi.call("stagger")):
					b.orbit = []
					done = true
		"staff":
			# Pentagramma: cinque corsie orizzontali, alcune si accendono; quella libera cambia a ogni battuta.
			e.state = "windup" if t < windup else "act"
			var every := maxi(1, Pi.call("every"))
			var k := t - 1
			if _hits(k, every, Pi.call("count")):
				var lanes: int = Pi.call("lanes") if A.has("lanes") else 5
				var h := (SimConst.ARENA_Y1 - SimConst.ARENA_Y0) / (lanes + 1)
				var safe: int
				var safe2: int = -1
				if A.get("walk", 0) > 0:
					# Corale: la corsia libera si sposta di un passo a ogni battuta, come una melodia.
					if k == 0:
						b.rep = clampi(int(round((p.y - SimConst.ARENA_Y0) / h)) - 1, 0, lanes - 1)
						b.side = 1 if w.rng.combat.chance(0.5) else -1
					else:
						if b.rep + b.side < 0 or b.rep + b.side >= lanes:
							b.side = -b.side
						b.rep += b.side
					safe = b.rep
				else:
					safe = w.rng.combat.int_below(lanes)
					safe2 = (safe + 2 + w.rng.combat.int_below(2)) % lanes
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
		"rows":
			# File di canne perpendicolari alla linea boss→giocatore, centrate su di te; una nuova fila ogni `rowGap`.
			var cast: int = Pi.call("cast")
			var reps := maxi(1, Pi.call("rows"))
			var gap := maxi(1, Pi.call("rowGap"))
			e.state = "windup" if t < cast else "act"
			var k := t - cast
			if k >= 0 and k % gap == 0 and k / gap < reps:
				var n: int = Pi.call("count")
				for i in n:
					var off: float = (i - (n - 1) / 2.0) * P.call("spacing")
					EnvSys.add_hazard(w, "pipe", p.x - (dy / dist) * off, p.y + (dx / dist) * off, P.call("radius"), windup, Pi.call("act"), P.call("damage"))
			done = t >= cast + (reps - 1) * gap + windup + 24
		"fugue":
			# Fuga: il soggetto è una spirale dal boss; `delay` tick dopo la consolle risponde con la stessa spirale, specchiata.
			var k := t - windup
			e.state = "windup" if k < 0 else "act"
			var every := maxi(1, Pi.call("every"))
			var dur: int = Pi.call("duration")
			var arms := maxi(1, Pi.call("arms"))
			var step: float = P.call("step")
			if k >= 0 and k <= dur and k % every == 0:
				for i in arms:
					_shoot(w, e.x, e.y, b.angle + (k / every) * step + (float(i) / arms) * TAU, P.call("speed"), P.call("damage"), A.get("look", ""))
				w.emit({"type": "shoot", "x": e.x, "y": e.y})
			var k2: int = k - Pi.call("delay")
			if k2 >= 0 and k2 <= dur and k2 % every == 0:
				var cx: float = def.console[0]
				var cy: float = def.console[1]
				for i in arms:
					_shoot(w, cx, cy, PI - (b.angle + (k2 / every) * step + (float(i) / arms) * TAU), P.call("speed"), P.call("damage"), A.get("look", ""))
				w.emit({"type": "shoot", "x": cx, "y": cy})
			done = k >= dur + Pi.call("delay") + 20
		"keys":
			# Tastiera: il pavimento diventa tasti; prima colpiscono i bianchi (pari), poi i neri (dispari).
			e.state = "windup" if t < windup else "act"
			var n := maxi(2, Pi.call("keys"))
			var kw := (SimConst.ARENA_X1 - SimConst.ARENA_X0) / n
			var hh := (SimConst.ARENA_Y1 - SimConst.ARENA_Y0) / 2
			var gap := maxi(1, Pi.call("gap"))
			if t == 1 or t == windup:
				var odd := 1 if t == windup else 0
				for i in range(odd, n, 2):
					EnvSys.add_hazard_rect(w, "key_black" if odd == 1 else "key_white", SimConst.ARENA_X0 + kw * (i + 0.5), SimConst.CENTER_Y, kw / 2, hh, windup if odd == 0 else gap, Pi.call("act"), P.call("damage"))
			done = t >= windup + gap + Pi.call("act") + 20
		"held":
			# Accordo tenuto: anelli di note con un varco; il primo varco è verso di te, poi ruota piano.
			if t == 1:
				b.angle = atan2(dy, dx) + P.call("holeAt")
				b.side = 1 if w.rng.combat.chance(0.5) else -1
			var k := t - windup
			e.state = "windup" if k < 0 else "act"
			var n := maxi(3, Pi.call("ring"))
			var gap := maxi(1, Pi.call("ringGap"))
			if k >= 0 and _hits(k, gap, Pi.call("rings")):
				var hc: float = b.angle + b.side * P.call("turn") * (k / gap)
				var hole: float = P.call("hole")
				# Con `holes: 2` c'è un secondo varco, opposto, che gira nel verso contrario.
				var two: bool = Pi.call("holes") >= 2
				var hc2: float = b.angle + PI - b.side * P.call("turn") * (k / gap)
				for j in n:
					var a: float = hc + (float(j) / n) * TAU
					if mini(j, n - j) < hole / 2.0:
						continue
					if two and absf(wrapf(a - hc2, -PI, PI)) < (hole / 2.0) * TAU / n:
						continue
					_shoot(w, e.x, e.y, a, P.call("speed"), P.call("damage"), A.get("look", ""), A.get("bulletR", 3.0))
				w.emit({"type": "shoot", "x": e.x, "y": e.y})
			done = k >= (Pi.call("rings") - 1) * gap + 40
		"sprinkle":
			# Aspersione: archi di gocce lanciate che cadono a terra, uno dopo l'altro, a sinistra, a destra e verso di te.
			var cast: int = Pi.call("cast")
			var strokes := maxi(1, Pi.call("strokes"))
			var gap := maxi(1, Pi.call("gap"))
			e.state = "windup" if t < cast else "act"
			var k := t - cast
			if k >= 0 and k % gap == 0 and k / gap < strokes:
				var s := k / gap
				var a0 := atan2(dy, dx)
				var dirs := [a0 - 1.1, a0 + 1.1, a0, a0]
				var a: float = dirs[s % dirs.size()]
				var n := maxi(1, Pi.call("drops"))
				for i in n:
					var d: float = P.call("from") + (P.call("to") - P.call("from")) * float(i) / maxi(1, n - 1)
					var x := MathX.clampf64(e.x + cos(a) * d, SimConst.ARENA_X0 + 8, SimConst.ARENA_X1 - 8)
					var y := MathX.clampf64(e.y + sin(a) * d, SimConst.ARENA_Y0 + 8, SimConst.ARENA_Y1 - 8)
					EnvSys.add_hazard(w, "drop", x, y, P.call("radius"), windup + i * 2, 6, P.call("damage"))
				w.emit({"type": "shoot", "x": e.x, "y": e.y})
			done = t >= cast + (strokes - 1) * gap + windup + Pi.call("drops") * 2 + 20
		"glissando":
			# Conchiglia: un ventaglio con velocità diverse (veloce al centro, lento ai lati) che si piega in curva.
			if t <= windup:
				e.state = "windup"
				if t < windup - 8:
					b.aim_x = dx / dist
					b.aim_y = dy / dist
			else:
				e.state = "act"
				var volleys := maxi(1, Pi.call("volleys"))
				var gap := maxi(1, Pi.call("gap"))
				var k := t - windup - 1
				if _hits(k, gap, volleys):
					var n := maxi(2, Pi.call("bullets"))
					var spread: float = P.call("spread")
					var cross: float = P.call("cross")
					var bases := [atan2(b.aim_y, b.aim_x)] if cross == 0 else [atan2(b.aim_y, b.aim_x) - cross, atan2(b.aim_y, b.aim_x) + cross]
					for base in bases:
						for i in n:
							var u := float(i) / (n - 1) * 2.0 - 1.0
							var sp: float = P.call("speed") * (1.0 - P.call("slow") * absf(u))
							_shoot(w, e.x, e.y, base + u * spread / 2, sp, P.call("damage"), A.get("look", ""))
					w.emit({"type": "shoot", "x": e.x, "y": e.y})
				done = k >= (volleys - 1) * gap + 40
		"pools":
			# Canone delle fonti: le pozze sparano la stessa raffica una dopo l'altra, in senso orario, ruotata di mezzo passo.
			if t == 1:
				b.rep = _nearest_pool(def, e.x, e.y, -1)
			var k := t - windup
			e.state = "windup" if k < 0 else "act"
			var pools: Array = def.pools
			var voices := mini(pools.size(), maxi(1, Pi.call("voices")))
			var delay := maxi(1, Pi.call("delay"))
			var every := maxi(1, Pi.call("every"))
			var n := maxi(3, Pi.call("ring"))
			for v in voices:
				var kv := k - v * delay
				if kv >= 0 and _hits(kv, every, Pi.call("volleys")):
					var pp: Array = pools[(b.rep + v) % pools.size()]
					_ring(w, pp[0], pp[1], n, b.angle + v * (PI / n) + (kv / every) * (PI / n), P.call("speed"), P.call("damage"), A.get("look", ""), A.get("bulletR", 3.0))
					w.emit({"type": "shoot", "x": pp[0], "y": pp[1]})
			done = k >= (voices - 1) * delay + (Pi.call("volleys") - 1) * every + 30
		"wake":
			# Scia: scatti verso di te; ogni scatto lascia gocce ferme che dopo `burst` tick schizzano ai lati.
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
				var every := maxi(1, run / maxi(1, Pi.call("drops")))
				if (t - wind) % every == 0:
					Combat.add_shot(w, {"x": e.x, "y": e.y, "vx": 0.0, "vy": 0.0, "damage": P.call("bulletDamage"), "life": Pi.call("burst"), "look": A.get("look", "")})
					b.trail.append({"x": e.x, "y": e.y, "t": w.tick + Pi.call("burst"), "ax": b.aim_x, "ay": b.aim_y, "speed": P.call("bulletSpeed"), "damage": P.call("bulletDamage"), "look": A.get("look", "")})
				var r: float = e.def.radius
				var wall := e.x <= SimConst.ARENA_X0 + r + 1 or e.x >= SimConst.ARENA_X1 - r - 1 or e.y <= SimConst.ARENA_Y0 + r + 1 or e.y >= SimConst.ARENA_Y1 - r - 1
				if t >= wind + run or (wall and t > wind + 4):
					b.rep += 1
					b.at = 0
					b.hit = false
					done = b.rep >= maxi(1, Pi.call("count"))
		"whirl":
			# Gorgo: ti tira verso di sé (lo scatto lo annulla) lanciando spirali lente, poi lo schianto attorno a sé.
			if t == 1:
				EnvSys.add_hazard(w, "slam", e.x, e.y, P.call("radius"), windup, 8, P.call("damage"))
			if t < windup:
				e.state = "windup"
				if p.state != "dash":
					p.x -= (dx / dist) * (P.call("pull") / 60)
					p.y -= (dy / dist) * (P.call("pull") / 60)
					Combat.collide_arena(w, p, SimConst.PLAYER_R)
				var every := maxi(1, Pi.call("every"))
				if t % every == 0:
					var arms := maxi(1, Pi.call("arms"))
					for i in arms:
						_shoot(w, e.x, e.y, b.angle + (t / every) * P.call("step") + (float(i) / arms) * TAU, P.call("speed"), P.call("bulletDamage"), A.get("look", ""))
			else:
				e.state = "act"
				if t == windup:
					w.emit({"type": "slam", "x": e.x, "y": e.y, "r": P.call("radius")})
				done = t >= windup + 30
		"melisma":
			# Melisma: un serpente di note verso di te; l'angolo ondeggia come una melodia.
			# `snakes: 2` con `delay` = due serpenti che si inseguono; con `mirror: 1` = contrappunto speculare.
			if t <= windup:
				e.state = "windup"
				if t < windup - 8:
					b.aim_x = dx / dist
					b.aim_y = dy / dist
			else:
				e.state = "act"
				var k := t - windup - 1
				var every := maxi(1, Pi.call("every"))
				var cnt: int = Pi.call("count")
				var snakes := maxi(1, Pi.call("snakes"))
				var lag: int = Pi.call("delay")
				var base := atan2(b.aim_y, b.aim_x)
				for sn in snakes:
					var ks: int = k - sn * lag
					if ks >= 0 and _hits(ks, every, cnt):
						var i := ks / every
						var ph: float = PI if (sn == 1 and P.call("mirror") > 0) else 0.0
						var a: float = base + P.call("wave") * sin(float(i) / maxf(1, P.call("period")) * TAU + ph)
						_shoot(w, e.x, e.y, a, P.call("speed"), P.call("damage"), A.get("look", ""), A.get("bulletR", 3.0))
				if k % 6 == 0:
					w.emit({"type": "shoot", "x": e.x, "y": e.y})
				done = k >= (snakes - 1) * lag + cnt * every + 30
		"respond":
			# Versetto e risposta: un ventaglio dal boss; `delay` tick dopo gli stalli rispondono con lo stesso, mirato a te.
			if t <= windup:
				e.state = "windup"
				if t < windup - 8:
					b.aim_x = dx / dist
					b.aim_y = dy / dist
			else:
				e.state = "act"
			var n := maxi(2, Pi.call("bullets"))
			var spread: float = P.call("spread")
			if t == windup + 1:
				var base := atan2(b.aim_y, b.aim_x)
				for i in n:
					_shoot(w, e.x, e.y, base - spread / 2 + spread * i / (n - 1), P.call("speed"), P.call("damage"), A.get("look", ""))
				w.emit({"type": "shoot", "x": e.x, "y": e.y})
			if t == windup + Pi.call("delay") and def.has("stalls"):
				for st in def.stalls:
					var sx: float = st[0]
					var sy: float = st[1]
					var base := atan2(p.y - sy, p.x - sx)
					for i in n:
						_shoot(w, sx, sy, base - spread / 2 + spread * i / (n - 1), P.call("speed"), P.call("damage"), A.get("look", ""))
					w.emit({"type": "shoot", "x": sx, "y": sy})
			done = t >= windup + Pi.call("delay") + 30
		"cadence":
			# Amen: accordi di note che corrono lungo le corsie del rigo; pari da sinistra (corsie 1 e 3), dispari da destra (2 e 4).
			e.state = "windup" if t < windup else "act"
			var lanes := maxi(2, Pi.call("lanes"))
			var h := (SimConst.ARENA_Y1 - SimConst.ARENA_Y0) / (lanes + 1)
			var gap := maxi(1, Pi.call("gap"))
			var chords := maxi(1, Pi.call("chords"))
			var train := maxi(1, Pi.call("train"))
			var every := maxi(1, Pi.call("every"))
			var k := t - windup
			if k >= 0:
				var c := k / gap
				var kc := k % gap
				if c < chords and kc % every == 0 and kc / every < train:
					var dir := 1.0 if c % 2 == 0 else -1.0
					var x0: float = SimConst.ARENA_X0 + 4 if dir > 0 else SimConst.ARENA_X1 - 4
					for li in range(c % 2, lanes, 2):
						_shoot(w, x0, SimConst.ARENA_Y0 + h * (li + 1), 0.0 if dir > 0 else PI, P.call("speed"), P.call("damage"), A.get("look", ""), A.get("bulletR", 3.0))
					if kc == 0:
						w.emit({"type": "shoot", "x": x0, "y": SimConst.CENTER_Y})
			done = k >= (chords - 1) * gap + train * every + 60
		"boomerang":
			# Mazzo di chiavi: va lontano, curva e torna al boss; lungo l'andata lascia chiavi che poi partono verso di te.
			if t == 1:
				b.side = 1 if w.rng.combat.chance(0.5) else -1
			if t <= windup:
				e.state = "windup"
				if t < windup - 8:
					b.aim_x = dx / dist
					b.aim_y = dy / dist
			else:
				e.state = "act"
				var k := t - windup
				var T := maxi(20, Pi.call("ticks"))
				var n := maxi(1, Pi.call("count"))
				if k == 1:
					b.orbit = []
					b.tx = e.x
					b.ty = e.y
					for i in n:
						b.orbit.append(Combat.add_shot(w, {"x": e.x, "y": e.y, "vx": 0.0, "vy": 0.0, "damage": P.call("damage"), "life": T + 60, "look": A.get("look", ""), "r": A.get("bulletR", 5.0)}))
					w.emit({"type": "shoot", "x": e.x, "y": e.y})
				var u := clampf(float(k) / T, 0, 1)
				var su := sin(PI * u)
				for i in b.orbit.size():
					var pr: Projectile = b.orbit[i]
					if pr.dead:
						continue
					var side := 1.0 if (n == 1 and b.side >= 0) or (n > 1 and i % 2 == 0) else -1.0
					var f: float = P.call("reach") * su
					var l: float = side * P.call("width") * su * (1.0 - cos(PI * u)) * 0.5
					var bx := lerpf(b.tx, e.x, u)
					var by := lerpf(b.ty, e.y, u)
					pr.px = pr.x
					pr.py = pr.y
					pr.x = MathX.clampf64(bx + b.aim_x * f - b.aim_y * l, SimConst.ARENA_X0 + 4, SimConst.ARENA_X1 - 4)
					pr.y = MathX.clampf64(by + b.aim_y * f + b.aim_x * l, SimConst.ARENA_Y0 + 4, SimConst.ARENA_Y1 - 4)
					pr.vx = 0.0
					pr.vy = 0.0
					var drops: int = Pi.call("drops")
					for j in drops:
						if k == int(T * 0.5 * (j + 1) / (drops + 1)):
							var key: Projectile = Combat.add_shot(w, {"x": pr.x, "y": pr.y, "vx": 0.0, "vy": 0.0, "damage": P.call("bulletDamage"), "life": 400, "look": A.get("keyLook", ""), "r": 3.0})
							b.keys.append({"pr": key, "at": w.tick + Pi.call("delay"), "speed": P.call("speed")})
					if k >= T:
						pr.dead = true
				if k >= T:
					b.orbit = []
					done = true
		"lock":
			# Serrata: una cancellata cala sul terzo della stanza dove sei; ferisce a ogni `rearm` tick finché resta chiusa.
			e.state = "windup" if t < windup else "act"
			if t == 1:
				var third := (SimConst.ARENA_X1 - SimConst.ARENA_X0) / 3.0
				var left := p.x < SimConst.CENTER_X
				var cx := SimConst.ARENA_X0 + third / 2 if left else SimConst.ARENA_X1 - third / 2
				EnvSys.add_hazard_rect(w, "gate", cx, SimConst.CENTER_Y, third / 2, (SimConst.ARENA_Y1 - SimConst.ARENA_Y0) / 2.0, Pi.call("warn"), Pi.call("hold"), P.call("damage"))
				w.hazards[-1]["rearm"] = Pi.call("rearm")
			done = t >= windup + 10
		"voice":
			# Cantoria: canta una voce sola (sx, cx, dx), dal suo corista.
			e.state = "windup" if t <= windup else "act"
			if t <= windup - 8:
				b.aim_x = dx / dist
				b.aim_y = dy / dist
			if t > windup:
				done = _voice(w, e, b, def, A, t - windup - 1, dmg_mul)
		"voices":
			# Canone (parti sfasate) o duetto (insieme): ogni parte è un attacco `voice` con il suo ritardo.
			e.state = "windup" if t <= windup else "act"
			if t <= windup - 8:
				b.aim_x = dx / dist
				b.aim_y = dy / dist
			if t > windup:
				var k := t - windup - 1
				var all_done := true
				for part in A.parts:
					var kk: int = k - int(part[1])
					if kk < 0 or not _voice(w, e, b, def, def.attacks[part[0]], kk, dmg_mul):
						all_done = false
				done = all_done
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
	# Gli attacchi che non lo inchiodano li fa in movimento (le corse di `charge` e `wake` hanno già il loro).
	var drift: float = A.get("drift", DRIFT.get(A.verb, 0.0))
	if drift > 0 and not done:
		out = _idle_move(w, e, def, phase, drift * (DRIFT_WINDUP if e.state == "windup" else 1.0))
	if done:
		b.attack = ""
		b.next = int(MathX.jround(phase.idle * w.rules.bossIdle))
		e.state = "idle"
		if A.get("spent", 0) > 0:
			b.spent = int(A.spent)
		if A.get("combo", 0) > 0:
			# Combo col prossimo attacco del ciclo (Serrata): niente pausa.
			b.next = 1
		if A.has("then"):
			# Combo: l'attacco legato parte subito, senza pausa.
			b.chain = A.then
			b.next = 1
		elif b.chain != "" and def.has("index"):
			b.next = 12  # Il nome è intero: la Condanna arriva subito.
	return out


## Le chiavi lasciate dal mazzo partono verso il giocatore quando è il loro momento.
static func _launch_keys(w: World, b: BossState) -> void:
	var kept := []
	for k in b.keys:
		var pr: Projectile = k.pr
		if pr.dead:
			continue
		if w.tick >= int(k.at):
			var ax: float = w.player.x - pr.x
			var ay: float = w.player.y - pr.y
			var al := maxf(1.0, MathX.hypot(ax, ay))
			pr.vx = ax / al * float(k.speed)
			pr.vy = ay / al * float(k.speed)
		else:
			kept.append(k)
	b.keys = kept


## Una voce della cantoria al suo tick locale `k`: parte dal corista `A.voice` (def.choir). Ritorna true quando ha finito.
static func _voice(w: World, e: Enemy, b: BossState, def: Dictionary, A: Dictionary, k: int, dmg_mul: float) -> bool:
	var off: Array = def.choir[int(A.get("voice", 1))]
	var x: float = e.x + float(off[0])
	var y: float = e.y + float(off[1])
	var p := w.player
	var D := func(key: String) -> float:
		return MathX.jround(ap(A, key) * dmg_mul)
	match A.get("type", ""):
		"acuto":
			var gap := maxi(1, int(A.gap))
			if _hits(k, gap, int(A.volleys)):
				var n := int(A.bullets)
				var base := atan2(p.y - y, p.x - x)
				for i in n:
					_shoot(w, x, y, base - float(A.spread) / 2 + float(A.spread) * i / maxi(1, n - 1), float(A.speed), D.call("damage"), A.get("look", ""))
				w.emit({"type": "shoot", "x": x, "y": y})
			return k >= int(A.volleys) * gap + 20
		"eco":
			var rg := maxi(1, int(A.ringGap))
			if _hits(k, rg, int(A.rings)):
				var n := int(A.ring)
				var hole := int(A.get("hole", 0))
				# Il varco guarda verso il giocatore al primo anello, poi si sposta di mezzo passo.
				var a0 := atan2(p.y - y, p.x - x) if k == 0 else b.angle
				if k == 0:
					b.angle = a0
				var step := TAU / n
				for i in n:
					var j := posmod(i, n)
					if hole > 0 and (j < (hole + 1) / 2 or j > n - 1 - hole / 2):
						continue
					_shoot(w, x, y, a0 + i * step + (k / rg) * step * 0.5 + (PI if A.get("away", 0) > 0 else 0.0), float(A.speed), D.call("damage"), A.get("look", ""))
				w.emit({"type": "shoot", "x": x, "y": y})
			return k >= (int(A.rings) - 1) * rg + 30
		"pioggia":
			var gap := maxi(1, int(A.gap))
			var n := int(A.count)
			if _hits(k, gap, n):
				var i := k / gap
				var rx: float = p.x if i == 0 else p.x + w.rng.combat.range_f(-70, 70)
				var ry: float = p.y if i == 0 else p.y + w.rng.combat.range_f(-50, 50)
				if A.get("away", 0) > 0 and i > 0:
					# Duetto: la pioggia cade dalla parte dove non c'è il varco dell'eco.
					rx = p.x + absf(rx - p.x) * signf(p.x - x if absf(p.x - x) > 1 else 1.0)
				EnvSys.add_hazard(w, "notedrop", rx, ry, float(A.radius), int(A.warn), 6, D.call("damage"))
			return k >= n * gap + int(A.warn) + 10
	return true
