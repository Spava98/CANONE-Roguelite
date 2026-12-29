class_name Dialogue
## Porting di src/meta/dialogue.ts: chi dice cosa nel Sagrato, e i frammenti di lore del codex.


## Vero se il profilo soddisfa tutte le condizioni presenti.
static func cond_holds(c: Variant, p: Dictionary) -> bool:
	if not c is Dictionary:
		return true
	var last = p.history[0] if not p.history.is_empty() else null
	if c.has("minRuns") and p.runs < c.minRuns:
		return false
	if c.has("maxRuns") and p.runs > c.maxRuns:
		return false
	if c.has("minWins") and p.wins < c.minWins:
		return false
	if c.has("lastOutcome") and (last == null or last.outcome != c.lastOutcome):
		return false
	if c.has("lastKilledBy") and (last == null or last.outcome != "dead" or last.get("killedBy") != c.lastKilledBy):
		return false
	if c.has("killedBy") and not p.killedBy.get(c.killedBy, 0):
		return false
	if c.has("bossKilled") and not p.bossKills.get(c.bossKilled, 0):
		return false
	if c.has("seenBiome") and not p.seen.biomes.has(c.seenBiome):
		return false
	if c.has("weaponUsed") and not p.weaponRuns.get(c.weaponUsed, 0):
		return false
	if c.has("unlock") and not p.unlocks.has(c.unlock):
		return false
	if c.has("here") and not Profile.is_back(p, c.here):
		return false
	if c.has("away") and Profile.is_back(p, c.away):
		return false
	if c.has("pageMissing") and Pages.gift(p) == "":
		return false
	if c.has("hint") and Pages.hint(p) != c.hint:
		return false
	if c.has("after") and not p.dialogue.seen.has(c.after):
		return false
	return true


## La conversazione che un personaggio fa adesso: la più importante tra quelle valide e non ancora dette
## (a parità di priorità, la prima nell'elenco); se non ce ne sono, una battuta di riserva. null se nessuna.
## Quelle con `turn` a parità di priorità si danno il cambio: una per run, finché valgono.
static func pick_conversation(npc: String, p: Dictionary) -> Variant:
	var best = null
	for c in GameData.CONVERSATIONS:
		if c.npc != npc:
			continue
		if c.get("once", false) and p.dialogue.seen.has(c.id):
			continue
		if not cond_holds(c.get("when"), p):
			continue
		if best == null or c.priority > best.priority:
			best = c
	if best != null and best.get("turn", false):
		var turns: Array = GameData.CONVERSATIONS.filter(func(c): return c.npc == npc and c.get("turn", false) and c.priority == best.priority and cond_holds(c.get("when"), p))
		return turns[int(p.runs) % turns.size()]
	return best


## Segna una conversazione come ascoltata (nuovo profilo).
static func mark_heard(p: Dictionary, id: String) -> Dictionary:
	if p.dialogue.seen.has(id):
		return p
	var q := p.duplicate(true)
	q.dialogue.seen.append(id)
	return q


## Frammenti di lore nuovi dopo una run: {profile, found}.
static func grant_lore(p: Dictionary) -> Dictionary:
	var found := []
	for l in GameData.LORE:
		if not p.seen.lore.has(l.id) and cond_holds(l.get("when"), p):
			found.append(l.id)
	if found.is_empty():
		return {"profile": p, "found": found}
	var q := p.duplicate(true)
	q.seen.lore.append_array(found)
	return {"profile": q, "found": found}
