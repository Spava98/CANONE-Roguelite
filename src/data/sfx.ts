import type { Sfx } from '../engine/audio';

/** Effetti sonori sintetizzati. Frequenze in Hz, durate in secondi. */
export const SFX: Record<string, Sfx> = {
  swing: [{ k: 'noise', dur: 0.09, vol: 0.22, lp0: 3200, lp1: 800, hp: 500 }],
  swingHeavy: [
    { k: 'noise', dur: 0.17, vol: 0.32, lp0: 2600, lp1: 450, hp: 250 },
    { k: 'osc', wave: 'sine', f0: 180, f1: 85, dur: 0.14, vol: 0.14 },
  ],
  hit: [
    { k: 'noise', dur: 0.05, vol: 0.3, lp0: 5200, lp1: 1500 },
    { k: 'osc', wave: 'square', f0: 220, f1: 110, dur: 0.06, vol: 0.1 },
  ],
  hitHeavy: [
    { k: 'noise', dur: 0.1, vol: 0.4, lp0: 4000, lp1: 500 },
    { k: 'osc', wave: 'square', f0: 160, f1: 60, dur: 0.12, vol: 0.16 },
    { k: 'osc', wave: 'sine', f0: 90, f1: 40, dur: 0.16, vol: 0.3 },
  ],
  shieldHit: [{ k: 'osc', wave: 'triangle', f0: 1400, f1: 900, dur: 0.08, vol: 0.14 }],
  kill: [
    { k: 'osc', wave: 'triangle', f0: 520, f1: 120, dur: 0.18, vol: 0.22 },
    { k: 'noise', dur: 0.13, vol: 0.24, lp0: 4200, lp1: 600 },
  ],
  dash: [{ k: 'noise', dur: 0.15, vol: 0.2, lp0: 1100, lp1: 4800, hp: 400 }],
  hurt: [
    { k: 'osc', wave: 'sawtooth', f0: 230, f1: 60, dur: 0.26, vol: 0.3 },
    { k: 'noise', dur: 0.2, vol: 0.3, lp0: 1600, lp1: 300 },
  ],
  windup: [{ k: 'osc', wave: 'sine', f0: 700, f1: 940, dur: 0.09, vol: 0.05 }],
  windupHeavy: [{ k: 'osc', wave: 'sine', f0: 140, f1: 220, dur: 0.5, vol: 0.12 }],
  lunge: [{ k: 'noise', dur: 0.12, vol: 0.16, lp0: 900, lp1: 2600 }],
  shoot: [{ k: 'osc', wave: 'square', f0: 660, f1: 330, dur: 0.1, vol: 0.08 }],
  slam: [
    { k: 'osc', wave: 'sine', f0: 110, f1: 34, dur: 0.36, vol: 0.5 },
    { k: 'noise', dur: 0.26, vol: 0.34, lp0: 900, lp1: 150 },
  ],
  shield: [
    { k: 'osc', wave: 'sine', f0: 880, f1: 1320, dur: 0.2, vol: 0.09 },
    { k: 'osc', wave: 'sine', f0: 1320, dur: 0.25, vol: 0.05, delay: 0.05 },
  ],
  spawn: [{ k: 'osc', wave: 'sine', f0: 200, f1: 420, dur: 0.15, vol: 0.05 }],
  deflect: [{ k: 'osc', wave: 'triangle', f0: 1200, f1: 1900, dur: 0.07, vol: 0.13 }],
  death: [
    { k: 'osc', wave: 'sawtooth', f0: 300, f1: 28, dur: 1.1, vol: 0.36 },
    { k: 'noise', dur: 0.9, vol: 0.3, lp0: 2000, lp1: 90 },
  ],
  zap: [
    { k: 'osc', wave: 'sawtooth', f0: 1800, f1: 300, dur: 0.12, vol: 0.12 },
    { k: 'noise', dur: 0.1, vol: 0.18, lp0: 9000, lp1: 2000, hp: 2000 },
  ],
  boom: [
    { k: 'osc', wave: 'sine', f0: 140, f1: 40, dur: 0.3, vol: 0.4 },
    { k: 'noise', dur: 0.25, vol: 0.3, lp0: 2400, lp1: 200 },
  ],
  burn: [{ k: 'noise', dur: 0.08, vol: 0.06, lp0: 3000, lp1: 1200, hp: 600 }],
  note: [{ k: 'osc', wave: 'triangle', f0: 1568, dur: 0.07, vol: 0.06 }],
  coins: [
    { k: 'osc', wave: 'triangle', f0: 1318, dur: 0.08, vol: 0.08 },
    { k: 'osc', wave: 'triangle', f0: 1760, dur: 0.12, vol: 0.08, delay: 0.06 },
  ],
  relic: [
    { k: 'osc', wave: 'triangle', f0: 523, dur: 0.18, vol: 0.12 },
    { k: 'osc', wave: 'triangle', f0: 784, dur: 0.18, vol: 0.12, delay: 0.08 },
    { k: 'osc', wave: 'triangle', f0: 1047, dur: 0.35, vol: 0.12, delay: 0.16 },
  ],
  heal: [
    { k: 'osc', wave: 'sine', f0: 440, f1: 880, dur: 0.3, vol: 0.12 },
    { k: 'osc', wave: 'sine', f0: 660, f1: 1320, dur: 0.3, vol: 0.06, delay: 0.05 },
  ],
  doors: [
    { k: 'osc', wave: 'sine', f0: 90, f1: 60, dur: 0.5, vol: 0.2 },
    { k: 'noise', dur: 0.4, vol: 0.12, lp0: 700, lp1: 200 },
  ],
  choose: [
    { k: 'osc', wave: 'triangle', f0: 784, dur: 0.12, vol: 0.12 },
    { k: 'osc', wave: 'triangle', f0: 1175, dur: 0.25, vol: 0.12, delay: 0.07 },
  ],
  buy: [
    { k: 'osc', wave: 'square', f0: 988, dur: 0.06, vol: 0.06 },
    { k: 'osc', wave: 'square', f0: 1319, dur: 0.12, vol: 0.06, delay: 0.06 },
  ],
  denied: [{ k: 'osc', wave: 'square', f0: 180, f1: 140, dur: 0.18, vol: 0.1 }],
  water: [{ k: 'noise', dur: 0.6, vol: 0.14, lp0: 1800, lp1: 400, hp: 200 }],
  pipeWarn: [{ k: 'osc', wave: 'sine', f0: 220, f1: 330, dur: 0.6, vol: 0.06 }],
  pipe: [
    { k: 'osc', wave: 'square', f0: 110, dur: 0.25, vol: 0.12 },
    { k: 'osc', wave: 'square', f0: 165, dur: 0.25, vol: 0.08 },
    { k: 'noise', dur: 0.2, vol: 0.2, lp0: 1600, lp1: 300 },
  ],
  waveWarn: [{ k: 'noise', dur: 0.8, vol: 0.1, lp0: 400, lp1: 1600 }],
  wave: [{ k: 'noise', dur: 0.7, vol: 0.24, lp0: 2200, lp1: 300 }],
  splash: [{ k: 'noise', dur: 0.2, vol: 0.16, lp0: 3500, lp1: 600, hp: 300 }],
  bossPhase: [
    { k: 'osc', wave: 'sawtooth', f0: 73, dur: 1.4, vol: 0.2 },
    { k: 'osc', wave: 'sawtooth', f0: 110, dur: 1.4, vol: 0.14 },
    { k: 'noise', dur: 1.2, vol: 0.2, lp0: 900, lp1: 120 },
  ],
  charge: [{ k: 'osc', wave: 'triangle', f0: 600, f1: 1400, dur: 0.18, vol: 0.1 }],
  reflect: [{ k: 'osc', wave: 'triangle', f0: 1500, f1: 2400, dur: 0.08, vol: 0.12 }],
  bow: [
    { k: 'noise', dur: 0.08, vol: 0.18, lp0: 5000, lp1: 1500, hp: 900 },
    { k: 'osc', wave: 'triangle', f0: 330, f1: 220, dur: 0.12, vol: 0.1 },
  ],
  parry: [
    { k: 'osc', wave: 'square', f0: 1760, f1: 1320, dur: 0.18, vol: 0.12 },
    { k: 'osc', wave: 'triangle', f0: 2637, dur: 0.3, vol: 0.08 },
    { k: 'noise', dur: 0.08, vol: 0.25, lp0: 9000, lp1: 3000, hp: 2000 },
  ],
  parryStart: [{ k: 'noise', dur: 0.05, vol: 0.08, lp0: 6000, hp: 3000 }],
  bell: [
    { k: 'osc', wave: 'sine', f0: 880, dur: 0.7, vol: 0.12 },
    { k: 'osc', wave: 'sine', f0: 2216, dur: 0.4, vol: 0.05 },
    { k: 'osc', wave: 'triangle', f0: 1320, dur: 0.5, vol: 0.04 },
  ],
  bellPlace: [{ k: 'osc', wave: 'triangle', f0: 440, f1: 520, dur: 0.12, vol: 0.08 }],
  beamOn: [{ k: 'osc', wave: 'sawtooth', f0: 220, f1: 440, dur: 0.12, vol: 0.05 }],
  pulse: [
    { k: 'osc', wave: 'square', f0: 660, f1: 330, dur: 0.09, vol: 0.09 },
    { k: 'noise', dur: 0.06, vol: 0.12, lp0: 7000, lp1: 2000, hp: 1500 },
  ],
  kick: [{ k: 'osc', wave: 'sine', f0: 105, f1: 40, dur: 0.14, vol: 0.26 }],
  snare: [{ k: 'noise', dur: 0.08, vol: 0.07, lp0: 6000, lp1: 2000, hp: 1200 }],
  hat: [{ k: 'noise', dur: 0.03, vol: 0.035, lp0: 12000, hp: 7000 }],
};
