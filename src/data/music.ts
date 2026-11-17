import type { BiomeId } from './biomes';

/** Un accordo della progressione: nota MIDI della fondamentale e intervalli della triade. */
export interface ChordStep {
  root: number;
  triad: [number, number, number];
}

/**
 * Tema musicale di un bioma. Ogni nota nasce dai battiti della simulazione:
 * qui si sceglie solo tonalità, timbri e quanta percussione suona.
 */
export interface MusicTheme {
  /** Un accordo per battuta (4 battiti). */
  progression: ChordStep[];
  bass: OscillatorType;
  pad: OscillatorType;
  arp: OscillatorType;
  /** Battiti (0–3) con il rullante quando si combatte. */
  snare: number[];
  /** Charleston in levare durante il combattimento. */
  hats: boolean;
  /** Campana sul primo battito (Campanile, finale). */
  bell?: boolean;
  /** Accordo d'ottoni sul primo battito (Canneto). */
  stab?: boolean;
  /** Volume del pad. */
  padVol: number;
}

const minor: [number, number, number] = [0, 3, 7];
const major: [number, number, number] = [0, 4, 7];

export const MUSIC: Record<BiomeId, MusicTheme> = {
  // Re minore: i – VI – III – VII. Acqua, eco, malinconia.
  navata: {
    progression: [{ root: 50, triad: minor }, { root: 46, triad: major }, { root: 53, triad: major }, { root: 48, triad: major }],
    bass: 'triangle', pad: 'sine', arp: 'sine', snare: [1, 3], hats: true, padVol: 0.035,
  },
  // Sol misolidio: I – VII – IV – I. Ottoni squillanti, marcia.
  canneto: {
    progression: [{ root: 55, triad: major }, { root: 53, triad: major }, { root: 48, triad: major }, { root: 55, triad: major }],
    bass: 'sawtooth', pad: 'square', arp: 'square', snare: [1, 3], hats: true, stab: true, padVol: 0.018,
  },
  // La minore: i – iv – V – i. Rada, sussurrata: poca percussione.
  biblioteca: {
    progression: [{ root: 57, triad: minor }, { root: 50, triad: minor }, { root: 52, triad: major }, { root: 57, triad: minor }],
    bass: 'sine', pad: 'sine', arp: 'triangle', snare: [3], hats: false, padVol: 0.03,
  },
  // Mi frigio: i – II – i – VII. Campane e pietra.
  campanile: {
    progression: [{ root: 52, triad: minor }, { root: 53, triad: major }, { root: 52, triad: minor }, { root: 50, triad: major }],
    bass: 'triangle', pad: 'sine', arp: 'triangle', snare: [2], hats: true, bell: true, padVol: 0.03,
  },
  // Do minore: i – VI – iv – V. Quasi niente: un bordone e il battito.
  silenzio: {
    progression: [{ root: 48, triad: minor }, { root: 44, triad: major }, { root: 53, triad: minor }, { root: 55, triad: major }],
    bass: 'sine', pad: 'sine', arp: 'sine', snare: [], hats: false, bell: true, padVol: 0.04,
  },
};
