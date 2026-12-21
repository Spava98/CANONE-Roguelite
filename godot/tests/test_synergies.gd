extends SimCase
## Porting di tests/synergies.test.ts: le sinergie di docs/sinergie.md, un test per riga con lo stesso numero.


## Le sinergie che usavano i doni ora usano gli oggetti nati da quei doni (docs/plan/doni-in-oggetti.md).
func _build(relics: Array) -> World:
	var w := sandbox("SINERGIE")
	w.player.invuln = FOREVER
	for id in relics:
		w.add_relic(id)
	Inventory.rebuild_sources(w)
	w.events.clear()
	return w


func _dummy(w: World, x: float, y: float, hp := 10000.0) -> Enemy:
	return dummy(w, x, y, hp)


## Colpo dei test di sinergia: per default non conta per l'Accordo.
func _hit(over := {}) -> Dictionary:
	return hit(over, true)


## Accordo forzato: tu e la Voce colpite lo stesso nemico a due tick di distanza.
func _chord(w: World, e: Enemy) -> void:
	Combat.hit_enemy(w, e, hit())
	w.tick += 2
	Combat.hit_enemy(w, e, hit({"src": 0}))


func _reactions(evs: Array, id: String) -> int:
	return evs.filter(func(e): return e.type == "reaction" and e.id == id).size()


func test_1_coro_di_fuoco() -> void:
	var w := _build(["coro_di_braci", "rogo"])
	var group := [_dummy(w, 200, 140), _dummy(w, 215, 140), _dummy(w, 200, 155)]
	_chord(w, group[0])
	for e in group:
		check(e.status.burn.stacks >= 4, "gruppo incendiato (%d)" % e.status.burn.stacks)
	w.events.clear()
	group[1].hp = 1
	Combat.hit_enemy(w, group[1], _hit({"kind": "effect"}))
	check(of_type(w.events, "explode").size() >= 1, "esplosione")


func test_2_tempesta_perfetta() -> void:
	var w := _build(["tempesta", "cristallo", "tutti"])
	var line := []
	for i in 6:
		line.append(_dummy(w, 120 + i * 50, 140))
	_chord(w, line[0])
	# Tempesta scaglia da sé fulmini a catena (15%): la loro Carica può trasformare un Vapore in Elettrocuzione.
	var vap := _reactions(w.events, "vapore")
	check(vap >= 2 and vap + _reactions(w.events, "elettrocuzione") >= 3, "reazioni lungo la fila (%d Vapori)" % vap)


func test_3_canone_di_sangue() -> void:
	var w := _build(["pizzicato", "arcata", "ceralacca_rossa"])
	var e := _dummy(w, 200, 140)
	var hp := e.hp
	Combat.hit_enemy(w, e, _hit())
	var first := hp - e.hp
	Combat.hit_enemy(w, e, _hit({"src": 0}))
	hp = e.hp
	Combat.hit_enemy(w, e, _hit())
	check(hp - e.hp > first * 1.8, "i colpi crescono")


func test_4_emorragia_tossica() -> void:
	var w := _build(["pizzicato", "canna", "linfa_rossa"])
	var e := _dummy(w, 200, 140)
	Combat.hit_enemy(w, e, _hit())
	Combat.hit_enemy(w, e, _hit({"src": 0}))
	check_eq(_reactions(w.events, "emorragia"), 1, "Emorragia")


func test_5_messa_da_requiem() -> void:
	var w := _build(["requiem", "mano_sinistra", "bacchetta_del_direttore"])
	for i in 6:
		_dummy(w, w.player.x - 30 + i * 12, w.player.y - 30, 70)
	var evs := run(w, T.beat_ticks * 24)
	check(w.chords >= 3, "Accordi (%d)" % w.chords)
	check(w.kills >= 3, "uccisioni (%d)" % w.kills)
	check(of_type(evs, "explode").size() >= 2, "esplosioni")


func test_6_specchio_d_eco() -> void:
	var w := _build(["specchio_d_acqua", "eco_detonante", "canone_doppio"])
	w.player.x = 140
	var evs := run(w, T.beat_ticks * 5, func(i): return {"moveX": 1.0 if i == 2 else 0.0, "dashPressed": i == 2})
	var xs := of_type(evs, "explode").map(func(e): return roundi(e.x))
	check_eq(xs.size(), 2, "esplosioni")
	if xs.size() == 2:
		check(absi(xs[0] - xs[1]) > 40, "in punti diversi")


func test_7_fermata_perfetta() -> void:
	var w := _build(["corona", "staccato"])
	_dummy(w, w.player.x + 20, w.player.y)
	var evs := run(w, T.beat_ticks + 20, func(i): return {"aimX": 1.0, "aimY": 0.0, "attackPressed": i == T.beat_ticks + 2})
	var hits := evs.filter(func(e): return e.type == "hit" and e.kind == "weapon" and e.voice == -1)
	check_eq(of_type(evs, "charged").size(), 1, "colpo caricato")
	check(not hits.is_empty() and hits[0].crit, "critico")
	check(not hits.is_empty() and hits[0].damage >= 12 * 2.5 * 2, "danno del colpo")
	check(of_type(evs, "explode").size() >= 1, "onda d'urto")


func test_8_direttore_muto() -> void:
	var w := _build(["gesto_muto", "canone_doppio", "sordino_rotto"])
	var e := _dummy(w, 200, 140)
	Combat.hit_enemy(w, e, hit())
	check_eq(e.hp, e.max_hp, "i tuoi colpi non feriscono")
	w.tick += 2
	Combat.hit_enemy(w, e, hit({"src": 0}))
	check_eq(w.chords, 1, "Accordo")
	check(e.hp < e.max_hp, "la Voce ferisce")


func test_9_risonanza_segnata() -> void:
	var w := _build(["canto", "canne_d_eco"])
	var group := [_dummy(w, 150, 90), _dummy(w, 330, 90), _dummy(w, 150, 190), _dummy(w, 330, 190)]
	for e in group:
		Combat.hit_enemy(w, e, _hit())
	var before := group.map(func(e): return e.hp)
	w.tick += 40
	Combat.hit_enemy(w, group[0], _hit({"src": 0}))
	check_eq(_reactions(w.events, "risonanza"), 1, "Risonanza")
	for i in group.size():
		check(group[i].hp < before[i], "segnato %d colpito" % i)


func test_10_diluvio() -> void:
	var w := _build(["onda_portante", "arpa_eolia", "sasso_di_fiume"])
	var e := _dummy(w, 300, 200)
	w.player.invuln = 0
	var hp := w.player.hp
	EnvSys.spawn_wave(w, 1)
	for i in 160:
		w.step(InputFrame.new())
		w.events.clear()
	check_eq(w.player.hp, hp, "le onde ti risparmiano")
	check(e.max_hp - e.hp >= 18, "le onde feriscono (%s)" % (e.max_hp - e.hp))
	check_eq(e.status.wet.stacks, 1, "bagnato")
	var stunned := false
	for i in 20:
		if stunned:
			break
		Combat.hit_enemy(w, e, _hit())
		stunned = e.status.stun.stacks > 0
	check(stunned, "stordito")
