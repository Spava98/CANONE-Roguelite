extends SimCase
## G4: porting di tests/endgame.test.ts (Contrappunto, record, endless "Da capo") e di tests/runsave.test.ts
## (salvataggio a metà run, passando per il JSON su disco come in gioco).
## Codici seed e sfide stanno in test_meta.gd (confronto con TS).

const SAVE_PATH := "user://test_run.json"


func _play(w: World, ticks: int) -> void:
	var bot := Bot.new()
	for i in ticks:
		if w.phase == "dead" or w.phase == "victory":
			break
		w.step(bot.input(w))
		w.events.clear()


func _max_heat() -> Dictionary:
	var h := {}
	for m in GameData.CONTRAPPUNTO.HEAT_MODS:
		h[m.id] = int(m.ranks)
	return h


# ---------------- Contrappunto ----------------

func test_contrappunto_testi() -> void:
	var mods: Array = GameData.CONTRAPPUNTO.HEAT_MODS
	check_eq(mods.size(), 16, "modificatori")
	check_eq(int(GameData.CONTRAPPUNTO.HEAT_MAX), 64, "gradi")
	for lang in ["it", "en"]:
		TranslationServer.set_locale(lang)
		for m in mods:
			check(GameData.t("heat.%s.name" % m.id) != "heat.%s.name" % m.id, "%s nome %s" % [lang, m.id])
			check(GameData.t("heat.%s.desc" % m.id, {}).contains("{n}") or GameData._strings[lang].get("heat.%s.desc" % m.id, "").contains("{n}"), "%s descrizione %s" % [lang, m.id])
	TranslationServer.set_locale("it")


func test_gradi() -> void:
	check_same(Rules.clamp_heat({"corazza": 9, "ignoto": 3, "ferocia": -1, "fretta": 2.7}), {"corazza": 5, "fretta": 2}, "taglio")
	check_eq(Rules.heat_level(_max_heat()), 64, "livello massimo")
	var r := Rules.apply_heat(Rules.base(), {"corazza": 2, "cronometro": 3})
	check(is_equal_approx(r.enemyHp, 1.2), "vita nemici")
	check(is_equal_approx(float(r.countdown), 60.0), "cronometro")


func test_grado_zero_non_cambia_la_run() -> void:
	var a := World.new("GRADOZERO", {"weapon": "arco"})
	var b := World.new("GRADOZERO", {"weapon": "arco", "heat": {}})
	_play(a, 9000)
	_play(b, 9000)
	check_eq(Array(b.offer_log), Array(a.offer_log), "offerte")
	check_eq(b.player.hp, a.player.hp, "vita")


## La vita di nemici e boss segue la curva del bioma (docs/plan/bilanciamento-stanze.md); oltre l'ultimo vale l'ultimo.
func test_vita_per_bioma() -> void:
	var w := World.new("CURVA", {"mode": "sandbox"})
	var foe: Dictionary = GameData.ENEMIES[GameData.ENEMY_LIST[0].id]
	var boss: Dictionary = GameData.BOSSES.organaro.enemy if GameData.BOSSES.organaro.enemy is Dictionary else GameData.ENEMIES[GameData.BOSSES.organaro.enemy]
	var D := GameData.DIFFICULTY
	check_eq(D.enemyHpByBiome.size(), GameData.BIOMES.size(), "un valore per bioma")
	check_eq(D.bossHpByBiome.size(), GameData.BIOMES.size(), "un valore per bioma (boss)")
	for i in GameData.BIOMES.size() + 1:
		w.biome_index = i
		var k := mini(i, GameData.BIOMES.size() - 1)
		check_eq(EnemySys.create(w, foe, 100, 100).max_hp, MathX.jround(foe.hp * D.enemyHpByBiome[k] * HurtBox.hp_mult(w, foe)), "nemico, bioma %d" % i)
		check_eq(EnemySys.create(w, boss, 100, 100).max_hp, MathX.jround(boss.hp * D.bossHpByBiome[k]), "boss, bioma %d" % i)


