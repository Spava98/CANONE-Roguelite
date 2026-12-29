class_name AudioEngine
extends Node
## Audio del gioco (porting di src/engine/audio.ts) sul mixer di Godot: i canali Musica ed Effetti vanno
## in Mix (il volume generale delle Opzioni), che va nel Master con il compressore della versione browser.
## Gli effetti sono sintetizzati (Synth) una volta sola e tenuti in cache: lo fa un thread in sottofondo,
## partendo da tutti gli effetti e dalle note della musica (prewarm), così in gioco non si calcola niente.
## Se un suono non è ancora pronto: un effetto suona la versione a intonazione 1 accelerata, una nota salta.

const BUS_MIX := &"Mix"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"Sfx"
const VOICES := 32
## Pezzi di musica insieme: tre strati, code fino a quasi cinque secondi, un battito ogni mezzo secondo.
const CLIPS := 32
## Lo stesso effetto non riparte prima di 25 ms (come la versione browser).
const RETRIGGER_MS := 25

static var SFX: Dictionary = GameData._module("sfx").SFX

var muted := false
## Brano registrato (la schermata iniziale): un player a parte sul canale Musica.
var _track: AudioStreamPlayer
var _track_tween: Tween
## Chi suona i pezzi dei brani dei livelli.
var _clip_players: Array[AudioStreamPlayer] = []
var _players := {}
var _next := {}
var _cache := {}
var _last_play := {}
## Note con ritardo: [ms, stream, volume].
var _scheduled: Array = []
var _mutex := Mutex.new()
var _jobs: Array = []
var _done: Array = []
var _queued := {}
var _working := false
var _task := -1


static func midi_to_freq(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)


func _ready() -> void:
	setup_buses()
	for bus in [BUS_MUSIC, BUS_SFX]:
		var list := []
		for i in VOICES:
			var p := AudioStreamPlayer.new()
			p.bus = bus
			add_child(p)
			list.append(p)
		_players[bus] = list
		_next[bus] = 0
	for i in CLIPS:
		var p := AudioStreamPlayer.new()
		p.bus = BUS_MUSIC
		add_child(p)
		_clip_players.append(p)
	_track = AudioStreamPlayer.new()
	_track.bus = BUS_MUSIC
	add_child(_track)


## Canali Mix, Musica ed Effetti e compressore sul Master (una volta sola: il layout è dell'intero gioco).
static func setup_buses() -> void:
	if AudioServer.get_bus_index(BUS_MIX) >= 0:
		return
	for name in [BUS_MIX, BUS_MUSIC, BUS_SFX]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, &"Master" if name == BUS_MIX else BUS_MIX)
	var comp := AudioEffectCompressor.new()
	comp.threshold = -14.0
	comp.ratio = 6.0
	AudioServer.add_bus_effect(0, comp)


## Volumi delle Opzioni (0–1): generale, musica, effetti, e audio spento.
func apply(volume: float, music: float, sfx: float, mute: bool) -> void:
	muted = mute
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_MIX), linear_to_db(maxf(0.0001, volume)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_MUSIC), linear_to_db(maxf(0.0001, music)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_SFX), linear_to_db(maxf(0.0001, sfx)))
	AudioServer.set_bus_mute(0, mute)


# ─── Suonare ───────────────────────────────────────────────────────────

## Intonazione a passi di 1/24 d'ottava: abbastanza fine da non sentirsi, pochi suoni da tenere.
static func pitch_step(pitch: float) -> int:
	return roundi(log(maxf(pitch, 0.01)) / log(2.0) * 24.0)


static func sfx_key(id: String, step: int) -> String:
	return "%s@%d" % [id, step]


static func tone_key(freq: float, dur: float, wave: String) -> String:
	return "%s:%d:%d" % [wave, roundi(freq * 10), roundi(dur * 100)]


## Effetto di data/json/sfx.json, come AudioEngine.play: intonazione, volume, canale.
func play(id: String, pitch := 1.0, vol := 1.0, bus := BUS_SFX) -> void:
	if muted or not SFX.has(id):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_play.get(id, -1000)) < RETRIGGER_MS:
		return
	_last_play[id] = now
	var step := pitch_step(pitch)
	var key := sfx_key(id, step)
	var stream: AudioStreamWAV = _cache.get(key)
	var scale := 1.0
	if stream == null:
		request_sfx(id, step)
		stream = _cache.get(sfx_key(id, 0))
		scale = pow(2.0, step / 24.0)
	if stream != null:
		_start(bus, stream, vol, scale)


## Nota della musica, come AudioEngine.tone: sul canale Musica, con un eventuale ritardo in secondi.
func tone(freq: float, dur: float, wave: String, vol: float, delay := 0.0) -> void:
	if muted:
		return
	var key := tone_key(freq, dur, wave)
	var stream: AudioStreamWAV = _cache.get(key)
	if stream == null:
		request_tone(freq, dur, wave)
		return
	if delay > 0.001:
		_scheduled.append([Time.get_ticks_msec() + roundi(delay * 1000), stream, vol])
	else:
		_start(BUS_MUSIC, stream, vol, 1.0)


