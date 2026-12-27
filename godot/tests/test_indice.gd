extends SimCase
## L'Indice (docs/plan/boss-redesign.md §18): la mano e la voce opposta, i timbri, i rimandi, i riquadri proibiti, il tuo nome
## nell'elenco, l'errata che gli cade addosso.

const ID := "indice"


func _fight(phase := 1, voices := 0) -> Array:
	var w := World.new("ELENCO", {"mode": "sandbox", "biome": 2, "voices": voices, "weapon": "diapason"})
	w._apply_layout("boss_indice", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, def.spawn[0], def.spawn[1])
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	_put(w, 400, 220)
	for i in range(1, phase):
		e.hp = e.max_hp * (def.phases[i].at - 0.01)
		tick(w)
		while e.boss.transition > 0:
			tick(w)
	return [w, e]


func tick(w: World, safe := true) -> float:
	w.player.invuln = 999 if safe else 0
	w.player.hp = w.player.max_hp
	w.step(InputFrame.new())
	return w.player.max_hp - w.player.hp


func _put(w: World, x: float, y: float) -> void:
	w.player.x = x
	w.player.y = y
	w.player.vx = 0
	w.player.vy = 0


func _start(w: World, e: Enemy, id: String) -> void:
	e.boss.attack = ""
	e.boss.chain = id
	e.boss.next = 1
	e.boss.spent = 0
	tick(w)
	check_eq(e.boss.attack, id, "attacco in corso")


