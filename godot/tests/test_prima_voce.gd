extends SimCase
## La Prima Voce (docs/plan/boss-redesign.md §25): i quattro Strumenti, le sue Voci due battute dopo, la tua strada, la nota accesa,
## la frase, i cambi di fase e la fine.

const ID := "prima_voce"


func _fight(phase := 1, voices := 0, weapon := "diapason", seed_text := "RAGAZZA") -> Array:
	var w := World.new(seed_text, {"mode": "sandbox", "biome": 4, "voices": voices, "weapon": weapon})
	w._apply_layout(Silenzio.ROOM, false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 240, 92)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	_put(w, 240, 190)
	for i in range(1, phase):
		e.hp = e.max_hp * (def.phases[i].at - 0.01)
		tick(w)
		while e.boss.transition > 0:
			tick(w)
	e.boss.next = 9999
	for i in 210:
		tick(w)
	e.boss.next = 9999
	return [w, e]


func tick(w: World, mx := 0.0, my := 0.0, safe := true) -> float:
	w.player.invuln = 999 if safe else 0
	w.player.hp = w.player.max_hp
	w.hitstop = 0
	w.events.clear()
	var inp := InputFrame.new()
	inp.move_x = mx
	inp.move_y = my
	w.step(inp)
	return w.player.max_hp - w.player.hp


func _put(w: World, x: float, y: float) -> void:
	w.player.x = x
	w.player.y = y
	w.player.vx = 0
	w.player.vy = 0


func _start(w: World, e: Enemy, id: String) -> void:
	e.boss.attack = ""
	e.boss.chain = id
	e.boss.next = 1
	e.boss.spent = 0
	tick(w)
	check_eq(e.boss.attack, id, "attacco in corso")


func _seen(w: World, type: String) -> Array:
	return w.events.filter(func(ev): return ev.type == type)


