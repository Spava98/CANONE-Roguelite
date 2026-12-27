extends SimCase
## I doni diventati oggetti (docs/plan/doni-in-oggetti.md): i Timbri come famiglie di reliquie, le Forme a tre
## oggetti, le stanze dei Timbri, il banco del Timbro nel negozio, i Duetti e la regola "ogni oggetto funziona da solo".

## Reliquie che premiano i nemici Bagnati senza Bagnarli: nella Navata Allagata l'acqua bagna, e bottiglia,
## fiala_d_acqua e trama Bagnano da sole (scheda, §5c).
const WET_PAYOFFS := ["spugna", "sasso_di_fiume", "marea"]


func _sandbox() -> World:
	var w := sandbox("TIMBRI")
	w.player.invuln = FOREVER
	return w


## Stati che una reliquia applica da sola (effetti "status", anche dentro scatti e ritardi).
static func _applied(def: Dictionary) -> Dictionary:
	var out := {}
	var effects := []
	for r in def.get("reactions", []):
		effects.append_array(r.effects)
	if def.get("dashStrike") != null:
		effects.append_array(def.dashStrike.effects)
	while not effects.is_empty():
		var e: Dictionary = effects.pop_back()
		if e.do == "status":
			out[e.status] = true
		effects.append_array(e.get("effects", []))
	return out


## Stati da cui una reliquia dipende: premi e condizioni sui nemici che li hanno.
static func _needed(def: Dictionary) -> Dictionary:
	var out := {}
	var conds := []
	for m in def.get("mods", []):
		if m.has("when"):
			conds.append(m.when)
	for r in def.get("reactions", []):
		if r.has("cond"):
			conds.append(r.cond)
	for c in conds:
		var ts = c.get("targetStatus")
		for s in (ts if ts is Array else ([ts] if ts != null else [])):
			out[s] = true
	return out


func test_ogni_oggetto_che_premia_uno_stato_lo_applica() -> void:
	for r in GameData.RELICS + GameData.UNIQUE_RELICS:
		if WET_PAYOFFS.has(r.id):
			continue
		var has := _applied(r)
		for s in _needed(r):
			check(has.has(s), "%s premia %s ma non lo applica" % [r.id, s])


func test_niente_piu_doni() -> void:
	check(not FileAccess.file_exists("res://data/json/boons.json"), "boons.json tolto")
	check_eq(GameData.RELICS.size(), 172, "172 reliquie nel pool")
	for id in ["cuscinetto", "sale_amaro", "zolfanello", "scintilla", "sbarra"]:
		check(not GameData.RELIC_BY_ID.has(id), "%s tolta" % id)
	for r in GameData.ALL_RELICS:
		check(GameData.t("relic.%s.name" % r.id) != "relic.%s.name" % r.id, "nome di %s" % r.id)
		check(GameData.t("relic.%s.desc" % r.id) != "relic.%s.desc" % r.id, "descrizione di %s" % r.id)
	for t in GameData.TIMBRO_IDS:
		check(GameData.relics_of_timbro(t).size() >= 8, "famiglia %s abbastanza grande" % t)
		check(GameData.t("form.%s.name" % t) != "form.%s.name" % t, "nome della Forma %s" % t)


func test_icona_per_ogni_reliquia() -> void:
	var keys: Dictionary = PixelArt._anim_index("items").keys
	for r in GameData.ALL_RELICS:
		check(keys.has("relic:" + r.id), "icona di %s" % r.id)
	for t in GameData.TIMBRO_IDS:
		check(keys.has("cat:forma:" + t), "icona della Forma %s" % t)
	check(not keys.keys().any(func(k): return String(k).begins_with("boon:")), "nessuna icona di dono")


func test_forma_al_terzo_oggetto() -> void:
	var w := _sandbox()
	w.add_relic("squillo")
	w.add_relic("fiammata")
	check(w.forms.is_empty(), "due oggetti non bastano")
	var burn := float(w.stats.burnDamage)
	w.events.clear()
	w.add_relic("tromba_di_guerra")
	check_eq(w.forms, ["ottoni"], "Fanfara")
	check_eq(of_type(w.events, "formGain").size(), 1, "evento della Forma")
	check_close(w.stats.burnDamage, burn * 1.5, "Bruciatura +50%")
	check(w.sources.any(func(s): return s.kind == "form" and s.id == "fanfara"), "fonte della Forma")


