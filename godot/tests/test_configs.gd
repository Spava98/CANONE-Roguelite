extends TestCase
## G4: run configurate come dal menu (golden/configs.json, configVectors in src/tools/golden.ts):
## sfide giornaliere e settimanali, ogni mutatore, ogni personaggio con un Arrangiamento e tutti gli
## sblocchi, Contrappunto massimo. Il mondo nasce da RunSave.world_for, come in gioco.
## Come test_runs: con TS si confronta fino alla stanza di un boss rifatto in Godot, poi con
## golden/configs_gd.json (registrato da tests/gen_runs_gd.gd).

const Replay := preload("res://tests/test_replay.gd")
const RUN_EVERY := 600
const CONFIG_TICKS := 9000
## Tick da cui la run è solo Godot. Con i doni diventati oggetti (docs/plan/doni-in-oggetti.md) le ricompense
## cambiano già dalla prima stanza, quindi ogni run si confronta con il golden di Godot dall'inizio.
const GD_FROM := 0


static func play(row: Dictionary) -> Dictionary:
	var cfg: Dictionary = Profile.ints(row.cfg)
	var w := RunSave.world_for(cfg, false)
	var bot := Bot.new()
	var hashes := []
	var gd_tick := GD_FROM
	var t := 0
	while t < CONFIG_TICKS and w.phase != "victory":
		w.player.invuln = 1000000000
		w.step(bot.input(w))
		w.events.clear()
		if gd_tick < 0 and w.gd_room or gd_tick < 0 and w.boss != null and w.boss.boss != null and GameData.BOSSES[w.boss.boss.id].get("gd", false):
			gd_tick = t
		if t % RUN_EVERY == RUN_EVERY - 1:
			hashes.append(w.state_hash())
		t += 1
	var label := "%s/%s/%s%s" % [cfg.seed, cfg.character, cfg.arrangement, ("/" + cfg.mutator) if cfg.has("mutator") else ""]
	return {"label": label, "hashes": hashes, "gdTick": gd_tick, "offers": Array(w.offer_log), "result": w.run_result("dead")}


func test_configs_match_ts() -> void:
	var g = golden("configs.json")
	if g == null:
		return
	var gd = golden("configs_gd.json")
	var gd_rows := {}
	if gd != null:
		for r in gd:
			gd_rows[r.label] = r
	for row in g:
		var res := play(row)
		var label: String = res.label
		var hashes: Array = res.hashes
		var ts_n := hashes.size() if res.gdTick < 0 else mini(hashes.size(), int(res.gdTick) / RUN_EVERY)
		var bad := -1
		for i in mini(ts_n, row.hashes.size()):
			if not Replay._close(hashes[i], row.hashes[i]):
				bad = i
				break
		if bad >= 0:
			check(false, "%s diverge da TS al tick %d\n          gd: %s\n          ts: %s" % [label, (bad + 1) * RUN_EVERY, hashes[bad].left(300), row.hashes[bad].left(300)])
			continue
		if res.gdTick < 0:
			check_eq(hashes.size(), row.hashes.size(), "%s impronte" % label)
			check_eq(res.offers, row.offers, "%s offerte" % label)
			check_same(res.result, row.result, "%s esito" % label)
			continue
		if not gd_rows.has(label):
			check(false, "%s: manca in golden/configs_gd.json (esegui tests/gen_runs_gd.gd)" % label)
			continue
		var ref: Dictionary = gd_rows[label]
		check_eq(int(ref.gdTick), int(res.gdTick), "%s ingresso nel boss rifatto" % label)
		check_same(JSON.parse_string(JSON.stringify(res)), ref, "%s dopo il boss rifatto" % label)
