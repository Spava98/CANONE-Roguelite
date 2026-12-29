class_name Profile
## Porting di src/meta/profile.ts: tutto ciò che sopravvive tra una run e l'altra.
## Il profilo è un Dictionary con le stesse chiavi della versione TS (camelCase), così un profilo esportato
## dal browser si importa qui e viceversa. Schema versionato: ogni salvataggio passa dalle migrazioni.
## Puro salvo `load_profile`/`save_profile`, che scrivono in user:// (cartella dati del gioco).

const PROFILE_VERSION := 3
## Contrappunto minimo per l'epilogo "alto".
const TRUE_HIGH_HEAT := 32
const STORAGE_PATH := "user://profile.json"
const EXPORT_PREFIX := "CANONE"
const TUTORIAL_ALL := ["move", "attack", "voice", "dash", "chord", "pickup", "doors", "fiato", "shop", "event", "boss"]

## Chi può tornare nel Sagrato (docs/plan/sagrato-desolato.md); l'Eco c'è sempre. In `returns` del profilo c'è chi è
## tornato: 0 salvato ma non ancora visto arrivare, 1 già visto. Chi manca, non c'è.
const RETURNS := ["maestro", "custode", "liutaio", "archivista", "campanara"]
## Un profilo nuovo comincia nel Sagrato vuoto. Le prove della sala piena lo spengono.
static var start_empty := true

## Ultimo errore di `migrate`/`import_profile` (vuoto se tutto è andato bene).
static var last_error := ""


static func empty_seen() -> Dictionary:
	return {"enemies": [], "bosses": [], "relics": [], "events": [], "biomes": [], "lore": []}


static func default_settings() -> Dictionary:
	return {
		"lang": "it", "volume": 0.7, "music": 1.0, "sfx": 1.0, "muted": false, "shake": 1.0, "flash": 1.0, "palette": "normal",
		"speed": 1.0, "bold": false, "aim": 28, "hints": true,
		"window": "window", "scale": 3, "vsync": true, "keys": KeyMap.clone_keys(KeyMap.DEFAULT_KEYS),
	}


static func new_profile(now := 0) -> Dictionary:
	return {
		"version": PROFILE_VERSION, "created": now, "echi": 0, "echiTotal": 0, "runs": 0, "wins": 0, "deaths": 0, "bestBiome": 0, "bestWinTicks": null,
		"unlocks": [], "debut": 0, "seen": empty_seen(), "killedBy": {}, "bossKills": {}, "weaponRuns": {}, "characterRuns": {},
		"dialogue": {"seen": [], "flags": []}, "settings": default_settings(),
		"last": {"character": "corifea", "weapon": "diapason", "arrangement": ""}, "history": [], "heat": {}, "heatBest": {},
		"challenges": {"daily": {}, "weekly": {}}, "bestLoop": 0, "endings": [], "tutorial": [],
		"returns": {} if start_empty else all_returned(),
		# I segreti (docs/plan/segreti.md): fogli letti, segreti trovati, indizi già dati dall'Eco (Pages).
		"pages": [], "secrets": [], "hints": {"run": 0, "said": {}},
	}


static func all_returned() -> Dictionary:
	var out := {}
	for id in RETURNS:
		out[id] = 1
	return out


static func is_back(p: Dictionary, id: String) -> bool:
	return p.returns.has(id)


## `id` è stato visto arrivare nel Sagrato: la prossima volta c'è e basta (nuovo profilo).
static func seen_back(p: Dictionary, id: String) -> Dictionary:
	if not p.returns.has(id):
		return p
	var q := p.duplicate(true)
	q.returns[id] = 1
	return q


## Chi manca ancora, nell'ordine di RETURNS.
static func missing(p: Dictionary) -> Array:
	return RETURNS.filter(func(id): return not p.returns.has(id))


## `id` è salvo: da ora sta nel Sagrato, dove non è ancora stato visto arrivare (nuovo profilo; lo stesso se c'era già).
static func rescue(p: Dictionary, id: String) -> Dictionary:
	if not RETURNS.has(id) or p.returns.has(id):
		return p
	var q := p.duplicate(true)
	q.returns[id] = 0
	return q


## I numeri del JSON arrivano tutti float: quelli interi tornano int, come nel profilo nuovo.
static func ints(v: Variant) -> Variant:
	if v is float and is_finite(v) and v == floorf(v) and absf(v) < 9.0e15:
		return int(v)
	if v is Array:
		return v.map(func(x): return ints(x))
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = ints(v[k])
		return out
	return v


