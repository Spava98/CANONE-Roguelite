import type { World } from '../sim/world';
import type { Enemy } from '../sim/types';
import { T } from '../tuning';
import { TAU } from '../../engine/math';
import { applyStatus } from '../sim/status';
import { addNotes, healPlayer, hitEnemy } from '../sim/combat';
import { scaleMul } from './stats';
import type { Condition, DashStrike, EffectDef, Flag, HitKind, Reaction, StatMod, Trigger } from './types';

/**
 * Profondità massima delle catene: un effetto innescato da un effetto innescato da...
 * Oltre questo limite gli eventi non attivano più reazioni, così nessuna build va in loop.
 */
export const MAX_DEPTH = 4;

/** Coefficiente di innesco degli effetti "al colpo" in base all'origine del colpo. */
const PROC: Record<HitKind, number> = { melee: 1, dash: 1, chord: 0.7, effect: 0.4, reflect: 0.5, status: 0, wave: 0 };

/** Contesto di un evento: dove, chi l'ha causato, contro chi, a che profondità di catena. */
export interface EvCtx {
  x: number;
  y: number;
  target: Enemy | null;
  /** -1 giocatore, 0..n Voce. */
  src: number;
  depth: number;
  kind?: HitKind;
  heavy?: boolean;
  radius?: number;
}

/** Una reliquia o un dono attivi, con la potenza già calcolata. */
export interface ActiveSource {
  id: string;
  kind: 'relic' | 'boon';
  power: number;
  mods: StatMod[];
  reactions: Reaction[];
  counters: number[];
  flags: Flag[];
  dashStrike: DashStrike | null;
}

export function checkCond(w: World, c: Condition, ctx: EvCtx): boolean {
  if (c.hpBelow !== undefined && w.player.hp / w.player.maxHp >= c.hpBelow) return false;
  if (c.targetStatus && !(ctx.target && ctx.target.status[c.targetStatus].stacks > 0)) return false;
  if (c.heavy && !ctx.heavy) return false;
  if (c.kinds && !(ctx.kind && c.kinds.includes(ctx.kind))) return false;
  return true;
}

/** Moltiplicatore dei modificatori di danno condizionali (es. Sangue freddo, Tempra). */
export function conditionalDamageMul(w: World, target: Enemy, kind: HitKind, heavy: boolean): number {
  let m = 1;
  for (const s of w.sources) {
    for (const mod of s.mods) {
      if (!mod.when || mod.stat !== 'damage' || mod.mul === undefined) continue;
      if (checkCond(w, mod.when, { x: target.x, y: target.y, target, src: -1, depth: 0, kind, heavy })) m *= scaleMul(mod.mul, s.power);
    }
  }
  return m;
}

/** Notifica un evento a tutte le reliquie e i doni attivi. */
export function fire(w: World, trigger: Trigger, ctx: EvCtx): void {
  if (ctx.depth >= MAX_DEPTH) return;
  const coef = trigger === 'hit' ? PROC[ctx.kind ?? 'melee'] : 1;
  if (coef <= 0) return;
  for (const s of w.sources) {
    const rs = s.reactions;
    for (let i = 0; i < rs.length; i++) {
      const r = rs[i];
      if (r.on !== trigger) continue;
      if (r.source === 'player' && ctx.src >= 0) continue;
      if (r.source === 'voice' && ctx.src < 0) continue;
      if (r.cond && !checkCond(w, r.cond, ctx)) continue;
      if (r.every) {
        s.counters[i]++;
        if (s.counters[i] % r.every !== 0) continue;
      }
      const chance = (r.chance ?? 1) * coef;
      if (chance < 1 && !w.rng.combat.chance(chance)) continue;
      runEffects(w, r.effects, ctx, s.power);
    }
  }
}

export function runEffects(w: World, effects: readonly EffectDef[], ctx: EvCtx, power: number): void {
  if (ctx.depth > MAX_DEPTH) return;
  for (const e of effects) runEffect(w, e, ctx, power);
}

function nearestEnemy(w: World, x: number, y: number, range: number, exclude: Set<number> | null): Enemy | null {
  let best: Enemy | null = null;
  let bd = range;
  for (const e of w.enemies) {
    if (e.dead || e.under || (exclude && exclude.has(e.id))) continue;
    const d = Math.hypot(e.x - x, e.y - y);
    if (d < bd) {
      bd = d;
      best = e;
    }
  }
  return best;
}

