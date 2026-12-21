class_name Costumes
extends RefCounted
## Come cambia l'aspetto dell'eroe con la build (solo grafica: la simulazione non ne sa niente).
## - Costumi: alcune reliquie si vedono addosso (art/aseprite/costume_defs.lua), una per slot; vince l'ultima raccolta.
## - Scintille: le reliquie senza costume lasciano lucine del colore della loro rarità attorno all'eroe.
## - Forme: con 3 oggetti dello stesso Timbro l'eroe veste il costume della Forma (forma_<timbro>), che vince sulla
##   reliquia dello stesso slot, e le scintille prendono i colori dei Timbri.
## - Aura: le reliquie dei Timbri tingono il bagliore ai piedi col colore del Timbro con più oggetti.

## Slot dietro al corpo; gli altri si disegnano sopra, in quest'ordine (il cappello copre il viso, non il contrario).
const BACK := ["back"]
const FRONT := ["neck", "chest", "face", "head"]
const RELICS_PER_MOTE := 4
const MAX_MOTES := 5
const RARITY_RANK := {"unique": 0, "fusion": 1, "legendary": 2, "dissonance": 3, "rare": 4, "common": 5}


## Slot → costume indossato. `slot_of` è la mappa id → slot dei costumi (costumes.json).
## Prima le reliquie (vince l'ultima raccolta), poi le Forme, nell'ordine in cui sono arrivate.
static func worn(relics: Array, slot_of: Dictionary, forms: Array = []) -> Dictionary:
	var out := {}
	for id in relics:
		if slot_of.has(id):
			out[slot_of[id]] = id
	for t in forms:
		var id := form_costume(t)
		if slot_of.has(id):
			out[slot_of[id]] = id
	return out


static func form_costume(timbro: String) -> String:
	return "forma_" + timbro


## Colori delle scintille: una ogni RELICS_PER_MOTE reliquie senza costume (per eccesso), al massimo MAX_MOTES,
## prese dalle più rare. Senza reliquie scoperte non ce n'è nessuna.
## Con una o più Forme le scintille prendono a turno i colori dei loro Timbri.
static func motes(relics: Array, slot_of: Dictionary, forms: Array = []) -> Array:
	var bare: Array = relics.filter(func(id): return not slot_of.has(id))
	if bare.is_empty():
		return []
	var ranked := bare.map(func(id): return _rarity(id))
	ranked.sort_custom(func(a, b): return RARITY_RANK.get(a, 9) < RARITY_RANK.get(b, 9))
	var n := mini(MAX_MOTES, ceili(bare.size() / float(RELICS_PER_MOTE)))
	var out := []
	for i in n:
		if not forms.is_empty():
			out.append(PixelArt.col(GameData.TIMBRO_COLOR[forms[i % forms.size()]]))
		else:
			out.append(PixelArt.col(GameData.RELIC_RARITY_COLOR.get(ranked[i], "#ffffff")))
	return out


## Aura dei Timbri: { color, power 1/3..1, timbro } col Timbro con più oggetti tra le reliquie (un Duetto conta per
## i suoi due Timbri; a pari merito vince quello dell'oggetto preso per ultimo). Piena con la Forma; vuota senza
## oggetti di famiglia.
static func aura(relics: Array, forms: Array = []) -> Dictionary:
	var counts := {}
	var last := {}
	for i in relics.size():
		for t in GameData.relic_timbri(relics[i]):
			counts[t] = counts.get(t, 0) + 1
			last[t] = i
	if counts.is_empty():
		return {}
	var best := ""
	for t in counts:
		if best == "" or counts[t] > counts[best] or (counts[t] == counts[best] and last[t] > last[best]):
			best = t
	var power := 1.0 if forms.has(best) else clampf(counts[best] / float(GameData.FORM_SIZE), 1.0 / GameData.FORM_SIZE, 1.0)
	return {"color": PixelArt.col(GameData.TIMBRO_COLOR[best]), "power": power, "timbro": best}


static func _rarity(id: String) -> String:
	return GameData.RELIC_BY_ID.get(id, {}).get("rarity", "common")
