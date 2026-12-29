extends SimCase
## Le imprese che sbloccano i personaggi (docs/plan/segreti.md §3, sim/feats.gd): regole, profilo, Organo, debutti e Leggio.

const TP := "user://test_imprese_profile.json"
const TR := "user://test_imprese_run.json"
const CFG := {"seed": "IMPRESE", "character": "corifea", "weapon": "arco", "arrangement": "arco_base", "heat": {}, "pool": []}
const ALL := ["solista", "gemella", "organista", "muta", "campanaro"]


func _clean() -> void:
	for f in [TP, TR, TP + ".tmp", TR + ".tmp", TP + ".bak", TR + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _app(p: Variant = null) -> App:
	if p != null:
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


func _world(biome := 0, over := {}) -> World:
	var o := {"biome": biome, "secrets": ALL.duplicate()}
	o.merge(over, true)
	return World.new("IMPRESE", o)


func _beat(w: World, chords := 0, id := "") -> void:
	var n := w.debug_boss_room()
	if id != "":
		n.boss = id
		n.template = MapGen.boss_room(w.biome, id)
	w.enter_node(n)
	w.room_chords = chords
	w.boss.dead = true
	w.on_boss_death(w.boss)


## Una stanza «?» con quell'evento, e la sua prima opzione scelta.
func _event(w: World, id: String, option := 0) -> void:
	var n := w.debug_room("event")
	n.event = id
	w.enter_node(n)
	w._make_event_choice(option)


func _feats(w: World) -> Array:
	return w.events.filter(func(e): return e.type == "feat").map(func(e): return e.id)


# ─── Regole ────────────────────────────────────────────────────────────

func test_solista_senza_accordi() -> void:
	var w := _world()
	_beat(w, 1)
	check_eq(_feats(w), [], "un Accordo basta a perderla")
	w = _world()
	_beat(w)
	check_eq(_feats(w), ["solista"], "zero Accordi contro un boss")
	check(not w.secrets.has("solista"), "e non serve più")
	w.events.clear()
	w.advance_biome()
	_beat(w)
	check_eq(_feats(w), [], "una volta sola")
	w = _world()
	w.enter_node(w.debug_room("miniboss"))
	w.boss.dead = true
	w.on_boss_death(w.boss)
	check_eq(_feats(w), [], "i mini-boss non contano")


## Il conteggio a schermo segue la stessa regola.
func test_conteggio_solo_contro_i_boss() -> void:
	var w := _world()
	check(not Feats.counting(w), "non nelle stanze normali")
	w.enter_node(w.debug_boss_room())
	check(Feats.counting(w), "contro il boss sì")
	w.secrets.erase("solista")
	check(not Feats.counting(w), "non più quando il Solista c'è")


## Con ogni Strumento si può combattere senza Accordi: si colpisce, poi si lascia rispondere la Voce.
func test_zero_accordi_possibile_con_ogni_strumento() -> void:
	for weapon in GameData.WEAPON_IDS:
		var chords := []
		var hurt := []
		for rest in [0, 90]:
			var w := sandbox("ZERO", weapon)
			var d := dummy(w, w.player.x + 26, w.player.y, 1000000.0)
			var x := w.player.x
			var y := w.player.y
			for t in 1500:
				var f := InputFrame.new()
				f.aim_x = 1.0
				f.aim_dist = 26.0
				var k: int = t % (45 + rest)
				f.attack_held = k < 45
				f.attack_pressed = k % 15 == 0 and k < 45
				w.player.x = x
				w.player.y = y
				w.step(f)
			chords.append(w.room_chords)
			hurt.append(d.max_hp - d.hp)
		print("    %s: Accordi %s, danno %s" % [weapon, chords, hurt])
		check_eq(chords[1], 0, "%s: a colpi alterni nessun Accordo" % weapon)
		check(hurt[1] > 0, "%s: e i colpi arrivano" % weapon)


func test_gemella_vince_lo_specchio() -> void:
	var w := _world()
	_event(w, "specchio_nero")
	check_eq(_feats(w), [], "affrontarlo non basta")
	w.enemies.clear()
	w.room_waves = []
	w._clear_room()
	check_eq(_feats(w), ["gemella"], "vinto il combattimento")
	w = _world()
	_event(w, "specchio_nero", 1)
	check_eq(_feats(w), [], "lasciarlo stare no")


func test_organista_forma_dell_organo() -> void:
	var w := _world()
	var pipes: Array = GameData.RELICS.filter(func(r): return GameData.relic_timbri(r.id) == ["organo"])
	w.add_relic(pipes[0].id)
	w.add_relic(pipes[1].id)
	check_eq(_feats(w), [], "due canne non bastano")
	w.add_relic(pipes[2].id)
	check_eq(_feats(w), ["organista"], "alla terza sì")


func test_muta_dona_e_batte_il_boss() -> void:
	var w := _world()
	_event(w, "coro_dei_muti")
	check_eq(_feats(w), [], "donare non basta")
	_beat(w, 5)
	check_eq(_feats(w), ["muta"], "dopo il boss di quel bioma sì")
	w = _world()
	_event(w, "coro_dei_muti", 1)
	_beat(w, 5)
	check_eq(_feats(w), [], "ascoltare non è donare")
	w = _world()
	_event(w, "coro_dei_muti")
	w.advance_biome()
	_beat(w, 5)
	check_eq(_feats(w), [], "vale solo il boss dello stesso bioma")


func test_campanaro_con_la_campanara_salva() -> void:
	var w := _world(3, {"meet": ["campanara"]})
	_beat(w, 5)
	check_eq(_feats(w), [], "se lei manca ancora no")
	w = _world(3)
	_beat(w, 5)
	check_eq(_feats(w), ["campanaro"], "con lei salva sì")
	w = _world(2)
	_beat(w, 5)
	check_eq(_feats(w), [], "solo nel Campanile")
	w = _world(3, {"meet": ["campanara"]})
	w.enter_node(w.debug_room("meet"))
	Meeting._save(w)
	_beat(w, 5)
	check_eq(_feats(w), ["campanaro"], "vale anche salvarla nella stessa run")


func test_da_capo_non_conta() -> void:
	var w := _world()
	w.loop = 1
	_beat(w)
	check_eq(_feats(w), [], "niente imprese nel Da capo")


# ─── Mappa ─────────────────────────────────────────────────────────────

func test_mappa_uguale_senza_segreti() -> void:
	for i in 40:
		var b: Dictionary = GameData.BIOMES[i % 4]
		var a := MapGen.autoplay(MapGen.generate("MAPPA%d" % i, b))
		check(not a.has("wanted"), "niente campi in più")
		check_eq(MapGen.map_hash(a), MapGen.map_hash(MapGen.autoplay(MapGen.generate("MAPPA%d" % i, b, [], Feats.wanted_events(["solista", "organista", "campanaro"])))), "chi non dipende da un evento non la cambia")


func test_meta_degli_eventi() -> void:
	var wanted := Feats.wanted_events(ALL)
	check_eq(wanted, ["specchio_nero", "coro_dei_muti"], "i due eventi")
	var seen := [0, 0]
	var total := 0
	for i in 400:
		for k in 2:
			var m := MapGen.generate("EVENTI%d" % i, GameData.BIOMES[i % 4], [], wanted if k == 1 else [])
			for n in MapGen.autoplay(m).nodes:
				if n.kind == "event":
					total += k
					if wanted.has(n.event):
						seen[k] += 1
	print("    eventi che servono: %d senza, %d con, su %d" % [seen[0], seen[1], total])
	check(seen[1] > total * 0.45 and seen[1] < total * 0.75, "circa metà, più quelli capitati per caso")


# ─── Salvataggio ───────────────────────────────────────────────────────

func test_ripresa_ricorda_muti_e_campanara() -> void:
	var cfg := CFG.duplicate()
	cfg.secrets = ALL.duplicate()
	cfg.meet = ["campanara"]
	var w := RunSave.world_for(cfg, false)
	w.muti_biome = 0
	w.meet.erase("campanara")
	var cp: Dictionary = JSON.parse_string(JSON.stringify(w._make_checkpoint(w.node, null)))
	var r := RunSave.world_for(cfg, false)
	check(r.restore(cp), "si riprende")
	check_eq(r.muti_biome, 0, "la vita data ai muti")
	check(not r.meet.has("campanara"), "e la Campanara salva")
	check(not World.new("X", {})._make_checkpoint(w.node, null).has("feats"), "senza segreti niente campi in più")


func test_si_salva_subito_e_una_volta() -> void:
	var app := _app(Profile.new_profile(0))
	app.launch(CFG, true)
	check_eq(app.run_cfg.secrets, ALL + ["amanuense", "prima_voce"], "la run sa chi manca")
	check(not RunCode.decode(app.run_code()).has("secrets"), "il codice da condividere non ne parla")
	_beat(app.game.w)
	app.game._handle_events()
	check(Profile.load_profile(TP).unlocks.has("char_solista"), "nel profilo appena cade il boss")
	app.game.fx.banner_life = 0.0
	app._process(0.016)
	check(app.game.fx.banner.contains(app.char_name("solista")), "e una scritta lo dice")
	app.end_run("abandon")
	check_eq(app.last_feats, ["solista"], "il riepilogo lo ricorda")
	check(app.char_unlocked("solista"), "abbandonare non lo toglie")
	app.launch(CFG, true)
	check(not app.run_cfg.secrets.has("solista"), "nella run dopo non si cerca più")
	_close(app)
	_clean()


func test_sfide_e_run_non_valide() -> void:
	var app := _app(Profile.new_profile(0))
	for o in [[false, null], [true, {"kind": "daily", "id": "D20261209"}]]:
		app.launch(CFG, o[0], o[1])
		check_eq(app.run_cfg.secrets, [], "niente imprese")
		_beat(app.game.w)
		app.game._handle_events()
		check(not app.profile.unlocks.has("char_solista"), "e nessun personaggio")
	_close(app)
	_clean()


# ─── Organo, debutti, Leggio ───────────────────────────────────────────

func test_organo_e_debutti_senza_personaggi() -> void:
	var p := Profile.new_profile()
	p.echi = 100000
	check(Unlocks.buy_unlock(p, "char_solista") == null, "un personaggio non si compra")
	for i in 40:
		var d := Unlocks.grant_debut(p)
		p = d.profile
		if d.unlocked == "" and not Unlocks.shop_list(p).is_empty():
			p = Unlocks.buy_unlock(p, Unlocks.shop_list(p)[0].id)
	check(Unlocks.shop_list(p).is_empty(), "comprato tutto")
	check_eq(p.unlocks.size(), GameData.UNLOCKS.size() - 5, "tutto tranne i cinque personaggi")
	check(not p.unlocks.any(func(id): return id.begins_with("char_")), "nessun personaggio fra gli acquisti e i regali")


## Chi era a metà della scala vecchia tiene i personaggi e riceve tutto il resto.
func test_scala_vecchia_a_meta() -> void:
	var p := Profile.new_profile()
	p.runs = 3
	p.debut = 3
	p.unlocks = ["relics_ottone", "char_solista", "boons_duetti"]
	p = Profile.migrate(p)
	check(p.unlocks.has("char_solista"), "il Solista resta")
	check_eq(Feats.missing(p), ["gemella", "organista", "muta", "campanaro", "amanuense", "prima_voce"], "mancano gli altri")
	var got := []
	for i in 7:
		var d := Unlocks.grant_debut(p)
		p = d.profile
		got.append(d.unlocked)
	check_eq(got[0], "arr_arco_balestra", "riprende da quello che non ha")
	check(not got.has(""), "ancora sette regali")
	check_eq(Unlocks.grant_debut(p).unlocked, "", "poi basta")


func test_leggio_sagome_e_indizi() -> void:
	var p := Profile.new_profile(0)
	p.unlocks = ["char_gemella"]
	var app := _app(p)
	app.open_setup("menu", null)
	var cards: Array = app.screen.choice_rows[0]
	check_eq(cards.size(), 6, "i due segreti non ci sono")
	for i in cards.size():
		var id: String = GameData.CHARACTERS[i].id
		if app.char_unlocked(id):
			check_eq(cards[i].label, app.char_name(id), "%s: col suo nome" % id)
			continue
		check_eq(cards[i].label, GameData.t("setup.locked"), "%s: senza nome" % id)
		check_eq(cards[i].desc, GameData.t("feat.%s.hint" % id), "%s: con l'indizio" % id)
		check(cards[i].desc != "feat.%s.hint" % id, "%s: testo vero" % id)
	_close(app)
	_clean()


func test_testi_nelle_due_lingue() -> void:
	var t: Dictionary = GameData._module("secrets_gd").I18N
	check_eq(t.it.keys(), t.en.keys(), "stesse chiavi")
	for id in ALL:
		check(t.it.has("feat.%s.hint" % id), id)
