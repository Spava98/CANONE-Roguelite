class_name Bus
## Bus degli eventi di combattimento ed effetti di reliquie e doni (src/game/effects/bus.ts).
## Contesto di un evento (`ctx`): Dictionary {x, y, target: Enemy|null, src, depth, kind?, heavy?, crit?, radius?}.
## Fonte attiva: Dictionary {id, kind, power, mods, reactions, counters, flags, dashStrike}.

## Profondità massima delle catene: oltre questo limite gli eventi non attivano più reazioni.
const MAX_DEPTH := 4

## Coefficiente di innesco degli effetti "al colpo" in base all'origine del colpo.
const PROC := {"weapon": 1.0, "dash": 1.0, "chord": 0.7, "effect": 0.4, "chain": 0.4, "reflect": 0.5, "status": 0.0, "wave": 0.0}


static func ctx(x: float, y: float, target: Variant, src: int, depth: int, extra: Dictionary = {}) -> Dictionary:
	var c := {"x": x, "y": y, "target": target, "src": src, "depth": depth}
	c.merge(extra)
	return c


static func _as_list(v: Variant) -> Array:
	return v if v is Array else [v]


static func check_cond(w: World, c: Dictionary, cx: Dictionary) -> bool:
	if c.has("hpBelow") and w.player.hp / w.player.max_hp >= c.hpBelow:
		return false
	if c.get("targetStatus"):
		var t: Enemy = cx.target
		if t == null:
			return false
		for s in _as_list(c.targetStatus):
			if t.status[s].stacks <= 0:
				return false
	if c.get("crit") and not cx.get("crit", false):
		return false
	if c.get("source") == "player" and cx.src >= 0:
		return false
	if c.get("source") == "voice" and cx.src < 0:
		return false
	if c.get("still") and w.player.move_idle < T.beat_ticks:
		return false
	if c.get("heavy") and not cx.get("heavy", false):
		return false
	if c.get("kinds") and not (cx.get("kind") and c.kinds.has(cx.kind)):
		return false
	return true


## Moltiplicatore dei modificatori di danno condizionali e di quelli che crescono durante la stanza.
static func conditional_damage_mul(w: World, target: Enemy, kind: String, heavy: bool, src: int) -> float:
	var m := 1.0
	for s in w.sources:
		for mod in s.mods:
			if mod.stat != "damage":
				continue
			if mod.get("perRoomKill"):
				m *= 1 + mod.perRoomKill * s.power * w.room_kills
			if mod.get("perRoomClear"):
				m *= 1 + minf(mod.get("cap", INF), mod.perRoomClear * s.power * w.rooms_cleared)
			if mod.get("perRoomChord"):
				m *= 1 + minf(mod.get("cap", INF), mod.perRoomChord * s.power * w.room_chords)
			if not mod.has("when") or not mod.has("mul"):
				continue
			if check_cond(w, mod.when, ctx(target.x, target.y, target, src, 0, {"kind": kind, "heavy": heavy})):
				m *= Stats.scale_mul(mod.mul, s.power)
	return m


static func _stacks_of(e: Variant, ids: Variant) -> int:
	if e == null or ids == null:
		return 0
	var n := 0
	for id in _as_list(ids):
		n += e.status[id].stacks
	return n


## Notifica un evento a tutte le reliquie e i doni attivi.
static func fire(w: World, trigger: String, cx: Dictionary) -> void:
	if cx.depth >= MAX_DEPTH:
		return
	var coef: float = PROC[cx.get("kind", "weapon")] if trigger == "hit" else 1.0
	if coef <= 0:
		return
	for s in w.sources:
		var rs: Array = s.reactions
		for i in rs.size():
			var r: Dictionary = rs[i]
			if r.on != trigger:
				continue
			var rsrc = r.get("source")
			if rsrc == "player" and cx.src >= 0:
				continue
			if rsrc == "voice" and cx.src < 0:
				continue
			if r.has("cond") and not check_cond(w, r.cond, cx):
				continue
			if r.get("every"):
				s.counters[i] += 1
				if int(s.counters[i]) % int(r.every) != 0:
					continue
			var chance: float = r.get("chance", 1.0) * coef
			if chance < 1 and not w.rng.combat.chance(chance):
				continue
			run_effects(w, r.effects, cx, s.power)


