class_name Director
## Composizione delle ondate di una stanza da un budget che cresce con la profondità (src/game/run/director.ts).
## Una voce d'ondata è {def, elite}.


static func plan_enemy_waves(depth: int, rng: Rng, elite_room := false, ids: Variant = null, rules: Variant = null) -> Array:
	var pool := GameData.ENEMY_LIST.filter(func(d): return d.minDepth <= depth and d.cost > 0 and (ids == null or ids.has(d.id)))
	var D := GameData.DIFFICULTY
	var early := mini(depth, int(D.budgetSoftCap))
	var late := maxi(0, depth - int(D.budgetSoftCap))
	var budget_mul: float = rules.get("budget", 1.0) if rules != null else 1.0
	var total := MathX.jround((D.budgetBase + early * D.budgetPerLayer + late * D.budgetPerLayerLate) * budget_mul)
	var table: Array = D.wavesByLayer
	var n_waves := int(table[mini(depth, table.size() - 1)])
	var min_cost := INF
	for d in pool:
		min_cost = minf(min_cost, d.cost)
	var waves := []
	var spawners := 0
	for i in n_waves:
		var budget := MathX.jround(total / n_waves) + (1 if i == n_waves - 1 else 0)
		var wave := []
		var supports := 0
		var guard := 0
		while budget >= min_cost and guard < 200:
			guard += 1
			var d: Dictionary = rng.pick(pool)
			if d.cost > budget:
				continue
			if d.ai == "support" and supports >= 1:
				continue
			if d.ai == "spawner" and spawners >= 1:
				continue
			if d.ai == "support":
				supports += 1
			if d.ai == "spawner":
				spawners += 1
			wave.append({"def": d, "elite": null})
			budget -= d.cost
		waves.append(wave)
	var roll := rng.next()
	var elite_chance: float = rules.get("eliteChance", 0.0) if rules != null else 0.0
	if elite_room:
		var n := (2 if depth >= 6 else 1) + int(floor(rules.get("extraElites", 0.0) if rules != null else 0.0))
		var k := 0
		while k < n and k < waves[0].size():
			waves[0][k].elite = rng.pick(GameData.ELITES).id
			k += 1
	elif (depth >= 5 and roll < 0.15 + elite_chance) or (depth < 5 and roll < elite_chance):
		var last: Array = waves[waves.size() - 1]
		if not last.is_empty():
			last[0].elite = rng.pick(GameData.ELITES).id
	return waves


## Ondata di sole élite (eventi che chiedono di combattere).
static func plan_elite_wave(depth: int, rng: Rng) -> Array:
	var pool := GameData.ENEMY_LIST.filter(func(d): return d.minDepth <= maxi(2, depth) and d.cost > 0 and d.ai != "spawner")
	var n := 3 if depth >= 6 else 2
	var wave := []
	for i in n:
		wave.append({"def": rng.pick(pool), "elite": rng.pick(GameData.ELITES).id})
	return wave
