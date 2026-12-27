extends SimCase
## L'Orologio Rovescio (docs/plan/boss-redesign.md §22): gli aghi tornano per la stessa strada, le orme si ricalcano al contrario,
## solo lui torna indietro, i primi due rintocchi si fermano e il XIII è l'unico posto libero.

const ID := "orologio"


func _fight(phase := 1, seed_text := "OROLOGIO") -> Array:
	var w := World.new(seed_text, {"mode": "sandbox", "biome": 3, "voices": 0, "weapon": "diapason"})
	w._apply_layout("boss_orologio", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var at := Orologio.hour(3)
	var e := EnemySys.create(w, def.enemy, at.x, at.y)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	_put(w, 40, 220)
	for i in range(1, phase):
		e.hp = e.max_hp * (def.phases[i].at - 0.01)
		tick(w)
		while e.boss.transition > 0:
			tick(w)
	e.boss.next = 9999
	tick(w)
	return [w, e]


func tick(w: World, mx := 0.0, my := 0.0, safe := true) -> float:
	w.player.invuln = 999 if safe else 0
	w.player.hp = w.player.max_hp
	w.hitstop = 0
	w.events.clear()
	var inp := InputFrame.new()
	inp.move_x = mx
	inp.move_y = my
	w.step(inp)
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


func _seen(w: World, type: String) -> bool:
	return w.events.any(func(ev): return ev.type == type)


func test_gira_all_indietro() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	var hours := []
	for i in 30 * 14:
		tick(w)
		if e.boss.hop_t == Orologio.HOP + 2:
			hours.append(Orologio.nearest(e.x, e.y))
			check(Vector2(e.x, e.y).distance_to(Orologio.hour(hours[-1])) < 0.5, "si ferma sull'ora")
	check(hours.size() >= 13, "un'ora a battuta (%d)" % hours.size())
	for i in range(1, hours.size()):
		check_eq(hours[i], posmod(hours[i - 1] + 1, 12), "sempre la seguente, in senso contrario")
	check(Orologio.hour(1).x < Orologio.hour(0).x, "l'I sta a sinistra del XII")


## Il film al contrario: a ogni ora del suo orologio gli aghi sono negli stessi punti, all'andata e al ritorno.
func test_gli_aghi_tornano_per_la_stessa_strada() -> void:
	for id in ["indietro", "avanti"]:
		var r := _fight(2 if id == "indietro" else 3)
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, id)
		var first := {}
		var again := 0
		var turns := 0
		var still := 0
		var was := -1
		while e.boss.attack == id:
			tick(w)
			if _seen(w, "clockTurn"):
				turns += 1
			if e.boss.flow.is_empty():
				continue
			var flow: Dictionary = e.boss.flow
			var c := Orologio.clock(flow, flow.n)
			still += 1 if c == was else 0
			was = c
			var spots := []
			for y in range(40, 250, 24):
				for x in range(30, 460, 24):
					spots.append(Orologio.danger(e.boss, Vector2(x, y)) > 0)
			if first.has(c):
				again += 1
				if first[c] != spots:
					check(false, "%s: a %d non è lo stesso disegno" % [id, c])
					return
			first[c] = spots
			check(Vector2(e.x, e.y).distance_to(Orologio.PIVOT) < 0.01, "sta sul perno")
		check(again > 150, "ripassati (%d)" % again)
		check(still >= (28 if id == "indietro" else 44), "fermi in aria (%d)" % still)
		check_eq(turns, 3 if id == "indietro" else 5, "partenza, soste e inversioni")
		check(e.boss.flow.is_empty(), "alla fine non ne resta nessuno")


func test_lancette_in_fase_uno_non_tornano() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "lancette")
	var last := -1
	for i in 500:
		tick(w)
		e.boss.next = 9999
		if e.boss.flow.is_empty():
			if last > 0:
				break
			continue
		var c := Orologio.clock(e.boss.flow, e.boss.flow.n)
		check(c > last, "solo avanti")
		last = c
		check(e.boss.prints.is_empty(), "niente orme")
	check(e.boss.flow.is_empty() and last > 200, "si piantano tutti nei muri")


