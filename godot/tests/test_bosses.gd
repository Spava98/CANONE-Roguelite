extends SimCase
## Porting di tests/boss.test.ts e del «finale vero» di tests/endgame.test.ts (G3):
## ogni boss usa tutti i suoi attacchi in ogni fase, passaggio di bioma, mini-boss, Silenzio e Prima Voce.
## Le parti di profilo (applyRun, epiloghi) arrivano con il meta in G4.


func _boss_world(id: String, biome := 4, seed_text := "BOSS", x := 240.0, y := 92.0) -> Array:
	var w := World.new(seed_text, {"mode": "sandbox", "biome": biome})
	var e := EnemySys.create(w, GameData.BOSSES[id].enemy, x, y)
	e.boss = BossState.new(id)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	return [w, e]


func _strike(w: World, e: Enemy, amount: float) -> void:
	Combat.hit_enemy(w, e, hit({"amount": amount, "kind": "effect", "depth": 9}))


func test_organaro_prima_fase() -> void:
	var r := _boss_world("organaro")
	var w: World = r[0]
	var e: Enemy = r[1]
	var seen := {}
	for i in 6000:
		w.player.invuln = 999
		w.step(InputFrame.new())
		if e.boss.attack != "":
			seen[e.boss.attack] = true
	for a in GameData.BOSSES.organaro.phases[0].attacks:
		check(seen.has(a), "attacco %s" % a)


func test_organaro_seconda_fase_e_vittoria() -> void:
	var r := _boss_world("organaro")
	var w: World = r[0]
	var e: Enemy = r[1]
	_strike(w, e, e.max_hp * 0.51)
	w.player.invuln = 999
	w.step(InputFrame.new())
	check_eq(e.boss.phase, 2, "fase")
	check(w.flooded, "stanza allagata")
	check(w.wave_every > 0, "onde periodiche")
	var seen := {}
	for i in 5000:
		w.player.invuln = 999
		w.step(InputFrame.new())
		if e.boss.attack != "":
			seen[e.boss.attack] = true
	check(seen.has("fuga") and seen.has("tastiera"), "attacchi della seconda fase")
	_strike(w, e, e.max_hp)
	idle(w, 200, NO_INVULN)
	check_eq(w.phase, "victory", "esito nell'area finale")


## Organaro rifatto (docs/plan/boss-redesign.md): ciclo, finestra di sfinimento, transizioni invulnerabili, terza fase.
func test_organaro_ciclo_e_sfinimento() -> void:
	var r := _boss_world("organaro")
	var w: World = r[0]
	var e: Enemy = r[1]
	var order := []
	var spent := 0
	var min_x := INF
	var max_x := -INF
	for i in 2400:
		w.player.invuln = 999
		w.step(InputFrame.new())
		if i > 120:
			min_x = minf(min_x, e.x)
			max_x = maxf(max_x, e.x)
		if e.boss.attack != "" and (order.is_empty() or order[-1] != e.boss.attack):
			order.append(e.boss.attack)
		if e.boss.spent > 0:
			spent += 1
	check(order.size() >= 6, "attacchi in 40 s: %d" % order.size())
	# Ogni terzo attacco è il Pedale, ed è seguito dalla finestra di sfinimento.
	for i in range(2, order.size(), 3):
		check_eq(order[i], "pedale", "attacco %d del ciclo" % i)
	check(spent >= 60, "sfinito dopo il Pedale")
	check(max_x - min_x > 40 and min_x > 200 and max_x < 280, "scorre sulla panca lungo la tastiera (%.1f–%.1f)" % [min_x, max_x])
	check(absf(e.y - 86.0) < 5, "resta alla consolle (y %.1f)" % e.y)


