/** Un effetto sonoro è una lista di strati sintetizzati: oscillatori e rumore filtrato. */
export type SfxLayer =
  | { k: 'osc'; wave: OscillatorType; f0: number; f1?: number; dur: number; vol: number; delay?: number }
  | { k: 'noise'; dur: number; vol: number; lp0: number; lp1?: number; hp?: number; delay?: number };

export type Sfx = SfxLayer[];

/** Canale audio: la musica e gli effetti hanno volumi separati. */
export type Bus = 'music' | 'sfx';

export class AudioEngine {
  ctx: AudioContext | null = null;
  muted = false;
  private master!: GainNode;
  /** Canali di musica ed effetti, sotto il volume generale. */
  private buses!: Record<Bus, GainNode>;
  private busVol: Record<Bus, number> = { music: 1, sfx: 1 };
  private noiseBuf!: AudioBuffer;
  private lastPlay = new Map<Sfx, number>();
  private volume = 0.6;

  /** Va chiamato da un gesto dell'utente: i browser bloccano l'audio prima. */
  init(): void {
    if (this.ctx) {
      void this.ctx.resume();
      return;
    }
    const ctx = new AudioContext();
    this.ctx = ctx;
    const comp = ctx.createDynamicsCompressor();
    comp.threshold.value = -14;
    comp.ratio.value = 6;
    this.master = ctx.createGain();
    this.master.gain.value = this.volume;
    this.master.connect(comp).connect(ctx.destination);
    this.buses = { music: ctx.createGain(), sfx: ctx.createGain() };
    for (const b of ['music', 'sfx'] as const) {
      this.buses[b].gain.value = this.busVol[b];
      this.buses[b].connect(this.master);
    }
    this.noiseBuf = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
    const data = this.noiseBuf.getChannelData(0);
    // Rumore bianco: è solo un timbro, non influenza la simulazione.
    let s = 0x2f6e2b1;
    for (let i = 0; i < data.length; i++) {
      s ^= s << 13;
      s ^= s >>> 17;
      s ^= s << 5;
      data[i] = ((s >>> 0) / 4294967296) * 2 - 1;
    }
  }

  setVolume(v: number): void {
    this.volume = v;
    if (this.ctx) this.master.gain.value = this.muted ? 0 : v;
  }

  /** Volume di un canale (0–1). */
  setBusVolume(bus: Bus, v: number): void {
    this.busVol[bus] = v;
    if (this.ctx) this.buses[bus].gain.value = v;
  }

  setMuted(m: boolean): void {
    this.muted = m;
    this.setVolume(this.volume);
  }

  play(sfx: Sfx, pitch = 1, vol = 1, bus: Bus = 'sfx'): void {
    const ctx = this.ctx;
    if (!ctx || this.muted) return;
    const now = ctx.currentTime;
    const last = this.lastPlay.get(sfx) ?? -1;
    if (now - last < 0.025) return;
    this.lastPlay.set(sfx, now);
    for (const l of sfx) {
      const t = now + (l.delay ?? 0);
      const g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t);
      g.gain.linearRampToValueAtTime(l.vol * vol, t + 0.004);
      g.gain.exponentialRampToValueAtTime(0.0001, t + l.dur);
      g.connect(this.buses[bus]);
      if (l.k === 'osc') {
        const o = ctx.createOscillator();
        o.type = l.wave;
        o.frequency.setValueAtTime(l.f0 * pitch, t);
        if (l.f1 !== undefined) o.frequency.exponentialRampToValueAtTime(Math.max(1, l.f1 * pitch), t + l.dur);
        o.connect(g);
        o.start(t);
        o.stop(t + l.dur + 0.02);
      } else {
        const src = ctx.createBufferSource();
        src.buffer = this.noiseBuf;
        src.loop = true;
        const lp = ctx.createBiquadFilter();
        lp.type = 'lowpass';
        lp.frequency.setValueAtTime(l.lp0, t);
        if (l.lp1 !== undefined) lp.frequency.exponentialRampToValueAtTime(Math.max(20, l.lp1), t + l.dur);
        let node: AudioNode = src.connect(lp);
        if (l.hp !== undefined) {
          const hp = ctx.createBiquadFilter();
          hp.type = 'highpass';
          hp.frequency.value = l.hp;
          node = node.connect(hp);
        }
        node.connect(g);
        src.start(t, (now * 7.3) % 0.9);
        src.stop(t + l.dur + 0.02);
      }
    }
  }

  /** Nota singola per la musica adattiva. */
  tone(freq: number, dur: number, wave: OscillatorType, vol: number, delay = 0): void {
    const ctx = this.ctx;
    if (!ctx || this.muted) return;
    const t = ctx.currentTime + delay;
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, t);
    g.gain.linearRampToValueAtTime(vol, t + 0.01);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    g.connect(this.buses.music);
    const o = ctx.createOscillator();
    o.type = wave;
    o.frequency.value = freq;
    o.connect(g);
    o.start(t);
    o.stop(t + dur + 0.02);
  }
}

export const midiToFreq = (m: number): number => 440 * Math.pow(2, (m - 69) / 12);
