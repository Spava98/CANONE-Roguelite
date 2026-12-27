extends SimCase
## Il Campanone (docs/plan/boss-redesign.md §19): ogni rintocco torna, l'apertura della crepa, il battaglio rimandato, le buche che
## la incastrano, i sette giorni, il rintocco muto.

const ID := "campanone"


func _fight(phase := 1, voices := 0) -> Array:
	var w := World.new("CAMPANA", {"mode": "sandbox", "biome": 3, "voices": voices, "weapon": "diapason"})
	w._apply_layout("boss_campanone", false, true)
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
	w.events.clear()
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


func _blow(w: World, e: Enemy) -> void:
	Combat.hit_enemy(w, e, {"amount": 1.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "weapon", "depth": 1})


func _mine(w: World) -> Array:
	return w.tolls.filter(func(r): return r.has("boss") and r.r < r.max)


func test_dondola_dal_giogo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.next = 9999
	var lo := 999.0
	var hi := 0.0
	for i in 240:
		tick(w)
		lo = minf(lo, e.x)
		hi = maxf(hi, e.x)
		check(absf(Vector2(e.x, e.y).distance_to(Campanone.PIVOT) - 62) < 0.01, "sempre appesa alla corda") if i % 40 == 0 else null
	check(lo < 196 and hi > 284, "da un lato all'altro")


func test_ogni_rintocco_torna_due_battute_dopo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "rintocco")
	while _mine(w).is_empty():
		tick(w)
	check_eq(e.boss.at, 44, "alla fine della carica")
	var out: Dictionary = _mine(w)[0]
	var back: Dictionary = _mine(w)[1]
	check_eq([out.rev, back.rev], [false, true], "uno si apre, uno torna")
	check_eq([out.damage, back.damage], [18.0, 9.0], "il ritorno fa metà danno")
	check(out.max > 280, "arriva fino ai muri")
	for i in 58:
		tick(w)
	check_eq(back.r, back.far, "fermo al muro per due battute")
	for i in 4:
		tick(w)
	check(back.r < back.far, "poi si richiude")
	var n := 0
	while e.boss.attack == "rintocco":
		tick(w)
		n += 1
	check(_mine(w).all(func(q): return q.rev and q.r < 100), "finisce quando gli anelli sono quasi rientrati")
	check(n < 330, "e non più tardi")


func test_un_anello_ferisce_una_volta_e_nell_apertura_no() -> void:
	for inside in [true, false]:
		var r := _fight(3)
		var w: World = r[0]
		var e: Enemy = r[1]
		w.tolls.clear()
		e.boss.next = 9999
		_put(w, 400, 122)
		Campanone.ring(w, e.x, e.y, 10, {"gap": 0.0 if inside else PI, "gw": 0.45})
		var hits := 0
		for i in 200:
			_put(w, 400, 122)
			hits += 1 if tick(w, false) > 0 else 0
		check_eq(hits, 0 if inside else 1, "dentro l'apertura" if inside else "fuori dall'apertura, una volta sola")


func test_lo_scatto_attraversa() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.next = 9999
	Campanone.ring(w, e.x, e.y, 10, {"rev": true})
	_put(w, 340, 122)
	var ring: Dictionary = _mine(w)[0]
	while ring.r > 112:
		tick(w)
	var inp := InputFrame.new()
	inp.move_x = 1
	inp.dash_pressed = true
	w.player.invuln = 0
	w.step(inp)
	inp.dash_pressed = false
	for i in 14:
		w.step(inp)
	check(ring.r < w.player.x - e.x - 9, "l'anello è passato")
	check_eq(w.player.hp, w.player.max_hp, "illeso")


func test_il_battaglio_rimandato_la_stordisce() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_put(w, 300, 180)
	_start(w, e, "battaglio")
	tick(w)
	_put(w, 120, 200)
	while e.boss.tongue == null:
		tick(w)
	var k: Enemy = e.boss.tongue
	check_eq([e.boss.at, k.x, k.y], [50, 300.0, 180.0], "cade dove eri tu")
	check(Campanone.mute(e.boss), "senza battaglio è muta")
	var hp := e.hp
	for i in 10:
		_blow(w, k)
		tick(w)
	check_eq(e.boss.tongue_hits, 1, "un colpo ogni quarto di battuta, non di più")
	for i in 40:
		_blow(w, k)
		tick(w)
	check(e.boss.tongue == null, "quattro colpi e torna su")
	check(k.dead, "non è più a terra")
	for i in 17:
		tick(w)
	check_eq(e.boss.outcome, "stordita", "stordita")
	check(e.boss.spent > 90, "per 100 tick")
	check_eq(e.hp, hp, "non le toglie vita")
	var mine := w.tolls.filter(func(q): return q.has("mine"))
	check_eq(mine.size(), 1, "un rintocco tuo")
	_put(w, e.x + 60, e.y)
	var got := 0.0
	for i in 80:
		got += tick(w, false)
	check_eq(got, 0.0, "che non ti ferisce")