func test_un_ago_ferisce_dove_si_vede() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "indietro")
	for i in 120:
		tick(w)
	var flow: Dictionary = e.boss.flow
	var c := Orologio.clock(flow, flow.n + 1)
	var q: Array = flow.list[9]
	var at: Vector2 = flow.from + Vector2.from_angle(q[1]) * Orologio.reach(flow, q, c)
	_put(w, at.x, at.y)
	check(tick(w, 0, 0, false) > 0, "ferisce")
	var free := Vector2.ZERO
	for y in range(40, 250, 10):
		for x in range(30, 460, 10):
			if Orologio.danger(e.boss, Vector2(x, y)) == 0 and Orologio.danger(e.boss, Vector2(x, y), 1) == 0:
				free = Vector2(x, y)
	_put(w, free.x, free.y)
	check_eq(tick(w, 0, 0, false), 0.0, "nei varchi no")


## Cammina all'andata, poi ripercorre la stessa strada al contrario: nessun colpo nuovo, e la sesta orma apre la finestra.
func test_sei_orme_lo_mandano_fuori_tempo() -> void:
	for id in ["indietro", "avanti"]:
		var r := _fight(2 if id == "indietro" else 3)
		var w: World = r[0]
		var e: Enemy = r[1]
		var hp := e.hp
		_start(w, e, id)
		var path := {}
		var count := 0
		while e.boss.attack == id:
			var flow: Dictionary = e.boss.flow
			if not flow.is_empty() and Orologio.leg(flow)[0] > 0:
				var c := clampi(Orologio.clock(flow, flow.n + 1), 0, path.keys().max())
				if path.has(c):
					_put(w, path[c].x, path[c].y)
				tick(w)
			else:
				tick(w, 1.0 if e.boss.at < 150 else -1.0, 0)
				if not e.boss.flow.is_empty():
					path[Orologio.clock(e.boss.flow, e.boss.flow.n)] = Vector2(w.player.x, w.player.y)
			for ev in w.events:
				if ev.type == "stepBack":
					count += 1
					check_eq(ev.n, count, "conta")
		check_eq(count, 6, "sei orme")
		check_eq(e.boss.outcome, "fuori_tempo", "perde il filo")
		check(e.boss.spent >= 109, "resta fermo (%d)" % e.boss.spent)
		check(e.boss.flow.is_empty() and e.boss.prints.is_empty(), "gli aghi cadono")
		check_eq(e.hp, hp, "le orme da sole non tolgono vita")


func test_le_orme_nascono_solo_se_ti_sposti_e_valgono_una_volta() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	w.set_voice_count(3)
	_put(w, 60, 60)
	_start(w, e, "indietro")
	var most := 0
	while e.boss.attack == "indietro":
		_put(w, 60, 60)
		for v in w.voices:
			v.x += 3  # Le Voci girano, ma non lasciano niente.
		tick(w)
		most = maxi(most, e.boss.prints.size())
	check_eq(most, 1, "fermo: un'orma sola")
	check_eq(e.boss.outcome, "", "e non basta")


func test_cinque_non_bastano() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "indietro")
	while e.boss.flow.is_empty() or Orologio.leg(e.boss.flow)[0] == 0:
		tick(w, 1.0 if e.boss.at < 150 else -1.0, 0)
	e.boss.prints = e.boss.prints.slice(-5)
	var most := 0
	while e.boss.attack == "indietro":
		if not e.boss.flow.is_empty():
			var c := Orologio.clock(e.boss.flow, e.boss.flow.n + 1)
			for q in e.boss.prints:
				if absi(c - int(q.c)) < 7:
					_put(w, q.at.x, q.at.y)
		tick(w)
		most = maxi(most, e.boss.answers)
	check_eq(most, 5, "cinque")
	check_eq(e.boss.outcome, "", "non si ferma")


