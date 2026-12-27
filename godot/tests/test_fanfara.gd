extends SimCase
## La Fanfara (docs/plan/boss-redesign.md §13): strada, corse, seconda fila, varchi, rinforzi, ascolto, cerchio.

const ID := "fanfara"


func _fight(phase := 1) -> Array:
	var w := World.new("PIAZZA", {"mode": "sandbox", "biome": 1})
	w._apply_layout("boss_fanfara", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 240, 84)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	w.player.x = 240
	w.player.y = 236
	for i in range(1, phase):
		e.hp = e.max_hp * (float(def.phases[i].at) - 0.01)
		tick(w)
		e.boss.transition = 0
	for i in 61:
		e.boss.next = 60
		tick(w)
	return [w, e]


func tick(w: World) -> void:
	w.player.invuln = 999
	w.player.hp = w.player.max_hp
	for o in w.organs:
		o.nextFire = 1 << 40
	w.step(InputFrame.new())


func _open_tick(w: World) -> float:
	for o in w.organs:
		o.nextFire = 1 << 40
	w.player.invuln = 0
	w.player.hp = w.player.max_hp
	w.step(InputFrame.new())
	return w.player.max_hp - w.player.hp


func _start(w: World, e: Enemy, id: String) -> void:
	e.boss.attack = ""
	e.boss.chain = id
	e.boss.next = 1
	e.boss.spent = 0
	tick(w)
	check_eq(e.boss.attack, id, "attacco in corso")
	tick(w)


func _off_road(e: Enemy) -> float:
	var def: Dictionary = e.boss.def()
	var q := Fanfara.road(def, Fanfara.nearest(def, e.x, e.y))
	return MathX.hypot(q[0] - e.x, q[1] - e.y)


func test_resta_sulla_strada() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	var s0: float = e.boss.road
	var bad := 0.0
	for i in 1500:
		e.boss.next = 60
		tick(w)
		bad = maxf(bad, _off_road(e))
	check(bad < 6.5, "fuori strada di %.1f" % bad)
	var v: float = (e.boss.road - s0) / 25.0
	check(absf(v - 48) < 3, "marcia a %.1f px/s" % v)


func test_la_corsa_ti_passa_addosso_e_rientra() -> void:
	for at: Array in [[240, 236], [120, 150], [430, 60], [60, 230]]:
		var r := _fight()
		var w: World = r[0]
		var e: Enemy = r[1]
		w.player.x = at[0]
		w.player.y = at[1]
		_start(w, e, "contromarcia")
		var q: Dictionary = e.boss.runs[0]
		check_eq(int(q.at) - int(q.t0), 44, "avviso")
		var lost := 0.0
		while e.boss.attack == "contromarcia":
			w.player.x = at[0]
			w.player.y = at[1]
			lost += _open_tick(w)
		check(lost > 0 and lost < 30, "chi resta fermo a %s è preso una volta (%.0f)" % [str(at), lost])
		check(e.x > 34 and e.x < 446 and e.y > 40 and e.y < 236, "resta nella stanza")
		for i in 130:
			e.boss.next = 60
			tick(w)
		check(_off_road(e) < 6.5, "rientra (%.1f)" % _off_road(e))


func test_di_lato_non_prende() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	w.player.x = 240
	w.player.y = 200
	_start(w, e, "contromarcia")
	var q: Dictionary = e.boss.runs[0]
	var lost := 0.0
	while e.boss.attack == "contromarcia":
		w.player.x = 240 - q.dy * 26
		w.player.y = 200 + q.dx * 26
		lost += _open_tick(w)
	check_eq(lost, 0.0, "a 26 px di lato")


func test_stordita_i_tempi_slittano() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "contromarcia")
	for i in 40:
		tick(w)
	w.tick += 80  # Ferma per 80 tick: né corsa né danni nel frattempo.
	var x := e.x
	var y := e.y
	var jump := 0.0
	var n := 0
	while e.boss.attack == "contromarcia" and n < 200:
		tick(w)
		jump = maxf(jump, MathX.hypot(e.x - x, e.y - y))
		x = e.x
		y = e.y
		n += 1
	check(n < 60 and jump <= 5.1, "riprende da dov'era (%d tick, salto %.1f)" % [n, jump])


