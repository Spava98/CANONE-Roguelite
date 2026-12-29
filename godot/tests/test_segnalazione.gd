extends TestCase
## «Segnala un problema» (game/bug_report.gd): dice quello che serve e non il nome utente.

func test_testo_della_segnalazione() -> void:
	var p := Profile.new_profile(0)
	var t := BugReport.text(p, null)
	check(t.contains(RunSave.GAME_VERSION) and t.contains("Profilo: 0 run"), "versione e profilo dal menu")
	var w := World.new("SEGNALA", {"weapon": "diapason"})
	t = BugReport.text(p, w, "SEGNALA")
	check(t.contains("Run: SEGNALA") and t.contains(w.biome.id) and t.contains("diapason"), "punto della run")


func test_errori_senza_nome_utente() -> void:
	var home := OS.get_environment("USERPROFILE")
	check(home == "" or not BugReport.clean("ERROR: %s/x.gd e %s\\y" % [home.replace("\\", "/"), home]).contains(home.get_file()), "cartella personale tolta")
	var dir := "user://test_logs"
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("godot.log"), FileAccess.WRITE)
	for i in 20:
		f.store_string("riga normale\nSCRIPT ERROR: errore %d\n   at: posto %d\n" % [i, i])
	f.store_string("ERROR: BUG: Unreferenced static string to 0: x\n   at: unref (core)\nERROR: 2 resources still in use at exit\n")
	f.close()
	var e := BugReport.last_errors(dir)
	check_eq(e.size(), BugReport.MAX_ERRORS, "solo gli ultimi")
	check_eq(e[-1], "at: posto 19", "con la riga del posto")
	check_eq(BugReport.last_errors("user://non_esiste"), [], "senza registri niente errori")
	DirAccess.remove_absolute(dir.path_join("godot.log"))
	DirAccess.remove_absolute(dir)
