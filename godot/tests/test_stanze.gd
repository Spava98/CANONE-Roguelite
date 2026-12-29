extends SimCase
## Reliquiario e stanze segrete variabili (docs/plan/bilanciamento-stanze.md).


func _reliquary(seed_text := "TECHE") -> World:
	var w := World.new(seed_text)
	w.enter_node(w.debug_room("reliquary"))
	return w


func _secret(content: String, seed_text := "SEGRETE") -> World:
	var w := World.new(seed_text)
	var n := MapGen._node(w.map.nodes.size(), 2, "secret", content, "segreta")
	n.seed = 12345
	n.offgrid = true
	n.doors = [{"side": "s", "cell": [0, 0], "to": 0, "dead": false}]
	w.map.nodes.append(n)
	w.enter_node(n)
	return w


## Una volta per bioma, mai due, con la chiave solo dal secondo bioma (o senza, se è l'unica via all'ultima scelta).
func test_reliquiario_offerto_una_volta() -> void:
	for i in 400:
		var m := MapGen.generate("RELIQUIARIO%d" % i, GameData.BIOMES[i % 4])
		var r := Rng.new(i + 1)
		var offered := 0
		for step in 40:
			var f := MapGen.frontier(m)
			if int(m.bossId) >= 0 or f.is_empty():
				break
			var free := 0
			for g in f:
				var o: Dictionary = MapGen.door_options(m, m.nodes[g[0]], g[1])[0]
				free += 0 if o.get("locked", false) else 1
				if o.kind == "reliquary":
					offered += 1
					if i % 4 == 0:
						check(not o.get("locked", false), "nel primo bioma senza chiave")
			check(free > 0, "sempre un'uscita libera")
			var k: Array = f[r.int_below(f.size())]
			MapGen.open_door(m, k[0], k[1])
		check_eq(offered, 1, "RELIQUIARIO%d: offerto una volta" % i)
		check(m.nodes.filter(func(n): return n.kind == "reliquary").size() <= 1, "al più uno")


func test_una_teca_sola() -> void:
	var w := _reliquary()
	check(w.cleared, "nessun nemico")
	check_eq(w.pedestals.map(func(p): return p.kind), ["case", "case", "case"], "tre teche")
	var ids := w.pedestals.map(func(p): return p.relic)
	check(ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "tutte diverse")
	var before := w.relics.size()
	for k in [1, 0, 2]:
		w.player.x = w.pedestals[k].x
		w.player.y = w.pedestals[k].y
		w._interact()
	check_eq(w.relics.size(), before + 1, "una reliquia sola")
	check(w.relics.has(ids[1]), "quella scelta")
	check(not w.waiting_items().has(ids[0]), "le altre tornano nel pool")


func test_una_teca_del_tuo_timbro() -> void:
	for i in 12:
		var w := World.new("TIMBRO%d" % i)
		w.add_relic("pizzicato")
		w.add_relic("arcata")
		w.enter_node(w.debug_room("reliquary"))
		check(w.pedestals.any(func(p): return GameData.relic_timbri(p.relic).has("archi")), "una teca degli Archi")


func test_reliquiario_ricordato() -> void:
	var w := _reliquary("RICORDO")
	var ids := w.pedestals.map(func(p): return p.relic)
	w._save_room_state()
	w.node.state = JSON.parse_string(JSON.stringify(w.node.state))
	w.pedestals = []
	w._restore_room_state(w.node)
	check_eq(w.pedestals.map(func(p): return p.relic), ids, "stesse teche tornando")


func test_agguato() -> void:
	var w := _secret("ambush")
	check(not w.cleared, "si combatte")
	check(w.pickups.is_empty(), "niente premio prima")
	w.player.invuln = FOREVER
	for i in 120:
		w.step(InputFrame.new())
	check(w.enemies.size() >= 2 and w.enemies.all(func(e): return e.elite != null), "élite")
	w.debug_clear_room()
	idle(w, 3)
	check(w.cleared and w.pickups.any(func(p): return p.kind == "relic"), "poi una reliquia")


func test_frammento_di_storia() -> void:
	var w := _secret("lore")
	check(w.cleared and w.altar != null and w.pickups.is_empty(), "un foglio, niente premio a terra")
	check_eq(w.event.biome, "navata", "del bioma")
	w.player.x = w.altar.x
	w.player.y = w.altar.y
	w._interact()
	check_eq(w.phase, "event", "si legge")
	var had := w.notes
	w._make_event_choice(1)
	check_eq(w.notes, had + 30, "bruciato: Note")
	w._save_room_state()
	w._restore_room_state(w.node)
	check(w.event != null and w.altar.used, "letto una volta sola")


