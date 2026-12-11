class_name RunSave
## Porting di src/meta/runsave.ts: run salvata a metà. Configurazione e stato all'ingresso dell'ultima
## stanza (World.checkpoint); si riscrive a ogni stanza e si cancella quando la run finisce.
## Riprendendo, la stanza in corso ricomincia dall'ingresso.
## RunSave = {v: 1, version, savedAt, cfg, ranked, challenge, trueFinal, cp, info: {biome, layer, rooms, loop}}.

const STORAGE_PATH := "user://run.json"
const GAME_VERSION := "1.1.0"


## Il mondo di una run da una configurazione (runWorld in src/main.ts).
static func world_for(cfg: Dictionary, true_final: bool) -> World:
	return World.new(cfg.seed, {
		"weapon": cfg.weapon, "unlocks": cfg.pool, "character": cfg.character, "arrangement": cfg.arrangement,
		"heat": cfg.heat, "rules": Rules.mutator_rules(cfg.get("mutator")), "trueFinal": true_final,
	})


## Salva la run (ultimo checkpoint del mondo). Falso se non c'è checkpoint o il disco non risponde.
static func write(w: World, cfg: Dictionary, ranked: bool, challenge: Variant, path := STORAGE_PATH, now := -1) -> bool:
	if w.checkpoint == null:
		return false
	if now < 0:
		now = int(Time.get_unix_time_from_system() * 1000)
	var s := {
		"v": 1, "version": GAME_VERSION, "savedAt": now, "cfg": cfg, "ranked": ranked, "challenge": challenge, "trueFinal": w.true_final,
		"cp": w.checkpoint, "info": {"biome": w.biome.id, "layer": int(w.node.layer), "rooms": w.rooms_cleared, "loop": w.loop},
	}
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(s))
	f.close()
	return DirAccess.rename_absolute(tmp, path) == OK


## La run salvata, o null se non c'è o non si legge.
static func read(path := STORAGE_PATH) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var s = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not s is Dictionary or int(s.get("v", 0)) != 1 or not s.get("cfg") is Dictionary or not s.get("cp") is Dictionary or not s.get("info") is Dictionary:
		return null
	return Profile.ints(s)


static func clear(path := STORAGE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Riprende una run salvata: mondo con la stessa configurazione, poi rientro nella stanza. null se non riesce.
static func resume(s: Dictionary) -> World:
	var w := world_for(s.cfg, bool(s.trueFinal))
	return w if w.restore(s.cp) else null
