class_name Bot
extends RefCounted
## Porting di src/tools/bot.ts: combatte, raccoglie, compra e sceglie le porte. Legge solo lo stato del mondo,
## quindi è deterministico. Serve ai test di confronto con TS, alle simulazioni (tools/sim.gd) e al gioco (`bot`).
## Un'istanza per run: tiene la memoria anti-blocco che in TS sta in una WeakMap.

const REWARD_SCORE := {"relic": 4.0, "notes": 2.0, "partitura": 1.5, "key": 1.5, "heal": 1.0, "none": 0.0}

## Politiche come in TS: prudenza (più alta = scansa prima e da più lontano) e frazione della portata.
const AGGRESSIVE := {"buy": true, "caution": 1.0, "reach": 1.0}
const CAREFUL := {"buy": true, "caution": 1.6, "reach": 0.75}

var pol: Dictionary
var _mem_ready := false
var _last_x := 0.0
var _last_y := 0.0
var _check_at := 0
var _unstick := 0
var _side := 1.0


func _init(policy: Dictionary = AGGRESSIVE) -> void:
	pol = policy


## Quanto vale in media la ricompensa di un combattimento: la porta non dice quale sarà, quindi il bot ragiona sui pesi.
static func expected_reward(w: World, risky: bool) -> float:
	var weights: Array = MapGen.RISK_REWARD_WEIGHTS if risky else MapGen.REWARD_WEIGHTS
	var low := w.player.hp / w.player.max_hp < 0.5
	var sum := 0.0
	var total := 0.0
	for r in weights:
		sum += r[1] * (5.0 if r[0] == "heal" and low else float(REWARD_SCORE[r[0]]))
		total += r[1]
	return sum / total


## Quanto vale per il bot una stanza offerta alla porta, tenendo conto di vita e Note. Come chi gioca, vede il tipo di
## stanza ma non la ricompensa dei combattimenti.
static func option_score(w: World, o: Dictionary) -> float:
	var hp_frac := w.player.hp / w.player.max_hp
	var s := 0.0
	match o.kind:
		"combat":
			s = expected_reward(w, false)
		"shop":
			s = 4.5 if w.notes >= 80 else 1.5
		"reliquary":
			s = 5.5
		"meet":
			s = 6.0
		"offering":
			s = 4.6 if w.notes >= 150 else 1.0
		"fountain":
			s = 5.0 if hp_frac < 0.65 else 0.5
		"event":
			s = 2.5
		"miniboss":
			s = 3.5 if hp_frac > 0.5 else 0.8
		"elite":
			s = expected_reward(w, true) + (0.3 if hp_frac > 0.6 else -2.0)
		"cursed":
			s = expected_reward(w, true) - 0.5
	return s


## L'opzione migliore fra quelle di una porta.
static func best_option(w: World, opts: Array) -> int:
	var best := 0
	var best_score := -INF
	for i in opts.size():
		var sc := option_score(w, opts[i])
		if sc > best_score:
			best_score = sc
			best = i
	return best


## La porta della stanza di adesso verso cui andare: verso il boss se c'è, se no verso la porta inesplorata (sono
## tutte nell'ultima stanza aperta) col tipo di stanza migliore. Ricerca in ampiezza fra le stanze già aperte.
static func pick_door(w: World) -> int:
	var m := w.map
	var start := int(w.node.id)
	var goal_boss := int(m.bossId)
	var first_door := {start: -1}
	var dist := {start: 0}
	var queue := [start]
	var best := -1
	var best_key := INF
	while not queue.is_empty():
		var id: int = queue.pop_front()
		var n: Dictionary = m.nodes[id]
		if goal_boss >= 0 and id == goal_boss:
			return first_door[id]
		for i in n.doors.size():
			var d: Dictionary = n.doors[i]
			if d.dead:
				continue
			var to := int(d.to)
			if to < 0:
				if goal_boss >= 0:
					continue
				var opts := MapGen.door_options(m, n, i)
				if opts.is_empty() or (opts[0].get("locked", false) and w.keys <= 0):
					continue
				var sc := option_score(w, opts[best_option(w, opts)])
				var key: float = dist[id] * 10.0 - sc
				if key < best_key:
					best_key = key
					best = i if id == start else first_door[id]
				continue
			if dist.has(to):
				continue
			dist[to] = dist[id] + 1
			first_door[to] = i if id == start else first_door[id]
			queue.append(to)
	return best