static func _merged(base: Dictionary, over: Variant) -> Dictionary:
	var out := base.duplicate(true)
	if over is Dictionary:
		for k in over:
			out[k] = over[k]
	return out


## Migrazioni: la i-esima porta un profilo dalla versione i alla i+1.
## v0 → v1: il "profilo" era solo lo Strumento salvato a parte (M3).
## v1 → v2: aggiunti storia delle run, uccisori e boss sconfitti.
## v2 → v3: Contrappunto (gradi scelti e record per Strumento); le vittorie già fatte valgono come grado 0.
static func _migrate_step(v: int, p: Dictionary) -> Dictionary:
	match v:
		0:
			var weapon: String = p.weapon if p.get("weapon") is String else "diapason"
			var v1 := new_profile()
			v1.version = 1
			v1.last = {"character": "corifea", "weapon": weapon, "arrangement": ""}
			if p.get("weapon") is String:
				v1.returns = all_returned()  # Aveva già giocato: tiene tutti.
			v1.erase("history")
			v1.erase("killedBy")
			v1.erase("bossKills")
			return v1
		1:
			var q := p.duplicate(true)
			q.version = 2
			q.history = p.history if p.get("history") is Array else []
			q.killedBy = p.killedBy if p.get("killedBy") != null else {}
			q.bossKills = p.bossKills if p.get("bossKills") != null else {}
			return q
		_:
			var heat_best := {}
			for h in (p.history if p.get("history") is Array else []):
				if h is Dictionary and h.get("outcome") == "victory" and h.get("weapon") is String:
					heat_best[h.weapon] = 0
			var q := p.duplicate(true)
			q.version = 3
			q.heat = {}
			q.heatBest = heat_best
			return q


## Porta un oggetto qualsiasi alla versione corrente e completa i campi mancanti; null per un profilo di
## una versione futura (vedi `last_error`).
static func migrate(raw: Variant) -> Variant:
	last_error = ""
	var p: Dictionary = ints(raw).duplicate(true) if raw is Dictionary else {}
	var v: int = int(p.version) if (p.get("version") is int or p.get("version") is float) else 0
	if v > PROFILE_VERSION:
		last_error = "profilo di una versione futura (%d)" % v
		return null
	while v < PROFILE_VERSION:
		p = _migrate_step(v, p)
		v += 1
	var d := new_profile()
	var out := _merged(d, p)
	out.seen = _merged(empty_seen(), p.get("seen"))
	out.settings = _merged(d.settings, p.get("settings"))
	out.settings["keys"] = KeyMap.sanitize_keys(out.settings.get("keys"))
	out.last = _merged(d.last, p.get("last"))
	out.dialogue = _merged(d.dialogue, p.get("dialogue"))
	for k in ["echi", "echiTotal", "runs", "wins", "deaths", "bestBiome", "debut", "bestLoop"]:
		var x = out.get(k)
		if not (x is int or x is float) or not is_finite(float(x)) or x < 0:
			out[k] = 0
	if not out.unlocks is Array:
		out.unlocks = []
	if not p.get("endings") is Array:
		out.endings = ["primo"] if out.wins > 0 else []
	# Chi aveva già visto il finale vero ha già battuto la Prima Voce.
	if out.endings is Array and out.endings.has("vero") and not out.unlocks.has("char_prima_voce"):
		out.unlocks = out.unlocks + ["char_prima_voce"]
	# Chi ha già giocato prima del tutorial non lo riceve da capo: solo i profili nuovi lo vedono.
	if not p.get("tutorial") is Array:
		out.tutorial = TUTORIAL_ALL.duplicate() if out.runs > 0 else []
	# Chi ha già giocato tiene tutti: il Sagrato vuoto lo vede solo chi comincia.
	if p.get("returns") is Dictionary:
		out.returns = {}
		for id in RETURNS:
			if p.returns.has(id):
				out.returns[id] = 1 if p.returns[id] is int and p.returns[id] != 0 else 0
	else:
		out.returns = {} if start_empty and out.runs == 0 else all_returned()
	for k in ["pages", "secrets"]:
		if not out[k] is Array:
			out[k] = []
	out.hints = _merged(d.hints, p.get("hints"))
	if not out.hints.said is Dictionary or not out.hints.run is int:
		out.hints = d.hints
	out.heat = Rules.clamp_heat(out.heat if out.get("heat") is Dictionary else {})
	if not out.get("heatBest") is Dictionary:
		out.heatBest = {}
	var ch: Dictionary = p.challenges if p.get("challenges") is Dictionary else {}
	out.challenges = {
		"daily": (ch.daily if ch.get("daily") is Dictionary else {}).duplicate(true),
		"weekly": (ch.weekly if ch.get("weekly") is Dictionary else {}).duplicate(true),
	}
	out.version = PROFILE_VERSION
	return out


