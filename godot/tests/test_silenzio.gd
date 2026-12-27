extends SimCase
## Il Silenzio (docs/plan/boss-redesign.md §24): una linea con un varco, la risposta con la propria orma, l'Ombra, la pausa e la fine.

const ID := "silenzio"
const GAPS := ["piega", "linea", "corona", "linea2"]


func _fight(phase := 1, voices := 0, seed_text := "CORO") -> Array:
	var w := World.new(seed_text, {"mode": "sandbox", "biome": 4, "voices": voices, "weapon": "diapason"})
	w._apply_layout(Silenzio.ROOM, false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 240, 80)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.choir = true
	w.cleared = false
	_put(w, 240, 190)
	for i in range(1, phase):
		e.hp = e.max_hp * (def.phases[i].at - 0.01)
		tick(w)
		while e.boss.transition > 0:
			tick(w)
	e.boss.next = 9999
	for i in 70:
		tick(w)
	e.boss.next = 9999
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
	tick(w)


func _seen(w: World, type: String) -> bool:
	return w.events.any(func(ev): return ev.type == type)


func _strike(w: World, e: Enemy) -> void:
	Combat.hit_enemy(w, e, {"amount": 5.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "weapon", "depth": 0})


## Il varco nasce sempre dove si arriva a piedi. Nel Punto coronato no: lì c'è la pausa.
func test_il_varco_si_raggiunge() -> void:
	for id in ["piega", "linea", "linea2"]:
		var A: Dictionary = GameData.BOSSES[ID].attacks[id]
		var r := _fight()
		var w: World = r[0]
		for i in 160:
			_put(w, 30 + (i * 61) % 420, 100 + (i * 37) % 145)
			var L := Silenzio.bar(w, A, i % 2, 1)
			var at := Vector2(w.player.x, w.player.y)
			var q := Silenzio.aim(L, at)
			var need := maxf(0, at.distance_to(q[0]) - L.gap / 2 + 4)
			check(need <= 110 and need <= q[1] * T.player_speed / 60.0, "%s: %.0f px in %d tick" % [id, need, q[1]])


## Il Punto coronato può mettere il varco ovunque, ma con la pausa ci si arriva sempre.
func test_la_pausa_basta() -> void:
	var A: Dictionary = GameData.BOSSES[ID].attacks.punto_coronato
	var w: World = _fight()[0]
	for i in 200:
		_put(w, 30 + (i * 61) % 420, 100 + (i * 37) % 145)
		var L := Silenzio.bar(w, A, -1, 1)
		var at := Vector2(w.player.x, w.player.y)
		var q := Silenzio.aim(L, at)
		var need := maxf(0, at.distance_to(q[0]) - L.gap / 2 + 4)
		check(need <= (q[1] + int(A.hold)) * T.player_speed / 60.0, "%.0f px" % need)


## Chi aspetta nel varco risponde, e con tre risposte la nota si spezza. Chi ci arriva all'ultimo si salva e basta.
func _answer(late: bool, dash := false) -> Array:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "linea")
	var hurt := 0.0
	var got := 0
	var n := 0
	while e.boss.attack == "linea" and n < 1200:
		n += 1
		if not e.boss.lines.is_empty():
			var L: Dictionary = e.boss.lines[0]
			var q := Silenzio.aim(L, Vector2(w.player.x, 180))
			if not L.judged and (not late or q[1] < 14):
				_put(w, q[0].x, 180)
			elif late and L.n < 0:
				_put(w, 30 if Silenzio.gap_at(L, 60) > 240 else 450, 180)
			if dash and q[1] < 6:
				w.player.state = "dash"
				w.player.state_t = 0
		hurt += tick(w, 0, 0, false)
		got += int(_seen(w, "noteAnswer"))
	return [w, e, got, hurt]


