extends TestCase
## G4: la regia dell'App (game/app.gd) senza finestra: menu, Sagrato, dialoghi e stazioni, Leggio, run,
## salvataggio a metà e Continua, pausa e abbandono, riepilogo, Opzioni, Comandi, Organo. Profilo e run
## salvata vanno in file di prova, cancellati alla fine.

const TP := "user://test_app_profile.json"
const TR := "user://test_app_run.json"


func _app(profile := {}) -> App:
	for f in [TP, TR, TP + ".tmp", TR + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	if not profile.is_empty():
		Profile.save_profile(profile, TP)
	var app := App.new()
	app.profile_path = TP
	app.run_path = TR
	tree.root.add_child(app)
	return app


func _done(app: App) -> void:
	app.get_parent().remove_child(app)
	app.free()
	for f in [TP, TR]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func test_splash_inno_e_tasto() -> void:
	var app := _app()
	check(app.audio.track_playing(), "l'inno suona sulla schermata iniziale")
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.physical_keycode = KEY_SPACE
	e.pressed = true
	app._unhandled_input(e)
	check(app.splash_scene.leaving(), "il tasto accende la vetrata")
	check_eq(app.mode, "splash", "il menu aspetta la fine della transizione")
	app._unhandled_input(e)
	for i in ceili(SplashScene.EXIT / 0.1) + 1:
		app.splash_scene._process(0.1)
	check_eq(app.mode, "title", "dopo il nero si apre il menu")
	app._process(0.0)
	check(app.splash_scene.visible and app.splash_scene.menu, "la cattedrale resta dietro al menu")
	check_eq(app.splash_scene.pan_to, SplashScene.MENU_PAN, "con la vista spostata per le voci")
	app.on_menu("options")
	app._process(0.0)
	check_eq(app.splash_scene.pan_to, 0.0, "nelle Opzioni la vista torna al centro")
	app.on_menu("back")
	check(app.audio.track_playing(), "l'inno continua nel menu")
	app.on_menu("back")
	check_eq(app.mode, "splash", "Esc torna alla schermata iniziale")
	check(not app.splash_scene.leaving() and app.audio.track_playing(), "che riparte da capo, con l'inno che continua")
	app.show_title()
	app.on_menu("sagrato")
	app._process(0.0)
	check_eq(app._hymn, 0.0, "entrando nel Sagrato l'inno sfuma")
	_done(app)


func test_menu_sagrato_e_stazioni() -> void:
	var app := _app()
	check_eq(app.mode, "splash", "si parte dallo splash")
	app.show_title()
	check_eq(app.mode, "title", "menu")
	check(not app._main_ids().has("continue"), "niente Continua senza run salvata")
	app.on_menu("sagrato")
	check_eq(app.mode, "hub", "Gioca porta al Sagrato")
	check_eq(app.game.w.mode, "hub", "il mondo è il Sagrato")
	# Il Maestro parla e poi si torna a girare per il Sagrato.
	app.start_talk("maestro")
	check_eq(app.mode, "talk", "dialogo aperto")
	check(app.game.paused, "il Sagrato si ferma durante il dialogo")
	var conv: String = app.talk_state.conv
	for i in app.talk_state.lines:
		app.next_talk_line()
	check_eq(app.mode, "hub", "dopo il Maestro si torna al Sagrato")
	check(not app.game.paused, "il Sagrato riparte")
	check(app.profile.dialogue.seen.has(conv), "dialogo segnato come ascoltato")
	# Il Liutaio apre il Leggio, la Custode l'Organo, l'Archivista il Codex.
	for pair in [["liutaio", "setup"], ["custode", "organ"], ["archivista", "codex"]]:
		app._back_to_hub()
		app.start_talk(pair[0])
		check_eq(app.mode, "talk", "dialogo con %s" % pair[0])
		for i in app.talk_state.lines:
			app.next_talk_line()
		check_eq(app.mode, pair[1], "%s apre la sua stazione" % pair[0])
	app.close_codex()
	check_eq(app.mode, "hub", "chiudere il Codex del Sagrato riporta lì")
	# Il profilo è su disco.
	check(Profile.load_profile(TP).dialogue.seen.has(conv), "profilo salvato")
	_done(app)


func test_run_salvata_continua_e_abbandono() -> void:
	var app := _app()
	app.open_setup("menu", null)
	app.start_run("PROVA", "arco")
	check_eq(app.mode, "play", "run avviata")
	check_eq(app.game.w.seed_text, "PROVA", "seed scritto")
	check_eq(app.profile.last.weapon, "arco", "ultimo Strumento ricordato")
	for i in 200:
		app.game.w.step(InputFrame.new())
	app._save_run_now()
	check(RunSave.read(TR) != null, "run salvata all'ingresso della stanza")
	# Salva ed esci, poi Continua: stessa run.
	app._on_pause_requested()
	check_eq(app.mode, "pause", "pausa")
	app.on_pause("saveexit")
	check_eq(app.mode, "title", "Salva ed esci torna al menu")
	check(app._main_ids().has("continue"), "Continua compare")
	app.on_menu("continue")
	check_eq(app.mode, "play", "Continua riparte")
	check_eq(app.game.w.seed_text, "PROVA", "è la stessa run")
	# Abbandono: serve la conferma, poi riepilogo e profilo aggiornato.
	app._on_pause_requested()
	app.on_pause("abandon")
	check_eq(app.mode, "pause", "il primo Abbandona chiede conferma")
	app.on_pause("abandon")
	check_eq(app.mode, "summary", "abbandono: riepilogo")
	check_eq(app.outcome, "abandon", "esito")
	check_eq(int(app.profile.runs), 1, "una run nel profilo")
	check(RunSave.read(TR) == null, "la run salvata è chiusa")
	check_eq(int(Profile.load_profile(TP).runs), 1, "profilo salvato su disco")
	# Una run lasciata a metà conta come abbandonata quando se ne comincia un'altra.
	app.summary_action("new")
	app._save_run_now()
	check(RunSave.read(TR) != null, "nuova run salvata")
	app._on_pause_requested()
	app.on_pause("saveexit")
	app.start_run("", "diapason")
	check_eq(int(app.profile.runs), 2, "la run lasciata a metà è contata")
	_done(app)


func test_morte_e_riepilogo() -> void:
	var app := _app()
	app.start_run("MORTE", "diapason")
	app.end_run("dead")
	check_eq(app.mode, "summary", "riepilogo dopo la morte")
	check_eq(int(app.profile.deaths), 1, "morte contata")
	check(app.run_code().begins_with("C1-MORTE"), "codice run da condividere: %s" % app.run_code())
	app.summary_action("replay")
	check_eq(app.mode, "play", "Rigioca")
	check_eq(app.game.w.seed_text, "MORTE", "stesso seed")
	app.end_run("dead")
	app.summary_action("hub")
	check_eq(app.mode, "hub", "dal riepilogo al Sagrato")
	_done(app)


func test_opzioni_e_comandi() -> void:
	var app := _app()
	app.show_title()
	app.menu_screen = "options"
	app.adjust_option("speed", -1)
	check(is_equal_approx(app.profile.settings.speed, 0.9), "velocità 90%")
	check(is_equal_approx(app.game.speed, 0.9), "velocità applicata al gioco")
	app.adjust_option("palette", 1)
	check_eq(app.profile.settings.palette, "protan", "colori per protanopia")
	check(app._palette.visible, "filtro dei colori acceso")
	app.adjust_option("shake", -1)
	check(is_equal_approx(T.shake_scale, 0.75), "scossa 75%")
	app.adjust_option("lang", 1)
	check_eq(GameData.lang, "en", "lingua cambiata")
	app.adjust_option("lang", 1)
	# Comandi: Q allo Scatto lo toglie alla Partitura.
	app.menu_screen = "controls"
	check(app.on_controls("key:dash"), "cattura del tasto")
	check_eq(app.capturing, "dash", "si aspetta il tasto dello Scatto")
	app.capture_key("KeyQ")
	check_eq(app.profile.settings.keys.dash[0], "KeyQ", "Q è lo Scatto")
	check(not app.profile.settings.keys.partitura.has("KeyQ"), "Q non è più della Partitura")
	check(app.controls_msg != "", "avviso del tasto spostato")
	app.on_controls("key:attack")
	app.capture_key("Escape")
	check_eq(app.profile.settings.keys.attack[0], "KeyJ", "Esc annulla la cattura")
	app.on_controls("keysreset")
	check_same(app.profile.settings.keys, KeyMap.clone_keys(KeyMap.DEFAULT_KEYS), "tasti predefiniti")
	app.adjust_option("palette", -1)
	app.adjust_option("speed", 1)
	app.adjust_option("shake", 1)
	_done(app)


func test_organo_e_contrappunto() -> void:
	var p := Profile.new_profile(0)
	p.echi = 2000
	var app := _app(p)
	app.enter_hub()
	app.show_organ()
	var first: Dictionary = Unlocks.shop_list(app.profile)[0]
	app.on_organ(first.id)
	check(app.profile.unlocks.has(first.id), "sblocco comprato")
	check_eq(int(app.profile.echi), 2000 - int(first.cost), "Echi spesi")
	# Il Contrappunto è chiuso finché non si vince.
	app.open_setup("hub", null)
	app.open_heat()
	check_eq(app.mode, "setup", "Contrappunto chiuso senza vittorie")
	app.profile.wins = 1
	app.open_heat()
	check_eq(app.mode, "heat", "Contrappunto aperto")
	app.change_heat("corazza", 1, false)
	check_eq(int(app.profile.heat.corazza), 1, "grado alzato")
	app.change_heat("corazza", 9, false)
	check_eq(int(app.profile.heat.corazza), 5, "grado limitato al massimo")
	app.change_heat("corazza", 1, true)
	check_eq(int(app.profile.heat.get("corazza", 0)), 0, "Invio sul massimo riparte da zero")
	app.close_heat()
	app.back_from_setup()
	check_eq(app.mode, "hub", "dal Leggio del Sagrato si torna lì")
	_done(app)


func _key(app: App, code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		app.get_viewport().push_input(e)


func _pad(app: App, button: JoyButton) -> void:
	for pressed in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = pressed
		app.get_viewport().push_input(e)


## Controller Xbox: A conferma e B torna indietro nei menu (le ui_* di Godot hanno solo la tastiera).
func test_navigazione_col_controller() -> void:
	var app := _app()
	app.show_title()
	_pad(app, JOY_BUTTON_DPAD_UP)
	check_eq(app.screen.focused_id(), "controls", "croce su: giro da capo")
	_pad(app, JOY_BUTTON_A)
	check_eq(app.menu_screen, "controls", "A apre i Comandi")
	_pad(app, JOY_BUTTON_B)
	check_eq(app.menu_screen, "main", "B torna al menu")
	# Cambiare i Comandi ricostruisce l'InputMap: A resta una sola volta in ui_accept.
	Actions.apply_keys(Actions.DEFAULT_KEYS)
	var a_events := InputMap.action_get_events(&"ui_accept").filter(
		func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A)
	check_eq(a_events.size(), 1, "niente doppioni dopo apply_keys")
	_done(app)


## La A che conferma "Gioca" non deve valere anche come scatto nel Sagrato; premuta di nuovo sì.
func test_conferma_col_pad_non_fa_lo_scatto() -> void:
	var app := _app()
	_hold_pad(JOY_BUTTON_A, true)
	app.enter_hub()
	var g := app.game
	check(Input.is_action_pressed(&"dash"), "A è premuta")
	check(not g.sampler.sample(g.w, Vector2.ZERO).dash_pressed, "la conferma non fa lo scatto")
	_hold_pad(JOY_BUTTON_A, false)
	g.sampler.sample(g.w, Vector2.ZERO)
	_hold_pad(JOY_BUTTON_A, true)
	check(g.sampler.sample(g.w, Vector2.ZERO).dash_pressed, "ripremuta, A fa lo scatto")
	# Anche chiudere la pausa con A.
	g.paused = true
	g.paused = false
	check(not g.sampler.sample(g.w, Vector2.ZERO).dash_pressed, "chiudere la pausa non fa lo scatto")
	_hold_pad(JOY_BUTTON_A, false)
	_done(app)


func _hold_pad(button: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## Abbandonare durante un boss: nel Sagrato non deve partire la sua animazione di morte.
func test_boss_abbandonato_non_muore_nel_sagrato() -> void:
	var app := _app()
	BossView._last = {"id": "organaro", "x": 240.0, "y": 100.0, "tick": 900, "anim": "idle", "ms": 0.0, "loop": true}
	app.enter_hub()
	check(BossView._last.is_empty() and BossView._death.is_empty(), "nessun boss ricordato nel Sagrato")
	_done(app)


func test_navigazione_nativa() -> void:
	var app := _app()
	app.show_title()
	check_eq(app.screen.focused_id(), "sagrato", "focus sulla prima voce")
	_key(app, KEY_DOWN)
	check_eq(app.screen.focused_id(), "newrun", "giù")
	_key(app, KEY_UP)
	_key(app, KEY_UP)
	check_eq(app.screen.focused_id(), "controls", "su dalla prima voce: giro da capo")
	_key(app, KEY_ENTER)
	check_eq(app.menu_screen, "controls", "Invio apre i Comandi")
	_key(app, KEY_ESCAPE)
	check_eq(app.menu_screen, "main", "Esc torna al menu")
	check_eq(app.screen.focused_id(), "controls", "il focus torna sulla voce da cui si era partiti")
	# Opzioni: sinistra/destra cambiano il valore della voce col focus.
	app.menu_screen = "options"
	app.show_menu_screen()
	app.screen.focus_id("speed")
	_key(app, KEY_LEFT)
	check(is_equal_approx(app.profile.settings.speed, 0.9), "← abbassa la velocità")
	check_eq(app.screen.focused_id(), "speed", "il focus resta sulla voce cambiata")
	_key(app, KEY_RIGHT)
	check(is_equal_approx(app.profile.settings.speed, 1.0), "→ la rialza")
	# Leggio: destra sulla riga degli Strumenti sceglie quello accanto.
	app.open_setup("menu", null)
	check_eq(app.screen.focused_id(), app.weapon_id, "focus sullo Strumento")
	var before := app.weapon_id
	_key(app, KEY_RIGHT)
	check(app.weapon_id != before, "→ cambia Strumento (%s → %s, focus %s)" % [before, app.weapon_id, app.screen.focused_id()])
	# Seed da scrivere: le lettere vanno nel seed, anche quelle del movimento.
	app.open_setup("menu", "")
	for k in [KEY_W, KEY_A, KEY_1]:
		_key(app, k)
	check_eq(app.typed_seed, "WA1", "seed scritto con la tastiera")
	_key(app, KEY_BACKSPACE)
	check_eq(app.typed_seed, "WA", "Backspace cancella")
	_done(app)


func test_pausa_oggetti() -> void:
	var app := _app()
	app.start_run("OGGETTI", "arco")
	var w: World = app.game.w
	# Senza oggetti la sezione si apre lo stesso e si torna indietro.
	app._on_pause_requested()
	app.on_pause("items")
	check_eq(app.screen.buttons().size(), 0, "nessun oggetto")
	app.on_pause("back")
	check_eq(app.pause_screen, "main", "indietro alla pausa")
	check_eq(app.screen.focused_id(), "items", "il focus torna su Oggetti")
	for id in ["squillo", "fiammata", "rogo", "saetta", "colofonia", "corona", "monodia", "faretra", "lacrima_d_organo", "accendino_voltaico"]:
		w.add_relic(id)
	w.set_partitura("coda")
	# Gruppi per tipo, non per rarità.
	var secs: Array = app.item_sections(w)
	check_eq(secs.map(func(s): return s.id), ["active", "passive", "weapon", "boss", "fusion", "dissonance", "form"], "gruppi per tipo")
	check_eq(secs.map(func(s): return s.entries.size()), [1, 6, 1, 1, 1, 1, 2], "quanti oggetti per gruppo")
	check_eq(secs[1].entries[0].name, GameData.t("relic.corona.name"), "prima le più rare")
	for g in secs:
		for e in g.entries:
			check(e.desc != "" and e.tags != "" and e.aura != null, "%s ha effetto, etichette e aura" % e.name)
	check_eq(secs[1].entries[0].aura, GameData.RELIC_RARITY_COLOR.legendary, "aura del colore della rarità")
	check_eq(secs[6].entries.map(func(e): return e.locked), [false, true], "Fanfara presa, Ripieno in ombra")
	app.on_pause("items")
	var s: MenuScreen = app.screen
	check_eq(s.focused_id(), "i:0", "focus sull'attivo")
	# Controller: giù passa di riga in riga senza saltare i gruppi, sinistra e destra scorrono tutto.
	_pad(app, JOY_BUTTON_DPAD_DOWN)
	check_eq(s.focused_id(), "i:1", "giù: primo passivo")
	for i in 5:
		_pad(app, JOY_BUTTON_DPAD_RIGHT)
	check_eq(s.focused_id(), "i:6", "ultimo passivo")
	_pad(app, JOY_BUTTON_DPAD_DOWN)
	check_eq(s.focused_id(), "i:7", "giù: il gruppo corto non si salta")
	# Tastiera.
	_key(app, KEY_RIGHT)
	check_eq(s.focused_id(), "i:8", "destra passa al gruppo dopo")
	_key(app, KEY_UP)
	check_eq(s.focused_id(), "i:7", "su torna alla riga prima")
	# Mouse: basta passarci sopra.
	var m := InputEventMouseMotion.new()
	m.position = s.buttons()[3].get_global_rect().get_center()
	m.global_position = m.position
	app.get_viewport().push_input(m, true)
	check_eq(s.focused_id(), "i:3", "il mouse sceglie l'oggetto")
	_pad(app, JOY_BUTTON_B)
	check_eq(app.pause_screen, "main", "B torna alla pausa")
	check_eq(app.mode, "pause", "ancora in pausa")
	_done(app)


## Ogni oggetto, Partitura e Forma ha un testo, e la sua scheda sta nel pannello in tutte e due le lingue.
func test_schede_degli_oggetti_nel_pannello() -> void:
	var app := _app()
	var was := GameData.lang
	for l in ["it", "en"]:
		GameData.lang = l
		var entries := GameData.ALL_RELICS.map(func(r): return app._relic_entry(r.id))
		for p in GameData.PARTITURE:
			var w := World.new("SCHEDE")
			w.partitura = p.id
			entries.append(app.item_sections(w)[0].entries[0])
		var all := World.new("SCHEDE")
		all.relics = ["candela", "pila", "ceralacca_rossa", "inchiostro_seppia", "grancassa", "canto"]
		entries.append_array(app.item_sections(all)[-1].entries)
		check_eq(entries.size(), GameData.ALL_RELICS.size() + GameData.PARTITURE.size() + 6, "tutte le voci (%s)" % l)
		for e in entries:
			check(not String(e.desc).contains(".desc") and not String(e.name).contains(".name"), "testo di %s (%s)" % [e.name, l])
			var h := 56.0
			for line in App.item_card_lines(e, 162):
				h += line[2]
				check(PixelArt.big_width(line[0]) <= 158, "%s (%s): riga troppo larga" % [e.name, l])
			check(h <= 202, "%s (%s): scheda troppo alta (%d)" % [e.name, l, h])
	GameData.lang = was
	_done(app)
