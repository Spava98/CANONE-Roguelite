class_name Combat
## Colpi, Accordi, proiettili, danni al giocatore (src/game/sim/combat.ts).
## Opzioni di un colpo (`o`): {amount, src, dx, dy, knock, hitstop, heavy, combo, kind, depth, mult?, noChord?}.


## Tiene un cerchio dentro l'arena e fuori dagli ostacoli. `o` ha campi x, y (oggetto o Dictionary).
static func collide_arena(w: World, o: Variant, r: float) -> void:
	if not w.pits.is_empty():
		EnvSys.push_out_of_pits(w, o, r)
	o.x = MathX.clampf64(o.x, w.ax0 + r, w.ax1 - r)
	o.y = MathX.clampf64(o.y, (Silenzio.TOP if w.choir else w.ay0) + r, w.ay1 - r)
	for ob in w.obstacles:
		var dx: float = o.x - ob.x
		var dy: float = o.y - ob.y
		var mn: float = r + ob.r
		var d2 := dx * dx + dy * dy
		if d2 < mn * mn:
			var d := sqrt(d2)
			if d == 0:
				d = 0.01
			o.x = ob.x + (dx / d) * mn
			o.y = ob.y + (dy / d) * mn


## Crea un proiettile: nemico per default, del giocatore con `friendly`.
static func add_shot(w: World, o: Dictionary) -> Projectile:
	var pr := Projectile.new()
	pr.x = o.x
	pr.y = o.y
	pr.px = o.x
	pr.py = o.y
	pr.vx = o.vx
	pr.vy = o.vy
	pr.r = o.get("r", 3.0)
	pr.damage = o.damage
	pr.life = int(o.get("life", 360))
	pr.bounce = o.get("bounce", false)
	pr.friendly = o.get("friendly", false)
	pr.src = o.get("src", -1)
	pr.kind = o.get("kind", "effect")
	pr.pierce = int(o.get("pierce", 0))
	pr.stick = o.get("stick", false)
	pr.burst = o.get("burst", false)
	pr.look = o.get("look", "")
	if o.get("home"):
		pr.home = o.home
		pr.home_t = int(o.get("homeT", 120))
	# I proiettili nemici risentono di Sordina di gomma e Stonatura.
	if not pr.friendly and not pr.bounce:
		pr.vx *= w.stats.enemyProjSpeed * w.rules.projSpeed
		pr.vy *= w.stats.enemyProjSpeed * w.rules.projSpeed
	w.projectiles.append(pr)
	return pr


static func _drop_notes(w: World, x: float, y: float, n: int) -> void:
	for i in n:
		var a: float = w.rng.combat.range_f(0, TAU)
		var s: float = w.rng.combat.range_f(40, 110)
		w.pickups.append({"kind": "note", "x": x, "y": y, "vx": cos(a) * s, "vy": sin(a) * s, "value": 1, "relic": null, "timbro": null, "t": 0, "dead": false})


static func _kill_enemy(w: World, e: Enemy, src: int, depth: int) -> void:
	e.dead = true
	if e.stolen >= 0:
		var v: Voice = w.voices[e.stolen] if e.stolen < w.voices.size() else null
		if v != null and v.stolen_by == e.id:
			v.stolen_by = 0
		w.emit({"type": "voiceFree", "x": e.x, "y": e.y, "voice": e.stolen})
		e.stolen = -1
	w.kills += 1
	w.room_kills += 1
	w.emit({"type": "enemyDie", "x": e.x, "y": e.y, "r": e.def.radius, "color": e.def.color, "boss": e.boss != null})
	if not e.summoned and e.def.notes > 0:
		_drop_notes(w, e.x, e.y, int(e.def.notes * (GameData.ELITE_NOTES_MULT if e.elite != null else 1.0)))
	var on_death = e.elite.get("onDeath") if e.elite != null else null
	if on_death == "split":
		for off in [-8.0, 8.0]:
			w.spawns.append({"def": e.def, "x": e.x + off, "y": e.y, "t": 6, "depth": w.depth, "parentId": 0, "elite": null, "hpMul": 0.4})
	elif on_death == "explode":
		EnvSys.add_hazard(w, "slam", e.x, e.y, 36, 40, 6, 18)
	if e.parent_id:
		for o in w.enemies:
			if o.id == e.parent_id:
				o.children = maxi(0, o.children - 1)
				break
	if e.boss != null:
		if e.boss.def().has("hall"):
			Bibliotecario.fall(w, e, e.boss, e.boss.def())
		if e.boss.def().has("thread"):
			Rilegatore.fall(w, e.boss)
		if e.boss.def().has("page"):
			Palinsesto.fall(w, e.boss)
		if e.boss.def().has("copyist"):
			Amanuense.fall(w, e.boss)
		if e.boss.def().has("index"):
			Indice.fall(w, e.boss)
		w.on_boss_death(e)
	Bus.fire(w, "kill", Bus.ctx(e.x, e.y, e, src, depth))


