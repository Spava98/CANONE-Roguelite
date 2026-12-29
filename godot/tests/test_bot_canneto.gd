extends SimCase
## Il bot legge gli avvisi dei boss del Canneto (docs/plan/bilanciamento-stanze.md, «Boss del Canneto»). Senza, le misure
## di difficoltà contavano come colpi inevitabili quelli che lui non vedeva.


func _fight(id: String) -> Array:
	var w := World.new("LEGGE", {"mode": "sandbox", "biome": 1})
	w._apply_layout("boss_%s" % id, false, true)
	var e := EnemySys.create(w, GameData.BOSSES[id].enemy, 240, 120)
	e.boss = BossState.new(id)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	return [w, e]


func test_timpanista_dall_altra_parte() -> void:
	var f := _fight("timpanista")
	var w: World = f[0]
	var e: Enemy = f[1]
	w.player.x = e.x + 30
	w.player.y = e.y + 40
	w.tick = 100
	e.boss.strikes = [{"side": 1, "t0": 100, "at": 144, "damage": 16.0, "tuned": false, "hit": false}]
	check_eq(Timpanista.away(w), Vector2.ZERO, "prima di reagire passa un attimo")
	w.tick = 100 + Trombettiere.REACT
	check(Timpanista.away(w).x < 0, "passa dal lato che non trema")
	check(not Timpanista.hurry(w), "non scatta finché c'è tempo")
	w.tick = 142
	check(Timpanista.hurry(w), "all'ultimo scatta")
	w.player.x = e.x - 30
	check_eq(Timpanista.away(w), Vector2.ZERO, "dal lato giusto resta dov'è")


func test_di_lato_alla_corsa() -> void:
	var w: World = _fight("trombettiere")[0]
	w.player.x = 300
	w.player.y = 124
	check(Trombettiere.sidestep(w, 240, 120, 1, 0, 135, 18).y > 0, "esce dal lato più vicino")
	check_eq(Trombettiere.sidestep(w, 240, 120, -1, 0, 135, 18), Vector2.ZERO, "alle spalle non serve")
	check_eq(Trombettiere.sidestep(w, 240, 120, 1, 0, 30, 18), Vector2.ZERO, "troppo corta per arrivare")
	w.player.y = w.ay1 - 8
	check(Trombettiere.sidestep(w, 240, w.ay1 - 12, 1, 0, 135, 18).y < 0, "contro il muro va dall'altra parte")


func test_fanfara_nel_varco() -> void:
	var w: World = _fight("fanfara")[0]
	w.player.x = 200
	for y in range(int(w.ay0) + 4, int(w.ay1), 12):
		if absf(y - 160) >= 23:
			Combat.add_shot(w, {"x": 170.0, "y": float(y), "vx": 80.0, "vy": 0.0, "damage": 12.0, "life": 600, "r": 3.0, "look": "passo"})
	w.player.y = 160
	check(Fanfara.brace(w).hold and not Fanfara.brace(w).run, "nel varco resta")
	w.player.y = 210
	check(Fanfara.away(w).y < 0, "fuori dal varco ci va")
	check(Fanfara.brace(w).run, "e smette di colpire")
