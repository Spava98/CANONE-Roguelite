extends SimCase
## Porting di tests/weapons.test.ts: i quattro Strumenti.

const AIM := {"aimX": 1.0, "aimY": 0.0}


func _arma(weapon: String) -> World:
	return sandbox("ARMA-%s" % weapon, weapon)


func _hits(evs: Array, voice: int) -> int:
	return evs.filter(func(e): return e.type == "hit" and e.voice == voice).size()


## Tick a cui il giocatore suona una nota, su `ticks` tick con l'input dato.
func _note(w: World, ticks: int, inp: Callable) -> Array:
	return run(w, ticks, func(i): return inp.call(i), AIM).filter(func(ev): return ev.type == "fire" and ev.voice == -1)


func test_arpa_suona_da_sola() -> void:
	var w := _arma("arco")
	var every := int(w.weapon.fireTicks)
	var notes := _note(w, every * 8, func(_i): return {"attackHeld": true})
	check_eq(notes.size(), 8, "una nota ogni fireTicks tenendo premuto")
	check_eq(notes.map(func(ev): return ev.charge > 0.95), [false, false, false, true, false, false, false, true], "ogni quarta nota è forte")


func test_arpa_premere_a_raffica_non_serve() -> void:
	var every := int(GameData.WEAPONS.arco.fireTicks)
	for gap in [2, 3, 5, 7]:
		var notes := _note(_arma("arco"), every * 8, func(i): return {"attackPressed": i % gap == 0, "attackHeld": i % gap == 0})
		check(notes.size() <= 8, "un clic ogni %d tick: %d note" % [gap, notes.size()])
	# Nemmeno lo scatto azzera l'attesa.
	var dash := _note(_arma("arco"), every * 8, func(i): return {"attackHeld": true, "dashPressed": i % 40 == 5})
	check(dash.size() <= 8, "con gli scatti: %d note" % dash.size())


func test_arpa_reliquie_della_cadenza() -> void:
	var count := func(relics: Array, ticks: int) -> int:
		var w := _arma("arco")
		for id in relics:
			w.add_relic(id)
		return _note(w, ticks, func(_i): return {"attackHeld": true}).size()
	var base: int = count.call([], 1200)
	check(absf(count.call(["faretra"], 1200) / float(base) - 1.15) < 0.03, "Corde tese: +15% di note")
	check(absf(count.call(["dita_svelte"], 1200) / float(base) - 1.3) < 0.03, "Dita svelte: +30% di note")
	var ost: float = count.call(["ostinato"], 1200) / float(base)
	check(ost > 1.35 and ost < 1.5, "Ostinato: cresce tenendo premuto (%.2f)" % ost)
	# Il tetto: per quante reliquie si trovino, mai sotto minFireTicks.
	var w := _arma("arco")
	w.stats.fireRate = 50.0
	check_eq(Arco.interval(w, w.player.ws), float(w.weapon.minFireTicks), "cadenza massima")


func test_arpa_nota_forte() -> void:
	var w := _arma("arco")
	var e := dummy(w, w.player.x + 60, w.player.y)
	var evs := run(w, EchoSys.voice_delay(0) + 120, func(i): return {"attackHeld": i < 100}, AIM)
	check(_hits(evs, -1) > 0, "il giocatore colpisce")
	check(_hits(evs, 0) > 0, "la Voce colpisce")
	check(evs.any(func(ev): return ev.type == "fire" and ev.voice == 0 and ev.charge > 0.95), "la Voce ripete la nota forte")
	check(e.stuck >= 5, "note conficcate (%d)" % e.stuck)
	var fan := _arma("arco")
	fan.add_relic("arco_composito")
	run(fan, int(fan.weapon.fireTicks) * 3 + 1, func(_i): return {"attackHeld": true}, AIM)
	var last := fan.projectiles.filter(func(p): return p.friendly and p.r > 2.5)
	check_eq(last.size(), 3, "Arpa a pedali: la nota forte si apre in tre")


