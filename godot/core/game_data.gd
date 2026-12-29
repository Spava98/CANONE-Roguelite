class_name GameData
## Dati di gioco esportati da src/data con `npm run export-data` (godot/data/json/*.json).
## Le chiavi restano quelle della versione TS (camelCase): `GameData.ENEMIES.sordina.knockResist`.
## Le funzioni dei moduli dati (arrangiamenti, Contrappunto…) sono portate a mano qui sotto.

static var _cache := {}


static func _module(name: String) -> Dictionary:
	if not _cache.has(name):
		var text := FileAccess.get_file_as_string("res://data/json/%s.json" % name)
		assert(not text.is_empty(), "dati mancanti: %s (esegui npm run export-data)" % name)
		_cache[name] = JSON.parse_string(text)
	return _cache[name]


static func _bosses() -> Dictionary:
	var out: Dictionary = _module("bosses").BOSSES.duplicate()
	for id in _module("bosses_gd").BOSSES:
		out[id] = _module("bosses_gd").BOSSES[id]
	return out


## Testi dei boss rifatti: si aggiungono alle tabelle esportate da TS.
static func _lang(code: String) -> Dictionary:
	var out: Dictionary = _module("i18n_" + code).duplicate()
	out.merge(_module("bosses_gd").I18N.get(code, {}), true)
	out.merge(_module("hub_gd").I18N.get(code, {}), true)
	out.merge(_module("passages").I18N.get(code, {}), true)
	out.merge(_module("secrets_gd").I18N.get(code, {}), true)
	return out


## Il Sagrato: personaggi di hub.json (da TS) con le posizioni della sala rifatta in Godot (hub_gd.json).
static func _hub() -> Dictionary:
	var gd: Dictionary = _module("hub_gd")
	var out: Dictionary = _module("hub").duplicate(true)
	for n in out.HUB_NPCS:
		n.x = gd.HUB_POS[n.id][0]
		n.y = gd.HUB_POS[n.id][1]
	out.HUB_PORTAL = gd.HUB_PORTAL
	out.HUB_SPAWN = gd.HUB_SPAWN
	return out


static func _by_id(list: Array) -> Dictionary:
	var out := {}
	for item in list:
		out[item.id] = item
	return out


# --- Combattimento ---
static var ENEMIES: Dictionary = _module("enemies").ENEMIES
## Zone dei colpi dei nemici rifatti (enemies_gd.json, non da TS): id → [mezza larghezza, altezza]. Vedi sim/hurt_box.gd.
static var HURT: Dictionary = _module("enemies_gd").HURT
## Vita in più dei nemici con la zona dei colpi, bioma per bioma: compensa il fatto che si colpiscono più facilmente.
static var HURT_HP: Array = _module("enemies_gd").HP_BY_BIOME
static var ENEMY_LIST: Array = _module("enemies").ENEMY_LIST
## I boss rifatti in Godot (docs/plan/boss-redesign.md) stanno in bosses_gd.json, che non viene da TS:
## sostituiscono per intero la voce esportata con lo stesso id.
static var BOSSES: Dictionary = _bosses()
static var BOSS_VERBS: Array = _module("bosses").BOSS_VERBS
static var STATUSES: Dictionary = _module("statuses").STATUSES
static var STATUS_IDS: Array = _module("statuses").STATUS_IDS
static var REACTIONS: Array = _module("reactions").REACTIONS
static var DIFFICULTY: Dictionary = _module("difficulty").DIFFICULTY
static var ELITES: Array = _module("elites").ELITES
static var ELITE_BY_ID: Dictionary = _by_id(ELITES)
static var ELITE_BASE_HP: float = _module("elites").ELITE_BASE_HP
static var ELITE_NOTES_MULT: float = _module("elites").ELITE_NOTES_MULT

# --- Armi ---
static var WEAPONS: Dictionary = _module("weapons").WEAPONS
static var WEAPON_IDS: Array = _module("weapons").WEAPON_IDS
static var ARRANGEMENTS: Array = _module("arrangements").ARRANGEMENTS
static var ARRANGEMENT_BY_ID: Dictionary = _by_id(ARRANGEMENTS)