func test_testi_dei_frammenti() -> void:
	for b in GameData.BIOMES:
		if not b.get("final", false):
			check(GameData.FRAGMENTS.filter(func(f): return f.biome == b.id).size() >= 2, "frammenti di %s" % b.id)
	for lang in ["it", "en"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/json/i18n_%s.json" % lang))
		for f in GameData.FRAGMENTS:
			for k in ["title", "text", "conserva", "brucia"]:
				check(d.has("event.%s.%s" % [f.id, k]), "%s: event.%s.%s" % [lang, f.id, k])


## Le quattro segrete compaiono tutte, e al più una per bioma.
func test_segrete_variabili() -> void:
	var seen := {}
	for i in 600:
		var m := MapGen.autoplay(MapGen.generate("VARIE%d" % i, GameData.BIOMES[i % 4]), i % 3)
		for n in m.nodes:
			if n.kind == "secret":
				seen[n.reward] = int(seen.get(n.reward, 0)) + 1
	for k in ["relic", "notes", "ambush", "lore"]:
		check(int(seen.get(k, 0)) > 10, "%s: %d" % [k, int(seen.get(k, 0))])


# ─── Offertorio ─────────────────────────────────────────────────────────

func _offertory(seed_text := "OFFERTE", notes := 5000) -> World:
	var w := World.new(seed_text)
	w.enter_node(w.debug_room("offering"))
	w.notes = notes
	w.player.x = w.pedestals[0].x
	w.player.y = w.pedestals[0].y
	return w


## Ogni offerta costa di più e dà qualcosa; una sola reliquia, poi la cassetta è piena.
func test_offertorio_fino_alla_reliquia() -> void:
	var gifts := {}
	for i in 60:
		var w := _offertory("OFFERTE%d" % i)
		check(w.cleared, "nessun nemico")
		var box: Dictionary = w.pedestals[0]
		var price := 0
		var given := 0
		while not box.sold and given < 20:
			check(box.price > price, "prezzo in salita")
			price = box.price
			var had := w.notes
			w.player.hp = 10
			w.events.clear()
			w._interact()
			given += 1
			check_eq(had - w.notes, price, "paga il prezzo mostrato")
			var gift: String = w.events.filter(func(e): return e.type == "offering")[0].gift
			gifts[gift] = int(gifts.get(gift, 0)) + 1
			match gift:
				"heal": check(w.player.hp > 10, "cura")
				"key": check(w.keys > 0, "chiave")
				"partitura": check(w.pickups.any(func(p): return p.kind == "score"), "Partitura")
		check(given <= int(GameData.ECONOMY.offeringMax), "al più otto offerte")
		check_eq(w.pickups.filter(func(p): return p.kind == "relic").size(), 1, "una reliquia sola")
		var left := w.notes
		w._interact()
		check_eq(w.notes, left, "piena: non prende altre Note")
	for g in ["heal", "key", "partitura", "relic"]:
		check(int(gifts.get(g, 0)) > 5, "esce anche %s" % g)


func test_offertorio_senza_note_o_a_vita_piena() -> void:
	var w := _offertory("POVERO", 0)
	w._interact()
	check_eq(w.pedestals[0].given, 0, "senza Note non si offre")
	for i in 30:
		var v := _offertory("SANO%d" % i)
		v._interact()
		check(not v.events.any(func(e): return e.type == "offering" and e.gift == "heal"), "niente cure a vita piena")


## Uscire e rientrare (o ricaricare) non cambia né il prezzo né l'esito dell'offerta dopo.
func test_offertorio_ricordato() -> void:
	var a := _offertory("TORNO")
	var b := _offertory("TORNO")
	for w in [a, b]:
		w._interact()
	b._save_room_state()
	b.node.state = JSON.parse_string(JSON.stringify(b.node.state))
	b._restore_room_state(b.node)
	check_eq(b.pedestals[0].price, a.pedestals[0].price, "stesso prezzo")
	for w in [a, b]:
		w._interact()
	check_eq(b.offer_log[-1], a.offer_log[-1], "stesso esito")


func test_offertorio_al_piu_uno_per_bioma() -> void:
	var seen := 0
	for i in 300:
		var m := MapGen.autoplay(MapGen.generate("CASSETTE%d" % i, GameData.BIOMES[i % 4]), i % 3)
		var k: int = m.nodes.filter(func(n): return n.kind == "offering").size()
		check(k <= 1, "al più uno")
		seen += k
	check(seen > 30, "compare: %d" % seen)


## Ogni stanza scartata sparisce per il bioma, tranne il combattimento normale.
func test_scartate_non_tornano() -> void:
	var skipped := {}
	for i in 400:
		var m := MapGen.generate("SCARTI%d" % i, GameData.BIOMES[i % 4])
		var r := Rng.new(i + 1)
		var gone := {}
		for step in 40:
			var f := MapGen.frontier(m)
			if int(m.bossId) >= 0 or f.is_empty():
				break
			var kinds := f.map(func(g): return MapGen.door_options(m, m.nodes[g[0]], g[1])[0].kind)
			for k in kinds:
				check(not gone.has(k), "SCARTI%d: %s scartata e riofferta" % [i, k])
			var c := r.int_below(f.size())
			for k in kinds:
				if k != kinds[c] and k != "combat":
					gone[k] = true
					skipped[k] = true
			MapGen.open_door(m, f[c][0], f[c][1])
	for k in ["shop", "fountain", "event", "miniboss", "reliquary", "offering", "elite", "cursed"]:
		check(skipped.has(k), "provata anche %s" % k)


## Stanza «?»: niente pozza, l'incontro sta al centro e ci si gira intorno.
func test_incontro_al_centro_senza_pozza() -> void:
	var w := World.new("INCONTRO", {})
	var n := w.debug_room("event")
	check(not n.is_empty(), "stanza trovata")
	w.enter_node(n)
	check(w.pools.is_empty(), "niente pozza")
	check_eq(w.altar.x, w.cx, "al centro")
	check(absf(w.altar.y - w.cy) <= 24, "al centro anche in altezza, contando la figura sopra i piedi")


## Canneto, stanza `consolle` (docs/plan/canneto-art.md §5): due rastrelliere, larghe come le panche, che non chiudono passaggi.
func test_consolle_rastrelliere() -> void:
	for mirror in [false, true]:
		var l := Layout.build("consolle", mirror, true)
		var rack: Array = l.obstacles.filter(func(o): return o.get("prop", "") == "rack")
		check_eq(rack.filter(func(o): return o.has("lead")).size(), 2, "due rastrelliere")
		for a in rack:
			check_eq(a.r, 5.0, "10 px di spessore")
			for b in l.obstacles:
				if b.get("group", -1) != a.group:
					check(Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) - a.r - b.r > 16, "si passa fra i ripari")
	check(Layout.build("consolle", false).obstacles.all(func(o): return not o.has("prop")), "senza gd resta quella di TS")


