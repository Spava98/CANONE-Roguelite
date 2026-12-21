extends TestCase
## La simulazione completa gira: una run si crea, avanza e si salva/riprende.


func _bot_input(w: World, t: int) -> InputFrame:
	var inp := InputFrame.new()
	var p := w.player
	# Bot semplice: punta il nemico più vicino, gira in cerchio, attacca e scatta a ritmo.
	var best = null
	var bd := INF
	for e in w.enemies:
		var d := MathX.hypot(e.x - p.x, e.y - p.y)
		if d < bd:
			bd = d
			best = e
	if best != null:
		var dx: float = best.x - p.x
		var dy: float = best.y - p.y
		var m := maxf(0.001, MathX.hypot(dx, dy))
		inp.aim_x = dx / m
		inp.aim_y = dy / m
		inp.move_x = -inp.aim_y if bd < 40 else inp.aim_x
		inp.move_y = inp.aim_x if bd < 40 else inp.aim_y
	elif w.cleared:
		inp.move_y = -1
	inp.attack_pressed = t % 9 == 0
	inp.attack_held = true
	inp.dash_pressed = t % 70 == 0
	inp.special_pressed = t % 200 == 0
	inp.interact_pressed = t % 30 == 0
	inp.choose = 0 if w.phase == "choice" or w.phase == "event" else -1
	return inp


func test_run_steps() -> void:
	for weapon in GameData.WEAPON_IDS:
		var w := World.new("CANONE", {"weapon": weapon})
		check(w.enemies.is_empty(), "%s: stanza iniziale vuota prima delle ondate" % weapon)
		for t in 3000:
			w.step(_bot_input(w, t))
			w.events.clear()
			if w.over:
				break
		check(w.tick > 0, "%s: la simulazione avanza" % weapon)
		print("    %s: tick %d, stanze %d, uccisioni %d, vita %.0f, fase %s" % [weapon, w.tick, w.rooms_cleared, w.kills, w.player.hp, w.phase])


func test_deterministic() -> void:
	var a := World.new("DET1")
	var b := World.new("DET1")
	for t in 1500:
		a.step(_bot_input(a, t))
		b.step(_bot_input(b, t))
	check_eq(a.state_hash(), b.state_hash(), "stesso seed, stessi input, stesso stato")


func test_boss_room() -> void:
	var w := World.new("BOSS1")
	w.enter_node(w.debug_boss_room())
	check(w.boss != null, "il boss compare")
	for t in 2400:
		w.step(_bot_input(w, t))
		w.events.clear()
		if w.over or w.boss == null or w.boss.dead:
			break
	check(w.tick > 0, "il boss combatte")
	print("    boss: tick %d, vita boss %.0f, fase %d" % [w.tick, w.boss.hp if w.boss else 0.0, w.boss.boss.phase if w.boss else 0])


func test_checkpoint_roundtrip() -> void:
	var w := World.new("SAVE1")
	for t in 900:
		w.step(_bot_input(w, t))
	var cp: Dictionary = JSON.parse_string(JSON.stringify(w.checkpoint))
	var r := World.new("SAVE1")
	check(r.restore(cp), "il salvataggio si riprende")
	check_eq(r.node.id, w.node.id, "stessa stanza")


## Pulisce la stanza di adesso e aspetta che la ricompensa cada.
func _clear(w: World) -> void:
	w.debug_clear_room()
	for i in 80:
		w.step(InputFrame.new())
		w.events.clear()
		if w.cleared and w.pickups.all(func(p): return p.t > 20):
			break


## Mette l'eroe contro una porta e fa un passo.
func _walk_into(w: World, d: Dictionary) -> void:
	w.player.x = d.x
	w.player.y = d.y
	w.step(InputFrame.new())
	w.events.clear()


