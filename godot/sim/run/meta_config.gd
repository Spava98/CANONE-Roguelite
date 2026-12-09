class_name MetaConfig
## Cosa comporta un insieme di sblocchi per una run (src/meta/unlocks.ts: allUnlocked e metaConfig).
## {lockedRelics: set, lockedPartiture: set, duets: bool, mods: Array, startNotes: int}.


## Configurazione senza limiti: test, simulazioni e debug giocano con tutto sbloccato.
static func all_unlocked() -> Dictionary:
	return {"lockedRelics": {}, "lockedPartiture": {}, "duets": true, "mods": [], "startNotes": 0}


static func from_unlocks(unlocks: Array) -> Dictionary:
	var U: Dictionary = GameData._module("unlocks")
	var has := {}
	for id in unlocks:
		has[id] = true
	var locked_relics := {}
	for pack in U.RELIC_PACKS:
		if has.has(pack):
			continue
		var span: Array = U.RELIC_PACKS[pack]
		for r in GameData.RELICS.slice(int(span[0]), int(span[1])):
			locked_relics[r.id] = true
	var mods := []
	for id in has:
		var u = GameData.UNLOCK_BY_ID.get(id)
		if u != null and u.kind == "power" and u.has("mods"):
			mods.append_array(u.mods)
	var locked_partiture := {}
	if not has.has("partiture_extra"):
		for id in U.LOCKED_PARTITURE:
			locked_partiture[id] = true
	return {
		"lockedRelics": locked_relics, "lockedPartiture": locked_partiture, "duets": has.has("boons_duetti"),
		"mods": mods, "startNotes": int(U.START_NOTES) if has.has("start_notes") else 0,
	}
