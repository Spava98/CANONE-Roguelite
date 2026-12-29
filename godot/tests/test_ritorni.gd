extends SimCase
## Chi torna nel Sagrato (docs/plan/sagrato-desolato.md): profilo, presenze nella sala, Maestro e Custode.

const TP := "user://test_ritorni_profile.json"
const TR := "user://test_ritorni_run.json"
const FILES := [TP, TR, TP + ".tmp", TR + ".tmp", TP + ".bak", TR + ".bak"]
const CFG := {"seed": "RITORNI", "character": "corifea", "weapon": "arco", "arrangement": "arco_base", "heat": {}, "pool": []}


func _clean() -> void:
	for f in FILES:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## L'App con un profilo in cui nel Sagrato ci sono solo `ids`.
func _app(ids := []) -> App:
	_clean()
	var p := Profile.new_profile(0)
	p.returns = {}
	for id in ids:
		p.returns[id] = 1
	Profile.save_profile(p, TP)
	return _open()


func _open() -> App:
	var app := App.new()
	app.profile_path = TP
	app.run_path = TR
	tree.root.add_child(app)
	return app


func _close(app: App) -> void:
	app.get_parent().remove_child(app)
	app.free()


func _saved() -> Array:
	return Profile.load_profile(TP).returns.keys()


func _hub(here: Variant) -> World:
	return World.new("SAGRATO", {"mode": "hub", "here": here})


## Il boss cade nella stanza del boss.
func _beat(w: World, boss := "") -> void:
	var n := w.debug_boss_room()
	if boss != "":
		n.boss = boss
		n.template = MapGen.boss_room(w.biome, boss)
	w.enter_node(n)
	w.events.clear()
	w.boss.dead = true
	w.on_boss_death(w.boss)


func _result(outcome: String, over := {}) -> Dictionary:
	var r := World.new("R", {"weapon": "arco"}).run_result(outcome)
	r.merge(over, true)
	return r


# ─── Profilo ───────────────────────────────────────────────────────────

func test_profilo_nuovo_e_profilo_vecchio() -> void:
	check_eq(Profile.new_profile().returns, {}, "un profilo nuovo comincia senza nessuno")
	check_eq(Profile.missing(Profile.new_profile()), Profile.RETURNS, "e mancano tutti e cinque")
	var old := Profile.new_profile()
	old.erase("returns")
	check_eq(Profile.migrate(old).returns, {}, "profilo senza run e senza il campo: nessuno")
	old.runs = 1
	check_eq(Profile.migrate(old).returns, Profile.all_returned(), "una run già fatta: restano tutti")
	check_eq(Profile.migrate({"weapon": "arco"}).returns, Profile.all_returned(), "anche dal salvataggio più vecchio")
	check_eq(Profile.migrate({}).returns, {}, "da un file vuoto si comincia da soli")


func test_ritorni_si_salvano_e_si_ripuliscono() -> void:
	var p := Profile.new_profile()
	p.returns = {"custode": 0, "maestro": 1}
	var back: Dictionary = Profile.import_profile(Profile.export_profile(p))
	check_eq(back.returns, {"maestro": 1, "custode": 0}, "esportato e importato resta uguale")
	check(back.returns.custode is int, "coi numeri interi")
	check_eq(int(back.version), 3, "la versione del profilo non cambia")
	p.returns = {"maestro": "x", "intruso": 1}
	check_eq(Profile.migrate(p).returns, {"maestro": 0}, "valori strani e nomi sconosciuti non passano")


func test_salvare_qualcuno() -> void:
	var p := Profile.new_profile()
	p.returns = {"maestro": 1}
	var q := Profile.rescue(p, "custode")
	check_eq([p.returns, q.returns], [{"maestro": 1}, {"maestro": 1, "custode": 0}], "nuovo profilo, non ancora visto arrivare")
	check_eq(Profile.rescue(q, "maestro").returns.maestro, 1, "chi c'era già non riparte da capo")
	check_eq(Profile.rescue(p, "nessuno").returns, {"maestro": 1}, "solo i cinque")