## I ripari nuovi delle altre stanze del Canneto: ci sono, e fra un ostacolo e l'altro si passa.
func test_ripari_canneto() -> void:
	for want in [["fanfara", "rack"], ["tubi", "pipe"], ["cassa", "flask"], ["pedaliera", "rack"]]:
		for mirror in [false, true]:
			var l := Layout.build(want[0], mirror, true)
			var mine: Array = l.obstacles.filter(func(o): return o.get("prop", "") == want[1])
			check_eq(mine.filter(func(o): return o.has("lead")).size(), 2, "due ripari in %s" % want[0])
			for a in mine:
				for b in l.obstacles:
					if b.get("group", -1) != a.group:
						check(Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) - a.r - b.r > 16, "si passa fra i ripari di %s" % want[0])
		check(Layout.build(want[0], false).obstacles.all(func(o): return not o.has("prop")), "senza gd resta quella di TS")


## Ogni stanza del Canneto ha tema, piano completo e un disegno per ogni ostacolo e canna.
func test_pelle_canneto() -> void:
	var rooms: Array = GameData.BIOMES[1].rooms.duplicate()
	rooms.append_array(["evento", "bottega", "fonte", "reliquiario", "offertorio", "anticamera", "segreta"])
	for t in rooms:
		check(CannetoEnv.THEMES.has(t), "tema di %s" % t)
		var w := World.new("PELLE", {"biome": 1})
		var n := w.debug_room("combat")
		n.parts = []
		n.size = [1, 1]
		n.template = t
		w.enter_node(n)
		check(RoomEnv.active(w), "%s è rifatta" % t)
		var p := RoomEnv.plan(w)
		check_eq(p.walls.size(), 14, "parete intera in %s" % t)
		for i in w.obstacles.size():
			var ob: Dictionary = w.obstacles[i]
			if ob.has("lead"):
				check(RoomEnv.kit.info.props.has(CannetoEnv.prop_name(ob)), "disegno del riparo in %s" % t)
			elif not ob.has("organ") and not ob.has("prop") and not ob.has("npc"):
				check(RoomEnv.kit.info.props.has(CannetoEnv.pillar_prop(w, ob, i)), "disegno del pilastro in %s" % t)
		for o in w.organs:
			check(RoomEnv.kit.info.organ.rows.has(o.pattern), "canna per lo schema %s" % o.pattern)