## Applica un colpo a un nemico. Se giocatore e Voce colpiscono lo stesso nemico entro la finestra, scatta l'Accordo.
static func hit_enemy(w: World, e: Enemy, o: Dictionary) -> void:
	if e.dead or e.under:
		return
	if e.def.id == "nota_accesa":
		PrimaVoce.struck(w, e, o.kind, o.src)
		return
	# I boss rifatti sono invulnerabili mentre cambiano fase (la trasformazione).
	if e.boss != null and e.boss.transition > 0 and e.boss.def().get("gd", false):
		return
	var st := w.stats
	var dmg: float = o.amount
	var crit := false
	var on_beat := false
	var kind: String = o.kind
	var src: int = o.src
	var direct := kind == "weapon" or kind == "dash"
	if direct:
		Trophies.struck(e)
	if kind != "status":
		dmg *= Bus.conditional_damage_mul(w, e, kind, o.heavy, src)
	if direct:
		# Sanguinamento: ogni colpo diretto infligge danno extra per cumulo.
		if e.status.bleed.stacks > 0:
			dmg += e.status.bleed.stacks * GameData.STATUSES.bleed.get("bonusOnHit", 0.0) * st.bleedDamage
		dmg *= st.damage
		if src >= 0:
			dmg *= st.echoDamage * w.rules.voiceDamage
		# Gesto muto e simili riducono il tuo danno a favore delle Voci, ma se nessuna Voce può suonare
		# o la stanza è in stallo torni a colpire tu: nessuna stanza resta senza via d'uscita.
		elif st.playerDamage >= 1 or not (w.room_tired or w.all_voices_silent()):
			dmg *= st.playerDamage
		# Ostinato rosso: colpi consecutivi sullo stesso nemico, +10% ciascuno fino a +60%.
		if src < 0 and w.flags.has("focus"):
			var p := w.player
			if p.focus_id == e.id:
				p.focus_streak = mini(6, p.focus_streak + 1)
			else:
				p.focus_id = e.id
				p.focus_streak = 0
			dmg *= 1 + 0.1 * p.focus_streak
		if o.heavy:
			dmg *= st.heavyDamage
		if o.get("mult"):
			dmg *= o.mult
		if src < 0 and kind == "weapon" and st.onBeatDamage != 1:
			var ph := w.tick % T.beat_ticks
			if mini(ph, T.beat_ticks - ph) <= 4:
				dmg *= st.onBeatDamage
				on_beat = true
		var staccato := src < 0 and w.flags.has("staccato") and w.player.move_idle >= T.beat_ticks
		if staccato or (st.critChance > 0 and w.rng.combat.chance(st.critChance)):
			dmg *= st.critMult
			crit = true
	if e.status.frail.stacks > 0:
		dmg *= 1 + e.status.frail.stacks * GameData.STATUSES.frail.get("damageTakenPerStack", 0.0)
	# Crescendo: +50% a tutti i tuoi danni finché dura.
	if kind != "status" and kind != "wave" and w.has_buff("damage"):
		dmg *= 1.5
	# Gran Bibliotecario: il sigillo nel libro, per chi non ha Voci da farsi togliere.
	if e.boss != null and kind != "wave" and Bibliotecario.sealed(e.boss):
		dmg *= 0.5
	var shield_hit := false
	if e.shield > 0:
		var absorbed := minf(e.shield, dmg)
		e.shield -= absorbed
		dmg -= absorbed
		shield_hit = true
	e.hp -= dmg
	if kind != "status":
		e.flash = T.flash_ticks
	if e.boss != null and e.boss.def().has("index"):
		Indice.struck(w, e, kind)
	if o.knock > 0:
		var kb: float = o.knock * (1 - e.def.knockResist) * T.knockback_scale
		e.vx += o.dx * kb
		e.vy += o.dy * kb
	if direct and not e.def.poise and e.state == "windup":
		e.state = "recover"
		e.t = maxi(0, int(e.def.recover) - 18)
	var kill := e.hp <= 0
	w.emit({
		"type": "hit", "x": w.voices[src].x if src >= 0 and e.hurt_w > 300 and src < w.voices.size() else e.x, "y": e.y, "dx": o.dx, "dy": o.dy, "damage": maxf(1, MathX.jround(dmg)),
		"kill": kill, "voice": src, "heavy": o.heavy, "shield": shield_hit, "combo": o.combo, "crit": crit, "kind": kind, "onBeat": on_beat,
	})
	# Fiato: si carica colpendo (meno con le Voci). Un pezzo di ferro (`dull`) non ne dà, e non fa Accordi.
	var dull: bool = e.def.has("dull")
	if direct and not dull:
		w.player.fiato = minf(100, w.player.fiato + (1.5 if src < 0 else 0.5) * st.fiatoGain)
	if o.hitstop > 0:
		var hs := int(MathX.jround((o.hitstop + (1 if kill else 0) + (1 if crit else 0)) * T.hitstop_scale))
		if hs > w.hitstop:
			w.hitstop = hs

	if kind == "weapon" and not o.get("noChord", false) and not dull:
		var slot := src + 1
		var any_voice := w.flags.has("chordAnyVoice")
		var sync := false
		for s in e.last_hit.size():
			if s == slot:
				continue
			# Senza Accordo perfetto conta solo la coppia giocatore-Voce.
			if not any_voice and slot != 0 and s != 0:
				continue
			var window: float = st.chordWindow * GameData.STATUSES.mark.get("chordWindowMul", 1.0) if e.status.mark.stacks > 0 else st.chordWindow
			if w.tick - e.last_hit[s] <= window:
				sync = true
		e.last_hit[slot] = w.tick
		if sync and w.tick - e.last_chord > 20 and not w.is_silenced(e.x, e.y):
			e.last_chord = w.tick
			trigger_chord(w, e.x, e.y, o.depth)
			EchoSys.encore(w)

	Bus.fire(w, "hit", Bus.ctx(e.x, e.y, e, src, o.depth, {"kind": kind, "heavy": o.heavy, "crit": crit}))
	if e.hp <= 0 and not e.dead:
		_kill_enemy(w, e, src, o.depth)