static func _len_or_one(x: float, y: float) -> float:
	var d := MathX.hypot(x, y)
	return d if d != 0.0 else 1.0


func _mem(w: World) -> void:
	if not _mem_ready:
		_mem_ready = true
		_last_x = w.player.x
		_last_y = w.player.y


## Direzione verso un punto, girando attorno alle colonne.
func _steer(w: World, tx: float, ty: float) -> Array:
	var p := w.player
	var dx := tx - p.x
	var dy := ty - p.y
	var d := MathX.hypot(dx, dy)
	if d < 2:
		return [0.0, 0.0]
	dx /= d
	dy /= d
	var mx := dx
	var my := dy
	for ob in _steer_obstacles(w):
		var ox: float = ob.x - p.x
		var oy: float = ob.y - p.y
		var along := ox * dx + oy * dy
		if along < 0 or along > minf(d, 50):
			continue
		var lat := dx * oy - dy * ox
		var clear: float = ob.r + SimConst.PLAYER_R + 6
		if absf(lat) > clear:
			continue
		var k := ((clear - absf(lat)) / clear) * 1.6
		var s := -1.0 if lat >= 0 else 1.0
		mx += -dy * s * k
		my += dx * s * k
	_mem(w)
	if _unstick > 0:
		_unstick -= 1
		mx += -dy * _side * 1.2
		my += dx * _side * 1.2
	var n := _len_or_one(mx, my)
	return [mx / n, my / n]


## Gli ostacoli come li vede il bot: le file di cerchi di un oggetto lungo (panca, tomba: `group`) diventano un
## cerchio solo che le copre, così le spinte laterali non si annullano a metà fila e il bot gira attorno a un capo.
static func _steer_obstacles(w: World) -> Array:
	var out := []
	var groups := {}
	for ob in w.obstacles:
		# I mobili contro la parete alta: ci pensa il muro, come cerchio unico coprirebbero mezza stanza.
		if ob.has("low"):
			continue
		if not ob.has("group"):
			out.append(ob)
			continue
		var g: int = ob.group
		if not groups.has(g):
			groups[g] = []
		groups[g].append(ob)
	for g in groups:
		var list: Array = groups[g]
		var cx := 0.0
		var cy := 0.0
		for ob in list:
			cx += ob.x
			cy += ob.y
		cx /= list.size()
		cy /= list.size()
		var r := 0.0
		for ob in list:
			r = maxf(r, MathX.hypot(ob.x - cx, ob.y - cy) + ob.r)
		out.append({"x": cx, "y": cy, "r": r})
	return out


func _track_stuck(w: World, wants_to_move: bool) -> void:
	_mem(w)
	if w.tick < _check_at:
		return
	var p := w.player
	if wants_to_move and MathX.hypot(p.x - _last_x, p.y - _last_y) < 4:
		_unstick = 30
		_side = -_side
	_last_x = p.x
	_last_y = p.y
	_check_at = w.tick + 30


## Tiene il bersaglio tra `lo` e `hi` pixel, girandogli attorno quando è alla distanza giusta.
func _keep_range(w: World, target: Enemy, lo: float, hi: float) -> Array:
	var p := w.player
	var dx := target.x - p.x
	var dy := target.y - p.y
	var d := _len_or_one(dx, dy)
	if d > hi:
		return _steer(w, target.x, target.y)
	var sx := -dy / d
	var sy := dx / d
	var nx := p.x + sx * 14
	var ny := p.y + sy * 14
	if nx < w.ax0 + 10 or nx > w.ax1 - 10 or ny < w.ay0 + 10 or ny > w.ay1 - 10:
		sx = -sx
		sy = -sy
	if d < lo:
		return _steer(w, p.x - (dx / d) * 40 + sx * 20, p.y - (dy / d) * 40 + sy * 20)
	return [sx, sy]


## True se nessuna colonna si trova sulla linea tra il giocatore e il bersaglio.
static func _clear_shot(w: World, target: Enemy) -> bool:
	var p := w.player
	var dx := target.x - p.x
	var dy := target.y - p.y
	var len2 := dx * dx + dy * dy
	if len2 == 0.0:
		len2 = 1.0
	for ob in w.obstacles:
		if ob.has("low"):
			continue
		var t := maxf(0.0, minf(1.0, ((ob.x - p.x) * dx + (ob.y - p.y) * dy) / len2))
		if MathX.hypot(p.x + dx * t - ob.x, p.y + dy * t - ob.y) < ob.r + 3:
			return false
	return true


