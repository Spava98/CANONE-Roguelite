import type { World } from '../game/sim/world';
import { ARENA, NO_INPUT, PLAYER_R, type Enemy, type InputFrame } from '../game/sim/types';
import { type ArcoDef, type CampaneDef, type MetronomoDef } from '../data/weapons';
import { PARTITURA_BY_ID } from '../data/partiture';
import { eventOptionValid } from '../game/run/events';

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

/** Tiene il bersaglio tra `lo` e `hi` pixel, girandogli attorno quando è alla distanza giusta. */
function keepRange(w: World, target: Enemy, lo: number, hi: number): [number, number] {
  const p = w.player;
  const dx = target.x - p.x;
  const dy = target.y - p.y;
  const d = Math.hypot(dx, dy) || 1;
  if (d > hi) return steer(w, target.x, target.y);
  // Gira attorno al bersaglio dal lato libero, senza spingere contro i muri.
  let sx = -dy / d;
  let sy = dx / d;
  const nx = p.x + sx * 14;
  const ny = p.y + sy * 14;
  if (nx < ARENA.x0 + 10 || nx > ARENA.x1 - 10 || ny < ARENA.y0 + 10 || ny > ARENA.y1 - 10) {
    sx = -sx;
    sy = -sy;
  }
  if (d < lo) return steer(w, p.x - (dx / d) * 40 + sx * 20, p.y - (dy / d) * 40 + sy * 20);
  return [sx, sy];
}

/** True se nessuna colonna si trova sulla linea tra il giocatore e il bersaglio. */
function clearShot(w: World, target: Enemy): boolean {
  const p = w.player;
  const dx = target.x - p.x;
  const dy = target.y - p.y;
  const len2 = dx * dx + dy * dy || 1;
  for (const ob of w.obstacles) {
    const t = Math.max(0, Math.min(1, ((ob.x - p.x) * dx + (ob.y - p.y) * dy) / len2));
    if (Math.hypot(p.x + dx * t - ob.x, p.y + dy * t - ob.y) < ob.r + 3) return false;
  }
  return true;
}

/** Come attaccare con lo Strumento della run. Ritorna il movimento desiderato. */
function weaponTactics(w: World, pol: BotPolicy, target: Enemy, out: InputFrame): [number, number] {
  const p = w.player;
  const dx = target.x - p.x;
  const dy = target.y - p.y;
  const d = Math.hypot(dx, dy) || 1;
  out.aimX = dx / d;
  out.aimY = dy / d;
  out.aimDist = d;
  const st = w.stats;
  switch (w.weapon.id) {
    case 'arco': {
      const ws = p.ws;
      const ready = ws.charging && ws.charge >= (w.weapon as ArcoDef).chargeTicks - 2;
      out.attackHeld = !ready;
      if (target.stuck >= 4 && ws.cd <= 0) out.specialPressed = true;
      // Linea di tiro coperta da una colonna: avvicinati aggirandola invece di tirare contro la pietra.
      if (!clearShot(w, target)) return steer(w, target.x, target.y);
      return keepRange(w, target, 70 * pol.caution, 125 * pol.caution);
    }
    case 'campane': {
      const R = (w.weapon as CampaneDef).bellRadius * st.bellRadius * st.weaponRange;
      const near = w.bells.some((b) => Math.hypot(b.x - target.x, b.y - target.y) < R * 0.8);
      if (!near && p.ws.cd <= 0 && d < 95) out.specialPressed = true;
      out.attackHeld = w.enemies.some(
        (e) => !e.dead && !e.under &&
          (w.bells.some((b) => Math.hypot(b.x - e.x, b.y - e.y) < R + e.def.radius) || Math.hypot(e.x - p.x, e.y - p.y) < 24 + e.def.radius),
      );
      return keepRange(w, target, 40 * pol.caution, 85);
    }
    case 'metronomo': {
      const range = (w.weapon as MetronomoDef).range * st.beamRange * st.weaponRange;
      out.attackHeld = d < range * 0.9;
      if (d < 30 && p.ws.cd <= 0) out.specialPressed = true;
      return keepRange(w, target, 50 * pol.caution, range * 0.75);
    }
    default: {
      const reach = (30 + target.def.radius) * pol.reach + 4;
      out.attackHeld = d < reach;
      if (d > reach * 0.7) return steer(w, target.x, target.y);
      return [-dy / d, dx / d];
    }
  }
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
  // Rintocchi: scatta attraverso l'anello quando sta per raggiungerti.
  for (const r of w.tolls) {
    if (r.hitPlayer || r.r >= r.max) continue;
    const gap = Math.hypot(p.x - r.x, p.y - r.y) - r.r;
    if (gap > -2 && gap < 9 + 4 * pol.caution) dodgeNow = true;
  }
  // Buche che stanno per aprirsi: allontanati.
  for (const pt of w.pits) {
    const left = pt.opensAt - w.tick;
    if (left <= 0 || left > 50 * pol.caution) continue;
    const d = Math.hypot(p.x - pt.x, p.y - pt.y);
    if (d < pt.r + PLAYER_R + 6) {
      danger = true;
      awayX += (p.x - pt.x) / (d || 1);
      awayY += (p.y - pt.y) / (d || 1);
    }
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
    [moveX, moveY] = weaponTactics(w, pol, target, out);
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
  // Partitura: appena il Fiato basta e ci sono nemici.
  if (w.partitura && target && p.fiato >= PARTITURA_BY_ID[w.partitura].cost * w.stats.partituraCost) out.partituraPressed = true;
  // Col Diapason, quando può, para invece di scattare.
  const canParry = w.weapon.id === 'diapason' && p.ws.cd <= 0 && p.ws.act === null;
  if (dodgeNow && canParry) out.specialPressed = true;
  else out.dashPressed = dodgeNow && p.dashCd <= 0 && p.state !== 'dash';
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
  // Altare degli eventi.
  const al = w.altar;
  if (tx < 0 && al && !al.used && w.event) {
    tx = al.x;
    ty = al.y;
    interact = Math.hypot(p.x - al.x, p.y - al.y) < 18;
  }
  // Crepa nel muro: aprila e attraversala.
  const c = w.crack;
  if (tx < 0 && c) {
    tx = c.x - c.side * (c.open ? -6 : 12);
    ty = c.y;
    interact = !c.open && Math.abs(p.x - c.x) < 20 && Math.abs(p.y - c.y) < 14;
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
    const rank: Record<string, number> = { duo: 4, epic: 3, rare: 2, common: 1 };
    const opts = w.choice?.options ?? [];
    let best = 0;
    opts.forEach((o, i) => {
      if ((rank[o.rarity] ?? 0) > (rank[opts[best].rarity] ?? 0)) best = i;
    });
    out.choose = best;
    return out;
  }
  if (w.phase === 'event' && w.event) {
    out.choose = Math.max(0, w.event.options.findIndex((o) => eventOptionValid(w, o)));
    return out;
  }
  if (w.phase !== 'room') return out;
  const fighting = !w.cleared || w.enemies.length > 0 || w.spawns.length > 0;
  if (fighting) combat(w, pol, out);
  else navigate(w, pol, out);
  return out;
}
