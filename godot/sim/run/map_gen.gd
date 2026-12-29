class_name MapGen
## Mappa esplorabile di un bioma, in stile Isaac (docs/plan/mappa-esplorabile.md, revisione 2: percorso ramificato).
## Si parte dalla stanza iniziale nella cella (0,0). Ogni porta inesplorata ha già il suo tipo di stanza (`offer`,
## deciso dal seed quando nasce la stanza in cui sta); la stanza dietro nasce quando la attraversi, e le altre porte
## inesplorate della stanza da cui esci si chiudono per sempre (celle sbarrate in `ghosts`). Le stanze
## scartate spariscono per il bioma (`UNIQUE`, `banned`), tranne il combattimento normale. Dopo `n` scelte l'unica porta nuova è l'Anticamera, poi il boss.
##
## La mappa: {seed, biome, key, n, choices, nodes, cells, counts, events, lastKinds, banned, ghosts, miniDone,
## restNext, anteId, bossId}, più {meet, meetAt, meetDone} se qui aspetta qualcuno che manca nel Sagrato (`_offer_meet`) e {wanted} se manca un personaggio legato a un evento (`_offer_wanted`). `nodes[id]` è una stanza: le chiavi di sempre {id, layer, kind, reward, timbro,
## template, mirror, seed, fountain, cursed, elite, event, secretId, boss} più {cell, size, parts, doors, visited,
## state, offgrid}. Una porta: {side ("n"/"e"/"s"/"w"), cell (cella assoluta della stanza su cui si apre), to (id o
## -1), dead, closed (chiusa perché scartata), offer (solo se inesplorata: {kind, reward, timbro?, event?, boss?, locked?})}.
## Due stanze aperte che si toccano sono sempre collegate (`_link_neighbours`), tranne quella del boss.
## Tutto è un Dictionary di numeri, stringhe e liste: il checkpoint salva la mappa intera (normalize() dopo il JSON).

## Ricompense dei combattimenti normali: gli oggetti sono rari, li danno le stanze speciali
## (docs/plan/bilanciamento-stanze.md). "timbro" (una reliquia della famiglia n.timbro) resta solo alla stanza iniziale.
const REWARD_WEIGHTS := [["notes", 46], ["heal", 21], ["key", 13], ["partitura", 16], ["relic", 4]]
## Élite e maledette: qui si rischia per un oggetto.
const RISK_REWARD_WEIGHTS := [["relic", 45], ["notes", 30], ["partitura", 25]]
## Stanza segreta: al più una per bioma. Tesoro (relic), Note e una chiave (notes), agguato di élite che difende una
## reliquia (ambush) o un frammento di storia (lore).
const SECRET_CHANCE := 0.35
## Quanto spesso la segreta contiene un foglio, finché in quel bioma ne manca uno.
const PAGE_CHANCE := 0.4
const SECRET_WEIGHTS := [["relic", 40], ["notes", 25], ["ambush", 20], ["lore", 15]]
## Opzioni alle porte: [tipo, peso, dalla scelta].
const OPTION_WEIGHTS := [["combat", 50, 1], ["elite", 10, 3], ["cursed", 6, 2], ["event", 14, 2], ["shop", 8, 3], ["fountain", 8, 3], ["offering", 20, 3]]
const LIMITS := {"event": 1, "shop": 1, "fountain": 1, "offering": 1}
## Stanze uniche: se una porta le offriva e prendi un'altra porta, spariscono per il bioma.
## Vale per tutte tranne il combattimento normale, che deve poter sempre riempire le porte.
const UNIQUE := ["shop", "fountain", "event", "miniboss", "reliquary", "offering", "elite", "cursed", "meet"]
## Il Reliquiario è offerto una volta per bioma, dalla scelta RELIQUARY_FROM + 0…2; dal secondo bioma è chiuso a chiave.
const RELIQUARY_FROM := 2
## La stanza d'incontro (sim/meeting.gd): il Liutaio dalla scelta 2, gli altri dalla 2, 3 o 4.
const MEET_FROM := 2
## Stanze chiuse a chiave (offer.locked): per entrarci la prima volta serve una chiave. Ogni stanza ha sempre almeno
## una porta nuova senza serratura, quante che siano le chiavi in tasca (_roll_offers).
const LOCKED := ["shop"]
const FIGHTS := ["combat", "elite", "cursed", "start"]
## Uscite nuove di una stanza: 1, 2 o 3.
const EXIT_WEIGHTS := [[1, 35], [2, 45], [3, 20]]
## Celle consentite: −BOUND…BOUND.
const BOUND := 4
const CELL_W := 480.0
const CELL_H := 270.0
const SIDES := ["n", "e", "s", "w"]
const DIR := {"n": Vector2i(0, -1), "e": Vector2i(1, 0), "s": Vector2i(0, 1), "w": Vector2i(-1, 0)}
const OPPOSITE := {"n": "s", "s": "n", "e": "w", "w": "e"}


