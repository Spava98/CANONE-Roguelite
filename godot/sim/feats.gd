class_name Feats
## Le imprese che sbloccano i personaggi (docs/plan/segreti.md §3). `World.secrets` è chi manca ancora: vuoto (sfide, codici,
## test, simulazioni) non cambia niente. Quando un'impresa riesce parte l'evento `feat`, e chi gioca ha subito il personaggio,
## comunque finisca la run. Nel «Da capo» non contano.

static var IDS: Array = GameData._module("secrets_gd").FEATS


## I personaggi ancora da trovare di un profilo.
static func missing(p: Dictionary) -> Array:
	return IDS.filter(func(id): return not p.unlocks.has("char_" + id))


## Gli eventi «?» che servono a chi manca: la mappa li offre più spesso.
static func wanted_events(secrets: Array) -> Array:
	var by: Dictionary = GameData._module("secrets_gd").FEAT_EVENTS
	return secrets.filter(func(id): return by.has(id)).map(func(id): return by[id])


static func _done(w: World, id: String) -> void:
	if w.loop > 0 or not w.secrets.has(id):
		return
	w.secrets.erase(id)
	w.emit({"type": "feat", "id": id})


## Si sta affrontando un boss di fine bioma e il Solista manca: conta quanti Accordi hai fatto qui.
static func counting(w: World) -> bool:
	return w.loop == 0 and w.secrets.has("solista") and w.boss != null and not w.boss.dead and w.boss.boss != null \
		and not GameData.BOSSES[w.boss.boss.id].get("mini", false)


## Battuto un boss di fine bioma.
static func boss_down(w: World) -> void:
	if w.room_chords == 0:
		_done(w, "solista")
	if w.muti_biome == w.biome_index:
		_done(w, "muta")
	if w.biome.id == "campanile" and not w.meet.has("campanara"):
		_done(w, "campanaro")


## Le volte che l'Amanuense deve sentire la nota che gli manca, nello stesso scontro.
const PEN_NOTES := 2


## L'Amanuense ha sentito abbastanza: andandosene lascerà la penna a te.
static func pen(w: World, b: BossState) -> bool:
	return w.loop == 0 and w.secrets.has("amanuense") and b.given >= PEN_NOTES


## Battuto un boss qualsiasi: i due personaggi segreti (docs/plan/segreti.md §4).
static func boss_left(w: World, b: BossState) -> void:
	if b.id == "amanuense" and pen(w, b):
		b.pen = true
		_done(w, "amanuense")
	if b.id == "prima_voce":
		_done(w, "prima_voce")


static func form(w: World, timbro: String) -> void:
	if timbro == "organo":
		_done(w, "organista")


## Scelta un'opzione di un evento: la vita data al Coro dei muti vale fino al boss di questo bioma.
static func chose(w: World, event_id: String, option: String) -> void:
	if event_id == "coro_dei_muti" and option == "dona" and w.loop == 0:
		w.muti_biome = w.biome_index


## Vinto il combattimento di un evento.
static func fight_won(w: World) -> void:
	if w.node.get("event") == "specchio_nero":
		_done(w, "gemella")
