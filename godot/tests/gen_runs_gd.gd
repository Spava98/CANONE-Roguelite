extends SceneTree
## Registra golden/runs_gd.json, golden/configs_gd.json, golden/maps_gd.json e golden/builds_gd.json: le run di runs.json e configs.json
## giocate da Godot, e una run a copione per ogni reliquia e Partitura. Dai doni diventati oggetti
## (docs/plan/doni-in-oggetti.md) ogni run è solo Godot dal tick 0 (GD_FROM in test_runs.gd), e anche i boss rifatti
## (bosses_gd.json) sono solo Godot. Da rigenerare apposta, quando si cambiano di proposito boss, oggetti o simulazione:
##   Godot_v4.6.2-stable_win64_console.exe --headless --path . -s res://tests/gen_runs_gd.gd
## `-- only=runs` (o configs, maps, builds) ne rifà uno solo: quattro processi insieme fanno prima.
## Gli hash sono confrontati esatti: la run è tutta Godot, non c'è tolleranza da TS.

const Runs := preload("res://tests/test_runs.gd")
const Configs := preload("res://tests/test_configs.gd")
const Builds := preload("res://tests/test_builds.gd")
const Maps := preload("res://tests/test_map.gd")


func _init() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	if only in ["", "runs"]:
		var out := []
		for row in _read("runs"):
			var res: Dictionary = Runs.play(row)
			if res.gdTick < 0:
				continue
			out.append(res)
			print("%s: boss rifatto al tick %d, %d tick, %s" % [res.label, res.gdTick, res.ticks, res.phase])
		_write("runs_gd", out)
	if only in ["", "configs"]:
		var out := []
		for row in _read("configs"):
			var res: Dictionary = Configs.play(row)
			if res.gdTick >= 0:
				out.append(res)
		_write("configs_gd", out)
	if only in ["", "maps"]:
		_write("maps_gd", Maps.maps())
	if only in ["", "builds"]:
		var out := []
		for row in Builds.rows():
			out.append(Builds.play(row))
		_write("builds_gd", out)
	quit()


func _read(file: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/golden/%s.json" % file))


func _write(file: String, rows: Array) -> void:
	var f := FileAccess.open("res://tests/golden/%s.json" % file, FileAccess.WRITE)
	f.store_string(JSON.stringify(rows) + "\n")
	f.close()
	print("golden/%s.json: %d" % [file, rows.size()])
