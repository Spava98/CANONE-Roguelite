extends SimCase
## L'Amanuense (docs/plan/boss-redesign.md §17): passi ricalcati, colpi ricopiati, spinto nel disegno si macchia, il canto a
## cui manca l'ultima nota.

const ID := "amanuense"


func _fight(phase := 1, weapon := "diapason") -> Array:
	var w := World.new("COPIA", {"mode": "sandbox", "biome": 2, "voices": 0, "weapon": weapon})
	w._apply_layout("boss_amanuense", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 260, 130)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	_put(w, 400, 220)
	if phase == 2:
		e.hp = e.max_hp * 0.39
		tick(w)
		while e.boss.transition > 0:
			tick(w)
	return [w, e]


func tick(w: World, inp := InputFrame.new(), safe := true) -> float:
	w.player.invuln = 999 if safe else 0
	w.player.hp = w.player.max_hp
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


func _hit(w: World, e: Enemy) -> InputFrame:
	var inp := InputFrame.new()
	var d := maxf(1.0, MathX.hypot(e.x - w.player.x, e.y - w.player.y))
	inp.aim_x = (e.x - w.player.x) / d
	inp.aim_y = (e.y - w.player.y) / d
	inp.aim_dist = d
	inp.attack_pressed = true
	inp.attack_held = true
	return inp


## Osservazione intera: colpisce da (x, y) ai tick dati.
func _observe(w: World, e: Enemy, id: String, x: float, y: float, blows: Array) -> void:
	_start(w, e, id)
	while e.boss.at < 90:
		_put(w, x, y)
		tick(w, _hit(w, e) if blows.has(e.boss.at + 1) else InputFrame.new())
		e.hp = e.max_hp * (1.0 if e.boss.phase == 1 else 0.39)


func test_il_tratto_ricalca_i_passi_e_si_asciuga() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "tratto")
	while e.boss.at < 36:
		tick(w)
	var walked := []
	for i in 60:
		_put(w, 200 + i * 1.6, 200)
		walked.append(200 + i * 1.6)
		check_eq(tick(w, InputFrame.new(), false), 0.0, "camminando dritto non ti prende")
	var steps := w.hazards.filter(func(h): return h.kind == "passo")
	check(steps.size() >= 18, "i passi restano segnati")
	check(steps.all(func(h): return h.y == 200 and walked.has(h.x)), "proprio dove sei passato")
	_put(w, 210, 200)
	check(tick(w, InputFrame.new(), false) > 0, "tornare sui propri passi ferisce")
	var hurt := 0.0
	for i in 60:
		_put(w, 210 + i, 200)
		hurt += tick(w, InputFrame.new(), false)
	check_eq(hurt, 0.0, "una volta sola per Tratto")
	while e.boss.attack != "" or not w.hazards.is_empty():
		_put(w, 400, 240)
		e.boss.next = 40
		tick(w)
		check(e.boss.at < 260, "non dura troppo")
		if e.boss.at >= 260:
			return
	check(w.hazards.is_empty(), "alla fine l'inchiostro è asciutto")


func test_ogni_strumento_ha_la_sua_forma() -> void:
	for q in [["diapason", "fan"], ["arco", "line"], ["campane", "ring"], ["metronomo", "line"]]:
		var r := _fight(1, q[0])
		var w: World = r[0]
		var e: Enemy = r[1]
		_observe(w, e, "copia", e.x - 34, e.y, [10, 11, 12, 13, 14, 15, 16, 17])
		check(e.boss.sketches.size() >= 1, "%s: un disegno" % q[0])
		if e.boss.sketches.is_empty():
			continue
		var s: Dictionary = e.boss.sketches[0]
		check_eq(s.shape, q[1], "%s: forma" % q[0])
		check(MathX.hypot(s.px - (e.x - 34), s.py - e.y) < 4, "%s: da dove hai colpito" % q[0])  # Il Diapason fa un passo avanti.


func test_la_copia_tiene_ordine_e_ritmo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_observe(w, e, "copia", 220, 130, [10, 50])
	var s: Array = e.boss.sketches
	check_eq(s.size(), 2, "due colpi, due disegni")
	check_eq(int(s[1].fire) - int(s[0].fire), int(s[1].at) - int(s[0].at), "stesso ritmo")
	check_eq(int(s[0].fire), 90 + 60 + int(s[0].at), "due battute dopo l'osservazione")
	# Resta dove hai colpito: ti prende. Un passo indietro: no.
	e.x = 400
	e.y = 60
	var got := []
	while e.boss.attack != "":
		_put(w, 232, 130)
		if tick(w, InputFrame.new(), false) > 0:
			got.append(e.boss.at)
	check_eq(got.size(), 2, "chi resta li' li prende tutti e due")
	check(absi(got[0] - int(s[0].fire)) <= 1, "nel momento annunciato")
	_observe(w, e, "copia", e.x + 30, e.y, [10, 50])
	var hurt := 0.0
	while e.boss.attack != "":
		_put(w, e.x + 90, e.y + 60)
		hurt += tick(w, InputFrame.new(), false)
	check_eq(hurt, 0.0, "chi se ne va non viene preso")


