import type { World } from '../sim/world';
import type { Enemy } from '../sim/types';
import { T } from '../tuning';
import { TAU } from '../../engine/math';
import { applyStatus } from '../sim/status';
import { addNotes, addShot, healPlayer, hitEnemy, triggerChord } from '../sim/combat';
import { scaleMul } from './stats';
import type { Condition, DashStrike, EffectDef, Flag, HitKind, Place, Reaction, StatMod, Trigger } from './types';
import type { StatusId } from '../../data/statuses';

/**
 * Profondità massima delle catene: un effetto innescato da un effetto innescato da...
 * Oltre questo limite gli eventi non attivano più reazioni, così nessuna build va in loop.
 */
export const MAX_DEPTH = 4;

/** Coefficiente di innesco degli effetti "al colpo" in base all'origine del colpo. */
const PROC: Record<HitKind, number> = { weapon: 1, dash: 1, chord: 0.7, effect: 0.4, chain: 0.4, reflect: 0.5, status: 0, wave: 0 };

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
  crit?: boolean;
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
  if (c.targetStatus) {
    const t = ctx.target;
    if (!t) return false;
    const list = Array.isArray(c.targetStatus) ? c.targetStatus : [c.targetStatus];
    for (const s of list) if (t.status[s].stacks <= 0) return false;
  }
  if (c.crit && !ctx.crit) return false;
  if (c.source === 'player' && ctx.src >= 0) return false;
  if (c.source === 'voice' && ctx.src < 0) return false;
  if (c.still && w.player.moveIdle < T.beatTicks) return false;
  if (c.heavy && !ctx.heavy) return false;
  if (c.kinds && !(ctx.kind && c.kinds.includes(ctx.kind))) return false;
  return true;
}

/**
 * Moltiplicatore dei modificatori di danno condizionali (Sangue freddo, Tempra...)
 * e di quelli che crescono durante la stanza (Radice).
 */
export function conditionalDamageMul(w: World, target: Enemy, kind: HitKind, heavy: boolean, src: number): number {
  let m = 1;
  for (const s of w.sources) {
    for (const mod of s.mods) {
      if (mod.stat !== 'damage') continue;
      if (mod.perRoomKill) m *= 1 + mod.perRoomKill * s.power * w.roomKills;
      if (mod.perRoomClear) m *= 1 + Math.min(mod.cap ?? Infinity, mod.perRoomClear * s.power * w.roomsCleared);
      if (mod.perRoomChord) m *= 1 + Math.min(mod.cap ?? Infinity, mod.perRoomChord * s.power * w.roomChords);
      if (!mod.when || mod.mul === undefined) continue;
      if (checkCond(w, mod.when, { x: target.x, y: target.y, target, src, depth: 0, kind, heavy })) m *= scaleMul(mod.mul, s.power);
    }
  }
  return m;
}

function stacksOf(e: Enemy | null, ids: StatusId | StatusId[] | undefined): number {
  if (!e || !ids) return 0;
  const list = Array.isArray(ids) ? ids : [ids];
  let n = 0;
  for (const id of list) n += e.status[id].stacks;
  return n;
}