static func _key(seed_text: String, biome: Dictionary) -> String:
	return "%s::map" % seed_text if biome.index == 0 else "%s::map::%s" % [seed_text, biome.id]


static func _rng(m: Dictionary, tag: String) -> Rng:
	return Rng.new(Rng.hash_string("%s::%s" % [m.key, tag]))


static func _ck(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


static func _v(a: Variant) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))


static func _weighted(rng: Rng, bag: Array) -> int:
	var total := 0.0
	for e in bag:
		total += e[1]
	var r := rng.next() * total
	var k := 0
	while k < bag.size() - 1:
		r -= bag[k][1]
		if r < 0:
			break
		k += 1
	return k


static func _node(id: int, layer: int, kind: String, reward: String, template: String) -> Dictionary:
	return {
		"id": id, "layer": layer, "kind": kind, "reward": reward, "timbro": null, "template": template,
		"mirror": false, "seed": 0, "fountain": false, "cursed": false, "elite": false, "event": null, "secretId": -1, "boss": null,
		"cell": [0, 0], "size": [1, 1], "parts": [], "doors": [], "visited": false, "state": null, "offgrid": false,
	}


## Scelte concesse in un bioma: roomsMin−1 … roomsMax−1 (7 o 8); nessuna nel bioma finale.
static func choices_for(rng: Rng, biome: Dictionary) -> int:
	if biome.get("final", false):
		return 0
	return int(biome.roomsMin) - 1 + rng.int_below(int(biome.roomsMax - biome.roomsMin) + 1)


## Nuova mappa di un bioma: solo la stanza iniziale. Usa solo lo stream della mappa: le azioni di
## combattimento non la cambiano. `meet`: chi manca nel Sagrato; vuoto, la mappa è quella di sempre.
## `wanted`: gli eventi «?» da offrire più spesso (Feats.wanted_events). `pages`: i frammenti non ancora letti (Pages.missing).
## `hidden`: la stanza nascosta del bioma, {id, found} (Hidden.for_map); vuoto, la mappa è quella di sempre.
static func generate(seed_text: String, biome: Dictionary = GameData.BIOMES[0], meet: Array = [], wanted: Array = [], pages: Array = [], hidden: Dictionary = {}) -> Dictionary:
	var m := {
		"seed": seed_text, "biome": biome.id, "key": _key(seed_text, biome), "n": 0, "choices": 0, "nodes": [], "cells": {},
		"counts": {}, "events": [], "lastKinds": [], "banned": [], "ghosts": {}, "miniDone": false, "restNext": false,
		"anteId": -1, "bossId": -1, "relAt": 0, "relDone": false,
	}
	m.relAt = RELIQUARY_FROM + _rng(m, "reliquary").int_below(3)
	var who := Meeting.who_in(biome.id, meet)
	if who != "":
		m.meet = who
		m.meetAt = MEET_FROM + (0 if who == "liutaio" else _rng(m, "meet").int_below(3))
		m.meetDone = false
	if not wanted.is_empty():
		m.wanted = wanted.duplicate()
	var here := GameData.FRAGMENTS.filter(func(f): return f.biome == biome.id and pages.has(f.id)).map(func(f): return f.id)
	if not here.is_empty():
		m.pages = here
	if not hidden.is_empty():
		m.hidden = hidden.duplicate()
	var rng := _rng(m, "start")
	m.n = choices_for(rng, biome)
	# Solo la prima stanza della run regala un oggetto; quelle dei biomi dopo lasciano Note.
	var start := _node(0, 0, "start", "timbro" if biome.index == 0 else "notes", biome.rooms[0])
	if biome.index == 0:
		start.timbro = rng.pick(GameData.TIMBRO_IDS)
	start.mirror = rng.chance(0.5)
	start.seed = rng.next_u32()
	m.nodes.append(start)
	m.cells[_ck(Vector2i.ZERO)] = 0
	_roll_exits(m, start, rng, 2 + rng.int_below(2))
	_ensure_exit(m, start, rng)
	_roll_offers(m, start)
	return m


static func biome_of(m: Dictionary) -> Dictionary:
	for b in GameData.BIOMES:
		if b.id == m.biome:
			return b
	return GameData.BIOMES[0]


# ─── Geometria ──────────────────────────────────────────────────────────

