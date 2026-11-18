import type { World } from './world';
import type { Enemy, Projectile } from './types';
import { ARENA, CENTER, PLAYER_R } from './types';
import { BOSSES, type AttackDef, type BossDef } from '../../data/bosses';
import { ENEMIES } from '../../data/enemies';
import { TAU, clamp } from '../../engine/math';
import { addHazard, addToll, clearHazards, schedulePits, spawnWave } from './environment';
import { addShot, collideArena, hurtPlayer } from './combat';

/** Stato di un boss: fase, attacco in corso e tempi. Il comportamento viene tutto da `BOSSES[id]`. */
export interface BossState {
  id: string;
  /** Fase corrente, da 1. */
  phase: number;
  attack: string | null;
  /** Tick trascorsi nell'attacco in corso. */
  at: number;
  /** Tick alla prossima scelta di attacco. */
  next: number;
  last: string;
  transition: number;
  angle: number;
  aimX: number;
  aimY: number;
  /** Bersaglio a terra (balzo) o ripetizione in corso (cariche). */
  tx: number;
  ty: number;
  rep: number;
  hit: boolean;
  /** Raggio rotante in corso (per il disegno): angolo, lunghezza, attivo o solo telegrafato. */
  beam: { ang: number; len: number; on: boolean } | null;
  /** Proiettili in orbita attorno al boss, in attesa di partire. */
  orbit: Projectile[];
  /** Varco del muro (y) e lato da cui parte. */
  gapY: number;
  side: number;
}

export function createBossState(id = 'organaro'): BossState {
  return { id, phase: 1, attack: null, at: 0, next: 80, last: '', transition: 0, angle: 0, aimX: 0, aimY: 1, tx: 0, ty: 0, rep: 0, hit: false, beam: null, orbit: [], gapY: 0, side: 1 };
}

export function bossDef(b: BossState): BossDef {
  return BOSSES[b.id];
}

/** Parametro numerico di un attacco (0 se manca). */
export function ap(A: AttackDef, k: string): number {
  const v = A[k];
  return typeof v === 'number' ? v : 0;
}

function shoot(w: World, x: number, y: number, ang: number, speed: number, damage: number): void {
  addShot(w, { x, y, vx: Math.cos(ang) * speed, vy: Math.sin(ang) * speed, damage, life: 420 });
}

function ring(w: World, x: number, y: number, n: number, offset: number, speed: number, damage: number): void {
  for (let i = 0; i < n; i++) shoot(w, x, y, offset + (i / n) * TAU, speed, damage);
}

/** Distanza del punto dal segmento (raggio rotante). */
function segDist(px: number, py: number, x0: number, y0: number, x1: number, y1: number): number {
  const vx = x1 - x0;
  const vy = y1 - y0;
  const l2 = vx * vx + vy * vy || 1;
  const k = clamp(((px - x0) * vx + (py - y0) * vy) / l2, 0, 1);
  return Math.hypot(px - (x0 + vx * k), py - (y0 + vy * k));
}

/** Fila di zone d'attacco lungo un segmento (pentagramma, croce, pagine). */
function hazardLine(w: World, x0: number, y0: number, x1: number, y1: number, r: number, warn: number, damage: number): void {
  const len = Math.hypot(x1 - x0, y1 - y0);
  const n = Math.max(1, Math.floor(len / (r * 1.9)));
  for (let i = 0; i <= n; i++) addHazard(w, 'pipe', x0 + ((x1 - x0) * i) / n, y0 + ((y1 - y0) * i) / n, r, warn, 6, damage);
}

function summon(w: World, e: Enemy, def: BossDef, count: number): void {
  const ids = def.summons ?? [];
  if (ids.length === 0) return;
  for (let i = 0; i < count; i++) {
    const d = ENEMIES[ids[i % ids.length]];
    if (!d) continue;
    const a = (i / count) * TAU + w.rng.combat.range(0, 0.6);
    const x = clamp(e.x + Math.cos(a) * 30, ARENA.x0 + 12, ARENA.x1 - 12);
    const y = clamp(e.y + Math.sin(a) * 30, ARENA.y0 + 12, ARENA.y1 - 12);
    w.spawns.push({ def: d, x, y, t: 30, depth: w.depth, parentId: e.id, elite: null, hpMul: 0.7 });
  }
  w.emit({ type: 'summon', x: e.x, y: e.y });
}

