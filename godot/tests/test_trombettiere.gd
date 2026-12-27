extends SimCase
## Il Trombettiere (docs/plan/boss-redesign.md §10): ordini alle reclute, canne che rispondono, fiato spezzato, rimbalzi.

const ID := "trombettiere"


func _fight(phase := 1) -> Array:
	var w := World.new("SQUILLO", {"mode": "sandbox", "biome": 1})
	w._apply_layout("boss_trombettiere", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 240, 110)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	w.player.x = 240
	w.player.y = 210
	if phase > 1:
		e.hp = e.max_hp * (float(def.phases[phase - 1].at) - 0.01)
		tick(w)
		e.boss.transition = 0
	return [w, e]


func tick(w: World) -> void:
	w.player.invuln = 999
	w.player.hp = w.player.max_hp
	w.step(InputFrame.new())


## Un tick in cui l'eroe può essere colpito: ritorna il danno preso.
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


func _recruit(w: World, e: Enemy, x: float, y: float) -> Enemy:
	var r := EnemySys.create(w, GameData.ENEMIES.tromba, x, y)
	r.parent_id = e.id
	w.enemies.append(r)
	return r


## La corsa delle reclute: stessa direzione della sua, due battiti dopo, da dove si trovano.
func test_le_reclute_ripetono() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	w.player.x = 420
	w.player.y = 110
	var a := _recruit(w, e, 60, 200)
	var c := _recruit(w, e, 60, 50)
	_start(w, e, "partenza")
	var gone := -1
	var ran := -1
	var from := []
	for i in 140:
		tick(w)
		if gone < 0 and e.boss.orders.size() > 0:
			gone = w.tick
		if gone > 0 and ran < 0:
			if a.state == "act":
				ran = w.tick
				from = [a.x, a.y, c.x, c.y]
			elif w.tick > gone + 1:
				check(MathX.hypot(a.vx, a.vy) < 1 and a.state == "windup", "ferma e in linea durante il ritardo")
		if ran > 0 and w.tick == ran + 20:
			check(a.x - from[0] > 60 and absf(a.y - from[1]) < 6, "corre dritta come lui (%.0f, %.0f)" % [a.x, a.y])
			check(c.x - from[2] > 60 and absf(c.y - from[3]) < 6, "anche l'altra, in parallelo")
			break
	check_eq(ran - gone, 60, "due battiti dopo")


func test_la_seconda_corsa_e_muta() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "partenza2")
	var seen := {}
	while e.boss.attack == "partenza2":
		tick(w)
		for q in e.boss.orders:
			seen[q.at] = true
	check_eq(seen.size(), 2, "tre corse, due ordini")


func test_mai_piu_di_tre_reclute() -> void:
	for phase in [1, 2]:
		var r := _fight(phase)
		var w: World = r[0]
		var e: Enemy = r[1]
		var top := 0
		var skipped := false
		for i in 4000:
			e.hp = e.max_hp * (1.0 if phase == 1 else 0.4)
			tick(w)
			top = maxi(top, Trombettiere.recruits(w, e).size() + w.spawns.size())
			if e.boss.attack == "adunata" and e.boss.at == 1:
				check(top <= 3, "adunata con posto")
				skipped = true
		check_eq(top, 3, "al massimo tre, fase %d" % phase)
		check(skipped, "l'adunata c'è stata")


## Le canne tacciono, tranne quando soffia.
func test_canne_mute() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.next = 100000
	for i in 400:
		tick(w)
		check(w.organs.all(func(o): return o.salvo == 0), "mute fuori dalla nota")
	_start(w, e, "nota")
	var t0: int = w.tick
	check(EnvSys.organ_warn(w, w.organs[0]) >= 0 and w.organs[0].nextFire - t0 >= 50, "si caricano per due battiti")
	while w.organs[0].salvo == 0 and w.tick < t0 + 200:
		tick(w)
	check(w.organs.all(func(o): return o.salvo == 1), "sparano insieme")
	check_eq((w.tick - 0) % T.beat_ticks, 0, "sul battito")
	check(e.boss.beam != null and e.boss.beam.on, "mentre soffia")


func _tune(w: World) -> void:
	w.player.x = w.organs[0].x
	w.player.y = w.organs[0].y - 14
	w.player.state = "dash"
	EnvSys.update_organs(w)
	w.player.state = "idle"
	check(w.organs[0].tuned, "canna accordata")