func test_maestro_dopo_la_prima_run() -> void:
	for o in ["dead", "abandon", "victory"]:
		var p := Profile.new_profile()
		p.returns = {}
		check_eq(Profile.apply_run(p, _result(o)).profile.returns, {"maestro": 0}, "%s: torna il Maestro e solo lui" % o)
		check_eq(Profile.apply_run(p, _result(o, {"ranked": false})).profile.returns, {}, "%s: una run non valida non conta" % o)
		check_eq(Profile.apply_run(p, _result(o, {"challenge": {"kind": "daily", "id": "D20261209"}})).profile.returns, {}, "%s: una sfida nemmeno" % o)
		check_eq(p.returns, {}, "%s: il profilo di prima resta intatto" % o)


# ─── Sagrato ───────────────────────────────────────────────────────────

func test_chi_manca_non_ce() -> void:
	for here in [[], ["maestro"], ["custode", "liutaio"], Profile.RETURNS]:
		var w := _hub(here)
		var present: Array = here + ["eco"]
		var solid: Array = w.obstacles.filter(func(o): return o.has("npc")).map(func(o): return o.npc)
		check_eq(solid.size(), present.size(), "%s: ostacoli solo per chi c'è" % [here])
		for n in GameData.HUB.HUB_NPCS:
			w.player.x = n.x
			w.player.y = n.y + 20
			check_eq(w.near_npc() == n.id, present.has(n.id), "%s: si parla con %s solo se c'è" % [here, n.id])
		check_eq(w.enemies.is_empty(), not here.has("liutaio"), "%s: i contrabbassi li porta il Liutaio" % [here])
	check_eq(_hub(null).obstacles.filter(func(o): return o.has("npc")).size(), 6, "senza elenco ci sono tutti")


func test_sagrato_vuoto_si_puo_lasciare() -> void:
	var w := _hub([])
	w.player.x = GameData.HUB.HUB_PORTAL.x
	w.player.y = GameData.HUB.HUB_PORTAL.y + 6
	w.step(frame({"interactPressed": true}))
	check(w.descending, "da solo si scende lo stesso")


func test_campana_e_canne_ferme() -> void:
	var p := Profile.new_profile()
	p.unlocks = GameData.UNLOCKS.slice(0, 8).map(func(u): return u.id)
	for ids in [[], ["campanara", "custode"]]:
		p.returns = {}
		for id in ids:
			p.returns[id] = 1
		var v := SagratoView.new()
		var layers := {"floor": Node2D.new(), "props_add": Node2D.new()}
		v.setup(layers)
		v.set_progress(p)
		var w := _hub(ids)
		for i in 30 * 20:
			v.update(1.0 / 30.0, w, Vector2.ZERO)
		check_eq(v.tolls > 0, not ids.is_empty(), "%s: la campana suona solo con la Campanara" % [ids])
		check_eq(v.pipes > 0, not ids.is_empty(), "%s: le canne si accendono solo con la Custode" % [ids])
		for n in layers.values():
			n.free()


func test_app_sagrato_vuoto() -> void:
	var app := _app()
	app.enter_hub()
	app._process(0.0)
	check_eq(app._hymn, 0.0, "senza Maestro niente inno lontano")
	app.show_stations()
	var ids: Array = app.screen._buttons.map(func(b): return b.id)
	check_eq(ids, ["portal", "eco", "back"], "Tab mostra solo il Portale e l'Eco")
	app._back_to_hub()
	app.start_talk("eco")
	check_eq(app.mode, "talk", "con l'Eco si parla")
	app.close_talk()
	# Prima run persa: al ritorno c'è il Maestro.
	app.launch(CFG, true)
	app.end_run("dead")
	check_eq(_saved(), ["maestro"], "dopo la prima run il Maestro è nel profilo")
	app.summary_action("hub")
	check(app.game.w.is_here("maestro") and not app.game.w.is_here("custode"), "e nel Sagrato c'è lui, e non la Custode")
	app._process(0.0)
	check_eq(app._hymn, app.HYMN_HUB, "con lui torna l'inno")
	_close(app)
	_clean()


# ─── Luci e arrivo ─────────────────────────────────────────────────────

func _view(returns: Dictionary) -> Array:
	var p := Profile.new_profile()
	p.returns = returns
	var v := SagratoView.new()
	var layers := {"floor": Node2D.new(), "props_add": Node2D.new()}
	v.setup(layers)
	v.reset()
	v.set_progress(p)
	return [v, _hub(returns.keys()), layers, p]


func _pass(s: Array, seconds: float) -> void:
	for i in roundi(seconds * 60):
		s[0].update(1.0 / 60.0, s[1], Vector2.ZERO)


