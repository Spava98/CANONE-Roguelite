extends TestCase
## G4: run configurate come dal menu (golden/configs.json, configVectors in src/tools/golden.ts):
## sfide giornaliere e settimanali, ogni mutatore, ogni personaggio con un Arrangiamento e tutti gli
## sblocchi, Contrappunto massimo. Il mondo nasce da RunSave.world_for, come in gioco.

const Replay := preload("res://tests/test_replay.gd")
const RUN_EVERY := 600
const CONFIG_TICKS := 9000


func test_configs_match_ts() -> void:
	var g = golden("configs.json")
	if g == null:
		return
	for row in g:
		var cfg: Dictionary = Profile.ints(row.cfg)
		var w := RunSave.world_for(cfg, false)
		var bot := Bot.new()
		var hashes := []
		var t := 0
		while t < CONFIG_TICKS and w.phase != "victory":
			w.player.invuln = 1000000000
			w.step(bot.input(w))
			w.events.clear()
			if t % RUN_EVERY == RUN_EVERY - 1:
				hashes.append(w.state_hash())
			t += 1
		var label := "%s/%s/%s%s" % [cfg.seed, cfg.character, cfg.arrangement, ("/" + cfg.mutator) if cfg.has("mutator") else ""]
		var bad := -1
		for i in mini(hashes.size(), row.hashes.size()):
			if not Replay._close(hashes[i], row.hashes[i]):
				bad = i
				break
		if bad >= 0:
			check(false, "%s diverge al tick %d\n          gd: %s\n          ts: %s" % [label, (bad + 1) * RUN_EVERY, hashes[bad].left(300), row.hashes[bad].left(300)])
			continue
		check_eq(hashes.size(), row.hashes.size(), "%s impronte" % label)
		check_eq(Array(w.offer_log), row.offers, "%s offerte" % label)
		check_same(w.run_result("dead"), row.result, "%s esito" % label)