static func run_effects(w: World, effects: Array, cx: Dictionary, power: float) -> void:
	if cx.depth > MAX_DEPTH:
		return
	for e in effects:
		_run_effect(w, e, cx, power)


static func nearest_enemy(w: World, x: float, y: float, range_: float, exclude: Variant, only_marked := false) -> Enemy:
	var best: Enemy = null
	var bd := range_
	for e in w.enemies:
		if e.dead or e.under or (exclude != null and exclude.has(e.id)):
			continue
		if only_marked and e.status.mark.stacks <= 0:
			continue
		var d := MathX.hypot(e.x - x, e.y - y)
		if d < bd:
			bd = d
			best = e
	return best


## Centro di un effetto: posizione dell'evento o del giocatore ("self"). Ritorna [x, y].
static func _center(w: World, at: Variant, cx: Dictionary) -> Array:
	return [w.player.x, w.player.y] if at == "self" else [cx.x, cx.y]


## Centri di un effetto: uno solo, oppure ogni Voce attiva ("voices").
static func _centers(w: World, at: Variant, cx: Dictionary) -> Array:
	if at != "voices":
		return [_center(w, at, cx)]
	var out := []
	for v in w.voices:
		if v.active:
			out.append([v.x, v.y])
	return out


static func _run_effect(w: World, e: Dictionary, cx: Dictionary, power: float) -> void:
	var depth: int = cx.depth + 1
	match e.do:
		"explode":
			var base: float = e.damage * maxi(1, _stacks_of(cx.target, e.perStack)) if e.get("perStack") else e.damage
			var dmg: float = base * power * w.stats.damage
			for c in _centers(w, e.get("at"), cx):
				w.emit({"type": "explode", "x": c[0], "y": c[1], "r": e.radius})
				for en in w.enemies:
					if en.dead or en.under:
						continue
					var dx: float = en.x - c[0]
					var dy: float = en.y - c[1]
					var d := MathX.hypot(dx, dy)
					if HurtBox.dist(en, c[0], c[1]) > e.radius + en.def.radius:
						continue
					var nx := dx / d if d > 0.5 else 0.0
					var ny := dy / d if d > 0.5 else 0.0
					Combat.hit_enemy(w, en, {"amount": dmg, "src": cx.src, "dx": nx, "dy": ny, "knock": 160.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "effect", "depth": depth})
		"status":
			var stacks := int(maxf(1, MathX.jround(e.stacks * power)))
			var c := _center(w, e.get("at"), cx)
			if e.has("area"):
				var r: float = cx.get("radius", 30.0) if e.area is String else e.area
				for en in w.enemies:
					if en.dead or en.under:
						continue
					if HurtBox.dist(en, c[0], c[1]) <= r + en.def.radius:
						StatusSys.apply(w, en, e.status, stacks, cx.src, depth)
			elif e.get("target") == "nearest":
				var ex := {}
				if cx.target != null:
					ex[cx.target.id] = true
				var en := nearest_enemy(w, c[0], c[1], 140, ex)
				if en != null:
					StatusSys.apply(w, en, e.status, stacks, cx.src, depth)
			elif cx.target != null:
				StatusSys.apply(w, cx.target, e.status, stacks, cx.src, depth)
		"chain":
			var c := _center(w, e.get("at"), cx)
			var dmg: float = e.damage * power * w.stats.chainDamage
			var jumps: int = int(e.jumps) + int(MathX.jround(w.stats.chainJumps))
			var hit := {}
			var pts := [c[0], c[1] - 4]
			var pos := [c[0], c[1]]
			var strike := func(en: Enemy) -> void:
				hit[en.id] = true
				pts.append_array([en.x, en.y - 3])
				var dx: float = en.x - pos[0]
				var dy: float = en.y - pos[1]
				var d := MathX.hypot(dx, dy)
				if d == 0:
					d = 1
				pos[0] = en.x
				pos[1] = en.y
				Combat.hit_enemy(w, en, {"amount": dmg, "src": cx.src, "dx": dx / d, "dy": dy / d, "knock": 40.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "chain", "depth": depth})
			if e.get("hitTarget") and cx.target != null and not cx.target.dead:
				strike.call(cx.target)
			while jumps > 0:
				jumps -= 1
				var en := nearest_enemy(w, pos[0], pos[1], e.range, hit, e.get("onlyMarked", false) == true)
				if en == null:
					break
				strike.call(en)
			if pts.size() > 2:
				w.emit({"type": "lightning", "pts": pts})
		"strike":
			var t: Enemy = cx.target
			if t == null or t.dead:
				return
			var amount: float = (e.damage + e.get("mult", 1.0) * _stacks_of(t, e.get("perStack"))) * power
			if amount <= 0:
				return
			Combat.hit_enemy(w, t, {"amount": amount, "src": cx.src, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 1, "heavy": false, "combo": 0, "kind": "effect", "depth": depth})
		"spread":
			var t: Enemy = cx.target
			if t == null:
				return
			var n: int = t.status[e.status].stacks
			if n <= 0:
				return
			for en in w.enemies:
				if en == t or en.dead or en.under:
					continue
				if HurtBox.dist(en, t.x, t.y) <= e.radius + en.def.radius:
					StatusSys.apply(w, en, e.status, n, cx.src, depth)
		"heal":
			Combat.heal_player(w, e.amount * power)
		"empower":
			w.player.next_mult *= e.mult
		"fiato":
			w.player.fiato = minf(100, w.player.fiato + e.amount * power * w.stats.fiatoGain)
		"shot":
			var p := w.player
			var base := atan2(p.aim_y, p.aim_x)
			var dmg: float = e.damage * power * w.stats.damage
			for i in int(e.count):
				var a: float = base + ((float(i) / (e.count - 1) - 0.5) * e.spread * 2 if e.count > 1 else 0.0)
				Combat.add_shot(w, {"x": p.x, "y": p.y, "vx": cos(a) * e.speed, "vy": sin(a) * e.speed, "damage": dmg, "life": 70, "friendly": true, "src": cx.src, "kind": "effect"})
		"freeze":
			w.freeze = maxi(w.freeze, int(e.ticks))
		"chordAt":
			var p := w.player
			var en := nearest_enemy(w, p.x, p.y, e.range, null)
			if en != null:
				Combat.trigger_chord(w, en.x, en.y, depth)
		"zone":
			var c := _center(w, null, cx)
			w.zones.append({
				"x": c[0], "y": c[1], "r": e.radius, "t": 0, "dur": int(MathX.jround(e.beats * T.beat_ticks)), "every": 15,
				"damage": e.damage * power * w.stats.damage, "src": cx.src, "depth": depth, "status": e.get("status"), "stacks": e.get("stacks", 0),
			})
		"toll":
			# Un rintocco dalla tua parte: ferisce i nemici, boss compresi.
			var c := _center(w, e.get("at"), cx)
			EnvSys.add_toll(w, c[0], c[1], 0, EnvSys.TOLL.speed, true)
			w.tolls[-1].hurts = e.damage * power * w.stats.damage
		"resetDash":
			w.player.dash_cd = 0
		"notes":
			Combat.add_notes(w, e.amount * power)
		"delay":
			var c := _center(w, null, cx)
			w.delayed.append({"t": int(maxf(1, MathX.jround(e.beats * T.beat_ticks))), "x": c[0], "y": c[1], "effects": e.effects, "depth": depth, "power": power, "src": cx.src})
		"nova":
			var c := _center(w, e.get("at"), cx)
			var dmg: float = e.damage * power * w.stats.damage
			for i in int(e.count):
				var a: float = (float(i) / e.count) * TAU
				Combat.add_shot(w, {"x": c[0], "y": c[1], "vx": cos(a) * e.speed, "vy": sin(a) * e.speed, "damage": dmg, "life": 90, "friendly": true, "src": cx.src, "kind": "effect"})
