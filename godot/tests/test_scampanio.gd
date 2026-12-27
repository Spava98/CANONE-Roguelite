extends SimCase
## Lo Scampanio (docs/plan/boss-redesign.md §23): un ordine da imparare che cambia di una coppia alla volta, le corde da tirare,
## le due campane cadute e la piazza che si svuota.

const ID := "scampanio"


func _fight(phase := 1, seed_text := "SCAMPANIO") -> Array:
	var w := World.new(seed_text, {"mode": "sandbox", "biome": 3, "voices": 0, "weapon": "diapason"})
	w._apply_layout("boss_scampanio", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 240, 90)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	_put(w, 40, 60)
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
	tick(w)


func _seen(w: World, type: String) -> bool:
	return w.events.any(func(ev): return ev.type == type)


func _run(w: World, e: Enemy, id: String, each := Callable()) -> int:
	var n := 0
	while e.boss.attack == id and n < 3000:
		if each.is_valid():
			each.call()
		tick(w)
		n += 1
	return n


## A distesa: ogni campana suona una volta per fila, e da una fila all'altra si scambia una sola coppia vicina.
func test_una_coppia_alla_volta() -> void:
	for k in 6:
		var r := _fight(1, "GIRO%d" % k)
		var w: World = r[0]
		var e: Enemy = r[1]
		var was := []
		for turn in 3:
			_start(w, e, "giro")
			check_eq(e.boss.bell_rows.size(), 3, "tre file")
			check_eq(e.boss.bell_hits.size(), 15, "quindici rintocchi")
			for q in e.boss.bell_rows:
				var sorted: Array = q.row.duplicate()
				sorted.sort()
				check_eq(sorted, [0, 1, 2, 3, 4], "tutte e cinque")
				if not was.is_empty():
					var diff := []
					for i in 5:
						if was[i] != q.row[i]:
							diff.append(i)
					check(diff.size() == 2 and diff[1] == diff[0] + 1 and diff[0] == q.swap, "una coppia vicina (%s)" % str(diff))
				was = q.row
			e.boss.attack = ""


func test_mai_piu_di_due_corsie() -> void:
	for q in [[1, "giro", 1], [2, "giro2", 2], [3, "rumore", 2]]:
		var r := _fight(q[0])
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, q[1])
		var most := [0]
		var near := [0]
		_run(w, e, q[1], func():
			var on: Array = Scampanio.lit(e.boss).keys()
			# Nel tick del rintocco la corsia che finisce e quella che comincia si toccano.
			on = on.filter(func(l): return Scampanio.lit(e.boss)[l] > 0)
			most[0] = maxi(most[0], on.size())
			if q[1] == "rumore" and on.size() == 2 and absi(on[0] - on[1]) < 2:
				near[0] += 1)
		check_eq(most[0], q[2], "%s: corsie accese insieme" % q[1])
		check_eq(near[0], 0, "mai due vicine")


func test_la_corsia_ferisce_solo_chi_ci_sta() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "giro")
	var hurt := 0
	var rings := 0
	while e.boss.attack == "giro":
		_put(w, Scampanio.rope(w, 2).x, 60)
		var got := tick(w, 0, 0, false)
		for ev in w.events:
			if ev.type == "laneRing":
				rings += 1
				check_eq(got > 0, ev.lane == 2, "ferisce solo la sua corsia")
				hurt += 1 if got > 0 else 0
	check_eq(rings, 15, "tutti i rintocchi")
	check_eq(hurt, 3, "la tua, una volta per fila")


## Tre corde diverse e perde il giro; la corda tirata non ferisce.
func test_tre_corde() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "giro")
	var pulls := 0
	while e.boss.attack == "giro":
		var next := -1
		for s in e.boss.bell_hits:
			if not s.done and not s.lane in e.boss.pulls:
				next = s.lane
				break
		var q := Scampanio.rope(w, next)
		_put(w, q.x + 6, q.y - 5)
		var got := tick(w, 0, 0, false)
		if _seen(w, "ropePull"):
			pulls += 1
			check_eq(got, 0.0, "la corda tirata non ferisce")
			if pulls == 2:
				check_eq(e.boss.attack, "giro", "due non bastano")
	check_eq(pulls, 3, "tre corde")
	check_eq(e.boss.outcome, "fuori_giro", "finestra")
	check(e.boss.spent >= 108, "fermo (%d)" % e.boss.spent)
	check(e.boss.bell_hits.is_empty(), "niente più corsie")


