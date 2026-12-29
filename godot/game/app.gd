class_name App
extends Node
## Scena principale (porting della regia di src/main.ts): profilo, menu, Sagrato, run, pausa, riepilogo.
## Modi: splash, title (schermate del menu), setup (Leggio), heat (Contrappunto), codex, hub, talk, organ,
## play, pause, encore (Da capo), epilogue, summary. I menu sono MenuScreen (game/ui) sopra la scena del
## titolo o sopra il gioco fermo; il gioco è Game (game/game.gd).
##
## Riga di comando (dopo `--`):
##   run diretta: seed=XXXX weapon=arco biome=0..4 boss room=shop|event|secret|elite bot
##   schermata: screen=splash|title|options|controls|challenges|save|setup|seedrun|heat|codex|hub|talk|organ|pause|encore|summary|epilogue
##   demo (profilo con progressi, mai salvato), profile=user://file.json, lang=en, pad (aiuti del gamepad), npc=<id>, conv=<id> riga=<n>
##   press=<n>: con screen=splash, preme il tasto al frame n
##   shot=<file.png> frames=<n>: salva uno screenshot dopo n frame ed esce.

const MAIN_IDS := ["continue", "sagrato", "newrun", "seedrun", "challenges", "codex", "options", "save", "report", "controls"]
const PAUSE_IDS := ["resume", "items", "options", "controls", "report", "saveexit", "abandon"]
const CODEX_CATS := ["biomi", "nemici", "boss", "reliquie", "timbri", "lore"]
const CODEX_COLS := 12
## Griglie del Codex coi disegni grandi (nemici e boss): colonne, casella, righe visibili.
const CODEX_BIG := {"nemici": [8, Vector2(54, 47), 3], "boss": [6, Vector2(72, 72), 2]}
const PALETTES := ["normal", "protan", "deutan", "tritan"]
const SPEEDS := [0.6, 0.7, 0.8, 0.9, 1.0]
const AIMS := [0, 14, 28, 45, 60]
const EPILOGUE_LINES := {"primo": 3, "vero": 4, "alto": 2}
const HINT_SECONDS := 7.0
const HINT_IDS := ["move", "attack", "campane", "metronomo", "voice", "dash", "chord", "pickup", "doors", "fiato", "shop", "event", "boss"]
const HINT_PAD := ["move", "attack", "dash", "fiato", "shop"]
## Righe delle matrici di colore per il daltonismo (index.html, feColorMatrix).
const CB_MATRIX := {
	"protan": [Vector3(1, 0, 0), Vector3(-0.255, 1.255, 0), Vector3(0.303, -0.545, 1.242)],
	"deutan": [Vector3(1, 0, 0), Vector3(-0.438, 1.438, 0), Vector3(0.262, -0.562, 1.3)],
	"tritan": [Vector3(1.05, -0.382, 0.332), Vector3(0, 1.234, -0.234), Vector3(0, 0, 1)],
}

var profile: Dictionary
var args := {}
var mode := "splash"
var game: Game
var audio: AudioEngine
var music: Music
var window_mode := WindowMode.new()
var splash_scene: SplashScene
## Nero sopra tutto: il menu ne esce dopo la schermata iniziale.
var _black: ColorRect
var ui_layer: CanvasLayer
var screen: MenuScreen
var _palette: ColorRect
## Dove stanno profilo e run salvata (i test usano file loro, da impostare prima di add_child).
var profile_path := Profile.STORAGE_PATH
var run_path := RunSave.STORAGE_PATH
var _save_enabled := true
## Il profilo su disco è di una versione più nuova: non si scrive niente finché chi gioca non importa o cancella.
var _save_blocked := false
var _frames := 0
var _time := 0.0
## Volume a cui sta andando l'inno (0: fermo).
var _hymn := 0.0

# Menu principale
var menu_screen := "main"
var menu_message := ""
var pause_message := ""   # avviso nella pausa, mostrato una volta
var reset_armed := false
var capturing := ""
var controls_msg := ""

# Run
var run_cfg: Variant = null
var run_ranked := true
var run_challenge: Variant = null
var weapon_id := "diapason"

# Leggio
## La discesa in corso (null se non si sta scendendo).
var descent: DescentScene = null
## Da dove si apre: "menu" (Nuova run, Run con seed), "sagrato" (prima di entrarci) o "hub" (dal Liutaio, già dentro).
var setup_from := "menu"
## Strumento da rimettere se si annulla.
var setup_prev_weapon := "diapason"
## Il Liutaio dice al massimo una cosa nuova per visita, poi apre subito la scelta.
var liutaio_spoke := false
var typed_seed: Variant = null
var setup_row := 1
var setup_char := "corifea"
var setup_arr := ""
var heat_sel := 0

# Codex, Sagrato
var codex_from := "menu"
var codex_cat := 0
var codex_index := 0
var talk_state: Variant = null
var organ_message := ""

# Pausa, fine run
var pause_screen := "main"
var abandon_armed := false
var outcome := "dead"
var last_echi := 0
var last_unlock := ""
var last_lore: Array = []
## I personaggi e i fogli trovati in questa run, e le scritte che aspettano.
var last_feats: Array = []
var last_pages: Array = []
var last_hidden: Array = []
var _news: Array = []
var last_heat_record := false
var last_challenge: Variant = null
var epilogue: Array = []

# Tutorial
var hint_queue: Array = []
var hint_until := 0.0
var _pending_events: Array = []
var _biome_icons := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("profile"):
		profile_path = args.profile
	if args.has("demo"):
		profile = _demo_profile()
		_save_enabled = false
	else:
		profile = Profile.load_profile(profile_path)
		_save_blocked = Profile.load_status == "future"
	# `ritorni=maestro,liutaio`: chi è tornato nel Sagrato (vuoto: nessuno). Il profilo resta com'è: non si salva.
	if args.has("ritorni"):
		profile.returns = {}
		for id in String(args.ritorni).split(",", false):
			profile = Profile.rescue(profile, id)
			# `visti`: sono già di casa, senza l'animazione dell'arrivo.
			if args.has("visti"):
				profile = Profile.seen_back(profile, id)
		_save_enabled = false
	if args.has("lang"):
		profile.settings.lang = args.lang
	GameData.lang = profile.settings.lang
	if not args.has("demo") and Profile.load_status != "":
		menu_message = _t("save.load." + Profile.load_status)
	weapon_id = profile.last.weapon if GameData.WEAPON_IDS.has(profile.last.weapon) else "diapason"

	splash_scene = SplashScene.new()
	splash_scene.finished.connect(_splash_done)
	add_child(splash_scene)
	audio = AudioEngine.new()
	add_child(audio)
	music = Music.new(audio)
	game = Game.new()
	add_child(game)
	game.fx.audio = audio
	game.fx.music = music
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 20
	add_child(ui_layer)
	var cb := CanvasLayer.new()
	cb.layer = 100
	add_child(cb)
	_palette = ColorRect.new()
	_palette.size = Vector2(480, 270)
	_palette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/ui/palette.gdshader")
	_palette.material = mat
	cb.add_child(_palette)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.size = Vector2(480, 270)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cb.add_child(_black)

	game.ended.connect(end_run)
	game.encore.connect(show_encore)
	game.room_entered.connect(_save_run_now)
	game.talk.connect(start_talk)
	game.portal.connect(_enter_portal)
	game.rescued.connect(_on_rescued)
	game.feat.connect(_on_feat)
	game.page.connect(_on_page)
	game.hidden_found.connect(_on_hidden)
	game.view.sagrato.returned.connect(_on_returned)
	game.descended.connect(play_descent)
	game.stations.connect(show_stations)
	game.pause_requested.connect(_on_pause_requested)
	game.sim_events.connect(func(evs: Array): _pending_events.append_array(evs))
	apply_settings()

	# Effetti e note della musica si calcolano in sottofondo mentre c'è lo splash.
	audio.prewarm(Music.tones() + _return_tones())
	for biome in Music.TRACKS:
		Music.pieces(biome)

	if _quick_run_requested():
		_quick_run()
	elif args.has("screen"):
		_open_for_shot(args.screen)
	else:
		show_splash()


func _process(delta: float) -> void:
	_time += delta
	var scene := _menu_scene()
	splash_scene.visible = scene
	splash_scene.active = scene
	if scene and mode != "splash":
		splash_scene.open_menu(mode == "title" and menu_screen == "main")
	elif scene:
		splash_scene.press_text = _t("splash.press.pad" if _pad() else "splash.press")
	game.visible = not scene
	game.hud.visible = not scene
	game.hud.echi = int(profile.echi)
	var keys := key_params(true)
	game.hud.interact_key = "Y" if game.sampler.using_pad else keys.interact
	game.hud.partitura_key = "LB" if game.sampler.using_pad else keys.partitura
	_update_hints()
	_update_hymn()
	_idle_music(delta)
	# La scritta aspetta quelle del gioco (la Forma, il boss battuto).
	if mode == "play" and not _news.is_empty() and game.fx.banner_life <= 0 and game.w != null and game.w.phase != "event":
		var news: Array = _news.pop_front()
		game.fx._banner(news[0], 2.8, news[1])
	_frames += 1
	# `wade`: verifica dell'acqua viva; l'eroe attraversa la prima pozza avanti e indietro (solo per le foto).
	if args.has("wade") and game.w != null and not game.w.pools.is_empty():
		var pl: Dictionary = game.w.pools[0]
		var span: float = pl.rx * 2 + 30
		var t := fposmod(_frames * 0.9, span * 2)
		game.w.player.x = pl.x - pl.rx - 15 + (t if t < span else span * 2 - t)
		game.w.player.y = pl.y - 2
	if args.has("apri") and _frames == int(args.apri) and game.w != null:
		for d in game.w.doors:
			if d.locked and (d.side == args.get("serratura") or not args.get("serratura") in ["n", "s", "e", "w"]):
				game.w.player.x = d.x
				game.w.player.y = d.y
	if args.has("press") and mode == "splash" and _frames == int(args.press):
		leave_splash()
	if args.has("perf"):
		_measure()
	if args.has("shot") and _frames == int(args.get("frames", "240")):
		var img := get_viewport().get_texture().get_image()
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		img.save_png(args.shot)
		get_tree().quit()


## `perf`: durata reale dei fotogrammi senza vsync né limite, dopo 60 fotogrammi di riscaldamento. Va lanciato con
## `--fixed-fps 60`: un tick per fotogramma, altrimenti 2000 fotogrammi sono due secondi di gioco.
var _perf: Array[float] = []
var _perf_last := 0
var _perf_worst := []   # [ms, fotogramma, fase, stanza, fotogrammi dall'ingresso]
var _perf_room := Vector2i(-1, 0)   # stanza, fotogramma d'ingresso
var _perf_voices := {}   # Voci che suonano → durate dei fotogrammi


func _measure() -> void:
	var now := Time.get_ticks_usec()
	if _frames == 2:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	if _frames > 60:
		var ms := (now - _perf_last) / 1000.0
		_perf.append(ms)
		if game.w != null:
			var n: int = game.w.voices.filter(func(v): return v.active and v.ws.is_busy()).size()
			_perf_voices.get_or_add(n, []).append(ms)
			_perf_room = _perf_room if _perf_room.x == game.w.node.id else Vector2i(game.w.node.id, _frames)
			_perf_worst.append([ms, _frames, game.w.phase, game.w.node.id, _frames - _perf_room.y])
	_perf_last = now
	if _frames == int(args.get("frames", "2000")) - 1:
		_perf.sort()
		print("perf: mediana %.2f ms, 99%% %.2f ms, massimo %.2f ms" % [_perf[_perf.size() / 2], _perf[int(_perf.size() * 0.99)], _perf[-1]])
		print("perf: oltre 8 ms %d, oltre 16,7 ms %d su %d" % [_perf.filter(func(t): return t > 8).size(), _perf.filter(func(t): return t > 16.7).size(), _perf.size()])
		_perf_worst.sort_custom(func(a, b): return a[0] > b[0])
		for q in _perf_worst.slice(0, 4):
			print("perf: picco %.2f ms al fotogramma %d (%s, stanza %s, %d dopo l'ingresso)" % q)
		var keys := _perf_voices.keys()
		keys.sort()
		for n in keys:
			var l: Array = _perf_voices[n]
			l.sort()
			print("perf: %d Voci che suonano: mediana %.2f ms, 99%% %.2f ms, massimo %.2f ms (%d)" % [n, l[l.size() / 2], l[int(l.size() * 0.99)], l[-1], l.size()])
		if not args.has("shot"):
			get_tree().quit()


func _notification(what: int) -> void:
	# La run si ferma da sola quando la finestra perde il focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "play" and not args.has("shot"):
		_on_pause_requested()


func _menu_scene() -> bool:
	return mode == "splash" or mode == "title" or ((mode == "setup" or mode == "heat") and setup_from != "hub") or (mode == "codex" and codex_from == "menu")


## In pausa e nelle scelte la simulazione non batte: il brano del livello va avanti da solo, piano.
var _idle_tick := -1
var _idle_time := 0.0


func _idle_music(delta: float) -> void:
	var w := game.w
	if w == null or w.mode != "run" or not mode in ["play", "pause"] or w.phase in ["dead", "victory"] or w.tick != _idle_tick:
		_idle_tick = w.tick if w != null else -1
		_idle_time = 0.0
		return
	_idle_time += delta
	# Il primo quarto di secondo può essere un colpo che ferma l'azione.
	if _idle_time > 0.25 and get_window().has_focus() and music.was_playing(w.tick):
		music.idle(delta)


## F11 o Alt+Invio: schermo intero, ovunque. Non mentre si assegna un tasto.
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and capturing == "" and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed)):
		get_viewport().set_input_as_handled()
		adjust_option("window", 0)
		if screen != null and (mode == "title" and menu_screen == "options" or mode == "pause" and pause_screen == "options"):
			refresh()


func _unhandled_input(e: InputEvent) -> void:
	# Durante uno screenshot gli input veri non contano (si preme con `press=`).
	if mode != "splash" or args.has("shot"):
		return
	var go: bool = (e is InputEventKey and e.pressed and not e.echo and not KeyMap.code_of(e).begins_with("F")) \
		or (e is InputEventMouseButton and e.pressed) or (e is InputEventJoypadButton and e.pressed)
	if go:
		get_viewport().set_input_as_handled()
		leave_splash()


func _can_save() -> bool:
	return _save_enabled and not _save_blocked


func _save() -> void:
	if _can_save() and not Profile.save_profile(profile, profile_path):
		push_warning("profilo non salvato: %s" % profile_path)
		menu_message = _t("save.fail")


func _t(key: String, params := {}) -> String:
	return PixelArt.plain(GameData.t(key, params))


func _pad() -> bool:
	return game.sampler.using_pad or args.has("pad")


## Testo d'aiuto della schermata: variante del gamepad se lo si sta usando.
func _keys(key: String) -> String:
	return _t(key + ".pad") if _pad() and GameData._strings.it.has(key + ".pad") else _t(key)


