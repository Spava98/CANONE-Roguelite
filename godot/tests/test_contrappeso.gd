extends SimCase
## Il Contrappeso (docs/plan/boss-redesign.md §20): si muove al contrario di te, i pilastri lo stordiscono, i pesi hanno un gemello,
## la catena non ferisce e non accorcia lo scatto, lo strattone si impiglia.

const ID := "contrappeso"


func _fight(phase := 1) -> Array:
	var w := World.new("PESO", {"mode": "sandbox", "biome": 3, "voices": 0, "weapon": "diapason"})
	w._apply_layout("boss_contrappeso", false, true)
	var def: Dictionary = GameData.BOSSES[ID]
	var e := EnemySys.create(w, def.enemy, 300, 100)
	e.boss = BossState.new(ID)
	w.enemies.append(e)
	w.boss = e
	w.cleared = false
	_put(w, 180, 176)
	for i in range(1, phase):
		e.hp = e.max_hp * (def.phases[i].at - 0.01)
		tick(w)
		while e.boss.transition > 0:
			tick(w)
	e.boss.next = 9999
	return [w, e]


func tick(w: World, mx := 0.0, my := 0.0, safe := true, dash := false) -> float:
	w.player.invuln = 999 if safe else 0
	w.player.hp = w.player.max_hp
	w.hitstop = 0
	w.events.clear()
	var inp := InputFrame.new()
	inp.move_x = mx
	inp.move_y = my
	inp.dash_pressed = dash
	w.step(inp)
	return w.player.max_hp - w.player.hp


func _put(w: World, x: float, y: float) -> void:
	w.player.x = x
	w.player.y = y
	w.player.vx = 0
	w.player.vy = 0


func _place(w: World, e: Enemy, ex: float, ey: float, x: float, y: float) -> void:
	e.x = ex
	e.y = ey
	_put(w, x, y)
	e.boss.was = Vector2(x, y)
	e.boss.leash = 120.0


func _start(w: World, e: Enemy, id: String) -> void:
	e.boss.attack = ""
	e.boss.chain = id
	e.boss.next = 1
	e.boss.spent = 0
	tick(w)
	check_eq(e.boss.attack, id, "attacco in corso")


func _gap(w: World, e: Enemy) -> float:
	return Vector2(e.x, e.y).distance_to(Vector2(w.player.x, w.player.y))


func test_si_muove_al_contrario() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_place(w, e, 300, 100, 180, 176)
	for i in 12:
		tick(w, 1.0, 0.0)
	check(w.player.x > 190, "tu vai a destra")
	check(e.x < 294, "lui va a sinistra")
	check(absf(e.y - 100) < 2, "e non sale né scende")
	var at := Vector2(e.x, e.y)
	for i in 20:
		tick(w)
	check(at.distance_to(Vector2(e.x, e.y)) < 8, "se ti fermi, quasi si ferma")


func test_verso_il_centro_ci_si_incontra_e_mai_fuori() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_place(w, e, 420, 60, 60, 216)
	var n := 0
	while _gap(w, e) > 30 and n < 300:
		var d := (Vector2(240, 138) - Vector2(w.player.x, w.player.y)).normalized()
		tick(w, d.x, d.y)
		n += 1
	check(n < 200, "ci si incontra al perno (%d tick)" % n)
	_place(w, e, 440, 240, 60, 60)
	for i in 120:
		tick(w, -1.0, -1.0)
		if e.x < w.ax0 + 13.9 or e.x > w.ax1 - 13.9 or e.y < w.ay0 + 13.9 or e.y > w.ay1 - 13.9:
			check(false, "fuori dal margine")
			break


func test_oscillazione_torna_per_la_stessa_strada() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_place(w, e, 330, 40, 60, 60)
	_start(w, e, "oscillazione")
	var from := Vector2(e.x, e.y)
	var hits := 0
	var went := []
	var back := []
	while e.boss.attack == "oscillazione":
		var side: int = e.boss.path_at
		if tick(w, 0, 0, false) > 0:
			hits += 1
		_put(w, 60, 60)
		if e.boss.at > 54:
			(went if side < 0 else back).append(Vector2(e.x, e.y))
	check(Vector2(e.x, e.y).distance_to(from) < 0.01, "finisce dov'era partito")
	check(back.all(func(q): return went.has(q) or q == from), "per la stessa strada")
	check(went[-1].x < 30, "arriva fino al muro")
	check_eq(hits, 2, "ferisce all'andata e al ritorno")


