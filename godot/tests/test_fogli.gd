extends SimCase
## I fogli trovati e gli indizi (docs/plan/segreti.md §7, meta/pages.gd): frequenza, profilo, Codex, Archivista, Eco.

const TP := "user://test_fogli_profile.json"
const TR := "user://test_fogli_run.json"
const CFG := {"seed": "FOGLI", "character": "corifea", "weapon": "arco", "arrangement": "arco_base", "heat": {}, "pool": []}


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


func _all() -> Array:
	return Pages.missing(Profile.new_profile())


## Un profilo appena morto nel bioma `biome`, dopo `runs` run.
func _fallen(runs: int, biome := 3, outcome := "dead") -> Dictionary:
	var p := Profile.new_profile()
	p.runs = runs
	p.history = [{"outcome": outcome, "biome": biome, "killedBy": null}]
	return p


## Gli indizi aperti solo durante la prova.
func _with_open(ids: Array, body: Callable) -> void:
	var before := Pages.HINTS
	Pages.HINTS = before.duplicate(true)
	for h in Pages.HINTS:
		h.open = ids.has(h.id)
	body.call()
	Pages.HINTS = before


# ─── Stanze segrete ────────────────────────────────────────────────────

func test_quanto_spesso_esce_un_foglio() -> void:
	var secret := [0, 0]
	var lore := [0, 0]
	var known: String = GameData.FRAGMENTS[0].id
	for i in 1200:
		var b: Dictionary = GameData.BIOMES[i % 4]
		var plain := MapGen.autoplay(MapGen.generate("FOGLI%d" % i, b))
		var maps := [plain, MapGen.autoplay(MapGen.generate("FOGLI%d" % i, b, [], [], _all().filter(func(id): return id != known)))]
		check(not plain.has("pages"), "niente campi in più")
		for k in 2:
			for n in maps[k].nodes:
				if n.kind != "secret":
					continue
				secret[k] += 1
				if n.reward == "lore":
					lore[k] += 1
				if k == 1 and n.has("page"):
					check(n.page != known, "mai uno già letto")
					check(GameData.FRAGMENTS.any(func(f): return f.id == n.page and f.biome == b.id), "del suo bioma")
				if k == 1:
					check_eq(n.reward == "lore", n.has("page"), "un foglio è sempre uno che manca")
	check_eq(secret[0], secret[1], "stesse segrete, cambia solo il contenuto")
	print("    segrete con un foglio: %d e %d su %d" % [lore[0], lore[1], secret[0]])
	check(absf(float(lore[1]) / secret[1] - MapGen.PAGE_CHANCE) < 0.07, "circa il 40%")


func test_leggere_basta() -> void:
	var w := World.new("LEGGI", {"pages": _all()})
	var n := w.debug_room("secret")
	n.reward = "lore"
	n.page = "frammento_registro"
	w.enter_node(n)
	check_eq(w.event.id, "frammento_registro", "il foglio scelto dalla mappa")
	w.player.x = w.altar.x
	w.player.y = w.altar.y
	w.events.clear()
	var f := InputFrame.new()
	f.interact_pressed = true
	w.step(f)
	var got: Array = w.events.filter(func(e): return e.type == "page").map(func(e): return e.id)
	check_eq(got, ["frammento_registro"], "letto appena si apre, prima di scegliere")
	check(not w.pages.has("frammento_registro"), "una volta sola")


# ─── Profilo ───────────────────────────────────────────────────────────

func test_profilo() -> void:
	var p := Profile.new_profile()
	check_eq(Pages.missing(p).size(), 8, "all'inizio mancano tutti")
	p = Pages.read(p, "frammento_ora")
	check_eq(Pages.read(p, "frammento_ora").pages, ["frammento_ora"], "non si ripete")
	check_eq(Pages.read(p, "boh").pages, ["frammento_ora"], "solo fogli veri")
	var back: Dictionary = Profile.import_profile(Profile.export_profile(p))
	check_eq(back.pages, ["frammento_ora"], "passa dall'esportazione")
	for k in ["pages", "secrets", "hints"]:
		p.erase(k)
	p = Profile.migrate(p)
	check_eq([p.pages, p.secrets, p.hints], [[], [], {"run": 0, "said": {}}], "profilo vecchio: si parte vuoti")
	p.pages = "rotto"
	p.hints = {"run": "x"}
	p = Profile.migrate(p)
	check_eq([p.pages, p.hints], [[], {"run": 0, "said": {}}], "valori rovinati: vuoti")


func test_in_run_si_salva_subito() -> void:
	var app := _app(Profile.new_profile(0))
	app.launch(CFG, true)
	check_eq(app.run_cfg.pages.size(), 8, "la run sa quali mancano")
	app.game.w.emit({"type": "page", "id": "frammento_banco"})
	app.game._handle_events()
	check_eq(Profile.load_profile(TP).pages, ["frammento_banco"], "nel profilo a run in corso")
	app.end_run("abandon")
	check_eq(app.last_pages, ["frammento_banco"], "il riepilogo lo ricorda")
	for o in [[false, null], [true, {"kind": "daily", "id": "D20261209"}]]:
		app.launch(CFG, o[0], o[1])
		check_eq(app.run_cfg.pages, [], "non nelle sfide né nelle run non valide")
	_close(app)


