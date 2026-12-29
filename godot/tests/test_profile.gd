extends SimCase
## G5: porting di tests/profile.test.ts (i casi che test_meta non copre già con i vettori TS): salvataggio
## su disco, migrazioni e valori rovinati, esportazione, Echi da una run vera, Sagrato (parlare, Portale,
## personaggi solidi), dialoghi, sblocchi e pool, personaggi e Arrangiamenti, testi in entrambe le lingue.
## Il caso "eredita lo Strumento di M3" della versione browser (localStorage) qui non esiste: al suo posto,
## un file mancante o rovinato dà un profilo nuovo.

const TP := "user://test_profile.json"


func _clean() -> void:
	for f in [TP, TP + ".tmp", TP + ".bak", TP + ".rovinato"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _langs() -> Array:
	return [GameData._strings.it, GameData._strings.en]


func _quick_death(seed_text: String) -> Dictionary:
	return World.new(seed_text, {"unlocks": []}).run_result("dead")


# ─── Profilo e salvataggi ──────────────────────────────────────────────

func test_ricarica_identica() -> void:
	_clean()
	var p := Profile.new_profile(123)
	p.echi = 42
	p.unlocks.append("arrangiamento_x")
	p.settings.lang = "en"
	check(Profile.save_profile(p, TP), "salvato")
	check_same(Profile.load_profile(TP, 999), p, "quello che salvo è quello che ricarico")
	_clean()


func test_file_mancante_o_rovinato() -> void:
	_clean()
	var p := Profile.load_profile(TP, 5)
	check_eq(int(p.version), Profile.PROFILE_VERSION, "ultima versione")
	check_eq(int(p.created), 5, "creato adesso")
	var f := FileAccess.open(TP, FileAccess.WRITE)
	f.store_string("{non è json")
	f.close()
	check_eq(int(Profile.load_profile(TP, 7).created), 7, "file rovinato: profilo nuovo")
	check_eq(Profile.load_status, "lost", "e chi gioca viene avvisato")
	check_eq(FileAccess.get_file_as_string(TP + ".rovinato"), "{non è json", "il file rovinato si conserva")
	_clean()


func _write(text: String) -> void:
	var f := FileAccess.open(TP, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_riprende_dalla_copia() -> void:
	_clean()
	var p := Profile.new_profile(1)
	p.echi = 10
	Profile.save_profile(p, TP)
	p.echi = 20
	Profile.save_profile(p, TP)
	_write(FileAccess.get_file_as_string(TP).left(40))
	var q := Profile.load_profile(TP)
	check_eq(int(q.echi), 10, "file troncato: vale la copia")
	check_eq(Profile.load_status, "backup", "avviso")
	Profile.save_profile(q, TP)
	check_eq(int(Profile.read_dict(TP + ".bak").echi), 10, "il file rovinato non sostituisce la copia buona")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TP))
	check_eq(int(Profile.load_profile(TP).echi), 10, "interruzione fra i due cambi di nome: vale la copia")
	_clean()


func test_versione_futura_dal_disco() -> void:
	_clean()
	var p := Profile.new_profile(1)
	Profile.save_profile(p, TP)
	p.version = Profile.PROFILE_VERSION + 1
	Profile.save_profile(p, TP)
	Profile.load_profile(TP)
	check_eq(Profile.load_status, "future", "non si ripiega sulla copia vecchia")
	_clean()


func test_migra_la_versione_1() -> void:
	var p = Profile.migrate({"version": 1, "echi": 10, "runs": 3, "unlocks": ["a"], "seen": {"relics": ["candela"]}, "settings": {"lang": "en"}})
	check_eq(int(p.version), Profile.PROFILE_VERSION, "versione")
	check_eq(int(p.echi), 10, "Echi")
	check_eq(int(p.runs), 3, "run")
	check_same(p.history, [], "storico vuoto")
	check_same(p.killedBy, {}, "uccisori vuoti")
	check_same(p.seen.relics, ["candela"], "reliquie viste")
	check_same(p.seen.enemies, [], "nemici visti")
	check_eq(p.settings.lang, "en", "lingua")
	check(float(p.settings.volume) > 0, "volume")


