class_name EnemySys
## Creazione e IA dei nemici (src/game/sim/enemies.ts).

const NEVER := -99999

# Griglia riusata a ogni tick per tenere separati i nemici senza confronti n².
const CELL := 24.0
const COLS := 21
const ROWS := 12
static var _grid: Array = []


## Crea un nemico. La vita cresce con la profondità (vedi DIFFICULTY).
static func create(w: World, def: Dictionary, x: float, y: float, depth := 0, parent_id := 0, elite_id: Variant = null, hp_mul := 1.0) -> Enemy:
	var elite = GameData.ELITE_BY_ID.get(elite_id) if elite_id != null else null
	var elite_mul: float = GameData.ELITE_BASE_HP * elite.hpMul if elite != null else 1.0
	# Vita tarata bioma per bioma su ~23 oggetti a run (docs/plan/bilanciamento-stanze.md).
	var is_boss: bool = def.ai == "boss"
	var by_biome: Array = GameData.DIFFICULTY.bossHpByBiome if is_boss else GameData.DIFFICULTY.enemyHpByBiome
	var rule_hp: float = (w.rules.bossHp if is_boss else w.rules.enemyHp) * float(by_biome[clampi(w.biome_index, 0, by_biome.size() - 1)])
	var hp := maxf(1, MathX.jround(def.hp * (1 + GameData.DIFFICULTY.hpPerLayer * depth) * elite_mul * hp_mul * rule_hp * HurtBox.hp_mult(w, def)))
	def = _ruled_def(w, def)
	if def.ai != "boss":
		w.seen_enemies[def.id] = true
	var e := Enemy.new()
	e.id = w.next_id
	w.next_id += 1
	e.def = def
	HurtBox.setup(e)
	e.x = x
	e.y = y
	e.px = x
	e.py = y
	e.hp = hp
	e.max_hp = hp
	e.ax = 1.0
	e.ay = 0.0
	e.cd = 20 + w.rng.combat.int_below(50)
	e.strafe = 1.0 if w.rng.combat.chance(0.5) else -1.0
	e.last_hit.resize(SimConst.MAX_VOICES + 1)
	e.last_hit.fill(NEVER)
	e.last_chord = NEVER
	e.status = StatusSlot.new_map()
	e.parent_id = parent_id
	e.summoned = parent_id != 0
	e.last_reaction = NEVER
	e.stun_hold = 0
	e.stun_rest = 0
	e.elite = elite
	return e


## Il nemico secondo le regole della run: più veloce, telegrafi più brevi (mai sotto i 350 ms).
static func _ruled_def(w: World, def: Dictionary) -> Dictionary:
	var r := w.rules
	if def.ai == "boss" or (r.enemySpeed == 1 and r.windup == 1):
		return def
	if w.ruled_cache.has(def.id):
		return w.ruled_cache[def.id]
	var windup: float = def.windup if def.get("onBeat") else maxf(minf(def.windup, GameData.CONTRAPPUNTO.MIN_WINDUP_TICKS), MathX.jround(def.windup * r.windup))
	var d := def.duplicate()
	d.speed = def.speed * r.enemySpeed
	d.windup = windup
	if def.get("lungeSpeed"):
		d.lungeSpeed = def.lungeSpeed * r.enemySpeed
	if def.get("diveSpeed"):
		d.diveSpeed = def.diveSpeed * r.enemySpeed
	w.ruled_cache[def.id] = d
	return d


static func _set_state(e: Enemy, s: String) -> void:
	e.state = s
	e.t = 0
	if s == "windup":
		e.hit_done = false


## Mira che segue il giocatore fino agli ultimi tick del caricamento, poi si blocca: è la finestra di schivata.
static func _track_aim(e: Enemy, nx: float, ny: float) -> void:
	if e.t < e.def.windup - 8:
		e.ax = nx
		e.ay = ny


## Danno di un nemico, con l'affisso Furioso.
static func edmg(e: Enemy) -> float:
	return e.def.damage * (e.elite.get("damageMul", 1.0) if e.elite != null else 1.0)


