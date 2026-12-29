class_name RunSave
## Porting di src/meta/runsave.ts: run salvata a metà. Configurazione e stato all'ingresso dell'ultima
## stanza (World.checkpoint); si riscrive a ogni stanza e si cancella quando la run finisce.
## Riprendendo, la stanza in corso ricomincia dall'ingresso.
## RunSave = {v: 1, version, savedAt, cfg, ranked, challenge, trueFinal, cp, info: {biome, layer, rooms, loop}}.

const STORAGE_PATH := "user://run.json"
const GAME_VERSION := "1.2.0-beta1"


## Il mondo di una run da una configurazione (runWorld in src/main.ts).
static func world_for(cfg: Dictionary, true_final: bool) -> World:
	return World.new(cfg.seed, {
		"weapon": cfg.weapon, "unlocks": cfg.pool, "character": cfg.character, "arrangement": cfg.arrangement,
		"heat": cfg.heat, "rules": Rules.mutator_rules(cfg.get("mutator")), "trueFinal": true_final,
		"meet": cfg.get("meet", []), "secrets": cfg.get("secrets", []), "pages": cfg.get("pages", []), "hidden": cfg.get("hidden", {}),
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
	return Profile.write_safe(path, s)


## La run salvata (o la copia della stanza prima, se il file è rovinato); null se non c'è o non si legge.
static func read(path := STORAGE_PATH) -> Variant:
	for file: String in [path, path + ".bak"]:
		var s = _valid(Profile.read_dict(file))
		if s != null:
			return s
	return null


static func _valid(s: Variant) -> Variant:
	if not s is Dictionary or int(s.get("v", 0)) != 1 or not s.get("cfg") is Dictionary or not s.get("cp") is Dictionary or not s.get("info") is Dictionary:
		return null
	return Profile.ints(s)


static func clear(path := STORAGE_PATH) -> void:
	# Prima la copia: se ci si ferma a metà, una run finita non deve tornare.
	for file: String in [path + ".bak", path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## Riprende una run salvata: mondo con la stessa configurazione, poi rientro nella stanza. null se non riesce.
static func resume(s: Dictionary) -> World:
	var w := world_for(s.cfg, bool(s.trueFinal))
	return w if w.restore(s.cp) else null