## Indietro tornano solo i suoi colpi: posizione, vita e danni fatti restano.
func test_il_giocatore_non_torna_indietro() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "indietro")
	while e.boss.flow.is_empty() or Orologio.leg(e.boss.flow)[0] == 0:
		tick(w, 1.0, 0)
	e.hp -= 500
	var hp := e.hp
	var x := w.player.x
	for i in 100:
		tick(w)
	check(absf(w.player.x - x) < 12, "resta dov'è")
	check_eq(e.hp, hp, "e il danno fatto resta")


func test_la_lancetta_ripassa() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_put(w, 330, 200)
	_start(w, e, "lancetta")
	var angs := []
	var hits := 0
	while e.boss.attack == "lancetta":
		_put(w, 330, 200)
		if tick(w, 0, 0, false) > 0:
			hits += 1
			w.player.invuln = 50
		if not e.boss.hands.is_empty() and e.boss.hands[0].n >= 0:
			angs.append(Orologio.hand_at(e.boss.hands[0], e.boss.hands[0].n)[0])
	check(hits >= 2, "ti passa sopra due volte (%d tick)" % hits)
	check(angs.min() < angs[0] - 2.5, "in senso contrario")
	check(absf(angs[-1] - angs[0]) < 0.08, "e torna al punto di partenza")
	check(e.boss.hands.is_empty(), "poi si riposa")


func test_forbice_si_incrocia() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "forbice")
	tick(w)
	check_eq(e.boss.hands.size(), 2, "due lancette")
	var a: Array = e.boss.hands.map(func(h): return Orologio.hand_at(h, h.dur)[0])
	check(absf(angle_difference(a[0], a[1])) < 0.01, "finiscono una sull'altra")
	while e.boss.attack == "forbice":
		tick(w)
	check_eq(e.boss.outcome, "incrociate", "incastrate")
	check(e.boss.spent >= 79, "finestra")


func test_scatto_e_scatto_e_ritorno() -> void:
	for q in [[1, "scatto", 3], [2, "scatto2", 2]]:
		var r := _fight(q[0])
		var w: World = r[0]
		var e: Enemy = r[1]
		_put(w, 200, 190)
		_start(w, e, q[1])
		var hits := 0
		var starts := []
		var ends := []
		var cool := 0
		while e.boss.attack == q[1]:
			_put(w, 200, 190)
			tick(w)
			cool -= 1
			if Orologio.danger(e.boss, Vector2(200, 190)) > 0 and cool <= 0:
				hits += 1
				cool = 30
			for ev in w.events:
				if ev.type == "clockRush":
					(ends if ev.back else starts).append(Vector2(ev.x, ev.y))
			check(e.x >= 31 and e.x <= 449 and e.y >= 37 and e.y <= 239, "dentro la stanza")
		check_eq(starts.size(), q[2], "%s: corse" % q[1])
		check_eq(ends.size(), q[2] if q[0] == 2 else 0, "ritorni")
		check(hits >= q[2], "chi sta fermo le prende (%d)" % hits)
		check_eq(e.boss.outcome, "fuori_ora" if q[0] == 1 else "", "finestra solo in fase 1")
		if q[0] == 2:
			check(Vector2(e.x, e.y).distance_to(starts[0]) < 2, "è tornato da dove era partito")


func test_conta_fino_a_tre() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	for q in [[40, 1], [90, 2], [150, 1], [200, 1]]:
		# A 40 px arrivano tutti e tre, a 90 gli ultimi due, più in là solo il terzo.
		_start(w, e, "mezzanotte")
		var got := 0
		var tolls := 0
		for i in 340:
			_put(w, 240 + q[0], 138)
			if tick(w, 0, 0, false) > 0:
				got += 1
			for ev in w.events:
				if ev.type == "midnightToll":
					tolls += 1
			e.boss.next = 9999
		check_eq(tolls, 3, "tre rintocchi")
		check_eq(got, 3 if q[0] == 40 else q[1], "a %d px" % q[0])
	_start(w, e, "mezzanotte")
	while e.boss.attack == "mezzanotte":
		tick(w)
	check(e.boss.spent >= 109, "poi resta fermo")