## Effetti continui degli affissi élite: scudo che si rigenera, cura degli alleati.
static func _update_elite(w: World, e: Enemy) -> void:
	var el: Dictionary = e.elite
	e.elite_t += 1
	if el.has("shieldRegen") and e.elite_t % int(el.shieldRegen.every) == 0:
		e.shield = maxf(e.shield, el.shieldRegen.amount)
		w.emit({"type": "shield", "x": e.x, "y": e.y, "tx": e.x, "ty": e.y})
	if el.has("heal") and e.elite_t % int(el.heal.every) == 0:
		for o in w.enemies:
			if o.dead or o.boss != null or MathX.hypot(o.x - e.x, o.y - e.y) > el.heal.range:
				continue
			o.hp = minf(o.max_hp, o.hp + o.max_hp * el.heal.frac)
			if o != e:
				w.emit({"type": "shield", "x": e.x, "y": e.y, "tx": o.x, "ty": o.y})


## Anello di note sparato da un nemico (schianti e fine carica degli ottoni).
static func _enemy_ring(w: World, e: Enemy, n: int, speed: float, damage: float) -> void:
	var off: float = w.rng.combat.range_f(0, PI)
	for i in n:
		var a := off + (float(i) / n) * PI * 2
		Combat.add_shot(w, {"x": e.x, "y": e.y, "vx": cos(a) * speed, "vy": sin(a) * speed, "damage": damage})
	w.emit({"type": "shoot", "x": e.x, "y": e.y})


