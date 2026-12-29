extends SimCase
## I due personaggi segreti (docs/plan/segreti.md §4): l'Amanuense e la Prima Voce. Imprese, regole, Leggio, codici e sfide.

const TP := "user://test_segreti_pg_profile.json"
const TR := "user://test_segreti_pg_run.json"
const TWO := ["amanuense", "prima_voce"]


func _feats(w: World) -> Array:
	return w.events.filter(func(e): return e.type == "feat").map(func(e): return e.id)


func _boss(biome: int, id: String, over := {}) -> World:
	var o := {"biome": biome, "secrets": TWO.duplicate()}
	o.merge(over, true)
	var w := World.new("SEGPG", o)
	var n := w.debug_boss_room()
	n.boss = id
	n.template = MapGen.boss_room(w.biome, id)
	w.enter_node(n)
	return w


func _kill(w: World) -> void:
	w.boss.dead = true
	w.on_boss_death(w.boss)


# ─── Imprese ────────────────────────────────────────────────────────────

func test_amanuense_vuole_due_note() -> void:
	for k in [[0, []], [1, []], [2, ["amanuense"]], [3, ["amanuense"]]]:
		var w := _boss(2, "amanuense")
		w.boss.boss.given = k[0]
		_kill(w)
		check_eq(_feats(w), k[1], "%d note" % k[0])
		check_eq(w.boss.boss.pen, k[0] >= 2, "la penna, con %d note" % k[0])


## Il Canto vero: si colpisce solo quando il cerchio si chiude, due volte.
func test_amanuense_due_canti_giocati() -> void:
	var w := _boss(2, "amanuense")
	var A: Dictionary = GameData.BOSSES.amanuense.attacks.canto
	w.boss.hp = w.boss.max_hp * 0.39
	var pens := []
	for t in 60 * 60:
		w.player.invuln = 99
		var b: BossState = w.boss.boss
		w.boss.hp = maxf(w.boss.hp, 500)
		var inp := InputFrame.new()
		inp.aim_x = 1.0
		if b.attack == "canto" and b.rep == 1 and b.at == int(A.windup) + 8 * T.beat_ticks - 1:
			inp.attack_pressed = true
		w.step(inp)
		for e in w.events:
			if e.type == "noteGiven":
				pens.append(e.pen)
		w.events.clear()
		if b.given >= 2:
			break
	check_eq(pens, [false, true], "la seconda nota è quella della penna")
	_kill(w)
	check(_feats(w).has("amanuense"), "trovato")


func test_non_conta_fuori_dalle_run_valide() -> void:
	var w := _boss(2, "amanuense", {"secrets": []})
	w.boss.boss.given = 2
	_kill(w)
	check_eq(_feats(w), [], "sfide, codici, chi ce l'ha già")
	check(not w.boss.boss.pen, "e la penna resta sua")
	w = _boss(2, "amanuense")
	w.loop = 1
	w.boss.boss.given = 2
	_kill(w)
	check_eq(_feats(w), [], "nel Da capo no")


func test_prima_voce_battuta() -> void:
	var w := _boss(4, "prima_voce", {"trueFinal": true})
	_kill(w)
	check_eq(_feats(w), ["prima_voce"], "trovata")
	check(w.true_ending, "ed è il finale vero")
	w = _boss(4, "silenzio", {"trueFinal": true})
	_kill(w)
	check_eq(_feats(w), [], "il Silenzio da solo non basta")


## Le due imprese non cambiano la mappa.
func test_mappa_identica() -> void:
	for b in 5:
		var a := World.new("SEGMAP", {"biome": b})
		var z := World.new("SEGMAP", {"biome": b, "secrets": TWO.duplicate()})
		check_eq(JSON.stringify(a.map), JSON.stringify(z.map), "bioma %d" % b)


# ─── Amanuense ──────────────────────────────────────────────────────────

## In gioco si vedono coi loro disegni, costumi compresi, non con quello della Corifea.
func test_hanno_i_loro_disegni() -> void:
	for id in TWO:
		var v := WorldView.new()
		v.w = World.new("DISEGNO", {"character": id})
		check_eq(v._hero_id(), "char_" + id, id)
		check(PixelArt.has_costume(id, PixelArt.costume_index().ids[0]), "%s: costumi" % id)
		v.free()