## Come attaccare con lo Strumento della run. Ritorna il movimento desiderato.
func _weapon_tactics(w: World, target: Enemy, out: InputFrame) -> Array:
	var p := w.player
	var dx := target.x - p.x
	var dy := target.y - p.y
	var d := _len_or_one(dx, dy)
	out.aim_x = dx / d
	out.aim_y = dy / d
	if not w.gold.is_empty():
		# La nota d'oro a portata: si mira quella.
		var nx: float = w.gold.foe.x - p.x
		var ny: float = w.gold.foe.y - p.y
		var nd := maxf(0.01, MathX.hypot(nx, ny))
		if nd < (38.0 if w.weapon.id == "diapason" else 110.0) and w.weapon.id != "campane":
			out.aim_x = nx / nd
			out.aim_y = ny / nd
	out.aim_dist = d
	var st := w.stats
	var caution: float = pol.caution
	match w.weapon.id:
		"arco":
			var ws := p.ws
			out.attack_held = true
			if target.stuck >= 4 and ws.cd <= 0:
				out.special_pressed = true
			if not _clear_shot(w, target):
				return _steer(w, target.x, target.y)
			# Il Copista rispecchia i passi: girandosi intorno le note arrivano sempre tardi. In stallo ci si ferma a mirare.
			if w.room_tired and d < 125 * caution and (w.tick / 60) % 4 < 2:
				return [0.0, 0.0]
			return _keep_range(w, target, 70 * caution, 125 * caution)
		"campane":
			out.attack_held = true
			# Tutte posate e nessuna sul bersaglio: se ne sposta una.
			if d < w.weapon.placeMax and p.ws.cd <= 0 and Campane.in_hand(w) == 0 and Campane.covering(w, Vector2(target.x, target.y)) < 0:
				out.special_pressed = true
			return _keep_range(w, target, 40 * caution, 85)
		"metronomo":
			var range_: float = w.weapon.range * st.beamRange * st.weaponRange
			out.attack_held = d < range_ * 0.9
			if d < 30 and p.ws.cd <= 0:
				out.special_pressed = true
			return _keep_range(w, target, 50 * caution, range_ * 0.75)
		_:
			var reach: float = (30 + target.def.radius) * pol.reach + 4
			out.attack_held = d < reach
			if d > reach * 0.7:
				return _steer(w, target.x, target.y)
			return [-dy / d, dx / d]