static func update_all(w: World) -> void:
	var p := w.player
	# Dopo 20 secondi dall'ultima ondata chi scappa si stanca e viene incontro: nessuna stanza resta in stallo.
	var tired := w.room_tired
	for e in w.enemies:
		if e.dead:
			continue
		e.px = e.x
		e.py = e.y
		if e.flash > 0:
			e.flash -= 1
		if e.cd > 0:
			e.cd -= (1.0 / e.elite.cooldownMul) if e.elite != null and e.elite.get("cooldownMul") else 1.0
		if e.elite != null:
			_update_elite(w, e)
		var def: Dictionary = e.def
		var dx = p.x - e.x
		var dy = p.y - e.y
		var dist := MathX.hypot(dx, dy)
		if dist == 0:
			dist = 0.001
		var nx = dx / dist
		var ny = dy / dist
		var mvx := 0.0
		var mvy := 0.0
		# Stordito: niente IA, solo il contraccolpo e le correnti.
		var stunned := StatusSys.is_stunned(e)
		if not stunned:
			e.t += 1
		# Nemici a tempo: l'attacco parte solo se il telegrafo finisce su un battito.
		if def.get("onBeat") and e.state == "idle" and e.cd <= 0 and (w.tick + int(def.windup)) % T.beat_ticks != 0:
			e.cd = 0.5

		var order = Trombettiere.obey(w, e) if e.parent_id != 0 and not stunned and def.id == "tromba" else null
		if order != null:
			mvx = order[0]
			mvy = order[1]
		elif not stunned:
			match def.ai:
				"rusher":
					if e.state == "idle":
						mvx = nx * def.speed
						mvy = ny * def.speed
						if dist < def.range and e.cd <= 0:
							_set_state(e, "windup")
							e.ax = nx
							e.ay = ny
							e.bounces = int(def.get("bounces", 0))
							w.emit({"type": "windup", "x": e.x, "y": e.y, "ai": def.ai})
					elif e.state == "windup":
						_track_aim(e, nx, ny)
						if e.t >= def.windup:
							_set_state(e, "act")
							w.emit({"type": "lunge", "x": e.x, "y": e.y})
					elif e.state == "act":
						var sp: float = def.lungeSpeed
						# Risacca: rimbalza sul muro invece di fermarsi.
						if e.bounces > 0:
							var fx = e.x + (e.ax * sp) / 60
							var fy = e.y + (e.ay * sp) / 60
							var r: float = def.radius
							if fx < w.ax0 + r or fx > w.ax1 - r:
								e.ax = -e.ax
								e.bounces -= 1
							elif fy < w.ay0 + r or fy > w.ay1 - r:
								e.ay = -e.ay
								e.bounces -= 1
						mvx = e.ax * sp
						mvy = e.ay * sp
						if not e.hit_done and dist < def.radius + SimConst.PLAYER_R + 2:
							if Combat.hurt_player(w, edmg(e), e.ax, e.ay, e) != 0:
								e.hit_done = true
						if e.t >= def.act:
							_set_state(e, "recover")
							if def.get("lungeShots"):
								_enemy_ring(w, e, int(def.lungeShots), 85, MathX.jround(edmg(e) * 0.5))
					elif e.t >= def.recover:
						_set_state(e, "idle")
						e.cd = def.cooldown

				"shooter":
					if e.state == "idle":
						if dist < def.keepMin:
							mvx = -nx * def.speed
							mvy = -ny * def.speed
						elif dist > def.keepMax:
							mvx = nx * def.speed
							mvy = ny * def.speed
						else:
							if w.rng.combat.chance(0.012):
								e.strafe = -e.strafe
							mvx = -ny * def.speed * 0.55 * e.strafe
							mvy = nx * def.speed * 0.55 * e.strafe
						if e.cd <= 0 and dist < def.range:
							_set_state(e, "windup")
							e.ax = nx
							e.ay = ny
							w.emit({"type": "windup", "x": e.x, "y": e.y, "ai": def.ai})
					elif e.state == "windup":
						_track_aim(e, nx, ny)
						if e.t >= def.windup:
							_set_state(e, "act")
							var sp: float = def.projSpeed
							var sx = e.x + e.ax * 7
							var sy = e.y + e.ay * 7
							var n := int(def.get("projCount", 1))
							var spread: float = def.get("projSpread", 0.0)
							var full := spread >= 6.28
							var base := atan2(e.ay, e.ax)
							for i in n:
								var a: float
								if n == 1:
									a = base
								elif full:
									a = base + (float(i) / n) * spread
								else:
									a = base - spread / 2 + (float(i) / (n - 1)) * spread
								Combat.add_shot(w, {"x": sx, "y": sy, "vx": cos(a) * sp, "vy": sin(a) * sp, "damage": edmg(e)})
							w.emit({"type": "shoot", "x": e.x, "y": e.y})
					elif e.state == "act":
						if e.t >= def.act:
							_set_state(e, "recover")
					elif e.t >= def.recover:
						_set_state(e, "idle")
						e.cd = def.cooldown + w.rng.combat.int_below(40)

				"slammer":
					if e.state == "idle":
						mvx = nx * def.speed
						mvy = ny * def.speed
						if dist < def.range and e.cd <= 0:
							_set_state(e, "windup")
							w.emit({"type": "windup", "x": e.x, "y": e.y, "ai": def.ai})
					elif e.state == "windup":
						if e.t >= def.windup:
							_set_state(e, "act")
							w.emit({"type": "slam", "x": e.x, "y": e.y, "r": def.slamRadius})
							if dist < def.slamRadius + SimConst.PLAYER_R * 0.5:
								Combat.hurt_player(w, edmg(e), nx, ny, e)
							if def.get("slamShots"):
								_enemy_ring(w, e, int(def.slamShots), 90, MathX.jround(edmg(e) * 0.5))
					elif e.state == "act":
						if e.t >= def.act:
							_set_state(e, "recover")
					elif e.t >= def.recover:
						_set_state(e, "idle")
						e.cd = def.cooldown

				"support":
					if e.state == "idle":
						var ally: Enemy = null
						var needy: Enemy = null
						var ally_d := INF
						var needy_d := INF
						for o in w.enemies:
							if o == e or o.dead or o.under or o.def.ai == "support" or o.boss != null:
								continue
							var d := MathX.hypot(o.x - e.x, o.y - e.y)
							if d < ally_d:
								ally_d = d
								ally = o
							if o.shield <= 0 and d < def.shieldRange and d < needy_d:
								needy_d = d
								needy = o
						if tired:
							mvx = nx * def.speed * 0.5
							mvy = ny * def.speed * 0.5
						elif dist < def.keepMin:
							mvx = -nx * def.speed
							mvy = -ny * def.speed
						elif ally != null and ally_d > 55:
							mvx = ((ally.x - e.x) / ally_d) * def.speed * 0.7
							mvy = ((ally.y - e.y) / ally_d) * def.speed * 0.7
						if e.cd <= 0 and needy != null:
							e.target_id = needy.id
							_set_state(e, "windup")
							w.emit({"type": "windup", "x": e.x, "y": e.y, "ai": def.ai})
					elif e.state == "windup":
						if e.t >= def.windup:
							_set_state(e, "act")
							for o in w.enemies:
								if o.id == e.target_id and not o.dead:
									o.shield = def.shieldAmount
									w.emit({"type": "shield", "x": e.x, "y": e.y, "tx": o.x, "ty": o.y})
									break
					elif e.state == "act":
						if e.t >= def.act:
							_set_state(e, "recover")
					elif e.t >= def.recover:
						_set_state(e, "idle")
						e.cd = def.cooldown

				"thief":
					# Ladro di Voci: punta la Voce attiva più vicina; rubata, scappa da te finché non muore.
					var chasing := false
					if e.stolen < 0:
						var best := -1
						var bd := INF
						for i in w.voices.size():
							var v: Voice = w.voices[i]
							if not v.active or v.stolen_by:
								continue
							var d := MathX.hypot(v.x - e.x, v.y - e.y)
							if d < bd:
								bd = d
								best = i
						if best >= 0:
							var v: Voice = w.voices[best]
							var bdn := bd if bd != 0 else 1.0
							mvx = ((v.x - e.x) / bdn) * def.speed
							mvy = ((v.y - e.y) / bdn) * def.speed
							e.target_id = best + 1
							if bd < def.radius + SimConst.PLAYER_R + 2:
								e.stolen = best
								v.stolen_by = e.id
								e.target_id = 0
								w.emit({"type": "steal", "x": e.x, "y": e.y, "voice": best})
							chasing = true
						else:
							e.target_id = 0
					if not chasing:
						# Messo all'angolo smette di fuggire: lo si può sempre raggiungere.
						var cornered := minf(minf(e.x - w.ax0, w.ax1 - e.x), minf(e.y - w.ay0, w.ay1 - e.y)) < 26
						if tired:
							mvx = nx * def.speed * 0.5
							mvy = ny * def.speed * 0.5
						elif not cornered and dist < (def.keepMax if e.stolen >= 0 else def.keepMin):
							mvx = -nx * def.speed * (0.95 if e.stolen >= 0 else 0.85)
							mvy = -ny * def.speed * (0.95 if e.stolen >= 0 else 0.85)
						else:
							if w.rng.combat.chance(0.01):
								e.strafe = -e.strafe
							mvx = -ny * def.speed * 0.5 * e.strafe
							mvy = nx * def.speed * 0.5 * e.strafe

				"spawner":
					if e.state == "idle":
						if tired:
							mvx = nx * def.speed
							mvy = ny * def.speed
						elif dist < def.keepMin:
							mvx = -nx * def.speed * 2
							mvy = -ny * def.speed * 2
						else:
							mvx = -ny * def.speed * e.strafe
							mvy = nx * def.speed * e.strafe
						if e.cd <= 0 and e.children < def.maxChildren:
							_set_state(e, "windup")
							w.emit({"type": "windup", "x": e.x, "y": e.y, "ai": def.ai})
					elif e.state == "windup":
						if e.t >= def.windup:
							_set_state(e, "act")
							var count := mini(int(def.summonCount), int(def.maxChildren) - e.children)
							var child: Dictionary = GameData.ENEMIES[def.summon]
							for i in count:
								var a: float = (float(i) / count) * TAU + w.rng.combat.range_f(0, 1)
								w.spawns.append({"def": child, "x": e.x + cos(a) * 16, "y": e.y + sin(a) * 16, "t": 10, "depth": 0, "parentId": e.id, "elite": null, "hpMul": 1.0})
								e.children += 1
							w.emit({"type": "summon", "x": e.x, "y": e.y})
					elif e.state == "act":
						if e.t >= def.act:
							_set_state(e, "recover")
					elif e.t >= def.recover:
						_set_state(e, "idle")
						e.cd = def.cooldown

				"diver":
					if e.state == "idle":
						# Sott'acqua: si avvicina senza poter essere colpito.
						e.under = true
						mvx = nx * def.diveSpeed
						mvy = ny * def.diveSpeed
						# In una stanza in stallo (o spinto lontano dalle correnti) riemerge comunque sotto di te.
						if e.cd <= 0 and (dist < def.range or w.room_tired):
							_set_state(e, "windup")
							e.ax = p.x
							e.ay = p.y
							EnvSys.add_hazard(w, "emerge", p.x, p.y, def.emergeRadius, int(def.windup), int(def.act), edmg(e))
					elif e.state == "windup":
						var tx = e.ax - e.x
						var ty = e.ay - e.y
						var td := MathX.hypot(tx, ty)
						if td > 1:
							var sp := minf(150, td * 60)
							mvx = (tx / td) * sp
							mvy = (ty / td) * sp
						if e.t >= def.windup:
							_set_state(e, "act")
							e.under = false
							e.x = MathX.clampf64(e.ax, w.ax0 + def.radius, w.ax1 - def.radius)
							e.y = MathX.clampf64(e.ay, w.ay0 + def.radius, w.ay1 - def.radius)
							e.px = e.x
							e.py = e.y
							w.emit({"type": "emerge", "x": e.x, "y": e.y})
					elif e.state == "act":
						if e.t >= def.act:
							_set_state(e, "recover")
					elif e.t >= def.recover:
						_set_state(e, "idle")
						e.cd = def.cooldown
						e.under = true
						w.emit({"type": "submerge", "x": e.x, "y": e.y})

				"boss":
					var mv := BossSys.update(w, e)
					mvx = mv[0]
					mvy = mv[1]

		var speed: float = w.stats.enemySpeed * (e.elite.get("speedMul", 1.0) if e.elite != null else 1.0)
		mvx *= speed
		mvy *= speed
		if e.boss == null:
			var c = EnvSys.current_at(w, e.x, e.y)
			if c != null:
				# Arpa eolia: le correnti spingono i nemici il triplo e li feriscono.
				var harsh := w.flags.has("currentsHurt")
				var k: float = def.get("currentMult", 1.0) * (3.0 if harsh else 1.0)
				mvx += c.dx * c.strength * k
				mvy += c.dy * c.strength * k
				if harsh and w.tick % 30 == 0:
					Combat.hit_enemy(w, e, {"amount": 4.0, "src": -1, "dx": c.dx, "dy": c.dy, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
		e.x += (mvx + e.vx) / 60
		e.y += (mvy + e.vy) / 60
		e.vx *= 0.86
		e.vy *= 0.86
		if e.boss != null and (e.boss.def().get("flies", false) or e.boss.def().has("heldNote")):
			# Chi vola passa sopra panche e candelabri: lo ferma solo il muro.
			e.x = MathX.clampf64(e.x, w.ax0 + def.radius, w.ax1 - def.radius)
			e.y = MathX.clampf64(e.y, w.ay0 + def.radius, w.ay1 - def.radius)
		elif def.ai != "book":  # Il libro della Confisca sta sopra il banco.
			Combat.collide_arena(w, e, def.radius)
	_separate(w)


static func _cell(v: float, n: int) -> int:
	return clampi(int(floor(v / CELL)), 0, n - 1)


static func _separate(w: World) -> void:
	if _grid.is_empty():
		_grid.resize(COLS * ROWS)
		for i in _grid.size():
			_grid[i] = []
	for c in _grid:
		c.clear()
	for e in w.enemies:
		if e.dead or e.under:
			continue
		_grid[_cell(e.y, ROWS) * COLS + _cell(e.x, COLS)].append(e)
	for e in w.enemies:
		if e.dead or e.under:
			continue
		var cx := _cell(e.x, COLS)
		var cy := _cell(e.y, ROWS)
		for gy in range(maxi(0, cy - 1), mini(ROWS - 1, cy + 1) + 1):
			for gx in range(maxi(0, cx - 1), mini(COLS - 1, cx + 1) + 1):
				for o in _grid[gy * COLS + gx]:
					if o.id <= e.id:
						continue
					var dx: float = o.x - e.x
					var dy: float = o.y - e.y
					var mn: float = e.def.radius + o.def.radius
					var d2 := dx * dx + dy * dy
					if d2 >= mn * mn:
						continue
					var d := sqrt(d2)
					var nx := dx / d if d > 0.01 else 1.0
					var ny := dy / d if d > 0.01 else 0.0
					var push := (mn - d) * 0.5
					# Il boss non si sposta: spinge via gli altri.
					var we := 0.0 if e.boss != null else (1.0 if o.boss != null else 0.5)
					e.x -= nx * push * we
					e.y -= ny * push * we
					o.x += nx * push * (1 - we)
					o.y += ny * push * (1 - we)
