extends SimCase
## Stanze d'incontro (docs/plan/sagrato-desolato.md §3, sim/meeting.gd): offerta sulla mappa e le tre prove.

const IN := {"liutaio": 0, "archivista": 2, "campanara": 3}


func _offers(m: Dictionary) -> Array:
	return MapGen.frontier(m).map(func(g): return MapGen.door_options(m, m.nodes[g[0]], g[1])[0])


func _room(who: String, seed_text := "INCONTRO") -> World:
	var w := World.new(seed_text, {"biome": IN[who], "meet": [who]})
	w.enter_node(w.debug_room("meet"))
	w.events.clear()
	return w


func _at(w: World, x: float, y: float) -> void:
	w.player.x = x
	w.player.y = y


func _saved(w: World) -> bool:
	return w.events.any(func(e): return e.type == "rescued")


## Va al libro `i` e lo apre.
func _open(w: World, i: int) -> void:
	_at(w, Meeting.BOOKS[i][0], Meeting.BOOKS[i][1] + 16)
	w._interact()


## Senza nessuno da incontrare la mappa è quella di sempre; con qualcuno cambia una porta sola, finché non la si sceglie.
func test_mappa_uguale_senza_incontri() -> void:
	for i in 60:
		for b in GameData.BIOMES:
			var a := MapGen.generate("UGUALE%d" % i, b)
			check(not a.has("meet"), "niente campi in più")
			var other := MapGen.generate("UGUALE%d" % i, b, ["maestro", "custode"])
			check_eq(MapGen.map_hash(MapGen.autoplay(a, i)), MapGen.map_hash(MapGen.autoplay(other, i)), "chi non ha una stanza non cambia la mappa")
	var w := World.new("GIRO", {"meet": ["liutaio"]})
	w.phase = "victory"
	w.start_loop()
	check(not w.map.has("meet"), "nessuno nel Da capo")


## Offerta una volta sola, dalla scelta giusta, mai unica uscita se è a chiave, e lontana dal boss.
func test_offerta_una_volta() -> void:
	var missed := 0
	var chosen := {}
	for who in IN:
		for i in 400:
			var m := MapGen.generate("PORTA%d" % i, GameData.BIOMES[IN[who]], [who])
			var r := Rng.new(i + 7)
			var offered := 0
			for step in 40:
				var f := MapGen.frontier(m)
				if int(m.bossId) >= 0 or f.is_empty():
					break
				var offers := _offers(m)
				check(offers.any(func(o): return not o.get("locked", false)), "%s%d: sempre un'uscita libera" % [who, i])
				for o in offers:
					if o.kind == "meet":
						offered += 1
						check_eq(o.who, who, "la persona del bioma")
						check(MapGen.next_choice(m) >= 2, "non alla prima scelta")
						chosen["%s%d" % [who, MapGen.next_choice(m)]] = true
						if who != "liutaio":
							check(not o.has("locked"), "a chiave solo il Liutaio")
				var k: Array = f[r.int_below(f.size())]
				MapGen.open_door(m, k[0], k[1])
			check(offered <= 1, "mai due volte")
			missed += 1 - offered
			check(int(m.bossId) >= 0, "si arriva al boss")
			check(m.miniDone or m.banned.has("miniboss") or m.counts.has("miniboss"), "il mini-boss resta offerto")
	# Manca solo quando all'ultima scelta l'unica porta è del mini-boss o del Reliquiario.
	check(missed <= 6, "offerta quasi in ogni mappa: %d senza su 1200" % missed)
	check(chosen.has("archivista2") and chosen.has("archivista3") and chosen.has("archivista4"), "scelta decisa dal seed")


func test_liutaio() -> void:
	var w := _room("liutaio")
	check(w.cleared and w.enemies.is_empty(), "nessuna prova")
	check(MapGen._make_offer(w.map, "meet", Rng.new(1), []).locked, "porta a chiave")
	w._interact()
	check(not _saved(w), "da lontano no")
	var before := w.pickups.size()
	_at(w, w.meeting.x, w.meeting.y + 18)
	w._interact()
	check(_saved(w), "gli parli ed è salvo")
	check_eq(w.pickups.size(), before + 1, "le Note di un combattimento")
	w.events.clear()
	w._interact()
	check(not _saved(w) and w.pickups.size() == before + 1, "una volta sola")
	check(not w.meet.has("liutaio"), "non manca più")