## Accordo: esplosione ad area centrata sul nemico colpito in sincrono.
static func trigger_chord(w: World, x: float, y: float, depth: int) -> void:
	w.chords += 1
	w.room_chords += 1
	w.player.fiato = minf(100, w.player.fiato + 6 * w.stats.fiatoGain)
	var r: float = w.stats.chordRadius
	w.emit({"type": "chord", "x": x, "y": y, "r": r})
	var hs := int(MathX.jround(6 * T.hitstop_scale))
	if hs > w.hitstop:
		w.hitstop = hs
	for e in w.enemies:
		if e.dead or e.under:
			continue
		var dx: float = e.x - x
		var dy: float = e.y - y
		var d := MathX.hypot(dx, dy)
		if HurtBox.dist(e, x, y) > r + e.def.radius:
			continue
		var nx := dx / d if d > 0.5 else 0.0
		var ny := dy / d if d > 0.5 else 0.0
		hit_enemy(w, e, {"amount": w.stats.chordDamage, "src": -1, "dx": nx, "dy": ny, "knock": 220.0, "hitstop": 0, "heavy": false, "combo": 2, "kind": "chord", "depth": depth + 1})
	Bus.fire(w, "chord", Bus.ctx(x, y, null, -1, depth, {"radius": r}))


## Il fendente da (x, y) verso `ang`, largo ±`half` e lungo `far`, tocca la zona dei colpi?
static func _in_arc(e: Enemy, x: float, y: float, ang: float, half: float, far: float) -> bool:
	if HurtBox.dist(e, x, y) > far + e.def.radius:
		return false
	var ex: float = e.x - x
	var ey: float = e.y - y
	var d := MathX.hypot(ex, ey)
	if d > 9 and absf(MathX.ang_diff(atan2(ey, ex), ang)) > half + atan2(e.def.radius, d):
		# Il centro è fuori dall'arco: vale anche il punto più vicino della zona dei colpi.
		var qx := clampf(x, e.x - e.hurt_w, e.x + e.hurt_w) - x
		var qy := clampf(y, e.y - e.hurt_up, e.y) - y
		var q := MathX.hypot(qx, qy)
		if q > 0.5 and absf(MathX.ang_diff(atan2(qy, qx), ang)) > half + atan2(e.def.radius, q):
			return false
	return true


