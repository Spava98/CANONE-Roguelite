import { T } from '../tuning';
import type { World } from './world';
import type { Current, HazardKind, Organ } from './types';
import { ARENA, PLAYER_R } from './types';
import { clamp } from '../../engine/math';
import { runEffects } from '../effects/bus';
import { addShot, hitEnemy, hurtPlayer } from './combat';
import { applyStatus } from './status';

/**
 * Esaurisce tutte le onde senza toccare l'array: può essere chiamata mentre lo si sta scorrendo
 * (per esempio quando un'onda uccide il boss), e la compattazione successiva le rimuove.
 */
export function clearWaves(w: World): void {
  for (const wv of w.waves) {
    wv.t = Math.max(wv.t, wv.warn);
    wv.pos = 1e9;
    wv.hitPlayer = true;
  }
}

/** Come `clearWaves`, per gli attacchi ad area telegrafati. */
export function clearHazards(w: World): void {
  for (const h of w.hazards) {
    h.hit = true;
    h.t = Math.max(h.t, h.warn + h.act);
  }
}

/** La corrente che contiene il punto, se c'è. */
export function currentAt(w: World, x: number, y: number): Current | null {
  for (const c of w.currents) {
    if (x >= c.x && x <= c.x + c.w && y >= c.y && y <= c.y + c.h) return c;
  }
  return null;
}

/** Crea un attacco ad area telegrafato: avviso visibile per `warn` tick, poi ferisce per `act` tick. */
export function addHazard(w: World, kind: HazardKind, x: number, y: number, r: number, warn: number, act: number, damage: number): void {
  const hx = clamp(x, ARENA.x0 + 6, ARENA.x1 - 6);
  const hy = clamp(y, ARENA.y0 + 6, ARENA.y1 - 6);
  w.hazards.push({ kind, x: hx, y: hy, r, warn, act, t: 0, damage, hit: false });
  w.emit({ type: 'hazardWarn', x: hx, y: hy, kind });
}

/** Onda che attraversa la stanza da un lato all'altro dopo 50 tick di avviso. */
export function spawnWave(w: World, dir: 1 | -1, damage = 8): void {
  w.waves.push({
    dir, pos: dir > 0 ? ARENA.x0 - 4 : ARENA.x1 + 4, t: 0, warn: 50, speed: 150, width: 14, damage,
    hitPlayer: false, hitIds: new Set(),
  });
  w.emit({ type: 'waveWarn', dir });
}

export function updateWaves(w: World): void {
  if (w.waveEvery > 0 && !w.cleared && w.phase === 'room' && !w.stress) {
    if (--w.waveTimer <= 0) {
      w.waveTimer = w.waveEvery;
      spawnWave(w, w.roomRng.chance(0.5) ? 1 : -1);
    }
  }
  const p = w.player;
  const rider = w.flags.has('waveRider');
  const harsh = rider || w.flags.has('currentsHurt');
  let n = 0;
  for (const wv of w.waves) {
    wv.t++;
    if (wv.t < wv.warn) {
      w.waves[n++] = wv;
      continue;
    }
    if (wv.t === wv.warn) w.emit({ type: 'waveGo', dir: wv.dir });
    wv.pos += (wv.dir * wv.speed) / 60;
    const half = wv.width / 2;
    // Chi scatta mentre l'onda passa la attraversa senza danni: l'onda colpisce una volta sola.
    if (!wv.hitPlayer && Math.abs(p.x - wv.pos) < half + PLAYER_R) {
      wv.hitPlayer = true;
      if (!rider) hurtPlayer(w, wv.damage, w.flags.has('immovable') ? 0 : wv.dir, 0);
    }
    for (const e of w.enemies) {
      if (e.dead || e.under || wv.hitIds.has(e.id)) continue;
      if (Math.abs(e.x - wv.pos) > half + e.def.radius) continue;
      wv.hitIds.add(e.id);
      e.vx += wv.dir * 240 * (1 - e.def.knockResist) * (harsh ? 1.5 : 1);
      hitEnemy(w, e, { amount: harsh ? 18 : 6, src: -1, dx: wv.dir, dy: 0, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'wave', depth: 1 });
      if (!e.dead) applyStatus(w, e, 'wet', 1, -1, 1);
    }
    if (wv.pos > ARENA.x0 - 10 && wv.pos < ARENA.x1 + 10) w.waves[n++] = wv;
  }
  w.waves.length = n;
}

export function updateHazards(w: World): void {
  const p = w.player;
  let n = 0;
  for (const h of w.hazards) {
    h.t++;
    if (h.t === h.warn) w.emit({ type: 'hazardHit', x: h.x, y: h.y, r: h.r, kind: h.kind });
    if (h.t >= h.warn && !h.hit) {
      const dx = p.x - h.x;
      const dy = p.y - h.y;
      const d = Math.hypot(dx, dy);
      if (d < h.r + PLAYER_R * 0.5 && hurtPlayer(w, h.damage, d > 0.5 ? dx / d : 0, d > 0.5 ? dy / d : 1)) h.hit = true;
    }
    if (h.t < h.warn + h.act) w.hazards[n++] = h;
  }
  w.hazards.length = n;
}

