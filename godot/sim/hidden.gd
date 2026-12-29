class_name Hidden
## Le quattro stanze nascoste, una per bioma, oltre alla crepa (docs/plan/segreti.md §5), e gli effetti degli oggetti che ci
## stanno dentro (§6). A stanza pulita un segno sul muro nord propone una prova; superata, al suo posto si apre un varco.
## Finché una stanza manca al profilo c'è sempre; dopo, metà delle crepe di quel bioma si apre con la stessa prova.
## Dopo un errore la prova ricomincia due battiti più tardi, e non costa niente.
## World.hidden = {id, x, y, sec (nodo), open, start (tick del primo battito, -1 = da fissare), err (tick dell'ultimo errore),
## + giro: {canes, order, at, last}, ascolta: {still}, ora: {bell}}.

const BY_BIOME := {"navata": "muro", "canneto": "giro", "biblioteca": "ascolta", "campanile": "ora"}
const GIFTS := {"muro": "trentatreesimo_nome", "giro": "canna_maestra", "ascolta": "foglio_bianco", "ora": "tredicesimo_rintocco"}
## Tick di tolleranza attorno al battito giusto.
const SLACK := 10
## Quanto vicino colpire (o fermarsi), e quanto dista il segno dalla porta nord.
const REACH := 40.0
const BESIDE := 62.0
## Muro: quattro note, si risponde due battiti dopo l'ultima; il giro dura otto battiti.
const NOTES := 4
const ANSWER := 5
const WALL_CYCLE := 8
## Ora: dodici rintocchi, si risponde al tredicesimo battito; il giro dura sedici battiti.
const TOLLS := 12
const HOUR_CYCLE := 16
## Ascolta: battiti di quiete.
const QUIET := 8
## Canne: quattro battiti di carica lenta, l'ultimo è a vuoto.
const CANE_CYCLE := 4
## Il nome in più arriva dopo quattro battiti fermi.
const NAME_BEATS := 4
## Canna maestra: dove può stare rispetto al centro della stanza.
const MASTER_AT := [[-80, -34], [80, -34], [-80, 40], [80, 40], [0, -56], [0, 56]]


# ─── Mappa ──────────────────────────────────────────────────────────────

## Quello che la mappa di `biome` deve sapere; vuoto = la mappa di sempre. `ids`: {missing, found}. `plain` (solo misure) = nessuna prova.
static func for_map(biome: String, ids: Dictionary) -> Dictionary:
	var id: String = BY_BIOME.get(biome, "")
	if id != "" and ids.get("missing", []).has(id):
		return {"id": id, "found": false}
	if id != "" and ids.get("found", []).has(id) and not ids.get("plain", false):
		return {"id": id, "found": true}
	return {}


## Tutti i segreti che danno un oggetto: le quattro stanze e i due boss (sim/trophies.gd).
static func gifts() -> Dictionary:
	return GIFTS.merged(Trophies.GIFTS)


## I segreti divisi fra quelli che il profilo deve ancora trovare e gli altri.
static func split(found: Array) -> Dictionary:
	var ids := gifts().keys()
	return {"missing": ids.filter(func(id): return not found.has(id)), "found": ids.filter(func(id): return found.has(id))}


static func fits(id: String, template: String) -> bool:
	var t: Dictionary = GameData.ROOMS[template]
	match id:
		"giro":
			return t.get("organs", []).size() >= 2
		"ora":
			return not t.get("chimes", []).is_empty()
	return true


## Da metà bioma in poi il prossimo combattimento la ospita comunque: se serve cambia grandezza e modello.
static func due(m: Dictionary, c: int) -> bool:
	return m.has("hidden") and not m.hidden.found and c >= ceili(int(m.n) / 2.0) and not m.nodes.any(func(q): return q.has("gift"))


## Dopo che `r` è nata alla scelta `c`: le si dà la stanza nascosta, o la sua crepa diventa una prova.
static func place(m: Dictionary, r: Dictionary, c: int) -> void:
	if not m.has("hidden") or r.kind != "combat" or c < 2 or r.size != [1, 1]:
		return
	var id: String = m.hidden.id
	var rng := MapGen._rng(m, "hidden:%d" % r.id)
	if m.hidden.found:
		if r.secretId >= 0 and fits(id, r.template) and rng.chance(0.5):
			m.nodes[r.secretId].hidden = id
			r.hiddenId = r.secretId
			r.secretId = -1
		return
	if m.nodes.any(func(q): return q.has("gift")):
		return
	if not fits(id, r.template):
		if not due(m, c):
			return
		r.template = rng.pick(MapGen.biome_of(m).rooms.filter(func(t): return fits(id, t)))
	var sec := MapGen._node(m.nodes.size(), int(r.layer), "secret", "relic", "segreta")
	sec.seed = rng.next_u32()
	sec.offgrid = true
	sec.hidden = id
	sec.gift = GIFTS[id]
	sec.cell = r.cell.duplicate()
	sec.doors = [{"side": "s", "cell": r.cell.duplicate(), "to": r.id, "dead": false}]
	m.nodes.append(sec)
	r.hiddenId = sec.id