func _hit(w: World, k: Enemy, kind := "weapon", src := -1) -> void:
	Combat.hit_enemy(w, k, {"amount": 5.0, "src": src, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": kind, "depth": 0})


## Fa partire la nota e aspetta che sia accesa.
func _lit(w: World, e: Enemy) -> Enemy:
	_start(w, e, "nota")
	for i in 40:
		if not e.boss.lit.is_empty() and e.boss.lit.foe != null:
			break
		tick(w)
	check(not e.boss.lit.is_empty() and e.boss.lit.foe != null, "nota accesa")
	return e.boss.lit.foe


## Il primo Strumento è il tuo, poi gli altri tre, ognuno una volta; poi Riflesso e nota.
func test_comincia_dal_tuo_strumento() -> void:
	var parts: Array = GameData.BOSSES[ID].parts
	check_eq(Array(GameData.WEAPON_IDS).map(func(v): return String(v)), ["diapason", "arco", "campane", "metronomo"], "stesso ordine delle armi")
	for n in 4:
		var weapon: String = GameData.WEAPON_IDS[n]
		var r := _fight(1, 0, weapon)
		var e: Enemy = r[1]
		e.boss.next = 1
		e.boss.slot = 0
		var seen := []
		var last := ""
		for i in 2600:
			tick(r[0])
			if e.boss.attack != "" and e.boss.attack != last:
				seen.append(e.boss.attack)
			last = e.boss.attack
			if seen.size() >= 6:
				break
		check_eq(seen[0], parts[n], "comincia da %s" % weapon)
		check_eq(seen.slice(0, 4).size(), 4, "quattro")
		for q in parts:
			check(seen.slice(0, 4).has(q), "%s nel giro" % q)
		check_eq(seen.slice(4, 6), ["riflesso", "nota"], "chiusura del giro")


## Ogni segno resta a terra almeno 20 tick prima di ferire, e chi ne sta fuori non è mai colpito.
func test_i_segni_dicono_il_vero() -> void:
	for id in ["diapason", "arpa", "campane", "metronomo"]:
		var r := _fight()
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, id)
		var hits := 0
		var born := {}
		for i in 330:
			for c in e.boss.cues:
				var key: String = str(c.get("at")) + str(c.get("i")) + c.kind
				if c.n < 0 and not born.has(key):
					born[key] = -int(c.n)
			var at := Vector2(w.player.x, w.player.y)
			var marked: bool = e.boss.cues.any(func(c): return c.n >= -1 and PrimaVoce.covers(c, at, 3))
			var hurt := tick(w, 0, 0, false)
			if hurt > 0:
				hits += 1
				check(marked, "%s: colpisce solo dove è segnato" % id)
			w.player.invuln = 0
		check(hits >= 2, "%s: chi sta fermo è colpito (%d)" % [id, hits])
		check(born.values().min() >= 20, "%s: avviso abbastanza lungo (%s)" % [id, born.values().min()])


## Le sue Voci rifanno lo stesso colpo, nello stesso punto, 60 tick dopo per ognuna.
func test_le_sue_voci_ripetono() -> void:
	for phase in [2, 3]:
		for id in ["diapason", "arpa", "campane", "metronomo"]:
			var r := _fight(phase)
			var w: World = r[0]
			_start(w, r[1], id)
			var by := {}
			for i in 460:
				_put(w, 60 + (i * 7) % 340, 60 + (i * 5) % 160)
				if r[1].boss.attack == "":
					r[1].boss.next = 9999
				tick(w)
				for ev in _seen(w, "cueHit"):
					by.get_or_add(ev.who, []).append([w.tick, ev.x, ev.y])
			check_eq(by.size(), phase, "%s fase %d: quante cantano" % [id, phase])
			for k in range(1, phase):
				check_eq(by[k].size(), by[0].size(), "%s: stesso numero di colpi" % id)
				for i in by[0].size():
					check_eq(by[k][i], [by[0][i][0] + 60 * k, by[0][i][1], by[0][i][2]], "%s: stesso colpo, due battute dopo" % id)
	var q := _fight(1)
	_start(q[0], q[1], "arpa")
	for i in 40:
		tick(q[0])
	check(q[1].boss.cues.all(func(c): return c.who == 0), "nella prima fase è sola")


## Il tuo passo: sta esattamente dov'eri tu due battute fa, e chi continua a camminare non viene toccato.
func test_rifa_la_tua_strada() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_put(w, 220, 100)  # Lontano dai muri: lì lei si ferma qualche pixel prima.
	_start(w, e, "il_tuo_passo")
	var road := []
	var hurt := 0.0
	for i in 296:
		var a := i * 0.035
		hurt += tick(w, cos(a), sin(a) * 0.9, false)
		w.player.invuln = 0
		road.append(Vector2(w.player.x, w.player.y))
		if i > 125 and e.boss.follow > 0:
			var off: float = range(58, 64).map(func(q): return Vector2(e.x, e.y).distance_to(road[i - q])).min()
			check(off < 0.1, "sui tuoi passi (%d: %.1f)" % [i, off])
	check_eq(hurt, 0.0, "chi cammina non è toccato")
	# Chi si ferma sì.
	r = _fight(1)
	_start(r[0], r[1], "il_tuo_passo")
	hurt = 0
	for i in 200:
		hurt += tick(r[0], 0, 0, false)
	check(hurt > 0, "chi sta fermo viene raggiunto")


## La nota si prende solo accesa, e solo con lo Strumento, tuo o di una tua Voce.
func test_la_nota() -> void:
	for src in [-1, 0]:
		var r := _fight(1, 2)
		var w: World = r[0]
		var e: Enemy = r[1]
		var k := _lit(w, e)
		var hp := e.hp
		for kind in ["effect", "wave", "chord", "status", "dash"]:
			_hit(w, k, kind)
			check_eq(e.boss.answers, 0, "%s non risponde" % kind)
		check(not k.dead, "la nota resta")
		_hit(w, k, "weapon", src)
		check_eq(e.boss.answers, 1, "risposta di %d" % src)
		check(k.dead and e.boss.lit.is_empty(), "nota presa")
		check_eq(e.boss.spent, 90, "si ferma ad ascoltare")
		check_eq(e.hp, hp, "la nota non le toglie vita")
		check_eq(e.boss.attack, "", "ha smesso")
		check_eq(w.kills, 0, "non conta come uccisione")
	# Senza risposta si spegne dopo 60 tick e non succede niente.
	var r := _fight()
	var k := _lit(r[0], r[1])
	var lit := 0
	var hurt := 0.0
	while not k.dead and lit < 200:
		hurt += tick(r[0], 0, 0, false)
		lit += 1
	check_eq(lit, 60, "accesa due battute")
	check_eq(hurt, 0.0, "niente di male")
	check_eq(r[1].boss.answers, 0, "nessuna risposta")


## La nota si prende davvero con un colpo del Diapason, anche senza nessuna Voce.
func test_la_nota_col_diapason() -> void:
	var r := _fight()
	var w: World = r[0]
	var k := _lit(w, r[1])
	_put(w, k.x - 24, k.y)
	for i in 30:
		w.player.invuln = 999
		var inp := InputFrame.new()
		inp.aim_x = 1
		inp.aim_y = 0
		inp.attack_held = true
		inp.attack_pressed = i % 10 == 0
		w.step(inp)
	check_eq(r[1].boss.answers, 1, "risposta col Diapason")


## Chiamata: la nota è nel varco; se rispondi la frase si ferma, altrimenti tre strofe e poi una pausa.
func test_la_chiamata() -> void:
	for answer in [true, false]:
		var r := _fight(3)
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, "chiamata")
		var verses := 0
		var waves := 0
		for i in 700:
			tick(w)
			for ev in _seen(w, "verse"):
				verses += 1
				var W: Array = e.boss.cues.filter(func(c): return c.kind == "wave" and c.n < 0)
				check_eq(W.size(), 3, "tre onde")
				var d: Vector2 = e.boss.lit.at - W[0].at
				check(absf(wrapf(d.angle() - W[0].a, -PI, PI)) < PrimaVoce.WAVE_HOLE - 0.1, "la nota è nel varco")
				check(W.all(func(c): return c.a == W[0].a), "il varco non si sposta")
			waves += _seen(w, "cueHit").size()
			if answer and not e.boss.lit.is_empty() and e.boss.lit.foe != null:
				_hit(w, e.boss.lit.foe)
				check_eq(e.boss.spent, 150, "finestra lunga")
				check(e.boss.cues.is_empty(), "la frase si ferma: via le onde")
				break
			if e.boss.attack != "chiamata":
				break
		check_eq(verses, 1 if answer else 3, "strofe")
		if not answer:
			check_eq(waves, 9, "onde")
			check(e.boss.spent > 0, "poi una pausa")


