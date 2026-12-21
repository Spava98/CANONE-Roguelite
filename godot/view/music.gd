class_name Music
extends RefCounted
## Musica adattiva guidata dai battiti della simulazione (porting di src/game/music.ts): non c'è una traccia
## che scorre, ogni nota nasce da un evento di gioco. Le Voci attive aggiungono l'arpeggio, i colpi suonano
## note dell'accordo corrente, quindi il combattimento è sempre intonato. `audio` è un AudioEngine (o il
## registratore di `tones()` che raccoglie le note da preparare in anticipo).

static var THEMES: Dictionary = GameData._module("music").MUSIC

var audio: Object
var _root := 50
var _triad: Array = [0, 3, 7]
var _arp := 0
var _theme: Dictionary = THEMES.navata
## Fase del boss (0 = nessun boss): dalla seconda l'arpeggio raddoppia, dalla terza il rullante batte ogni tempo.
var _boss_phase := 0


func _init(a: Object) -> void:
	audio = a


static func _f(m: float) -> float:
	return AudioEngine.midi_to_freq(m)


## Bioma corrente e fase del boss: cambiano tonalità, timbri e densità.
func set_context(biome: String, boss_phase: int) -> void:
	_theme = THEMES.get(biome, THEMES.navata)
	_boss_phase = boss_phase


func on_beat(n: int, half: bool, voices: int, intensity: int) -> void:
	var th := _theme
	var bp := _boss_phase
	if not half:
		var chord: Dictionary = th.progression[(n / 4) % th.progression.size()]
		_root = chord.root
		_triad = chord.triad
		var beat := n % 4
		audio.play("kick", 0.85 if intensity > 1 else 1.0, 1.0 if intensity > 0 else 0.55, AudioEngine.BUS_MUSIC)
		if beat == 0:
			audio.tone(_f(_root - 12), 1.7, "triangle" if th.bass == "sawtooth" else th.bass, 0.13)
			audio.tone(_f(_root), 1.9, th.pad, th.padVol)
			audio.tone(_f(_root + 7), 1.9, th.pad, th.padVol * 0.8)
			if th.get("bell", false):
				# Campana: fondamentale e parziale inarmonica, lunga coda.
				audio.tone(_f(_root + 24), 2.4, "sine", 0.05)
				audio.tone(_f(_root + 24) * 2.76, 1.6, "sine", 0.018)
			if th.get("stab", false) and intensity > 0:
				for i in _triad.size():
					audio.tone(_f(_root + 12 + _triad[i]), 0.18, "sawtooth", 0.03, i * 0.01)
		if intensity > 0 and ((th.snare as Array).has(beat) or bp >= 3):
			audio.play("snare", 1.0, 1.0, AudioEngine.BUS_MUSIC)
	elif intensity > 0:
		if th.get("hats", false) or intensity > 1:
			audio.play("hat", 1.0, 1.0, AudioEngine.BUS_MUSIC)
		# Contro il boss il basso pulsa anche in levare.
		if intensity > 1:
			audio.tone(_f(_root - 12), 0.22, th.bass, 0.05)
	# Arpeggio delle Voci; dalla seconda fase del boss suona anche in levare.
	if voices > 0 and (not half or bp >= 2):
		var step: int = _triad[_arp % 3] + 12 * ((_arp % 6) / 3)
		_arp += 1
		for v in mini(voices, 3):
			audio.tone(_f(_root + 12 + step + 12 * v), 0.16, th.arp, (0.025 if th.arp == "square" else 0.045) / (v + 1))


func hit_note(combo: int, echo: bool) -> void:
	audio.tone(_f(_root + 24 + _triad[combo % 3] + (12 if echo else 0)), 0.13, "triangle", 0.05 if echo else 0.085)


func chord_stab() -> void:
	for i in _triad.size():
		audio.tone(_f(_root + 24 + _triad[i]), 0.6, "triangle", 0.1, i * 0.035)
	audio.tone(_f(_root + 36), 0.9, "sine", 0.07, 0.1)


func fanfare() -> void:
	for i in 4:
		audio.tone(_f(_root + 24 + _triad[i % 3] + (12 if i == 3 else 0)), 0.25, "triangle", 0.08, i * 0.09)


## Registra le note invece di suonarle.
class ToneRecorder:
	var tones := {}

	func tone(freq: float, dur: float, wave: String, _vol: float, _delay := 0.0) -> void:
		tones[AudioEngine.tone_key(freq, dur, wave)] = [freq, dur, wave]

	func play(_id: String, _pitch := 1.0, _vol := 1.0, _bus := &"") -> void:
		pass


## Tutte le note che la musica può suonare ([freq, dur, wave]), da preparare in anticipo:
## ogni tema con tutte le intensità, le fasi del boss e le Voci, i colpi, gli Accordi e le fanfare.
static func tones() -> Array:
	var rec := ToneRecorder.new()
	var m := Music.new(rec)
	for biome in THEMES:
		for bp in 4:
			m.set_context(biome, bp)
			for intensity in 3:
				for n in 16:
					for half in [false, true]:
						m.on_beat(n, half, 3, intensity)
					for combo in 3:
						m.hit_note(combo, false)
						m.hit_note(combo, true)
					if n % 4 == 0:
						m.chord_stab()
						m.fanfare()
	return rec.tones.values()