func test_senza_colpi_il_foglio_resta_bianco_e_mai_piu_di_cinque() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_observe(w, e, "copia", 220, 130, [])
	check(e.boss.sketches.is_empty() and w.hazards.is_empty(), "nessun pericolo")
	for i in 30:
		tick(w)
	check_eq(e.boss.attack, "", "passa oltre")
	check_eq(e.boss.spent, 0, "e niente finestra")
	r = _fight(1, "metronomo")
	w = r[0]
	e = r[1]
	_observe(w, e, "copia", 200, 130, range(1, 91))
	check_eq(e.boss.sketches.size(), 5, "al massimo cinque")
	for i in 4:
		check(int(e.boss.sketches[i + 1].at) - int(e.boss.sketches[i].at) >= 15, "almeno 15 tick l'uno dall'altro")


func test_spinto_nel_disegno_si_macchia_una_volta() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_observe(w, e, "copia", 234, 130, [10, 30, 50])
	var at := [e.x, e.y]
	var stains := 0
	for i in 120:
		_put(w, 400, 230)
		e.x = at[0]
		e.y = at[1]
		tick(w)
		stains += w.events.filter(func(v): return v.type == "inkStain").size()
		w.events.clear()
	check_eq(stains, 1, "una macchia sola")
	r = _fight(2)
	w = r[0]
	e = r[1]
	_observe(w, e, "copia2", e.x - 26, e.y, [10, 30])
	check_eq(e.boss.sketches.size(), 4, "a memoria torna due volte")
	at = [e.x, e.y]
	while e.boss.attack != "":
		_put(w, 400, 230)
		e.x = at[0]
		e.y = at[1]
		tick(w)
	check_eq(e.boss.spent, 0, "la luce non macchia")


func test_da_lontano_esce_da_vicino_indietreggia() -> void:
	for q in ["diapason", "arco", "campane", "metronomo"]:
		var r := _fight(1, q)
		var w: World = r[0]
		var e: Enemy = r[1]
		_observe(w, e, "copia", e.x - 40, e.y, [10, 30, 50, 70])
		w.events.clear()
		while e.boss.attack != "":
			_put(w, 440, 240)
			tick(w)
		check(not w.events.any(func(v): return v.type == "inkStain"), "%s: da solo ne esce" % q)
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.next = 999
	for i in 60:
		_put(w, e.x - 30, e.y)
		tick(w)
	check(e.x > 285, "se gli stai addosso si allontana")
	for i in 900:
		e.boss.next = 999
		_put(w, e.x - 20 * cos(i * 0.01), e.y - 20 * sin(i * 0.01))
		tick(w)
		if e.x < w.ax0 + 13 or e.x > w.ax1 - 13 or e.y < w.ay0 + 13 or e.y > w.ay1 - 13:
			check(false, "mai contro la parete")
			return


func test_i_nastri_seguono_la_melodia() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "canto")
	var a0: float = INF
	var verse: Array = Palinsesto.SONG[0]
	var most := 0
	while e.boss.attack == "canto" and e.boss.missing.is_empty():
		_put(w, 400, 240)
		tick(w)
		most = maxi(most, w.projectiles.filter(func(p): return not p.friendly and not p.dead).size())
		var k: int = e.boss.at - 36
		if e.boss.rep == 1 and k >= 0 and k < 210 and k % 30 == 0:
			var pr: Projectile = w.projectiles[w.projectiles.size() - 4]
			var a := atan2(pr.vy, pr.vx)
			if a0 == INF:
				a0 = a
			check(absf(angle_difference(a, a0 + (verse[k / 30] - verse[0]) * deg_to_rad(12))) < 0.02, "grado %d" % (k / 30))
	check(a0 != INF and most > 30 and most < 80, "note in volo: %d" % most)


func _song(w: World, e: Enemy, early: int, at: int) -> void:
	_start(w, e, "canto")
	while e.boss.attack == "canto":
		_put(w, 400, 240)
		var k: int = e.boss.at + 1 - 36
		tick(w, _hit(w, e) if e.boss.rep == 1 and (k == early or k == at) else InputFrame.new())


func test_l_ultima_nota_la_metti_tu() -> void:
	for q in [[-1, 240, 110], [-1, 234, 110], [-1, 247, 110], [-1, 225, 40], [220, 241, 40], [-1, -1, 40]]:
		var r := _fight(2)
		var w: World = r[0]
		var e: Enemy = r[1]
		_song(w, e, q[0], q[1])
		check_eq(e.boss.spent, q[2], "colpi a %s" % str(q))
		check_eq(e.boss.verse, 1, "poi il verso dopo")


func test_canta_nel_mezzo() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	e.x = 34
	e.y = 230
	_start(w, e, "canto")
	while e.boss.rep == 0:
		tick(w)
	check(e.x > 105 and e.y < 205, "prima di cantare torna verso il mezzo (%d, %d)" % [e.x, e.y])


func test_dopo_l_addio_niente_ferisce() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_observe(w, e, "copia", 234, 130, [10, 30])
	e.hp = 1
	Combat.hit_enemy(w, e, {"amount": 99.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
	check(e.dead, "finito")
	var hurt := 0.0
	for i in 200:
		_put(w, 240, 130)
		hurt += tick(w, InputFrame.new(), false)
	check_eq(hurt, 0.0, "nessun danno")
