extends SimCase
## Il Ventilabro (docs/plan/boss-redesign.md §11): vento, ombra del vento, valvole, restituzione, strappi, apnea.

const ID := "ventilabro"


func _fight(phase := 1) -> Array:
	var w := World.new("RESPIRO", {"mode": "sandbox", "biome": 1})
	w._apply_layout("boss_ventilabro", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 240, 74)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	w.player.x = 240
	w.player.y = 210
	for i in range(1, phase):
		e.hp = e.max_hp * (float(def.phases[i].at) - 0.01)
		tick(w)
		e.boss.transition = 0
	return [w, e]


func check_near(a: float, b: float, eps: float, msg: String) -> void:
	check(absf(a - b) <= eps, "%s (%.4f invece di %.4f)" % [msg, a, b])


func tick(w: World) -> void:
	w.player.invuln = 999
	w.player.hp = w.player.max_hp
	w.step(InputFrame.new())


func _open_tick(w: World) -> float:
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


func test_sta_al_suo_posto() -> void:
	var r := _fight()
	for i in 200:
		tick(r[0])
	check(absf(r[1].x - 240) < 0.5 and absf(r[1].y - 74) < 0.5, "fermo sulla bocca (%.1f, %.1f)" % [r[1].x, r[1].y])


func test_inspira_ed_espira() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "inspira")
	for i in 60:
		tick(w)
	check(w.player.y < 150, "tira verso la bocca (%.0f)" % w.player.y)
	w.player.y = 130
	e.boss.wind = 0.0
	_start(w, e, "espira")
	for i in 58:
		tick(w)
	check_near(w.player.y, 130, 0.01, "nella carica non spinge")
	for i in 40:
		tick(w)
	check(w.player.y > 180, "spinge via (%.0f)" % w.player.y)


func test_ombra_del_vento_e_scatto() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	# Dietro la canna di sinistra, in linea con la bocca.
	var dx: float = 112.0 - 240
	var dy: float = 136.0 - 74
	var m := sqrt(dx * dx + dy * dy)
	w.player.x = 112 + dx / m * 24
	w.player.y = 136 + dy / m * 24
	var at := [w.player.x, w.player.y]
	check(Ventilabro.shaded(w, e, at[0], at[1]), "è in ombra")
	_start(w, e, "espira")
	for i in 120:
		tick(w)
	check(MathX.hypot(w.player.x - at[0], w.player.y - at[1]) < 0.5, "il vento non passa la canna")
	e.boss.wind = -200.0
	w.player.x = 240
	w.player.y = 210
	w.player.state = "dash"
	Ventilabro._blow_on(w, e, e.boss)
	check_near(w.player.y, 210, 0.001, "lo scatto ignora il vento")


## Le valvole restano a terra, l'inspirazione le inghiotte e l'espirazione le rende dal lato opposto.
func test_valvole_dal_lato_opposto() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	w.player.x = 440
	w.player.y = 240
	_start(w, e, "grandine")
	while e.boss.attack == "grandine":
		tick(w)
	check(e.boss.valves.size() >= 9, "restano a terra (%d)" % e.boss.valves.size())
	e.boss.valves = [{"x": 160.0, "y": 150.0, "t0": 0, "at": 0, "v": 0.0}]
	_start(w, e, "inspira")
	for i in 100:
		tick(w)
	check_eq(e.boss.eaten.size(), 1, "inghiottita")
	_start(w, e, "espira")
	var out: Projectile = null
	for i in 90:
		tick(w)
		for pr in w.projectiles:
			if pr.look == "valvola" and out == null:
				out = pr
	check(out != null and out.vx > 0, "entrata da sinistra, esce a destra")