func test_organaro_transizioni_e_terza_fase() -> void:
	var r := _boss_world("organaro")
	var w: World = r[0]
	var e: Enemy = r[1]
	_strike(w, e, e.max_hp * 0.36)
	w.player.invuln = 999
	w.step(InputFrame.new())
	check_eq(e.boss.phase, 2, "seconda fase")
	check_eq(e.boss.form, 2, "seconda forma")
	var hp := e.hp
	_strike(w, e, 500)
	check_eq(e.hp, hp, "invulnerabile durante la trasformazione")
	idle(w, 160)
	_strike(w, e, e.hp - e.max_hp * 0.29)
	w.player.invuln = 999
	w.step(InputFrame.new())
	check_eq(e.boss.phase, 3, "terza fase")
	check(e.boss.dark, "stanza al buio")
	var seen := {}
	var looks := {}
	for i in 4000:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		w.step(InputFrame.new())
		if e.boss.attack != "":
			seen[e.boss.attack] = true
		for pr in w.projectiles:
			if not pr.friendly and pr.look != "":
				looks[pr.look] = true
		e.hp = minf(e.hp, e.max_hp * 0.29)
	for a in ["toccata", "ripieno"]:
		check(seen.has(a), "terza fase: %s" % a)
	check(looks.has("nota") and looks.has("croma"), "proiettili con la loro forma: %s" % [looks.keys()])


func test_acquasantiera_fonte_pozze_e_acqua_viva() -> void:
	var r := _boss_world("acquasantiera")
	var w: World = r[0]
	var e: Enemy = r[1]
	var def: Dictionary = GameData.BOSSES["acquasantiera"]
	# Fase 1: ferma nel fonte; l'aspersione lascia gocce a terra; dopo il Battesimo è sfinita.
	var drops := false
	var spent := false
	for i in 1500:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		w.step(InputFrame.new())
		drops = drops or w.hazards.any(func(h): return h.kind == "drop")
		spent = spent or e.boss.spent > 0
		if i > 300:
			check(MathX.hypot(e.x - def.home[0], e.y - def.home[1]) < 6, "fase 1: resta nel fonte")
		if e.boss.spent > 0:
			check_eq(e.boss.last, "battesimo", "sfinita solo dopo il Battesimo")
	check(drops, "l'aspersione lascia gocce a terra")
	check(spent, "finestra di sfinimento")
	# Fase 2: compaiono le pozze; il Tuffo la porta su una pozza e lega una Conchiglia.
	_strike(w, e, e.hp - e.max_hp * 0.64)
	w.player.invuln = 999
	w.step(InputFrame.new())
	check_eq(e.boss.phase, 2, "seconda fase")
	check(e.boss.pools_on, "pozze benedette")
	idle(w, 160)
	var on_pool := false
	var after_tuffo := ""
	var pool_shot := false
	var prev := ""
	for i in 2400:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		w.step(InputFrame.new())
		if prev == "tuffo" and e.boss.attack != "tuffo" and after_tuffo == "":
			after_tuffo = e.boss.chain if e.boss.chain != "" else e.boss.attack
			on_pool = BossSys._nearest_pool(def, e.x, e.y, -1, 2.0) >= 0
		prev = e.boss.attack
		if e.boss.attack == "canone":
			for pr in w.projectiles:
				if not pr.friendly and pr.look == "benedetta" and BossSys._nearest_pool(def, pr.x, pr.y, -1, 3.0) >= 0 and MathX.hypot(pr.x - e.x, pr.y - e.y) > 20:
					pool_shot = true
		e.hp = maxf(e.hp, e.max_hp * 0.4)
	check(on_pool, "il Tuffo finisce su una pozza")
	check_eq(after_tuffo, "conchiglia2", "il Tuffo lega la Conchiglia")
	check(pool_shot, "il Canone spara dalle pozze")
	# Fase 3: le pozze si asciugano, riflessi; la Scia lascia gocce che schizzano ai lati.
	_strike(w, e, e.hp - e.max_hp * 0.29)
	w.player.invuln = 999
	w.step(InputFrame.new())
	check_eq(e.boss.phase, 3, "terza fase")
	check(not e.boss.pools_on and e.boss.shine, "pozze asciutte, riflessi")
	var seen := {}
	var looks := {}
	var burst := false
	for i in 4000:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		var pending: int = e.boss.trail.size()
		w.step(InputFrame.new())
		burst = burst or e.boss.trail.size() < pending
		if e.boss.attack != "":
			seen[e.boss.attack] = true
		for pr in w.projectiles:
			if not pr.friendly and pr.look != "":
				looks[pr.look] = true
		e.hp = minf(e.hp, e.max_hp * 0.29)
	for a in ["scia", "pioggia", "gorgo", "battesimo3"]:
		check(seen.has(a), "terza fase: %s" % a)
	check(burst, "le gocce della Scia schizzano")
	check(looks.has("benedetta") and looks.has("spruzzo"), "proiettili con la loro forma: %s" % [looks.keys()])