func test_valori_rovinati_e_versione_futura() -> void:
	var p = Profile.migrate({"version": Profile.PROFILE_VERSION, "echi": -5, "runs": "tante", "unlocks": "x"})
	check_eq(int(p.echi), 0, "Echi negativi → 0")
	check_eq(int(p.runs), 0, "run non numeriche → 0")
	check_same(p.unlocks, [], "sblocchi non lista → vuoti")
	check(Profile.migrate({"version": Profile.PROFILE_VERSION + 1}) == null, "versione futura rifiutata")


func test_esporta_e_reimporta() -> void:
	var p := Profile.new_profile(1)
	p.echi = 77
	p.seen.bosses.append("organaro")
	p.history.append({"seed": "ÀÈ", "weapon": "arco", "character": "corifea", "outcome": "dead", "biome": 1, "rooms": 9, "ticks": 100, "echi": 20, "killedBy": "tromba"})
	var s := Profile.export_profile(p)
	check(s.begins_with("CANONE%d." % Profile.PROFILE_VERSION), "prefisso")
	check_same(Profile.import_profile("  %s\n" % s), p, "reimportato identico")
	var broken := s.substr(0, 20) + ("B" if s[20] == "A" else "A") + s.substr(21)
	check(Profile.import_profile(broken) == null, "stringa rovinata rifiutata")
	check(Profile.import_profile("ciao") == null, "stringa a caso rifiutata")


func test_run_vera_echi_e_uccisore() -> void:
	var w := World.new("PROFILO", {"weapon": "arco"})
	idle(w, 300, 0)
	spawn(w, "sordina", w.player.x + 20, w.player.y)
	w.player.hp = 1
	w.player.invuln = 0
	for i in 2000:
		if w.phase == "dead":
			break
		w.step(InputFrame.new())
	check_eq(w.phase, "dead", "morta")
	var r := w.run_result("dead")
	check(r.killedBy != null and r.killedBy != "", "chi ti ha ucciso")
	check(r.enemies.size() > 0, "nemici visti")
	check_same(r.biomeIds, ["navata"], "biomi")
	var res := Profile.apply_run(Profile.new_profile(), r)
	var p: Dictionary = res.profile
	check_eq(res.echi, Profile.echi_for(r), "Echi")
	check(res.echi > 0, "Echi guadagnati")
	check_eq(int(p.runs), 1, "run")
	check_eq(int(p.deaths), 1, "morti")
	check_eq(int(p.echi), res.echi, "Echi nel profilo")
	check_eq(int(p.killedBy[r.killedBy]), 1, "uccisore contato")
	check_eq(int(p.weaponRuns.arco), 1, "run con l'Arco")
	check_eq(p.history[0].seed, "PROFILO", "storico")
	check_eq(p.seen.enemies.size(), r.enemies.size(), "nemici nel codex")


func test_echi_premiano_il_progresso() -> void:
	var base := {"seed": "s", "weapon": "arco", "character": "corifea", "biomeIds": [], "ticks": 0, "kills": 0, "killedBy": null, "enemies": [], "relics": [], "events": []}
	var mk := func(over: Dictionary) -> int:
		var r := base.duplicate(true)
		r.merge(over, true)
		return Profile.echi_for(r)
	var few: int = mk.call({"outcome": "dead", "biomeIndex": 0, "roomsCleared": 3, "bosses": [], "minibosses": []})
	var boss: int = mk.call({"outcome": "dead", "biomeIndex": 1, "roomsCleared": 10, "bosses": ["organaro"], "minibosses": ["sagrestano"]})
	var win: int = mk.call({"outcome": "victory", "biomeIndex": 4, "roomsCleared": 36, "bosses": ["a", "b", "c", "d", "e"], "minibosses": ["m", "n", "o", "p"]})
	var quit: int = mk.call({"outcome": "abandon", "biomeIndex": 1, "roomsCleared": 10, "bosses": ["organaro"], "minibosses": ["sagrestano"]})
	check(few < boss, "stanze < boss (%d, %d)" % [few, boss])
	check(boss < win, "boss < vittoria (%d, %d)" % [boss, win])
	check(quit < boss, "abbandonare dimezza (%d, %d)" % [quit, boss])


# ─── Sagrato e dialoghi ────────────────────────────────────────────────