## Tutti i nemici comuni di Navata, Canneto, Biblioteca e Campanile hanno il disegno rifatto: 24 fotogrammi pieni nella loro cella.
func test_nemici_rifatti() -> void:
	for b in 4:
		for id in GameData.BIOMES[b].enemies:
			var sp: String = GameData.ENEMIES[id].sprite
			check(PixelArt.has_enemy2(sp), "disegno rifatto di %s" % id)
			if not PixelArt.has_enemy2(sp):
				continue
			var sz: Array = PixelArt._anim_index("enemies2").size[sp]
			var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/anim/enemy2_%s.png" % sp))
			check_eq(img.get_size(), Vector2i(int(sz[0]) * 24, int(sz[1])), "striscia di %s" % id)
			for f in 24:
				check(not img.get_region(Rect2i(f * int(sz[0]), 0, int(sz[0]), int(sz[1]))).is_invisible(), "fotogramma %d di %s" % [f, id])


## Biblioteca, sala di lettura (docs/plan/biblioteca-art.md): i due banchi stanno dentro il silenzio e ci si gira intorno.
func test_lettura_banchi_nel_silenzio() -> void:
	for mirror in [false, true]:
		var l := Layout.build("lettura", mirror, true)
		var desks: Array = l.obstacles.filter(func(o): return o.get("prop", "") == "desk")
		check_eq(desks.filter(func(o): return o.has("lead")).size(), 2, "due banchi")
		for a in desks:
			check(l.silences.any(func(s): return Vector2(a.x, a.y).distance_to(Vector2(s.x, s.y)) + a.r < s.r - 16), "nel silenzio, con spazio intorno")
			for b in l.obstacles:
				if b.get("group", -1) != a.group:
					check(Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) - a.r - b.r > 16, "si passa fra i ripari")
	check(Layout.build("lettura", false).obstacles.all(func(o): return not o.has("prop")), "senza gd resta quella di TS")


## I ripari nuovi delle altre stanze della Biblioteca: ci sono, non chiudono passaggi, lasciano libera la ricompensa.
func test_ripari_biblioteca() -> void:
	for want in [["scaffali", "shelf"], ["corridoio", "drawers"], ["scriptorium", "desk"], ["indice", "drawers"], ["legatoria", "desk"]]:
		for mirror in [false, true]:
			var l := Layout.build(want[0], mirror, true)
			var mine: Array = l.obstacles.filter(func(o): return o.get("prop", "") == want[1])
			check_eq(mine.filter(func(o): return o.has("lead")).size(), 2, "due ripari in %s" % want[0])
			for a in mine:
				check(Vector2(a.x, a.y).distance_to(Vector2(l.reward.x, l.reward.y)) > a.r + 16, "ricompensa libera in %s" % want[0])
				for b in l.obstacles:
					if b.get("group", -1) != a.group:
						check(Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) - a.r - b.r > 16, "si passa fra i ripari di %s" % want[0])
		check(Layout.build(want[0], false).obstacles.all(func(o): return not o.has("prop")), "senza gd resta quella di TS")


## Ogni stanza della Biblioteca ha tema, parete intera, pezzi che esistono e un disegno per ogni ostacolo.
func test_pelle_biblioteca() -> void:
	var rooms: Array = GameData.BIOMES[2].rooms.duplicate()
	rooms.append_array(["evento", "bottega", "fonte", "reliquiario", "offertorio", "libro_mancante", "anticamera", "segreta"])
	for t in rooms:
		check(BibliotecaEnv.THEMES.has(t), "tema di %s" % t)
		var w := World.new("PELLE", {"biome": 2})
		var n := w.debug_room("combat")
		n.parts = []
		n.size = [1, 1]
		n.template = t
		w.enter_node(n)
		check(RoomEnv.active(w), "%s è rifatta" % t)
		var p := RoomEnv.plan(w)
		check_eq(p.walls.size(), 14, "parete intera in %s" % t)
		var th := BibliotecaEnv.theme(t)
		for name in th.wall.values() + th.pool:
			check(RoomEnv.kit.info.walls.has(name), "pezzo di parete %s in %s" % [name, t])
		check(p.lamps.is_empty() == (t == "anticamera"), "lampade accese ovunque tranne nell'Anticamera: %s" % t)
		check(not p.moons.is_empty() or t == "segreta", "una luce fredda in %s" % t)
		for i in w.obstacles.size():
			var ob: Dictionary = w.obstacles[i]
			if ob.has("lead"):
				check(RoomEnv.kit.info.props.has(BibliotecaEnv.prop_name(ob)), "disegno del riparo in %s" % t)
			elif not ob.has("prop") and not ob.has("npc"):
				check(RoomEnv.kit.info.props.has(BibliotecaEnv.pillar_prop(w, ob, i)), "disegno del pilastro in %s" % t)


