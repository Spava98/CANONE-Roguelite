extends SceneTree
## Runner dei test headless. Avvio dalla cartella godot/:
##   Godot_v4.6.2-stable_win64_console.exe --headless --path . -s res://tests/run_tests.gd
## Esegue ogni metodo `test_*` dei file res://tests/test_*.gd. Codice d'uscita 0 se tutto passa.


func _init() -> void:
	var files := DirAccess.get_files_at("res://tests")
	files.sort()
	var passed := 0
	var failed := 0
	for file in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")) or file == "test_case.gd":
			continue
		var script: GDScript = load("res://tests/%s" % file)
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			var tc: TestCase = script.new()
			tc.call(name)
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
	print("\n%d passati, %d falliti" % [passed, failed])
	quit(1 if failed > 0 else 0)