func test_sagrato_parlare_e_portale() -> void:
	var w := World.new("SAGRATO", {"mode": "hub"})
	check_eq(w.mode, "hub", "Sagrato")
	check(w.enemies.all(func(e): return e.def.ai == "dummy"), "niente nemici, solo i manichini")
	var n: Dictionary = GameData.HUB.HUB_NPCS.filter(func(x): return x.id == "liutaio")[0]
	w.player.x = n.x + 14
	w.player.px = w.player.x
	w.player.y = n.y
	w.player.py = w.player.y
	w.step(frame({"interactPressed": true}))
	check(w.events.any(func(e): return e.type == "talk" and e.npc == "liutaio"), "E vicino al Liutaio fa parlare")
	w.events.clear()
	var pt: Dictionary = GameData.HUB.HUB_PORTAL
	w.player.x = pt.x
	w.player.px = pt.x
	w.player.y = pt.y + 8
	w.player.py = w.player.y
	w.step(frame({"interactPressed": true}))
	check(w.descending, "E sul Portale: l'eroe si immerge")
	idle(w, World.DESCEND_TICKS)
	check(w.events.any(func(e): return e.type == "hubPortal"), "e la run parte")


func test_personaggi_solidi() -> void:
	var w := World.new("SAGRATO", {"mode": "hub"})
	var n: Dictionary = GameData.HUB.HUB_NPCS[0]
	w.player.x = n.x
	w.player.px = n.x
	w.player.y = n.y + 30
	w.player.py = w.player.y
	for i in 90:
		w.step(frame({"moveY": -1.0}))
	check(Vector2(w.player.x - n.x, w.player.y - n.y).length() > 6, "non ci si passa attraverso")


func test_presentazione_una_volta() -> void:
	var p := Profile.new_profile()
	p.returns = Profile.all_returned()
	# Coi fogli già letti: se no l'Archivista ne ha uno da dare (test_fogli).
	p.pages = Pages.missing(p)
	for n in GameData.HUB.HUB_NPCS:
		var first = Dialogue.pick_conversation(n.id, p)
		check_eq(first.id, "%s_intro" % n.id, "%s: prima la presentazione" % n.id)
		p = Dialogue.mark_heard(p, first.id)
		check_eq(Dialogue.pick_conversation(n.id, p).id, "%s_idle" % n.id, "%s: poi la battuta di riserva" % n.id)


func test_battute_in_entrambe_le_lingue() -> void:
	var npcs: Array = GameData.HUB.HUB_NPCS.map(func(n): return n.id)
	for c in GameData.CONVERSATIONS:
		check(npcs.has(c.npc), "%s: personaggio vero" % c.id)
		for lang in _langs():
			for i in range(1, int(c.lines) + 1):
				check(lang.get("dlg.%s.%d" % [c.id, i], "") != "", "%s.%d" % [c.id, i])
	for n in npcs:
		check(GameData.CONVERSATIONS.any(func(c): return c.npc == n and not c.get("once", false)), "%s: battuta di riserva" % n)
	var total := 0
	for c in GameData.CONVERSATIONS:
		total += int(c.lines)
	check(total >= 200, "almeno 200 battute (%d)" % total)
	for lang in _langs():
		check_eq(lang.keys().filter(func(k): return k.begins_with("dlg.")).size(), total, "tutte le battute e solo quelle")


func test_condizioni_puntano_a_dati_veri() -> void:
	var who := func(id: String) -> bool: return GameData.ENEMIES.has(id) or GameData.BOSSES.has(id)
	var conv_ids: Array = GameData.CONVERSATIONS.map(func(c): return c.id)
	for c in GameData.CONVERSATIONS:
		var w = c.get("when")
		if w == null:
			continue
		if w.has("killedBy"):
			check(who.call(w.killedBy), "%s killedBy" % c.id)
		if w.has("lastKilledBy"):
			check(who.call(w.lastKilledBy), "%s lastKilledBy" % c.id)
		if w.has("bossKilled"):
			check(GameData.BOSSES.has(w.bossKilled), "%s bossKilled" % c.id)
		if w.has("seenBiome"):
			check(GameData.BIOMES.any(func(b): return b.id == w.seenBiome), "%s seenBiome" % c.id)
		if w.has("unlock"):
			check(GameData.UNLOCK_BY_ID.has(w.unlock), "%s unlock" % c.id)
		if w.has("weaponUsed"):
			check(GameData.WEAPON_IDS.has(w.weaponUsed), "%s weapon" % c.id)
		for k in ["here", "away"]:
			check(not w.has(k) or Profile.RETURNS.has(w[k]), "%s %s" % [c.id, k])
		if w.has("after"):
			check(conv_ids.has(w.after), "%s after" % c.id)


