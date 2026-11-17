import type { World } from '../sim/world';
import type { ActionKind, ActionStart, Actor, Player } from '../sim/types';
import { ARENA, CENTER, PLAYER_R } from '../sim/types';
import { T } from '../tuning';
import { clamp } from '../../engine/math';
import { fire } from '../effects/bus';
import { dashStrikeAt } from '../sim/combat';
import { WEAPON_IMPLS, createWeaponState } from '../weapons';

/** Un tick registrato del giocatore: ciò che una Voce ripeterà più tardi. */
export interface RecFrame {
  tick: number;
  x: number; y: number;
  face: number;
  aimX: number; aimY: number;
  /** Azione avviata in questo tick, se c'è. */
  hasStart: boolean;
  start: ActionStart;
  /** Carica dell'arco in corso (solo per il disegno). */
  charge: number;
  charging: boolean;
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
      this.frames.push({
        tick: -1, x: 0, y: 0, face: 1, aimX: 1, aimY: 0, hasStart: false,
        start: { kind: 'swing', dx: 1, dy: 0, value: 0 }, charge: 0, charging: false, dashing: false, dashStart: false,
      });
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
    f.hasStart = p.started !== null;
    if (p.started) {
      f.start.kind = p.started.kind;
      f.start.dx = p.started.dx;
      f.start.dy = p.started.dy;
      f.start.value = p.started.value;
    }
    f.charge = p.ws.charge;
    f.charging = p.ws.charging;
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
export interface Voice extends Actor {
  active: boolean;
  px: number;
  py: number;
  dashing: boolean;
  dashHit: Set<number>;
  /** Rubata da un ladro (id del nemico, 0 = libera). */
  stolenBy: number;
  /** In una zona di silenzio: si muove ma non agisce. */
  muted: boolean;
}

export function createVoice(index: number): Voice {
  return {
    src: index, active: false, x: 0, y: 0, px: 0, py: 0, face: 1, aimX: 1, aimY: 0,
    ws: createWeaponState(), dashing: false, dashHit: new Set(), stolenBy: 0, muted: false,
  };
}

/** Ritardo in tick della Voce i-esima: ogni Voce successiva entra più tardi, come in un canone. */
export function voiceDelay(index: number, beats: number = T.echoDelayBeats): number {
  return (beats + index * T.echoStaggerBeats) * T.beatTicks;
}

/** Azioni che contano come "la Voce agisce" per gli effetti (non le chiusure). */
const ACTING: Partial<Record<ActionKind, boolean>> = { swing: true, shoot: true, strike: true, beamOn: true, detonate: true, battuta: true };

export function updateVoices(w: World): void {
  const impl = WEAPON_IMPLS[w.weapon.id];
  const mirrorFlag = w.flags.has('echoMirror');
  const flipFlag = w.flags.has('echoFlip');
  const unison = w.hasBuff('unison');
  for (let i = 0; i < w.voices.length; i++) {
    const v = w.voices[i];
    if (v.stolenBy) {
      if (v.active) impl.cancel(w, v);
      v.active = false;
      continue;
    }
    // Unisono: per qualche battito le Voci ti seguono quasi senza ritardo.
    const delay = unison ? 2 + i * 2 : voiceDelay(i, w.stats.echoDelayBeats);
    const f = w.rec.get(w.tick - delay);
    if (!f) {
      if (v.active) impl.cancel(w, v);
      v.active = false;
      continue;
    }
    // Specchio d'acqua: la prima Voce si muove riflessa rispetto all'asse verticale della stanza.
    const mirror = i === 0 && mirrorFlag;
    const sx = mirror ? -1 : 1;
    const x = mirror ? clamp(2 * CENTER.x - f.x, ARENA.x0 + PLAYER_R, ARENA.x1 - PLAYER_R) : f.x;
    // Canone inverso: la seconda Voce è capovolta rispetto all'asse orizzontale della stanza.
    const flip = i === 1 && flipFlag;
    const sy = flip ? -1 : 1;
    const y = flip ? clamp(2 * CENTER.y - f.y, ARENA.y0 + PLAYER_R, ARENA.y1 - PLAYER_R) : f.y;
    if (v.active) {
      v.px = v.x;
      v.py = v.y;
    } else {
      v.px = x;
      v.py = y;
      v.ws = createWeaponState();
    }
    v.active = true;
    v.x = x;
    v.y = y;
    v.face = f.face * sx;
    v.aimX = f.aimX * sx;
    v.aimY = f.aimY * sy;
    v.dashing = f.dashing;
    v.ws.charge = f.charge;
    v.ws.charging = f.charging;
    // Biblioteca Muta: nel silenzio la Voce ti segue ma non suona.
    const muted = w.isSilenced(x, y);
    if (muted && !v.muted) impl.cancel(w, v);
    v.muted = muted;
    if (muted) continue;
    if (f.hasStart) {
      const s = f.start;
      if (s.kind === 'cancel') {
        impl.cancel(w, v);
      } else {
        let dx = s.dx * sx;
        let dy = s.dy * sy;
        if (w.voicesAim) {
          // La Muta: la Voce punta da sola il nemico più vicino.
          let best = Infinity;
          for (const e of w.enemies) {
            if (e.dead || e.under) continue;
            const d = Math.hypot(e.x - x, e.y - y);
            if (d < best && d > 0) {
              best = d;
              dx = (e.x - x) / d;
              dy = (e.y - y) / d;
            }
          }
          v.aimX = dx;
          v.aimY = dy;
        }
        impl.start(w, v, { kind: s.kind, dx, dy, value: s.value });
        if (ACTING[s.kind]) fire(w, 'echoAct', { x, y, target: null, src: i, depth: 0 });
      }
    }
    if (f.dashStart) {
      v.dashHit.clear();
      w.emit({ type: 'dash', x, y, dx: v.aimX, dy: v.aimY, voice: i });
      fire(w, 'echoDash', { x, y, target: null, src: i, depth: 0 });
    }
    if (f.dashing && w.dashStrike) dashStrikeAt(w, x, y, v.aimX, v.aimY, v.dashHit, i);
    impl.tick(w, v);
  }
}