func test_il_pilastro_lo_stordisce_di_striscio_no() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_place(w, e, 240, 138, 420, 138)
	_start(w, e, "oscillazione")
	var hurt := 0.0
	var n := 0
	while e.boss.attack == "oscillazione" and n < 200:
		hurt += tick(w, 0, 0, false)
		n += 1
	check_eq(e.boss.outcome, "stordito", "il pilastro in mezzo lo ferma")
	check_eq(e.boss.spent, 90, "per 90 tick")
	check_eq(hurt, 0.0, "e tu sei salvo")
	_place(w, e, 240, 122, 420, 124)
	_start(w, e, "oscillazione")
	n = 0
	var far := 0.0
	while e.boss.attack == "oscillazione" and n < 300:
		tick(w)
		far = maxf(far, e.x)
		n += 1
	check_eq(e.boss.outcome, "", "di striscio non si ferma")
	check(far > 440, "e arriva al muro")


func test_ogni_peso_ha_il_suo_gemello() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "pesi")
	var seen := 0
	while e.boss.attack == "pesi":
		var before := w.hazards.size()
		tick(w, 0.6, 0.0)
		var fresh := w.hazards.filter(func(h): return h.kind == "weight" and h.t == 1)
		if not fresh.is_empty():
			seen += 1
			check_eq(fresh.size(), 2, "due alla volta")
			check(absf(fresh[0].x + fresh[1].x - 480) < 0.01 and absf(fresh[0].y + fresh[1].y - 276) < 0.01, "in punti opposti")
	check_eq(seen, 5, "cinque coppie")
	check(w.hazards.is_empty(), "finito l'attacco sono già caduti tutti")


func test_caduta_e_rintocco() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "caduta")
	for i in 20:
		tick(w)
	check(e.under, "è salito nel buio: non si colpisce")
	_put(w, 90, 90)
	while e.under:
		tick(w)
	check(Vector2(e.x, e.y).distance_to(Vector2(90, 90)) < 1, "cade dove l'ombra si è fermata")
	check_eq(w.tolls.filter(func(q): return q.has("boss")).size(), 1, "un rintocco solo")
	for i in 8:
		tick(w)
	check_eq(e.boss.outcome, "affondato", "resta affondato")
	check(e.boss.spent > 45, "si colpisce senza rischi")


func test_la_catena_lenta_non_si_sente_tesa_non_ferisce() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_place(w, e, 300, 230, 260, 230)
	for i in 20:
		tick(w, -1.0, 0.0)
	var free := 260 - w.player.x
	check_eq(Vector2(e.x, e.y), Vector2(300, 230), "lenta: lui sta fermo")
	_place(w, e, 300, 230, 181, 230)
	var hurt := 0.0
	for i in 20:
		hurt += tick(w, -1.0, 0.0, false)
	var slow := 181 - w.player.x
	check(slow < free * 0.8 and slow > free * 0.4, "tesa: cammini più piano (%.1f contro %.1f)" % [slow, free])
	check(e.x < 285, "e lui ti viene dietro")
	check_eq(hurt, 0.0, "la catena non ferisce")
	var me := Vector2(w.player.x, w.player.y)
	for i in 30:
		tick(w)
	check(me.distance_to(Vector2(w.player.x, w.player.y)) < 6, "se stai fermo non ti sposta")