func test_il_maestro_parla_dell_organaro() -> void:
	var r := _quick_death("DIALOGO")
	r.killedBy = "organaro"
	var p: Dictionary = Profile.apply_run(Profile.new_profile(), r).profile
	p = Dialogue.mark_heard(p, "maestro_intro")
	p = Dialogue.mark_heard(p, "maestro_first_death")
	check_eq(Dialogue.pick_conversation("maestro", p).id, "maestro_killed_organaro", "il Maestro ne parla per primo")


func test_trama_dell_eco_in_ordine() -> void:
	var p := Profile.new_profile()
	p.runs = 30
	p.wins = 5
	p.seen.biomes = ["navata", "canneto", "biblioteca", "campanile", "silenzio"]
	var order := []
	for i in 12:
		var c = Dialogue.pick_conversation("eco", p)
		if not c.get("once", false):
			break
		order.append(c.id)
		p = Dialogue.mark_heard(p, c.id)
	var chain := ["eco_intro", "eco_2", "eco_3", "eco_4", "eco_5", "eco_6", "eco_7", "eco_8", "eco_9"]
	check_same(order.filter(func(id): return chain.has(id)), chain, "la trama si svela in ordine")


func test_frammenti_di_lore() -> void:
	var p := Profile.new_profile()
	check_same(Dialogue.grant_lore(p).found, [], "niente all'inizio")
	p = Profile.apply_run(p, _quick_death("DIALOGO")).profile
	var first := Dialogue.grant_lore(p)
	check_same(first.found, ["cattedrale"], "prima run: la cattedrale")
	p = first.profile
	check_same(Dialogue.grant_lore(p).found, [], "non si ripete")
	p.bossKills = {"organaro": 1}
	p.seen.biomes.append("canneto")
	var found: Array = Dialogue.grant_lore(p).found
	found.sort()
	check_same(found, ["canneto", "organaro"], "arrivano quando le condizioni sono vere")


func test_testi_del_codex() -> void:
	for lang in _langs():
		for l in GameData.LORE:
			check(lang.get("lore.%s.title" % l.id, "") != "", "lore %s titolo" % l.id)
			check(lang.get("lore.%s.text" % l.id, "") != "", "lore %s testo" % l.id)
		for b in GameData.BIOMES:
			check(lang.get("biome.%s.desc" % b.id, "") != "", "bioma %s" % b.id)
		for e in GameData.ENEMIES.values():
			check(lang.get("role." + e.ai, "") != "", "ruolo %s" % e.ai)


# ─── Sblocchi ──────────────────────────────────────────────────────────

func test_prime_dieci_run_sbloccano() -> void:
	var p := Profile.new_profile()
	var got := []
	for i in 10:
		var r := Profile.apply_run(p, _quick_death("DEBUTTO%d" % i))
		var d := Unlocks.grant_debut(r.profile)
		check(d.unlocked != "", "run %d sblocca qualcosa" % (i + 1))
		check(not got.has(d.unlocked), "run %d: niente ripetizioni" % (i + 1))
		got.append(d.unlocked)
		p = d.profile
	check_eq(int(p.runs), 10, "dieci run")
	check_eq(p.unlocks.size(), 10, "dieci sblocchi")


func test_scala_salta_il_comprato() -> void:
	var ladder: Array = GameData._module("secrets_gd").DEBUT_LADDER
	var p := Profile.new_profile()
	p.echi = 1000
	p = Unlocks.buy_unlock(p, ladder[0])
	check_eq(Unlocks.grant_debut(p).unlocked, ladder[1], "salta il primo, già comprato")