## Test del fendente ad arco: colpisce i nemici e devia i proiettili. Ritorna quanti nemici nuovi ha colpito.
static func swing_hits(w: World, x: float, y: float, dx: float, dy: float, s: Dictionary, hit_set: Dictionary, src: int, combo: int, heavy: bool, mult: float) -> int:
	var ang := atan2(dy, dx)
	var half: float = s.arc / 2
	var hits := 0
	var note := GoldNote.target(w, src)
	if note != null and _in_arc(note, x, y, ang, half, s.range):
		GoldNote.struck(w)
	for e in w.enemies:
		if e.dead or e.under or hit_set.has(e.id):
			continue
		if not _in_arc(e, x, y, ang, half, s.range):
			continue
		var ex: float = e.x - x
		var ey: float = e.y - y
		var d := MathX.hypot(ex, ey)
		hit_set[e.id] = true
		hits += 1
		# Contraccolpo: metà direzione del colpo, metà radiale.
		var kx := dx + (ex / d if d > 0.5 else dx)
		var ky := dy + (ey / d if d > 0.5 else dy)
		var km := MathX.hypot(kx, ky)
		if km == 0:
			km = 1
		kx /= km
		ky /= km
		hit_enemy(w, e, {"amount": s.damage, "src": src, "dx": kx, "dy": ky, "knock": s.knockback, "hitstop": s.hitstop, "heavy": heavy, "combo": combo, "kind": "weapon", "depth": 0, "mult": mult})
	var reflect := w.flags.has("reflectProjectiles")
	for pr in w.projectiles:
		if pr.dead or pr.friendly:
			continue
		var ex: float = pr.x - x
		var ey: float = pr.y - y
		var d := MathX.hypot(ex, ey)
		if d > s.range + pr.r:
			continue
		if d > 9 and absf(MathX.ang_diff(atan2(ey, ex), ang)) > half:
			continue
		if reflect:
			var sp := maxf(170, MathX.hypot(pr.vx, pr.vy) * 1.6)
			pr.vx = dx * sp
			pr.vy = dy * sp
			pr.friendly = true
			pr.src = src
			pr.kind = "reflect"
			pr.pierce = 0
			pr.damage = GameData.DIFFICULTY.reflectDamage
			pr.life = 150
			w.emit({"type": "projHit", "x": pr.x, "y": pr.y, "deflect": true, "reflect": true})
		else:
			pr.dead = true
			w.emit({"type": "projHit", "x": pr.x, "y": pr.y, "deflect": true, "reflect": false})
	return hits


