import type { World } from './world';
import type { Enemy, StatusMap } from './types';
import { STATUSES, STATUS_IDS, type StatusId } from '../../data/statuses';
import { runEffects } from '../effects/bus';
import { hitEnemy } from './combat';

export function createStatusMap(): StatusMap {
  return {
    burn: { stacks: 0, t: 0, tick: 0, src: -1 },
    charge: { stacks: 0, t: 0, tick: 0, src: -1 },
  };
}

/** Aggiunge cumuli di uno stato. Al massimo dei cumuli scattano gli effetti dello stato (es. il fulmine della Carica). */
export function applyStatus(w: World, e: Enemy, id: StatusId, stacks: number, src: number, depth: number): void {
  if (e.dead || e.under || stacks <= 0) return;
  const def = STATUSES[id];
  const s = e.status[id];
  s.stacks = Math.min(def.maxStacks, s.stacks + stacks);
  s.t = Math.round(def.duration * (id === 'burn' ? w.stats.burnDuration : 1));
  s.src = src;
  w.emit({ type: 'status', x: e.x, y: e.y, status: id });
  if (def.onMax && s.stacks >= def.maxStacks) {
    if (def.consumeOnMax) {
      s.stacks = 0;
      s.tick = 0;
    }
    runEffects(w, def.onMax, { x: e.x, y: e.y, target: e, src, depth: depth + 1 }, 1);
  }
}

/** Danno periodico e scadenza degli stati. Il danno da stato non innesca effetti "al colpo", ma le uccisioni contano. */
export function tickStatuses(w: World): void {
  for (const e of w.enemies) {
    if (e.dead) continue;
    for (const id of STATUS_IDS) {
      const s = e.status[id];
      if (s.stacks <= 0) continue;
      const def = STATUSES[id];
      if (def.tickEvery && def.tickDamage) {
        s.tick++;
        if (s.tick % def.tickEvery === 0) {
          const mult = id === 'burn' ? w.stats.burnDamage : 1;
          hitEnemy(w, e, { amount: s.stacks * def.tickDamage * mult, src: s.src, dx: 0, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'status', depth: 1 });
        }
      }
      if (--s.t <= 0) {
        s.stacks = 0;
        s.tick = 0;
      }
      if (e.dead) break;
    }
  }
}
