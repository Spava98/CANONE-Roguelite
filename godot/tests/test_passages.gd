extends SimCase
## Passaggi fra i livelli (docs/plan/passaggi.md): si scende solo quando lo decide il giocatore; e la scossa dello
## schermo, che con gli Accordi a raffica deve calmarsi.


func _after_boss(biome := 0, boss := "") -> World:
	var w := World.new("PASSAGGIO", {"biome": biome})
	var n := w.debug_boss_room()
	if boss != "":
		n.boss = boss
		n.template = MapGen.boss_room(w.biome, boss)
	w.enter_node(n)
	w.boss.dead = true
	w.on_boss_death(w.boss)
	return w


func test_si_scende_solo_scegliendo() -> void:
	var w := _after_boss()
	idle(w, World.PASSAGE_WAIT - 5)
	check(not w.passage_ready(), "si apre dopo un momento")
	idle(w, 1200)
	check_eq(w.biome.id, "navata", "anche dopo 20 secondi si resta qui")
	check(w.passage_ready(), "il passaggio aspetta")
	w.step(frame({"interactPressed": true}))
	check(not w.descending, "da lontano non si scende")
	w.player.x = w.passage.x
	w.player.y = w.passage.y + 12
	idle(w, 60)
	check(not w.descending, "passarci sopra non basta")
	w.step(frame({"interactPressed": true}))
	check(w.descending, "Interagisci fa scendere")
	idle(w, World.DESCEND_TICKS)
	check_eq(w.biome.id, "canneto", "e si arriva nel bioma dopo")
	check(w.passage == null and not w.descending, "di là tutto è a posto")


## Il tuffo: si salta dal bordo, fuori dal buco, si entra di testa al centro e lo schizzo parte una volta sola.
func test_tuffo() -> void:
	for start in [Vector2(0, 12), Vector2(-20, 4), Vector2(20, -8), Vector2.ZERO]:
		var w := _after_boss()
		idle(w, World.PASSAGE_WAIT + World.PASSAGE_OPEN + 2)
		w.player.x = w.passage.x + start.x
		w.player.y = w.passage.y + start.y
		w.step(frame({"interactPressed": true}))
		var hole := Vector2(w.passage.x, w.passage.y)
		var dives := 0
		var top := INF
		for i in World.DESCEND_TICKS - 2:
			w.events.clear()
			idle(w, 1)
			dives += w.events.filter(func(e): return e.type == "dive").size()
			var pose := Passages.dive_pose(w, w.descent_k())
			if not pose.is_empty():
				top = minf(top, pose.pos.y)
		check_eq(dives, 1, "%s: un'entrata sola" % start)
		check(((w.dive.edge - hole) / Vector2(44, 29)).length() > 1, "%s: si salta da fuori del buco" % start)
		check(top < hole.y - 30, "%s: il salto si alza" % start)
		check_eq(Vector2(w.player.x, w.player.y), hole, "%s: si entra al centro" % start)
		check(absf(Passages.dive_pose(w, World.DIVE_IN).angle) > PI * 0.8, "%s: di testa" % start)
		check(Passages.dive_pose(w, 0.9).is_empty(), "%s: poi non si vede più" % start)
		idle(w, 3)
		check(w.dive.is_empty(), "%s: finito il tuffo" % start)


func test_si_puo_tornare_indietro() -> void:
	var w := _after_boss()
	idle(w, World.PASSAGE_WAIT + World.PASSAGE_OPEN + 2)
	var boss_room := w.node
	var d: Dictionary = w.doors[0]
	w.enter_node(w.map.nodes[d.nodeId], w._door_back(w.map.nodes[d.nodeId], d))
	check(w.passage == null, "nelle altre stanze non c'è")
	w.enter_node(boss_room)
	check(w.passage_ready() and w.boss == null, "tornando il passaggio è ancora aperto")


func test_passaggio_libero_in_ogni_stanza_del_boss() -> void:
	for i in GameData.BIOMES.size() - 1:
		for id in GameData.BIOMES[i].bosses:
			var w := _after_boss(i, id)
			var ps: Dictionary = w.passage
			check_eq(ps.to, GameData.BIOMES[i + 1].id, "%s: porta al bioma dopo" % id)
			check(ps.x > w.ax0 + 40 and ps.x < w.ax1 - 40 and ps.y > w.ay0 + 30 and ps.y < w.ay1 - 30, "%s: dentro la stanza" % id)
			check(w.obstacles.all(func(o): return MathX.hypot(o.x - ps.x, o.y - ps.y) >= o.r + 30), "%s: niente sopra" % id)


func test_silenzio_senza_passaggio() -> void:
	check(_after_boss(4).passage == null, "il Silenzio è l'ultimo")


## Ampiezza della scossa in pixel, come in WorldView.
func _px(fx: Fx) -> float:
	return fx.trauma * fx.trauma * 7


func test_accordi_a_raffica_non_scuotono() -> void:
	var w := sandbox("SCOSSA")
	var fx := Fx.new()
	var peaks := []
	for i in 12:
		w.events.clear()
		for k in 3:
			w.emit({"type": "hit", "x": 200.0, "y": 100.0, "dx": 1.0, "dy": 0.0, "damage": 20, "kind": "weapon", "heavy": true, "voice": -1})
		w.emit({"type": "chord", "x": 200.0, "y": 100.0, "r": 40.0})
		fx.consume(w)
		peaks.append(_px(fx))
		for k in 8:
			fx.update(1.0 / 60.0, w)
	check(peaks[0] > 1.0 and peaks[0] <= 2.0, "il primo Accordo si sente (%.2f px)" % peaks[0])
	check(peaks.slice(4).all(func(p): return p < 0.5), "la raffica lascia lo schermo fermo (%s)" % [peaks])
	check_eq(fx.numbers.filter(func(n): return n.text.begins_with(GameData.t("banner.chord"))).size(), 1, "una scritta sola che conta")
	w.events.clear()
	w.emit({"type": "hurt", "x": 200.0, "y": 100.0, "damage": 10})
	fx.consume(w)
	check(_px(fx) > 2.5, "una ferita si sente anche in mezzo alla raffica (%.2f px)" % _px(fx))