## Il disegno del silenzio dice il vero: acceso quando lo è per la sim, e il preavviso cresce solo nel battito prima.
func test_silenzio_disegno_e_sim() -> void:
	var w := World.new("ZITTO", {"biome": 2})
	w.enter_node(w.debug_room("combat"))
	w.enemies.clear()
	w.silences = [{"x": 100.0, "y": 100.0, "r": 30.0, "period": 4, "offset": 1, "from": 0, "until": 1 << 30}]
	var s: Dictionary = w.silences[0]
	var before := 0.0
	var seen := 0
	for t in T.beat_ticks * 16:
		w.tick = t
		var z: Array = Silence.zones(w)[0]
		check_eq(z[3] != Silence.OFF, w.silence_on(s), "stato uguale alla sim")
		if w.silence_on(s):
			if t > 0 and before > 0:
				seen += 1
				check(before > 0.9, "avvisata prima di accendersi")
			before = 0.0
		else:
			before = z[4]
	check(seen >= 1, "si è accesa almeno una volta con preavviso")
	s.from = w.tick + Silence.WARN / 2
	s.period = 0
	check(absf(Silence.soon(w, s) - 0.5) < 0.02, "quelle dei boss avvisano prima di nascere")
	s.until = w.tick
	check(Silence.zones(w).is_empty(), "finita, non si disegna")


## I ripari del Campanile (docs/plan/campanile-art.md §6): ci sono, non chiudono passaggi, lasciano libere ricompensa e campane.
func test_ripari_campanile() -> void:
	for want in [["cella", "yoke"], ["scala", "beam"], ["cuspide", "beam"], ["ingranaggi", "gear"]]:
		for mirror in [false, true]:
			var l := Layout.build(want[0], mirror, true)
			var mine: Array = l.obstacles.filter(func(o): return o.get("prop", "") == want[1])
			check_eq(mine.filter(func(o): return o.has("lead")).size(), 2, "due ripari in %s" % want[0])
			for a in mine:
				check(Vector2(a.x, a.y).distance_to(Vector2(l.reward.x, l.reward.y)) > a.r + 40, "ricompensa libera in %s" % want[0])
				for b in l.obstacles:
					if b.get("group", -1) != a.group:
						check(Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) - a.r - b.r > 24, "si passa fra i ripari di %s" % want[0])
		check(Layout.build(want[0], false).obstacles.all(func(o): return not o.has("prop")), "senza gd resta quella di TS")


## Ogni stanza del Campanile ha tema, parete intera, pezzi che esistono, un disegno per ogni ostacolo e una sola luce calda.
func test_pelle_campanile() -> void:
	var rooms: Array = GameData.BIOMES[3].rooms.duplicate()
	rooms.append_array(["evento", "bottega", "fonte", "reliquiario", "offertorio", "tre_rintocchi", "anticamera", "segreta"])
	for t in rooms:
		check(CampanileEnv.THEMES.has(t), "tema di %s" % t)
		var w := World.new("PELLE", {"biome": 3})
		var n := w.debug_room("combat")
		n.parts = []
		n.size = [1, 1]
		n.template = t
		w.enter_node(n)
		check(RoomEnv.active(w), "%s è rifatta" % t)
		var p := RoomEnv.plan(w)
		check_eq(p.walls.size(), 14, "parete intera in %s" % t)
		var th := CampanileEnv.theme(t)
		for name in th.wall.values() + th.pool:
			check(RoomEnv.kit.info.walls.has(name), "pezzo di parete %s in %s" % [name, t])
		for q in th.paint:
			check(RoomEnv.kit.info.props.has(q[0]), "pittura %s in %s" % [q[0], t])
		for key in [p.get("side_tile", "side"), p.get("bottom_tile", "bottom")]:
			check_eq(RoomEnv.kit.info.tiles[key].size(), 2, "muro %s in %s" % [key, t])
		var warm: int = p.lamps.size() + p.shines.size()
		for i in w.obstacles.size():
			var ob: Dictionary = w.obstacles[i]
			if ob.has("lead"):
				check(RoomEnv.kit.info.props.has(CampanileEnv.prop_name(ob)), "disegno del riparo in %s" % t)
			elif not ob.has("prop") and not ob.has("npc") and not ob.has("chime"):
				var name := CampanileEnv.pillar_prop(w, ob, i)
				check(RoomEnv.kit.info.props.has(name), "disegno del pilastro in %s" % t)
				warm += 1 if name == "chandelier_lit" else 0
		check_eq(warm, 0 if t == "anticamera" else 1, "luci calde in %s" % t)
		check_eq(p.clocks.size(), 1 if GameData.ROOMS[t].get("countdown", 0) > 0 else 0, "orologio in %s" % t)
		check(not p.lamps.any(func(l): return absf(l.x - p.spare - 16) < 8), "posto libero per un orologio in %s" % t)


