extends SceneTree
## Simulazione headless, porting del cuore di src/tools/sim.ts (`npm run sim`): il bot gioca run complete
## e il report dà esiti, vittorie per Strumento, biomi raggiunti e durata. Stessi seed della versione TS
## (SIM0, SIM1, … con lo Strumento a rotazione), così i due report si confrontano riga per riga.
## Avvio dalla cartella godot/:
##   Godot_v4.6.2-stable_win64_console.exe --headless --path . -s res://tools/sim.gd -- [runs=N] [from=N] [prudente] [weapon=arco] [arr=arco_balestra] [incontri] [nascoste] [trovate] [righe]
## Con `incontri` in ogni run mancano tutti e cinque (stanze d'incontro e Custode, docs/plan/sagrato-desolato.md §17); con `righe` stampa un esito per seed,
## (con `nascoste` le stanze nascoste sono tutte da trovare, con `trovate` già trovate e i loro oggetti nel pool: docs/plan/segreti.md §13),
## con `trofei` solo Tromba e Nastro nel pool, con `oggetti` tutti e sei ma con la mappa di sempre,
## per confrontare due misure seed per seed.
## con `tutto` manca tutto insieme, come a chi comincia: incontri, imprese, fogli, stanze nascoste, Tromba e Nastro.
## Con `char=<personaggio>` gioca quel personaggio, segreti compresi.
## Con `dono=<reliquia>` ogni run comincia con quella in mano, per pesarla.
## Con `weapon=` tutte le run usano quello Strumento (e `arr=` il suo Arrangiamento). `from` è il numero del primo seed: con più processi si dividono le run (from=0, from=8, …).

const MAX_TICKS := 60 * 60 * 60
const ROOM_LIMIT := 60 * 60 * 4


func _init() -> void:
	var runs := 200
	var from := 0
	var policy := Bot.AGGRESSIVE
	var only := ""
	var arr := ""
	var meet := []
	var hidden := {}
	var give := []
	var rows := false
	var all := false
	var who := "corifea"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("runs="):
			runs = int(a.trim_prefix("runs="))
		elif a.begins_with("from="):
			from = int(a.trim_prefix("from="))
		elif a.begins_with("weapon="):
			only = a.trim_prefix("weapon=")
		elif a.begins_with("arr="):
			arr = a.trim_prefix("arr=")
		elif a == "incontri":
			meet = Profile.RETURNS
		elif a == "tutto":
			all = true
			meet = Profile.RETURNS
			hidden = Hidden.split([])
		elif a == "nascoste":
			hidden = Hidden.split([])
		elif a == "trovate":
			hidden = Hidden.split(Hidden.gifts().keys())
		elif a == "trofei":
			hidden = {"missing": [], "found": Trophies.GIFTS.keys()}
		elif a == "oggetti":
			# Tutti gli oggetti segreti fra le uniche, ma con la mappa di sempre: nessuna crepa chiede la prova, che il bot non sa fare.
			hidden = {"missing": [], "found": Hidden.gifts().keys(), "plain": true}
		elif a.begins_with("dono="):
			give = [a.trim_prefix("dono=")]
		elif a.begins_with("char="):
			who = a.trim_prefix("char=")
		elif a == "righe":
			rows = true
		elif a == "prudente":
			policy = Bot.CAREFUL
	var t0 := Time.get_ticks_msec()
	var results := []
	for i in runs:
		results.append(_play_one("SIM%d" % (from + i), only if only != "" else GameData.WEAPON_IDS[(from + i) % GameData.WEAPON_IDS.size()], policy, arr, meet, hidden, give, who, all))
		if rows:
			var r: Dictionary = results.back()
			print("RIGA %s %s %s %d %d %d %d %s %s %s %s %s %s" % [r.seed, r.weapon, r.outcome, r.biome, r.ticks, r.relics, r.notes, ",".join(r.met) if not r.met.is_empty() else "-", r.killer, r.where.get_slice(" ", 0), ",".join(r.beaten + ["-"]), ",".join(r.found + ["-"]), ",".join(r.uniques + ["-"])])
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	_report(results, runs, policy, secs)
	var bad := results.filter(func(r): return r.outcome == "stuck" or r.outcome == "crash").size()
	quit(1 if bad > 0 else 0)