func _combat(w: World, out: InputFrame) -> void:
	var p := w.player
	var caution: float = pol.caution
	var target: Enemy = null
	var best := INF
	var danger := false
	var away_x := 0.0
	var away_y := 0.0
	var dodge_now := false
	for e in w.enemies:
		if e.dead:
			continue
		var d := MathX.hypot(e.x - p.x, e.y - p.y)
		if not e.under:
			var prio := 0.6 if e.def.ai == "support" or e.def.ai == "spawner" else 1.0
			if d * prio < best:
				best = d * prio
				target = e
		var striking: bool = (e.state == "windup" and e.t > e.def.windup - 10 * caution) or e.state == "act"
		if striking and (e.def.ai == "rusher" or e.def.ai == "slammer") and d < (e.def.get("slamRadius", 46.0) + 8) * caution:
			danger = true
			away_x += p.x - e.x
			away_y += p.y - e.y
			if e.state == "act" or e.t > e.def.windup - 4:
				dodge_now = true
	for h in w.hazards:
		if h.kind == "vietato":
			# Riquadri dell'Indice: si esce verso il mezzo della sala, dal lato più corto.
			if h.t < h.warn - 60 * caution or absf(p.x - h.x) >= h.hw + 10 or absf(p.y - h.y) >= h.hh + 10:
				continue
			danger = true
			var sx := 1.0 if h.x < w.cx else -1.0
			var sy := 1.0 if h.y < w.cy else -1.0
			if h.hw + 8 - (p.x - h.x) * sx < h.hh + 8 - (p.y - h.y) * sy:
				away_x += sx
			else:
				away_y += sy
			continue
		if h.kind == "dito":
			# Mano dell'Indice: ci si sposta di lato rispetto alla sua corsa.
			var m := MathX.hypot(h.vx, h.vy)
			var side: float = ((p.y - h.y0) * h.vx - (p.x - h.x0) * h.vy) / m
			var along: float = ((p.x - h.x) * h.vx + (p.y - h.y) * h.vy) / m
			if h.t < h.warn - 30 * caution or absf(side) >= h.r + SimConst.PLAYER_R + 4 * caution or along < -h.r or along > h.reach + h.r:
				continue
			danger = true
			var turn := 1.0 if side >= 0 else -1.0
			away_x += -h.vy / m * turn
			away_y += h.vx / m * turn
			if h.t > h.warn - 6 and along < 40:
				dodge_now = true
			continue
		if h.has("plate"):
			continue  # Le lastre del Carillonista: ci pensa Carillonista.away.
		if h.has("ink") and h.has("hh"):
			# Inchiostro del Palinsesto: rettangoli veri, anche in corsa. Si esce dal lato più corto.
			if h.t < h.warn - 30 * caution or (h.has("clip") and (p.y < h.clip[0] or p.y > h.clip[1])):
				continue
			var ox: float = p.x - h.x
			var oy: float = p.y - h.y
			var room: float = SimConst.PLAYER_R + 4 * caution
			if h.has("vx") and ox * h.vx > 0:
				ox = 0.0  # Sta arrivando: conta solo la riga.
			if absf(ox) >= h.hw + room or absf(oy) >= h.hh + room:
				continue
			danger = true
			if h.has("vx") or h.hh + room - absf(oy) < h.hw + room - absf(ox):
				away_y += 1.0 if (oy >= 0 and p.y < w.ay1 - 24) or p.y < w.ay0 + 24 else -1.0
			else:
				away_x += 1.0 if ox >= 0 else -1.0
			if h.t > h.warn - 6 and absf(p.x - h.x) < h.hw + 30:
				dodge_now = true
			continue
		if h.has("hh"):
			# Striscia (Tastiera): esci di lato.
			var gx: float = absf(p.x - h.x) - h.hw
			if gx < SimConst.PLAYER_R + 6 * caution and h.t > h.warn - 30 * caution and h.t < h.warn + h.act:
				danger = true
				away_x += 1.0 if p.x >= h.x else -1.0
				if h.t > h.warn - 6:
					dodge_now = true
			continue
		# Numeri a doppia precisione: un Vector2 li arrotonderebbe e cambierebbe ogni run registrata.
		var hx: float = h.x
		var hy: float = h.y
		if h.has("x2"):
			var at := EnvSys.seg_near(h, p.x, p.y)
			hx = at.x
			hy = at.y
		var d := MathX.hypot(p.x - hx, p.y - hy)
		if d < h.r + SimConst.PLAYER_R + 6 * caution and h.t > h.warn - 30 * caution:
			danger = true
			var dd := d if d != 0.0 else 1.0
			away_x += (p.x - hx) / dd
			away_y += (p.y - hy) / dd
			if h.t > h.warn - 6:
				dodge_now = true
	for wv in w.waves:
		if wv.t < wv.warn - 4 or wv.hitPlayer:
			continue
		var gap: float = (p.x - wv.pos) * wv.dir
		if gap > 0 and gap < 18:
			dodge_now = true
	# Rintocchi: scatta attraverso l'anello quando sta per raggiungerti.
	for r in w.tolls:
		if r.hitPlayer or r.r >= r.max:
			continue
		if r.get("wait", 0) > 0 or EnvSys.in_gap(r, p.x, p.y):
			continue
		var gap: float = MathX.hypot(p.x - r.x, p.y - r.y) - r.r
		if r.get("rev", false):
			gap = -gap
		if gap > -2 and gap < 9 + 4 * caution:
			dodge_now = true
	# Nel Canneto i colpi grossi pesano più delle note sparse, che spingono con la loro velocità (circa 100).
	var flee := (Trombettiere.away(w) + Timpanista.away(w) + Fanfara.away(w) + Ottonaio.away(w)) * 300.0 + Campanone.away(w) + Contrappeso.away(w) + Carillonista.away(w) + Orologio.away(w) + Scampanio.away(w) + Silenzio.away(w) + PrimaVoce.away(w)
	if Trombettiere.hurry(w) or Timpanista.hurry(w) or Fanfara.hurry(w) or Ottonaio.hurry(w) or Carillonista.hurry(w) or Orologio.hurry(w) or Scampanio.hurry(w) or Silenzio.hurry(w) or PrimaVoce.hurry(w):
		dodge_now = true
	if flee != Vector2.ZERO:
		danger = true
		away_x += flee.x
		away_y += flee.y
	# Buche che stanno per aprirsi: allontanati.
	for pt in w.pits:
		var left: int = pt.opensAt - w.tick
		if left <= 0 or left > 50 * caution:
			continue
		var d := MathX.hypot(p.x - pt.x, p.y - pt.y)
		if d < pt.r + SimConst.PLAYER_R + 6:
			danger = true
			var dd := d if d != 0.0 else 1.0
			away_x += (p.x - pt.x) / dd
			away_y += (p.y - pt.y) / dd
	var brace := Fanfara.brace(w)
	for pr in w.projectiles:
		if pr.friendly or (pr.look == "passo" and pr.vy == 0.0):
			continue  # I muri della Fanfara: ci pensa Fanfara.away.
		var dx: float = p.x - pr.x
		var dy: float = p.y - pr.y
		var d := MathX.hypot(dx, dy)
		if d > 26 * caution:
			continue
		if dx * pr.vx + dy * pr.vy <= 0:
			continue
		danger = true
		away_x += -pr.vy
		away_y += pr.vx
		if d < 12 and not brace.hold:
			dodge_now = true

	var mv: Array
	if target != null:
		mv = _weapon_tactics(w, target, out)
	else:
		mv = _steer(w, w.cx, w.cy)
	if danger:
		var m := _len_or_one(away_x, away_y)
		mv = [away_x / m, away_y / m]
	elif w.flags.has("nameVoice") and not w.name_voice and w.voices.size() < SimConst.MAX_VOICES and target != null:
		# Il trentatreesimo nome: fermo finché non canta, se niente lo minaccia.
		mv = [0.0, 0.0]
	if w.flags.has("restTrumpet") and not Trophies.rested(w) and p.rest_ticks >= 2 * T.beat_ticks:
		# Tromba che sa smettere: a metà della pausa conviene finirla.
		out.attack_held = false
		out.special_pressed = false
	if brace.run:
		out.attack_held = false
	out.move_x = mv[0]
	out.move_y = mv[1]
	# Partitura: appena il Fiato basta e ci sono nemici.
	if w.partitura != null and target != null and p.fiato >= GameData.PARTITURA_BY_ID[w.partitura].cost * w.stats.partituraCost:
		out.partitura_pressed = true
	# Col Diapason, quando può, para invece di scattare.
	var can_parry: bool = w.weapon.id == "diapason" and p.ws.cd <= 0 and p.ws.act == ""
	if dodge_now and can_parry:
		out.special_pressed = true
	else:
		out.dash_pressed = dodge_now and p.dash_cd <= 0 and p.state != "dash"
	_track_stuck(w, true)