func test_arpa_detonazione() -> void:
	var w := _arma("arco")
	var e := dummy(w, w.player.x + 60, w.player.y)
	run(w, 50, func(i): return {"attackPressed": i == 0}, AIM)
	check_eq(e.stuck, 1, "un tocco, una nota conficcata")
	var before := e.hp
	var evs := run(w, 2, func(i): return {"specialPressed": i == 0}, AIM)
	check_eq(e.stuck, 0, "note detonate")
	check(e.hp < before, "la detonazione ferisce")
	check(evs.any(func(ev): return ev.type == "detonate" and ev.count == 1), "evento detonate")


func test_campane_basta_l_attacco() -> void:
	var w := _arma("campane")
	var e := dummy(w, w.player.x + 45, w.player.y)
	var evs := run(w, EchoSys.voice_delay(0) + 80, func(_i): return {"attackHeld": true, "aimDist": 45.0}, AIM)
	check_eq(w.bells.size(), 1, "tenendo premuto se ne posa una sola dove è già coperto")
	check(evs.any(func(ev): return ev.type == "bellLand"), "rintocca atterrando")
	check(evs.filter(func(ev): return ev.type == "bellRing" and ev.voice == -1).size() >= 6, "poi si percuote")
	check(e.hp < e.max_hp, "la campana ferisce")
	check(_hits(evs, -1) > 0, "colpi del giocatore")
	check(_hits(evs, 0) > 0, "colpi della Voce")


func test_campane_seguono_la_mira() -> void:
	var w := _arma("campane")
	for d in [30.0, 100.0]:
		run(w, 40, func(_i): return {"attackHeld": true, "aimDist": d}, AIM)
	run(w, 40, func(_i): return {"attackHeld": true, "aimDist": 90.0, "aimX": -1.0}, AIM)
	check_eq(w.bells.size(), 3, "una per ogni punto scoperto")
	run(w, 80, func(_i): return {"attackHeld": true, "aimDist": 90.0, "aimX": 0.0, "aimY": 1.0}, AIM)
	check_eq(w.bells.size(), 3, "finite le campane l'attacco percuote")
	# Lo speciale ne sposta una: la più vecchia, e il massimo resta quello.
	var old: Dictionary = w.bells[0]
	run(w, 20, func(i): return {"specialPressed": i == 0, "aimDist": 90.0, "aimX": 0.0, "aimY": 1.0}, AIM)
	check_eq(w.bells.size(), 3, "mai più di tre")
	check(not w.bells.has(old), "parte la più vecchia")
	check(Campane.covering(w, Vector2(w.player.x, w.player.y + 80)) >= 0, "ed è dove si mira")


func test_campane_non_spariscono_da_sole() -> void:
	var w := _arma("campane")
	var e := dummy(w, w.player.x - 45, w.player.y)
	for d in [30.0, 100.0]:
		run(w, 40, func(_i): return {"attackHeld": true, "aimDist": d}, AIM)
	run(w, 40, func(_i): return {"attackHeld": true, "aimDist": 45.0, "aimX": -1.0}, AIM)
	var before := w.bells.duplicate()
	var evs := run(w, 300, func(_i): return {"attackHeld": true, "aimDist": 45.0, "aimX": -1.0}, AIM)
	check_eq(w.bells, before.map(func(b): return w.bells[before.find(b)]), "mute ma ferme: nessuna torna da sola")
	check(not evs.any(func(ev): return ev.type == "bellBack"), "nessun ritorno")
	# Il nemico si sposta: mirandolo, l'attacco sposta la più muta e non quella che serviva.
	e.y += 70
	run(w, 60, func(_i): return {"attackHeld": true, "aimDist": 80.0, "aimX": -0.55, "aimY": 0.83}, AIM)
	check_eq(w.bells.size(), 3, "sempre tre")
	check(Campane.covering(w, Vector2(e.x, e.y)) >= 0, "una è sul nemico")
	var empty := _arma("campane")
	run(empty, 200, func(_i): return {"attackHeld": true, "aimDist": 45.0}, AIM)
	check_eq(int(empty.bells[0].idle), 0, "a stanza vuota le percosse non contano")


func test_campane_anteprima_fedele() -> void:
	for d in [5.0, 60.0, 400.0]:
		var w := _arma("campane")
		run(w, 1, func(_i): return {"aimDist": d}, AIM)
		var at := Campane.spot(w, w.player)
		run(w, 1, func(_i): return {"specialPressed": true, "aimDist": d}, AIM)
		check(at.distance_to(Vector2(w.bells[0].x, w.bells[0].y)) < 0.01, "cade dove mostra il cerchio (mira a %d)" % d)
	check_eq(Campane.max_bells(World.new("A", {"weapon": "campane", "arrangement": "campane_carillon"})), 5, "Carillon: cinque")


