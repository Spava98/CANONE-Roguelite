extends TestCase
## Ondate uguali alla versione TS (golden/waves.json); mappe uguali ai vettori di Godot (golden/maps_gd.json).


## Mappa esplorabile (docs/plan/mappa-esplorabile.md, revisione 2): la mappa nasce attraversando le porte, quindi i
## vettori di golden/maps_gd.json (stessi seed e biomi di maps.json, registrati da tests/gen_runs_gd.gd) sono la mappa
## esplorata con una regola fissa: sempre la prima porta da aprire, fino al boss.
static func maps() -> Array:
	var g = JSON.parse_string(FileAccess.get_file_as_string("res://tests/golden/maps.json"))
	var biomes := {}
	for b in GameData.BIOMES:
		biomes[b.id] = b
	var out := []
	for row in g:
		var m := MapGen.autoplay(MapGen.generate(row.seed, biomes[row.biome]))
		out.append({"seed": row.seed, "biome": row.biome, "hash": MapGen.map_hash(m)})
	return out


func test_maps_match_gd() -> void:
	var g = golden("maps_gd.json")
	if g == null:
		return
	var got := maps()
	check_eq(got.size(), g.size(), "mappe")
	for i in mini(got.size(), g.size()):
		check_eq(got[i].hash, g[i].hash, "mappa %s / %s" % [got[i].seed, got[i].biome])
		var first: String = "timbro" if got[i].biome == GameData.BIOMES[0].id else "notes"
		check(String(got[i].hash).contains("|0.start.%s." % first), "oggetto iniziale solo nel primo bioma")


## Esplora a caso (porta dal seed del test) finché c'è il boss, controllando le regole a ogni passo.
func _explore(seed_text: String, biome: Dictionary) -> Dictionary:
	var m := MapGen.generate(seed_text, biome)
	var r := Rng.new(Rng.hash_string(seed_text + "::test"))
	for step in 40:
		if int(m.bossId) >= 0:
			break
		var f := MapGen.frontier(m)
		check(not f.is_empty(), "%s: sempre una porta da aprire" % seed_text)
		if f.is_empty():
			break
		check(f.all(func(g): return g[0] == f[0][0]), "%s: le porte da aprire sono tutte nell'ultima stanza" % seed_text)
		var from: Dictionary = m.nodes[f[0][0]]
		var kinds := f.map(func(g): return MapGen.door_options(m, from, g[1])[0].kind)
		var c := MapGen.next_choice(m)
		for k in kinds:
			check(not m.banned.has(k), "%s: un tipo sparito non torna (%s)" % [seed_text, k])
			if c > int(m.n):
				check_eq(k, "ante", "%s: dopo %d scelte solo l'Anticamera" % [seed_text, int(m.n)])
			elif MapGen.UNIQUE.has(k):
				check_eq(kinds.count(k), 1, "%s: un tipo unico per stanza" % seed_text)
		var pick: Array = f[r.int_below(f.size())]
		var id := MapGen.open_door(m, pick[0], pick[1])
		check(id >= 0, "%s: la porta si apre" % seed_text)
		check(from.doors.all(func(d): return int(d.to) >= 0 or d.dead), "%s: le altre porte si chiudono" % seed_text)
	return m


func test_regole_della_mappa() -> void:
	for i in 30:
		var biome: Dictionary = GameData.BIOMES[i % 4]
		var m := _explore("MAPPA%d" % i, biome)
		check(int(m.n) >= int(biome.roomsMin) - 1 and int(m.n) <= int(biome.roomsMax) - 1, "scelte 7–8")
		check(int(m.bossId) >= 0, "il boss c'è sempre")
		check_eq(int(m.choices), int(m.n), "il boss arriva dopo tutte le scelte")
		var ante: Dictionary = m.nodes[m.anteId]
		check(ante.kind == "shop" and ante.fountain, "l'Anticamera è un negozio con la fontana")
		check(ante.doors.any(func(d): return int(d.to) == int(m.bossId)), "dall'Anticamera al boss")
		check(MapGen.frontier(m).is_empty(), "dopo l'Anticamera nessuna porta nuova")
		# Celle: ogni stanza della griglia occupa le sue, senza sovrapposizioni, e le porte sono a coppie.
		var seen := {}
		for n in m.nodes:
			if n.offgrid:
				continue
			for c in MapGen.cells_of(n):
				var k := "%d,%d" % [c.x, c.y]
				check(not seen.has(k), "celle senza sovrapposizioni")
				seen[k] = true
				check_eq(int(m.cells[k]), int(n.id), "cella registrata")
			if n.kind != "combat":
				check(n.size == [1, 1], "solo i combattimenti sono grandi")
			for d in n.doors:
				if int(d.to) < 0 or d.dead:
					continue
				var t: Dictionary = m.nodes[d.to]
				check(t.doors.any(func(e): return int(e.to) == int(n.id)), "porta di ritorno")
		var counts := {}
		for n in m.nodes:
			counts[n.kind] = int(counts.get(n.kind, 0)) + 1
		check(int(counts.get("event", 0)) <= 1, "al più un incontro «?» per piano")
		check(int(counts.get("fountain", 0)) <= 1, "al più una fonte")
		for key in m.ghosts:
			check(not m.cells.has(key), "una stanza scartata non è sotto una vera")