func test_il_fiato_si_spezza() -> void:
	for id in ["nota", "spezzata"]:
		var r := _fight(1 if id == "nota" else 2)
		var w: World = r[0]
		var e: Enemy = r[1]
		e.x = 220
		e.y = 100
		_start(w, e, id)
		for i in 4:
			tick(w)
		_tune(w)
		w.player.x = 240
		w.player.y = 230
		var hp := e.hp
		var t0 := w.tick
		while e.boss.attack == id:
			tick(w)
		check_eq(e.boss.spent, 90, "finestra lunga, %s" % id)
		check(w.tick - t0 < (194 if id == "nota" else 118) - 5, "interrotto prima, %s" % id)
		check(e.boss.beam == null and e.boss.jets.is_empty(), "il getto si ferma")
		for i in 20:
			tick(w)
		check(absf((hp - e.hp) / e.max_hp - 0.06) < 0.003, "tre note da 2%%: %.4f" % ((hp - e.hp) / e.max_hp))


## Accordata fuori dal soffio, o mai accordata: finestra normale.
func test_senza_accordare_finestra_normale() -> void:
	for id in ["nota", "spezzata"]:
		var r := _fight(1 if id == "nota" else 2)
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, id)
		while e.boss.attack == id:
			tick(w)
		check_eq(e.boss.spent, 60, "finestra corta, %s" % id)


func test_riparo_dietro_la_canna() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	var o: Dictionary = w.organs[1]
	e.x = o.x - 100
	e.y = o.y
	var l: float = Trombettiere.ray(w, e.x, e.y, 0.0)[0]
	check(absf(l - (100 - Layout.ORGAN_RADIUS)) < 0.1, "il getto si ferma alla canna: %.1f" % l)
	check_eq(Trombettiere.path(w, e.x, e.y, 0.0, 2).size(), 2, "e non rimbalza")


## Il getto ferisce davvero dove si vede, e non dietro la canna.
func test_il_getto_ferisce() -> void:
	for behind in [false, true]:
		var r := _fight()
		var w: World = r[0]
		var e: Enemy = r[1]
		e.x = 200
		e.y = 180
		w.player.x = 400 if behind else 300
		w.player.y = 180
		_start(w, e, "nota")
		var hurt := 0.0
		while e.boss.attack == "nota":
			w.player.x = 400 if behind else 300
			w.player.y = 180
			for pr in w.projectiles:
				pr.dead = true
			hurt += _open_tick(w)
		check_eq(hurt > 0, not behind, "danno %.0f, dietro la canna: %s" % [hurt, behind])


func test_rimbalzi_dentro_la_stanza() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var rng := Rng.new(5)
	for i in 500:
		var pts := Trombettiere.path(w, rng.range_f(30, 450), rng.range_f(36, 240), rng.range_f(0, TAU), 2)
		check(pts.size() >= 2 and pts.size() <= 4, "due rimbalzi al massimo")
		for q in pts:
			check(q[0] >= w.ax0 - 0.1 and q[0] <= w.ax1 + 0.1 and q[1] >= w.ay0 - 0.1 and q[1] <= w.ay1 + 0.1, "dentro (%.1f, %.1f)" % q)


## Cambio di fase e morte: nessuna recluta, nessun ordine, nessun getto, canne mute.
func test_cambio_e_morte() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_recruit(w, e, 60, 200)
	_start(w, e, "partenza")
	for i in 60:
		tick(w)
	e.hp = e.max_hp * 0.4
	tick(w)
	check_eq(e.boss.phase, 2, "seconda fase")
	check(Trombettiere.recruits(w, e).is_empty() and e.boss.orders.is_empty(), "le reclute cadono")
	e.boss.transition = 0
	_recruit(w, e, 60, 200)
	_start(w, e, "spezzata")
	for i in 20:
		tick(w)
	Combat.hit_enemy(w, e, {"amount": 1e9, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
	var hurt := 0.0
	for i in 200:
		hurt += _open_tick(w)
	check(e.dead and w.enemies.all(func(o): return o.dead), "nessuno in piedi")
	check_eq(hurt, 0.0, "dopo la morte niente ferisce")
