extends TestCase
## Chiavi di violino (docs/plan/mappa-esplorabile.md): la Bottega sta dietro una porta chiusa a chiave.


func _offers(m: Dictionary) -> Array:
	return MapGen.frontier(m).map(func(g): return MapGen.door_options(m, m.nodes[g[0]], g[1])[0])


func _clear(w: World) -> void:
	w.debug_clear_room()
	for i in 80:
		w.step(InputFrame.new())
		w.events.clear()


## Spinge l'eroe contro una porta per un passo e ritorna gli eventi.
func _push(w: World, d: Dictionary) -> Array:
	w.player.x = d.x
	w.player.y = d.y
	w.events.clear()
	w.step(InputFrame.new())
	return w.events.map(func(e): return e.type)


## Apre con la chiave ed entra, spingendo per tutta l'apertura.
func _open(w: World, d: Dictionary) -> void:
	for i in World.UNLOCK_TICKS + 1:
		_push(w, d)


func _idle(w: World, ticks: int) -> void:
	w.player.x = w.cx
	w.player.y = w.cy
	for i in ticks:
		w.step(InputFrame.new())


## Un mondo fermo in una stanza pulita con una porta chiusa a chiave: [mondo, porta].
func _at_lock(prefix: String) -> Array:
	for i in 60:
		var w := World.new("%s%d" % [prefix, i])
		for k in 6:
			_clear(w)
			w.pickups.clear()
			var fresh := w.doors.filter(func(d): return int(d.nodeId) < 0)
			var locked := fresh.filter(func(d): return d.locked)
			if not locked.is_empty():
				return [w, locked[0]]
			if fresh.is_empty():
				break
			w._open_door(fresh[0])
			if w.phase != "room":
				break
	check(false, "nessuna porta chiusa a chiave trovata")
	return []


## Senza guardare le chiavi in tasca: in ogni stanza almeno una porta nuova è libera, fino al boss.
func test_sempre_una_porta_libera() -> void:
	var locks := 0
	for i in 800:
		var m := MapGen.generate("CHIAVI%d" % i, GameData.BIOMES[i % 4])
		var r := Rng.new(Rng.hash_string("CHIAVI%d::t" % i))
		for step in 40:
			if int(m.bossId) >= 0:
				break
			var offers := _offers(m)
			var free := range(offers.size()).filter(func(k): return not offers[k].get("locked", false))
			for o in offers:
				# Il Reliquiario è chiuso solo dal secondo bioma (test_stanze.gd).
				if o.kind != "reliquary":
					check_eq(o.get("locked", false), o.kind == "shop", "serratura su %s" % o.kind)
			locks += offers.size() - free.size()
			if free.is_empty():
				check(false, "CHIAVI%d: solo porte chiuse a chiave" % i)
				break
			# Metà delle mappe con 0 chiavi (solo porte libere), metà passando ovunque.
			var k: int = free[r.int_below(free.size())] if i % 8 < 4 else r.int_below(offers.size())
			var g: Array = MapGen.frontier(m)[k]
			MapGen.open_door(m, g[0], g[1])
		check(int(m.bossId) >= 0, "CHIAVI%d: si arriva al boss" % i)
	check(locks > 300, "porte chiuse a chiave: %d" % locks)


func test_la_chiave_si_consuma() -> void:
	var at := _at_lock("SERRATURA")
	if at.is_empty():
		return
	var w: World = at[0]
	var d: Dictionary = at[1]
	var here := int(w.node.id)
	w.keys = 0
	var evs := _push(w, d)
	check(evs.has("doorLocked"), "senza chiave: avviso")
	check_eq(int(w.node.id), here, "senza chiave non si passa")
	check(not _push(w, d).has("doorLocked"), "l'avviso non si ripete a ogni tick")
	w.keys = 2
	check(_push(w, d).has("doorUnlock"), "con la chiave si apre")
	# Continuando a spingere: la porta blocca fino alla fine dell'apertura, poi si passa senza rilasciare.
	for i in World.UNLOCK_TICKS - 1:
		check(not _push(w, d).has("doorUnlock"), "una sola apertura")
		check_eq(int(w.node.id), here, "bloccata al tick %d" % i)
	_push(w, d)
	check(int(w.node.id) != here, "stanza nuova ad apertura finita")
	check(w.doors.all(func(q): return q.opening == 0), "l'apertura non si ripete nella stanza nuova")
	check_eq(w.keys, 1, "una chiave consumata")
	# Avanti e indietro: la porta resta aperta, senza altre chiavi.
	var inside := int(w.node.id)
	w.keys = 0
	w.cleared = true
	_push(w, w.doors.filter(func(q): return int(q.nodeId) == here)[0])
	check_eq(int(w.node.id), here, "tornato indietro")
	_push(w, w.doors.filter(func(q): return int(q.nodeId) == inside)[0])
	check_eq(int(w.node.id), inside, "la porta è rimasta aperta")


