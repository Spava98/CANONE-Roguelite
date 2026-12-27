extends SimCase
## Il Rilegatore (docs/plan/boss-redesign.md §15): filo a terra innocuo, angoli in ordine, nodi, Voci cucite, spicchi.

const ID := "rilegatore"


func _fight(phase := 1, voices := 0) -> Array:
	var w := World.new("FILO", {"mode": "sandbox", "biome": 2, "voices": voices})
	w._apply_layout("boss_rilegatore", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 240, 110)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	_put(w, 240, 236)
	if phase == 2:
		e.hp = e.max_hp * 0.39
		tick(w)
		while e.boss.transition > 0:
			tick(w)
	for i in 80:
		e.boss.next = 60
		tick(w)
	return [w, e]


func tick(w: World) -> void:
	w.player.invuln = 999
	w.player.hp = w.player.max_hp
	w.step(InputFrame.new())


func _open_tick(w: World) -> float:
	w.player.invuln = 0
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


## Prepara uno Strappo su punti scelti, con lui sull'ultimo.
func _sewn(w: World, e: Enemy, pts: Array) -> void:
	e.x = pts[-1][0]
	e.y = pts[-1][1]
	_start(w, e, "strappo")
	e.boss.stitches = pts.duplicate(true)


func test_ogni_carica_lascia_un_tratto() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "punto")
	var from := [e.x, e.y]
	while e.boss.attack == "punto":
		tick(w)
	check_eq(e.boss.stitches.size(), 3, "due tratti, tre punti")
	check(MathX.hypot(e.boss.stitches[0][0] - from[0], e.boss.stitches[0][1] - from[1]) < 0.01, "parte da dove stava")
	for i in 2:
		var a: Array = e.boss.stitches[i]
		var b: Array = e.boss.stitches[i + 1]
		check(MathX.hypot(b[0] - a[0], b[1] - a[1]) <= 140.5, "lungo al massimo 140")
	check(MathX.hypot(e.boss.stitches[2][0] - e.x, e.boss.stitches[2][1] - e.y) < 0.5, "l'ultimo punto è lui")
	# Finché ha filo a terra non cammina, e il secondo Punto continua la stessa cucitura.
	var at := [e.x, e.y]
	for i in 30:
		e.boss.next = 60
		tick(w)
	check(MathX.hypot(e.x - at[0], e.y - at[1]) < 0.01, "fermo mentre cuce")
	_start(w, e, "punto")
	while e.boss.attack == "punto":
		tick(w)
	check_eq(e.boss.stitches.size(), 5, "quattro tratti in tutto")


func test_il_filo_a_terra_non_ferisce() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.stitches = [[120.0, 120.0], [240.0, 220.0], [360.0, 120.0]]
	e.x = 360
	e.y = 120
	for i in 60:
		e.boss.next = 60
		_put(w, 130 + i * 1.8, 128 + i * 1.5)
		check_eq(_open_tick(w), 0.0, "si passa sopra")


func test_la_pressa_ferma_la_carica() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	e.x = 180
	e.y = 84
	_put(w, 40, 84)
	_start(w, e, "punto")
	while e.boss.stitches.size() < 2:
		tick(w)
	check(absf(e.boss.stitches[1][0] - 115) < 1.5, "si ferma contro la pressa (%.1f)" % e.boss.stitches[1][0])


func test_gli_angoli_si_chiudono_in_ordine() -> void:
	var pts := [[120.0, 200.0], [120.0, 100.0], [240.0, 100.0], [360.0, 100.0], [360.0, 200.0]]
	var tri := [[[120.0, 200.0], [120.0, 100.0], [240.0, 100.0]], [[120.0, 200.0], [240.0, 100.0], [360.0, 100.0]], [[120.0, 200.0], [360.0, 100.0], [360.0, 200.0]]]
	var A: Dictionary = GameData.BOSSES[ID].attacks.strappo
	for k in 3:
		var r := _fight()
		var w: World = r[0]
		var e: Enemy = r[1]
		_sewn(w, e, pts)
		check_eq(str(Rilegatore.corners(e.boss)[k]), str(tri[k]), "angolo %d" % k)
		var x: float = (tri[k][0][0] + tri[k][1][0] + tri[k][2][0]) / 3
		var y: float = (tri[k][0][1] + tri[k][1][1] + tri[k][2][1]) / 3
		var when := []
		while e.boss.attack == "strappo":
			_put(w, x, y)
			var at: int = e.boss.at + 1
			if _open_tick(w) > 0:
				when.append(at)
		check(not when.is_empty() and when[0] == int(A.windup) + k * int(A.every), "l'angolo %d scatta al suo battito (%s)" % [k, str(when)])
		check(when.all(func(q): return q < int(A.windup) + k * int(A.every) + Rilegatore.BITE), "e mai fuori dal suo battito")


