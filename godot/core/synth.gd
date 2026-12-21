class_name Synth
extends RefCounted
## Sintetizzatore degli effetti (porting di AudioEngine.play/tone di src/engine/audio.ts): ogni effetto è
## una lista di strati, oscillatori con glissato esponenziale o rumore bianco con passa-basso che scende e
## passa-alto fisso, con l'inviluppo della versione browser (attacco lineare di 4 ms, coda esponenziale).
## Qui si calcolano i campioni una volta sola e si tengono come AudioStreamWAV (audio_engine.gd).

const RATE := 44100
## Q dei filtri di Web Audio (1 dB di risonanza), lineare.
const Q := 1.1220184543
const FLOOR := 0.0001


## Campioni di un effetto (strati di data/json/sfx.json) con l'intonazione moltiplicata per `pitch`.
static func render(layers: Array, pitch := 1.0) -> PackedFloat32Array:
	var total := 0.0
	for l in layers:
		total = maxf(total, float(l.get("delay", 0.0)) + float(l.dur) + 0.02)
	var out := PackedFloat32Array()
	out.resize(ceili(total * RATE))
	for l in layers:
		if l.k == "osc":
			_osc(out, l.wave, float(l.f0) * pitch, (maxf(1.0, float(l.f1) * pitch) if l.get("f1") != null else -1.0), float(l.dur), float(l.vol), float(l.get("delay", 0.0)))
		else:
			_noise(out, l, float(l.get("delay", 0.0)))
	return out


## Una nota della musica: volume 1 (lo dà il player), come AudioEngine.tone (attacco di 10 ms).
static func tone(freq: float, dur: float, wave: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(ceili((dur + 0.02) * RATE))
	_osc(out, wave, freq, -1.0, dur, 1.0, 0.0, 0.01)
	return out


## Inviluppo di Web Audio: da FLOOR a `vol` in `attack` secondi, poi esponenziale fino a FLOOR a `dur`.
static func _env(t: float, vol: float, dur: float, attack: float) -> float:
	if t < attack:
		return FLOOR + (vol - FLOOR) * t / attack
	if t >= dur:
		return FLOOR
	return vol * pow(FLOOR / vol, (t - attack) / (dur - attack))


static func _osc(out: PackedFloat32Array, wave: String, f0: float, f1: float, dur: float, vol: float, delay: float, attack := 0.004) -> void:
	var start := roundi(delay * RATE)
	var n := mini(ceili((dur + 0.02) * RATE), out.size() - start)
	var phase := 0.0
	var ratio := f1 / f0 if f1 > 0 else 1.0
	var kind := ["sine", "square", "sawtooth", "triangle"].find(wave)
	# Inviluppo e frequenza cambiano piano: si ricalcolano ogni 32 campioni.
	var env := 0.0
	var freq := f0
	for i in n:
		if i & 31 == 0:
			var t := float(i) / RATE
			env = _env(t, vol, dur, attack)
			freq = f0 * pow(ratio, minf(t, dur) / dur) if f1 > 0 else f0
		var dt := freq / RATE
		var s := 0.0
		match kind:
			0:
				s = sin(phase * TAU)
			1:
				s = (1.0 if phase < 0.5 else -1.0) + _blep(phase, dt) - _blep(fmod(phase + 0.5, 1.0), dt)
			2:
				s = 2.0 * phase - 1.0 - _blep(phase, dt)
			_:
				s = 4.0 * absf(phase - 0.5) - 1.0
		out[start + i] += s * env
		phase += dt
		if phase >= 1.0:
			phase -= 1.0


## PolyBLEP: smussa i salti di onda quadra e dente di sega (come le onde senza aliasing di Web Audio).
static func _blep(t: float, dt: float) -> float:
	if t < dt:
		t /= dt
		return t + t - t * t - 1.0
	if t > 1.0 - dt:
		t = (t - 1.0) / dt
		return t * t + t + t + 1.0
	return 0.0


## Coefficienti RBJ di un biquad (b0, b1, b2, a1, a2 normalizzati).
static func _biquad(f: float, high: bool) -> Array:
	var w0 := TAU * clampf(f, 10.0, RATE * 0.49) / RATE
	var alpha := sin(w0) / (2.0 * Q)
	var c := cos(w0)
	var a0 := 1.0 + alpha
	var b1 := (-(1.0 + c)) if high else (1.0 - c)
	var b0 := (1.0 + c) / 2.0 if high else (1.0 - c) / 2.0
	return [b0 / a0, b1 / a0, b0 / a0, -2.0 * c / a0, (1.0 - alpha) / a0]


static func _noise(out: PackedFloat32Array, l: Dictionary, delay: float) -> void:
	var dur := float(l.dur)
	var vol := float(l.vol)
	var lp0 := float(l.lp0)
	var lp1 := maxf(20.0, float(l.lp1)) if l.get("lp1") != null else lp0
	var has_hp: bool = l.get("hp") != null
	var hp := _biquad(float(l.hp), true) if has_hp else []
	var start := roundi(delay * RATE)
	var n := mini(ceili((dur + 0.02) * RATE), out.size() - start)
	# Rumore bianco xorshift (lo stesso della versione browser): solo timbro, niente simulazione.
	var s := 0x2f6e2b1
	var lp := []
	var env := 0.0
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	var hx1 := 0.0
	var hx2 := 0.0
	var hy1 := 0.0
	var hy2 := 0.0
	for i in n:
		if i & 31 == 0:
			var t := float(i) / RATE
			env = _env(t, vol, dur, 0.004)
			lp = _biquad(lp0 * pow(lp1 / lp0, minf(t, dur) / dur), false)
		s ^= (s << 13) & 0xffffffff
		s ^= s >> 17
		s ^= (s << 5) & 0xffffffff
		var x := float(s) / 4294967296.0 * 2.0 - 1.0
		var y: float = lp[0] * x + lp[1] * x1 + lp[2] * x2 - lp[3] * y1 - lp[4] * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		if has_hp:
			var z: float = hp[0] * y + hp[1] * hx1 + hp[2] * hx2 - hp[3] * hy1 - hp[4] * hy2
			hx2 = hx1
			hx1 = y
			hy2 = hy1
			hy1 = z
			y = z
		out[start + i] += y * env


## Campioni in un AudioStreamWAV a 16 bit.
static func to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, clampi(roundi(samples[i] * 32767.0), -32768, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