## Nel varco le onde non toccano, fuori sì.
func test_il_varco() -> void:
	for inside in [true, false]:
		var r := _fight(3)
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, "chiamata")
		while e.boss.lit.is_empty():
			tick(w)
		var at: Vector2 = e.boss.lit.at
		if not inside:
			at = 2 * Vector2(e.x, e.y) - at
		var hurt := 0.0
		for i in 150:
			_put(w, at.x, at.y)
			hurt += tick(w, 0, 0, false)
			w.player.invuln = 0
		check_eq(hurt > 0, not inside, "nel varco" if inside else "fuori dal varco")


## Quattro parti: ogni Strumento una volta, due lei e due le sue Voci, uno ogni due battute.
func test_quattro_parti() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "quattro_parti")
	var kinds := {}
	for i in 600:
		tick(w)
		for ev in _seen(w, "cueWarn"):
			kinds.get_or_add(ev.kind, {})[ev.who] = true
		if e.boss.attack == "":
			break
	check_eq(kinds.size(), 4, "quattro Strumenti")
	var who := []
	for q in kinds:
		check_eq(kinds[q].size(), 1, "%s: canta uno solo" % q)
		who.append(kinds[q].keys()[0])
	who.sort()
	check_eq(who, [0, 0, 1, 2], "due lei, una per Voce")
	check_eq(e.boss.attack, "", "finisce")