func test_il_tredici_e_l_unico_posto() -> void:
	for s in 8:
		var r := _fight(3, "XIII%d" % s)
		var w: World = r[0]
		var e: Enemy = r[1]
		_put(w, 60 + s * 50, 60 + (s % 3) * 70)
		_start(w, e, "tredici")
		var strikes := 0
		var free := []
		while e.boss.attack == "tredici":
			var t: Dictionary = e.boss.thirteen
			if not t.is_empty():
				if free.is_empty() or free[-1] != int(t.free):
					free.append(int(t.free))
					var me := (Vector2(w.player.x, w.player.y) - Orologio.PIVOT).angle()
					check(int(t.free) != 0 and absf(angle_difference(me, t.ang)) <= 2.21, "raggiungibile")
				var at: Vector2 = Orologio.PIVOT + Vector2.from_angle(t.ang) * 80
				if int(t.left) == 0:
					strikes += 1
					for i in 13:
						var p: Vector2 = Orologio.PIVOT + Vector2.from_angle(Orologio.wedge(i)) * 80
						check_eq(Orologio.danger(e.boss, p) > 0, i != int(t.free), "spicchio %d" % i)
				_put(w, at.x, at.y)
			check_eq(tick(w, 0, 0, false), 0.0, "lì non si è colpiti")
		check_eq(strikes, 2, "due volte")
		check_eq(free.size(), 2, "e cambia posto")


func test_la_fermata_ferma_il_suo_orologio() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "indietro")
	for i in 100:
		tick(w)
	var n: int = e.boss.flow.n
	w.freeze = 60
	for i in 60:
		tick(w)
	check_eq(int(e.boss.flow.n), n, "fermo")
	tick(w)
	check_eq(int(e.boss.flow.n), n + 1, "riprende da lì")


func test_nasce_lontano_dalla_porta() -> void:
	for p in [[240, 40], [240, 236], [36, 138], [444, 138]]:
		var w := World.new("PORTA", {"mode": "sandbox", "biome": 3, "voices": 0})
		_put(w, p[0], p[1])
		var at := Orologio.start(w)
		check(Vector2(at.x, at.y).distance_to(Vector2(p[0], p[1])) > 160, "lontano")


func test_dopo_cambi_e_morte_non_resta_niente() -> void:
	for q in [[1, "lancette"], [1, "lancetta"], [2, "indietro"], [2, "mezzanotte"], [3, "tredici"], [3, "avanti"], [3, "forbice"]]:
		var r := _fight(q[0])
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, q[1])
		for i in 110:
			tick(w)
		if q[0] < 3:
			e.hp = e.max_hp * (e.boss.def().phases[q[0]].at - 0.01)
			tick(w)
			check_eq(e.boss.phase, q[0] + 1, "cambio")
		else:
			e.hp = 1
			Combat.hit_enemy(w, e, {"amount": 99.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
			check(e.dead, "morto")
		var b: BossState = e.boss
		check(b.flow.is_empty() and b.hands.is_empty() and b.rush.is_empty() and b.thirteen.is_empty() and b.prints.is_empty(), "%s: niente che ferisce" % q[1])
		check(not w.tolls.any(func(t): return t.has("boss")), "nessun rintocco")


func test_il_passaggio_non_nasce_sotto_di_lui() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	e.hp = 1
	Combat.hit_enemy(w, e, {"amount": 99.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
	if w.passage == null:
		w.on_boss_death(e)
	check(w.passage != null, "si apre")
	check(Vector2(w.passage.x, w.passage.y).distance_to(Orologio.PIVOT) > 60, "lontano dal perno")
	check(w.passage.t <= -240, "e aspetta la fine dell'addio")