func test_aspettare_risponde() -> void:
	var r := _answer(false)
	check_eq(r[2], 3, "tre risposte")
	check_eq(r[3], 0.0, "nessun colpo")
	check_eq(r[1].boss.outcome, "spezzata", "nota spezzata")
	check(r[1].boss.spent > 100, "finestra (%d)" % r[1].boss.spent)
	check_eq(r[1].boss.answers, 0, "puntini azzerati")
	check(r[1].boss.lines.is_empty(), "nessuna linea")


func test_arrivare_tardi_non_risponde() -> void:
	var r := _answer(true)
	check_eq(r[2], 0, "senza orma niente risposta")
	check_eq(r[3], 0.0, "ma ci si salva")


func test_con_lo_scatto_non_risponde() -> void:
	check_eq(_answer(false, true)[2], 0, "attraversare non è rispondere")


func test_i_puntini_restano() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.answers = 2
	_start(w, e, "piega")
	e.boss.lines = []
	_start(w, e, "corona")
	check_eq(e.boss.answers, 2, "fra una mossa e l'altra")
	e.hp = e.max_hp * 0.65
	tick(w)
	check_eq(e.boss.answers, 0, "azzerati al cambio")
	check(e.boss.lines.is_empty(), "niente linee")


## Chi sta fermo viene colpito da ogni mossa, anche al centro esatto della Corona.
func test_fermi_si_prende() -> void:
	for q in [[1, "piega"], [1, "linea"], [1, "corona"], [2, "linea2"], [2, "ricordi"], [3, "riga_corta"]]:
		var r := _fight(q[0])
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, q[1])
		var hurt := 0.0
		var n := 0
		while e.boss.attack == q[1] and n < 1500:
			hurt += tick(w, 0, 0, false)
			n += 1
		check(hurt > 0, "%s colpisce" % q[1])
		check(n < 1500, "%s finisce" % q[1])


func test_ferma_non_ferisce() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "punto_coronato")
	var n := 0
	while e.boss.halt <= 0 and n < 400:
		tick(w)
		n += 1
	check_eq(e.boss.halt, 90, "tre battute")
	var L: Dictionary = e.boss.lines[0]
	var was: int = L.n
	for i in 60:
		_put(w, w.player.x, Silenzio.bar_at(L, L.n, w.player.x))
		check_eq(tick(w, 0, 0, false), 0.0, "sulla linea ferma")
	check_eq(L.n, was, "la linea non si muove")
	check_eq(L.holds, 0, "una volta sola per passata")


## La reliquia che ferma il tempo ferma anche la nota.
func test_fermata_del_mondo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "linea")
	for i in 70:
		tick(w)
	var L: Dictionary = e.boss.lines[0]
	var was: int = L.n
	w.freeze = 30
	for i in 20:
		_put(w, w.player.x, Silenzio.bar_at(L, L.n, w.player.x))
		check_eq(tick(w, 0, 0, false), 0.0, "ferma non ferisce")
	check_eq(L.n, was, "ferma")


## Tutto il coro è lui: si colpisce da un muro all'altro, ma non dal fondo della stanza.
func test_tutto_il_coro_si_colpisce() -> void:
	for x in [24.0, 130.0, 240.0, 350.0, 456.0]:
		var r := _fight()
		var w: World = r[0]
		var e: Enemy = r[1]
		_put(w, x, 100)
		tick(w)
		check(HurtBox.on_ray(e, x, 100, 0, -1, 40, 3), "in alto da x %d" % x)
		check(not HurtBox.on_ray(e, x, 240, 0, -1, 40, 3), "troppo lontano")
		check(not HurtBox.on_ray(e, x, 100, 0, 1, 40, 3), "dalla parte opposta")
		check_eq(e.y, Silenzio.CHOIR_Y, "sta nel coro")
		check(HurtBox.dist(e, x, 100) <= 20, "vicino (%.0f)" % HurtBox.dist(e, x, 100))
		w.player.y = 60
		tick(w)
		check(w.player.y >= Silenzio.TOP + SimConst.PLAYER_R, "sul coro non si cammina")