## Nei cambi non resta niente che ferisce, e lei non si può colpire.
func test_i_cambi() -> void:
	for phase in [1, 2]:
		var r := _fight(phase)
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, "arpa")
		for i in 60:
			tick(w)
		check(not e.boss.cues.is_empty(), "segni a terra")
		e.hp = e.max_hp * (e.boss.def().phases[phase].at - 0.01)
		tick(w)
		check_eq(e.boss.phase, phase + 1, "fase")
		check(e.boss.cues.is_empty() and e.boss.lit.is_empty(), "pulito")
		var hp := e.hp
		var hurt := 0.0
		var t := 0
		while e.boss.transition > 0:
			hurt += tick(w, 0, 0, false)
			if e.boss.transition > 0:
				_hit(w, e)
			t += 1
		check_eq(hurt, 0.0, "niente ferisce")
		check_eq(e.hp, hp, "invulnerabile")
		check(absi(t - [150, 180][phase - 1]) <= 1, "durata %d" % t)


## Lo stordimento non la ferma.
func test_non_si_stordisce() -> void:
	var r := _fight()
	StatusSys.apply(r[0], r[1], "stun", 1, -1, 1)
	check(not StatusSys.is_stunned(r[1]), "non stordita")


## Dal Silenzio a lei: arriva, ti ridà un terzo della vita, e alla fine 300 tick senza morire né uscire. Il finale vero una volta sola.
func test_l_arrivo_e_la_fine() -> void:
	var w := World.new("ULTIMO", {"biome": 4, "trueFinal": true, "voices": 2})
	w.debug_go_boss()
	for n in w.map.nodes:
		if n.kind == "boss":
			w.enter_node(n)
	w.boss.boss.next = 9999
	tick(w)
	w.boss.hp = 1
	_hit(w, w.boss)
	w.player.hp = 10
	for i in 400:
		w.player.invuln = 999
		w.step(InputFrame.new())
		if w.boss.boss.id == ID:
			break
	check_eq(w.boss.boss.id, ID, "arriva lei")
	check_eq(w.player.hp, 10 + roundf(w.player.max_hp / 3.0), "un terzo della vita")
	check(not w.choir, "si cammina dappertutto")
	for i in 60:
		tick(w)
	w.boss.hp = 1
	_hit(w, w.boss)
	check(w.boss.dead, "ha finito")
	check(w.true_ending, "finale vero")
	var here: int = w.node.id
	var hurt := 0.0
	var t := 0
	while w.phase == "room" and t < 400:
		hurt += tick(w, sin(t * 0.1), 1, false)
		check_eq(w.node.id, here, "si resta qui")
		t += 1
	check(t >= 298 and t <= 302, "300 tick (%d)" % t)
	check_eq(hurt, 0.0, "niente ferisce")
	check_eq(w.phase, "victory", "epilogo")
	check_eq(w.bosses_killed.count(ID), 1, "contata una volta")


## Il bot la vince senza Voci e con cinque.
func test_il_bot() -> void:
	for voices in [0, 5]:
		var r := _fight(1, voices)
		var w: World = r[0]
		var e: Enemy = r[1]
		e.hp = e.max_hp * 0.05
		e.boss.next = 30
		var bot := Bot.new()
		for i in 6000:
			w.player.hp = w.player.max_hp
			w.step(bot.input(w))
			w.events.clear()
			if e.dead:
				break
		check(e.dead, "vinta con %d Voci" % voices)