func test_amanuense_un_battito_a_meta() -> void:
	var a := World.new("AMA", {})
	var z := World.new("AMA", {"character": "amanuense"})
	check_eq(int(a.stats.echoDelayBeats), 2, "Corifea")
	check_eq(int(z.stats.echoDelayBeats), 1, "Amanuense")
	check(is_equal_approx(z.stats.echoDamage, a.stats.echoDamage / 2), "metà danno")
	check_eq(z.player.max_hp, a.player.max_hp, "stessa vita")
	check_eq(z.voices.size(), 1, "una Voce")


# ─── Prima Voce ─────────────────────────────────────────────────────────

func _pv(weapon: String) -> World:
	var w := World.new("PRIMA", {"character": "prima_voce", "weapon": weapon})
	w.enter_node(w.debug_room("combat"))
	w.enemies.clear()
	w.spawns.clear()
	w.obstacles.clear()
	w.cleared = false
	w.player.x = 240
	w.player.y = 150
	var e := EnemySys.create(w, GameData.HUB_GD.DUMMY, 262.0, 150.0)
	w.enemies.append(e)
	e.hp = 99999
	e.max_hp = 99999
	return w


func _note(w: World, x: float, y: float) -> void:
	var foe := Enemy.new()
	foe.def = {"id": "nota_oro", "radius": GoldNote.RADIUS}
	foe.x = x
	foe.y = y
	w.gold = {"foe": foe, "t": 0, "life": GoldNote.LIFE}


func test_prima_voce_vita() -> void:
	check_eq(int(World.new("PV", {}).player.max_hp) - int(World.new("PV", {"character": "prima_voce"}).player.max_hp), 10, "dieci in meno")


func test_nota_ogni_otto_battiti() -> void:
	var w := _pv("diapason")
	var on := []
	var off := []
	for i in 8 * T.beat_ticks * 3:
		w.player.invuln = 99
		w.step(InputFrame.new())
		for e in w.events:
			if e.type == "goldOn":
				on.append(w.tick)
				check(MathX.hypot(e.x - w.player.x, e.y - w.player.y) < GoldNote.AWAY + 2, "vicino a te")
			elif e.type == "goldOff":
				off.append(w.tick)
		w.events.clear()
	check_eq(on.size(), 3, "tre note in ventiquattro battiti")
	check_eq(on[1] - on[0], 8 * T.beat_ticks, "ogni otto")
	check_eq(off[0] - on[0], GoldNote.LIFE, "poi si spegne")


func test_niente_note_senza_nemici_o_con_altri() -> void:
	var w := _pv("diapason")
	w.enemies.clear()
	w.cleared = true
	var c := _pv("diapason")
	c.flags.erase("goldNote")
	for i in 8 * T.beat_ticks * 2:
		w.step(InputFrame.new())
		c.player.invuln = 99
		c.step(InputFrame.new())
	for x in [w, c]:
		check(not x.events.any(func(e): return e.type == "goldOn"), "nessuna nota")


## Con ogni Strumento: il colpo prende la nota e la Voce lo rifà subito, una volta sola.
func test_risposta_con_tutti_gli_strumenti() -> void:
	for id in GameData.WEAPON_IDS:
		var w := _pv(id)
		for i in 5:
			w.step(InputFrame.new())
		w.events.clear()
		_note(w, 262, 150)
		var ans := -1
		var enc := []
		for i in 60:
			w.player.invuln = 99
			var inp := InputFrame.new()
			inp.aim_x = 1.0
			inp.aim_y = 0.0
			inp.aim_dist = 22.0
			inp.attack_pressed = i == 0
			inp.attack_held = i < (40 if id == "metronomo" else 1)
			w.step(inp)
			for e in w.events:
				if e.type == "goldAnswer":
					ans = i
				elif e.type == "encore":
					enc.append(i)
			w.events.clear()
		check(ans >= 0, "%s: presa" % id)
		check_eq(enc.size(), 1, "%s: una risposta" % id)
		if not enc.is_empty():
			check(enc[0] - ans <= 8, "%s: subito (%d tick)" % [id, enc[0] - ans])
		check(w.gold.is_empty(), "%s: la nota non c'è più" % id)


## Col fendente che prende nota e nemico insieme nasce l'Accordo.
func test_accordo_subito() -> void:
	var w := _pv("diapason")
	for i in 5:
		w.step(InputFrame.new())
	_note(w, 258, 160)
	var before := w.chords
	for i in 14:
		w.player.invuln = 99
		var inp := InputFrame.new()
		inp.aim_x = 1.0
		inp.attack_pressed = i == 0
		w.step(inp)
	check_eq(w.chords - before, 1, "un Accordo entro un quarto di secondo")