func test_pool_di_base_e_pacchetti() -> void:
	var packs: Dictionary = GameData._module("unlocks").RELIC_PACKS
	var fresh := MetaConfig.from_unlocks([])
	var packed := 0
	for ids in packs.values():
		packed += (ids as Array).size()
	check_eq(fresh.lockedRelics.size(), packed, "reliquie dei pacchetti chiuse")
	check_eq(packed, 57, "50 reliquie nei pacchetti più i 7 Duetti")
	check(fresh.lockedRelics.has("saetta"), "niente Duetti")
	check_eq(fresh.lockedPartiture.size(), 4, "quattro Partiture chiuse")
	var all := MetaConfig.from_unlocks(GameData.UNLOCKS.map(func(u): return u.id))
	check_eq(all.lockedRelics.size(), 0, "tutto aperto")
	check(not all.lockedRelics.has("saetta"), "Duetti aperti")
	var w := World.new("POOL", {"unlocks": []})
	var rng := Rng.new(7)
	for i in 300:
		var id = Inventory.pick_relic(w, rng)
		if id != null:
			check(not fresh.lockedRelics.has(id), "reliquia chiusa pescata: %s" % id)


func test_potere_e_borsellino() -> void:
	var base := World.new("POTERE", {"unlocks": []})
	var strong := World.new("POTERE", {"unlocks": ["power_hp_1", "power_hp_2", "power_hp_3", "start_notes"]})
	check_eq(int(strong.player.max_hp - base.player.max_hp), 15, "vita +15")
	check_eq(strong.player.hp, strong.player.max_hp, "vita piena")
	check_eq(strong.notes - base.notes, 30, "Note +30")


func test_organo_vende_con_i_prerequisiti() -> void:
	var p := Profile.new_profile()
	p.echi = 70
	check(Unlocks.buy_unlock(p, "arr_arco_arpa") == null, "troppo caro")
	check(Unlocks.buy_unlock(p, "relics_leggendarie") == null, "prerequisiti mancanti")
	check(not Unlocks.shop_list(p).any(func(u): return u.id == "arr_arco_arpa"), "non in vetrina")
	var q = Unlocks.buy_unlock(p, "relics_ottone")
	check_eq(int(q.echi), 30, "Echi spesi")
	check(q.unlocks.has("relics_ottone"), "comprato")
	check(Unlocks.buy_unlock(q, "relics_ottone") == null, "non si ricompra")
	q.echi = 1000
	check(Unlocks.shop_list(q).any(func(u): return u.id == "relics_rare_1"), "prerequisito soddisfatto")


func test_sblocchi_con_testi_e_dati_veri() -> void:
	var u_mod: Dictionary = GameData._module("unlocks")
	for u in GameData.UNLOCKS:
		for lang in _langs():
			check(lang.get("unlock.%s.name" % u.id, "") != "", "%s nome" % u.id)
			check(lang.get("unlock.%s.desc" % u.id, "") != "", "%s descrizione" % u.id)
		for r in u.get("requires", []):
			check(GameData.UNLOCK_BY_ID.has(r), "%s -> %s" % [u.id, r])
	var ladder: Array = GameData._module("secrets_gd").DEBUT_LADDER
	check_eq(ladder.size(), 10, "scala di dieci")
	for id in ladder:
		check(GameData.UNLOCK_BY_ID.has(id), id)
	for ids in u_mod.RELIC_PACKS.values():
		for id in ids:
			check(GameData.RELICS.any(func(r): return r.id == id), "%s è nel pool" % id)


# ─── Personaggi e Arrangiamenti ────────────────────────────────────────

func test_personaggi_e_arrangiamenti_validi() -> void:
	for c in GameData.CHARACTERS:
		if c.get("unlock") != null:
			check(GameData.UNLOCK_BY_ID.has(c.unlock) or c.get("secret", false), c.id)
	for a in GameData.ARRANGEMENTS:
		if a.get("unlock") != null:
			check(GameData.UNLOCK_BY_ID.has(a.unlock), a.id)
		check_eq(GameData.arranged_weapon(a.weapon, a.id).id, a.weapon, "%s resta del suo Strumento" % a.id)
	check_eq(GameData.CHARACTERS.size(), 8, "sei personaggi e due segreti")
	check_eq(GameData.ARRANGEMENTS.size(), 12, "dodici Arrangiamenti")


func test_solista_e_gemella() -> void:
	var base := World.new("PG", {"unlocks": []})
	var solo := World.new("PG", {"character": "solista", "unlocks": []})
	var twin := World.new("PG", {"character": "gemella", "unlocks": []})
	check_eq(solo.voices.size(), 0, "il Solista non ha Voci")
	check(absf(solo.stats.damage - base.stats.damage * 2) < 0.01, "danno doppio")
	check_eq(twin.voices.size(), 2, "la Gemella ne ha due")
	check_eq(int(twin.player.max_hp), int(base.player.max_hp) - 30, "e meno vita")