func _weapon_name(id: String) -> String:
	return GameData.t(GameData.WEAPONS[id].nameKey)


static func _clock(ticks: int) -> String:
	return "%d:%02d" % [ticks / 3600, (ticks / 60) % 60]


func _stats(w: World) -> String:
	return _t("summary.stats", {"room": int(w.node.layer) + 1, "rooms": w.total_rooms, "time": _clock(w.tick), "kills": w.kills, "chords": w.chords, "notes": w.notes})


# ─── Schermate ─────────────────────────────────────────────────────────

func _open(s: MenuScreen, focus := 0) -> MenuScreen:
	_close_screen()
	screen = s
	s.device.connect(_on_device)
	ui_layer.add_child(s)
	if focus >= 0:
		s.focus_index(focus)
	return s


## Nei menu gli aiuti seguono il dispositivo appena usato (in gioco ci pensa InputSampler).
func _on_device(pad: bool) -> void:
	if pad == game.sampler.using_pad:
		return
	game.sampler.using_pad = pad
	if screen != null and screen.has_meta("hint"):
		screen.hint = _keys(screen.get_meta("hint"))


func _close_screen() -> void:
	if screen != null:
		ui_layer.remove_child(screen)
		screen.queue_free()
		screen = null


## Collega Invio/Esc della schermata a una funzione `on(id)` (Esc manda "back").
static func _wire(s: MenuScreen, on: Callable) -> void:
	s.picked.connect(on)
	s.back_requested.connect(func(): on.call("back"))


# ─── Splash e menu principale ──────────────────────────────────────────

func show_splash() -> void:
	mode = "splash"
	game.stop()
	_close_screen()
	# Sotto il logo basta la prima frase del motto.
	splash_scene.motto = _t("splash.tagline").get_slice(".", 0)
	splash_scene.version = "V" + RunSave.GAME_VERSION
	splash_scene.flash = float(profile.settings.flash)
	splash_scene.reset()
	_update_hymn()


## Tasto premuto: colpo, vetrata che si accende, inno che si abbassa per lasciarlo sentire; dopo il nero si apre il menu.
func leave_splash() -> void:
	if splash_scene.leaving():
		return
	splash_scene.ignite()
	audio.play_stream(START_HIT)
	_update_hymn()


## L'inno accompagna la schermata iniziale e tutti i menu davanti alla cattedrale, e resta lontano nel Sagrato; in run sfuma.
func _update_hymn() -> void:
	var level := 0.0
	var fade := 1.5
	if mode == "splash":
		level = HYMN_DUCK if splash_scene.leaving() else 1.0
		fade = 0.4 if splash_scene.leaving() else 1.5
	elif _menu_scene():
		level = HYMN_MENU
		fade = 2.0
	elif game.w != null and game.w.mode == "hub" and game.w.is_here("maestro"):
		level = HYMN_HUB
		fade = 3.0
	if level == _hymn:
		return
	_hymn = level
	if level > 0.0:
		audio.play_track(HYMN, level, fade)
	else:
		audio.stop_track(fade)


func _splash_done() -> void:
	if mode != "splash":
		return
	show_title()
	_black.color.a = 1.0
	create_tween().tween_property(_black, "color:a", 0.0, 0.5)


const GOLD := "#ffcf5c"
## Inno e colpo della schermata iniziale, già bilanciati (art/audio/title_audio.py).
const HYMN := preload("res://assets/audio/title_hymn.ogg")
## Volume dell'inno sotto il colpo e nei menu (1 sulla schermata iniziale).
const HYMN_DUCK := 0.35
const HYMN_MENU := 0.7
## Nel Sagrato l'inno arriva da lontano, sotto le campane.
const HYMN_HUB := 0.22
const START_HIT := preload("res://assets/audio/title_start.ogg")


func _draw_logo(c: Control, y: float) -> void:
	c.draw_texture(SplashScene.LOGO, Vector2(16, y))
	PixelArt.text_shadow(c, _profile_line(), 20, y + 50, "#86b7bd")
	PixelArt.text_shadow(c, "V" + RunSave.GAME_VERSION, 474, 262, "#3d4a66", 1, 2)


func show_title() -> void:
	mode = "title"
	menu_screen = "main"
	game.stop()
	show_menu_screen()


func _main_ids() -> Array:
	return MAIN_IDS.filter(func(id): return id != "continue" or RunSave.read(run_path) != null)


func _main_at(id: String) -> int:
	return maxi(0, _main_ids().find(id))


func _profile_line() -> String:
	return _t("menu.profile", {"echi": profile.echi, "runs": profile.runs, "wins": profile.wins})


func show_menu_screen(select := 0) -> void:
	match menu_screen:
		"main":
			var saved = RunSave.read(run_path)
			var labels := {
				"continue": _t("menu.continue"), "sagrato": _t("menu.play"), "newrun": _t("menu.newrun"), "seedrun": _t("menu.seedrun"),
				"challenges": _t("menu.challenges"), "codex": _t("codex.title"), "options": _t("menu.options"), "save": _t("menu.save"), "report": _t("report.title"), "controls": _t("menu.controls"),
			}
			var items := []
			for id in _main_ids():
				var desc := _t("report.desc" if id == "report" else "menu.%s.desc" % id)
				if id == "continue" and saved != null:
					desc = _t("menu.continue.desc", {
						"biome": GameData.t("biome." + saved.info.biome), "room": int(saved.info.layer) + 1, "rooms": saved.info.rooms,
						"char": char_name(saved.cfg.character), "weapon": _weapon_name(saved.cfg.weapon),
					})
				items.append({"id": id, "label": labels[id], "desc": desc, "primary": id == "continue" or id == "sagrato"})
			var s := _menu(Rect2(8, 0, 246, 270), "")
			s.frame = false
			s.message = menu_message
			s.list(items, {"y": 80, "row": 13, "w": 190})
			s.desc_y = 212
			s.desc_lines = 4 if menu_message == "" else 0   # l'avviso prende il posto della descrizione
			s.drawer = func(c: Control) -> void: _draw_logo(c, 15)
			_open(s, select)
		"challenges":
			var now := int(Time.get_unix_time_from_system())
			var d := Challenges.daily(now)
			var wk := Challenges.weekly(now)
			var s := _menu(Rect2(60, 20, 360, 230), _t("menu.challenges"), _t("chal.info"))
			s.list([
				{"id": "daily", "label": _t("chal.daily", {"date": "%s/%s" % [d.id.substr(7, 2), d.id.substr(5, 2)]}), "desc": challenge_desc(d), "primary": true},
				{"id": "weekly", "label": _t("chal.weekly", {"week": wk.id.substr(6)}), "desc": challenge_desc(wk)},
				{"id": "back", "label": _t("menu.back")},
			], {"y": 66})
			s.desc_y = 128
			s.desc_lines = 8
			_open(s, select)
		"controls":
			_open(_controls_screen(), select)
		"options":
			_open(_options_screen(), select)
		_:
			var s := _menu(Rect2(100, 40, 280, 190), _t("menu.save"), _profile_line())
			s.message = menu_message
			s.list([
				{"id": "export", "label": _t("save.export")},
				{"id": "import", "label": _t("save.import")},
				{"id": "reset", "label": _t("save.confirm" if reset_armed else "save.reset"), "color": "#ff8a8a" if reset_armed else "#f1e6c0"},
				{"id": "back", "label": _t("menu.back")},
			], {"y": 72})
			s.desc_y = 150
			_open(s, select)


## Schermata del menu principale: pannello, titolo e info, collegata a on_menu; L lingua, M audio.
func _menu(panel: Rect2, title: String, info := "") -> MenuScreen:
	var s := MenuScreen.new()
	s.panel = panel
	s.title = title
	s.info = info
	s.hint = _keys("menu.hint")
	s.set_meta("hint", "menu.hint")
	_wire(s, on_menu)
	s.key.connect(_menu_key)
	return s


func _menu_key(code: String) -> void:
	if code == "KeyL":
		profile.settings.lang = "en" if profile.settings.lang == "it" else "it"
		persist_settings()
		refresh()
	elif code == "KeyM":
		profile.settings.muted = not profile.settings.muted
		persist_settings()
		refresh()


func on_menu(id: String) -> void:
	var keep := screen.focused_index() if screen != null else 0
	match menu_screen:
		"main":
			menu_message = ""
			match id:
				"continue":
					continue_run()
				"sagrato":
					open_setup("sagrato", null)
				"codex":
					open_codex("menu")
				"newrun", "seedrun":
					open_setup("menu", "" if id == "seedrun" else null)
				"options", "save", "controls", "challenges":
					menu_screen = id
					reset_armed = false
					show_menu_screen()
				"report":
					menu_message = copy_report()
					show_menu_screen(keep)
				"back":
					show_splash()
			return
		"challenges":
			if id == "daily" or id == "weekly":
				var now := int(Time.get_unix_time_from_system())
				var c := Challenges.daily(now) if id == "daily" else Challenges.weekly(now)
				launch(c.cfg, true, c)
				return
			_back_to_main("challenges")
			return
		"controls":
			if on_controls(id):
				show_menu_screen(keep)
			else:
				_back_to_main("controls")
			return
		"options":
			if id == "back":
				_back_to_main("options")
				return
			adjust_option(id, 0)
		_:
			match id:
				"back":
					menu_message = ""
					reset_armed = false
					_back_to_main("save")
					return
				"export":
					DisplayServer.clipboard_set(Profile.export_profile(profile))
					menu_message = _t("save.exported")
				"import":
					var p = Profile.import_profile(DisplayServer.clipboard_get())
					if p == null:
						menu_message = _t("save.importFail")
					else:
						profile = p
						_save_blocked = false
						menu_message = _t("save.imported")
						persist_settings()
				"reset":
					if reset_armed:
						profile = Profile.new_profile(int(Time.get_unix_time_from_system() * 1000))
						_save_blocked = false
						reset_armed = false
						menu_message = _t("save.resetDone")
						persist_settings()
					else:
						reset_armed = true
						menu_message = ""
	show_menu_screen(keep)


func _back_to_main(from: String) -> void:
	menu_screen = "main"
	show_menu_screen(_main_at(from))


# ─── Opzioni e Comandi (dal menu e dalla pausa) ────────────────────────

static func _pct(v: float) -> String:
	return "%d%%" % roundi(v * 100)


func option_items() -> Array:
	var s: Dictionary = profile.settings
	var onoff := func(v: bool) -> String: return _t("options.on" if v else "options.off")
	return [
		{"id": "lang", "label": "%s: %s" % [_t("options.lang"), _t("options.lang." + s.lang)], "adjustable": true},
		{"id": "window", "label": "%s: %s" % [_t("options.window"), _t("options.window." + s.window)], "desc": _t("options.window.desc"), "adjustable": true},
		{"id": "scale", "label": "%s: %s" % [_t("options.scale"), WindowMode.label(int(s.scale))], "desc": _t("options.scale.desc"), "adjustable": true},
		{"id": "vsync", "label": "%s: %s" % [_t("options.vsync"), onoff.call(s.vsync)], "desc": _t("options.vsync.desc"), "adjustable": true},
		{"id": "volume", "label": "%s: %s" % [_t("options.volume"), _pct(s.volume)], "meter": float(s.volume), "adjustable": true},
		{"id": "music", "label": "%s: %s" % [_t("options.music"), _pct(s.music)], "meter": float(s.music), "adjustable": true},
		{"id": "sfx", "label": "%s: %s" % [_t("options.sfx"), _pct(s.sfx)], "meter": float(s.sfx), "adjustable": true},
		{"id": "muted", "label": "%s: %s" % [_t("options.audio"), onoff.call(not s.muted)], "adjustable": true},
		{"id": "shake", "label": "%s: %s" % [_t("options.shake"), _pct(s.shake)], "desc": _t("options.shake.desc"), "meter": float(s.shake), "adjustable": true},
		{"id": "flash", "label": "%s: %s" % [_t("options.flash"), _pct(s.flash)], "desc": _t("options.flash.desc"), "meter": float(s.flash), "adjustable": true},
		{"id": "palette", "label": "%s: %s" % [_t("options.palette"), _t("options.palette." + s.palette)], "desc": _t("options.palette.desc"), "adjustable": true},
		{"id": "speed", "label": "%s: %s" % [_t("options.speed"), _pct(s.speed)], "desc": _t("options.speed.desc"), "adjustable": true},
		{"id": "bold", "label": "%s: %s" % [_t("options.bold"), onoff.call(s.bold)], "desc": _t("options.bold.desc"), "adjustable": true},
		{"id": "aim", "label": "%s: %d°" % [_t("options.aim"), int(s.aim)], "desc": _t("options.aim.desc"), "adjustable": true},
		{"id": "hints", "label": "%s: %s" % [_t("options.hints"), onoff.call(s.hints)], "desc": _t("options.hints.desc"), "adjustable": true},
		{"id": "back", "label": _t("menu.back")},
	]


## Opzioni e Comandi servono sia al menu sia alla pausa: le voci vanno a on_menu o a on_pause.
func _route(id: String) -> void:
	if mode == "pause":
		on_pause(id)
	else:
		on_menu(id)


func _options_screen() -> MenuScreen:
	var s := MenuScreen.new()
	s.panel = Rect2(70, 8, 340, 254)
	s.title = _t("menu.options")
	s.hint = _keys("options.hint")
	s.set_meta("hint", "options.hint")
	s.list(option_items(), {"y": 24, "row": 11})
	s.desc_y = 206
	s.desc_lines = 4
	_wire(s, _route)
	s.adjusted.connect(func(id: String, dir: int) -> void:
		adjust_option(id, dir)
		refresh())
	return s


static func _cycle(list: Array, cur: Variant, dir: int) -> Variant:
	var i := 0
	for k in list.size():
		if str(list[k]) == str(cur) or (typeof(cur) in [TYPE_INT, TYPE_FLOAT] and typeof(list[k]) in [TYPE_INT, TYPE_FLOAT] and is_equal_approx(float(list[k]), float(cur))):
			i = k
	return list[(i + (1 if dir == 0 else dir) + list.size()) % list.size()]


## Cambia un'opzione: `dir` +1/−1 con le frecce, 0 per Invio (avanza).
func adjust_option(id: String, dir: int) -> void:
	var s: Dictionary = profile.settings
	var step := 1 if dir == 0 else dir
	var num := func(v: float, by: float) -> float:
		var n := v + by * step
		# Invio sul massimo riparte da zero, come nella versione browser.
		if dir == 0 and n > 1.001:
			n = 0
		return roundf(clampf(n, 0, 1) * 100) / 100.0
	match id:
		"lang":
			s.lang = "en" if s.lang == "it" else "it"
		"window":
			s.window = "window" if s.window == "full" else "full"
		"scale":
			s.scale = _cycle(WindowMode.scales(), WindowMode.fit(int(s.scale)), dir)
		"vsync":
			s.vsync = not s.vsync
		"volume":
			s.volume = num.call(float(s.volume), 0.1)
		"music":
			s.music = num.call(float(s.music), 0.1)
		"sfx":
			s.sfx = num.call(float(s.sfx), 0.1)
		"muted":
			s.muted = not s.muted
		"shake":
			s.shake = num.call(float(s.shake), 0.25)
		"flash":
			s.flash = num.call(float(s.flash), 0.25)
		"palette":
			s.palette = _cycle(PALETTES, s.palette, dir)
		"speed":
			s.speed = _cycle(SPEEDS, s.speed, dir)
		"bold":
			s.bold = not s.bold
		"aim":
			s.aim = _cycle(AIMS, s.aim, dir)
		"hints":
			s.hints = not s.hints
			# Riaccenderli significa rivederli tutti dalla prossima run.
			if s.hints:
				profile.tutorial = []
			else:
				_clear_hints()
	persist_settings()


