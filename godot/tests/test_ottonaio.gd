extends SimCase
## L'Ottonaio (docs/plan/boss-redesign.md §9): canne seminate, canone, Tempra, scala, canali, morte.


func _fight(phase := 1, biome := 1) -> Array:
	var w := World.new("OTTONE", {"mode": "sandbox", "biome": biome})
	w._apply_layout("boss_ottonaio", false, true)
	var def: Dictionary = GameData.BOSSES.ottonaio
	var e := EnemySys.create(w, def.enemy, 240, 92)
	e.boss = BossState.new("ottonaio")
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	w.player.x = 240
	w.player.y = 210
	if phase > 1:
		e.hp = e.max_hp * (float(def.phases[phase - 1].at) - 0.01)
		for i in phase - 1:
			tick(w)
			e.boss.transition = 0
	return [w, e]


## Un tick con l'eroe intoccabile e in piena salute.
func tick(w: World) -> void:
	w.player.invuln = 999
	w.player.hp = w.player.max_hp
	w.step(InputFrame.new())


## L'attacco `id` parte adesso.
func _start(w: World, e: Enemy, id: String) -> void:
	e.boss.attack = ""
	e.boss.chain = id
	e.boss.next = 1
	e.boss.spent = 0
	if GameData.BOSSES.ottonaio.attacks[id].has("bench"):
		e.x = GameData.BOSSES.ottonaio.bench[GameData.BOSSES.ottonaio.attacks[id].bench]
	tick(w)
	check_eq(e.boss.attack, id, "attacco in corso")


func test_la_canna_nasce_dove_eri() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	w.player.x = 80
	w.player.y = 200
	_start(w, e, "semina")
	tick(w)
	w.player.x = 400
	for i in 60:
		tick(w)
	var list := Ottonaio.canes(w)
	check_eq(list.size(), 1, "una canna")
	check_eq([list[0].x, list[0].y], [80.0, 200.0], "nasce dove eri, non dove sei")
	check(w.obstacles.any(func(o): return o.get("organ", -1) == 0 and o.x == 80.0), "fa da riparo")


## Percorsi diversi per tutta la stanza: mai oltre il limite, mai due canne attaccate, mai dove non possono stare.
func test_mai_troppe_e_sempre_un_passaggio() -> void:
	for phase in [1, 2, 3]:
		var r := _fight(phase)
		var w: World = r[0]
		var e: Enemy = r[1]
		var S: Dictionary = GameData.BOSSES.ottonaio.sow
		var top := 0
		var rng := Rng.new(77 + phase)
		for i in 9000:
			if i % 40 == 0:
				w.player.x = rng.range_f(24, 456)
				w.player.y = rng.range_f(30, 246)
			e.hp = e.max_hp * (float(GameData.BOSSES.ottonaio.phases[phase - 1].at) - 0.01)
			tick(w)
			var list := Ottonaio.canes(w)
			top = maxi(top, list.size())
			if i % 50 != 0:
				continue
			for a in list.size():
				var o: Dictionary = list[a]
				check(Ottonaio.can_grow(w, GameData.BOSSES.ottonaio, o.x, o.y, []), "posto lecito (%d, %d)" % [o.x, o.y])
				check(w.obstacles.any(func(ob): return ob.has("organ") and w.organs[ob.organ] == o and ob.x == o.x and ob.y == o.y), "ostacolo al suo posto")
				for c in range(a + 1, list.size()):
					var gap := MathX.hypot(o.x - list[c].x, o.y - list[c].y) - Ottonaio.CANE_R * 2
					check(gap > SimConst.PLAYER_R * 2 + 4, "si passa fra due canne (%.0f px)" % gap)
			check_eq(w.obstacles.filter(func(ob): return ob.has("organ")).size(), w.organs.size(), "un ostacolo per canna")
		check_eq(top, int(S.max[phase - 1]), "canne al massimo, fase %d" % phase)