func test_organista() -> void:
	var w := World.new("ORGANISTA", {"character": "organista"})
	check_eq(w.relics.size(), 1, "una reliquia")
	check(GameData.relic_timbri(w.relics[0]).has("organo"), "dell'Organo")
	check_eq(GameData.RELIC_BY_ID[w.relics[0]].rarity, "common", "comune")
	check(w.partitura != null and w.partitura != "", "e una Partitura")


func test_rintocco_del_campanaro() -> void:
	var w := World.new("CAMPANARO", {"character": "campanaro"})
	check_eq(w.tolls.size(), 1, "un rintocco")
	var e := spawn(w, "tomo", w.player.x + 40, w.player.y)
	var hp0 := w.player.hp
	for i in 40:
		w.step(InputFrame.new())
		e.x = w.player.x + 40
		e.y = w.player.y
	check(e.hp < e.max_hp, "ferisce i nemici")
	check_eq(w.player.hp, hp0, "non lui")


func test_voci_della_muta_mirano() -> void:
	var w := World.new("MUTA", {"mode": "sandbox", "character": "muta"})
	w.player.invuln = FOREVER
	var e := spawn(w, "tomo", w.player.x, w.player.y - 60)
	e.hp = 1e6
	e.max_hp = 1e6
	var min_dy := 0.0
	for i in 200:
		w.step(frame({"attackPressed": true, "attackHeld": true, "aimX": 1.0, "aimY": 0.0}) if i % 40 < 2 else InputFrame.new())
		var v: Voice = w.voices[0]
		if v.active and v.ws.act != "":
			min_dy = minf(min_dy, v.ws.dy)
	check(min_dy < -0.5, "la Voce colpisce verso il nemico in alto (dy %.2f)" % min_dy)


func test_arrangiamenti_cambiano_l_arma() -> void:
	check_eq(World.new("A", {"weapon": "diapason", "arrangement": "diapason_doppio"}).weapon.combo.size(), 4, "Diapason doppio: quattro colpi")
	check_eq(int(World.new("A", {"weapon": "campane", "arrangement": "campane_campanone"}).weapon.maxBells), 1, "Campanone: una campana")
	check(World.new("A", {"weapon": "arco", "arrangement": "arco_arpa"}).flags.has("arrowSplit"), "Arpa da concerto: la nota forte si apre in tre")
	check_eq(World.new("A", {"weapon": "arco", "arrangement": "campane_carillon"}).arrangement, "arco_base", "Arrangiamento di un altro Strumento ignorato")


func test_ogni_arrangiamento_col_bot() -> void:
	for a in GameData.ARRANGEMENTS:
		var w := World.new("ARR%s" % a.id, {"weapon": a.weapon, "arrangement": a.id})
		var bot := Bot.new()
		for i in 3600:
			if w.phase == "dead":
				break
			w.step(bot.input(w))
			w.events.clear()
		check(w.kills > 0, "%s: il bot uccide qualcosa in un minuto" % a.id)


## I boss rifatti (bosses_gd.json): la Custode parla di quelli del Canneto e l'Archivista di quelli della Biblioteca,
## dopo una sconfitta e dopo una vittoria, mini-boss compresi.
func test_battute_sui_boss_rifatti() -> void:
	var told := {
		"custode": ["trombettiere", "timpanista", "fanfara", "ottonaio", "ventilabro"],
		"archivista": ["rilegatore", "amanuense", "bibliotecario", "palinsesto", "indice"],
		"campanara": ["contrappeso", "carillonista", "campanone", "orologio", "scampanio"],
	}
	for npc: String in told:
		for id: String in told[npc]:
			var mini: bool = GameData.BOSSES[id].get("mini", false)
			var w := World.new("CUSTODE", {"unlocks": []})
			w.last_damage_by = id
			var lost: Dictionary = Profile.apply_run(_heard(npc), w.run_result("dead")).profile
			check_eq(Dialogue.pick_conversation(npc, lost).id, "%s_killed_%s" % [npc, id], "consiglio dopo la sconfitta")
			w = World.new("CUSTODE", {"unlocks": []})
			(w.minibosses_killed if mini else w.bosses_killed).append(id)
			var won: Dictionary = Profile.apply_run(_heard(npc), w.run_result("abandon")).profile
			check_eq(int(won.bossKills.get(id, 0)), 1, "%s contato nel codex" % id)
			check_eq(Dialogue.pick_conversation(npc, won).id, "%s_beat_%s" % [npc, id], "dopo la vittoria")


