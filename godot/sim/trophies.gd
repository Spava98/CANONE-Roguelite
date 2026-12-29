class_name Trophies
## I due oggetti segreti che si vincono dai boss (docs/plan/segreti.md §6): la Tromba che sa smettere (Ottonaio risparmiato) e
## il Nastro della festa (Fanfara e Scampanio nella stessa run). Come le stanze nascoste valgono solo nelle run valide e
## fuori dal «Da capo»; una volta presi stanno fra le uniche (Hidden.pool).
## Un premio a terra è un oggetto con `secret`: nasce con `t` negativo, e finché è negativo non si vede.

const GIFTS := {"tromba": "tromba_che_smette", "nastro": "nastro_della_festa"}
## Quanto resta fermo a guardarti dopo che l'hai risparmiato.
const LOOK := 60
## La Tromba esce dallo stampo quando la sua nota è finita; cade qui, davanti allo stampo.
const FORGED_AFTER := 40
const FORGED_AT := Vector2(240, 74)
## Il Nastro cade quando la banda ha finito di cadere.
const RIBBON_WAIT := 80
## Tromba che sa smettere: battiti senza colpire, e quanto fa il colpo dopo.
const REST_BEATS := 4
const REST_MULT := 3.0


static func wants(w: World, id: String) -> bool:
	return w.loop == 0 and w.hidden_ids.get("missing", []).has(id)


# ─── Tromba ─────────────────────────────────────────────────────────────

## Finita l'Ultima fusione l'Ottonaio resta piegato: da qui conta ogni colpo.
static func bow(w: World, b: BossState) -> void:
	b.sparing = b.spared < 0 and wants(w, "tromba")


## Un colpo tuo o di una Voce, d'arma o di scatto. Veleni, canne accordate e simili non contano.
static func struck(e: Enemy) -> void:
	if e.boss != null:
		e.boss.sparing = false


## Si rialza: se nessuno l'ha toccato ti guarda, e la canna sul petto si accende.
static func rise(w: World, e: Enemy, b: BossState) -> void:
	if not b.sparing:
		return
	b.sparing = false
	b.spared = w.tick
	b.next = maxi(b.next, LOOK)
	w.emit({"type": "spared", "x": e.x, "y": e.y})


# ─── Boss battuti ───────────────────────────────────────────────────────

static func boss_down(w: World, e: Enemy) -> void:
	if e.boss == null:
		return
	if e.boss.id == "ottonaio" and e.boss.spared >= 0 and wants(w, "tromba"):
		# Resta scritto nella stanza: lo stampo da qui in poi è vuoto.
		w.node.forged = true
		_drop(w, "tromba", FORGED_AT, Ottonaio.HANDS + Ottonaio.last_walk(e.x, e.y + e.def.radius) + Ottonaio.LIGHT + FORGED_AFTER)
	if e.boss.id == "scampanio" and w.bosses_killed.has("fanfara") and wants(w, "nastro"):
		var at := w._free_spot(w.cx - 60, w.cy + 30, 24.0)
		_drop(w, "nastro", Vector2(at.x, at.y), RIBBON_WAIT)


static func _drop(w: World, id: String, at: Vector2, wait: int) -> void:
	w.pickups.append({"kind": "relic", "x": at.x, "y": at.y, "vx": 0.0, "vy": 0.0, "value": 0, "relic": GIFTS[id], "timbro": null, "t": -wait, "dead": false, "secret": id})
	w.offer_log.append("relic:%s" % GIFTS[id])


## Raccolto: è tuo comunque finisca la run.
static func taken(w: World, id: String) -> void:
	if not wants(w, id):
		return
	w.hidden_ids.missing.erase(id)
	w.hidden_ids.found.append(id)
	w.emit({"type": "hiddenFound", "id": id})


## Battuta la Fanfara, finché manca il Nastro in cima al Campanile c'è sempre lo Scampanio.
static func set_feast(w: World) -> void:
	if w.biome.id == "campanile" and w.bosses_killed.has("fanfara") and wants(w, "nastro"):
		w.map.feast = "scampanio"


# ─── Effetti ────────────────────────────────────────────────────────────

static func rested(w: World) -> bool:
	return w.flags.has("restTrumpet") and w.player.rest_ticks >= REST_BEATS * T.beat_ticks


## Ogni tick del giocatore. Il raggio acceso è un colpo che continua.
static func rest(w: World) -> void:
	var p := w.player
	p.rest_ticks = 0 if p.ws.beam else p.rest_ticks + 1
	if p.rest_ticks == REST_BEATS * T.beat_ticks and not w.cleared and w.flags.has("restTrumpet"):
		w.emit({"type": "rested", "x": p.x, "y": p.y})


## Il giocatore colpisce: quanto vale questo colpo. La pausa ricomincia.
static func take_rest(w: World, a: Actor) -> float:
	if a.src >= 0:
		return a.boost
	var mult := REST_MULT if rested(w) else 1.0
	w.player.rest_ticks = 0
	return mult