func test_il_battaglio_non_da_fiato_e_si_rimanda_anche_a_mondo_fermo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "battaglio")
	while e.boss.tongue == null:
		tick(w)
	w.player.fiato = 0
	w.freeze = 100
	for i in 60:
		_blow(w, e.boss.tongue)
		tick(w)
	check_eq(e.boss.tongue_hits, 4, "durante una Fermata i colpi contano lo stesso")
	check_eq(w.player.fiato, 0.0, "e il Fiato non si ricarica sul ferro")
	for i in 45:
		tick(w)
	check(e.boss.tongue == null, "quando il mondo riparte torna su")


func test_il_battaglio_lasciato_a_terra_risale() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "battaglio")
	while e.boss.tongue == null:
		tick(w)
	var from := w.tick
	while e.boss.tongue != null:
		tick(w)
	check_eq(w.tick - from, 240, "dopo 240 tick")
	for i in 20:
		tick(w)
	check(e.boss.outcome != "stordita" and not Campanone.mute(e.boss), "senza conseguenze")


func test_senza_battaglio_non_suona() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.slot = 1
	e.boss.next = 1
	tick(w)
	check_eq(e.boss.attack, "battaglio3", "secondo del ciclo")
	while e.boss.tongue == null:
		tick(w)
	while e.boss.tongue != null:
		tick(w)
		check(e.boss.attack in ["", "battaglio3"], "aspetta il battaglio") if w.tick % 30 == 0 else null
	for i in 40:
		tick(w)
	check_eq(e.boss.attack, "risposta", "poi riprende")


func test_il_dondolo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_put(w, 240, 150)
	_start(w, e, "dondolo")
	var hits := 0
	while e.boss.attack == "dondolo":
		_put(w, 240, 150)
		hits += 1 if tick(w, false) > 0 else 0
	check_eq(hits, 3, "chi resta nell'arco è preso a ogni passata")
	for at in [Vector2(240, 200), Vector2(240, 60)]:
		r = _fight()
		w = r[0]
		e = r[1]
		_put(w, at.x, at.y)
		_start(w, e, "dondolo")
		var got := 0.0
		while e.boss.attack == "dondolo":
			_put(w, at.x, at.y)
			got += tick(w, false)
		check_eq(got, 0.0, "sotto l'arco e vicino al giogo si è al sicuro")


func test_il_campanile_cede() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	Campanone.ring(w, 240, 84, 10)
	e.hp = e.max_hp * 0.6
	tick(w)
	check(_mine(w).is_empty(), "gli anelli spariscono")
	check_eq(w.pits.size(), 4, "quattro buche")
	var opened := []
	var fell := 0
	var t0 := w.tick
	while e.boss.transition > 0 or w.tick - t0 < 300:
		e.boss.next = 99
		tick(w)
		for ev in w.events:
			if ev.type == "pitOpen": opened.append(w.tick)
			if ev.type == "bellFall": fell = w.tick
	check_eq(opened.size(), 4, "si aprono tutte")
	check(opened[0] > fell and opened[1] - opened[0] == 30 and opened[3] - opened[2] == 30, "dopo la caduta, una per battuta")
	check(Vector2(e.x, e.y).distance_to(Campanone.DROP) < 1, "al centro")


