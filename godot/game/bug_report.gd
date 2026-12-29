class_name BugReport
## «Segnala un problema»: il testo da incollare in un messaggio (menu principale e pausa). Il gioco non manda niente da solo.
## Dentro ci sono versione, computer, punto della run e ultimi errori; mai il nome utente di Windows.

const LOG_DIR := "user://logs"
const MAX_ERRORS := 8
## Avvisi del motore mentre si chiude: non dicono niente e coprirebbero gli errori veri.
const NOISE := ["Unreferenced static string", "at exit", "were leaked"]


## `run`: codice della run (o ultimo seme); `w`: il mondo in corso, o null dal menu.
static func text(profile: Dictionary, w: World, run := "", log_dir := LOG_DIR) -> String:
	var s: Dictionary = profile.settings
	var out := [
		"CANONE %s" % RunSave.GAME_VERSION,
		"%s %s, %s, %s" % [OS.get_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), OS.get_processor_name()],
		"Schermo %s, %s, x%d, vsync %s, lingua %s, velocità %s" % [DisplayServer.screen_get_size(), s.window, int(s.scale), s.vsync, s.lang, s.speed],
		"Profilo: %d run, %d vittorie" % [int(profile.runs), int(profile.wins)],
	]
	if w != null:
		out.append("Run: %s" % run)
		out.append("%s, stanza %s (%s), giro %d, tick %d, %s con %s" % [
			w.biome.id, w.node.get("template", "?"), w.node.kind, w.loop, w.tick, w.character, w.weapon.id])
	elif not profile.history.is_empty():
		var h: Dictionary = profile.history[0]
		out.append("Ultima run: %s, %s con %s, livello %d, %s" % [h.seed, h.character, h.weapon, int(h.biome) + 1, h.outcome])
	var errors := last_errors(log_dir)
	if not errors.is_empty():
		out.append("Errori:")
		out.append_array(errors)
	return "\n".join(out)


## Le ultime righe di errore dei registri: quello di adesso e quello della volta prima, se il gioco si era chiuso da solo.
static func last_errors(log_dir := LOG_DIR) -> Array:
	var files := Array(DirAccess.get_files_at(log_dir)) if DirAccess.dir_exists_absolute(log_dir) else []
	files = files.filter(func(f): return f.ends_with(".log"))
	files.sort_custom(func(a, b): return FileAccess.get_modified_time(log_dir.path_join(a)) > FileAccess.get_modified_time(log_dir.path_join(b)))
	var out := []
	for f in files.slice(0, 2):
		var mine := []
		var take := 0
		for line in FileAccess.get_file_as_string(log_dir.path_join(f)).split("\n"):
			# Dopo l'errore, la riga che dice dove.
			if line.contains("ERROR:") or line.contains("CrashHandlerException"):
				take = 0 if NOISE.any(func(x): return line.contains(x)) else 2
			if take > 0 and line.strip_edges() != "":
				mine.append(clean(line.strip_edges().left(200)))
				take -= 1
		out.append_array(mine.slice(-MAX_ERRORS))
	return out


## Toglie la cartella personale, che contiene il nome utente.
static func clean(line: String) -> String:
	var home := OS.get_environment("USERPROFILE")
	if home == "":
		return line
	return line.replacen(home.replace("\\", "/"), "~").replacen(home, "~")