## Suonano una alla volta, nell'ordine in cui sono nate, una ogni due battiti.
func test_canone() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	for x in [60.0, 100.0, 380.0, 420.0]:
		Ottonaio.grow(w, e.boss, x, 200)
	e.boss.next = 100000
	var fired := []
	for i in 620:
		tick(w)
		for o in w.organs:
			if o.last == w.tick:
				fired.append([w.tick, o.order])
	check(fired.size() >= 9, "salve: %d" % fired.size())
	for i in range(1, fired.size()):
		check_eq(fired[i][0] - fired[i - 1][0], 60, "due battiti fra una salva e l'altra")
		check_eq(fired[i][1], fired[i - 1][1] % 4 + 1, "in ordine di nascita")


func _tune(w: World, n: int) -> void:
	for i in n:
		check(EnvSys.organ_warn(w, w.organs[i]) > 0, "canna %d in carica" % i)
		w.player.x = w.organs[i].x
		w.player.y = w.organs[i].y - 14
		w.player.state = "dash"
		EnvSys.update_organs(w)
		w.player.state = "idle"
		check(w.organs[i].tuned, "canna %d accordata" % i)


func test_accordata_colpisce_lui() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	Ottonaio.grow(w, e.boss, 240, 190)
	e.boss.next = 100000
	while EnvSys.organ_warn(w, w.organs[0]) <= 0:
		tick(w)
	_tune(w, 1)
	w.player.x = 40
	var hp := e.hp
	for i in 120:
		tick(w)
	check(absf((hp - e.hp) / e.max_hp - 0.03) < 0.002, "tre note, l'1%% ciascuna: %.4f" % ((hp - e.hp) / e.max_hp))


## Tempra: tutte insieme dopo quattro battiti; con due canne accordate la finestra sale a 100 tick.
func test_tempra_e_contrattempo() -> void:
	for n in [1, 2]:
		var r := _fight(2)
		var w: World = r[0]
		var e: Enemy = r[1]
		for p in [[60.0, 200.0], [100.0, 200.0], [180.0, 200.0], [380.0, 200.0]]:
			Ottonaio.grow(w, e.boss, p[0], p[1])
		_start(w, e, "tempra")
		while e.boss.at < 41:
			tick(w)
		_tune(w, n)
		w.player.x = 440
		w.player.y = 60
		var shots := {}
		while e.boss.spent == 0 and w.tick < 5000:
			tick(w)
			for o in w.organs:
				if o.last == w.tick:
					shots[w.tick] = shots.get(w.tick, 0) + 1
		check_eq(shots.values(), [4], "le quattro canne nello stesso istante")
		check_eq(e.boss.spent, 100 if n == 2 else 60, "finestra con %d accordate" % n)
		var t0: int = shots.keys()[0]
		var next := 0
		while next == 0 and w.tick < 5000:
			e.boss.next = 1000
			tick(w)
			if w.organs.any(func(o): return o.last == w.tick):
				next = w.tick - t0
		check_eq(next, 240, "otto battiti di silenzio")


## Ultima fusione: da sinistra a destra, una ogni 24 tick, cinque note, ciascuna annunciata da un battito.
func test_scala() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	for i in 90:
		e.boss.transition = 5
		tick(w)
	e.boss.transition = 0
	check_eq(Ottonaio.canes(w).size(), 6, "sei canne in terza fase")
	_start(w, e, "fusione")
	var seq := []
	while e.boss.spent == 0 and w.tick < 3000:
		var warned := w.organs.map(func(o): return EnvSys.organ_warn(w, o) > 0)
		tick(w)
		for i in w.organs.size():
			if w.organs[i].last == w.tick:
				check(warned[i], "carica prima della salva")
				seq.append([w.tick, w.organs[i].x])
	check_eq(seq.size(), 6, "sei salve")
	for i in range(1, seq.size()):
		check_eq(seq[i][0] - seq[i - 1][0], 24, "passo della scala")
		check(seq[i][1] >= seq[i - 1][1], "da sinistra a destra")
	check_eq(e.boss.spent, 45, "finestra")