func test_regole_seguono_i_gradi() -> void:
	var base := World.new("REGOLE", {"mode": "sandbox"})
	var hot := World.new("REGOLE", {"mode": "sandbox", "heat": {"corazza": 5, "fretta": 4, "fragilita": 5, "digiuno": 4, "boss": 3}})
	var def: Dictionary = GameData.ENEMIES[GameData.ENEMY_LIST[0].id]
	var e0 := EnemySys.create(base, def, 100, 100)
	var e1 := EnemySys.create(hot, def, 100, 100)
	check_eq(e1.max_hp, MathX.jround(def.hp * 1.5 * GameData.DIFFICULTY.enemyHpByBiome[0] * HurtBox.hp_mult(hot, def)), "vita del nemico")
	check(is_equal_approx(e1.def.speed, e0.def.speed * 1.24), "velocità del nemico")
	var boss: Dictionary = GameData.BOSSES.organaro.enemy
	check_eq(EnemySys.create(hot, boss, 100, 100).max_hp, MathX.jround(EnemySys.create(base, boss, 100, 100).max_hp * 1.45), "vita del boss")
	check_eq(hot.player.max_hp, MathX.jround(base.player.max_hp * 0.8), "vita del giocatore")
	hot.player.hp = 10
	base.player.hp = 10
	hot.player.max_hp = 200
	base.player.max_hp = 200
	Combat.heal_player(hot, 50)
	Combat.heal_player(base, 50)
	check_eq(hot.player.hp - 10, 30.0, "cura ridotta")
	check_eq(base.player.hp - 10, 50.0, "cura piena")


func test_telegrafi() -> void:
	var w := World.new("TELEGRAFI", {"mode": "sandbox", "heat": {"telegrafi": 4}})
	var min_windup := int(GameData.CONTRAPPUNTO.MIN_WINDUP_TICKS)
	for def in GameData.ENEMY_LIST:
		var e := EnemySys.create(w, def, 100, 100)
		if def.get("onBeat", false):
			check_eq(e.def.windup, def.windup, "%s sul battito" % def.id)
		else:
			check(e.def.windup >= mini(int(def.windup), min_windup), "%s non sotto i 350 ms" % def.id)
			if def.windup >= 40:
				check(e.def.windup < def.windup, "%s più corto" % def.id)


func test_cronometro_e_silenzio() -> void:
	var w := World.new("CRONO", {"heat": {"cronometro": 4, "silenzio": 2}})
	var bot := Bot.new()
	var seen := false
	for i in 20000:
		if seen or w.phase == "dead":
			break
		w.step(bot.input(w))
		w.events.clear()
		if w.node.kind == "combat" and not w.cleared:
			check(w.countdown_max <= 45 * 60 and w.countdown_max > 0, "cronometro")
			check_eq(w.silences.filter(func(s): return s.r == 38).size(), 2, "silenzi")
			seen = true
	check(seen, "stanza di combattimento raggiunta")


func test_record_per_strumento() -> void:
	var p := Profile.new_profile()
	var won := World.new("RECORD", {"weapon": "arco", "heat": {"corazza": 2, "ferocia": 2}}).run_result("victory")
	check_eq(won.heat, 4, "grado della run")
	var first := Profile.apply_run(p, won)
	check_eq(first.heatRecord, 4, "record")
	check_eq(first.profile.heatBest.arco, 4, "record per Strumento")
	var again := Profile.apply_run(first.profile, won)
	check_eq(again.heatRecord, 0, "nessun nuovo record")
	check(first.echi > again.echi, "il record dà Echi")
	var cold := World.new("RECORD", {"weapon": "arco"}).run_result("dead")
	var hot := World.new("RECORD", {"weapon": "arco", "heat": _max_heat()}).run_result("dead")
	cold.roomsCleared = 20
	hot.roomsCleared = 20
	check_eq(Profile.apply_run(Profile.new_profile(), hot).echi, int(MathX.jround(40 * (1 + 0.03 * 64))), "Echi al massimo")
	check_eq(Profile.apply_run(Profile.new_profile(), cold).echi, 40, "Echi senza Contrappunto")
	var ch := won.duplicate()
	ch.challenge = {"kind": "daily", "id": "D20261117"}
	check_same(Profile.apply_run(Profile.new_profile(), ch).profile.heatBest, {}, "le sfide non toccano i record")


# ---------------- Endless ----------------

func _win_and_loop(seed_text: String) -> World:
	var w := World.new(seed_text, {"weapon": "metronomo", "heat": {"corazza": 1}})
	_play(w, 3000)
	w.phase = "victory"
	w.first_win_ticks = w.tick
	w.start_loop()
	return w