function centerOf(w: World, at: 'event' | 'self' | undefined, ctx: EvCtx): { x: number; y: number } {
  return at === 'self' ? { x: w.player.x, y: w.player.y } : { x: ctx.x, y: ctx.y };
}

function runEffect(w: World, e: EffectDef, ctx: EvCtx, power: number): void {
  const depth = ctx.depth + 1;
  switch (e.do) {
    case 'explode': {
      const c = centerOf(w, e.at, ctx);
      const dmg = e.damage * power * w.stats.damage;
      w.emit({ type: 'explode', x: c.x, y: c.y, r: e.radius });
      for (const en of w.enemies) {
        if (en.dead || en.under) continue;
        const dx = en.x - c.x;
        const dy = en.y - c.y;
        const d = Math.hypot(dx, dy);
        if (d > e.radius + en.def.radius) continue;
        const nx = d > 0.5 ? dx / d : 0;
        const ny = d > 0.5 ? dy / d : 0;
        hitEnemy(w, en, { amount: dmg, src: ctx.src, dx: nx, dy: ny, knock: 160, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth });
      }
      break;
    }
    case 'status': {
      const stacks = Math.max(1, Math.round(e.stacks * power));
      const c = centerOf(w, e.at, ctx);
      if (e.area !== undefined) {
        const r = e.area === 'event' ? (ctx.radius ?? 30) : e.area;
        for (const en of w.enemies) {
          if (en.dead || en.under) continue;
          if (Math.hypot(en.x - c.x, en.y - c.y) <= r + en.def.radius) applyStatus(w, en, e.status, stacks, ctx.src, depth);
        }
      } else if (e.target === 'nearest') {
        const ex = new Set<number>();
        if (ctx.target) ex.add(ctx.target.id);
        const en = nearestEnemy(w, c.x, c.y, 140, ex);
        if (en) applyStatus(w, en, e.status, stacks, ctx.src, depth);
      } else if (ctx.target) {
        applyStatus(w, ctx.target, e.status, stacks, ctx.src, depth);
      }
      break;
    }
    case 'chain': {
      const c = centerOf(w, e.at, ctx);
      const dmg = e.damage * power * w.stats.chainDamage;
      let jumps = e.jumps + Math.round(w.stats.chainJumps);
      const hit = new Set<number>();
      const pts = [c.x, c.y - 4];
      let px = c.x;
      let py = c.y;
      const strike = (en: Enemy) => {
        hit.add(en.id);
        pts.push(en.x, en.y - 3);
        const dx = en.x - px;
        const dy = en.y - py;
        const d = Math.hypot(dx, dy) || 1;
        px = en.x;
        py = en.y;
        hitEnemy(w, en, { amount: dmg, src: ctx.src, dx: dx / d, dy: dy / d, knock: 40, hitstop: 0, heavy: false, combo: 0, kind: 'effect', depth });
      };
      if (e.hitTarget && ctx.target && !ctx.target.dead) strike(ctx.target);
      while (jumps-- > 0) {
        const en = nearestEnemy(w, px, py, e.range, hit);
        if (!en) break;
        strike(en);
      }
      if (pts.length > 2) w.emit({ type: 'lightning', pts });
      break;
    }
    case 'heal':
      healPlayer(w, e.amount * power);
      break;
    case 'resetDash':
      w.player.dashCd = 0;
      break;
    case 'notes':
      addNotes(w, e.amount * power);
      break;
    case 'delay': {
      const c = centerOf(w, undefined, ctx);
      w.delayed.push({ t: Math.max(1, Math.round(e.beats * T.beatTicks)), x: c.x, y: c.y, effects: e.effects, depth, power, src: ctx.src });
      break;
    }
    case 'nova': {
      const c = centerOf(w, e.at, ctx);
      const dmg = e.damage * power * w.stats.damage;
      for (let i = 0; i < e.count; i++) {
        const a = (i / e.count) * TAU;
        w.projectiles.push({
          x: c.x, y: c.y, px: c.x, py: c.y, vx: Math.cos(a) * e.speed, vy: Math.sin(a) * e.speed,
          r: 3, damage: dmg, life: 90, bounce: false, friendly: true, dead: false,
        });
      }
      break;
    }
  }
}