func test_scorta_del_negozio() -> void:
	var w := World.new("SCORTA")
	w.enter_node(w.debug_room("shop"))
	var ped: Dictionary = w.pedestals.filter(func(p): return p.kind == "key")[0]
	w.notes = 1000
	var had := w.keys
	var inp := InputFrame.new()
	for i in World.KEY_STOCK + 3:
		w.player.x = ped.x
		w.player.y = ped.y
		w._interact()
	check_eq(w.keys, had + World.KEY_STOCK, "solo la scorta")
	check(ped.sold, "banco vuoto")
	check_eq(w.notes, 1000 - World.KEY_STOCK * int(ped.price), "pagate solo quelle comprate")


func test_caduta_a_fine_stanza() -> void:
	var drops := 0
	for i in 200:
		var w := World.new("CADUTA%d" % i)
		w._drop_key()
		drops += w.pickups.filter(func(p): return p.kind == "key").size()
	check(drops > 15 and drops < 50, "circa il 15%%: %d su 200" % drops)
	var b := World.new("CADUTA")
	b.node.kind = "miniboss"
	b._drop_key()
	check_eq(b.pickups.size(), 1, "il mini-boss la lascia sempre")
	b.pickups[0].t = 30
	b.player.x = b.pickups[0].x
	b.player.y = b.pickups[0].y
	b._update_pickups()
	check_eq(b.keys, World.START_KEYS + 1, "raccolta")


func test_salvataggio() -> void:
	var at := _at_lock("SALVA")
	if at.is_empty():
		return
	var w: World = at[0]
	w.reward_pos = {"x": w.cx, "y": w.cy}
	w._add_pickup("key", 1)
	w.keys = 3
	var id := int(w.node.id)
	_open(w, at[1])
	check_eq(preload("res://game/hud.gd").left_behind(w, w.map.nodes[id]), "key", "chiave lasciata: sulla mappa")
	var cp = JSON.parse_string(JSON.stringify(w.checkpoint))
	var r := World.new(w.seed_text)
	check(r.restore(cp), "ripreso")
	check_eq(r.keys, 2, "chiavi riprese")
	check_eq(MapGen.map_hash(r.map), MapGen.map_hash(w.map), "stessa mappa")
	cp.erase("keys")
	check(r.restore(cp), "salvataggio di prima delle chiavi")
	check_eq(r.keys, World.START_KEYS, "chiavi iniziali")


## Ci si allontana durante l'apertura: la porta si apre lo stesso e resta aperta, anche tornando da un'altra stanza
## e riprendendo la run salvata, senza altre chiavi.
func test_aperta_e_lasciata() -> void:
	var at := _at_lock("LASCIATA")
	if at.is_empty():
		return
	var w: World = at[0]
	var here := int(w.node.id)
	var index := int(at[1].index)
	w.keys = 1
	_push(w, at[1])
	_idle(w, World.UNLOCK_TICKS + 5)
	check_eq(int(w.node.id), here, "ancora qui")
	check(not w.doors.any(func(q): return q.locked and int(q.index) == index), "aperta")
	var olds := w.doors.filter(func(q): return int(q.nodeId) >= 0)
	check(not olds.is_empty(), "una porta per tornare indietro")
	if not olds.is_empty():
		_push(w, olds[0])
		var before := int(w.node.id)
		check(before != here, "tornato indietro")
		var r := World.new(w.seed_text)
		check(r.restore(JSON.parse_string(JSON.stringify(w.checkpoint))), "ripreso")
		for v in [w, r]:
			check_eq(v.keys, 0, "chiave spesa")
			v.cleared = true
			_push(v, v.doors.filter(func(q): return int(q.nodeId) == here)[0])
			var d: Dictionary = v.doors.filter(func(q): return int(q.index) == index)[0]
			check(not d.locked, "ancora aperta")
			_push(v, d)
			check(int(v.node.id) != here and int(v.node.id) != before, "si passa subito, senza chiave")
			check_eq(v.keys, 0, "nessun'altra chiave")


## Aperta una porta a chiave, se ne prende un'altra: quella aperta si chiude come tutte le scartate, chiave persa.
func test_aperta_e_scartata() -> void:
	var at := _at_lock("SCARTATA")
	if at.is_empty():
		return
	var w: World = at[0]
	var old: Dictionary = w.node
	w.keys = 1
	_push(w, at[1])
	_push(w, w.doors.filter(func(q): return int(q.nodeId) < 0 and int(q.index) != int(at[1].index) and not q.locked)[0])
	check(int(w.node.id) != int(old.id), "si passa dall'altra porta anche durante l'apertura")
	check(old.doors[at[1].index].get("closed", false), "la porta aperta si chiude")
	check_eq(w.keys, 0, "chiave persa")


## Il bot aspetta davanti alla porta e poi entra.
func test_bot_aspetta() -> void:
	var at := _at_lock("BOT")
	if at.is_empty():
		return
	var w: World = at[0]
	var here := int(w.node.id)
	w.keys = 1
	for d in w.node.doors:
		if int(d.to) < 0 and w.node.doors.find(d) != int(at[1].index):
			d.dead = true
	w.doors = w._build_doors(w.node)
	var bot := Bot.new(Bot.AGGRESSIVE)
	var waited := 0
	for i in 1200:
		w.step(bot.input(w))
		if w.doors.any(func(q): return q.opening > 0):
			waited += 1
		if int(w.node.id) != here:
			break
	check(int(w.node.id) != here, "il bot entra")
	check_eq(waited, World.UNLOCK_TICKS, "dopo tutta l'apertura")
