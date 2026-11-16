import type { World } from './world';
import type { Enemy } from './types';
import { ARENA, PLAYER_R } from './types';
import type { SwingDef } from '../../data/weapons';
import { T } from '../tuning';
import { angDiff, clamp } from '../../engine/math';

/** Tiene un cerchio dentro l'arena e fuori dagli ostacoli. */
export function collideArena(w: World, o: { x: number; y: number }, r: number): void {
  o.x = clamp(o.x, ARENA.x0 + r, ARENA.x1 - r);
  o.y = clamp(o.y, ARENA.y0 + r, ARENA.y1 - r);
  for (const ob of w.obstacles) {
    const dx = o.x - ob.x;
    const dy = o.y - ob.y;
    const min = r + ob.r;
    const d2 = dx * dx + dy * dy;
    if (d2 < min * min) {
      const d = Math.sqrt(d2) || 0.01;
      o.x = ob.x + (dx / d) * min;
      o.y = ob.y + (dy / d) * min;
    }
  }
}

function killEnemy(w: World, e: Enemy): void {
  e.dead = true;
  w.kills++;
  w.emit({ type: 'enemyDie', x: e.x, y: e.y, r: e.def.radius, color: e.def.color });
}

/**
 * Applica danno a un nemico. `src` = -1 per il giocatore, altrimenti indice della Voce.
 * Se giocatore e Voce colpiscono lo stesso nemico entro la finestra, scatta l'Accordo.
 */
export function damageEnemy(
  w: World, e: Enemy, amount: number, src: number, dx: number, dy: number,
  knock: number, hitstop: number, heavy: boolean, combo: number, canChord = true,
): void {
  if (e.dead) return;
  let dmg = amount;
  let shieldHit = false;
  if (e.shield > 0) {
    const absorbed = Math.min(e.shield, dmg);
    e.shield -= absorbed;
    dmg -= absorbed;
    shieldHit = true;
  }
  e.hp -= dmg;
  e.flash = T.flashTicks;
  const kb = knock * (1 - e.def.knockResist) * T.knockbackScale;
  e.vx += dx * kb;
  e.vy += dy * kb;
  if (!e.def.poise && e.state === 'windup') {
    e.state = 'recover';
    e.t = Math.max(0, e.def.recover - 18);
  }
  const kill = e.hp <= 0;
  w.emit({ type: 'hit', x: e.x, y: e.y, dx, dy, damage: Math.round(amount), kill, voice: src, heavy, shield: shieldHit, combo });
  const hs = Math.round((hitstop + (kill ? 1 : 0)) * T.hitstopScale);
  if (hs > w.hitstop) w.hitstop = hs;

  if (canChord) {
    const isPlayer = src < 0;
    const other = isPlayer ? e.lastEchoHit : e.lastPlayerHit;
    if (isPlayer) e.lastPlayerHit = w.tick;
    else e.lastEchoHit = w.tick;
    if (w.tick - other <= T.chordWindowTicks && w.tick - e.lastChord > 20) {
      e.lastChord = w.tick;
      triggerChord(w, e.x, e.y);
    }
  }
  if (e.hp <= 0 && !e.dead) killEnemy(w, e);
}

/** Accordo: esplosione ad area centrata sul nemico colpito in sincrono. */
function triggerChord(w: World, x: number, y: number): void {
  w.chords++;
  w.emit({ type: 'chord', x, y });
  const hs = Math.round(6 * T.hitstopScale);
  if (hs > w.hitstop) w.hitstop = hs;
  const r = T.chordRadius;
  for (const e of w.enemies) {
    if (e.dead) continue;
    const dx = e.x - x;
    const dy = e.y - y;
    const d = Math.hypot(dx, dy);
    if (d > r + e.def.radius) continue;
    const nx = d > 0.5 ? dx / d : 0;
    const ny = d > 0.5 ? dy / d : 0;
    damageEnemy(w, e, T.chordDamage, -1, nx, ny, 220, 0, true, 2, false);
  }
}

/** Test del fendente ad arco: colpisce nemici e devia i proiettili. Condiviso da giocatore e Voci. */
export function swingHits(
  w: World, x: number, y: number, dx: number, dy: number, s: SwingDef,
  hitSet: Set<number>, src: number, mult: number, heavy: boolean, combo: number,
): void {
  const ang = Math.atan2(dy, dx);
  const half = s.arc / 2;
  for (const e of w.enemies) {
    if (e.dead || hitSet.has(e.id)) continue;
    const ex = e.x - x;
    const ey = e.y - y;
    const d = Math.hypot(ex, ey);
    if (d > s.range + e.def.radius) continue;
    if (d > 9) {
      const slack = Math.atan2(e.def.radius, d);
      if (Math.abs(angDiff(Math.atan2(ey, ex), ang)) > half + slack) continue;
    }
    hitSet.add(e.id);
    // Contraccolpo: metà direzione del colpo, metà radiale.
    let kx = dx + (d > 0.5 ? ex / d : dx);
    let ky = dy + (d > 0.5 ? ey / d : dy);
    const km = Math.hypot(kx, ky) || 1;
    kx /= km;
    ky /= km;
    damageEnemy(w, e, s.damage * mult, src, kx, ky, s.knockback, s.hitstop, heavy, combo);
  }
  for (const pr of w.projectiles) {
    if (pr.dead) continue;
    const ex = pr.x - x;
    const ey = pr.y - y;
    const d = Math.hypot(ex, ey);
    if (d > s.range + pr.r) continue;
    if (d > 9 && Math.abs(angDiff(Math.atan2(ey, ex), ang)) > half) continue;
    pr.dead = true;
    w.emit({ type: 'projHit', x: pr.x, y: pr.y, deflect: true });
  }
}

/** Ferisce il giocatore se non è in i-frame. Ritorna true se il colpo è andato a segno. */
export function hurtPlayer(w: World, amount: number, dx: number, dy: number): boolean {
  const p = w.player;
  if (w.over || w.stress || p.state === 'dash' || p.invuln > 0) return false;
  p.hp -= amount;
  p.invuln = T.hurtInvulnTicks;
  p.blink = T.hurtInvulnTicks;
  p.vx += dx * 230;
  p.vy += dy * 230;
  w.emit({ type: 'hurt', x: p.x, y: p.y, damage: amount });
  const hs = Math.round(6 * T.hitstopScale);
  if (hs > w.hitstop) w.hitstop = hs;
  if (p.hp <= 0) {
    p.hp = 0;
    w.over = true;
    w.emit({ type: 'death', x: p.x, y: p.y });
  }
  return true;
}

export function distToPlayer(w: World, x: number, y: number): number {
  return Math.hypot(w.player.x - x, w.player.y - y) - PLAYER_R;
}