func test_corale_rigo_responsorio_e_dies_irae() -> void:
	var r := _boss_world("corale")
	var w: World = r[0]
	var e: Enemy = r[1]
	var def: Dictionary = GameData.BOSSES["corale"]
	# Fase 1: la corsia libera del Tetragramma cammina di un passo; l'Amen corre lungo le corsie; poi sfinito.
	var walks := []
	var horiz := false
	var spent := false
	for i in 2000:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		w.step(InputFrame.new())
		if e.boss.attack == "tetragramma" and e.boss.at > 1 and (walks.is_empty() or walks[-1] != e.boss.rep):
			walks.append(e.boss.rep)
		elif e.boss.attack != "tetragramma" and not walks.is_empty() and walks[-1] != -9:
			walks.append(-9)
		for pr in w.projectiles:
			if not pr.friendly and pr.look == "virga" and absf(pr.vy) < 0.01 and absf(pr.vx) > 1:
				horiz = true
		if e.boss.spent > 0:
			spent = true
			check_eq(e.boss.last, "amen", "sfinito solo dopo l'Amen")
	var steps := 0
	for i in range(1, walks.size()):
		if walks[i] != -9 and walks[i - 1] != -9:
			check_eq(absi(walks[i] - walks[i - 1]), 1, "la corsia libera si sposta di un passo")
			steps += 1
	check(steps > 0, "il Tetragramma ha battute")
	check(horiz, "l'Amen corre lungo le corsie")
	check(spent, "finestra di sfinimento")
	# Fase 2: gli stalli rispondono al versetto; il coro esce dagli stalli, al massimo 4.
	_strike(w, e, e.hp - e.max_hp * 0.64)
	w.player.invuln = 999
	w.step(InputFrame.new())
	check_eq(e.boss.phase, 2, "seconda fase")
	check(e.boss.stalls_on, "stalli in scena")
	idle(w, 160)
	var from_stall := false
	var most := 0
	for i in 3000:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		w.step(InputFrame.new())
		if e.boss.attack == "versetto":
			for pr in w.projectiles:
				if not pr.friendly and pr.look == "punctum" and (pr.x < 60 or pr.x > 420) and absf(pr.y - 138) < 30:
					from_stall = true
		most = maxi(most, w.enemies.filter(func(o): return o.parent_id == e.id and not o.dead).size())
		e.hp = maxf(e.hp, e.max_hp * 0.4)
	check(from_stall, "il coro risponde dagli stalli")
	check(most > 0 and most <= 4, "coro evocato con un tetto: %d" % most)
	# Fase 3: rigo inciso, le pagine partono una alla volta.
	_strike(w, e, e.hp - e.max_hp * 0.29)
	w.player.invuln = 999
	w.step(InputFrame.new())
	check_eq(e.boss.phase, 3, "terza fase")
	check(e.boss.staff_on and not e.boss.stalls_on, "rigo inciso, stalli spenti")
	var seen := {}
	var one_by_one := true
	var flying := 0
	for i in 4000:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		w.step(InputFrame.new())
		if e.boss.attack != "":
			seen[e.boss.attack] = true
		var now := 0
		for pr in e.boss.orbit:
			if not pr.dead and (absf(pr.vx) > 1 or absf(pr.vy) > 1):
				now += 1
		if now > flying + 1:
			one_by_one = false
		flying = now
		e.hp = minf(e.hp, e.max_hp * 0.29)
	for a in ["pagine", "contrappunto", "tetragramma3", "amen3"]:
		check(seen.has(a), "terza fase: %s" % a)
	check(one_by_one, "le pagine partono una alla volta")


