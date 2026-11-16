import type { World } from '../game/sim/world';
import { ARENA, NO_INPUT, PLAYER_R, type Enemy, type InputFrame } from '../game/sim/types';

/**
 * Bot di prova: combatte, raccoglie, compra e sceglie le porte. Legge solo lo stato del mondo,
 * quindi è deterministico. Serve ai test di riproducibilità e a `npm run sim`.
 */
export interface BotPolicy {
  /** Indice della porta da prendere. */
  door: (w: World) => number;
  /** Compra al negozio e usa la fonte. */
  buy: boolean;
  /** Prudenza: più alta = scansa prima e da più lontano. */
  caution: number;
  /** Frazione della portata a cui inizia a colpire. */
  reach: number;
}

const REWARD_SCORE: Record<string, number> = { relic: 4, boon: 3.5, notes: 2, heal: 1, none: 0 };

/** Sceglie la porta con la ricompensa migliore, tenendo conto della vita e delle Note. */
export function preferRewards(w: World): number {
  let best = 0;
  let bestScore = -1;
  const hpFrac = w.player.hp / w.player.maxHp;
  w.doors.forEach((d, i) => {
    const n = w.map.nodes[d.nodeId];
    let s = REWARD_SCORE[n.reward] ?? 0;
    if (n.reward === 'heal' && hpFrac < 0.5) s = 5;
    if (n.kind === 'shop') s = w.notes >= 80 ? 4.5 : 1.5;
    if (n.kind === 'fountain') s = hpFrac < 0.65 ? 5 : 0.5;
    if (s > bestScore) {
      bestScore = s;
      best = i;
    }
  });
  return best;
}

export const AGGRESSIVE: BotPolicy = { door: preferRewards, buy: true, caution: 1, reach: 1 };
export const CAREFUL: BotPolicy = { door: preferRewards, buy: true, caution: 1.6, reach: 0.75 };

interface Mem {
  lastX: number;
  lastY: number;
  checkAt: number;
  unstick: number;
  side: number;
}
const memory = new WeakMap<World, Mem>();

function mem(w: World): Mem {
  let m = memory.get(w);
  if (!m) {
    m = { lastX: w.player.x, lastY: w.player.y, checkAt: 0, unstick: 0, side: 1 };
    memory.set(w, m);
  }
  return m;
}

/** Direzione verso un punto, girando attorno alle colonne. */
function steer(w: World, tx: number, ty: number): [number, number] {
  const p = w.player;
  let dx = tx - p.x;
  let dy = ty - p.y;
  const d = Math.hypot(dx, dy);
  if (d < 2) return [0, 0];
  dx /= d;
  dy /= d;
  let mx = dx;
  let my = dy;
  for (const ob of w.obstacles) {
    const ox = ob.x - p.x;
    const oy = ob.y - p.y;
    const along = ox * dx + oy * dy;
    if (along < 0 || along > Math.min(d, 50)) continue;
    const lat = dx * oy - dy * ox;
    const clear = ob.r + PLAYER_R + 6;
    if (Math.abs(lat) > clear) continue;
    const k = ((clear - Math.abs(lat)) / clear) * 1.6;
    const s = lat >= 0 ? -1 : 1;
    mx += -dy * s * k;
    my += dx * s * k;
  }
  const m = mem(w);
  if (m.unstick > 0) {
    m.unstick--;
    mx += -dy * m.side * 1.2;
    my += dx * m.side * 1.2;
  }
  const n = Math.hypot(mx, my) || 1;
  return [mx / n, my / n];
}

function trackStuck(w: World, wantsToMove: boolean): void {
  const m = mem(w);
  if (w.tick < m.checkAt) return;
  const p = w.player;
  if (wantsToMove && Math.hypot(p.x - m.lastX, p.y - m.lastY) < 4) {
    m.unstick = 30;
    m.side = -m.side;
  }
  m.lastX = p.x;
  m.lastY = p.y;
  m.checkAt = w.tick + 30;
}

