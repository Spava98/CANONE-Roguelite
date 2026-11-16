import type { World } from './world';
import type { Enemy } from './types';
import { ARENA, CENTER, PLAYER_R } from './types';
import { BOSSES } from '../../data/bosses';
import { TAU } from '../../engine/math';
import { addHazard, spawnWave } from './environment';
import { collideArena } from './combat';

/** Stato dell'Organaro Annegato: fase, attacco in corso e tempi. */
export interface BossState {
  phase: 1 | 2;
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
}

export function createBossState(): BossState {
  return { phase: 1, attack: null, at: 0, next: 80, last: '', transition: 0, angle: 0, aimX: 0, aimY: 1 };
}

function shoot(w: World, x: number, y: number, ang: number, speed: number, damage: number): void {
  w.projectiles.push({ x, y, px: x, py: y, vx: Math.cos(ang) * speed, vy: Math.sin(ang) * speed, r: 3, damage, life: 420, bounce: false, friendly: false, dead: false });
}

/** Seconda fase: la navata si allaga. Arrivano onde periodiche e due correnti spingono verso il centro. */
function startPhase2(w: World, e: Enemy, b: BossState): void {
  const def = BOSSES.organaro;
  b.phase = 2;
  b.attack = null;
  b.transition = def.transition;
  b.next = 30;
  w.hazards.length = 0;
  for (const pr of w.projectiles) if (!pr.friendly) pr.dead = true;
  w.waveEvery = 330;
  w.waveTimer = 170;
  const h = ARENA.y1 - ARENA.y0;
  w.currents.push(
    { x: ARENA.x0, y: ARENA.y0, w: 70, h, dx: 1, dy: 0, strength: 34 },
    { x: ARENA.x1 - 70, y: ARENA.y0, w: 70, h, dx: -1, dy: 0, strength: 34 },
  );
  w.flooded = true;
  w.emit({ type: 'bossPhase', phase: 2, x: e.x, y: e.y });
}