func test_una_corda_vale_una_volta() -> void:
	for q in [[1, "giro"], [2, "giro2"], [3, "rumore"]]:
		for lane in 5:
			var r := _fight(q[0])
			var w: World = r[0]
			var e: Enemy = r[1]
			_start(w, e, q[1])
			var n := [0]
			_run(w, e, q[1], func():
				_put(w, Scampanio.rope(w, lane).x, Scampanio.ROPE_Y)
				n[0] += w.events.filter(func(ev): return ev.type == "ropePull").size())
			check(n[0] <= 1, "%s, corda %d: una sola volta (%d)" % [q[1], lane, n[0]])
			check(e.boss.outcome != "fuori_giro", "restare fermi non basta")


## Bisogna esserci già: chi arriva sotto la corda all'ultimo viene colpito.
func test_la_corda_vuole_tempo() -> void:
	for early in [6, 14]:
		var r := _fight()
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, "giro")
		var s: Dictionary = e.boss.bell_hits[0]
		var q := Scampanio.rope(w, s.lane)
		while not s.done:
			_put(w, q.x, q.y if int(s.at) - e.boss.at <= early else 60.0)
			tick(w)
		check_eq(s.mine, early > 10, "%d tick prima" % early)


## Le Voci ripetono i tuoi gesti, ma le corde le tiri solo tu.
func test_le_voci_non_tirano() -> void:
	var w := World.new("SCAMPANIO", {"mode": "sandbox", "biome": 3, "voices": 5, "weapon": "diapason"})
	w._apply_layout("boss_scampanio", false, true)
	var e := EnemySys.create(w, GameData.BOSSES[ID].enemy, 240, 90)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	_start(w, e, "giro")
	_put(w, 105, 60)
	for v in w.voices:
		if "x" in v:
			v.x = Scampanio.rope(w, 0).x
			v.y = Scampanio.ROPE_Y
	_run(w, e, "giro", func(): _put(w, 105, 60))
	check(e.boss.outcome != "fuori_giro", "nessuna finestra")
	check_eq(e.boss.answers, 0, "nessuna corda")


func test_giro_doppio_e_un_canone() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "giro2")
	var a: Array = e.boss.bell_hits.filter(func(s): return s.voice == 0).map(func(s): return [s.at + 120, s.lane])
	var c: Array = e.boss.bell_hits.filter(func(s): return s.voice == 1).map(func(s): return [s.at, s.lane])
	check_eq(a, c, "la stessa fila, due rintocchi dopo")


func test_ondate_dalle_campane_cadute() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "ondate")
	var from := []
	_run(w, e, "ondate", func():
		for ev in w.events:
			if ev.type == "fallenRing":
				from.append(ev.i))
	check_eq(from, [0, 1, 0, 1], "una di qua e una di là")
	check(w.tolls.size() > 0 and w.tolls.all(func(q): return q.max > 280), "arrivano ai muri")


func test_barcollo() -> void:
	for side in [0.0, 40.0]:
		var r := _fight(2)
		var w: World = r[0]
		var e: Enemy = r[1]
		e.x = 240
		e.y = 120
		_put(w, 240, 190)
		_start(w, e, "barcollo")
		var got := [0]
		while e.boss.attack == "barcollo" and e.boss.at < 80:
			if e.boss.at > 20:
				_put(w, 240 + side, 190)
			if tick(w, 0, 0, false) > 0:
				got[0] += 1
		check_eq(got[0], 1 if side == 0 else 0, "di lato non prende (%d)" % side)
		_run(w, e, "barcollo")
		check_eq(e.boss.outcome, "a_terra", "finestra")
		check(e.boss.spent >= 78, "ci mette a rialzarsi")
		check(e.x > w.ax0 + 13 and e.x < w.ax1 - 13 and e.y > w.ay0 + 13 and e.y < w.ay1 - 13, "resta in piazza")


