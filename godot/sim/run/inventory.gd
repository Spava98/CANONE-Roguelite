class_name Inventory
## Reliquie, doni, fusioni e Dissonanze della run (src/game/run/inventory.ts).
## Un dono posseduto è {id, rarity, level}; un'opzione di dono {id, rarity, level, replaces}.

## Probabilità che un Duetto disponibile sostituisca l'ultima opzione.
const DUO_CHANCE := 0.4


static func _make_source(id: String, kind: String, power: float, m: Dictionary) -> Dictionary:
	var reactions: Array = m.get("reactions", [])
	var counters := []
	counters.resize(reactions.size())
	counters.fill(0)
	return {
		"id": id, "kind": kind, "power": power, "mods": m.get("mods", []), "reactions": reactions,
		"counters": counters, "flags": m.get("flags", []), "dashStrike": m.get("dashStrike"),
	}


## Ricostruisce le fonti attive (reliquie + doni), le regole speciali e le statistiche.
static func rebuild_sources(w: World) -> void:
	var sources := []
	for id in w.relics:
		sources.append(_make_source(id, "relic", 1.0, GameData.RELIC_BY_ID[id]))
	for b in w.boons:
		sources.append(_make_source(b.id, "boon", GameData.boon_power(b.rarity, b.level), GameData.BOON_BY_ID[b.id]))
	# Potere permanente del Sagrato: una fonte in più, sempre attiva.
	if not w.base_mods.is_empty() or not w.base_flags.is_empty():
		sources.append(_make_source("meta", "relic", 1.0, {"mods": w.base_mods, "flags": w.base_flags}))
	w.sources = sources
	w.flags = {}
	for s in sources:
		for f in s.flags:
			w.flags[f] = true
	var timbri := {}
	for b in w.boons:
		var def: Dictionary = GameData.BOON_BY_ID[b.id]
		if not def.get("duo"):
			timbri[def.timbro] = true
	w.timbri = timbri.size()
	w.dash_strike = null
	for s in sources:
		if s.dashStrike != null:
			w.dash_strike = {"damage": s.dashStrike.damage * s.power, "effects": s.dashStrike.effects, "power": s.power}
	w.refresh_stats()


## Estrae una reliquia non posseduta. Con `force` la rarità è fissata (eventi, stanze élite e segrete).
static func pick_relic(w: World, rng: Rng, exclude: Array = [], force: Variant = null) -> Variant:
	var avail := GameData.RELICS.filter(func(r): return not w.relics.has(r.id) and not exclude.has(r.id) and not w.meta.lockedRelics.has(r.id) and (not r.get("weapon") or r.weapon == w.weapon.id))
	if avail.is_empty():
		return null
	var W: Dictionary = GameData.ECONOMY.relicWeights
	var leg: float = W.legendary + W.legendaryPerLayer * w.depth
	var roll = rng.next() * (W.common + W.rare + leg)
	var rarity: String = force if force != null else ("common" if roll < W.common else ("rare" if roll < W.common + W.rare else "legendary"))
	var list := avail.filter(func(r): return r.rarity == rarity)
	return rng.pick(list if not list.is_empty() else avail).id


static func _roll_rarity(rng: Rng, layer: int) -> String:
	var B: Dictionary = GameData.ECONOMY.boonRarity
	var epic: float = B.epic + B.epicPerLayer * layer
	var rare: float = epic + B.rare + B.rarePerLayer * layer
	var r := rng.next()
	if r < epic:
		return "epic"
	if r < rare:
		return "rare"
	return "common"


static func _owned(w: World, id: String) -> Variant:
	for o in w.boons:
		if o.id == id:
			return o
	return null


## Tre doni tra cui scegliere. Un dono già posseduto ricompare come potenziamento;
## uno nuovo in uno slot occupato indica quale dono sostituisce.
static func boon_options(w: World, timbro: String, rng: Rng) -> Array:
	var cands := []
	for b in GameData.BOONS:
		if b.get("duo") or b.timbro != timbro:
			continue
		# La rarità si estrae sempre, così le opzioni non dipendono dall'ordine in cui si scartano.
		var rarity := _roll_rarity(rng, w.depth)
		var owned = _owned(w, b.id)
		if owned != null:
			if owned.level < GameData.MAX_BOON_LEVEL:
				cands.append({"id": b.id, "rarity": owned.rarity, "level": owned.level + 1, "replaces": null})
			continue
		var slot_owner = null
		if b.get("slot"):
			for o in w.boons:
				if GameData.BOON_BY_ID[o.id].get("slot") == b.slot:
					slot_owner = o
					break
		cands.append({"id": b.id, "rarity": rarity, "level": 1, "replaces": slot_owner.id if slot_owner != null else null})
	for i in range(cands.size() - 1, 0, -1):
		var j := rng.int_below(i + 1)
		var tmp = cands[i]
		cands[i] = cands[j]
		cands[j] = tmp
	# Spartito strappato: due sole opzioni, ma mai comuni.
	var two := w.flags.has("twoBoonOptions")
	var options := []
	for o in cands.slice(0, 2 if two else 3):
		if two and o.rarity == "common":
			o = o.duplicate()
			o.rarity = "rare"
		options.append(o)

	# Duetti: se possiedi doni di entrambi i Timbri di un Duetto, a volte ne compare uno.
	var owned_timbri := {}
	for o in w.boons:
		var def: Dictionary = GameData.BOON_BY_ID[o.id]
		if not def.get("duo"):
			owned_timbri[def.timbro] = true
	var duos := []
	for b in GameData.BOONS:
		var duo = b.get("duo")
		if not duo or not w.meta.duets or not duo.has(timbro) or not owned_timbri.has(duo[0]) or not owned_timbri.has(duo[1]):
			continue
		var owned = _owned(w, b.id)
		if owned != null:
			if owned.level < GameData.MAX_BOON_LEVEL:
				duos.append({"id": b.id, "rarity": "duo", "level": owned.level + 1, "replaces": null})
		else:
			duos.append({"id": b.id, "rarity": "duo", "level": 1, "replaces": null})
	var roll := rng.next()
	var pick_idx := rng.int_below(maxi(1, duos.size()))
	if not duos.is_empty() and not options.is_empty() and roll < DUO_CHANCE:
		options[options.size() - 1] = duos[pick_idx]
	return options


## Una Dissonanza non ancora posseduta.
static func pick_dissonance(w: World, rng: Rng) -> Variant:
	var avail := GameData.DISSONANCES.filter(func(d): return not w.relics.has(d.id))
	return rng.pick(avail).id if not avail.is_empty() else null


## Fonde le coppie di reliquie complete. Ritorna le fusioni avvenute.
static func apply_fusions(w: World) -> Array:
	var done := []
	for f in GameData.FUSIONS:
		if w.relics.has(f.into) or not f.from.all(func(id): return w.relics.has(id)):
			continue
		w.relics = w.relics.filter(func(id): return not f.from.has(id))
		w.relics.append(f.into)
		done.append(f)
	if not done.is_empty():
		rebuild_sources(w)
	return done


static func apply_boon(w: World, opt: Dictionary) -> void:
	w.boons_taken[opt.id] = true
	if opt.replaces != null:
		w.boons = w.boons.filter(func(b): return b.id != opt.replaces)
	var owned = _owned(w, opt.id)
	if owned != null:
		owned.level = opt.level
		owned.rarity = opt.rarity
	else:
		w.boons.append({"id": opt.id, "rarity": opt.rarity, "level": opt.level})
	rebuild_sources(w)