function combat(w: World, pol: BotPolicy, out: InputFrame): void {
  const p = w.player;
  let target: Enemy | null = null;
  let best = Infinity;
  let danger = false;
  let awayX = 0;
  let awayY = 0;
  let dodgeNow = false;
  for (const e of w.enemies) {
    if (e.dead) continue;
    const d = Math.hypot(e.x - p.x, e.y - p.y);
    if (!e.under) {
      const prio = e.def.ai === 'support' || e.def.ai === 'spawner' ? 0.6 : 1;
      if (d * prio < best) {
        best = d * prio;
        target = e;
      }
    }
    const striking = (e.state === 'windup' && e.t > e.def.windup - 10 * pol.caution) || e.state === 'act';
    if (striking && (e.def.ai === 'rusher' || e.def.ai === 'slammer') && d < ((e.def.slamRadius ?? 46) + 8) * pol.caution) {
      danger = true;
      awayX += p.x - e.x;
      awayY += p.y - e.y;
      if (e.state === 'act' || e.t > e.def.windup - 4) dodgeNow = true;
    }
  }
  for (const h of w.hazards) {
    const d = Math.hypot(p.x - h.x, p.y - h.y);
    if (d < h.r + PLAYER_R + 6 * pol.caution && h.t > h.warn - 30 * pol.caution) {
      danger = true;
      awayX += (p.x - h.x) / (d || 1);
      awayY += (p.y - h.y) / (d || 1);
      if (h.t > h.warn - 6) dodgeNow = true;
    }
  }
  for (const wv of w.waves) {
    if (wv.t < wv.warn - 4 || wv.hitPlayer) continue;
    const gap = (p.x - wv.pos) * wv.dir;
    if (gap > 0 && gap < 18) dodgeNow = true;
  }
  for (const pr of w.projectiles) {
    if (pr.friendly) continue;
    const dx = p.x - pr.x;
    const dy = p.y - pr.y;
    const d = Math.hypot(dx, dy);
    if (d > 26 * pol.caution) continue;
    if (dx * pr.vx + dy * pr.vy <= 0) continue;
    danger = true;
    awayX += -pr.vy;
    awayY += pr.vx;
    if (d < 12) dodgeNow = true;
  }

  let moveX = 0;
  let moveY = 0;
  if (target) {
    const dx = target.x - p.x;
    const dy = target.y - p.y;
    const d = Math.hypot(dx, dy) || 1;
    out.aimX = dx / d;
    out.aimY = dy / d;
    const reach = (30 + target.def.radius) * pol.reach + 4;
    out.attackHeld = d < reach;
    if (d > reach * 0.7) {
      [moveX, moveY] = steer(w, target.x, target.y);
    } else {
      moveX = -dy / d;
      moveY = dx / d;
    }
  } else {
    [moveX, moveY] = steer(w, 240, 150);
  }
  if (danger) {
    const m = Math.hypot(awayX, awayY) || 1;
    moveX = awayX / m;
    moveY = awayY / m;
  }
  out.moveX = moveX;
  out.moveY = moveY;
  out.dashPressed = dodgeNow && p.dashCd <= 0 && p.state !== 'dash';
  trackStuck(w, true);
}

function navigate(w: World, pol: BotPolicy, out: InputFrame): void {
  const p = w.player;
  let tx = -1;
  let ty = -1;
  let interact = false;
  for (const pk of w.pickups) {
    if (pk.kind !== 'note' && !pk.dead) {
      tx = pk.x;
      ty = pk.y;
      break;
    }
  }
  if (tx < 0 && pol.buy) {
    const hpFrac = p.hp / p.maxHp;
    for (const kind of ['relic', 'boon', 'heal']) {
      if (kind === 'heal' && hpFrac > 0.6) continue;
      const ped = w.pedestals.find((q) => q.kind === kind && !q.sold && q.price <= w.notes);
      if (ped) {
        tx = ped.x;
        ty = ped.y;
        interact = Math.hypot(p.x - ped.x, p.y - ped.y) < 12;
        break;
      }
    }
    const f = w.fountain;
    if (tx < 0 && f && !f.used && hpFrac < 0.9) {
      tx = f.x;
      ty = f.y;
      interact = Math.hypot(p.x - f.x, p.y - f.y) < 16;
    }
  }
  if (tx < 0 && w.doors.length > 0) {
    const i = Math.max(0, Math.min(w.doors.length - 1, pol.door(w)));
    tx = w.doors[i].x;
    ty = ARENA.y0 - 6;
  }
  if (tx >= 0) {
    [out.moveX, out.moveY] = steer(w, tx, ty);
    out.interactPressed = interact;
  }
  trackStuck(w, tx >= 0);
}

export function botInput(w: World, pol: BotPolicy = AGGRESSIVE): InputFrame {
  const out: InputFrame = { ...NO_INPUT };
  if (w.phase === 'choice') {
    out.choose = 0;
    return out;
  }
  if (w.phase !== 'room') return out;
  const fighting = !w.cleared || w.enemies.length > 0 || w.spawns.length > 0;
  if (fighting) combat(w, pol, out);
  else navigate(w, pol, out);
  return out;
}
