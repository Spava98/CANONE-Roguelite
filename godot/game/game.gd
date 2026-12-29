class_name Game
extends Node2D
## Fa girare un World (run o Sagrato) a passo fisso (60 Hz, accumulatore come in main.ts, con il rallentatore
## di Fx e la velocità delle Opzioni), legge l'input, passa gli eventi a Fx e disegna vista e HUD a 480×270.
## Non decide i menu: avvisa l'App (game/app.gd) con i segnali. Tasti di debug (build di debug): F4 libera
## la stanza, F8 va al boss.

signal ended(outcome: String)
## Dopo il Silenzio: concludere o ricominciare da capo.
signal encore
signal room_entered
## Si è appena arrivati nel bioma `to` scendendo da `from`: l'App mostra la discesa.
signal descended(from: String, to: String)
signal talk(npc: String)
signal portal
## In questa run hai salvato qualcuno: va scritto subito nel profilo.
signal rescued(npc: String)
## Riuscita un'impresa: sblocca il personaggio `id`.
signal feat(id: String)
## Letto un foglio che il profilo non aveva.
signal page(id: String)
## Una stanza nascosta aperta per la prima volta.
signal hidden_found(id: String)
## Tab o Select nel Sagrato: l'elenco delle stazioni.
signal stations
signal pause_requested
## Tutti gli eventi del tick, prima che Fx li consumi (toast, tutorial).
signal sim_events(events: Array)

const STEP := 1.0 / 60.0
const MAX_STEPS_PER_FRAME := 5

var w: World
var fx := Fx.new()
var view: WorldView
var hud: Hud
var sampler := InputSampler.new()
var paused := false:
	set(v):
		# Il tasto che chiude un menu (A del pad) non deve valere anche come mossa in gioco.
		if paused and not v:
			sampler.hold_until_release()
		paused = v
## Velocità del gioco (Opzioni: accessibilità).
var speed := 1.0
## Il bot gioca al posto tuo (verifiche e screenshot).
var bot := false
## Con il bot, i pannelli di scelta restano aperti (screenshot).
var keep_panels := false
var pick_option := -1   # screenshot: con keep_panels, quale scelta dell'evento fa il bot (`pick=<n>`, -1 nessuna)
var _acc := 0.0
var _bot: Bot = null
var _done := false


func _ready() -> void:
	view = WorldView.new()
	view.fx = fx
	add_child(view)
	hud = Hud.new()
	hud.fx = fx
	hud.end_panels = false
	add_child(hud)
	hud.chosen.connect(func(i: int): sampler.choose = i)


func start(world: World) -> void:
	w = world
	view.reset_world()
	sampler.hold_until_release()
	view.w = w
	hud.w = w
	_bot = null
	_done = false
	paused = false
	fx.clear_all()
	fx.hp_lag = w.player.hp
	fx.consume(w)
	w.events.clear()
	_acc = 0


func stop() -> void:
	w = null
	view.w = null
	hud.w = null


func _unhandled_input(event: InputEvent) -> void:
	if w == null or paused:
		return
	if event.is_action_pressed(&"pause"):
		if w.mode == "hub" or (w.phase != "dead" and w.phase != "victory" and w.phase != "event"):
			get_viewport().set_input_as_handled()
			pause_requested.emit()
			# Nel Sagrato si torna al menu: `w` ora può essere null.
			return
	if w.mode == "hub" and ((event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_TAB)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK)):
		get_viewport().set_input_as_handled()
		stations.emit()
		return
	if OS.is_debug_build() and event is InputEventKey and event.pressed and w.mode == "run":
		match event.physical_keycode:
			KEY_F4:
				w.debug_clear_room()
			KEY_F8:
				w.debug_go_boss()


func _process(delta: float) -> void:
	if w == null:
		return
	if not paused:
		if not bot:
			sampler.poll()
		_acc += minf(delta, 0.1) * (T.slowmo_scale if fx.slowmo > 0 else 1.0) * (speed if w.mode == "run" else 1.0)
		var steps := 0
		while _acc >= STEP and steps < MAX_STEPS_PER_FRAME and w != null and not paused:
			var mouse := view.get_local_mouse_position() + view.cam
			# Passaggio a un nuovo bioma: l'acqua che scende (main.ts).
			if w.phase == "room" and w.biome_timer == 1 and fx.audio != null:
				fx.audio.play("water", 0.8)
			if view.sagrato.scene():
				w.step(sampler.still())
			else:
				w.step(_bot_input() if bot else sampler.sample(w, mouse))
			_handle_events()
			_acc -= STEP
			steps += 1
		if steps == MAX_STEPS_PER_FRAME:
			_acc = 0
		if w == null:
			return
		fx.update(delta, w)
		if not _done and w.mode == "run":
			if w.phase == "dead" and w.over_ticks > 40:
				_done = true
				ended.emit("dead")
			elif w.phase == "victory" and w.over_ticks > 90:
				_done = true
				encore.emit()
	view.alpha = 1.0 if paused else _acc / STEP
	view.interact_key = hud.interact_key
	view.sagrato.paused = paused
	hud.cam = view.cam
	hud.bars = view.sagrato.bars()
	hud.scene = view.sagrato.scene()
	hud.pad = sampler.using_pad
	hud.paused = false


## Un giro "Da capo" riparte: la run torna a girare.
func resume_after_encore() -> void:
	_done = false
	_acc = 0


func _handle_events() -> void:
	var evs := w.events.duplicate()
	sim_events.emit(evs)
	for ev in evs:
		match ev.type:
			"roomEnter", "passage", "met": # col passaggio aperto il boss è battuto, e chi hai incontrato è salvo: si salva anche lì
				room_entered.emit()
			"biome":
				if ev.has("from"):
					descended.emit(ev.from, ev.biome)
			"talk":
				if w.mode == "hub":
					talk.emit(ev.npc)
			"rescued":
				rescued.emit(ev.npc)
			"feat":
				feat.emit(ev.id)
			"page":
				page.emit(ev.id)
			"hiddenFound":
				hidden_found.emit(ev.id)
			"hubPortal":
				if w.mode == "hub":
					portal.emit()
	if w == null:
		return
	fx.consume(w)
	w.events.clear()


## Bot per le verifiche: lo stesso di test_runs e tools/sim.gd (sim/bot.gd).
func _bot_input() -> InputFrame:
	if _bot == null:
		_bot = Bot.new()
	var inp := _bot.input(w)
	if keep_panels:
		inp.choose = pick_option if w.phase == "event" else -1
		# Dopo la scelta resta nella stanza a guardare la reazione della scena (se non c'è da combattere).
		if pick_option >= 0 and w.phase == "room" and w.altar != null and w.altar.used and w.cleared:
			return InputFrame.new()
	return inp
