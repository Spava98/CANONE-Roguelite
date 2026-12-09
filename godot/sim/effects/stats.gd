class_name Stats
## Statistiche del giocatore modificate da reliquie e doni (src/game/effects/stats.ts).
## Le statistiche sono un Dictionary con le chiavi della versione TS (damage, echoDamage, …).


## Valori di partenza: arrivano dal tuning, così il feel resta regolabile.
static func base_stats(voices: float) -> Dictionary:
	return {
		"damage": 1.0, "echoDamage": T.echo_damage_mult, "heavyDamage": 1.0, "onBeatDamage": 1.0, "critChance": 0.0, "critMult": 2.0,
		"speed": T.player_speed, "dashCooldown": float(T.dash_cooldown_ticks), "maxHp": float(T.player_max_hp), "damageTaken": 1.0,
		"chordDamage": T.chord_damage, "chordRadius": T.chord_radius, "chordWindow": float(T.chord_window_ticks),
		"voices": voices, "echoDelayBeats": float(T.echo_delay_beats),
		"notesGain": 1.0, "burnDamage": 1.0, "statusDuration": 1.0, "chainDamage": 1.0, "chainJumps": 0.0,
		"bleedDamage": 1.0, "poisonDamage": 1.0, "stunDuration": 1.0, "reactionDamage": 1.0,
		"shopPrice": 1.0, "damageFlat": 0.0, "enemyProjSpeed": 1.0, "statusStacks": 1.0, "parryWindow": 0.0, "poisonMax": 0.0, "enemySpeed": 1.0,
		"playerDamage": 1.0, "weaponRange": 1.0, "chargeSpeed": 1.0, "arrowPierce": 0.0, "detonateDamage": 1.0,
		"bellMax": 0.0, "bellRadius": 1.0, "bellDamage": 1.0, "beamRange": 1.0, "pulseDamage": 1.0,
		"fiatoGain": 1.0, "partituraCost": 1.0,
	}


## Un moltiplicatore scalato con la potenza del dono: ×1.5 a potenza 2 diventa ×2.
static func scale_mul(mul: float, power: float) -> float:
	return 1 + (mul - 1) * power


## Statistiche finali: base × prodotto dei moltiplicatori + somma delle aggiunte.
## `sources`: elenco di {mods: Array, power: float}.
static func compute(sources: Array, voices: float, timbri: int = 0) -> Dictionary:
	var s := base_stats(voices)
	var mul := {}
	var add := {}
	for k in s:
		mul[k] = 1.0
		add[k] = 0.0
	for src in sources:
		for m in src.mods:
			if m.has("when"):
				continue
			if m.has("mul"):
				mul[m.stat] *= scale_mul(m.mul, src.power)
			if m.has("add"):
				add[m.stat] += m.add * src.power
			if m.has("perTimbro"):
				add[m.stat] += minf(m.get("cap", INF), m.perTimbro * timbri)
	for k in s:
		s[k] = s[k] * mul[k] + add[k]
	s.voices = clampf(MathX.jround(s.voices), 0, SimConst.MAX_VOICES)
	s.echoDelayBeats = maxf(1, MathX.jround(s.echoDelayBeats))
	s.maxHp = maxf(10, MathX.jround(s.maxHp))
	s.dashCooldown = maxf(0, MathX.jround(s.dashCooldown))
	s.critChance = clampf(s.critChance, 0, 1)
	s.chordWindow = maxf(0, MathX.jround(s.chordWindow))
	s.arrowPierce = maxf(0, MathX.jround(s.arrowPierce))
	s.bellMax = MathX.jround(s.bellMax)
	s.shopPrice = maxf(0.1, s.shopPrice)
	s.damageFlat = maxf(0, s.damageFlat)
	return s
