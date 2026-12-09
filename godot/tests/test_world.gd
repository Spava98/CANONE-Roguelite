extends TestCase
## La simulazione completa gira: una run si crea, avanza e si salva/riprende.


func _bot_input(w: World, t: int) -> InputFrame:
	var inp := InputFrame.new()
	var p := w.player
	# Bot semplice: punta il nemico più vicino, gira in cerchio, attacca e scatta a ritmo.
	var best = null
	var bd := INF
	for e in w.enemies:
		var d := MathX.hypot(e.x - p.x, e.y - p.y)
		if d < bd:
			bd = d
			best = e
	if best != null:
		var dx: float = best.x - p.x
		var dy: float = best.y - p.y
		var m := maxf(0.001, MathX.hypot(dx, dy))
		inp.aim_x = dx / m
		inp.aim_y = dy / m
		inp.move_x = -inp.aim_y if bd < 40 else inp.aim_x
		inp.move_y = inp.aim_x if bd < 40 else inp.aim_y
	elif w.cleared:
		inp.move_y = -1
	inp.attack_pressed = t % 9 == 0
	inp.attack_held = true
	inp.dash_pressed = t % 70 == 0
	inp.special_pressed = t % 200 == 0
	inp.interact_pressed = t % 30 == 0
	inp.choose = 0 if w.phase == "choice" or w.phase == "event" else -1
	return inp


func test_run_steps() -> void:
	for weapon in GameData.WEAPON_IDS:
		var w := World.new("CANONE", {"weapon": weapon})
		check(w.enemies.is_empty(), "%s: stanza iniziale vuota prima delle ondate" % weapon)
		for t in 3000:
			w.step(_bot_input(w, t))
			w.events.clear()
			if w.over:
				break
		check(w.tick > 0, "%s: la simulazione avanza" % weapon)
		print("    %s: tick %d, stanze %d, uccisioni %d, vita %.0f, fase %s" % [weapon, w.tick, w.rooms_cleared, w.kills, w.player.hp, w.phase])


func test_deterministic() -> void:
	var a := World.new("DET1")
	var b := World.new("DET1")
	for t in 1500:
		a.step(_bot_input(a, t))
		b.step(_bot_input(b, t))
	check_eq(a.state_hash(), b.state_hash(), "stesso seed, stessi input, stesso stato")


func test_boss_room() -> void:
	var w := World.new("BOSS1")
	w.debug_go_boss()
	w.enter_node(w.map.layers[w.map.layers.size() - 1][0])
	check(w.boss != null, "il boss compare")
	for t in 2400:
		w.step(_bot_input(w, t))
		w.events.clear()
		if w.over or w.boss == null or w.boss.dead:
			break
	check(w.tick > 0, "il boss combatte")
	print("    boss: tick %d, vita boss %.0f, fase %d" % [w.tick, w.boss.hp if w.boss else 0.0, w.boss.boss.phase if w.boss else 0])


func test_checkpoint_roundtrip() -> void:
	var w := World.new("SAVE1")
	for t in 900:
		w.step(_bot_input(w, t))
	var cp: Dictionary = JSON.parse_string(JSON.stringify(w.checkpoint))
	var r := World.new("SAVE1")
	check(r.restore(cp), "il salvataggio si riprende")
	check_eq(r.node.id, w.node.id, "stessa stanza")