func _end(s: Array) -> void:
	for n in s[2].values():
		n.free()


func test_luci_di_chi_ce() -> void:
	var s := _view({"liutaio": 1})
	var v: SagratoView = s[0]
	_pass(s, 0.1)
	for i in SagratoView.LAMPS.size():
		check_eq(v._flame(SagratoView.LAMPS, i), 1.0 if SagratoView.LAMPS[i][2] == "liutaio" else 0.0, "lume %d: acceso solo col suo padrone" % i)
	check_eq(v.life(), SagratoView.DIM, "senza Maestro raggi e pulviscolo a un terzo")
	check(not v.composed() and v._wall.texture is ViewportTexture and v._floor.texture is ViewportTexture, "parete e pavimento sono composti")
	check(v._water.material.get_shader_parameter("wall") == v._wall.texture, "e l'acqua riflette la stessa parete")
	_end(s)
	s = _view(Profile.all_returned())
	_pass(s, 0.1)
	check(s[0].composed() and s[0]._wall.texture == load(SagratoView.DIR + "wall.png"), "se ci sono tutti si usa l'immagine di sempre")
	check_eq(s[0].life(), 1.0, "a luce piena")
	_end(s)


## Le candele sono dei coristi, posto per posto.
func test_candele_del_coro() -> void:
	var s := _view({})
	var p: Dictionary = s[3]
	var lit := func() -> int: return range(14).filter(func(i): return s[0]._flame(SagratoView.FLOATING, i) > 0).size()
	check_eq(SagratoView.FLOATING.size(), 14, "una candela per posto")
	check_eq(lit.call(), 0, "all'inizio sono spente")
	p.bossKills = {"organaro": 3}
	s[0].set_progress(p)
	check_eq(lit.call(), 1, "un boss, una candela")
	check(s[0]._flame(SagratoView.FLOATING, SagratoView.choir_slot(SagratoView.choir_order().find("organaro"))) > 0, "quella del suo corista")
	_end(s)


## La sala si ricompone solo mentre qualcuno arriva.
func test_composta_una_volta_sola() -> void:
	var s := _view({"maestro": 1})
	var vp: SubViewport = s[0]._mixes[0][0]
	_pass(s, 0.1)
	check_eq(vp.render_target_update_mode, SubViewport.UPDATE_ONCE, "composta all'ingresso")
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_pass(s, 3)
	check_eq(vp.render_target_update_mode, SubViewport.UPDATE_DISABLED, "poi più niente")
	_end(s)


func test_arrivi_uno_alla_volta() -> void:
	var s := _view({"custode": 0, "maestro": 0, "liutaio": 1})
	var v: SagratoView = s[0]
	var came := []
	v.returned.connect(func(id): came.append(id))
	check_eq([v.presence("maestro"), v.presence("custode"), v.presence("liutaio")], [0.0, 0.0, 1.0], "chi deve arrivare non si vede ancora")
	v.paused = true
	_pass(s, 3)
	check_eq(came, [], "sotto un menu non arriva nessuno")
	check(v.scene(), "ma i comandi sono già fermi")
	v.paused = false
	var hero := Vector2(240, 100)
	check_eq(v.shot(hero), Vector3(240, 100, 1), "si parte dall'eroe")
	_pass(s, 1.6)
	check_eq(came, ["maestro"], "prima il Maestro")
	_check_shot(v, "maestro")
	_pass(s, 2.2)
	check_eq(came, ["maestro"], "la Custode aspetta che abbia finito")
	_pass(s, 1.6)
	check_eq(came, ["maestro", "custode"], "poi la telecamera va da lei")
	_check_shot(v, "custode")
	check_eq(v.bars(), 1.0, "e le bande restano")
	_pass(s, 4)
	check_eq(came, ["maestro", "custode"], "ognuno una volta sola")
	check(not v.scene() and v.bars() == 0, "poi i comandi tornano")
	check_eq(v.shot(hero), Vector3(240, 100, 1), "e la telecamera è di nuovo sull'eroe")
	check_eq([v._since.maestro, v._since.custode], [SagratoView.DONE, SagratoView.DONE], "e resta")
	_end(s)
	# Chi si immerge subito non perde l'arrivo: resta per la prossima volta.
	s = _view({"maestro": 0})
	came.clear()
	s[0].returned.connect(func(id): came.append(id))
	s[1].biome_timer = World.DESCEND_TICKS
	_pass(s, 3)
	check_eq(came, [], "mentre ci si immerge non comincia")
	_end(s)