func _blow(w: World, e: Enemy, kind := "weapon") -> void:
	Combat.hit_enemy(w, e, {"amount": 1.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": kind, "depth": 1})


func _kind(w: World, kind: String) -> Array:
	return w.hazards.filter(func(h): return h.kind == kind)


func test_i_riquadri() -> void:
	check_eq(Indice.center(0), Vector2(72, 80), "A in alto a sinistra")
	check_eq(Indice.center(7), Vector2(408, 196), "H in basso a destra")
	for n in 8:
		var c := Indice.center(n)
		check_eq(Indice.tile_at(c.x, c.y), n, "il centro sta nel suo riquadro")
		var o := Indice.center(Indice.opposite(n))
		check_eq(c + o, Vector2(480, 276), "l'opposto è specchiato rispetto al centro")
	check(not Indice.connected([1, 4]), "A resterebbe isolata")
	check(Indice.connected([1, 7]), "B e H chiusi: gli altri si raggiungono")


func test_la_mira_si_ferma_mezza_battuta_prima_e_la_voce_opposta_ripete() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_put(w, 300, 80)
	_start(w, e, "dito")
	while _kind(w, "dito").is_empty():
		tick(w)
	check_eq(e.boss.at, 25, "mira ferma 15 tick prima del colpo")
	var hand: Dictionary = _kind(w, "dito")[0]
	var echo: Dictionary = _kind(w, "dito")[1]
	check_eq(echo.warn - hand.warn, 60, "due battute dopo")
	check_eq([echo.x0, echo.y0], [480 - hand.x0, 276 - hand.y0], "dalla voce opposta")
	check_eq([echo.vx, echo.vy], [-hand.vx, -hand.vy], "nel verso opposto")
	check_eq([hand.damage, echo.damage], [16.0, 12.0], "l'eco fa meno male")
	_put(w, 184, 200)
	var hurt := 0.0
	for i in 53:
		hurt += tick(w, false)
	check_eq(hurt, 0.0, "chi si è spostato dopo la mira non viene preso")
	check(absf(hand.x - 424) <= 7, "la mano arriva a 240 pixel")
	check_eq(hand.y, 80.0, "lungo la riga")


func test_la_mano_ferisce_chi_resta_e_l_eco_anche() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_put(w, 300, 80)
	_start(w, e, "dito")
	var hits := []
	for i in 90:
		_put(w, 300, 80)
		var d := tick(w, false)
		if d > 0:
			hits.append([e.boss.at, d])
	check_eq(hits.size(), 1, "un colpo solo per corsa")
	check(hits[0][0] >= 40 and hits[0][0] <= 62, "mentre la mano passa")
	# L'eco del primo colpo: dalla voce G, verso sinistra.
	r = _fight()
	w = r[0]
	e = r[1]
	_put(w, 300, 80)
	_start(w, e, "dito")
	while e.boss.at < 80:
		tick(w)
	var got := 0.0
	while e.boss.at < 121:
		_put(w, 184, 196)
		got += tick(w, false)
	check(got > 0 and _kind(w, "dito").any(func(h): return h.echo and h.hit), "ferisce anche l'eco")


func test_contro_il_muro_la_corsa_si_accorcia_e_poi_resta_incastrato() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_put(w, 184, 200)
	_start(w, e, "dito")
	while e.boss.attack != "":
		tick(w)
	check(absf(e.boss.stuck.y - 254) < 0.01, "piantata nel muro")
	check_eq([e.boss.spent, e.boss.outcome], [60, "incastrato"], "finestra")
	for i in 62:
		tick(w)
	check(e.boss.stuck.is_empty(), "poi la ritira")


func test_il_timbro_cade_dove_eri() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "timbro")
	var walked := []
	for i in 25:
		walked.append(400.0)
	while e.boss.attack != "":
		_put(w, 200 + e.boss.at, 200)
		walked.append(w.player.x)
		tick(w)
		for h in _kind(w, "timbro").filter(func(q): return q.t == 1 and not q.echo):
			check_eq(h.x, walked[-20], "20 tick prima")
			check_eq(h.warn, 40, "avviso")
	check_eq(_kind(w, "timbro").filter(func(q): return q.echo).size(), 3, "tre echi ancora in arrivo")


func test_il_rimando_annuncia_tutte_le_tappe() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	for n in 12:
		_put(w, 40 + n * 36, 60 + (n % 3) * 80)
		var yours := Indice.tile_at(w.player.x, w.player.y)
		var from: int = e.boss.tile
		w.hazards = []
		_start(w, e, "rimando")
		tick(w)
		var cards := _kind(w, "scheda")
		check_eq(cards.map(func(h): return h.warn), [50, 92, 134], "da subito, coi loro tempi")
		var stops := cards.map(func(h): return h.tile)
		check_eq(stops[0], yours if yours != from else stops[0], "la prima è il tuo riquadro")
		check(stops[0] != from and stops[1] != stops[0] and stops[2] != stops[1], "si sposta sempre")
		var seen := []
		while e.boss.attack != "":
			tick(w)
			if e.boss.hop_at == w.tick - 1 or e.boss.hop_at == w.tick:
				if seen.is_empty() or seen[-1] != e.boss.tile:
					seen.append(e.boss.tile)
		check_eq(seen, stops, "arriva in ordine")
		check_eq(e.boss.tile, stops[2], "resta nell'ultima")
		check_eq(Vector2(e.x, e.y), Indice.center(stops[2]), "al centro del riquadro")


func test_i_riquadri_proibiti() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	for n in 60:
		_put(w, 30 + (n * 53) % 420, 40 + (n * 37) % 200)
		e.boss.tile = n % 8
		var shut := Indice.pick(w, e.boss, 2)
		check_eq(shut.size(), 2, "due riquadri")
		check(not shut.has(e.boss.tile), "mai il suo")
		check(not Indice.beside(shut[0], shut[1]), "mai vicini")
		check(Indice.connected(shut), "i liberi restano collegati")
		var yours := Indice.tile_at(w.player.x, w.player.y)
		if yours != e.boss.tile and Indice.connected([yours]):
			check_eq(shut[0], yours, "il primo è il tuo")
	e.boss.tile = 1
	_put(w, 408, 196)
	_start(w, e, "proibito")
	var hits := []
	for i in 200:
		_put(w, 408, 196)
		if tick(w, false) > 0:
			hits.append(i)
	check(hits[0] >= 80, "84 tick di avviso")
	check(hits.size() == 3 and hits[1] - hits[0] >= 45, "poi di nuovo, ma non prima di 45")


func test_le_voci_tacciono_solo_sopra_le_x() -> void:
	var r := _fight(2, 1)
	var w: World = r[0]
	var e: Enemy = r[1]
	Indice._forbid(w, 7, 5, 60, 12)
	for i in 8:
		tick(w)
	check(Indice.mutes(w, 408, 196), "dentro")
	check(not Indice.mutes(w, 300, 196), "fuori")
	check_eq(Indice.closed(w), [7], "solo H")
	Indice.fall(w, e.boss)
	check(not Indice.mutes(w, 408, 196), "svanita la X, si risente")
	Indice._forbid(w, 7, 1, 60, 12)
	tick(w)
	tick(w)
	e.hp = 0.5
	_blow(w, e)
	check(e.dead and not Indice.mutes(w, 408, 196) and w.hazards.is_empty(), "dopo la morte niente X e niente ferisce")


func test_il_nome_scritto_per_intero_condanna() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	Indice._forbid(w, 0, 1, 900, 12)
	_start(w, e, "elenco")
	while e.boss.at < 30:
		tick(w)
	check_eq(e.boss.letters, 3, "parte da tre")
	var last := 3
	var at := 30
	while e.boss.attack == "elenco":
		tick(w)
		if e.boss.letters > last:
			check_eq(e.boss.at - at, 36, "una lettera ogni 36 tick")
			last = e.boss.letters
			at = e.boss.at
	check_eq(last, 8, "nome intero")
	for i in 14:
		tick(w)
	check_eq(e.boss.attack, "condanna", "e arriva la Condanna")
	check(_kind(w, "vietato").is_empty(), "le X svaniscono")
	check_eq(e.boss.letters, 8, "il nome resta sopra di lui")
	while e.boss.attack != "":
		tick(w)
	check_eq(e.boss.letters, -1, "poi si cancella")


func test_ogni_colpo_cancella_una_lettera() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "elenco")
	while e.boss.at < 31:
		tick(w)
	_blow(w, e, "status")
	check_eq(e.boss.letters, 3, "il veleno non cancella")
	_blow(w, e)
	_blow(w, e)
	check_eq(e.boss.letters, 2, "una sola alla volta")
	for i in 14:
		tick(w)
	_blow(w, e)
	check_eq(e.boss.letters, 2, "non prima di 15 tick")
	tick(w)
	_blow(w, e)
	for i in 15:
		tick(w)
	_blow(w, e)
	while e.boss.attack == "elenco":
		tick(w)
		_blow(w, e)
	check_eq([e.boss.outcome, e.boss.spent], ["senza_voce", 110], "nome sparito: la finestra lunga")


