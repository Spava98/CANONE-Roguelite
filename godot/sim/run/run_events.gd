class_name RunEvents
## Stanze evento: costi, validità delle opzioni e conseguenze (src/game/run/events.ts).


## Le reliquie che si possono cedere (non le Dissonanze).
static func _giveable_relics(w: World) -> Array:
	return w.relics.filter(func(id): return GameData.RELIC_BY_ID[id].rarity != "dissonance")


## Un'opzione è sceglibile se puoi pagarne il costo.
static func option_valid(w: World, opt: Dictionary) -> bool:
	var c = opt.get("cost")
	if not c:
		return true
	if c.has("notes") and w.notes < c.notes:
		return false
	if c.has("hp") and w.player.hp <= c.hp:
		return false
	if c.get("relic") and _giveable_relics(w).is_empty():
		return false
	return true


static func pay_cost(w: World, opt: Dictionary) -> void:
	var c = opt.get("cost")
	if not c:
		return
	if c.get("notes"):
		w.notes -= int(c.notes)
	if c.get("hp"):
		w.player.hp = maxf(1, w.player.hp - c.hp)


## Una Partitura diversa da quella in mano.
static func pick_partitura(w: World) -> String:
	var avail := GameData.PARTITURE.filter(func(p): return p.id != w.partitura and not w.meta.lockedPartiture.has(p.id))
	var waiting := w.waiting_items()
	var fresh := avail.filter(func(p): return not waiting.has(p.id))
	return w.loot_rng.pick(fresh if not fresh.is_empty() else avail).id


## Applica le conseguenze di una scelta. Tutto il caso passa dallo stream del bottino della stanza.
static func apply_outcomes(w: World, list: Array) -> void:
	var rng := w.loot_rng
	var p := w.player
	for o in list:
		match o.kind:
			"healFrac":
				Combat.heal_player(w, p.max_hp * o.frac)
			"damage":
				p.hp = maxf(1, p.hp - o.amount)
			"maxHp":
				w.max_hp_bonus += o.amount
				w.refresh_stats()
			"notes":
				Combat.add_notes(w, o.amount)
			"relic":
				# `timbro`: la reliquia viene dalla famiglia di un Timbro a caso (gli eventi che davano un dono).
				var t = rng.pick(GameData.TIMBRO_IDS) if o.get("timbro") else null
				var id = Inventory.pick_relic(w, rng, [], o.get("rarity"), t)
				if id != null:
					w.add_relic(id)
			"dissonance":
				var id = Inventory.pick_dissonance(w, rng)
				if id != null:
					w.add_relic(id)
			"removeDissonance":
				var id = null
				for r in w.relics:
					if GameData.RELIC_BY_ID[r].rarity == "dissonance":
						id = r
						break
				if id != null:
					w.relics = w.relics.filter(func(r): return r != id)
					Inventory.rebuild_sources(w)
					w.emit({"type": "relicLost", "relic": id})
			"partitura":
				w.set_partitura(pick_partitura(w))
			"loseRelic":
				var pool := _giveable_relics(w)
				if not pool.is_empty():
					var id = rng.pick(pool)
					w.relics = w.relics.filter(func(r): return r != id)
					Inventory.rebuild_sources(w)
					w.emit({"type": "relicLost", "relic": id})
			"fight":
				w.cleared = false
				w.room_waves = [Director.plan_elite_wave(w.depth, rng)]
				w.room_wave_idx = 0
				w.room_wave_timer = 0
				w.fight_reward = o.reward
			"gamble":
				apply_outcomes(w, o.win if rng.chance(o.chance) else o.lose)