func test_duetto_conta_per_due_timbri() -> void:
	var w := _sandbox()
	var voices := w.voices.size()
	w.add_relic("canto")
	w.add_relic("pila")
	w.add_relic("inno")
	check_eq(Inventory.timbro_counts(w.relics), {"coro": 2, "organo": 2}, "Inno conta per Coro e Organo")
	w.add_relic("salmodia")
	check_eq(w.forms, ["coro"], "Cappella")
	check_eq(w.voices.size(), voices + 1, "+1 Voce")


func test_la_forma_resta() -> void:
	var w := _sandbox()
	for id in ["pizzicato", "arcata", "spiccato"]:
		w.add_relic(id)
	w.relics = w.relics.filter(func(id): return id != "arcata")
	Inventory.rebuild_sources(w)
	check_eq(w.forms, ["archi"], "persa una reliquia, la Forma resta")


func test_orchestra_conta_le_famiglie() -> void:
	var w := _sandbox()
	w.add_relic("orchestra")
	var base := w.voices.size()
	w.add_relic("candela")
	w.add_relic("saetta")
	check_eq(w.timbri, 2, "Ottoni e Organo")
	check_eq(w.voices.size(), base + 2, "+1 Voce per Timbro")


func test_pick_relic_nella_famiglia() -> void:
	var w := _sandbox()
	var rng := Rng.new(11)
	for i in 60:
		var id = Inventory.pick_relic(w, rng, [], null, "legni")
		check(GameData.relic_timbri(id).has("legni"), "%s è dei Legni" % id)
		check(GameData.RELIC_BY_ID[id].rarity != "legendary", "le famiglie non hanno leggendarie")
	# Famiglia esaurita: una reliquia qualsiasi.
	for r in GameData.relics_of_timbro("percussioni"):
		w.relics.append(r.id)
	var other = Inventory.pick_relic(w, rng, [], null, "percussioni")
	check(other != null and not GameData.relic_timbri(other).has("percussioni"), "fuori dalla famiglia esaurita")


func test_stanza_del_timbro() -> void:
	var w := World.new("STANZE")
	var node = null
	for n in w.map.nodes:
		if n.reward == "timbro" and (n.kind == "combat" or n.kind == "start"):
			node = n
			break
	check(node != null, "una stanza del Timbro")
	if node == null:
		return
	check(node.timbro != null, "col suo Timbro")
	w.node = node
	w.pickups.clear()
	w._spawn_reward()
	var pk: Dictionary = w.pickups.filter(func(p): return p.kind == "relic")[0]
	check(GameData.relic_timbri(pk.relic).has(node.timbro), "reliquia della famiglia")
	check_eq(pk.timbro, node.timbro, "col colore del Timbro")


func test_banco_del_timbro_nel_negozio() -> void:
	for s in 6:
		var w := World.new("NEGOZIO%d" % s)
		w.enter_node(w.debug_room("shop"))
		check_eq(w.pedestals.map(func(p): return p.kind), ["relic", "relic", "heal", "key", "reroll"], "due reliquie, cura, chiavi, cambio merce")
		var ped: Dictionary = w.pedestals[1]
		check(ped.kind == "relic" and ped.timbro != null, "banco del Timbro")
		check(GameData.relic_timbri(ped.relic).has(ped.timbro), "reliquia della famiglia")
		check(ped.relic != w.pedestals[0].relic, "diversa dall'altra")


func test_organista_e_stanza_iniziale() -> void:
	var w := World.new("INIZIO", {"character": "organista"})
	check(GameData.relic_timbri(w.relics[0]).has("organo"), "reliquia dell'Organo")
	check_eq(w.map.nodes[0].reward, "timbro", "la prima stanza dà una reliquia di un Timbro")


func test_al_massimo_due_forme() -> void:
	var w := _sandbox()
	for t in ["ottoni", "archi", "legni"]:
		for r in GameData.relics_of_timbro(t).filter(func(q): return not q.has("timbri")).slice(0, 3):
			w.add_relic(r.id)
	check_eq(w.forms, ["ottoni", "archi"], "la terza Forma non arriva")
	check_eq(w.sources.filter(func(s): return s.kind == "form").size(), 2, "due fonti di Forma")