## Brano registrato in ciclo sul canale Musica, con dissolvenza in entrata.
## Se sta già suonando non riparte: va solo al nuovo volume.
func play_track(stream: AudioStream, level := 1.0, fade := 1.5) -> void:
	if _track.playing and _track.stream == stream:
		_fade_track(level, fade)
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_track.stream = stream
	_track.volume_linear = 0.0
	_track.play()
	_fade_track(level, fade)


## Sfuma il brano e lo ferma (niente se non sta suonando).
func stop_track(fade := 1.5) -> void:
	if _track.playing:
		_fade_track(0.0, fade)
		_track_tween.tween_callback(_track.stop)


func track_playing() -> bool:
	return _track.playing


func _fade_track(to: float, secs: float) -> void:
	if _track_tween != null:
		_track_tween.kill()
	_track_tween = create_tween()
	_track_tween.tween_property(_track, "volume_linear", to, secs)


## Un pezzo del brano di un livello.
func play_clip(stream: AudioStream, vol: float) -> void:
	if muted:
		return
	# Tutti occupati: si riprende quello partito da più tempo, che ormai è solo coda.
	var p := _clip_players[0]
	for cand in _clip_players:
		if not cand.playing:
			p = cand
			break
		if cand.get_playback_position() > p.get_playback_position():
			p = cand
	p.stream = stream
	p.volume_linear = vol
	p.play()


## Effetto registrato (non sintetizzato) sul canale Effetti.
func play_stream(stream: AudioStream, vol := 1.0) -> void:
	_start(BUS_SFX, stream, vol, 1.0)


func _start(bus: StringName, stream: AudioStream, vol: float, scale: float) -> void:
	var list: Array = _players[bus]
	# Si prende il primo player libero dopo l'ultimo usato; se sono tutti occupati, il più vecchio.
	var p: AudioStreamPlayer = null
	for k in list.size():
		var cand: AudioStreamPlayer = list[(_next[bus] + k) % list.size()]
		if not cand.playing:
			p = cand
			_next[bus] = (_next[bus] + k + 1) % list.size()
			break
	if p == null:
		p = list[_next[bus]]
		_next[bus] = (_next[bus] + 1) % list.size()
	p.stream = stream
	p.volume_db = linear_to_db(maxf(0.0001, vol))
	p.pitch_scale = scale
	p.play()


## Il thread non deve sopravvivere al nodo: si svuota la coda e si aspetta il suono in corso.
func _exit_tree() -> void:
	_mutex.lock()
	_jobs.clear()
	_mutex.unlock()
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_queued.clear()


func _process(_delta: float) -> void:
	_mutex.lock()
	var done := _done
	_done = []
	_mutex.unlock()
	for d in done:
		_cache[d[0]] = d[1]
	if not _scheduled.is_empty():
		var now := Time.get_ticks_msec()
		var keep := []
		for s in _scheduled:
			if s[0] <= now:
				_start(BUS_MUSIC, s[1], s[2], 1.0)
			else:
				keep.append(s)
		_scheduled = keep


# ─── Cache e thread ────────────────────────────────────────────────────

func is_ready(key: String) -> bool:
	return _cache.has(key)


func request_sfx(id: String, step: int) -> void:
	_enqueue(sfx_key(id, step), func(): return Synth.render(SFX[id], pow(2.0, step / 24.0)))


func request_tone(freq: float, dur: float, wave: String) -> void:
	_enqueue(tone_key(freq, dur, wave), func(): return Synth.tone(freq, dur, wave))


func _enqueue(key: String, make: Callable) -> void:
	if _cache.has(key) or _queued.has(key):
		return
	_queued[key] = true
	_mutex.lock()
	_jobs.append([key, make])
	var start := not _working
	_working = true
	_mutex.unlock()
	if start:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
		_task = WorkerThreadPool.add_task(_work, false, "audio")


func _work() -> void:
	while true:
		_mutex.lock()
		if _jobs.is_empty():
			_working = false
			_mutex.unlock()
			return
		var job: Array = _jobs.pop_front()
		_mutex.unlock()
		var wav := Synth.to_wav(job[1].call())
		_mutex.lock()
		_done.append([job[0], wav])
		_mutex.unlock()


## Calcola subito, senza thread, tutto quello che è in coda (test e strumenti).
func flush() -> void:
	while true:
		_mutex.lock()
		var busy := _working
		var job: Variant = null if busy or _jobs.is_empty() else _jobs.pop_front()
		_mutex.unlock()
		if busy:
			OS.delay_msec(5)
			_process(0)
			continue
		if job == null:
			break
		_cache[job[0]] = Synth.to_wav(job[1].call())
	_process(0)


## Prepara in sottofondo tutti gli effetti (alle intonazioni fisse usate dal gioco) e le note della musica.
func prewarm(music_tones: Array) -> void:
	for t in music_tones:
		request_tone(t[0], t[1], t[2])
	for id in SFX:
		request_sfx(id, 0)
	for p in [1.3, 1.2, 0.8, 1.5, 2.0, 0.7, 0.6, 0.9, 1.4, 1.6, 0.85]:
		for id in SFX:
			request_sfx(id, pitch_step(p))
