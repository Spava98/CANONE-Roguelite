class_name Meeting
## Stanze d'incontro (docs/plan/sagrato-desolato.md §3): chi manca ancora nel Sagrato aspetta nel suo bioma.
## Navata, il Liutaio: basta parlargli (il prezzo è la chiave della porta). Biblioteca, l'Archivista: fra cinque libri uno
## conserva una canzone. Campanile, la Campanara: tre rintocchi da attraversare di fila senza farsi colpire.
## Le porte restano aperte e ogni prova si ripete. World.meeting:
## {who, x, y, said (tick della battuta, -1 mai), done, right (libro giusto), closed (libri sbagliati, già chiusi),
##  passed (rintocchi attraversati di fila), next (tick del prossimo), left (quanti ne mancano da mandare), rang (tick dell'ultimo), near (libro vicino, -1)}.

## Chi si incontra in ogni bioma, la sua stanza e dove sta.
const WHO := {"navata": "liutaio", "biblioteca": "archivista", "campanile": "campanara"}
const ROOM := {"liutaio": "bottega_chiusa", "archivista": "libro_mancante", "campanara": "tre_rintocchi"}
const AT := {"liutaio": [226.0, 122.0], "archivista": [240.0, 168.0], "campanara": [206.0, 122.0]}
const NPC_R := 6.0
const NPC_REACH := 26.0
## Quanto resta una battuta (tick).
const SPEECH := 270
## Il banco del Liutaio, alla sua destra: due cerchi.
const BENCH := [[250.0, 124.0], [264.0, 124.0]]
const BENCH_R := 7.0

const BOOKS := [[104.0, 104.0], [172.0, 88.0], [240.0, 82.0], [308.0, 88.0], [376.0, 104.0]]
const BOOK_R := 7.0
const BOOK_REACH := 24.0
## A questa distanza dal libro giusto si sentono due note, ripetute ogni NOTE_EVERY battiti.
const HEAR := 40.0
const NOTE_EVERY := 4
const GRUBS := 2

const BELL := [250.0, 126.0]
const BELL_R := 9.0
const RINGS := 3
## Chi chiede aiuto parla quando la scritta d'ingresso se n'è andata.
const HELLO := 100
## Attesa prima della prima serie (il tempo di leggere), e della serie nuova dopo un colpo (due battute da due battiti).
const FIRST := 210
const AGAIN := 120
## Fin dove arrivano gli anelli: oltre la diagonale della stanza, così nessun angolo è fuori portata.
const RING_MAX := 520.0


static func who_in(biome_id: String, meet: Array) -> String:
	var who: String = WHO.get(biome_id, "")
	return who if meet.has(who) else ""


## Prima visita alla stanza `n`.
static func setup(w: World, n: Dictionary) -> void:
	var who: String = n.who
	w.meeting = {"who": who, "x": AT[who][0], "y": AT[who][1], "said": -1, "done": false, "near": -1,
		"right": Rng.new(Rng.hash_string("libro::%d" % int(n.seed))).int_below(BOOKS.size()), "closed": [],
		"passed": 0, "next": w.tick + FIRST, "left": RINGS, "rang": -999}
	# Chi chiede aiuto lo dice da sé; il Liutaio aspetta che gli si parli.
	if who != "liutaio":
		w.meeting.said = w.tick + HELLO
	_furnish(w)


## Tornando nella stanza o riprendendo la run: i libri chiusi restano chiusi, la serie di rintocchi ricomincia.
static func restore(w: World, st: Dictionary) -> void:
	setup(w, w.node)
	w.meeting.said = -1
	w.meeting.done = bool(st.done)
	w.meeting.closed = st.closed.map(func(i): return int(i))


static func state(w: World) -> Dictionary:
	return {"done": w.meeting.done, "closed": w.meeting.closed.duplicate()}


## Persona e mobili sono ostacoli. `npc` li tiene fuori dai disegni di pilastri e arredi: li disegna MeetingView.
static func _furnish(w: World) -> void:
	var m: Dictionary = w.meeting
	_block(w, m.x, m.y, NPC_R, "who", 0)
	match m.who:
		"liutaio":
			for i in BENCH.size():
				_block(w, BENCH[i][0], BENCH[i][1], BENCH_R, "bench", i)
		"archivista":
			for i in BOOKS.size():
				_block(w, BOOKS[i][0], BOOKS[i][1], BOOK_R, "book", i)
		"campanara":
			_block(w, BELL[0], BELL[1], BELL_R, "bell", 0)


static func _block(w: World, x: float, y: float, r: float, what: String, i: int) -> void:
	w.obstacles.append({"x": x, "y": y, "r": r, "npc": "", "meet": what, "i": i})