func test_porta_scelta_e_backtracking() -> void:
	var w := World.new("INDIETRO")
	_clear(w)
	check(w.cleared, "stanza iniziale pulita")
	var left := w.pickups.filter(func(p): return p.kind != "note").size()
	check(left > 0, "ricompensa a terra")
	var fresh := w.doors.filter(func(d): return int(d.nodeId) < 0)
	check(fresh.size() >= 2, "la stanza iniziale ha almeno due porte")
	check(fresh.all(func(d): return d.offer != ""), "ogni porta mostra il suo tipo")
	var door: Dictionary = fresh[1]
	var want: String = door.offer
	_walk_into(w, door)
	check(int(w.node.id) > 0, "stanza nuova, senza pannello")
	check_eq(w.map.lastKinds[-1], want, "la stanza annunciata dalla porta")
	check_eq(int(w.map.choices), 1, "una scelta fatta")
	_clear(w)
	var back: Dictionary = w.doors.filter(func(d): return int(d.nodeId) == 0)[0]
	_walk_into(w, back)
	check_eq(int(w.node.id), 0, "di nuovo nella stanza iniziale")
	check_eq(w.doors.filter(func(d): return int(d.nodeId) < 0).size(), 0, "le altre porte si sono chiuse")
	check_eq(w.map.ghosts.size(), fresh.size() - 1, "le stanze scartate sono sbarrate")
	check(w.cleared and w.enemies.is_empty() and w.room_waves.is_empty(), "resta pulita")
	check_eq(w.pickups.filter(func(p): return p.kind != "note").size(), left, "il bottino è ancora a terra")
	check(w.offer_log[-1].begins_with("back:"), "ritorno registrato")
	# Il salvataggio (v2) tiene la mappa e lo stato delle stanze anche dopo un giro in JSON.
	var cp = JSON.parse_string(JSON.stringify(w.checkpoint))
	var r := World.new("INDIETRO")
	check(r.restore(cp), "ripreso")
	check_eq(int(r.node.id), 0, "stessa stanza")
	check_eq(r.pickups.filter(func(p): return p.kind != "note").size(), left, "bottino ripreso")
	check_eq(MapGen.map_hash(r.map), MapGen.map_hash(w.map), "stessa mappa")


func test_oggetti_lasciati_sulla_mappa() -> void:
	const Hud := preload("res://game/hud.gd")
	var w := World.new("INDIETRO")
	_clear(w)
	var start: Dictionary = w.map.nodes[0]
	check_eq(Hud.left_behind(w, start), "", "la stanza in cui sei non si segnala")
	_walk_into(w, w.doors.filter(func(d): return int(d.nodeId) < 0)[0])
	check_eq(Hud.left_behind(w, start), "relic", "reliquia lasciata")
	# Anche dopo un salvataggio.
	var r := World.new("INDIETRO")
	check(r.restore(JSON.parse_string(JSON.stringify(w.checkpoint))), "ripreso")
	check_eq(Hud.left_behind(r, r.map.nodes[0]), "relic", "segnalata dopo la ripresa")
	# Si torna, si raccoglie, si esce: niente più segno.
	_clear(w)
	_walk_into(w, w.doors.filter(func(d): return int(d.nodeId) == 0)[0])
	for i in 30:
		w.step(InputFrame.new())
	for pk in w.pickups.duplicate():
		w.player.x = pk.x
		w.player.y = pk.y
		w.step(InputFrame.new())
	_walk_into(w, w.doors.filter(func(d): return int(d.nodeId) > 0)[0])
	check(int(w.node.id) > 0, "uscito di nuovo")
	check_eq(Hud.left_behind(w, start), "", "raccolta, il segno sparisce")
	# L'attivo scambiato resta a terra e si segnala.
	_clear(w)
	_walk_into(w, w.doors.filter(func(d): return int(d.nodeId) == 0)[0])
	w.set_partitura(GameData.PARTITURE[0].id)
	w.set_partitura(GameData.PARTITURE[1].id)
	_walk_into(w, w.doors.filter(func(d): return int(d.nodeId) > 0)[0])
	check_eq(Hud.left_behind(w, start), "score", "attivo scambiato lasciato a terra")
	# Negozio: conta un banco non comprato, non il cambio merce.
	var shop := w.debug_room("shop")
	shop.state = {"pickups": [], "pedestals": [{"kind": "reroll", "relic": null, "sold": false}, {"kind": "relic", "relic": "corona", "sold": true}, {"kind": "heal", "relic": null, "sold": false}]}
	check_eq(Hud.left_behind(w, shop), "heal", "cura non comprata")
	shop.state.pedestals[2].sold = true
	check_eq(Hud.left_behind(w, shop), "", "comprato tutto")
	# Una stanza segreta si segnala sulla stanza con la crepa.
	start.state.pickups = []
	start.secretId = shop.id
	shop.state.pickups = [{"kind": "note", "dead": false}]
	check_eq(Hud.left_behind(w, start), "notes", "resti nella segreta")