# --- Build ---
static var RELICS: Array = _module("relics").RELICS
## Gli oggetti delle stanze nascoste (docs/plan/segreti.md §6): fuori da ogni sorteggio finché non li trovi.
static var SECRET_RELICS: Array = _module("secrets_gd").SECRET_RELICS
static var ALL_RELICS: Array = _module("relics").ALL_RELICS + SECRET_RELICS
static var RELIC_BY_ID: Dictionary = _by_id(ALL_RELICS)
static var DISSONANCES: Array = _module("relics").DISSONANCES
static var FUSIONS: Array = _module("relics").FUSIONS
static var UNIQUE_RELICS: Array = _module("relics").UNIQUE_RELICS
static var RELIC_RARITY_COLOR: Dictionary = _module("relics").RELIC_RARITY_COLOR
## Timbri: famiglie di oggetti (docs/plan/doni-in-oggetti.md). 3 oggetti dello stesso Timbro danno la sua Forma.
static var TIMBRO_IDS: Array = _module("relics").TIMBRO_IDS
static var TIMBRO_COLOR: Dictionary = _module("relics").TIMBRO_COLOR
static var TIMBRO_FORMS: Dictionary = _module("relics").TIMBRO_FORMS
static var FORM_SIZE: int = int(_module("relics").FORM_SIZE)
## Quante Forme si possono avere in una run.
static var FORM_MAX: int = int(_module("relics").FORM_MAX)
static var PARTITURE: Array = _module("partiture").PARTITURE
static var PARTITURA_BY_ID: Dictionary = _by_id(PARTITURE)

# --- Run ---
static var BIOMES: Array = _module("biomes").BIOMES
static var DEPTH_PER_BIOME: int = int(_module("biomes").DEPTH_PER_BIOME)
static var ROOMS: Dictionary = _module("rooms").ROOMS.merged(_module("rooms_gd").NEW_ROOMS, true)
## Aggiunte di Godot ai template (rooms_gd.json, docs/plan/navata-art.md §11): oggetti di scena con collisione.
static var ROOMS_GD: Dictionary = _module("rooms_gd").ROOMS
static var COMBAT_ROOMS: Array = _module("rooms").COMBAT_ROOMS
static var ECONOMY: Dictionary = _module("economy").ECONOMY
static var EVENTS: Array = _module("events").EVENTS
## Frammenti di storia delle stanze segrete: stessa forma degli eventi, più il bioma.
static var FRAGMENTS: Array = _module("fragments").FRAGMENTS
static var EVENT_BY_ID: Dictionary = _by_id(EVENTS)
static var MUTATORS: Array = _module("mutators").MUTATORS
static var MUTATOR_BY_ID: Dictionary = _by_id(MUTATORS)
## I due segreti stanno in fondo: i codici già condivisi restano validi, le sfide non li sorteggiano (segreti.md §4, §8).
static var CHARACTERS: Array = _module("characters").CHARACTERS + _module("secrets_gd").SECRET_CHARACTERS
static var CHARACTER_BY_ID: Dictionary = _by_id(CHARACTERS)

# --- Meta ---
static var UNLOCKS: Array = _module("unlocks").UNLOCKS
static var UNLOCK_BY_ID: Dictionary = _by_id(UNLOCKS)
static var HUB: Dictionary = _hub()
static var HUB_GD: Dictionary = _module("hub_gd")
static var LORE: Array = _module("lore").LORE
static var CONVERSATIONS: Array = _conversations()
static var CONTRAPPUNTO: Dictionary = _module("contrappunto")


## Le battute sui boss rifatti (bosses_gd.json) e quelle del Sagrato desolato (hub_gd.json) si aggiungono a quelle di TS;
## con lo stesso id ne prendono il posto.
static func _conversations() -> Array:
	var ours: Array = _module("bosses_gd").CONVERSATIONS + _module("hub_gd").CONVERSATIONS + _module("secrets_gd").CONVERSATIONS
	var ids := ours.map(func(c): return c.id)
	return _module("dialogue").CONVERSATIONS.filter(func(c): return not ids.has(c.id)) + ours