func test_metronomo_impulsi() -> void:
	var w := _arma("metronomo")
	var e := dummy(w, w.player.x + 60, w.player.y)
	var evs := run(w, T.beat_ticks * 4 + 2, func(_i): return {"attackHeld": true}, AIM)
	var streaks := evs.filter(func(ev): return ev.type == "pulse" and ev.voice == -1).map(func(ev): return int(ev.streak))
	check_eq(streaks.slice(0, 3), [1, 2, 3], "serie di impulsi")
	check(e.hp < e.max_hp, "gli impulsi feriscono")


func test_metronomo_la_serie_resiste_allo_scatto() -> void:
	var w := _arma("metronomo")
	dummy(w, w.player.x + 60, w.player.y)
	var beat := T.beat_ticks
	# I colpi fermano il tempo per qualche tick: si aspetta la serie, non un numero fisso di tick.
	for _k in 8 * beat:
		if w.player.ws.streak == 3:
			break
		run(w, 1, func(_i): return {"attackHeld": true}, AIM)
	check_eq(w.player.ws.streak, 3, "tre battiti")
	var low := [3]
	for k in 2 * beat:
		if w.player.ws.streak == 4:
			break
		run(w, 1, func(_i): return {"attackHeld": true, "dashPressed": k == 3}, AIM)
		low[0] = mini(low[0], w.player.ws.streak)
	check_eq(low[0], 3, "lo scatto non la spezza")
	check_eq(w.player.ws.streak, 4, "e dopo continua a crescere")
	run(w, 20, func(_i): return {}, AIM)
	check_eq(w.player.ws.streak, 4, "un rilascio breve nemmeno")
	run(w, int(w.weapon.streakGrace), func(_i): return {}, AIM)
	check_eq(w.player.ws.streak, 0, "fermarsi sì")
	var gold := _arma("metronomo")
	gold.add_relic("metronomo_d_oro")
	run(gold, beat * 2 + 1, func(_i): return {"attackHeld": true}, AIM)
	run(gold, 300, func(_i): return {}, AIM)
	check_eq(gold.player.ws.streak, 2, "col Metronomo d'oro non si perde")


func test_metronomo_scatto_spegne_raggio() -> void:
	var w := _arma("metronomo")
	dummy(w, w.player.x + 60, w.player.y)
	run(w, EchoSys.voice_delay(0) + 80, func(i): return {"attackHeld": i < 40, "dashPressed": i == 20}, AIM)
	check(not w.player.ws.beam, "raggio del giocatore spento")
	check(not w.voices[0].ws.beam, "raggio della Voce spento")


func test_diapason_parata() -> void:
	var w := _arma("diapason")
	var p := w.player
	Combat.add_shot(w, {"x": p.x + 30, "y": p.y, "vx": -120.0, "vy": 0.0, "damage": 12.0})
	var hp := p.hp
	var evs := run(w, 30, func(i): return {"specialPressed": i == 8}, AIM, NO_INVULN)
	check(not of_type(evs, "parry").is_empty(), "parata")
	check_eq(p.hp, hp, "nessun danno")
	check(w.projectiles.any(func(pr): return pr.friendly and pr.kind == "reflect"), "proiettile rimandato")
	check_eq(p.next_mult, 2.0, "colpo successivo raddoppiato")


func test_strumenti_deterministici() -> void:
	for id in ["diapason", "arco", "campane", "metronomo"]:
		var hashes := []
		for k in 2:
			var w := World.new("DET-ARMI", {"weapon": id})
			for i in 2000:
				w.step(frame({"moveX": cos(i * 0.02), "moveY": sin(i * 0.03), "aimX": cos(i * 0.05), "aimY": sin(i * 0.05), "attackHeld": i % 90 < 50, "specialPressed": i % 70 == 0, "aimDist": 50.0}))
				w.events.clear()
			hashes.append(w.state_hash())
		check_eq(hashes[0], hashes[1], "%s deterministico" % id)