func _layout(w: World) -> String:
	# La mappa esplorata sempre allo stesso modo (prima porta, prima opzione) dalla stanza iniziale.
	return MapGen.map_hash(MapGen.autoplay(MapGen.generate(w._map_seed, w.biome)))


func test_da_capo() -> void:
	var w := World.new("ENDLESS", {"weapon": "metronomo", "heat": {"corazza": 1}})
	_play(w, 3000)
	var relics := w.relics.duplicate()
	var first_map := _layout(w)
	w.phase = "victory"
	w.first_win_ticks = w.tick
	w.biome_index = 4
	w.start_loop()
	check_eq(w.loop, 1, "giro")
	check_eq(w.phase, "room", "fase")
	check_eq(w.biome_index, 0, "bioma")
	check_eq(w.relics, relics, "reliquie")
	check(w.depth >= 20, "profondità")
	check_eq(w.heat_level, 5, "Contrappunto del giro")
	check_eq(w.chosen_heat_level, 1, "Contrappunto scelto")
	check(_layout(w) != first_map, "mappa nuova")
	w.start_loop()
	check_eq(w.loop, 1, "fuori dalla vittoria non si ricomincia")


func test_giri_deterministici() -> void:
	var a := _win_and_loop("GIRI")
	var b := _win_and_loop("GIRI")
	check_same(b.heat, a.heat, "Contrappunto")
	_play(a, 6000)
	_play(b, 6000)
	check_eq(Array(b.offer_log), Array(a.offer_log), "offerte")


func test_morte_nell_endless() -> void:
	var w := _win_and_loop("FINE")
	var r := w.run_result("dead")
	check_eq(r.outcome, "victory", "esito")
	check_eq(r.loops, 1, "giri")
	check_eq(r.biomeIndex, 4, "bioma")
	check_eq(r.ticks, w.first_win_ticks, "durata")
	var res := Profile.apply_run(Profile.new_profile(), r)
	check_eq(res.profile.bestLoop, 1, "giro migliore")
	check_eq(res.profile.wins, 1, "vittorie")
	var no_loop := r.duplicate()
	no_loop.loops = 0
	check(res.echi > Profile.apply_run(Profile.new_profile(), no_loop).echi, "i giri danno Echi")


# ---------------- Salvataggio a metà run ----------------

const OPTS := {"seed": "", "weapon": "arco", "character": "corifea", "arrangement": "arco_base", "heat": {}, "pool": []}


func _fingerprint(w: World) -> Dictionary:
	return {
		"tick": w.tick, "node": w.node.id, "biome": w.biome.id, "phase": w.phase, "hp": w.player.hp, "maxHp": w.player.max_hp, "fiato": w.player.fiato,
		"x": w.player.x, "y": w.player.y, "notes": w.notes, "kills": w.kills, "chords": w.chords, "relics": w.relics.duplicate(),
		"forms": w.forms.duplicate(),
		"enemies": w.enemies.map(func(e): return "%s:%d:%d:%d" % [e.def.id, MathX.jround(e.x), MathX.jround(e.y), MathX.jround(e.hp)]),
		"offers": w.offer_log.size(), "voices": w.voices.size(), "stats": JSON.stringify(w.stats),
	}


## Gioca col bot finché la run entra nella stanza numero `rooms`; salva su disco come in gioco.
func _play_until_room(w: World, cfg: Dictionary, rooms: int) -> Dictionary:
	var bot := Bot.new()
	var entered := 0
	for i in 60000:
		if entered >= rooms:
			break
		w.player.invuln = FOREVER
		w.step(bot.input(w))
		if w.events.any(func(e): return e.type == "roomEnter"):
			entered += 1
		w.events.clear()
	check_eq(entered, rooms, "stanze attraversate")
	check(RunSave.write(w, cfg, true, null, SAVE_PATH), "salvataggio scritto")
	var s = RunSave.read(SAVE_PATH)
	check(s != null, "salvataggio letto")
	return s if s != null else {}


func _cfg(seed_text: String, over := {}) -> Dictionary:
	var c := OPTS.duplicate(true)
	c.seed = seed_text
	c.merge(over, true)
	return c


