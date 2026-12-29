extends SimCase
## Tutti i segreti insieme (docs/plan/segreti.md §16): stesso profilo, stessa run, salvataggio e ripresa. Le regole una per una
## stanno in test_imprese, test_fogli, test_nascoste, test_trofei e test_segreti_pg.

const TP := "user://test_segreti_insieme_profile.json"
const TR := "user://test_segreti_insieme_run.json"
const CFG := {"seed": "INSIEME", "character": "corifea", "weapon": "diapason", "arrangement": "diapason_base", "heat": {}, "pool": []}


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


func _pages() -> Array:
	return GameData.FRAGMENTS.map(func(f): return f.id)


func _find_all(app: App) -> void:
	for id in Feats.IDS:
		app.game.w.emit({"type": "feat", "id": id})
	for id in _pages():
		app.game.w.emit({"type": "page", "id": id})
	for id in Hidden.gifts():
		app.game.w.emit({"type": "hiddenFound", "id": id})
	app.game._handle_events()


## Dal profilo vuoto a tutto trovato, in una run abbandonata: resta tutto, e la run dopo è quella di chi ha finito.
func test_tutto_in_una_run() -> void:
	var app := _app(Profile.new_profile(0))
	app.launch(CFG, true)
	check_eq(app.game.w.secrets.size(), 7, "sette personaggi da trovare")
	check_eq(app.game.w.pages.size(), 8, "otto fogli")
	check_eq(app.game.w.hidden_ids.missing.size(), 6, "sei oggetti")
	_find_all(app)
	app.end_run("abandon")
	var p := Profile.load_profile(TP)
	check_eq([Feats.missing(p), Pages.missing(p), Hidden.split(p.secrets).missing], [[], [], []], "niente da cercare")
	check_eq(p.unlocks.filter(func(u): return u.begins_with("char_")).size(), 7, "nessuno due volte")
	app.launch(CFG, true)
	check_eq(Hidden.pool(app.game.w).size(), 6, "i sei oggetti fra le uniche")
	check(app.game.w.secrets.is_empty() and app.game.w.pages.is_empty(), "e nient'altro")
	_close(app)


## Il riepilogo di una run con tutto trovato sta nel pannello, nelle due lingue.
func test_riepilogo_ci_sta() -> void:
	for lang in ["it", "en"]:
		var p := Profile.new_profile(0)
		p.settings.lang = lang
		var app := _app(p)
		app.launch(CFG, true)
		_find_all(app)
		app.end_run("abandon")
		app.show_summary()
		var y := 62
		for l in app.summary_lines:
			y += PixelArt.wrap(l[0], 370).size() * 11 + 2
		check(y <= 224, "%s: finisce a %d, i pulsanti a 226" % [lang, y])
		_close(app)
	GameData.lang = "it"


## Salvata entrando in una stanza e ripresa: manca ancora ciò che mancava, e la mappa è la stessa.
func test_ripresa_identica() -> void:
	var cfg := CFG.duplicate()
	cfg.merge({"meet": Profile.RETURNS, "secrets": Feats.IDS, "pages": _pages(), "hidden": Hidden.split([])})
	for seed_n in 3:
		cfg.seed = "INSIEME%d" % seed_n
		var a := RunSave.world_for(cfg, false)
		var ba := Bot.new()
		var saved = null
		for i in 60 * 60 * 6:
			a.step(ba.input(a))
			var entered := a.events.any(func(e): return e.type == "roomEnter")
			a.events.clear()
			if a.phase != "room" and a.phase != "event":
				break
			if entered and a.rooms_cleared >= 4:  # si salva entrando in una stanza
				saved = JSON.parse_string(JSON.stringify({"cfg": cfg, "trueFinal": false, "cp": a.checkpoint}))
				break
		check(saved != null, "%s arriva alla quinta stanza" % cfg.seed)
		if saved == null:
			continue
		var b := RunSave.resume(saved)
		check(b != null, "si riprende")
		check_eq(b.secrets, a.secrets, "imprese")
		# Un foglio letto lo ricorda il profilo, che lo toglie alla ripresa (App.launch).
		check(a.pages.all(func(id): return b.pages.has(id)), "fogli")
		check_eq(b.hidden_ids, a.hidden_ids, "stanze e oggetti")
		check_eq(JSON.stringify(b.map.nodes.map(func(n): return [n.kind, n.get("template"), n.get("hidden")])), JSON.stringify(a.map.nodes.slice(0, b.map.nodes.size()).map(func(n): return [n.kind, n.get("template"), n.get("hidden")])), "stessa mappa")


## Sfide, codici altrui e run non valide: un profilo che ha tutto e uno vuoto giocano la stessa partita.
func test_sfide_uguali_per_tutti() -> void:
	var maps := []
	for full in [false, true]:
		var p := Profile.new_profile(0)
		if full:
			p.unlocks = Feats.IDS.map(func(id): return "char_" + id)
			p.pages = _pages()
			p.secrets = Hidden.gifts().keys()
			p.returns = Profile.all_returned()
		var app := _app(p)
		var got := []
		for o in [[true, {"kind": "daily", "id": "D20261209"}], [false, null]]:
			app.launch(CFG, o[0], o[1])
			var w := app.game.w
			got.append(JSON.stringify([w.map, w.secrets, w.pages, w.hidden_ids, w.meet]))
		maps.append(got)
		_close(app)
	check_eq(maps[0], maps[1], "identiche")


# ─── Contatore del Codex ───────────────────────────────────────────────

func test_contatore_dopo_la_prima_vittoria() -> void:
	var app := _app(Profile.new_profile(0))
	check_eq(app.secrets_line(), "", "prima di vincere non se ne parla")
	app.profile.wins = 1
	check_eq(app.secrets_left(), 8, "sei oggetti e due personaggi")
	check(app.secrets_line().ends_with(" 8"), app.secrets_line())
	app.profile.secrets = ["muro", "nastro"]
	app.profile.unlocks = ["char_amanuense", "char_solista"]
	check_eq(app.secrets_left(), 5, "chi si vede al Leggio non conta")
	app.profile.secrets = Hidden.gifts().keys()
	app.profile.unlocks = ["char_amanuense", "char_prima_voce"]
	check_eq(app.secrets_line(), GameData.t("codex.secretsAll"), "tutti")
	for lang in ["it", "en"]:
		GameData.lang = lang
		check(GameData.t("codex.secrets") != "codex.secrets" and GameData.t("codex.secretsAll") != "codex.secretsAll", lang)
	GameData.lang = "it"
	_close(app)
