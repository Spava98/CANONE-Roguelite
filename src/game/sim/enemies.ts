import { T } from '../tuning';
import type { World } from './world';
import type { Enemy, EnemyState } from './types';
import { MAX_VOICES, PLAYER_R } from './types';
import { ENEMIES, type EnemyDef } from '../../data/enemies';
import { DIFFICULTY } from '../../data/difficulty';
import { MIN_WINDUP_TICKS } from '../../data/contrappunto';
import { ELITE_BASE_HP, ELITE_BY_ID } from '../../data/elites';
import { addHazard, currentAt } from './environment';
import { addShot, collideArena, hitEnemy, hurtPlayer } from './combat';
import { createStatusMap, isStunned } from './status';
import { updateBoss } from './boss';
import { ARENA } from './types';
import { TAU, clamp } from '../../engine/math';

const NEVER = -99999;

/** Crea un nemico. La vita cresce con la profondità (vedi DIFFICULTY). */
export function createEnemy(w: World, def: EnemyDef, x: number, y: number, depth = 0, parentId = 0, eliteId: string | null = null, hpMul = 1): Enemy {
  const elite = eliteId ? ELITE_BY_ID[eliteId] ?? null : null;
  const eliteMul = elite ? ELITE_BASE_HP * elite.hpMul : 1;
  const ruleHp = def.ai === 'boss' ? w.rules.bossHp : w.rules.enemyHp;
  const hp = Math.max(1, Math.round(def.hp * (1 + DIFFICULTY.hpPerLayer * depth) * eliteMul * hpMul * ruleHp));
  def = ruledDef(w, def);
  if (def.ai !== 'boss') w.seenEnemies.add(def.id);
  return {
    id: w.nextId++, def, x, y, px: x, py: y, vx: 0, vy: 0,
    hp, maxHp: hp, shield: 0, state: 'idle', t: 0, ax: 1, ay: 0,
    cd: 20 + w.rng.combat.int(50), flash: 0, hitDone: false,
    strafe: w.rng.combat.chance(0.5) ? 1 : -1, targetId: 0,
    lastHit: new Array(MAX_VOICES + 1).fill(NEVER), lastChord: NEVER, stolen: -1,
    status: createStatusMap(), under: false, bounces: 0, children: 0,
    parentId, summoned: parentId !== 0, boss: null, stuck: 0, lastReaction: NEVER, elite, eliteT: 0, dead: false,
  };
}

const ruled = new WeakMap<object, Map<EnemyDef, EnemyDef>>();