# ─── Stanza ─────────────────────────────────────────────────────────────

static func setup(w: World, n: Dictionary, open := false) -> void:
	var sec: Dictionary = w.map.nodes[int(n.hiddenId)]
	var rng := Rng.new((int(sec.seed) ^ 0x2f6e2b1) & 0xffffffff)
	var h := {"id": sec.hidden, "x": w.cx + (BESIDE if rng.chance(0.5) else -BESIDE), "y": w.ay0, "sec": int(sec.id), "open": open, "start": -1, "err": -99}
	match h.id:
		"giro":
			h.canes = range(w.organs.size()).filter(func(i): return not w.organs[i].has("master"))
			h.order = h.canes.duplicate()
			for i in range(h.order.size() - 1, 0, -1):
				var j := rng.int_below(i + 1)
				var t = h.order[i]
				h.order[i] = h.order[j]
				h.order[j] = t
			h.at = 0
			h.last = -1
		"ascolta":
			h.still = 0
		"ora":
			h.bell = 0
			for i in w.chimes.size():
				if absf(w.chimes[i].x - h.x) + w.chimes[i].y < absf(w.chimes[h.bell].x - h.x) + w.chimes[h.bell].y:
					h.bell = i
	w.hidden = h


## Quante tacche ha la canna `i` (da 1), 0 se non è del giro.
static func notches(h: Dictionary, i: int) -> int:
	return h.order.find(i) + 1 if h.has("order") else 0


## Carica della canna, 0..1; 0 nel battito a vuoto. La vista la disegna, la prova accetta lo scatto solo mentre sale.
static func cane_charge(w: World, h: Dictionary) -> float:
	if h.start < 0 or w.tick < h.start:
		return 0.0
	var k: int = (w.tick - h.start) % (CANE_CYCLE * T.beat_ticks)
	var up := (CANE_CYCLE - 1) * T.beat_ticks
	return float(k) / up if k < up else 0.0


## Battiti passati dall'inizio del giro (con la frazione), -1 se non è ancora cominciato.
static func beat(w: World, h: Dictionary) -> float:
	return float(w.tick - h.start) / T.beat_ticks if h.start >= 0 and w.tick >= h.start else -1.0


## Una Voce ha colpito in (x, y) in questo tick.
static func voice_blow(w: World, kind: String, x: float, y: float) -> void:
	if w.hidden != null and not w.hidden.open and Amanuense.BLOWS.has(kind) and _at_target(w, x, y):
		w.hidden.voice = w.tick


static func _target(w: World) -> Vector2:
	var h: Dictionary = w.hidden
	return Vector2(w.chimes[h.bell].x, w.chimes[h.bell].y) if h.id == "ora" else Vector2(h.x, h.y)


static func _at_target(w: World, x: float, y: float) -> bool:
	return _target(w).distance_to(Vector2(x, y)) < REACH


static func update(w: World) -> void:
	_items(w)
	var h = w.hidden
	if h == null or h.open or not w.cleared or w.phase != "room":
		return
	if h.start < 0:
		_restart(w)
	var p := w.player
	var blow: bool = p.started != null and Amanuense.BLOWS.has(p.started.kind)
	if h.id == "ascolta":
		_listen(w, h, blow)
		return
	var k: int = w.tick - h.start
	if k < 0:
		return
	var b := T.beat_ticks
	match h.id:
		"muro":
			if k % b == 0 and k / b < NOTES:
				_note(w, h, k / b, h.x, h.y - 10)
			_answer(w, h, k, blow, (NOTES - 1) * b, ANSWER * b, WALL_CYCLE * b)
		"ora":
			if k % b == 0 and k / b < TOLLS:
				_note(w, h, k / b, w.chimes[h.bell].x, w.chimes[h.bell].y)
			_answer(w, h, k, blow, (TOLLS - 1) * b, TOLLS * b, HOUR_CYCLE * b)
		"giro":
			_tune(w, h)


## Durante le note si può colpire quanto si vuole (e la Voce ripete); dall'ultima in poi conta solo il battito giusto.
static func _answer(w: World, h: Dictionary, k: int, blow: bool, last: int, right: int, cycle: int) -> void:
	var on := absi(k - right) <= SLACK
	if on and int(h.get("voice", -1)) == w.tick:
		_open(w, h)
	elif blow and k > last + SLACK and _at_target(w, w.player.x, w.player.y):
		if on:
			_open(w, h)
		elif k < right + SLACK + T.beat_ticks:
			_wrong(w, h)
	elif k + 1 >= cycle:
		h.start += cycle


