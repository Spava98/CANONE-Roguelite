extends SimCase
## Il Sagrato rifatto (docs/plan/sagrato-art.md): sala, stazioni, campana, progressi e scorciatoia.


func _hub() -> World:
	return World.new("SAGRATO", {"mode": "hub"})


func _view() -> SagratoView:
	var v := SagratoView.new()
	var layers := {}
	for k in ["floor", "props_add"]:
		layers[k] = Node2D.new()
	v.setup(layers)
	v.set_meta("layers", layers)
	return v


func _free(v: SagratoView) -> void:
	for n in v.get_meta("layers").values():
		n.free()


func _pass(v: SagratoView, w: World, seconds: float) -> void:
	for i in int(seconds * 30):
		v.update(1.0 / 30.0, w, Vector2.ZERO)


## Dalla partenza si arriva camminando a ogni stazione, in fretta, e lì E funziona.
func test_stazioni_raggiungibili_a_piedi() -> void:
	var goals: Array = GameData.HUB.HUB_NPCS.map(func(n): return {"id": n.id, "x": n.x, "y": n.y + 20})
	goals.append({"id": "portal", "x": GameData.HUB.HUB_PORTAL.x, "y": GameData.HUB.HUB_PORTAL.y + 6})
	for g in goals:
		var w := _hub()
		var ticks := 0
		while ticks < 900:
			var d := Vector2(g.x - w.player.x, g.y - w.player.y)
			if (w.near_portal() if g.id == "portal" else w.near_npc() == g.id):
				break
			d = d.normalized()
			w.step(frame({"moveX": d.x, "moveY": d.y}))
			ticks += 1
		check(ticks < 300, "%s: si arriva a piedi in meno di 5 secondi (%d tick)" % [g.id, ticks])
		w.events.clear()
		w.step(frame({"interactPressed": true}))
		check(w.events.any(func(e): return e.type == ("descend" if g.id == "portal" else "talk")), "%s: E funziona" % g.id)


## I contrabbassi di prova: ogni Strumento li colpisce davvero, non si muovono, non muoiono e non fanno niente.
func test_manichini() -> void:
	for id in GameData.WEAPON_IDS:
		var w := World.new("SAGRATO", {"mode": "hub", "weapon": id})
		check_eq(w.enemies.size(), GameData.HUB_GD.DUMMIES.size(), "%s: i manichini ci sono" % id)
		var home := w.enemies.map(func(e): return Vector2(e.x, e.y))
		for e in w.enemies:
			check(SagratoView.in_water(e.x, e.y + e.def.radius), "stanno nella vasca")
		var t: Enemy = w.enemies[1]
		w.player.x = t.x
		w.player.y = t.y + 18
		var hits := 0
		for i in 400:
			w.step(frame({"aimX": 0.0, "aimY": -1.0, "aimDist": 18.0, "attackHeld": true, "attackPressed": i % 20 == 0, "specialPressed": id == "campane" and i % 90 == 5}))
			hits += w.events.filter(func(e): return e.type == "hit").size()
			w.events.clear()
		check(hits >= 3, "%s: colpisce (%d)" % [id, hits])
		check_eq(w.enemies.map(func(e): return Vector2(e.x, e.y)), home, "%s: restano al loro posto" % id)
		check_eq([w.kills, w.phase, w.player.hp], [0, "room", w.player.max_hp], "%s: nessuno si fa male" % id)


func test_camera_dentro_la_sala() -> void:
	var w := _hub()
	for p in [Vector2(w.ax0, w.ay0), Vector2(w.ax1, w.ay0), Vector2(w.ax0, w.ay1), Vector2(w.ax1, w.ay1), Vector2(480, 330)]:
		var c := SagratoView.camera(w, p)
		check(c.x >= 0 and c.x <= 480 and c.y >= 0 and c.y <= 210, "la camera non esce dalla sala (%s)" % c)
		check(p.x >= c.x and p.x <= c.x + 480 and p.y > c.y + 30 and p.y < c.y + 265, "l'eroe si vede (%s)" % p)


## La Campanara suona finché nessuno le parla; se le si parla la campana si ferma, poi ricomincia.
func test_la_campanara_suona() -> void:
	var v := _view()
	var w := _hub()
	_pass(v, w, 12)
	check(v.tolls >= 2, "suona da sola (%d rintocchi)" % v.tolls)
	var seen := {}
	for i in 90:
		v.update(1.0 / 30.0, w, Vector2.ZERO)
		seen[v.bell_frame()] = true
	check(seen.size() >= 6, "la corda si muove (%d pose)" % seen.size())
	v.talking = "campanara"
	v.paused = true
	_pass(v, w, 6)
	var before := v.tolls
	_pass(v, w, 8)
	check_eq(v.tolls, before, "mentre le si parla non suona")
	check_eq(v.bell_frame(), 4, "e la campana è ferma")
	v.talking = "maestro"
	_pass(v, w, 12)
	check(v.tolls > before, "se si parla con altri continua")
	_free(v)


