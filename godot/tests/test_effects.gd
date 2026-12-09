extends SimCase
## Porting di tests/effects.test.ts: statistiche, stati di base e catene di effetti.


func test_reliquie_modificano_statistiche() -> void:
	var w := sandbox("EFFETTI")
	check_eq(float(w.stats.damage), 1.0, "danno base")
	w.add_relic("colofonia")
	check_close(w.stats.damage, 1.15, "danno con Colofonia")
	w.add_relic("canone_doppio")
	check_eq(w.voices.size(), 2, "Voci")


func test_vita_massima_ridotta() -> void:
	var w := sandbox("EFFETTI")
	w.add_relic("vetro_cantante")
	check_eq(w.player.max_hp, float(T.player_max_hp - 30), "vita massima")
	check_eq(w.player.hp, w.player.max_hp, "vita attuale")


func test_bruciatura() -> void:
	var w := sandbox("EFFETTI")
	var e := dummy(w, 100, 100)
	StatusSys.apply(w, e, "burn", 3, -1, 0)
	idle(w, 30)
	check_close(e.max_hp - e.hp, 6.0, "danno da Bruciatura")
	idle(w, 200)
	check_eq(e.status.burn.stacks, 0, "Bruciatura scaduta")


func test_uccisione_da_stato_attiva_effetti() -> void:
	var w := sandbox("EFFETTI")
	w.add_relic("requiem")
	var e := dummy(w, 100, 100, 4)
	StatusSys.apply(w, e, "burn", 3, -1, 0)
	idle(w, 30)
	check(e.dead, "morto")
	check_eq(w.delayed.size(), 1, "effetto ritardato di Requiem")


func test_terza_carica_fulmine() -> void:
	var w := sandbox("EFFETTI")
	var a := dummy(w, 100, 100)
	var b := dummy(w, 150, 100)
	StatusSys.apply(w, a, "charge", 3, -1, 0)
	check(a.hp < a.max_hp, "bersaglio colpito")
	check(b.hp < b.max_hp, "vicino colpito")
	check_eq(a.status.charge.stacks, 0, "Carica consumata")
	check(not of_type(w.events, "lightning").is_empty(), "evento lightning")


func test_requiem_si_esaurisce() -> void:
	var w := sandbox("EFFETTI")
	for id in ["requiem", "candela", "pila"]:
		w.add_relic(id)
	var pack := []
	for i in 80:
		pack.append(dummy(w, 200 + (i % 10) * 6, 80 + (i / 10) * 6, 15))
	Combat.hit_enemy(w, pack[0], hit({"amount": 999.0, "dx": 1.0}))
	idle(w, 600)
	check_eq(w.delayed.size(), 0, "nessun effetto in sospeso")
	check(w.kills > 1, "uccisioni a catena")


func test_fiammata() -> void:
	var w := sandbox("EFFETTI")
	w.boons.append({"id": "ottoni_fiammata", "rarity": "common", "level": 1})
	Inventory.rebuild_sources(w)
	var e := dummy(w, w.player.x + 30, w.player.y)
	w.step(frame({"moveX": 1.0, "dashPressed": true}))
	idle(w, 12)
	check(e.hp < e.max_hp, "lo scatto ferisce")
	check(e.status.burn.stacks > 0, "Bruciatura applicata")


func test_dono_posseduto_torna_come_livello() -> void:
	var w := sandbox("EFFETTI")
	w.boons.append({"id": "ottoni_squillo", "rarity": "common", "level": 1})
	Inventory.rebuild_sources(w)
	for s in 20:
		w.open_choice("ottoni")
		for o in w.choice.options:
			if o.id == "ottoni_squillo":
				check_eq(int(o.level), 2, "livello del potenziamento")
				return
		w.step(frame({"choose": 0}))
		w.boons = [{"id": "ottoni_squillo", "rarity": "common", "level": 1}]
		Inventory.rebuild_sources(w)
	check(false, "il potenziamento non è mai comparso")
