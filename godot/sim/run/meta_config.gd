class_name MetaConfig
## Cosa comporta un insieme di sblocchi per una run (src/meta/unlocks.ts: allUnlocked e metaConfig).
## {lockedRelics: set, lockedPartiture: set, mods: Array, startNotes: int}.


## Configurazione senza limiti: test, simulazioni e debug giocano con tutto sbloccato.
static func all_unlocked() -> Dictionary:
	return {"lockedRelics": {}, "lockedPartiture": {}, "mods": [], "startNotes": 0}


static func from_unlocks(unlocks: Array) -> Dictionary:
	var U: Dictionary = GameData._module("unlocks")
	var has := {}
	for id in unlocks:
		has[id] = true
	var locked_relics := {}
	for pack in U.RELIC_PACKS:
		if has.has(pack):
			continue
		# Un pacchetto è l'elenco delle sue reliquie (boons_duetti: i Duetti a due Timbri).
		for id in U.RELIC_PACKS[pack]:
			locked_relics[id] = true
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
		"lockedRelics": locked_relics, "lockedPartiture": locked_partiture,
		"mods": mods, "startNotes": int(U.START_NOTES) if has.has("start_notes") else 0,
	}