func persist_settings() -> void:
	_save()
	apply_settings()


## Applica le impostazioni del profilo: lingua, tasti, audio e accessibilità.
func apply_settings() -> void:
	var s: Dictionary = profile.settings
	GameData.lang = s.lang
	var actions := get_node_or_null("/root/Actions")
	if actions != null:
		actions.apply_keys(s.keys)
	if not args.has("perf"):
		window_mode.apply(s.window == "full", int(s.scale), bool(s.vsync))
	audio.apply(float(s.volume), float(s.music), float(s.sfx), bool(s.muted))
	T.shake_scale = float(s.shake)
	T.flash_scale = float(s.flash)
	T.aim_assist_deg = float(s.aim)
	game.view.bold_telegraphs = bool(s.bold)
	game.speed = float(s.speed)
	var m = CB_MATRIX.get(s.palette)
	_palette.visible = m != null
	if m != null:
		var mat: ShaderMaterial = _palette.material
		mat.set_shader_parameter("r_row", m[0])
		mat.set_shader_parameter("g_row", m[1])
		mat.set_shader_parameter("b_row", m[2])


## Nome di un tasto per i testi: `plain` per il font dell'HUD.
func key_label(code: Variant, plain := false) -> String:
	if code == null or code == "":
		return "—"
	return KeyMap.key_name(code, plain, _t("key.space.plain" if plain else "key.space"))


## Nomi dei tasti principali delle azioni, per i suggerimenti e l'HUD.
func key_params(plain := false) -> Dictionary:
	var k: Dictionary = profile.settings.keys
	var out := {}
	for a in KeyMap.ACTIONS:
		out[a] = key_label(k[a][0] if not k[a].is_empty() else null, plain)
	var dirs := [k.up, k.left, k.down, k.right].map(func(l): return key_label(l[0] if not l.is_empty() else null, plain))
	out.move = "".join(dirs) if dirs.all(func(d): return d.length() == 1) else "/".join(dirs)
	return out


func _controls_screen() -> MenuScreen:
	var k: Dictionary = profile.settings.keys
	var items := []
	for a in KeyMap.ACTIONS:
		var names: Array = k[a].map(func(c): return key_label(c))
		items.append({"id": "key:" + a, "label": "%s: %s" % [_t("act." + a), " / ".join(names) if not names.is_empty() else _t("controls.none")], "desc": _t("controls.row.desc")})
	items.append({"id": "keysreset", "label": _t("controls.reset")})
	items.append({"id": "back", "label": _t("menu.back")})
	var missing := KeyMap.unbound_actions(k)
	var s := MenuScreen.new()
	s.panel = Rect2(70, 6, 340, 258)
	s.title = _t("menu.controls")
	s.hint = _keys("controls.hint")
	s.set_meta("hint", "controls.hint")
	s.list(items, {"y": 22, "row": 13})
	s.desc_y = 190
	s.desc_lines = 3
	if capturing != "":
		s.message = _t("controls.press", {"action": _t("act." + capturing)})
		s.capture = true
	elif controls_msg != "":
		s.message = controls_msg
	elif not missing.is_empty():
		s.message = _t("controls.missing", {"list": ", ".join(missing.map(func(a): return _t("act." + a)))})
		s.message_color = "#ff8a8a"
	s.drawer = func(c: Control) -> void:
		var y := 224
		for line in PixelArt.wrap(_t("controls.mouse"), 320) + PixelArt.wrap(_t("title.pad"), 320):
			PixelArt.text_shadow(c, line, 240, y, "#8c95bd", 1, 1)
			y += 7
	_wire(s, _route)
	s.key.connect(func(code: String) -> void:
		if capturing != "":
			capture_key(code)
		elif code == "Backspace" or code == "Delete":
			_clear_selected_secondary())
	return s


## Voce dei Comandi scelta (true se gestita: tutto tranne Indietro).
func on_controls(id: String) -> bool:
	if id.begins_with("key:"):
		capturing = id.substr(4)
		controls_msg = ""
		return true
	if id == "keysreset":
		profile.settings["keys"] = KeyMap.clone_keys(KeyMap.DEFAULT_KEYS)
		persist_settings()
		capturing = ""
		controls_msg = _t("controls.resetDone")
		return true
	capturing = ""
	controls_msg = ""
	return false


func capture_key(code: String) -> void:
	var a := capturing
	capturing = ""
	if code == "Escape" or code == "":
		pass
	elif KeyMap.reserved_key(code):
		controls_msg = _t("controls.reserved", {"key": key_label(code)})
	else:
		var prev := KeyMap.action_of(profile.settings.keys, code)
		profile.settings["keys"] = KeyMap.bind_key(profile.settings.keys, a, code)
		persist_settings()
		controls_msg = _t("controls.moved", {"key": key_label(code), "from": _t("act." + prev), "to": _t("act." + a)}) if prev != "" and prev != a else ""
	# Il tasto che chiude la cattura non deve anche scegliere la voce: si ridisegna al frame dopo.
	refresh.call_deferred()


func _clear_selected_secondary() -> void:
	var id := screen.focused_id()
	if not id.begins_with("key:"):
		return
	profile.settings["keys"] = KeyMap.clear_secondary(profile.settings.keys, id.substr(4))
	persist_settings()
	controls_msg = ""
	refresh()


## Ridisegna la schermata aperta, tenendo la voce col focus (cambio di lingua, valori nuovi).
func refresh() -> void:
	var keep := screen.focused_index() if screen != null else 0
	match mode:
		"title":
			show_menu_screen(keep)
		"pause":
			show_pause(keep)
		"setup":
			show_setup()
		"heat":
			show_heat()
		"codex":
			show_codex()
		"organ":
			show_organ(keep)
		"encore":
			show_encore(keep)
		"summary":
			show_summary()
		"talk":
			show_talk_line()
		"splash":
			show_splash()


# ─── Leggio (personaggio, Strumento, Arrangiamento, Contrappunto) ──────

func char_unlocked(id: String) -> bool:
	var c = GameData.CHARACTER_BY_ID.get(id)
	return c != null and (c.get("unlock") == null or profile.unlocks.has(c.unlock))


func arr_unlocked(id: String) -> bool:
	var a = GameData.ARRANGEMENT_BY_ID.get(id)
	return a != null and (a.get("unlock") == null or profile.unlocks.has(a.unlock))


func char_name(id: String) -> String:
	return _t("char.corifea.name" if id == "corifea" else "unlock.char_%s.name" % id)


## «La Prima Voce» → «Prima Voce»: per le carte strette.
func _no_article(s: String) -> String:
	for a in ["La ", "Il ", "L’", "The "]:
		if s.begins_with(a):
			return s.trim_prefix(a)
	return s


## Il nome che può leggere chi riceve un codice: di un segreto non ancora trovato non si dice niente.
func char_seen(id: String) -> String:
	return _t("feat.unknown") if GameData.CHARACTER_BY_ID[id].get("secret", false) and not char_unlocked(id) else char_name(id)


func char_desc(id: String) -> String:
	return _t("char.corifea.desc" if id == "corifea" else "unlock.char_%s.desc" % id)


func arr_name(id: String) -> String:
	return _t("unlock.arr_%s.name" % id) if GameData.ARRANGEMENT_BY_ID[id].get("unlock") != null else _t("arr.base.name")


## Icona della variante.
func arr_icon(id: String) -> Texture2D:
	var weapon: String = GameData.ARRANGEMENT_BY_ID[id].weapon
	return PixelArt.weapon_icon(weapon if id.ends_with("_base") else id, weapon_icon_color(weapon))


## L'Arpa è verde nei menu, ma il suo disegno è d'oro.
func weapon_icon_color(id: String) -> String:
	return GameData.WEAPONS.diapason.color if id == "arco" else GameData.WEAPONS[id].color


func arr_desc(id: String) -> String:
	var a: Dictionary = GameData.ARRANGEMENT_BY_ID[id]
	return _t("unlock.arr_%s.desc" % id) if a.get("unlock") != null else _t(GameData.WEAPONS[a.weapon].descKey)


func heat_open() -> bool:
	return profile.wins > 0


func lock_note(unlock: Variant) -> String:
	var u = GameData.UNLOCK_BY_ID.get(unlock) if unlock is String else null
	if u == null:
		return ""
	if u.kind == "character":
		return _t("feat.locked")
	var note := _t("setup.lockedCost", {"n": int(u.cost)})
	for r in u.get("requires", []):
		if not profile.unlocks.has(r):
			return note + " · " + _t("setup.lockedAfter", {"name": _t("unlock.%s.name" % r)})
	return note


func open_setup(from: String, seed_text: Variant) -> void:
	setup_from = from
	typed_seed = seed_text
	mode = "setup"
	game.paused = true
	setup_row = 0
	setup_prev_weapon = weapon_id
	_last_choices()
	show_setup()


## Personaggio e Arrangiamento dell'ultima volta (se ancora validi per lo Strumento attuale).
func _last_choices() -> void:
	setup_char = profile.last.character if char_unlocked(profile.last.character) else "corifea"
	_reset_arrangement()


func _reset_arrangement() -> void:
	var arr = GameData.ARRANGEMENT_BY_ID.get(profile.last.arrangement)
	setup_arr = arr.id if arr != null and arr.weapon == weapon_id and arr_unlocked(arr.id) else "%s_base" % weapon_id


## Il Leggio, una riga per scelta: personaggio, Strumento, Arrangiamento, poi Contrappunto e "Inizia la run".
## Su e giù cambiano riga senza toccare le scelte, sinistra e destra scelgono nella riga, Invio/A conferma e passa
## alla riga dopo. La run parte solo da "Inizia la run" (o da Start sul gamepad). Col mouse il clic sceglie.
## Con un seed da scrivere, i tasti di movimento scrivono lettere: si naviga con frecce, d-pad o mouse.
func show_setup() -> void:
	var s := MenuScreen.new()
	s.panel = Rect2(16, 6, 448, 258)
	var hint := "setup.hint" if setup_from == "menu" else "setup.hint.hub"
	s.hint = _keys(hint)
	s.set_meta("hint", hint)
	s.nav_keys = typed_seed == null
	var code = RunCode.decode(typed_seed) if typed_seed is String and typed_seed != "" else null
	if typed_seed == null:
		s.title = _t("setup.title.hub" if setup_from == "hub" else "setup.title")
	if code != null:
		var ranked := RunCode.is_ranked(code, profile.unlocks, heat_open())
		var b := s.add(MenuScreen.button({"id": "start", "label": _t("setup.start"), "primary": true}), Rect2(150, 116, 180, 20))
		b.align = 1
		b.desc = _t("code.valid", {"char": char_seen(code.character), "weapon": _weapon_name(code.weapon), "arr": arr_name(code.arrangement), "heat": Rules.heat_level(code.heat)}) \
			+ ("" if ranked else " " + _t("code.unranked"))
		s.desc_y = 150
		s.desc_lines = 6
		s.desc_color = GOLD
		s.hint = _keys("menu.hint")
		s.set_meta("hint", "menu.hint")
		s.drawer = _draw_seed
	else:
		s.desc_y = 171
		s.desc_lines = 3
		s.drawer = _draw_setup.bind(s)
		# I due segreti non ci sono, nemmeno come sagoma, finché non li trovi; con loro le carte si stringono.
		var people := GameData.CHARACTERS.filter(func(c): return not c.get("secret", false) or char_unlocked(c.id))
		_setup_row(s, 0, 35, people.map(func(c): return {
			"id": c.id, "label": char_name(c.id) if char_unlocked(c.id) else _t("setup.locked"), "color": c.tint if c.get("tint") != null else "#f1e6c0", "locked": not char_unlocked(c.id), "card": true,
			"short": "" if people.size() <= 6 or not char_unlocked(c.id) else _no_article(char_name(c.id)),
			"icon": PixelArt.sprite("corifea" if c.id == "corifea" else "char_" + c.id) if char_unlocked(c.id) else PixelArt.silhouette("char_" + c.id), "desc": char_desc(c.id) if char_unlocked(c.id) else _t("feat.%s.hint" % c.id), "unlock": c.get("unlock"), "selected": c.id == setup_char,
		}), mini(68, (436 - (people.size() - 1) * 3) / people.size()), 46)
		_setup_row(s, 1, 96, GameData.WEAPON_IDS.map(func(id): return {
			"id": id, "label": _weapon_name(id), "color": GameData.WEAPONS[id].color, "icon": PixelArt.weapon_icon(id, weapon_icon_color(id)),
			"desc": _t(GameData.WEAPONS[id].descKey), "selected": id == weapon_id,
		}), 103, 22)
		_setup_row(s, 2, 133, GameData.ARRANGEMENTS.filter(func(a): return a.weapon == weapon_id).map(func(a): return {
			"id": a.id, "label": arr_name(a.id), "color": GameData.WEAPONS[weapon_id].color, "locked": not arr_unlocked(a.id), "desc": arr_desc(a.id),
			"unlock": a.get("unlock"), "selected": a.id == setup_arr, "icon": arr_icon(a.id),
		}), 139, 18)
		var lvl := Rules.heat_level(profile.heat)
		var best = profile.heatBest.get(weapon_id)
		var heat := s.add(MenuScreen.button({
			"id": "heat", "label": "%s · %s" % [_t("setup.heat"), _t("setup.heat.card", {"n": lvl if heat_open() else 0})], "color": "#ff8a3d", "locked": not heat_open(),
			"desc": _t("setup.heat.locked") if not heat_open() else _t("setup.heat.desc", {
				"n": lvl, "max": int(GameData.CONTRAPPUNTO.HEAT_MAX), "bonus": roundi(lvl * GameData.CONTRAPPUNTO.HEAT_ECHI_PER_LEVEL * 100), "best": _t("setup.heat.nobest") if best == null else best,
			}),
		}), Rect2(150, 204, 180, 15))
		heat.align = 1
		heat.set_meta("row", 3)
		var start := s.add(MenuScreen.button({"id": "start", "label": _t({"sagrato": "setup.enter", "hub": "setup.confirm"}.get(setup_from, "setup.start")), "primary": true, "color": GOLD, "selected": true}), Rect2(150, 223, 180, 20))
		start.align = 1
		start.set_meta("row", 4)
		start.desc = "%s · %s · %s" % [char_name(setup_char), _weapon_name(weapon_id), arr_name(setup_arr)]
		s.choice_rows.append([heat])
		s.choice_rows.append([start])
	s.picked.connect(_on_setup_pick)
	s.chosen.connect(_setup_choose)
	s.back_requested.connect(back_from_setup)
	s.focus_moved.connect(_on_setup_focus)
	s.key.connect(_setup_key)
	var target: String = "start" if code != null else [setup_char, weapon_id, setup_arr, "heat", "start"][clampi(setup_row, 0, 4)]
	_open(s, -1)
	s.focus_id(target)


