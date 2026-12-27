extends TestCase
## Zona dei colpi dei nemici (sim/hurt_box.gd, data/json/enemies_gd.json).


func _world(id: String) -> World:
	var w := World.new("COLPI", {"biome": 1})
	w.debug_clear_room()
	w.enemies.clear()
	w.spawns.clear()
	w.obstacles.clear()
	w.projectiles.clear()
	var def: Dictionary = GameData.ENEMIES[id] if GameData.ENEMIES.has(id) else GameData.BOSSES[id].enemy
	var e := EnemySys.create(w, def, 240, 140)
	w.enemies.append(e)
	return w


## Ogni nemico ridisegnato ha la sua zona, che sta dentro il disegno: non si colpisce l'aria.
func test_ogni_nemico_rifatto_ha_la_zona() -> void:
	for id in GameData.ENEMIES:
		var def: Dictionary = GameData.ENEMIES[id]
		if not PixelArt.has_enemy2(def.sprite):
			continue
		check(GameData.HURT.has(id), "zona dei colpi di %s" % id)
		if not GameData.HURT.has(id):
			continue
		var h: Array = GameData.HURT[id]
		var sz: Array = PixelArt._anim_index("enemies2").size[def.sprite]
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/anim/enemy2_%s.png" % def.sprite)).get_region(Rect2i(0, 0, int(sz[0]), int(sz[1])))
		var used := img.get_used_rect()
		var tall := img.get_height() - 2 - used.position.y
		check(h[1] + def.radius * 2 <= tall + 2, "%s: la zona non supera la testa" % id)
		check((h[0] + def.radius) * 2 <= used.size.x + 3, "%s: la zona non è più larga del disegno" % id)


## La zona contiene sempre il cerchio di prima: nessun colpo che andava a segno può mancare.
func test_contiene_il_cerchio() -> void:
	for id in GameData.HURT:
		var w := _world(id)
		var e: Enemy = w.enemies[0]
		for k in 64:
			var a := k * TAU / 64
			for d in [2.0, 8.0, 20.0, 50.0]:
				var x: float = e.x + cos(a) * d
				var y: float = e.y + sin(a) * d
				check(HurtBox.dist(e, x, y) <= d + 0.0001, "%s più vicino di prima" % id)
				if HurtBox.dist(e, x, y) > 0.5:
					check(HurtBox.on_ray(e, x, y, -cos(a), -sin(a), d, 4), "%s preso dal raggio mirato al centro" % id)


## Un proiettile al petto del Flicorno lo ferisce; la stessa quota un palmo più su no. Il corpo resta quello di prima.
func test_proiettile_al_petto() -> void:
	for row in [[-13.0, true], [-24.0, false]]:
		var w := _world("flicorno")
		var e: Enemy = w.enemies[0]
		var hp := e.hp
		Combat.add_shot(w, {"x": e.x - 30, "y": e.y + row[0], "vx": 240.0, "vy": 0.0, "damage": 5.0, "r": 2.0, "friendly": true, "src": -1, "kind": "effect", "life": 60})
		for t in 20:
			e.x = 240
			e.y = 140
			w._update_projectiles()
		check_eq(e.hp < hp, row[1], "proiettile a quota %d" % row[0])
	check_eq(GameData.ENEMIES.flicorno.radius, 5.0, "il corpo non cambia")


## Raggio del Metronomo: prende il busto di lato, non chi sta dietro né chi è oltre la portata.
func test_raggio() -> void:
	var e: Enemy = _world("ottavino").enemies[0]
	check(HurtBox.on_ray(e, e.x - 60, e.y - 18, 1, 0, 80, 4), "al petto")
	check(not HurtBox.on_ray(e, e.x - 60, e.y - 34, 1, 0, 80, 4), "sopra la testa")
	check(not HurtBox.on_ray(e, e.x - 60, e.y, -1, 0, 80, 4), "alle spalle")
	check(not HurtBox.on_ray(e, e.x - 100, e.y, 1, 0, 80, 4), "oltre la portata")


## Ladri di Voci (view/thief_view.gd): allungano le mani vicino alla Voce, la afferrano, poi la portano via e lasciano gocce.
func test_ladri_di_voci() -> void:
	for id in ["copista", "bibliotecaria"]:
		var w := _world(id)
		var e: Enemy = w.enemies[0]
		check(ThiefView.is_thief(e), "%s è un ladro rifatto" % id)
		w.set_voice_count(1)
		w.voices[0].active = true
		w.voices[0].x = e.x + 200
		w.voices[0].y = e.y
		e.target_id = 1
		ThiefView.track(w)
		check_eq(ThiefView.frame(w, e), -1, "lontano cammina")
		w.voices[0].x = e.x + 20
		var f := ThiefView.frame(w, e)
		check(f >= PixelArt.enemy2_index("windup", 0) and f < PixelArt.enemy2_index("act", 0), "vicino allunga le mani")
		e.stolen = 0
		e.target_id = 0
		w.tick += 1
		ThiefView.track(w)
		check_eq(ThiefView.frame(w, e), PixelArt.enemy2_index("act", 0), "afferra")
		for t in 300:
			w.tick += 1
			e.px = e.x
			e.x -= 0.5
			ThiefView.track(w)
		check_eq(ThiefView.frame(w, e), -1, "poi scappa")
		check_eq(ThiefView.face(e), -1, "guarda dove corre")
		check(ThiefView._drops.size() > 5 and ThiefView._drops.size() <= ThiefView.DROP_MAX, "lascia una scia limitata")
	check(not ThiefView.is_thief(_world("tuba").enemies[0]), "la Tuba no")


## Vita in più solo a chi ha la zona dei colpi, secondo il bioma; il corpo e i dati di TS non cambiano.
func test_vita_in_piu() -> void:
	var w := World.new("COLPI", {"mode": "sandbox"})
	check_eq(GameData.HURT_HP.size(), GameData.BIOMES.size(), "un valore per bioma")
	w.biome_index = 0
	check(is_equal_approx(HurtBox.hp_mult(w, GameData.ENEMIES.sordina), 1.10), "Navata")
	w.biome_index = 1
	check(is_equal_approx(HurtBox.hp_mult(w, GameData.ENEMIES.tuba), 1.25), "Canneto")
	w.biome_index = 2
	check(is_equal_approx(HurtBox.hp_mult(w, GameData.ENEMIES.censore), 1.25), "Biblioteca")
	for id in GameData.ENEMIES:
		if not GameData.HURT.has(id):
			check_eq(HurtBox.hp_mult(w, GameData.ENEMIES[id]), 1.0, "%s senza zona" % id)


## I boss rifatti dal Canneto in poi hanno la zona sul busto, e la loro vita non sale per questo.
func test_boss_con_la_zona() -> void:
	for id in GameData.BOSSES:
		check_eq(GameData.HURT.has(id), id in ["ottonaio", "trombettiere", "timpanista", "fanfara", "bibliotecario", "rilegatore", "palinsesto", "amanuense", "indice", "campanone", "contrappeso", "carillonista", "orologio", "scampanio", "silenzio", "prima_voce"], "zona di %s" % id)
	var w := World.new("COLPI", {"mode": "sandbox", "biome": 1})
	var e := EnemySys.create(w, GameData.BOSSES.ottonaio.enemy, 240, 140)
	check_eq(e.hurt_up, 20.0, "altezza della zona")
	check_eq(HurtBox.hp_mult(w, e.def), 1.0, "niente vita in più")
