extends Node2D
## Scena di gioco: fa girare World a passo fisso (60 Hz, accumulatore come in main.ts, con il rallentatore di Fx),
## legge l'input, passa gli eventi a Fx e disegna vista e HUD a 480×270. Pausa con Esc, nuova run dalla schermata finale.
## Tasti di debug (solo build di debug): F4 libera la stanza, F8 va al boss.
## Riga di comando (dopo `--`): seed=XXXX, weapon=arco, boss (parte dal boss), bot (gioca da solo),
## room=shop|event|secret|elite (entra nella prima stanza di quel tipo), choice[=timbro] (apre subito la scelta di un dono), shot=<file.png> e frames=<n> (salva uno screenshot dopo n frame ed esce): servono alle verifiche.

const STEP := 1.0 / 60.0
const MAX_STEPS_PER_FRAME := 5

var w: World
var fx := Fx.new()
var view: WorldView
var hud: Hud
var sampler := InputSampler.new()
var _paused := false
var _acc := 0.0
var _args := {}
var _frames := 0
var _bot_t := 0


func _ready() -> void:
	view = WorldView.new()
	view.fx = fx
	add_child(view)
	hud = Hud.new()
	hud.fx = fx
	add_child(hud)
	hud.chosen.connect(_choose)
	hud.restart_requested.connect(_new_run)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_new_run(_args.get("seed", ""))
	if _args.has("boss"):
		w.debug_go_boss()
		w.enter_node(w.map.layers[w.map.layers.size() - 1][0])
	if _args.has("room"):
		for n in w.map.nodes:
			if n.kind == _args.room:
				w.enter_node(n)
				if w.altar != null:
					# Davanti all'altare: con `bot` l'evento si apre al primo tasto Interagisci.
					w.player.x = w.altar.x
					w.player.y = w.altar.y + 16
				break
	if _args.has("choice"):
		w.open_choice(_args.choice if _args.choice != "1" else "ottoni")


func _new_run(seed_text := "") -> void:
	var s := seed_text if seed_text != "" else Rng.random_seed()
	w = World.new(s, {"weapon": _args.get("weapon", "diapason")})
	view.w = w
	hud.w = w
	fx.clear_all()
	fx.hp_lag = w.player.hp
	_consume_events()
	_acc = 0
	print("Nuova run, seed %s" % s)


func _choose(i: int) -> void:
	sampler.choose = i


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and w.phase != "dead" and w.phase != "victory":
		_paused = not _paused
		hud.paused = _paused
	if OS.is_debug_build() and event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_F4:
				w.debug_clear_room()
			KEY_F8:
				w.debug_go_boss()


func _consume_events() -> void:
	fx.consume(w)
	w.events.clear()


func _process(delta: float) -> void:
	if w == null:
		return
	if not _paused:
		_acc += minf(delta, 0.1) * (T.slowmo_scale if fx.slowmo > 0 else 1.0)
		var steps := 0
		while _acc >= STEP and steps < MAX_STEPS_PER_FRAME:
			var mouse := view.get_local_mouse_position()
			_bot_t += 1
			w.step(_bot_input() if _args.has("bot") else sampler.sample(w, mouse))
			_consume_events()
			_acc -= STEP
			steps += 1
		if steps == MAX_STEPS_PER_FRAME:
			_acc = 0
		fx.update(delta, w)
	view.alpha = 1.0 if _paused else _acc / STEP
	view.interact_key = "Y" if sampler.using_pad else "E"
	hud.pad = sampler.using_pad
	_frames += 1
	if _args.has("shot") and _frames == int(_args.get("frames", "240")):
		var img := get_viewport().get_texture().get_image()
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		img.save_png(_args.shot)
		get_tree().quit()


## Bot per le verifiche: mira al nemico più vicino, gli gira attorno, attacca e scatta a ritmo.
func _bot_input() -> InputFrame:
	var inp := InputFrame.new()
	var p := w.player
	var best: Enemy = null
	var bd := INF
	for e in w.enemies:
		var d := MathX.hypot(e.x - p.x, e.y - p.y)
		if d < bd and not e.under:
			bd = d
			best = e
	if best != null:
		var dir := Vector2(best.x - p.x, best.y - p.y).normalized()
		inp.aim_x = dir.x
		inp.aim_y = dir.y
		var mv := dir.orthogonal() if bd < 34 else dir
		inp.move_x = mv.x
		inp.move_y = mv.y
	elif w.cleared:
		var target := Vector2(w.doors[0].x, SimConst.ARENA_Y0) if not w.doors.is_empty() else Vector2(p.x, p.y)
		for pk in w.pickups:
			target = Vector2(pk.x, pk.y)
		var mv := (target - Vector2(p.x, p.y)).normalized()
		inp.move_x = mv.x
		inp.move_y = mv.y
	inp.attack_pressed = _bot_t % 9 == 0
	inp.attack_held = true
	inp.dash_pressed = _bot_t % 80 == 0
	inp.special_pressed = _bot_t % 200 == 0
	inp.interact_pressed = _bot_t % 30 == 0
	inp.choose = 0 if (w.phase == "choice" or w.phase == "event") and not _args.has("choice") and not _args.has("room") else -1
	return inp