func test_fuori_dagli_angoli_nessun_danno() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_sewn(w, e, [[120.0, 200.0], [240.0, 100.0], [360.0, 200.0]])
	while e.boss.attack == "strappo":
		_put(w, 150, 120)
		check_eq(_open_tick(w), 0.0, "fuori è sicuro")


func test_i_nodi_allungano_la_finestra() -> void:
	for n in [0, 1, 3, 6]:
		var r := _fight()
		var w: World = r[0]
		var e: Enemy = r[1]
		_sewn(w, e, [[120.0, 200.0], [240.0, 100.0], [360.0, 200.0]])
		for i in n:
			e.boss.knots.append([240.0, 150.0])
		while e.boss.attack == "strappo":
			tick(w)
		check(absi(e.boss.spent - mini(110, 50 + 20 * n)) <= 1, "%d nodi: %d tick" % [n, e.boss.spent])
		check_eq(e.boss.wraps, n, "giri di filo addosso")
		check(e.boss.stitches.is_empty() and e.boss.knots.is_empty(), "il pavimento è libero")


func test_ripassare_sul_filo_fa_un_nodo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	# Un tratto orizzontale a y 150, poi lui sotto e tu sopra: la carica lo attraversa.
	_start(w, e, "punto")
	e.boss.stitches = [[180.0, 150.0], [300.0, 150.0], [240.0, 210.0]]
	e.x = 240
	e.y = 210
	_put(w, 240, 40)
	while e.boss.stitches.size() < 4:
		tick(w)
	check_eq(e.boss.knots.size(), 1, "un nodo")
	check(MathX.hypot(e.boss.knots[0][0] - 240, e.boss.knots[0][1] - 150) < 2, "dove si incrociano")


