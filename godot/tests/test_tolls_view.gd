extends SimCase
## Rintocchi, campane e buche a schermo (view/tolls.gd): il colore del filo dice il vero, il disegno coincide con la regola.


func _loggia(seed_text := "RINTOCCHI", character := "corifea") -> World:
	var w := World.new(seed_text, {"biome": 3, "character": character})
	w.enter_node(w.debug_room("combat"))
	w.tolls = []
	w.chimes = [{"x": 240.0, "y": 70.0, "every": 8, "offset": 4, "nextToll": w.tick + 9999}]
	return w


func _next(w: World, n := 1) -> void:
	w.tick += n
	Tolls.update(w)


func test_filo_rosa_finche_ferisce() -> void:
	var w := _loggia()
	EnvSys.add_toll(w, 240, 70, 5.0)
	_next(w)
	check(not Tolls._seen[0][1], "l'anello di una campana non è tuo")
	check(not w.tolls[0].hitPlayer, "ti ferisce ancora")
	w.tolls[0].hitPlayer = true
	_next(w)
	check(not Tolls._seen[0][1], "dopo averti preso non diventa tuo")


func test_filo_azzurro_solo_del_campanaro() -> void:
	var w := _loggia("CAMPANARO", "campanaro")
	EnvSys.add_toll(w, 60, 200, 5.0, EnvSys.TOLL.speed, true)
	_next(w)
	check(Tolls._seen[0][1], "il rintocco d'apertura è tuo")
	# Una campana che ti prende nello stesso tick in cui suona non deve sembrare tua.
	EnvSys.add_toll(w, 240, 70, 5.0)
	w.tolls[-1].hitPlayer = true
	_next(w)
	check(not Tolls._seen[1][1], "una campana non è mai tua")
	check_eq(Tolls._pose(w, w.chimes[0]), 4, "la campana ha appena suonato")


func test_nemico_colpito_vibra_una_volta() -> void:
	var w := _loggia()
	var e := Enemy.new()
	e.id = 7777
	e.x = 300
	e.y = 200
	w.enemies = [e]
	EnvSys.add_toll(w, 240, 70, 5.0)
	w.tolls[0].hitIds[e.id] = true
	_next(w)
	check(Tolls.shake(w, e) != 0.0, "vibra")
	check_eq(Tolls._seen[0][3].size(), 1, "un bagliore sull'onda")
	_next(w, 14)
	check_eq(Tolls.shake(w, e), 0.0, "poi si ferma")


## Il cerchio che respinge e quello senza ombra (e disegnato) sono lo stesso.
func test_buca_tonda_come_la_regola() -> void:
	var w := _loggia()
	w.pits = [{"x": 200.0, "y": 150.0, "r": 20.0, "opensAt": w.tick}]
	for i in 16:
		var d := Vector2.from_angle(i * TAU / 16)
		check(Tolls.over_pit(w, 200 + d.x * 19, 150 + d.y * 19), "dentro da ogni lato")
		check(not Tolls.over_pit(w, 200 + d.x * 21, 150 + d.y * 21), "fuori da ogni lato")
		var o := {"x": 200 + d.x * 19, "y": 150 + d.y * 19}
		EnvSys.push_out_of_pits(w, o, 0.0)
		check(absf(Vector2(o.x - 200, o.y - 150).length() - 20) < 0.01, "respinge sul bordo disegnato")
	w.pits[0].opensAt = w.tick + 10
	check(not Tolls.over_pit(w, 200, 150), "chiusa: l'ombra resta")


func test_la_campana_si_raddrizza_e_suona_una_volta() -> void:
	var w := _loggia()
	w.cleared = false
	_next(w)
	check_eq(Tolls._pose(w, w.chimes[0]), 0, "in combattimento bocca in su")
	w.cleared = true
	var rings := 0
	var last := 0
	for i in 200:
		_next(w)
		rings += 1 if Tolls.rings_home(w) else 0
		var pose := Tolls._pose(w, w.chimes[0])
		check(pose >= last, "non torna indietro")
		last = pose
	check_eq(rings, 1, "un rintocco solo")
	check_eq(last, 13, "dritta")


## Rientrando in una stanza già vinta è già dritta, e non suona.
func test_stanza_gia_vinta() -> void:
	var w := _loggia()
	w.cleared = true
	w.layout_version += 1
	Tolls.update(w)
	check_eq(Tolls._pose(w, w.chimes[0]), 13, "già dritta")
	check(not Tolls.rings_home(w), "non suona")


## Nel Campanile chi muore sale nel buio: tutti i suoi nemici, e solo quelli. Finita l'ombra non resta niente.
func test_nemici_salgono() -> void:
	var mine: Array = GameData.BIOMES[3].enemies.map(func(id): return GameData.ENEMIES[id].sprite)
	for sp in mine:
		check(sp in WorldView.RISERS, "%s sale" % sp)
	check_eq(WorldView.RISERS.size(), mine.size(), "nessuno in più")
	for b in 3:
		for id in GameData.BIOMES[b].enemies:
			check(not GameData.ENEMIES[id].sprite in WorldView.RISERS, "%s resta a terra" % id)
	check(WorldView.RISE < WorldView.RISE_SHADOW and WorldView.RISE_SHADOW <= WorldView.CORPSE_FADE, "l'ombra dura più della salita")