## La persona e almeno un lume della sua cappella stanno nell'inquadratura, fra le bande.
func _check_shot(v: SagratoView, id: String) -> void:
	var s := v.shot(Vector2.ZERO)
	check_eq(s.z, SagratoView.ZOOM, "%s: da vicino" % id)
	var r := Rect2(s.x, s.y + Hud.BAR / s.z, 480 / s.z, (270 - 2 * Hud.BAR) / s.z)
	check(Rect2(0, 0, SagratoView.W, SagratoView.H).encloses(r), "%s: niente vuoto fuori dalla sala" % id)
	var at: Array = GameData.HUB_GD.HUB_POS[id]
	check(v._seen(at[0], at[1]), "%s: e viene disegnato" % id)
	check(r.encloses(Rect2(at[0] - 14, at[1] - 40, 28, 46)), "%s: si vede intero" % id)
	for l in SagratoView.LAMPS:
		if l[2] == id:
			check(r.has_point(Vector2(l[0], l[1])), "%s: si vedono i suoi lumi" % id)


func test_inquadrature() -> void:
	for id in Profile.RETURNS:
		var s := _view({id: 0})
		_pass(s, 1.7)
		_check_shot(s[0], id)
		_end(s)


## Durante la scena non ci si muove, non si parla e non si apre Tab; dopo sì.
func test_comandi_fermi_nella_scena() -> void:
	var app := _app()
	app.launch(CFG, true)
	app.end_run("dead")
	app.summary_action("hub")
	var g: Game = app.game
	var at := Vector2(g.w.player.x, g.w.player.y)
	Input.action_press(&"left")
	for i in 60:
		g._process(1.0 / 60.0)
		g.view.sagrato.update(1.0 / 60.0, g.w, Vector2.ZERO)
	check(g.view.sagrato.scene(), "la scena è in corso")
	check_eq(Vector2(g.w.player.x, g.w.player.y), at, "col tasto premuto l'eroe non si muove")
	app.show_stations()
	check_eq(app.mode, "hub", "e Tab non apre niente")
	for i in 260:
		g._process(1.0 / 60.0)
		g.view.sagrato.update(1.0 / 60.0, g.w, Vector2.ZERO)
	Input.action_release(&"left")
	check(not g.view.sagrato.scene() and g.w.player.x < at.x - 10, "finita la scena cammina di nuovo")
	app.show_stations()
	check_eq(app.mode, "stations", "e Tab si apre")
	app._back_to_hub()
	_close(app)
	_clean()


func test_app_arrivo_visto_una_volta() -> void:
	var app := _app()
	app.launch(CFG, true)
	app.end_run("dead")
	app.summary_action("hub")
	check_eq(Profile.load_profile(TP).returns, {"maestro": 0}, "tornato, non ancora visto")
	var v: SagratoView = app.game.view.sagrato
	for i in 100:
		v.update(1.0 / 60.0, app.game.w, Vector2.ZERO)
	check_eq(Profile.load_profile(TP).returns, {"maestro": 1}, "visto arrivare: è scritto nel profilo")
	check_eq(app.game.fx.banner, GameData.t("hub.back.maestro"), "con la sua scritta")
	app.enter_hub()
	check_eq([v.scene(), v.presence("maestro")], [false, 1.0], "la volta dopo c'è già, senza scena")
	for id in Profile.RETURNS:
		check(GameData.t("hub.back." + id) != "hub.back." + id, "%s ha la sua scritta" % id)
		check(SagratoView.CHORDS.has(id) and SagratoView.PARTS.has(id), "%s ha accordo e posto" % id)
	_close(app)
	_clean()


# ─── Custode ───────────────────────────────────────────────────────────