static func _tune(w: World, h: Dictionary) -> void:
	var p := w.player
	if p.state != "dash" or cane_charge(w, h) <= 0:
		return
	for i in h.canes:
		var o: Dictionary = w.organs[i]
		if i == h.last or MathX.hypot(p.x - o.x, p.y - o.y) >= EnvSys.ORGAN.tuneRadius + SimConst.PLAYER_R:
			continue
		# Il giro si chiude tornando alla prima.
		if i != h.order[h.at % h.order.size()]:
			_wrong(w, h)
			return
		h.last = i
		h.at += 1
		_note(w, h, h.at - 1, o.x, o.y)
		if h.at > h.order.size():
			_open(w, h)
		return


static func _listen(w: World, h: Dictionary, blow: bool) -> void:
	var p := w.player
	if blow or p.state != "free" or p.move_idle <= 0 or not _at_target(w, p.x, p.y):
		h.still = 0
		return
	h.still += 1
	if h.still % T.beat_ticks == 0:
		_note(w, h, h.still / T.beat_ticks - 1, h.x, h.y - 10)
	if h.still >= QUIET * T.beat_ticks:
		_open(w, h)


static func _note(w: World, h: Dictionary, n: int, x: float, y: float) -> void:
	var d := MathX.hypot(w.player.x - x, w.player.y - y)
	w.emit({"type": "hiddenNote", "id": h.id, "n": n, "x": x, "y": y, "vol": clampf(1.1 - d / 260.0, 0.15, 1.0) * 0.6})


## Il giro ricomincia fra due battiti.
static func _restart(w: World) -> void:
	w.hidden.start = (ceili(float(w.tick) / T.beat_ticks) + 2) * T.beat_ticks


static func _wrong(w: World, h: Dictionary) -> void:
	h.err = w.tick
	_restart(w)
	if h.has("at"):
		h.at = 0
		h.last = -1
	var at := _target(w)
	w.emit({"type": "hiddenWrong", "id": h.id, "x": at.x, "y": at.y})


static func _open(w: World, h: Dictionary) -> void:
	h.open = true
	w.offer_log.append("hidden:%s" % h.id)
	w.emit({"type": "secretOpen", "x": h.x, "y": h.y + 4})
	if w.hidden_ids.get("missing", []).has(h.id):
		w.hidden_ids.missing.erase(h.id)
		w.hidden_ids.found.append(h.id)
		w.map.hidden.found = true
		w.emit({"type": "hiddenFound", "id": h.id})


## Il varco: ci si passa come da una crepa aperta.
static func at_gap(w: World) -> bool:
	var h = w.hidden
	return h != null and h.open and w.player.y < h.y + SimConst.PLAYER_R + 4 and absf(w.player.x - h.x) < 9


## Gli oggetti segreti già trovati: stanno fra le uniche.
static func pool(w: World) -> Array:
	var ids: Array = w.hidden_ids.get("found", []).map(func(id): return gifts()[id])
	return GameData.SECRET_RELICS.filter(func(r): return ids.has(r.id))


# ─── Oggetti ────────────────────────────────────────────────────────────

## Il trentatreesimo nome: fermo quattro battiti, una Voce in più finché non ti colpiscono.
static func _items(w: World) -> void:
	if w.name_voice:
		if not w.flags.has("nameVoice"):
			w.name_voice = false
			w.apply_voices()
	elif w.flags.has("nameVoice") and w.player.move_idle >= NAME_BEATS * T.beat_ticks and w.voices.size() < SimConst.MAX_VOICES:
		w.name_voice = true
		w.apply_voices()
		w.emit({"type": "nameVoice", "x": w.player.x, "y": w.player.y, "on": true})


static func hurt(w: World) -> void:
	if w.name_voice:
		w.name_voice = false
		w.player.move_idle = 0
		w.apply_voices()
		w.emit({"type": "nameVoice", "x": w.player.x, "y": w.player.y, "on": false})


## Canna maestra: una canna in più in ogni combattimento, che non spara mai a te. Il posto resta scritto nella stanza.
static func add_master(w: World, n: Dictionary) -> void:
	if n.kind != "combat" or w.mode != "run":
		return
	if not n.has("master"):
		if not w.flags.has("masterCane") or n.get("state") != null:
			return
		n.master = _master_spot(w, int(n.seed))
	var x := float(n.master[0])
	var y := float(n.master[1])
	w.organs.append({"x": x, "y": y, "pattern": "mira", "every": 4, "offset": 0, "nextFire": 0, "salvo": 0, "tuned": false, "master": true})
	w.obstacles.append({"x": x, "y": y, "r": Layout.ORGAN_RADIUS, "organ": w.organs.size() - 1})
	EnvSys.prime_organs(w)


static func _master_spot(w: World, from: int) -> Array:
	for i in MASTER_AT.size():
		var at: Array = MASTER_AT[(from + i) % MASTER_AT.size()]
		var x: float = w.cx + at[0]
		var y: float = w.cy + at[1]
		if MathX.hypot(x - w.reward_pos.x, y - w.reward_pos.y) > 34 and not w._in_pool(x, y) and not w.obstacles.any(func(o): return MathX.hypot(x - o.x, y - o.y) < o.r + 24):
			return [x, y]
	var free := w._free_spot(w.cx + 60, w.cy, 24.0)
	return [free.x, free.y]
