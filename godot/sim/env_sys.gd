class_name EnvSys
## Meccaniche delle stanze: onde, attacchi ad area, effetti ritardati, organi, campane, buche
## (src/game/sim/environment.ts). Questi record sono Dictionary con le chiavi della versione TS.

const ORGAN := {"speed": 105.0, "playerDamage": 6.0, "enemyMult": 1.8, "tunedDamage": 22.0, "tunedSpeed": 150.0, "warnBeats": 1, "tuneRadius": 18.0}
const TOLL := {"speed": 100.0, "width": 8.0, "max": 220.0, "playerDamage": 8.0, "enemyDamage": 12.0}
## Tick di avviso prima che una buca si apra.
const PIT_WARN := 70


static func _nz(v: float) -> float:
	return v if v != 0 else 1.0


## Esaurisce tutte le onde senza toccare l'array (può essere chiamata mentre lo si scorre).
static func clear_waves(w: World) -> void:
	for wv in w.waves:
		wv.t = maxi(wv.t, wv.warn)
		wv.pos = 1e9
		wv.hitPlayer = true


static func clear_hazards(w: World) -> void:
	for h in w.hazards:
		h.hit = true
		h.t = maxi(h.t, h.warn + h.act)


## La corrente che contiene il punto, se c'è.
static func current_at(w: World, x: float, y: float) -> Variant:
	for c in w.currents:
		if x >= c.x and x <= c.x + c.w and y >= c.y and y <= c.y + c.h:
			return c
	return null


## Attacco ad area telegrafato: avviso per `warn` tick, poi ferisce per `act` tick.
static func add_hazard(w: World, kind: String, x: float, y: float, r: float, warn: int, act: int, damage: float) -> void:
	var hx := MathX.clampf64(x, w.ax0 + 6, w.ax1 - 6)
	var hy := MathX.clampf64(y, w.ay0 + 6, w.ay1 - 6)
	w.hazards.append({"kind": kind, "x": hx, "y": hy, "r": r, "warn": warn, "act": act, "t": 0, "damage": damage, "hit": false})
	w.emit({"type": "hazardWarn", "x": hx, "y": hy, "kind": kind})


## Zona rettangolare (tasti della Tastiera): centro, semiassi `hw` e `hh`.
static func add_hazard_rect(w: World, kind: String, x: float, y: float, hw: float, hh: float, warn: int, act: int, damage: float) -> void:
	w.hazards.append({"kind": kind, "x": x, "y": y, "r": hw, "hw": hw, "hh": hh, "warn": warn, "act": act, "t": 0, "damage": damage, "hit": false})
	w.emit({"type": "hazardWarn", "x": x, "y": y, "kind": kind})


## Striscia (Colata): segmento da (x, y) verso `ang`, lungo `len` ma mai oltre il muro, largo ±`r`.
static func add_hazard_seg(w: World, kind: String, x: float, y: float, ang: float, len: float, r: float, warn: int, act: int, damage: float) -> void:
	var dx := cos(ang)
	var dy := sin(ang)
	if absf(dx) > 0.001:
		len = minf(len, ((w.ax1 if dx > 0 else w.ax0) - x) / dx)
	if absf(dy) > 0.001:
		len = minf(len, ((w.ay1 if dy > 0 else w.ay0) - y) / dy)
	len = maxf(len, 1.0)
	w.hazards.append({"kind": kind, "x": x, "y": y, "x2": x + dx * len, "y2": y + dy * len, "r": r, "warn": warn, "act": act, "t": 0, "damage": damage, "hit": false})
	w.emit({"type": "hazardWarn", "x": x, "y": y, "kind": kind})


## Il punto della striscia `h` più vicino a (x, y).
static func seg_near(h: Dictionary, x: float, y: float) -> Vector2:
	return Geometry2D.get_closest_point_to_segment(Vector2(x, y), Vector2(h.x, h.y), Vector2(h.x2, h.y2))


## Onda che attraversa la stanza da un lato all'altro dopo 50 tick di avviso.
static func spawn_wave(w: World, dir: int, damage := 8.0) -> void:
	w.waves.append({
		"dir": dir, "pos": w.ax0 - 4 if dir > 0 else w.ax1 + 4, "t": 0, "warn": 50, "speed": 150.0, "width": 14.0,
		"damage": damage, "hitPlayer": false, "hitIds": {},
	})
	w.emit({"type": "waveWarn", "dir": dir})


