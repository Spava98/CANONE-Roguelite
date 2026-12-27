extends SimCase
## Porting di tests/statuses.test.ts: stati, reazioni e Duetti.


func _w() -> World:
	var w := sandbox("STATI")
	w.player.invuln = FOREVER
	return w


func _reactions(w: World) -> Array:
	return of_type(w.events, "reaction").map(func(e): return e.id)


func test_sanguinamento() -> void:
	var w := _w()
	var e := dummy(w, 100, 100)
	StatusSys.apply(w, e, "bleed", 4, -1, 0)
	Combat.hit_enemy(w, e, hit({}, true))
	check_close(e.max_hp - e.hp, 16.0, "danno con Sanguinamento")


func test_veleno() -> void:
	var w := _w()
	var e := dummy(w, 100, 100)
	StatusSys.apply(w, e, "poison", 5, -1, 0)
	idle(w, 30, NO_INVULN)
	check_close(e.max_hp - e.hp, 5.0, "danno da Veleno")


func test_stordimento() -> void:
	var w := _w()
	var e := spawn(w, "sordina", w.player.x + 40, w.player.y)
	StatusSys.apply(w, e, "stun", 1, -1, 0)
	var x := e.x
	idle(w, 30, NO_INVULN)
	check_eq(e.state, "idle", "stato")
	check(absf(e.x - x) < 1, "fermo")
	idle(w, 60, NO_INVULN)
	check_eq(e.status.stun.stacks, 0, "stordimento finito")


## Oggetti che stordiscono a ogni colpo: un boss si ferma una volta, poi ha quattro battute libere. Lo stato intanto resta.
func test_stordimento_dei_boss() -> void:
	var w := _w()
	var e := EnemySys.create(w, GameData.BOSSES.organaro.enemy, 240, 92)
	e.boss = BossState.new("organaro")
	w.enemies.append(e)
	w.boss = e
	var line := ""
	for i in 400:
		StatusSys.apply(w, e, "stun", 1, -1, 0)
		check(e.status.stun.stacks > 0, "lo stato resta")
		line += "S" if StatusSys.is_stunned(e) else "."
		StatusSys.tick_all(w)
	var hold := line.find(".")
	check(hold > 5 and hold < 30, "breve (%d tick)" % hold)
	check_eq(line.find("S", hold) - hold, StatusSys.BOSS_STUN_REST, "quattro battute libere")
	check_eq(line.substr(hold + StatusSys.BOSS_STUN_REST, hold + 1), "S".repeat(hold) + ".", "poi si può stordire di nuovo")
	var foe := spawn(w, "sordina", 100, 100)
	for i in 200:
		StatusSys.apply(w, foe, "stun", 1, -1, 0)
		check(StatusSys.is_stunned(foe), "i nemici normali come prima")
		StatusSys.tick_all(w)


func test_fragile() -> void:
	var w := _w()
	var e := dummy(w, 100, 100)
	StatusSys.apply(w, e, "frail", 5, -1, 0)
	Combat.hit_enemy(w, e, hit({"kind": "effect"}, true))
	check_close(e.max_hp - e.hp, 14.0, "danno con Fragile")


func test_segno_raddoppia_finestra() -> void:
	var w := _w()
	var plain := dummy(w, 100, 100)
	var marked := dummy(w, 300, 100)
	StatusSys.apply(w, marked, "mark", 1, -1, 0)
	for e in [plain, marked]:
		Combat.hit_enemy(w, e, hit())
	w.tick += 7
	for e in [plain, marked]:
		Combat.hit_enemy(w, e, hit({"src": 0}))
	check_eq(w.chords, 1, "Accordi")


func test_pozze_e_onde_bagnano() -> void:
	var w := _w()
	var pool = w.pools[0]
	var in_pool := dummy(w, pool.x, pool.y)
	idle(w, 25, NO_INVULN)
	check_eq(in_pool.status.wet.stacks, 1, "bagnato nella pozza")
	var e := dummy(w, 60, 160)
	EnvSys.spawn_wave(w, 1)
	idle(w, 80, NO_INVULN)
	check_eq(e.status.wet.stacks, 1, "bagnato dall'onda")


func test_ogni_reazione_scatta() -> void:
	for r in GameData.REACTIONS:
		var w := _w()
		var e := dummy(w, 200, 140)
		dummy(w, 230, 140)
		StatusSys.apply(w, e, r.a, 1, -1, 0)
		w.events.clear()
		w.tick += 100
		StatusSys.apply(w, e, r.b, 3, -1, 0)
		check(_reactions(w).has(r.id), "reazione %s" % r.id)


func test_elettrocuzione() -> void:
	var w := _w()
	var e := dummy(w, 200, 140)
	var near := dummy(w, 240, 140)
	StatusSys.apply(w, e, "wet", 1, -1, 0)
	StatusSys.apply(w, e, "charge", 1, -1, 0)
	check(near.hp < near.max_hp, "il fulmine salta")
	check_eq(e.status.stun.stacks, 1, "stordito")
	check_eq(e.status.wet.stacks, 0, "asciugato")


func test_vapore() -> void:
	var w := _w()
	var e := dummy(w, 200, 140)
	StatusSys.apply(w, e, "burn", 5, -1, 0)
	StatusSys.apply(w, e, "wet", 1, -1, 0)
	check_close(e.max_hp - e.hp, 30.0, "danno del Vapore")
	check_eq(e.status.burn.stacks, 0, "Bruciatura consumata")


func test_miasma() -> void:
	var w := _w()
	var e := dummy(w, 200, 140)
	var near := dummy(w, 230, 140)
	StatusSys.apply(w, e, "poison", 4, -1, 0)
	StatusSys.apply(w, e, "burn", 1, -1, 0)
	check_eq(near.status.poison.stacks, 4, "Veleno propagato")


func test_emorragia() -> void:
	var w := _w()
	var e := dummy(w, 200, 140)
	StatusSys.apply(w, e, "bleed", 4, -1, 0)
	StatusSys.apply(w, e, "poison", 6, -1, 0)
	check_close(e.max_hp - e.hp, 40.0, "danno dell'Emorragia")
	check_eq(e.status.bleed.stacks + e.status.poison.stacks, 0, "cumuli consumati")


func test_risonanza() -> void:
	var w := _w()
	var group := [dummy(w, 100, 100), dummy(w, 300, 200), dummy(w, 200, 60)]
	for e in group:
		StatusSys.apply(w, e, "mark", 1, -1, 0)
	StatusSys.apply(w, group[0], "charge", 1, -1, 0)
	for e in group:
		check(e.hp < e.max_hp, "segnato colpito")