/** Ingresso in una nuova fase: si ripulisce il campo e si applicano gli effetti della fase. */
function enterPhase(w: World, e: Enemy, b: BossState, def: BossDef, idx: number): void {
  const ph = def.phases[idx];
  b.phase = idx + 1;
  b.attack = null;
  b.transition = def.transition;
  b.next = 30;
  clearHazards(w);
  for (const pr of w.projectiles) if (!pr.friendly) pr.dead = true;
  b.beam = null;
  b.orbit = [];
  for (const fx of ph.enter ?? []) {
    if (fx === 'flood') {
      // La navata si allaga: onde periodiche e due correnti che spingono verso il centro.
      w.waveEvery = 330;
      w.waveTimer = 170;
      const h = ARENA.y1 - ARENA.y0;
      w.currents.push(
        { x: ARENA.x0, y: ARENA.y0, w: 70, h, dx: 1, dy: 0, strength: 34 },
        { x: ARENA.x1 - 70, y: ARENA.y0, w: 70, h, dx: -1, dy: 0, strength: 34 },
      );
      w.flooded = true;
    } else if (fx === 'summon') {
      summon(w, e, def, 3);
    } else if (fx === 'crumble') {
      // Il pavimento cede: cinque buche, una ogni due secondi.
      schedulePits(w, 5, def.transition + 30, 120);
    } else if (fx === 'silence') {
      // Tre zone di silenzio intermittenti fino alla fine dello scontro.
      for (let i = 0; i < 3; i++) {
        const x = w.rng.combat.range(ARENA.x0 + 50, ARENA.x1 - 50);
        const y = w.rng.combat.range(ARENA.y0 + 50, ARENA.y1 - 50);
        w.silences.push({ x, y, r: 42, period: 4, offset: i * 2, from: w.tick + def.transition, until: Infinity });
      }
    }
  }
  w.emit({ type: 'bossPhase', phase: b.phase, x: e.x, y: e.y, banner: ph.bannerKey ?? null });
}

/** Movimento tra un attacco e l'altro. */
function idleMove(w: World, e: Enemy, def: BossDef, out: { x: number; y: number }): void {
  const p = w.player;
  let tx = e.x;
  let ty = e.y;
  if (def.move === 'float') {
    // Galleggia tra il centro alto della stanza e il giocatore.
    tx = (CENTER.x * 2 + p.x) / 3;
    ty = Math.min(150, (CENTER.y - 40 + p.y * 0.5) / 1.5);
  } else if (def.move === 'chase') {
    tx = p.x;
    ty = p.y;
  } else {
    tx = CENTER.x;
    ty = 92;
  }
  const mx = tx - e.x;
  const my = ty - e.y;
  const m = Math.hypot(mx, my);
  const stop = def.move === 'chase' ? e.def.radius + PLAYER_R + 18 : 4;
  if (m > stop) {
    out.x = (mx / m) * e.def.speed;
    out.y = (my / m) * e.def.speed;
  }
}