func test_stesse_scelte_stessa_mappa() -> void:
	var a := MapGen.autoplay(MapGen.generate("UGUALE"), 1)
	var b := MapGen.autoplay(MapGen.generate("UGUALE"), 1)
	check_eq(MapGen.map_hash(a), MapGen.map_hash(b), "stesse scelte, stessa mappa")
	var c := MapGen.autoplay(MapGen.generate("UGUALE"), 0)
	check(MapGen.map_hash(a) != MapGen.map_hash(c), "scelte diverse, mappa diversa")


func test_porte_chiuse_e_tipi_unici() -> void:
	var m := MapGen.generate("PORTE")
	var f := MapGen.frontier(m)
	check(f.size() >= 2, "la stanza iniziale ha almeno due uscite")
	var offers := f.map(func(g): return MapGen.door_options(m, m.nodes[0], g[1])[0])
	check_eq(offers, f.map(func(g): return MapGen.door_options(m, m.nodes[0], g[1])[0]), "il tipo della porta è fisso")
	MapGen.open_door(m, 0, f[0][1])
	check_eq(m.ghosts.size(), f.size() - 1, "le stanze scartate restano sbarrate")
	for i in range(1, offers.size()):
		if MapGen.UNIQUE.has(offers[i].kind) and offers[i].kind != offers[0].kind:
			check(m.banned.has(offers[i].kind), "%s scartato: sparito per il bioma" % offers[i].kind)
	check(m.nodes[0].doors.all(func(d): return int(d.to) >= 0 or d.closed), "porte scartate chiuse")
	# Il bioma dopo ha la sua mappa: il pool è di nuovo pieno.
	check(MapGen.generate("PORTE", GameData.BIOMES[1]).banned.is_empty(), "al bioma dopo i tipi tornano")


func test_mini_boss_stanza_unica() -> void:
	# Scartato, il mini-boss sparisce; preso, la stanza dopo offre Bottega e/o Fonte.
	var m := MapGen.generate("MINI")
	var offered := false
	for step in 20:
		var f := MapGen.frontier(m)
		if f.is_empty() or int(m.bossId) >= 0:
			break
		var kinds := f.map(func(g): return MapGen.door_options(m, m.nodes[g[0]], g[1])[0].kind)
		var mi := kinds.find("miniboss")
		if offered:
			check(mi < 0, "scartato, non torna")
		if mi >= 0 and f.size() >= 2:
			offered = true
			MapGen.open_door(m, f[1 - mi if mi <= 1 else 0][0], f[1 - mi if mi <= 1 else 0][1])
			check(m.banned.has("miniboss"), "scartato, sparito")
		else:
			MapGen.open_door(m, f[0][0], f[0][1])
	check(offered, "offerto almeno una volta")
	check(not m.nodes.any(func(n): return n.kind == "miniboss"), "scartato, mai nella mappa")
	var w := World.new("MINI")
	var mb := w.debug_room("miniboss")
	check(not mb.is_empty(), "si può prendere")
	var f2 := MapGen.frontier(w.map)
	var kinds2 := f2.map(func(g): return MapGen.door_options(w.map, w.map.nodes[g[0]], g[1])[0].kind)
	if not (w.map.banned.has("shop") and w.map.banned.has("fountain")):
		check(kinds2[0] in ["shop", "fountain"], "dopo il mini-boss, Bottega o Fonte: %s" % [kinds2])


