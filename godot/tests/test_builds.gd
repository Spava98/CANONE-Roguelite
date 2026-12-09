extends TestCase
## G2: una run a copione per ogni reliquia, dono e Partitura (golden/builds.json, buildVectors in src/tools/golden.ts).
## Stesse regole di test_replay: numeri a meno di TOL, tutto il resto identico.

const Replay := preload("res://tests/test_replay.gd")


func test_builds_match_ts() -> void:
	var g = golden("builds.json")
	if g == null:
		return
	var bad := []
	for row in g:
		var w := World.new("BUILD", {"weapon": row.weapon})
		match row.kind:
			"relic":
				w.add_relic(row.id)
			"boon":
				var duo: bool = GameData.BOON_BY_ID[row.id].get("duo") != null
				Inventory.apply_boon(w, {"id": row.id, "rarity": "duo" if duo else "rare", "level": 1, "replaces": null})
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
		var first_bad := -1
		for i in mini(hashes.size(), row.hashes.size()):
			if not Replay._close(hashes[i], row.hashes[i]):
				first_bad = i
				break
		if first_bad < 0 and hashes.size() != row.hashes.size():
			first_bad = mini(hashes.size(), row.hashes.size())
		if first_bad >= 0:
			bad.append("%s:%s" % [row.kind, row.id])
			var gd: String = hashes[first_bad] if first_bad < hashes.size() else "(finita)"
			var ts: String = row.hashes[first_bad] if first_bad < row.hashes.size() else "(finita)"
			check(false, "%s %s (%s) diverge al tick %d\n          gd: %s\n          ts: %s" % [row.kind, row.id, row.weapon, (first_bad + 1) * 60, gd.left(300), ts.left(300)])
	print("    %d run confrontate (reliquie, doni, Partiture)" % g.size())
	if not bad.is_empty():
		print("    divergenti %d/%d: %s" % [bad.size(), g.size(), ", ".join(bad)])