func test_note_restituite() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "ance")
	while e.boss.attack == "ance":
		tick(w)
	for i in 40:
		tick(w)
	var before: int = w.projectiles.filter(func(q): return q.look == "soffio" and not q.dead).size()
	check(before > 10, "note in volo (%d)" % before)
	_start(w, e, "restituisce")
	var top := 0
	var seen := {}
	var late := true
	for i in 260:
		tick(w)
		var pipes := {}
		for q in e.boss.returns:
			if not q.friendly:
				pipes[q.pipe] = q
				late = late and int(q.at) - int(q.t0) == 60
		top = maxi(top, pipes.size())
		var left := pipes.keys().filter(func(k): return k < 4).size()
		check(left <= 3 and pipes.size() - left <= 3, "mai quattro dallo stesso lato")
		for pr in w.projectiles:
			if pr.look == "colonna":
				seen[roundi(pr.x)] = true
				check(absf(pr.vx) < 0.01 and pr.vy > 0, "colonna dritta in giù")
	check(top >= 2 and top <= 6, "da 2 a 6 colonne (%d)" % top)
	check(late, "due battiti dopo")
	check(seen.size() >= 2, "escono dalle canne in parete")


## Una canna accordata mentre inspira gli toglie 3% entrando e 3% tornando.
func test_canna_accordata_due_volte() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	w.player.x = 440
	w.player.y = 240
	_start(w, e, "inspira")
	tick(w)
	for o in w.organs:
		o.tuned = o.x < 240
	var hp0 := e.hp
	var back := false
	for i in 300:
		tick(w)
		e.boss.next = 99
		for q in e.boss.returns:
			if q.friendly:
				back = true
				check(q.x > 240, "tornano dal lato opposto")
	check(back, "le note tornano")
	check_near((hp0 - e.hp) / e.max_hp, 0.06, 0.011, "sei volte l'1%")


func test_strappi_a_turno() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	check_eq(w.organs.size(), 0, "le due canne si sono spezzate")
	check(not w.obstacles.any(func(o): return o.x == 112.0 or o.x == 368.0), "e non fanno più da ostacolo")
	e.boss.rips_at = w.tick + 1
	for i in 700:
		tick(w)
		e.boss.next = 99
		var hot := {}
		for h in w.hazards:
			if h.kind == "rip" and h.t >= h.warn:
				hot[h.y] = true
		check(not (hot.has(112.0) and hot.has(162.0)) and not (hot.has(162.0) and hot.has(212.0)), "mai due corridoi attaccati chiusi insieme")


func test_apnea() -> void:
	for n in 12:
		var r := _fight(3)
		var w: World = r[0]
		var e: Enemy = r[1]
		w.player.x = 30.0 + n * 38
		w.player.y = 230.0 - n * 9
		e.boss.shelter_last = n % 3
		_start(w, e, "apnea")
		tick(w)
		var s: Dictionary = e.boss.shelter
		check(int(e.boss.shelter_last) != n % 3, "mai lo stesso due volte")
		check(MathX.hypot(s.x - w.player.x, s.y - w.player.y) < 98.0 / 60 * 168, "raggiungibile a piedi")
		for i in 170:
			tick(w)
		check_eq(w.hazards.filter(func(h): return h.kind == "rip").size(), 0, "quiete totale")
		var dx: float = s.x - e.x
		var dy: float = s.y - e.y
		var m := MathX.hypot(dx, dy)
		var safe := n % 2 == 0
		w.player.x = s.x + dx / m * 26 if safe else (60.0 if s.x > 200 else 420.0)
		w.player.y = s.y + dy / m * 26 if safe else 200.0
		var hurt := 0.0
		for i in 60:
			hurt += _open_tick(w)
		check(hurt == 0.0 if safe else hurt >= 26.0, "%s: %.0f danni" % ["al riparo" if safe else "allo scoperto", hurt])
		for i in 200:
			tick(w)
			e.boss.next = 99
		check(e.boss.shelter.is_empty() and not w.obstacles.any(func(o): return o.has("shelter")), "il riparo va in polvere")


func test_dopo_la_morte_niente_vento() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "corto")
	for i in 35:
		tick(w)
	Combat._kill_enemy(w, e, -1, 0)
	tick(w)
	w.player.x = 240
	w.player.y = 160
	for i in 60:
		tick(w)
	check_near(w.player.y, 160, 0.01, "l'aria è ferma")
