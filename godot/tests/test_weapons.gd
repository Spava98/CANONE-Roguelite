extends SimCase
## Porting di tests/weapons.test.ts: i quattro Strumenti.

const AIM := {"aimX": 1.0, "aimY": 0.0}


func _arma(weapon: String) -> World:
	return sandbox("ARMA-%s" % weapon, weapon)


func _hits(evs: Array, voice: int) -> int:
	return evs.filter(func(e): return e.type == "hit" and e.voice == voice).size()


func test_arco_nota_caricata() -> void:
	var w := _arma("arco")
	var e := dummy(w, w.player.x + 70, w.player.y)
	var evs := run(w, EchoSys.voice_delay(0) + 60, func(i): return {"attackHeld": i < 40}, AIM)
	check(_hits(evs, -1) > 0, "il giocatore colpisce")
	check(_hits(evs, 0) > 0, "la Voce colpisce")
	check_eq(e.stuck, 2, "note conficcate")
	check(evs.any(func(ev): return ev.type == "fire" and ev.voice == -1 and ev.charge > 0.95), "colpo caricato al massimo")


func test_arco_detonazione() -> void:
	var w := _arma("arco")
	var e := dummy(w, w.player.x + 60, w.player.y)
	run(w, 50, func(i): return {"attackHeld": i < 20}, AIM)
	check_eq(e.stuck, 1, "nota conficcata")
	var before := e.hp
	var evs := run(w, 2, func(i): return {"specialPressed": i == 0}, AIM)
	check_eq(e.stuck, 0, "note detonate")
	check(e.hp < before, "la detonazione ferisce")
	check(evs.any(func(ev): return ev.type == "detonate" and ev.count == 1), "evento detonate")


func test_campane_risonanza() -> void:
	var w := _arma("campane")
	var e := dummy(w, w.player.x + 45, w.player.y)
	run(w, 2, func(i): return {"specialPressed": i == 0, "aimDist": 45.0}, AIM)
	check_eq(w.bells.size(), 1, "campana posata")
	var evs := run(w, EchoSys.voice_delay(0) + 40, func(i): return {"attackPressed": i == 2}, AIM)
	check(e.hp < e.max_hp, "la campana ferisce")
	check(_hits(evs, -1) > 0, "colpi del giocatore")
	check(_hits(evs, 0) > 0, "colpi della Voce")
	check_eq(w.bells.size(), 1, "la Voce non posa campane")


func test_campane_massimo_tre() -> void:
	var w := _arma("campane")
	for k in 4:
		run(w, int(GameData.WEAPONS.campane.placeCooldown) + 2, func(i): return {"specialPressed": i == 0, "aimDist": 30.0 + k * 10}, AIM)
	check_eq(w.bells.size(), 3, "campane")


func test_metronomo_impulsi() -> void:
	var w := _arma("metronomo")
	var e := dummy(w, w.player.x + 60, w.player.y)
	var evs := run(w, T.beat_ticks * 4 + 2, func(_i): return {"attackHeld": true}, AIM)
	var streaks := evs.filter(func(ev): return ev.type == "pulse" and ev.voice == -1).map(func(ev): return int(ev.streak))
	check_eq(streaks.slice(0, 3), [1, 2, 3], "serie di impulsi")
	check(e.hp < e.max_hp, "gli impulsi feriscono")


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
