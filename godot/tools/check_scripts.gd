extends SceneTree
## Compila tutti gli script del progetto e riporta gli errori (avvio: --headless -s res://tools/check_scripts.gd).


func _init() -> void:
	var bad := 0
	for path in _scripts("res://"):
		var s = load(path)
		if s == null or (s is GDScript and not s.can_instantiate() and not path.ends_with("check_scripts.gd")):
			bad += 1
	print("script con errori: %d" % bad)
	quit(1 if bad > 0 else 0)


func _scripts(dir: String) -> Array:
	var out := []
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or d == "build":
			continue
		out.append_array(_scripts(dir.path_join(d)))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	return out