func test_archivista_sbaglia_e_trova() -> void:
	for i in 8:
		var w := _room("archivista", "LIBRO%d" % i)
		var right: int = w.meeting.right
		for b in Meeting.BOOKS.size():
			if b == right:
				continue
			_open(w, b)
			check(w.meeting.closed.has(b) and not _saved(w), "libro sbagliato: si chiude")
			check(Meeting.near(w) != b, "non si riapre")
		check_eq(w.spawns.size(), 8, "due Tarli per errore")
		check(w.cleared, "le porte restano aperte")
		_open(w, right)
		check(_saved(w) and w.meeting.done, "resta solo quello giusto")


## Le due note si sentono solo vicino al libro giusto.
func test_archivista_due_note() -> void:
	var w := _room("archivista")
	for b in Meeting.BOOKS.size():
		_at(w, Meeting.BOOKS[b][0], Meeting.BOOKS[b][1] + 20)
		w.events.clear()
		w.step(InputFrame.new())
		check_eq(w.events.any(func(e): return e.type == "bookNote"), b == w.meeting.right, "note al libro %d" % b)


## Il bot attraversa i tre anelli; chi sta fermo viene colpito, resta vivo e la serie ricomincia.
func test_campanara() -> void:
	for from in [[240, 200], [60, 60], [420, 220], [240, 40], [300, 126]]:
		var v := _room("campanara")
		_at(v, from[0], from[1])
		var bot := Bot.new()
		var passes := 0
		for i in 1200:
			v.step(bot.input(v))
			passes += v.events.filter(func(e): return e.type == "ringPass").size()
			if _saved(v):
				break
			v.events.clear()
		check(v.meeting.done, "tre di fila da %s" % str(from))
		check_eq(passes, 3, "tre passaggi da %s" % str(from))
	var w := _room("campanara")
	_at(w, 60, 230)
	w.player.hp = 9
	var misses := 0
	for i in 2400:
		w.step(InputFrame.new())
		misses += w.events.filter(func(e): return e.type == "ringMiss").size()
		w.events.clear()
	check(misses >= 5, "la serie ricomincia sempre: %d" % misses)
	check(w.phase == "room" and w.player.hp >= 1, "non può uccidere")
	check(not w.meeting.done and w.meeting.passed == 0, "nessun progresso")


## Ogni angolo della stanza è raggiunto: non c'è un posto dove aspettare.
func test_campanara_nessun_angolo() -> void:
	for at in [[24, 30], [456, 30], [24, 246], [456, 246]]:
		var w := _room("campanara")
		_at(w, at[0], at[1])
		var hit := false
		for i in 700:
			w.step(InputFrame.new())
			hit = hit or w.events.any(func(e): return e.type == "ringMiss")
			w.events.clear()
		check(hit, "raggiunto in %s" % str(at))


## Uscire e tornare, o chiudere e riprendere: i libri chiusi restano chiusi; salvo, resta salvo.
func test_ripresa() -> void:
	var w := _room("archivista")
	var wrong: int = (w.meeting.right + 1) % 5
	_open(w, wrong)
	w.spawns.clear()
	var n := w.node
	w.enter_node(w.map.nodes[0])
	check(w.meeting == null, "fuori non c'è")
	w.enter_node(n)
	check_eq(w.meeting.closed, [wrong], "tornando")
	var cp: Dictionary = JSON.parse_string(JSON.stringify(w.checkpoint))
	var v := World.new("INCONTRO", {"biome": 2, "meet": ["archivista"]})
	check(v.restore(cp), "ripresa")
	check(v.meeting != null and v.meeting.closed == [wrong] and v.meeting.right == w.meeting.right, "a metà prova")
	_open(v, v.meeting.right)
	cp = JSON.parse_string(JSON.stringify(v.checkpoint))
	var z := World.new("INCONTRO", {"biome": 2, "meet": []})
	check(z.restore(cp) and z.meeting.done, "ripresa dopo il salvataggio")
	check(z.pickups.size() == 1, "le Note sono ancora lì")


## Il bot finisce le run con gli incontri: niente blocchi, e chi incontra lo salva.
func test_bot_con_gli_incontri() -> void:
	for i in 4:
		var w := World.new("BOTINCONTRO%d" % i, {"biome": [0, 0, 2, 3][i], "meet": ["liutaio", "archivista", "campanara"], "weapon": GameData.WEAPON_IDS[i]})
		w.enter_node(w.debug_room("meet"))
		var id := int(w.node.id)
		var bot := Bot.new()
		var out := false
		for t in 6000:
			w.step(bot.input(w))
			w.events.clear()
			if int(w.node.id) != id:
				out = true
				break
		check(out and w.map.nodes[id].state.meeting.done, "salvo e avanti: %d" % i)