func _setup_row(s: MenuScreen, row: int, y: int, cards: Array, w: int, h: int) -> void:
	var gap := 3
	var x := 240 - (cards.size() * w + (cards.size() - 1) * gap) / 2
	var line := []
	for c in cards:
		c.choice = true
		var b := MenuScreen.button(c)
		b.set_meta("row", row)
		b.set_meta("unlock", c.get("unlock"))
		line.append(s.add(b, Rect2(x, y, w, h)))
		x += w + gap
	s.choice_rows.append(line)


func _draw_seed(c: Control) -> void:
	var cursor := "_" if int(_time * 2) % 2 == 0 else " "
	var line := "%s: %s%s" % [_t("menu.seedrun"), typed_seed, cursor]
	if typed_seed == "":
		line += "  " + _t("setup.seed.empty")
	PixelArt.big_text(c, line, 240, 12, "#9be7ff", 1, 1)


## Titoli delle righe (quella attiva in oro, con le frecce ai lati) e nome di ciò che si sta guardando.
func _draw_setup(c: Control, s: MenuScreen) -> void:
	if typed_seed != null:
		_draw_seed(c)
	var heads := [_t("setup.character"), _t("setup.weapon"), _t("setup.arrangement.of", {"weapon": _weapon_name(weapon_id)})]
	for r in 3:
		var line: Array = s.choice_rows[r]
		var on := setup_row == r
		var left: float = line[0].position.x
		PixelArt.text_shadow(c, "%d. %s" % [r + 1, heads[r]], left, line[0].position.y - 8, GOLD if on else MenuScreen.MUTED)
		if on:
			var mid: float = line[0].position.y + line[0].size.y / 2 - 2
			PixelArt.text_shadow(c, "<", left - 8, mid, GOLD)
			PixelArt.text_shadow(c, ">", line[-1].position.x + line[-1].size.x + 5, mid, GOLD)
	var f := s.focused()
	if f == null:
		return
	var name := f.label
	var col: Variant = f.color
	if f.id == "start":
		name = _t("setup.ready")
		col = GOLD
	elif f.locked and f.id != "heat":
		name = _t("feat.locked") if setup_row == 0 else "%s · %s · %s" % [f.label, _t("setup.closed"), lock_note(f.get_meta("unlock"))]
		col = "#ff8a7a"
	PixelArt.big_text(c, name, 240, 159, col, 1, 1)


func _on_setup_focus(_id: String) -> void:
	var b := screen.focused()
	if b != null:
		setup_row = b.get_meta("row", 4)


## Sceglie la carta `id` della riga attiva. Falso se è bloccata: resta la scelta di prima.
func _setup_choose(id: String) -> bool:
	var b := screen.focused()
	if b == null or b.locked or setup_row > 2:
		return false
	match setup_row:
		0:
			setup_char = id
		1:
			if id != weapon_id:
				weapon_id = id
				_reset_arrangement()
		2:
			setup_arr = id
	show_setup()
	return true


func _on_setup_pick(id: String) -> void:
	if id == "heat":
		open_heat()
	elif id == "start":
		_setup_start()
	else:
		var click := screen.by_mouse
		if _setup_choose(id) and not click:
			# Confermata: si passa alla riga dopo (il Contrappunto è facoltativo, si salta).
			setup_row = [1, 2, 4][setup_row]
			screen.focus_id([weapon_id, setup_arr, "start"][[1, 2, 4].find(setup_row)])


func _setup_start() -> void:
	if setup_from != "menu":
		_commit_choices()
		_save()
		_rebuild_hub()
		return
	start_run(typed_seed if typed_seed is String else "", weapon_id)


func _setup_key(code: String) -> void:
	if code == "Pad%d" % JOY_BUTTON_START:
		# Lo stesso tasto in gioco è la pausa: l'evento finisce qui.
		get_viewport().set_input_as_handled()
		_setup_start()
		return
	if typed_seed == null:
		# 1–9: la carta n della riga attiva.
		if code.begins_with("Digit"):
			var n := int(code.substr(5)) - 1
			var row := screen.buttons().filter(func(b): return b.has_meta("row") and b.get_meta("row") == setup_row)
			if n >= 0 and n < row.size():
				row[n].grab_focus()
				_setup_choose(row[n].id)
		return
	var s: String = typed_seed
	if code == "Backspace":
		s = s.substr(0, s.length() - 1)
	elif code.begins_with("Key") and code.length() == 4:
		if code == "KeyV" and Input.is_key_pressed(KEY_CTRL):
			s = RegEx.create_from_string("[^A-Z0-9-]").sub(DisplayServer.clipboard_get().to_upper(), "", true)
		else:
			s += code.substr(3)
	elif code.begins_with("Digit"):
		s += code.substr(5)
	elif code.begins_with("Numpad") and code.length() == 7:
		s += code.substr(6)
	elif code == "Minus" or code == "NumpadSubtract":
		s += "-"
	else:
		return
	typed_seed = s.substr(0, 48)
	show_setup()


func back_from_setup() -> void:
	weapon_id = setup_prev_weapon
	_last_choices()
	if setup_from == "hub":
		_back_to_hub()
		return
	mode = "title"
	_back_to_main("sagrato" if setup_from == "sagrato" else ("newrun" if typed_seed == null else "seedrun"))


func open_heat() -> void:
	if not heat_open():
		return
	mode = "heat"
	show_heat()


static func heat_show(m: Dictionary, r: int) -> String:
	if m.id == "cronometro":
		return str([0, 120, 90, 60, 45][r])
	if m.id == "silenzio":
		return str(r)
	return "%d%%" % roundi(absf(float(m.per.values()[0])) * r * 100)


## Il Contrappunto: 16 modificatori in due colonne; sinistra/destra cambiano il grado, Invio/clic lo fa
## girare, Q/E cambiano colonna, R azzera.
func show_heat() -> void:
	var lvl := Rules.heat_level(profile.heat)
	var best = profile.heatBest.get(weapon_id)
	var mods: Array = GameData.CONTRAPPUNTO.HEAT_MODS
	var s := MenuScreen.new()
	s.panel = Rect2(16, 6, 448, 258)
	s.title = _t("heat.title", {"n": lvl, "max": int(GameData.CONTRAPPUNTO.HEAT_MAX)})
	s.title_color = "#ff8a3d"
	s.info = _t("heat.info", {"bonus": roundi(lvl * GameData.CONTRAPPUNTO.HEAT_ECHI_PER_LEVEL * 100), "weapon": _weapon_name(weapon_id), "best": _t("setup.heat.nobest") if best == null else best})
	s.hint = _keys("heat.hint")
	s.set_meta("hint", "heat.hint")
	s.desc_y = 206
	s.desc_lines = 4
	for i in mods.size():
		var m: Dictionary = mods[i]
		var rank := int(profile.heat.get(m.id, 0))
		var b := MenuScreen.button({"id": m.id, "label": "%s  %d/%d" % [_t("heat.%s.name" % m.id), rank, m.ranks], "color": m.color, "adjustable": true, "meter": float(rank) / m.ranks})
		b.desc = "%s · %s · %s" % [_t("heat.%s.name" % m.id), _t("heat.rank", {"r": rank, "max": int(m.ranks)}), _t("heat.%s.desc" % m.id, {"n": heat_show(m, maxi(1, rank))})]
		s.add(b, Rect2(28 + (i / 8) * 216, 36 + (i % 8) * 20, 208, 18))
	s.adjusted.connect(func(id: String, dir: int): change_heat(id, dir, false))
	s.picked.connect(func(id: String): change_heat(id, 1, true))
	s.back_requested.connect(close_heat)
	s.key.connect(func(code: String) -> void:
		if code == "KeyR":
			profile.heat = {}
			_save()
			show_heat()
		elif code in ["KeyQ", "KeyE", "Tab", "Pad9", "Pad10"]:
			heat_sel = (screen.focused_index() + 8) % mods.size()
			screen.focus_index(heat_sel))
	s.focus_moved.connect(func(_id: String): heat_sel = screen.focused_index())
	_open(s, heat_sel)


func change_heat(id: String, dir: int, wrap: bool) -> void:
	var m: Dictionary = GameData.CONTRAPPUNTO.HEAT_MODS.filter(func(x): return x.id == id)[0]
	var next := int(profile.heat.get(id, 0)) + dir
	if wrap:
		next = posmod(next, int(m.ranks) + 1)
	var h: Dictionary = profile.heat.duplicate()
	h[id] = next
	profile.heat = Rules.clamp_heat(h)
	_save()
	show_heat()


func close_heat() -> void:
	mode = "setup"
	setup_row = 3
	show_setup()


# ─── Codex ─────────────────────────────────────────────────────────────

func _biome_icon(i: int) -> Texture2D:
	if not _biome_icons.has(i):
		var p: Dictionary = GameData.BIOMES[i].palette
		var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
		for y in 4:
			for x in 4:
				img.fill_rect(Rect2i(x * 4, y * 4, 4, 4), PixelArt.col(p.tiles[(x + y * 3) % p.tiles.size()]))
		img.fill_rect(Rect2i(0, 0, 16, 4), PixelArt.col(p.wall))
		img.fill_rect(Rect2i(0, 0, 16, 1), PixelArt.col(p.wallTop))
		_biome_icons[i] = ImageTexture.create_from_image(img)
	return _biome_icons[i]


## Quante volte hai battuto un boss. Chi non si sconfigge ha una frase sua (`boss.<id>.count` in bosses_gd.json).
func _codex_count(id: String) -> String:
	var n := {"n": int(profile.bossKills.get(id, 0))}
	var key := "boss.%s.count" % id
	var text := _t(key, n)
	if text != key:
		return text
	return _t("codex.defeated_one" if n.n == 1 else "codex.defeated", n)


## La storia di un boss nel codex, per chi ha già il suo testo (`boss.<id>.codex` in bosses_gd.json).
func _codex_story(id: String) -> String:
	var key := "boss.%s.codex" % id
	var text := _t(key)
	return "" if text == key else "\n" + text


## Voci di una categoria del codex: {icon, seen, name, color, detail}.
func codex_entries(cat: String) -> Array:
	var s: Dictionary = profile.seen
	var out := []
	match cat:
		"biomi":
			for i in GameData.BIOMES.size():
				var b: Dictionary = GameData.BIOMES[i]
				out.append({"icon": _biome_icon(i), "seen": s.biomes.has(b.id), "name": _t("biome." + b.id), "color": "#f1e6c0", "detail": _t("biome.%s.desc" % b.id)})
		"nemici":
			for e in GameData.ENEMY_LIST:
				if e.ai == "boss":
					continue
				var where := ", ".join(GameData.BIOMES.filter(func(b): return not b.get("final", false) and b.get("enemies", []).has(e.id)).map(func(b): return _t("biome." + b.id)))
				out.append({"icon": PixelArt.enemy_still(e.sprite), "seen": s.enemies.has(e.id), "name": _t(e.nameKey), "color": e.color, "detail": "%s · %s" % [_t("role." + e.ai), where]})
		"boss":
			for b in GameData.BOSSES.values():
				out.append({"icon": PixelArt.boss_still(b.id, b.enemy.sprite), "seen": s.bosses.has(b.id), "name": _t(b.nameKey), "color": b.enemy.color,
					"detail": "%s · %s · %s" % [_t("codex.mini" if b.get("mini", false) else "codex.boss"), _t("biome." + b.biome), _codex_count(b.id)] + _codex_story(b.id)})
		"reliquie":
			for r in GameData.ALL_RELICS:
				# Un oggetto segreto non lascia un posto vuoto: compare quando ce l'hai.
				if GameData.SECRET_RELICS.has(r) and not s.relics.has(r.id):
					continue
				var tags := [_t("rarity." + r.rarity)]
				for t in GameData.relic_timbri(r.id):
					tags.append(_t("timbro." + t))
				out.append({"icon": PixelArt.item_icon("relic", r.id), "seen": s.relics.has(r.id), "name": _t("relic.%s.name" % r.id), "color": GameData.RELIC_RARITY_COLOR[r.rarity], "aura": GameData.RELIC_RARITY_COLOR[r.rarity],
					"detail": "%s · %s" % [" · ".join(tags), _t("relic.%s.desc" % r.id)]})
		"timbri":
			# Le famiglie di oggetti e le loro Forme: si vedono appena incontri un oggetto del Timbro.
			for t in GameData.TIMBRO_IDS:
				var fam := GameData.relics_of_timbro(t)
				var met := fam.filter(func(r): return s.relics.has(r.id)).size()
				out.append({"icon": PixelArt.category_icon("forma", t), "seen": met > 0, "name": "%s · %s" % [_t("timbro." + t), _t("form.%s.name" % t)], "color": GameData.TIMBRO_COLOR[t],
					"detail": "%s · %s · %d/%d" % [_t("codex.form", {"name": _t("form.%s.name" % t)}), _t("form.%s.desc" % t), met, fam.size()]})
		_:
			for l in GameData.LORE:
				out.append({"icon": PixelArt.category_icon("partitura"), "seen": s.lore.has(l.id), "name": _t("lore.%s.title" % l.id), "color": "#9be7ff", "detail": _t("lore.%s.text" % l.id)})
			# I fogli delle stanze segrete: un gruppo a parte, sotto le storie.
			for f in GameData.FRAGMENTS:
				out.append({"icon": PixelArt.category_icon("partitura"), "seen": profile.pages.has(f.id), "name": _t("event.%s.title" % f.id), "color": "#f1e6c0",
					"detail": _t("event.%s.text" % f.id), "group": "pages"})
	return out


func open_codex(from: String) -> void:
	codex_from = from
	codex_cat = 0
	codex_index = 0
	mode = "codex"
	game.paused = true
	show_codex()


func _codex_cat(i: int) -> void:
	codex_cat = posmod(i, CODEX_CATS.size())
	codex_index = 0
	show_codex()


## Quanti segreti senza un posto vuoto da nessuna parte (sei oggetti e due personaggi) mancano ancora.
func secrets_left() -> int:
	return Hidden.split(profile.secrets).missing.size() + GameData.CHARACTERS.filter(func(c): return c.get("secret", false) and not char_unlocked(c.id)).size()


## Il contatore del Codex: solo dopo la prima vittoria, e senza dire quali sono.
func secrets_line() -> String:
	if profile.wins <= 0:
		return ""
	return _t("codex.secretsAll") if secrets_left() == 0 else _t("codex.secrets", {"n": secrets_left()})