## Timbri di una reliquia: nessuno, uno, o due per i Duetti.
static func relic_timbri(id: String) -> Array:
	var r: Dictionary = RELIC_BY_ID.get(id, {})
	if r.has("timbri"):
		return r.timbri
	return [r.timbro] if r.get("timbro") else []


## Reliquie del pool di un Timbro.
static func relics_of_timbro(timbro: String) -> Array:
	return RELICS.filter(func(r): return relic_timbri(r.id).has(timbro))


## Arma della run con l'Arrangiamento applicato (porting di `arrangedWeapon` e delle funzioni `make`).
static func arranged_weapon(weapon: String, arrangement: Variant = null) -> Dictionary:
	var base: Dictionary = WEAPONS[weapon]
	if arrangement == null or not ARRANGEMENT_BY_ID.has(arrangement):
		return base
	var a: Dictionary = ARRANGEMENT_BY_ID[arrangement]
	if a.weapon != weapon:
		return base
	var d := base.duplicate(true)
	match arrangement:
		"diapason_martello":
			for s in d.combo:
				s.windup += 3
				s.recovery += 5
				s.damage = MathX.jround(s.damage * 1.55)
				s.range += 6
				s.arc *= 1.15
				s.knockback *= 1.3
				s.hitstop += 1
				s.shake *= 1.3
		"diapason_doppio":
			var quick := {"windup": 2.0, "active": 3.0, "recovery": 8.0, "range": 26.0, "arc": deg_to_rad(110.0), "damage": 9.0, "lunge": 110.0, "knockback": 100.0, "hitstop": 2.0, "shake": 0.12}
			var last := {"windup": 4.0, "active": 4.0, "recovery": 18.0, "range": 30.0, "arc": deg_to_rad(140.0), "damage": 20.0, "lunge": 160.0, "knockback": 220.0, "hitstop": 4.0, "shake": 0.3}
			d.combo = [quick, quick.duplicate(), quick.duplicate(), last]
			d.parryWindow = 5.0
		"arco_balestra":
			# Lira: leggera e svelta, note deboli.
			d.merge({"fireTicks": 18.0, "damage": 6.0, "strongDamage": 12.0, "strongPierce": 1.0, "detonatePerNote": 3.0, "playMoveMult": 0.95}, true)
		"arco_arpa":
			# Arpa da concerto: lenta, arpeggi di tre note e la terza si apre a ventaglio (flag arrowSplit).
			d.merge({"fireTicks": 36.0, "damage": 18.0, "strongDamage": 24.0, "arpeggio": 3.0, "playMoveMult": 0.6}, true)
		"campane_carillon":
			d.merge({"maxBells": 5.0, "bellDamage": 3.4, "landDamage": 5.0, "bellRadius": 24.0, "selfDamage": 4.0, "placeCooldown": 10.0, "placeTotal": 12.0}, true)
		"campane_campanone":
			d.merge({"maxBells": 1.0, "idleStrikes": 1.0, "bellDamage": 26.0, "landDamage": 30.0, "selfDamage": 8.0, "bellRadius": 46.0, "strikeTotal": 36.0, "placeCooldown": 32.0, "placeTotal": 24.0, "flyTicks": 16.0}, true)
		"metronomo_pendolo":
			d.merge({"range": 90.0, "tickDamage": 3.0, "pulseDamage": 9.5}, true)
		"metronomo_sirena":
			d.merge({"range": 80.0, "tickDamage": 3.0, "pulseDamage": 9.5, "pulseGrowth": 0.8, "maxStreak": 6.0}, true)
	return d


## Testo tradotto (tabelle it/en esportate da src/data/i18n).
static var _strings := {"it": _lang("it"), "en": _lang("en")}
static var lang := "it"


static func t(key: String, params: Dictionary = {}) -> String:
	var s: String = _strings[lang].get(key, _strings.it.get(key, key))
	for k in params:
		s = s.replace("{%s}" % k, str(params[k]))
	return s