func _navigate(w: World, out: InputFrame) -> void:
	var p := w.player
	var tx := -1.0
	var ty := -1.0
	var interact := false
	for pk in w.pickups:
		# La Partitura appena lasciata, o uguale a quella in mano, non si insegue: il bot farebbe avanti e indietro.
		if pk.kind == "score" and (pk.get("dropped", false) or pk.relic == w.partitura):
			continue
		if pk.kind != "note" and not pk.dead:
			tx = pk.x
			ty = pk.y
			break
	if tx < 0 and pol.buy:
		var hp_frac := p.hp / p.max_hp
		# Senza chiavi la prima cosa da comprare è una chiave; una di scorta, dopo le reliquie.
		for kind in (["key", "relic", "heal"] if w.keys <= 0 else ["relic", "heal", "key"]):
			if kind == "key" and w.keys >= 2:
				continue
			if kind == "heal" and hp_frac > 0.6:
				continue
			var ped = null
			for q in w.pedestals:
				if q.kind == kind and not q.sold and q.price <= w.notes:
					ped = q
					break
			if ped != null:
				tx = ped.x
				ty = ped.y
				interact = MathX.hypot(p.x - ped.x, p.y - ped.y) < 12
				break
		# Reliquiario: la teca del Timbro di cui ha già più oggetti.
		if tx < 0:
			var counts := Inventory.timbro_counts(w.relics)
			var best_case = null
			var best_n := -1
			for q in w.pedestals:
				if q.kind != "case" or q.sold:
					continue
				var cn := 0
				for t in GameData.relic_timbri(q.relic):
					if not w.forms.has(t):
						cn = maxi(cn, 1 + int(counts.get(t, 0)))
				if cn > best_n:
					best_n = cn
					best_case = q
			if best_case != null:
				tx = best_case.x
				ty = best_case.y
				interact = MathX.hypot(p.x - tx, p.y - ty) < 12
		# Offertorio: offre finché può, tenendo da parte le Note per una cura e una chiave.
		for q in w.pedestals:
			if tx < 0 and q.kind == "box" and not q.sold and q.price + 65 <= w.notes:
				tx = q.x
				ty = q.y
				interact = MathX.hypot(p.x - tx, p.y - ty) < 12
		var f = w.fountain
		if tx < 0 and f != null and not f.used and hp_frac < 0.9:
			tx = f.x
			ty = f.y
			interact = MathX.hypot(p.x - f.x, p.y - f.y) < 16
	# Stanza d'incontro: il libro giusto, o la persona.
	var mt = w.meeting
	if tx < 0 and mt != null and not mt.done:
		var goal: Array = Meeting.BOOKS[mt.right] if mt.who == "archivista" else [mt.x, mt.y]
		tx = goal[0]
		ty = goal[1]
		var what: Variant = Meeting.near(w)
		interact = what != null and (mt.who != "archivista" or (what is int and what == mt.right))
	# Altare degli eventi.
	var al = w.altar
	if tx < 0 and al != null and not al.used and w.event != null:
		tx = al.x
		ty = al.y
		interact = MathX.hypot(p.x - al.x, p.y - al.y) < 18
	# Crepa nel muro: aprila e attraversala.
	var c = w.crack
	if tx < 0 and c != null and not (c.open and w.map.nodes[w.node.secretId].visited):
		tx = c.x - c.side * (-6 if c.open else 12)
		ty = c.y
		interact = not c.open and absf(p.x - c.x) < 20 and absf(p.y - c.y) < 14
	# Boss sconfitto e niente da raccogliere: giù dal passaggio (o fermo ad aspettare che si apra).
	if tx < 0 and w.passage != null:
		if w.passage_ready():
			tx = w.passage.x
			ty = w.passage.y
			interact = w.near_passage()
	elif tx < 0 and not w.doors.is_empty():
		var di := pick_door(w)
		for d in w.doors:
			if int(d.index) == di:
				var out_v := -World.door_inward(d.side) * 8
				tx = d.x + out_v.x
				ty = d.y + out_v.y
				break
	if tx >= 0:
		var mv := _steer(w, tx, ty)
		out.move_x = mv[0]
		out.move_y = mv[1]
		out.interact_pressed = interact
	_track_stuck(w, tx >= 0)


