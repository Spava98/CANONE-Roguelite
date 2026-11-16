import type { World } from '../sim/world';
import type { Player } from '../sim/types';
import { T } from '../tuning';
import { swingHits } from '../sim/combat';

/** Un tick registrato del giocatore: ciò che una Voce ripeterà più tardi. */
export interface RecFrame {
  tick: number;
  x: number; y: number;
  face: number;
  aimX: number; aimY: number;
  swingIdx: number;
  sdx: number; sdy: number;
  phase: number;
  swingStart: boolean;
  dashing: boolean;
  dashStart: boolean;
}

const REC_SIZE = 2048;
const REC_MASK = REC_SIZE - 1;

/** Buffer circolare delle azioni del giocatore nella stanza corrente. */
export class Recorder {
  private frames: RecFrame[] = [];
  private startTick = 0;

  constructor() {
    for (let i = 0; i < REC_SIZE; i++) {
      this.frames.push({ tick: -1, x: 0, y: 0, face: 1, aimX: 1, aimY: 0, swingIdx: 0, sdx: 1, sdy: 0, phase: 0, swingStart: false, dashing: false, dashStart: false });
    }
  }

  /** Da chiamare all'ingresso in una stanza: le Voci non ripetono la stanza precedente. */
  reset(tick: number): void {
    this.startTick = tick;
  }

  write(tick: number, p: Player): void {
    const f = this.frames[tick & REC_MASK];
    f.tick = tick;
    f.x = p.x;
    f.y = p.y;
    f.face = p.face;
    f.aimX = p.aimX;
    f.aimY = p.aimY;
    f.swingIdx = p.swingIdx;
    f.sdx = p.swingDX;
    f.sdy = p.swingDY;
    f.phase = p.swingPhase;
    f.swingStart = p.swingStart;
    f.dashing = p.state === 'dash';
    f.dashStart = p.dashStart;
  }

  get(tick: number): RecFrame | null {
    if (tick < this.startTick) return null;
    const f = this.frames[tick & REC_MASK];
    return f.tick === tick ? f : null;
  }
}

/** Una Voce: un'eco del giocatore che ripete le sue azioni con un ritardo. */
export interface Voice {
  active: boolean;
  x: number; y: number; px: number; py: number;
  face: number;
  aimX: number; aimY: number;
  phase: number;
  swingIdx: number;
  dashing: boolean;
  hitSet: Set<number>;
}

export function createVoice(): Voice {
  return { active: false, x: 0, y: 0, px: 0, py: 0, face: 1, aimX: 1, aimY: 0, phase: 0, swingIdx: 0, dashing: false, hitSet: new Set() };
}

/** Ritardo in tick della Voce i-esima: ogni Voce successiva entra più tardi, come in un canone. */
export function voiceDelay(index: number): number {
  return (T.echoDelayBeats + index * T.echoStaggerBeats) * T.beatTicks;
}

export function updateVoices(w: World): void {
  const lastIdx = w.weapon.combo.length - 1;
  for (let i = 0; i < w.voices.length; i++) {
    const v = w.voices[i];
    const f = w.rec.get(w.tick - voiceDelay(i));
    if (!f) {
      v.active = false;
      continue;
    }
    if (v.active) {
      v.px = v.x;
      v.py = v.y;
    } else {
      v.px = f.x;
      v.py = f.y;
    }
    v.active = true;
    v.x = f.x;
    v.y = f.y;
    v.face = f.face;
    v.aimX = f.phase > 0 ? f.sdx : f.aimX;
    v.aimY = f.phase > 0 ? f.sdy : f.aimY;
    v.phase = f.phase;
    v.swingIdx = f.swingIdx;
    v.dashing = f.dashing;
    if (f.swingStart) {
      v.hitSet.clear();
      w.emit({ type: 'swing', x: f.x, y: f.y, dx: f.sdx, dy: f.sdy, combo: f.swingIdx, voice: i });
    }
    if (f.dashStart) w.emit({ type: 'dash', x: f.x, y: f.y, dx: f.aimX, dy: f.aimY, voice: i });
    if (f.phase === 2) {
      swingHits(w, f.x, f.y, f.sdx, f.sdy, w.weapon.combo[f.swingIdx], v.hitSet, i, T.echoDamageMult, f.swingIdx === lastIdx, f.swingIdx);
    }
  }
}