func test_sagrestano_mazzo_e_serrata() -> void:
	var r := _boss_world("sagrestano")
	var w: World = r[0]
	var e: Enemy = r[1]
	# Fase 1: il mazzo torna al boss lasciando chiavi che poi partono; sfinito solo dopo il mazzo.
	var bunch_far := false
	var keys_fly := false
	var spent := false
	for i in 2400:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		w.step(InputFrame.new())
		for pr in e.boss.orbit:
			if not pr.dead and MathX.hypot(pr.x - e.x, pr.y - e.y) > 80:
				bunch_far = true
		for pr in w.projectiles:
			if not pr.friendly and pr.look == "chiave" and (absf(pr.vx) > 1 or absf(pr.vy) > 1):
				keys_fly = true
		if e.boss.spent > 0:
			spent = true
			check_eq(e.boss.last, "mazzo", "sfinito solo dopo il mazzo")
		e.hp = maxf(e.hp, e.max_hp * 0.5)
	check(bunch_far, "il mazzo va lontano")
	check(keys_fly, "le chiavi partono")
	check(spent, "finestra dopo il mazzo")
	# Fase 2: la Serrata chiude un terzo della stanza e ferisce più volte; poi due mazzi.
	_strike(w, e, e.hp - e.max_hp * 0.44)
	w.player.invuln = 999
	w.step(InputFrame.new())
	check_eq(e.boss.phase, 2, "seconda fase")
	var gate := false
	var two := false
	for i in 2400:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		w.step(InputFrame.new())
		for h in w.hazards:
			if h.kind == "gate":
				gate = true
				check(h.has("rearm"), "la cancellata ferisce di nuovo")
		if e.boss.attack == "mazzo2" and e.boss.orbit.size() == 2:
			two = true
	check(gate, "serrata")
	check(two, "due mazzi")


func test_cantoria_tre_voci_e_lamento() -> void:
	var r := _boss_world("cantoria")
	var w: World = r[0]
	var e: Enemy = r[1]
	var def: Dictionary = GameData.BOSSES["cantoria"]
	var seen := {}
	var drops := false
	var spent := false
	for i in 3000:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		w.step(InputFrame.new())
		if e.boss.attack != "":
			seen[e.boss.attack] = true
			if e.boss.attack == "canone" and e.boss.at > 20:
				check(BossView.choir_lit(w, e, e.boss, def).size() >= 1, "il canone accende i coristi")
		for h in w.hazards:
			if h.kind == "notedrop":
				drops = true
		if e.boss.spent > 0:
			spent = true
			check_eq(e.boss.last, "canone", "sfinito solo dopo il canone")
		e.hp = maxf(e.hp, e.max_hp * 0.5)
	for a in ["acuto", "eco", "pioggia", "canone"]:
		check(seen.has(a), "prima fase: %s" % a)
	check(drops, "pioggia di note")
	check(spent, "finestra dopo il canone")
	_strike(w, e, e.hp - e.max_hp * 0.44)
	w.player.invuln = 999
	w.step(InputFrame.new())
	check_eq(e.boss.phase, 2, "seconda fase")
	check(e.boss.lament_on, "il lamento dalla voce caduta")
	var lament := false
	var duet := false
	for i in 1500:
		w.player.invuln = 999
		w.player.hp = w.player.max_hp
		w.step(InputFrame.new())
		for pr in w.projectiles:
			if not pr.friendly and MathX.hypot(pr.x - e.boss.lament_x, pr.y - e.boss.lament_y) < 3:
				lament = true
		if e.boss.attack == "duetto":
			duet = true
		e.hp = maxf(e.hp, e.max_hp * 0.2)
	check(lament, "il lamento canta")
	check(duet, "duetto")


## Quanto si muove ogni boss della Navata, fase per fase: lo decide ciò che è. Fermi l'angelo nel fonte (e in fase 2, se
## non si tuffa) e il libro sul leggio; gli altri girano per la stanza e non restano incastrati negli arredi.
func test_movimento_secondo_il_boss() -> void:
	var bound := {"acquasantiera": [1, 2], "corale": [1], "organaro": [1]}
	for id in ["organaro", "acquasantiera", "corale", "sagrestano", "cantoria"]:
		var def: Dictionary = GameData.BOSSES[id]
		for ph in range(1, def.phases.size() + 1):
			var r := _boss_world(id, 0)
			var w: World = r[0]
			var e: Enemy = r[1]
			w._apply_layout(def.room, false, true)
			if ph > 1:
				e.hp = e.max_hp * (float(def.phases[ph - 1].at) - 0.02)
			var lo := Vector2(INF, INF)
			var hi := -lo
			var walked := 0.0
			for i in 1500:
				w.player.invuln = 999
				w.player.hp = w.player.max_hp
				var a := i * 0.01
				w.player.x = 240 + cos(a) * 140
				w.player.y = 160 + sin(a) * 60
				var before := Vector2(e.x, e.y)
				var verb: String = def.attacks[e.boss.attack].verb if e.boss.attack != "" else ""
				w.step(InputFrame.new())
				if i < 500:
					continue
				lo = lo.min(Vector2(e.x, e.y))
				hi = hi.max(Vector2(e.x, e.y))
				if verb != "leap":
					walked += before.distance_to(Vector2(e.x, e.y))
			var span := hi - lo
			var tag := "%s fase %d: area %.0fx%.0f, passo %.0f" % [id, ph, span.x, span.y, walked]
			print("    ", tag)
			check_eq(e.boss.phase, ph, tag)
			if not bound.get(id, []).has(ph):
				check(span.x > 100 and walked > 250, "%s — gira per la stanza" % tag)
			elif id != "organaro":
				check(walked < 12, "%s — legato al suo posto" % tag)