/** Aggiorna il boss e scrive in `out` il movimento desiderato (px/s). */
export function updateBoss(w: World, e: Enemy, out: { x: number; y: number }): void {
  const b = e.boss!;
  const def = BOSSES.organaro;
  const p = w.player;
  out.x = 0;
  out.y = 0;
  if (b.phase === 1 && e.hp <= e.maxHp * def.phase2At) startPhase2(w, e, b);
  if (b.transition > 0) {
    b.transition--;
    e.state = 'recover';
    return;
  }
  const dx = p.x - e.x;
  const dy = p.y - e.y;
  const dist = Math.hypot(dx, dy) || 1;

  if (!b.attack) {
    e.state = 'idle';
    // Galleggia tra il centro alto della navata e il giocatore.
    const tx = (CENTER.x * 2 + p.x) / 3;
    const ty = Math.min(150, (CENTER.y - 40 + p.y * 0.5) / 1.5);
    const mx = tx - e.x;
    const my = ty - e.y;
    const m = Math.hypot(mx, my);
    if (m > 4) {
      out.x = (mx / m) * e.def.speed;
      out.y = (my / m) * e.def.speed;
    }
    if (--b.next <= 0) {
      const pool = (b.phase === 1 ? def.phase1 : def.phase2).filter((a) => a !== b.last);
      b.attack = w.rng.combat.pick(pool);
      b.last = b.attack;
      b.at = 0;
      b.aimX = dx / dist;
      b.aimY = dy / dist;
      b.angle = w.rng.combat.range(0, TAU);
      w.emit({ type: 'windup', x: e.x, y: e.y, ai: 'boss' });
    }
    return;
  }

  const A = def.attacks[b.attack];
  const t = ++b.at;
  let done = false;
  switch (b.attack) {
    case 'canne': {
      e.state = t < A.cast ? 'windup' : 'act';
      const last = b.phase === 2 ? A.cast + 40 : A.cast;
      if (t === A.cast || (b.phase === 2 && t === A.cast + 40)) {
        const n = b.phase === 2 ? A.count2 : A.count;
        addHazard(w, 'pipe', p.x, p.y, A.radius, A.windup, A.act, A.damage);
        for (let i = 1; i < n; i++) {
          const a = b.angle + (i / (n - 1)) * TAU;
          addHazard(w, 'pipe', p.x + Math.cos(a) * A.spread, p.y + Math.sin(a) * A.spread, A.radius, A.windup, A.act, A.damage);
        }
        b.angle += 0.6;
      }
      done = t >= last + A.windup + 24;
      break;
    }
    case 'accordo': {
      if (t <= A.windup) {
        e.state = 'windup';
        if (t < A.windup - 8) {
          b.aimX = dx / dist;
          b.aimY = dy / dist;
        }
        break;
      }
      e.state = 'act';
      const volleys = b.phase === 2 ? A.volleys2 : A.volleys;
      const k = t - A.windup - 1;
      if (k % A.gap === 0 && k / A.gap < volleys) {
        const n = b.phase === 2 ? A.bullets2 : A.bullets;
        const base = Math.atan2(b.aimY, b.aimX);
        const off = (k / A.gap) % 2 === 1 ? A.spread / (n - 1) / 2 : 0;
        for (let i = 0; i < n; i++) shoot(w, e.x, e.y, base - A.spread / 2 + (i / (n - 1)) * A.spread + off, A.speed, A.damage);
        w.emit({ type: 'shoot', x: e.x, y: e.y });
      }
      done = k >= volleys * A.gap + 30;
      break;
    }
    case 'pedale': {
      if (t === 1) addHazard(w, 'slam', e.x, e.y, A.radius, A.windup, 6, A.damage);
      if (t < A.windup) {
        e.state = 'windup';
        break;
      }
      e.state = 'act';
      const n = b.phase === 2 ? A.ring2 : A.ring;
      if (t === A.windup) {
        for (let i = 0; i < n; i++) shoot(w, e.x, e.y, b.angle + (i / n) * TAU, A.speed, A.bulletDamage);
        w.emit({ type: 'slam', x: e.x, y: e.y, r: A.radius });
      }
      if (b.phase === 2 && t === A.windup + 20) {
        for (let i = 0; i < n; i++) shoot(w, e.x, e.y, b.angle + Math.PI / n + (i / n) * TAU, A.speed, A.bulletDamage);
      }
      done = t >= A.windup + 50;
      break;
    }
    case 'risucchio': {
      if (t === 1) addHazard(w, 'slam', e.x, e.y, A.radius, A.windup, 8, A.damage);
      if (t < A.windup) {
        e.state = 'windup';
        if (p.state !== 'dash') {
          p.x -= (dx / dist) * (A.pull / 60);
          p.y -= (dy / dist) * (A.pull / 60);
          collideArena(w, p, PLAYER_R);
        }
        break;
      }
      e.state = 'act';
      if (t === A.windup) w.emit({ type: 'slam', x: e.x, y: e.y, r: A.radius });
      done = t >= A.windup + 30;
      break;
    }
    case 'toccata': {
      if (t <= A.windup) {
        e.state = 'windup';
        break;
      }
      e.state = 'act';
      const k = t - A.windup;
      if (k % A.every === 0 && k <= A.duration) {
        shoot(w, e.x, e.y, b.angle, A.speed, A.damage);
        shoot(w, e.x, e.y, b.angle + Math.PI, A.speed, A.damage);
        b.angle += A.step;
      }
      done = k >= A.duration + 20;
      break;
    }
    case 'diluvio': {
      e.state = t < A.windup ? 'windup' : 'act';
      if (t === 1) spawnWave(w, 1, A.waveDamage);
      if (t === 40) spawnWave(w, -1, A.waveDamage);
      if (t === 30) {
        for (let i = 0; i < A.pipes; i++) {
          const x = w.rng.combat.range(ARENA.x0 + 20, ARENA.x1 - 20);
          const y = w.rng.combat.range(ARENA.y0 + 20, ARENA.y1 - 20);
          addHazard(w, 'pipe', x, y, A.radius, A.windup, 6, A.damage);
        }
      }
      done = t >= 150;
      break;
    }
    default:
      done = true;
  }
  if (done) {
    b.attack = null;
    b.next = b.phase === 1 ? def.idle[0] : def.idle[1];
    e.state = 'idle';
  }
}
