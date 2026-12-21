extends TestCase
## Una run a copione per ogni reliquia e Partitura. Con i doni diventati oggetti (docs/plan/doni-in-oggetti.md)
## le reliquie non coincidono più con TS: il riferimento è golden/builds_gd.json, registrato da Godot con
## tests/gen_runs_gd.gd e confrontato esatto. Copre ogni reliquia del pool, le Dissonanze, le fusioni, le uniche
## e le Partiture.

const Replay := preload("res://tests/test_replay.gd")
const WEAPONS := ["diapason", "arco", "campane", "metronomo"]


## Le righe da giocare: reliquie (con l'arma giusta per quelle d'arma) e Partiture.
static func rows() -> Array:
	var out := []
	for i in GameData.ALL_RELICS.size():
		var r: Dictionary = GameData.ALL_RELICS[i]
		out.append({"kind": "relic", "id": r.id, "weapon": r.get("weapon", WEAPONS[i % WEAPONS.size()])})
	for i in GameData.PARTITURE.size():
		out.append({"kind": "partitura", "id": GameData.PARTITURE[i].id, "weapon": WEAPONS[i % WEAPONS.size()]})
	return out


static func play(row: Dictionary) -> Dictionary:
	var w := World.new("BUILD", {"weapon": row.weapon})
	match row.kind:
		"relic":
			w.add_relic(row.id)
		"partitura":
			w.set_partitura(row.id)
			w.player.fiato = 100.0
	var hashes := []
	var t := 0
	while t < 900 and not w.over:
		w.step(Replay.scripted_input(w, t))
		w.events.clear()
		if t % 60 == 59:
			hashes.append(w.state_hash())
		t += 1
	return {"kind": row.kind, "id": row.id, "weapon": row.weapon, "hashes": hashes}


func test_builds_match_gd() -> void:
	var g = golden("builds_gd.json")
	if g == null:
		return
	var ref := {}
	for r in g:
		ref["%s:%s" % [r.kind, r.id]] = r
	var bad := []
	var list := rows()
	for row in list:
		var key := "%s:%s" % [row.kind, row.id]
		if not ref.has(key):
			check(false, "%s manca in golden/builds_gd.json (esegui tests/gen_runs_gd.gd)" % key)
			continue
		var res := play(row)
		var exp: Array = ref[key].hashes
		var first_bad := -1
		for i in mini(res.hashes.size(), exp.size()):
			if res.hashes[i] != exp[i]:
				first_bad = i
				break
		if first_bad < 0 and res.hashes.size() != exp.size():
			first_bad = mini(res.hashes.size(), exp.size())
		if first_bad >= 0:
			bad.append(key)
			check(false, "%s (%s) diverge al tick %d" % [key, row.weapon, (first_bad + 1) * 60])
	print("    %d run confrontate (reliquie e Partiture)" % list.size())
	if not bad.is_empty():
		print("    divergenti %d/%d: %s" % [bad.size(), list.size(), ", ".join(bad)])