## Ogni boss della Navata ha la sua stanza, diversa dalle altre, e nel suo bioma la usa davvero.
func test_stanza_dedicata() -> void:
	var seen := {}
	for id in GameData.BIOMES[0].bosses + GameData.BIOMES[0].minibosses:
		var room := MapGen.boss_room(GameData.BIOMES[0], id)
		check_eq(room, "boss_" + String(id), "stanza di %s" % id)
		check(not seen.has(room), "stanza unica: %s" % room)
		seen[room] = true
		check(ResourceLoader.exists("res://assets/env/%s.png" % room), "fondale di %s" % room)


func test_bioma_successivo_con_la_stessa_build() -> void:
	var r := _boss_world("organaro", 0)
	var w: World = r[0]
	var e: Enemy = r[1]
	w.notes = 77
	_strike(w, e, e.max_hp * 2)
	idle(w, 400, NO_INVULN)
	check_eq(w.biome.id, "navata", "si resta finché non si sceglie di scendere")
	w.player.x = w.passage.x
	w.player.y = w.passage.y + 10
	w.step(frame({"interactPressed": true}))
	idle(w, World.DESCEND_TICKS, NO_INVULN)
	check_eq(w.phase, "room", "fase")
	check_eq(w.biome.id, "canneto", "bioma")
	check_eq(int(w.node.layer), 0, "strato")
	check(w.notes >= 77, "Note conservate")
	check(Array(w.offer_log).any(func(l): return l.begins_with("unique:")), "reliquia unica offerta")


func test_ogni_boss_usa_tutti_gli_attacchi() -> void:
	for id in GameData.BOSSES:
		var r := _boss_world(id, 4, "BOSSDATA")
		var w: World = r[0]
		var e: Enemy = r[1]
		var def: Dictionary = GameData.BOSSES[id]
		for ph in def.phases.size():
			var at: float = def.phases[ph].at
			if ph > 0:
				_strike(w, e, e.hp - e.max_hp * at + 1)
			var seen := {}
			var n: int = def.phases[ph].attacks.size()
			for i in 7000:
				if seen.size() >= n:
					break
				w.player.invuln = 999
				w.player.hp = w.player.max_hp
				e.hp = minf(e.hp, e.max_hp * at)
				w.step(InputFrame.new())
				if e.boss.attack != "":
					seen[e.boss.attack] = true
			check_eq(e.boss.phase, ph + 1, "%s fase" % id)
			for a in def.phases[ph].attacks:
				check(seen.has(a), "%s fase %d: %s" % [id, ph + 1, a])
		_strike(w, e, e.max_hp * 2)
		idle(w, 60, NO_INVULN)
		check(e.dead, "%s muore" % id)


func test_carica_del_sagrestano() -> void:
	var r := _boss_world("sagrestano", 4, "CARICA", 240, 100)
	var w: World = r[0]
	var e: Enemy = r[1]
	w.player.x = 240
	w.player.px = 240
	w.player.y = 200
	w.player.py = 200
	e.boss.attack = "affondo"
	e.boss.at = 0
	e.boss.rep = 0
	e.boss.hit = false
	e.boss.aim_x = 0
	e.boss.aim_y = 1
	e.boss.next = 999
	var hp0 := w.player.hp
	for i in 200:
		if w.player.hp != hp0:
			break
		w.step(InputFrame.new())
	check(w.player.hp < hp0, "la carica ferisce")


