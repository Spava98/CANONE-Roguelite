import type { World } from './world';
import type { Enemy, EnemyState } from './types';
import { PLAYER_R } from './types';
import type { EnemyDef } from '../../data/enemies';
import { collideArena, hurtPlayer } from './combat';
import { clamp } from '../../engine/math';

const NEVER = -99999;

export function createEnemy(w: World, def: EnemyDef, x: number, y: number): Enemy {
  return {
    id: w.nextId++, def, x, y, px: x, py: y, vx: 0, vy: 0,
    hp: def.hp, shield: 0, state: 'idle', t: 0, ax: 1, ay: 0,
    cd: 20 + w.rng.combat.int(50), flash: 0, hitDone: false,
    strafe: w.rng.combat.chance(0.5) ? 1 : -1, targetId: 0,
    lastPlayerHit: NEVER, lastEchoHit: NEVER, lastChord: NEVER, dead: false,
  };
}

function setState(e: Enemy, s: EnemyState): void {
  e.state = s;
  e.t = 0;
  if (s === 'windup') e.hitDone = false;
}

/** Mira che segue il giocatore fino agli ultimi tick del caricamento, poi si blocca: è la finestra di schivata. */
function trackAim(e: Enemy, nx: number, ny: number): void {
  if (e.t < e.def.windup - 8) {
    e.ax = nx;
    e.ay = ny;
  }
}

export function updateEnemies(w: World): void {
  const p = w.player;
  for (const e of w.enemies) {
    if (e.dead) continue;
    e.px = e.x;
    e.py = e.y;
    if (e.flash > 0) e.flash--;
    if (e.cd > 0) e.cd--;
    const def = e.def;
    const dx = p.x - e.x;
    const dy = p.y - e.y;
    const dist = Math.hypot(dx, dy) || 0.001;
    const nx = dx / dist;
    const ny = dy / dist;
    let mvx = 0;
    let mvy = 0;
    e.t++;

    switch (def.ai) {
      case 'rusher':
        if (e.state === 'idle') {
          mvx = nx * def.speed;
          mvy = ny * def.speed;
          if (dist < def.range && e.cd <= 0) {
            setState(e, 'windup');
            e.ax = nx;
            e.ay = ny;
            w.emit({ type: 'windup', x: e.x, y: e.y, ai: def.ai });
          }
        } else if (e.state === 'windup') {
          trackAim(e, nx, ny);
          if (e.t >= def.windup) {
            setState(e, 'act');
            w.emit({ type: 'lunge', x: e.x, y: e.y });
          }
        } else if (e.state === 'act') {
          mvx = e.ax * def.lungeSpeed!;
          mvy = e.ay * def.lungeSpeed!;
          if (!e.hitDone && dist < def.radius + PLAYER_R + 2) {
            if (hurtPlayer(w, def.damage, e.ax, e.ay)) e.hitDone = true;
          }
          if (e.t >= def.act) setState(e, 'recover');
        } else if (e.t >= def.recover) {
          setState(e, 'idle');
          e.cd = def.cooldown;
        }
        break;

      case 'shooter':
        if (e.state === 'idle') {
          if (dist < def.keepMin!) {
            mvx = -nx * def.speed;
            mvy = -ny * def.speed;
          } else if (dist > def.keepMax!) {
            mvx = nx * def.speed;
            mvy = ny * def.speed;
          } else {
            if (w.rng.combat.chance(0.012)) e.strafe = -e.strafe;
            mvx = -ny * def.speed * 0.55 * e.strafe;
            mvy = nx * def.speed * 0.55 * e.strafe;
          }
          if (e.cd <= 0 && dist < def.range) {
            setState(e, 'windup');
            e.ax = nx;
            e.ay = ny;
            w.emit({ type: 'windup', x: e.x, y: e.y, ai: def.ai });
          }
        } else if (e.state === 'windup') {
          trackAim(e, nx, ny);
          if (e.t >= def.windup) {
            setState(e, 'act');
            const sp = def.projSpeed!;
            w.projectiles.push({
              x: e.x + e.ax * 7, y: e.y + e.ay * 7, px: e.x + e.ax * 7, py: e.y + e.ay * 7,
              vx: e.ax * sp, vy: e.ay * sp, r: 3, damage: def.damage, life: 360, bounce: false, dead: false,
            });
            w.emit({ type: 'shoot', x: e.x, y: e.y });
          }
        } else if (e.state === 'act') {
          if (e.t >= def.act) setState(e, 'recover');
        } else if (e.t >= def.recover) {
          setState(e, 'idle');
          e.cd = def.cooldown + w.rng.combat.int(40);
        }
        break;

      case 'slammer':
        if (e.state === 'idle') {
          mvx = nx * def.speed;
          mvy = ny * def.speed;
          if (dist < def.range && e.cd <= 0) {
            setState(e, 'windup');
            w.emit({ type: 'windup', x: e.x, y: e.y, ai: def.ai });
          }
        } else if (e.state === 'windup') {
          if (e.t >= def.windup) {
            setState(e, 'act');
            w.emit({ type: 'slam', x: e.x, y: e.y, r: def.slamRadius! });
            if (dist < def.slamRadius! + PLAYER_R * 0.5) hurtPlayer(w, def.damage, nx, ny);
          }
        } else if (e.state === 'act') {
          if (e.t >= def.act) setState(e, 'recover');
        } else if (e.t >= def.recover) {
          setState(e, 'idle');
          e.cd = def.cooldown;
        }
        break;

      case 'support':
        if (e.state === 'idle') {
          let ally: Enemy | null = null;
          let needy: Enemy | null = null;
          let allyD = Infinity;
          let needyD = Infinity;
          for (const o of w.enemies) {
            if (o === e || o.dead || o.def.ai === 'support') continue;
            const d = Math.hypot(o.x - e.x, o.y - e.y);
            if (d < allyD) {
              allyD = d;
              ally = o;
            }
            if (o.shield <= 0 && d < def.shieldRange! && d < needyD) {
              needyD = d;
              needy = o;
            }
          }
          if (dist < def.keepMin!) {
            mvx = -nx * def.speed;
            mvy = -ny * def.speed;
          } else if (ally && allyD > 55) {
            mvx = ((ally.x - e.x) / allyD) * def.speed * 0.7;
            mvy = ((ally.y - e.y) / allyD) * def.speed * 0.7;
          }
          if (e.cd <= 0 && needy) {
            e.targetId = needy.id;
            setState(e, 'windup');
            w.emit({ type: 'windup', x: e.x, y: e.y, ai: def.ai });
          }
        } else if (e.state === 'windup') {
          if (e.t >= def.windup) {
            setState(e, 'act');
            const target = w.enemies.find((o) => o.id === e.targetId && !o.dead);
            if (target) {
              target.shield = def.shieldAmount!;
              w.emit({ type: 'shield', x: e.x, y: e.y, tx: target.x, ty: target.y });
            }
          }
        } else if (e.state === 'act') {
          if (e.t >= def.act) setState(e, 'recover');
        } else if (e.t >= def.recover) {
          setState(e, 'idle');
          e.cd = def.cooldown;
        }
        break;
    }

    e.x += (mvx + e.vx) / 60;
    e.y += (mvy + e.vy) / 60;
    e.vx *= 0.86;
    e.vy *= 0.86;
    collideArena(w, e, def.radius);
  }
  separate(w);
}