## L'orologio torna indietro: parte da un giro intero e arriva a mezzanotte con il tempo. Alla fine scatta a ogni battito.
func test_orologio_campanile() -> void:
	var w := World.new("OROLOGIO", {"biome": 3})
	w.countdown_max = 2700
	w.countdown = 2700
	check(absf(CampanileEnv.hand(w) - 1.0) < 0.001, "giro intero")
	w.countdown = 1350
	check(absf(CampanileEnv.hand(w) - 0.5) < 0.001, "metà")
	w.countdown = 599
	var a := CampanileEnv.hand(w)
	w.countdown = 572
	check(absf(CampanileEnv.hand(w) - a) < 0.0001, "ferma dentro il battito")
	w.countdown = 569
	check(CampanileEnv.hand(w) < a, "scatta al battito dopo")
	w.countdown = 0
	check(absf(CampanileEnv.hand(w) - 0.0) < 0.0001, "mezzanotte")


## La Soglia (docs/plan/silenzio-art.md): una meccanica per angolo, ognuna dentro il suo ricordo, col centro libero. Vale anche specchiata.
func test_soglia_quattro_ricordi() -> void:
	for mirrored in [false, true]:
		var w := _soglia(mirrored)
		check(SilenzioEnv.active(w), "la Soglia è rifatta")
		var list: Array = RoomEnv.plan(w).memories
		check_eq(list.size(), 4, "quattro ricordi")
		var seen := {}
		for m in list:
			check((m.rect as Rect2).has_point(m.at), "la meccanica sta nel suo ricordo")
			# Dentro l'immagine la meccanica è sempre nello stesso punto, specchiata o no.
			var lx: float = m.at.x - m.rect.position.x
			check_eq(224.0 - lx if m.flip else lx, 96.0 if m.k % 2 == 0 else 128.0, "disegno e meccanica coincidono (%d)" % m.k)
			seen[m.rect.position] = true
			check(m.at.distance_to(Vector2(240, 138)) > 100, "centro libero")
			for ob in w.obstacles:
				if not ob.has("organ") and not ob.has("chime"):
					check(m.at.distance_to(Vector2(ob.x, ob.y)) > 45, "spazio attorno alle colonne")
			for d in w.doors:
				check(m.at.distance_to(Vector2(d.x, d.y)) > 70, "porte libere")
		check_eq(seen.size(), 4, "un angolo ciascuno")
		var columns := {}
		for ob in w.obstacles:
			if ob.has("organ") or ob.has("chime"):
				continue
			var name := SilenzioEnv.pillar_prop(w, ob, 0)
			columns[name] = true
			check_eq(name == "stone", (ob.x < 240) == (w.pools[0].x < 240), "la colonna di pietra sta con la Navata")
			check(RoomEnv.kit.info.props.has(name) and RoomEnv.kit.info.props.has(name + "_off"), "disegni di %s" % name)
		check_eq(columns.size(), 2, "due colonne diverse")


## Il colore torna dove colpisci, per due battute, e a stanza finita tornano i quattro ricordi, uno per battito. Non tocca la sim.
func test_soglia_il_colore_torna() -> void:
	var w := _soglia(false)
	SilenzioEnv._room = ""
	SilenzioEnv._step(w)
	var at: Vector2 = RoomEnv.plan(w).memories[0].at
	check_eq(SilenzioEnv.wake(w, 0), 0.0, "all'inizio è spento")
	SilenzioEnv.strike(w, at.x, at.y)
	w.tick += SilenzioEnv.GROW
	SilenzioEnv._step(w)
	check_eq(SilenzioEnv.wake(w, 0), 1.0, "sveglio dove hai colpito")
	check_eq(SilenzioEnv.wake(w, 3), 0.0, "gli altri dormono")
	w.tick += T.beat_ticks * 2 + SilenzioEnv.FADE + 1
	SilenzioEnv._step(w)
	check_eq(SilenzioEnv.wake(w, 0), 0.0, "dopo due battute si ritira")
	for i in 40:
		SilenzioEnv.strike(w, 30 + i * 10, 60 + (i % 3) * 60)
	check(SilenzioEnv._blooms.size() <= SilenzioEnv.MAX, "mai troppi insieme")
	w.cleared = true
	w.tick += 1
	SilenzioEnv._step(w)
	check_eq(SilenzioEnv.home(w, 0), 0.0, "prima un attimo di pausa")
	w.tick += SilenzioEnv.HOME_WAIT + T.beat_ticks
	check(SilenzioEnv.home(w, 0) > 0.3 and SilenzioEnv.home(w, 1) == 0.0, "uno per battito")
	w.tick += T.beat_ticks * 3 + SilenzioEnv.HOME_GROW
	for i in 4:
		check_eq(SilenzioEnv.home(w, i), 1.0, "ricordo %d intero" % i)
	# Chi rientra in una stanza già finita li trova già tornati.
	SilenzioEnv._room = ""
	SilenzioEnv._step(w)
	check_eq(SilenzioEnv.home(w, 3), 1.0, "già tornati")


