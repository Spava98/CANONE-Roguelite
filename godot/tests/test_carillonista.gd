extends SimCase
## Il Carillonista (docs/plan/boss-redesign.md §21): il Motivo è sempre lo stesso, le lastre feriscono solo chi ci sta sopra,
## chi risponde tre volte lo inceppa, il Rovescio è l'inverso e il Granchio suona i due capi.

const ID := "carillonista"


func _fight(phase := 1, seed_text := "MOTIVO") -> Array:
	var w := World.new(seed_text, {"mode": "sandbox", "biome": 3, "voices": 0, "weapon": "diapason"})
	w._apply_layout("boss_carillonista", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 300, 100)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	_put(w, 30, 200)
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


func _on(w: World, p: int) -> void:
	var c := Carillonista.center(w, p)
	_put(w, c.x, c.y)


func _start(w: World, e: Enemy, id: String) -> void:
	e.boss.attack = ""
	e.boss.chain = id
	e.boss.next = 1
	e.boss.spent = 0
	tick(w)
	check_eq(e.boss.attack, id, "attacco in corso")


## Le lastre suonate in un attacco, una lista per nota.
func _played(w: World, e: Enemy, id: String) -> Array:
	_start(w, e, id)
	var out := []
	var still := 0
	while e.boss.attack == id:
		# Sta sempre dove non può rispondere: sulla lastra che suona adesso, invulnerabile, poi via.
		tick(w)
		var now := []
		for ev in w.events:
			if ev.type == "hazardHit" and ev.kind == "plate":
				now.append(Carillonista.plate_at(w, ev.x, ev.y))
		if not now.is_empty():
			out.append(now)
			still = 0
		e.boss.answers = 0
		still += 1
	return out


func test_i_motivi_possibili() -> void:
	var all := Carillonista.tunes()
	check_eq(all.size(), 208, "208 motivi")
	for t in all:
		var seen := {}
		for i in 8:
			seen[t[i]] = true
			if i > 0 and not Carillonista.touching(t[i - 1], t[i]):
				check(false, "passo troppo lungo in %s" % str(t))
				return
		if seen.size() != 8:
			check(false, "lastra ripetuta in %s" % str(t))
			return


func test_stesso_seme_stesso_motivo_sempre_quello() -> void:
	var a := _fight()
	var b := _fight()
	check_eq(a[1].boss.tune, b[1].boss.tune, "stesso seme, stesso Motivo")
	var kinds := {}
	for i in 12:
		kinds[str(_fight(1, "SEME%d" % i)[1].boss.tune)] = true
	check(kinds.size() > 6, "altri semi, altri Motivi (%d)" % kinds.size())
	var w: World = a[0]
	var e: Enemy = a[1]
	var tune: Array = e.boss.tune.duplicate()
	check_eq(_played(w, e, "motivo"), tune.map(func(p): return [p]), "suona il Motivo")
	check_eq(_played(w, e, "motivo"), tune.map(func(p): return [p]), "e lo risuona uguale")
	e.hp = e.max_hp * 0.44
	tick(w)
	while e.boss.transition > 0:
		tick(w)
	e.boss.next = 9999
	check_eq(e.boss.tune, tune, "anche dopo il cambio")


func test_rovescio_e_granchio() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	var tune: Array = e.boss.tune.duplicate()
	var back := tune.duplicate()
	back.reverse()
	check_eq(_played(w, e, "rovescio"), back.map(func(p): return [p]), "il Rovescio è l'inverso")
	var both := _played(w, e, "granchio")
	check_eq(both.size(), 8, "otto battiti")
	for i in both.size():
		check_eq(both[i], [tune[i], back[i]], "il Granchio suona i due capi")


func test_ferisce_solo_chi_ci_sta_sopra_una_volta() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	for p in 8:
		_on(w, p)
		_start(w, e, "motivo")
		var hits := 0
		while e.boss.attack == "motivo":
			if tick(w, 0, 0, false) > 0:
				hits += 1
				check_eq(int(e.boss.tune[e.boss.rep - 1]), p, "la sua nota")
			_on(w, p)
		check_eq(hits, 1, "un colpo solo sulla lastra %d" % p)
	# Appena oltre il bordo non si prende niente.
	var first: int = e.boss.tune[0]
	var c := Carillonista.center(w, first)
	var side := 1.0 if first % 4 < 3 else -1.0
	_put(w, c.x + side * 57, c.y)
	_start(w, e, "motivo")
	var hurt := 0.0
	for i in 44:
		hurt += tick(w, 0, 0, false)
		_put(w, c.x + side * 57, c.y)
	check_eq(hurt, 0.0, "oltre il bordo sei salvo")


func test_tre_risposte_lo_inceppano() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "motivo")
	var tune: Array = e.boss.tune
	var said := 0
	while e.boss.attack == "motivo":
		# Sempre sull'ultima che ha suonato.
		_on(w, tune[maxi(0, e.boss.rep - 1)] if e.boss.rep > 0 else tune[7])
		tick(w)
		for ev in w.events:
			if ev.type == "plateAnswer":
				said += 1
				check_eq(ev.n, said, "conta")
	check_eq(said, 3, "tre risposte")
	check_eq(e.boss.outcome, "inceppato", "la molla si inceppa")
	check(e.boss.spent >= 89, "resta fermo (%d)" % e.boss.spent)
	check(w.hazards.all(func(h): return h.hit), "le lastre accese si spengono")


