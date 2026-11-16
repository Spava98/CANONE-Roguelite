import type { World } from '../sim/world';
import type { ActionStart, Actor, InputFrame, Player, WeaponState } from '../sim/types';
import { T } from '../tuning';
import { runEffects } from '../effects/bus';

/**
 * Logica di uno Strumento. `control` vale solo per il giocatore (legge l'input);
 * `start` e `tick` sono condivisi: le Voci ripetono le azioni registrate con lo stesso codice.
 */
export interface WeaponImpl {
  control(w: World, p: Player, inp: InputFrame): ActionStart | null;
  start(w: World, a: Actor, s: ActionStart): void;
  tick(w: World, a: Actor): void;
  moveMult(w: World, a: Actor): number;
  cancel(w: World, a: Actor): void;
}

export function createWeaponState(): WeaponState {
  return {
    act: null, t: 0, idx: 0, dx: 1, dy: 0, value: 0, phase: 0, hitSet: new Set(), mult: 1, burst: false,
    combo: 0, comboTimer: 0, charge: 0, charging: false, parry: 0, cd: 0, beam: false, beamTick: 0, streak: 0,
  };
}

export function isBusy(ws: WeaponState): boolean {
  return ws.act !== null || ws.charging || ws.beam;
}

/**
 * Applica all'azione principale il potenziamento in attesa del giocatore:
 * Ancia spezzata, parata riuscita, Corona (fermo per un battito). Le Voci non ne beneficiano.
 */
export function takeEmpower(w: World, a: Actor): void {
  const ws = a.ws;
  if (a.src >= 0) {
    ws.mult = 1;
    ws.burst = false;
    return;
  }
  const p = w.player;
  ws.mult = p.nextMult;
  ws.burst = p.nextBurst;
  if (w.flags.has('fermata') && p.stillTicks >= T.beatTicks) {
    ws.mult *= 2.5;
    ws.burst = true;
    w.emit({ type: 'charged', x: p.x, y: p.y });
  }
  p.stillTicks = 0;
  p.nextMult = 1;
  p.nextBurst = false;
}

/** Onda d'urto della Corona, al primo impatto dell'azione potenziata. */
export function maybeBurst(w: World, a: Actor, x: number, y: number): void {
  if (!a.ws.burst) return;
  a.ws.burst = false;
  runEffects(w, [{ do: 'explode', radius: 34, damage: 18 }], { x, y, target: null, src: a.src, depth: 0 }, 1);
}

export function sign(v: number): number {
  return v >= 0 ? 1 : -1;
}
