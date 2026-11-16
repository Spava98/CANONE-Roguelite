import type { World } from './world';
import type { InputFrame, Player } from './types';
import { PLAYER_R } from './types';
import { T } from '../tuning';
import { approach } from '../../engine/math';
import { collideArena, swingHits } from './combat';

export function createPlayer(): Player {
  return {
    x: 240, y: 150, px: 240, py: 150, vx: 0, vy: 0,
    hp: T.playerMaxHp, maxHp: T.playerMaxHp,
    aimX: 1, aimY: 0, face: 1,
    state: 'free', stateT: 0,
    combo: 0, swingIdx: 0, swingDX: 1, swingDY: 0, swingPhase: 0,
    swingStart: false, dashStart: false,
    hitSet: new Set(),
    dashDX: 0, dashDY: 0, dashCd: 0,
    invuln: 0, blink: 0,
    bufAttack: 0, bufDash: 0, comboTimer: 0,
  };
}

function startSwing(w: World): void {
  const p = w.player;
  const n = w.weapon.combo.length;
  p.swingIdx = p.combo % n;
  p.combo = (p.swingIdx + 1) % n;
  const s = w.weapon.combo[p.swingIdx];
  p.state = 'attack';
  p.stateT = 0;
  p.swingPhase = 1;
  p.swingDX = p.aimX;
  p.swingDY = p.aimY;
  p.swingStart = true;
  p.bufAttack = 0;
  p.hitSet.clear();
  p.vx += p.aimX * s.lunge;
  p.vy += p.aimY * s.lunge;
  if (Math.abs(p.aimX) > 0.15) p.face = p.aimX > 0 ? 1 : -1;
  w.emit({ type: 'swing', x: p.x, y: p.y, dx: p.aimX, dy: p.aimY, combo: p.swingIdx, voice: -1 });
}

export function updatePlayer(w: World, inp: InputFrame): void {
  const p = w.player;
  p.px = p.x;
  p.py = p.y;
  p.swingStart = false;
  p.dashStart = false;
  if (p.invuln > 0) p.invuln--;
  if (p.blink > 0) p.blink--;
  if (p.dashCd > 0) p.dashCd--;
  if (inp.aimX !== 0 || inp.aimY !== 0) {
    p.aimX = inp.aimX;
    p.aimY = inp.aimY;
  }
  if (p.state !== 'attack' && Math.abs(p.aimX) > 0.15) p.face = p.aimX > 0 ? 1 : -1;

  // Il dash annulla qualunque cosa, attacco compreso.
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
    p.state = 'dash';
    p.stateT = 0;
    p.swingPhase = 0;
    p.dashDX = dx;
    p.dashDY = dy;
    p.bufDash = 0;
    p.dashStart = true;
    p.comboTimer = T.comboResetTicks;
    w.emit({ type: 'dash', x: p.x, y: p.y, dx, dy, voice: -1 });
  }

  if (p.state === 'dash') {
    p.vx = p.dashDX * T.dashSpeed;
    p.vy = p.dashDY * T.dashSpeed;
    p.stateT++;
    if (p.stateT >= T.dashTicks) {
      p.state = 'free';
      p.dashCd = T.dashCooldownTicks;
      p.vx *= T.dashEndSpeedMult;
      p.vy *= T.dashEndSpeedMult;
      if (p.invuln < 3) p.invuln = 3;
    }
  } else {
    if (p.state === 'free' && (p.bufAttack > 0 || inp.attackHeld)) startSwing(w);

    let moveMult = 1;
    if (p.state === 'attack') {
      moveMult = T.attackMoveMult;
      const s = w.weapon.combo[p.swingIdx];
      const t = p.stateT;
      const total = s.windup + s.active + s.recovery;
      const chainAt = s.windup + s.active + Math.ceil(s.recovery * 0.6);
      let chained = false;
      if (t < s.windup) {
        p.swingPhase = 1;
      } else if (t < s.windup + s.active) {
        p.swingPhase = 2;
        swingHits(w, p.x, p.y, p.swingDX, p.swingDY, s, p.hitSet, -1, 1, p.swingIdx === w.weapon.combo.length - 1, p.swingIdx);
      } else {
        p.swingPhase = 3;
        if (t >= chainAt && (p.bufAttack > 0 || inp.attackHeld)) {
          startSwing(w);
          chained = true;
        } else if (t >= total) {
          p.state = 'free';
          p.swingPhase = 0;
          p.comboTimer = T.comboResetTicks;
        }
      }
      if (!chained && p.state === 'attack') p.stateT++;
    }

    const a = T.playerAccel / 60;
    p.vx = approach(p.vx, inp.moveX * T.playerSpeed * moveMult, a);
    p.vy = approach(p.vy, inp.moveY * T.playerSpeed * moveMult, a);
  }

  if (p.state === 'free' && p.comboTimer > 0 && --p.comboTimer === 0) p.combo = 0;

  p.x += p.vx / 60;
  p.y += p.vy / 60;
  collideArena(w, p, PLAYER_R);

  if (p.bufAttack > 0) p.bufAttack--;
  if (p.bufDash > 0) p.bufDash--;
}