func test_custode_dopo_ogni_boss_della_navata() -> void:
	for id in GameData.BIOMES[0].bosses:
		var w := World.new("CUSTODE", {"meet": ["custode"]})
		_beat(w, id)
		check_eq(w.events.filter(func(e): return e.type == "rescued").map(func(e): return e.npc), ["custode"], "%s: salva appena cade il boss" % id)
		var k: Dictionary = w.custode
		check(not w._in_pool(k.x, k.y) and not w.obstacles.any(func(o): return MathX.hypot(k.x - o.x, k.y - o.y) < o.r + 10), "%s: sta su un posto libero" % id)
		check(MathX.hypot(k.x - w.passage.x, k.y - w.passage.y) > World.PASSAGE_REACH + World.CUSTODE_REACH, "%s: il suo tasto non copre quello del passaggio" % id)
		w.player.x = k.x
		w.player.y = k.y + 14
		check(not w.near_custode(), "%s: finché il passaggio è chiuso non c'è ancora" % id)
		idle(w, World.PASSAGE_WAIT + World.PASSAGE_OPEN + 400)
		w.player.x = k.x
		w.player.y = k.y + 14
		check(w.near_custode() and not w.near_passage(), "%s: poi le si può parlare" % id)
		w.step(frame({"interactPressed": true}))
		check(w.custode.said >= 0 and not w.descending, "%s: parla, e non si scende" % id)
		w.player.x = w.passage.x
		w.player.y = w.passage.y + 12
		w.step(frame())
		w.step(frame({"interactPressed": true}))
		check(w.descending, "%s: il passaggio funziona come sempre" % id)
		idle(w, World.DESCEND_TICKS)
		check(w.custode == null, "%s: nel Canneto non c'è" % id)


func test_custode_quando_non_deve_esserci() -> void:
	for o in [{}, {"meet": []}, {"meet": ["liutaio"]}, {"meet": ["custode"], "biome": 1}]:
		var w := World.new("CUSTODE", o)
		_beat(w)
		check(w.custode == null and not w.events.any(func(e): return e.type == "rescued"), "%s: niente Custode" % o)
	var w := World.new("CUSTODE", {"meet": ["custode"]})
	w.loop = 1
	_beat(w)
	check(w.custode == null, "nel Da capo niente incontri")


## Con o senza incontri la run è la stessa, tick per tick.
func test_la_run_non_cambia() -> void:
	var states := []
	for m in [[], ["maestro", "custode"]]: # chi ha una stanza d'incontro cambia una porta: test_incontri
		var w := World.new("UGUALE", {"meet": m})
		_beat(w)
		idle(w, 300)
		var rngs := {}
		for k in w.rng:
			rngs[k] = w.rng[k].get_state()
		states.append([JSON.stringify(w.map), rngs, w.loot_rng.get_state(), w.offer_log, w.relics, w.passage])
	check_eq(states[0], states[1], "stessa mappa, stesso caso, stesse offerte")


func test_custode_si_salva_subito() -> void:
	var app := _app(["maestro"])
	app.launch(CFG, true)
	var w := app.game.w
	check_eq(app.run_cfg.meet, ["custode", "liutaio", "archivista", "campanara"], "la run sa chi manca")
	check(not CFG.has("meet"), "la configurazione di partenza non si tocca")
	check_eq(RunCode.decode(app.run_code()).has("meet"), false, "il codice da condividere non ne parla")
	_beat(w)
	app.game._handle_events()
	check_eq(_saved(), ["maestro", "custode"], "è nel profilo appena cade il boss, a run in corso")
	# Il passaggio si apre e la run si salva; si chiude il gioco senza finire.
	for i in World.PASSAGE_WAIT + World.PASSAGE_OPEN + 5:
		w.player.invuln = 99
		w.step(InputFrame.new())
	w.enter_node(w.node)
	app._save_run_now()
	_close(app)
	app = _open()
	check_eq(app.profile.returns, {"maestro": 1, "custode": 0}, "riaperto il gioco è ancora salva")
	app.continue_run()
	check(app.game.w.custode != null and app.game.w.passage_ready(), "e riprendendo la run sta ancora accanto al passaggio")
	app.end_run("abandon")
	check_eq(_saved(), ["maestro", "custode"], "abbandonare non la toglie")
	app.launch(CFG, true)
	_beat(app.game.w)
	check(app.game.w.custode == null, "nella run dopo non serve più")
	_close(app)
	_clean()


func test_sfide_e_run_non_valide_senza_incontri() -> void:
	var app := _app()
	for o in [[false, null], [true, {"kind": "daily", "id": "D20261209"}]]:
		app.launch(CFG, o[0], o[1])
		check_eq(app.run_cfg.meet, [], "nessun incontro")
		_beat(app.game.w)
		app.game._handle_events()
		check_eq(_saved(), [], "e nessun ritorno")
	_close(app)
	_clean()


