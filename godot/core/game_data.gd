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
	return out


static func _by_id(list: Array) -> Dictionary:
	var out := {}
	for item in list:
		out[item.id] = item
	return out


# --- Combattimento ---
static var ENEMIES: Dictionary = _module("enemies").ENEMIES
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
static var ALL_RELICS: Array = _module("relics").ALL_RELICS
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
static var PARTITURE: Array = _module("partiture").PARTITURE
static var PARTITURA_BY_ID: Dictionary = _by_id(PARTITURE)

# --- Run ---
static var BIOMES: Array = _module("biomes").BIOMES
static var DEPTH_PER_BIOME: int = int(_module("biomes").DEPTH_PER_BIOME)
static var ROOMS: Dictionary = _module("rooms").ROOMS
## Aggiunte di Godot ai template (rooms_gd.json, docs/plan/navata-art.md §11): oggetti di scena con collisione.
static var ROOMS_GD: Dictionary = _module("rooms_gd").ROOMS
static var COMBAT_ROOMS: Array = _module("rooms").COMBAT_ROOMS
static var ECONOMY: Dictionary = _module("economy").ECONOMY
static var EVENTS: Array = _module("events").EVENTS
static var EVENT_BY_ID: Dictionary = _by_id(EVENTS)
static var MUTATORS: Array = _module("mutators").MUTATORS
static var MUTATOR_BY_ID: Dictionary = _by_id(MUTATORS)
static var CHARACTERS: Array = _module("characters").CHARACTERS
static var CHARACTER_BY_ID: Dictionary = _by_id(CHARACTERS)

# --- Meta ---
static var UNLOCKS: Array = _module("unlocks").UNLOCKS
static var UNLOCK_BY_ID: Dictionary = _by_id(UNLOCKS)
static var HUB: Dictionary = _module("hub")
static var LORE: Array = _module("lore").LORE
static var CONVERSATIONS: Array = _module("dialogue").CONVERSATIONS
static var CONTRAPPUNTO: Dictionary = _module("contrappunto")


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
			d.merge({"chargeTicks": 6.0, "minDamage": 13.0, "maxDamage": 16.0, "minSpeed": 360.0, "maxSpeed": 380.0, "fullPierce": 0.0, "recovery": 9.0}, true)
		"arco_arpa":
			d.merge({"chargeTicks": 36.0, "maxDamage": 40.0}, true)
		"campane_carillon":
			d.merge({"maxBells": 5.0, "bellDamage": 3.5, "bellRadius": 20.0, "selfDamage": 4.0}, true)
		"campane_campanone":
			d.merge({"maxBells": 1.0, "bellDamage": 16.0, "bellRadius": 40.0, "strikeTotal": 40.0, "placeCooldown": 40.0}, true)
		"metronomo_pendolo":
			d.merge({"range": 85.0, "tickDamage": 3.0, "pulseDamage": 9.0}, true)
		"metronomo_sirena":
			d.merge({"range": 65.0, "tickDamage": 3.0, "pulseDamage": 9.0, "pulseGrowth": 0.8, "maxStreak": 6.0}, true)
	return d


## Testo tradotto (tabelle it/en esportate da src/data/i18n).
static var _strings := {"it": _lang("it"), "en": _lang("en")}
static var lang := "it"


static func t(key: String, params: Dictionary = {}) -> String:
	var s: String = _strings[lang].get(key, _strings.it.get(key, key))
	for k in params:
		s = s.replace("{%s}" % k, str(params[k]))
	return s