func test_se_ti_prende_cuce_le_voci_una_volta() -> void:
	var r := _fight(1, 3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_sewn(w, e, [[120.0, 200.0], [240.0, 60.0], [360.0, 200.0], [240.0, 220.0]])
	var marks := {}
	while e.boss.attack == "strappo":
		_put(w, 240, 190)
		_open_tick(w)
		if w.sewn_until > w.tick:
			marks[w.sewn_until] = 1
	check_eq(marks.size(), 1, "una volta per Strappo")
	check(w.sewn_until - w.tick <= 120, "due secondi al massimo")
	tick(w)
	check(w.voices.filter(func(v): return v.active).all(func(v): return v.muted), "tacciono tutte")
	while w.tick < w.sewn_until:
		e.boss.next = 60
		tick(w)
	tick(w)
	check(w.voices.all(func(v): return not v.muted), "poi tornano")


func test_le_voci_tornano_al_cambio_e_alla_morte() -> void:
	for dead in [false, true]:
		var r := _fight(1, 2)
		var w: World = r[0]
		var e: Enemy = r[1]
		w.sewn_until = w.tick + 100
		if dead:
			Combat.hit_enemy(w, e, {"amount": 999999.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "weapon", "depth": 0})
		else:
			e.hp = e.max_hp * 0.39
		tick(w)
		tick(w)
		check(w.tick >= w.sewn_until, "scucite (%s)" % ("morte" if dead else "cambio"))


func test_cucito_stretto_lascia_meta_della_stanza() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	var b: BossState = e.boss
	e.x = 60
	e.y = 220
	_start(w, e, "cucito")
	while b.spokes.is_empty():
		_put(w, 100, 60)
		tick(w)
	check(e.x >= 178 and e.x <= 302 and e.y >= 114 and e.y <= 178, "è tornato verso il centro (%.0f, %.0f)" % [e.x, e.y])
	check_eq(b.spokes.size(), 6, "sei spicchi")
	check_eq(Rilegatore.wedge(e, b, 100, 60) % 2, b.side, "il primo giro prende il tuo spicchio")
	var A: Dictionary = GameData.BOSSES[ID].attacks.cucito
	var base := int(A.windup) + int(A.sew) + int(A.warn)
	# A ogni tirata, da un reticolo di punti: ferisce solo gli spicchi di turno, e quello accanto è libero.
	for i in 3:
		while b.at < base + i * int(A.every) - 1:
			tick(w)
		# Prima gli spicchi liberi, per ultimo uno di turno (il colpo ferma il tempo per qualche tick).
		var order := range(6).filter(func(q): return (q + 1) % 2 != (b.side + i) % 2)
		order.append((b.side + i + 1) % 2)
		for q in order:
			var a: float = b.spokes[q] + 0.2
			var on: bool = q == order[-1]
			_put(w, e.x + cos(a) * 60, e.y + sin(a) * 60)
			check_eq(_open_tick(w) > 0, on, "tirata %d, spicchio %d" % [i, q])
	while b.attack == "cucito":
		tick(w)
	check(absi(b.spent - 90) <= 1, "finestra di 90")


func test_dallo_spicchio_si_esce() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	for corner in [[180, 116], [300, 116], [180, 176], [300, 176]]:
		e.x = corner[0]
		e.y = corner[1]
		e.boss.spokes = []
		for q in GameData.BOSSES[ID].thread.eyelets:
			e.boss.spokes.append(atan2(float(q[1]) - e.y, float(q[0]) - e.x))
		e.boss.spokes.sort()
		var worst := 0.0
		for y in range(28, 250, 8):
			for x in range(22, 460, 8):
				# Distanza dal bordo dello spicchio: da lì in poi è già l'altro.
				worst = maxf(worst, Rilegatore._off_spoke(e, e.boss, x, y))
		# 60 tick di passo sono 98 px, uno scatto altri 40: basta anche negli angoli, senza muoversi mentre l'ago cuce.
		check(worst < 138.0, "passo più uno scatto (%.0f px)" % worst)


func test_ditale_mai_troppi_tarli() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	for i in 4:
		_start(w, e, "chiamata2")
		while e.boss.attack != "":
			tick(w)
		for k in 40:
			e.boss.next = 60
			tick(w)
		check(w.enemies.filter(func(o): return o.parent_id == e.id and not o.dead).size() <= 4, "al massimo quattro")


func test_dopo_la_morte_nessun_filo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_sewn(w, e, [[120.0, 200.0], [240.0, 60.0], [360.0, 200.0]])
	for i in 30:
		tick(w)
	Combat.hit_enemy(w, e, {"amount": 999999.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "weapon", "depth": 0})
	check(e.boss.stitches.is_empty(), "il filo sparisce dal pavimento")
	for i in 60:
		_put(w, 240, 150)
		check_eq(_open_tick(w), 0.0, "nessun danno")


func test_ciclo() -> void:
	for ph in [1, 2]:
		var r := _fight(ph)
		var w: World = r[0]
		var e: Enemy = r[1]
		var seen := []
		var knots := 0
		e.boss.next = 1
		for i in 3000:
			_put(w, 240 + cos(i * 0.02) * 150, 140 + sin(i * 0.027) * 90)
			var was: String = e.boss.attack
			tick(w)
			knots = maxi(knots, e.boss.knots.size())
			if e.boss.attack != "" and e.boss.attack != was:
				seen.append(e.boss.attack)
			if seen.size() >= 5:
				break
		var cycle: Array = GameData.BOSSES[ID].phases[ph - 1].cycle
		check_eq(seen.slice(0, 5), cycle + [cycle[0]], "ciclo della fase %d" % ph)
		check_eq(w.projectiles.filter(func(q): return not q.friendly).size(), 0, "nessun proiettile")


func test_scontro_intero_col_bot() -> void:
	var w := World.new("FILO2", {"biome": 2, "voices": 1})
	var n := w.debug_boss_room()
	n.boss = ID
	n.template = GameData.BOSSES[ID].room
	w.enter_node(n)
	w.boss.max_hp = 4000
	w.boss.hp = 4000
	var bot := Bot.new()
	var phases := {}
	for i in 12000:
		if w.boss == null or w.boss.dead:
			break
		phases[w.boss.boss.phase] = true
		w.player.hp = w.player.max_hp
		w.step(bot.input(w))
		w.events.clear()
	check_eq(phases.keys(), [1, 2], "due fasi")
	check(w.boss == null or w.boss.dead, "cade")
