extends SimCase
## Il Timpanista (docs/plan/boss-redesign.md §12): metà della stanza, smorzate, onde e caldaie, pausa, tonfo.

const ID := "timpanista"


func _fight(phase := 1) -> Array:
	var w := World.new("BATTITO", {"mode": "sandbox", "biome": 1})
	w._apply_layout("boss_timpanista", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 240, 120)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	w.player.x = 240
	w.player.y = 230
	if phase == 2:
		e.hp = e.max_hp * 0.39
		tick(w)
		e.boss.transition = 0
	return [w, e]


func tick(w: World) -> void:
	w.player.invuln = 999
	w.player.hp = w.player.max_hp
	w.step(InputFrame.new())


## Un tick senza protezione: quanta vita ha tolto.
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


func test_trema_solo_la_meta_giusta() -> void:
	for ex: float in [240.0, 140.0]:
		for side: int in [-1, 1]:
			var r := _fight()
			var w: World = r[0]
			var e: Enemy = r[1]
			e.x = ex
			_start(w, e, "colpo")
			tick(w)
			var at: int = e.boss.seq_at
			var seq: Array = e.boss.seq.duplicate()
			check_eq(at % T.beat_ticks, 0, "sul battito")
			check(at - w.tick >= 44, "avviso intero")
			var got := []
			while e.boss.attack == "colpo":
				w.player.x = ex + side * 40
				w.player.y = 200
				if _open_tick(w) > 0:
					got.append((w.tick - at) / 60)
			var want := []
			for i in seq.size():
				if seq[i] == side:
					want.append(i)
			check_eq(got, want, "lato %d da x %d: %s" % [side, ex, str(seq)])
			check_eq(e.boss.spent > 30, true, "poi tira il fiato")


func test_mai_tre_di_fila() -> void:
	var r := _fight()
	for n in 60:
		_start(r[0], r[1], "colpo")
		tick(r[0])
		var s: Array = r[1].boss.seq
		for i in range(2, s.size()):
			check(not (s[i] == s[i - 1] and s[i] == s[i - 2]), "tre di fila %s" % str(s))
		r[1].boss.strikes = []


func _damp(w: World, e: Enemy, side: int) -> void:
	var d := Timpanista.drum(e, side, e.boss.def())
	w.player.x = d.x
	w.player.y = d.y + 10
	w.player.state = "dash"
	Timpanista.update(w, e, e.boss, e.boss.def())
	w.player.state = "idle"


func test_smorzare() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "colpo")
	tick(w)
	e.boss.seq = [-1, -1, 1, 1]
	while w.tick < e.boss.seq_at - 10:
		tick(w)
	_damp(w, e, -1)
	check(e.boss.strikes[0].tuned, "smorzato")
	var hp := e.hp
	var lost := 0.0
	while w.tick < e.boss.seq_at + 16:
		w.player.x = 60
		w.player.y = 220
		lost += _open_tick(w)
	check_eq(lost, 0.0, "la metà non trema")
	check(absf((hp - e.hp) / e.max_hp - 0.03) < 0.002, "gli torna il 3%% (%.4f)" % ((hp - e.hp) / e.max_hp))
	while w.tick < e.boss.seq_at + 50:
		tick(w)
	_damp(w, e, -1)
	while e.boss.attack == "colpo":
		tick(w)
	check(w.tick < e.boss.seq_at + 80, "si ferma prima della fine")
	check(e.boss.spent >= 78, "finestra lunga (%d)" % e.boss.spent)
	e.hp = e.max_hp * 0.39
	tick(w)
	check_eq(e.boss.torn, -1, "si sfonda quello smorzato di più")


func test_le_onde() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	check_eq(e.boss.torn, 1, "a parità il destro")
	_start(w, e, "doppio")
	tick(w)
	var at: int = e.boss.seq_at
	var got := 0
	while e.boss.attack == "doppio" or not e.boss.pulses.is_empty():
		w.player.x = 320
		w.player.y = 120
		if _open_tick(w) > 0:
			got += 1
	check_eq(got, 4, "dal lato rotto solo le quattro onde")
	check(e.boss.pause, "la pausa")
	check_eq(e.boss.seq, [0, -1, 0, -1, 0, -1, 0, -1], "onda, tamburo")
	check_eq(at % T.beat_ticks, 0, "sul battito")


func test_la_caldaia_ne_para_due() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	e.y = 150
	_start(w, e, "doppio")
	var got := 0
	while e.boss.attack == "doppio" or not e.boss.pulses.is_empty():
		w.player.x = 440
		w.player.y = 150
		if _open_tick(w) > 0:
			got += 1
	check_eq(got, 2, "due parate, due passano")


func test_lo_scatto_attraversa() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "doppio")
	while e.boss.attack == "doppio" or not e.boss.pulses.is_empty():
		w.player.x = 200
		w.player.y = 160
		w.player.state = "dash"
		w.player.invuln = 0
		var hp: float = w.player.hp
		Timpanista.update(w, e, e.boss, e.boss.def())
		check_eq(w.player.hp, hp, "in scatto non ferisce")
		w.player.state = "idle"
		tick(w)


func test_il_tonfo_resta_nel_mezzo() -> void:
	for x: float in [24.0, 240.0, 456.0]:
		var r := _fight()
		var w: World = r[0]
		var e: Enemy = r[1]
		w.player.x = x
		w.player.y = 245
		_start(w, e, "tonfo")
		while e.boss.attack == "tonfo":
			tick(w)
		check(e.x >= 120 and e.x <= 360 and e.y >= 90 and e.y <= 220, "atterra a %.0f, %.0f" % [e.x, e.y])


func test_rullata_in_crescendo() -> void:
	var r := _fight()
	var w: World = r[0]
	_start(w, r[1], "rullata")
	var n := 0
	while r[1].boss.attack == "rullata":
		tick(w)
		if r[1].state == "windup":
			check(w.projectiles.is_empty(), "niente note durante l'avviso")
		n = maxi(n, w.projectiles.filter(func(q): return not q.friendly and not q.dead).size())
	check(n <= 36 and n >= 30, "otto, dodici, sedici (%d)" % n)


func test_dopo_la_morte_niente_colpi() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "doppio")
	for i in 60:
		tick(w)
	e.hp = 0
	e.dead = true
	var lost := 0.0
	for i in 200:
		w.player.x = 200
		lost += _open_tick(w)
	check_eq(lost, 0.0, "silenzio")
