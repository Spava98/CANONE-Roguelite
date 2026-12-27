extends SimCase
## Il Palinsesto (docs/plan/boss-redesign.md §16): segni innocui, attacco che riaffiora uguale, note da leggere, Voci
## sbiadite, due stesure, la canzone.

const ID := "palinsesto"


func _fight(phase := 1, voices := 0) -> Array:
	var w := World.new("PAGINA", {"mode": "sandbox", "biome": 2, "voices": voices})
	w._apply_layout("boss_palinsesto", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 240, 80)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	_put(w, 200, 190)
	for f in range(2, phase + 1):
		e.hp = e.max_hp * (0.64 if f == 2 else 0.29)
		tick(w)
		while e.boss.transition > 0:
			tick(w)
	for i in 80:
		e.boss.next = 60
		tick(w)
	return [w, e]


func tick(w: World) -> void:
	w.player.invuln = 999
	w.player.hp = w.player.max_hp
	w.step(InputFrame.new())


func _open_tick(w: World) -> float:
	w.player.invuln = 0
	w.player.hp = w.player.max_hp
	w.step(InputFrame.new())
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
	tick(w)
	check_eq(e.boss.attack, id, "attacco in corso")


func _run(w: World, e: Enemy) -> void:
	while e.boss.attack != "":
		tick(w)
	e.boss.spent = 0


func test_i_segni_non_feriscono() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	for id in ["pagina", "riga", "macchie"]:
		_start(w, e, id)
		_run(w, e)
		check(e.boss.strokes.size() >= 12, "%s resta scritto" % id)
		check(e.boss.strokes.all(func(s): return s.done), "tutti i tratti sono asciutti")
		for i in 40:
			e.boss.next = 60
			var s: Dictionary = e.boss.strokes[i % e.boss.strokes.size()]
			_put(w, clampf(s.x, 24, 456), clampf(s.y, 110, 246))
			check_eq(_open_tick(w), 0.0, "il segno di %s non ferisce" % id)


func test_la_pagina_ha_un_solo_varco() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "pagina")
	tick(w)
	var cols := {}
	for s in e.boss.strokes:
		if not cols.has(s.col):
			cols[s.col] = []
		cols[s.col].append(s)
	check_eq(cols.size(), 16, "sedici colonne")
	for c in cols:
		var list: Array = cols[c]
		check_eq(list.size(), 2, "sopra e sotto il varco")
		check(absf((list[1].y - list[1].hh) - (list[0].y + list[0].hh) - 56) < 0.01, "varco di 56")
	# Fuori dal varco si viene presi, dentro no.
	var s0: Dictionary = e.boss.strokes.filter(func(s): return s.col == 5)[0]
	for trial in 2:
		_start(w, e, "pagina")
		tick(w)
		s0 = e.boss.strokes.filter(func(s): return s.col == 5)[0]
		var lost := 0.0
		while e.boss.at < s0.at + s0.warn + 8:
			_put(w, s0.x, s0.gap if trial == 0 else (s0.gap + 44 if s0.gap < 150 else s0.gap - 44))
			lost += _open_tick(w)
		check_eq(lost > 0, trial == 1, "varco %d" % trial)


func test_la_correzione_torna_con_lo_stesso_varco() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "correzione")
	tick(w)
	for s in e.boss.strokes.filter(func(q): return q.lap == 1):
		check(e.boss.strokes.any(func(q): return q.lap == 0 and q.col == s.col and q.gap == s.gap and q.y == s.y), "stesso varco al ritorno")
	_run(w, e)
	_start(w, e, "raschiatura")
	check(e.boss.strokes.all(func(s): return s.lap == 0), "riaffiorando fa solo l'andata")


func test_riaffiora_solo_l_ultimo_e_solo_nella_fascia() -> void:
	for id in ["riga2", "macchie2", "correzione"]:
		var r := _fight(2)
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, "pagina")
		_run(w, e)
		_start(w, e, id)
		_run(w, e)
		var old: Array = e.boss.strokes.filter(func(s): return s.get("lap", 0) == 0).duplicate()
		_put(w, 200, 190)
		_start(w, e, "raschiatura")
		var band: Array = e.boss.band.duplicate()
		check_eq(band, [158.0, 222.0], "la fascia in cui sei")
		var seen := {}
		var out := 0.0
		while e.boss.attack != "":
			for h in w.hazards:
				if h.get("ink", false) and h.kind != "blade" and h.t < h.warn + h.act:
					check(old.has(h.src), "è un tratto dell'ultimo attacco")
					check_eq(h.clip, band, "solo nella fascia")
					seen[old.find(h.src)] = true
			# Appena fuori dalla fascia non arriva niente.
			_put(w, 130 + e.boss.at * 0.5, band[0] - 6)
			out += _open_tick(w)
		check_eq(out, 0.0, "fuori dalla fascia si è al sicuro (%s)" % id)
		check(seen.size() > 0, "%s riaffiora" % id)
		check(e.boss.strokes.is_empty(), "e poi svanisce")


func test_quattro_note_lo_fermano_tre_no() -> void:
	for n in [4, 3]:
		var r := _fight(2)
		var w: World = r[0]
		var e: Enemy = r[1]
		_start(w, e, "macchie2")
		_run(w, e)
		_put(w, 200, 190)
		_start(w, e, "raschiatura")
		while e.boss.reads.is_empty():
			tick(w)
		check_eq(e.boss.reads.size(), 4, "quattro note")
		for q in e.boss.reads:
			check(q.y > e.boss.band[0] and q.y < e.boss.band[1], "dentro la fascia")
			check_eq(Palinsesto.covered(e.boss.strokes, q.x, q.y), 0, "mai sotto una macchia")
		check(e.boss.reads.filter(func(q): return MathX.hypot(q.x - 200, q.y - 190) < 62).size() >= 2, "due vicine")
		var list: Array = e.boss.reads.duplicate()
		for i in n:
			_put(w, list[i].x, list[i].y)
			tick(w)
		if n == 4:
			check_eq(e.boss.attack, "", "si interrompe")
			check(e.boss.read and e.boss.spent >= 88, "letto: fermo 90 tick")
			check(w.hazards.all(func(h): return h.t >= h.warn + h.act), "niente più colpi")
			for i in 91:
				tick(w)
			check(not e.boss.read, "poi riprende")
		else:
			_put(w, 60, 190)
			while e.boss.attack != "":
				tick(w)
			check_eq(e.boss.spent, 0, "tre non bastano")