static func _c(key: String) -> Variant:
	return GameData.CONTRAPPUNTO[key]


## Echi Perduti guadagnati: stanze, mini-boss, boss, biomi raggiunti e vittoria. Abbandonare dimezza.
static func echi_for(r: Dictionary) -> int:
	var e: int = int(r.roomsCleared) * 2 + r.minibosses.size() * 6 + r.bosses.size() * 15 + int(r.biomeIndex) * 5
	if r.outcome == "victory":
		e += 50
	if r.outcome == "abandon":
		e = e / 2
	e += int(r.get("loops", 0)) * int(_c("LOOP_ECHI"))
	var mul: float = 1.0 + float(_c("HEAT_ECHI_PER_LEVEL")) * int(r.get("heat", 0))
	return maxi(1, int(MathX.jround(e * mul)))


static func _add_all(list: Array, items: Array) -> Array:
	var out := list.duplicate()
	for i in items:
		if not out.has(i):
			out.append(i)
	return out


## Applica l'esito di una run al profilo (nuovo dizionario; il vecchio resta intatto).
## {profile, echi, heatRecord, endings, [score, official, best]}.
static func apply_run(p: Dictionary, r: Dictionary) -> Dictionary:
	var ranked: bool = r.get("ranked") != false
	var echi := echi_for(r) if ranked else 0
	var q := p.duplicate(true)
	var challenge = r.get("challenge")
	var heat: int = int(r.get("heat", 0))
	var loops: int = int(r.get("loops", 0))
	q.runs += 1
	# Il Maestro ha sentito cantare: torna dopo la prima run, comunque sia finita. Gli altri si salvano durante la run.
	if ranked and challenge == null:
		q = rescue(q, "maestro")
	# Nuova soglia di Contrappunto battuta con questo Strumento: premio per ogni grado in più.
	var heat_record := 0
	if r.outcome == "victory" and ranked and challenge == null:
		var prev = q.heatBest.get(r.weapon)
		if prev == null or heat > prev:
			heat_record = heat
			echi += int(_c("HEAT_RECORD_ECHI")) * (heat - (0 if prev == null else int(prev)))
			q.heatBest[r.weapon] = heat
	if r.outcome == "victory":
		q.wins += 1
		q.bestWinTicks = int(r.ticks) if q.bestWinTicks == null else mini(int(q.bestWinTicks), int(r.ticks))
	elif r.outcome == "dead":
		q.deaths += 1
	q.echi += echi
	q.echiTotal += echi
	q.bestBiome = maxi(q.bestBiome, int(r.biomeIndex))
	q.bestLoop = maxi(q.bestLoop, loops)
	if r.get("killedBy") != null:
		q.killedBy[r.killedBy] = int(q.killedBy.get(r.killedBy, 0)) + 1
	# Anche i mini-boss (TS non li contava): servono al codex e alle battute del Sagrato.
	for b in r.bosses + r.get("minibosses", []):
		q.bossKills[b] = int(q.bossKills.get(b, 0)) + 1
	q.weaponRuns[r.weapon] = int(q.weaponRuns.get(r.weapon, 0)) + 1
	q.characterRuns[r.character] = int(q.characterRuns.get(r.character, 0)) + 1
	q.seen.enemies = _add_all(q.seen.enemies, r.enemies)
	q.seen.bosses = _add_all(q.seen.bosses, r.bosses + r.minibosses)
	q.seen.relics = _add_all(q.seen.relics, r.relics)
	q.seen.events = _add_all(q.seen.events, r.events)
	q.seen.biomes = _add_all(q.seen.biomes, r.biomeIds)
	q.last.weapon = r.weapon
	q.last.character = r.character
	var rec := {
		"seed": r.seed, "weapon": r.weapon, "character": r.character, "outcome": r.outcome, "biome": int(r.biomeIndex), "rooms": int(r.roomsCleared),
		"ticks": int(r.ticks), "echi": echi, "killedBy": r.get("killedBy"), "heat": heat, "loops": loops,
	}
	q.history = ([rec] + q.history).slice(0, 20)
	var endings := []
	if r.outcome == "victory":
		endings.append("primo")
	if r.get("trueEnding") == true:
		endings.append("vero")
	if r.outcome == "victory" and ranked and challenge == null and heat >= TRUE_HIGH_HEAT:
		endings.append("alto")
	var fresh := endings.filter(func(e): return not q.endings.has(e))
	q.endings = q.endings + fresh
	var res := {"profile": q, "echi": echi, "heatRecord": heat_record, "endings": fresh}
	if challenge != null:
		var score := Challenges.score(r)
		var book: Dictionary = q.challenges[challenge.kind]
		var prev = book.get(challenge.id)
		res.score = score
		res.official = prev == null
		res.best = prev == null or score > prev.best
		if prev == null:
			book[challenge.id] = {"score": score, "best": score, "outcome": r.outcome, "attempts": 1}
		else:
			var nb: Dictionary = prev.duplicate()
			nb.attempts = int(prev.attempts) + 1
			nb.best = maxi(int(prev.best), score)
			if challenge.kind == "weekly" and score > prev.best:
				nb.score = score
				nb.outcome = r.outcome
			book[challenge.id] = nb
	return res