## Due stanze aperte che si toccano sono sempre collegate, nei due versi e con una porta sola; il boss solo all'Anticamera.
func test_stanze_vicine_collegate() -> void:
	var extra := 0
	for i in 80:
		var tag := "VICINE%d" % i
		var m := _explore(tag, GameData.BIOMES[i % 4])
		for n in m.nodes:
			if n.offgrid:
				continue
			var near := {}
			for c in MapGen.cells_of(n):
				for s in MapGen.SIDES:
					var id := int(m.cells.get(MapGen._ck(c + MapGen.DIR[s]), -1))
					if id >= 0 and id != int(n.id):
						near[id] = true
			var full: bool = n.kind == "shop" and n.fountain and n.doors.size() >= 4
			for id in near:
				var o: Dictionary = m.nodes[id]
				var there: Array = n.doors.filter(func(d): return int(d.to) == id)
				var back: Array = o.doors.filter(func(d): return int(d.to) == int(n.id))
				if n.kind == "boss" or o.kind == "boss":
					check(there.is_empty() or o.id == m.anteId or n.id == m.anteId, "%s: boss solo dall'Anticamera" % tag)
					continue
				if full or (o.kind == "shop" and o.fountain and o.doors.size() >= 4):
					continue
				check(there.size() == 1 and back.size() == 1, "%s: %d e %d collegate da una porta (%d/%d)" % [tag, n.id, id, there.size(), back.size()])
				if there.size() == 1 and back.size() == 1:
					check(not there[0].dead and not back[0].dead, "%s: porta %d-%d aperta" % [tag, n.id, id])
					check_eq(back[0].side, MapGen.OPPOSITE[there[0].side], "%s: lati opposti" % tag)
					if absi(int(n.id) - id) > 1:
						extra += 1
	check(extra > 40, "collegamenti in più rispetto al percorso: %d" % extra)


## Le stanze aperte non si ammassano: oltre al percorso (N−1 contatti fra N stanze) se ne toccano poche. Prima della
## preferenza per le celle isolate (MapGen._crowding) erano più del doppio.
func test_mappa_ariosa() -> void:
	var extra := 0
	var maps := 120
	for i in maps:
		var m := _explore("ARIA%d" % i, GameData.BIOMES[i % 4])
		var touching := {}
		var rooms := {}
		for k in m.cells:
			var id := int(m.cells[k])
			rooms[id] = true
			var p := String(k).split(",")
			for s in ["e", "s"]:
				var o := int(m.cells.get(MapGen._ck(Vector2i(int(p[0]), int(p[1])) + MapGen.DIR[s]), -1))
				if o >= 0 and o != id:
					touching["%d/%d" % [mini(o, id), maxi(o, id)]] = true
		extra += touching.size() - (rooms.size() - 1)
	check(float(extra) / maps < 0.6, "contatti in più per mappa: %.2f" % (float(extra) / maps))


func test_stanze_grandi_e_porte_libere() -> void:
	var big := 0
	for i in 40:
		var m := _explore("GRANDE%d" % i, GameData.BIOMES[0])
		for n in m.nodes:
			if n.size == [1, 1] or n.offgrid:
				continue
			big += 1
			check_eq(n.parts.size(), int(n.size[0]) * int(n.size[1]), "un template per cella")
			var l := Layout.build_room(n, true)
			var a := MapGen.arena(n)
			check(a.size.x > 448 or a.size.y > 232, "arena più grande")
			for d in n.doors:
				var pt := MapGen.entry_pos(n, d)
				check(a.has_point(pt), "ingresso dentro l'arena")
				for o in l.obstacles:
					if not o.has("organ") and not o.has("chime"):
						check(Vector2(o.x, o.y).distance_to(pt) >= o.r + 28, "porta libera da colonne")
	check(big > 5, "stanze grandi in 40 mappe: %d" % big)


func test_waves_match_ts() -> void:
	var g = golden("waves.json")
	if g == null:
		return
	for row in g:
		var rng := Rng.new(Rng.hash_string("%s::%d::%s" % [row.seed, int(row.depth), "true" if row.elite else "false"]))
		var waves := Director.plan_enemy_waves(int(row.depth), rng, row.elite)
		var got := []
		for wv in waves:
			var ids := []
			for e in wv:
				ids.append("%s+%s" % [e.def.id, e.elite] if e.elite != null else e.def.id)
			got.append(ids)
		check_eq(got, row.waves, "ondate %s prof. %d élite %s" % [row.seed, row.depth, row.elite])