func _play_one(seed_text: String, weapon: String, policy: Dictionary, arr := "", meet := [], hidden := {}, give := [], who := "corifea", all := false) -> Dictionary:
	var w := World.new(seed_text, {"weapon": weapon, "character": who, "arrangement": arr if arr != "" else "%s_base" % weapon, "meet": meet, "hidden": hidden,
		"secrets": Feats.IDS if all else [], "pages": GameData.FRAGMENTS.map(func(f): return f.id) if all else []})
	for id in give:
		w.add_relic(id)
	var bot := Bot.new(policy)
	var last_node: int = w.node.id
	var room_ticks := 0
	var boss_reached := false
	var outcome := "timeout"
	var met := []
	for i in MAX_TICKS:
		w.step(bot.input(w))
		for e in w.events:
			if e.type == "rescued":
				met.append(e.npc)
		w.events.clear()
		if w.node.kind == "boss":
			boss_reached = true
		if w.phase == "dead" or w.phase == "victory":
			outcome = w.phase
			break
		if w.node.id != last_node:
			last_node = w.node.id
			room_ticks = 0
		else:
			room_ticks += 1
			if room_ticks > ROOM_LIMIT:
				outcome = "stuck"
				break
	return {
		"seed": seed_text, "weapon": weapon, "outcome": outcome, "ticks": w.tick, "layer": int(w.node.layer), "biome": w.biome_index,
		"rooms": w.rooms_cleared, "relics": w.relics.size(), "forms": w.forms.size(), "kills": w.kills, "chords": w.chords, "boss_reached": boss_reached,
		"used": Array(w.offer_log).count("key"), "keys": w.keys, "notes": w.notes, "met": met, "killer": w.last_damage_by if outcome == "dead" else "-",
		"uniques": w.relics.filter(func(id): return GameData.RELIC_BY_ID[id].rarity == "unique"), "beaten": w.bosses_killed.duplicate(), "found": w.hidden_ids.get("found", []).duplicate(), "where": "%s/%s nemici=%d pulita=%s" % [w.node.kind, w.node.get("template", ""), w.enemies.size(), w.cleared],
	}


func _report(results: Array, runs: int, policy: Dictionary, secs: float) -> void:
	var n := maxi(1, results.size())
	var count := func(o: String) -> int: return results.filter(func(r): return r.outcome == o).size()
	var avg := func(key: String) -> float:
		var s := 0.0
		for r in results:
			s += r[key]
		return s / n
	var pct := func(k: int) -> String: return "%.1f%%" % (100.0 * k / n)
	print("\nCANONE (Godot) — simulazione di %d run (%s) in %.1f s\n" % [runs, "bot prudente" if policy == Bot.CAREFUL else "bot aggressivo", secs])
	print("vittorie   %d (%s)" % [count.call("victory"), pct.call(count.call("victory"))])
	print("morti      %d (%s)" % [count.call("dead"), pct.call(count.call("dead"))])
	print("bloccate   %d" % count.call("stuck"))
	print("tempo max  %d" % count.call("timeout"))
	print("crash      %d" % count.call("crash"))
	print("boss raggiunto %s" % pct.call(results.filter(func(r): return r.boss_reached).size()))
	print("durata media   %.1f min di gioco" % (avg.call("ticks") / 3600.0))
	print("strato medio   %.1f" % avg.call("layer"))
	var reach := []
	for b in GameData.BIOMES:
		reach.append("%s %s" % [b.id, pct.call(results.filter(func(r): return r.biome >= b.index).size())])
	print("bioma raggiunto %s" % "  ".join(reach))
	print("stanze pulite  %.1f  reliquie %.1f  Forme %.1f" % [avg.call("rooms"), avg.call("relics"), avg.call("forms")])
	print("chiavi usate   %.1f  avanzate %.1f" % [avg.call("used"), avg.call("keys")])
	print("uccisioni      %.0f  Accordi %.0f" % [avg.call("kills"), avg.call("chords")])
	for id in GameData.WEAPON_IDS:
		var rs := results.filter(func(r): return r.weapon == id)
		if rs.is_empty():
			continue
		var wins := rs.filter(func(r): return r.outcome == "victory")
		var biome := 0.0
		for r in rs:
			biome += r.biome
		print("  %-10s vittorie %4d/%d (%.0f%%)  bioma medio %.1f" % [id, wins.size(), rs.size(), 100.0 * wins.size() / rs.size(), biome / rs.size()])
	for r in results.filter(func(x): return x.outcome != "victory" and x.outcome != "dead").slice(0, 8):
		print("  %s %s bioma %d strato %d %s" % [r.outcome, r.seed, r.biome, r.layer, r.where])
