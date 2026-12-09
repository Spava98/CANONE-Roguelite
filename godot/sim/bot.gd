class_name Bot
extends RefCounted
## Porting di src/tools/bot.ts: combatte, raccoglie, compra e sceglie le porte. Legge solo lo stato del mondo,
## quindi è deterministico. Serve ai test di confronto con TS, alle simulazioni (tools/sim.gd) e al gioco (`bot`).
## Un'istanza per run: tiene la memoria anti-blocco che in TS sta in una WeakMap.

const REWARD_SCORE := {"relic": 4.0, "boon": 3.5, "notes": 2.0, "heal": 1.0, "none": 0.0}
const RARITY_RANK := {"duo": 4, "epic": 3, "rare": 2, "common": 1}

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


## Sceglie la porta con la ricompensa migliore, tenendo conto della vita e delle Note.
static func prefer_rewards(w: World) -> int:
	var best := 0
	var best_score := -1.0
	var hp_frac := w.player.hp / w.player.max_hp
	for i in w.doors.size():
		var n: Dictionary = w.map.nodes[w.doors[i].nodeId]
		var s: float = REWARD_SCORE.get(n.reward, 0.0)
		if n.reward == "heal" and hp_frac < 0.5:
			s = 5.0
		if n.kind == "shop":
			s = 4.5 if w.notes >= 80 else 1.5
		if n.kind == "fountain":
			s = 5.0 if hp_frac < 0.65 else 0.5
		if s > best_score:
			best_score = s
			best = i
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
	for ob in w.obstacles:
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
	if nx < SimConst.ARENA_X0 + 10 or nx > SimConst.ARENA_X1 - 10 or ny < SimConst.ARENA_Y0 + 10 or ny > SimConst.ARENA_Y1 - 10:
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
	out.aim_dist = d
	var st := w.stats
	var caution: float = pol.caution
	match w.weapon.id:
		"arco":
			var ws := p.ws
			var ready: bool = ws.charging and ws.charge >= w.weapon.chargeTicks - 2
			out.attack_held = not ready
			if target.stuck >= 4 and ws.cd <= 0:
				out.special_pressed = true
			if not _clear_shot(w, target):
				return _steer(w, target.x, target.y)
			return _keep_range(w, target, 70 * caution, 125 * caution)
		"campane":
			var R: float = w.weapon.bellRadius * st.bellRadius * st.weaponRange
			var near := w.bells.any(func(b): return MathX.hypot(b.x - target.x, b.y - target.y) < R * 0.8)
			if not near and p.ws.cd <= 0 and d < 95:
				out.special_pressed = true
			out.attack_held = w.enemies.any(func(e): return not e.dead and not e.under and (w.bells.any(func(b): return MathX.hypot(b.x - e.x, b.y - e.y) < R + e.def.radius) or MathX.hypot(e.x - p.x, e.y - p.y) < 24 + e.def.radius))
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
		var d := MathX.hypot(p.x - h.x, p.y - h.y)
		if d < h.r + SimConst.PLAYER_R + 6 * caution and h.t > h.warn - 30 * caution:
			danger = true
			var dd := d if d != 0.0 else 1.0
			away_x += (p.x - h.x) / dd
			away_y += (p.y - h.y) / dd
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
		var gap: float = MathX.hypot(p.x - r.x, p.y - r.y) - r.r
		if gap > -2 and gap < 9 + 4 * caution:
			dodge_now = true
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
	for pr in w.projectiles:
		if pr.friendly:
			continue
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
		if d < 12:
			dodge_now = true

	var mv: Array
	if target != null:
		mv = _weapon_tactics(w, target, out)
	else:
		mv = _steer(w, 240, 150)
	if danger:
		var m := _len_or_one(away_x, away_y)
		mv = [away_x / m, away_y / m]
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
		if pk.kind != "note" and not pk.dead:
			tx = pk.x
			ty = pk.y
			break
	if tx < 0 and pol.buy:
		var hp_frac := p.hp / p.max_hp
		for kind in ["relic", "boon", "heal"]:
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
		var f = w.fountain
		if tx < 0 and f != null and not f.used and hp_frac < 0.9:
			tx = f.x
			ty = f.y
			interact = MathX.hypot(p.x - f.x, p.y - f.y) < 16
	# Altare degli eventi.
	var al = w.altar
	if tx < 0 and al != null and not al.used and w.event != null:
		tx = al.x
		ty = al.y
		interact = MathX.hypot(p.x - al.x, p.y - al.y) < 18
	# Crepa nel muro: aprila e attraversala.
	var c = w.crack
	if tx < 0 and c != null:
		tx = c.x - c.side * (-6 if c.open else 12)
		ty = c.y
		interact = not c.open and absf(p.x - c.x) < 20 and absf(p.y - c.y) < 14
	if tx < 0 and not w.doors.is_empty():
		var i := clampi(prefer_rewards(w), 0, w.doors.size() - 1)
		tx = w.doors[i].x
		ty = SimConst.ARENA_Y0 - 6
	if tx >= 0:
		var mv := _steer(w, tx, ty)
		out.move_x = mv[0]
		out.move_y = mv[1]
		out.interact_pressed = interact
	_track_stuck(w, tx >= 0)


func input(w: World) -> InputFrame:
	var out := InputFrame.new()
	if w.phase == "choice":
		var opts: Array = w.choice.options if w.choice != null else []
		var best := 0
		for i in opts.size():
			if RARITY_RANK.get(opts[i].rarity, 0) > RARITY_RANK.get(opts[best].rarity, 0):
				best = i
		out.choose = best
		return out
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
	else:
		_navigate(w, out)
	return out
