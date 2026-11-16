import type { World } from './world';
import type { InputFrame, Player } from './types';
import { ENTRY, PLAYER_R } from './types';
import { T } from '../tuning';
import { approach } from '../../engine/math';
import { fire, runEffects } from '../effects/bus';
import { collideArena, dashStrikeAt, swingHits } from './combat';
import { currentAt } from './environment';

export function createPlayer(): Player {
  return {
    x: ENTRY.x, y: ENTRY.y, px: ENTRY.x, py: ENTRY.y, vx: 0, vy: 0,
    hp: T.playerMaxHp, maxHp: T.playerMaxHp,
    aimX: 0, aimY: -1, face: 1,
    state: 'free', stateT: 0,
    combo: 0, swingIdx: 0, swingDX: 1, swingDY: 0, swingPhase: 0,
    swingStart: false, dashStart: false,
    hitSet: new Set(), dashHit: new Set(),
    dashDX: 0, dashDY: 0, dashCd: 0,
    invuln: 0, blink: 0,
    bufAttack: 0, bufDash: 0, comboTimer: 0,
    empowered: false, stillTicks: 0, swingMult: 1, swingBurst: false,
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
  p.swingMult = 1;
  p.swingBurst = false;
  if (p.empowered) {
    p.swingMult *= 1.5;
    p.empowered = false;
  }
  if (w.flags.has('fermata') && p.stillTicks >= T.beatTicks) {
    p.swingMult *= 2.5;
    p.swingBurst = true;
    w.emit({ type: 'charged', x: p.x, y: p.y });
  }
  p.stillTicks = 0;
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
  const moving = Math.hypot(inp.moveX, inp.moveY) > 0.15;
  if (moving || p.state !== 'free') p.stillTicks = 0;
  else p.stillTicks++;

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
    p.dashHit.clear();
    p.comboTimer = T.comboResetTicks;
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
      if (w.flags.has('dashEmpower')) p.empowered = true;
      fire(w, 'dashEnd', { x: p.x, y: p.y, target: null, src: -1, depth: 0 });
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
        const heavy = p.swingIdx === w.weapon.combo.length - 1;
        const hits = swingHits(w, p.x, p.y, p.swingDX, p.swingDY, s, p.hitSet, -1, p.swingIdx, heavy, p.swingMult);
        if (hits > 0 && p.swingBurst) {
          p.swingBurst = false;
          runEffects(w, [{ do: 'explode', radius: 34, damage: 18 }], { x: p.x + p.swingDX * 18, y: p.y + p.swingDY * 18, target: null, src: -1, depth: 0 }, 1);
        }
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
    const speed = w.stats.speed;
    p.vx = approach(p.vx, inp.moveX * speed * moveMult, a);
    p.vy = approach(p.vy, inp.moveY * speed * moveMult, a);
  }

  if (p.state === 'free' && p.comboTimer > 0 && --p.comboTimer === 0) p.combo = 0;

  p.x += p.vx / 60;
  p.y += p.vy / 60;
  if (!w.flags.has('waveRider')) {
    const c = currentAt(w, p.x, p.y);
    if (c) {
      p.x += (c.dx * c.strength) / 60;
      p.y += (c.dy * c.strength) / 60;
    }
  }
  collideArena(w, p, PLAYER_R);

  if (p.bufAttack > 0) p.bufAttack--;
  if (p.bufDash > 0) p.bufDash--;
}
