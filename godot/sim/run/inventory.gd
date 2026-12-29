class_name Inventory
## Reliquie, Forme dei Timbri, fusioni e Dissonanze della run (docs/plan/doni-in-oggetti.md).
## I doni non esistono più: i Timbri sono famiglie di reliquie e 3 oggetti dello stesso Timbro danno la sua Forma.


static func _make_source(id: String, kind: String, m: Dictionary) -> Dictionary:
	var reactions: Array = m.get("reactions", [])
	var counters := []
	counters.resize(reactions.size())
	counters.fill(0)
	return {
		"id": id, "kind": kind, "power": 1.0, "mods": m.get("mods", []), "reactions": reactions,
		"counters": counters, "flags": m.get("flags", []), "dashStrike": m.get("dashStrike"),
	}


## Quanti oggetti di ogni Timbro possiedi (un Duetto conta per i suoi due Timbri).
static func timbro_counts(relics: Array) -> Dictionary:
	var counts := {}
	for id in relics:
		for t in GameData.relic_timbri(id):
			counts[t] = int(counts.get(t, 0)) + 1
	# Il foglio bianco prende il Timbro che hai di più (a pari merito, quello arrivato prima).
	if relics.has("foglio_bianco") and not counts.is_empty():
		var most = null
		for t in counts:
			if most == null or counts[t] > counts[most]:
				most = t
		counts[most] += 1
	return counts


## Ricostruisce le fonti attive (reliquie, Forme, Sagrato), le regole speciali e le statistiche.
## Una Forma si prende al terzo oggetto del suo Timbro e resta per tutta la run; se ne hanno al più FORM_MAX.
static func rebuild_sources(w: World) -> void:
	var counts := timbro_counts(w.relics)
	for t in GameData.TIMBRO_IDS:
		if int(counts.get(t, 0)) >= GameData.FORM_SIZE and not w.forms.has(t) and w.forms.size() < GameData.FORM_MAX:
			w.forms.append(t)
			w.offer_log.append("form:%s" % t)
			w.emit({"type": "formGain", "timbro": t, "x": w.player.x, "y": w.player.y})
			Feats.form(w, t)
	var sources := []
	for id in w.relics:
		sources.append(_make_source(id, "relic", GameData.RELIC_BY_ID[id]))
	for t in w.forms:
		sources.append(_make_source(GameData.TIMBRO_FORMS[t].id, "form", GameData.TIMBRO_FORMS[t]))
	# Potere permanente del Sagrato: una fonte in più, sempre attiva.
	if not w.base_mods.is_empty() or not w.base_flags.is_empty():
		sources.append(_make_source("meta", "relic", {"mods": w.base_mods, "flags": w.base_flags}))
	w.sources = sources
	w.flags = {}
	for s in sources:
		for f in s.flags:
			w.flags[f] = true
	w.timbri = counts.size()
	# Lo scatto che ferisce si somma: ogni oggetto aggiunge i suoi danni e i suoi effetti.
	w.dash_strike = null
	for s in sources:
		if s.dashStrike == null:
			continue
		if w.dash_strike == null:
			w.dash_strike = {"damage": 0.0, "effects": [], "power": 1.0}
		w.dash_strike.damage += float(s.dashStrike.damage)
		w.dash_strike.effects.append_array(s.dashStrike.effects)
	w.refresh_stats()


## Estrae una reliquia non posseduta. Con `force` la rarità è fissata (eventi, stanze élite e segrete);
## con `timbro` si pesca nella famiglia di quel Timbro (stanze dei Timbri, negozio), o in tutto il pool
## se la famiglia è esaurita.
static func pick_relic(w: World, rng: Rng, exclude: Array = [], force: Variant = null, timbro: Variant = null) -> Variant:
	var waiting := w.waiting_items()
	var avail := GameData.RELICS.filter(func(r): return not w.relics.has(r.id) and not waiting.has(r.id) and not exclude.has(r.id) and not w.meta.lockedRelics.has(r.id) and (not r.get("weapon") or r.weapon == w.weapon.id))
	if avail.is_empty():
		return null
	var W: Dictionary = GameData.ECONOMY.relicWeights
	var leg: float = W.legendary + W.legendaryPerLayer * w.depth
	var roll = rng.next() * (W.common + W.rare + leg)
	var rarity: String = force if force != null else ("common" if roll < W.common else ("rare" if roll < W.common + W.rare else "legendary"))
	# Spartito strappato: mai reliquie comuni.
	if rarity == "common" and w.flags.has("noCommonRelics"):
		rarity = "rare"
	if timbro != null:
		var fam := avail.filter(func(r): return GameData.relic_timbri(r.id).has(timbro))
		if not fam.is_empty():
			avail = fam
			# Le famiglie non hanno leggendarie: una leggendaria estratta diventa rara.
			if rarity == "legendary" and not avail.any(func(r): return r.rarity == "legendary"):
				rarity = "rare"
	var list := avail.filter(func(r): return r.rarity == rarity)
	if list.is_empty() and w.flags.has("noCommonRelics"):
		list = avail.filter(func(r): return r.rarity != "common")
	return rng.pick(list if not list.is_empty() else avail).id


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