## Un profilo col Sagrato pieno che ha già sentito tutto, tranne le battute di un personaggio sui boss.
func _heard(npc: String) -> Dictionary:
	var p := Profile.new_profile()
	p.returns = Profile.all_returned()
	for c in GameData.CONVERSATIONS:
		if c.get("once", false) and not (c.id.begins_with("%s_killed_" % npc) or c.id.begins_with("%s_beat_" % npc)):
			p.dialogue.seen.append(c.id)
	return p


## Lo Schedario non ha più il nome del personaggio del Sagrato, e gli originali sono cancellati, non bruciati.
func test_nomi_e_storia_della_biblioteca() -> void:
	for lang in _langs():
		check(lang["enemy.archivista"] != "" and not String(lang["npc.archivista"]).contains(lang["enemy.archivista"]), "nome diverso dall'Archivista")
		check(not String(lang["dlg.maestro_biblioteca.2"]).contains("bruciat") and not String(lang["dlg.maestro_biblioteca.2"]).contains("burn"), "originali cancellati")
		for id in ["rilegatore", "amanuense", "palinsesto", "indice"]:
			check(lang.get("boss.%s.codex" % id, "") != "", "%s: pagina del codex" % id)


## Il nemico non si chiama più come il Campanaro, il personaggio giocabile. Il Campanone ha già il suo frammento.
func test_nomi_e_storia_del_campanile() -> void:
	for lang in _langs():
		for key in ["unlock.char_campanaro.name", "npc.campanara"]:
			check(not String(lang[key]).to_lower().contains(String(lang["enemy.campanaro"]).to_lower()), "nome diverso da %s" % key)
		for id in ["contrappeso", "carillonista", "orologio", "scampanio"]:
			check(lang.get("boss.%s.codex" % id, "") != "", "%s: pagina del codex" % id)


## L'Organaro ha già il suo frammento.
func test_storia_dei_boss_della_navata() -> void:
	for lang in _langs():
		for id in ["acquasantiera", "corale", "sagrestano", "cantoria"]:
			check(lang.get("boss.%s.codex" % id, "") != "", "%s: pagina del codex" % id)


## L'Eco spiega le regole del Silenzio e della Prima Voce dopo una sconfitta, e sono boss che non si «sconfiggono».
func test_battute_e_codex_del_silenzio() -> void:
	var p := _heard("eco")
	var said := []
	for id in ["silenzio", "silenzio", "prima_voce"]:
		var w := World.new("ECO", {"unlocks": []})
		w.last_damage_by = id
		p = Profile.apply_run(p, w.run_result("dead")).profile
		var c: Dictionary = Dialogue.pick_conversation("eco", p)
		said.append(c.id)
		p = Dialogue.mark_heard(p, c.id)
	check_eq(said, ["eco_killed_silenzio", "eco_killed_silenzio_ancora", "eco_killed_prima_voce"], "una regola per ogni sconfitta")
	p.secrets = Hidden.GIFTS.keys()  # Senza stanze nascoste da trovare non ha indizi da dare.
	check_eq(Dialogue.pick_conversation("eco", p).id, "eco_idle", "poi basta")
	var ids: Array = GameData.CONVERSATIONS.map(func(c): return c.id)
	for id in ids:
		check_eq(ids.count(id), 1, "%s: una sola volta" % id)
	for lang in _langs():
		for id in ["silenzio", "prima_voce"]:
			check(lang.get("boss.%s.codex" % id, "") != "", "%s: pagina del codex" % id)
			check(String(lang.get("boss.%s.count" % id, "")).contains("{n}"), "%s: il suo conto" % id)


func test_battute_nel_riquadro() -> void:
	for lang in _langs():
		for c in GameData.CONVERSATIONS:
			for i in range(1, int(c.lines) + 1):
				var n: int = PixelArt.wrap(lang["dlg.%s.%d" % [c.id, i]], 328).size()
				check(n <= 6, "%s.%d: %d righe" % [c.id, i, n])