## Che cosa si può toccare da qui: "who", l'indice di un libro, o null.
static func near(w: World) -> Variant:
	var m = w.meeting
	if m == null:
		return null
	var p := w.player
	if m.who == "archivista" and not m.done:
		for i in BOOKS.size():
			if not m.closed.has(i) and MathX.hypot(p.x - BOOKS[i][0], p.y - BOOKS[i][1]) < BOOK_REACH:
				return i
	return "who" if MathX.hypot(p.x - m.x, p.y - m.y) < NPC_REACH else null


## Interagisci. Vero se c'era qualcosa da fare.
static func interact(w: World) -> bool:
	var what: Variant = near(w)
	if what == null:
		return false
	var m: Dictionary = w.meeting
	if what is String:
		m.said = w.tick
		w.emit({"type": "meetTalk", "who": m.who, "x": m.x, "y": m.y})
		if m.who == "liutaio" and not m.done:
			_save(w)
		return true
	var b: Array = BOOKS[what]
	if what == m.right:
		w.emit({"type": "bookRight", "x": b[0], "y": b[1]})
		_save(w)
		return true
	m.closed.append(what)
	w.offer_log.append("book:%d" % what)
	w.emit({"type": "bookWrong", "x": b[0], "y": b[1]})
	for k in GRUBS:
		var side := -1.0 if k == 0 else 1.0
		var at := w._free_spot(b[0] + side * 26, b[1] + 26)
		w.spawns.append({"def": GameData.ENEMIES.tarlo, "x": at.x, "y": at.y, "t": 40 + k * 6, "depth": w.depth, "parentId": 0, "elite": null, "hpMul": 1.0})
	return true


## Un passo della stanza, dopo i rintocchi (EnvSys.update_chimes).
static func update(w: World) -> void:
	var m = w.meeting
	if m == null or w.phase != "room":
		return
	if m.who == "archivista" and not m.done:
		var b: Array = BOOKS[m.right]
		var here := MathX.hypot(w.player.x - b[0], w.player.y - b[1]) < HEAR
		if here and (m.near < 0 or (w.tick - m.near) % (NOTE_EVERY * T.beat_ticks) == 0):
			w.emit({"type": "bookNote", "x": b[0], "y": b[1]})
		m.near = -1 if not here else (w.tick if m.near < 0 else m.near)
	elif m.who == "campanara" and not m.done:
		_rings(w, m)


## Distanza fra un rintocco e il successivo: tre battiti, di più se lo scatto si ricarica piano. Chi scatta attraverso un
## anello va incontro a quello dopo: il tempo guadagnato dallo scatto si conta, se no arriverebbe prima della ricarica.
static func ring_gap(w: World) -> int:
	var closer: float = T.dash_speed * T.dash_ticks / EnvSys.TOLL.speed
	var need: float = T.dash_ticks + w.stats.dashCooldown + closer + 8
	return maxi(3, ceili(need / T.beat_ticks)) * T.beat_ticks


static func _rings(w: World, m: Dictionary) -> void:
	var p := w.player
	for r in w.tolls:
		if not r.has("trial") or r.trial:
			continue
		if r.get("hurt", false):
			_miss(w, m)
			return
		# Attraversato: l'anello è passato oltre l'eroe (anche parato).
		if r.r - r.width / 2 > MathX.hypot(p.x - r.x, p.y - r.y) + SimConst.PLAYER_R:
			r.trial = true
			r.hitPlayer = true
			m.passed += 1
			w.emit({"type": "ringPass", "n": m.passed, "x": p.x, "y": p.y})
			if m.passed >= RINGS:
				_save(w)
				return
	if m.left > 0 and w.tick >= m.next:
		m.left -= 1
		m.rang = w.tick
		m.next = w.tick + ring_gap(w)
		EnvSys.add_toll(w, BELL[0], BELL[1], EnvSys.toll_damage(w))
		w.tolls[-1].max = RING_MAX
		w.tolls[-1].trial = false


## Colpito: gli anelli in giro non feriscono più e la serie ricomincia.
static func _miss(w: World, m: Dictionary) -> void:
	for r in w.tolls:
		if r.has("trial"):
			r.trial = true
			r.hitPlayer = true
	m.passed = 0
	m.left = RINGS
	m.next = w.tick + AGAIN
	w.emit({"type": "ringMiss", "x": BELL[0], "y": BELL[1]})


## Salvo: da subito, qualunque cosa succeda poi alla run. Lascia le Note di un combattimento normale.
static func _save(w: World) -> void:
	var m: Dictionary = w.meeting
	m.done = true
	m.said = w.tick
	w.meet.erase(m.who)
	w.offer_log.append("meet:%s" % m.who)
	var E := GameData.ECONOMY
	w._add_pickup("pile", E.rewardNotesBase + E.rewardNotesPerLayer * w.depth)
	w.emit({"type": "rescued", "npc": m.who})
	# Chi esce dal gioco adesso ritrova la stanza com'è.
	w._save_room_state()
	w.checkpoint = w._make_checkpoint(w.node, null)
	w.emit({"type": "met", "who": m.who, "x": m.x, "y": m.y})