# ---------------- Esportazione ----------------

## Stringa portabile: prefisso, versione, dati in base64 e impronta per accorgersi di copie rovinate.
static func export_profile(p: Dictionary) -> String:
	var body := Marshalls.utf8_to_base64(JSON.stringify(p))
	var check := MathX.base36(Rng.hash_string(body))
	return "%s%d.%s.%s" % [EXPORT_PREFIX, int(p.version), body, check]


## Profilo da una stringa esportata (anche dal browser); null se non valida (vedi `last_error`).
static func import_profile(text: String) -> Variant:
	var ws := RegEx.create_from_string("\\s+")
	var s := ws.sub(text.strip_edges(), "", true)
	var m := RegEx.create_from_string("^CANONE(\\d+)\\.([A-Za-z0-9+/=]+)\\.([0-9A-Z]+)$").search(s)
	if m == null:
		last_error = "formato non riconosciuto"
		return null
	if MathX.base36(Rng.hash_string(m.get_string(2))) != m.get_string(3):
		last_error = "stringa rovinata (impronta diversa)"
		return null
	var data = JSON.parse_string(Marshalls.base64_to_utf8(m.get_string(2)))
	if not data is Dictionary:
		last_error = "dati illeggibili"
		return null
	return migrate(data)


# ---------------- Archiviazione ----------------

## Esito dell'ultimo `load_profile`, per avvisare chi gioca: "" tutto bene, "backup" ripreso dalla copia,
## "lost" illeggibile (ne parte uno nuovo, il file resta in `.rovinato`), "future" scritto da una versione più nuova.
static var load_status := ""


## Dizionario da un file JSON; null se manca o è rovinato.
## JSON.new().parse non stampa errori del motore: un file rovinato è un caso previsto, non un guasto.
static func read_dict(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	return json.data if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary else null


## Scrive su un file temporaneo e poi lo rinomina; il salvataggio di prima resta in `.bak`.
## Un file rovinato non prende mai il posto di una copia buona.
static func write_safe(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_string(JSON.stringify(data))
	f.close()
	if not ok:
		return false
	if read_dict(path) != null and DirAccess.rename_absolute(path, path + ".bak") != OK:
		return false
	return DirAccess.rename_absolute(tmp, path) == OK


## Carica il profilo; se è rovinato o manca prova la copia, e solo alla fine ne crea uno nuovo (vedi `load_status`).
static func load_profile(path := STORAGE_PATH, now := -1) -> Dictionary:
	if now < 0:
		now = int(Time.get_unix_time_from_system() * 1000)
	load_status = ""
	var exists := FileAccess.file_exists(path)
	for file: String in [path, path + ".bak"]:
		var data = read_dict(file)
		if data == null:
			continue
		var p = migrate(data)
		if p == null:
			# Non si ripiega sulla copia: quel profilo è buono, è il gioco a essere vecchio.
			load_status = "future"
			push_warning("%s: %s" % [last_error, file])
			return new_profile(now)
		if file != path:
			load_status = "backup"
			push_warning("profilo ripreso dalla copia: %s" % file)
			_keep_broken(path)
		return p
	if exists:
		load_status = "lost"
		push_warning("profilo illeggibile, ne parte uno nuovo: %s" % path)
		_keep_broken(path)
	return new_profile(now)


static func _keep_broken(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".rovinato")


static func save_profile(p: Dictionary, path := STORAGE_PATH) -> bool:
	return write_safe(path, p)
