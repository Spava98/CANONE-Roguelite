extends SceneTree
## Runner dei test headless. Avvio dalla cartella godot/:
##   Godot_v4.6.2-stable_win64_console.exe --headless --path . -s res://tests/run_tests.gd [-- only=<nome>]
## Esegue ogni metodo `test_*` dei file res://tests/test_*.gd. Codice d'uscita 0 se tutto passa;
## 1 se un test fallisce, se un file non si carica o non contiene test, o se `only=` non trova niente.


## Conta gli errori di script: in GDScript un errore a runtime interrompe il test senza eccezioni,
## quindi senza questo un test abortito risulterebbe passato.
class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		# Gli avvisi (push_warning) sono rifiuti previsti, non errori.
		if _error_type != Logger.ERROR_TYPE_WARNING:
			count += 1


var _ran := false


## I test partono al primo frame: prima la radice non è ancora nell'albero e i nodi aggiunti (test_app)
## non riceverebbero _ready.
func _process(_delta: float) -> bool:
	if not _ran:
		_ran = true
		_run_all()
	return false


func _run_all() -> void:
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	TestCase.tree = self
	var files := DirAccess.get_files_at("res://tests")
	files.sort()
	# `-- only=builds` esegue solo tests/test_builds.gd.
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = "test_%s.gd" % a.trim_prefix("only=")
	var passed := 0
	var failed := 0
	var found := 0
	for file in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")) or file == "test_case.gd" or (only != "" and file != only):
			continue
		found += 1
		var load_errors := errors.count
		var script := load("res://tests/%s" % file) as GDScript
		# Un file che non compila (o che usa codice rotto) non ha metodi: senza questo passerebbe con "0 passati".
		if script == null or not script.can_instantiate() or errors.count > load_errors:
			failed += 1
			print("  FAIL  %s :: non si carica (vedi gli errori sopra)" % file)
			continue
		var ran := passed + failed
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			var tc: TestCase = script.new()
			var errors_before := errors.count
			tc.call(name)
			if errors.count > errors_before:
				tc.failures.append("%d errori di script durante il test (vedi sopra)" % (errors.count - errors_before))
			if tc.failures.is_empty():
				passed += 1
				print("  ok    %s :: %s" % [file, name])
			else:
				failed += 1
				print("  FAIL  %s :: %s" % [file, name])
				for f in tc.failures.slice(0, 10):
					print("        - " + f)
				if tc.failures.size() > 10:
					print("        … e altri %d" % (tc.failures.size() - 10))
		if passed + failed == ran:
			failed += 1
			print("  FAIL  %s :: nessun test nel file" % file)
	if found == 0:
		failed += 1
		print("  FAIL  nessun file di test trovato%s" % (" per only=%s" % only if only != "" else ""))
	print("\n%d passati, %d falliti" % [passed, failed])
	quit(1 if failed > 0 else 0)
