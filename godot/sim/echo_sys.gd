class_name EchoSys
## Le Voci ripetono le azioni registrate del giocatore con un ritardo, come in un canone (src/game/echo/echo.ts).

## Azioni che contano come "la Voce agisce" per gli effetti (non le chiusure).
const ACTING := {"swing": true, "shoot": true, "strike": true, "beamOn": true, "detonate": true, "battuta": true}


## Ritardo in tick della Voce i-esima: ogni Voce successiva entra più tardi.
static func voice_delay(index: int, beats: float = T.echo_delay_beats) -> int:
	return int((beats + index * T.echo_stagger_beats) * T.beat_ticks)


static func update_voices(w: World) -> void:
	var impl := WeaponImpl.of(w.weapon.id)
	var mirror_flag := w.flags.has("echoMirror")
	var flip_flag := w.flags.has("echoFlip")
	var unison := w.has_buff("unison")
	if w.gold_answer:
		answer(w)
	for i in w.voices.size():
		var v: Voice = w.voices[i]
		if v.stolen_by:
			if v.active:
				impl.cancel(w, v)
			v.active = false
			continue
		# Unisono: per qualche battito le Voci ti seguono quasi senza ritardo.
		var delay := 2 + i * 2 if unison else voice_delay(i, w.stats.echoDelayBeats)
		var f := w.rec.at(w.tick - delay)
		if f == null:
			if v.active:
				impl.cancel(w, v)
			v.active = false
			continue
		# Specchio d'acqua: la prima Voce si muove riflessa rispetto all'asse verticale della stanza.
		var mirror := i == 0 and mirror_flag
		var sx := -1 if mirror else 1
		var x := MathX.clampf64(2 * w.cx - f.x, w.ax0 + SimConst.PLAYER_R, w.ax1 - SimConst.PLAYER_R) if mirror else f.x
		# Canone inverso: la seconda Voce è capovolta rispetto all'asse orizzontale della stanza.
		var flip := i == 1 and flip_flag
		var sy := -1 if flip else 1
		var y := MathX.clampf64(2 * w.cy - f.y, w.ay0 + SimConst.PLAYER_R, w.ay1 - SimConst.PLAYER_R) if flip else f.y
		if v.active:
			v.px = v.x
			v.py = v.y
		else:
			v.px = x
			v.py = y
			v.ws = WeaponState.new()
		v.active = true
		v.x = x
		v.y = y
		v.face = f.face * sx
		v.aim_x = f.aim_x * sx
		v.aim_y = f.aim_y * sy
		v.dashing = f.dashing
		v.ws.charge = f.charge
		v.ws.charging = f.charging
		# Biblioteca Muta: nel silenzio la Voce ti segue ma non suona.
		var muted := w.is_silenced(x, y) or w.tick < w.sewn_until or w.tick < v.faded or Indice.mutes(w, x, y)
		if muted and not v.muted:
			impl.cancel(w, v)
		v.muted = muted
		if muted:
			continue
		if w.encores.has(f.tick):
			_book(w, i, f, x, y, sx, sy, T.beat_ticks)
		if f.has_start:
			var s := f.start
			if s.kind == "cancel":
				impl.cancel(w, v)
			else:
				var dx: float = s.dx * sx
				var dy: float = s.dy * sy
				if w.voices_aim:
					# La Muta: la Voce punta da sola il nemico più vicino.
					var best := INF
					for e in w.enemies:
						if e.dead or e.under:
							continue
						var d := MathX.hypot(e.x - x, e.y - y)
						if d < best and d > 0:
							best = d
							dx = (e.x - x) / d
							dy = (e.y - y) / d
					v.aim_x = dx
					v.aim_y = dy
				impl.start(w, v, WeaponImpl.action(s.kind, dx, dy, s.value))
				Hidden.voice_blow(w, s.kind, x, y)
				if ACTING.has(s.kind):
					Bus.fire(w, "echoAct", Bus.ctx(x, y, null, i, 0))
		if f.dash_start:
			v.dash_hit.clear()
			w.emit({"type": "dash", "x": x, "y": y, "dx": v.aim_x, "dy": v.aim_y, "voice": i})
			Bus.fire(w, "echoDash", Bus.ctx(x, y, null, i, 0))
		if f.dashing and w.dash_strike != null:
			Combat.dash_strike_at(w, x, y, v.aim_x, v.aim_y, v.dash_hit, i)
		impl.tick(w, v)
	_play_encores(w)