## Un corista per ogni boss diverso: la seconda volta non conta.
func test_coro_un_corista_per_boss_unico() -> void:
	var order := SagratoView.choir_order()
	check_eq(order.size(), 14, "quattordici posti")
	var slots := {}
	for i in order.size():
		check(GameData.BOSSES.has(order[i]) and not GameData.BOSSES[order[i]].get("mini", false), "%s è un boss maggiore" % order[i])
		slots[order[i]] = SagratoView.choir_slot(i)
	check_eq(slots.values().min(), 0, "primo posto")
	check_eq(slots.values().max(), 13, "ultimo posto")
	var majors: Array = GameData.BOSSES.values().filter(func(b): return not b.get("mini", false))
	check_eq(majors.size(), slots.size(), "nessun boss maggiore senza posto")
	var v := _view()
	var p := Profile.new_profile()
	p.returns = Profile.all_returned()
	v.set_progress(p)
	check_eq(v.singers, 0, "all'inizio l'acqua è vuota")
	check_eq(v.pipes, 0, "e l'organo è spento")
	p.bossKills = {"organaro": 1}
	v.set_progress(p)
	var one := v.singers
	check(one != 0, "il primo boss riporta un corista")
	p.bossKills.organaro = 7
	v.set_progress(p)
	check_eq(v.singers, one, "ucciderlo di nuovo non ne aggiunge")
	for id in order:
		p.bossKills[id] = 1
	p.unlocks = GameData.UNLOCKS.map(func(u): return u.id)
	v.set_progress(p)
	check_eq(v.singers, (1 << 14) - 1, "tutti i boss, tutto il coro")
	check_eq(v.pipes, 19, "tutti gli sblocchi, tutte le canne")
	_free(v)


func test_personaggi_disegnati() -> void:
	for n in GameData.HUB.HUB_NPCS:
		if n.id != "eco":
			check(SagratoView.npc_tex(n.id, 0) != null, "%s ha la sua animazione" % n.id)
			check(SagratoView.portrait(n.id, 0) != null, "%s ha il ritratto" % n.id)
			# Ogni fotogramma del lavoro, del ritratto e di quando si gira sta dentro il foglio.
			var a: Dictionary = SagratoView._npc_ix.npc[n.id]
			var cols: int = load(SagratoView.DIR + "npc_%s.png" % n.id).get_width() / int(SagratoView._npc_ix.w)
			check(int(a.talk) + 4 <= cols and int(a.turn) + 4 <= cols, "%s: fotogrammi del dialogo" % n.id)
			var seen := {}
			for i in 400:
				var f := SagratoView.npc_work(n.id, i * 60.0)
				seen[f] = true
				check(f < int(a.talk), "%s: al lavoro non guarda il giocatore" % n.id)
			check(seen.size() > 8 or n.id == "campanara", "%s: è occupato (%d pose)" % [n.id, seen.size()])


## L'acqua è la stessa delle run (WaterRipples): si muove solo nelle vasche, e la scorciatoia non fa tonfi.
func test_acqua_come_nelle_run() -> void:
	var w := _hub()
	# I manichini stanno nella prima vasca e da fermi la increspano ogni tanto: qui conta solo l'eroe.
	w.enemies.clear()
	WaterRipples.clear()
	WaterRipples._view = Rect2(0, 0, 960, 480)
	WaterRipples.update(w)
	check_eq(WaterRipples._fields.size(), GameData.HUB_GD.POOLS.size() + 1, "un campo per vasca più lo specchio")
	var wrong := 0
	for y in range(216, 464, 3):
		for x in range(20, 940, 5):
			if WaterRipples._field_at(x, y) != null and not SagratoView.in_water(x, y):
				wrong += 1
	check_eq(wrong, 0, "niente onde fuori dalle vasche")
	check(WaterRipples._field_at(237, 370) != null and WaterRipples._field_at(720, 370) != null, "le due vasche grandi")
	check(WaterRipples._field_at(480, 404) != null, "lo specchio dell'Eco")
	var p := w.player
	# Scorciatoia: un salto dentro l'acqua.
	p.x = 200.0
	p.y = 370.0
	w.tick += 1
	# Da fermi c'è un'increspatura ogni 50 tick, sfasata con l'id dell'istanza: non deve cadere proprio qui.
	if (w.tick + p.get_instance_id()) % 50 == 0:
		w.tick += 1
	WaterRipples.update(w)
	check(not WaterRipples._fields[0].win.has_area() and WaterRipples._drops.is_empty(), "il salto non alza onde")
	for i in 30:
		p.x += 1.5
		w.tick += 1
		WaterRipples.update(w)
	check(WaterRipples._fields[0].win.has_area(), "camminando l'acqua si muove")
	check(not WaterRipples._fields[1].win.has_area(), "l'altra vasca resta calma")
	WaterRipples.clear()


## L'Eco ha la figura di chi si sta giocando: ogni personaggio la sua, tutta sui toni dell'acqua.
func test_eco_come_il_personaggio() -> void:
	var seen := {}
	for c in GameData.CHARACTERS:
		check(PixelArt.has_hero_anim(c.id), "%s ha i suoi fotogrammi" % c.id)
		var img := SagratoView.eco_tex(c.id, 0).get_image()
		seen[img.get_data().hex_encode()] = true
		var red := 0
		for y in img.get_height():
			for x in img.get_width():
				var p := img.get_pixel(x, y)
				if p.a > 0 and p.r > p.b:
					red += 1
		check_eq(red, 0, "%s: nessun pixel caldo" % c.id)
	check_eq(seen.size(), GameData.CHARACTERS.size(), "una figura diversa per ognuno")