/** Aggiorna il boss e scrive in `out` il movimento desiderato (px/s). */
export function updateBoss(w: World, e: Enemy, out: { x: number; y: number }): void {
  const b = e.boss!;
  const def = bossDef(b);
  const p = w.player;
  out.x = 0;
  out.y = 0;
  const nextPhase = def.phases[b.phase];
  if (nextPhase && e.hp <= e.maxHp * nextPhase.at) enterPhase(w, e, b, def, b.phase);
  if (b.transition > 0) {
    b.transition--;
    e.state = 'recover';
    return;
  }
  const dx = p.x - e.x;
  const dy = p.y - e.y;
  const dist = Math.hypot(dx, dy) || 1;
  const phase = def.phases[b.phase - 1];

  if (!b.attack) {
    e.state = 'idle';
    idleMove(w, e, def, out);
    if (--b.next <= 0) {
      const pool = phase.attacks.filter((a) => a !== b.last);
      b.attack = w.rng.combat.pick(pool.length > 0 ? pool : phase.attacks);
      b.last = b.attack;
      b.at = 0;
      b.rep = 0;
      b.hit = false;
      b.aimX = dx / dist;
      b.aimY = dy / dist;
      b.tx = p.x;
      b.ty = p.y;
      b.angle = w.rng.combat.range(0, TAU);
      w.emit({ type: 'windup', x: e.x, y: e.y, ai: 'boss' });
    }
    return;
  }

  const A = def.attacks[b.attack];
  // Il danno degli attacchi passa dal moltiplicatore del boss (curva di difficoltà, M7).
  const dmgMul = def.damageMul ?? 1;
  const P = (k: string) => (k === 'damage' || k === 'bulletDamage' || k === 'waveDamage' ? Math.round(ap(A, k) * dmgMul) : ap(A, k));
  const t = ++b.at;
  let done = false;
  switch (A.verb) {
    case 'pipes': {
      const cast = P('cast');
      const reps = Math.max(1, P('repeats'));
      const gap = P('repeatGap');
      e.state = t < cast ? 'windup' : 'act';
      const k = t - cast;
      if (k >= 0 && k % Math.max(1, gap) === 0 && k / Math.max(1, gap) < reps) {
        const n = P('count');
        addHazard(w, 'pipe', p.x, p.y, P('radius'), A.windup, P('act'), P('damage'));
        for (let i = 1; i < n; i++) {
          const a = b.angle + (i / (n - 1)) * TAU;
          addHazard(w, 'pipe', p.x + Math.cos(a) * P('spread'), p.y + Math.sin(a) * P('spread'), P('radius'), A.windup, P('act'), P('damage'));
        }
        b.angle += 0.6;
      }
      done = t >= cast + (reps - 1) * gap + A.windup + 24;
      break;
    }
    case 'fan': {
      if (t <= A.windup) {
        e.state = 'windup';
        if (t < A.windup - 8) {
          b.aimX = dx / dist;
          b.aimY = dy / dist;
        }
        break;
      }
      e.state = 'act';
      const volleys = P('volleys');
      const gap = P('gap');
      const k = t - A.windup - 1;
      if (k % gap === 0 && k / gap < volleys) {
        const n = P('bullets');
        const spread = P('spread');
        const base = Math.atan2(b.aimY, b.aimX);
        const off = (k / gap) % 2 === 1 ? spread / (n - 1) / 2 : 0;
        for (let i = 0; i < n; i++) shoot(w, e.x, e.y, base - spread / 2 + (i / (n - 1)) * spread + off, P('speed'), P('damage'));
        w.emit({ type: 'shoot', x: e.x, y: e.y });
      }
      done = k >= volleys * gap + 30;
      break;
    }
    case 'ring': {
      if (t === 1) addHazard(w, 'slam', e.x, e.y, P('radius'), A.windup, 6, P('damage'));
      if (t < A.windup) {
        e.state = 'windup';
        break;
      }
      e.state = 'act';
      const n = P('ring');
      const rings = Math.max(1, P('rings'));
      const k = t - A.windup;
      if (k % P('ringGap') === 0 && k / P('ringGap') < rings) {
        ring(w, e.x, e.y, n, b.angle + ((k / P('ringGap')) % 2) * (Math.PI / n), P('speed'), P('bulletDamage'));
        if (k === 0) w.emit({ type: 'slam', x: e.x, y: e.y, r: P('radius') });
      }
      done = k >= (rings - 1) * P('ringGap') + 50;
      break;
    }
    case 'pull': {
      if (t === 1) addHazard(w, 'slam', e.x, e.y, P('radius'), A.windup, 8, P('damage'));
      if (t < A.windup) {
        e.state = 'windup';
        if (p.state !== 'dash') {
          p.x -= (dx / dist) * (P('pull') / 60);
          p.y -= (dy / dist) * (P('pull') / 60);
          collideArena(w, p, PLAYER_R);
        }
        break;
      }
      e.state = 'act';
      if (t === A.windup) w.emit({ type: 'slam', x: e.x, y: e.y, r: P('radius') });
      done = t >= A.windup + 30;
      break;
    }
    case 'spiral': {
      if (t <= A.windup) {
        e.state = 'windup';
        break;
      }
      e.state = 'act';
      const k = t - A.windup;
      const arms = Math.max(1, P('arms'));
      if (k % P('every') === 0 && k <= P('duration')) {
        for (let i = 0; i < arms; i++) shoot(w, e.x, e.y, b.angle + (i / arms) * TAU, P('speed'), P('damage'));
        b.angle += P('step');
      }
      done = k >= P('duration') + 20;
      break;
    }
    case 'flood': {
      e.state = t < A.windup ? 'windup' : 'act';
      if (t === 1) spawnWave(w, 1, P('waveDamage'));
      if (t === 40) spawnWave(w, -1, P('waveDamage'));
      if (t === 30) {
        for (let i = 0; i < P('pipes'); i++) {
          const x = w.rng.combat.range(ARENA.x0 + 20, ARENA.x1 - 20);
          const y = w.rng.combat.range(ARENA.y0 + 20, ARENA.y1 - 20);
          addHazard(w, 'pipe', x, y, P('radius'), A.windup, 6, P('damage'));
        }
      }
      done = t >= 150;
      break;
    }
    case 'charge': {
      // Ogni ripetizione: telegrafo (il primo lungo, poi `gap`), mira bloccata negli ultimi 8 tick, poi la corsa.
      const wind = b.rep === 0 ? A.windup : P('gap');
      const run = P('ticks');
      if (t <= wind) {
        e.state = 'windup';
        if (t < wind - 8) {
          b.aimX = dx / dist;
          b.aimY = dy / dist;
        }
        break;
      }
      e.state = 'act';
      out.x = b.aimX * P('speed');
      out.y = b.aimY * P('speed');
      if (!b.hit && dist < e.def.radius + PLAYER_R + 2 && hurtPlayer(w, P('damage'), b.aimX, b.aimY, e) > 0) b.hit = true;
      const wall = e.x <= ARENA.x0 + e.def.radius + 1 || e.x >= ARENA.x1 - e.def.radius - 1 || e.y <= ARENA.y0 + e.def.radius + 1 || e.y >= ARENA.y1 - e.def.radius - 1;
      if (t >= wind + run || (wall && t > wind + 4)) {
        if (wall) w.emit({ type: 'slam', x: e.x, y: e.y, r: 18 });
        b.rep++;
        b.at = 0;
        b.hit = false;
        done = b.rep >= Math.max(1, P('count'));
      }
      break;
    }
    case 'leap': {
      // Il bersaglio è dove eri all'inizio: il cerchio a terra è il telegrafo.
      if (t === 1) addHazard(w, 'slam', b.tx, b.ty, P('radius'), A.windup, 6, P('damage'));
      if (t < A.windup) {
        e.state = 'windup';
        break;
      }
      e.state = 'act';
      if (t === A.windup) {
        e.x = e.px = clamp(b.tx, ARENA.x0 + e.def.radius, ARENA.x1 - e.def.radius);
        e.y = e.py = clamp(b.ty, ARENA.y0 + e.def.radius, ARENA.y1 - e.def.radius);
        if (P('ring') > 0) ring(w, e.x, e.y, P('ring'), b.angle, P('speed'), P('bulletDamage'));
        w.emit({ type: 'slam', x: e.x, y: e.y, r: P('radius') });
      }
      done = t >= A.windup + 34;
      break;
    }
    case 'rain': {
      e.state = t < A.windup ? 'windup' : 'act';
      const n = P('count');
      const gap = Math.max(1, P('gap'));
      if (t >= 1 && (t - 1) % gap === 0 && (t - 1) / gap < n) {
        const i = (t - 1) / gap;
        // Il primo colpo cade sul giocatore, gli altri sparsi per l'arena.
        const x = i === 0 ? p.x : w.rng.combat.range(ARENA.x0 + 16, ARENA.x1 - 16);
        const y = i === 0 ? p.y : w.rng.combat.range(ARENA.y0 + 16, ARENA.y1 - 16);
        addHazard(w, 'pipe', x, y, P('radius'), A.windup, 6, P('damage'));
      }
      done = t >= n * gap + A.windup + 20;
      break;
    }
    case 'toll': {
      // Rintocchi: anelli d'urto dal boss, da attraversare con lo scatto.
      e.state = t < A.windup ? 'windup' : 'act';
      const k = t - A.windup;
      const gap = Math.max(1, P('gap'));
      if (k >= 0 && k % gap === 0 && k / gap < P('count')) addToll(w, e.x, e.y, P('damage'), P('speed'));
      done = k >= (P('count') - 1) * gap + 30;
      break;
    }
    case 'hush': {
      // Zone di silenzio: compaiono subito come contorno e si attivano alla fine del telegrafo.
      e.state = t < A.windup ? 'windup' : 'act';
      if (t === 1) {
        for (let i = 0; i < Math.max(1, P('count')); i++) {
          const x = i === 0 ? p.x : w.rng.combat.range(ARENA.x0 + 40, ARENA.x1 - 40);
          const y = i === 0 ? p.y : w.rng.combat.range(ARENA.y0 + 40, ARENA.y1 - 40);
          w.silences.push({ x, y, r: P('radius'), period: 0, offset: 0, from: w.tick + A.windup, until: w.tick + A.windup + P('duration') });
        }
      }
      done = t >= A.windup + 20;
      break;
    }
    case 'summon': {
      e.state = t < A.windup ? 'windup' : 'act';
      if (t === A.windup) summon(w, e, def, P('count'));
      done = t >= A.windup + 30;
      break;
    }
    case 'beam': {
      // Raggio che ruota come una lancetta: parte di lato rispetto a te e ti spazza addosso.
      const dur = P('duration');
      const len = P('length') || 260;
      if (t === 1) {
        b.side = w.rng.combat.chance(0.5) ? 1 : -1;
        b.angle = Math.atan2(dy, dx) - (b.side * P('sweep')) / 2;
      }
      if (t <= A.windup) {
        e.state = 'windup';
        b.beam = { ang: b.angle, len, on: false };
        break;
      }
      e.state = 'act';
      const k = t - A.windup;
      const ang = b.angle + b.side * P('sweep') * (k / dur);
      b.beam = { ang, len, on: true };
      const x1 = e.x + Math.cos(ang) * len;
      const y1 = e.y + Math.sin(ang) * len;
      if (p.state !== 'dash' && segDist(p.x, p.y, e.x, e.y, x1, y1) < 5 + PLAYER_R) hurtPlayer(w, P('damage'), Math.cos(ang + Math.PI / 2), Math.sin(ang + Math.PI / 2), e);
      if (k >= dur) {
        b.beam = null;
        done = true;
      }
      break;
    }
    case 'wall': {
      // Un muro di note avanza da un lato all'altro: si passa solo dal varco, che cambia a ogni muro.
      e.state = t < A.windup ? 'windup' : 'act';
      if (t === 1) b.side = p.x < CENTER.x ? 1 : -1;
      const every = Math.max(1, P('every'));
      const k = t - A.windup;
      if (k >= 0 && k % every === 0 && k / every < P('count')) {
        const gapH = P('gap');
        b.gapY = w.rng.combat.range(ARENA.y0 + gapH, ARENA.y1 - gapH);
        const x = b.side > 0 ? ARENA.x0 + 4 : ARENA.x1 - 4;
        for (let y = ARENA.y0 + 4; y < ARENA.y1; y += P('spacing')) {
          if (Math.abs(y - b.gapY) < gapH / 2) continue;
          addShot(w, { x, y, vx: b.side * P('speed'), vy: 0, damage: P('damage'), life: 600, r: 3 });
        }
        w.emit({ type: 'shoot', x, y: CENTER.y });
      }
      done = k >= (P('count') - 1) * every + 40;
      break;
    }
    case 'orbit': {
      // Proiettili che girano attorno al boss, poi partono tutti insieme verso l'esterno.
      const n = P('count');
      const r = P('radius');
      const hold = P('hold');
      if (t <= A.windup) {
        e.state = 'windup';
        break;
      }
      e.state = 'act';
      const k = t - A.windup;
      if (k === 1) {
        b.orbit = [];
        for (let i = 0; i < n; i++) b.orbit.push(addShot(w, { x: e.x, y: e.y, vx: 0, vy: 0, damage: P('damage'), life: hold + 400 }));
      }
      const spin = b.angle + k * P('spin');
      b.orbit.forEach((pr, i) => {
        if (pr.dead) return;
        const a = spin + (i / n) * TAU;
        if (k < hold) {
          const rr = Math.min(r, (k / 20) * r);
          pr.px = pr.x;
          pr.py = pr.y;
          pr.x = e.x + Math.cos(a) * rr;
          pr.y = e.y + Math.sin(a) * rr;
        } else if (k === hold) {
          pr.vx = Math.cos(a) * P('speed');
          pr.vy = Math.sin(a) * P('speed');
        }
      });
      if (k === hold) w.emit({ type: 'shoot', x: e.x, y: e.y });
      if (k >= hold + 20) {
        b.orbit = [];
        done = true;
      }
      break;
    }
    case 'staff': {
      // Pentagramma: cinque corsie orizzontali, alcune si accendono; quella libera cambia a ogni battuta.
      e.state = t < A.windup ? 'windup' : 'act';
      const every = Math.max(1, P('every'));
      const k = t - 1;
      if (k % every === 0 && k / every < P('count')) {
        const lanes = 5;
        const h = (ARENA.y1 - ARENA.y0) / (lanes + 1);
        const safe = w.rng.combat.int(lanes);
        const safe2 = (safe + 2 + w.rng.combat.int(2)) % lanes;
        for (let i = 0; i < lanes; i++) {
          if (i === safe || (P('free') > 1 && i === safe2)) continue;
          const y = ARENA.y0 + h * (i + 1);
          hazardLine(w, ARENA.x0 + 10, y, ARENA.x1 - 10, y, P('radius'), A.windup, P('damage'));
        }
      }
      done = k >= (P('count') - 1) * every + A.windup + 20;
      break;
    }
    case 'mirror': {
      // Specchio: compare dalla parte opposta della stanza rispetto a te e ti risponde con un ventaglio.
      const gap = P('gap');
      const k = t % gap;
      if (k === 1) {
        b.tx = clamp(CENTER.x * 2 - p.x, ARENA.x0 + 20, ARENA.x1 - 20);
        b.ty = clamp(CENTER.y * 2 - p.y, ARENA.y0 + 20, ARENA.y1 - 20);
        addHazard(w, 'emerge', b.tx, b.ty, e.def.radius + 4, Math.max(21, gap - 12), 4, 0);
      }
      e.state = k < gap - 12 ? 'windup' : 'act';
      if (k === gap - 12) {
        e.x = e.px = b.tx;
        e.y = e.py = b.ty;
        const n = P('bullets');
        const base = Math.atan2(p.y - e.y, p.x - e.x);
        for (let i = 0; i < n; i++) shoot(w, e.x, e.y, base - P('spread') / 2 + (i / Math.max(1, n - 1)) * P('spread'), P('speed'), P('damage'));
        w.emit({ type: 'shoot', x: e.x, y: e.y });
      }
      done = t >= gap * P('count') + 10;
      break;
    }
    case 'teleport': {
      // Tre cerchi dove potrebbe ricomparire; ricompare nel primo (vicino a te) con un anello di colpi.
      const gap = P('gap');
      const k = t % gap;
      if (k === 1) {
        const a = w.rng.combat.range(0, TAU);
        b.tx = clamp(p.x + Math.cos(a) * 46, ARENA.x0 + 20, ARENA.x1 - 20);
        b.ty = clamp(p.y + Math.sin(a) * 46, ARENA.y0 + 20, ARENA.y1 - 20);
        addHazard(w, 'slam', b.tx, b.ty, P('radius'), Math.max(21, gap - 10), 6, P('damage'));
        for (let i = 0; i < 2; i++) addHazard(w, 'emerge', w.rng.combat.range(ARENA.x0 + 30, ARENA.x1 - 30), w.rng.combat.range(ARENA.y0 + 30, ARENA.y1 - 30), P('radius'), Math.max(21, gap - 10), 2, 0);
      }
      e.state = k < gap - 10 ? 'windup' : 'act';
      if (k === gap - 10) {
        e.x = e.px = b.tx;
        e.y = e.py = b.ty;
        ring(w, e.x, e.y, P('ring'), b.angle + t, P('speed'), P('bulletDamage'));
        w.emit({ type: 'slam', x: e.x, y: e.y, r: P('radius') });
      }
      done = t >= gap * P('count') + 10;
      break;
    }
    case 'pages': {
      // Pagine che si voltano: una fascia di colpi attraversa la stanza colonna per colonna, con un varco.
      e.state = t < A.windup ? 'windup' : 'act';
      if (t === 1) {
        b.side = p.x < CENTER.x ? -1 : 1;
        b.gapY = w.rng.combat.range(ARENA.y0 + 40, ARENA.y1 - 40);
      }
      const every = Math.max(1, P('every'));
      const cols = P('columns');
      const k = t - 1;
      if (k % every === 0 && k / every < cols) {
        const i = k / every;
        const x = b.side > 0 ? ARENA.x0 + 14 + i * ((ARENA.x1 - ARENA.x0 - 28) / (cols - 1)) : ARENA.x1 - 14 - i * ((ARENA.x1 - ARENA.x0 - 28) / (cols - 1));
        // Il varco scende piano, come il bordo della pagina.
        const gy = b.gapY + Math.sin(i * 0.5) * 30;
        for (let y = ARENA.y0 + 12; y < ARENA.y1 - 6; y += P('radius') * 1.9) {
          if (Math.abs(y - gy) < P('gap') / 2) continue;
          addHazard(w, 'pipe', x, y, P('radius'), A.windup, 6, P('damage'));
        }
      }
      done = k >= (cols - 1) * every + A.windup + 20;
      break;
    }
    case 'cross': {
      // Rintocchi a croce sotto di te: prima dritta, poi diagonale, alternate.
      e.state = t < A.windup ? 'windup' : 'act';
      const every = Math.max(1, P('every'));
      const k = t - 1;
      if (k % every === 0 && k / every < P('count')) {
        const diag = (k / every) % 2 === 1;
        const L = P('length');
        const r = P('radius');
        const cx = p.x;
        const cy = p.y;
        if (!diag) {
          hazardLine(w, cx - L, cy, cx + L, cy, r, A.windup, P('damage'));
          hazardLine(w, cx, cy - L, cx, cy + L, r, A.windup, P('damage'));
        } else {
          const d = L * 0.72;
          hazardLine(w, cx - d, cy - d, cx + d, cy + d, r, A.windup, P('damage'));
          hazardLine(w, cx - d, cy + d, cx + d, cy - d, r, A.windup, P('damage'));
        }
      }
      done = k >= (P('count') - 1) * every + A.windup + 20;
      break;
    }
    case 'homing': {
      // Note che cercano: partono lente a ventaglio e piegano verso di te per un po', poi tirano dritto.
      if (t <= A.windup) {
        e.state = 'windup';
        break;
      }
      e.state = 'act';
      const k = t - A.windup;
      const every = Math.max(1, P('every'));
      if (k % every === 1 && Math.floor(k / every) < P('volleys')) {
        const n = P('count');
        const base = Math.atan2(dy, dx) + Math.PI;
        for (let i = 0; i < n; i++) {
          const a = base - 1.2 + (i / Math.max(1, n - 1)) * 2.4;
          addShot(w, { x: e.x, y: e.y, vx: Math.cos(a) * P('speed'), vy: Math.sin(a) * P('speed'), damage: P('damage'), life: 420, home: P('turn'), homeT: P('homeTicks') });
        }
        w.emit({ type: 'shoot', x: e.x, y: e.y });
      }
      done = k >= P('volleys') * every + 30;
      break;
    }
  }
  if (done) {
    b.attack = null;
    b.next = Math.round(phase.idle * w.rules.bossIdle);
    e.state = 'idle';
  }
}