func _soglia(mirrored: bool) -> World:
	var w := World.new("SOGLIA", {"biome": 4})
	var n: Dictionary = w.node
	n.mirror = mirrored
	w.enter_node(n)
	return w


## Anticamera: solo il disegno. Bottega e fonte dove le mette la sim, porta del boss con la doppia stanghetta.
func test_anticamera_del_silenzio() -> void:
	var w := World.new("SOGLIA", {"biome": 4})
	w.debug_go_boss()
	check_eq(RoomEnv.template(w), "anticamera", "siamo nell'Anticamera")
	check(SilenzioEnv.active(w), "rifatta")
	check(RoomEnv.plan(w).memories.is_empty(), "nessun ricordo")
	check(w.fountain != null and w.pedestals.size() == 2, "fonte e due merci")
	var shop: Image = RoomEnv.kit.shop.get_image()
	for ped in w.pedestals:
		check(shop.get_pixel(int(ped.x), int(ped.y)).a > 0, "la merce sta sul tappeto")
	check(shop.get_pixel(int(w.fountain.x), int(w.fountain.y)).a > 0, "la fonte sta sulle lastre")
	for name in ["wood_off", "vault_off", "fount_0", "fount_1", "cushion", "lantern"]:
		check(RoomEnv.kit.info.props.has(name), "disegno di %s" % name)
	var names := {}
	for ob in w.obstacles:
		names[SilenzioEnv.pillar_prop(w, ob, 0)] = true
	check_eq(names.size(), 2, "due colonne diverse")


## I nemici del Silenzio hanno il foglio spento, con le stesse misure, e la carica resta a colori.
func test_nemici_sbiaditi() -> void:
	var w := _soglia(false)
	var ids: Array = GameData.BIOMES[4].enemies.duplicate()
	for b in ["silenzio", "prima_voce"]:
		ids.append_array(GameData.BOSSES[b].get("summons", []))
	for id in ids:
		var sp: String = GameData.ENEMIES[id].sprite
		check(SilenzioEnv.faded(w, sp), "%s è sbiadito" % id)
		check_eq(PixelArt.enemy2_frame(sp + "_off", 0).get_size(), PixelArt.enemy2_frame(sp, 0).get_size(), "stesse misure (%s)" % id)
		check(_vivid(PixelArt.enemy2_frame(sp + "_off", 0)) == 0, "%s spento a riposo" % id)
		if id != "copista":
			check(_vivid(PixelArt.enemy2_frame(sp + "_off", 10)) + _vivid(PixelArt.enemy2_frame(sp + "_off", 11)) + _vivid(PixelArt.enemy2_frame(sp + "_off", 12)) > 0, "%s: la carica resta a colori" % id)
	check(not SilenzioEnv.faded(World.new("SOGLIA", {"biome": 3}), "gargolla"), "negli altri livelli no")


func _vivid(t: Texture2D) -> int:
	var img := t.get_image()
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.v > 0.62 and c.s > 0.3:
				n += 1
	return n


## I nemici sono muti; tue armi, Voci, ferite, stanza e boss si sentono.
func test_nemici_muti() -> void:
	var w := _soglia(false)
	for t in SilenzioEnv.MUTE:
		check(SilenzioEnv.hushes(w, {"type": t, "x": 100.0, "y": 100.0}), "%s tace" % t)
	for t in ["hit", "hurt", "swing", "dash", "chord", "organ", "toll", "steal", "roomClear"]:
		check(not SilenzioEnv.hushes(w, {"type": t, "x": 100.0, "y": 100.0}), "%s si sente" % t)
	check(not SilenzioEnv.hushes(World.new("SOGLIA", {"biome": 3}), {"type": "slam", "x": 100.0, "y": 100.0}), "altrove si sentono")
	w.enter_node(w.debug_boss_room())
	check(not SilenzioEnv.hushes(w, {"type": "slam", "x": w.boss.x, "y": w.boss.y}), "il boss si sente")
	check(not SilenzioEnv.hushes(w, {"type": "enemyDie", "boss": true, "x": w.boss.x, "y": w.boss.y}), "anche la sua fine")


