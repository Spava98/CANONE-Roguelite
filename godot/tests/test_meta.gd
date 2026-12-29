extends TestCase
## G4: meta contro TS (golden/meta.json, metaVectors in src/tools/golden.ts): codici run, sfide,
## catena di run sul profilo (Echi, record, finali, sfide, scala dei debutti, Organo, lore, dialoghi),
## migrazioni, esportazione e tasti.


func _null_if_empty(s: String) -> Variant:
	return null if s == "" else s


func _sets(c: Dictionary) -> Dictionary:
	var out := c.duplicate()
	var lr: Array = c.lockedRelics.keys()
	lr.sort()
	var lp: Array = c.lockedPartiture.keys()
	lp.sort()
	out.lockedRelics = lr
	out.lockedPartiture = lp
	return out


## I vettori TS hanno ancora i doni (docs/plan/doni-in-oggetti.md): si toglie `seen.boons` dal profilo atteso.
func _no_boons(p: Variant) -> Variant:
	if not (p is Dictionary) or not p.has("seen"):
		return p
	var out: Dictionary = p.duplicate(true)
	out.seen.erase("boons")
	return out


## Configurazione senza le reliquie chiuse e i Duetti, che in Godot vengono dai pacchetti di reliquie (test_profile).
func _meta_cmp(c: Dictionary) -> Dictionary:
	var out := c.duplicate()
	out.erase("lockedRelics")
	out.erase("duets")
	return out


func test_codici_run() -> void:
	var g = golden("meta.json")
	if g == null:
		return
	for row in g.codes:
		var cfg: Dictionary = Profile.ints(row.cfg)
		var code := RunCode.encode(cfg)
		check_eq(code, row.code, "codice")
		check_same(RunCode.decode(row.code), row.decoded, "decodifica %s" % row.code)
		check_same(RunCode.required_unlocks(cfg), row.required, "sblocchi richiesti %s" % row.code)
		check_eq(RunCode.is_ranked(cfg, [], false), row.rankedEmpty, "in classifica (profilo vuoto) %s" % row.code)
		var all: Array = GameData.UNLOCKS.map(func(u): return u.id)
		check_eq(RunCode.is_ranked(cfg, all, true), row.rankedAll, "in classifica (tutto) %s" % row.code)
	for row in g.badCodes:
		check_eq(RunCode.decode(row[0]) != null, row[1], "codice «%s» valido" % row[0])


func test_sfide() -> void:
	var g = golden("meta.json")
	if g == null:
		return
	for row in g.challenges:
		var t := int(row.t)
		check_eq(Challenges.week_id(t), row.week, "settimana ISO di %d" % t)
		var d := Challenges.daily(t)
		var w := Challenges.weekly(t)
		var ed: Dictionary = row.daily.duplicate()
		ed.erase("code")
		var ew: Dictionary = row.weekly.duplicate()
		ew.erase("code")
		check_same(d, ed, "giornaliera %s" % row.daily.id)
		check_same(w, ew, "settimanale %s" % row.weekly.id)
		check_eq(RunCode.encode(d.cfg), row.daily.code, "codice giornaliera")
		check_eq(RunCode.encode(w.cfg), row.weekly.code, "codice settimanale")
	for row in g.resultChecks:
		check_eq(Challenges.check_result_code(row[0]), row[1], "codice-risultato %s" % row[0])


## TS non sa chi è tornato nel Sagrato.
func _no_returns(p: Dictionary) -> Dictionary:
	var q := p.duplicate()
	for k in ["returns", "pages", "secrets", "hints"]:
		q.erase(k)
	# Le opzioni di finestra ci sono solo in Godot.
	q.settings = q.settings.duplicate()
	for k in ["window", "scale", "vsync"]:
		q.settings.erase(k)
	return q


