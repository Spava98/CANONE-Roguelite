class_name Challenges
## Porting di src/meta/challenges.ts: sfide uguali per tutti, la giornaliera (seed dalla data UTC) e la
## settimanale (settimana ISO, con un mutatore). Dipendono solo dal calendario, quindi browser e Godot
## giocano esattamente la stessa run. Le date sono secondi Unix (UTC).
## Challenge = {kind: "daily"|"weekly", id: "D20261117"|"W2026W47", cfg: RunConfig}.


## Pool delle sfide: tutto il contenuto, nessun potere permanente né Note iniziali.
static func pool() -> Array:
	return GameData.UNLOCKS.filter(func(u): return u.kind in ["relics", "partiture"]).map(func(u): return u.id)


static func daily_id(t: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(t)
	return "D%04d%02d%02d" % [d.year, d.month, d.day]


## Settimana ISO 8601 (lunedì primo giorno; la settimana 1 contiene il primo giovedì dell'anno).
static func week_id(t: int) -> String:
	var days := floori(t / 86400.0)
	var dow: int = Time.get_datetime_dict_from_unix_time(days * 86400).weekday
	var day := 7 if dow == 0 else dow
	var thursday := days + 4 - day
	var year: int = Time.get_datetime_dict_from_unix_time(thursday * 86400).year
	var jan1 := floori(Time.get_unix_time_from_datetime_dict({"year": year, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0}) / 86400.0)
	var week := ceili((thursday - jan1 + 1) / 7.0)
	return "W%dW%02d" % [year, week]


static func _make_config(id: String, kind: String) -> Dictionary:
	var rng := Rng.new(Rng.hash_string("canone:%s:%s" % [kind, id]))
	var character: String = rng.pick(GameData.CHARACTERS.filter(func(c): return not c.get("secret", false))).id
	var weapon: String = rng.pick(GameData.WEAPON_IDS)
	var arrangement: String = rng.pick(GameData.ARRANGEMENTS.filter(func(a): return a.weapon == weapon)).id
	var heat := Rules.random_heat(rng, 4 if kind == "daily" else 2)
	var cfg := {"seed": id, "character": character, "weapon": weapon, "arrangement": arrangement, "heat": heat, "pool": pool()}
	if kind == "weekly":
		cfg.mutator = rng.pick(GameData.MUTATORS).id
	return cfg


static func daily(t: int) -> Dictionary:
	var id := daily_id(t)
	return {"kind": "daily", "id": id, "cfg": _make_config(id, "daily")}


static func weekly(t: int) -> Dictionary:
	var id := week_id(t)
	return {"kind": "weekly", "id": id, "cfg": _make_config(id, "weekly")}


## Punteggio di una sfida: quanto lontano, quanti boss, e quanto in fretta se vinta.
static func score(r: Dictionary) -> int:
	var s: int = int(r.roomsCleared) * 25 + r.minibosses.size() * 150 + r.bosses.size() * 400 + int(r.biomeIndex) * 100
	if r.outcome == "victory":
		s += 2000 + maxi(0, 3000 - floori(int(r.ticks) / 60.0))
	s += int(r.get("loops", 0)) * 1500
	return s


static func _result_check(body: String) -> String:
	return MathX.base36(Rng.hash_string("canone:risultato:" + body) % 1296).lpad(2, "0")


## Codice-risultato da condividere: sfida, punteggio, esito e impronta.
static func result_code(id: String, sc: int, outcome: String) -> String:
	var body := "%s-%d-%s" % [id, sc, "V" if outcome == "victory" else "X"]
	return "%s-%s" % [body, _result_check(body)]


static func check_result_code(code: String) -> bool:
	var m := RegEx.create_from_string("^((?:D\\d{8}|W\\d{4}W\\d{2})-\\d+-[VX])-([0-9A-Z]{2})$").search(code.strip_edges().to_upper())
	return m != null and _result_check(m.get_string(1)) == m.get_string(2)