// Griglia riusata a ogni tick per tenere separati i nemici senza confronti n².
const CELL = 24;
const COLS = 21;
const ROWS = 12;
const grid: Enemy[][] = Array.from({ length: COLS * ROWS }, () => []);

function separate(w: World): void {
  for (const c of grid) c.length = 0;
  for (const e of w.enemies) {
    if (e.dead) continue;
    const cx = clamp(Math.floor(e.x / CELL), 0, COLS - 1);
    const cy = clamp(Math.floor(e.y / CELL), 0, ROWS - 1);
    grid[cy * COLS + cx].push(e);
  }
  for (const e of w.enemies) {
    if (e.dead) continue;
    const cx = clamp(Math.floor(e.x / CELL), 0, COLS - 1);
    const cy = clamp(Math.floor(e.y / CELL), 0, ROWS - 1);
    for (let gy = Math.max(0, cy - 1); gy <= Math.min(ROWS - 1, cy + 1); gy++) {
      for (let gx = Math.max(0, cx - 1); gx <= Math.min(COLS - 1, cx + 1); gx++) {
        for (const o of grid[gy * COLS + gx]) {
          if (o.id <= e.id) continue;
          const dx = o.x - e.x;
          const dy = o.y - e.y;
          const min = e.def.radius + o.def.radius;
          const d2 = dx * dx + dy * dy;
          if (d2 >= min * min) continue;
          const d = Math.sqrt(d2);
          const nx = d > 0.01 ? dx / d : 1;
          const ny = d > 0.01 ? dy / d : 0;
          const push = (min - d) * 0.25;
          e.x -= nx * push;
          e.y -= ny * push;
          o.x += nx * push;
          o.y += ny * push;
        }
      }
    }
  }
}