## Codex: schede in alto, griglia d'icone (scorre), scheda della voce col focus sotto.
func show_codex() -> void:
	var s := MenuScreen.new()
	s.panel = Rect2(8, 4, 464, 262)
	s.title = _t("codex.title")
	s.hint = _keys("codex.hint")
	s.set_meta("hint", "codex.hint")
	s.show_desc = false
	var entries := codex_entries(CODEX_CATS[codex_cat])
	codex_index = clampi(codex_index, 0, entries.size() - 1)
	var count := "%d/%d" % [entries.filter(func(e): return e.seen).size(), entries.size()]
	for i in CODEX_CATS.size():
		var tab := MenuScreen.button({"id": "cat:%d" % i, "label": _t("codex.cat." + CODEX_CATS[i]), "selected": i == codex_cat,
			"color": GOLD if i == codex_cat else "#8c95bd"})
		tab.align = 1
		s.add(tab, Rect2(14 + i * 75, 26, 73, 13))
	var cells := []
	for i in entries.size():
		var e: Dictionary = entries[i]
		cells.append({"id": "e:%d" % i, "label": "", "icon": e.icon, "card": true, "locked": not e.seen, "color": e.color, "aura": e.get("aura")})
	var big: Array = CODEX_BIG.get(CODEX_CATS[codex_cat], [CODEX_COLS, Vector2(34, 34), 4])
	var pages_from := entries.find_custom(func(e): return e.get("group", "") == "pages")
	if pages_from > 0:
		s.sections([
			{"label": _t("codex.lore"), "color": "#9be7ff", "items": cells.slice(0, pages_from)},
			{"label": _t("codex.pages"), "color": "#f1e6c0", "items": cells.slice(pages_from)},
		], {"x": 36, "y": 44, "w": CODEX_COLS * 34, "h": 142, "cell": Vector2(34, 34)})
	else:
		s.grid(cells, {"x": 36 if big[0] == CODEX_COLS else 24, "y": 44, "cols": big[0], "cell": big[1], "rows": big[2]})
	s.drawer = func(c: Control) -> void:
		PixelArt.text_shadow(c, count, 460, 13, "#8c95bd", 1, 2)
		PixelArt.text_shadow(c, secrets_line(), 20, 13, GOLD if secrets_left() == 0 else "#8c95bd")
		var i := codex_index
		var f := screen.focused() if screen != null else null
		if f != null and f.id.begins_with("cat:"):
			return
		var e: Dictionary = entries[i]
		var y := 190
		if not e.seen:
			PixelArt.big_text(c, _t("codex.unknown"), 240, y, "#5a6080", 1, 1)
			PixelArt.big_text(c, _t("codex.unseen"), 240, y + 12, "#8c95bd", 1, 1)
			return
		PixelArt.big_text(c, e.name, 240, y, e.color, 1, 1)
		var lines := PixelArt.wrap(PixelArt.plain(e.detail), 430)
		for k in mini(lines.size(), 5):
			PixelArt.big_text(c, lines[k], 240, y + 12 + k * 10, "#f1e6c0", 1, 1)
	s.picked.connect(func(id: String) -> void:
		if id.begins_with("cat:"):
			_codex_cat(int(id.substr(4))))
	s.focus_moved.connect(func(id: String) -> void:
		if id.begins_with("e:"):
			codex_index = int(id.substr(2)))
	s.back_requested.connect(close_codex)
	s.key.connect(func(code: String) -> void:
		if code.begins_with("Digit") and int(code.substr(5)) in range(1, 7):
			_codex_cat(int(code.substr(5)) - 1)
		elif code == "KeyQ" or code == "Pad9":
			_codex_cat(codex_cat - 1)
		elif code == "KeyE" or code == "Tab" or code == "Pad10":
			_codex_cat(codex_cat + 1))
	_open(s, CODEX_CATS.size() + codex_index)


func close_codex() -> void:
	if codex_from == "hub":
		_back_to_hub()
	else:
		mode = "title"
		_back_to_main("codex")


# ─── Sagrato ───────────────────────────────────────────────────────────

## Si entra con le ultime scelte fatte (una sfida o un codice run non le cambiano).
func enter_hub() -> void:
	if GameData.WEAPON_IDS.has(profile.last.weapon):
		weapon_id = profile.last.weapon
	_last_choices()
	mode = "hub"
	liutaio_spoke = false
	_close_screen()
	game.start(World.new("SAGRATO", {"mode": "hub", "weapon": weapon_id, "character": setup_char, "arrangement": setup_arr, "unlocks": RunCode.pool_of(profile.unlocks),
		"here": profile.returns.keys()}))
	game.view.sagrato.set_progress(profile)


## Scelte confermate: il Sagrato riparte con quelle. Se ci si era già dentro, l'eroe resta dov'era.
func _rebuild_hub() -> void:
	var at: Variant = null
	if setup_from == "hub" and game.w != null and game.w.mode == "hub":
		at = Vector2(game.w.player.x, game.w.player.y)
	var spoke := liutaio_spoke
	enter_hub()
	if at != null:
		liutaio_spoke = spoke
		_place_hero(at)


## Salvato in run: subito nel profilo, qualunque cosa succeda dopo.
func _on_rescued(npc: String) -> void:
	profile = Profile.rescue(profile, npc)
	_save()


## Un personaggio trovato: subito nel profilo, qualunque cosa succeda dopo. Chi c'è già non si ritrova.
func _on_feat(id: String) -> void:
	if profile.unlocks.has("char_" + id):
		return
	profile = profile.duplicate(true)
	profile.unlocks.append("char_" + id)
	last_feats.append(id)
	_news.append([_t("feat.done", {"name": char_name(id)}), GOLD])
	_save()


## Un foglio letto: resta nel Codex, comunque finisca la run.
func _on_page(id: String) -> void:
	if profile.pages.has(id):
		return
	profile = Pages.read(profile, id)
	last_pages.append(id)
	_news.append([_t("page.found"), "#9be7ff"])
	_save()


## Una stanza nascosta trovata, o un oggetto segreto vinto da un boss: resta tuo comunque finisca la run.
func _on_hidden(id: String) -> void:
	if profile.secrets.has(id):
		return
	profile = profile.duplicate(true)
	profile.secrets.append(id)
	last_hidden.append(id)
	_save()


## Qualcuno arriva nel Sagrato davanti ai tuoi occhi: scritta e accordo, e da ora è di casa.
func _on_returned(id: String) -> void:
	profile = Profile.seen_back(profile, id)
	_save()
	game.fx._banner(_t("hub.back." + id), 2.6, _npc(id).color)
	var chord: Array = SagratoView.CHORDS[id]
	for i in chord.size():
		audio.tone(chord[i], SagratoView.CHORD_DUR, "triangle", 0.12, i * 0.14)


static func _return_tones() -> Array:
	var out := []
	for chord in SagratoView.CHORDS.values() + [MeetingView.SONG]:
		for f in chord:
			out.append([f, SagratoView.CHORD_DUR, "triangle"])
	return out


## Il Portale: la run comincia subito, con personaggio e Strumento con cui si gira per il Sagrato.
func _enter_portal() -> void:
	start_run("", weapon_id)
	play_descent("sagrato", GameData.BIOMES[0].id)


## La discesa fra due livelli copre tutto; sotto, la stanza nuova è già pronta e ferma.
func play_descent(from: String, to: String) -> void:
	mode = "descent"
	game.paused = true
	descent = DescentScene.make(from, to, game.view._hero_id().trim_prefix("char_"), game.w.voices.size())
	descent.finished.connect(_end_descent)
	ui_layer.add_child(descent)
	if to != "silenzio":
		audio.play("water", 0.8)


func _end_descent() -> void:
	if descent == null:
		return
	descent.queue_free()
	descent = null
	mode = "play"
	game.paused = false
	game.fx.fade = 1.0


func _back_to_hub() -> void:
	if game.w == null or game.w.mode != "hub":
		enter_hub()
		return
	mode = "hub"
	game.paused = false
	game.view.sagrato.talking = ""
	game.view.sagrato.set_progress(profile)
	_close_screen()


func _npc(id: String) -> Dictionary:
	for n in GameData.HUB.HUB_NPCS:
		if n.id == id:
			return n
	return {}


func start_talk(npc: String) -> void:
	var conv = Dialogue.pick_conversation(npc, profile)
	if npc == "liutaio":
		if liutaio_spoke or conv == null or not conv.get("once", false):
			open_setup("hub", null)
			return
		liutaio_spoke = true
	if conv == null:
		return
	talk_state = {"npc": npc, "conv": conv.id, "lines": int(conv.lines), "line": 1, "hint": conv.get("when", {}).get("hint", "") if conv.get("when") is Dictionary else ""}
	if conv.id == "archivista_foglio":
		talk_state.page = Pages.gift(profile)
	mode = "talk"
	game.paused = true
	game.view.sagrato.talking = npc
	show_talk_line()


## Una battuta di dialogo: ritratto, nome, testo; Invio, clic o Interagisci vanno avanti, Esc chiude.
func show_talk_line() -> void:
	if talk_state == null:
		return
	var n := _npc(talk_state.npc)
	var s := MenuScreen.new()
	s.panel = Rect2()
	s.show_desc = false
	var box := Rect2(36, 170, 408, 84)
	s.add(MenuScreen.button({"id": "next", "label": ""}), box).modulate = Color(1, 1, 1, 0)
	var page: String = talk_state.get("page", "")
	var text := _t("dlg.%s.%d" % [talk_state.conv, talk_state.line], {} if page == "" else {"title": _t("event.%s.title" % page), "text": _t("event.%s.text" % page)})
	var line := "%d/%d" % [talk_state.line, talk_state.lines]
	s.drawer = func(c: Control) -> void:
		c.draw_rect(box.grow(1), Color("#05060c"))
		c.draw_rect(box, Color(0.03, 0.04, 0.08, 0.94))
		c.draw_rect(box.grow(-0.5), PixelArt.col(n.color), false, 1.0)
		var tex: Texture2D = null
		if n.id == "eco":
			tex = SagratoView.eco_tex(game.view._hero_id().trim_prefix("char_"), 0, true)
		else:
			tex = SagratoView.portrait(n.id, int(_time * 5))
		var ts := tex.get_size() * 2
		c.draw_texture_rect(tex, Rect2(box.position.x + 32 - ts.x / 2, box.end.y - 8 - ts.y, ts.x, ts.y), false)
		PixelArt.big_text(c, GameData.t("npc." + n.id), box.position.x + 70, box.position.y + 6, n.color)
		var lines := PixelArt.wrap(text, int(box.size.x) - 80)
		for i in mini(lines.size(), 6):
			PixelArt.big_text(c, lines[i], box.position.x + 70, box.position.y + 20 + i * 10, "#f1e6c0")
		PixelArt.text_shadow(c, line, box.end.x - 6, box.end.y - 9, "#8c95bd", 1, 2)
	s.picked.connect(func(_id: String): next_talk_line())
	s.back_requested.connect(close_talk)
	s.key.connect(func(code: String) -> void:
		if code == "Pad3" or KeyMap.action_of(profile.settings.keys, code) == "interact":
			next_talk_line())
	_open(s)


func next_talk_line() -> void:
	if talk_state == null:
		return
	if talk_state.line < talk_state.lines:
		talk_state.line += 1
		show_talk_line()
		return
	_heard()
	var station = _npc(talk_state.npc).get("station")
	talk_state = null
	game.view.sagrato.talking = ""
	match station:
		"leggio":
			open_setup("hub", null)
		"biblioteca":
			open_codex("hub")
		"organo":
			organ_message = ""
			show_organ()
		_:
			_back_to_hub()


## Finita (o chiusa) una conversazione: detta, col foglio dell'Archivista nel Codex e l'indizio dell'Eco contato.
func _heard() -> void:
	profile = Dialogue.mark_heard(profile, talk_state.conv)
	if talk_state.get("page", "") != "":
		profile = Pages.read(profile, talk_state.page)
	if talk_state.get("hint", "") != "":
		profile = Pages.hinted(profile, talk_state.hint)
	_save()


func close_talk() -> void:
	if talk_state != null:
		_heard()
	talk_state = null
	_back_to_hub()


## Scorciatoia (Tab o Select): l'elenco delle stazioni; scelta una, l'eroe è già lì davanti.
func show_stations() -> void:
	if mode != "hub" or game.w.descending or game.view.sagrato.scene():
		return
	mode = "stations"
	game.paused = true
	var items := [{"id": "portal", "label": _t("stations.portal"), "desc": _t("stations.portal.desc")}]
	for id in ["liutaio", "custode", "archivista", "maestro", "campanara", "eco"]:
		if not game.w.is_here(id):
			continue
		items.append({"id": id, "label": _t("npc." + id), "desc": _t("stations.%s.desc" % id)})
	items.append({"id": "back", "label": _t("menu.back")})
	var s := MenuScreen.new()
	s.panel = Rect2(130, 52, 220, 162)
	s.title = _t("stations.title")
	s.title_color = "#9be7ff"
	s.hint = _keys("menu.hint")
	s.set_meta("hint", "menu.hint")
	s.list(items, {"y": 74})
	s.desc_y = 182
	s.desc_lines = 2
	s.key.connect(func(code: String) -> void:
		if code == "Tab" or code == "Pad4":
			get_viewport().set_input_as_handled() # se no lo stesso tasto riapre l'elenco
			_back_to_hub())
	_wire(s, go_to_station)
	_open(s)


func _place_hero(at: Vector2) -> void:
	var p := game.w.player
	p.x = at.x
	p.y = at.y
	p.px = p.x
	p.py = p.y
	p.vx = 0
	p.vy = 0


func go_to_station(id: String) -> void:
	if id != "back":
		var at: Dictionary = GameData.HUB.HUB_PORTAL if id == "portal" else _npc(id)
		_place_hero(Vector2(at.x, at.y + (6 if id == "portal" else 24)))
		_black.color.a = 1.0
		create_tween().tween_property(_black, "color:a", 0.0, 0.35)
	_back_to_hub()


func show_organ(select := 0) -> void:
	mode = "organ"
	game.paused = true
	var list := Unlocks.shop_list(profile)
	var items := list.map(func(u): return {"id": u.id, "label": "%s · %d" % [_t("unlock.%s.name" % u.id), u.cost], "desc": _t("unlock.%s.desc" % u.id), "disabled": profile.echi < u.cost})
	items.append({"id": "back", "label": _t("menu.back")})
	var s := MenuScreen.new()
	s.panel = Rect2(70, 10, 340, 250)
	s.title = _t("organ.title")
	s.title_color = "#c4a6ff"
	s.info = _t("organ.info", {"echi": profile.echi})
	s.hint = _keys("menu.hint")
	s.set_meta("hint", "menu.hint")
	s.message = _t("organ.empty") if list.is_empty() else organ_message
	s.list(items, {"y": 36, "rows": 11})
	s.desc_y = 204
	s.desc_lines = 3
	_wire(s, on_organ)
	_open(s, mini(select, items.size() - 1))


