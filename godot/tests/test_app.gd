extends TestCase
## G4: la regia dell'App (game/app.gd) senza finestra: menu, Sagrato, dialoghi e stazioni, Leggio, run,
## salvataggio a metà e Continua, pausa e abbandono, riepilogo, Opzioni, Comandi, Organo. Profilo e run
## salvata vanno in file di prova, cancellati alla fine.

const TP := "user://test_app_profile.json"
const TR := "user://test_app_run.json"


## Senza `profile`, un profilo nuovo con il Sagrato già pieno: quello vuoto sta in test_ritorni.
func _app(profile := {}) -> App:
	for f in [TP, TR, TP + ".tmp", TR + ".tmp", TP + ".bak", TR + ".bak", TP + ".rovinato"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	if not profile.is_empty():
		Profile.save_profile(profile, TP)
	Profile.start_empty = false
	var app := App.new()
	app.profile_path = TP
	app.run_path = TR
	tree.root.add_child(app)
	Profile.start_empty = true
	return app


func _done(app: App) -> void:
	app.get_parent().remove_child(app)
	app.free()
	for f in [TP, TR, TP + ".bak", TR + ".bak", TP + ".rovinato"]:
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
	check_eq(app._hymn, app.HYMN_MENU, "mentre si sceglie resta l'inno del menu")
	app._setup_start()
	app._process(0.0)
	check_eq(app._hymn, app.HYMN_HUB, "nel Sagrato l'inno resta, lontano")
	app.launch({"seed": "INNO", "character": "corifea", "weapon": "arco", "arrangement": "arco_base", "heat": {}, "pool": []}, true)
	app._process(0.0)
	check_eq(app._hymn, 0.0, "in run l'inno sfuma")
	_done(app)


func test_menu_sagrato_e_stazioni() -> void:
	var app := _app()
	check_eq(app.mode, "splash", "si parte dallo splash")
	app.show_title()
	check_eq(app.mode, "title", "menu")
	check(not app._main_ids().has("continue"), "niente Continua senza run salvata")
	app.on_menu("sagrato")
	check_eq(app.mode, "setup", "prima del Sagrato si scelgono personaggio e Strumento")
	app._setup_start()
	check_eq(app.mode, "hub", "poi si entra")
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
	for n in 3:
		app.profile.bossKills["organaro"] = n
		check_eq(app._codex_count("organaro"), ["Sconfitto 0 volte", "Sconfitto 1 volta", "Sconfitto 2 volte"][n], "singolare e plurale")
	app.profile.bossKills.erase("organaro")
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


## Salva ed esci nella prima stanza, senza aver mai cambiato stanza: la run dev'esserci in Continua.
func test_salva_ed_esci_nella_prima_stanza() -> void:
	var app := _app()
	app.start_run("PRIMA", "diapason")
	check(RunSave.read(TR) != null, "run salvata appena parte")
	app._on_pause_requested()
	app.on_pause("saveexit")
	check(app._main_ids().has("continue"), "Continua compare")
	app.on_menu("continue")
	check_eq(app.mode, "play", "Continua riparte")
	check_eq(app.game.w.seed_text, "PRIMA", "è la stessa run")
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
	app.adjust_option("vsync", 1)
	check(not app.profile.settings.vsync, "vsync spento")
	app.show_menu_screen()
	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	f11.pressed = true
	app._input(f11)
	check_eq(app.profile.settings.window, "full", "F11: schermo intero")
	app._input(f11)
	check_eq(app.profile.settings.window, "window", "e di nuovo finestra")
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
	g.sampler.poll()
	check(not g.sampler.sample(g.w, Vector2.ZERO).dash_pressed, "la conferma non fa lo scatto")
	_hold_pad(JOY_BUTTON_A, false)
	g.sampler.poll()
	g.sampler.sample(g.w, Vector2.ZERO)
	_hold_pad(JOY_BUTTON_A, true)
	g.sampler.poll()
	check(g.sampler.sample(g.w, Vector2.ZERO).dash_pressed, "ripremuta, A fa lo scatto")
	check(not g.sampler.sample(g.w, Vector2.ZERO).dash_pressed, "un secondo tick nello stesso fotogramma non la ripete")
	g.sampler.poll()
	# Anche chiudere la pausa con A.
	g.paused = true
	g.paused = false
	g.sampler.poll()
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
	# Seed da scrivere: le lettere vanno nel seed, anche quelle del movimento.
	app.open_setup("menu", "")
	for k in [KEY_W, KEY_A, KEY_1]:
		_key(app, k)
	check_eq(app.typed_seed, "WA1", "seed scritto con la tastiera")
	_key(app, KEY_BACKSPACE)
	check_eq(app.typed_seed, "WA", "Backspace cancella")
	_done(app)


## Leggio: si sceglie riga per riga e la run parte solo da "Inizia la run" (o da Start sul gamepad).
func test_leggio_scelta_guidata() -> void:
	var p := Profile.new_profile(0)
	p.unlocks = GameData.UNLOCKS.map(func(u): return u.id)
	var app := _app(p)
	app.weapon_id = "diapason"
	app.open_setup("menu", null)
	check_eq(app.screen.focused_id(), "corifea", "si parte dal personaggio")
	# Tutto a destra, poi giù: cambiare riga non tocca le scelte.
	_key(app, KEY_LEFT)
	check_eq(app.setup_char, "muta", "← dalla prima carta: giro da capo nella riga")
	_key(app, KEY_DOWN)
	check_eq(app.screen.focused_id(), "diapason", "giù va sullo Strumento già scelto")
	check_eq(app.weapon_id, "diapason", "e non lo cambia")
	_key(app, KEY_RIGHT)
	check_eq(app.weapon_id, "arco", "→ sceglie lo Strumento accanto")
	check_eq(app.setup_arr, "arco_base", "con il suo Arrangiamento originale")
	# Invio conferma e avanza, senza partire.
	_key(app, KEY_ENTER)
	check_eq(app.mode, "setup", "Invio su uno Strumento non avvia la run")
	check_eq(app.screen.focused_id(), "arco_base", "passa all'Arrangiamento")
	_key(app, KEY_RIGHT)
	var arr := app.setup_arr
	check(arr != "arco_base", "→ sceglie l'Arrangiamento")
	_key(app, KEY_ENTER)
	check_eq(app.screen.focused_id(), "start", "poi a Inizia la run")
	_key(app, KEY_UP)
	_key(app, KEY_UP)
	check_eq(app.screen.focused_id(), arr, "su torna sull'Arrangiamento scelto")
	_key(app, KEY_ENTER)
	_key(app, KEY_ENTER)
	check_eq(app.mode, "play", "Inizia la run parte")
	check_eq([app.run_cfg.character, app.run_cfg.weapon, app.run_cfg.arrangement], ["muta", "arco", arr], "con le scelte fatte")
	_done(app)


func test_leggio_mouse_e_bloccati() -> void:
	var app := _app()
	app.weapon_id = "diapason"
	app.open_setup("menu", null)
	# Passare sopra non sceglie; il clic sì, e non avvia la run.
	_mouse(app, "campane", false)
	check_eq(app.screen.focused_id(), "campane", "il mouse punta la carta")
	check_eq(app.weapon_id, "diapason", "passare sopra non la sceglie")
	_mouse(app, "campane", true)
	check_eq(app.weapon_id, "campane", "il clic la sceglie")
	check_eq(app.mode, "setup", "e la run non parte")
	check_eq(app.screen.focused_id(), "campane", "il focus resta lì")
	# Una carta bloccata si può guardare, non scegliere.
	_mouse(app, "solista", true)
	check_eq(app.setup_char, "corifea", "personaggio bloccato: resta quello di prima")
	_key(app, KEY_ENTER)
	check_eq(app.screen.focused_id(), "solista", "Invio su un bloccato non avanza")
	_mouse(app, "start", true)
	check_eq(app.mode, "play", "il clic su Inizia la run parte")
	_done(app)


func test_leggio_controller() -> void:
	var app := _app()
	app.weapon_id = "diapason"
	app.open_setup("menu", null)
	_pad(app, JOY_BUTTON_DPAD_DOWN)
	check(app.game.sampler.using_pad, "gli aiuti passano al gamepad")
	check_eq(app.screen.hint, app._t("setup.hint.pad"), "anche nella schermata aperta")
	# Una spinta della levetta manda molti eventi: vale un passo solo.
	for v in [0.3, 0.6, 0.8, 0.95, 1.0, 0.97, 1.0]:
		_stick(app, v)
	check_eq(app.weapon_id, "arco", "una spinta, un passo")
	for v in [0.5, 0.1, 0.0]:
		_stick(app, v)
	check_eq(app.weapon_id, "arco", "il rilascio non muove")
	_stick(app, 1.0)
	check_eq(app.weapon_id, "campane", "seconda spinta, secondo passo")
	# Tenuta premuta, ripete dopo l'attesa.
	MenuScreen._nav._next = 0
	app.screen._process(0.0)
	check_eq(app.weapon_id, "metronomo", "tenendo premuto continua")
	app.screen._process(0.0)
	check_eq(app.weapon_id, "metronomo", "ma non a ogni fotogramma")
	_stick(app, 0.0)
	_pad(app, JOY_BUTTON_A)
	check_eq(app.mode, "setup", "A non avvia la run")
	check_eq(app.screen.focused_id(), "metronomo_base", "A passa alla riga dopo")
	_pad(app, JOY_BUTTON_START)
	check_eq(app.mode, "play", "Start avvia la run da qualsiasi riga")
	check_eq(app.run_cfg.weapon, "metronomo", "con lo Strumento scelto")
	_done(app)


## Si sceglie prima di entrare, si cambia al Leggio e il Portale fa partire la run con quelle scelte.
func test_scelta_prima_del_sagrato_e_portale() -> void:
	var p := Profile.new_profile(0)
	p.returns = Profile.all_returned()
	p.unlocks = GameData.UNLOCKS.map(func(u): return u.id)
	var app := _app(p)
	app.show_title()
	app.on_menu("sagrato")
	app._process(0.0)
	check(app.splash_scene.visible, "si sceglie davanti alla cattedrale")
	_key(app, KEY_ESCAPE)
	check_eq(app.screen.focused_id(), "sagrato", "Esc torna alla voce del menu")
	app.on_menu("sagrato")
	_key(app, KEY_RIGHT)
	_key(app, KEY_DOWN)
	_key(app, KEY_RIGHT)
	_pad(app, JOY_BUTTON_START)
	var w := app.game.w
	check_eq([app.mode, w.mode, w.character, w.weapon.id], ["hub", "hub", "solista", "arco"], "nel Sagrato si gira con le scelte fatte")
	# Il Liutaio, col tasto vero della simulazione: una battuta nuova per visita, poi subito la scelta.
	app.go_to_station("liutaio")
	w._interact()
	app.game._handle_events()
	check_eq(app.mode, "talk", "la prima volta si presenta")
	_key(app, KEY_ESCAPE)
	check_eq(app.mode, "hub", "Esc chiude il dialogo")
	w._interact()
	app.game._handle_events()
	check_eq(app.mode, "setup", "poi apre subito la scelta, senza dialoghi")
	_key(app, KEY_DOWN)
	_key(app, KEY_RIGHT)
	_key(app, KEY_ESCAPE)
	check_eq([app.mode, app.weapon_id, app.game.w.weapon.id], ["hub", "arco", "arco"], "Esc annulla il cambio")
	app.open_setup("hub", null)
	_key(app, KEY_DOWN)
	_key(app, KEY_RIGHT)
	app._setup_start()
	check_eq([app.mode, app.game.w.weapon.id], ["hub", "campane"], "Conferma cambia Strumento")
	check_eq(app.game.w.near_npc(), "liutaio", "l'eroe resta davanti al Liutaio")
	app.start_talk("liutaio")
	check_eq(app.mode, "setup", "e anche dopo il cambio non ripete dialoghi")
	_key(app, KEY_ESCAPE)
	check_eq(app.profile.last.weapon, "campane", "scelta ricordata")
	# Una sfida con un altro Strumento non cambia le scelte del Sagrato.
	app.launch({"seed": "SFIDA", "character": "corifea", "weapon": "metronomo", "arrangement": "metronomo_base", "heat": {}, "pool": []}, true)
	app.enter_hub()
	check_eq([app.game.w.character, app.game.w.weapon.id], ["solista", "campane"], "dopo una sfida restano le tue")
	app.go_to_station("portal")
	app.game.w._interact()
	check_eq(app.mode, "hub", "prima ci si immerge nella pozza")
	for i in World.DESCEND_TICKS:
		app.game.w.step(InputFrame.new())
		app.game._handle_events()
	check_eq(app.mode, "descent", "varcato il Portale si scende")
	check_eq([app.descent.from, app.descent.to, app.game.paused], ["sagrato", "navata", true], "verso la Navata, col gioco fermo")
	app._end_descent()
	check_eq([app.mode, app.game.paused], ["play", false], "finita la discesa si gioca")
	check_eq([app.run_cfg.character, app.run_cfg.weapon], ["solista", "campane"], "con personaggio e Strumento scelti")
	_done(app)


## Dopo un boss: il passaggio aperto salva la run col boss già battuto; scesi, la discesa mostra il bioma nuovo
## e un tasto la salta.
func test_passaggio_salva_e_scende() -> void:
	var app := _app()
	app.start_run("PASSO", "diapason")
	var w := app.game.w
	w.enter_node(w.debug_boss_room())
	w.boss.dead = true
	w.on_boss_death(w.boss)
	for i in World.PASSAGE_WAIT + World.PASSAGE_OPEN + 2:
		w.step(InputFrame.new())
		app.game._handle_events()
	var back := RunSave.resume(RunSave.read(app.run_path))
	check(back != null and back.passage_ready() and back.boss == null, "chi riprende ritrova il passaggio, non il boss")
	w.player.x = w.passage.x
	w.player.y = w.passage.y + 10
	w._interact()
	for i in World.DESCEND_TICKS:
		w.step(InputFrame.new())
		app.game._handle_events()
	check_eq([app.mode, w.biome.id], ["descent", "canneto"], "si scende nel Canneto")
	var d := app.descent
	d._process(0.1)
	d.skip()
	check(d.t < 0.2, "il tasto che ha fatto scendere non la salta")
	for i in 3:
		d._process(0.1)
	d.skip()
	for i in 4:
		d._process(0.1)
	check_eq(app.mode, "play", "un altro tasto sì")
	_done(app)


## Scelte delle stanze evento: anche qui una spinta della levetta è un passo solo.
func test_pannello_evento_con_la_levetta() -> void:
	var app := _app()
	app.start_run("EVENTO", "diapason")
	var hud := app.game.hud
	_stick(app, 1.0)
	hud._panel = "event"
	hud._hits.assign([Rect2(0, 0, 9, 9), Rect2(0, 10, 9, 9), Rect2(0, 20, 9, 9), Rect2(0, 30, 9, 9)])
	hud._sel = 0
	hud._nav.hold()
	for v in [0.9, 1.0]:
		_stick(app, v)
	hud._move(hud._nav.tick())
	check_eq(hud._sel, 0, "la levetta già inclinata camminando non sceglie")
	_stick(app, 0.0)
	for v in [0.3, 0.6, 0.8, 0.95, 1.0]:
		_stick(app, v)
	check_eq(hud._sel, 1, "una spinta, un passo")
	hud._move(hud._nav.tick())
	check_eq(hud._sel, 1, "non ripete subito")
	hud._nav._next = 0
	hud._move(hud._nav.tick())
	check_eq(hud._sel, 2, "tenendo premuto continua")
	_stick(app, 0.0)
	_pad(app, JOY_BUTTON_DPAD_UP)
	check_eq(hud._sel, 1, "la croce torna indietro di uno")
	_key(app, KEY_DOWN)
	check_eq(hud._sel, 2, "le frecce funzionano come prima")
	_done(app)


func _stick(_app_: App, x: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = x
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _mouse(app: App, id: String, click: bool) -> void:
	var b: PixelButton = app.screen.buttons().filter(func(x): return x.id == id)[0]
	var at := b.get_global_rect().get_center()
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = Vector2(3, 0)
	app.get_viewport().push_input(m, true)
	if click:
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = at
			e.global_position = at
			e.pressed = pressed
			app.get_viewport().push_input(e, true)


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
	m.relative = Vector2(3, 0)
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


## Tab o Select nel Sagrato: elenco delle stazioni, scelta con tastiera o pad, eroe davanti alla stazione.
func test_scorciatoia_stazioni() -> void:
	var app := _app()
	app.enter_hub()
	_key(app, KEY_TAB)
	check_eq(app.mode, "stations", "Tab apre l'elenco")
	check(app.game.paused, "il Sagrato aspetta")
	check_eq(app.screen.focused_id(), "portal", "si parte dal Portale")
	_key(app, KEY_TAB)
	check_eq(app.mode, "hub", "Tab lo richiude")
	_pad(app, JOY_BUTTON_BACK)
	check_eq(app.mode, "stations", "Select apre l'elenco")
	_pad(app, JOY_BUTTON_DPAD_DOWN)
	_pad(app, JOY_BUTTON_A)
	check_eq(app.mode, "hub", "A sceglie e si torna nel Sagrato")
	check_eq(app.game.w.near_npc(), "liutaio", "l'eroe è davanti al Liutaio")
	_pad(app, JOY_BUTTON_BACK)
	_pad(app, JOY_BUTTON_B)
	check_eq(app.mode, "hub", "B torna indietro")
	for id in GameData.HUB.HUB_NPCS.map(func(n): return n.id):
		app.go_to_station(id)
		check_eq(app.game.w.near_npc(), id, "%s: davanti" % id)
	app.go_to_station("portal")
	check(app.game.w.near_portal(), "davanti al Portale")
	app.start_talk("campanara")
	check_eq(app.game.view.sagrato.talking, "campanara", "la Campanara sa che le si parla")
	app.close_talk()
	check_eq(app.game.view.sagrato.talking, "", "finito il dialogo torna alla corda")
	_done(app)


## Start o Esc nel Sagrato tornano al menu: il mondo sparisce durante l'evento e non va più letto.
func test_pausa_nel_sagrato_torna_al_menu() -> void:
	var app := _app()
	app.enter_hub()
	_pad(app, JOY_BUTTON_START)
	check_eq(app.mode, "title", "Start torna al menu")
	check(app.game.w == null, "il Sagrato è chiuso")
	app.enter_hub()
	_key(app, KEY_ESCAPE)
	check_eq(app.mode, "title", "Esc torna al menu")
	_done(app)


## Sopra i 60 Hz e al rallentatore ci sono fotogrammi senza tick: la pressione aspetta il prossimo.
func test_pressione_in_un_fotogramma_senza_tick() -> void:
	var app := _app()
	app.launch({"seed": "SCATTO", "character": "corifea", "weapon": "diapason", "arrangement": "diapason_base", "heat": {}, "pool": []}, true)
	var g := app.game
	g._acc = 0.0
	var t := g.w.tick
	_hold_pad(JOY_BUTTON_A, true)
	g._process(1.0 / 240.0)
	check_eq(g.w.tick, t, "nessun tick in questo fotogramma")
	check(g.sampler._pressed.has(&"dash"), "la pressione resta in attesa")
	_hold_pad(JOY_BUTTON_A, false)
	g._acc = 0.02
	g._process(0.0)
	check(g.w.tick > t, "poi un tick gira")
	check_eq(g.w.player.state, "dash", "e lo scatto parte")
	_done(app)


func test_profilo_di_una_versione_futura_non_si_tocca() -> void:
	var future := Profile.new_profile(1)
	future.version = Profile.PROFILE_VERSION + 1
	future.echi = 777
	var app := _app(future)
	check_eq(app.menu_message, app._t("save.load.future"), "avviso nel menu")
	app.persist_settings()
	app.launch({"seed": "FUTURO", "character": "corifea", "weapon": "arco", "arrangement": "arco_base", "heat": {}, "pool": []}, true)
	check_eq(int(Profile.read_dict(TP).echi), 777, "il file resta com'era")
	check(RunSave.read(TR) == null, "nemmeno la run si salva")
	app.show_title()
	app.menu_screen = "save"
	app.reset_armed = true
	app.on_menu("reset")
	check_eq(int(Profile.read_dict(TP).version), Profile.PROFILE_VERSION, "cancellando di proposito si riparte")
	_done(app)
