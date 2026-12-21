extends TestCase
## G5: audio. Il sintetizzatore rispetta gli strati di sfx.json (durata, volume, intonazione, glissati),
## il mixer ha i suoi canali, la cache si riempie, e una run vera fa suonare effetti e musica attraverso Fx
## come fx.ts (con un AudioEngine spia che registra invece di suonare).


## Passaggi per lo zero in salita: misura la frequenza di un'onda.
static func _crossings(s: PackedFloat32Array, from: int, to: int) -> int:
	var n := 0
	for i in range(maxi(1, from), to):
		if s[i - 1] < 0.0 and s[i] >= 0.0:
			n += 1
	return n


static func _peak(s: PackedFloat32Array, from := 0, to := -1) -> float:
	var p := 0.0
	for i in range(from, s.size() if to < 0 else to):
		p = maxf(p, absf(s[i]))
	return p


func test_ogni_effetto_si_sintetizza() -> void:
	for id in AudioEngine.SFX:
		var layers: Array = AudioEngine.SFX[id]
		var s := Synth.render(layers)
		var total := 0.0
		var vol := 0.0
		for l in layers:
			total = maxf(total, float(l.get("delay", 0.0)) + float(l.dur) + 0.02)
			vol += float(l.vol)
		check_eq(s.size(), ceili(total * Synth.RATE), "%s: durata" % id)
		var peak := _peak(s)
		check(peak > 0.005, "%s: si sente (picco %.4f)" % [id, peak])
		check(peak <= vol * 1.6 + 0.01, "%s: non supera il volume degli strati (picco %.3f, volumi %.3f)" % [id, peak, vol])
		check(not is_nan(peak) and not is_inf(peak), "%s: campioni validi" % id)


func test_intonazione_e_inviluppo() -> void:
	# Nota della musica: un La a 440 Hz per mezzo secondo.
	var s := Synth.tone(440.0, 0.5, "sine")
	var f := _crossings(s, 0, Synth.RATE / 4) * 4.0
	check(absf(f - 440.0) <= 8.0, "frequenza 440 Hz (misurata %.0f)" % f)
	check(_peak(s, 0, 2000) > 0.8, "attacco pieno")
	check(_peak(s, roundi(0.45 * Synth.RATE)) < 0.01, "coda spenta alla fine")
	# Intonazione dell'effetto: un'ottava sopra, il doppio dei passaggi.
	var note: Array = AudioEngine.SFX.note
	var base := _crossings(Synth.render(note), 0, 2000)
	var up := _crossings(Synth.render(note, 2.0), 0, 2000)
	check(absf(up - base * 2) <= 2, "pitch 2 = ottava sopra (%d contro %d)" % [up, base])
	# Glissato esponenziale: windup sale da 700 a 940 Hz.
	var w := Synth.render(AudioEngine.SFX.windup)
	var q := roundi(0.09 * Synth.RATE / 4)
	var first := _crossings(w, 0, q)
	var last := _crossings(w, 3 * q, 4 * q)
	check(last > first, "il glissato sale (%d → %d passaggi)" % [first, last])
	# Strati in ritardo: relic ha la terza nota dopo 0,16 s.
	var r := Synth.render(AudioEngine.SFX.relic)
	check(_peak(r, roundi(0.165 * Synth.RATE), roundi(0.2 * Synth.RATE)) > 0.05, "strato in ritardo presente")