/** Effetti ritardati (es. Requiem). Quelli creati mentre si eseguono partono al tick successivo. */
export function updateDelayed(w: World): void {
  if (w.delayed.length === 0) return;
  const list = w.delayed;
  w.delayed = [];
  const ready = [];
  for (const d of list) {
    if (--d.t > 0) w.delayed.push(d);
    else ready.push(d);
  }
  for (const d of ready) runEffects(w, d.effects, { x: d.x, y: d.y, target: null, src: d.src, depth: d.depth }, d.power);
}

/** Danno di una salva d'organo al giocatore; ai nemici fa di più, accordata ancora di più. */
const ORGAN = { speed: 105, playerDamage: 7, enemyMult: 1.8, tunedDamage: 22, tunedSpeed: 150, warnBeats: 1, tuneRadius: 18 };

/** Allinea le canne alla battuta: la prima salva arriva almeno un secondo dopo l'ingresso. */
export function primeOrgans(w: World): void {
  const beat = T.beatTicks;
  const base = Math.ceil((w.tick + 60) / beat) * beat;
  for (const o of w.organs) o.nextFire = base + o.offset * beat;
}

function nearestEnemy(w: World, x: number, y: number): { x: number; y: number } | null {
  let best: { x: number; y: number } | null = null;
  let bd = Infinity;
  for (const e of w.enemies) {
    if (e.dead || e.under) continue;
    const d = Math.hypot(e.x - x, e.y - y);
    if (d < bd) {
      bd = d;
      best = e;
    }
  }
  return best;
}

function fireOrgan(w: World, o: Organ): void {
  const tuned = o.tuned;
  const target = tuned ? nearestEnemy(w, o.x, o.y) : w.player;
  const aim = target ? Math.atan2(target.y - o.y, target.x - o.x) : -Math.PI / 2;
  let angles: number[];
  switch (o.pattern) {
    case 'croce': {
      const off = o.salvo % 2 === 1 ? Math.PI / 4 : 0;
      angles = [0, 1, 2, 3].map((i) => off + (i * Math.PI) / 2);
      break;
    }
    case 'anello':
      angles = Array.from({ length: 8 }, (_, i) => (o.salvo % 2) * (Math.PI / 8) + (i * Math.PI) / 4);
      break;
    case 'mira':
      angles = [-0.22, 0, 0.22].map((d) => aim + d);
      break;
    default:
      angles = [-0.6, -0.3, 0, 0.3, 0.6].map((d) => aim + d);
  }
  const speed = tuned ? ORGAN.tunedSpeed : ORGAN.speed;
  const damage = tuned ? Math.round(ORGAN.tunedDamage * (1 + 0.1 * w.depth)) : Math.round(ORGAN.playerDamage * (1 + 0.04 * w.depth));
  for (const a of angles) {
    const c = Math.cos(a);
    const s = Math.sin(a);
    addShot(w, { x: o.x + c * 11, y: o.y + s * 11, vx: c * speed, vy: s * speed, damage, kind: 'wave', friendly: tuned, src: -1, life: 300 });
  }
  w.emit({ type: 'organ', x: o.x, y: o.y, tuned });
}

/** Moltiplicatore del danno di una salva d'organo non accordata quando colpisce un nemico. */
export function organEnemyDamage(w: World, base: number): number {
  return base * (ORGAN.enemyMult + 0.1 * w.depth);
}

/** Tick in cui la canna è in carica (telegrafo): da `warnBeats` battiti prima della salva. */
export function organWarn(w: World, o: Organ): number {
  const left = o.nextFire - w.tick;
  const win = ORGAN.warnBeats * T.beatTicks;
  return left > 0 && left <= win ? 1 - left / win : 0;
}

/** Canne d'organo: sparano a tempo finché la stanza non è libera. */
export function updateOrgans(w: World): void {
  if (w.organs.length === 0 || w.cleared || w.phase !== 'room') return;
  const p = w.player;
  for (const o of w.organs) {
    if (!o.tuned && organWarn(w, o) > 0 && p.state === 'dash' && Math.hypot(p.x - o.x, p.y - o.y) < ORGAN.tuneRadius + PLAYER_R) {
      o.tuned = true;
      w.emit({ type: 'tune', x: o.x, y: o.y });
    }
    if (w.tick >= o.nextFire) {
      fireOrgan(w, o);
      o.nextFire += o.every * T.beatTicks;
      o.salvo++;
      o.tuned = false;
    }
  }
}
