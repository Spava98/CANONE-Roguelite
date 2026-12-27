extends SimCase
## Il Gran Bibliotecario (docs/plan/boss-redesign.md §14): corridoi, cerchi che zittiscono anche lui, libro, lampada, righe.

const ID := "bibliotecario"


func _fight(phase := 1, voices := 0, weapon := "diapason") -> Array:
	var w := World.new("SALA", {"mode": "sandbox", "biome": 2, "voices": voices, "weapon": weapon})
	w._apply_layout("boss_bibliotecario", false, true)
	w.silences.clear()
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 240, 92)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	w.player.x = 240
	w.player.y = 236
	for i in range(1, phase):
		e.hp = e.max_hp * (float(def.phases[i].at) - 0.01)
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


func _start(w: World, e: Enemy, id: String) -> void:
	e.boss.attack = ""
	e.boss.chain = id
	e.boss.next = 1
	e.boss.spent = 0
	tick(w)
	check_eq(e.boss.attack, id, "attacco in corso")
	tick(w)


func _strike(w: World, k: Enemy, amount := 30.0) -> void:
	Combat.hit_enemy(w, k, {"amount": amount, "src": -1, "dx": 1.0, "dy": 0.0, "knock": 60.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "weapon", "depth": 0})


func _off(e: Enemy) -> float:
	var q := Bibliotecario.aisle(e.boss.def(), e.x, e.y)
	return MathX.hypot(q[0] - e.x, q[1] - e.y)


func test_resta_nei_corridoi() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	var bad := 0.0
	var far := 0.0
	for spot: Array in [[60, 140], [240, 230], [430, 150], [240, 60], [60, 230], [420, 70]]:
		for i in 420:
			e.boss.next = 60
			_put(w, spot[0], spot[1])
			var x := e.x
			var y := e.y
			tick(w)
			bad = maxf(bad, _off(e))
			far = maxf(far, MathX.hypot(e.x - x, e.y - y))
	check(bad < 0.6, "fuori dai corridoi di %.2f" % bad)
	check(far <= 36 / 60.0 + 0.01, "passo di %.2f px" % far)


func test_il_cerchio_lo_zittisce_una_volta_per_ciclo() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.slot = 1
	_put(w, 240, 180)
	_start(w, e, "zitto")
	check_eq(e.boss.circles.size(), 1, "un cerchio")
	var s: Dictionary = e.boss.circles[0]
	check(MathX.hypot(e.x - s.x, e.y - s.y) > s.r + 6, "nasce con lui fuori")
	var n := 0
	while e.boss.mute == 0 and n < 330:
		_put(w, 240, 246)
		if e.boss.attack == "" and e.boss.next < 5:
			e.boss.next = 40
		tick(w)
		n += 1
	check(n < 330, "ci entra seguendoti (dopo %d tick)" % n)
	check_eq(e.boss.attack, "", "attacco interrotto")
	var still := [e.x, e.y]
	for i in 58:
		tick(w)
	check_eq([e.x, e.y], still, "fermo")
	tick(w)
	tick(w)
	tick(w)
	check(not w.is_silenced(s.x, s.y), "il cerchio si consuma")
	# Stesso ciclo: un altro cerchio addosso non lo ferma.
	e.boss.slot = 3
	var again := {"x": e.x, "y": e.y, "r": 52.0, "period": 0, "offset": 0, "from": w.tick, "until": w.tick + 60}
	w.silences.append(again)
	e.boss.circles.append(again)
	for i in 20:
		e.boss.next = 60
		tick(w)
	check_eq(e.boss.mute, 0, "una volta per ciclo")
	e.boss.slot = 5
	tick(w)
	check(e.boss.mute > 0, "nel ciclo dopo sì")


func test_mai_piu_di_due_cerchi() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.heard = 0
	for k in 4:
		_put(w, 100 + k * 80, 220)
		e.boss.slot = 1
		_start(w, e, "zitto2")
		var alive := w.silences.filter(func(s): return w.tick < s.until)
		check(alive.size() <= 2, "%d cerchi" % alive.size())
		for i in 70:
			tick(w)


func _seize(voices: int) -> Array:
	var r := _fight(2, voices)
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.heard = 0
	e.boss.slot = 1
	_put(w, 240, 236)
	for i in 200:
		e.boss.next = 60
		tick(w)
	_start(w, e, "confisca")
	for i in 50:
		tick(w)
	check(e.boss.book != null, "il libro c'è")
	return r