func test_la_seconda_fila_ripete() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	var past := []
	var calls := []
	w.player.x = 200
	w.player.y = 180
	_start(w, e, "dacapo")
	for i in 200:
		past.append([e.x, e.y])
		var s := Fanfara.second(e.boss, e.boss.def())
		if past.size() > 60:
			# La traccia si scrive all'inizio del tick: due battiti esatti, uno più uno meno.
			var o: Array = past[past.size() - 61]
			var o2: Array = past[past.size() - 60]
			check(minf(MathX.hypot(o[0] - s[0], o[1] - s[1]), MathX.hypot(o2[0] - s[0], o2[1] - s[1])) < 0.01, "stesso posto due battiti dopo")
		if e.boss.attack == "":
			e.boss.next = 60
		w.events.clear()
		tick(w)
		for ev in w.events:
			if ev.type == "bandCall":
				calls.append([w.tick, roundi(ev.x), roundi(ev.y)])
	check_eq(calls.size(), 4, "due ventagli e la loro eco")
	if calls.size() == 4:
		check_eq(calls[2][0] - calls[0][0], 60, "due battiti dopo")
		check_eq([calls[2][1], calls[2][2]], [calls[0][1], calls[0][2]], "dallo stesso punto")


func test_la_seconda_fila_ferisce_e_non_si_colpisce() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	w.player.x = 200
	w.player.y = 180
	_start(w, e, "dacapo")
	while e.boss.runs.is_empty() or w.tick <= int(e.boss.runs[0].end):
		tick(w)
	var q: Dictionary = e.boss.runs[0]
	var lost := 0.0
	while w.tick < int(q.end) + 60:
		if e.boss.attack == "":
			e.boss.next = 60
		w.player.x = q.x0 + q.dx * 90
		w.player.y = q.y0 + q.dy * 90
		w.projectiles.clear()
		lost += _open_tick(w)
	check(lost > 0 and lost < 30, "l'eco della corsa, una volta (%.0f)" % lost)
	check_eq(w.enemies.filter(func(o): return not o.dead).size(), 1, "un bersaglio solo")


func test_incrocio_ad_angolo_retto() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	w.player.x = 200
	w.player.y = 150
	_start(w, e, "incrocio")
	var jump := 0.0
	while e.boss.runs.size() < 2:
		tick(w)
	var a: Dictionary = e.boss.runs[0]
	var b: Dictionary = e.boss.runs[1]
	check(absf(a.dx * b.dx + a.dy * b.dy) < 0.001, "angolo retto")
	check(absf((200 - b.x0) * b.dy - (150 - b.y0) * b.dx) < 1.0, "passa per dove sei")
	check_eq(int(b.at) - int(b.t0), 40, "avviso")
	while e.boss.attack == "incrocio":
		var x := e.x
		var y := e.y
		tick(w)
		jump = maxf(jump, MathX.hypot(e.x - x, e.y - y))
	check(jump <= 5.1, "nessun salto (%.1f)" % jump)
	check(e.boss.spent > 55, "poi si riordina")


func test_varco_vicino() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	for y: float in [30.0, 140.0, 245.0]:
		w.player.y = y
		var last := y
		for n in 20:
			_start(w, e, "passo2")
			w.player.y = y
			last = e.boss.walls[0].y
			check(absf(last - y) <= 90.01, "entro 90 da te")
			var seen := 1
			while e.boss.attack == "passo2":
				tick(w)
				if e.boss.walls.size() > seen:
					seen = e.boss.walls.size()
					check(absf(e.boss.walls[-1].y - last) <= 90.01, "entro 90 dal varco di prima")
					last = e.boss.walls[-1].y
			check_eq(seen, 3, "tre muri")
			e.boss.walls = []


func test_rinforzi_al_massimo_tre() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	for n in 4:
		_start(w, e, "chiamata")
		while e.boss.attack == "chiamata":
			tick(w)
		for i in 60:
			e.boss.next = 60
			tick(w)
	check_eq(Trombettiere.recruits(w, e).size(), 3, "tre")


