class_name Rules
## Regole di una run e Contrappunto (src/data/contrappunto.ts). Le regole sono un Dictionary
## con le chiavi della versione TS (enemyHp, bossIdle, countdown…); il Contrappunto un Dictionary id → grado.

static var C: Dictionary = GameData.CONTRAPPUNTO
static var LOOP_DEPTH: int = int(C.LOOP_DEPTH)
static var LOOP_HEAT: int = int(C.LOOP_HEAT)
static var LOOP_BOSS_HP: float = C.LOOP_BOSS_HP


static func base() -> Dictionary:
	return {
		"enemyHp": 1.0, "enemyDamage": 1.0, "enemySpeed": 1.0, "bossHp": 1.0, "bossIdle": 1.0, "budget": 1.0, "prices": 1.0,
		"notes": 1.0, "invuln": 1.0, "voiceDamage": 1.0, "heal": 1.0, "maxHp": 1.0, "projSpeed": 1.0, "windup": 1.0,
		"eliteChance": 0.0, "extraElites": 0.0, "countdown": 0.0, "silences": 0.0, "extraVoices": 0.0, "startNotes": 0.0,
	}


static func _rank(m: Dictionary, h: Dictionary) -> int:
	return clampi(int(floor(h.get(m.id, 0))), 0, int(m.ranks))


static func clamp_heat(h: Dictionary) -> Dictionary:
	var out := {}
	for m in C.HEAT_MODS:
		var r := _rank(m, h)
		if r > 0:
			out[m.id] = r
	return out


## Livello del Contrappunto: somma dei gradi.
static func heat_level(h: Dictionary) -> int:
	var s := 0
	for m in C.HEAT_MODS:
		s += _rank(m, h)
	return s


## Gradi di Contrappunto sparsi a caso sopra quelli dati (sfide, giri dell'endless).
static func random_heat(rng: Rng, grades: int, base_heat: Dictionary = {}) -> Dictionary:
	var h := base_heat.duplicate()
	for g in grades:
		var open: Array = C.HEAT_MODS.filter(func(m): return h.get(m.id, 0) < m.ranks)
		if open.is_empty():
			break
		var m: Dictionary = rng.pick(open)
		h[m.id] = h.get(m.id, 0) + 1
	return h


## Somma i gradi a regole esistenti.
static func apply_heat(rules: Dictionary, h: Dictionary) -> Dictionary:
	var r := rules.duplicate()
	for m in C.HEAT_MODS:
		var rank := _rank(m, h)
		if rank == 0:
			continue
		for k in m.per:
			r[k] += m.per[k] * rank
		if m.has("countdown"):
			var s: float = m.countdown[rank - 1]
			r.countdown = minf(r.countdown, s) if r.countdown > 0 else s
	return r


## Le regole non devono mai azzerare il gioco: tetti minimi ai moltiplicatori che scendono.
static func sanitize(r: Dictionary) -> Dictionary:
	var out := r.duplicate()
	out.bossIdle = maxf(0.5, r.bossIdle)
	out.notes = maxf(0.2, r.notes)
	out.invuln = maxf(0.25, r.invuln)
	out.voiceDamage = maxf(0.2, r.voiceDamage)
	out.heal = maxf(0, r.heal)
	out.maxHp = maxf(0.3, r.maxHp)
	out.windup = maxf(0.6, r.windup)
	out.eliteChance = minf(1, r.eliteChance)
	out.silences = minf(3, r.silences)
	return out


## Regole di una run con un mutatore della settimanale (mutatorRules in src/data/mutators.ts).
static func mutator_rules(id: Variant) -> Dictionary:
	var r := base()
	var m = GameData.MUTATOR_BY_ID.get(id) if id is String else null
	if m != null:
		r.merge(m.get("rules", {}), true)
	return r
