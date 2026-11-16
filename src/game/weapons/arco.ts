import type { World } from '../sim/world';
import type { ActionStart, Actor, InputFrame, Player } from '../sim/types';
import { WEAPONS } from '../../data/weapons';
import { clamp, lerp } from '../../engine/math';
import { addShot, hitEnemy } from '../sim/combat';
import { sign, takeEmpower, type WeaponImpl } from './common';

const def = WEAPONS.arco;

/** Arco: tieni premuto per caricare e rilascia per scoccare. Le note restano conficcate; lo speciale le fa detonare. */
export const arco: WeaponImpl = {
  control(w: World, p: Player, inp: InputFrame): ActionStart | null {
    const ws = p.ws;
    if (p.bufSpecial > 0 && ws.cd <= 0) {
      p.bufSpecial = 0;
      return { kind: 'detonate', dx: p.aimX, dy: p.aimY, value: 0 };
    }
    if (ws.act === 'shoot') return null;
    if (inp.attackHeld || p.bufAttack > 0) {
      if (!ws.charging) {
        ws.charging = true;
        ws.charge = 0;
      }
      if (inp.attackHeld) {
        ws.charge = Math.min(def.chargeTicks, ws.charge + w.stats.chargeSpeed);
        return null;
      }
    }
    if (ws.charging) {
      const c = ws.charge;
      ws.charging = false;
      ws.charge = 0;
      p.bufAttack = 0;
      return { kind: 'shoot', dx: p.aimX, dy: p.aimY, value: c };
    }
    return null;
  },

  start(w: World, a: Actor, s: ActionStart): void {
    const ws = a.ws;
    if (s.kind === 'shoot') {
      takeEmpower(w, a);
      ws.act = 'shoot';
      ws.t = 0;
      ws.phase = 2;
      ws.dx = s.dx;
      ws.dy = s.dy;
      const k = clamp(s.value / def.chargeTicks, 0, 1);
      const full = k >= 0.95;
      const dmg = lerp(def.minDamage, def.maxDamage, k) * ws.mult;
      const speed = lerp(def.minSpeed, def.maxSpeed, k);
      const pierce = (full ? def.fullPierce : 0) + w.stats.arrowPierce;
      const angles = full && w.flags.has('arrowSplit') ? [-0.18, 0, 0.18] : [0];
      const base = Math.atan2(s.dy, s.dx);
      for (const off of angles) {
        const dx = Math.cos(base + off);
        const dy = Math.sin(base + off);
        addShot(w, {
          x: a.x + dx * 6, y: a.y + dy * 6, vx: dx * speed, vy: dy * speed, damage: dmg, r: 2,
          friendly: true, src: a.src, kind: 'weapon', pierce, stick: true, burst: ws.burst, life: 100,
        });
      }
      ws.burst = false;
      if (Math.abs(s.dx) > 0.15) a.face = sign(s.dx);
      w.emit({ type: 'fire', x: a.x, y: a.y, dx: s.dx, dy: s.dy, voice: a.src, charge: k });
      return;
    }
    if (s.kind === 'detonate') {
      let count = 0;
      for (const e of w.enemies) {
        if (e.dead || e.stuck <= 0) continue;
        const n = e.stuck;
        e.stuck = 0;
        count++;
        w.emit({ type: 'explode', x: e.x, y: e.y, r: 10 + n * 2 });
        hitEnemy(w, e, {
          amount: n * def.detonatePerNote * w.stats.detonateDamage, src: a.src, dx: 0, dy: 0,
          knock: 0, hitstop: 2, heavy: n >= 5, combo: 2, kind: 'weapon', depth: 0,
        });
      }
      if (a.src < 0) ws.cd = def.detonateCooldown;
      w.emit({ type: 'detonate', x: a.x, y: a.y, count });
    }
  },

  tick(_w: World, a: Actor): void {
    const ws = a.ws;
    if (ws.cd > 0) ws.cd--;
    if (ws.act === 'shoot') {
      ws.t++;
      ws.phase = 3;
      if (ws.t >= def.recovery) {
        ws.act = null;
        ws.phase = 0;
      }
    }
  },

  moveMult(_w: World, a: Actor): number {
    return a.ws.charging ? def.chargeMoveMult : 1;
  },

  cancel(_w: World, a: Actor): void {
    a.ws.charging = false;
    a.ws.charge = 0;
    a.ws.act = null;
    a.ws.phase = 0;
  },
};
