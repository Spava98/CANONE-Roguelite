class_name RunCode
## Porting di src/meta/runcode.ts: codici seed condivisibili, compatibili con quelli della versione browser.
## RunConfig = {seed, character, weapon, arrangement, heat: {id: gradi}, pool: [sblocchi], [mutator]}.
## Formato: `C1-<SEED>-<personaggio><Strumento><Arrangiamento>-<16 gradi>-<pool base36>[-M<mutatore>]-<impronta>`.

const VERSION := "C1"


## Gli sblocchi che contano per riprodurre una run, in ordine fisso (un bit ciascuno).
static func pool_unlocks() -> Array:
	return GameData.UNLOCKS.filter(func(u): return u.kind != "character" and u.kind != "arrangement").map(func(u): return u.id)


static func _weapon_arrangements(w: String) -> Array:
	return GameData.ARRANGEMENTS.filter(func(a): return a.weapon == w).map(func(a): return a.id)


static func _check(body: String) -> String:
	return MathX.base36(Rng.hash_string("canone:" + body) % 1296).lpad(2, "0")


static func _index_of(list: Array, id: String) -> int:
	for i in list.size():
		if list[i] == id:
			return i
	return -1


static func _character_index(id: String) -> int:
	for i in GameData.CHARACTERS.size():
		if GameData.CHARACTERS[i].id == id:
			return i
	return -1


static func encode(c: Dictionary) -> String:
	var ci := maxi(0, _character_index(c.character))
	var wi := maxi(0, _index_of(GameData.WEAPON_IDS, c.weapon))
	var ai := maxi(0, _index_of(_weapon_arrangements(c.weapon), c.arrangement))
	var heat := ""
	for m in GameData.CONTRAPPUNTO.HEAT_MODS:
		heat += str(mini(int(m.ranks), int(c.heat.get(m.id, 0))))
	var bits := 0
	var pool := pool_unlocks()
	for i in pool.size():
		if c.pool.has(pool[i]):
			bits |= 1 << i
	var mi := -1
	if c.get("mutator") != null:
		for i in GameData.MUTATORS.size():
			if GameData.MUTATORS[i].id == c.mutator:
				mi = i
	var body := "%s-%s-%s%d%d-%s-%s" % [VERSION, c.seed, MathX.base36(ci), wi, ai, heat, MathX.base36(bits)]
	if mi >= 0:
		body += "-M" + MathX.base36(mi)
	return "%s-%s" % [body, _check(body)]


## Legge un codice; null se non è un codice valido (formato o impronta).
static func decode(text: String) -> Variant:
	var s := RegEx.create_from_string("\\s+").sub(text.strip_edges().to_upper(), "", true)
	var re := RegEx.create_from_string("^(C1-([A-Z0-9]{1,16})-([0-9A-Z])(\\d)(\\d)-(\\d{16})-([0-9A-Z]{1,4})(?:-M([0-9A-Z]))?)-([0-9A-Z]{2})$")
	var m := re.search(s)
	if m == null or _check(m.get_string(1)) != m.get_string(9):
		return null
	var ci := MathX.parse36(m.get_string(3))
	var wi := int(m.get_string(4))
	if ci >= GameData.CHARACTERS.size() or wi >= GameData.WEAPON_IDS.size():
		return null
	var weapon: String = GameData.WEAPON_IDS[wi]
	var arrs := _weapon_arrangements(weapon)
	var ai := int(m.get_string(5))
	var arrangement: String = arrs[ai] if ai < arrs.size() else "%s_base" % weapon
	var heat := {}
	var digits := m.get_string(6)
	var mods: Array = GameData.CONTRAPPUNTO.HEAT_MODS
	for i in mods.size():
		heat[mods[i].id] = int(digits[i])
	var bits := MathX.parse36(m.get_string(7))
	var pool := []
	var all := pool_unlocks()
	for i in all.size():
		if (bits >> i) & 1:
			pool.append(all[i])
	var cfg := {"seed": m.get_string(2), "character": GameData.CHARACTERS[ci].id, "weapon": weapon, "arrangement": arrangement, "heat": Rules.clamp_heat(heat), "pool": pool}
	if m.get_start(8) >= 0:
		var mi := MathX.parse36(m.get_string(8))
		if mi >= GameData.MUTATORS.size():
			return null
		cfg.mutator = GameData.MUTATORS[mi].id
	return cfg


## Sblocchi che servono per giocare questa configurazione.
static func required_unlocks(c: Dictionary) -> Array:
	var out := []
	var ch = GameData.CHARACTER_BY_ID.get(c.character)
	if ch != null and ch.get("unlock") != null:
		out.append(ch.unlock)
	var arr = GameData.ARRANGEMENT_BY_ID.get(c.arrangement)
	if arr != null and arr.get("unlock") != null:
		out.append(arr.unlock)
	return out + c.pool


## Una run da codice vale per il profilo solo se usa contenuti già tuoi (e il Contrappunto, se è già aperto).
static func is_ranked(c: Dictionary, unlocks: Array, heat_open: bool) -> bool:
	for u in required_unlocks(c):
		if not unlocks.has(u):
			return false
	return heat_open or Rules.heat_level(c.heat) == 0


## Il pool di un profilo: gli sblocchi che cambiano il contenuto della run.
static func pool_of(unlocks: Array) -> Array:
	return pool_unlocks().filter(func(id): return unlocks.has(id))