func test_il_libro_rotto_rende_la_voce() -> void:
	var r := _seize(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	var k: Enemy = e.boss.book
	check_eq(w.voices.filter(func(v): return v.stolen_by == k.id).size(), 1, "una Voce sola")
	check(not Bibliotecario.sealed(e.boss), "niente sigillo")
	check(MathX.hypot(k.x - w.player.x, k.y - w.player.y) >= 90, "lontano da te")
	check(not w.seen_enemies.has("libro"), "non entra nel codex")
	var hp := e.hp
	for i in 3:
		check(e.boss.book != null, "intero dopo %d colpi" % i)
		_strike(w, k, 500.0)
		for t in 12:
			e.boss.next = 60
			tick(w)
	check(e.boss.book == null, "rotto al terzo colpo, forte o debole che sia")
	check(w.voices.all(func(v): return v.stolen_by == 0), "la Voce torna")
	check(absf((hp - e.hp) - e.max_hp * 0.03) < 2, "gli costa il 3%% (%.0f)" % (hp - e.hp))
	check(not w.enemies.has(k), "il libro sparisce")


func test_ogni_strumento_rompe_il_libro() -> void:
	for wp in GameData.WEAPON_IDS:
		# Da sotto e di lato: il banco non deve fermare i colpi, e il libro non deve scivolare via.
		for from in [Vector2(0, 26), Vector2(34, 0)]:
			var r := _fight(2, 0, wp)
			var w: World = r[0]
			var e: Enemy = r[1]
			check_eq(w.weapon.id, wp, "Strumento")
			_start(w, e, "confisca")
			for i in 50:
				tick(w)
			var k: Enemy = e.boss.book
			var at := Vector2(k.x, k.y)
			for i in 300:
				if e.boss.book == null:
					break
				e.boss.next = 60
				e.x = 240.0
				e.y = 208.0
				_put(w, at.x + from.x, at.y + from.y)
				var f := InputFrame.new()
				f.aim_x = -signf(from.x)
				f.aim_y = -signf(from.y)
				f.aim_dist = from.length()
				f.attack_held = true
				f.attack_pressed = i % 4 == 0
				f.special_pressed = wp == "campane" and i % 40 == 20
				w.player.invuln = 999
				w.step(f)
				check(Vector2(k.x, k.y).distance_to(at) < 0.01, "%s: resta sul banco" % wp)
			check(e.boss.book == null, "%s da %s: rotto in 5 secondi (colpi %d)" % [wp, from, e.boss.book_hits])


func test_la_voce_torna_comunque() -> void:
	# Tempo scaduto.
	var r := _seize(1)
	var w: World = r[0]
	var e: Enemy = r[1]
	var hp := e.hp
	for i in 480:
		e.boss.next = 60
		tick(w)
	check(e.boss.book == null and w.voices[0].stolen_by == 0, "si riapre da solo")
	check_eq(e.hp, hp, "senza danno")
	# Cambio di fase.
	r = _seize(1)
	w = r[0]
	e = r[1]
	e.hp = e.max_hp * 0.29
	tick(w)
	check(e.boss.phase == 3 and w.voices[0].stolen_by == 0 and e.boss.circles.is_empty(), "torna al cambio 2")
	# Morte.
	r = _seize(1)
	w = r[0]
	e = r[1]
	e.hp = 1
	_strike(w, e, 500.0)
	check(e.dead and w.voices[0].stolen_by == 0, "torna alla sua morte")
	tick(w)
	check(w.enemies.is_empty(), "sala vuota")


func test_senza_voci_il_sigillo() -> void:
	var r := _seize(0)
	var w: World = r[0]
	var e: Enemy = r[1]
	check(Bibliotecario.sealed(e.boss), "sigillo")
	var hp := e.hp
	_strike(w, e, 100.0)
	var half := hp - e.hp
	_strike(w, e.boss.book)
	for n in 2:
		for i in 8:
			tick(w)
		_strike(w, e.boss.book)
	tick(w)
	check(not Bibliotecario.sealed(e.boss), "rotto")
	hp = e.hp
	_strike(w, e, 100.0)
	check(absf((hp - e.hp) - half * 2) < 1.5, "con il sigillo la metà (%.0f e %.0f)" % [half, hp - e.hp])


func test_dietro_il_banco_la_lampada_non_arriva() -> void:
	var def: Dictionary = GameData.BOSSES[ID]
	check(Bibliotecario.shaded(def, 240, 146, 400, 208), "dietro il banco")
	check(not Bibliotecario.shaded(def, 240, 146, 300, 166), "davanti")
	check(not Bibliotecario.shaded(def, 240, 146, 240, 230), "nel corridoio")
	for spot: Array in [[400, 208, false], [240, 236, true]]:
		var r := _fight(2)
		var w: World = r[0]
		var e: Enemy = r[1]
		e.x = 240
		e.y = 146
		_put(w, spot[0], spot[1])
		_start(w, e, "ronda")
		var lost := 0.0
		while e.boss.attack == "ronda":
			_put(w, spot[0], spot[1])
			lost += _open_tick(w)
		check_eq(lost > 0, spot[2], "a %s: %.0f" % [str(spot), lost])
		check_eq(e.boss.spent, 60, "la lampada fuma")


func test_la_riga_ripassa_uguale_e_vicina() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	check(MathX.hypot(e.x - 240, e.y - 146) < 0.6, "al centro")
	for seed_x: float in [30.0, 240.0, 440.0]:
		_put(w, seed_x, 236)
		_start(w, e, "grido")
		var before := seed_x
		var all := []
		var seen := {}
		while e.boss.attack == "grido":
			tick(w)
			for q in e.boss.rows:
				seen[q.t0] = q
			if w.events.any(func(ev): return ev.type == "shoutRow"):
				all.append(w.projectiles.filter(func(pr): return pr.look.begins_with("parola") and pr.y < w.ay0 + 32).map(func(pr): return roundi(pr.x)))
			w.events.clear()
		check_eq(seen.size(), 3, "tre righe")
		check_eq(all.size(), 6, "ognuna due volte")
		for t0 in seen:
			var q: Dictionary = seen[t0]
			check(absf(q.gaps[0] - before) <= 90.5, "spazio a %.0f px" % absf(q.gaps[0] - before))
			check(q.gaps.all(func(g): return g >= w.ax0 + 23 and g <= w.ax1 - 23), "spazi dentro la sala")
			before = q.gaps[0]
		# In ordine di partenza: 1, eco 1, 2, eco 2, 3, eco 3.
		for i in 3:
			check(all[i * 2].size() > 10 and all[i * 2] == all[i * 2 + 1], "la riga %d ripassa uguale" % (i + 1))
		for i in 200:
			tick(w)
			e.boss.next = 60


func test_nello_spazio_non_prende() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_put(w, 150, 236)
	_start(w, e, "grido")
	var g: float = e.boss.rows[0].gaps[0]
	var lost := 0.0
	var ended := int(e.boss.rows[0].at) + 60 + 168
	# Solo la prima riga e la sua eco: le altre hanno altri spazi.
	while w.tick < ended:
		_put(w, g, 236)
		e.boss.rows = e.boss.rows.slice(0, 1)
		lost += _open_tick(w)
	check_eq(lost, 0.0, "fermo nello spazio, tutte e due le volte")


func test_in_fase_tre_niente_silenzio() -> void:
	var r := _fight(3, 2)
	var w: World = r[0]
	var e: Enemy = r[1]
	var bad := 0
	for i in 1500:
		_put(w, 60, 236)
		tick(w)
		bad += 0 if w.silences.filter(func(s): return w.tick < s.until).is_empty() and e.boss.book == null else 1
	check_eq(bad, 0, "voci sempre accese")


func test_catalogo_al_massimo_tre() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	e.boss.heard = 0
	for k in 3:
		e.boss.slot = 1
		_start(w, e, "catalogo")
		for i in 90:
			_put(w, 60, 240)
			tick(w)
		check(w.enemies.filter(func(o): return o.parent_id == e.id).size() <= 3, "tarli")


func test_scontro_intero_col_bot() -> void:
	var w := World.new("SALA2", {"biome": 2, "voices": 1})
	var n := w.debug_boss_room()
	n.boss = ID
	n.template = GameData.BOSSES[ID].room
	w.enter_node(n)
	w.boss.max_hp = 6000  # Senza oggetti: qui conta che le fasi scorrano, la durata si tara a parte.
	w.boss.hp = 6000
	check_eq(RoomEnv.template(w), "boss_bibliotecario", "la sua sala")
	var bot := Bot.new()
	var phases := {}
	for i in 14000:
		if w.boss == null or w.boss.dead:
			break
		phases[w.boss.boss.phase] = true
		w.player.hp = w.player.max_hp
		w.step(bot.input(w))
		w.events.clear()
		check(w.projectiles.size() < 140, "proiettili")
	check_eq(phases.keys(), [1, 2, 3], "tre fasi")
	check(w.boss == null or w.boss.dead, "cade")
	check(w.voices.all(func(v): return v.stolen_by == 0), "tutte le Voci libere")