# ─── Vista ─────────────────────────────────────────────────────────────

## Il disegno dice il vero: si piega solo la fiamma del libro giusto, e la campana si carica solo prima di suonare.
func test_disegno_e_sim() -> void:
	for i in 12:
		var w := _room("archivista", "FIAMMA%d" % i)
		MeetingView.update(w)
		var bent := range(Meeting.BOOKS.size()).filter(func(k): return MeetingView.lean(w, k) != 0)
		check_eq(bent, [int(w.meeting.right)], "una fiamma sola, quella giusta")
		_open(w, w.meeting.right)
		check(range(Meeting.BOOKS.size()).all(func(k): return MeetingView.lean(w, k) == 0), "trovata la canzone tornano dritte")
	var c := _room("campanara")
	var bot := Bot.new()
	var rung := 0
	for t in 4000:
		var due: int = c.meeting.next - c.tick
		MeetingView.update(c)
		var f := MeetingView.pose(c)
		if not c.meeting.done and c.meeting.left > 0 and due > T.beat_ticks:
			check(not f in [1, 2, 3], "non si carica se non sta per suonare")
		c.step(bot.input(c))
		rung += c.events.filter(func(e): return e.type == "toll").size()
		c.events.clear()
		if c.meeting.done and MeetingView.pose(c) == 13:
			break
	check(rung >= Meeting.RINGS and c.meeting.done, "ha suonato")
	check_eq(MeetingView.pose(c), 13, "salva, la campana si raddrizza")
	# Rientrando è già dritta.
	var n: Dictionary = c.node
	c.enter_node(c.map.nodes[0])
	MeetingView.update(c)
	c.enter_node(n)
	MeetingView.update(c)
	check_eq(MeetingView.pose(c), 13, "e resta dritta")


func test_porta_e_scritte() -> void:
	for who in IN:
		var node := WorldView.offer_node({"kind": "meet", "reward": "none", "who": who})
		check_eq(node.who, who, "la porta sa chi aspetta")
		check_eq(WorldView.node_icon(node), [WorldView.MEET_ICONS[who], MeetingView.NAMES[who]], "e la mappa ha il suo simbolo e il suo colore")
		check(WorldView.room_icon(node) != null, "%s: il suo volto davanti alla porta" % who)
		for lang in ["it", "en"]:
			var words: Dictionary = GameData.HUB_GD.I18N[lang]
			check(words.has("banner.meet." + who) and words.has("meet.%s.done" % who), "testi di %s in %s" % [who, lang])


# ─── App ───────────────────────────────────────────────────────────────

const TP := "user://test_incontri_profile.json"
const TR := "user://test_incontri_run.json"


func _clean() -> void:
	for f in [TP, TR, TP + ".tmp", TR + ".tmp", TP + ".bak", TR + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _app() -> App:
	var app := App.new()
	app.profile_path = TP
	app.run_path = TR
	tree.root.add_child(app)
	return app


func _close(app: App) -> void:
	app.get_parent().remove_child(app)
	app.free()


## Da un profilo nuovo: nel Sagrato c'è solo l'Eco; chi si incontra è nel profilo prima ancora che la run finisca.
func test_dal_profilo_nuovo() -> void:
	_clean()
	var app := _app()
	check_eq(app.profile.returns, {}, "si comincia da soli")
	app.enter_hub()
	check_eq(app.game.w.obstacles.filter(func(o): return o.has("npc")).map(func(o): return o.npc), ["eco"], "nel Sagrato c'è solo l'Eco")
	app.launch({"seed": "NUOVO", "character": "corifea", "weapon": "diapason", "arrangement": "", "heat": {}, "pool": []}, true)
	var w: World = app.game.w
	check_eq(w.map.get("meet", ""), "liutaio", "già nella prima Navata aspetta il Liutaio")
	w.enter_node(w.debug_room("meet"))
	w.events.clear()
	_at(w, w.meeting.x, w.meeting.y + 18)
	w._interact()
	app.game._handle_events()
	check_eq(Profile.load_profile(TP).returns, {"liutaio": 0}, "salvo subito, a run in corso")
	_close(app)
	# Il gioco si chiude lì: riaprendo la run lui è già salvo, e non lo si incontra due volte.
	app = _app()
	check_eq(app.profile.returns, {"liutaio": 0}, "resta anche se si chiude il gioco")
	_close(app)
	_clean()
