class_name StatusSys
## Stati dei nemici e reazioni tra stati (src/game/sim/status.ts).

## Tick tra due reazioni sullo stesso nemico.
const REACTION_COOLDOWN := 30
## Tick dopo uno stordimento in cui un boss non si ferma di nuovo: quattro battute.
const BOSS_STUN_REST := 120


## Aggiunge cumuli di uno stato; scatena reazioni ed effetti al massimo dei cumuli.
static func apply(w: World, e: Enemy, id: String, stacks: int, src: int, depth: int) -> void:
	if e.dead or e.under or stacks <= 0:
		return
	var def: Dictionary = GameData.STATUSES[id]
	var s: StatusSlot = e.status[id]
	var fresh := s.stacks <= 0
	var max_stacks := int(def.maxStacks + (w.stats.poisonMax if id == "poison" else 0.0))
	var add := stacks if def.get("stun") else int(maxf(1, MathX.jround(stacks * w.stats.statusStacks)))
	s.stacks = mini(max_stacks, s.stacks + add)
	var dur: float = def.duration * w.stats.statusDuration
	if def.get("stun"):
		dur = def.duration * w.stats.stunDuration * (0.3 if e.boss != null else 1.0)
		if fresh and e.boss == null:
			e.state = "idle"
			e.t = 0
		if e.boss != null and e.stun_hold <= 0 and e.stun_rest <= 0:
			e.stun_hold = int(MathX.jround(dur))
	s.t = int(MathX.jround(dur))
	s.src = src
	w.emit({"type": "status", "x": e.x, "y": e.y, "status": id})

	if w.tick - e.last_reaction >= REACTION_COOLDOWN:
		for r in GameData.REACTIONS:
			var other = r.b if r.a == id else (r.a if r.b == id else null)
			if other == null or e.status[other].stacks <= 0:
				continue
			e.last_reaction = w.tick
			w.emit({"type": "reaction", "x": e.x, "y": e.y, "id": r.id, "color": r.color})
			Bus.run_effects(w, r.effects, Bus.ctx(e.x, e.y, e, src, depth + 1), w.stats.reactionDamage)
			for c in r.consume:
				e.status[c].stacks = 0
				e.status[c].tick = 0
			break

	if def.has("onMax") and s.stacks >= max_stacks:
		if def.get("consumeOnMax"):
			s.stacks = 0
			s.tick = 0
		Bus.run_effects(w, def.onMax, Bus.ctx(e.x, e.y, e, src, depth + 1), 1.0)


## Danno periodico e scadenza degli stati. Il danno da stato non innesca effetti "al colpo", ma le uccisioni contano.
static func tick_all(w: World) -> void:
	for e in w.enemies:
		if e.dead:
			continue
		if e.stun_hold > 0:
			e.stun_hold -= 1
			if e.stun_hold <= 0:
				e.stun_rest = BOSS_STUN_REST
		elif e.stun_rest > 0:
			e.stun_rest -= 1
		for id in GameData.STATUS_IDS:
			var s: StatusSlot = e.status[id]
			if s.stacks <= 0:
				continue
			var def: Dictionary = GameData.STATUSES[id]
			if def.get("tickEvery") and def.get("tickDamage"):
				s.tick += 1
				if s.tick % int(def.tickEvery) == 0:
					var mult: float = w.stats[def.damageStat] if def.has("damageStat") else 1.0
					Combat.hit_enemy(w, e, {"amount": s.stacks * def.tickDamage * mult, "src": s.src, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "status", "depth": 1})
			s.t -= 1
			if s.t <= 0:
				s.stacks = 0
				s.tick = 0
			if e.dead:
				break


## Un boss si ferma una volta, poi per BOSS_STUN_REST tick lo stato resta (per chi ne fa di più agli storditi) ma non lo ferma:
## prima certi oggetti lo tenevano fermo per quasi tutto lo scontro.
## Il coro del Silenzio non ha un corpo da stordire: lo stato resta (per chi ne fa di più agli storditi), ma non lo ferma. Lo stesso la Prima Voce.
static func is_stunned(e: Enemy) -> bool:
	if e.boss != null and (e.boss.def().has("heldNote") or e.boss.def().has("firstVoice")):
		return false
	return e.status.stun.stacks > 0 and (e.boss == null or e.stun_hold > 0)