static func cells_of(n: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var o := _v(n.cell)
	for dy in int(n.size[1]):
		for dx in int(n.size[0]):
			out.append(o + Vector2i(dx, dy))
	return out


## Confini dell'arena della stanza, in coordinate della stanza (una 1×1 è quella di sempre).
static func arena(n: Dictionary) -> Rect2:
	var w := float(n.size[0]) * CELL_W
	var h := float(n.size[1]) * CELL_H
	return Rect2(SimConst.ARENA_X0, SimConst.ARENA_Y0, w - CELL_W + SimConst.ARENA_X1 - SimConst.ARENA_X0, h - CELL_H + SimConst.ARENA_Y1 - SimConst.ARENA_Y0)


## Centro di una porta sul muro, in coordinate della stanza.
static func door_pos(n: Dictionary, d: Dictionary) -> Vector2:
	var a := arena(n)
	var local := _v(d.cell) - _v(n.cell)
	match d.side:
		"n": return Vector2(local.x * CELL_W + SimConst.CENTER_X, a.position.y)
		"s": return Vector2(local.x * CELL_W + SimConst.CENTER_X, a.end.y)
		"w": return Vector2(a.position.x, local.y * CELL_H + SimConst.CENTER_Y)
	return Vector2(a.end.x, local.y * CELL_H + SimConst.CENTER_Y)


## Dove compare l'eroe entrando da una porta: un passo dentro la stanza.
static func entry_pos(n: Dictionary, d: Dictionary) -> Vector2:
	var p := door_pos(n, d)
	match d.side:
		"n": return p + Vector2(0, 14)
		"s": return Vector2(p.x, p.y - 18)
		"w": return p + Vector2(16, 0)
	return p - Vector2(16, 0)


static func _free(m: Dictionary, c: Vector2i) -> bool:
	return absi(c.x) <= BOUND and absi(c.y) <= BOUND and not m.cells.has(_ck(c)) and not m.ghosts.has(_ck(c))


## Porte ancora da aprire: non collegate e non murate.
static func frontier(m: Dictionary) -> Array:
	var out := []
	for n in m.nodes:
		for i in n.doors.size():
			var d: Dictionary = n.doors[i]
			if int(d.to) < 0 and not d.dead:
				out.append([int(n.id), i])
	return out


## Muri su cui una stanza può avere una porta verso una cella libera (esclusi quelli già con una porta). La cella dietro
## deve dare su uno spazio libero abbastanza grande da continuare il percorso (`_room_ahead`), così la stanza che
## nascerà non è un vicolo cieco. `relax` 1 accetta anche le celle sbarrate, 2 anche quelle fuori dal limite, 3 tutto.
static func _slots(m: Dictionary, n: Dictionary, relax := 0) -> Array:
	var mine := {}
	for c in cells_of(n):
		mine[_ck(c)] = true
	var used := {}
	for d in n.doors:
		used["%s:%s" % [_ck(_v(d.cell)), d.side]] = true
	var need := clampi(int(m.n) - int(m.choices) + 1, 2, 5)
	var out := []
	for c in cells_of(n):
		for s in SIDES:
			var t: Vector2i = c + DIR[s]
			if mine.has(_ck(t)) or used.has("%s:%s" % [_ck(c), s]) or m.cells.has(_ck(t)):
				continue
			if relax < 3 and _room_ahead(m, t, mine, relax, need if relax == 0 else 2) == 0:
				continue
			out.append([c, s])
	return out


## Quante celle percorribili (fino a `cap`) si raggiungono da `t` senza passare per stanze vere né per `mine`; 0 se
## `t` stessa non lo è. Con `relax` 0 solo celle libere nel limite, 1 anche sbarrate, 2 anche fuori dal limite.
static func _room_ahead(m: Dictionary, t: Vector2i, mine: Dictionary, relax: int, cap: int) -> int:
	var ok := func(c: Vector2i) -> bool:
		if m.cells.has(_ck(c)) or mine.has(_ck(c)):
			return false
		if relax < 2 and (absi(c.x) > BOUND or absi(c.y) > BOUND):
			return false
		return relax >= 1 or not m.ghosts.has(_ck(c))
	if not ok.call(t):
		return 0
	var seen := {_ck(t): true}
	var queue: Array[Vector2i] = [t]
	while not queue.is_empty() and seen.size() < cap:
		var c: Vector2i = queue.pop_front()
		for s in SIDES:
			var u: Vector2i = c + DIR[s]
			if not seen.has(_ck(u)) and ok.call(u):
				seen[_ck(u)] = true
				queue.append(u)
	return seen.size() if seen.size() >= cap else 0


## Quante celle occupate (stanze o sbarrate) toccano `t`, senza contare quelle in `mine` (la stanza da cui si parte).
## Più è basso, più la mappa resta ariosa.
static func _crowding(m: Dictionary, t: Vector2i, mine: Array[Vector2i]) -> int:
	var k := 0
	for s in SIDES:
		var u: Vector2i = t + DIR[s]
		if not mine.has(u) and (m.cells.has(_ck(u)) or m.ghosts.has(_ck(u))):
			k += 1
	return k


## Uscite nuove, a caso ma prima verso le celle più isolate: le stanze non si ammassano.
static func _roll_exits(m: Dictionary, n: Dictionary, rng: Rng, count: int) -> void:
	var slots := _slots(m, n)
	for i in range(slots.size() - 1, 0, -1):
		var j := rng.int_below(i + 1)
		var tmp = slots[i]
		slots[i] = slots[j]
		slots[j] = tmp
	var mine := cells_of(n)
	var chosen: Array[Vector2i] = []
	for k in mini(count, slots.size()):
		var best := 0
		var best_crowd := 99
		for i in slots.size():
			var t: Vector2i = slots[i][0] + DIR[slots[i][1]]
			var crowd := _crowding(m, t, mine)
			# Anche le uscite della stessa stanza (se è grande) stanno staccate fra loro.
			for o in chosen:
				if o == t or absi(o.x - t.x) + absi(o.y - t.y) == 1:
					crowd += 1
			if crowd < best_crowd:
				best = i
				best_crowd = crowd
		var slot: Array = slots.pop_at(best)
		chosen.append(slot[0] + DIR[slot[1]])
		n.doors.append({"side": slot[1], "cell": [slot[0].x, slot[0].y], "to": -1, "dead": false})


## Mai bloccati: una stanza nuova senza porte da aprire ne riceve una, prima verso una cella sbarrata (che torna
## libera), poi fuori dal limite.
static func _ensure_exit(m: Dictionary, n: Dictionary, rng: Rng) -> void:
	if n.doors.any(func(d): return int(d.to) < 0 and not d.dead):
		return
	for relax in [0, 1, 2, 3]:
		var s := _slots(m, n, relax)
		if not s.is_empty():
			var mine := cells_of(n)
			var crowds := s.map(func(q): return _crowding(m, q[0] + DIR[q[1]], mine))
			var least: int = crowds.min()
			s = range(s.size()).filter(func(i): return crowds[i] == least).map(func(i): return s[i])
			var pick: Array = s[rng.int_below(s.size())]
			var t: Vector2i = pick[0] + DIR[pick[1]]
			m.ghosts.erase(_ck(t))
			n.doors.append({"side": pick[1], "cell": [pick[0].x, pick[0].y], "to": -1, "dead": false})
			return


# ─── Opzioni alle porte ────────────────────────────────────────────────

## Numero della prossima scelta (1 = la prima porta dopo la stanza iniziale).
static func next_choice(m: Dictionary) -> int:
	return int(m.choices) + 1


## L'offerta di una porta: il tipo di stanza che c'è dietro, in una lista (vuota se la porta non si può aprire).
static func door_options(m: Dictionary, n: Dictionary, di: int) -> Array:
	var d: Dictionary = n.doors[di]
	if int(d.to) >= 0 or d.dead or int(m.anteId) >= 0 or d.get("offer") == null:
		return []
	return [d.offer]


static func _make_offer(m: Dictionary, kind: String, rng: Rng, taken: Array) -> Dictionary:
	var biome := biome_of(m)
	var o := {"kind": kind, "reward": "none"}
	if FIGHTS.has(kind):
		var weights: Array = RISK_REWARD_WEIGHTS if kind == "elite" or kind == "cursed" else REWARD_WEIGHTS
		var rbag := weights.filter(func(r): return not taken.any(func(p): return p.kind == kind and p.reward == r[0]))
		if rbag.is_empty():
			rbag = weights
		o.reward = rbag[_weighted(rng, rbag)][0]
	elif kind == "event":
		var avail := GameData.EVENTS.filter(func(ev): return not m.events.has(ev.id))
		o.event = rng.pick(avail if not avail.is_empty() else GameData.EVENTS).id
	elif kind == "miniboss":
		o.reward = "relic"
		o.boss = rng.pick(biome.minibosses)
	elif kind == "reliquary" and biome.index > 0:
		o.locked = true
	elif kind == "meet":
		o.who = m.get("meet", Meeting.WHO.get(m.biome, "liutaio"))
		if o.who == "liutaio":
			o.locked = true
	if LOCKED.has(kind):
		o.locked = true
	return o


static func _allowed(m: Dictionary, kind: String, c: int, taken: Array) -> bool:
	if m.banned.has(kind) or int(m.counts.get(kind, 0)) >= int(LIMITS.get(kind, 99)):
		return false
	return not (UNIQUE.has(kind) and taken.any(func(p): return p.kind == kind))


## Dà un tipo di stanza a ogni porta inesplorata di `n` (deterministico: dipende dalla cella e dal numero della
## scelta). Dopo `n` scelte è l'Anticamera; dopo il mini-boss negozio e fonte; mai due volte lo stesso tipo unico
## nella stessa stanza; un combattimento se le ultime due stanze non lo erano; almeno una porta senza serratura.
static func _roll_offers(m: Dictionary, n: Dictionary) -> void:
	var c := next_choice(m)
	var biome := biome_of(m)
	var rng := _rng(m, "offer:%s:%d" % [_ck(_v(n.cell)), c])
	var idx := []
	for i in n.doors.size():
		var d: Dictionary = n.doors[i]
		if int(d.to) < 0 and not d.dead:
			idx.append(i)
	if idx.is_empty():
		return
	if c > int(m.n):
		for i in idx:
			n.doors[i].offer = {"kind": "ante", "reward": "none"}
		return
	var taken := []
	var fixed := {}
	if m.restNext:
		var k := 0
		for kind in ["shop", "fountain"]:
			# Con una porta sola niente Bottega: sarebbe chiusa a chiave.
			if k < idx.size() and _allowed(m, kind, c, taken) and not (LOCKED.has(kind) and idx.size() == 1):
				fixed[idx[k]] = _make_offer(m, kind, rng, taken)
				taken.append(fixed[idx[k]])
				k += 1
	if not m.miniDone and c >= ceili(int(m.n) / 2.0) and not biome.minibosses.is_empty() and not m.banned.has("miniboss"):
		var free := idx.filter(func(i): return not fixed.has(i))
		if not free.is_empty():
			var i: int = free[rng.int_below(free.size())]
			fixed[i] = _make_offer(m, "miniboss", rng, taken)
			taken.append(fixed[i])
	# Il Reliquiario: se la porta chiusa a chiave non lascerebbe uscite libere aspetta la stanza dopo; all'ultima scelta
	# si apre senza chiave.
	if not m.get("relDone", true) and c >= int(m.relAt):
		var free := idx.filter(func(i): return not fixed.has(i))
		if not free.is_empty():
			var o := _make_offer(m, "reliquary", rng, taken)
			var way_out: bool = free.size() > 1 or taken.any(func(p): return not p.get("locked", false))
			if c == int(m.n) and not way_out:
				o.erase("locked")
			if way_out or not o.has("locked"):
				fixed[free[rng.int_below(free.size())]] = o
				taken.append(o)
				m.relDone = true
	var last: Array = m.lastKinds
	var need_fight: bool = last.size() >= 2 and not FIGHTS.has(last[-1]) and not FIGHTS.has(last[-2])
	var todo := idx.size() - fixed.size()
	for i in idx:
		if fixed.has(i):
			n.doors[i].offer = fixed[i]
			continue
		todo -= 1
		var bag := OPTION_WEIGHTS.filter(func(e): return c >= e[2] and _allowed(m, e[0], c, taken))
		if need_fight and not taken.any(func(p): return FIGHTS.has(p.kind)):
			bag = bag.filter(func(e): return FIGHTS.has(e[0]))
		# L'ultima porta da decidere è libera se le altre sono tutte chiuse a chiave.
		if todo == 0 and taken.all(func(p): return p.get("locked", false)):
			bag = bag.filter(func(e): return not LOCKED.has(e[0]))
		if bag.is_empty():
			bag = [OPTION_WEIGHTS[0]]
		var o := _make_offer(m, bag[_weighted(rng, bag)][0], rng, taken)
		taken.append(o)
		n.doors[i].offer = o
	_offer_wanted(m, n, idx, c)
	_offer_meet(m, n, idx, fixed, need_fight)


## Finché manca un personaggio legato a un evento, metà delle stanze «?» è una di quelle che servono. Sorteggio suo.
static func _offer_wanted(m: Dictionary, n: Dictionary, idx: Array, c: int) -> void:
	var ids: Array = m.get("wanted", []).filter(func(id): return not m.events.has(id))
	if ids.is_empty():
		return
	var rng := _rng(m, "wanted:%s:%d" % [_ck(_v(n.cell)), c])
	for i in idx:
		var o: Dictionary = n.doors[i].offer
		if o.kind == "event" and rng.chance(0.5):
			o.event = rng.pick(ids)


## Una volta per mappa, la persona che manca prende il posto di un'offerta già estratta, con un sorteggio suo: le altre
## porte e le stanze dopo non si spostano. Mai al posto di mini-boss e Reliquiario, né dell'unico combattimento dovuto; la
## porta a chiave non è mai la sola uscita (come il Reliquiario: aspetta, e all'ultima scelta si apre senza chiave).
static func _offer_meet(m: Dictionary, n: Dictionary, idx: Array, fixed: Dictionary, need_fight: bool) -> void:
	var c := next_choice(m)
	if not m.has("meet") or m.meetDone or c < int(m.meetAt):
		return
	var last := c == int(m.n)
	var spots := idx.filter(func(i): return not fixed.has(i))
	if spots.is_empty() and last:
		spots = idx.filter(func(i): return n.doors[i].offer.kind in ["shop", "fountain"])
	if need_fight and not last:
		spots = spots.filter(func(i): return idx.any(func(j): return j != i and FIGHTS.has(n.doors[j].offer.kind)))
	if spots.is_empty():
		return
	var rng := _rng(m, "meet:%s:%d" % [_ck(_v(n.cell)), c])
	var o := _make_offer(m, "meet", rng, [])
	var free := func(i: int) -> bool: return idx.any(func(j): return j != i and not n.doors[j].offer.get("locked", false))
	if o.has("locked"):
		var ways := spots.filter(free)
		if not ways.is_empty():
			spots = ways
		elif last:
			o.erase("locked")
		else:
			return
	n.doors[spots[rng.int_below(spots.size())]].offer = o
	m.meetDone = true


## Attraversa una porta inesplorata: la stanza dietro nasce adesso e le altre porte inesplorate di `from_id` si
## chiudono per sempre. Ritorna l'id della stanza nuova (-1 se non si può).
static func open_door(m: Dictionary, from_id: int, di: int) -> int:
	var n: Dictionary = m.nodes[from_id]
	var opts := door_options(m, n, di)
	if opts.is_empty():
		return -1
	var o: Dictionary = opts[0]
	var d: Dictionary = n.doors[di]
	var c := next_choice(m)
	# Le porte scartate: chiuse, la loro cella sbarrata, i tipi unici spariti per il bioma.
	for j in n.doors.size():
		var od: Dictionary = n.doors[j]
		if j == di or int(od.to) >= 0 or od.dead:
			continue
		od.dead = true
		od.closed = true
		var off = od.get("offer")
		var t2: Vector2i = _v(od.cell) + DIR[od.side]
		if off != null:
			if not m.cells.has(_ck(t2)):
				m.ghosts[_ck(t2)] = off.kind
			if UNIQUE.has(off.kind) and not m.banned.has(off.kind) and off.kind != o.kind:
				m.banned.append(off.kind)
		od.erase("offer")
	d.erase("offer")
	if o.kind != "ante":
		m.choices = c
		if o.kind == "miniboss":
			m.miniDone = true
		m.restNext = o.kind == "miniboss"
		m.counts[o.kind] = int(m.counts.get(o.kind, 0)) + 1
		m.lastKinds.append(o.kind)
	var biome := biome_of(m)
	var target: Vector2i = _v(d.cell) + DIR[d.side]
	m.ghosts.erase(_ck(target))
	var rng := _rng(m, "room:%s:%d:%s" % [_ck(target), c, o.kind])
	var layer := c if o.kind != "ante" else int(m.n) + 1
	var r := _node(m.nodes.size(), layer, o.kind, o.reward, "")
	match o.kind:
		"combat", "elite", "cursed":
			r.kind = "combat"
			r.elite = o.kind == "elite"
			r.cursed = o.kind == "cursed"
			r.timbro = o.get("timbro")
			r.template = rng.pick(biome.rooms)
		"event":
			r.template = "evento"
			r.event = o.event
			m.events.append(o.event)
		"shop":
			r.template = "bottega"
		"fountain":
			r.template = "fonte"
		"reliquary":
			r.template = "reliquiario"
		"offering":
			r.template = "offertorio"
		"meet":
			m.meetDone = true
			r.who = o.who
			r.template = Meeting.ROOM[o.who]
		"miniboss":
			r.boss = o.boss
			r.template = boss_room(biome, o.boss)
		"ante":
			r.kind = "shop"
			r.fountain = true
			r.template = "anticamera"
	r.mirror = rng.chance(0.5)
	r.seed = rng.next_u32()
	# Grandezza: solo i combattimenti normali, dalla seconda scelta.
	var size := Vector2i.ONE
	if o.kind == "combat" and c >= 2:
		var roll := rng.next()
		if roll < 0.08:
			size = Vector2i(2, 2)
		elif roll < 0.19:
			size = Vector2i(2, 1)
		elif roll < 0.30:
			size = Vector2i(1, 2)
		if Hidden.due(m, c):
			size = Vector2i.ONE
	var origin := target
	if size != Vector2i.ONE:
		# Fra le posizioni possibili, quelle che toccano meno celle occupate.
		var fits := []
		var fits_crowd := 99
		for oy in size.y:
			for ox in size.x:
				var org := target - Vector2i(ox, oy)
				var ok := true
				for yy in size.y:
					for xx in size.x:
						if not _free(m, org + Vector2i(xx, yy)):
							ok = false
				if not ok:
					continue
				var body := cells_of({"cell": [org.x, org.y], "size": [size.x, size.y]})
				var crowd := 0
				for b in body:
					crowd += _crowding(m, b, body)
				if crowd < fits_crowd:
					fits.clear()
					fits_crowd = crowd
				if crowd == fits_crowd:
					fits.append(org)
		if fits.is_empty():
			size = Vector2i.ONE
		else:
			origin = fits[rng.int_below(fits.size())]
	r.cell = [origin.x, origin.y]
	r.size = [size.x, size.y]
	if size != Vector2i.ONE:
		for yy in size.y:
			for xx in size.x:
				var tpl: String = r.template if xx == 0 and yy == 0 else rng.pick(biome.rooms)
				r.parts.append({"template": tpl, "mirror": r.mirror if xx == 0 and yy == 0 else rng.chance(0.5), "dx": xx, "dy": yy})
	m.nodes.append(r)
	for cc in cells_of(r):
		m.cells[_ck(cc)] = r.id
	d.to = r.id
	r.doors.append({"side": OPPOSITE[d.side], "cell": [target.x, target.y], "to": from_id, "dead": false})
	_link_neighbours(m, r)
	if o.kind == "ante":
		m.anteId = r.id
		_place_boss(m, r, rng, biome)
		for f in frontier(m):
			m.nodes[f[0]].doors[f[1]].dead = true
	else:
		# Dopo `n` scelte una sola porta nuova: l'Anticamera.
		var k: int = 1 if next_choice(m) > int(m.n) else EXIT_WEIGHTS[_weighted(rng, EXIT_WEIGHTS)][0] + (1 if size != Vector2i.ONE else 0)
		_roll_exits(m, r, rng, k)
		_ensure_exit(m, r, rng)
		# Stanza segreta: una crepa nel muro di un combattimento.
		if r.kind == "combat" and c >= 2 and not m.nodes.any(func(q): return q.kind == "secret" and not q.has("gift")) and rng.chance(SECRET_CHANCE):
			var sec := _node(m.nodes.size(), layer, "secret", SECRET_WEIGHTS[_weighted(rng, SECRET_WEIGHTS)][0], "segreta")
			sec.seed = rng.next_u32()
			sec.offgrid = true
			sec.cell = r.cell.duplicate()
			sec.doors = [{"side": "s", "cell": r.cell.duplicate(), "to": r.id, "dead": false}]
			_put_page(m, sec)
			m.nodes.append(sec)
			r.secretId = sec.id
		Hidden.place(m, r, c)
		_roll_offers(m, r)
	return r.id


## Finché in questo bioma manca un foglio, la segreta lo contiene più spesso, e mai uno già letto. Sorteggio suo.
static func _put_page(m: Dictionary, sec: Dictionary) -> void:
	if not m.has("pages"):
		return
	var rng := _rng(m, "page:%d" % sec.id)
	if rng.chance(PAGE_CHANCE):
		sec.reward = "lore"
		sec.page = rng.pick(m.pages)
	elif sec.reward == "lore":
		var rest := SECRET_WEIGHTS.filter(func(e): return e[0] != "lore")
		sec.reward = rest[_weighted(rng, rest)][0]


## Collega la stanza nuova a tutte le stanze già aperte che le stanno accanto (nascono degli anelli, come in Isaac):
## una porta per coppia di stanze. Se su quel muro c'era una porta murata si riapre, se no ne nasce una nuova nelle
## due stanze. Resta fuori solo la stanza del boss: ci si entra dall'Anticamera.
static func _link_neighbours(m: Dictionary, r: Dictionary) -> void:
	var linked := {int(r.id): true}
	for d in r.doors:
		linked[int(d.to)] = true
	for c in cells_of(r):
		for s in SIDES:
			var t: Vector2i = c + DIR[s]
			var id := int(m.cells.get(_ck(t), -1))
			if id < 0 or linked.has(id) or m.nodes[id].kind == "boss":
				continue
			# L'Anticamera tiene sempre un muro libero per la porta del boss.
			if r.kind == "shop" and r.fountain and r.doors.size() >= 3:
				return
			linked[id] = true
			var b: Dictionary = m.nodes[id]
			var back: Dictionary = {}
			for d in b.doors:
				if d.side == OPPOSITE[s] and _v(d.cell) == t:
					back = d
			if back.is_empty():
				back = {"side": OPPOSITE[s], "cell": [t.x, t.y]}
				b.doors.append(back)
			back.to = int(r.id)
			back.dead = false
			back.erase("closed")
			back.erase("offer")
			r.doors.append({"side": s, "cell": [c.x, c.y], "to": id, "dead": false})


## La stanza di un boss: la sua (`room` in bosses_gd.json) se è nel suo bioma, se no quella comune del bioma.
static func boss_room(biome: Dictionary, boss: String) -> String:
	var def: Dictionary = GameData.BOSSES[boss]
	return def.get("room", biome.bossRoom) if def.biome == biome.id else biome.bossRoom


## Mai verso il basso: si entrerebbe dall'alto, dove sta il boss.
const BOSS_SIDES := ["n", "e", "w"]


## La stanza del boss accanto all'Anticamera, su una cella libera; se non ce n'è, fuori griglia.
static func _place_boss(m: Dictionary, ante: Dictionary, rng: Rng, biome: Dictionary) -> void:
	var bn := _node(m.nodes.size(), int(m.n) + 2, "boss", "none", biome.bossRoom)
	bn.boss = rng.pick(biome.bosses)
	if m.has("feast"):
		bn.boss = m.feast  # Trophies.set_feast
	bn.template = boss_room(biome, bn.boss)
	bn.seed = rng.next_u32()
	var a := _v(ante.cell)
	var used := {}
	for d in ante.doors:
		used[d.side] = true
	var side := ""
	var ante_cells := cells_of(ante)
	for pass_ in 2:
		if side != "":
			break
		var least := 99
		for s in BOSS_SIDES:
			var t0: Vector2i = a + DIR[s]
			var crowd := _crowding(m, t0, ante_cells)
			if crowd < least and not used.has(s) and not m.cells.has(_ck(t0)) and (pass_ == 1 or not m.ghosts.has(_ck(t0))):
				side = s
				least = crowd
	if side == "":
		for s in BOSS_SIDES:
			if not used.has(s):
				side = s
				break
		bn.offgrid = true
	var t: Vector2i = a + DIR[side]
	bn.cell = [t.x, t.y]
	if not bn.offgrid:
		m.cells[_ck(t)] = bn.id
		m.ghosts.erase(_ck(t))
	m.nodes.append(bn)
	m.bossId = bn.id
	ante.doors.append({"side": side, "cell": [a.x, a.y], "to": bn.id, "dead": false})
	bn.doors.append({"side": OPPOSITE[side], "cell": [t.x, t.y], "to": ante.id, "dead": false})


# ─── Salvataggio e test ─────────────────────────────────────────────────

## Dopo un giro in JSON i numeri tornano float: rimette gli interi dove servono.
static func normalize(m: Dictionary) -> Dictionary:
	for k in ["n", "choices", "anteId", "bossId"]:
		m[k] = int(m[k])
	m.relAt = int(m.get("relAt", 0))
	if m.has("meet"):
		m.meetAt = int(m.meetAt)
	for k in m.cells:
		m.cells[k] = int(m.cells[k])
	for k in m.counts:
		m.counts[k] = int(m.counts[k])
	for n in m.nodes:
		for k in ["id", "layer", "seed", "secretId"]:
			n[k] = int(n[k])
		if n.has("hiddenId"):
			n.hiddenId = int(n.hiddenId)
		n.cell = [int(n.cell[0]), int(n.cell[1])]
		n.size = [int(n.size[0]), int(n.size[1])]
		for p in n.parts:
			p.dx = int(p.dx)
			p.dy = int(p.dy)
		for d in n.doors:
			d.to = int(d.to)
			d.cell = [int(d.cell[0]), int(d.cell[1])]
	return m


static func _or_dash(v: Variant) -> String:
	return "-" if v == null else str(v)


## Impronta della mappa per i test di riproducibilità.
static func map_hash(m: Dictionary) -> String:
	var parts := PackedStringArray(["n%d" % int(m.n)])
	for n in m.nodes:
		var ds := PackedStringArray()
		for d in n.doors:
			var off = d.get("offer")
			ds.append("%s%d,%d>%d%s%s" % [d.side, int(d.cell[0]), int(d.cell[1]), int(d.to), "x" if d.dead else "",
				":" + str(off.kind) + "." + str(off.reward) if off != null else ""])
		parts.append("%d.%s.%s.%s.%s.%d.%d.%d.%d.%d.%s.%d.%s@%d,%d:%dx%d[%s]" % [
			n.id, n.kind, n.reward, _or_dash(n.timbro), n.template, 1 if n.mirror else 0, n.seed,
			1 if n.fountain else 0, 1 if n.cursed else 0, 1 if n.elite else 0, _or_dash(n.event), n.secretId, _or_dash(n.boss),
			int(n.cell[0]), int(n.cell[1]), int(n.size[0]), int(n.size[1]), " ".join(ds),
		])
	return "|".join(parts)


## Esplora la mappa con una regola fissa (la porta `pick` fra quelle da aprire, modulo quante sono) finché c'è il
## boss: per i test.
static func autoplay(m: Dictionary, pick := 0) -> Dictionary:
	var guard := 0
	while int(m.bossId) < 0 and guard < 64:
		guard += 1
		var f := frontier(m)
		if f.is_empty():
			break
		var g: Array = f[pick % f.size()]
		open_door(m, g[0], g[1])
	return m
