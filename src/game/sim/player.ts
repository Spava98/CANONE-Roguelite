import type { World } from './world';
import type { InputFrame, Player } from './types';
import { ENTRY, PLAYER_R } from './types';
import { T } from '../tuning';
import { approach } from '../../engine/math';
import { fire } from '../effects/bus';
import { collideArena, dashStrikeAt } from './combat';
import { currentAt } from './environment';
import { WEAPON_IMPLS, createWeaponState, isBusy } from '../weapons';

export function createPlayer(): Player {
  return {
    src: -1,
    x: ENTRY.x, y: ENTRY.y, px: ENTRY.x, py: ENTRY.y, vx: 0, vy: 0,
    hp: T.playerMaxHp, maxHp: T.playerMaxHp,
    aimX: 0, aimY: -1, face: 1,
    ws: createWeaponState(),
    state: 'free', stateT: 0, dashStart: false, dashHit: new Set(),
    dashDX: 0, dashDY: 0, dashCd: 0,
    invuln: 0, blink: 0,
    bufAttack: 0, bufDash: 0, bufSpecial: 0,
    started: null, nextMult: 1, nextBurst: false, stillTicks: 0, moveIdle: 0, focusId: 0, focusStreak: 0, fiato: 0,
  };
}

export function updatePlayer(w: World, inp: InputFrame): void {
  const p = w.player;
  const impl = WEAPON_IMPLS[w.weapon.id];
  p.px = p.x;
  p.py = p.y;
  p.started = null;
  p.dashStart = false;
  if (p.invuln > 0) p.invuln--;
  if (p.blink > 0) p.blink--;
  if (p.dashCd > 0) p.dashCd--;
  if (inp.aimX !== 0 || inp.aimY !== 0) {
    p.aimX = inp.aimX;
    p.aimY = inp.aimY;
  }
  const busy = isBusy(p.ws);
  if (!busy && Math.abs(p.aimX) > 0.15) p.face = p.aimX > 0 ? 1 : -1;
  const moving = Math.hypot(inp.moveX, inp.moveY) > 0.15;
  if (moving || busy || p.state !== 'free') p.stillTicks = 0;
  else p.stillTicks++;
  if (moving || p.state === 'dash') p.moveIdle = 0;
  else p.moveIdle++;

  // Lo scatto annulla qualunque azione: la registrazione dice alle Voci di fare lo stesso.
  if (p.bufDash > 0 && p.state !== 'dash' && p.dashCd <= 0) {
    let dx = inp.moveX;
    let dy = inp.moveY;
    const m = Math.hypot(dx, dy);
    if (m < 0.2) {
      dx = p.aimX;
      dy = p.aimY;
    } else {
      dx /= m;
      dy /= m;
    }
    if (busy) {
      impl.cancel(w, p);
      p.started = { kind: 'cancel', dx: 0, dy: 0, value: 0 };
    }
    p.state = 'dash';
    p.stateT = 0;
    p.dashDX = dx;
    p.dashDY = dy;
    p.bufDash = 0;
    p.dashStart = true;
    p.dashHit.clear();
    w.emit({ type: 'dash', x: p.x, y: p.y, dx, dy, voice: -1 });
    fire(w, 'dash', { x: p.x, y: p.y, target: null, src: -1, depth: 0 });
  }

  if (p.state === 'dash') {
    p.vx = p.dashDX * T.dashSpeed;
    p.vy = p.dashDY * T.dashSpeed;
    p.stateT++;
    if (w.dashStrike) dashStrikeAt(w, p.x, p.y, p.dashDX, p.dashDY, p.dashHit, -1);
    if (p.stateT >= T.dashTicks) {
      p.state = 'free';
      p.dashCd = w.stats.dashCooldown;
      p.vx *= T.dashEndSpeedMult;
      p.vy *= T.dashEndSpeedMult;
      if (p.invuln < 3) p.invuln = 3;
      if (w.flags.has('dashEmpower')) p.nextMult *= 1.5;
      fire(w, 'dashEnd', { x: p.x, y: p.y, target: null, src: -1, depth: 0 });
    }
  } else {
    const st = impl.control(w, p, inp);
    if (st) {
      impl.start(w, p, st);
      p.started = st;
    }
    const a = T.playerAccel / 60;
    const speed = w.stats.speed * impl.moveMult(w, p);
    p.vx = approach(p.vx, inp.moveX * speed, a);
    p.vy = approach(p.vy, inp.moveY * speed, a);
  }
  impl.tick(w, p);
  // Tremolo: l'arma va al doppio della velocità.
  if (w.hasBuff('tremolo')) impl.tick(w, p);

  p.x += p.vx / 60;
  p.y += p.vy / 60;
  if (!w.flags.has('waveRider') && !w.flags.has('immovable')) {
    const c = currentAt(w, p.x, p.y);
    if (c) {
      p.x += (c.dx * c.strength) / 60;
      p.y += (c.dy * c.strength) / 60;
    }
  }
  collideArena(w, p, PLAYER_R);

  if (p.bufAttack > 0) p.bufAttack--;
  if (p.bufDash > 0) p.bufDash--;
  if (p.bufSpecial > 0) p.bufSpecial--;
}
