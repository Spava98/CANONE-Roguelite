import type { World } from '../sim/world';
import type { Player } from '../sim/types';
import { ARENA, CENTER, PLAYER_R } from '../sim/types';
import { T } from '../tuning';
import { clamp } from '../../engine/math';
import { fire } from '../effects/bus';
import { dashStrikeAt, swingHits } from '../sim/combat';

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
  dashHit: Set<number>;
}

export function createVoice(): Voice {
  return { active: false, x: 0, y: 0, px: 0, py: 0, face: 1, aimX: 1, aimY: 0, phase: 0, swingIdx: 0, dashing: false, hitSet: new Set(), dashHit: new Set() };
}

/** Ritardo in tick della Voce i-esima: ogni Voce successiva entra più tardi, come in un canone. */
export function voiceDelay(index: number, beats: number = T.echoDelayBeats): number {
  return (beats + index * T.echoStaggerBeats) * T.beatTicks;
}

export function updateVoices(w: World): void {
  const lastIdx = w.weapon.combo.length - 1;
  const mirrorFlag = w.flags.has('echoMirror');
  for (let i = 0; i < w.voices.length; i++) {
    const v = w.voices[i];
    const f = w.rec.get(w.tick - voiceDelay(i, w.stats.echoDelayBeats));
    if (!f) {
      v.active = false;
      continue;
    }
    // Specchio d'acqua: la prima Voce si muove riflessa rispetto all'asse verticale della stanza.
    const mirror = i === 0 && mirrorFlag;
    const x = mirror ? clamp(2 * CENTER.x - f.x, ARENA.x0 + PLAYER_R, ARENA.x1 - PLAYER_R) : f.x;
    const sdx = mirror ? -f.sdx : f.sdx;
    const aimX = mirror ? -f.aimX : f.aimX;
    if (v.active) {
      v.px = v.x;
      v.py = v.y;
    } else {
      v.px = x;
      v.py = f.y;
    }
    v.active = true;
    v.x = x;
    v.y = f.y;
    v.face = mirror ? -f.face : f.face;
    v.aimX = f.phase > 0 ? sdx : aimX;
    v.aimY = f.phase > 0 ? f.sdy : f.aimY;
    v.phase = f.phase;
    v.swingIdx = f.swingIdx;
    v.dashing = f.dashing;
    if (f.swingStart) {
      v.hitSet.clear();
      w.emit({ type: 'swing', x, y: f.y, dx: sdx, dy: f.sdy, combo: f.swingIdx, voice: i });
      fire(w, 'echoAct', { x, y: f.y, target: null, src: i, depth: 0 });
    }
    if (f.dashStart) {
      v.dashHit.clear();
      w.emit({ type: 'dash', x, y: f.y, dx: aimX, dy: f.aimY, voice: i });
      fire(w, 'echoDash', { x, y: f.y, target: null, src: i, depth: 0 });
    }
    if (f.dashing && w.dashStrike) dashStrikeAt(w, x, f.y, aimX, f.aimY, v.dashHit, i);
    if (f.phase === 2) {
      swingHits(w, x, f.y, sdx, f.sdy, w.weapon.combo[f.swingIdx], v.hitSet, i, f.swingIdx, f.swingIdx === lastIdx, 1);
    }
  }
}