static func update_waves(w: World) -> void:
	if w.wave_every > 0 and not w.cleared and w.phase == "room" and not w.stress:
		w.wave_timer -= 1
		if w.wave_timer <= 0:
			w.wave_timer = w.wave_every
			spawn_wave(w, 1 if w.room_rng.chance(0.5) else -1)
	var p := w.player
	var rider := w.flags.has("waveRider")
	var harsh := rider or w.flags.has("currentsHurt")
	var kept := []
	var src_list := w.waves
	var n0 := src_list.size()
	for i in n0:
		var wv: Dictionary = src_list[i]
		wv.t += 1
		if wv.t < wv.warn:
			kept.append(wv)
			continue
		if wv.t == wv.warn:
			w.emit({"type": "waveGo", "dir": wv.dir})
		wv.pos += (wv.dir * wv.speed) / 60
		var half: float = wv.width / 2
		# Chi scatta mentre l'onda passa la attraversa senza danni: l'onda colpisce una volta sola.
		if not wv.hitPlayer and absf(p.x - wv.pos) < half + SimConst.PLAYER_R:
			wv.hitPlayer = true
			if not rider:
				Combat.hurt_player(w, wv.damage, 0.0 if w.flags.has("immovable") else float(wv.dir), 0.0)
		for e in w.enemies:
			if e.dead or e.under or wv.hitIds.has(e.id):
				continue
			if absf(e.x - wv.pos) > half + e.def.radius:
				continue
			wv.hitIds[e.id] = true
			e.vx += wv.dir * 240 * (1 - e.def.knockResist) * (1.5 if harsh else 1.0)
			Combat.hit_enemy(w, e, {"amount": 18.0 if harsh else 6.0, "src": -1, "dx": float(wv.dir), "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
			if not e.dead:
				StatusSys.apply(w, e, "wet", 1, -1, 1)
		if wv.pos > w.ax0 - 10 and wv.pos < w.ax1 + 10:
			kept.append(wv)
	# Onde create durante il ciclo (es. da un colpo che uccide il boss): si tengono per il tick dopo.
	kept.append_array(src_list.slice(n0))
	w.waves = kept


static func update_hazards(w: World) -> void:
	var p := w.player
	var kept := []
	var src_list := w.hazards
	var n0 := src_list.size()
	for i in n0:
		var h: Dictionary = src_list[i]
		h.t += 1
		if h.t == h.warn:
			w.emit({"type": "hazardHit", "x": h.x, "y": h.y, "r": h.r, "kind": h.kind})
		if h.has("vx") and h.t > h.warn:
			h.x += h.vx / 60.0  # Parole e lama del Palinsesto, mano dell'Indice: corrono dopo il telegrafo.
			h.y += h.get("vy", 0.0) / 60.0
		# Le zone a danno zero sono solo indicazioni (dove potrebbe ricomparire un boss).
		if h.t >= h.warn and not h.hit and h.damage > 0 and not (h.has("clip") and (p.y < h.clip[0] or p.y > h.clip[1])):
			var dx: float = p.x - h.x
			var dy: float = p.y - h.y
			if h.has("x2"):
				var q := seg_near(h, p.x, p.y)
				dx = p.x - q.x
				dy = p.y - q.y
			var d := MathX.hypot(dx, dy)
			if h.has("hh"):
				if absf(dx) < h.hw + SimConst.PLAYER_R * 0.5 and absf(dy) < h.hh + SimConst.PLAYER_R * 0.5 and Combat.hurt_player(w, h.damage, signf(dx), 0.0) != 0:
					h.hit = true
			elif d < h.r + SimConst.PLAYER_R * 0.5 and (not h.has("sketch") or Amanuense.touches(h.sketch, p.x, p.y, SimConst.PLAYER_R * 0.5)) and Combat.hurt_player(w, h.damage, dx / d if d > 0.5 else 0.0, dy / d if d > 0.5 else 1.0) != 0:
				h.hit = true
		if h.has("rearm") and h.hit and h.t > h.warn and (h.t - h.warn) % int(h.rearm) == 0:
			# Zone che restano (Serrata): feriscono di nuovo ogni `rearm` tick.
			h.hit = false
		if h.t < h.warn + h.act:
			kept.append(h)
	kept.append_array(src_list.slice(n0))
	w.hazards = kept


## Effetti ritardati (es. Requiem). Quelli creati mentre si eseguono partono al tick successivo.
static func update_delayed(w: World) -> void:
	if w.delayed.is_empty():
		return
	var list := w.delayed
	w.delayed = []
	var ready := []
	for d in list:
		d.t -= 1
		if d.t > 0:
			w.delayed.append(d)
		else:
			ready.append(d)
	for d in ready:
		Bus.run_effects(w, d.effects, Bus.ctx(d.x, d.y, null, d.src, d.depth), d.power)


## Allinea le canne alla battuta: la prima salva arriva almeno un secondo dopo l'ingresso.
static func prime_organs(w: World) -> void:
	var beat := T.beat_ticks
	var base := int(ceil(float(w.tick + 60) / beat)) * beat
	for o in w.organs:
		o.nextFire = base + int(o.offset) * beat


static func _nearest_enemy(w: World, x: float, y: float) -> Enemy:
	var best: Enemy = null
	var bd := INF
	for e in w.enemies:
		if e.dead or e.under:
			continue
		var d := MathX.hypot(e.x - x, e.y - y)
		if d < bd:
			bd = d
			best = e
	return best


static func _fire_organ(w: World, o: Dictionary) -> void:
	if o.has("sown"):
		Ottonaio.fire(w, o)
		return
	if o.has("called"):
		Trombettiere.fire(w, o)
		return
	if Fanfara.call_back(w, o):
		return
	var tuned: bool = o.tuned
	if o.has("master") and not tuned:
		return
	var target: Variant = _nearest_enemy(w, o.x, o.y) if tuned else w.player
	var aim: float = atan2(target.y - o.y, target.x - o.x) if target != null else -PI / 2
	var angles: Array = []
	match o.pattern:
		"croce":
			var off := PI / 4 if int(o.salvo) % 2 == 1 else 0.0
			for i in 4:
				angles.append(off + (i * PI) / 2)
		"anello":
			for i in 8:
				angles.append((int(o.salvo) % 2) * (PI / 8) + (i * PI) / 4)
		"mira":
			for d in [-0.22, 0.0, 0.22]:
				angles.append(aim + d)
		_:
			for d in [-0.6, -0.3, 0.0, 0.3, 0.6]:
				angles.append(aim + d)
	var speed: float = ORGAN.tunedSpeed if tuned else ORGAN.speed
	var damage := MathX.jround(ORGAN.tunedDamage * (1 + 0.1 * w.depth)) if tuned else MathX.jround(ORGAN.playerDamage * (1 + 0.04 * w.depth))
	for a in angles:
		var c := cos(a)
		var s := sin(a)
		Combat.add_shot(w, {"x": o.x + c * 11, "y": o.y + s * 11, "vx": c * speed, "vy": s * speed, "damage": damage, "kind": "wave", "friendly": tuned, "src": -1, "life": 300})
	w.emit({"type": "organ", "x": o.x, "y": o.y, "tuned": tuned})


## Moltiplicatore del danno di una salva d'organo non accordata quando colpisce un nemico.
static func organ_enemy_damage(w: World, base: float) -> float:
	return base * (ORGAN.enemyMult + 0.1 * w.depth)


## Carica della canna nel battito prima della salva (0..1, per il telegrafo).
static func organ_warn(w: World, o: Dictionary) -> float:
	var left: int = o.nextFire - w.tick
	var win: int = o.get("win", ORGAN.warnBeats * T.beat_ticks)
	return 1.0 - float(left) / win if left > 0 and left <= win else 0.0


static func update_organs(w: World) -> void:
	if w.organs.is_empty() or w.cleared or w.phase != "room":
		return
	var p := w.player
	for o in w.organs:
		if not o.tuned and organ_warn(w, o) > 0 and p.state == "dash" and MathX.hypot(p.x - o.x, p.y - o.y) < ORGAN.tuneRadius + SimConst.PLAYER_R:
			o.tuned = true
			w.emit({"type": "tune", "x": o.x, "y": o.y})
		if w.tick >= o.nextFire:
			_fire_organ(w, o)
			if o.has("sown") or o.has("called"):
				continue  # Il suo turno lo decide il canone (Ottonaio) o la nota (Trombettiere).
			o.nextFire += int(o.every) * T.beat_ticks
			o.salvo += 1
			o.tuned = false


static func prime_chimes(w: World) -> void:
	var beat := T.beat_ticks
	var base := int(ceil(float(w.tick + 90) / beat)) * beat
	for c in w.chimes:
		c.nextToll = base + int(c.offset) * beat


## Avvio di un anello d'urto.
static func add_toll(w: World, x: float, y: float, damage: float, speed: float = TOLL.speed, friendly := false) -> void:
	w.tolls.append({"x": x, "y": y, "r": 6.0, "max": TOLL.max, "speed": speed, "width": TOLL.width, "damage": damage, "hitPlayer": friendly, "hitIds": {}})
	w.emit({"type": "toll", "x": x, "y": y})


## Campanone: il punto sta nell'apertura dell'anello, dove il bronzo è crepato.
static func in_gap(r: Dictionary, x: float, y: float) -> bool:
	var gw: float = r.get("gw", 0.0)
	if gw <= 0:
		return false
	return absf(angle_difference(r.gap, atan2(y - r.y, x - r.x))) < gw - 2.0 / maxf(8.0, MathX.hypot(x - r.x, y - r.y))


static func toll_damage(w: World) -> float:
	return MathX.jround(TOLL.playerDamage * (1 + 0.03 * w.depth))


static func chime_warn(w: World, c: Dictionary) -> float:
	var left: int = c.nextToll - w.tick
	var win := T.beat_ticks
	return 1.0 - float(left) / win if left > 0 and left <= win else 0.0


static func update_chimes(w: World) -> void:
	if not w.chimes.is_empty() and not w.cleared and w.phase == "room":
		for c in w.chimes:
			if w.tick >= c.nextToll:
				add_toll(w, c.x, c.y, toll_damage(w))
				c.nextToll += int(c.every) * T.beat_ticks
	var p := w.player
	for r in w.tolls:
		if r.r >= r.max:
			continue
		if r.get("wait", 0) > 0:
			r.wait -= 1
			if r.wait > 0:
				continue
			w.emit({"type": "tollBack" if r.rev else "tollDust", "x": r.x, "y": r.y, "dust": r.dust})
		if r.get("rev", false):
			# Il ritorno: dai muri si richiude dove è nato.
			r.r -= r.speed / 60
			if r.r <= 6:
				r.r = r.max
				continue
		else:
			r.r += r.speed / 60
		var half: float = r.width / 2
		var dp := MathX.hypot(p.x - r.x, p.y - r.y)
		if not r.hitPlayer and absf(dp - r.r) < half + SimConst.PLAYER_R and not in_gap(r, p.x, p.y):
			w.mercy = r.has("trial")
			var res := Combat.hurt_player(w, r.damage, (p.x - r.x) / _nz(dp), (p.y - r.y) / _nz(dp))
			w.mercy = false
			if res > 0:
				r.hitPlayer = true
				if r.has("trial"):
					r.hurt = res == 1  # Parato vale come attraversato.
		for e in w.enemies:
			if e.dead or e.under or r.hitIds.has(e.id):
				continue
			var de := MathX.hypot(e.x - r.x, e.y - r.y)
			if absf(de - r.r) >= half + e.def.radius:
				continue
			r.hitIds[e.id] = true
			if e.boss != null and not r.has("hurts"):
				continue
			Combat.hit_enemy(w, e, {"amount": r.get("hurts", TOLL.enemyDamage * (1 + 0.12 * w.depth)), "src": -1, "dx": (e.x - r.x) / _nz(de), "dy": (e.y - r.y) / _nz(de), "knock": 160.0, "hitstop": 1, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
	if not w.tolls.is_empty() and w.tolls.all(func(r): return r.r >= r.max):
		w.tolls.clear()


## Programma `n` buche in punti liberi, che si aprono una dopo l'altra.
static func schedule_pits(w: World, n: int, start: int, every: int) -> void:
	for i in n:
		for tries in 30:
			var x: float = w.rng.combat.range_f(w.ax0 + 40, w.ax1 - 40)
			var y: float = w.rng.combat.range_f(w.ay0 + 40, w.ay1 - 50)
			var r: float = w.rng.combat.range_f(16, 24)
			if MathX.hypot(x - w.reward_pos.x, y - w.reward_pos.y) < r + 24:
				continue
			if w.obstacles.any(func(o): return MathX.hypot(x - o.x, y - o.y) < o.r + r + 8):
				continue
			if w.pits.any(func(pt): return MathX.hypot(x - pt.x, y - pt.y) < pt.r + r + 16):
				continue
			w.pits.append({"x": x, "y": y, "r": r, "opensAt": w.tick + start + i * every})
			break


## Buche: all'apertura chi ci sta sopra viene ferito e sbalzato fuori.
static func update_pits(w: World) -> void:
	var p := w.player
	for i in range(w.pits.size() - 1, -1, -1):
		if w.pits[i].has("shutsAt") and w.tick >= w.pits[i].shutsAt:
			w.emit({"type": "pitShut", "x": w.pits[i].x, "y": w.pits[i].y, "r": w.pits[i].r})
			w.pits.remove_at(i)
	for pt in w.pits:
		if w.tick != pt.opensAt:
			continue
		w.emit({"type": "pitOpen", "x": pt.x, "y": pt.y, "r": pt.r})
		var d := MathX.hypot(p.x - pt.x, p.y - pt.y)
		if d < pt.r + SimConst.PLAYER_R and p.state != "dash":
			Combat.hurt_player(w, MathX.jround(12 * (1 + 0.03 * w.depth)), (p.x - pt.x) / _nz(d), (p.y - pt.y) / _nz(d))


## Respinge fuori da una buca aperta (il giocatore che scatta la attraversa).
static func push_out_of_pits(w: World, o: Variant, r: float) -> void:
	if o is Player and o == w.player and w.player.state == "dash":
		return
	for pt in w.pits:
		if w.tick < pt.opensAt:
			continue
		var dx: float = o.x - pt.x
		var dy: float = o.y - pt.y
		var mn: float = pt.r + r * 0.4
		var d2 := dx * dx + dy * dy
		if d2 < mn * mn:
			var d := sqrt(d2)
			if d == 0:
				d = 0.01
			o.x = pt.x + (dx / d) * mn
			o.y = pt.y + (dy / d) * mn