func test_la_lama_sbiadisce_solo_le_voci_nella_fascia() -> void:
	var r := _fight(2, 2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_put(w, 200, 190)
	_start(w, e, "raschiatura")
	# Fermo nella fascia: le Voci arrivano lì. Poi se ne tiene una fuori a mano.
	while e.boss.at < 48:
		_put(w, 200, 190)
		tick(w)
	w.voices[0].x = 200.0
	w.voices[0].y = 190.0
	var A: Dictionary = GameData.BOSSES[ID].attacks.raschiatura
	for i in 56:
		w.voices[1].active = true
		w.voices[1].y = 120.0
		w.voices[0].active = true
		w.voices[0].x = 200.0
		w.voices[0].y = 190.0
		Palinsesto._fade_voices(w, e.boss, A, i / 56.0)
	check(w.voices[0].faded > w.tick + 100, "quella nella fascia sbiadisce")
	check_eq(w.voices[1].faded, 0, "l'altra no")
	var until: int = w.voices[0].faded
	Palinsesto._fade_voices(w, e.boss, A, 0.4)
	check_eq(w.voices[0].faded, until, "il tempo non si allunga")
	tick(w)
	check(w.voices[0].muted, "tace")
	while w.tick < until + 1:
		tick(w)
	check(not w.voices[0].muted, "e poi torna")
	w.voices[0].faded = w.tick + 500
	BossSys._enter_phase(w, e, e.boss, e.boss.def(), 2)
	check_eq(w.voices[0].faded, 0, "torna al cambio di fase")
	w.voices[0].faded = w.tick + 500
	Palinsesto.fall(w, e.boss)
	check_eq(w.voices[0].faded, 0, "torna alla morte")


func test_due_stesure_mai_pagina_e_riga_insieme() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	var seen := []
	for i in 4:
		_start(w, e, "stesure")
		var ink := {}
		var gold := {}
		for s in e.boss.strokes:
			(gold if s.get("gold", false) else ink)[s.kind] = true
		check_eq(gold.keys(), ["blot"], "d'oro le macchie")
		check_eq(ink.size(), 1, "d'inchiostro un attacco solo")
		check(e.boss.strokes.filter(func(s): return s.get("gold", false)).all(func(s): return s.at >= 60), "sfasate di 60 tick")
		seen.append(ink.keys()[0])
		_run(w, e)
	check(seen == ["word", "leaf", "word", "leaf"], "si alternano: %s" % str(seen))


func test_la_canzone_segue_la_melodia() -> void:
	var r := _fight(3)
	var w: World = r[0]
	var e: Enemy = r[1]
	for v in 5:
		_start(w, e, "canzone")
		var top := 0
		var hurt := 0.0
		while e.boss.attack != "":
			# Sta sempre nel varco della fila più bassa che non l'ha ancora passato.
			var next = null
			for q in e.boss.song:
				if next == null and q.y < 206 and (not q.prs.is_empty() or e.boss.at <= q.at):
					next = q
			if next != null:
				_put(w, move_toward(w.player.x, next.x, 98.0 / 60), 200)
			hurt += _open_tick(w)
			top = maxi(top, w.projectiles.filter(func(p): return not p.friendly and not p.dead).size())
		if v > 0:
			check_eq(hurt, 0.0, "chi segue la melodia a passo normale non viene preso (verso %d)" % v)
		check(top <= 75, "al massimo 75 note (%d)" % top)
		var ink: Array = e.boss.inked.filter(func(q): return q.verse == v % 4)
		check_eq(ink.map(func(q): return int(q.n)), Palinsesto.SONG[v % 4], "il verso resta scritto")
		check_eq(e.boss.spent, 90, "e poi ascolta")
		e.boss.spent = 0
	check_eq(e.boss.inked.size(), 32, "quattro versi, mai doppi")


func test_il_foglio_non_si_attraversa() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	for q in [[240, 96], [200, 60], [280, 40], [240, 30]]:
		e.boss.next = 60
		_put(w, q[0], q[1])
		tick(w)
		check(not Palinsesto.inside(w.player.x, w.player.y, 4.9), "spinto fuori da %s" % str(q))


func test_dopo_la_morte_niente_ferisce() -> void:
	var r := _fight(3, 2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "stesure")
	for i in 60:
		tick(w)
	e.hp = 1
	Combat.hit_enemy(w, e, {"amount": 99.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
	check(e.dead, "morto")
	for i in 120:
		_put(w, 40 + i * 3, 180)
		check_eq(_open_tick(w), 0.0, "la stanza è quieta")


func test_partita_intera_ripetibile() -> void:
	var out := []
	for k in 2:
		var r := _fight(2, 2)
		var w: World = r[0]
		var bot := Bot.new()
		var sum := ""
		for i in 1500:
			w.player.hp = w.player.max_hp
			w.step(bot.input(w))
			if i % 100 == 0:
				sum += "%.3f,%.3f,%d;" % [w.player.x, w.player.y, w.hazards.size()]
		out.append(sum)
	check_eq(out[0], out[1], "stesso seme, stessa partita")