func on_organ(id: String) -> void:
	if id == "back":
		_back_to_hub()
		return
	var next = Unlocks.buy_unlock(profile, id)
	if next != null:
		profile = next
		_save()
		organ_message = _t("organ.bought", {"name": _t("unlock.%s.name" % id)})
	else:
		organ_message = _t("organ.poor")
	show_organ(screen.focused_index())


# ─── Run ───────────────────────────────────────────────────────────────

func challenge_desc(c: Dictionary) -> String:
	var cfg: Dictionary = c.cfg
	var rec = profile.challenges[c.kind].get(c.id)
	var setup := _t("chal.setup", {"char": char_name(cfg.character), "weapon": _weapon_name(cfg.weapon), "arr": arr_name(cfg.arrangement), "heat": Rules.heat_level(cfg.heat)})
	if c.kind == "daily":
		return "%s · %s" % [setup, _t("chal.daily.done", {"score": rec.score}) if rec != null else _t("chal.daily.new")]
	var m = cfg.get("mutator")
	var mut := "%s: %s · " % [_t("mutator.%s.name" % m), _t("mutator.%s.desc" % m)] if m != null else ""
	return "%s%s · %s" % [mut, setup, _t("chal.weekly.best", {"best": rec.best if rec != null else "—"})]


func true_final_ready() -> bool:
	return GameData.WEAPON_IDS.all(func(w): return profile.heatBest.has(w))


func _commit_choices() -> void:
	profile.last.character = setup_char
	profile.last.arrangement = setup_arr
	profile.last.weapon = weapon_id


## Avvia una run: da un codice (configurazione completa) o dalle scelte del Leggio con il seed dato.
func start_run(raw: String, weapon: String) -> void:
	var code = RunCode.decode(raw) if raw != "" else null
	if code != null:
		launch(code, RunCode.is_ranked(code, profile.unlocks, heat_open()))
		return
	weapon_id = weapon
	if not char_unlocked(setup_char):
		setup_char = "corifea"
	var arr = GameData.ARRANGEMENT_BY_ID.get(setup_arr)
	if arr == null or arr.weapon != weapon or not arr_unlocked(setup_arr):
		setup_arr = "%s_base" % weapon
	_commit_choices()
	_save()
	var seed_text := RegEx.create_from_string("[^A-Z0-9]").sub(raw.to_upper(), "", true).substr(0, 16)
	launch({"seed": seed_text if seed_text != "" else Rng.random_seed(), "character": setup_char, "weapon": weapon, "arrangement": setup_arr,
		"heat": profile.heat.duplicate() if heat_open() else {}, "pool": RunCode.pool_of(profile.unlocks)}, true)


## Una run salvata e lasciata a metà, quando se ne comincia un'altra, conta come abbandonata.
func settle_saved_run() -> void:
	var s = RunSave.read(run_path)
	if s == null:
		return
	RunSave.clear(run_path)
	var w := RunSave.resume(s)
	if w == null:
		return
	var r := w.run_result("abandon")
	r.ranked = s.ranked
	if s.challenge != null:
		r.challenge = {"kind": s.challenge.kind, "id": s.challenge.id}
	profile = Profile.apply_run(profile, r).profile
	_save()


func launch(cfg: Dictionary, ranked: bool, challenge: Variant = null, resume_save: Variant = null) -> void:
	if resume_save == null and _can_save():
		settle_saved_run()
	# Chi manca si incontra solo nelle run valide e fuori dalle sfide. Sta nella run salvata, non nel codice da condividere.
	if resume_save == null:
		cfg = cfg.duplicate()
		cfg.meet = Profile.missing(profile) if ranked and challenge == null else []
		cfg.secrets = Feats.missing(profile) if ranked and challenge == null else []
		cfg.pages = Pages.missing(profile) if ranked and challenge == null else []
		cfg.hidden = Hidden.split(profile.secrets) if ranked and challenge == null else {}
	run_cfg = cfg
	run_ranked = ranked
	run_challenge = challenge
	weapon_id = cfg.weapon
	var w: World = RunSave.resume(resume_save) if resume_save != null else null
	last_feats = []
	last_pages = []
	last_hidden = []
	_news = []
	if w != null:
		# Trovato dopo l'ultimo salvataggio della run: non serve più.
		w.secrets = w.secrets.filter(func(id): return Feats.missing(profile).has(id))
		w.pages = w.pages.filter(func(id): return not profile.pages.has(id))
		if not w.hidden_ids.is_empty():
			w.hidden_ids = Hidden.split(profile.secrets)
	if w == null:
		w = RunSave.world_for(cfg, ranked and challenge == null and true_final_ready())
	mode = "play"
	_close_screen()
	_clear_hints()
	game.start(w)
	# La prima stanza è già aperta quando il gioco parte: il suo `room_entered` non arriva, quindi si salva qui.
	_save_run_now()
	if resume_save != null:
		game.fx._banner(_t("continue.toast"), 1.6, GOLD)


func continue_run() -> void:
	var s = RunSave.read(run_path)
	if s == null:
		show_menu_screen()
		return
	if RunSave.resume(s) == null:
		RunSave.clear(run_path)
		menu_message = _t("menu.continue.fail")
		show_title()
		return
	launch(s.cfg, bool(s.ranked), s.challenge, s)


func _save_run_now() -> void:
	var w := game.w
	if w == null or w.mode != "run" or w.checkpoint == null or run_cfg == null or not _can_save():
		return
	RunSave.write(w, run_cfg, run_ranked, run_challenge, run_path)


func show_encore(select := 0) -> void:
	mode = "encore"
	game.paused = true
	var w := game.w
	var s := MenuScreen.new()
	s.panel = Rect2(90, 60, 300, 150)
	s.dim = 0.4
	s.title = _t("encore.title.loop" if w.loop > 0 else "encore.title", {"n": w.loop})
	s.info = _t("encore.info")
	s.hint = _keys("encore.hint")
	s.set_meta("hint", "encore.hint")
	s.list([
		{"id": "dacapo", "label": _t("encore.dacapo"), "desc": _t("encore.dacapo.desc", {"n": w.loop + 1}), "primary": true},
		{"id": "fine", "label": _t("encore.fine"), "desc": _t("encore.fine.desc")},
	], {"y": 100})
	s.desc_y = 140
	s.picked.connect(on_encore)
	s.key.connect(func(code: String):
		if code == "KeyD":
			on_encore("dacapo"))
	_open(s, select)


func on_encore(id: String) -> void:
	if id == "dacapo":
		game.w.start_loop()
		mode = "play"
		_close_screen()
		game.paused = false
		game.resume_after_encore()
		game.fx._banner(_t("encore.loop", {"n": game.w.loop}), 1.8, GOLD)
	else:
		end_run("victory")


func end_run(o: String) -> void:
	var w := game.w
	_clear_hints()
	if _can_save():
		RunSave.clear(run_path)
	# Nell'endless il Silenzio è già battuto: il riepilogo è quello di una vittoria.
	if w.loop > 0:
		o = "victory"
	outcome = o
	game.paused = true
	var r := w.run_result(o)
	r.ranked = run_ranked
	if run_challenge != null:
		r.challenge = {"kind": run_challenge.kind, "id": run_challenge.id}
	var res := Profile.apply_run(profile, r)
	last_heat_record = res.heatRecord > 0
	last_challenge = null
	if run_challenge != null and res.has("score"):
		last_challenge = {"kind": run_challenge.kind, "score": res.score, "official": res.get("official", false),
			"best": res.profile.challenges[run_challenge.kind][run_challenge.id], "code": Challenges.result_code(run_challenge.id, res.score, o)}
	var d := Unlocks.grant_debut(res.profile) if run_ranked else {"profile": res.profile, "unlocked": ""}
	var l := Dialogue.grant_lore(d.profile)
	profile = l.profile
	last_lore = l.found
	last_echi = res.echi
	last_unlock = d.unlocked
	_save()
	epilogue = []
	for id in res.endings:
		for i in EPILOGUE_LINES.get(id, 0):
			epilogue.append({"id": id, "line": i + 1})
	if epilogue.is_empty():
		show_summary()
	else:
		show_epilogue()


func show_epilogue() -> void:
	if epilogue.is_empty():
		show_summary()
		return
	mode = "epilogue"
	var cur: Dictionary = epilogue[0]
	var s := MenuScreen.new()
	s.panel = Rect2()
	s.dim = 0.88
	s.show_desc = false
	s.hint = _keys("epilogue.hint")
	s.set_meta("hint", "epilogue.hint")
	s.add(MenuScreen.button({"id": "next", "label": ""}), Rect2(0, 0, 480, 250)).modulate = Color(1, 1, 1, 0)
	s.drawer = func(c: Control) -> void:
		PixelArt.big_text(c, _t("epilogue.%s.title" % cur.id), 240, 64, GOLD, 2, 1)
		var lines := PixelArt.wrap(_t("epilogue.%s.%d" % [cur.id, cur.line]), 380)
		for i in lines.size():
			PixelArt.big_text(c, lines[i], 240, 112 + i * 12, "#f1e6c0", 1, 1)
	s.picked.connect(func(_id: String): next_epilogue())
	s.back_requested.connect(next_epilogue)
	_open(s)


func next_epilogue() -> void:
	epilogue.pop_front()
	show_epilogue()


func run_code() -> String:
	if last_challenge != null:
		return last_challenge.code
	return RunCode.encode(run_cfg) if run_cfg != null else game.w.seed_text


func _challenge_line() -> String:
	var c = last_challenge
	if c == null:
		return ""
	if c.kind == "weekly":
		return _t("summary.chal.weekly", {"score": c.score, "best": c.best.best})
	return _t("summary.chal.official", {"score": c.score}) if c.official else _t("summary.chal.practice", {"score": c.score, "official": c.best.score})


## Le righe dell'ultimo riepilogo: [testo, colore].
var summary_lines := []


func show_summary() -> void:
	mode = "summary"
	var w := game.w
	var lines := [[_stats(w), "#f1e6c0"], [_t("summary.echi", {"n": last_echi, "total": profile.echi}), "#c4a6ff"]]
	if w.heat_level > 0:
		lines.append([_t("summary.heat", {"n": w.chosen_heat_level}), "#ff8a3d"])
	if w.loop > 0:
		lines.append([_t("summary.loops", {"n": w.loop}), GOLD])
	if last_heat_record:
		lines.append([_t("summary.heatRecord", {"weapon": _weapon_name(weapon_id), "n": w.chosen_heat_level}), "#ff8a3d"])
	if last_unlock != "":
		lines.append([_t("summary.unlocked", {"name": _t("unlock.%s.name" % last_unlock)}), GOLD])
	# Una riga per genere, coi nomi in fila: una run fortunata non esce dal pannello.
	var found := func(key: String, ids: Array, color: String, name_of: Callable) -> void:
		if not ids.is_empty():
			lines.append([_t(key, {"name": ", ".join(ids.map(name_of))}), color])
	found.call("summary.unlocked", last_feats, GOLD, char_name)
	found.call("summary.page", last_pages, "#9be7ff", func(id): return _t("event.%s.title" % id))
	found.call("summary.hidden", last_hidden.filter(func(id): return not Trophies.GIFTS.has(id)), GOLD, func(id): return _t("hidden.%s" % id))
	found.call("summary.trophy", last_hidden.filter(func(id): return Trophies.GIFTS.has(id)), GOLD, func(id): return _t("relic.%s.name" % Trophies.GIFTS[id]))
	for id in last_lore:
		lines.append([_t("summary.lore", {"name": _t("lore.%s.title" % id)}), "#9be7ff"])
	if _challenge_line() != "":
		lines.append([_challenge_line(), GOLD])
	lines.append([_t("summary.result" if run_challenge != null else "summary.seed", {"seed": run_code()}), "#8c95bd"])
	if not run_ranked:
		lines.append([_t("code.unranked"), "#ff8a8a"])
	var title := _t({"dead": "summary.dead", "victory": "summary.victory"}.get(outcome, "summary.abandon"))
	var tcol: String = {"dead": "#ff6b6b", "victory": GOLD}.get(outcome, "#8c95bd")
	summary_lines = lines
	var s := MenuScreen.new()
	s.panel = Rect2(40, 20, 400, 230)
	s.dim = 0.5
	s.show_desc = false
	s.drawer = func(c: Control) -> void:
		PixelArt.big_text(c, title, 240, 32, tcol, 2, 1)
		var y := 62
		for l in lines:
			for line in PixelArt.wrap(l[0], 370):
				PixelArt.big_text(c, line, 240, y, l[1], 1, 1)
				y += 11
			y += 2
	var ids := [["replay", "summary.btn.replay"], ["new", "summary.btn.new"], ["copy", "summary.btn.copy"], ["hub", "summary.btn.hub"]]
	for i in ids.size():
		var b := MenuScreen.button({"id": ids[i][0], "label": _t(ids[i][1]), "primary": i == 0})
		b.align = 1
		s.add(b, Rect2(52 + i * 96, 226, 92, 16))
	s.picked.connect(summary_action)
	s.back_requested.connect(func(): summary_action("hub"))
	s.key.connect(func(code: String) -> void:
		var by_key := {"KeyR": "replay", "KeyN": "new", "KeyC": "copy", "KeyT": "hub"}
		if by_key.has(code):
			summary_action(by_key[code]))
	_open(s)


func summary_action(id: String) -> void:
	match id:
		"replay":
			if run_cfg != null:
				launch(run_cfg, run_ranked, run_challenge)
			else:
				start_run(game.w.seed_text, weapon_id)
		"new":
			start_run("", weapon_id)
		"hub":
			enter_hub()
		"copy":
			DisplayServer.clipboard_set(run_code())
			game.fx._banner(_t("summary.copied"), 1.2, GOLD)


# ─── Pausa ─────────────────────────────────────────────────────────────

func _on_pause_requested() -> void:
	if mode == "hub":
		show_title()
		return
	if mode != "play":
		return
	mode = "pause"
	pause_screen = "main"
	abandon_armed = false
	game.paused = true
	show_pause()


