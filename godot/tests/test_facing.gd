extends SimCase
## Le otto direzioni dell'eroe e delle Voci (view/facing.gd, art/aseprite/heroes.lua): solo grafica.

const HEROES := ["corifea", "solista", "gemella", "organista", "campanaro", "muta", "amanuense", "prima_voce"]


func _walk(w: World, d: Vector2, ticks := 20) -> void:
	for i in ticks:
		w.step(frame({"moveX": d.x, "moveY": d.y, "aimX": 1.0, "aimY": 0.0}))
		w.events.clear()
		Facing.update(w)


func test_fogli_con_tutte_le_viste() -> void:
	var ix := PixelArt._anim_index("heroes")
	var cols := (ix.torso as Array).size()
	check_eq((ix.head as Array).size(), cols, "uno spostamento della testa per fotogramma")
	for hero in HEROES:
		var rows: int = int(ix.dirs) * (2 if ix.twins.has(hero) else 1)
		check_eq(PixelArt.strip("hero_" + hero).get_size(), Vector2(ix.w * cols, ix.h * rows), "foglio di %s" % hero)
		var seen := {}
		for dir in int(ix.dirs):
			seen[PixelArt.hero_frame_at(hero, 0, null, dir).get_image().get_data()] = true
		check_eq(seen.size(), int(ix.dirs), "%s: cinque viste diverse" % hero)


func test_la_gemella_non_scambia_i_colori() -> void:
	# Specchiata a sinistra usa le righe coi colori scambiati: di fronte, il lilla resta sempre dallo stesso lato.
	for face: int in [1, -1]:
		var img := PixelArt.hero_frame_at("gemella", 0, null, 0, face).get_image()
		if face < 0:
			img.flip_x()
		# I capelli ai due lati del viso, bordo escluso: la metà lilla è più chiara di quella viola.
		check(_light(img, 4, 6) > _light(img, 16, 18) + 0.1, "ciocca lilla a sinistra girando verso %d" % face)


## Luminosità media dei pixel pieni nelle colonne x0..x1, all'altezza del viso.
func _light(img: Image, x0: int, x1: int) -> float:
	var sum := 0.0
	var n := 0
	for y in range(6, 15):
		for x in range(x0, x1 + 1):
			var c := img.get_pixel(x, y)
			if c.a == 1.0:
				sum += c.get_luminance()
				n += 1
	return sum / maxi(n, 1)


func test_cammina_e_si_gira() -> void:
	var w := World.new("GIRA", {"weapon": "diapason"})
	var want := {Vector2(1, 0): [2, 1], Vector2(1, 1): [1, 1], Vector2(0, 1): [0, 1], Vector2(-1, 1): [1, -1],
		Vector2(-1, 0): [2, -1], Vector2(-1, -1): [3, -1], Vector2(0, -1): [4, -1], Vector2(1, -1): [3, 1]}
	for d: Vector2 in want:
		w.player.x = 240
		w.player.y = 150
		_walk(w, d.normalized())
		check_eq([Facing.row(w.player), Facing.side(w.player)], want[d], "camminando verso %s" % d)
	_walk(w, Vector2.ZERO)
	check_eq(Facing.row(w.player), 3, "da fermo resta girato")


func test_attaccando_guarda_il_bersaglio() -> void:
	for id in ["diapason", "arco", "campane", "metronomo"]:
		var w := World.new("GIRA", {"weapon": id})
		w.player.x = 240
		w.player.y = 150
		for i in 40:
			w.step(frame({"moveX": 1.0, "aimX": 0.0, "aimY": -1.0, "attackHeld": true, "attackPressed": i == 5, "aimDist": 50.0}))
			w.events.clear()
			Facing.update(w)
			if i == 12:
				check_eq(Facing.row(w.player), 4, "%s: colpisce in su mentre cammina a destra" % id)


func test_non_tocca_la_simulazione() -> void:
	var a := World.new("GIRA", {"weapon": "arco"})
	var b := World.new("GIRA", {"weapon": "arco"})
	for i in 200:
		var f := {"moveX": cos(i * 0.1), "moveY": sin(i * 0.1), "aimX": sin(i * 0.07), "aimY": cos(i * 0.07), "attackHeld": i % 50 < 25}
		a.step(frame(f))
		b.step(frame(f))
		Facing.update(a)
	check_eq(a.state_hash(), b.state_hash(), "stesso stato")