# ─── Codex ─────────────────────────────────────────────────────────────

func test_codex_fogli_trovati() -> void:
	var p := Profile.new_profile(0)
	p.pages = ["frammento_marcia"]
	var app := _app(p)
	var all := app.codex_entries("lore")
	var pages := all.filter(func(e): return e.get("group", "") == "pages")
	check_eq(pages.size(), 8, "otto fogli")
	check_eq(all.size(), GameData.LORE.size() + 8, "sotto le storie")
	check_eq(pages.filter(func(e): return e.seen).map(func(e): return e.name), [GameData.t("event.frammento_marcia.title")], "si legge solo quello trovato")
	app.open_codex("menu")
	app._codex_cat(App.CODEX_CATS.find("lore"))
	for i in all.size():
		app.screen.focus_id("e:%d" % i)
		check_eq(app.codex_index, i, "casella %d raggiungibile" % i)
	_close(app)


# ─── Archivista ────────────────────────────────────────────────────────

func test_archivista_da_un_foglio() -> void:
	var p := Profile.new_profile(0)
	p.runs = 2
	p.returns = Profile.all_returned()
	p.dialogue.seen = ["archivista_intro"]
	p.pages = ["frammento_scheda"]
	var app := _app(p)
	app.enter_hub()
	app.start_talk("archivista")
	check_eq(app.talk_state.conv, "archivista_foglio", "dopo essersi presentato")
	for i in 3:
		app.next_talk_line()
	check_eq(app.mode, "codex", "poi apre il Codex, come sempre")
	check_eq(app.profile.pages, ["frammento_scheda", "frammento_margine"], "uno che non avevi, prima quelli della Biblioteca")
	check(Dialogue.pick_conversation("archivista", app.profile).id != "archivista_foglio", "una volta sola")
	_close(app)
	p.pages = _all()
	check(Dialogue.pick_conversation("archivista", p).id != "archivista_foglio", "niente, se li hai tutti")
	p.dialogue.seen = []
	p.pages = []
	check_eq(Dialogue.pick_conversation("archivista", p).id, "archivista_intro", "prima si presenta")


# ─── Eco ───────────────────────────────────────────────────────────────

func test_eco_tace_sui_segreti_che_non_ci_sono() -> void:
	for h in Pages.HINTS:
		if not h.open:
			_with_open([], func(): check_eq(Pages.hint(_fallen(9)), "", "chiuso: niente indizio"))
	check(Pages.HINTS.size() == 7, "sette indizi")


func test_eco_quando_parla() -> void:
	_with_open(["muro", "ora"], func():
		check_eq(Pages.hint(_fallen(3)), "ora", "il più vicino a dove sei arrivata")
		check_eq(Pages.hint(_fallen(3, 0)), "muro", "mai un bioma che non hai raggiunto")
		check_eq(Pages.hint(_fallen(2)), "", "non prima di tre run")
		check_eq(Pages.hint(_fallen(3, 3, "victory")), "", "solo dopo una morte")
		var p := _fallen(3)
		check_eq(Dialogue.pick_conversation("eco", _heard_eco(p)).id, "eco_segreto_ora", "la dice l'Eco")
		p = Pages.hinted(p, "ora")
		check_eq(Pages.hint(p), "", "una e basta")
		p.runs = 5
		check_eq(Pages.hint(p), "", "né nelle due run dopo")
		p.runs = 6
		check_eq(Pages.hint(p), "muro", "poi quello meno detto")
		p.secrets = ["muro"]
		check_eq(Pages.hint(p), "ora", "mai uno già trovato"))
	_with_open(["tromba", "nastro", "amanuense"], func():
		var p := _fallen(3)
		check_eq(Pages.hint(p), "", "non di chi non hai incontrato")
		p.killedBy = {"ottonaio": 1, "fanfara": 1}
		check_eq(Pages.hint(p), "tromba", "Ottonaio: basta averlo incontrato")
		p.killedBy = {"fanfara": 1}
		check_eq(Pages.hint(p), "", "Fanfara: va battuta")
		p.bossKills = {"fanfara": 1}
		check_eq(Pages.hint(p), "nastro", "e allora sì"))


## Il profilo che ha già sentito la presentazione dell'Eco.
func _heard_eco(p: Dictionary) -> Dictionary:
	return Dialogue.mark_heard(p, "eco_intro")


func test_eco_dal_sagrato() -> void:
	_with_open(["muro"], func():
		var p := _heard_eco(_fallen(3, 0))
		var app := _app(p)
		app.enter_hub()
		app.start_talk("eco")
		check_eq(app.talk_state.conv, "eco_segreto_muro", "l'indizio")
		app.close_talk()
		check_eq(int(Profile.load_profile(TP).hints.run), 3, "contato anche chiudendo con Esc")
		app.start_talk("eco")
		check(app.talk_state.conv != "eco_segreto_muro", "poi parla d'altro")
		_close(app))


func test_testi() -> void:
	var t: Dictionary = GameData._module("secrets_gd").I18N
	check_eq(t.it.keys(), t.en.keys(), "stesse chiavi nelle due lingue")
	for c in GameData._module("secrets_gd").CONVERSATIONS:
		for i in int(c.lines):
			check(t.it.has("dlg.%s.%d" % [c.id, i + 1]), c.id)