/** Notifica un evento a tutte le reliquie e i doni attivi. */
export function fire(w: World, trigger: Trigger, ctx: EvCtx): void {
  if (ctx.depth >= MAX_DEPTH) return;
  const coef = trigger === 'hit' ? PROC[ctx.kind ?? 'weapon'] : 1;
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

function nearestEnemy(w: World, x: number, y: number, range: number, exclude: Set<number> | null, onlyMarked = false): Enemy | null {
  let best: Enemy | null = null;
  let bd = range;
  for (const e of w.enemies) {
    if (e.dead || e.under || (exclude && exclude.has(e.id))) continue;
    if (onlyMarked && e.status.mark.stacks <= 0) continue;
    const d = Math.hypot(e.x - x, e.y - y);
    if (d < bd) {
      bd = d;
      best = e;
    }
  }
  return best;
}

function centerOf(w: World, at: Place | undefined, ctx: EvCtx): { x: number; y: number } {
  return at === 'self' ? { x: w.player.x, y: w.player.y } : { x: ctx.x, y: ctx.y };
}

/** Centri di un effetto: uno solo, oppure ogni Voce attiva. */
function centersOf(w: World, at: Place | undefined, ctx: EvCtx): { x: number; y: number }[] {
  if (at !== 'voices') return [centerOf(w, at, ctx)];
  return w.voices.filter((v) => v.active).map((v) => ({ x: v.x, y: v.y }));
}

function runEffect(w: World, e: EffectDef, ctx: EvCtx, power: number): void {
  const depth = ctx.depth + 1;
  switch (e.do) {
    case 'explode': {
      const base = e.perStack ? e.damage * Math.max(1, stacksOf(ctx.target, e.perStack)) : e.damage;
      const dmg = base * power * w.stats.damage;
      for (const c of centersOf(w, e.at, ctx)) {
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
        hitEnemy(w, en, { amount: dmg, src: ctx.src, dx: dx / d, dy: dy / d, knock: 40, hitstop: 0, heavy: false, combo: 0, kind: 'chain', depth });
      };
      if (e.hitTarget && ctx.target && !ctx.target.dead) strike(ctx.target);
      while (jumps-- > 0) {
        const en = nearestEnemy(w, px, py, e.range, hit, e.onlyMarked === true);
        if (!en) break;
        strike(en);
      }
      if (pts.length > 2) w.emit({ type: 'lightning', pts });
      break;
    }
    case 'strike': {
      const t = ctx.target;
      if (!t || t.dead) break;
      const amount = (e.damage + (e.mult ?? 1) * stacksOf(t, e.perStack)) * power;
      if (amount <= 0) break;
      hitEnemy(w, t, { amount, src: ctx.src, dx: 0, dy: 0, knock: 0, hitstop: 1, heavy: false, combo: 0, kind: 'effect', depth });
      break;
    }
    case 'spread': {
      const t = ctx.target;
      if (!t) break;
      const n = t.status[e.status].stacks;
      if (n <= 0) break;
      for (const en of w.enemies) {
        if (en === t || en.dead || en.under) continue;
        if (Math.hypot(en.x - t.x, en.y - t.y) <= e.radius + en.def.radius) applyStatus(w, en, e.status, n, ctx.src, depth);
      }
      break;
    }
    case 'heal':
      healPlayer(w, e.amount * power);
      break;
    case 'empower':
      w.player.nextMult *= e.mult;
      break;
    case 'fiato':
      w.player.fiato = Math.min(100, w.player.fiato + e.amount * power * w.stats.fiatoGain);
      break;
    case 'shot': {
      const p = w.player;
      const base = Math.atan2(p.aimY, p.aimX);
      const dmg = e.damage * power * w.stats.damage;
      for (let i = 0; i < e.count; i++) {
        const a = base + (e.count > 1 ? (i / (e.count - 1) - 0.5) * e.spread * 2 : 0);
        addShot(w, { x: p.x, y: p.y, vx: Math.cos(a) * e.speed, vy: Math.sin(a) * e.speed, damage: dmg, life: 70, friendly: true, src: ctx.src, kind: 'effect' });
      }
      break;
    }
    case 'freeze':
      w.freeze = Math.max(w.freeze, e.ticks);
      break;
    case 'chordAt': {
      const p = w.player;
      const en = nearestEnemy(w, p.x, p.y, e.range, null);
      if (en) triggerChord(w, en.x, en.y, depth);
      break;
    }
    case 'zone': {
      const c = centerOf(w, undefined, ctx);
      w.zones.push({
        x: c.x, y: c.y, r: e.radius, t: 0, dur: Math.round(e.beats * T.beatTicks), every: 15,
        damage: e.damage * power * w.stats.damage, src: ctx.src, depth, status: e.status ?? null, stacks: e.stacks ?? 0,
      });
      break;
    }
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
        addShot(w, { x: c.x, y: c.y, vx: Math.cos(a) * e.speed, vy: Math.sin(a) * e.speed, damage: dmg, life: 90, friendly: true, src: ctx.src, kind: 'effect' });
      }
      break;
    }
  }
}
