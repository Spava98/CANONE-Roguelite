extends SimCase
## I due oggetti segreti dei boss (docs/plan/segreti.md §6, sim/trophies.gd): la Tromba di chi risparmia l'Ottonaio e il Nastro
## di chi batte le due bande nella stessa run. Regole, mappa, effetti con tutti gli Strumenti.

const TP := "user://test_trofei_profile.json"
const TR := "user://test_trofei_run.json"
const CFG := {"seed": "TROFEI", "character": "corifea", "weapon": "arco", "arrangement": "arco_base", "heat": {}, "pool": []}
const WEAPONS := ["diapason", "arco", "campane", "metronomo"]


func _clean() -> void:
	for f in [TP, TR, TP + ".tmp", TR + ".tmp", TP + ".bak", TR + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## Run vera, nella stanza del boss `id`.
func _boss(id: String, missing: Array) -> World:
	var w := World.new("TROFEO", {"biome": 1 if id == "ottonaio" else 3, "voices": 1, "hidden": {"missing": missing.duplicate(), "found": []}})
	var n: Dictionary = w.debug_boss_room()
	n.boss = id
	n.template = MapGen.boss_room(w.biome, id)
	w.enter_node(n)
	check(w.boss != null and w.boss.boss.id == id, "c'è %s" % id)
	return w


func _tick(w: World) -> void:
	w.player.invuln = 999
	w.player.hp = w.player.max_hp
	w.step(InputFrame.new())


## Ottonaio in terza fase, appena piegato dopo l'Ultima fusione.
func _bent(missing: Array) -> World:
	var w := _boss("ottonaio", missing)
	var e := w.boss
	w.player.x = 100
	w.player.y = 230
	e.hp = e.max_hp * 0.29
	for i in 12:
		_tick(w)
		e.boss.transition = 0
	check_eq(e.boss.phase, 3, "terza fase")
	e.boss.attack = ""
	e.boss.spent = 0
	e.boss.chain = "fusione"
	e.boss.next = 1
	for i in 900:
		_tick(w)
		if e.boss.spent > 0:
			break
	check(e.boss.spent > 0, "è piegato")
	return w


func _rise(w: World) -> void:
	for i in 120:
		_tick(w)
		if w.boss.boss.spent <= 0:
			return


func _kill(w: World) -> void:
	Combat.hit_enemy(w, w.boss, hit({"amount": w.boss.max_hp * 9, "kind": "effect"}))
	check(w.boss == null or w.boss.dead, "battuto")


func _prize(w: World) -> Array:
	return w.pickups.filter(func(p): return p.has("secret") and not p.dead)


# ─── Tromba ─────────────────────────────────────────────────────────────

func test_risparmiato_lascia_la_tromba() -> void:
	var w := _bent(["tromba"])
	# Veleni, canne accordate ed esplosioni non contano.
	for kind in ["status", "wave", "effect"]:
		Combat.hit_enemy(w, w.boss, hit({"amount": 1.0, "kind": kind}))
	w.events.clear()
	_rise(w)
	check(w.boss.boss.spared >= 0, "risparmiato")
	check(w.events.any(func(ev): return ev.type == "spared"), "lo dice")
	# Lo scontro continua, e colpirlo adesso non cambia niente.
	Combat.hit_enemy(w, w.boss, hit({"amount": 10.0}))
	check(w.boss.boss.spared >= 0, "resta risparmiato")
	for i in 300:
		_tick(w)
	check(w.boss.boss.at > 0 or w.boss.boss.slot >= 0, "attacca ancora")
	_kill(w)
	check_eq(_prize(w).size(), 1, "la tromba c'è")
	check(_prize(w)[0].t < 0, "ma prima deve entrare nello stampo")
	var wait: int = -int(_prize(w)[0].t)
	check(wait <= int(GameData.BOSSES.ottonaio.passageWait), "arriva in tempo (%d tick)" % wait)
	w.player.x = Trophies.FORGED_AT.x
	w.player.y = Trophies.FORGED_AT.y
	for i in wait - 2:
		_tick(w)
	check(not w.relics.has("tromba_che_smette"), "prima non si prende")
	w.events.clear()
	for i in 40:
		w.player.x = Trophies.FORGED_AT.x
		w.player.y = Trophies.FORGED_AT.y
		_tick(w)
	check(w.relics.has("tromba_che_smette"), "raccolta")
	check(w.events.any(func(ev): return ev.type == "hiddenFound" and ev.id == "tromba"), "avvisa il profilo")
	check(w.hidden_ids.missing.is_empty() and w.hidden_ids.found == ["tromba"], "da ora è fra le trovate")


func test_un_colpo_solo_e_non_la_da() -> void:
	for o in [{"src": -1}, {"src": 0}, {"src": -1, "kind": "dash"}]:
		var w := _bent(["tromba"])
		Combat.hit_enemy(w, w.boss, hit({"amount": 1.0}.merged(o)))
		_rise(w)
		check_eq(w.boss.boss.spared, -1, "toccato: %s" % [o])
		_kill(w)
		check(_prize(w).is_empty(), "niente tromba")


## Sbagliata una finestra, la prossima vale ancora.
func test_ogni_finestra_e_una_prova() -> void:
	var w := _bent(["tromba"])
	Combat.hit_enemy(w, w.boss, hit({"amount": 1.0}))
	_rise(w)
	w.boss.boss.chain = "fusione"
	w.boss.boss.attack = ""
	w.boss.boss.next = 1
	for i in 900:
		_tick(w)
		if w.boss.boss.spent > 0:
			break
	_rise(w)
	check(w.boss.boss.spared >= 0, "la seconda volta riesce")


func test_senza_segreti_la_tromba_non_c_e() -> void:
	for missing in [[], ["nastro"]]:
		var w := _bent(missing)
		_rise(w)
		check_eq(w.boss.boss.spared, -1, "%s: nessun segno" % [missing])
		_kill(w)
		check(_prize(w).is_empty(), "nessun premio")


## Chi esce mentre l'Ottonaio cammina ancora la ritrova.
func test_la_tromba_aspetta() -> void:
	var w := _bent(["tromba"])
	_rise(w)
	_kill(w)
	for i in 5:
		_tick(w)
	var n: Dictionary = w.node
	w.enter_node(w.map.nodes[0], null)
	check(n.state.pickups.any(func(p): return p.get("secret", "") == "tromba"), "resta scritta nella stanza")
	w.enter_node(n, null)
	check_eq(_prize(w).size(), 1, "è ancora lì")
	check(n.forged, "e lo stampo è vuoto")


# ─── Nastro ─────────────────────────────────────────────────────────────

func test_le_due_bande() -> void:
	for won in [["fanfara"], ["ottonaio"]]:
		var w := _boss("scampanio", ["nastro"])
		w.bosses_killed = won.duplicate()
		_kill(w)
		check_eq(_prize(w).size(), 1 if won == ["fanfara"] else 0, "prima %s" % [won])
	var w := _boss("scampanio", [])
	w.bosses_killed = ["fanfara"]
	_kill(w)
	check(_prize(w).is_empty(), "già trovato: niente")
	w = _boss("scampanio", ["nastro"])
	w.bosses_killed = ["fanfara"]
	_kill(w)
	var pk: Dictionary = _prize(w)[0]
	for i in Trophies.RIBBON_WAIT + 40:
		w.player.x = pk.x
		w.player.y = pk.y
		_tick(w)
	check(w.relics.has("nastro_della_festa") and w.hidden_ids.found == ["nastro"], "raccolto (%.0f, %.0f)" % [pk.x, pk.y])


## Battuta la Fanfara, finché manca il Nastro in cima c'è sempre lo Scampanio; il resto della mappa è uguale.
func test_lo_scampanio_aspetta_chi_ha_battuto_la_fanfara() -> void:
	var seen := {}
	for i in 60:
		var boss := func(won: Array, missing: Array) -> Array:
			var w := World.new("FESTA%d" % i, {"biome": 2, "hidden": {"missing": missing, "found": []}})
			w.bosses_killed = won.duplicate()
			w.advance_biome()
			check_eq(w.biome.id, "campanile", "in cima")
			var m := MapGen.autoplay(w.map)
			var rest: Array = m.nodes.map(func(n): return [n.kind, n.seed, n.cell])
			return [m.nodes.filter(func(n): return n.kind == "boss")[0].boss, rest]
		var feast: Array = boss.call(["fanfara"], ["nastro"])
		var plain: Array = boss.call(["ottonaio"], ["nastro"])
		var got: Array = boss.call(["fanfara"], [])
		check_eq(feast[0], "scampanio", "FESTA%d" % i)
		check_eq(feast[1], plain[1], "il resto non cambia")
		check_eq(got[0], plain[0], "avuto il Nastro torna il caso")
		seen[plain[0]] = true
	check_eq(seen.size(), 3, "senza Fanfara capitano tutti e tre")


# ─── Effetti ────────────────────────────────────────────────────────────

func _with(relic: String, weapon: String, voices := 1) -> World:
	var w := World.new("EFFETTO", {"mode": "sandbox", "weapon": weapon, "voices": voices})
	if relic != "":
		w.relics.append(relic)
		Inventory.rebuild_sources(w)
	w.player.x = 200
	w.player.y = 140
	w.player.aim_x = 1
	w.player.aim_y = 0
	return w


## Danni del primo colpo del giocatore dopo `wait` tick di pausa, e del secondo subito dopo.
func _blows(relic: String, weapon: String, wait: int) -> Array:
	var w := _with(relic, weapon, 0)
	var e := dummy(w, 222, 140)
	if weapon == "campane":
		w.bells = [{"x": 222.0, "y": 140.0, "ring": 0, "fly": 0, "fx": 0.0, "fy": 0.0, "idle": 0}]
		w.stats.bellMax = -9
	for i in wait:
		w.step(frame())
	var out := []
	for k in 2:
		w.events.clear()
		var hp := e.hp
		w.step(frame({"attackPressed": true, "attackHeld": true, "aimX": 1.0, "aimDist": 22.0}))
		for i in 60:
			w.step(frame({"attackHeld": weapon == "metronomo" and w.tick % T.beat_ticks != 1, "aimX": 1.0, "aimDist": 22.0}))
			if e.hp < hp and weapon != "metronomo":
				break
		out.append(hp - e.hp)
		for i in 20:
			w.step(frame({"aimX": 1.0}))
	return out


func test_la_tromba_triplica_il_colpo_dopo_la_pausa() -> void:
	var long := Trophies.REST_BEATS * T.beat_ticks + 5
	for weapon in ["diapason", "arco", "campane"]:
		var plain := _blows("", weapon, long)
		var rested := _blows("tromba_che_smette", weapon, long)
		var early := _blows("tromba_che_smette", weapon, 30)
		check(absf(rested[0] / plain[0] - 3.0) < 0.05, "%s: il triplo (%.1f, %.1f)" % [weapon, rested[0], plain[0]])
		check(absf(rested[1] / plain[1] - 1.0) < 0.05, "%s: solo il primo" % weapon)
		check(absf(early[0] / plain[0] - 1.0) < 0.05, "%s: prima dei quattro battiti no" % weapon)
	# Metronomo: il primo impulso del raggio.
	var w := _with("tromba_che_smette", "metronomo", 0)
	for i in long:
		w.step(frame())
	check(Trophies.rested(w), "pronta")
	w.step(frame({"attackPressed": true, "attackHeld": true, "aimX": 1.0}))
	check_eq(w.player.ws.mult, 3.0, "l'impulso che viene vale tre")
	for i in long * 2:
		w.step(frame({"attackHeld": true, "aimX": 1.0}))
	check(not Trophies.rested(w), "col raggio acceso non si riposa")


func test_la_voce_non_ha_il_triplo() -> void:
	var w := _with("tromba_che_smette", "diapason")
	for i in 200:
		w.step(frame())
	var v: Voice = w.voices[0]
	WeaponImpl.take_empower(w, v)
	check_eq(v.ws.mult, 1.0, "la Voce colpisce come sempre")
	check(Trophies.rested(w), "e non consuma la tua pausa")


## Colpi della Voce 0 dopo un colpo solo del giocatore, con o senza l'Accordo.
func _echoes(relic: String, weapon: String, chord: bool) -> int:
	var w := _with(relic, weapon)
	dummy(w, 222, 140)
	if weapon == "campane":
		w.bells = [{"x": 222.0, "y": 140.0, "ring": 0, "fly": 0, "fx": 0.0, "fy": 0.0, "idle": 0}]
		w.stats.bellMax = -9
	while w.tick % T.beat_ticks != T.beat_ticks - 3:
		w.step(frame())
	w.step(frame({"attackPressed": true, "attackHeld": true, "aimX": 1.0, "aimDist": 22.0}))
	if weapon == "metronomo":
		while w.tick % T.beat_ticks != 0:
			w.step(frame({"attackHeld": true, "aimX": 1.0}))
	if chord:
		EchoSys.encore(w)
		EchoSys.encore(w)
	var n := 0
	for i in 400:
		w.events.clear()
		w.step(frame({"aimX": 1.0, "aimDist": 22.0}))
		if weapon == "metronomo":
			n += w.events.filter(func(ev): return ev.type == "pulse" and ev.voice == 0).size()
		else:
			n += mini(1, w.events.filter(func(ev): return ev.type == "hit" and ev.voice == 0).size())
	check(w.encore_voices.is_empty(), "%s: finito" % weapon)
	return n


func test_il_nastro_ripete_il_colpo_con_ogni_strumento() -> void:
	for weapon in WEAPONS:
		var once := _echoes("", weapon, true)
		check(once >= 1, "%s: la Voce risponde (%d)" % [weapon, once])
		check_eq(_echoes("nastro_della_festa", weapon, false), once, "%s: senza Accordo niente bis" % weapon)
		check_eq(_echoes("nastro_della_festa", weapon, true), once + 1, "%s: un bis solo" % weapon)


## Un Accordo vero: la Voce colpisce mentre colpisci tu.
func test_il_nastro_con_un_accordo_vero() -> void:
	var w := _with("nastro_della_festa", "diapason")
	dummy(w, 222, 140)
	var chords := 0
	var encores := 0
	for i in 600:
		w.events.clear()
		w.step(frame({"attackPressed": true, "attackHeld": true, "aimX": 1.0}))
		chords += w.events.filter(func(ev): return ev.type == "chord").size()
		encores += w.events.filter(func(ev): return ev.type == "encore").size()
	check(chords > 0 and encores > 0, "Accordi %d, bis %d" % [chords, encores])


## Con più Voci che fanno Accordi fra loro i bis non si chiamano a vicenda all'infinito.
func test_i_bis_finiscono() -> void:
	for weapon in WEAPONS:
		var w := _with("nastro_della_festa", weapon, 4)
		w.flags["chordAnyVoice"] = true
		dummy(w, 222, 140)
		for i in 400:
			w.step(frame({"attackPressed": i % 20 == 0, "attackHeld": true, "aimX": 1.0, "aimDist": 22.0}))
		for i in 500:
			w.step(frame({"aimX": 1.0}))
		w.events.clear()
		for i in 300:
			w.step(frame({"aimX": 1.0}))
		check(w.encore_voices.is_empty() and not w.events.any(func(ev): return ev.type == "encore"), "%s: silenzio" % weapon)


# ─── Profilo e schermate ───────────────────────────────────────────────

func test_resta_nel_profilo() -> void:
	_clean()
	Profile.save_profile(Profile.new_profile(), TP)
	var app := App.new()
	app.profile_path = TP
	app.run_path = TR
	tree.root.add_child(app)
	app.launch(CFG.duplicate(), true)
	check(app.game.w.hidden_ids.missing.has("tromba") and app.game.w.hidden_ids.missing.has("nastro"), "una run valida li ha")
	app._on_hidden("tromba")
	check_eq(Profile.load_profile(TP).secrets, ["tromba"], "salvata subito")
	app.launch(CFG.duplicate(), true)
	check(app.game.w.hidden_ids.found == ["tromba"], "la run dopo lo sa")
	check(Hidden.pool(app.game.w).map(func(r): return r.id) == ["tromba_che_smette"], "ed è fra le uniche")
	app.launch(CFG.duplicate(), true, {"kind": "daily", "id": "2026-01-01"})
	check(app.game.w.hidden_ids.is_empty(), "mai nelle sfide")
	tree.root.remove_child(app)
	app.free()
	_clean()


func test_testi_e_disegni() -> void:
	for id in Trophies.GIFTS:
		var gift: String = Trophies.GIFTS[id]
		for lang in ["it", "en"]:
			GameData.lang = lang
			for k in ["relic.%s.name" % gift, "relic.%s.desc" % gift, "summary.trophy", "dlg.eco_segreto_%s.1" % id]:
				check(GameData.t(k) != k, "%s (%s)" % [k, lang])
		GameData.lang = "it"
		check(PixelArt._anim_index("items").keys.has("relic:" + gift), "%s ha il suo disegno" % gift)
