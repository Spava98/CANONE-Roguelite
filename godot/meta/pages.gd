class_name Pages
## I fogli trovati e gli indizi sui segreti (docs/plan/segreti.md §7). `pages` nel profilo: i frammenti già letti, che restano
## nel Codex. `hints`: quando l'Eco ha dato l'ultimo indizio, e quante volte ognuno.

## Run fra un indizio dell'Eco e il successivo.
const HINT_EVERY := 3
## L'ordine in cui l'Archivista sceglie il foglio da dare: prima quelli della sua Biblioteca.
const GIFT_ORDER := ["biblioteca", "navata", "canneto", "campanile"]

static var HINTS: Array = GameData._module("secrets_gd").HINTS


static func missing(p: Dictionary) -> Array:
	return GameData.FRAGMENTS.map(func(f): return f.id).filter(func(id): return not p.pages.has(id))


## `id` è stato letto (nuovo profilo; lo stesso se c'era già).
static func read(p: Dictionary, id: String) -> Dictionary:
	if p.pages.has(id) or not GameData.FRAGMENTS.any(func(f): return f.id == id):
		return p
	var q := p.duplicate(true)
	q.pages.append(id)
	return q


## Il foglio che darebbe l'Archivista, "" se li hai tutti.
static func gift(p: Dictionary) -> String:
	for b in GIFT_ORDER:
		for f in GameData.FRAGMENTS:
			if f.biome == b and not p.pages.has(f.id):
				return f.id
	return ""


## Il segreto di cui l'Eco può parlare adesso, "" se nessuno: solo dopo una morte e ogni HINT_EVERY run. Fra quelli aperti,
## non trovati e nei biomi raggiunti nell'ultima run, il meno detto; a parità, il più vicino a dove sei arrivata.
static func hint(p: Dictionary) -> String:
	if p.history.is_empty() or p.history[0].outcome != "dead" or p.runs - int(p.hints.run) < HINT_EVERY:
		return ""
	var best := ""
	var rank := [0, 0]
	for h in HINTS:
		if not h.open or p.secrets.has(h.id) or p.unlocks.has("char_" + h.id) or int(h.biome) > int(p.history[0].get("biome", 0)):
			continue
		if h.has("met") and not p.bossKills.get(h.met, 0) and not p.killedBy.get(h.met, 0):
			continue
		if h.has("won") and not p.bossKills.get(h.won, 0):
			continue
		var r := [int(p.hints.said.get(h.id, 0)), -int(h.biome)]
		if best == "" or r < rank:
			best = h.id
			rank = r
	return best


## L'Eco ha parlato di `id` (nuovo profilo).
static func hinted(p: Dictionary, id: String) -> Dictionary:
	var q := p.duplicate(true)
	q.hints.run = int(p.runs)
	q.hints.said[id] = int(q.hints.said.get(id, 0)) + 1
	return q