func test_ne_intero_ne_cancellato() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "elenco")
	while e.boss.attack == "elenco":
		if e.boss.at % 40 == 0:
			_blow(w, e)
		tick(w)
	check_eq([e.boss.outcome, e.boss.spent], ["stanco", 40], "si stanca")


func test_l_errata_legge_sempre_nello_stesso_ordine() -> void:
	for side in 2:
		var r := _fight(3)
		var w: World = r[0]
		var e: Enemy = r[1]
		_put(w, 60 if side == 0 else 420, 196)
		_start(w, e, "errata")
		var order := []
		var last := []
		while e.boss.attack != "":
			tick(w)
			var shut := Indice.closed(w)
			shut.sort()
			if shut != last:
				if not shut.is_empty():
					order.append(shut)
				last = shut
			check(shut.size() <= 2, "mai più di due chiusi")
			check(not shut.has(e.boss.tile), "mai il suo")
		check_eq(order.slice(0, 6), [[0, 7], [1, 6], [2, 5], [3, 4], [2, 5], [1, 6]], "A-H, B-G, C-F, D-E e indietro")
		check_eq(e.boss.tile, 0 if side == 0 else 7, "finisce dall'altra parte")
		check_eq(Indice.closed(w), [Indice.opposite(e.boss.tile)] if not Indice.closed(w).is_empty() else [], "l'ultima X cade su di lui")
		check_eq([e.boss.outcome, e.boss.spent], ["si_contraddice", 90], "si contraddice")


func test_vedi_anche() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "vedi")
	var hops := []
	var hands := []
	var from: int = e.boss.tile
	while e.boss.attack != "":
		tick(w)
		if e.boss.tile != from:
			check(e.boss.tile != Indice.tile_at(w.player.x, w.player.y), "mai addosso")
			from = e.boss.tile
			hops.append(e.boss.at)
		for h in _kind(w, "dito"):
			if h.t == h.warn and not h.echo:
				hands.append(e.boss.at)
	check_eq(hops.size(), 4, "quattro salti")
	check_eq(hands.size(), 4, "quattro colpi")
	for i in range(1, 4):
		check_eq(hands[i] - hands[i - 1], 78, "uno ogni 78 tick")
		check_eq(hands[i] - hops[i], 34, "mira di 34 tick")
	check_eq(e.boss.outcome, "incastrato", "finestra")


func test_il_cambio_di_fase_ripulisce() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "elenco")
	while e.boss.at < 80:
		tick(w)
	e.hp = e.max_hp * 0.29
	tick(w)
	check_eq(e.boss.phase, 3, "fase 3")
	check_eq([e.boss.letters, w.hazards.size(), e.boss.transition > 100], [-1, 0, true], "tutto pulito")