## Lo scatto colpisce i nemici attraversati (Fiammata, Glissando, Moto perpetuo, Battaglio: si sommano). Vale anche per le Voci.
static func dash_strike_at(w: World, x: float, y: float, dx: float, dy: float, hit_set: Dictionary, src: int) -> void:
	var ds = w.dash_strike
	if ds == null:
		return
	for e in w.enemies:
		if e.dead or e.under or hit_set.has(e.id):
			continue
		if HurtBox.dist(e, x, y) > e.def.radius + SimConst.PLAYER_R + 4:
			continue
		hit_set[e.id] = true
		hit_enemy(w, e, {"amount": ds.damage, "src": src, "dx": dx, "dy": dy, "knock": 140.0, "hitstop": 2, "heavy": false, "combo": 0, "kind": "dash", "depth": 0})
		Bus.run_effects(w, ds.effects, Bus.ctx(e.x, e.y, e, src, 0), ds.power)


## Ferisce il giocatore. 0 = mancato (i-frame, scatto), 1 = ferito, 2 = parato (Diapason).
static func hurt_player(w: World, amount: float, dx: float, dy: float, attacker: Enemy = null) -> int:
	var p := w.player
	if w.phase != "room" or w.stress or p.state == "dash" or p.invuln > 0:
		return 0
	if p.ws.parry > 0:
		p.ws.parry = 0
		p.next_mult *= 2
		p.invuln = 12
		p.fiato = minf(100, p.fiato + 20 * w.stats.fiatoGain)
		w.emit({"type": "parry", "x": p.x, "y": p.y})
		var hs := int(MathX.jround(5 * T.hitstop_scale))
		if hs > w.hitstop:
			w.hitstop = hs
		if attacker != null and not attacker.dead and attacker.boss == null:
			attacker.state = "recover"
			attacker.t = 0
			attacker.vx -= dx * 220 * (1 - attacker.def.knockResist)
			attacker.vy -= dy * 220 * (1 - attacker.def.knockResist)
		Bus.fire(w, "parry", Bus.ctx(p.x, p.y, attacker, -1, 0))
		return 2
	# I danni subiti crescono con il bioma, pericoli della stanza compresi (docs/plan/bilanciamento-stanze.md).
	var by_biome: Array = GameData.DIFFICULTY.damageByBiome
	var biome_mul := float(by_biome[clampi(w.biome_index, 0, by_biome.size() - 1)])
	var dmg := maxf(1, MathX.jround(amount * biome_mul * w.rules.enemyDamage * w.stats.damageTaken) - w.stats.damageFlat)
	if w.mercy:
		dmg = clampf(dmg, 0, p.hp - 1)
	p.hp -= dmg
	Hidden.hurt(w)
	if attacker != null:
		w.last_damage_by = attacker.def.id
	elif w.boss != null and not w.boss.dead:
		w.last_damage_by = w.boss.def.id
	p.invuln = maxi(6, int(MathX.jround(T.hurt_invuln_ticks * w.rules.invuln)))
	p.blink = p.invuln
	if not w.flags.has("immovable"):
		p.vx += dx * 230
		p.vy += dy * 230
	w.emit({"type": "hurt", "x": p.x, "y": p.y, "damage": dmg})
	var hs := int(MathX.jround(6 * T.hitstop_scale))
	if hs > w.hitstop:
		w.hitstop = hs
	Bus.fire(w, "damageTaken", Bus.ctx(p.x, p.y, attacker, -1, 0))
	if p.hp <= 0:
		p.hp = 0
		w.phase = "dead"
		w.emit({"type": "death", "x": p.x, "y": p.y})
	return 1


## Cura. `rest`: riposo (fontana, cambio di bioma, Da capo), che arriva anche a chi non può curarsi in combattimento.
static func heal_player(w: World, amount: float, rest := false) -> void:
	if w.flags.has("noHeal") and not rest:
		return
	var p := w.player
	var before := p.hp
	p.hp = minf(p.max_hp, p.hp + MathX.jround(amount * w.rules.heal))
	if p.hp > before:
		w.emit({"type": "heal", "x": p.x, "y": p.y, "amount": p.hp - before})


static func add_notes(w: World, base: float) -> void:
	var gain: float = w.stats.notesGain
	if gain <= 0:
		return
	w.notes += int(maxf(1, MathX.jround(base * gain)))