func test_mixer_e_cache() -> void:
	var a := AudioEngine.new()
	tree.root.add_child(a)
	var mix := AudioServer.get_bus_index(AudioEngine.BUS_MIX)
	var mus := AudioServer.get_bus_index(AudioEngine.BUS_MUSIC)
	var sfx := AudioServer.get_bus_index(AudioEngine.BUS_SFX)
	check(mix > 0 and mus > 0 and sfx > 0, "canali Mix, Musica, Effetti")
	check_eq(AudioServer.get_bus_send(mus), AudioEngine.BUS_MIX, "la musica va nel Mix")
	check_eq(AudioServer.get_bus_send(sfx), AudioEngine.BUS_MIX, "gli effetti vanno nel Mix")
	check_eq(AudioServer.get_bus_send(mix), &"Master", "il Mix va nel Master")
	check(AudioServer.get_bus_effect(0, 0) is AudioEffectCompressor, "compressore sul Master")
	a.apply(0.5, 0.25, 1.0, false)
	check(absf(AudioServer.get_bus_volume_db(mix) - linear_to_db(0.5)) < 0.01, "volume generale")
	check(absf(AudioServer.get_bus_volume_db(mus) - linear_to_db(0.25)) < 0.01, "volume della musica")
	check(not AudioServer.is_bus_mute(0), "audio acceso")
	a.apply(0.5, 0.25, 1.0, true)
	check(AudioServer.is_bus_mute(0), "audio spento")
	a.apply(0.7, 1.0, 1.0, false)
	check_eq(AudioEngine.pitch_step(1.0), 0, "intonazione 1")
	check_eq(AudioEngine.pitch_step(2.0), 24, "un'ottava = 24 passi")
	# Un effetto non pronto si prepara; poi suona.
	a.play("coins", 1.0)
	a.flush()
	check(a.is_ready(AudioEngine.sfx_key("coins", 0)), "effetto in cache")
	a._last_play.clear()
	a.play("coins", 1.0)
	var playing := 0
	for p in a._players[AudioEngine.BUS_SFX]:
		if p.playing:
			playing += 1
	check_eq(playing, 1, "un player suona")
	a.play("coins", 1.0)
	playing = 0
	for p in a._players[AudioEngine.BUS_SFX]:
		if p.playing:
			playing += 1
	check_eq(playing, 1, "lo stesso effetto entro 25 ms non riparte")
	a.tone(440.0, 0.3, "sine", 0.1)
	a.flush()
	check(a.is_ready(AudioEngine.tone_key(440.0, 0.3, "sine")), "nota in cache")
	tree.root.remove_child(a)
	a.free()


func test_note_della_musica_preparate() -> void:
	var tones := Music.tones()
	check(tones.size() > 50, "note da preparare: %d" % tones.size())
	var keys := {}
	for t in tones:
		keys[AudioEngine.tone_key(t[0], t[1], t[2])] = true
	# Ogni nota suonata in gioco è tra quelle preparate.
	var spy := Spy.new()
	var m := Music.new(spy)
	for biome in Music.THEMES:
		m.set_context(biome, 2)
		for n in 9:
			m.on_beat(n, n % 2 == 1, 2, 1)
			m.hit_note(n, n % 2 == 0)
	var missing := spy.tones.filter(func(t): return not keys.has(AudioEngine.tone_key(t[0], t[1], t[2])))
	check(missing.is_empty(), "note non preparate: %s" % str(missing.slice(0, 3)))
	spy.free()


## Registra suoni e note invece di suonarli.
class Spy extends AudioEngine:
	var sounds: Array = []
	var tones: Array = []

	func play(id: String, pitch := 1.0, vol := 1.0, bus := BUS_SFX) -> void:
		sounds.append([id, pitch, vol, bus])

	func tone(freq: float, dur: float, wave: String, vol: float, delay := 0.0) -> void:
		tones.append([freq, dur, wave, vol, delay])


func test_una_run_suona_come_fx_ts() -> void:
	var w := World.new("SUONI", {"weapon": "diapason"})
	var fx := Fx.new()
	var spy := Spy.new()
	fx.audio = spy
	fx.music = Music.new(spy)
	var bot := Bot.new()
	for i in 3000:
		w.step(bot.input(w))
		fx.consume(w)
		w.events.clear()
		fx.update(1.0 / 60.0, w)
		if w.phase == "dead":
			break
	var ids := {}
	for s in spy.sounds:
		ids[s[0]] = true
		check(AudioEngine.SFX.has(s[0]), "effetto esistente: %s" % s[0])
	for id in ["kick", "swing", "hit", "kill", "dash"]:
		check(ids.has(id), "si sente «%s»" % id)
	check(spy.tones.size() > 20, "la musica suona (%d note)" % spy.tones.size())
	# La batteria va sul canale della musica, gli effetti sul loro.
	for s in spy.sounds:
		if s[0] in ["kick", "snare", "hat"]:
			check_eq(s[3], AudioEngine.BUS_MUSIC, "%s sul canale Musica" % s[0])
		elif s[3] != AudioEngine.BUS_SFX:
			check(false, "%s sul canale Effetti" % s[0])
	spy.free()