## Bilanciamento (docs/plan/bilanciamento-stanze.md): gli oggetti vengono dalle stanze speciali.
func test_oggetti_rari_nei_combattimenti() -> void:
	var fights := 0
	var relics := 0
	for i in 400:
		var m := MapGen.generate("OGGETTI%d" % i, GameData.BIOMES[i % 4])
		check_eq(m.nodes[0].reward, "timbro" if i % 4 == 0 else "notes", "oggetto iniziale solo nel primo bioma")
		for step in 40:
			var f := MapGen.frontier(m)
			if int(m.bossId) >= 0 or f.is_empty():
				break
			for g in f:
				for o in MapGen.door_options(m, m.nodes[g[0]], g[1]):
					if o.kind == "combat":
						fights += 1
						relics += 1 if o.reward == "relic" else 0
						check(o.reward != "timbro", "niente più porte del Timbro")
			MapGen.open_door(m, f[0][0], f[0][1])
		check(m.nodes.filter(func(n): return n.kind == "secret").size() <= 1, "al più una segreta per bioma")
	check(relics > 0 and relics < fights * 0.1, "pochi oggetti: %d su %d" % [relics, fights])


func test_anticamera_senza_reliquie() -> void:
	var w := World.new("ANTICAMERA")
	w.debug_explore(20)
	w.enter_node(w.map.nodes[int(w.map.anteId)])
	check_eq(w.pedestals.map(func(p): return p.kind), ["heal", "key"], "solo cure e chiavi")
	check(w.fountain != null, "con la fonte")


func test_segreta_senza_reliquia() -> void:
	var w := World.new("SEGRETA")
	w.node = MapGen._node(99, 2, "secret", "notes", "segreta")
	w.pickups.clear()
	w._spawn_reward()
	var kinds := w.pickups.map(func(p): return p.kind)
	check(kinds.has("key") and kinds.has("pile") and not kinds.has("relic"), "Note e una chiave")


func test_duetti_chiusi_dal_pacchetto() -> void:
	var w := World.new("DUETTI", {"unlocks": []})
	var rng := Rng.new(3)
	for t in ["ottoni", "coro"]:
		for i in 40:
			var id = Inventory.pick_relic(w, rng, [], "rare", t)
			check(not GameData.RELIC_BY_ID[id].has("timbri"), "nessun Duetto senza lo sblocco")


func test_spartito_strappato_niente_comuni() -> void:
	var w := _sandbox()
	w.add_relic("spartito_strappato")
	var rng := Rng.new(5)
	for i in 80:
		check(GameData.RELIC_BY_ID[Inventory.pick_relic(w, rng)].rarity != "common", "mai comuni")


func test_evento_da_una_reliquia_di_un_timbro() -> void:
	var w := World.new("EVENTO")
	var before := w.relics.size()
	RunEvents.apply_outcomes(w, [{"kind": "relic", "rarity": "rare", "timbro": true}])
	check_eq(w.relics.size(), before + 1, "una reliquia in più")
	var id: String = w.relics[w.relics.size() - 1]
	check(GameData.relic_timbri(id).size() > 0, "di un Timbro")


func test_aura_dagli_oggetti() -> void:
	check_eq(Costumes.aura([]), {}, "senza oggetti di famiglia niente aura")
	check_eq(Costumes.aura(["colofonia"]), {}, "né con reliquie senza Timbro")
	var a := Costumes.aura(["candela", "canto", "salmodia"])
	check_eq(a.timbro, "coro", "vince il Timbro con più oggetti")
	check_eq(a.color, PixelArt.col(GameData.TIMBRO_COLOR.coro), "col suo colore")
	var tie := Costumes.aura(["canto", "candela"])
	check_eq(tie.timbro, "ottoni", "a pari merito l'ultimo preso")
	check(tie.power < a.power, "più oggetti, aura più forte")
	check_eq(Costumes.aura(["canto"], ["coro"]).power, 1.0, "piena con la Forma")


func test_costume_della_forma_vince_sullo_slot() -> void:
	var s := {"corona": "head", "forma_coro": "head", "forma_ottoni": "back", "arpa_eolia": "back"}
	check_eq(Costumes.worn(["corona", "arpa_eolia"], s, ["coro"]), {"head": "forma_coro", "back": "arpa_eolia"}, "la Forma copre la corona")
	check_eq(Costumes.worn(["arpa_eolia"], s, ["ottoni"]).back, "forma_ottoni", "e le reliquie sulla schiena")
	var motes := Costumes.motes(["colofonia"], {}, ["legni"])
	check_eq(motes[0], PixelArt.col(GameData.TIMBRO_COLOR.legni), "scintille col colore della Forma")