func test_catena_di_run_sul_profilo() -> void:
	var g = golden("meta.json")
	if g == null:
		return
	# TS non ha le battute sui boss rifatti (bosses_gd.json): qui si parla con il solo elenco esportato.
	var all: Array = GameData.CONVERSATIONS
	GameData.CONVERSATIONS = GameData._module("dialogue").CONVERSATIONS
	# Differenza voluta da TS: da noi i personaggi non si comprano (sim/feats.gd).
	Unlocks.ts_rules = true
	var p := Profile.new_profile(0)
	var i := 0
	for row in g.chain:
		var r: Dictionary = Profile.ints(row.result)
		var talk := {}
		for npc in GameData.HUB.HUB_NPCS:
			var c = Dialogue.pick_conversation(npc.id, p)
			talk[npc.id] = c.id if c != null else null
			if c != null and (i + npc.id.length()) % 2 == 0:
				p = Dialogue.mark_heard(p, c.id)
		check_same(talk, row.talk, "run %d dialoghi" % i)
		var ap := Profile.apply_run(p, r)
		# Differenza voluta da TS: qui i mini-boss battuti si contano in bossKills. Si tolgono per confrontare il resto.
		for b in r.minibosses:
			ap.profile.bossKills[b] -= 1
			if ap.profile.bossKills[b] == 0:
				ap.profile.bossKills.erase(b)
		var debut := Unlocks.grant_debut(ap.profile)
		var lore := Dialogue.grant_lore(debut.profile)
		p = lore.profile
		var shop: Array = Unlocks.shop_list(p).map(func(u): return u.id)
		if not shop.is_empty() and i % 2 == 0:
			p.echi += 200
			var bought = Unlocks.buy_unlock(p, shop[0])
			if bought != null:
				p = bought
		check_eq(Profile.echi_for(r), int(row.echi), "run %d Echi" % i)
		check_eq(Challenges.score(r), int(row.score), "run %d punteggio" % i)
		check_eq(Challenges.result_code("D20261209", Challenges.score(r), r.outcome), row.resultCode, "run %d codice-risultato" % i)
		var got := {"echi": ap.echi, "heatRecord": ap.heatRecord, "endings": ap.endings, "score": ap.get("score"), "official": ap.get("official"), "best": ap.get("best")}
		check_same(got, row.apply, "run %d esito" % i)
		check_eq(_null_if_empty(debut.unlocked), row.debut, "run %d debutto" % i)
		check_same(lore.found, row.lore, "run %d lore" % i)
		check_same(shop, row.shop, "run %d Organo" % i)
		check_same(_no_returns(p), _no_boons(row.profile), "run %d profilo" % i)
		check_same(_meta_cmp(_sets(MetaConfig.from_unlocks(p.unlocks))), _meta_cmp(row.meta), "run %d configurazione" % i)
		i += 1
	check_same(_no_returns(p), _no_boons(g.final), "profilo finale")
	GameData.CONVERSATIONS = all
	Unlocks.ts_rules = false


func test_esportazione() -> void:
	var g = golden("meta.json")
	if g == null:
		return
	# Una stringa esportata dal browser si importa identica.
	# In più ha la Prima Voce: quel profilo ha già visto il finale vero (docs/plan/segreti.md §4).
	var got: Dictionary = _no_returns(Profile.import_profile(g.exported))
	check(got.unlocks.has("char_prima_voce"), "finale vero: la Prima Voce")
	got.unlocks = got.unlocks.filter(func(u): return u != "char_prima_voce")
	check_same(got, g.final, "importazione dal browser")
	# Andata e ritorno in Godot.
	var p = Profile.import_profile(g.exported)
	if p == null:
		return
	check_same(Profile.import_profile(Profile.export_profile(p)), p, "andata e ritorno")
	var s := Profile.export_profile(p)
	var broken := s.substr(0, 20) + ("A" if s[20] != "A" else "B") + s.substr(21)
	check(Profile.import_profile(broken) == null, "stringa rovinata rifiutata")
	check(Profile.import_profile("ciao") == null, "formato sbagliato rifiutato")
	check(Profile.migrate({"version": 99}) == null, "versione futura rifiutata")


func test_migrazioni() -> void:
	var g = golden("meta.json")
	if g == null:
		return
	for row in g.migrations:
		check_same(_no_returns(Profile.migrate(row.raw)), _no_boons(row.out), "migrazione di %s" % JSON.stringify(row.raw))


func test_tasti() -> void:
	var g = golden("meta.json")
	if g == null:
		return
	for row in g.names:
		check_eq(KeyMap.key_name(row[0]), row[1], "nome di %s" % row[0])
		check_eq(KeyMap.key_name(row[0], true), row[2], "nome semplice di %s" % row[0])
		check_eq(KeyMap.key_name(row[0], false, "SPAZIO"), row[3], "nome tradotto di %s" % row[0])
	var km := KeyMap.clone_keys(KeyMap.DEFAULT_KEYS)
	for row in g.binds:
		km = KeyMap.clear_secondary(km, row.action) if row.code == null else KeyMap.bind_key(km, row.action, row.code)
		check_same(km, row.keys, "tasti dopo %s=%s" % [row.action, row.code])
	for row in g.sanitize:
		check_same(KeyMap.sanitize_keys(row.raw), row.out, "tasti ripuliti da %s" % JSON.stringify(row.raw))
