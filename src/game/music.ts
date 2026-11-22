import { midiToFreq, type AudioEngine } from '../engine/audio';
import { SFX } from '../data/sfx';
import { MUSIC, type MusicTheme } from '../data/music';
import type { BiomeId } from '../data/biomes';

/**
 * Musica adattiva guidata dai battiti della simulazione: non c'è una traccia che scorre,
 * ogni nota nasce da un evento di gioco. Le Voci attive aggiungono l'arpeggio,
 * i colpi suonano note dell'accordo corrente, quindi il combattimento è sempre intonato.
 */
export class Music {
  private root = 50;
  private triad = [0, 3, 7];
  private arp = 0;

  private theme: MusicTheme = MUSIC.navata;
  /** Fase del boss (0 = nessun boss): dalla seconda l'arpeggio raddoppia, dalla terza il rullante batte ogni tempo. */
  private bossPhase = 0;

  constructor(private audio: AudioEngine) {}

  /** Bioma corrente e fase del boss: cambiano tonalità, timbri e densità. */
  setContext(biome: BiomeId, bossPhase: number): void {
    this.theme = MUSIC[biome] ?? MUSIC.navata;
    this.bossPhase = bossPhase;
  }

  /**
   * Musica del titolo: niente percussioni, solo il pad della Navata, una campana lontana e un arpeggio
   * che entra a voci successive come un canone (prima una voce, poi due, poi tre).
   */
  titleBeat(n: number): void {
    const a = this.audio;
    const th = MUSIC.navata;
    const chord = th.progression[Math.floor(n / 4) % th.progression.length];
    const beat = n % 4;
    if (beat === 0) {
      a.tone(midiToFreq(chord.root - 12), 2.6, 'triangle', 0.07);
      a.tone(midiToFreq(chord.root), 2.8, 'sine', 0.03);
      a.tone(midiToFreq(chord.root + 7), 2.8, 'sine', 0.024);
      if (Math.floor(n / 4) % 2 === 0) {
        a.tone(midiToFreq(chord.root + 24), 3, 'sine', 0.035);
        a.tone(midiToFreq(chord.root + 24) * 2.76, 1.8, 'sine', 0.012);
      }
    }
    const voices = 1 + (Math.floor(n / 16) % 3);
    const step = chord.triad[n % 3] + 12 * Math.floor((n % 6) / 3);
    for (let v = 0; v < voices; v++) a.tone(midiToFreq(chord.root + 12 + step + 12 * v), 0.5, 'sine', 0.022 / (v + 1), v * 0.3);
  }

  onBeat(n: number, half: boolean, voices: number, intensity: number): void {
    const a = this.audio;
    const th = this.theme;
    const bp = this.bossPhase;
    if (!half) {
      const chord = th.progression[Math.floor(n / 4) % th.progression.length];
      this.root = chord.root;
      this.triad = chord.triad;
      const beat = n % 4;
      a.play(SFX.kick, intensity > 1 ? 0.85 : 1, intensity > 0 ? 1 : 0.55, 'music');
      if (beat === 0) {
        a.tone(midiToFreq(this.root - 12), 1.7, th.bass === 'sawtooth' ? 'triangle' : th.bass, 0.13);
        a.tone(midiToFreq(this.root), 1.9, th.pad, th.padVol);
        a.tone(midiToFreq(this.root + 7), 1.9, th.pad, th.padVol * 0.8);
        if (th.bell) {
          // Campana: fondamentale e parziale inarmonica, lunga coda.
          a.tone(midiToFreq(this.root + 24), 2.4, 'sine', 0.05);
          a.tone(midiToFreq(this.root + 24) * 2.76, 1.6, 'sine', 0.018);
        }
        if (th.stab && intensity > 0) {
          this.triad.forEach((tr, i) => a.tone(midiToFreq(this.root + 12 + tr), 0.18, 'sawtooth', 0.03, i * 0.01));
        }
      }
      if (intensity > 0 && (th.snare.includes(beat) || bp >= 3)) a.play(SFX.snare, 1, 1, 'music');
    } else if (intensity > 0) {
      if (th.hats || intensity > 1) a.play(SFX.hat, 1, 1, 'music');
      // Contro il boss il basso pulsa anche in levare.
      if (intensity > 1) a.tone(midiToFreq(this.root - 12), 0.22, th.bass, 0.05);
    }
    // Arpeggio delle Voci; dalla seconda fase del boss suona anche in levare.
    if (voices > 0 && (!half || bp >= 2)) {
      const step = this.triad[this.arp % 3] + 12 * Math.floor((this.arp % 6) / 3);
      this.arp++;
      for (let v = 0; v < Math.min(voices, 3); v++) {
        a.tone(midiToFreq(this.root + 12 + step + 12 * v), 0.16, th.arp, (th.arp === 'square' ? 0.025 : 0.045) / (v + 1));
      }
    }
  }

  hitNote(combo: number, echo: boolean): void {
    this.audio.tone(midiToFreq(this.root + 24 + this.triad[combo % 3] + (echo ? 12 : 0)), 0.13, 'triangle', echo ? 0.05 : 0.085);
  }

  chordStab(): void {
    this.triad.forEach((tr, i) => this.audio.tone(midiToFreq(this.root + 24 + tr), 0.6, 'triangle', 0.1, i * 0.035));
    this.audio.tone(midiToFreq(this.root + 36), 0.9, 'sine', 0.07, 0.1);
  }

  fanfare(): void {
    for (let i = 0; i < 4; i++) {
      this.audio.tone(midiToFreq(this.root + 24 + this.triad[i % 3] + (i === 3 ? 12 : 0)), 0.25, 'triangle', 0.08, i * 0.09);
    }
  }
}