/** Il nemico secondo le regole della run: più veloce, telegrafi più brevi (mai sotto i 350 ms). */
function ruledDef(w: World, def: EnemyDef): EnemyDef {
  const r = w.rules;
  if (def.ai === 'boss' || (r.enemySpeed === 1 && r.windup === 1)) return def;
  let cache = ruled.get(r);
  if (!cache) ruled.set(r, (cache = new Map()));
  let d = cache.get(def);
  if (!d) {
    const windup = def.onBeat ? def.windup : Math.max(Math.min(def.windup, MIN_WINDUP_TICKS), Math.round(def.windup * r.windup));
    d = {
      ...def, speed: def.speed * r.enemySpeed, windup,
      ...(def.lungeSpeed ? { lungeSpeed: def.lungeSpeed * r.enemySpeed } : {}),
      ...(def.diveSpeed ? { diveSpeed: def.diveSpeed * r.enemySpeed } : {}),
    };
    cache.set(def, d);
  }
  return d;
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

const bossMove = { x: 0, y: 0 };

/** Danno di un nemico, con l'affisso Furioso. */
function edmg(e: Enemy): number {
  return e.def.damage * (e.elite?.damageMul ?? 1);
}

/** Effetti continui degli affissi élite: scudo che si rigenera, cura degli alleati. */
function updateElite(w: World, e: Enemy): void {
  const el = e.elite!;
  e.eliteT++;
  if (el.shieldRegen && e.eliteT % el.shieldRegen.every === 0) {
    e.shield = Math.max(e.shield, el.shieldRegen.amount);
    w.emit({ type: 'shield', x: e.x, y: e.y, tx: e.x, ty: e.y });
  }
  if (el.heal && e.eliteT % el.heal.every === 0) {
    for (const o of w.enemies) {
      if (o.dead || o.boss || Math.hypot(o.x - e.x, o.y - e.y) > el.heal.range) continue;
      o.hp = Math.min(o.maxHp, o.hp + o.maxHp * el.heal.frac);
      if (o !== e) w.emit({ type: 'shield', x: e.x, y: e.y, tx: o.x, ty: o.y });
    }
  }
}

/** Anello di note sparato da un nemico (schianti e fine carica degli ottoni). */
function enemyRing(w: World, e: Enemy, n: number, speed: number, damage: number): void {
  const off = w.rng.combat.range(0, Math.PI);
  for (let i = 0; i < n; i++) {
    const a = off + (i / n) * Math.PI * 2;
    addShot(w, { x: e.x, y: e.y, vx: Math.cos(a) * speed, vy: Math.sin(a) * speed, damage });
  }
  w.emit({ type: 'shoot', x: e.x, y: e.y });
}

export function updateEnemies(w: World): void {
  const p = w.player;
  // Dopo 20 secondi dall'ultima ondata chi scappa si stanca e viene incontro: nessuna stanza resta in stallo.
  const tired = w.roomTired;
  for (const e of w.enemies) {
    if (e.dead) continue;
    e.px = e.x;
    e.py = e.y;
    if (e.flash > 0) e.flash--;
    if (e.cd > 0) e.cd -= e.elite?.cooldownMul ? 1 / e.elite.cooldownMul : 1;
    if (e.elite) updateElite(w, e);
    const def = e.def;
    const dx = p.x - e.x;
    const dy = p.y - e.y;
    const dist = Math.hypot(dx, dy) || 0.001;
    const nx = dx / dist;
    const ny = dy / dist;
    let mvx = 0;
    let mvy = 0;
    // Stordito: niente IA, solo il contraccolpo e le correnti.
    const stunned = isStunned(e);
    if (!stunned) e.t++;
    // Nemici a tempo: l'attacco parte solo se il telegrafo finisce su un battito.
    if (def.onBeat && e.state === 'idle' && e.cd <= 0 && (w.tick + def.windup) % T.beatTicks !== 0) e.cd = 0.5;

    if (!stunned) switch (def.ai) {
      case 'rusher':
        if (e.state === 'idle') {
          mvx = nx * def.speed;
          mvy = ny * def.speed;
          if (dist < def.range && e.cd <= 0) {
            setState(e, 'windup');
            e.ax = nx;
            e.ay = ny;
            e.bounces = def.bounces ?? 0;
            w.emit({ type: 'windup', x: e.x, y: e.y, ai: def.ai });
          }
        } else if (e.state === 'windup') {
          trackAim(e, nx, ny);
          if (e.t >= def.windup) {
            setState(e, 'act');
            w.emit({ type: 'lunge', x: e.x, y: e.y });
          }
        } else if (e.state === 'act') {
          const sp = def.lungeSpeed!;
          // Risacca: rimbalza sul muro invece di fermarsi.
          if (e.bounces > 0) {
            const fx = e.x + (e.ax * sp) / 60;
            const fy = e.y + (e.ay * sp) / 60;
            const r = def.radius;
            if (fx < ARENA.x0 + r || fx > ARENA.x1 - r) {
              e.ax = -e.ax;
              e.bounces--;
            } else if (fy < ARENA.y0 + r || fy > ARENA.y1 - r) {
              e.ay = -e.ay;
              e.bounces--;
            }
          }
          mvx = e.ax * sp;
          mvy = e.ay * sp;
          if (!e.hitDone && dist < def.radius + PLAYER_R + 2) {
            if (hurtPlayer(w, edmg(e), e.ax, e.ay, e)) e.hitDone = true;
          }
          if (e.t >= def.act) {
            setState(e, 'recover');
            if (def.lungeShots) enemyRing(w, e, def.lungeShots, 85, Math.round(edmg(e) * 0.5));
          }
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
            const sx = e.x + e.ax * 7;
            const sy = e.y + e.ay * 7;
            const n = def.projCount ?? 1;
            const spread = def.projSpread ?? 0;
            const full = spread >= 6.28;
            const base = Math.atan2(e.ay, e.ax);
            for (let i = 0; i < n; i++) {
              const a = n === 1 ? base : full ? base + (i / n) * spread : base - spread / 2 + (i / (n - 1)) * spread;
              addShot(w, { x: sx, y: sy, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, damage: edmg(e) });
            }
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
            if (dist < def.slamRadius! + PLAYER_R * 0.5) hurtPlayer(w, edmg(e), nx, ny, e);
            if (def.slamShots) enemyRing(w, e, def.slamShots, 90, Math.round(edmg(e) * 0.5));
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
            if (o === e || o.dead || o.under || o.def.ai === 'support' || o.boss) continue;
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
          if (tired) {
            mvx = nx * def.speed * 0.5;
            mvy = ny * def.speed * 0.5;
          } else if (dist < def.keepMin!) {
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

      case 'thief': {
        // Ladro di Voci: punta la Voce attiva più vicina; rubata, scappa da te finché non muore.
        if (e.stolen < 0) {
          let best = -1;
          let bd = Infinity;
          for (let i = 0; i < w.voices.length; i++) {
            const v = w.voices[i];
            if (!v.active || v.stolenBy) continue;
            const d = Math.hypot(v.x - e.x, v.y - e.y);
            if (d < bd) {
              bd = d;
              best = i;
            }
          }
          if (best >= 0) {
            const v = w.voices[best];
            mvx = ((v.x - e.x) / (bd || 1)) * def.speed;
            mvy = ((v.y - e.y) / (bd || 1)) * def.speed;
            e.targetId = best + 1;
            if (bd < def.radius + PLAYER_R + 2) {
              e.stolen = best;
              v.stolenBy = e.id;
              e.targetId = 0;
              w.emit({ type: 'steal', x: e.x, y: e.y, voice: best });
            }
            break;
          }
          e.targetId = 0;
        }
        // Messo all'angolo smette di fuggire: lo si può sempre raggiungere.
        const cornered = Math.min(e.x - ARENA.x0, ARENA.x1 - e.x, e.y - ARENA.y0, ARENA.y1 - e.y) < 26;
        if (tired) {
          mvx = nx * def.speed * 0.5;
          mvy = ny * def.speed * 0.5;
        } else if (!cornered && dist < (e.stolen >= 0 ? def.keepMax! : def.keepMin!)) {
          mvx = -nx * def.speed * (e.stolen >= 0 ? 0.95 : 0.85);
          mvy = -ny * def.speed * (e.stolen >= 0 ? 0.95 : 0.85);
        } else {
          if (w.rng.combat.chance(0.01)) e.strafe = -e.strafe;
          mvx = -ny * def.speed * 0.5 * e.strafe;
          mvy = nx * def.speed * 0.5 * e.strafe;
        }
        break;
      }

      case 'spawner':
        if (e.state === 'idle') {
          if (tired) {
            mvx = nx * def.speed;
            mvy = ny * def.speed;
          } else if (dist < def.keepMin!) {
            mvx = -nx * def.speed * 2;
            mvy = -ny * def.speed * 2;
          } else {
            mvx = -ny * def.speed * e.strafe;
            mvy = nx * def.speed * e.strafe;
          }
          if (e.cd <= 0 && e.children < def.maxChildren!) {
            setState(e, 'windup');
            w.emit({ type: 'windup', x: e.x, y: e.y, ai: def.ai });
          }
        } else if (e.state === 'windup') {
          if (e.t >= def.windup) {
            setState(e, 'act');
            const count = Math.min(def.summonCount!, def.maxChildren! - e.children);
            const child = ENEMIES[def.summon!];
            for (let i = 0; i < count; i++) {
              const a = (i / count) * TAU + w.rng.combat.range(0, 1);
              w.spawns.push({ def: child, x: e.x + Math.cos(a) * 16, y: e.y + Math.sin(a) * 16, t: 10, depth: 0, parentId: e.id, elite: null, hpMul: 1 });
              e.children++;
            }
            w.emit({ type: 'summon', x: e.x, y: e.y });
          }
        } else if (e.state === 'act') {
          if (e.t >= def.act) setState(e, 'recover');
        } else if (e.t >= def.recover) {
          setState(e, 'idle');
          e.cd = def.cooldown;
        }
        break;

      case 'diver':
        if (e.state === 'idle') {
          // Sott'acqua: si avvicina senza poter essere colpito.
          e.under = true;
          mvx = nx * def.diveSpeed!;
          mvy = ny * def.diveSpeed!;
          // In una stanza in stallo (o spinto lontano dalle correnti) riemerge comunque sotto di te.
          if (e.cd <= 0 && (dist < def.range || w.roomTired)) {
            setState(e, 'windup');
            e.ax = p.x;
            e.ay = p.y;
            addHazard(w, 'emerge', p.x, p.y, def.emergeRadius!, def.windup, def.act, edmg(e));
          }
        } else if (e.state === 'windup') {
          const tx = e.ax - e.x;
          const ty = e.ay - e.y;
          const td = Math.hypot(tx, ty);
          if (td > 1) {
            const sp = Math.min(150, td * 60);
            mvx = (tx / td) * sp;
            mvy = (ty / td) * sp;
          }
          if (e.t >= def.windup) {
            setState(e, 'act');
            e.under = false;
            e.x = clamp(e.ax, ARENA.x0 + def.radius, ARENA.x1 - def.radius);
            e.y = clamp(e.ay, ARENA.y0 + def.radius, ARENA.y1 - def.radius);
            e.px = e.x;
            e.py = e.y;
            w.emit({ type: 'emerge', x: e.x, y: e.y });
          }
        } else if (e.state === 'act') {
          if (e.t >= def.act) setState(e, 'recover');
        } else if (e.t >= def.recover) {
          setState(e, 'idle');
          e.cd = def.cooldown;
          e.under = true;
          w.emit({ type: 'submerge', x: e.x, y: e.y });
        }
        break;

      case 'boss':
        updateBoss(w, e, bossMove);
        mvx = bossMove.x;
        mvy = bossMove.y;
        break;
    }

    const speed = w.stats.enemySpeed * (e.elite?.speedMul ?? 1);
    mvx *= speed;
    mvy *= speed;
    if (!e.boss) {
      const c = currentAt(w, e.x, e.y);
      if (c) {
        // Arpa eolia: le correnti spingono i nemici il triplo e li feriscono.
        const harsh = w.flags.has('currentsHurt');
        const k = (def.currentMult ?? 1) * (harsh ? 3 : 1);
        mvx += c.dx * c.strength * k;
        mvy += c.dy * c.strength * k;
        if (harsh && w.tick % 30 === 0) hitEnemy(w, e, { amount: 4, src: -1, dx: c.dx, dy: c.dy, knock: 0, hitstop: 0, heavy: false, combo: 0, kind: 'wave', depth: 1 });
      }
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
    if (e.dead || e.under) continue;
    const cx = clamp(Math.floor(e.x / CELL), 0, COLS - 1);
    const cy = clamp(Math.floor(e.y / CELL), 0, ROWS - 1);
    grid[cy * COLS + cx].push(e);
  }
  for (const e of w.enemies) {
    if (e.dead || e.under) continue;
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
          const push = (min - d) * 0.5;
          // Il boss non si sposta: spinge via gli altri.
          const we = e.boss ? 0 : o.boss ? 1 : 0.5;
          e.x -= nx * push * we;
          e.y -= ny * push * we;
          o.x += nx * push * (1 - we);
          o.y += ny * push * (1 - we);
        }
      }
    }
  }
}
