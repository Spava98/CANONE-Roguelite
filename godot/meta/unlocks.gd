class_name Unlocks
## Porting di src/meta/unlocks.ts (parte sul profilo): Organo e scala dei debutti.
## Cosa comporta un insieme di sblocchi per una run sta in sim/run/meta_config.gd (MetaConfig).


## I personaggi non si comprano e non arrivano da soli: si trovano giocando (sim/feats.gd). Vero solo per il confronto con TS.
static var ts_rules := false


static func _ladder() -> Array:
	return _u().DEBUT_LADDER if ts_rules else GameData._module("secrets_gd").DEBUT_LADDER


static func _u() -> Dictionary:
	return GameData._module("unlocks")


## Si può comprare: non posseduto, prerequisiti presenti.
static func available(p: Dictionary, u: Dictionary) -> bool:
	if p.unlocks.has(u.id) or (u.kind == "character" and not ts_rules):
		return false
	for r in u.get("requires", []):
		if not p.unlocks.has(r):
			return false
	return true


## Sblocchi in vendita all'Organo, dal meno caro (a parità di prezzo, nell'ordine dei dati).
static func shop_list(p: Dictionary) -> Array:
	var list := []
	var i := 0
	for u in GameData.UNLOCKS:
		if available(p, u):
			list.append([u, i])
		i += 1
	list.sort_custom(func(a, b): return a[0].cost < b[0].cost or (a[0].cost == b[0].cost and a[1] < b[1]))
	return list.map(func(x): return x[0])


## Compra uno sblocco con gli Echi; null se non si può.
static func buy_unlock(p: Dictionary, id: String) -> Variant:
	var u = GameData.UNLOCK_BY_ID.get(id)
	if u == null or not available(p, u) or p.echi < u.cost:
		return null
	var q := p.duplicate(true)
	q.echi -= int(u.cost)
	q.unlocks.append(u.id)
	return q


## Gradino della scala dei debutti dopo una run: {profile, unlocked} (unlocked "" dopo la decima run).
static func grant_debut(p: Dictionary) -> Dictionary:
	var ladder := _ladder()
	if p.debut >= ladder.size():
		return {"profile": p, "unlocked": ""}
	# Il primo gradino non ancora posseduto (qualcuno può essere già stato comprato all'Organo).
	# Si riparte dall'inizio: chi aveva cominciato la scala vecchia, coi personaggi, non ne perde nessuno.
	for i in ladder.size():
		var id: String = ladder[i]
		if not p.unlocks.has(id):
			var q := p.duplicate(true)
			q.debut = maxi(int(p.debut), i) + 1
			q.unlocks.append(id)
			return {"profile": q, "unlocked": id}
	# Tutta la scala già posseduta: si chiude con lo sblocco disponibile meno caro, se c'è.
	var shop := shop_list(p)
	var q := p.duplicate(true)
	q.debut = ladder.size()
	if shop.is_empty():
		return {"profile": q, "unlocked": ""}
	q.unlocks.append(shop[0].id)
	return {"profile": q, "unlocked": shop[0].id}