func test_le_voci_non_prendono_la_nota() -> void:
	var w := _pv("diapason")
	_note(w, 262, 150)
	Combat.swing_hits(w, 240, 150, 1, 0, w.weapon.combo[0], {}, 0, 0, false, 1.0)
	check(not w.gold.is_empty(), "la Voce passa")
	Combat.swing_hits(w, 240, 150, 1, 0, w.weapon.combo[0], {}, -1, 0, false, 1.0)
	check(w.gold.is_empty(), "tu no")


func test_senza_voci_non_si_rompe() -> void:
	var w := _pv("campane")
	w.set_voice_count(0)
	_note(w, 262, 150)
	GoldNote.struck(w)
	w.step(InputFrame.new())
	check(w.encore_voices.is_empty(), "nessuno risponde")


# ─── Profilo, Leggio, codici, sfide ─────────────────────────────────────

func test_sfide_solo_coi_sei() -> void:
	var day := 1767225600
	var base: Array = GameData._module("characters").CHARACTERS.map(func(c): return c.id)
	var seen := {}
	for i in 365:
		var c: Dictionary = Challenges.daily(day + i * 86400).cfg
		var rng := Rng.new(Rng.hash_string("canone:daily:%s" % c.seed))
		check_eq(c.character, base[rng.int_below(6)], "giorno %d come prima" % i)
		seen[c.character] = true
	check_eq(seen.size(), 6, "tutti e sei")


func test_codici() -> void:
	for i in GameData.CHARACTERS.size():
		var id: String = GameData.CHARACTERS[i].id
		var cfg := {"seed": "PROVA", "character": id, "weapon": "arco", "arrangement": "arco_base", "heat": {}, "pool": []}
		var back = RunCode.decode(RunCode.encode(cfg))
		check_eq(back.character, id, "andata e ritorno")
		check_eq(RunCode.encode(cfg).split("-")[2].substr(0, 1), str(i), "%s: stessa cifra" % id)
		check_eq(RunCode.is_ranked(back, [], true), id == "corifea", "%s: valida solo se è tuo" % id)
		check(RunCode.is_ranked(back, ["char_" + id], true), "%s: trovato, vale" % id)


func test_profilo_del_finale_vero() -> void:
	var p := Profile.new_profile()
	p.endings = ["primo", "vero"]
	check(Profile.migrate(p).unlocks.has("char_prima_voce"), "chi l'ha già battuta ce l'ha")
	p.endings = ["primo"]
	check(not Profile.migrate(p).unlocks.has("char_prima_voce"), "gli altri no")


func test_indizio_dell_amanuense() -> void:
	var p := Profile.new_profile()
	p.runs = 9
	p.history = [{"outcome": "dead", "biome": 2}]
	p.secrets = ["muro", "giro", "ascolta", "ora", "tromba", "nastro"]
	check_eq(Pages.hint(p), "", "mai incontrato")
	p.killedBy = {"amanuense": 1}
	check_eq(Pages.hint(p), "amanuense", "incontrato")
	p.unlocks = ["char_amanuense"]
	check_eq(Pages.hint(p), "", "trovato, basta")


func test_testi_nelle_due_lingue() -> void:
	var texts: Dictionary = GameData._module("secrets_gd").I18N
	for id in TWO:
		for k in ["name", "desc"]:
			for l in ["it", "en"]:
				check(texts[l].has("unlock.char_%s.%s" % [id, k]), "%s %s %s" % [l, id, k])


func _app(unlocks: Array) -> App:
	for f in [TP, TR]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var p := Profile.new_profile(0)
	p.unlocks = unlocks
	Profile.save_profile(p, TP)
	var app := App.new()
	app.profile_path = TP
	app.run_path = TR
	tree.root.add_child(app)
	return app


func test_leggio_solo_se_trovati() -> void:
	for k in [[[], 6], [["char_amanuense"], 7], [["char_amanuense", "char_prima_voce"], 8]]:
		var app := _app(k[0])
		app.open_setup("menu", null)
		var cards: Array = app.screen.choice_rows[0]
		check_eq(cards.size(), k[1], "%d carte" % k[1])
		check(cards[0].position.x >= 16 and cards[-1].position.x + cards[-1].size.x <= 464, "%d: nel pannello" % k[1])
		for c in cards:
			check((PixelArt.text_width(c.short) if c.short != "" else PixelArt.big_width(c.label)) <= c.size.x - 2, "%s ci sta" % c.label)
		check_eq(app.char_seen("prima_voce"), app.char_name("prima_voce") if k[1] == 8 else "???", "nei codici")
		tree.root.remove_child(app)
		app.free()