# ─── Il bis (Nastro della festa) ────────────────────────────────────────

## Il bis arriva un battito dopo la ripetizione normale, e non dura più di così.
const ENCORE_LIFE := 45


## Un tuo Accordo: il colpo che l'ha fatto verrà ripetuto due volte da ogni Voce. Ogni colpo una volta sola, così un Accordo
## nato da un bis non ne chiama altri. Col raggio acceso il colpo è il battito di adesso.
static func encore(w: World) -> void:
	if not w.flags.has("encore"):
		return
	var t: int = w.tick if w.player.ws.beam else w.last_blow
	if t < 0 or w.encores.has(t):
		return
	w.encores.append(t)
	if w.encores.size() > 32:
		w.encores.pop_front()


## Colpita la nota d'oro (sim/gold_note.gd): ogni Voce rifà subito, senza carica, il colpo che l'ha presa, verso il nemico più vicino. Il solito canone resta.
static func answer(w: World) -> void:
	w.gold_answer = false
	var f := w.rec.at(w.tick if w.player.ws.beam else w.last_blow)
	if f == null:
		return
	for i in w.voices.size():
		_book(w, i, f, f.x, f.y, 1, 1, 0, GoldNote.BOOST)


## Il colpo di `f` rifatto dalla Voce `i` fra `wait` tick: si segna dove e verso dove.
static func _book(w: World, i: int, f: Recorder.RecFrame, x: float, y: float, sx: int, sy: int, wait: int, boost := 1.0) -> void:
	var g := Voice.new(i)
	g.x = x
	g.y = y
	g.px = x
	g.py = y
	g.face = f.face * sx
	g.boost = boost
	g.aim_x = (f.start.dx if f.has_start else f.aim_x) * sx
	g.aim_y = (f.start.dy if f.has_start else f.aim_y) * sy
	# Chi risponde alla nota d'oro mira il nemico più vicino: tu hai mirato la nota.
	if w.voices_aim or wait == 0:
		var e := Bus.nearest_enemy(w, x, y, 9999.0, null)
		if e != null:
			var d := maxf(0.01, MathX.hypot(e.x - x, e.y - y))
			g.aim_x = (e.x - x) / d
			g.aim_y = (e.y - y) / d
	w.encore_voices.append({"at": w.tick + wait, "now": wait == 0, "voice": g, "kind": f.start.kind if f.has_start else "beamOn", "value": f.start.value if f.has_start else 0.0})


static func _play_encores(w: World) -> void:
	if w.encore_voices.is_empty():
		return
	var impl := WeaponImpl.of(w.weapon.id)
	for q in w.encore_voices:
		var g: Voice = q.voice
		var t: int = w.tick - int(q.at)
		if t < 0:
			continue
		if g.src >= w.voices.size() or w.voices[g.src].stolen_by or w.voices[g.src].muted or w.is_silenced(g.x, g.y):
			impl.cancel(w, g)
			q.at = -ENCORE_LIFE * 2
			continue
		if t == 0:
			g.active = true
			impl.start(w, g, WeaponImpl.action(q.kind, g.aim_x, g.aim_y, q.value))
			if q.now:
				impl.hasten(w, g)
			w.emit({"type": "encore", "x": g.x, "y": g.y, "voice": g.src})
		impl.tick(w, g)
		# Del raggio si ripete un solo battito.
		if g.ws.beam and w.tick % T.beat_ticks == 0:
			impl.cancel(w, g)
	w.encore_voices = w.encore_voices.filter(func(q): return w.tick - int(q.at) < ENCORE_LIFE)
