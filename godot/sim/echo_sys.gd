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
		var x := MathX.clampf64(2 * SimConst.CENTER_X - f.x, SimConst.ARENA_X0 + SimConst.PLAYER_R, SimConst.ARENA_X1 - SimConst.PLAYER_R) if mirror else f.x
		# Canone inverso: la seconda Voce è capovolta rispetto all'asse orizzontale della stanza.
		var flip := i == 1 and flip_flag
		var sy := -1 if flip else 1
		var y := MathX.clampf64(2 * SimConst.CENTER_Y - f.y, SimConst.ARENA_Y0 + SimConst.PLAYER_R, SimConst.ARENA_Y1 - SimConst.PLAYER_R) if flip else f.y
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
		var muted := w.is_silenced(x, y)
		if muted and not v.muted:
			impl.cancel(w, v)
		v.muted = muted
		if muted:
			continue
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
				if ACTING.has(s.kind):
					Bus.fire(w, "echoAct", Bus.ctx(x, y, null, i, 0))
		if f.dash_start:
			v.dash_hit.clear()
			w.emit({"type": "dash", "x": x, "y": y, "dx": v.aim_x, "dy": v.aim_y, "voice": i})
			Bus.fire(w, "echoDash", Bus.ctx(x, y, null, i, 0))
		if f.dashing and w.dash_strike != null:
			Combat.dash_strike_at(w, x, y, v.aim_x, v.aim_y, v.dash_hit, i)
		impl.tick(w, v)
