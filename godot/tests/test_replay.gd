extends TestCase
## Run con input a copione: lo stato deve coincidere con la versione TS ogni 60 tick (golden/replay.json).
## sin/cos di V8 e del runtime C di Godot possono differire nell'ultimo bit: i numeri si confrontano con una
## tolleranza (TOL unità di gioco: mezzo pixel logico; nelle mischie lunghe lo scarto cresce piano), tutto il resto (stanze, conteggi, id, reliquie, offerte) deve essere identico.

const TOL := 0.5

const D := 0.7071067811865476
const DIRS := [[1.0, 0.0], [D, D], [0.0, 1.0], [-D, D], [-1.0, 0.0], [-D, -D], [0.0, -1.0], [D, -D]]


## Stesso copione di scriptedInput in src/tools/golden.ts.
static func scripted_input(w: World, t: int) -> InputFrame:
	var m: Array = DIRS[(t / 45) % 8]
	var a: Array = DIRS[(t / 20) % 8]
	var up := w.cleared and w.phase == "room"
	var inp := InputFrame.new()
	inp.move_x = 0.0 if up else m[0]
	inp.move_y = -1.0 if up else m[1]
	inp.aim_x = a[0]
	inp.aim_y = a[1]
	inp.attack_pressed = t % 9 == 0
	inp.attack_held = true
	inp.dash_pressed = t % 70 == 0
	inp.interact_pressed = t % 30 == 0
	inp.special_pressed = t % 200 == 0
	inp.partitura_pressed = t % 600 == 0
	inp.aim_dist = 60
	inp.choose = 0 if w.phase == "event" else -1
	return inp


func test_replays_match_ts() -> void:
	# TS ha solo il cerchio del corpo: qui si confronta tutto il resto (la zona dei colpi ha i suoi test, test_colpi).
	HurtBox.enabled = false
	_replays()
	HurtBox.enabled = true


func _replays() -> void:
	var g = golden("replay.json")
	if g == null:
		return
	for row in g:
		var w := World.new(row.seed, {"weapon": row.weapon})
		var hashes := []
		var t := 0
		var gd_tick := -1
		while t < 3600 and not w.over:
			w.step(scripted_input(w, t))
			w.events.clear()
			# Dalla prima ricompensa (doni diventati oggetti, docs/plan/doni-in-oggetti.md) la run è solo Godot.
			if gd_tick < 0 and (w.gd_room or w.offer_log.size() > 0):
				gd_tick = t
			if t % 60 == 59:
				hashes.append(w.state_hash())
			t += 1
		var first_bad := -1
		# Le stanze con oggetti di scena di Godot (rooms_gd.json) TS non le ha: si confronta fino all'ingresso.
		var n := mini(hashes.size(), row.hashes.size()) if gd_tick < 0 else mini(mini(hashes.size(), row.hashes.size()), gd_tick / 60)
		for i in n:
			if not _close(hashes[i], row.hashes[i]):
				first_bad = i
				break
		if first_bad >= 0:
			check(false, "%s/%s diverge al tick %d\n          gd: %s\n          ts: %s" % [row.seed, row.weapon, (first_bad + 1) * 60, hashes[first_bad].left(400), row.hashes[first_bad].left(400)])
			continue
		if gd_tick >= 0:
			continue
		check_eq(hashes.size(), row.hashes.size(), "%s/%s durata" % [row.seed, row.weapon])
		check_eq(Array(w.offer_log), row.offers, "%s/%s offerte" % [row.seed, row.weapon])


## Impronte uguali a meno di TOL sui numeri con la virgola.
static func _close(a: String, b: String) -> bool:
	if a == b:
		return true
	var pa := a.replace(":", "|").split("|")
	var pb := b.replace(":", "|").split("|")
	if pa.size() != pb.size():
		return false
	for i in pa.size():
		if pa[i] == pb[i]:
			continue
		if not (pa[i].contains(".") and pb[i].contains(".") and pa[i].is_valid_float() and pb[i].is_valid_float()):
			return false
		if absf(pa[i].to_float() - pb[i].to_float()) > TOL:
			return false
	return true
