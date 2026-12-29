extends SimCase
## Le quattro stanze nascoste e i loro oggetti (docs/plan/segreti.md §5-6, sim/hidden.gd): sempre raggiungibili, apribili
## senza Voci, mappa identica quando non serve; prove giocate con l'input vero.

const TP := "user://test_nascoste_profile.json"
const TR := "user://test_nascoste_run.json"
const CFG := {"seed": "NASCOSTE", "character": "corifea", "weapon": "arco", "arrangement": "arco_base", "heat": {}, "pool": []}
const IDS := ["muro", "giro", "ascolta", "ora"]


func _clean() -> void:
	for f in [TP, TR, TP + ".tmp", TR + ".tmp", TP + ".bak", TR + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _app(p: Dictionary) -> App:
	_clean()
	Profile.save_profile(p, TP)
	var app := App.new()
	app.profile_path = TP
	app.run_path = TR
	tree.root.add_child(app)
	return app


func _close(app: App) -> void:
	tree.root.remove_child(app)
	app.free()
	_clean()


## Il mondo già davanti al segno di `id`, stanza pulita.
func _front(id: String, weapon := "diapason", voices := 0, seed_text := "SEGNO") -> World:
	var w := World.new(seed_text, {"weapon": weapon, "biome": IDS.find(id), "voices": voices, "hidden": {"missing": [id], "found": []}})
	w.debug_hidden()
	for i in 90:
		w.step(frame())
	check(w.cleared and w.hidden != null and w.hidden.start >= 0, "%s: la prova comincia" % id)
	return w


func _at(w: World, x: float, y: float) -> void:
	w.player.x = x
	w.player.y = y


## Un colpo che parte nel tick `at` con l'arma in mano.
func _blow_at(w: World, at: int) -> void:
	while w.tick < at - 1:
		w.step(frame())
	w.step(frame({"attackPressed": true, "attackHeld": true}))
	for i in 3:
		w.step(frame())


## Esplora scegliendo porte a caso.
func _wander(m: Dictionary, r: Rng) -> Dictionary:
	for guard in 64:
		var f := MapGen.frontier(m)
		if int(m.bossId) >= 0 or f.is_empty():
			break
		var g: Array = f[r.int_below(f.size())]
		MapGen.open_door(m, g[0], g[1])
	return m


# ─── Mappa ─────────────────────────────────────────────────────────────

func test_c_e_sempre_finche_non_la_trovi() -> void:
	var early := 0
	for i in 800:
		var b: Dictionary = GameData.BIOMES[i % 4]
		var id: String = Hidden.BY_BIOME[b.id]
		var m := _wander(MapGen.generate("NASCOSTA%d" % i, b, [], [], [], Hidden.for_map(b.id, Hidden.split([]))), Rng.new(i))
		var gifts: Array = m.nodes.filter(func(n): return n.has("gift"))
		var rooms: Array = m.nodes.filter(func(n): return n.has("hiddenId"))
		check(gifts.size() == 1 and rooms.size() == 1, "una sola, sempre (%s %d: %d)" % [b.id, i, gifts.size()])
		if rooms.is_empty():
			continue
		var r: Dictionary = rooms[0]
		check(r.kind == "combat" and r.size == [1, 1] and r.parts.is_empty() and int(r.layer) >= 2, "in un combattimento normale, dalla seconda scelta")
		check(Hidden.fits(id, r.template), "%s sta bene in %s" % [id, r.template])
		check(gifts[0].gift == Hidden.GIFTS[id] and gifts[0].doors[0].to == r.id, "l'oggetto e la strada per tornare")
		early += 1 if int(r.layer) <= 3 else 0
	print("  entro la terza scelta: %d su 800" % early)


func test_senza_niente_da_trovare_la_mappa_e_quella_di_sempre() -> void:
	for i in 60:
		var b: Dictionary = GameData.BIOMES[i % 5]
		var plain := MapGen.autoplay(MapGen.generate("UGUALE%d" % i, b), i % 3)
		var empty := MapGen.autoplay(MapGen.generate("UGUALE%d" % i, b, [], [], [], Hidden.for_map(b.id, {})), i % 3)
		check_eq(JSON.stringify(empty), JSON.stringify(plain), "identica")
		check(not JSON.stringify(plain).contains("hidden"), "niente campi in più")
	var w := World.new("CODICE", {"weapon": "arco"})
	check(w.hidden == null and w.hidden_ids.is_empty(), "nei codici non ce ne sono")


func test_trovata_meta_delle_crepe_diventa_una_prova() -> void:
	var cracks := 0
	var trials := 0
	for i in 800:
		var b: Dictionary = GameData.BIOMES[(i % 2) * 2]
		var m := MapGen.autoplay(MapGen.generate("CREPE%d" % i, b, [], [], [], Hidden.for_map(b.id, Hidden.split(IDS))))
		check(not m.nodes.any(func(n): return n.has("gift")), "niente oggetto la seconda volta")
		check(m.nodes.filter(func(n): return n.kind == "secret").size() <= 1, "una segreta per mappa, come prima")
		for n in m.nodes:
			if n.secretId >= 0 and n.size == [1, 1]:
				cracks += 1
			if n.has("hiddenId"):
				trials += 1
				check(n.secretId < 0 and m.nodes[n.hiddenId].hidden == Hidden.BY_BIOME[b.id], "la prova al posto della crepa")
	print("  prove %d, crepe %d" % [trials, cracks])
	check(absf(float(trials) / (trials + cracks) - 0.5) < 0.1, "circa metà")


# ─── Prove ─────────────────────────────────────────────────────────────

func test_il_muro_risponde_due_battiti_dopo() -> void:
	for weapon in GameData.WEAPON_IDS:
		for off in [-8, 0, 8]:
			var w := _front("muro", weapon)
			_at(w, w.hidden.x, w.hidden.y + 24)
			_blow_at(w, w.hidden.start + Hidden.ANSWER * T.beat_ticks + off)
			check(w.hidden.open, "%s: colpo a %d dal battito" % [weapon, off])


func test_sbagliare_non_costa_niente() -> void:
	var w := _front("muro")
	_at(w, w.hidden.x, w.hidden.y + 24)
	var hp := w.player.hp
	_blow_at(w, w.hidden.start + 4 * T.beat_ticks)
	check(not w.hidden.open, "un battito prima non vale")
	check(w.hidden.start > w.tick and w.hidden.start - w.tick <= 3 * T.beat_ticks, "si ricomincia dopo due battiti")
	check_eq(w.player.hp, hp, "niente danni")
	_at(w, w.hidden.x, w.hidden.y + 24)
	_blow_at(w, w.hidden.start + Hidden.ANSWER * T.beat_ticks)
	check(w.hidden.open, "al giro dopo si apre")
	# Da lontano non è una risposta, né giusta né sbagliata.
	w = _front("muro")
	_at(w, w.hidden.x, w.hidden.y + 120)
	var start: int = w.hidden.start
	_blow_at(w, start + Hidden.ANSWER * T.beat_ticks)
	check(not w.hidden.open and w.hidden.start == start, "lontano dal muro non conta")


func test_anche_la_voce_puo_rispondere() -> void:
	for weapon in ["diapason", "arco"]:
		var w := _front("muro", weapon, 1)
		_at(w, w.hidden.x, w.hidden.y + 24)
		_blow_at(w, w.hidden.start + 3 * T.beat_ticks)
		check(not w.hidden.open and w.hidden.err < 0, "sull'ultima nota: nessun errore")
		_at(w, w.hidden.x, w.hidden.y + 120)
		for i in 70:
			w.step(frame())
		check(w.hidden.open, "%s: la Voce ripete due battiti dopo e apre" % weapon)


func test_il_giro_torna_alla_prima() -> void:
	for seed_text in ["GIROA", "GIROB", "GIROC", "GIROD"]:
		var w := _front("giro", "diapason", 0, seed_text)
		var h: Dictionary = w.hidden
		var n: int = h.order.size()
		check(n >= 2 and n <= 4, "da due a quattro canne")
		check_eq(range(n).map(func(i): return Hidden.notches(h, h.order[i])), range(1, n + 1), "tacche in ordine")
		for k in n + 1:
			check(not h.open, "non prima di tornare alla prima")
			_dash_to(w, w.organs[h.order[k % n]])
			check_eq(int(h.at), k + 1, "canna %d di %d accordata" % [k + 1, n])
		check(h.open, "chiuso il giro si apre")
		check(w.projectiles.is_empty(), "le canne non hanno sparato")


func test_il_giro_in_disordine_ricomincia() -> void:
	var w := _front("giro", "diapason", 0, "GIROB")
	var h: Dictionary = w.hidden
	_dash_to(w, w.organs[h.order[0]])
	_dash_to(w, w.organs[h.order[0]])
	check_eq(int(h.at), 1, "la stessa canna due volte non è un errore")
	if h.order.size() > 2:
		_dash_to(w, w.organs[h.order[2]])
	else:
		h.last = -1
		_dash_to(w, w.organs[h.order[0]])
	check(int(h.at) == 0 and h.err > 0, "fuori ordine si ricomincia")


## Scatto accanto alla canna mentre si carica.
func _dash_to(w: World, o: Dictionary) -> void:
	for i in 200:
		if w.player.dash_cd <= 0 and w.player.state == "free" and Hidden.cane_charge(w, w.hidden) > 0.1 and Hidden.cane_charge(w, w.hidden) < 0.8:
			break
		w.step(frame())
	_at(w, o.x + 14, o.y - 12)
	w.step(frame({"moveY": 1.0, "dashPressed": true}))
	for i in 24:
		w.step(frame())


func test_chi_ascolta_resta_fermo() -> void:
	var w := _front("ascolta")
	_at(w, w.hidden.x + 10, w.hidden.y + 22)
	w.step(frame({"moveX": -1.0}))
	for i in Hidden.QUIET * T.beat_ticks - 40:
		w.step(frame())
	check(not w.hidden.open and w.hidden.still > 150, "quasi")
	w.step(frame({"attackPressed": true, "attackHeld": true}))
	for i in 60:
		w.step(frame())
	check(not w.hidden.open, "un colpo e si ricomincia da capo")
	w.step(frame({"moveX": 1.0}))
	check_eq(int(w.hidden.still), 0, "anche un passo")
	for i in Hidden.QUIET * T.beat_ticks + 20:
		w.step(frame())
	check(w.hidden.open, "otto battiti di quiete")


func test_l_ora_di_troppo() -> void:
	for weapon in GameData.WEAPON_IDS:
		var w := _front("ora", weapon)
		var ch: Dictionary = w.chimes[w.hidden.bell]
		var hp := w.player.hp
		_at(w, ch.x + 22, ch.y + 8)
		_blow_at(w, w.hidden.start + 5 * T.beat_ticks)
		check(w.hidden.err < 0, "durante i rintocchi si può colpire")
		_blow_at(w, w.hidden.start + 12 * T.beat_ticks)
		check(w.hidden.open, "%s: al tredicesimo battito" % weapon)
		check(w.player.hp == hp and w.tolls.is_empty(), "rintocchi innocui")
	var w2 := _front("ora")
	_at(w2, w2.chimes[w2.hidden.bell].x + 22, w2.chimes[w2.hidden.bell].y + 8)
	_blow_at(w2, w2.hidden.start + 13 * T.beat_ticks)
	check(not w2.hidden.open, "al quattordicesimo è tardi")


# ─── Dentro e fuori ────────────────────────────────────────────────────

func test_dentro_c_e_l_oggetto() -> void:
	for id in IDS:
		var w := _front(id)
		var room: Dictionary = w.node
		Hidden._open(w, w.hidden)
		check(w.events.any(func(e): return e.type == "hiddenFound" and e.id == id), "avvisa il profilo")
		check(w.hidden_ids.missing.is_empty() and w.hidden_ids.found == [id], "da ora è fra le trovate")
		var hx: float = w.hidden.x
		_at(w, hx, w.hidden.y + 14)
		for i in 60:
			w.step(frame({"moveY": -1.0}))
			if w.node.kind == "secret":
				break
		check_eq(w.node.kind, "secret", "%s: dal varco si passa" % id)
		var gifts: Array = w.pickups.filter(func(p): return p.kind == "relic")
		check(gifts.size() == 1 and gifts[0].relic == Hidden.GIFTS[id], "l'oggetto segreto")
		# Salvata e ripresa qui dentro, è ancora la stessa stanza.
		var cp = JSON.parse_string(JSON.stringify(w.checkpoint))
		var w2 := World.new("SEGNO", {"weapon": "diapason", "biome": IDS.find(id), "voices": 0, "hidden": {"missing": [], "found": [id]}})
		check(w2.restore(Profile.ints(cp)), "si riprende")
		check(w2.pickups.any(func(p): return p.kind == "relic" and p.relic == Hidden.GIFTS[id]), "l'oggetto è ancora lì")
		_at(w2, w2.doors[0].x, w2.doors[0].y - 14)
		for i in 60:
			w2.step(frame({"moveY": 1.0}))
			if w2.node.kind != "secret":
				break
		check(int(w2.node.id) == int(room.id) and w2.hidden.open, "si torna nella stanza, col varco aperto")
		check(absf(w2.player.x - hx) < 2 and w2.player.y < w2.ay0 + 40, "davanti al varco")


func test_nel_pool_delle_uniche_solo_dopo() -> void:
	for found in [[], ["ora"], IDS]:
		var w := World.new("POOL", {"weapon": "arco", "hidden": Hidden.split(found)})
		var got := {}
		for i in 400:
			got[w._pick_unique()] = true
		for id in IDS:
			check_eq(got.has(Hidden.GIFTS[id]), found.has(id), "%s con %s" % [id, found])
	# Trovate tutte e sei, ognuna esce la metà di un'unica di sempre: 6 posti su 26.
	var all := World.new("POOL", {"weapon": "arco", "hidden": Hidden.split(Hidden.gifts().keys())})
	var secret := 0
	for i in 4000:
		secret += int(GameData.SECRET_RELICS.has(GameData.RELIC_BY_ID[all._pick_unique()]))
	check(absf(secret / 4000.0 - 6.0 / 26.0) < 0.03, "segrete %d su 4000" % secret)
	var plain := World.new("POOL", {"weapon": "arco"})
	check(Hidden.pool(plain).is_empty(), "mai nei codici")
	for r in GameData.SECRET_RELICS:
		check(not GameData.RELICS.has(r) and not GameData.UNIQUE_RELICS.has(r), "fuori dai sorteggi normali")


# ─── Oggetti ───────────────────────────────────────────────────────────

func test_il_trentatreesimo_nome() -> void:
	var w := sandbox("NOME")
	w.relics.append("trentatreesimo_nome")
	Inventory.rebuild_sources(w)
	var base := w.voices.size()
	for i in 100:
		w.step(frame())
	check_eq(w.voices.size(), base, "non ancora")
	for i in 30:
		w.step(frame())
	check_eq(w.voices.size(), base + 1, "fermo quattro battiti: una Voce in più")
	for i in 60:
		w.step(frame({"moveX": 1.0}))
	check_eq(w.voices.size(), base + 1, "resta mentre ti muovi")
	w.refresh_stats()
	check_eq(w.voices.size(), base + 1, "e quando cambiano le statistiche")
	w.player.invuln = 0
	Combat.hurt_player(w, 5, 1, 0)
	check_eq(w.voices.size(), base, "un colpo subito e se ne va")


func test_la_canna_maestra() -> void:
	var w := World.new("MAESTRA", {"weapon": "arco"})
	w.relics.append("canna_maestra")
	Inventory.rebuild_sources(w)
	var id := MapGen.open_door(w.map, 0, MapGen.frontier(w.map)[0][1])
	var n: Dictionary = w.map.nodes[id]
	n.kind = "combat"
	n.template = "gorgo"
	w.enter_node(n, n.doors[0])
	var mine: Array = w.organs.filter(func(o): return o.has("master"))
	check_eq(mine.size(), 1, "una canna in più")
	check(w.obstacles.all(func(o): return o.has("organ") or MathX.hypot(o.x - mine[0].x, o.y - mine[0].y) > o.r + 20), "in un posto libero")
	w.room_waves = []
	w.enemies.clear()
	spawn(w, "basso", mine[0].x + 90, mine[0].y).hp = 1e6
	w.player.invuln = 1 << 30
	for i in 300:
		w.step(frame())
		check(not w.projectiles.any(func(p): return not p.friendly and p.kind == "wave"), "a te non spara")
	while EnvSys.organ_warn(w, mine[0]) <= 0.2:
		w.step(frame())
	_at(w, mine[0].x + 12, mine[0].y - 14)
	w.step(frame({"moveY": 1.0, "dashPressed": true}))
	check(mine[0].tuned, "si accorda con lo scatto")
	var shots := 0
	for i in 40:
		w.step(frame())
		shots = maxi(shots, w.projectiles.filter(func(p): return p.friendly and p.kind == "wave").size())
	check(shots > 0, "e spara ai nemici")
	# Rientrando la canna è allo stesso posto.
	w.enemies.clear()
	w.cleared = true
	w.enter_node(w.map.nodes[0], null)
	w.enter_node(n, n.doors[0])
	check(w.organs.any(func(o): return o.has("master") and o.x == mine[0].x and o.y == mine[0].y), "sta dov'era")


func test_il_foglio_bianco() -> void:
	var fam := GameData.relics_of_timbro("organo").filter(func(r): return GameData.relic_timbri(r.id) == ["organo"])
	var one: String = GameData.relics_of_timbro("archi").filter(func(r): return GameData.relic_timbri(r.id) == ["archi"])[0].id
	check_eq(Inventory.timbro_counts(["foglio_bianco"]), {}, "da solo non vale niente")
	check_eq(Inventory.timbro_counts([one, fam[0].id, fam[1].id, "foglio_bianco"]), {"archi": 1, "organo": 3}, "va dove ne hai di più")
	check_eq(Inventory.timbro_counts([one, fam[0].id, "foglio_bianco"]), {"archi": 2, "organo": 1}, "a pari merito, al primo arrivato")
	var w := sandbox("FOGLIO")
	w.relics = [fam[0].id, fam[1].id]
	Inventory.rebuild_sources(w)
	check(not w.forms.has("organo"), "due non bastano")
	w.relics.append("foglio_bianco")
	Inventory.rebuild_sources(w)
	check(w.forms.has("organo"), "col foglio la Forma arriva")


func test_il_tredicesimo_rintocco() -> void:
	var w := sandbox("TREDICI")
	w.relics.append("tredicesimo_rintocco")
	Inventory.rebuild_sources(w)
	var e := dummy(w, w.player.x + 60, w.player.y)
	for i in 12:
		Combat.hit_enemy(w, e, hit({}, true))
	check(w.tolls.is_empty(), "dodici colpi: niente")
	Combat.hit_enemy(w, e, hit({}, true))
	check_eq(w.tolls.size(), 1, "al tredicesimo parte il rintocco")
	var hp := e.hp
	w.player.invuln = 0
	var mine := w.player.hp
	for i in 60:
		w.step(frame())
	check(e.hp < hp, "ferisce i nemici")
	check_eq(w.player.hp, mine, "non te")


# ─── Profilo e schermate ───────────────────────────────────────────────

func test_trovata_resta_nel_profilo() -> void:
	var app := _app(Profile.new_profile())
	app.launch(CFG.duplicate(), true)
	check_eq(app.game.w.hidden_ids, Hidden.split([]), "una run valida le ha tutte e quattro")
	check_eq(int(app.codex_entries("reliquie").size()), GameData.ALL_RELICS.size() - GameData.SECRET_RELICS.size(), "il Codex non lascia posti vuoti")
	app._on_hidden("muro")
	app._on_hidden("muro")
	check_eq(Profile.load_profile(TP).secrets, ["muro"], "salvata subito, una volta sola")
	check_eq(app.last_hidden, ["muro"], "la dice il riepilogo")
	app.launch(CFG.duplicate(), true)
	check_eq(app.game.w.hidden_ids, Hidden.split(["muro"]), "la run dopo lo sa")
	app.launch(CFG.duplicate(), false)
	check(app.game.w.hidden_ids.is_empty(), "mai nelle run che non valgono")
	app.launch(CFG.duplicate(), true, {"kind": "daily", "id": "2026-01-01"})
	check(app.game.w.hidden_ids.is_empty(), "mai nelle sfide")
	app.profile.seen.relics.append("foglio_bianco")
	check(app.codex_entries("reliquie").any(func(e): return e.name == GameData.t("relic.foglio_bianco.name")), "avuto, compare")
	_close(app)


func test_gli_indizi_dei_segreti_che_ci_sono_sono_aperti() -> void:
	for h in Pages.HINTS:
		check_eq(h.open, Hidden.gifts().has(h.id) or Feats.IDS.has(h.id), "indizio %s" % h.id)


func test_testi_e_disegni() -> void:
	for id in IDS:
		var gift: String = Hidden.GIFTS[id]
		for lang in ["it", "en"]:
			GameData.lang = lang
			for k in ["hidden.%s" % id, "relic.%s.name" % gift, "relic.%s.desc" % gift]:
				check(GameData.t(k) != k, "%s (%s)" % [k, lang])
		GameData.lang = "it"
		check(PixelArt._anim_index("items").keys.has("relic:" + gift), "%s ha il suo disegno" % gift)
