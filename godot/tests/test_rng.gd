extends TestCase
## L'RNG GDScript deve coincidere bit per bit con src/engine/rng.ts (vettori in golden/rng.json).


func test_hash_string() -> void:
	var g = golden("rng.json")
	if g == null:
		return
	for row in g["hashes"]:
		check_eq(Rng.hash_string(row["s"]), int(row["h"]), "hash di '%s'" % row["s"])


func test_sequences() -> void:
	var g = golden("rng.json")
	if g == null:
		return
	for row in g["sequences"]:
		var r := Rng.new(Rng.hash_string(row["s"]))
		var i := 0
		for v in row["u32"]:
			check_eq(r.next_u32(), int(v), "seed '%s', valore %d" % [row["s"], i])
			i += 1


func test_streams() -> void:
	var g = golden("rng.json")
	if g == null:
		return
	for row in g["streams"]:
		var st := Rng.make_streams(row["s"])
		for name in row["streams"]:
			var r: Rng = st[name]
			for v in row["streams"][name]:
				check_eq(r.next_u32(), int(v), "seed '%s', stream %s" % [row["s"], name])


func test_derived_and_state() -> void:
	var g = golden("rng.json")
	if g == null:
		return
	for row in g["derived"]:
		var r := Rng.new(Rng.hash_string(row["s"]))
		var i := 0
		for step in row["steps"]:
			var label := "seed '%s', passo %d" % [row["s"], i]
			check_eq(r.int_below(7), int(step["int7"]), label + " int(7)")
			check_eq(f64(r.range_f(-3, 5)), step["range"], label + " range")
			check_eq(r.chance(0.3), bool(step["chance"]), label + " chance")
			check_eq(f64(r.next()), step["next"], label + " next")
			i += 1
		var state: Array[int] = []
		for v in row["state"]:
			state.append(int(v))
		check_eq(r.get_state(), state, "stato finale di '%s'" % row["s"])


func test_set_state_accepts_signed() -> void:
	var a := Rng.new(12345)
	var state := a.get_state()
	# La versione browser salva lo stato con segno (interi a 32 bit di JavaScript).
	var signed: Array = []
	for v in state:
		signed.append(v - 0x100000000 if v >= 0x80000000 else v)
	var b := Rng.new(1)
	b.set_state(signed)
	for i in 8:
		check_eq(b.next_u32(), a.next_u32(), "valore %d dopo set_state" % i)


func test_tuning_matches_ts() -> void:
	var g = golden("tuning.json")
	if g == null:
		return
	var snap := T.snapshot()
	check_eq(snap.size(), g.size(), "numero di parametri")
	for key in g:
		check(snap.has(key), "parametro mancante in Godot: %s" % key)
		if snap.has(key):
			check(is_equal_approx(float(snap[key]), float(g[key])), "%s: TS %s, Godot %s" % [key, g[key], snap[key]])


func test_math() -> void:
	check(is_equal_approx(MathX.ang_diff(0.1, TAU - 0.1), 0.2), "ang_diff attraverso lo zero")
	check(is_equal_approx(MathX.ang_diff(PI, -PI), 0.0), "ang_diff di angoli equivalenti")
	check_eq(MathX.approach(0.0, 10.0, 3.0), 3.0, "approach verso l'alto")
	check_eq(MathX.approach(10.0, 0.0, 30.0), 0.0, "approach non supera il bersaglio")