func test_non_si_stordisce() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "linea")
	var was: int = e.boss.at
	for i in 40:
		StatusSys.apply(w, e, "stun", 1, -1, 0)
		tick(w)
	check(e.status.stun.stacks > 0, "lo stato c'è")
	check_eq(e.boss.at, was + 40, "ma la nota va avanti")


func test_ombra_liberata() -> void:
	var r := _fight(2, 3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "ombra")
	while e.boss.shade.is_empty():
		tick(w)
	tick(w)
	tick(w)
	check(w.voices[0].muted, "la prima tace")
	check(not w.voices[1].muted, "le altre no")
	check_eq(e.boss.shade.left > 230, true, "otto battute")
	for i in 3:
		check(not e.boss.shade.is_empty(), "%d colpi non bastano" % i)
		_strike(w, e.boss.shade.foe)
		for k in 10:
			tick(w)
	check(e.boss.shade.is_empty(), "libera")
	check_eq(e.hp, e.max_hp * 0.65, "i colpi all'Ombra non toccano lui")
	tick(w)
	check(not w.voices[0].muted, "canta di nuovo")


## Con una Voce sola dura la metà; senza Voci c'è lo stesso, e le righe partono solo dai tuoi gesti.
func test_ombra_da_soli() -> void:
	for voices in [0, 1]:
		for acts in [false, true]:
			var r := _fight(2, voices)
			var w: World = r[0]
			var e: Enemy = r[1]
			_start(w, e, "ombra")
			var life := 0
			var rays := 0
			var hurt := 0.0
			var n := 0
			while e.boss.attack == "ombra" and n < 500:
				n += 1
				if acts and n % 20 == 0:
					var inp := InputFrame.new()
					inp.attack_pressed = true
					inp.aim_x = 1
					w.hitstop = 0
					w.player.invuln = 0
					w.player.hp = w.player.max_hp
					w.events.clear()
					w.step(inp)
					hurt += w.player.max_hp - w.player.hp
				else:
					hurt += tick(w, 0, 0, false)
				life += int(not e.boss.shade.is_empty())
				rays += int(_seen(w, "shadeRay"))
			check(absi(life - (240 if voices == 0 else 120)) <= 1, "%d Voci: %d tick" % [voices, life])
			check_eq(rays > 0, acts, "righe %d" % rays)
			check_eq(hurt > 0, acts, "da fermi si prendono solo se si attacca")


func test_ricordi() -> void:
	var r := _fight(2, 1)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "ricordi")
	var kinds := []
	var muted := 0
	var n := 0
	while e.boss.attack == "ricordi" and n < 900:
		n += 1
		for L in e.boss.lines:
			if not L.kind in kinds:
				kinds.append(L.kind)
		tick(w)
		muted += int(w.voices[0].muted)
	check_eq(kinds, ["bar", "reeds", "swell"], "nell'ordine dei livelli")
	check(muted > 60 and muted <= T.beat_ticks * 4, "le Voci tacciono %d tick" % muted)
	check(e.boss.spent > 80, "finestra")


## La Riga corta lascia sempre un lato libero, anche in verticale.
func test_riga_corta_si_aggira() -> void:
	var A: Dictionary = GameData.BOSSES[ID].attacks.riga_corta.duplicate()
	var w: World = _fight(3)[0]
	for vert in [false, true]:
		A.vert = vert
		for i in 120:
			_put(w, 24 + (i * 61) % 432, 98 + (i * 37) % 150)
			var L := Silenzio.bar(w, A, -1, 1)
			var free := maxf(L.mid - L.half - L.lo, L.hi - L.mid - L.half)
			check(free > SimConst.PLAYER_R * 2 + 4, "resta %.0f" % free)
			check(absf((w.player.x if vert else w.player.y) - L.from) > 75, "nasce lontana")
			var q := Silenzio.aim(L, Vector2(w.player.x, w.player.y))
			check(q[0].distance_to(Vector2(w.player.x, w.player.y)) <= q[1] * T.player_speed / 60.0, "si arriva a piedi")


