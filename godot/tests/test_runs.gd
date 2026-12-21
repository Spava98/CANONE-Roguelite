extends TestCase
## G3: run complete giocate dal bot, confrontate con TS (golden/runs.json, runVectors in src/tools/golden.ts).
## Coprono i quattro biomi, i boss, i mini-boss e il Silenzio. Stesse regole di test_replay: numeri a meno di TOL.
##
## Boss rifatti in Godot (bosses_gd.json, docs/plan/boss-redesign.md): la versione TS non li ha, quindi una run
## si confronta con TS fino al primo tick nella stanza di un boss rifatto. Da lì vale golden/runs_gd.json,
## registrato da Godot con tests/gen_runs_gd.gd (rigenerarlo apposta quando si cambia un boss rifatto).

const Replay := preload("res://tests/test_replay.gd")
const RUN_EVERY := 600
const RUN_MAX := 60 * 60 * 60
## Tick da cui la run è solo Godot. Con i doni diventati oggetti (docs/plan/doni-in-oggetti.md) le ricompense
## cambiano già dalla prima stanza, quindi ogni run si confronta con il golden di Godot dall'inizio.
const GD_FROM := 0


static func _label(row: Dictionary) -> String:
	return "%s/%s%s" % [row.seed, row.weapon, " (invulnerabile)" if row.god else ""]


## Gioca la run del bot e ne ritorna gli hash ogni RUN_EVERY tick, l'esito e il primo tick contro un boss rifatto (-1 se mai).
static func play(row: Dictionary) -> Dictionary:
	var w := World.new(row.seed, {"weapon": row.weapon})
	var bot := Bot.new()
	var hashes := []
	var gd_tick := GD_FROM
	var t := 0
	while t < RUN_MAX and not w.over and w.phase != "victory":
		if row.god:
			w.player.invuln = 1000000000
		w.step(bot.input(w))
		w.events.clear()
		if gd_tick < 0 and w.gd_room or gd_tick < 0 and w.boss != null and w.boss.boss != null and GameData.BOSSES[w.boss.boss.id].get("gd", false):
			gd_tick = t
		if t % RUN_EVERY == RUN_EVERY - 1:
			hashes.append(w.state_hash())
		t += 1
	return {"label": _label(row), "hashes": hashes, "gdTick": gd_tick, "ticks": t, "phase": w.phase, "biome": w.biome_index, "offers": Array(w.offer_log)}


func test_runs_match_ts() -> void:
	var g = golden("runs.json")
	if g == null:
		return
	var gd = golden("runs_gd.json")
	var gd_rows := {}
	if gd != null:
		for r in gd:
			gd_rows[r.label] = r
	for row in g:
		var res := play(row)
		var label: String = res.label
		var hashes: Array = res.hashes
		# Con TS si confronta solo prima del boss rifatto.
		var ts_n := hashes.size() if res.gdTick < 0 else mini(hashes.size(), int(res.gdTick) / RUN_EVERY)
		var first_bad := -1
		for i in mini(ts_n, row.hashes.size()):
			if not Replay._close(hashes[i], row.hashes[i]):
				first_bad = i
				break
		if first_bad >= 0:
			check(false, "%s diverge da TS al tick %d di %d\n          gd: %s\n          ts: %s" % [label, (first_bad + 1) * RUN_EVERY, int(row.ticks), hashes[first_bad].left(300), row.hashes[first_bad].left(300)])
			continue
		if res.gdTick < 0:
			check_eq(res.ticks, int(row.ticks), "%s durata" % label)
			check_eq(res.phase, row.phase, "%s esito" % label)
			check_eq(res.biome, int(row.biome), "%s bioma" % label)
			check_eq(res.offers, row.offers, "%s offerte" % label)
			continue
		# Dopo il boss rifatto: i vettori di Godot.
		if not gd_rows.has(label):
			check(false, "%s: manca in golden/runs_gd.json (esegui tests/gen_runs_gd.gd)" % label)
			continue
		var ref: Dictionary = gd_rows[label]
		check_eq(int(ref.gdTick), int(res.gdTick), "%s ingresso nel boss rifatto" % label)
		var bad := -1
		for i in mini(hashes.size(), ref.hashes.size()):
			if hashes[i] != ref.hashes[i]:
				bad = i
				break
		if bad >= 0:
			check(false, "%s diverge da runs_gd al tick %d\n          gd:  %s\n          ref: %s" % [label, (bad + 1) * RUN_EVERY, hashes[bad].left(300), String(ref.hashes[bad]).left(300)])
			continue
		check_eq(res.ticks, int(ref.ticks), "%s durata" % label)
		check_eq(res.phase, ref.phase, "%s esito" % label)
		check_eq(res.biome, int(ref.biome), "%s bioma" % label)
		check_eq(res.offers, Array(ref.offers), "%s offerte" % label)
