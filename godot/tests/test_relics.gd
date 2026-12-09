extends SimCase
## Porting di tests/relics.test.ts: fusioni, Dissonanze e reliquie che cambiano le regole.


func _w(weapon := "diapason") -> World:
	var w := sandbox("RELIQUIE", weapon)
	w.player.invuln = FOREVER
	return w


func test_fusione_accendino_voltaico() -> void:
	var w := World.new("FUSIONE")
	w.add_relic("candela")
	w.add_relic("pila")
	w.debug_clear_room()
	idle(w, 5)
	check(w.relics.has("accendino_voltaico"), "fusione")
	check(not w.relics.has("candela") and not w.relics.has("pila"), "ingredienti consumati")


func test_porta_maledetta() -> void:
	var found := false
	for s in 40:
		if found:
			break
		var w := World.new("MALEDETTA%d" % s)
		var node = null
		for n in w.map.nodes:
			if n.get("cursed", false) and n.reward != "boon":
				node = n
				break
		if node == null:
			continue
		found = true
		w.enter_node(node)
		check(w.relics.any(func(id): return GameData.RELIC_BY_ID[id].rarity == "dissonance"), "Dissonanza ricevuta")
		w.debug_clear_room()
		idle(w, 3)
		check_eq(w.pickups.filter(func(p): return p.kind != "note").size(), 2, "ricompensa doppia")
	check(found, "porta maledetta trovata")


func test_cassa_vuota() -> void:
	var w := _w()
	w.add_relic("cassa_vuota")
	Combat.add_notes(w, 30)
	check_eq(w.notes, 0, "Note")


func test_nota_tenuta() -> void:
	var w := _w()
	w.add_relic("nota_tenuta")
	var e := dummy(w, 200, 140)
	Combat.hit_enemy(w, e, hit())
	w.tick += 2
	Combat.hit_enemy(w, e, hit({"src": 0}))
	check_eq(w.zones.size(), 1, "zona")
	var hp := e.hp
	idle(w, 40)
	check(e.hp < hp, "la zona ferisce")


func test_il_silenzio() -> void:
	var w := _w()
	w.add_relic("il_silenzio")
	w.player.invuln = 0
	var e := spawn(w, "sordina", w.player.x + 120, w.player.y)
	var froze := false
	for i in T.beat_ticks * 9:
		if froze:
			break
		w.step(InputFrame.new())
		froze = w.freeze > 0
	check(froze, "i nemici si fermano")
	var x := e.x
	idle(w, 10)
	check_eq(e.x, x, "nemico fermo")


func test_bacchetta_del_direttore() -> void:
	var w := _w()
	w.add_relic("bacchetta_del_direttore")
	dummy(w, w.player.x + 50, w.player.y)
	idle(w, T.beat_ticks * 4 + 1)
	check(w.chords >= 1, "Accordo automatico")


func test_staccato() -> void:
	var w := _w()
	w.add_relic("staccato")
	var e := dummy(w, 200, 140)
	idle(w, T.beat_ticks + 1)
	Combat.hit_enemy(w, e, hit())
	check(w.events.any(func(ev): return ev.type == "hit" and ev.crit), "colpo critico")


func test_ostinato_rosso() -> void:
	var w := _w()
	w.add_relic("ostinato_rosso")
	var e := dummy(w, 200, 140)
	var dmg := []
	for i in 4:
		var before := e.hp
		Combat.hit_enemy(w, e, hit({}, true))
		dmg.append(before - e.hp)
	check(dmg[3] > dmg[0], "il danno cresce")


func test_cuore_di_pietra() -> void:
	var w := _w()
	w.add_relic("cuore_di_pietra")
	w.player.hp = 50
	Combat.heal_player(w, 30)
	check_eq(w.player.hp, 50.0, "vita")


func test_orchestra() -> void:
	var w := _w()
	for id in ["ottoni_brace", "organo_tensione", "archi_vibrato", "legni_germoglio"]:
		w.boons.append({"id": id, "rarity": "common", "level": 1})
	Inventory.rebuild_sources(w)
	w.add_relic("orchestra")
	check_eq(w.voices.size(), 4, "Voci")


func test_canone_inverso() -> void:
	var w := _w()
	w.add_relic("canone_doppio")
	w.add_relic("canone_inverso")
	var ys := {}
	var delay := EchoSys.voice_delay(1)
	for i in delay + 20:
		w.step(frame({"moveY": -1.0}))
		ys[w.tick] = w.player.y
	check_close(w.voices[1].y, 276.0 - ys[w.tick - delay], "Voce capovolta", 4)


func _shop_price(with_coin: bool) -> float:
	var w := World.new("SCONTO")
	if with_coin:
		w.add_relic("moneta_forata")
	for n in w.map.nodes:
		if n.kind == "shop":
			w.enter_node(n)
			break
	for p in w.pedestals:
		if p.kind == "heal":
			return p.price
	return -1.0


func test_moneta_forata() -> void:
	var with_coin := _shop_price(true)
	check(with_coin >= 0, "negozio con cura")
	check(with_coin < _shop_price(false), "sconto")


func test_reliquie_di_strumento() -> void:
	var w := _w("diapason")
	for i in 300:
		var id = Inventory.pick_relic(w, Rng.new(i))
		if id != null:
			var weapon = GameData.RELIC_BY_ID[id].get("weapon")
			check(weapon == null or weapon == "diapason", "reliquia %s fuori Strumento" % id)
