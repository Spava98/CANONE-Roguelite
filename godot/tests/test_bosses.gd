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
	check(seen.has("toccata") or seen.has("diluvio"), "attacchi della seconda fase")
	_strike(w, e, e.max_hp)
	idle(w, 200, NO_INVULN)
	check_eq(w.phase, "victory", "esito nell'area finale")


func test_bioma_successivo_con_la_stessa_build() -> void:
	var r := _boss_world("organaro", 0)
	var w: World = r[0]
	var e: Enemy = r[1]
	w.notes = 77
	_strike(w, e, e.max_hp * 2)
	idle(w, 400, NO_INVULN)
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
	e.boss.attack = "carica"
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
	var node = null
	for n in w.map.nodes:
		if n.kind == "miniboss":
			node = n
			break
	check(node != null, "stanza del mini-boss")
	if node == null:
		return
	check(node.layer > 1 and node.layer < w.map.layers.size() - 3, "a metà bioma")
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


func _at_silence(true_final: bool) -> World:
	var w := World.new("FINALE", {"biome": 4, "trueFinal": true_final})
	w.enter_node(w.map.layers[w.map.layers.size() - 1][0])
	check(w.boss != null and w.boss.def.id == "silenzio", "stanza del Silenzio")
	return w


func test_silenzio_chiude_la_run() -> void:
	var w := _at_silence(false)
	w.on_boss_death(w.boss)
	idle(w, 130, 99)
	check_eq(w.phase, "victory", "esito")
	check(not w.true_ending, "niente finale vero")


func test_finale_vero_prima_voce() -> void:
	var w := _at_silence(true)
	w.boss.dead = true
	w.on_boss_death(w.boss)
	idle(w, 180, 99)
	check_eq(w.phase, "room", "fase dopo il Silenzio")
	check(w.boss != null and w.boss.def.id == "prima_voce", "arriva la Prima Voce")
	check(not w.cleared, "stanza chiusa")
	w.boss.dead = true
	w.on_boss_death(w.boss)
	idle(w, 130, 99)
	check_eq(w.phase, "victory", "esito")
	check(w.true_ending, "finale vero")
	check(w.run_result("victory").trueEnding == true, "risultato della run")