func test_lo_scatto_resta_intero_e_lo_sbatte_contro_il_pilastro() -> void:
	var long := []
	for phase in [1, 2]:
		var r := _fight(phase)
		var w: World = r[0]
		var e: Enemy = r[1]
		_place(w, e, 300, 230, 182, 230)
		tick(w, -1.0, 0.0, true, true)
		while w.player.state == "dash":
			tick(w)
		long.append(182 - w.player.x)
	check(absf(long[0] - long[1]) < 3.0, "lo scatto è lungo uguale (%s)" % str(long))
	var q := _fight(2)
	var w: World = q[0]
	var e: Enemy = q[1]
	e.boss.slot = 1
	_place(w, e, 268, 138 + 62, 150, 200)
	tick(w, -1.0, 0.0, true, true)
	var n := 0
	while e.boss.spent <= 0 and n < 14:
		tick(w, -1.0, 0.0)
		n += 1
	check_eq(e.boss.outcome, "trascinato", "contro il pilastro")
	check(e.boss.spent > 80, "stordito")
	e.boss.spent = 0
	_place(w, e, 268, 200, 150, 200)
	for i in 50:
		tick(w)
	e.boss.next = 9999
	tick(w, -1.0, 0.0, true, true)
	for i in 14:
		tick(w, -1.0, 0.0)
	check_eq(e.boss.spent, 0, "una volta sola per ciclo")


func test_strattone_tira_e_il_pilastro_lo_impiglia() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_place(w, e, 60, 60, 160, 60)
	_start(w, e, "strattone")
	var hurt := 0.0
	while e.boss.attack == "strattone":
		hurt += tick(w, 0, 0, false)
	check(_gap(w, e) < 40, "chi sta fermo finisce vicino")
	check_eq(hurt, 22.0, "e prende i pugni")
	_place(w, e, 60, 60, 100, 60)
	_start(w, e, "strattone")
	hurt = 0.0
	while e.boss.attack == "strattone":
		hurt += tick(w, 1.0, 0.0, false)
	check_eq(hurt, 0.0, "chi si allontana camminando si salva")
	_place(w, e, 190, 138, 88, 138)
	_start(w, e, "strattone")
	hurt = 0.0
	var n := 0
	while e.boss.attack == "strattone" and n < 300:
		hurt += tick(w, 0, 0, false)
		n += 1
	check_eq(e.boss.outcome, "impigliato", "col pilastro in mezzo ci sbatte lui")
	check_eq(hurt, 0.0, "senza pugni")
	check(absf(w.player.x - 88) < 0.5, "e non ti sposta")
	check(w.hazards.all(func(h): return h.hit), "il cerchio sparisce")


func test_durante_la_fermata_niente_strappi() -> void:
	var r := _fight(2)
	var w: World = r[0]
	var e: Enemy = r[1]
	_place(w, e, 420, 230, 320, 230)
	w.freeze = 100
	for i in 90:
		tick(w, -1.0, 0.0)
	w.freeze = 0
	var worst := 0.0
	for i in 90:
		var a := Vector2(w.player.x, w.player.y)
		var z := Vector2(e.x, e.y)
		tick(w)
		worst = maxf(worst, maxf(a.distance_to(Vector2(w.player.x, w.player.y)), z.distance_to(Vector2(e.x, e.y))))
	check(worst <= 6.01, "nessuno salta (%.1f px al massimo)" % worst)
	check(_gap(w, e) < 190, "e la catena si riavvolge")


func test_dopo_cambio_e_morte_non_resta_niente() -> void:
	var r := _fight()
	var w: World = r[0]
	var e: Enemy = r[1]
	_start(w, e, "caduta")
	for i in 20:
		tick(w)
	e.hp = e.max_hp * 0.44
	tick(w)
	check_eq(e.boss.phase, 2, "cambio")
	check(not e.under, "si può vedere e colpire")
	check(w.hazards.all(func(h): return h.hit), "nessuna zona viva")
	check(not Contrappeso.chained(e.boss), "la catena si aggancia alla fine del cambio")
	while e.boss.transition > 0:
		tick(w)
	check(Contrappeso.chained(e.boss), "poi siete legati")
	_start(w, e, "caduta")
	while w.tolls.is_empty():
		tick(w)
	Combat.hit_enemy(w, e, {"amount": 1e9, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
	tick(w)
	check(w.tolls.filter(func(q): return q.has("boss")).is_empty(), "il rintocco si spegne")
	var a := Vector2(w.player.x, w.player.y)
	for i in 30:
		tick(w)
	check(a.distance_to(Vector2(w.player.x, w.player.y)) < 0.5, "niente tira più")