func test_richiamo() -> void:
	for pulled in [false, true]:
		for beaten in [false, true]:
			var r := _fight(3)
			var w: World = r[0]
			var e: Enemy = r[1]
			if beaten:
				w.bosses_killed.append("fanfara")
			e.boss.answers = 3 if pulled else 0
			_start(w, e, "richiamo")
			var hurt := 0.0
			var march := false
			for i in 58:
				hurt += tick(w, 0, 0, false)
				march = march or _seen(w, "farMarch")
			for i in 4:
				hurt += tick(w, 0, 0, false)
				march = march or _seen(w, "farMarch")
			check_eq(e.boss.outcome, "in_ascolto", "ascolta")
			check(absi(e.boss.spent - (170 if pulled else 110)) < 5, "finestra (%d)" % e.boss.spent)
			check_eq(march, beaten, "la marcia solo se l'hai battuta")
			check_eq(hurt, 0.0, "non ferisce")


func test_rumore_chiama_il_richiamo() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "rumore")
	check(e.boss.bell_rows.is_empty(), "nessun ordine")
	while e.boss.attack == "rumore":
		for s in e.boss.bell_hits:
			if not s.done and not s.lane in e.boss.pulls:
				_put(w, Scampanio.rope(w, s.lane).x, Scampanio.ROPE_Y)
				break
		tick(w)
	tick(w)
	check_eq(e.boss.attack, "richiamo", "gli pare una risposta")
	_run(w, e, "richiamo")
	check(e.boss.spent > 160, "ascolta di più (%d)" % e.boss.spent)


func test_i_due_cambi() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	var def: Dictionary = GameData.BOSSES[ID]
	_start(w, e, "campanelle")
	for i in 80:
		tick(w)
	check(w.enemies.size() + w.spawns.size() > 1, "evocati")
	_start(w, e, "giro")
	e.hp = e.max_hp * 0.64
	var falls := 0
	tick(w)
	check_eq(e.boss.transition > 150, true, "cambio")
	check(e.boss.bell_hits.is_empty(), "corsie spente")
	while e.boss.transition > 0:
		tick(w)
		falls += w.events.filter(func(ev): return ev.type == "bellFalls").size()
	check_eq(falls, 2, "cadono le due più grandi")
	check_eq(w.enemies.filter(func(o): return not o.dead).size(), 1, "nessun evocato")
	check(w.pits.is_empty(), "le buche solo dopo")
	_put(w, 150, 100)
	tick(w)
	check(Vector2(w.player.x, w.player.y).distance_to(Vector2(150, 100)) > 16, "la campana a terra ti sposta")
	e.hp = e.max_hp * 0.29
	tick(w)
	while e.boss.transition > 0:
		tick(w)
	check_eq(w.pits.size(), 2, "due buche")
	for i in 5:
		check(w.pits.all(func(p): return Vector2(p.x, p.y).distance_to(Scampanio.rope(w, i)) > p.r + Scampanio.ROPE_REACH + 10), "le corde sono libere")
	check(w.pits.all(func(p): return Vector2(p.x, p.y).distance_to(Vector2(240, 138)) > 60), "il passaggio è libero")
	_start(w, e, "rumore")
	e.hp = 1


func test_zoppica_e_non_cade() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	var stops := 0
	var way := 0.0
	for i in 1500:
		var was := Vector2(e.x, e.y)
		_put(w, 240 + 200 * cos(i * 0.01), 138 + 100 * sin(i * 0.013))
		tick(w)
		e.boss.next = 9999
		var d := was.distance_to(Vector2(e.x, e.y))
		way += d
		stops += 1 if d < 0.01 else 0
		check(w.pits.all(func(p): return Vector2(p.x, p.y).distance_to(Vector2(e.x, e.y)) > p.r), "non finisce nella buca")
		check(e.y < 186, "non sta sulle corde")
	check(way > 60, "si muove (%d)" % way)
	check(stops > 100, "un passo e una pausa (%d)" % stops)


func test_dopo_la_morte_non_resta_niente() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "rumore")
	Scampanio.farewell(w, e, e.boss)
	check(e.boss.bell_hits.is_empty() and e.boss.lean.is_empty(), "niente corsie")
	check(w.pits.all(func(p): return p.has("shutsAt")), "le buche si chiudono")


func test_nasce_in_alto_e_scende_al_suo_posto() -> void:
	var r := _fight(1)
	var w: World = r[0]
	var e: Enemy = r[1]
	e.x = 240
	e.y = 112
	for i in 200:
		_put(w, 240, 215)
		var was: float = e.y
		tick(w)
		e.boss.next = 9999
		check(e.y - was < 3.0, "senza scatti")
	check(e.y >= Scampanio.HIGH - 1, "arriva (%d)" % e.y)