func test_stanza_grande() -> void:
	var w := World.new("GRANDE")
	var n := {}
	for i in 40:
		var m := MapGen.generate("GRANDE%d" % i)
		w.map = MapGen.autoplay(m)
		for x in w.map.nodes:
			if x.size == [2, 2]:
				n = x
		if not n.is_empty():
			break
	check(not n.is_empty(), "una stanza 2×2")
	if n.is_empty():
		return
	w.enter_node(n, n.doors[0])
	check_eq(w.ax1, 960.0 - 16.0, "arena larga due celle")
	check_eq(w.ay1, 540.0 - 16.0, "arena alta due celle")
	check(w.room_waves.size() >= 3, "ondate in più")
	for i in 600:
		w.player.invuln = 9999
		w.step(_bot_input(w, i))
		w.events.clear()
		check(w.player.x >= w.ax0 and w.player.x <= w.ax1 and w.player.y >= w.ay0 and w.player.y <= w.ay1, "dentro l'arena")
		check(w.enemies.all(func(e): return e.x >= w.ax0 - 1 and e.x <= w.ax1 + 1), "nemici dentro")


## Mai lo stesso oggetto due volte: stanze con due ricompense e oggetti lasciati in una stanza vecchia.
func test_niente_oggetti_doppi() -> void:
	var w := World.new("DOPPI")
	_clear(w)
	for i in 60:
		w.pickups.clear()
		w.node.reward = "timbro"
		w.node.timbro = "ottoni"
		for k in 4:
			w._spawn_reward()
		var ids := w.pickups.filter(func(p): return p.relic != null).map(func(p): return p.relic)
		for id in ids:
			check_eq(ids.count(id), 1, "%s una volta sola a terra" % id)
	# Una reliquia rimasta in un'altra stanza non torna fra le offerte.
	w.pickups.clear()
	var left: String = GameData.RELICS[0].id
	var other := {"id": 999, "state": {"pickups": [{"dead": false, "relic": left}], "pedestals": []}}
	w.map.nodes.append(other)
	check(w.waiting_items().has(left), "quella lasciata indietro è contata")
	other.state.pickups[0].dead = true
	check(not w.waiting_items().has(left), "presa, non conta più")


## Scambiando l'attivo, quello di prima resta a terra e si può riprendere (anche tornando nella stanza).
func test_attivo_scambiato_resta_a_terra() -> void:
	var w := World.new("SCAMBIO")
	_clear(w)
	w.pickups.clear()
	w.set_partitura("coda")
	check(w.pickups.is_empty(), "il primo attivo non lascia niente")
	w.player.x = 240
	w.player.y = 170
	w.reward_pos = {"x": 240.0, "y": 170.0}
	w._add_pickup("score", 0, "tremolo")
	var none := InputFrame.new()
	for i in 60:
		w.step(none)
		w.events.clear()
	check_eq(w.partitura, "tremolo", "preso il nuovo")
	var on_floor := func() -> Array: return w.pickups.filter(func(p): return not p.dead and p.kind == "score")
	check_eq(on_floor.call().map(func(p): return p.relic), ["coda"], "il vecchio è a terra, e fermandosi lì non si riscambia")
	check_eq([on_floor.call()[0].x, on_floor.call()[0].y], [240.0, 170.0], "dove stava il nuovo")
	# Ci si allontana e si torna: si riprende il vecchio e si lascia l'altro.
	w.player.x = 300
	for i in 25:
		w.step(none)
	w.player.x = 240
	w.player.y = 170
	w.step(none)
	check_eq(w.partitura, "coda", "ripreso il vecchio")
	check_eq(on_floor.call().map(func(p): return p.relic), ["tremolo"], "adesso a terra c'è l'altro")
	# Cambiando stanza resta lì, la mappa lo segnala, e il salvataggio lo tiene.
	_walk_into(w, w.doors.filter(func(d): return int(d.nodeId) < 0)[0])
	check_eq(Hud.left_behind(w, w.map.nodes[0]), "score", "segnato sulla mappa")
	var r := World.new("SCAMBIO")
	check(r.restore(JSON.parse_string(JSON.stringify(w.checkpoint))), "ripreso")
	check(r.map.nodes[0].state.pickups.any(func(p): return p.relic == "tremolo"), "salvato con la stanza")
	# Uno uguale a quello in mano non si raccoglie.
	r.pickups.clear()
	r.set_partitura("coda")
	r.pickups.clear()
	r.reward_pos = {"x": r.player.x, "y": r.player.y}
	r._add_pickup("score", 0, "coda")
	for i in 30:
		r._update_pickups()
	check(not r.pickups[0].dead, "il doppione resta a terra")


## Anche la Partitura di un evento lascia a terra quella di prima.
func test_attivo_da_evento_lascia_il_vecchio() -> void:
	var w := World.new("EVENTO")
	w.pickups.clear()
	w.set_partitura("coda")
	RunEvents.apply_outcomes(w, [{"kind": "partitura"}])
	check(w.partitura != "coda", "Partitura nuova")
	check(w.pickups.any(func(p): return p.kind == "score" and p.relic == "coda"), "la vecchia è a terra")
