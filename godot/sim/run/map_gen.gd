class_name MapGen
## Mappa a strati di un bioma (src/game/run/map.ts). Ogni stanza ha una porta verso ciascuna stanza
## dello strato successivo. Una stanza (MapNode) è un Dictionary con le chiavi della versione TS:
## {id, layer, kind, reward, timbro, template, mirror, seed, fountain, cursed, elite, event, secretId, boss}.
## La mappa: {seed, biome, layers: Array[Array[node]], nodes: Array[node]}.

const REWARD_WEIGHTS := [["boon", 34], ["relic", 30], ["notes", 18], ["heal", 14], ["partitura", 9]]


## Ricompense diverse tra loro per uno stesso strato, estratte senza ripetizione.
static func _draw_rewards(rng: Rng, n: int) -> Array:
	var bag := REWARD_WEIGHTS.duplicate()
	var out := []
	var i := 0
	while i < n and not bag.is_empty():
		var total := 0.0
		for entry in bag:
			total += entry[1]
		var r := rng.next() * total
		var k := 0
		while k < bag.size() - 1:
			r -= bag[k][1]
			if r < 0:
				break
			k += 1
		out.append(bag[k][0])
		bag.remove_at(k)
		i += 1
	return out


static func _node(id: int, layer: int, kind: String, reward: String, template: String) -> Dictionary:
	return {
		"id": id, "layer": layer, "kind": kind, "reward": reward, "timbro": null, "template": template,
		"mirror": false, "seed": 0, "fountain": false, "cursed": false, "elite": false, "event": null, "secretId": -1, "boss": null,
	}


## Genera la mappa di un bioma dal seed. Usa solo lo stream della mappa: le azioni del giocatore non la cambiano.
static func generate(seed_text: String, biome: Dictionary = GameData.BIOMES[0]) -> Dictionary:
	var key := "%s::map" % seed_text if biome.index == 0 else "%s::map::%s" % [seed_text, biome.id]
	var rng := Rng.new(Rng.hash_string(key))
	var count: int = int(biome.roomsMin) + rng.int_below(int(biome.roomsMax - biome.roomsMin) + 1)
	var rest := count / 2
	var layers := []
	var nodes := []
	var mk := func(layer: int, kind: String, reward: String, template: String) -> Dictionary:
		var n := _node(nodes.size(), layer, kind, reward, template)
		n.timbro = rng.pick(GameData.TIMBRO_IDS) if reward == "boon" else null
		n.mirror = rng.chance(0.5)
		n.seed = rng.next_u32()
		n.cursed = kind == "combat" and layer >= 2 and reward != "heal" and rng.chance(0.18)
		n.elite = kind == "combat" and not n.cursed and layer >= 3 and rng.chance(0.2)
		nodes.append(n)
		return n

	layers.append([mk.call(0, "start", "boon", biome.rooms[0])])
	for l in range(1, count):
		if l == count - 1:
			var n: Dictionary = mk.call(l, "shop", "none", "anticamera")
			n.fountain = true
			layers.append([n])
		elif l == rest - 1 and count >= 5 and not biome.minibosses.is_empty():
			# Mini-boss a metà bioma, subito prima del riposo.
			var n: Dictionary = mk.call(l, "miniboss", "relic", biome.bossRoom)
			n.boss = rng.pick(biome.minibosses)
			layers.append([n])
		elif l == rest and count >= 5:
			layers.append([mk.call(l, "shop", "none", "bottega"), mk.call(l, "fountain", "none", "fonte")])
		else:
			var size := 3 if rng.chance(0.45) else 2
			var rewards := _draw_rewards(rng, size)
			var layer := []
			for r in rewards:
				var template: String = rng.pick(biome.rooms)
				layer.append(mk.call(l, "combat", r, template))
			# Al più un evento per strato, al posto di una stanza di combattimento.
			if l >= 2 and rng.chance(0.3):
				var n: Dictionary = layer[rng.int_below(layer.size())]
				n.kind = "event"
				n.reward = "none"
				n.template = "evento"
				n.cursed = false
				n.elite = false
				n.event = rng.pick(GameData.EVENTS).id
			# Stanza segreta: una crepa nel muro di una stanza di combattimento.
			if l >= 2 and l <= count - 3 and rng.chance(0.35):
				var host = null
				for n in layer:
					if n.kind == "combat":
						host = n
						break
				if host != null:
					var sec := _node(nodes.size(), l, "secret", "relic", "segreta")
					sec.seed = rng.next_u32()
					nodes.append(sec)
					host.secretId = sec.id
			layers.append(layer)
	var boss_node: Dictionary = mk.call(count, "boss", "none", biome.bossRoom)
	boss_node.boss = rng.pick(biome.bosses)
	layers.append([boss_node])
	return {"seed": seed_text, "biome": biome.id, "layers": layers, "nodes": nodes}


static func _or_dash(v: Variant) -> String:
	return "-" if v == null else str(v)


## Impronta della mappa per i test di riproducibilità (identica a mapHash della versione TS).
static func map_hash(m: Dictionary) -> String:
	var parts := PackedStringArray()
	for l in m.layers:
		var ns := PackedStringArray()
		for n in l:
			ns.append("%d.%s.%s.%s.%s.%d.%d.%d.%d.%d.%s.%d.%s" % [
				n.id, n.kind, n.reward, _or_dash(n.timbro), n.template, 1 if n.mirror else 0, n.seed,
				1 if n.fountain else 0, 1 if n.cursed else 0, 1 if n.elite else 0, _or_dash(n.event), n.secretId, _or_dash(n.boss),
			])
		parts.append(",".join(ns))
	return "|".join(parts)
