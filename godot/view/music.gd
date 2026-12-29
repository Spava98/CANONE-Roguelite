class_name Music
extends RefCounted
## Musica guidata dai battiti della simulazione. Ogni livello ha il suo brano (art/audio/levels_music.py), tagliato a battiti:
## a ogni battito del gioco parte il pezzo che gli spetta, così la musica resta a tempo anche quando i colpi fermano l'azione.
## Nel Silenzio non c'è musica: batte solo il cuore di chi gioca (`silent`), e si sentono i suoi colpi e i suoi Accordi.
## Tre strati: fondo sempre, lotta coi nemici in stanza, boss. Sopra restano le note nate dal gioco (porting di src/game/music.ts):
## le Voci attive aggiungono l'arpeggio, i colpi suonano note dell'accordo corrente, quindi il combattimento è sempre intonato.
## `audio` è un AudioEngine (o il registratore di `tones()` che raccoglie le note da preparare in anticipo).

static var THEMES: Dictionary = GameData._module("music").MUSIC
static var TRACKS: Dictionary = GameData._module("music_gd").TRACKS
const LAYERS := ["fondo", "lotta", "boss"]
const PAUSE_VOL := 0.5   # in pausa e nelle scelte il gioco non batte: il fondo va avanti da solo, più piano

var audio: Object
var _root := 50
var _triad: Array = [0, 3, 7]
var _arp := 0
var _biome := "navata"
var _theme: Dictionary = THEMES.navata
var _track: Dictionary = TRACKS.navata
## Battito del brano; −1 prima di cominciare.
var _pos := -1
## Secondi dall'ultimo battito suonato, mentre il gioco è fermo.
var _wait := 0.0
var _last_n := -100
## Fase del boss (0 = nessun boss): dalla seconda l'arpeggio raddoppia, dalla terza il rullante batte ogni tempo.
var _boss_phase := 0

static var _streams := {}   # livello → i pezzi del suo brano


func _init(a: Object) -> void:
	audio = a


## I pezzi del brano di un livello, caricati la prima volta che servono (all'avvio li prepara App).
static func pieces(biome: String) -> Array:
	if not _streams.has(biome):
		var bytes := FileAccess.get_file_as_bytes("res://assets/audio/music_%s.bank" % biome)
		_streams[biome] = TRACKS[biome].spans.map(func(s): return AudioStreamOggVorbis.load_from_buffer(bytes.slice(int(s[0]), int(s[0] + s[1]))))
	return _streams[biome]


static func _f(m: float) -> float:
	return AudioEngine.midi_to_freq(m)


## Bioma corrente e fase del boss: cambiano brano, timbri e densità.
func set_context(biome: String, boss_phase: int) -> void:
	_boss_phase = boss_phase
	if biome == _biome or not TRACKS.has(biome):
		return
	_biome = biome
	_theme = THEMES[biome]
	_track = TRACKS[biome]
	_pos = -1


## Avanza di un battito e fa partire i pezzi degli strati accesi. `n`: il battito del gioco, per tenere insieme le misure
## (dopo una pausa si salta al prossimo battito che ha lo stesso posto nella misura).
func _advance(n: int, layers: int, vol: float) -> void:
	var length: int = _track.clips.fondo.size()
	_pos = (_pos + 1 + posmod(n - _pos - 1, 4)) % length
	var chord: Dictionary = _track.progression[_pos / 4]
	_root = chord.root
	_triad = chord.triad
	for i in layers:
		var clip = _track.clips[LAYERS[i]][_pos]
		if clip != null:
			audio.play_clip(pieces(_biome)[clip], float(_track.gain) * vol)


## Il gioco è fermo (pausa, scelte): il fondo continua col suo passo.
func idle(delta: float) -> void:
	_wait += delta
	if _wait >= T.beat_ticks / 60.0:
		_wait = fmod(_wait, T.beat_ticks / 60.0)
		_advance(_pos + 1, 1, PAUSE_VOL)


## Vero se il gioco stava suonando: in certi momenti dei boss la musica tace apposta, e lì tace anche la pausa.
func was_playing(tick: int) -> bool:
	return tick - _last_n * T.beat_ticks <= T.beat_ticks + 5


func on_beat(n: int, half: bool, voices: int, intensity: int) -> void:
	var th := _theme
	var bp := _boss_phase
	if not half:
		_wait = 0.0
		_last_n = n
		_advance(n, intensity + 1, 1.0)
		if _track.silent:
			return
		audio.play("kick", 0.85 if intensity > 1 else 1.0, 0.7 if intensity > 0 else 0.35, AudioEngine.BUS_MUSIC)
		if intensity > 0 and bp >= 3:
			audio.play("snare", 1.0, 0.8, AudioEngine.BUS_MUSIC)
	# Arpeggio delle Voci; dalla seconda fase del boss suona anche in levare.
	if voices > 0 and (not half or bp >= 2) and not _track.silent:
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


## Stanza pulita o partita vinta (`won`): nel Silenzio torna la musica solo quando lo batti.
func fanfare(won := false) -> void:
	if _track.silent and not won:
		return
	for i in 4:
		audio.tone(_f(_root + 24 + _triad[i % 3] + (12 if i == 3 else 0)), 0.25, "triangle", 0.08, i * 0.09)


## Registra le note invece di suonarle.
class ToneRecorder:
	var tones := {}

	func tone(freq: float, dur: float, wave: String, _vol: float, _delay := 0.0) -> void:
		tones[AudioEngine.tone_key(freq, dur, wave)] = [freq, dur, wave]

	func play(_id: String, _pitch := 1.0, _vol := 1.0, _bus := &"") -> void:
		pass

	func play_clip(_stream: AudioStream, _vol: float) -> void:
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
				for n in TRACKS[biome].clips.fondo.size():
					for half in [false, true]:
						m.on_beat(n, half, 3, intensity)
					for combo in 3:
						m.hit_note(combo, false)
						m.hit_note(combo, true)
					if n % 4 == 0:
						m.chord_stab()
						m.fanfare(true)
	return rec.tones.values()
