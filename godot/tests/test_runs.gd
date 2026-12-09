extends TestCase
## G3: run complete giocate dal bot, confrontate con TS (golden/runs.json, runVectors in src/tools/golden.ts).
## Coprono i quattro biomi, i boss, i mini-boss e il Silenzio. Stesse regole di test_replay: numeri a meno di TOL.

const Replay := preload("res://tests/test_replay.gd")
const RUN_EVERY := 600
const RUN_MAX := 60 * 60 * 60


func test_runs_match_ts() -> void:
	var g = golden("runs.json")
	if g == null:
		return
	for row in g:
		var w := World.new(row.seed, {"weapon": row.weapon})
		var bot := Bot.new()
		var hashes := []
		var t := 0
		while t < RUN_MAX and not w.over and w.phase != "victory":
			if row.god:
				w.player.invuln = 1000000000
			w.step(bot.input(w))
			w.events.clear()
			if t % RUN_EVERY == RUN_EVERY - 1:
				hashes.append(w.state_hash())
			t += 1
		var label := "%s/%s%s" % [row.seed, row.weapon, " (invulnerabile)" if row.god else ""]
		var first_bad := -1
		for i in mini(hashes.size(), row.hashes.size()):
			if not Replay._close(hashes[i], row.hashes[i]):
				first_bad = i
				break
		if first_bad >= 0:
			check(false, "%s diverge al tick %d di %d\n          gd: %s\n          ts: %s" % [label, (first_bad + 1) * RUN_EVERY, int(row.ticks), hashes[first_bad].left(300), row.hashes[first_bad].left(300)])
			continue
		check_eq(t, int(row.ticks), "%s durata" % label)
		check_eq(w.phase, row.phase, "%s esito" % label)
		check_eq(w.biome_index, int(row.biome), "%s bioma" % label)
		check_eq(Array(w.offer_log), row.offers, "%s offerte" % label)
