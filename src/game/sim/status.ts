import type { World } from './world';
import type { Enemy, StatusMap } from './types';
import { STATUSES, STATUS_IDS, type StatusId } from '../../data/statuses';
import { REACTIONS } from '../../data/reactions';
import { runEffects } from '../effects/bus';
import { hitEnemy } from './combat';

export function createStatusMap(): StatusMap {
  const m = {} as StatusMap;
  for (const id of STATUS_IDS) m[id] = { stacks: 0, t: 0, tick: 0, src: -1 };
  return m;
}

/** Tick tra due reazioni sullo stesso nemico: evita che una reazione senza consumo si ripeta a ogni colpo. */
const REACTION_COOLDOWN = 30;

/**
 * Aggiunge cumuli di uno stato. Se il nemico ha già lo stato complementare scatta la reazione;
 * al massimo dei cumuli scattano gli effetti dello stato (es. il fulmine della Carica).
 */
export function applyStatus(w: World, e: Enemy, id: StatusId, stacks: number, src: number, depth: number): void {
  if (e.dead || e.under || stacks <= 0) return;
  const def = STATUSES[id];
  const s = e.status[id];
  const fresh = s.stacks <= 0;
  const max = def.maxStacks + (id === 'poison' ? w.stats.poisonMax : 0);
  const add = def.stun ? stacks : Math.max(1, Math.round(stacks * w.stats.statusStacks));
  s.stacks = Math.min(max, s.stacks + add);
  let dur = def.duration * w.stats.statusDuration;
  if (def.stun) {
    dur = def.duration * w.stats.stunDuration * (e.boss ? 0.3 : 1);
    if (fresh && !e.boss) {
      e.state = 'idle';
      e.t = 0;
    }
  }
  s.t = Math.round(dur);
  s.src = src;
  w.emit({ type: 'status', x: e.x, y: e.y, status: id });

  if (w.tick - e.lastReaction >= REACTION_COOLDOWN) {
    for (const r of REACTIONS) {
      const other = r.a === id ? r.b : r.b === id ? r.a : null;
      if (!other || e.status[other].stacks <= 0) continue;
      e.lastReaction = w.tick;
      w.emit({ type: 'reaction', x: e.x, y: e.y, id: r.id, color: r.color });
      runEffects(w, r.effects, { x: e.x, y: e.y, target: e, src, depth: depth + 1 }, w.stats.reactionDamage);
      for (const c of r.consume) {
        e.status[c].stacks = 0;
        e.status[c].tick = 0;
      }
      break;
    }
  }

  if (def.onMax && s.stacks >= max) {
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
          const mult = def.damageStat ? w.stats[def.damageStat] : 1;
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

/** True se il nemico è stordito e non deve agire. */
export function isStunned(e: Enemy): boolean {
  return e.status.stun.stacks > 0;
}