## I tre rintocchi della Campanara: fermo, e uno scatto verso la campana quando l'anello arriva.
func _cross_rings(w: World, out: InputFrame) -> void:
	var p := w.player
	for r in w.tolls:
		var gap: float = MathX.hypot(p.x - r.x, p.y - r.y) - r.r
		if r.has("trial") and not r.hitPlayer and gap > -2 and gap < 11 and p.dash_cd <= 0 and p.state != "dash":
			var d := _len_or_one(r.x - p.x, r.y - p.y)
			out.move_x = (r.x - p.x) / d
			out.move_y = (r.y - p.y) / d
			out.dash_pressed = true


func input(w: World) -> InputFrame:
	var out := InputFrame.new()
	if w.phase == "event" and w.event != null:
		var idx := -1
		for i in w.event.options.size():
			if RunEvents.option_valid(w, w.event.options[i]):
				idx = i
				break
		out.choose = maxi(0, idx)
		return out
	if w.phase != "room":
		return out
	var fighting := not w.cleared or not w.enemies.is_empty() or not w.spawns.is_empty()
	if fighting:
		_combat(w, out)
	elif w.meeting != null and w.meeting.who == "campanara" and not w.meeting.done:
		_cross_rings(w, out)
	else:
		_navigate(w, out)
	return out