# ─── Dialoghi ──────────────────────────────────────────────────────────

## Il profilo di chi ha già sentito dall'Eco tutto ciò che si dice una volta sola.
func _listened(returns: Array, runs: int) -> Dictionary:
	var p := Profile.new_profile()
	for id in returns:
		p.returns[id] = 1
	p.runs = runs
	for c in GameData.CONVERSATIONS:
		if c.npc == "eco" and c.get("once", false):
			p.dialogue.seen.append(c.id)
	return p


## L'Eco indica sempre qualcuno che manca davvero e che si può già raggiungere; con tutti in casa tace.
func test_eco_indica_chi_manca() -> void:
	var p := Profile.new_profile()
	check_eq(Dialogue.pick_conversation("eco", p).id, "eco_intro", "la prima volta si presenta")
	check_eq(Dialogue.pick_conversation("eco", Dialogue.mark_heard(p, "eco_intro")).id, "eco_manca_maestro", "poi manda giù")
	for mask in 32:
		var here: Array = range(5).filter(func(i): return mask >> i & 1).map(func(i): return Profile.RETURNS[i])
		if here.has("archivista") or here.has("campanara"):
			if not here.has("custode"):
				continue # alla Biblioteca si arriva battendo un boss della Navata
		if not here.is_empty() and not here.has("maestro"):
			continue # e il Maestro arriva alla fine della prima run
		var told := {}
		for runs in range(1, 13):
			p = _listened(here, runs)
			if here.has("archivista") or here.has("campanara"):
				p.seen.biomes = ["navata", "canneto", "biblioteca"]
			var id: String = Dialogue.pick_conversation("eco", p).id
			if here.size() == 5:
				check_eq(id, "eco_idle", "ci sono tutti")
				continue
			check(id.begins_with("eco_manca_") and not here.has(id.trim_prefix("eco_manca_")), "%s: %s" % [here, id])
			told[id] = true
		if here == ["maestro"]:
			check_eq(told.size(), 2, "Custode e Liutaio si danno il cambio")
	p = _listened(["maestro", "custode"], 4)
	check_eq(Dialogue.pick_conversation("eco", p).id, Dialogue.pick_conversation("eco", p).id, "nella stessa visita non cambia")


## Il consiglio dopo una sconfitta non si perde se chi lo dà non è ancora tornato: lo dice l'Eco, e solo allora.
func test_eco_consiglia_per_chi_manca() -> void:
	var n := 0
	for c in GameData.CONVERSATIONS:
		if not c.id.contains("_killed_") or not c.npc in ["liutaio", "archivista", "campanara"]:
			continue
		n += 1
		var p := _listened(["maestro", "custode"], 6)
		var who: String = c.when.lastKilledBy
		p.history = [{"outcome": "dead", "killedBy": who}]
		p.dialogue.seen.erase("eco_killed_" + who)
		var tip: Dictionary = Dialogue.pick_conversation("eco", p)
		check_eq([tip.id, int(tip.lines)], ["eco_killed_" + who, 1], "%s: una riga dell'Eco" % who)
		p.returns[c.npc] = 1
		check(Dialogue.pick_conversation("eco", p).id != tip.id, "%s: se c'è, lo dice %s" % [who, c.npc])
	check_eq(n, 14, "quattordici consigli")


## Nessuno nomina chi non c'è ancora, e ognuno arriva parlando di come lo si è ritrovato.
func test_saluti_di_chi_torna() -> void:
	var p := Profile.new_profile()
	p.returns = {"maestro": 1, "liutaio": 1}
	p.unlocks = ["arr_campane_campanone"]
	p.dialogue.seen = ["liutaio_intro"]
	check(Dialogue.pick_conversation("liutaio", p).id != "liutaio_campanone", "senza Campanara non riferisce quel che dice")
	p.returns.campanara = 1
	check_eq(Dialogue.pick_conversation("liutaio", p).id, "liutaio_campanone", "con lei sì")
	var lang := GameData.lang
	for code in ["it", "en"]:
		GameData.lang = code
		for id in Profile.RETURNS:
			check(GameData.t("dlg.%s_intro.1" % id) != "dlg.%s_intro.1" % id, "%s: saluto in %s" % [id, code])
	GameData.lang = lang