func test_la_rotolata_si_ferma_sulla_curva_e_finisce_al_muro() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_put(w, 240, 220)
	_start(w, e, "rotolata")
	while e.boss.at < 40:
		tick(w)
	var path: PackedVector2Array = e.boss.path.duplicate()
	check(path.size() > 60, "una curva")
	var near := 999.0
	for q in path:
		near = minf(near, q.distance_to(Vector2(240, 220)))
	check(near < 3, "passa da te")
	_put(w, 60, 60)
	while e.boss.at < 60:
		tick(w)
	check_eq(e.boss.path, path, "ferma 20 tick prima di partire")
	while e.boss.rep == 0:
		tick(w)
	check(Vector2(e.x, e.y).distance_to(path[-1]) < 1, "fino al muro")
	while e.boss.attack == "rotolata":
		tick(w)
	check(e.boss.rep == 2 or e.boss.outcome == "incastrata", "due corse")
	for i in 40:
		tick(w)
	check(Campanone.INSIDE.grow(3).has_point(Vector2(e.x, e.y)) or e.boss.spent > 0, "il contraccolpo la riporta dentro")


func test_si_incastra_una_volta_per_ciclo_e_solo_su_buche_aperte() -> void:
	for open in [true, false]:
		var r := _fight(2)
		var w: World = r[0]
		var e: Enemy = r[1]
		for i in 200:
			e.boss.next = 99
			tick(w)
		if not open:
			for pt in w.pits:
				pt.opensAt = w.tick + 5000
		e.boss.slot = 1
		_start(w, e, "rotolata")
		e.boss.path_at = 0
		# Curva a mano: dritta dal centro sopra la buca in alto a sinistra.
		while e.boss.at < 41:
			tick(w)
		var line := PackedVector2Array()
		var from := Vector2(e.x, e.y)
		var dir := (Vector2(112, 92) - from).normalized()
		for i in 190:
			line.append(from + dir * i)
		e.boss.path = line
		while e.boss.rep == 0 and e.boss.attack == "rotolata":
			tick(w)
		check_eq(e.boss.outcome == "incastrata", open, "buca aperta" if open else "buca ancora chiusa")
		if open:
			check_eq(e.boss.spent, 100, "ferma 100 tick")
			check(e.boss.caught == Campanone._cycle(e.boss), "una volta per ciclo")


func test_sette_giorni() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "sette_giorni")
	var days := []
	var backs := 0
	while e.boss.attack == "sette_giorni":
		tick(w)
		for ev in w.events:
			if ev.type == "day": days.append([ev.n, w.tick])
	check_eq(days.map(func(d): return d[0]), [1, 2, 3, 4, 5, 6, 7], "si contano")
	check(range(1, 7).all(func(i): return days[i][1] - days[i - 1][1] == 45), "uno ogni 45 tick")
	backs = _mine(w).filter(func(q): return q.rev).size()
	check_eq(backs, 1, "torna solo il settimo")
	check_eq([e.boss.outcome, e.boss.spent], ["conficcata", 110], "poi resta piantata")


func test_l_ultimo_rintocco_si_chiude_e_basta() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "muto")
	tick(w)
	check_eq(_mine(w).size(), 4, "quattro anelli")
	check(_mine(w).all(func(q): return q.rev and q.dust), "che si chiudono, muti")
	var tolls := 0
	while e.boss.attack == "muto":
		tick(w)
		for ev in w.events:
			tolls += 1 if ev.type == "toll" else 0
	check_eq(tolls, 0, "nessun rintocco si sente")
	_start(w, e, "risposta")
	tick(w)
	check_eq(_mine(w).filter(func(q): return q.wait > 0).size(), 6, "tre coppie")
	while e.boss.attack == "risposta":
		tick(w)
	check_eq([e.boss.outcome, e.boss.spent], ["ascolto", 90], "poi ascolta")


func test_alla_morte_non_resta_niente_e_le_buche_si_chiudono() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "battaglio3")
	while e.boss.tongue == null:
		tick(w)
	Campanone.ring(w, e.x, e.y, 10)
	var k: Enemy = e.boss.tongue
	Campanone.farewell(w, e.boss)
	check(k.dead and _mine(w).is_empty(), "né battaglio né anelli")
	check_eq(w.pits.size(), 4, "le buche si chiudono piano")
	for i in 130:
		e.boss.next = 99
		tick(w)
	check_eq(w.pits.size(), 0, "tutte chiuse")


func test_gli_altri_rintocchi_restano_come_prima() -> void:
	var w := World.new("CAMPANA", {"mode": "sandbox", "biome": 3})
	EnvSys.add_toll(w, 240, 138, 5)
	check_eq(w.tolls[0].size(), 9, "nessun campo in più")
	check(not EnvSys.in_gap(w.tolls[0], 300, 138), "nessuna apertura")