## Gli oggetti della run divisi per tipo: attivo (Partitura), passivi, oggetti del tuo Strumento, reliquie dei boss,
## fusioni, Dissonanze e Forme. La rarità la dice l'aura. Dentro un gruppo le più rare vengono prima.
## Ogni sezione: {id, label, color, entries: [{icon, name, color, aura, tags, desc, locked}]}.
func item_sections(w: World) -> Array:
	var groups := {"active": [], "passive": [], "weapon": [], "boss": [], "fusion": [], "dissonance": [], "form": []}
	if w.partitura != null:
		var part: Dictionary = GameData.PARTITURA_BY_ID[w.partitura]
		groups.active.append({"icon": PixelArt.item_icon("partitura", part.id), "name": _t("partitura.%s.name" % part.id), "color": part.color, "aura": part.color,
			"tags": _t("pause.partitura"), "desc": _t("partitura.%s.desc" % part.id), "locked": false})
	for rarity in ["legendary", "rare", "common", "unique", "fusion", "dissonance"]:
		for id in w.relics:
			if GameData.RELIC_BY_ID[id].rarity == rarity:
				groups[item_type(id)].append(_relic_entry(id))
	# Le Forme: quelle prese, e in ombra quelle dei Timbri iniziati, con quanti oggetti hai.
	var counts := Inventory.timbro_counts(w.relics)
	for has_form in [true, false]:
		for t in GameData.TIMBRO_IDS:
			var n := int(counts.get(t, 0))
			if w.forms.has(t) != has_form or (not has_form and n == 0):
				continue
			var tags: String = _t("timbro." + t) if has_form else _t("items.form.progress", {"timbro": _t("timbro." + t), "n": n, "max": GameData.FORM_SIZE})
			if not has_form and w.forms.size() >= GameData.FORM_MAX:
				tags = _t("items.form.full", {"timbro": _t("timbro." + t), "max": GameData.FORM_MAX})
			groups.form.append({"icon": PixelArt.category_icon("forma", t), "name": _t("form.%s.name" % t), "color": GameData.TIMBRO_COLOR[t], "aura": GameData.TIMBRO_COLOR[t],
				"tags": tags, "desc": _t("form.%s.desc" % t), "locked": not has_form})
	var out := []
	for g in groups:
		if not groups[g].is_empty():
			out.append({"id": g, "label": _t("items." + g), "color": "#f1e6c0", "entries": groups[g]})
	return out


## Tipo di una reliquia nel menu Oggetti.
static func item_type(id: String) -> String:
	var r: Dictionary = GameData.RELIC_BY_ID[id]
	match r.rarity:
		"unique":
			return "boss"
		"fusion", "dissonance":
			return r.rarity
	return "weapon" if r.has("weapon") else "passive"


func _relic_entry(id: String) -> Dictionary:
	var r: Dictionary = GameData.RELIC_BY_ID[id]
	var tags := [_t("rarity." + r.rarity)]
	for t in GameData.relic_timbri(id):
		tags.append(_t("timbro." + t))
	if r.has("weapon"):
		tags.append(_weapon_name(r.weapon))
	return {"icon": PixelArt.item_icon("relic", id), "name": _t("relic.%s.name" % id), "color": PixelArt.item_color("relic", id), "aura": PixelArt.item_color("relic", id),
		"tags": " · ".join(tags), "desc": _t("relic.%s.desc" % id), "locked": false}


## Pausa → Oggetti: le sezioni a sinistra (scorrono), la scheda dell'oggetto col focus a destra.
func _items_screen() -> MenuScreen:
	var w := game.w
	var s := MenuScreen.new()
	s.panel = Rect2(8, 6, 464, 258)
	s.dim = 0.55
	s.show_desc = false
	s.title = _t("pause.items")
	s.info = str(w.relics.size() + (1 if w.partitura != null else 0))
	s.hint = _keys("items.keys")
	s.set_meta("hint", "items.keys")
	var secs := item_sections(w)
	var all := []
	var view := []
	for sec in secs:
		var cells := []
		for e in sec.entries:
			cells.append({"id": "i:%d" % all.size(), "icon": e.icon, "aura": e.aura, "locked": e.locked})
			all.append(e)
		view.append({"label": sec.label, "color": sec.color, "items": cells})
	s.sections(view, {"x": 20, "y": 40, "w": 266, "h": 206, "cell": Vector2(33, 32)})
	s.drawer = func(c: Control) -> void:
		var r := Rect2(298, 40, 162, 206)
		c.draw_rect(r, Color(0.04, 0.05, 0.1, 0.9))
		c.draw_rect(r.grow(-0.5), Color("#3a4370"), false, 1.0)
		if all.is_empty():
			PixelArt.big_text(c, _t("pause.none"), 153, 130, "#8c95bd", 1, 1)
			return
		var f := s.focused()
		if f == null:
			return
		draw_item_card(c, r, all[int(f.id.substr(2))])
	s.back_requested.connect(func(): on_pause("back"))
	s.key.connect(func(code: String):
		if code == "KeyP":
			on_pause("back"))
	return s


## Scheda di un oggetto: icona con l'aura, nome, etichette e tutto l'effetto. Ritorna la y dove finisce il testo.
static func draw_item_card(c: CanvasItem, r: Rect2, e: Dictionary) -> float:
	var cx := r.get_center().x
	var icon: Texture2D = e.icon
	var at := Vector2(roundi(cx - icon.get_width()), r.position.y + 12)
	if not e.locked:
		PixelArt.draw_aura(c, icon, at, e.aura, Time.get_ticks_msec() * 0.06, 2)
	c.draw_texture_rect(icon, Rect2(at, icon.get_size() * 2), false, Color(0.45, 0.45, 0.55, 0.8) if e.locked else Color.WHITE)
	var y: float = at.y + 12 + icon.get_height() * 2
	for line in item_card_lines(e, int(r.size.x)):
		PixelArt.big_text(c, line[0], cx, y, line[1], 1, 1)
		y += line[2]
	return y


## Le righe della scheda: [testo, colore, passo alla riga dopo].
static func item_card_lines(e: Dictionary, w: int) -> Array:
	var out := []
	for line in PixelArt.wrap(e.name, w - 12):
		out.append([line, e.color, 11])
	for line in PixelArt.wrap(e.tags, w - 12):
		out.append([line, "#8c95bd", 10])
	out[-1][2] = 15
	for line in PixelArt.wrap(PixelArt.plain(e.desc), w - 16):
		out.append([line, "#f1e6c0", 10])
	return out


func show_pause(select := 0) -> void:
	if pause_screen == "items":
		_open(_items_screen(), select)
		return
	if pause_screen == "options" or pause_screen == "controls":
		var o := _options_screen() if pause_screen == "options" else _controls_screen()
		o.dim = 0.5
		_open(o, select)
		return
	var w := game.w
	var s := MenuScreen.new()
	s.panel = Rect2(130, 24, 220, 214)
	s.dim = 0.55
	s.title = _t("pause.title")
	s.info = "%s · %s" % [GameData.t("biome." + w.biome.id), _stats(w)]
	s.hint = _keys("pause.keys")
	s.set_meta("hint", "pause.keys")
	s.message = _t("pause.abandon.warn") if abandon_armed else pause_message
	s.message_color = "#ff8a8a" if abandon_armed else "#ffd166"
	pause_message = ""
	s.list([
		{"id": "resume", "label": _t("pause.resume"), "primary": true},
		{"id": "items", "label": _t("pause.items"), "desc": _t("pause.items.desc")},
		{"id": "options", "label": _t("menu.options")},
		{"id": "controls", "label": _t("menu.controls")},
		{"id": "report", "label": _t("report.title"), "desc": _t("report.desc")},
		{"id": "saveexit", "label": _t("pause.saveexit"), "desc": _t("pause.saveexit.desc")},
		{"id": "abandon", "label": _t("pause.abandon.confirm" if abandon_armed else "pause.abandon"), "desc": _t("pause.abandon.desc"), "color": "#ff8a8a"},
	], {"y": 62, "row": 14})
	s.desc_y = 168
	s.drawer = func(c: Control) -> void:
		# La mappa del bioma, a sinistra del pannello.
		if w.mode == "run":
			PixelArt.text_shadow(c, GameData.t("pause.map"), 66, 60, "#8c95bd", 1, 1)
			Hud.draw_map(c, w, Rect2(8, 68, 116, 150), -1)
	_wire(s, on_pause)
	s.key.connect(func(code: String):
		if code == "KeyP":
			on_pause("back"))
	_open(s, select)


func on_pause(id: String) -> void:
	var keep := screen.focused_index() if screen != null else 0
	if pause_screen == "main":
		match id:
			"resume", "back":
				_resume()
			"items", "options", "controls":
				pause_screen = id
				abandon_armed = false
				show_pause()
			"report":
				abandon_armed = false
				pause_message = copy_report()
				show_pause(keep)
			"saveexit":
				# La run è già salvata all'ingresso della stanza: si esce e basta.
				_clear_hints()
				menu_message = _t("pause.saveexit.done")
				show_title()
			"abandon":
				if abandon_armed:
					end_run("abandon")
				else:
					abandon_armed = true
					show_pause(keep)
		return
	if pause_screen == "controls" and on_controls(id):
		show_pause(keep)
		return
	if id == "back":
		var from := pause_screen
		pause_screen = "main"
		show_pause(PAUSE_IDS.find(from))
		return
	if pause_screen == "items":
		return
	adjust_option(id, 0)
	show_pause(keep)


## Copia negli appunti il testo di una segnalazione; torna l'avviso da mostrare.
func copy_report() -> String:
	var w: World = game.w if mode != "title" else null
	DisplayServer.clipboard_set(BugReport.text(profile, w, run_code() if w != null else ""))
	return _t("report.done")


func _resume() -> void:
	mode = "play"
	game.paused = false
	_close_screen()


# ─── Tutorial ──────────────────────────────────────────────────────────

func _hint_due(id: String, w: World, ev: Array) -> bool:
	var combat: bool = w.node.kind == "start" or w.node.kind == "combat"
	match id:
		"move":
			return w.tick >= 20
		"attack":
			return w.tick >= 200 and not w.enemies.is_empty()
		"campane", "metronomo":
			return w.weapon.id == id and w.tick >= 60 and not w.enemies.is_empty()
		"voice":
			return w.tick >= 420 and w.voices.any(func(v): return v.active)
		"dash":
			return ev.any(func(e): return e.type == "hurt") or (w.tick >= 900 and combat)
		"chord":
			return ev.any(func(e): return e.type == "chord") or (w.rooms_cleared >= 2 and w.chords == 0)
		"pickup":
			return w.pickups.any(func(p): return p.kind in ["relic", "score"])
		"doors":
			return w.cleared and w.doors.size() > 1 and w.pickups.all(func(p): return p.get("dropped", false)) and w.rooms_cleared >= 1
		"fiato":
			return w.partitura != null and w.player.fiato >= float(GameData.PARTITURA_BY_ID.get(w.partitura, {}).get("cost", 100))
		"shop":
			return w.node.kind == "shop"
		"event":
			return w.node.kind == "event"
		"boss":
			return (w.node.kind == "boss" or w.node.kind == "miniboss") and w.boss != null
	return false


## Suggerimenti brevi la prima volta che succede qualcosa (src/game/tutorial.ts): uno alla volta, per
## HINT_SECONDS, mai durante pannelli e menu; quelli già visti restano nel profilo.
func _update_hints() -> void:
	var ev := _pending_events
	_pending_events = []
	var w := game.w
	if mode != "play" or w == null or w.mode != "run" or not profile.settings.hints:
		return
	if w.phase == "room":
		for id in HINT_IDS:
			if not profile.tutorial.has(id) and not hint_queue.has(id) and _hint_due(id, w, ev):
				hint_queue.append(id)
	if hint_until > 0 and _time > hint_until:
		hint_until = 0
		game.hud.hint_text = ""
	if hint_until == 0 and not hint_queue.is_empty() and w.phase == "room":
		var id: String = hint_queue.pop_front()
		var key := "tut.%s.pad" % id if HINT_PAD.has(id) and _pad() else "tut." + id
		game.hud.hint_text = _t(key, key_params())
		hint_until = _time + HINT_SECONDS
		profile.tutorial.append(id)
		_save()


func _clear_hints() -> void:
	hint_queue = []
	hint_until = 0
	game.hud.hint_text = ""


# ─── Riga di comando: run diretta, schermate per le verifiche ──────────

func _quick_run_requested() -> bool:
	for k in ["seed", "bot", "room", "boss", "weapon", "biome"]:
		if args.has(k):
			return true
	return false