## Canali: pieni a intervalli, con due battiti di avviso; il varco al centro è sempre libero e si spengono in terza fase.
func test_canali() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	var full := 0
	var seen := false
	for i in 1500:
		w.player.x = 140
		w.player.y = 138
		e.boss.next = 1000
		w.player.invuln = 0
		w.player.hp = w.player.max_hp
		var hp := w.player.hp
		w.step(InputFrame.new())
		check(w.player.hp == hp, "il varco non scotta")
		var melt := w.hazards.filter(func(h): return h.kind == "melt")
		seen = seen or not melt.is_empty()
		full += 1 if melt.any(func(h): return h.t >= h.warn) else 0
		for h in melt:
			check_eq(h.warn, 60, "avviso")
	check(seen and full > 400 and full < 900, "pieni %d tick su 1500" % full)
	e.hp = e.max_hp * 0.29
	for i in 700:
		tick(w)
	check(not w.hazards.any(func(h): return h.kind == "melt"), "spenti in terza fase")


## Fase 1: all'incudine per il martello, al crogiolo per il metallo, sempre sulla sua fila.
func test_banco() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	var order := []
	for i in 3000:
		w.player.x = 240 + cos(i * 0.01) * 140
		w.player.y = 190 + sin(i * 0.013) * 40
		tick(w)
		if e.boss.attack != "" and e.boss.at == 1:
			order.append(e.boss.attack)
			var bench: String = GameData.BOSSES.ottonaio.attacks[e.boss.attack].get("bench", "")
			if bench != "":
				check(absf(e.x - GameData.BOSSES.ottonaio.bench[bench]) < 4, "%s al suo posto (x %.0f)" % [e.boss.attack, e.x])
		if i > 60:
			check(absf(e.y - 92) < 3, "sulla sua fila (y %.1f)" % e.y)
	check_eq(order.slice(0, 6), ["semina", "martellata", "semina", "colata", "pesante", "semina"], "ciclo")


func test_colata_fra_le_strisce() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	w.player.x = 308
	w.player.y = 230
	_start(w, e, "colata")
	for i in 40:
		tick(w)
	var strips := w.hazards.filter(func(h): return h.kind == "pour")
	check_eq(strips.size(), 3, "tre strisce")
	var gap := INF
	var mid := Vector2(308, 88) + Vector2.from_angle(e.boss.angle + 0.22) * 110
	for h in strips:
		gap = minf(gap, EnvSys.seg_near(h, mid.x, mid.y).distance_to(mid) - h.r - SimConst.PLAYER_R * 0.5)
	check(gap > 8, "ci si salva fra due strisce: %.0f px" % gap)
	check(EnvSys.seg_near(strips[1], 308, 230).distance_to(Vector2(308, 230)) < 2, "quella in mezzo è per te")


func test_la_morte_spegne_le_canne() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	for x in [60.0, 100.0, 380.0]:
		Ottonaio.grow(w, e.boss, x, 200)
	for i in 100:
		tick(w)
	Combat.hit_enemy(w, e, hit({"amount": e.max_hp * 2, "kind": "effect", "depth": 9}))
	check(e.dead, "morto")
	for i in 600:
		w.step(InputFrame.new())
		check(not w.projectiles.any(func(p): return not p.friendly and not p.dead), "nessun colpo")
	check(w.hazards.is_empty(), "nessun pericolo a terra")


func test_stanza() -> void:
	check_eq(MapGen.boss_room(GameData.BIOMES[1], "ottonaio"), "boss_ottonaio", "stanza sua")
	var w := World.new("OTTONE", {"mode": "sandbox", "biome": 1})
	w._apply_layout("boss_ottonaio", false, true)
	check(w.organs.is_empty(), "parte senza canne")
	check(w.obstacles.any(func(o): return o.has("low")), "stampo")