func test_mini_boss_a_meta_bioma() -> void:
	var w := World.new("MINIBOSS")
	var node := w.debug_room("miniboss")
	check(not node.is_empty(), "stanza del mini-boss")
	if node.is_empty():
		return
	check(node.layer >= ceili(w.map.n / 2.0) and node.layer <= w.map.n, "a metà bioma")
	w.enter_node(node)
	var boss: Enemy = null
	for x in w.enemies:
		if x.boss != null:
			boss = x
	check(boss != null and boss.boss.id == node.boss, "boss della stanza")
	check(GameData.BOSSES[node.boss].get("mini", false) == true, "è un mini-boss")
	_strike(w, boss, boss.max_hp * 2)
	idle(w, 60, NO_INVULN)
	check(w.cleared, "stanza libera")
	check_eq(w.phase, "room", "fase")
	check_eq(w.biome.id, "navata", "bioma")
	check(w.pickups.any(func(p): return p.kind == "relic"), "reliquia lasciata")


## Da qualunque porta si entri si compare lì, col boss lontano; e rientrando a stanza pulita vale lo stesso.
func test_mini_boss_dalla_porta_giusta() -> void:
	for bi in 4:
		for id in GameData.BIOMES[bi].minibosses:
			for side in ["n", "s", "e", "w"]:
				var tag := "%s da %s" % [id, side]
				var w := World.new("PORTA", {"biome": bi})
				var node := w.debug_room("miniboss")
				node.boss = id
				node.template = MapGen.boss_room(w.biome, id)
				var door: Dictionary = node.doors[0]
				door.side = side
				w.enter_node(node, door)
				var want := MapGen.entry_pos(node, door)
				check(Vector2(w.player.x, w.player.y).distance_to(want) < 1, "%s: alla porta" % tag)
				check(MathX.hypot(w.boss.x - w.player.x, w.boss.y - w.player.y) > 120, "%s: boss lontano" % tag)
				check(not w.obstacles.any(func(o): return MathX.hypot(w.boss.x - o.x, w.boss.y - o.y) < o.r + w.boss.def.radius), "%s: boss non incastrato" % tag)
				_strike(w, w.boss, w.boss.max_hp * 2)
				idle(w, 60, NO_INVULN)
				check(w.cleared, "%s: pulita" % tag)
				w.enter_node(w.map.nodes[int(door.to)])
				w.enter_node(node, door)
				check(Vector2(w.player.x, w.player.y).distance_to(want) < 1, "%s: al ritorno, alla porta" % tag)


## La porta del boss di fine bioma non è mai in alto: lì sta lui.
func test_boss_mai_dall_alto() -> void:
	var off := 0
	for i in 60:
		var w := World.new("ALTO%d" % i, {"biome": i % 4})
		var n := w.debug_boss_room()
		check(n.doors[0].side != "n", "seme %d: porta non in alto" % i)
		off += int(n.offgrid)
		w.enter_node(n, n.doors[0])
		check(MathX.hypot(w.boss.x - w.player.x, w.boss.y - w.player.y) > 120, "seme %d: boss lontano" % i)
	print("    boss fuori griglia: %d su 60" % off)


func _at_silence(true_final: bool) -> World:
	var w := World.new("FINALE", {"biome": 4, "trueFinal": true_final})
	w.enter_node(w.debug_boss_room())
	check(w.boss != null and w.boss.def.id == "silenzio", "stanza del Silenzio")
	return w


func test_silenzio_chiude_la_run() -> void:
	var w := _at_silence(false)
	w.on_boss_death(w.boss)
	idle(w, 320, 99)
	check_eq(w.phase, "victory", "esito")
	check(not w.true_ending, "niente finale vero")


func test_finale_vero_prima_voce() -> void:
	var w := _at_silence(true)
	w.boss.dead = true
	w.on_boss_death(w.boss)
	idle(w, 320, 99)
	check_eq(w.phase, "room", "fase dopo il Silenzio")
	check(w.boss != null and w.boss.def.id == "prima_voce", "arriva la Prima Voce")
	check(not w.cleared, "stanza chiusa")
	w.boss.dead = true
	w.on_boss_death(w.boss)
	idle(w, 320, 99)
	check_eq(w.phase, "victory", "esito")
	check(w.true_ending, "finale vero")
	check(w.run_result("victory").trueEnding == true, "risultato della run")