## Run diretta come prima di G4 (verifiche): seed, Strumento e bioma dalla riga di comando, niente salvataggi.
func _quick_run() -> void:
	var s: String = args.get("seed", Rng.random_seed())
	# Niente suggerimenti del tutorial sopra gli screenshot delle verifiche.
	profile.settings.hints = false
	var weapon: String = args.get("weapon", "diapason")
	_save_enabled = false
	run_cfg = null
	run_ranked = false
	# `segreto=solista|gemella|organista|muta|campanaro`: davanti all'impresa di quel personaggio (docs/plan/segreti.md);
	# `segreto=amanuense|prima_voce`: davanti all'Amanuense che canta, o alla Prima Voce quasi vinta.
	# `segreto=muro|giro|ascolta|ora`: davanti alla prova di quella stanza nascosta, già pulita.
	# `segreto=tromba|nastro`: davanti al boss che lo dà (Ottonaio in terza fase, Scampanio a Fanfara già battuta).
	var secret: String = args.get("segreto", "")
	if secret in ["solista", "campanaro"]:
		args.boss = ""
		args.biome = "3" if secret == "campanaro" else args.get("biome", "0")
	elif secret in ["gemella", "muta"]:
		args.room = "event"
		args.event = GameData._module("secrets_gd").FEAT_EVENTS[secret]
	elif secret == "tromba":
		args.merge({"biome": "1", "boss": "", "bossid": "ottonaio", "bosshp": "0.29", "bossatk": "fusione"}, true)
	elif secret == "amanuense":
		args.merge({"biome": "2", "boss": "", "bossid": "amanuense", "bosshp": "0.39", "bossatk": "canto"}, true)
	elif secret == "prima_voce":
		args.merge({"biome": "4", "boss": "", "bossid": "prima_voce", "bosshp": "0.1"}, true)
	elif secret == "nastro":
		args.merge({"biome": "3", "boss": "", "bossid": "scampanio"}, true)
	elif Hidden.GIFTS.has(secret):
		args.biome = str(Hidden.GIFTS.keys().find(secret))
	var w := World.new(s, {"weapon": weapon, "biome": int(args.get("biome", "0")), "character": args.get("char", "corifea"), "arrangement": args.get("arr", "%s_base" % weapon),
		"meet": Profile.missing(profile) if args.has("ritorni") else [],
		"secrets": [secret] if Feats.IDS.has(secret) else [],
		"hidden": {"missing": [secret], "found": []} if Hidden.gifts().has(secret) else {}})
	if secret == "nastro":
		w.bosses_killed = ["fanfara"]
	if secret == "organista":
		# Due canne in mano e la terza a terra.
		var pipes: Array = GameData.RELICS.filter(func(r): return GameData.relic_timbri(r.id).has("organo") and not w.relics.has(r.id)).slice(0, 3)
		w.add_relic(pipes[0].id)
		w.add_relic(pipes[1].id)
		w._add_pickup("relic", 0, pipes[2].id)
	mode = "play"
	game.bot = args.has("bot")
	game.keep_panels = args.has("room")
	if args.has("pick"):
		game.pick_option = int(args.pick)
	game.start(w)
	if Hidden.GIFTS.has(secret):
		w.debug_hidden()
	if args.has("boss"):
		var boss_node: Dictionary = w.debug_boss_room()
		# Verifica di un boss preciso e di una sua fase: `bossid=organaro bosshp=0.5` (vita in frazione).
		if args.has("bossid"):
			boss_node.boss = args.bossid
			boss_node.template = MapGen.boss_room(w.biome, args.bossid)
		w.enter_node(boss_node)
		if args.has("bosshp") and w.boss != null:
			w.boss.hp = w.boss.max_hp * float(args.bosshp)
		# `bossatk=tastiera`: il prossimo attacco del boss, per fotografare una mossa precisa.
		if args.has("bossatk") and w.boss != null:
			# Salta le trasformazioni: la fase giusta subito, poi l'attacco chiesto.
			var bs: BossState = w.boss.boss
			var bdef := bs.def()
			while bs.phase < bdef.phases.size() and w.boss.hp <= w.boss.max_hp * float(bdef.phases[bs.phase].at):
				BossSys._enter_phase(w, w.boss, bs, bdef, bs.phase)
			bs.transition = 0
			bs.chain = args.bossatk
			bs.next = 1
	# Verifica di una stanza precisa: `tpl=cripta` entra in una stanza di combattimento con quel template.
	if args.has("tpl"):
		var n := w.debug_room("combat")
		if not n.is_empty():
			n.template = args.tpl
			n.mirror = args.has("mirror")
			n.parts = []
			n.size = [1, 1]
			w.enter_node(n, n.doors[0])
	# `spawn=sordina,cappellano`: la prima ondata della stanza diventa questi nemici (verifica dell'arte).
	if args.has("spawn"):
		var wave := []
		for id in String(args.spawn).split(",", false):
			wave.append({"def": GameData.ENEMIES[id], "elite": null})
		w.room_waves = [wave]
		w.room_wave_idx = 0
		w.room_wave_timer = 0
	if args.has("room"):
		# Con la mappa esplorabile le stanze nascono quando apri una porta: se non c'è ancora una stanza evento,
		# la stanza di partenza diventa la stanza "?" (solo per gli screenshot).
		if args.room == "event" and not w.map.nodes.any(func(n): return n.kind == "event"):
			var n0: Dictionary = w.node
			n0.kind = "event"
			n0.template = "evento"
			n0.reward = "none"
			n0.event = args.get("event", GameData.EVENTS[0].id)
		# Una stanza di quel tipo che ancora non c'è nasce aprendo le porte (mappa esplorabile).
		if not w.map.nodes.any(func(n): return n.kind == args.room):
			w.debug_room(args.room)
		for n in w.map.nodes:
			if n.kind == args.room:
				# `event=organista_cieco`: quale evento mettere nella stanza "?" (solo per gli screenshot).
				if args.has("event") and n.kind == "event":
					n.event = args.event
				# `segreta=relic|notes|ambush|lore`: cosa c'è nella stanza segreta (solo per gli screenshot).
				if args.has("segreta") and n.kind == "secret":
					n.reward = args.segreta
				w.enter_node(n)
				if n.kind == "reliquary" or n.kind == "offering":
					w.player.x = w.pedestals[0].x
					w.player.y = w.pedestals[0].y + 14
				# `room=meet`: `at=x,y` mette l'eroe lì, `fatto` è già salva, `chiusi=0,3` libri già sbagliati.
				if w.meeting != null:
					var spot := String(args.get("at", "240,196")).split(",")
					w.player.x = float(spot[0])
					w.player.y = float(spot[1])
					for i in String(args.get("chiusi", "")).split(",", false):
						w.meeting.closed.append(int(i))
					if args.has("fatto"):
						Meeting._save(w)
				if w.altar != null:
					# Davanti all'altare: con `bot` l'evento si apre al primo tasto Interagisci.
					w.player.x = w.altar.x
					w.player.y = w.altar.y + 16
				break
	# `explore=4`: la mappa si esplora da sola per qualche scelta (minimappa piena per gli screenshot).
	# `passaggio`: boss già sconfitto e passaggio aperto (`passaggio=<tick>` per fermarsi durante l'apertura);
	# `discesa`: la discesa verso il bioma dopo.
	if args.has("passaggio") or args.has("discesa"):
		var pn: Dictionary = w.debug_boss_room()
		if args.has("bossid"):
			pn.boss = args.bossid
			pn.template = MapGen.boss_room(w.biome, args.bossid)
		w.enter_node(pn)
		var bs: Enemy = w.boss
		bs.dead = true
		w.on_boss_death(bs)
		if w.passage != null and String(args.get("passaggio", "")).is_valid_int():
			w.passage.t = int(args.passaggio)
		# `custode` (con `ritorni=` in cui manca): il passaggio è aperto, le si è davanti; `custode=parla` dice la sua battuta.
		if args.has("custode") and w.custode != null:
			w.passage.t = World.PASSAGE_OPEN
			w.player.x = w.custode.x
			w.player.y = w.custode.y + 18
			if args.custode == "parla":
				w.custode.said = w.tick
		# `scendi=<tick>`: l'eroe sta già entrando nel passaggio.
		if args.has("scendi"):
			w.passage.t = World.PASSAGE_OPEN
			w.biome_timer = World.DESCEND_TICKS - int(args.scendi)
		if args.has("discesa"):
			w.advance_biome()
	if args.has("explore"):
		w.debug_explore(int(args.explore))
	# `resti=5`: pulisce e attraversa davvero n stanze lasciando tutto a terra (oggetti rimasti sulla mappa).
	if args.has("resti"):
		for i in int(args.resti):
			w.debug_clear_room()
			for k in 90:
				if w.phase == "event" and w.event != null:
					for o in w.event.options.size():
						if w.phase == "event":
							w._make_event_choice(o)
				w.step(InputFrame.new())
			var fresh := w.doors.filter(func(d): return int(d.nodeId) < 0)
			if fresh.is_empty() or not w.cleared:
				break
			w._open_door(fresh[0])
		w.debug_clear_room()
	# `door`: l'ultima stanza aperta, pulita, con le porte da scegliere e le loro icone (screenshot).
	if args.has("door"):
		w.debug_frontier_room()
	# `offerte=elite,cursed,combat`: cosa c'è dietro le porte ancora da aprire della stanza di adesso.
	if args.has("offerte"):
		var kinds := String(args.offerte).split(",", false)
		for d in w.node.doors:
			if int(d.to) < 0 and not d.dead and not kinds.is_empty():
				d.offer = MapGen._make_offer(w.map, kinds[0], Rng.new(1), [])
				kinds.remove_at(0)
		w.doors = w._build_doors(w.node)
	# `serrature=2`: va davanti a una porta chiusa a chiave, con n chiavi in tasca e una a terra (con 0, ci spinge contro).
	if args.has("serrature"):
		w.debug_frontier_room()
		for i in 12:
			var fresh := w.doors.filter(func(d): return int(d.nodeId) < 0)
			if fresh.is_empty() or fresh.any(func(d): return d.locked):
				break
			w._open_door(fresh[0])
			w.debug_frontier_room()
		w.keys = int(args.serrature)
		w.reward_pos = {"x": w.cx + 40, "y": w.cy}
		w._add_pickup("key", 1)
		for d in w.doors:
			if d.locked:
				var inward := World.door_inward(d.side)
				var far := 1.0 if w.keys == 0 else 40.0
				w.player.x = d.x + inward.x * far
				w.player.y = d.y + inward.y * far
				break
	# `pausa`: apre la pausa, con la mappa del bioma (screenshot); `pausa=oggetti` apre la sezione Oggetti, e
	# `sel=12` mette il focus su un oggetto. `partitura=coda` dà un attivo.
	if args.has("partitura"):
		for id in String(args.partitura).split(",", false):
			w.set_partitura(id)
	if args.has("pausa"):
		_on_pause_requested.call_deferred()
		if String(args.pausa) == "oggetti":
			on_pause.call_deferred("items")
			if args.has("sel"):
				show_pause.call_deferred(int(args.sel))
	# Verifica dei costumi e delle Forme: `relics=corona,squillo,rogo,fiammata` veste l'eroe già all'inizio.
	if args.has("relics"):
		for id in String(args.relics).split(",", false):
			w.add_relic(id)
	# `grande=2x1` (o 1x2, 2x2): entra in una stanza grande del bioma in corso, già pulita e con le porte aperte;
	# `porta=s` sceglie una stanza con una porta su quel lato. `at=600,140` sposta l'eroe (e la camera) in un punto della stanza. Solo per gli screenshot.
	if args.has("grande"):
		var wh := String(args.grande).split("x")
		var want := [int(wh[0]), int(wh[1])]
		for i in 80:
			var m := MapGen.autoplay(MapGen.generate("%s%d" % [w.seed_text, i], w.biome))
			var found := {}
			for x in m.nodes:
				if x.size == want and x.kind == "combat":
					w.map = m
					w.enter_node(x, x.doors[0])
					# Le porte vere della stanza sono in w.doors (quelle della mappa includono i lati chiusi).
					if not args.has("porta") or w.doors.any(func(d): return d.side == args.porta):
						found = x
						break
			if not found.is_empty():
				w.debug_clear_room()
				w.enemies.clear()
				w.spawns.clear()
				w.cleared = true
				break
	# `serratura` (o `serratura=n|s|e|w`): una stanza pulita con una porta davvero a chiave su quel lato; `chiavi=1`
	# mette chiavi in tasca e `apri=<fotogramma>` spinge l'eroe contro quella porta (vedi _process).
	if args.has("chiavi"):
		w.keys = int(args.chiavi)
	if args.has("serratura"):
		_debug_lock_room(w)
	# `serrate`: tutte le porte della stanza a chiave (solo la vista, per gli screenshot).
	if args.has("serrate"):
		for d in w.doors:
			d.locked = true
	if args.has("at"):
		var xy := String(args.at).split(",")
		w.player.x = float(xy[0])
		w.player.y = float(xy[1])
	# `notes=100`: Note in tasca (per pagare le scelte degli eventi negli screenshot).
	if args.has("notes"):
		w.notes = int(args.notes)


## Cerca una mappa con una porta a chiave sul lato chiesto e ci porta l'eroe, a stanza pulita (screenshot).
func _debug_lock_room(w: World) -> void:
	for i in 120:
		w.map = MapGen.generate("%s%d" % [w.seed_text, i], w.biome)
		for k in 6:
			var f := MapGen.frontier(w.map)
			if f.is_empty():
				break
			for g in f:
				var n: Dictionary = w.map.nodes[g[0]]
				var d: Dictionary = n.doors[g[1]]
				var o := MapGen.door_options(w.map, n, g[1])
				if not o.is_empty() and o[0].get("locked", false) and (d.side == args.serratura or not args.serratura in ["n", "s", "e", "w"]):
					w.enter_node(n, n.doors[0])
					w.debug_clear_room()
					w.enemies.clear()
					w.spawns.clear()
					w.cleared = true
					return
			MapGen.open_door(w.map, f[0][0], f[0][1])


## Profilo dimostrativo per gli screenshot: qualche run, una vittoria, metà delle cose viste.
func _demo_profile() -> Dictionary:
	var p := Profile.new_profile(0)
	p.returns = Profile.all_returned()
	p.runs = 14
	p.wins = 2
	p.echi = 640
	p.unlocks = GameData.UNLOCKS.slice(0, 8).map(func(u): return u.id)
	p.heat = {"corazza": 2, "ferocia": 1, "cronometro": 2}
	p.heatBest = {"arco": 3}
	p.tutorial = Profile.TUTORIAL_ALL.duplicate()
	for i in GameData.ENEMY_LIST.size():
		if i % 2 == 0:
			p.seen.enemies.append(GameData.ENEMY_LIST[i].id)
	for r in GameData.ALL_RELICS.slice(0, 60):
		p.seen.relics.append(r.id)
	for b in GameData.BIOMES.slice(0, 3):
		p.seen.biomes.append(b.id)
	var bosses: Array = GameData.BOSSES.keys().slice(0, 3) + ["ottonaio", "trombettiere", "ventilabro", "timpanista", "fanfara", "bibliotecario", "rilegatore", "palinsesto", "amanuense", "indice", "silenzio", "prima_voce"]
	p.seen.bosses = bosses
	for b in bosses:
		p.bossKills[b] = 2
	p.seen.lore = GameData.LORE.slice(0, 4).map(func(l): return l.id)
	return p


func _open_for_shot(which: String) -> void:
	_save_enabled = false
	# `char=gemella`: con quale personaggio si gira per il Sagrato (anche se è ancora bloccato).
	if args.has("char"):
		profile.last.character = args.char
		if not char_unlocked(args.char):
			profile.unlocks.append("char_" + args.char)
	match which:
		"title":
			show_title()
		"options", "controls", "challenges", "save":
			show_title()
			menu_screen = which
			show_menu_screen()
		"setup", "seedrun":
			# `codice=` è il testo scritto nella run con seed, `sel=` la voce del Leggio col focus.
			if args.get("da") == "hub":
				enter_hub()
			open_setup(args.get("da", "menu"), args.get("codice", "K7QX2P") if which == "seedrun" else null)
			if args.has("sel"):
				screen.focus_id(args.sel)
		"heat":
			open_setup("menu", null)
			open_heat()
		"codex":
			open_codex("menu")
			codex_cat = int(args.get("cat", "0"))
			codex_index = int(args.get("voce", "0"))
			show_codex()
		"hub":
			enter_hub()
			if args.has("at"):
				go_to_station(args.at)
			# `scendi=<tick>`: l'eroe si sta già immergendo nella pozza del Portale (con più `frames`, la discesa).
			if args.has("scendi"):
				go_to_station("portal")
				_black.color.a = 0.0
				game.w.biome_timer = World.DESCEND_TICKS - int(args.scendi)
			if args.has("hx"):
				game.w.player.x = float(args.hx)
				game.w.player.y = float(args.get("hy", "330"))
			if args.has("coro"):
				profile.bossKills = {}
				for b in SagratoView.choir_order().slice(0, int(args.coro)):
					profile.bossKills[b] = 1
				game.view.sagrato.set_progress(profile)
		"stations":
			enter_hub()
			show_stations()
		"talk":
			enter_hub()
			start_talk(args.get("npc", "maestro"))
			# `conv=<id> riga=<n>`: una battuta precisa, anche se il profilo non l'ha meritata.
			for c in GameData.CONVERSATIONS:
				if c.id == args.get("conv", ""):
					talk_state = {"npc": c.npc, "conv": c.id, "lines": int(c.lines), "line": int(args.get("riga", "1"))}
					show_talk_line()
		"organ":
			enter_hub()
			show_organ()
		"pause", "encore", "summary", "epilogue":
			launch({"seed": "PAUSA", "character": "corifea", "weapon": "arco", "arrangement": "arco_base", "heat": {}, "pool": []}, true)
			game.bot = true
			await get_tree().create_timer(1.5).timeout
			match which:
				"pause":
					_on_pause_requested()
				"encore":
					show_encore()
				"summary":
					end_run("dead")
				"epilogue":
					outcome = "victory"
					game.paused = true
					epilogue = [{"id": "primo", "line": 1}]
					show_epilogue()
		_:
			show_splash()