## La polvere del Campanile cade solo all'arrivo, poi resta a mezz'aria.
func test_arrivo_nel_silenzio() -> void:
	var w := _soglia(false)
	w.cleared = false
	SilenzioEnv._room = ""
	SilenzioEnv._step(w)
	check(SilenzioEnv.drop(w, 50) > 60, "sta ancora cadendo")
	w.tick += SilenzioEnv.SETTLE + 1
	for i in SilenzioEnv.DUST + SilenzioEnv.FALLEN:
		check_eq(SilenzioEnv.drop(w, i), 0.0, "ferma")


## Solo le stanze speciali si annunciano: i combattimenti normali sono tutti uguali, élite e maledette hanno il loro
## teschio ma non dicono la ricompensa.
func test_porte_senza_ricompensa() -> void:
	var icon := func(kind: String, reward: String) -> Array: return WorldView.node_icon(WorldView.offer_node({"kind": kind, "reward": reward}))
	for r in MapGen.REWARD_WEIGHTS:
		check_eq(icon.call("combat", r[0]), ["", WorldView.NORMAL_LIGHT], "combattimento con %s: niente icona, luce neutra" % r[0])
	for r in MapGen.RISK_REWARD_WEIGHTS:
		check_eq(icon.call("elite", r[0])[0], "elite", "élite con %s: solo il teschio" % r[0])
		check_eq(icon.call("cursed", r[0])[0], "cursed", "maledetta con %s: solo il teschio" % r[0])
	for kind in ["shop", "fountain", "event", "offering", "reliquary", "miniboss", "ante"]:
		check(icon.call(kind, "none")[0] != "", "%s: ha la sua icona" % kind)
	# Sulla porta ogni stanza speciale ha il suo disegno, sulla mappa il suo simbolo.
	var keys: Dictionary = PixelArt._anim_index("items").keys
	var small := {}
	for kind in WorldView.ROOM_ICONS:
		check(keys.has("cat:stanza_%s:" % kind), "%s: disegnata nell'atlante" % kind)
		var offer := {"kind": "meet", "who": kind} if WorldView.MEET_ICONS.has(kind) else {"kind": "ante" if kind == "boss" else kind, "reward": "none"}
		var name: String = WorldView.node_icon(WorldView.offer_node(offer))[0]
		check(PixelArt.ICONS.has(name) and not small.has(name), "%s: simbolo suo sulla mappa" % kind)
		small[name] = true
	check(WorldView.room_icon(WorldView.offer_node({"kind": "combat", "reward": "relic"})) == null, "combattimento: niente disegno")


## Il bot vede quello che vede chi gioca: la ricompensa nascosta non cambia la sua scelta.
func test_bot_non_conosce_la_ricompensa() -> void:
	var w := World.new("BOTCIECO")
	for hp in [1.0, 0.3]:
		w.player.hp = w.player.max_hp * hp
		for kind in ["combat", "elite", "cursed"]:
			var scores := ["relic", "notes", "heal", "key", "partitura"].map(func(r): return Bot.option_score(w, {"kind": kind, "reward": r}))
			check(scores.all(func(s): return s == scores[0]), "%s, vita %s: stesso valore per ogni ricompensa" % [kind, hp])


## Le icone escono a stanza pulita, una dopo l'altra, e non ci sono più verso le stanze già visitate.
func test_icone_solo_a_stanza_pulita() -> void:
	var w := World.new("SEGNALI")
	var fx := Fx.new()
	var fresh := w.doors.filter(func(d): return int(d.nodeId) < 0)
	check(not fresh.is_empty(), "una porta da aprire")
	for d in fresh:
		w.node.doors[d.index].offer = {"kind": "elite", "reward": "relic"}
	w.cleared = false
	DoorSigns.update(w, fx)
	check(DoorSigns.signs(w, 0.0).is_empty() and not DoorSigns.known(w), "in combattimento né icone né simboli sulla mappa")
	w.cleared = true
	w.tick += 1
	DoorSigns.update(w, fx)
	check(DoorSigns.signs(w, 0.0).is_empty(), "prima si alza la grata")
	w.tick += DoorSigns.START
	DoorSigns.update(w, fx)
	check_eq(DoorSigns.signs(w, 0.0).size(), 1, "esce la prima")
	check(DoorSigns.known(w), "e la mappa mostra i simboli")
	w.tick += DoorSigns.STAGGER * 4
	DoorSigns.update(w, fx)
	check_eq(DoorSigns.signs(w, 0.0).size(), fresh.size(), "poi le altre")
	var home: Dictionary = w.node
	var pick: Dictionary = fresh[0]
	w._open_door(pick)
	DoorSigns.update(w, fx)
	w.enter_node(home, home.doors[pick.index])
	check(not w.doors.any(func(d): return DoorSigns.has_sign(w, d)), "tornando indietro nessuna icona")