func test_cambi_puliti() -> void:
	var r := _fight(1, 3)
	var w: World = r[0]
	var e: Enemy = r[1]
	for q in [["linea", 0.65, 60], ["ombra", 0.32, 45]]:
		_start(w, e, q[0])
		for i in 70:
			tick(w)
		e.hp = e.max_hp * q[1]
		tick(w)
		check(e.boss.transition > 0, "cambio")
		check(e.boss.lines.is_empty() and e.boss.rays.is_empty() and e.boss.shade.is_empty() and w.silences.is_empty(), "stanza pulita")
		var quiet := 0
		var hurt := 0.0
		while e.boss.transition > 0:
			hurt += tick(w, 0, 0, false)
			quiet += int(w.all_voices_silent())
		check_eq(hurt, 0.0, "niente ferisce")
		check(quiet <= T.beat_ticks * 2 + 3, "Voci zitte %d tick" % quiet)
		check_eq(quiet > 50, e.boss.phase == 2, "nessuna eco")


func _final(real: bool, loop := 0) -> World:
	var w := World.new("ULTIMO", {"biome": 4, "trueFinal": real, "voices": 2})
	w.debug_go_boss()
	for n in w.map.nodes:
		if n.kind == "boss":
			w.enter_node(n)
	check_eq(w.boss.def.id, ID, "stanza del Silenzio")
	check(w.choir, "coro")
	w.loop = loop
	w.boss.boss.next = 9999
	tick(w)
	w.boss.hp = 1
	_strike(w, w.boss)
	return w


## Dopo di lui: 300 tick in cui non si può né morire né uscire, poi l'epilogo, o la Prima Voce se tocca a lei.
func test_la_fine() -> void:
	for real in [false, true]:
		var w := _final(real)
		var here: int = w.node.id
		var hurt := 0.0
		for i in 298:
			hurt += tick(w, 0, 1, false)
			check(w.phase == "room" and w.node.id == here, "si resta qui")
		check_eq(hurt, 0.0, "niente ferisce")
		check(w.boss == null or w.boss.dead, "nessuno ancora")
		for i in 6:
			tick(w)
		if real:
			check_eq(w.boss.def.id, "prima_voce", "arriva lei")
			check(not w.choir, "il coro non c'è più: si cammina ovunque")
		else:
			check_eq(w.phase, "victory", "epilogo")


## Al giro dopo (Da capo) lei non torna.
func test_da_capo_senza_prima_voce() -> void:
	var w := _final(true, 1)
	for i in 304:
		tick(w)
	check_eq(w.phase, "victory", "epilogo")


## Le bocche si chiudono con la vita, dai lati al centro; la fila dietro tace tutta nella fase 2.
func test_le_bocche() -> void:
	var w := World.new("ULTIMO", {"biome": 4})
	w.debug_go_boss()
	for n in w.map.nodes:
		if n.kind == "boss":
			w.enter_node(n)
	var e := w.boss
	check_eq(SilenzioView.voices_left(w), 1.0, "all'inizio canta tutto")
	var last := 1.0
	for q in [[0.9, 1], [0.7, 1], [0.6, 2], [0.4, 2], [0.3, 3], [0.15, 3], [0.05, 3]]:
		e.hp = e.max_hp * q[0]
		e.boss.phase = q[1]
		var k := SilenzioView.voices_left(w)
		check(k < last or q[0] == 0.6, "a %d%%: %.2f" % [q[0] * 100, k])
		last = k
		if q[1] >= 2:
			check(range(12).all(func(i): return not SilenzioView.sings(w, i)), "dietro tacciono")
	check_eq(last, 0.0, "resta solo lui")
	var known := SilenzioView.cast(w).filter(func(i): return i >= 6)
	check_eq(known.size(), 2, "due del Sagrato")
	check(known[0] != known[1], "diversi")