func test_non_risponde_chi_e_stato_colpito_ne_le_voci_ne_chi_arriva_tardi() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	var tune: Array = e.boss.tune
	_on(w, tune[0])
	_start(w, e, "motivo")
	var hurt := 0.0
	while e.boss.rep < 1 or e.boss.at < 60:
		hurt += tick(w, 0, 0, false)
		_on(w, tune[0])
	check(hurt > 0, "colpito dalla prima nota")
	check_eq(e.boss.answers, 0, "su quella lastra non risponde")
	_on(w, tune[7])
	while e.boss.attack == "motivo" and e.boss.rep < 3:
		tick(w)
	var before: int = e.boss.answers
	_on(w, tune[0])
	for i in 4:
		tick(w)
	check_eq(e.boss.answers, before, "dopo 60 tick la prima lastra tace")
	w.set_voice_count(3)
	_on(w, tune[7])
	_start(w, e, "motivo")
	while e.boss.attack == "motivo" and e.boss.rep < 4:
		for v in w.voices:
			var c := Carillonista.center(w, tune[maxi(0, e.boss.rep - 1)])
			v.x = c.x
			v.y = c.y
		tick(w)
	check_eq(e.boss.answers, 0, "le Voci non rispondono")


func test_il_rosa_vince_sull_azzurro() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	var tune: Array = e.boss.tune
	_on(w, tune[1])
	_start(w, e, "granchio")
	while e.boss.rep < 4:
		tick(w)
		e.boss.answers = 0
	_on(w, tune[3])
	for i in 20:
		tick(w)
	check_eq(e.boss.answers, 0, "sta per risuonare: non conta")
	while e.boss.rep < 5:
		tick(w)
	for i in 6:
		tick(w)
	check_eq(e.boss.answers, 1, "dopo la seconda volta sì")


func test_le_note_cadono_nell_ordine_giusto() -> void:
	for how in [[1, "carillon"], [2, "carillon2"]]:
		var r := _fight(how[0])
		var w: World = r[0]
		var e: Enemy = r[1]
		var order: Array = e.boss.tune.duplicate()
		if how[0] == 2:
			order.reverse()
		_start(w, e, how[1])
		var got := []
		while e.boss.attack == how[1]:
			tick(w)
			for ev in w.events:
				if ev.type == "hazardHit" and ev.kind == "tine":
					got.append(Carillonista.plate_at(w, ev.x, ev.y))
		check_eq(got, order, how[1])
		check(w.hazards.is_empty(), "finito l'attacco sono già cadute tutte")


func test_saltelli() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	for walk in [0.0, 1.0]:
		_put(w, 100, 200)
		_start(w, e, "saltelli")
		var hits := 0
		while e.boss.attack == "saltelli":
			if tick(w, walk, 0, false) > 0:
				hits += 1
			if walk == 0:
				_put(w, 100, 200)
		check_eq(hits, 3 if walk == 0 else 0, "fermo tre colpi, camminando nessuno")
		check_eq(e.boss.outcome, "scarico", "alla fine è scarico")
		check(e.boss.spent > 50, "e resta fermo")
		check(e.x >= w.ax0 + 13.9 and e.x <= w.ax1 - 13.9, "dentro la stanza")


func test_la_fermata_sospende_il_motivo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "motivo")
	while e.boss.rep < 2:
		tick(w)
	for i in 5:
		tick(w)
	var at: int = e.boss.at
	var left: Array = w.hazards.map(func(h): return h.warn - h.t)
	var ring: Array = e.boss.rung.map(func(q): return q.t)
	w.freeze = 80
	for i in 80:
		tick(w)
	check_eq(e.boss.at, at, "fermo")
	check_eq(w.hazards.map(func(h): return h.warn - h.t), left, "le lastre accese aspettano")
	check_eq(e.boss.rung.map(func(q): return q.t), ring, "e quelle azzurre pure")
	var got := []
	while e.boss.attack == "motivo":
		tick(w)
		e.boss.answers = 0
		for ev in w.events:
			if ev.type == "hazardHit":
				got.append(Carillonista.plate_at(w, ev.x, ev.y))
	check_eq(got, e.boss.tune.slice(2), "poi riprende da dov'era")


func test_cammina_a_battito_e_resta_dentro() -> void:
	for phase in [1, 2]:
		var r := _fight(phase)
		var w: World = r[0]
		var e: Enemy = r[1]
		_put(w, 40, 230)
		var from := Vector2(e.x, e.y)
		for i in 600:
			tick(w)
			if e.x < w.ax0 + 13.9 or e.y < w.ay0 + 13.9 or e.x > w.ax1 - 13.9 or e.y > w.ay1 - 13.9:
				check(false, "fuori")
				return
		var gap := Vector2(e.x, e.y).distance_to(Vector2(40, 230))
		check(gap < from.distance_to(Vector2(40, 230)) and gap > 20, "si avvicina, non ti viene addosso (%.0f)" % gap)


func test_dopo_cambio_e_morte_non_resta_niente() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "motivo")
	while e.boss.rep < 2:
		tick(w)
	e.hp = e.max_hp * 0.44
	tick(w)
	check_eq(e.boss.phase, 2, "cambio")
	check(w.hazards.all(func(h): return h.hit) and e.boss.rung.is_empty(), "nessuna lastra viva")
	while e.boss.transition > 0:
		tick(w)
	_start(w, e, "granchio")
	while e.boss.rep < 2:
		tick(w)
	Combat.hit_enemy(w, e, {"amount": 1e9, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
	var hurt := 0.0
	for i in 60:
		hurt += tick(w, 0, 0, false)
	check_eq(hurt, 0.0, "da morto non ferisce")
	check(w.hazards.is_empty() and e.boss.rung.is_empty(), "e non suona")