func _call(w: World, e: Enemy) -> void:
	w.organs[0].tuned = true
	check(Fanfara.call_back(w, w.organs[0]), "la canna la chiama")
	for i in 150:
		if e.boss.attack == "" and e.boss.spent == 0:
			e.boss.next = 60
		tick(w)
		if e.boss.listen > 0 or e.boss.shots.is_empty():
			return


func test_ascolta_una_volta_per_ciclo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	var hp := e.hp
	_call(w, e)
	check(e.boss.listen >= 49 and e.boss.spent >= 49, "si ferma (%d)" % e.boss.spent)
	for i in 60:
		e.boss.next = 60
		tick(w)
	check(absf((hp - e.hp) / e.max_hp - 0.03) < 0.003, "3%% per canna (%.4f)" % ((hp - e.hp) / e.max_hp))
	_call(w, e)
	check_eq(e.boss.listen, 0, "nello stesso ciclo non si ferma più")
	e.boss.slot = 4
	_call(w, e)
	check(e.boss.listen > 0, "al ciclo dopo sì")


func test_il_cerchio_si_stringe() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	for want: Array in [[0.29, 63.0], [0.15, 50.0], [0.01, 37.0]]:
		e.hp = e.max_hp * want[0]
		for i in 200:
			e.boss.next = 60
			tick(w)
		var far := 0.0
		for i in 400:
			e.boss.next = 60
			tick(w)
			far = maxf(far, absf(e.x - 240))
		check(absf(far - want[1]) < 7, "raggio %.0f, atteso %.0f" % [far, want[1]])


func test_grancassa_e_ultimo_squillo() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "grancassa")
	check_eq(e.boss.seq_at % T.beat_ticks, 0, "sul battito")
	var waves := 0
	var top := 0
	while e.boss.attack == "grancassa":
		w.events.clear()
		tick(w)
		waves += w.events.filter(func(ev): return ev.type == "bassDrum" and ev.strong).size()
		top = maxi(top, w.projectiles.filter(func(q): return not q.friendly and not q.dead).size())
	check_eq(waves, 2, "due onde")
	check(top <= 40, "note insieme (%d)" % top)
	_start(w, e, "ultimo")
	var fired := 0
	while e.boss.attack == "ultimo":
		w.events.clear()
		tick(w)
		fired += w.events.filter(func(ev): return ev.type == "lastCall").size()
	check_eq(fired, 6, "sei strumenti")
	check(e.boss.spent > 60, "poi cerca la strada")


func test_dopo_la_morte_tace() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "ultimo")
	for i in 30:
		tick(w)
	w.projectiles.clear()
	e.hp = 0
	e.dead = true
	for i in 200:
		tick(w)
	check_eq(w.projectiles.filter(func(q): return not q.friendly).size(), 0, "nessuna nota")


## L'ultimo giro (disegno del cambio 2): da qualunque punto parta, i sei cadono uno alla volta, a tempo, prima che finisca il cambio.
func test_ultimo_giro_finisce_in_tempo() -> void:
	var def: Dictionary = GameData.BOSSES[ID]
	var room: int = int(def.phases[2].transition)
	var late := 0
	for s in range(0, int(Fanfara.length(def)), 8):
		for back in [0.0, 72.0]:
			var a := Fanfara.road(def, s)
			var q := Fanfara.road(def, s - back)
			for t0 in [0, 7]:
				var lap := FanfaraView.plan(def, t0, Vector2(a[0], a[1]), Vector2(q[0], q[1]))
				late = maxi(late, lap.end)
				var falls: Array = lap.men.map(func(m): return m.fall)
				falls.sort()
				for i in 6:
					check_eq((t0 + int(falls[i])) % 15, 0, "cade sul mezzo battito")
					check(i == 0 or falls[i] - falls[i - 1] >= 15, "uno alla volta")
				for m in lap.men:
					var spot: Array = def.march.fallen[m.i]
					var at := FanfaraView._walk(def, m, m.here)
					check(at.distance_to(Vector2(spot[0], spot[1]) + FanfaraView.CLOTH) < 1.0, "arriva al posto %d" % m.i)
	check(late + FanfaraView.TITLE < room, "ultima caduta %d, cambio %d" % [late, room])