func test_ripristino_stessa_stanza() -> void:
	var cfg := _cfg("SALVA1")
	var a := RunSave.world_for(cfg, false)
	var s := _play_until_room(a, cfg, 4)
	if s.is_empty():
		return
	check_eq(s.info.rooms, a.rooms_cleared, "info del menu")
	var b := RunSave.resume(s)
	check(b != null, "ripresa")
	if b != null:
		check_same(_fingerprint(b), _fingerprint(a), "stato")
	RunSave.write(a, cfg, true, null, SAVE_PATH)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string("{")
	f.close()
	check(RunSave.read(SAVE_PATH) != null, "file rovinato: vale la copia")
	RunSave.clear(SAVE_PATH)
	check(RunSave.read(SAVE_PATH) == null, "cancellato, copia compresa")


func _replay(seed_text: String, edit: Callable, ticks := 3000) -> Array:
	var cfg := _cfg(seed_text, {"weapon": "campane", "arrangement": "campane_base"})
	var a := RunSave.world_for(cfg, false)
	var s := _play_until_room(a, cfg, 5)
	s.cp = edit.call(s.cp)
	var inputs := []
	var start_kills := a.kills
	var bot := Bot.new()
	for t in ticks:
		a.player.invuln = FOREVER
		var inp := bot.input(a)
		inputs.append(inp)
		a.step(inp)
		a.events.clear()
	var b := RunSave.resume(s)
	for inp in inputs:
		b.player.invuln = FOREVER
		b.step(inp)
		b.events.clear()
	return [a, b, a.kills - start_kills]


func test_dopo_il_ripristino_la_run_va_avanti_identica() -> void:
	var r := _replay("SALVA8", func(cp): return cp)
	check(r[2] > 5, "ha combattuto")
	check_same(_fingerprint(r[1]), _fingerprint(r[0]), "stato dopo 3000 tick")


func test_il_confronto_se_ne_accorge() -> void:
	var r := _replay("SALVA8", func(cp):
		cp.rng.combat = [1, 2, 3, 4]
		return cp)
	check(TestCase.diff(_fingerprint(r[1]), _fingerprint(r[0])) != "", "stato diverso con un altro caso")


func test_tiene_la_build() -> void:
	var cfg := _cfg("SALVA3")
	var a := RunSave.world_for(cfg, false)
	var s := _play_until_room(a, cfg, 6)
	check(s.cp.relics.size() > 0, "build non vuota")
	var b := RunSave.resume(s)
	check_eq(b.relics, a.relics, "reliquie")
	check_eq(b.notes, a.notes, "Note")
	check_same(b.stats, a.stats, "statistiche")


func test_personaggi_arrangiamenti_contrappunto() -> void:
	var cfgs := [
		_cfg("SALVA5", {"weapon": "diapason", "arrangement": "diapason_base", "character": "campanaro", "pool": ["start_notes"], "heat": {"corazza": 2, "ferocia": 1}}),
		_cfg("SALVA5", {"weapon": "metronomo", "arrangement": "metronomo_base", "character": "organista", "pool": ["partiture_extra", "boons_duetti"]}),
		_cfg("SALVA5", {"weapon": "arco", "character": "gemella", "arrangement": "arco_balestra"}),
		_cfg("SALVA5", {"mutator": GameData.MUTATORS[0].id}),
	]
	for cfg in cfgs:
		var a := RunSave.world_for(cfg, false)
		var s := _play_until_room(a, cfg, 4)
		var b := RunSave.resume(s)
		check(b != null and TestCase.diff(_fingerprint(b), _fingerprint(a)) == "", "%s/%s: %s" % [cfg.character, cfg.arrangement, TestCase.diff(_fingerprint(b), _fingerprint(a)) if b != null else "non ripresa"])
	RunSave.clear(SAVE_PATH)


func test_checkpoint_non_valido() -> void:
	var w := World.new("SALVA4", {"weapon": "arco"})
	var cp: Dictionary = w.checkpoint.duplicate(true)
	cp.v = 1
	check(not w.restore(cp), "formato vecchio (mappa a strati)")
	cp = w.checkpoint.duplicate(true)
	cp.node = 9999
	check(not w.restore(cp), "stanza inesistente")


func test_sagrato_senza_checkpoint() -> void:
	check(World.new("SAGRATO", {"mode": "hub"}).checkpoint == null, "niente checkpoint nel Sagrato")
	check(not RunSave.write(World.new("SAGRATO", {"mode": "hub"}), _cfg("X"), true, null, SAVE_PATH), "niente salvataggio dal Sagrato")
